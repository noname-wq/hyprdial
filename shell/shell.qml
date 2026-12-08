//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    readonly property string home: Quickshell.env("HOME")
    property var cats: []
    property string button: "off"
    property string device: ""
    property bool lua: true
    property var themePal: ({})
    property var config: ({})
    property string configError: ""
    property string written: ""
    property bool settings: false

    // Settings, each with a default for a missing or odd value
    function num(key, fallback, min, max) {
        const v = config[key]
        return typeof v === "number" && isFinite(v) ? Math.max(min, Math.min(max, v)) : fallback
    }
    readonly property string font: config.font || ""
    readonly property string palette: config.palette || ""
    readonly property string colors: ["dark", "light", "theme"].includes(config.colors) ? config.colors : palette ? "theme" : "dark"
    readonly property string accent: /^#[0-9a-f]{6}$/i.test(config.accent) ? config.accent : ""
    readonly property string animation: config.animation || "zoom"
    readonly property int duration: num("duration", 180, 50, 600)
    readonly property real size: num("size", 1, 0.7, 1.6)
    readonly property real opacity: num("opacity", 1, 0.4, 1)
    readonly property real dim: num("dim", 0, 0, 0.7)

    readonly property var pal: {
        const p = Object.assign({}, colors === "theme" ? themePal : colors === "light" ? {
            surface: "#fafafc", surfaceContainer: "#eceef3", outlineVariant: "#c4c7cf",
            outline: "#74777f", onSurface: "#1a1c1e", primary: "#2f5fb3", onPrimary: "#ffffff"
        } : {})
        if (accent) {
            const c = Qt.color(accent)
            p.primary = accent
            p.onPrimary = 0.299 * c.r + 0.587 * c.g + 0.114 * c.b > 0.55 ? "#16181c" : "#ffffff"
        }
        return p
    }

    property bool open: false
    property bool held: false
    property double pressedAt: 0
    property int cat: 0
    property int item: -1
    property bool inHub: true
    property real cx: 0
    property real cy: 0
    property string pending: ""

    // geometry, degrees and logical pixels
    readonly property real hub: 30
    readonly property real r1: 40
    readonly property real r2: 92
    readonly property real r3: 98
    readonly property real r4: 156
    readonly property real catSpan: 360 / Math.max(1, cats.length)
    readonly property var items: cats.length > cat ? cats[cat].items : []
    readonly property real itemSpan: Math.min(30, 360 / Math.max(1, items.length))

    function col(name, fallback) { return pal[name] || fallback }
    function norm(a) { return ((a + 180) % 360 + 360) % 360 - 180 }

    // Used by the settings window; every other key in the file is kept.
    function save(values) {
        if (configError) return
        config = Object.assign({}, config, values)
        if (values.categories) {
            cat = 0
            item = -1
            cats = values.categories
        }
        applyButton()
        writer.restart()
    }

    function applyButton() {
        const d = config.device || "046D:B033", b = config.button || "off"
        if (d === device && b === button) return
        mouse.running = false
        device = d
        button = b
        listen.restart()
    }

    // Dragging a slider should not write the file on every pixel.
    Timer {
        id: writer
        interval: 200
        onTriggered: {
            if (root.configError) return
            root.written = JSON.stringify(root.config, null, 2) + "\n"
            file.setText(root.written)
        }
    }

    function press() {
        if (open) { close(); return }
        held = true
        pressedAt = Date.now()
        cursor.running = true
    }

    // Item under the pointer: run it. Long press let go in the middle: cancel.
    // Anything else leaves the menu open for ordinary clicks.
    function release() {
        if (!held) return
        held = false
        if (!open) return
        if (item >= 0) activate()
        else if (inHub && Date.now() - pressedAt > 350) close()
    }

    function close() { held = false; open = false }

    function activate() {
        pending = items[item].run
        close()
        runner.restart()
    }

    function track(x, y) {
        if (!cats.length) return
        const dx = (x - cx) / size, dy = (y - cy) / size, d = Math.hypot(dx, dy)
        inHub = d < hub
        if (inHub) { item = -1; return }
        const a = Math.atan2(dy, dx) * 180 / Math.PI + 90
        const nearest = ((Math.round(a / catSpan) % cats.length) + cats.length) % cats.length
        if (d >= r3 - 3) {
            const i = Math.floor(norm(a - cat * catSpan) / itemSpan + items.length / 2)
            if (i >= 0 && i < items.length) { item = i; return }
        }
        cat = nearest
        item = -1
    }

    // Hyprland takes Lua dispatchers with a Lua config, the classic ones otherwise.
    function warp(x, y) {
        Quickshell.execDetached(["hyprctl", "dispatch"].concat(
            lua ? [`hl.dsp.cursor.move({ x = ${x}, y = ${y} })`] : ["movecursor", x, y]))
    }

    function exec(cmd) {
        if (!cmd) return
        Quickshell.execDetached(["hyprctl", "dispatch"].concat(
            lua ? [`hl.dsp.exec_cmd(${JSON.stringify(cmd)})`] : ["exec", cmd]))
    }

    function show(x, y) {
        const s = Quickshell.screens.find(s => x >= s.x && x < s.x + s.width && y >= s.y && y < s.y + s.height)
        if (!s) { held = false; return }
        const m = Math.ceil(r4 * size) + 12
        cx = Math.max(m, Math.min(s.width - m, x - s.x))
        cy = Math.max(m, Math.min(s.height - m, y - s.y))
        cat = 0; item = -1; inHub = true
        win.screen = s
        open = true
        appear.play()
        // Near an edge the menu shifts inwards; bring the pointer to its centre.
        if (cx !== x - s.x || cy !== y - s.y)
            warp(Math.round(s.x + cx), Math.round(s.y + cy))
    }

    // Wait for the overlay to leave the screen, so a screenshot does not catch it.
    // The compositor starts the command, so apps outlive this process.
    Timer {
        id: runner
        interval: 120
        onTriggered: root.exec(root.pending)
    }

    Process {
        running: true
        command: ["hyprctl", "dispatch", "hl.dsp.no_op()"]
        stdout: StdioCollector { onStreamFinished: root.lua = text.trim() === "ok" }
    }

    Process {
        id: cursor
        command: ["hyprctl", "cursorpos"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.split(",").map(Number)
                if (p.length === 2 && !p.some(isNaN)) root.show(p[0], p[1])
                else root.held = false
            }
        }
    }

    // Started by hand, never by a binding: the arguments must be settled first.
    Timer {
        id: listen
        interval: 300
        onTriggered: if (root.button !== "off") mouse.running = true
    }

    Process {
        id: mouse
        onExited: listen.restart()
        command: ["python3", "-I", Quickshell.shellPath("hidpp_button.py"), root.device, root.button]
        stdout: SplitParser {
            onRead: line => {
                if (line === "down") root.press()
                else if (line === "up") root.release()
                else if (line === "lost") root.close()
            }
        }
        stderr: SplitParser { onRead: line => console.info("mouse:", line) }
    }

    IpcHandler {
        target: "menu"
        function press(): void { root.press() }
        function release(): void { root.release() }
        function settings(): void { root.settings = true }
        function state(): string { return JSON.stringify({ open: root.open, cat: root.cat, item: root.item }) }
    }

    LazyLoader {
        active: root.settings
        Settings { app: root }
    }

    FileView {
        id: file
        blockWrites: true
        atomicWrites: true
        path: Quickshell.env("HYPRDIAL_CONFIG") || root.home + "/.config/hyprdial/config.json"
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: root.configError = "config.json: cannot be read"
        onLoaded: {
            if (text() === root.written) return
            try {
                const c = JSON.parse(text())
                if (!Array.isArray(c.categories) || !c.categories.length
                    || !c.categories.every(k => Array.isArray(k.items) && k.items.every(i => typeof i.run === "string")))
                    throw new Error("each category needs items, each item needs run")
                root.close()
                root.cat = 0
                root.item = -1
                writer.stop()
                root.cats = c.categories
                root.config = c
                root.applyButton()
                root.configError = ""
                root.written = ""
            } catch (e) {
                root.configError = "config.json: " + e.message
                root.written = ""
                console.warn("config.json ignored:", e.message)
            }
        }
    }

    FileView {
        path: root.colors === "theme" ? root.palette.replace(/^~/, root.home) : ""
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: root.themePal = {}
        onLoaded: { try { root.themePal = JSON.parse(text()) || {} } catch (e) {} }
    }

    PanelWindow {
        id: win
        visible: root.open
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        WlrLayershell.namespace: "hyprdial"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Rectangle {
            anchors.fill: parent
            color: "black"
            opacity: root.dim
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            focus: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            Keys.onEscapePressed: root.close()
            onPositionChanged: e => root.track(e.x, e.y)
            onClicked: e => {
                root.track(e.x, e.y)
                const far = Math.hypot(e.x - root.cx, e.y - root.cy) > root.r4 * root.size + 20
                if (e.button === Qt.RightButton || root.inHub || far) root.close()
                else if (root.item >= 0) root.activate()
            }
        }

        Appear {
            id: appear
            x: root.cx
            y: root.cy
            scale: root.size
            opacity: root.opacity
            style: root.animation
            duration: root.duration

            Repeater {
                model: root.cats
                Sector {
                    theme: root
                    required property var modelData
                    required property int index
                    mid: index * root.catSpan
                    span: root.catSpan
                    inner: root.r1; outer: root.r2
                    on: index === root.cat && !root.inHub
                    icon: modelData.icon || "apps"
                }
            }
            Repeater {
                model: root.inHub ? [] : root.items
                Sector {
                    theme: root
                    required property var modelData
                    required property int index
                    mid: root.cat * root.catSpan + (index - (root.items.length - 1) / 2) * root.itemSpan
                    span: root.itemSpan
                    inner: root.r3; outer: root.r4
                    on: index === root.item
                    icon: modelData.icon || "bolt"
                    appIcon: modelData.appIcon || ""
                }
            }
            Rectangle {
                x: -width / 2; y: -height / 2
                width: 2 * (root.r1 - 4); height: width; radius: width / 2
                color: root.col("surface", "#121316")
                border { width: 1; color: root.col("outlineVariant", "#43474e") }
                Text {
                    anchors.centerIn: parent
                    width: parent.width - 8
                    horizontalAlignment: Text.AlignHCenter
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 8
                    maximumLineCount: 1
                    font { family: root.font || Qt.application.font.family; pixelSize: 13; weight: Font.Medium }
                    color: root.col("onSurface", "#e3e2e6")
                    text: root.inHub || !root.cats.length ? "" : root.item >= 0 ? root.items[root.item].name : root.cats[root.cat].name
                }
            }
        }
    }
}

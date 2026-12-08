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
    property string font: ""
    property string palette: ""
    property bool lua: true
    property var pal: ({})
    property var config: ({})
    property string configError: ""
    property string written: ""
    property bool settings: false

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
    function save(categories) {
        if (configError) return
        config = Object.assign({}, config, { categories: categories })
        cat = 0
        item = -1
        cats = categories
        written = JSON.stringify(config, null, 2) + "\n"
        file.setText(written)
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
        const dx = x - cx, dy = y - cy, d = Math.hypot(dx, dy)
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
        const m = r4 + 12
        cx = Math.max(m, Math.min(s.width - m, x - s.x))
        cy = Math.max(m, Math.min(s.height - m, y - s.y))
        cat = 0; item = -1; inHub = true
        win.screen = s
        open = true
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
                const device = c.device || "046D:B033", button = c.button || "off"
                if (device !== root.device || button !== root.button) {
                    mouse.running = false
                    root.device = device
                    root.button = button
                    listen.restart()
                }
                root.font = c.font || ""
                root.palette = (c.palette || "").replace(/^~/, root.home)
                root.cats = c.categories
                root.config = c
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
        path: root.palette
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { root.pal = JSON.parse(text()) } catch (e) {} }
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

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            focus: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            Keys.onEscapePressed: root.close()
            onPositionChanged: e => root.track(e.x, e.y)
            onClicked: e => {
                root.track(e.x, e.y)
                const far = Math.hypot(e.x - root.cx, e.y - root.cy) > root.r4 + 20
                if (e.button === Qt.RightButton || root.inHub || far) root.close()
                else if (root.item >= 0) root.activate()
            }
        }

        Item {
            x: root.cx
            y: root.cy
            scale: root.open ? 1 : 0.8
            opacity: root.open ? 1 : 0
            Behavior on scale { enabled: root.open; NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
            Behavior on opacity { enabled: root.open; NumberAnimation { duration: 90 } }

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

import QtQuick
import Quickshell

FloatingWindow {
    id: win
    required property var app

    property int c: 0
    property int k: 0
    property string query: ""

    readonly property var category: app.cats[c] || { name: "", items: [] }
    readonly property var entry: k >= 0 ? category.items[k] || null : null
    readonly property var target: entry || category
    readonly property real itemSpan: Math.min(30, 360 / Math.max(1, category.items.length))
    readonly property int limit: 8

    readonly property color fg: app.col("onSurface", "#e3e2e6")
    readonly property color box: app.col("surfaceContainer", "#1e2024")
    readonly property color line: app.col("outlineVariant", "#43474e")
    readonly property color accent: app.col("primary", "#a8c7fa")
    readonly property color onAccent: app.col("onPrimary", "#062e6f")

    readonly property var uk: ({
        "Name": "Назва", "Icon": "Іконка", "Command": "Команда", "Action": "Дія", "Category": "Категорія",
        "Delete": "Видалити", "Find an app": "Знайти програму", "Own command": "Своя команда",
        "New action": "Нова дія", "New category": "Нова категорія", "Nothing found": "Нічого не знайдено"
    })
    function tr(s) { return (app.config.language || Qt.locale().name).startsWith("uk") && uk[s] || s }

    readonly property var apps: DesktopEntries.applications.values
        .filter(e => !e.noDisplay && e.command.length)
        .sort((a, b) => a.name.localeCompare(b.name))
    readonly property var found: {
        const q = query.trim().toLowerCase()
        return apps.filter(e => !q || [e.name, e.genericName, e.id].concat(e.keywords).join(" ").toLowerCase().includes(q))
    }

    title: "hyprdial"
    color: app.col("surface", "#121316")
    // A fixed size makes Hyprland float the window.
    implicitWidth: 840
    implicitHeight: 620
    minimumSize: Qt.size(840, 620)
    maximumSize: Qt.size(840, 620)
    onVisibleChanged: if (!visible) app.settings = false

    // Change a copy, then save it as a whole.
    function edit(change) {
        const cats = JSON.parse(JSON.stringify(app.cats))
        change(cats)
        app.save(cats)
    }
    function set(values) {
        edit(cats => Object.assign(k >= 0 ? cats[c].items[k] : cats[c], values))
    }
    function quote(a) { return /^[\w@%+=:,.\/-]+$/.test(a) ? a : "'" + a.replace(/'/g, "'\\''") + "'" }

    function choose(e) {
        if (!entry) {
            if (category.items.length >= limit) return
            addItem()
        }
        const cmd = e.command.map(quote).join(" ")
        set({ name: e.name, icon: "apps", appIcon: e.icon, run: e.runInTerminal ? "${TERMINAL:-kitty} -e " + cmd : cmd })
    }
    function addItem() {
        const n = category.items.length
        edit(cats => cats[c].items.push({ name: tr("New action"), icon: "bolt", run: "" }))
        k = n
    }
    function addCategory() {
        const n = app.cats.length
        edit(cats => cats.push({ name: tr("New category"), icon: "star", items: [] }))
        c = n
        k = -1
    }
    function remove() {
        if (entry) {
            const i = k
            k = Math.min(i, category.items.length - 2)
            edit(cats => cats[c].items.splice(i, 1))
        } else if (app.cats.length > 1) {
            const i = c
            k = -1
            c = Math.max(0, i - 1)
            edit(cats => cats.splice(i, 1))
        }
    }
    function move(step) {
        const from = entry ? k : c, n = entry ? category.items.length : app.cats.length
        const to = (from + step + n) % n
        edit(cats => {
            const list = entry ? cats[c].items : cats
            list.splice(to, 0, list.splice(from, 1)[0])
        })
        if (entry) k = to
        else c = to
    }

    component Label: Text {
        color: win.fg
        font { family: win.app.font || Qt.application.font.family; pixelSize: 13 }
        elide: Text.ElideRight
    }

    component Field: Rectangle {
        id: field
        property string label
        property string value
        property alias input: input
        signal edited(string text)
        height: 34
        radius: 8
        color: win.box
        border { width: 1; color: input.activeFocus ? win.accent : win.line }
        onValueChanged: if (input.text !== value) input.text = value
        Label {
            visible: !input.text
            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
            text: field.label
            color: win.app.col("outline", "#8d9199")
        }
        TextInput {
            id: input
            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            selectByMouse: true
            color: win.fg
            selectionColor: win.accent
            selectedTextColor: win.onAccent
            font { family: win.app.font || Qt.application.font.family; pixelSize: 13 }
            onTextEdited: field.edited(text)
        }
    }

    component Btn: Rectangle {
        id: btn
        property string icon
        property string appIcon
        property string label
        property bool on: false
        signal clicked
        width: label ? row.width + 22 : 34
        height: 34
        radius: 8
        opacity: enabled ? 1 : 0.4
        color: on ? win.accent : area.containsMouse ? win.line : win.box
        border { width: 1; color: win.line }
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 6
            Glyph { icon: btn.icon; appIcon: btn.appIcon; size: 18; color: btn.on ? win.onAccent : win.fg; anchors.verticalCenter: parent.verticalCenter }
            Label { visible: btn.label; text: btn.label; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: btn.clicked() }
    }

    Label {
        visible: win.app.configError
        anchors { fill: parent; margins: 40 }
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        wrapMode: Text.Wrap
        text: win.app.configError
    }

    Item {
        visible: !win.app.configError
        anchors { fill: parent; margins: 20 }

        // The dial, drawn exactly as the menu shows it.
        Item {
            id: dial
            width: 340
            height: 340

            Item {
                x: 170
                y: 170
                Repeater {
                    model: win.app.cats
                    Sector {
                        required property var modelData
                        required property int index
                        theme: win.app
                        mid: index * win.app.catSpan
                        span: win.app.catSpan
                        inner: win.app.r1; outer: win.app.r2
                        on: index === win.c
                        icon: modelData.icon || "apps"
                    }
                }
                Repeater {
                    model: win.category.items
                    Sector {
                        required property var modelData
                        required property int index
                        theme: win.app
                        mid: win.c * win.app.catSpan + (index - (win.category.items.length - 1) / 2) * win.itemSpan
                        span: win.itemSpan
                        inner: win.app.r3; outer: win.app.r4
                        on: index === win.k
                        icon: modelData.icon || "bolt"
                        appIcon: modelData.appIcon || ""
                    }
                }
                Label {
                    x: -width / 2
                    y: -height / 2
                    width: 66
                    horizontalAlignment: Text.AlignHCenter
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 8
                    text: win.target.name || ""
                }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: e => {
                    const dx = e.x - 170, dy = e.y - 170, d = Math.hypot(dx, dy)
                    const a = Math.atan2(dy, dx) * 180 / Math.PI + 90, n = win.app.cats.length
                    if (d >= win.app.r1 && d <= win.app.r2) {
                        win.c = (Math.round(a / win.app.catSpan) % n + n) % n
                        win.k = -1
                    } else if (d >= win.app.r3 && d <= win.app.r4) {
                        const i = Math.floor(win.app.norm(a - win.c * win.app.catSpan) / win.itemSpan + win.category.items.length / 2)
                        if (i >= 0 && i < win.category.items.length) win.k = i
                    }
                }
            }
        }

        Column {
            anchors { top: dial.bottom; topMargin: 12; left: parent.left }
            width: dial.width
            spacing: 8

            Row {
                spacing: 8
                Btn { icon: "add"; label: win.tr("Action"); enabled: win.category.items.length < win.limit; onClicked: win.addItem() }
                Btn { icon: "add"; label: win.tr("Category"); enabled: win.app.cats.length < win.limit; onClicked: win.addCategory() }
            }
            Field {
                width: parent.width
                label: win.tr("Name")
                value: win.target.name || ""
                onEdited: text => win.set({ name: text })
            }
            Field {
                id: command
                width: parent.width
                visible: win.entry !== null
                label: win.tr("Command")
                value: win.entry ? win.entry.run : ""
                onEdited: text => win.set({ run: text })
            }
            Row {
                spacing: 6
                Field {
                    width: 340 - 5 * 40
                    label: win.tr("Icon")
                    value: win.target.icon || ""
                    onEdited: text => win.set({ icon: text, appIcon: undefined })
                }
                Repeater {
                    model: ["star", "terminal", "folder", "language", "bolt"]
                    Btn {
                        required property string modelData
                        icon: modelData
                        on: win.target.icon === modelData && !win.target.appIcon
                        onClicked: win.set({ icon: modelData, appIcon: undefined })
                    }
                }
            }
            Row {
                spacing: 8
                Btn { icon: "rotate_left"; onClicked: win.move(-1) }
                Btn { icon: "rotate_right"; onClicked: win.move(1) }
                Btn {
                    icon: "delete"
                    label: win.tr("Delete")
                    enabled: win.entry !== null || win.app.cats.length > 1
                    onClicked: win.remove()
                }
            }
        }

        Item {
            anchors { left: dial.right; leftMargin: 20; right: parent.right; top: parent.top; bottom: parent.bottom }

            Field {
                id: search
                anchors { left: parent.left; right: own.left; rightMargin: 8 }
                label: win.tr("Find an app")
                onEdited: text => win.query = text
            }
            Btn {
                id: own
                anchors.right: parent.right
                icon: "terminal"
                label: win.tr("Own command")
                enabled: win.entry !== null || win.category.items.length < win.limit
                onClicked: {
                    if (!win.entry) win.addItem()
                    command.input.forceActiveFocus()
                    command.input.selectAll()
                }
            }
            GridView {
                anchors { left: parent.left; right: parent.right; top: search.bottom; topMargin: 12; bottom: parent.bottom }
                clip: true
                cellWidth: width / 4
                cellHeight: 92
                boundsBehavior: Flickable.StopAtBounds
                model: win.found
                delegate: Item {
                    id: tile
                    required property var modelData
                    width: GridView.view.cellWidth
                    height: GridView.view.cellHeight
                    Rectangle {
                        anchors { fill: parent; margins: 3 }
                        radius: 10
                        color: hover.containsMouse ? win.box : "transparent"
                    }
                    Glyph {
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 12 }
                        size: 36
                        icon: "apps"
                        appIcon: tile.modelData.icon
                        color: win.fg
                    }
                    Label {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
                        horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: 12
                        text: tile.modelData.name
                    }
                    MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true; onClicked: win.choose(tile.modelData) }
                }
            }
            Label {
                visible: !win.found.length
                anchors.centerIn: parent
                text: win.tr("Nothing found")
            }
        }
    }
}

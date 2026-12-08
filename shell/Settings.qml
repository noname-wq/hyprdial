import QtQuick
import Quickshell
import Quickshell.Io

FloatingWindow {
    id: win
    required property var app

    property string page: "menu"
    property var buttons: []
    property string mouseError: ""
    property string fontQuery: ""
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
    readonly property color accentText: app.col("onPrimary", "#062e6f")

    readonly property var uk: ({
        "Menu": "Меню", "Appearance": "Вигляд", "General": "Загальне", "Colors": "Кольори", "Dark": "Темні", "Light": "Світлі",
        "From theme": "З теми", "Theme file (JSON)": "Файл теми (JSON)", "Accent": "Акцент", "Default": "Типовий",
        "Animation": "Анімація", "None": "Без анімації", "Fade": "Поява", "Zoom": "Наближення", "Bounce": "Пружина", "Spin": "Оберт", "Slide": "Підйом", "Katana": "Удар катани", "Shuriken": "Сюрикен",
        "Style": "Стиль", "Plain": "Звичайний", "Samurai": "Самурай", "Kanji": "Ієрогліф",
        "Font": "Шрифт", "Abc 123": "Abc Абв 123", "Find a font": "Знайти шрифт", "System font": "Системний шрифт",
        "Size": "Розмір", "Opacity": "Непрозорість", "Dim screen": "Затемнення", "Duration": "Тривалість", "ms": "мс", "Try the menu": "Спробувати меню",
        "Mouse button": "Кнопка мишки", "Automatic": "Автоматично", "Off": "Вимкнено", "Language": "Мова",
        "Below the wheel": "Під коліщатком", "Wheel click": "Натискання коліщатка", "Back": "Назад", "Forward": "Вперед", "Button": "Кнопка",
        "The chosen button stops doing its usual job while hyprdial runs.": "Поки hyprdial працює, обрана кнопка не виконує своєї звичайної функції.",
        "This list is for a Logitech mouse over Bluetooth. Any other mouse or key can open the menu through a Hyprland bind, see the README.": "Цей список для мишки Logitech через Bluetooth. Будь-яку іншу мишку або клавішу можна прив'язати в Hyprland, див. README.",
        "The mouse is not connected, or access to it is not set up.": "Мишку не підключено або доступ до неї не налаштовано.",
        "Name": "Назва", "Icon": "Іконка", "Command": "Команда", "Action": "Дія", "Category": "Категорія",
        "Delete": "Видалити", "Find an app": "Знайти програму", "Own command": "Своя команда",
        "New action": "Нова дія", "New category": "Нова категорія", "Nothing found": "Нічого не знайдено"
    })
    function tr(s) { return app.config.language === "uk" && uk[s] || s }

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
    implicitHeight: 700
    minimumSize: Qt.size(840, 700)
    maximumSize: Qt.size(840, 700)
    onVisibleChanged: if (!visible) app.settings = false

    // Change a copy, then save it as a whole.
    function edit(change) {
        const cats = JSON.parse(JSON.stringify(app.cats))
        change(cats)
        app.save({ categories: cats })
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
            selectedTextColor: win.accentText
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
            Glyph { icon: btn.icon; appIcon: btn.appIcon; size: 18; color: btn.on ? win.accentText : win.fg; anchors.verticalCenter: parent.verticalCenter }
            Label { visible: btn.label; text: btn.label; color: btn.on ? win.accentText : win.fg; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: btn.clicked() }
    }

    component Heading: Label { font.weight: Font.Medium }

    component Choice: Btn {
        property string key
        property string value
        property string current: win.app[key]
        on: current === value
        onClicked: win.app.save({ [key]: value })
    }

    component Slide: Item {
        id: slide
        property string key
        property string label
        property real from
        property real to
        property real step: 0.05
        property real factor: 100
        property string unit: "%"
        readonly property real value: win.app[key]
        width: parent.width
        height: 38
        Label { text: slide.label }
        Label { anchors.right: parent.right; text: Math.round(slide.value * slide.factor) + " " + slide.unit }
        Rectangle {
            id: track
            y: 26
            width: parent.width
            height: 4
            radius: 2
            color: win.line
            Rectangle { width: knob.x + 8; height: 4; radius: 2; color: win.accent }
            Rectangle {
                id: knob
                x: (slide.value - slide.from) / (slide.to - slide.from) * (track.width - width)
                y: -6
                width: 16; height: 16; radius: 8
                color: win.accent
            }
        }
        MouseArea {
            anchors { fill: parent; topMargin: 16 }
            preventStealing: true
            function put(x) {
                const t = Math.max(0, Math.min(1, (x - 8) / (track.width - 16)))
                const v = Math.round((slide.from + t * (slide.to - slide.from)) / slide.step) * slide.step
                if (Math.abs(v - slide.value) > 1e-6) win.app.save({ [slide.key]: Number(v.toFixed(2)) })
            }
            onPressed: e => put(e.x)
            onPositionChanged: e => put(e.x)
        }
    }

    readonly property var fonts: Qt.fontFamilies()
    readonly property var buttonNames: ({ "0x0052": "Wheel click", "0x0053": "Back", "0x0056": "Forward", "0x00fd": "Below the wheel" })
    // 0x00d7 is a virtual gesture button, nothing one can press.
    readonly property var buttonChoices: {
        const list = buttons.filter(b => b !== "0x00d7"), now = app.button
        return ["auto"].concat(list, now === "auto" || now === "off" || list.includes(now) ? [] : [now], ["off"])
    }
    function buttonLabel(b) {
        return b === "auto" ? tr("Automatic") : b === "off" ? tr("Off") : buttonNames[b] ? tr(buttonNames[b]) : tr("Button") + " " + b
    }

    Process {
        id: probe
        running: true
        command: ["python3", "-I", Quickshell.shellPath("hidpp_button.py"), win.app.config.device || "046D:B033", "list"]
        stdout: SplitParser { onRead: line => { if (line.startsWith("buttons ")) win.buttons = line.split(" ").slice(1) } }
        onExited: code => win.mouseError = code ? win.tr("The mouse is not connected, or access to it is not set up.") : ""
    }

    Row {
        id: tabs
        visible: !win.app.configError
        x: 20
        y: 14
        spacing: 8
        Repeater {
            model: [["menu", "Menu", "donut_large"], ["look", "Appearance", "palette"], ["general", "General", "tune"]]
            Btn {
                required property var modelData
                icon: modelData[2]
                label: win.tr(modelData[1])
                on: win.page === modelData[0]
                onClicked: {
                    win.page = modelData[0]
                    if (win.page === "general" && !probe.running) probe.running = true
                }
            }
        }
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
        visible: !win.app.configError && win.page !== "general"
        anchors { fill: parent; margins: 20; topMargin: 60 }

        // The dial, drawn exactly as the menu shows it.
        Item {
            id: dial
            width: 340
            height: 340

            Appear {
                id: preview
                x: 170
                y: 170
                opacity: win.app.opacity
                style: win.app.animation
                duration: win.app.duration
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
                        kanji: win.app.samurai ? win.app.kanji(modelData) : ""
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
                Hub {
                    theme: win.app
                    text: win.page === "look" && win.app.samurai ? "" : win.target.name || ""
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
            visible: win.page === "look"
            anchors { top: dial.bottom; topMargin: 12; left: parent.left }
            width: dial.width
            spacing: 6
            Slide { key: "size"; label: win.tr("Size"); from: 0.7; to: 1.6 }
            Slide { key: "opacity"; label: win.tr("Opacity"); from: 0.4; to: 1 }
            Slide { key: "dim"; label: win.tr("Dim screen"); from: 0; to: 0.7 }
            Slide { key: "duration"; label: win.tr("Duration"); from: 50; to: 600; step: 10; factor: 1; unit: win.tr("ms"); enabled: win.app.animation !== "none"; opacity: enabled ? 1 : 0.4 }
            Btn {
                icon: "play_arrow"
                label: win.tr("Try the menu")
                onClicked: { win.app.press(); win.app.release() }
            }
        }

        Column {
            visible: win.page === "look"
            anchors { left: dial.right; leftMargin: 20; right: parent.right; top: parent.top }
            spacing: 10

            Heading { text: win.tr("Style") }
            Row {
                spacing: 8
                Choice { key: "skin"; value: "plain"; icon: "circle"; label: win.tr("Plain") }
                Choice { key: "skin"; value: "samurai"; icon: "swords"; label: win.tr("Samurai") }
            }
            Heading { text: win.tr("Colors") }
            Row {
                spacing: 8
                Choice { key: "colors"; value: "dark"; icon: "dark_mode"; label: win.tr("Dark") }
                Choice { key: "colors"; value: "light"; icon: "light_mode"; label: win.tr("Light") }
                Choice { key: "colors"; value: "theme"; icon: "wallpaper"; label: win.tr("From theme") }
            }
            Field {
                visible: win.app.colors === "theme"
                width: parent.width
                label: win.tr("Theme file (JSON)")
                value: win.app.palette
                onEdited: text => win.app.save({ palette: text, colors: "theme" })
            }
            Row {
                spacing: 6
                Choice { key: "accent"; value: ""; icon: "format_color_reset"; label: win.tr("Default") }
                Repeater {
                    model: ["#a8c7fa", "#8bd5a0", "#f2c46d", "#ff9e80", "#f5a3c7", "#c9b1ff"]
                    Rectangle {
                        required property string modelData
                        width: 34; height: 34; radius: 17
                        color: modelData
                        border { width: win.app.accent === modelData ? 3 : 0; color: win.fg }
                        MouseArea { anchors.fill: parent; onClicked: win.app.save({ accent: parent.modelData }) }
                    }
                }
                Field {
                    width: 84
                    label: "#rrggbb"
                    value: win.app.config.accent || ""
                    onEdited: text => win.app.save({ accent: text })
                }
            }

            Heading { text: win.tr("Animation") }
            Grid {
                columns: 3
                spacing: 8
                Repeater {
                    model: [["none", "None", "block"], ["fade", "Fade", "blur_on"], ["zoom", "Zoom", "zoom_in"],
                            ["bounce", "Bounce", "sports_basketball"], ["spin", "Spin", "rotate_right"], ["slide", "Slide", "arrow_upward"],
                            ["iai", "Katana", "swords"], ["shuriken", "Shuriken", "mode_fan"]]
                    Choice {
                        required property var modelData
                        width: 141
                        key: "animation"
                        value: modelData[0]
                        icon: modelData[2]
                        label: win.tr(modelData[1])
                        onClicked: Qt.callLater(preview.play)
                    }
                }
            }

            Heading { text: win.tr("Font") + ": " + (win.app.font || win.tr("System font")); width: parent.width }
            Field {
                width: parent.width
                label: win.tr("Find a font")
                onEdited: text => win.fontQuery = text
            }
            ListView {
                width: parent.width
                height: Math.max(90, 600 - y)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: [""].concat(win.fonts).filter(f => (f || win.tr("System font")).toLowerCase().includes(win.fontQuery.trim().toLowerCase()))
                delegate: Rectangle {
                    id: fontRow
                    required property string modelData
                    readonly property bool on: modelData === win.app.font
                    width: ListView.view.width
                    height: 30
                    radius: 8
                    color: on ? win.accent : fontArea.containsMouse ? win.box : "transparent"
                    Label {
                        anchors { verticalCenter: parent.verticalCenter; left: parent.left; right: parent.right; leftMargin: 10; rightMargin: 130 }
                        text: fontRow.modelData || win.tr("System font")
                        color: fontRow.on ? win.accentText : win.fg
                        font.family: Qt.application.font.family
                    }
                    Label {
                        anchors { verticalCenter: parent.verticalCenter; right: parent.right; rightMargin: 10 }
                        text: win.tr("Abc 123")
                        color: fontRow.on ? win.accentText : win.fg
                        font.family: fontRow.modelData || Qt.application.font.family
                    }
                    MouseArea { id: fontArea; anchors.fill: parent; hoverEnabled: true; onClicked: win.app.save({ font: fontRow.modelData }) }
                }
            }
        }

        Column {
            visible: win.page === "menu"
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
                width: parent.width
                visible: win.entry === null && win.app.samurai
                label: win.tr("Kanji")
                value: win.entry ? "" : win.app.kanji(win.category)
                onEdited: text => win.set({ kanji: text })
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
            visible: win.page === "menu"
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

    Column {
        visible: !win.app.configError && win.page === "general"
        anchors { fill: parent; margins: 20; topMargin: 68 }
        spacing: 10

        Heading { text: win.tr("Mouse button") }
        Flow {
            width: parent.width
            spacing: 8
            Repeater {
                model: win.buttonChoices
                Choice {
                    required property string modelData
                    key: "button"
                    value: modelData
                    icon: modelData === "off" ? "block" : modelData === "auto" ? "auto_awesome" : "mouse"
                    label: win.buttonLabel(modelData)
                }
            }
        }
        Label { visible: text; text: win.mouseError; color: win.app.col("error", win.app.colors === "light" ? "#ba1a1a" : "#ffb4ab") }
        Label {
            width: parent.width
            wrapMode: Text.Wrap
            lineHeight: 1.3
            text: win.tr("The chosen button stops doing its usual job while hyprdial runs.") + "\n"
                + win.tr("This list is for a Logitech mouse over Bluetooth. Any other mouse or key can open the menu through a Hyprland bind, see the README.")
        }
        Item { width: 1; height: 8 }
        Heading { text: win.tr("Language") }
        Row {
            spacing: 8
            Choice { key: "language"; current: win.app.config.language === "uk" ? "uk" : "en"; value: "en"; icon: "language"; label: "English" }
            Choice { key: "language"; current: win.app.config.language === "uk" ? "uk" : "en"; value: "uk"; icon: "language"; label: "Українська" }
        }
    }
}

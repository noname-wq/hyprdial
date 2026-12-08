import QtQuick

// The centre of the dial: a plain disc, or a tsuba (sword guard).
Rectangle {
    id: hub
    required property var theme
    property string text
    readonly property bool tsuba: theme.samurai
    readonly property color gold: "#e0c38c"

    x: -width / 2
    y: -height / 2
    width: 2 * (theme.r1 - 4)
    height: width
    radius: width / 2
    color: theme.col("surface", "#121316")
    border { width: tsuba ? 2 : 1; color: tsuba ? gold : theme.col("outlineVariant", "#43474e") }

    Repeater {
        model: hub.tsuba ? 8 : 0
        Rectangle {
            required property int index
            readonly property real a: (index + 0.5) * Math.PI / 4
            x: hub.width / 2 + 30 * Math.cos(a) - 1.5
            y: hub.height / 2 + 30 * Math.sin(a) - 1.5
            width: 3; height: 3; radius: 1.5
            color: hub.gold
        }
    }
    Text {
        visible: hub.tsuba && !hub.text
        anchors.centerIn: parent
        text: "力"
        color: hub.gold
        font { family: hub.theme.kanjiFont; pixelSize: 30 }
    }
    Text {
        anchors.centerIn: parent
        width: parent.width - 10
        horizontalAlignment: Text.AlignHCenter
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 8
        maximumLineCount: 1
        font { family: hub.theme.font || Qt.application.font.family; pixelSize: 13; weight: Font.Medium }
        color: hub.theme.col("onSurface", "#e3e2e6")
        text: hub.text
    }
}

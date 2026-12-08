import QtQuick
import Quickshell
import Quickshell.Widgets

// An application icon when there is one, a Material symbol otherwise.
Item {
    id: glyph
    property string icon
    property string appIcon
    property color color
    property real size: 26
    readonly property string source: appIcon ? Quickshell.iconPath(appIcon, true) : ""
    width: size
    height: size

    IconImage {
        anchors.fill: parent
        visible: glyph.source !== ""
        source: glyph.source
    }
    Text {
        anchors.centerIn: parent
        visible: glyph.source === ""
        text: glyph.icon
        color: glyph.color
        font { family: "Material Symbols Rounded"; pixelSize: glyph.size }
    }
}

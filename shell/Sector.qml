import QtQuick
import QtQuick.Shapes

Item {
    id: sec
    required property var theme
    property real mid
    property real span
    property real inner
    property real outer
    property bool on
    property string icon
    property string appIcon
    property string kanji
    readonly property real gi: 2 / inner * 180 / Math.PI
    readonly property real go: 2 / outer * 180 / Math.PI
    readonly property real rad: (mid - 90) * Math.PI / 180
    readonly property real rm: (inner + outer) / 2

    Shape {
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: sec.on ? sec.theme.col("primary", "#a8c7fa") : sec.theme.col("surfaceContainer", "#1e2024")
            strokeColor: sec.theme.col("outlineVariant", "#43474e")
            strokeWidth: 1
            Behavior on fillColor { ColorAnimation { duration: 90 } }
            PathAngleArc {
                radiusX: sec.outer; radiusY: sec.outer
                startAngle: sec.mid - 90 - sec.span / 2 + sec.go
                sweepAngle: sec.span - 2 * sec.go
            }
            PathAngleArc {
                moveToStart: false
                radiusX: sec.inner; radiusY: sec.inner
                startAngle: sec.mid - 90 + sec.span / 2 - sec.gi
                sweepAngle: -(sec.span - 2 * sec.gi)
            }
            PathLine {
                x: sec.outer * Math.cos((sec.mid - 90 - sec.span / 2 + sec.go) * Math.PI / 180)
                y: sec.outer * Math.sin((sec.mid - 90 - sec.span / 2 + sec.go) * Math.PI / 180)
            }
        }
    }
    Text {
        visible: sec.kanji
        x: sec.rm * Math.cos(sec.rad) - width / 2
        y: sec.rm * Math.sin(sec.rad) - height / 2
        text: sec.kanji
        color: glyph.color
        font { family: sec.theme.kanjiFont; pixelSize: 28 }
    }
    Glyph {
        id: glyph
        visible: !sec.kanji
        x: sec.rm * Math.cos(sec.rad) - width / 2
        y: sec.rm * Math.sin(sec.rad) - height / 2
        icon: sec.icon
        appIcon: sec.appIcon
        color: sec.on ? sec.theme.col("onPrimary", "#062e6f") : sec.theme.col("onSurface", "#e3e2e6")
    }
}

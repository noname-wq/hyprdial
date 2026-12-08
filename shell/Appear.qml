import QtQuick
import QtQuick.Shapes

// Plays one of the opening animations on whatever is placed inside.
Item {
    id: box
    property string style: "zoom"
    property int duration: 180
    default property alias content: pivot.data

    readonly property var from: ({
        fade:   { scale: 1,   turn: 0,    shift: 0,  ease: Easing.OutCubic },
        zoom:   { scale: 0.7, turn: 0,    shift: 0,  ease: Easing.OutCubic },
        bounce: { scale: 0.4, turn: 0,    shift: 0,  ease: Easing.OutBack },
        spin:   { scale: 0.5, turn: -120, shift: 0,  ease: Easing.OutCubic },
        slide:  { scale: 1,   turn: 0,    shift: 60, ease: Easing.OutCubic }
    })[style] || { scale: 1, turn: 0, shift: 0, ease: Easing.Linear }

    // The two sword animations need twice the time to read.
    readonly property int long: duration * 2
    readonly property real reach: 170

    function play() {
        for (const a of [simple, iai, shuriken]) a.stop()
        inner.scale = 1; inner.rotation = 0; inner.y = -reach; inner.opacity = 1
        blades.scale = 1; blades.rotation = 0; blades.opacity = 1
        cut.visible = false
        if (style === "iai") iai.start()
        else if (style === "shuriken") shuriken.start()
        else if (style !== "none") simple.start()
    }

    Item {
        id: blades
        visible: box.style === "shuriken"
        Rectangle { x: -40; y: -40; width: 80; height: 80; radius: 40; color: "#d8d4d2" }
        Repeater {
            model: 4
            Shape {
                required property int index
                transformOrigin: Item.TopLeft
                rotation: index * 90 + 45
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: "#d8d4d2"
                    strokeColor: "#8d8986"
                    strokeWidth: 1
                    startX: -24; startY: -30
                    PathLine { x: -20; y: -92 }
                    PathLine { x: 8; y: -142 }
                    PathLine { x: 18; y: -84 }
                    PathLine { x: 24; y: -30 }
                    PathLine { x: -24; y: -30 }
                }
            }
        }
    }

    // Sized, so that it can also be drawn through a texture.
    Item {
        id: inner
        x: -box.reach; y: -box.reach
        width: 2 * box.reach; height: 2 * box.reach
        Item { id: pivot; x: box.reach; y: box.reach }
    }

    // Iai: the menu in two halves, sliding together along the cut.
    Item {
        id: cut
        property real gap: 0
        property real fade: 1
        visible: false
        rotation: -31

        Repeater {
            model: [-1, 1]
            Item {
                id: half
                required property int modelData
                x: -box.reach - 70 - modelData * cut.gap
                y: modelData < 0 ? -box.reach : 0
                width: 2 * box.reach + 140
                height: box.reach
                clip: true
                opacity: cut.fade
                Item {
                    x: box.reach + 70
                    y: half.modelData < 0 ? box.reach : 0
                    rotation: 31
                    ShaderEffectSource {
                        x: -box.reach; y: -box.reach
                        width: 2 * box.reach; height: 2 * box.reach
                        sourceItem: cut.visible ? inner : null
                        hideSource: cut.visible
                        smooth: true
                    }
                }
            }
        }
        Item {
            id: slash
            x: -box.reach - 20
            width: 2 * box.reach + 40
            transform: Scale { id: sweep }
            Shape {
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: "white"
                    strokeWidth: -1
                    PathQuad { x: slash.width; y: 0; controlX: slash.width / 2; controlY: -7 }
                    PathQuad { x: 0; y: 0; controlX: slash.width / 2; controlY: 7 }
                }
            }
        }
    }

    ParallelAnimation {
        id: simple
        NumberAnimation { target: inner; property: "scale"; from: box.from.scale; to: 1; duration: box.duration; easing.type: box.from.ease }
        NumberAnimation { target: inner; property: "rotation"; from: box.from.turn; to: 0; duration: box.duration; easing.type: Easing.OutCubic }
        NumberAnimation { target: inner; property: "y"; from: box.from.shift - box.reach; to: -box.reach; duration: box.duration; easing.type: Easing.OutCubic }
        NumberAnimation { target: inner; property: "opacity"; from: 0; to: 1; duration: box.duration * 0.6 }
    }

    SequentialAnimation {
        id: iai
        ScriptAction { script: { cut.gap = 64; cut.fade = 0; sweep.xScale = 0; slash.opacity = 1; cut.visible = true } }
        NumberAnimation { target: sweep; property: "xScale"; to: 1; duration: box.long * 0.25; easing.type: Easing.OutQuad }
        ParallelAnimation {
            NumberAnimation { target: cut; property: "fade"; to: 1; duration: box.long * 0.3 }
            NumberAnimation { target: cut; property: "gap"; to: 0; duration: box.long * 0.75; easing.type: Easing.OutQuart }
            NumberAnimation { target: slash; property: "opacity"; to: 0; duration: box.long * 0.6 }
        }
        ScriptAction { script: cut.visible = false }
    }

    ParallelAnimation {
        id: shuriken
        NumberAnimation { target: blades; property: "rotation"; from: -720; to: 0; duration: box.long; easing.type: Easing.OutCubic }
        NumberAnimation { target: blades; property: "scale"; from: 0.2; to: 1; duration: box.long * 0.8; easing.type: Easing.OutCubic }
        NumberAnimation { target: blades; property: "opacity"; from: 0; to: 1; duration: box.long * 0.2 }
        NumberAnimation { target: inner; property: "scale"; from: 0.2; to: 1; duration: box.long * 0.8; easing.type: Easing.OutCubic }
        NumberAnimation { target: inner; property: "opacity"; from: 0; to: 1; duration: box.long * 0.7; easing.type: Easing.InQuad }
    }
}

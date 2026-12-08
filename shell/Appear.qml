import QtQuick

// Plays one of the opening animations on whatever is placed inside.
Item {
    id: box
    property string style: "zoom"
    property int duration: 180
    default property alias content: inner.data

    readonly property var from: ({
        fade:   { scale: 1,   turn: 0,    shift: 0,  ease: Easing.OutCubic },
        zoom:   { scale: 0.7, turn: 0,    shift: 0,  ease: Easing.OutCubic },
        bounce: { scale: 0.4, turn: 0,    shift: 0,  ease: Easing.OutBack },
        spin:   { scale: 0.5, turn: -120, shift: 0,  ease: Easing.OutCubic },
        slide:  { scale: 1,   turn: 0,    shift: 60, ease: Easing.OutCubic }
    })[style] || null

    function play() {
        anim.stop()
        if (from) anim.start()
        else { inner.scale = 1; inner.rotation = 0; inner.y = 0; inner.opacity = 1 }
    }

    Item { id: inner }

    ParallelAnimation {
        id: anim
        NumberAnimation { target: inner; property: "scale"; from: box.from ? box.from.scale : 1; to: 1; duration: box.duration; easing.type: box.from ? box.from.ease : Easing.Linear }
        NumberAnimation { target: inner; property: "rotation"; from: box.from ? box.from.turn : 0; to: 0; duration: box.duration; easing.type: Easing.OutCubic }
        NumberAnimation { target: inner; property: "y"; from: box.from ? box.from.shift : 0; to: 0; duration: box.duration; easing.type: Easing.OutCubic }
        NumberAnimation { target: inner; property: "opacity"; from: 0; to: 1; duration: box.duration * 0.6 }
    }
}

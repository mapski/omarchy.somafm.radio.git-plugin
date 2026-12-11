import QtQuick

Item {
    id: root
    property alias text: label.text
    property alias font: label.font
    property alias color: label.color
    // Active only for a broadcast title in an open popup.
    required property bool active
    required property bool reduceMotion
    readonly property real overflow: Math.max(0, Math.ceil(label.implicitWidth - width))
    readonly property bool rtl: label.effectiveHorizontalAlignment === Text.AlignRight
    readonly property real beginning: root.rtl && root.active && !root.reduceMotion ? -root.overflow : 0
    readonly property real ending: root.rtl ? 0 : -root.overflow
    implicitHeight: label.implicitHeight
    clip: true

    function resetScroll() {
        travel.stop()
        label.x = root.beginning
        if (root.active && root.visible && root.width > 0 && root.overflow > 0 && !root.reduceMotion)
            travel.start()
    }

    onTextChanged: Qt.callLater(root.resetScroll)
    onOverflowChanged: Qt.callLater(root.resetScroll)
    onRtlChanged: Qt.callLater(root.resetScroll)
    onActiveChanged: Qt.callLater(root.resetScroll)
    onVisibleChanged: Qt.callLater(root.resetScroll)
    onReduceMotionChanged: Qt.callLater(root.resetScroll)
    Component.onCompleted: Qt.callLater(root.resetScroll)

    Text {
        id: label
        objectName: "songText"
        textFormat: Text.PlainText
        width: root.active && !root.reduceMotion ? implicitWidth : root.width
        elide: root.active ? Text.ElideNone : Text.ElideRight
        wrapMode: root.active && root.reduceMotion ? Text.Wrap : Text.NoWrap
    }

    SequentialAnimation {
        id: travel
        loops: Animation.Infinite
        PauseAnimation { duration: 1100 }
        NumberAnimation {
            target: label
            property: "x"
            from: root.beginning
            to: root.ending
            // Scale the pace with the type so both displays read at a similar speed.
            duration: Math.max(250, Math.round(root.overflow * 1000 / Math.max(24, label.font.pixelSize * 1.8)))
            easing.type: Easing.Linear
        }
        PauseAnimation { duration: 1300 }
        PropertyAction { target: label; property: "x"; value: root.beginning }
    }
}

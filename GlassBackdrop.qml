import QtQuick

// The fill binding belongs only to the supplied card. Disabling it restores
// the original live theme binding, including changes made while Glass was on.
Rectangle {
    id: root
    required property Rectangle surface
    required property color base
    required property color accent
    required property color foreground
    required property string finish
    required property real intensity
    readonly property bool glass: root.finish === "glass"
    readonly property bool blurEnabled: root.glass && root.surface !== null
    readonly property real strength: Math.min(1, Math.max(0, root.intensity))

    Binding {
        target: root.surface
        property: "color"
        when: root.blurEnabled
        // The compositor owns the blur kernel. Increase the visible amount
        // of backdrop without fading any of the text or controls.
        value: Qt.alpha(root.base, .76 - .26 * root.strength)
    }

    color: root.finish === "solid" ? Qt.alpha(root.base, 1)
        : root.glass ? Qt.alpha(root.accent, .025 + root.strength * .09) : "transparent"
    border.width: root.glass ? 1 : 0
    border.color: Qt.alpha(root.foreground, .08 + root.strength * .13)
}

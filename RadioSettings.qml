pragma ComponentBehavior: Bound
import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "Model.js" as Model

Column {
    id: root
    required property var preferences
    required property var players
    required property var stations
    required property var playback
    required property var tr
    required property string finish
    required property bool blurAvailable
    required property bool managed
    required property int controlHeight
    readonly property var popupColors: Commons.Color.popups
    readonly property color ink: root.popupColors.text
    readonly property var typeScale: Commons.Style.font
    readonly property var startupOptions: [{value:"last", label:tr.t("lastChannel")}].concat(stations)
    readonly property var startup: Model.pick(startupOptions, preferences.startup, "last")
    readonly property var playerOptions: [{value:"auto", label:tr.t("autoPlayer")}].concat(players)
    readonly property var defaultApp: Model.pick(playerOptions, preferences.player, "auto")
    readonly property bool mpvControls: managed || !!playback?.currentUrl
    readonly property int tint: glassSlider.dragging ? Math.round(glassSlider.liveValue) : Model.percent(preferences.tint, 45)
    property bool confirming: false
    signal back()
    signal choice(string key, var value)
    spacing: Commons.Style.space(6)

    onVisibleChanged: if (!visible) {
        confirming = false
        surface.close()
        player.close()
        startupMenu.close()
        buffer.close()
    }
    component Caption: Text {
        textFormat: Text.PlainText
        color: root.ink
        font.family: root.typeScale.family
        font.pixelSize: root.typeScale.bodySmall
        wrapMode: Text.Wrap
    }
    component Section: Caption {
        width: root.width
        font.bold: true
        color: Commons.Color.accent
        topPadding: Commons.Style.space(4)
    }
    component Setting: Ui.Toggle {
        required property string preference
        width: root.width
        height: Math.max(root.controlHeight + Commons.Style.space(7), titleSize + Commons.Style.space(18))
        titleSize: root.typeScale.bodySmall
        checked: root.preferences[preference] !== false
        foreground: root.ink
        onClicked: root.choice(preference, !checked)
    }
    component Level: Ui.PanelSlider {
        width: root.width
        minimum: 0
        maximum: 100
        step: 5
        integer: true
        trackColor: Qt.alpha(root.ink, .22)
        fillColor: Commons.Color.accent
        knobColor: root.ink
        activeFocusOnTab: true
        Accessible.role: Accessible.Slider
        Keys.onLeftPressed: released(Math.max(0, value - step))
        Keys.onRightPressed: released(Math.min(100, value + step))
        Rectangle {
            visible: parent.activeFocus
            anchors.fill: parent
            color: "transparent"
            border.width: 1
            border.color: Commons.Color.accent
            radius: Commons.Style.cornerRadius
        }
    }

    Item {
        width: root.width
        height: backButton.implicitHeight
        Ui.Button {
            id: backButton
            text: root.tr.t("back")
            iconText: Commons.I18n.rightToLeft ? "→" : "←"
            foreground: root.ink
            focusable: true
            onClicked: root.back()
        }
        Caption {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            font.bold: true
            text: root.tr.t("settingsTitle")
        }
    }
    Section { text: root.tr.t("appearance") }
    Ui.Dropdown {
        id: surface
        width: root.width
        rowHeight: root.controlHeight
        label: root.tr.t("finish")
        options: ["theme", "glass", "solid"].map(k => ({value:k, label:root.tr.t(k)}))
        value: root.finish
        onChanged: v => { root.choice("finish", v); value = Qt.binding(() => root.finish) }
    }
    Caption {
        visible: glassSlider.visible
        text: root.tr.t("tint").arg(Commons.I18n.formatNumber(root.tint))
    }
    Level {
        id: glassSlider
        visible: root.finish === "glass"
        Accessible.name: root.tr.t("glass")
        value: Model.percent(root.preferences.tint, 45)
        onReleased: v => root.choice("tint", Math.round(v))
    }
    Caption {
        visible: glassSlider.visible && !root.blurAvailable
        width: root.width
        text: root.tr.t("tintOnly")
        font.pixelSize: root.typeScale.caption
        opacity: .82
    }
    Setting { label: root.tr.t("details"); preference: "details" }
    Setting { label: root.tr.t("scrollTitles"); preference: "scrollTitles" }

    Section { text: root.tr.t("playback") }
    Ui.SearchableDropdown {
        id: startupMenu
        width: root.width
        rowHeight: root.controlHeight
        label: root.tr.t("startup")
        options: root.startupOptions
        value: root.startup.value
        triggerLabel: root.startup.label
        placeholderText: root.tr.t("search")
        emptyText: root.tr.t("empty")
        onChanged: v => { root.choice("startup", v); value = Qt.binding(() => root.startup.value) }
    }
    Ui.Dropdown {
        id: player
        width: root.width
        rowHeight: root.controlHeight
        label: root.tr.t("preferred")
        options: root.playerOptions
        value: root.defaultApp.value
        onChanged: v => { root.choice("player", v); value = Qt.binding(() => root.defaultApp.value) }
    }
    Setting { label: root.tr.t("perStation"); preference: "perStation" }
    Section { text: "mpv"; visible: root.mpvControls }
    Caption {
        visible: root.mpvControls
        text: root.tr.t("volume").arg(Commons.I18n.formatNumber(Math.round(volume.liveValue)))
    }
    Level {
        id: volume
        visible: root.mpvControls
        Accessible.name: root.tr.t("radioVolume")
        value: Model.percent(root.preferences.volume, 100)
        onMoved: v => root.playback?.setVolume(v)
        onReleased: v => root.choice("volume", Math.round(v))
    }
    Ui.Dropdown {
        id: buffer
        visible: root.mpvControls
        width: root.width
        rowHeight: root.controlHeight
        label: root.tr.t("buffer")
        options: [1, 3, 6].map(n => ({value:String(n),label:root.tr.t("seconds").arg(Commons.I18n.formatNumber(n))}))
        readonly property string chosen: String(Model.waitSeconds(root.preferences.buffer))
        value: buffer.chosen
        onChanged: v => { root.choice("buffer", Number(v)); value = Qt.binding(() => buffer.chosen) }
    }
    Setting {
        visible: root.mpvControls
        preference: "retry"
        label: root.tr.t("retry")
    }
    Caption {
        visible: root.mpvControls && !!root.playback?.currentUrl && root.preferences.details !== false
        width: root.width
        readonly property var snapshot: root.playback?.reading
        text: [snapshot?.details,
               snapshot?.cache != null ? root.tr.t("cache").arg(Commons.I18n.formatNumber(snapshot.cache, 1)) : "",
               root.playback?.reconnecting ? root.tr.t("retrying") : ""].filter(Boolean).join(" · ")
        font.pixelSize: root.typeScale.caption
    }
    Ui.Button {
        width: root.width
        foreground: root.ink
        text: root.tr.t(root.confirming ? "confirmReset" : "reset")
        focusable: true
        onClicked: {
            if (!root.confirming) { root.confirming = true; return }
            root.choice("reset", true)
            root.back()
        }
    }
}

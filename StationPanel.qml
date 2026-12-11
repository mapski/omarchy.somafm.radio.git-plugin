pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io
import qs.Ui as Ui
import qs.Commons as Commons
import "Model.js" as Model

Ui.KeyboardPanel {
    id: root
    property var preferences: ({})
    signal preference(string key, string value)
    readonly property string script: decodeURIComponent(String(Qt.resolvedUrl("bin/radio.py")).replace(/^file:\/\//, ""))
    readonly property Commons.Translations tr: Commons.Translations { directory: Qt.resolvedUrl("i18n") }
    // Omarchy exposes its theme groups as QtObjects with runtime-defined roles.
    readonly property var popupPalette: Commons.Color.popups
    readonly property var typeScale: Commons.Style.font
    readonly property color fg: root.popupPalette.text
    readonly property color accent: Commons.Color.accent
    readonly property string design: Model.look(root.preferences.display)
    property var stations: []
    property var installed: []
    property bool checkedPlayers: false
    property string networkState: ""
    property string actionState: ""
    readonly property var fallbackStation: ({value:"groovesalad2", label:"Groove Salad 2", editions:[]})
    readonly property var station: Model.pick(root.stations, root.preferences.channel, "groovesalad2") || root.fallbackStation
    readonly property var players: [{value:"web", label:root.tr.t("legacy")}].concat(root.installed)
    readonly property string playerId: Model.player(root.installed, root.preferences.player || "")
    readonly property var player: Model.pick(root.players, root.playerId, "web")
    readonly property var facade: root.bar
    readonly property var playback: root.facade?.shell?.serviceFor("io.github.mapski.somafm-radio") ?? null
    readonly property bool managed: root.playerId === "mpv.desktop" || root.playerId === "mpv-cli"
    readonly property bool sameStream: root.managed && !!root.edition && root.playback?.currentUrl === root.edition.url
    readonly property bool web: root.playerId === "web"
    readonly property var editions: root.station.editions.map(e => ({
        value:e.value, label:root.tr.t("edition").arg(root.tr.t(e.level)).arg(e.codec), url:e.url
    }))
    readonly property var edition: Model.pick(root.editions, root.preferences.quality, "mp3-highest")
    readonly property string notice: root.actionState ? root.tr.t(root.actionState)
        : root.managed && root.playback?.failed ? root.tr.t("playFailed")
        : root.networkState ? root.tr.t(root.networkState)
        : root.checkedPlayers && root.preferences.player && root.preferences.player !== root.playerId
            ? root.tr.t("savedPlayerMissing").arg(root.player.label) : ""
    focusTarget: scroll
    contentWidth: root.fittedContentWidth(Commons.Style.space(360))
    contentHeight: root.fittedContentHeight(form.implicitHeight)
    property bool ready: false
    function reload(force: bool) {
        if (!directoryJob.running) directoryJob.exec(["python3", root.script, force ? "refresh" : "directory"])
        if (!appsJob.running) appsJob.exec(["python3", root.script, "players"])
    }
    function setChoice(key: string, value: string) {
        root.actionState = ""
        root.preference(key, value)
    }
    function handoff() {
        if (!root.checkedPlayers || opener.running || (!root.web && !root.edition)) return
        if (root.managed) {
            if (!root.playback) { root.actionState = "openFailed"; return }
            root.actionState = ""
            if (root.sameStream) root.playback.stop()
            else root.playback.play(root.playerId, root.station.value, root.edition.url)
            return
        }
        root.actionState = "opening"
        opener.exec(["python3", root.script, "open", root.playerId, root.station.value,
                     root.web ? "" : root.edition.url])
    }
    Component.onCompleted: {
        root.ready = true
        if (root.open) root.reload(false)
    }
    onOpenChanged: {
        if (root.open && root.ready) {
            root.actionState = ""
            root.reload(false)
        } else if (!root.open && root.ready) {
            channel.close()
            playerMenu.close()
            quality.close()
        }
    }
    readonly property Process directoryJob: Process {
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                try {
                    const result = JSON.parse(text)
                    if (!result.stations?.length) throw new Error("empty")
                    root.stations = result.stations
                    root.networkState = result.source === "offline" ? "offline" : ""
                } catch (_) { root.networkState = root.stations.length ? "offline" : "failed" }
            }
        }
        onExited: code => { if (code !== 0) root.networkState = root.stations.length ? "offline" : "failed" }
    }
    readonly property Process appsJob: Process {
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                try { root.installed = JSON.parse(text) }
                catch (_) { root.actionState = "appFailed" }
                root.checkedPlayers = true
            }
        }
        onExited: code => {
            root.checkedPlayers = true
            if (code !== 0) root.actionState = "appFailed"
        }
    }
    readonly property Process opener: Process {
        onExited: code => {
            root.actionState = code === 0 ? "" : "openFailed"
            if (code === 0) {
                root.playback?.stop()
                root.close()
            }
        }
    }

    Flickable {
        id: scroll
        anchors.fill: parent
        clip: true
        contentHeight: form.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        Keys.onEscapePressed: root.close()
        Keys.onPressed: event => {
            if (channel.enabled && (event.key === Qt.Key_Slash || (event.key === Qt.Key_F && (event.modifiers & Qt.ControlModifier)))) {
                channel.open()
                event.accepted = true
            }
        }
        focus: true
        Column {
            id: form
            width: scroll.width
            spacing: Commons.Style.space(8)

            Rectangle {
                id: header
                width: form.width
                height: Commons.Style.space(root.design === "tuner" ? 94 : root.design === "sleeve" ? 80 : 58)
                radius: Commons.Style.cornerRadius
                color: Qt.tint(root.popupPalette.background, Qt.alpha(root.accent, .09))
                Row {
                    id: heroRow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: Commons.Style.space(12)
                    anchors.rightMargin: anchors.leftMargin
                    anchors.top: parent.top
                    anchors.topMargin: root.design === "tuner" ? Commons.Style.space(9) : (header.height - height) / 2
                    spacing: Commons.Style.space(12)
                    RadioArt {
                        id: iconArt
                        visible: root.design !== "tuner"
                        design: root.design
                        station: root.station.value
                        anchors.verticalCenter: parent.verticalCenter
                        width: Commons.Style.space(root.design === "sleeve" ? 63 : 44)
                        height: Commons.Style.space(root.design === "sleeve" ? 63 : 30)
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: heroRow.width - (iconArt.visible ? iconArt.width + heroRow.spacing : 0)
                        spacing: Commons.Style.space(3)
                        Text {
                            textFormat: Text.PlainText
                            text: "SOMAFM"
                            color: root.fg
                            opacity: .78
                            font.family: root.typeScale.family
                            font.pixelSize: root.typeScale.caption
                            font.letterSpacing: Commons.Style.space(2)
                            font.bold: true
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            text: root.station.label
                            font.family: root.typeScale.family
                            font.pixelSize: root.design === "compact" ? root.typeScale.heading : root.typeScale.display
                            font.bold: true
                            color: root.fg
                        }
                    }
                }
                RadioArt {
                    visible: root.design === "tuner"
                    design: "tuner"
                    station: root.station.value
                    anchors.left: heroRow.left
                    anchors.right: heroRow.right
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Commons.Style.space(8)
                    height: Commons.Style.space(24)
                }
            }

            Ui.SearchableDropdown {
                id: channel
                width: form.width
                label: root.tr.t("channel")
                options: root.stations
                value: root.station.value
                triggerLabel: root.station.label
                placeholderText: root.tr.t("search")
                emptyText: root.tr.t("empty")
                enabled: root.stations.length > 0
                onChanged: v => { root.setChoice("channel",v); channel.value = Qt.binding(() => root.station.value) }
            }
            Row {
                id: choices
                width: form.width
                spacing: Commons.Style.space(8)
                Ui.Dropdown {
                    id: playerMenu
                    width: Math.floor((choices.width - choices.spacing)*.53)
                    label: root.tr.t("player")
                    options: root.players
                    value: root.playerId
                    onChanged: v => { root.setChoice("player",v); playerMenu.value = Qt.binding(() => root.playerId) }
                }
                Ui.Dropdown {
                    id: quality
                    width: choices.width - playerMenu.width - choices.spacing
                    label: root.tr.t("quality")
                    readonly property var unavailable: [{value:"auto", label:root.tr.t(root.web ? "webQuality" : "noQuality")}]
                    options: root.web || !root.edition ? quality.unavailable : root.editions
                    readonly property string chosen: root.web || !root.edition ? "auto" : root.edition.value
                    value: quality.chosen
                    enabled: !root.web && !!root.edition
                    opacity: enabled ? 1 : .78
                    onChanged: v => { root.setChoice("quality",v); quality.value = Qt.binding(() => quality.chosen) }
                }
            }

            Ui.Button {
                width: form.width
                height: Math.max(implicitHeight, Commons.Style.space(32))
                selected: true
                bordered: true
                focusable: true
                foreground: root.fg
                enabled: root.checkedPlayers && !root.opener.running && (!root.managed || !!root.playback) && (root.web || !!root.edition)
                opacity: enabled ? 1 : .55
                iconText: root.sameStream ? "■" : root.web ? "↗" : "▶"
                text: root.tr.t(root.sameStream ? "stopRadio" : root.managed ? "playRadio" : root.web ? "openWeb" : "openLocal")
                onClicked: root.handoff()
            }
            Ui.Button {
                visible: !!root.playback?.currentUrl && !root.sameStream
                width: form.width
                focusable: true
                foreground: root.fg
                text: root.tr.t("stopRadio")
                iconText: "■"
                onClicked: root.playback.stop()
            }
            Text {
                width: form.width
                visible: text.length > 0
                textFormat: Text.PlainText
                text: root.notice || (root.directoryJob.running && !root.stations.length ? root.tr.t("loading") : "")
                wrapMode: Text.Wrap
                color: root.fg
                font.family: root.typeScale.family
                font.pixelSize: root.typeScale.bodySmall
            }
            Rectangle { width: form.width; height: 1; color: Qt.alpha(root.fg,.17) }
            Item {
                width: form.width
                height: Math.max(looks.implicitHeight, refreshButton.implicitHeight)
                Row {
                    id: looks
                    spacing: Commons.Style.space(2)
                    anchors.verticalCenter: parent.verticalCenter
                    Repeater {
                    model: ["compact", "tuner", "sleeve"]
                    delegate: Ui.Button {
                        required property string modelData
                        text: root.tr.t(modelData)
                        selected: root.design === modelData
                        focusable: true
                        fontSize: root.typeScale.bodySmall
                        foreground: root.fg
                        horizontalPadding: Commons.Style.space(7)
                        onClicked: root.setChoice("display", modelData)
                    }
                }
                }
                Ui.Button {
                    id: refreshButton
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.tr.t("refresh")
                    iconText: "↻"
                    fontSize: root.typeScale.bodySmall
                    foreground: root.fg
                    focusable: true
                    enabled: !root.directoryJob.running
                    onClicked: { root.actionState = ""; root.reload(true) }
                }
            }
        }
    }
}

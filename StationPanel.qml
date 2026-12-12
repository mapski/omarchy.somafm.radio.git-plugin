pragma ComponentBehavior: Bound
import QtQuick
import Quickshell as QS
import Quickshell.Wayland as Wayland
import Quickshell.Io
import qs.Ui as Ui
import qs.Commons as Commons
import "Model.js" as Model

Ui.KeyboardPanel {
    id: root
    property var preferences: ({})
    signal preference(string key, var value)
    readonly property string script: decodeURIComponent(String(Qt.resolvedUrl("bin/radio.py")).replace(/^file:\/\//, ""))
    readonly property Commons.Translations tr: Commons.Translations { directory: Qt.resolvedUrl("i18n") }
    // Omarchy exposes its theme groups as QtObjects with runtime-defined roles.
    readonly property var popupPalette: Commons.Color.popups
    readonly property var typeScale: Commons.Style.font
    readonly property color fg: root.popupPalette.text
    readonly property color accent: Commons.Color.accent
    readonly property string design: Model.look(root.preferences.display)
    property bool configuring: false
    readonly property bool wrapTitles: Commons.Style.reduceMotion || root.preferences.scrollTitles === false
    readonly property string finish: ["glass", "solid"].includes(root.preferences.finish) ? root.preferences.finish : "theme"
    readonly property bool glass: root.finish === "glass"
    readonly property real intensity: settingsPage.tint / 100
    // KeyboardPanel 4.6.1 places our children in an Item inside its own
    // BorderSurface. Check both the type and window before changing a fill.
    // If the component layout changes, keep the tint and skip native blur.
    readonly property Ui.BorderSurface radioCard: {
        const surface = wash.parent?.parent as Ui.BorderSurface
        return surface && surface.QS.QsWindow.window === root ? surface : null
    }
    // The card is a direct child of the layer surface. Use its actual
    // allocation, since sampling its opening Scale can freeze blur at 97%.
    readonly property QS.Region cardRegion: QS.Region {
        x: Math.round(root.radioCard?.x ?? 0)
        y: Math.round(root.radioCard?.y ?? 0)
        width: Math.round(root.radioCard?.width ?? 0)
        height: Math.round(root.radioCard?.height ?? 0)
        radius: Commons.Style.cornerRadius
    }
    Wayland.BackgroundEffect.blurRegion: root.open && wash.blurEnabled
        && root.cardRegion.width > 0 && root.cardRegion.height > 0 ? root.cardRegion : null
    property var stations: []
    property var installed: []
    property bool checkedPlayers: false
    property string networkState: ""
    property string actionState: ""
    readonly property var fallbackStation: ({value:"groovesalad2", label:"Groove Salad 2", editions:[]})
    readonly property string selectedStation: root.playback?.chosenStation ||
        (root.preferences.startup && root.preferences.startup !== "last" ? root.preferences.startup : root.preferences.channel || "groovesalad2")
    readonly property var station: Model.pick(root.stations, root.selectedStation, "groovesalad2") || root.fallbackStation
    readonly property var players: [{value:"web", label:root.tr.t("legacy")}].concat(root.installed)
    readonly property string playerId: Model.player(root.installed, root.preferences.player || "")
    readonly property var player: Model.pick(root.players, root.playerId, "web")
    required property var playback
    readonly property bool compact: root.design === "compact"
    readonly property bool listening: !!root.playback?.currentUrl
    readonly property var reading: root.playback?.reading ?? null
    readonly property string broadcastName: root.listening ? root.playback.stationLabel : root.station.label
    readonly property string streamStatus: root.playback?.reconnecting ? root.tr.t("retrying")
        : root.reading?.buffering ? root.tr.t("buffering")
        : root.reading?.details ? root.tr.t("onAir") : root.tr.t("connecting")
    readonly property var spacingScale: Commons.Style.spacing
    readonly property int controlHeight: root.compact ? Math.max(root.typeScale.body + Commons.Style.space(8),
        root.spacingScale.controlHeight - Commons.Style.space(5)) : root.spacingScale.controlHeight
    readonly property bool managed: root.playerId === "mpv.desktop" || root.playerId === "mpv-cli"
    readonly property bool sameStream: root.managed && !!root.edition && root.playback?.currentUrl === root.edition.url
    readonly property bool web: root.playerId === "web"
    readonly property var editions: root.station.editions.map(e => {
        const titles = {"aac-highest":"aac", "mp3-highest":"mp3", "aacp-high":"balanced", "aacp-low":"saver"}
        const title = titles[e.value]
        return {value:e.value, label:title ? root.tr.t(title) : root.tr.t("edition").arg(root.tr.t(e.level)).arg(e.codec), url:e.url}
    })
    readonly property var edition: Model.edition(root.editions, root.preferences, root.station.value)
    readonly property string notice: root.actionState ? root.tr.t(root.actionState)
        : root.managed && root.playback?.failed ? root.tr.t("playFailed")
        : root.networkState ? root.tr.t(root.networkState)
        : root.checkedPlayers && root.preferences.player && root.preferences.player !== "auto" && root.preferences.player !== root.playerId
            ? root.tr.t("savedPlayerMissing").arg(root.player.label) : ""
    focusTarget: scroll
    padding: root.compact ? Commons.Style.space(8) : root.spacingScale.popupPadding
    contentWidth: root.fittedContentWidth(Commons.Style.space(root.compact ? 324 : 390))
    contentHeight: root.fittedContentHeight(scroll.contentHeight)
    property bool ready: false
    function reload(force: bool) {
        if (!directoryJob.running) directoryJob.exec(["python3", root.script, force ? "refresh" : "directory"])
        if (!appsJob.running) appsJob.exec(["python3", root.script, "players"])
    }
    function setChoice(key: string, value: var) {
        root.actionState = ""
        if (key === "quality" && root.preferences.perStation !== false) {
            const choicesByStation = Object.assign({}, root.preferences.stationQualities || {})
            choicesByStation[root.station.value] = value
            root.preference("stationQualities", choicesByStation)
            return
        }
        if (key === "channel" && root.playback) root.playback.chosenStation = value
        if (key === "volume") root.playback?.setVolume(value)
        if (key === "buffer") root.playback?.setBuffer(value)
        if (key === "retry") root.playback?.setRetry(value)
        if (key === "reset" && root.playback) {
            root.playback.stop()
            root.playback.chosenStation = ""
        }
        root.preference(key, value)
    }
    function switchPage(settings: bool) {
        root.configuring = settings
        scroll.contentY = 0
        scroll.forceActiveFocus()
    }
    function handoff() {
        if (!root.checkedPlayers || opener.running || (!root.web && !root.edition)) return
        if (root.managed) {
            if (!root.playback) { root.actionState = "openFailed"; return }
            root.actionState = ""
            if (root.sameStream) root.playback.stop()
            else root.playback.play(root.playerId, root.station.value, root.edition.url, root.station.label, root.preferences)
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
            root.configuring = false
            scroll.contentY = 0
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

    GlassBackdrop {
        id: wash
        anchors.fill: parent
        anchors.margins: -root.padding
        radius: Commons.Style.cornerRadius
        surface: root.radioCard
        base: root.popupPalette.background
        foreground: root.fg
        accent: root.accent
        finish: root.finish
        intensity: root.intensity
    }
    Flickable {
        id: scroll
        anchors.fill: parent
        clip: true
        contentHeight: root.configuring ? settingsPage.implicitHeight : form.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        Keys.onEscapePressed: { if (root.configuring) root.switchPage(false); else root.close() }
        Keys.onPressed: event => {
            if (!root.configuring && channel.enabled && (event.key === Qt.Key_Slash || (event.key === Qt.Key_F && (event.modifiers & Qt.ControlModifier)))) {
                channel.open()
                event.accepted = true
            }
        }
        focus: true
        RadioSettings {
            id: settingsPage
            visible: root.configuring
            width: scroll.width
            preferences: root.preferences
            players: root.players
            stations: root.stations
            playback: root.playback
            tr: root.tr
            finish: root.finish
            blurAvailable: !!root.radioCard
            managed: root.managed
            controlHeight: root.controlHeight
            onChoice: (key, value) => root.setChoice(key, value)
            onBack: root.switchPage(false)
        }
        Column {
            id: form
            visible: !root.configuring
            width: scroll.width
            spacing: Commons.Style.space(root.compact ? 4 : 8)

            Rectangle {
                id: header
                width: form.width
                height: Math.max(Commons.Style.space(root.compact ? (root.listening ? 49 : 40) : 94),
                    heroRow.implicitHeight + Commons.Style.space(root.compact ? 6 : (root.listening ? (root.wrapTitles ? 30 : 27) : 36)))
                radius: Commons.Style.cornerRadius
                color: root.finish === "solid" ? Qt.alpha(root.popupPalette.background, 1) : Qt.alpha(root.accent, .09)
                border.width: root.finish === "theme" ? 0 : 1
                border.color: Qt.alpha(root.accent, .35)
                gradient: root.glass ? sheen : null
                Gradient {
                    id: sheen
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.alpha(root.accent, .06 + root.intensity * .22) }
                    GradientStop { position: 1; color: Qt.alpha(root.fg, .035 + root.intensity * .045) }
                }
                Row {
                    id: heroRow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: Commons.Style.space(root.compact ? 8 : 12)
                    anchors.rightMargin: anchors.leftMargin
                    anchors.top: parent.top
                    anchors.topMargin: root.design === "tuner" ? Commons.Style.space(9) : (header.height - height) / 2
                    spacing: Commons.Style.space(root.compact ? 7 : 12)
                    RadioArt {
                        id: iconArt
                        visible: root.design !== "tuner"
                        design: root.design
                        station: root.playback?.request?.station || root.station.value
                        anchors.verticalCenter: parent.verticalCenter
                        width: Commons.Style.space(26)
                        height: Commons.Style.space(19)
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: heroRow.width - (iconArt.visible ? iconArt.width + heroRow.spacing : 0)
                        spacing: Commons.Style.space(root.compact ? 0 : 3)
                        Text {
                            textFormat: Text.PlainText
                            width: parent.width
                            elide: Text.ElideRight
                            text: !root.listening ? "SOMAFM" : root.reading?.track
                                ? root.streamStatus + " · " + root.broadcastName : root.streamStatus
                            color: root.listening ? root.accent : root.fg
                            opacity: root.listening ? 1 : .78
                            font.family: root.typeScale.family
                            font.pixelSize: root.typeScale.caption
                            font.letterSpacing: root.listening ? 0 : Commons.Style.space(2)
                            font.bold: true
                        }
                        TrackTitle {
                            width: parent.width
                            active: root.open && !root.configuring && root.visible && root.listening && !!root.reading?.track
                            reduceMotion: root.wrapTitles
                            text: root.reading?.track || root.broadcastName
                            font.family: root.typeScale.family
                            font.pixelSize: root.compact ? root.typeScale.subtitle : root.typeScale.display
                            font.bold: true
                            color: root.fg
                        }
                        Text {
                            visible: root.preferences.details !== false && text !== ""
                            width: parent.width
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            text: root.reading?.details || ""
                            color: root.fg
                            opacity: .86
                            font.family: root.typeScale.family
                            font.pixelSize: root.compact ? root.typeScale.caption : root.typeScale.bodySmall
                        }
                    }
                }
                RadioArt {
                    visible: root.design === "tuner"
                    design: "tuner"
                    station: root.playback?.request?.station || root.station.value
                    anchors.left: heroRow.left
                    anchors.right: heroRow.right
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Commons.Style.space(8)
                    height: Commons.Style.space(root.listening ? 10 : 24)
                }
            }

            Ui.SearchableDropdown {
                id: channel
                rowHeight: root.controlHeight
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
                spacing: Commons.Style.space(root.compact ? 4 : 8)
                Ui.Dropdown {
                    id: playerMenu
                    rowHeight: root.controlHeight
                    width: Math.floor((choices.width - choices.spacing)*.44)
                    label: root.tr.t("player")
                    options: root.players
                    value: root.playerId
                    onChanged: v => { root.setChoice("player",v); playerMenu.value = Qt.binding(() => root.playerId) }
                }
                Ui.Dropdown {
                    id: quality
                    rowHeight: root.controlHeight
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
                height: Math.max(implicitHeight, Commons.Style.space(root.compact ? 25 : 32))
                fontSize: root.compact ? root.typeScale.bodySmall : root.typeScale.body
                verticalPadding: root.compact ? Commons.Style.space(2) : root.spacingScale.controlPaddingY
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
                    model: ["compact", "tuner"]
                    delegate: Ui.Button {
                        required property string modelData
                        text: root.tr.t(modelData)
                        selected: root.design === modelData
                        focusable: true
                        fontSize: root.compact ? root.typeScale.caption : root.typeScale.bodySmall
                        foreground: root.fg
                        horizontalPadding: Commons.Style.space(7)
                        onClicked: root.setChoice("display", modelData)
                    }
                }
                }
                Ui.Button {
                    id: refreshButton
                    anchors.right: settingsButton.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: ""
                    Accessible.name: root.tr.t("refresh")
                    tooltipText: root.tr.t("refresh")
                    iconText: "↻"
                    fontSize: root.compact ? root.typeScale.caption : root.typeScale.bodySmall
                    foreground: root.fg
                    focusable: true
                    enabled: !root.directoryJob.running
                    onClicked: { root.actionState = ""; root.reload(true) }
                }
                Ui.Button {
                    id: settingsButton
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.tr.t("settings")
                    iconText: "⚙"
                    foreground: root.fg
                    fontSize: root.compact ? root.typeScale.caption : root.typeScale.bodySmall
                    horizontalPadding: Commons.Style.space(6)
                    focusable: true
                    onClicked: root.switchPage(true)
                }
            }
        }
    }
}

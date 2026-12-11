pragma ComponentBehavior: Bound
import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui

Ui.BarWidget {
    id: root
    moduleName: "io.github.mapski.somafm-radio"
    readonly property var facade: root.bar
    readonly property color barForeground: root.facade?.barForeground ?? Commons.Color.foreground
    readonly property bool locked: root.facade?.sessionLocked ?? false
    readonly property var playback: root.facade?.shell?.serviceFor(root.moduleName) ?? null
    readonly property var reading: root.playback?.reading ?? null
    property bool opened: false
    property bool activated: false

    function open() {
        if (!root.locked && !root.underFullscreen) {
            root.activated = true
            root.opened = true
        }
    }
    function close() { root.opened = false }
    function togglePanel() { if (root.opened) root.close(); else root.open() }
    function remember(key: string, value: string) {
        const entry = Object.assign({}, root.settings)
        entry.id = root.moduleName
        entry[key] = value
        root.settings = entry
        root.facade?.shell?.updateEntryInline(root.moduleName, entry)
    }

    onLockedChanged: if (root.locked) root.close()
    onUnderFullscreenChanged: if (root.underFullscreen) root.close()
    implicitWidth: root.vertical ? root.barSize : button.implicitWidth
    implicitHeight: root.vertical ? button.implicitHeight : root.barSize

    Ui.BarIconButton {
        id: button
        x: root.vertical || root.fixedEdge === "center" ? (root.width - width) / 2
            : root.fixedEdge === "end" ? root.width - width : 0
        y: (root.height - height) / 2
        bar: root.bar
        foreground: root.barForeground
        text: "󰐻"
        labelText: !root.vertical && !root.locked ? (root.reading?.bitrate || "") : ""
        tooltipText: !root.locked && root.playback?.currentUrl
            ? [root.playback.stationLabel, root.reading?.track, root.reading?.details].filter(Boolean).join("\n")
            : "SomaFM"
        onPressed: root.togglePanel()
    }

    Loader {
        active: root.activated
        sourceComponent: Component {
            StationPanel {
                anchorItem: button
                bar: root.bar
                owner: root
                open: root.opened
                preferences: root.settings
                playback: root.playback
                onPreference: (key, value) => root.remember(key, value)
            }
        }
    }
}

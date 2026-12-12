import QtQuick
import Quickshell.Io
import "Model.js" as Model

// One service for every monitor. Keep the requested station during a
// reconnect so Stop always cancels the pending retry as well as the player.
Item {
    id: root
    readonly property string helper: decodeURIComponent(String(Qt.resolvedUrl("bin/radio.py")).replace(/^file:\/\//, ""))
    property string chosenStation: ""
    property var request: null
    readonly property string currentUrl: request?.url || ""
    readonly property string stationLabel: request?.label || ""
    readonly property bool reconnecting: retry.running
    property var reading: null
    property bool failed: false
    property bool busy: false
    property bool replacing: false
    property int failures: 0
    property bool autoRetry: true
    property int volume: 100
    property int buffer: 3

    function play(player: string, station: string, url: string, label: string, preferences: var) {
        if (player !== "mpv.desktop" && player !== "mpv-cli") return
        root.stop()
        root.volume = Model.percent(preferences.volume, 100)
        root.buffer = Model.waitSeconds(preferences.buffer)
        root.autoRetry = preferences.retry !== false
        root.request = {player: player, station: station, url: url, label: label}
        root.startNext()
    }
    function startNext() {
        const r = root.request
        if (root.busy || !r || retry.running) return
        root.busy = true
        root.replacing = false
        audio.exec(["/usr/bin/python3", root.helper, "open", r.player, r.station, r.url,
                    String(root.volume), String(root.buffer)])
    }
    function stop() {
        retry.stop()
        stable.stop()
        root.request = null
        root.reading = null
        root.failed = false
        root.failures = 0
        if (root.busy) {
            root.replacing = true
            audio.running = false
        }
    }
    function setVolume(value: real) {
        root.volume = Model.percent(value, root.volume)
        if (audio.running && !root.replacing)
            audio.write("set volume " + root.volume + "\n")
    }
    function setBuffer(value: int) {
        root.buffer = Model.waitSeconds(value)
        if (audio.running && !root.replacing)
            audio.write("set cache-pause-wait " + root.buffer + "\n")
    }
    function setRetry(enabled: bool) {
        root.autoRetry = enabled
        if (!enabled && retry.running) root.stop()
    }

    Timer { id: retry; onTriggered: root.startNext() }
    Timer { id: stable; interval: 30000; onTriggered: root.failures = 0 }
    Process {
        id: audio
        stdinEnabled: true
        stdout: SplitParser {
            onRead: data => {
                if (!root.request || root.replacing || !root.busy) return
                const snapshot = Model.streamReading(data)
                if (!snapshot) return
                root.reading = snapshot
                if (snapshot.buffering) stable.stop()
                else if (snapshot.details && !stable.running && root.failures > 0) stable.start()
            }
        }
        onExited: {
            stable.stop()
            root.busy = false
            root.reading = null
            if (root.replacing || !root.request) {
                root.replacing = false
                if (root.request) Qt.callLater(root.startNext)
                return
            }
            // A remote live stream may close with a clean EOF too.
            const delay = root.autoRetry ? Model.retryDelay(root.failures) : 0
            if (delay > 0) {
                root.failures++
                retry.interval = delay
                retry.start()
            } else {
                root.failed = true
                root.request = null
            }
        }
    }
}

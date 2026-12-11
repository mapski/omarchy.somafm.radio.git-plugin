import QtQuick
import Quickshell.Io
import "Model.js" as Model

// A single child process for all bar instances. Plugin unload destroys the
// Process and its child. No detached process, PID file or system service.
Item {
    id: root
    readonly property string helper: decodeURIComponent(String(Qt.resolvedUrl("bin/radio.py")).replace(/^file:\/\//, ""))
    property string currentUrl: ""
    property string stationLabel: ""
    property var reading: null
    property var next: null
    property bool stopping: false
    property bool failed: false

    function play(player: string, station: string, url: string, label: string) {
        if (player !== "mpv.desktop" && player !== "mpv-cli") return
        root.failed = false
        root.next = {player: player, station: station, url: url, label: label}
        if (root.currentUrl) {
            root.stopping = true
            audio.running = false
        } else {
            startNext()
        }
    }
    function startNext() {
        if (audio.running || !root.next) return
        const request = root.next
        root.next = null
        root.stopping = false
        root.reading = null
        root.stationLabel = request.label
        root.currentUrl = request.url
        audio.exec(["/usr/bin/python3", root.helper, "open", request.player, request.station, request.url])
    }
    function stop() {
        root.next = null
        root.failed = false
        root.stopping = true
        audio.running = false
    }

    Process {
        id: audio
        stdout: SplitParser {
            onRead: data => {
                if (!root.currentUrl || root.stopping) return
                const snapshot = Model.streamReading(data)
                if (snapshot) root.reading = snapshot
            }
        }
        onExited: code => {
            root.reading = null
            root.stationLabel = ""
            root.failed = !root.stopping && code !== 0
            root.currentUrl = ""
            root.stopping = false
            if (root.next) Qt.callLater(root.startNext)
        }
    }
}

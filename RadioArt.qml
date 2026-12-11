import QtQuick
import qs.Commons as Commons

// Original static motifs. The channel selects the pattern; no playback is implied.
Canvas {
    id: art
    required property string design
    required property string station
    property color ink: Commons.Color.accent
    onDesignChanged: requestPaint()
    onStationChanged: requestPaint()
    onInkChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        const w = width, h = height
        if (w < 1 || h < 1) return
        let seed = 5381
        for (let i = 0; i < station.length; ++i) seed = ((seed * 33) ^ station.charCodeAt(i)) >>> 0
        const frac = (seed % 1000) / 1000
        const stroke = (x1, y1, x2, y2) => {
            ctx.beginPath(); ctx.moveTo(x1,y1); ctx.lineTo(x2,y2); ctx.stroke()
        }
        ctx.strokeStyle = ink
        ctx.lineCap = "round"
        if (design === "tuner") {
            const dx = w / 54
            ctx.lineWidth = Math.max(1, w / 380)
            for (let i = 0; i < 54; ++i) {
                const major = i % 5 === 0
                ctx.globalAlpha = major ? 0.8 : 0.38
                stroke((i+.5)*dx, h*.88, (i+.5)*dx, h*(major ? .30 : .62))
            }
            ctx.globalAlpha = 1
            ctx.lineWidth = w / 135
            const x = w * (.08 + frac * .84)
            stroke(x, h*.08, x, h*.94)
            ctx.fillStyle = ink
            ctx.beginPath(); ctx.moveTo(x-4,0); ctx.lineTo(x+4,0); ctx.lineTo(x,5); ctx.fill()
        } else {
            const n=15, dx=w/(n+1)
            ctx.lineWidth = dx*.58
            for (let i=1; i<=n; ++i) {
                const envelope = Math.sin(i*Math.PI/(n+1))
                const v = h*(.08+.80*envelope*Math.abs(Math.sin(i*1.13 + frac*4)))
                ctx.globalAlpha = .6 + .4*envelope
                stroke(i*dx, (h-v)/2, i*dx, (h+v)/2)
            }
        }
    }
}

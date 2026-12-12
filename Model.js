// Pure selection rules shared with the tests. Only choose entries from this station or desktop.
function pick(options, wanted, fallback) {
    return options.find(o => o.value === wanted) || options.find(o => o.value === fallback) || options[0] || null
}
function player(installed, wanted) {
    if (wanted === "web" || installed.some(o => o.value === wanted)) return wanted
    for (const id of ["mpv.desktop", "mpv-cli"])
        if (installed.some(o => o.value === id)) return id
    return "web"
}
function look(value) {
    return value === "tuner" ? value : "compact"
}

function edition(options, prefs, station) {
    const custom = prefs.perStation !== false && prefs.stationQualities?.[station]
    const wanted = typeof custom === "string" ? custom : prefs.quality
    for (const id of [wanted, "aac-highest", "mp3-highest", "aacp-high", "aacp-low"]) {
        const option = options.find(o => o.value === id)
        if (option) return option
    }
    return options[0] || null
}

function percent(value, fallback) {
    return Number.isFinite(value) ? Math.max(0, Math.min(100, Math.round(value))) : fallback
}
function waitSeconds(value) {
    return [1, 3, 6].includes(value) ? value : 3
}
function retryDelay(failures) {
    return [2000, 5000, 10000][failures] || 0
}

// Each line is a complete snapshot from our player. Missing values must clear.
function streamReading(line) {
    if (typeof line !== "string" || line.length > 65536) return null
    let s
    try { s = JSON.parse(line) } catch (_) { return null }
    if (s?.kind !== "somafm-stream") return null
    const clean = t => typeof t === "string" ? t.replace(/[\x00-\x1f\x7f-\x9f\u202a-\u202e\u2066-\u2069]/g, " ").replace(/\s+/g, " ").trim() : ""
    const positive = n => Number.isFinite(n) && n > 0
    const bitrate = positive(s.bitsPerSecond) ? Math.round(s.bitsPerSecond / 1000) + " kb/s" : ""
    const codec = clean(s.codec).replace(/^mp3(?:float)?$/i, "mp3").toUpperCase()
    const rate = positive(s.sampleRate) ? (s.sampleRate / 1000) + " kHz" : ""
    const channels = positive(s.channels) ? s.channels + " ch" : ""
    const title = clean(s.title), artist = clean(s.artist)
    return {bitrate: bitrate, details: [bitrate, codec, rate, channels].filter(Boolean).join(" · "),
            track: [artist, title].filter(Boolean).join(" — "), buffering: s.buffering === true,
            cache: Number.isFinite(s.cacheSeconds) && s.cacheSeconds >= 0 ? s.cacheSeconds : null,
            volume: percent(s.volume, null)}
}

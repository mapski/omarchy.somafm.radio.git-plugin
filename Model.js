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
    return value === "tuner" || value === "sleeve" ? value : "compact"
}

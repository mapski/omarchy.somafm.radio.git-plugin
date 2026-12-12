-- Runs inside this plugin's mpv child. Its stdout pipe belongs to Playback.qml.
local mp = require "mp"
local utils = require "mp.utils"
local previous

local function tag(tags, ...)
    for i = 1, select("#", ...) do
        local value = tags[select(i, ...)]
        if type(value) == "string" and value:find("%S") then
            -- ICY metadata blocks can hold up to 4,080 bytes. Preserve a full
            -- broadcast title while bounding unexpectedly large local file tags.
            if #value <= 4096 then return value end
            -- Finish on a UTF-8 boundary.
            local cut = 4096
            while value:byte(cut + 1) >= 128 and value:byte(cut + 1) < 192 do cut = cut - 1 end
            return value:sub(1, cut) .. "…"
        end
    end
end

local function report()
    local tags = {}
    for k, v in pairs(mp.get_property_native("metadata") or {}) do
        tags[k:lower()] = v
    end
    local audio = mp.get_property_native("audio-params") or {}
    local cache = mp.get_property_number("demuxer-cache-duration")
    local data = utils.format_json({
        kind = "somafm-stream",
        title = tag(tags, "icy-title", "streamtitle", "title"),
        artist = tag(tags, "artist"),
        codec = mp.get_property("audio-codec-name"),
        sampleRate = audio.samplerate,
        channels = audio["channel-count"],
        bitsPerSecond = mp.get_property_number("audio-bitrate"),
        cacheSeconds = cache and math.floor(cache * 10 + 0.5) / 10,
        volume = mp.get_property_number("volume"),
        buffering = mp.get_property_bool("paused-for-cache", false)
    })
    if data and data ~= previous then
        previous = data
        io.stdout:write(data, "\n")
        io.stdout:flush()
    end
end

mp.register_event("file-loaded", report)
mp.add_periodic_timer(1, report)

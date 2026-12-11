-- Runs inside this plugin's mpv child. Its stdout pipe belongs to Playback.qml.
local mp = require "mp"
local utils = require "mp.utils"
local previous

local function tag(tags, ...)
    for i = 1, select("#", ...) do
        local value = tags[select(i, ...)]
        if type(value) == "string" and value:find("%S") then
            if #value <= 512 then return value end
            -- Finish on a UTF-8 boundary.
            return value:sub(1, 512):gsub("[\194-\244][\128-\191]*$", "")
        end
    end
end

local function report()
    local tags = {}
    for k, v in pairs(mp.get_property_native("metadata") or {}) do
        tags[k:lower()] = v
    end
    local audio = mp.get_property_native("audio-params") or {}
    local data = utils.format_json({
        kind = "somafm-stream",
        title = tag(tags, "icy-title", "streamtitle", "title"),
        artist = tag(tags, "artist"),
        codec = mp.get_property("audio-codec-name"),
        sampleRate = audio.samplerate,
        channels = audio["channel-count"],
        bitsPerSecond = mp.get_property_number("audio-bitrate"),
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

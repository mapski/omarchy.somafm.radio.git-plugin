"""Read the public channel directory and hand an official link to a desktop app."""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import unicodedata
from pathlib import Path

from gi.repository import Gio, GLib

MAX_BYTES = 512 * 1024
MAX_CHANNELS = 256
MAX_AGE = 6 * 3600
STATION = re.compile(r"[a-z0-9][a-z0-9_-]{0,63}", re.ASCII)
FORMATS = {"mp3": "MP3", "aac": "AAC", "aacp": "AAC+", "ogg": "Ogg", "flac": "FLAC"}
LEVELS = {"highest", "high", "medium", "low"}

def safe_label(value):
    if not isinstance(value, str):
        return ""
    value = "".join(c for c in value[:192] if not unicodedata.category(c).startswith("C"))
    return " ".join(value.split())[:96].replace("<", "‹").replace(">", "›")

def valid_playlist(station, url):
    if not isinstance(station, str) or not STATION.fullmatch(station) or not isinstance(url, str):
        return False
    # Only the official station playlist endpoints. No credentials, query or redirect.
    return bool(re.fullmatch(r"https://api\.somafm\.com/" + re.escape(station) + r"[0-9]{0,4}\.pls", url))

def parse_directory(data):
    if len(data) > MAX_BYTES:
        raise ValueError("directory too large")
    obj = json.loads(data)
    rows = obj.get("channels") if isinstance(obj, dict) else None
    if not isinstance(rows, list) or len(rows) > MAX_CHANNELS:
        raise ValueError("invalid directory")
    out = {}
    for row in rows:
        if not isinstance(row, dict):
            continue
        station, name = row.get("id"), safe_label(row.get("title"))
        playlists = row.get("playlists")
        if not isinstance(station, str) or not STATION.fullmatch(station) or not name or not isinstance(playlists, list):
            continue
        editions = {}
        for p in playlists[:24]:
            if not isinstance(p, dict) or not valid_playlist(station, p.get("url")):
                continue
            fmt, level = p.get("format"), p.get("quality")
            if not isinstance(fmt, str) or fmt not in FORMATS or not isinstance(level, str) or level not in LEVELS:
                continue
            key = fmt + "-" + level
            editions.setdefault(key, dict(value=key, codec=FORMATS[fmt], level=level, url=p["url"]))
        if editions:
            out.setdefault(station, dict(value=station, label=name, editions=list(editions.values())))
    if not out:
        raise ValueError("no playable stations")
    return sorted(out.values(), key=lambda r: r["label"].casefold())

def directory():
    response = subprocess.run(["curl", "--disable", "--fail", "--silent", "--show-error",
                               "--proto", "=https", "--connect-timeout", "4", "--max-time", "10",
                               "--max-filesize", str(MAX_BYTES), "https://somafm.com/channels.json"],
                              check=True, capture_output=True, timeout=12)
    return parse_directory(response.stdout)

def cached_directory(refresh=False):
    base = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache")
    cache = base / "io.github.mapski.somafm-radio" / "channels.json"
    old = None
    try:
        with cache.open("rb") as f:
            old = parse_directory(f.read(MAX_BYTES+1))
        if not refresh and 0 <= time.time() - cache.stat().st_mtime < MAX_AGE:
            return dict(source="cached", stations=old)
    except (OSError, ValueError, RecursionError):
        pass
    try:
        new = directory()
    except (ValueError, OSError, subprocess.SubprocessError, RecursionError):
        if old:
            return dict(source="offline", stations=old)
        raise
    # Cache just the launch choices. No song, artwork or listening history.
    data = {"channels": [dict(id=r["value"],title=r["label"],playlists=[
        dict(url=e["url"],format=e["value"].split("-")[0],quality=e["level"]) for e in r["editions"]
    ]) for r in new]}
    try:
        cache.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        with tempfile.NamedTemporaryFile(mode="w", dir=cache.parent, delete=False) as f:
            try:
                json.dump(data, f)
                f.flush()
                os.replace(f.name, cache)
            finally:
                Path(f.name).unlink(missing_ok=True)
    except OSError:
        pass # A read-only cache must not prevent listening.
    return dict(source="fresh", stations=new)

def handlers():
    result = {}
    for app in Gio.AppInfo.get_all_for_type("audio/x-scpls"):
        if app.supports_uris() and app.should_show() and app.get_id() and not app.get_boolean("Terminal"):
            result[app.get_id()] = app
    if "mpv.desktop" not in result and shutil.which("mpv"):
        result["mpv-cli"] = None
    return result

def players():
    return [dict(value=k, label="mpv" if k in {"mpv.desktop", "mpv-cli"} else safe_label(app.get_display_name()))
            for k, app in handlers().items()]

def open_player(player, station, url, volume=None, wait=None):
    if not isinstance(station, str) or not STATION.fullmatch(station):
        raise ValueError("invalid channel")
    if player == "web":
        ok = Gio.AppInfo.launch_default_for_uri("https://somafm.com/player/#/now-playing/" + station, None)
    else:
        installed = handlers()
        if player not in installed or not valid_playlist(station, url):
            raise ValueError("invalid player or playlist")
        if player in {"mpv.desktop", "mpv-cli"}:
            controls = []
            if volume is not None or wait is not None:
                if not re.fullmatch(r"(?:[0-9]{1,2}|100)", str(volume)) or wait not in ("1", "3", "6"):
                    raise ValueError("invalid playback controls")
                # Only the managed player has a persistent input pipe. No
                # listening socket or process-wide audio settings are needed.
                controls = ["--input-ipc-client=fd://0", f"--volume={volume}",
                            "--cache=yes", "--cache-pause=yes", f"--cache-pause-wait={wait}",
                            "--network-timeout=12"]
            # The desktop entry forces a window. Replace this helper so Quickshell
            # owns the player PID and its Stop action affects only our stream.
            os.execvp("mpv", ["mpv", "--player-operation-mode=cplayer", "--no-video",
                              "--force-window=no", "--no-terminal", "--audio-display=no",
                              "--idle=no", "--keep-open=no", *controls,
                              f"--script={Path(__file__).with_name('stream-info.lua').resolve()}", "--", url])
            return
        ok = installed[player].launch_uris([url], None)
    if not ok:
        raise ValueError("player refused handoff")

def main(args):
    if args == ["players"]:
        return players()
    if args in (["directory"], ["refresh"]):
        return cached_directory(args == ["refresh"])
    if len(args) in (4, 6) and args[0] == "open":
        open_player(*args[1:])
        return {"ok": True}
    raise ValueError("unknown action")

if __name__ == "__main__":
    try:
        print(json.dumps(main(sys.argv[1:]), separators=(",", ":")))
    except (ValueError, OSError, subprocess.SubprocessError, GLib.Error, RecursionError) as e:
        print(type(e).__name__, file=sys.stderr)
        sys.exit(1)

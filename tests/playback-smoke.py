"""Opt-in live test. Decode Groove Salad 2 silently and check for a mapped player window."""
import json
import os
import shutil
import socket
import subprocess
import sys
import tempfile
import time
from pathlib import Path

root = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as tmp:
    tmp = Path(tmp)
    ipc = tmp / "test.sock"
    # Force a window in this test-only config. The plugin must override it.
    (tmp / "mpv.conf").write_text(f"ao=null\nforce-window=yes\ninput-ipc-server={ipc}\n")
    env = dict(os.environ, MPV_HOME=str(tmp))
    directory = json.loads(subprocess.check_output([sys.executable,root/"bin/radio.py","directory"],env=env))
    station = next(s for s in directory["stations"] if s["value"] == "groovesalad2")
    edition = sys.argv[1] if len(sys.argv) > 1 else "aac-highest"
    url = next(e["url"] for e in station["editions"] if e["value"] == edition)
    apps = json.loads(subprocess.check_output([sys.executable,root/"bin/radio.py","players"],env=env))
    player = next(a["value"] for a in apps if a["value"] in ("mpv.desktop","mpv-cli"))
    proc = subprocess.Popen([sys.executable,root/"bin/radio.py","open",player,"groovesalad2",url,"27","3"],
                            stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, env=env)
    try:
        deadline = time.monotonic() + 20
        while not ipc.exists():
            if proc.poll() is not None or time.monotonic() >= deadline:
                raise RuntimeError("Playback helper did not become mpv")
            time.sleep(.05)
        with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as client:
            client.settimeout(2)
            client.connect(str(ipc))
            replies = client.makefile("rb")
            def prop(name):
                client.sendall(json.dumps({"command":["get_property",name],"request_id":1}).encode()+b"\n")
                while True:
                    reply = json.loads(replies.readline())
                    if reply.get("request_id") == 1:
                        return reply.get("data")
            while time.monotonic() < deadline:
                if shutil.which("hyprctl") and env.get("HYPRLAND_INSTANCE_SIGNATURE"):
                    clients = json.loads(subprocess.check_output(["hyprctl","clients","-j"]))
                    assert not any(w["pid"] == proc.pid for w in clients), "mpv mapped a desktop window"
                pos = prop("time-pos")
                if pos is not None and pos > 2.2:
                    assert prop("pid") == proc.pid and prop("current-vo") is None
                    assert not prop("terminal") and prop("current-ao") == "null"
                    codec = prop("audio-codec-name")
                    rate = prop("audio-params/samplerate")
                    channels = prop("audio-params/channel-count")
                    assert prop("volume") == 27 and prop("cache-pause-wait") == 3
                    for volume, wait in [(9, 1), (41, 6)]:
                        proc.stdin.write(f"set volume {volume}\nset cache-pause-wait {wait}\n")
                        proc.stdin.flush()
                        time.sleep(.15)
                        assert prop("volume") == volume and prop("cache-pause-wait") == wait
                    if edition == "aac-highest":
                        assert codec.startswith("aac"), codec
                    if edition == "mp3-highest":
                        assert codec.startswith("mp3"), codec
                    break
                time.sleep(.1)
            else:
                raise RuntimeError("Timed out waiting for decoded audio")
    finally:
        if proc.poll() is None:
            proc.terminate()
        output, _ = proc.communicate(timeout=5)
    readings = [json.loads(line) for line in output.splitlines() if line.startswith("{")]
    assert any(r.get("kind") == "somafm-stream" and r.get("codec") == codec
               and r.get("sampleRate") == rate and r.get("channels") == channels
               and r.get("bitsPerSecond", 0) > 0 for r in readings), readings
    bitrate = max(r.get("bitsPerSecond", 0) for r in readings)
    print(f"Decoded {codec} at {bitrate / 1000:.0f} kb/s, {rate} Hz, {channels} channels. Live controls passed. No player window.")

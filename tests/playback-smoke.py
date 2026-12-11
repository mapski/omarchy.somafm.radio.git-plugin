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
    url = "https://api.somafm.com/groovesalad232.pls"
    apps = json.loads(subprocess.check_output([sys.executable,root/"bin/radio.py","players"],env=env))
    player = next(a["value"] for a in apps if a["value"] in ("mpv.desktop","mpv-cli"))
    proc = subprocess.Popen([sys.executable,root/"bin/radio.py","open",player,"groovesalad2",url],
                            stdin=subprocess.DEVNULL, env=env)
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
                if pos is not None and pos > .4:
                    assert prop("pid") == proc.pid and prop("current-vo") is None
                    assert not prop("terminal") and prop("current-ao") == "null"
                    print(f"Decoded {prop('audio-codec-name')} at {prop('audio-params/samplerate')} Hz without a player window")
                    break
                time.sleep(.1)
            else:
                raise RuntimeError("Timed out waiting for decoded audio")
    finally:
        if proc.poll() is None:
            proc.terminate()
        proc.wait(timeout=5)

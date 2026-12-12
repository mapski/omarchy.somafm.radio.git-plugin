"""Run the plugin's mpv launch options against local audio, without a sound device."""
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "bin"))
import radio


@unittest.skipUnless(shutil.which("ffmpeg") and shutil.which("mpv"), "needs ffmpeg and mpv")
class Telemetry(unittest.TestCase):
    def test_managed_player_accepts_live_controls_over_its_own_pipe(self):
        with patch.object(radio, "handlers", return_value={"mpv-cli": None}), patch.object(radio.os, "execvp") as launch:
            radio.open_player("mpv-cli", "groovesalad2", "https://api.somafm.com/groovesalad2130.pls", "17", "3")
        argv = launch.call_args.args[1]
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp, "volume.mp3")
            subprocess.run(["ffmpeg", "-loglevel", "error", "-f", "lavfi", "-i", "sine",
                            "-t", "8", str(path)], check=True)
            with subprocess.Popen([argv[0], "--no-config", "--load-scripts=no", "--ao=null",
                                   *argv[1:-1], str(path)], stdout=subprocess.PIPE, stdin=subprocess.PIPE,
                                  text=True) as player:
                try:
                    for line in player.stdout:
                        if line.startswith("{") and json.loads(line).get("volume") == 17:
                            break
                    else:
                        self.fail("No initial volume")
                    player.stdin.write("set volume 0\nset cache-pause-wait 6\n")
                    player.stdin.flush()
                    for line in player.stdout:
                        if line.startswith("{") and json.loads(line).get("volume") == 0:
                            break
                    else:
                        self.fail("Volume change was not reported")
                finally:
                    if player.poll() is None:
                        player.terminate()
                    player.wait(timeout=5)

    def test_decoded_files_report_their_own_metadata_and_audio_format(self):
        with tempfile.TemporaryDirectory() as tmp:
            paths = []
            long_title = "Variation 🎵 " * 50 + "Finale"
            for number, (rate, channels, title) in enumerate([(44100, 2, "First song"), (24000, 1, long_title)]):
                path = Path(tmp, f"{number}.mp3")
                subprocess.run(["ffmpeg", "-loglevel", "error", "-f", "lavfi", "-i", "sine",
                                "-t", "2.5", "-ar", str(rate), "-ac", str(channels), "-b:a", "64k",
                                "-metadata", f"title={title}", str(path)], check=True)
                paths.append(str(path))
            with patch.object(radio, "handlers", return_value={"mpv-cli": None}), patch.object(radio.os, "execvp") as launch:
                radio.open_player("mpv-cli", "groovesalad2", "https://api.somafm.com/groovesalad232.pls")
            argv = launch.call_args.args[1]
            run = subprocess.run([argv[0], "--no-config", "--load-scripts=no", "--ao=null",
                                  *argv[1:-1], *paths], capture_output=True, text=True, timeout=20, check=True)
            readings = [json.loads(line) for line in run.stdout.splitlines() if line.startswith("{")]
            for title,rate,channels in [("First song",44100,2),(long_title,24000,1)]:
                self.assertTrue(any(r.get("kind") == "somafm-stream" and r.get("title") == title
                                    and r.get("sampleRate") == rate and r.get("channels") == channels
                                    and r.get("bitsPerSecond",0) > 0 for r in readings), (title,readings))

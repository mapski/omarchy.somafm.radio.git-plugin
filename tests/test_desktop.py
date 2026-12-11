import os
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

class DesktopHandoff(unittest.TestCase):
    def test_gio_delivers_both_uris_to_the_selected_desktop_handler(self):
        with tempfile.TemporaryDirectory() as d:
            base = Path(d)
            data, config = base/"data", base/"config"
            apps = data/"applications"
            apps.mkdir(parents=True)
            config.mkdir()
            capture = base/"capture.py"
            out = base/"uri"
            capture.write_text("import pathlib,sys\npathlib.Path(sys.argv[1]).write_text(sys.argv[2])\n")
            (apps/"somatest.desktop").write_text(
                "[Desktop Entry]\nType=Application\nName=Test player\n"
                f"Exec={sys.executable} {capture} {out} %u\nMimeType=audio/x-scpls;x-scheme-handler/https;\n")
            (config/"mimeapps.list").write_text(
                "[Default Applications]\nx-scheme-handler/https=somatest.desktop\n"
                "[Added Associations]\naudio/x-scpls=somatest.desktop;\n")
            env = dict(os.environ, XDG_DATA_HOME=str(data), XDG_DATA_DIRS=str(data),
                       XDG_CONFIG_HOME=str(config), XDG_CONFIG_DIRS=str(config),
                       GIO_USE_PORTALS="0", GTK_USE_PORTAL="0")
            playlist = "https://api.somafm.com/groovesalad232.pls"
            for player, uri, expected in [("somatest.desktop", playlist, playlist),
                    ("web", "", "https://somafm.com/player/#/now-playing/groovesalad2")]:
                out.unlink(missing_ok=True)
                subprocess.run([sys.executable, str(ROOT/"bin/radio.py"), "open", player, "groovesalad2", uri],
                               env=env, check=True, capture_output=True, timeout=5)
                for _ in range(100):
                    if out.exists() and out.stat().st_size: break
                    time.sleep(.02)
                self.assertEqual(out.read_text(), expected)

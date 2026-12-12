import json
import subprocess
import sys
import unittest
from pathlib import Path
from unittest.mock import Mock, patch
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "bin"))
import radio

def playlist(name="groovesalad232", fmt="aacp", quality="low"):
    return dict(url="https://api.somafm.com/" + name + ".pls", format=fmt, quality=quality)

def channel(id="groovesalad2", title="Groove Salad 2", variants=None):
    return dict(id=id, title=title, playlists=variants if variants is not None else [playlist()])

def parse(*channels):
    return radio.parse_directory(json.dumps({"channels": channels}).encode())

class Directory(unittest.TestCase):
    def test_variants_and_duplicates(self):
        high = playlist("groovesalad2256", "mp3", "highest")
        r = parse(channel(variants=[high, playlist(), high]), channel())
        self.assertEqual(len(r), 1)
        self.assertEqual([v["value"] for v in r[0]["editions"]], ["mp3-highest", "aacp-low"])
        self.assertEqual(r[0]["editions"][1]["url"], playlist()["url"])

    def test_markup_shaped_names_are_inert(self):
        self.assertNotIn("<", parse(channel(title='<img src="x">'))[0]["label"])

    def test_channel_boundaries(self):
        for bad in ["-x", "a/b", "x%20y", "", "x"*65]:
            with self.assertRaises(ValueError):
                parse(channel(id=bad))
        for body in [b"{}", b"not json", b" " * (radio.MAX_BYTES+1)]:
            with self.assertRaises(ValueError):
                radio.parse_directory(body)
        self.assertLessEqual(len(parse(channel(title="x"*400))[0]["label"]), 96)

    def test_rejects_unrelated_or_unsafe_editions(self):
        for url in ["file:///etc/passwd","https://somafm.com.evil.test/x.pls",
                    "https://api.somafm.com/other32.pls", "http://api.somafm.com/groovesalad232.pls",
                    playlist()["url"]+"?extra", "https://api.somafm.com/%2e%2e/x.pls"]:
            with self.subTest(url=url):
                self.assertFalse(radio.valid_playlist("groovesalad2", url))
        mixed = parse(channel(variants=[dict(playlist(),url="file:///x"),playlist()]))
        self.assertEqual(len(mixed[0]["editions"]), 1)

    def test_partial_bad_rows_and_station_sort(self):
        rows = parse(None, channel("z", "Zulu", [playlist("z64")]), channel(), {"id":"oops"})
        self.assertEqual([x["value"] for x in rows], ["groovesalad2","z"])

    def test_download_bounds(self):
        with patch.object(subprocess, "run", return_value=Mock(stdout=b"{}")) as run:
            with self.assertRaises(ValueError):
                radio.directory()
        args, = run.call_args.args
        self.assertIn("--max-time", args)
        self.assertIn("--max-filesize", args)
        self.assertNotIn("--location", args)
        self.assertEqual(args[-1], "https://somafm.com/channels.json")

class Players(unittest.TestCase):
    def test_scoped_volume_and_buffering(self):
        with patch.object(radio,"handlers", return_value={"mpv-cli":None}), patch.object(radio.os,"execvp") as launch:
            radio.open_player("mpv-cli", "groovesalad2", playlist()["url"], "36", "6")
            args = launch.call_args.args[1]
            for arg in ["--volume=36", "--cache-pause-wait=6", "--input-ipc-client=fd://0"]:
                self.assertIn(arg, args)
            for volume, wait in [("101","1"),("-1","3"),("3\nquit","3"),("40","0"),("40","600")]:
                with self.assertRaises(ValueError):
                    radio.open_player("mpv-cli", "groovesalad2", playlist()["url"], volume, wait)
            launch.assert_called_once()

    def test_only_registered_uri_playlist_handlers(self):
        good = Mock()
        good.get_id.return_value = "mpv.desktop"
        good.get_display_name.return_value = "mpv"
        good.get_boolean.return_value = False
        bad = Mock()
        bad.supports_uris.return_value = False
        with patch.object(radio.Gio.AppInfo, "get_all_for_type", return_value=[bad,good,good]):
            self.assertEqual(list(radio.handlers()), ["mpv.desktop"])

    def test_mpv_fits_the_compact_player_picker(self):
        app = Mock()
        app.get_display_name.return_value = "mpv Media Player"
        with patch.object(radio, "handlers", return_value={"mpv.desktop": app}):
            self.assertEqual(radio.players(), [{"value": "mpv.desktop", "label": "mpv"}])

    def test_legacy_uses_official_station_route(self):
        with patch.object(radio.Gio.AppInfo, "launch_default_for_uri", return_value=True) as launch:
            radio.open_player("web", "groovesalad2", "")
            launch.assert_called_once_with("https://somafm.com/player/#/now-playing/groovesalad2", None)

    def test_installed_player_receives_one_quality_url(self):
        app = Mock()
        with patch.object(radio, "handlers", return_value={"audio.desktop":app}):
            radio.open_player("audio.desktop", "groovesalad2", playlist()["url"])
        app.launch_uris.assert_called_once_with([playlist()["url"]], None)

    def test_mpv_runs_in_place_without_video_terminal_or_desktop_window(self):
        for key in ("mpv.desktop", "mpv-cli"):
            app = Mock()
            with self.subTest(key=key), patch.object(radio, "handlers",return_value={key:app}), \
                    patch.object(radio.os, "execvp") as execute, patch.object(subprocess, "Popen") as detached:
                radio.open_player(key, "groovesalad2", playlist()["url"])
                execute.assert_called_once()
                binary, argv = execute.call_args.args
                self.assertEqual(binary, "mpv")
                for flag in ["--no-video", "--force-window=no", "--no-terminal", "--audio-display=no"]:
                    self.assertIn(flag, argv)
                self.assertEqual(argv[-2:], ["--", playlist()["url"]])
                app.launch_uris.assert_not_called()
                detached.assert_not_called()

    def test_terminal_only_handlers_are_excluded(self):
        app = Mock()
        app.get_id.return_value = "terminal.desktop"
        app.get_boolean.return_value = True
        with patch.object(radio.Gio.AppInfo, "get_all_for_type", return_value=[app]):
            self.assertNotIn("terminal.desktop", radio.handlers())

    def test_rejects_removed_player_and_invalid_target(self):
        with patch.object(radio, "handlers", return_value={}):
            for args in [("missing.desktop","groovesalad2",playlist()["url"]),
                         ("web","../oops",""),("mpv.desktop","groovesalad2","https://other.test/")]:
                with self.assertRaises(ValueError):
                    radio.open_player(*args)

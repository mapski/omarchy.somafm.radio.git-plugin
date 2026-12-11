import json
import os
import subprocess
import tempfile
import time
import unittest
from pathlib import Path
from unittest.mock import patch
from test_radio import radio, channel, parse

class Cache(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        env = patch.dict(os.environ, {"XDG_CACHE_HOME":tmp.name})
        env.start()
        self.addCleanup(env.stop)
        self.cache = Path(tmp.name) / "io.github.mapski.somafm-radio/channels.json"

    def test_fresh_cache_suppresses_requests_and_excludes_metadata(self):
        with patch.object(radio, "directory", return_value=parse(channel())) as load:
            self.assertEqual(radio.cached_directory()["source"],"fresh")
            self.assertEqual(radio.cached_directory()["source"],"cached")
            load.assert_called_once()
        self.assertEqual(set(json.loads(self.cache.read_bytes())["channels"][0]), {"id","title","playlists"})

    def test_forced_refresh_refetches_and_failure_preserves_last_good_copy(self):
        with patch.object(radio, "directory", return_value=parse(channel())):
            radio.cached_directory()
        original = self.cache.read_bytes()
        with patch.object(radio, "directory", side_effect=subprocess.TimeoutExpired("curl",10)):
            got = radio.cached_directory(True)
            self.assertEqual(got["source"],"offline")
            self.assertEqual(got["stations"],parse(channel()))
        self.assertEqual(self.cache.read_bytes(), original)

    def test_stale_cache_refreshes(self):
        with patch.object(radio, "directory", return_value=parse(channel())) as load:
            radio.cached_directory()
            t = time.time()-radio.MAX_AGE-1
            os.utime(self.cache,(t,t))
            self.assertEqual(radio.cached_directory()["source"],"fresh")
            self.assertEqual(load.call_count,2)

    def test_unusable_cache_never_yields_a_target(self):
        self.cache.parent.mkdir()
        self.cache.write_bytes(b"garbage")
        with patch.object(radio, "directory", side_effect=ValueError("offline")), self.assertRaises(ValueError):
            radio.cached_directory()

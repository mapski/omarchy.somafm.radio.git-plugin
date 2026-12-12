# Local verification

## Version 1.3.0

- Tested with Omarchy 4.6.1-1, Quickshell 0.3.2, Qt 6.12.1, Hyprland 0.57.2 and mpv 0.42.0. Compact and Tuner measured 324 and 390 logical pixels wide at the default scale. The README shows both layouts during live playback.
- Checked the Glass backdrop on an opaque theme. The radio uses its own card rectangle for the Wayland blur request. The card keeps its full blur area after the opening animation. Switching back to Follow theme restores the theme’s fill. The plugin leaves the pinned icon and desktop theme intact.
- Verified live AAC and MP3 decoding with silent output, independent mpv volume and rebuffer controls, recovery from an interrupted stream and cancellation of a pending retry. The live smoke tests are optional and require network access. Run `python3 tests/playback-smoke.py` and `python3 tests/playback-smoke.py mp3-highest`.
- The offline suite covers preference migration, per-channel choices, title scrolling, reduced motion, glass binding restoration, playlist validation and desktop handoff.

## Version 1.2.1

The offscreen Qt Quick tests measure the title’s position through a full scroll cycle. They cover the end of a long title, a stationary short title, a new track with the same width, closing the popup, switching to a wider layout, right-to-left text and wrapping under reduced motion. The decoder test includes a multibyte title longer than 512 bytes. Run the commands in the root README to repeat the checks.

## Version 1.2.0

- Played Groove Salad 2 from the installed Compact popup on Omarchy 4.6.1-1. The horizontal bar showed 256 kb/s. The popup showed MP3, 44.1 kHz, two channels and the ICY track title when it arrived. Closing the popup kept the same mpv process alive. Stop ended it and returned the popup to its idle state.
- Cropped both layouts directly from the running shell at 2×. Tuner kept its previous 360 × 327 logical pixels during playback. Compact measured 294 × 235 during playback and about 294 × 223 at rest. The old Compact measured 360 × 291 at rest. Measurements depend on the theme and text scale.
- The 19 Python and seven JavaScript tests cover two generated tracks with different tags and formats, unit conversions, absent readings and migration of a retired display preference. The opt-in network smoke test also compared the readout with the decoder’s properties for a live AAC stream.

## Version 1.1.0

On the installed Omarchy 4.6.1-1 desktop, the old mpv desktop entry reproduced the reported 1,261 × 1,386 window. Its built-in pseudo-GUI profile sets `force-window=yes`. Version 1.1.0 runs audio-only mpv as a child of the plugin’s own shell service.

- Used Play in the live Tuner popup. The compositor window list was identical before and during playback. Closing the card left the player running. Reopening it and pressing Stop terminated that exact mpv child.
- `python3 tests/playback-smoke.py` decoded a live AAC stream at 44.1 kHz using a null audio output. The test explicitly requested a window in its isolated mpv config and confirmed the launch flags overrode it. This test needs network access and mpv.
- All 17 Python and five JavaScript tests passed, as did manifest validation, strict QML lint and the local marketplace baseline.
- The official add, update and remove commands are documented in the root README. No published repository or marketplace verification is claimed.

## Initial release

Tested on December 10, 2026, with Omarchy 4.6.1-1, Qt 6.12.1 and the stock shell on two monitors. The Arch package omits `docs/omarchy-shell.md`. The [v4.6.1 reference](https://github.com/omacom/omarchy/blob/v4.6.1/docs/omarchy-shell.md), installed `PluginBarApi.qml`, media widget, and keyboard panel supplied the runtime contracts.

| Check | Result |
| --- | --- |
| Manifest and packaging | Omarchy accepted the installed plugin. All entry points, README and MIT license are at the root. No symlinks in the payload. |
| QML | The installed Qt linter resolved all Omarchy imports and reported zero warnings or errors across all root QML files. |
| Automated tests | 15 Python and 5 JavaScript tests passed. Coverage includes catalog bounds, invalid URLs, unavailable stations and players, quality fallback, cache failures, and both URI handoffs through a private GIO desktop registry. |
| Playback | mpv decoded the official Groove Salad 2 low AAC+ and highest MP3 routes at 44.1 kHz using a null audio output. The web player page returned HTTP 200. Its per-station URL was tested through a desktop handler without opening a personal browser tab. |
| Controls | In the running shell, typing a station search and pressing Enter saved Deep Space One. The quality and player dropdowns saved the AAC edition and legacy web player. Web mode disabled the quality choice. Restored Groove Salad 2, mpv, highest MP3 and Compact. |
| Layout | Captured all three displays in the stock shell. Checked the live bar widget on both monitors with horizontal and vertical placement and restored the original top bar. |
| Security baseline | The marketplace’s local v3 analysis returned **passed**, with zero findings and zero elevated capabilities. The checkout was pinned to [f0a79b4](https://github.com/omacom/omarchy-plugin-marketplace/tree/f0a79b40528187691c00a34b162ed019f65b948c). Run `node tests/baseline.mjs /path/to/marketplace-checkout` to reproduce. |
| Shell registry | The rescan and JSON listing identified the widget as enabled and third-party. No additional Quickshell host was started. |

The marketplace listing for the reference plugin flagged its use of bare color names and a restricted service. This implementation uses a qualified palette and the plugin’s own settings facade. Its keyboard-aware panel also gives station search focus when summoned by IPC.

Tests establish local behavior on this version. No marketplace submission, public verification badge, SomaFM approval, or cross-version compatibility certification is claimed.

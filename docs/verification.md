# Local verification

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

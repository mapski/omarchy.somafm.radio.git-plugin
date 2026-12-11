# SomaFM Radio for Omarchy

Listen to SomaFM from the Omarchy bar. With mpv, audio plays in the background and the popup has Play and Stop controls. You can also choose another graphical player or SomaFM’s legacy web player.

![Compact popup with Groove Salad Classic, mpv and a stream-quality selector](docs/previews/compact.png)

## Install

Run this from the root of this Git checkout on Omarchy 4.6+.

```sh
omarchy plugin add "$PWD" --enable
```

Omarchy shows what it will install and adds a radio tower to the bar. Choose the right section or your preferred placement. If installing from a published GitHub repository, use its Git URL in place of `"$PWD"`. This checkout currently has no public SomaFM plugin URL.

**Dependencies** are Python 3, PyGObject with GIO (`python-gobject` on Arch) and `curl`. Install `mpv` for background playback. Without mpv, the default is the legacy web player in your HTTPS browser.

## Update

```sh
omarchy plugin update io.github.mapski.somafm-radio
```

For a local Git install, this pulls the latest committed changes from the source checkout. When upgrading from 1.0, restart the shell once with `omarchy restart shell` if you still see **Open in player** for mpv. That release had no playback service.

## Uninstall

```sh
omarchy plugin remove io.github.mapski.somafm-radio
```

Removing or disabling the plugin stops its background mpv stream. Browser tabs and other apps you opened separately stay open. You can also delete the optional [channel cache](#network-and-storage).

## Listen

1. Click the radio tower. **Channel** opens a searchable list. You can also press **/** inside the card to focus search. Type a station name, then press Enter or click a result.
2. Choose **Player**. The initial selection is mpv if installed and otherwise **Legacy web player**. Desktop apps appear if they register as visible handlers for PLS playlists and accept URLs. A standalone mpv executable is also supported.
3. Choose **Stream quality**. The menu pairs the station’s advertised quality with its codec. Some stations offer fewer editions. The official legacy player accepts a channel ID only, so quality reads **Web default** in that mode.
4. With mpv selected, click **Play radio**. Close the popup to keep listening. Reopen it and click **Stop radio** to end playback. Select another channel or edition and click **Play radio** to switch without overlapping streams. For other players use **Open in player** or **Open legacy player** and manage playback in that app.

Groove Salad 2 is the initial station. Channel, player, quality and display choices are stored in this widget’s own Omarchy bar settings. The initial local quality is the highest MP3 edition if available. An unavailable edition falls back to one advertised by that station. A removed player falls back to mpv or the web player. The popup can also be opened with IPC.

```bash
omarchy-shell shell summon io.github.mapski.somafm-radio
```

## Displays

Compact uses a small waveform. Tuner places the selected channel on a decorative dial. Sleeve draws a record next to the station name. The footer switches between them. Each uses theme colors and keeps the same controls. [Compare the three design studies](docs/display-studies.svg) or view live captures of [Tuner](docs/previews/tuner.png) and [Sleeve](docs/previews/sleeve.png).

## Network and storage

- The first open reads the [official directory](https://somafm.com/channels.json) over HTTPS. A normalized copy under `${XDG_CACHE_HOME:-~/.cache}/io.github.mapski.somafm-radio/channels.json` lasts six hours. A later open can refresh it. **Refresh** fetches immediately. On a network failure, the last usable copy stays available. Listening still requires connectivity.
- The plugin passes only an official station playlist URL or the official web-player URL to the selected app. It never embeds, records or restreams audio, downloads cover art, requests playback metadata separately or polls in the background. No listening history is stored by this plugin.

## Verification

```bash
omarchy plugin validate "$PWD"
tests/lint.sh
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -v
node --test tests/model.test.mjs
omarchy-shell shell rescanPlugins && omarchy plugin list --json
```

The lint helper uses the installed Qt 6 binary, zero allowed warnings and Omarchy’s documented temporary `qs` import mapping. Its temporary link lives outside the plugin and is removed on exit. Node is only required for the selection tests. The GIO integration test uses a private desktop-app registry. No test replaces your default player. See [verification results](docs/verification.md).

## Credits and license

This independent personal-listening launcher has original code and artwork under the [MIT license](LICENSE). The license covers the plugin only. SomaFM owns its name and programming. See [SomaFM’s terms](https://somafm.com/contact/tos.html) before public distribution. No affiliation, endorsement, or marketplace verification is implied.

[Joshua Warren’s SomaFM plugin](https://github.com/joshuaswarren/omarchy-somafm/tree/fc07e3b683dd385011741a4363f91dc7f88e28ce) was the functional reference. This implementation uses external player handoff, per-station stream editions, scoped settings, and the Qt 6.12 theme API.

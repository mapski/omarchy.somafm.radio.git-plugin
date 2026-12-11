# SomaFM Radio for Omarchy

Listen to SomaFM from the Omarchy bar. With mpv, audio plays in the background and the popup has Play and Stop controls. You can also choose another graphical player or SomaFM’s legacy web player.

![Compact popup playing Groove Salad 2 with live MP3 bitrate, sample rate and channel count](docs/previews/compact.png)

## Install

On Omarchy 4.6 or later, run this command in a terminal.

```sh
omarchy plugin add https://github.com/mapski/omarchy.somafm.radio.git-plugin.git --enable
```

Choose a bar section when Omarchy prompts you. Click the radio tower to select a station and player.

**Dependencies** are Python 3, PyGObject with GIO (`python-gobject` on Arch) and `curl`. Install `mpv` for background playback. Without mpv, the default is the legacy web player in your HTTPS browser.

## Uninstall

```sh
omarchy plugin remove io.github.mapski.somafm-radio
```

This removes the plugin from the bar and deletes its installed Git checkout. Removal or disabling also stops the plugin’s background mpv stream. Browser tabs and other apps you opened separately stay open. You can also delete the optional [channel cache](#network-and-storage).

## Update

```sh
omarchy plugin update io.github.mapski.somafm-radio
```

Omarchy fetches updates from the Git repository you installed from. When upgrading from 1.0, restart the shell once with `omarchy restart shell` if you still see **Open in player** for mpv. That release had no playback service.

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

[Compact](docs/previews/compact.png) uses a narrow card, smaller type and a short waveform. [Tuner](docs/previews/tuner.png) keeps its full-size dial and controls. Switch between them in the footer. A retired display preference opens Compact.

## Live stream information

The pinned radio icon stays the same size during playback. Click it to see the station, song and live audio details. A long artist or song title pauses at the beginning, scrolls through the last character, then repeats. Short titles stay still. With Omarchy’s reduced-motion setting, long titles wrap onto additional lines. The header follows the station actually playing while you browse for the next one.

The readout uses mpv’s measured audio bitrate in kb/s, decoder codec, sample rate in kHz and channel count. It updates about once a second as values change. Track and artist appear when the stream supplies them. Missing values stay hidden. Browser tabs and other desktop players manage their own playback and do not supply these readings to this plugin.

## Network and storage

- The first open reads the [official directory](https://somafm.com/channels.json) over HTTPS. A normalized copy under `${XDG_CACHE_HOME:-~/.cache}/io.github.mapski.somafm-radio/channels.json` lasts six hours. A later open can refresh it. **Refresh** fetches immediately. On a network failure, the last usable copy stays available. Listening still requires connectivity.
- The plugin passes only an official station playlist URL or the official web-player URL to the selected app. It never embeds, records or restreams audio, downloads cover art, requests playback metadata separately or polls SomaFM for statistics. The bundled Lua script reads properties inside the running mpv process and writes changes to the shell over its existing output pipe. Stopping playback clears the readings. No listening history is stored by this plugin.

## Verification

```bash
omarchy plugin validate "$PWD"
tests/lint.sh
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -v
node --test tests/model.test.mjs
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -input tests/qml
omarchy-shell shell rescanPlugins && omarchy plugin list --json
```

The lint helper uses the installed Qt 6 binary, zero allowed warnings and Omarchy’s documented temporary `qs` import mapping. Its temporary link lives outside the plugin and is removed on exit. Node runs the display and selection tests. The offline decoder integration test uses mpv and FFmpeg to play two generated clips silently. The GIO integration test uses a private desktop-app registry. No test replaces your default player. See [verification results](docs/verification.md).

## Credits and license

This independent personal-listening launcher has original code and artwork under the [MIT license](LICENSE). The license covers the plugin only. SomaFM owns its name and programming. SomaFM’s [terms for third-party applications](https://somafm.com/contact/tos.html) say it is not approving new third-party clients. The MIT license grants no rights to SomaFM’s name, streams or metadata. No affiliation, endorsement, or marketplace verification is implied.

[Joshua Warren’s SomaFM plugin](https://github.com/joshuaswarren/omarchy-somafm/tree/fc07e3b683dd385011741a4363f91dc7f88e28ce) was the functional reference. This implementation uses external player handoff, per-station stream editions, scoped settings, and the Qt 6.12 theme API.

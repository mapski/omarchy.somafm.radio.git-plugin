# SomaFM Radio for Omarchy

Listen to SomaFM from the Omarchy bar. With mpv, audio plays in the background and the popup has Play and Stop controls. You can also choose another graphical player or SomaFM’s legacy web player.

## Glass on Haldo Phosphor

| Compact | Tuner |
|:---:|:---:|
| [![Compact in Glass mode showing Groove Salad 2, live AAC details and a short waveform](docs/previews/compact.png)](docs/previews/compact.png) | [![Tuner in Glass mode showing the playing track above the radio dial](docs/previews/tuner.png)](docs/previews/tuner.png) |

Both screenshots show the running plugin over a temporary abstract background. Open **Settings → Panel finish → Glass** and adjust **Glass intensity** to let more of your desktop show through. Only the radio popup changes.

## Install

On Omarchy 4.6 or later, run this command in a terminal.

```sh
omarchy plugin add https://github.com/mapski/omarchy.somafm.radio.git-plugin.git --enable
```

Choose a bar section when Omarchy prompts you. Click the radio tower to select a station and player.

**Dependencies** are Omarchy Shell with Quickshell 0.3 or later, Python 3, PyGObject with GIO (`python-gobject` on Arch) and `curl`. Install `mpv` for background playback. Without mpv, the default is the legacy web player in your HTTPS browser. Native blur needs compositor support for the Wayland background effect protocol and blur enabled in Hyprland.

## Uninstall

```sh
omarchy plugin remove io.github.mapski.somafm-radio
```

This removes the plugin from the bar and deletes its installed Git checkout. Removal or disabling also stops the plugin’s background mpv stream. Browser tabs and other apps you opened separately stay open. You can also delete the optional [channel cache](#network-and-storage).

## Update

```sh
omarchy plugin update io.github.mapski.somafm-radio
```

Omarchy fetches updates from the repository you installed from. If a new version still shows the previous popup, `omarchy restart shell` clears cached QML. This briefly interrupts playback. If you edited the installed files, keep a copy of your changes before updating.

To roll back a clean Git installation to the previous release, stop the radio and run the following commands. Omarchy can fast-forward the checkout again with the update command above.

```sh
git -C ~/.config/omarchy/plugins/io.github.mapski.somafm-radio switch --detach v1.2.1
omarchy-shell shell reloadPlugins
```

## Listen

1. Click the radio tower. **Channel** opens a searchable list. You can also press **/** inside the card to focus search. Type a station name, then press Enter or click a result.
2. Choose **Player**. The initial selection is mpv if installed and otherwise **Legacy web player**. Desktop apps appear if they register as visible handlers for PLS playlists and accept URLs. A standalone mpv executable is also supported.
3. Choose **Stream quality**. **Best sound · AAC** selects the station’s highest AAC stream, usually 128 kb/s, following [SomaFM’s recommendation](https://somafm.com/about/faq.html). **Highest MP3** uses that channel’s top MP3 stream. **Balanced** and **Data saver** use lower-bandwidth AAC+ streams. Only the editions in the station directory appear. The legacy web player controls its own quality.
4. With mpv selected, click **Play radio**. Close the popup to keep listening. Reopen it and click **Stop radio** to end playback. Select another channel or edition and click **Play radio** to switch without overlapping streams. For other players use **Open in player** or **Open legacy player** and manage playback in that app.

Fresh installations start on Groove Salad 2 in Compact with Best sound when available. Upgrading keeps your previous channel, player, quality and display. A missing quality falls back to an available stream, preferring the highest AAC and then the highest MP3. A removed player falls back to mpv or the web player. You can also open the popup with IPC.

```bash
omarchy-shell shell summon io.github.mapski.somafm-radio
```

## Displays and settings

[Compact](docs/previews/compact.png) uses smaller type and a short waveform. [Tuner](docs/previews/tuner.png) keeps its full-size dial. At the default scale they are 324 and 390 pixels wide. Use the footer to change displays, refresh the directory or open **Settings**. Back or Escape returns to the radio.

- **Appearance** follows your Omarchy theme by default. **Glass** makes only the SomaFM card translucent, even when the theme uses opaque popups. It requests Wayland blur within the card’s rounded edges. The intensity slider changes how much background shows through and adjusts the accent tint. Hyprland controls the blur radius. **Solid** uses the full theme background. Switching back to **Follow theme** restores the live theme binding. The plugin never writes compositor rules or edits theme files. If the shell’s card layout is incompatible, the plugin falls back to tint only.
- **Playback** lets you set a startup channel and preferred player. The radio never starts automatically. By default each channel remembers its own quality. Turn that setting off to use a common preference across channels. Turning it back on restores the individual choices.
- **mpv** controls apply to this radio alone. Volume changes live. After buffering interrupts playback, mpv waits for the selected amount of audio before resuming. Settings also shows the estimated buffer duration when available. Failed streams retry after 2, 5 and 10 seconds. Stop cancels retries. You can disable retries entirely.
- **Restore defaults** asks for a second click, stops the radio and resets only this widget’s settings. Preferences live in the SomaFM bar entry in Omarchy’s shell configuration.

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

The lint helper uses the installed Qt 6 binary, zero allowed warnings and Omarchy’s temporary `qs` import mapping. Its temporary link lives outside the plugin and is removed on exit. Node runs the selection and telemetry tests. The offline decoder tests use mpv and FFmpeg to play generated clips silently. The GIO integration test uses a private desktop-app registry. No test replaces your default player. See [verification results](docs/verification.md).

For a suspected security issue, use GitHub’s private vulnerability reporting option if available or contact the maintainer privately. Keep credentials and personal configuration out of public reports.

## Credits and license

This independent personal-listening launcher has original code and artwork under the [MIT license](LICENSE). The license covers the plugin only. SomaFM owns its name and programming. SomaFM’s [terms for third-party applications](https://somafm.com/contact/tos.html) say it is not approving new third-party clients. The MIT license grants no rights to SomaFM’s name, streams or metadata. No affiliation, endorsement, or marketplace verification is implied.

[Joshua Warren’s SomaFM plugin](https://github.com/joshuaswarren/omarchy-somafm/tree/fc07e3b683dd385011741a4363f91dc7f88e28ce) was the functional reference. This implementation uses external player handoff, per-station stream editions, scoped settings, and the Qt 6.12 theme API.

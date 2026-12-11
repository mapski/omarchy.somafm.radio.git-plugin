# SomaFM Radio for Omarchy

A station picker for your bar. Choose a channel and a stream edition, then listen in an installed player or open SomaFM’s legacy web player. Opening the card or changing a selection is silent.

![Compact popup with Groove Salad 2, mpv and a stream-quality selector](docs/previews/compact.png)

## Install

On Omarchy with the stock shell, run these commands from the source directory. Skip the copy if you already have the plugin at the destination.

```bash
id=io.github.mapski.somafm-radio
dest="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins/$id"
mkdir -p "$dest"
rsync -a --exclude=.git ./ "$dest/"
omarchy plugin validate "$dest"
omarchy-shell shell rescanPlugins
omarchy plugin enable "$id"
```

The radio tower appears in the right section of the bar. You can move it through Omarchy’s bar settings. This is a local install. It does not require root, a new shell instance, an account or an API key.

## Listen

1. Click the radio tower. **Channel** opens a searchable list. You can also press **/** inside the card to focus search. Type a station name, then press Enter or click a result.
2. Choose **Player**. The initial selection is mpv if installed and otherwise **Legacy web player**. Desktop apps appear if they register as visible handlers for PLS playlists and accept URLs. A standalone mpv executable is also supported.
3. Choose **Stream quality**. The menu pairs the station’s advertised quality with its codec. Some stations offer fewer editions. The official legacy player accepts a channel ID only, so quality reads **Web default** in that mode.
4. Click **Open in player** or **Open legacy player**. Use that player for pause, stop and volume. Closing the popup leaves it running. The card closes after a successful handoff. Opening another station may create another player window, depending on the player’s settings.

Groove Salad 2 is the initial station. Channel, player, quality and display choices are stored in this widget’s own Omarchy bar settings. The initial local quality is the highest MP3 edition if available. An unavailable edition falls back to one advertised by that station. A removed player falls back to mpv or the web player. The popup can also be opened with IPC.

```bash
omarchy-shell shell summon io.github.mapski.somafm-radio
```

## Displays

Compact uses a small waveform. Tuner places the selected channel on a decorative dial. Sleeve draws a record next to the station name. The footer switches between them. Each uses theme colors and keeps the same controls. [Compare the three design studies](docs/display-studies.svg) or view live captures of [Tuner](docs/previews/tuner.png) and [Sleeve](docs/previews/sleeve.png).

## Dependencies and network

- Omarchy shell with its scoped third-party bar API and native controls. Tested on Omarchy 4.6.1-1, Qt 6.12.1. Other releases have not been tested.
- Python 3, PyGObject with GIO (`python-gobject` on Arch) and `curl`. Optional mpv or another URI-capable PLS handler. Web playback needs a browser registered for HTTPS. The local copy command uses rsync.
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

## Update and remove

For a manual install, repeat the copy and rescan from an updated source directory. For a Git-installed copy with an upstream, use `omarchy plugin update io.github.mapski.somafm-radio`.

```bash
omarchy plugin remove io.github.mapski.somafm-radio
```

Remove the optional channel cache separately if desired. Removal leaves any separately opened browser or player alone.

## Credits and license

This independent personal-listening launcher has original code and artwork under the [MIT license](LICENSE). The license covers the plugin only. SomaFM owns its name and programming. See [SomaFM’s terms](https://somafm.com/contact/tos.html) before public distribution. No affiliation, endorsement, or marketplace verification is implied.

[Joshua Warren’s SomaFM plugin](https://github.com/joshuaswarren/omarchy-somafm/tree/fc07e3b683dd385011741a4363f91dc7f88e28ce) was the functional reference. This implementation uses external player handoff, per-station stream editions, scoped settings, and the Qt 6.12 theme API.

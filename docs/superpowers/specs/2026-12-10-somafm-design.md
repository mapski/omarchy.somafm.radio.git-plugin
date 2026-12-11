# SomaFM launcher for Omarchy

The right bar gets a small radio mark. Opening it shows the selected station and a searchable channel dropdown, followed by the player, the available stream qualities, and one playback action. The initial station is Groove Salad 2. Opening the popup never starts audio.

## Three display ideas

| Display | Mockup of the header | When to use it |
| --- | --- | --- |
| Compact (chosen default) | `▂▆▃█▅▂   Groove Salad 2` | A short, quiet card with the controls directly underneath. |
| Tuner | `╵╵╵┃╵╵╵╵  Groove Salad 2` | A receiver dial with a marker that moves when the selected station changes. |
| Sleeve | `◎   Groove Salad 2` | Original record artwork beside the station name, with room for a larger illustration. |

All three use the user's theme, original vector graphics and the same controls. The bar icon fits a vertical bar. The graphics identify the selected station and make no claim that audio is playing.

## Player and data behavior

Prefer mpv when installed and otherwise default to SomaFM's legacy web player at the chosen station. An explicit player choice takes precedence. Its published route takes a station ID only. The quality control explains this in web mode. In local-player mode it offers the stream editions actually listed for that station. The launcher hands the selected official playlist to an installed compatible player. It never embeds or records audio.

Load SomaFM's official channel directory on opening. Keep usable choices on a refresh failure, show retry, and avoid periodic background polling. Store choices for the next session. Do not reuse the reference plugin's code, logos, promotional copy or artwork.

## Delivery and acceptance

Build inside the namespaced installed directory, with a matching workspace source tree. Include root manifest, readme, license, display previews and repeatable tests. Validate input boundaries, quality selection, application detection and handoff, persisted choices, and offline behavior. Check the installed QML and exercise the popup inside the existing shell. No additional Quickshell process or public submission.

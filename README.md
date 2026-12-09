# Time & Weather for Omarchy

One bar item that shows the date, time and weather. One click opens a single
card with Omarchy's world clock, calendar and weather together.

![The card: world clock, calendar and weather](preview.png)

- **World clock** (Omarchy's Elsewhen): a row per city, people's names under
  each city, and the globe. Click the small globe to zoom into the big one.
- **Calendar**: the month with week numbers and the year's progress.
- **Weather**: now, feels-like, wind, humidity, today's high and low, chance
  of rain, sunrise and sunset, and the next five days.

![With the globe open](globe.png)

## Install

Built and tested on Omarchy 4.6.

```bash
omarchy plugin add https://github.com/coryabarnes/omarchy-time-weather --enable
```

The widget stands in for the stock Clock, World clock and Weather items.
This script takes those three off the bar and carries their settings (your
cities, people and clock format) over to the new widget:

```bash
~/.config/omarchy/plugins/io.github.coryabarnes.time-weather/scripts/switch-bar.sh
```

It changes only those bar entries. The new settings are written to a
temporary file and checked before they replace `shell.json`, so the file is
never left empty or half-written. The first time, it keeps a full copy at
`~/.config/omarchy/shell.json.before-time-weather`, which later runs never
overwrite. Running it again is harmless.

## Remove

Put the stock widgets back, then remove the plugin:

```bash
~/.config/omarchy/plugins/io.github.coryabarnes.time-weather/scripts/restore-bar.sh
```

```bash
omarchy plugin remove io.github.coryabarnes.time-weather
```

The restore script puts the stock widgets this one replaced back where they
were, with your cities, people and clock format as they are now. A stock
widget you have already put back yourself stays where you put it, and one
your bar never had is not added. Everything else in your settings stays as
it is today; nothing is rolled back to the copy from before the install.

If you switched your bar with the command in the version 1.1 README, the
restore script reads where the stock widgets were, and their own settings,
from the `shell.json.bak.before-time-weather` copy that command made. Only
when nothing was recorded and there is no such copy does it fall back to
the Clock, World clock and Weather where Omarchy ships them.

The scripts have tests: `tests/run.sh` runs them against temporary files,
and `node tests/model.test.js` checks the weather helpers.

If you added the hotkeys below, delete those two lines from
`~/.config/hypr/bindings.lua` as well.

## Using it

| On the bar | |
|---|---|
| Click | Open or close the card |
| Right-click | Change the date and time format |
| Middle-click | Pick the time zone |

| In the card | |
|---|---|
| Tab, Shift+Tab | Move between the world clock, calendar and weather |
| Escape | Close |
| World clock | Up/Down pick a city, Space toggles the globe, A adds a city, P edits the people in the picked city, T flips 12/24-hour |
| Calendar | Left/Right change the month, Up/Down the year, T goes back to today |
| Weather | Enter changes the location |

## Settings

No file to edit: each setting is one command, and the bar picks it up at once.

```bash
omarchy bar set io.github.coryabarnes.time-weather unit metric
```

| Setting | Values | What it does |
|---|---|---|
| `showWeather` | `true`, `false` | Weather beside the time on the bar. Off leaves the date and time; the card keeps the forecast |
| `sunArc` | `true`, `false` | The sun's path from sunrise to sunset in the card. Off shows the two times as text |
| `animateIcon` | `true`, `false` | The big weather icon moves: clouds drift, rain and snow fall. It is always still when Omarchy's animations are off |
| `unit` | `metric`, `imperial`, `""` | Temperature and wind units for the weather and the world clock. Blank follows the place |
| `hour24` | `true`, `false` | 24-hour times in the world clock. Unset follows the system |
| `refreshMinutes` | `5` to `240` | How often the weather is fetched. 15 unless set |
| `globeEnabled` | `true`, `false` | Whether the small globe opens the big one |

The same settings are declared in `manifest.json`, for any Omarchy settings
screen that lists a widget's options.

## Languages

The plugin's own words (the tooltip and four weather labels) come in all 50
Omarchy languages and follow the one you picked in Omarchy. Everything else
in the card uses Omarchy's own translations. The translations here were
written by a machine; corrections are welcome as a pull request to
`i18n/<language>.json`.

## Hotkeys (optional)

Omarchy's Calendar and World clock hotkeys point at the stock widgets. To
point them at this one, add to `~/.config/hypr/bindings.lua`:

```lua
o.rebind("SUPER + CTRL + ALT + D", "Calendar", { ipc = "io.github.coryabarnes.time-weather.calendar" })
o.rebind("SUPER + CTRL + ALT + E", "World clock", { ipc = "io.github.coryabarnes.time-weather.world" })
```

There is a `weather` one too, and `toggle`, `open` and `close`.

## Good to know

- Needs `jq` and a recent `curl`, both part of Omarchy.

- The three panels are copies of Omarchy's own (see [NOTICE.md](NOTICE.md)),
  so they don't change when Omarchy updates its originals, and a large
  Omarchy update could break this plugin until it is updated.
- It talks to the same services the stock widgets do: Open-Meteo and wttr.in
  for weather, geo.omarchy.org to find your city when none is set, and GitHub
  for avatars when a person is written as `@handle`. Every download has a
  time limit and a size limit (1 MiB, 2 MiB for avatars).
- The clock format entries in the Omarchy menu still set the stock clock;
  right-click this widget to change its format.

## License

MIT. See [LICENSE](LICENSE) and [NOTICE.md](NOTICE.md).

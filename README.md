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

The widget stands in for the stock Clock, World clock and Weather items, so
take those three off the bar. This command does that and carries their
settings (your cities, people and clock format) over to the new widget. It
saves a copy of your bar settings first.

```bash
cd ~/.config/omarchy && cp shell.json shell.json.bak.before-time-weather && jq '
  def entry(id): [.bar.layout[][] | select(.id == id)][0] // {};
  (entry("omarchy.clock") + entry("omarchy.elsewhen") + entry("omarchy.weather")
    + entry("io.github.coryabarnes.time-weather") | del(.id)
    | . + {id: "io.github.coryabarnes.time-weather"}) as $new
  | .bar.layout |= with_entries(.value |= map(
      select(.id != "io.github.coryabarnes.time-weather")
      | if .id == "omarchy.clock" then $new
        elif .id == "omarchy.elsewhen" or .id == "omarchy.weather" then empty
        else . end))
' shell.json.bak.before-time-weather > shell.json
```

## Remove

Put your old bar back, then remove the plugin:

```bash
cp ~/.config/omarchy/shell.json.bak.before-time-weather ~/.config/omarchy/shell.json
```

```bash
omarchy plugin remove io.github.coryabarnes.time-weather
```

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

## Hotkeys (optional)

Omarchy's Calendar and World clock hotkeys point at the stock widgets. To
point them at this one, add to `~/.config/hypr/bindings.lua`:

```lua
o.rebind("SUPER + CTRL + ALT + D", "Calendar", { ipc = "io.github.coryabarnes.time-weather.calendar" })
o.rebind("SUPER + CTRL + ALT + E", "World clock", { ipc = "io.github.coryabarnes.time-weather.world" })
```

There is a `weather` one too, and `toggle`, `open` and `close`.

## Good to know

- The three panels are copies of Omarchy's own (see [NOTICE.md](NOTICE.md)),
  so they don't change when Omarchy updates its originals, and a large
  Omarchy update could break this plugin until it is updated.
- It talks to the same services the stock widgets do: Open-Meteo and wttr.in
  for weather, geo.omarchy.org to find your city when none is set, and GitHub
  for avatars when a person is written as `@handle`.
- The clock format entries in the Omarchy menu still set the stock clock;
  right-click this widget to change its format.

## License

MIT. See [LICENSE](LICENSE) and [NOTICE.md](NOTICE.md).

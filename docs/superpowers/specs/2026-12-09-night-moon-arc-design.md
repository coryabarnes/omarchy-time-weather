# Night: the moon crosses the sun arc

## Why
After sunset the weather card's sun arc stops: the sun sits dimmed on the horizon until
morning. Cory wants the card to keep moving at night.

## Goals
- From sunset to the next sunrise, the moon travels the arc the sun used, left to right.
- The moon shows tonight's phase.
- The arc keeps telling you something: how much of the night has passed.

## Non-goals
- The moon's real position in the sky (real moonrise and moonset). The arc is a night
  timeline, not an astronomical moon path.
- Changes to the world clock, calendar or bar.

## Anti-goals
- A night look that fights the day look: same arc, horizon, sizes and glide.
- New network requests or new data sources.

## Approaches
1. **The moon takes over the arc** (picked). Reuses the world clock's moon drawing and the
   sunrise and sunset already fetched.
2. The sun continues on a path below the horizon. True to the sun, but makes the card taller
   or squashes the arc, and an underground sun reads oddly.
3. The real moon path. Most accurate, but Open-Meteo has no moon times, so it needs a new
   source or the math for them, and on nights the moon isn't up the arc is empty again.

Cory picked 1.

## Design
- **Night** is any time before today's sunrise or after today's sunset at the place shown.
- **After sunset:** the night runs from today's sunset to tomorrow's sunrise. Tomorrow's
  sunrise comes from the forecast already fetched (it covers six days).
- **Before sunrise:** the night runs from last night's sunset to today's sunrise. The forecast
  starts today, so last night's sunset is taken as today's sunset. That's off by a minute or
  two at most, and it saves changing the request. *(Claude's call.)*
- **The moon** is the world clock's `MoonDot`, drawn in tonight's phase from
  `GlobeModel.moonPhase`, the same size as the sun. Its travelled path and soft glow use the
  theme's foreground color instead of the accent, so night looks cooler than day.
  *(Claude's call.)*
- **The labels** switch to the sunset time on the left and the sunrise time on the right.
- **At sunrise and sunset** the sun and moon cross-fade with the same 300 ms glide the arc
  already uses.
- **Missing data** (no tomorrow in the forecast, polar day or night): fall back to today's
  behavior, the dimmed sun on the horizon.
- **The math** for night progress goes in `weather/Model.js`, with tests in
  `tests/model.test.js`.

## Left to the builder
- Exact opacities for the moon's path and glow, checked by eye in both a light and a dark theme.
- The version bump and CHANGELOG entry.

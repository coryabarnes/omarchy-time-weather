# Changelog

## 1.4.0 (2026-12-09)

- At night the moon, in tonight's phase, crosses the sun arc from sunset to
  the next sunrise.

## 1.3.0 (2026-12-09)

- Sun path in the card: an arc from sunrise to sunset with the sun where it
  is now, in the weather place's own time.
- The big weather icon moves: clouds drift, rain and snow fall, a storm
  flickers. Still when Omarchy's animations are off.
- Settings by command, no file to edit: `showWeather`, `sunArc`,
  `animateIcon`, `unit`, `hour24`, `refreshMinutes`, `globeEnabled`. They
  are declared in `manifest.json` too.
- One `unit` setting covers both the weather and the world clock.
- The plugin's own words in all 50 Omarchy languages.
- Tests for the weather helpers.

## 1.2.2 (2026-12-09)

- Restore brings back only the stock widgets that were replaced. One you have
  already put back yourself stays where it is, and one your bar never had is
  not added.
- A bar switched with the version 1.1 README command is recovered from its
  backup even when a stock widget is already back on the bar.
- Tests for the switch and restore scripts (`tests/run.sh`).

## 1.2.1 (2026-12-09)

- Restore recovers where the stock widgets were, and their own settings, from
  the backup the version 1.1 README command made.

## 1.2.0 (2026-12-09)

- `scripts/switch-bar.sh` and `scripts/restore-bar.sh` replace the README
  commands. They change only the bar entries involved, check the result
  before it replaces your settings, and swap the file in one step.
- Every download has a size limit.

## 1.1.0 (2026-12-09)

- First public version: the date, time and weather as one bar item, and one
  card with the world clock, calendar and forecast.

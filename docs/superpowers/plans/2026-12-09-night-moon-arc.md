# Night Moon Arc Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** From sunset to the next sunrise, the moon, drawn in tonight's phase, travels the weather card's sun arc.

**Architecture:** The night math goes in `weather/Model.js` as a pure function, tested with node. `weather/SunArc.qml` gets a night mode that draws the world clock's `MoonDot` on the same arc. `weather/Panel.qml` passes in tomorrow's sunrise and the moon phase.

**Tech Stack:** QML (Quickshell, Qt 6), plain JavaScript, node for the tests.

**Spec:** `docs/superpowers/specs/2026-12-09-night-moon-arc-design.md`

## Global Constraints

- No new network requests or data sources. Tomorrow's sunrise comes from the forecast already fetched (`forecast_days=6`).
- Before dawn, last night's sunset is today's sunset.
- The moon is `elsewhen/MoonDot.qml`, the same size as the sun. Its phase comes from `GlobeModel.moonPhase(ms)`.
- At night, the moon's travelled path and glow use the theme foreground, never the accent.
- The labels read sunset time on the left and sunrise time on the right.
- Missing data falls back to today's dimmed sun on the horizon.
- The sun/moon swap uses the arc's existing 300 ms glide (`Style.duration(300)`).
- American spelling in comments and the CHANGELOG.
- Work on the `next` branch. Pushing waits for Cory.

## Review Focus

1. **Midnight:** at 23:59 and 00:01 the moon is in nearly the same place (progress ≈ the same). Test in Task 1.
2. **The exact sunset minute:** `now == sunset` is still day, as `SunArc.up` already counts it, and the next minute is night with progress just above 0. Test in Task 1.
3. **The last forecast day:** no row after today (`nextSunrise` null) after sunset gives null, so it falls back. Test in Task 1.
4. **Polar or bad data:** sunset at or before sunrise gives null. Test in Task 1.
5. **Card opened at night:** the moon glides in from the left like the sun does by day, not from wherever the sun was. Checked by eye in Task 2.

---

### Task 1: Night math in Model.js

**Files:**
- Modify: `weather/Model.js`: `openMeteoToday` (about line 378), a new `nightArc`, and `module.exports` (about line 339)
- Test: `tests/model.test.js`

**Interfaces:**
- Produces: `openMeteoToday(...)` also returns `nextSunrise: {hour, minute} | null`, read from the row after today.
- Produces: `nightArc(riseMinutes, setMinutes, nextRiseMinutes, nowMinutes)`, which returns `{ progress, fromMinutes, toMinutes }` or `null`. All values are minutes of the day. `nextRiseMinutes` may be `null`. `fromMinutes` is the sunset used and `toMinutes` the sunrise used, for the labels.

- [ ] **Step 1: Write the failing tests** (append before the final `console.log`)

```js
// openMeteoToday: tomorrow's sunrise rides along for the night arc.
assert.deepStrictEqual(today.nextSunrise, { hour: 7, minute: 18 })
assert.strictEqual(Model.openMeteoToday(report, "2026-12-10").nextSunrise, null)

// nightArc: progress through the night from sunset to the next sunrise.
// rise 7:17 = 437, set 17:36 = 1056, next rise 7:18 = 438; night is 822 minutes after sunset.
assert.strictEqual(Model.nightArc(437, 1056, 438, 720), null)          // midday
assert.strictEqual(Model.nightArc(437, 1056, 438, 1056), null)         // the sunset minute is still day
assert.strictEqual(Model.nightArc(437, 1056, 438, 437), null)          // the sunrise minute is day
const dusk = Model.nightArc(437, 1056, 438, 1057)
assert.ok(dusk.progress > 0 && dusk.progress < 0.01)
assert.strictEqual(dusk.fromMinutes, 1056); assert.strictEqual(dusk.toMinutes, 438)
assert.ok(Math.abs(Model.nightArc(437, 1056, 438, 1260).progress - 204 / 822) < 1e-9)
// Before dawn: last night's sunset is today's, and the night ends at today's sunrise.
const lateNight = Model.nightArc(437, 1056, 438, 1439).progress
const earlyMorning = Model.nightArc(437, 1056, 438, 1).progress
assert.ok(Math.abs(earlyMorning - lateNight) < 0.005)                  // midnight doesn't jump
const dawn = Model.nightArc(437, 1056, 438, 400)
assert.ok(Math.abs(dawn.progress - (384 + 400) / 821) < 1e-9)
assert.strictEqual(dawn.fromMinutes, 1056); assert.strictEqual(dawn.toMinutes, 437)
// Fall back to the dimmed sun.
assert.strictEqual(Model.nightArc(437, 1056, null, 1200), null)        // no tomorrow in the forecast
assert.strictEqual(Model.nightArc(437, 437, 438, 1200), null)          // polar day or night
assert.strictEqual(Model.nightArc(NaN, 1056, 438, 1200), null)
```

- [ ] **Step 2: Run the tests to see them fail**

Run: `node tests/model.test.js`
Expected: an `AssertionError` on `today.nextSunrise` (undefined).

- [ ] **Step 3: Implement them in `weather/Model.js`**

In `openMeteoToday`, add `nextSunrise: clock(daily.sunrise && daily.sunrise[i + 1] !== undefined ? daily.sunrise[i + 1] : null)`.

Add `nightArc` with a comment in the file's style, and export it. Return null unless all four values are finite numbers, and `setMinutes > riseMinutes`. After sunset (`now > set`), the night runs from `set` to `nextRise`, and needs `nextRise`. Before sunrise (`now < rise`), it runs from `set` to `rise`. Otherwise return null.

```
length  = (1440 - set) + to
elapsed = now > set ? now - set : (1440 - set) + now
progress = clamp(elapsed / length, 0, 1)
```

- [ ] **Step 4: Run the tests to see them pass**

Run: `node tests/model.test.js && bash tests/run.sh`
Expected: `Model helpers: all passed`, and run.sh exits 0.

- [ ] **Step 5: Commit**

```bash
git add weather/Model.js tests/model.test.js
git commit -m "Night arc math: progress from sunset to the next sunrise"
```

### Task 2: The moon on the arc, a release note and a version bump

**Files:**
- Modify: `weather/SunArc.qml`, `weather/Panel.qml:711-725` (the `SunArc { }` block), `manifest.json` (`"version": "1.4.0"`), `CHANGELOG.md` (a new `## 1.4.0 (2026-12-09)` entry at the top)

**Interfaces:**
- Consumes: `Model.nightArc`, and `todayExtras.nextSunrise` from Task 1. `MoonDot { phase: real; color: color }` from `elsewhen/MoonDot.qml`. `GlobeModel.moonPhase(ms) -> real`.
- Produces: new `SunArc` properties: `nextSunrise: var` (`{hour, minute}`), `nextSunriseText: string`, `moonPhase: real`.

- [ ] **Step 1: The night mode in `SunArc.qml`**

`import "Model.js" as Model` and `import "../elsewhen"`. Add `readonly property var night: Model.nightArc(riseMinutes, setMinutes, nextSunrise ? nextSunrise.hour * 60 + nextSunrise.minute : null, nowMinutes)`. `progress` becomes `night ? night.progress : <today's formula>`, so `drawn`, its glide and the "opening the card sends it along its path" behavior carry over unchanged. At night:
- **The travelled path:** foreground at 0.55 opacity, not transparent.
- **The sun:** both sun rectangles fade to 0 with a 300 ms `Behavior on opacity`.
- **The moon:** a `MoonDot` the size of the sun, centered at `(sunX, sunY)`, `color: arc.foreground`, `phase: arc.moonPhase`, faded in the same way.
- **The glow:** foreground at 0.12 instead of the accent's 0.22.
- **The labels:** left is `sunsetText`, right is `night.toMinutes === riseMinutes ? sunriseText : nextSunriseText`.

When `night` is null and `up` is false, the dimmed-sun fallback stays as it is. Update the header comment to describe the night.

- [ ] **Step 2: Wire it in `Panel.qml`**

On the `SunArc`: `nextSunrise: root.todayExtras ? root.todayExtras.nextSunrise : null`, `nextSunriseText: root.todayExtras && root.todayExtras.nextSunrise ? root.clockText(root.todayExtras.nextSunrise) : ""`, `moonPhase: GlobeModel.moonPhase(root.nowMs)`. Import `"../elsewhen/GlobeModel.js" as GlobeModel` if Panel doesn't already.

- [ ] **Step 3: Check it loads and looks right**

Run: `node tests/model.test.js`. Then restart the bar (`omarchy restart shell`), open the weather card, and check the journal for QML errors from `SunArc.qml` or `MoonDot`: `journalctl --user --since -2min | grep -i -E 'SunArc|MoonDot'`
Expected: no errors.

To see night by day, temporarily set `nowMinutes: 1260` in Panel's `SunArc` block. Open the card and screenshot it with `grim`: the moon should sit about a quarter of the way along the arc, the path behind it lit in foreground, and the labels reading the sunset time and tomorrow's sunrise. Then try `nowMinutes: 1` (just past halfway) and `nowMinutes: 400` (near the right end). Check that closing and reopening the card glides the moon in from the left. Revert the temporary line and confirm with `git diff weather/Panel.qml`.

- [ ] **Step 4: Version and CHANGELOG**

Set `manifest.json` `"version"` to `"1.4.0"`. Add a CHANGELOG entry: "At night the moon, in tonight's phase, crosses the sun arc from sunset to the next sunrise."

- [ ] **Step 5: Commit**

```bash
git add weather/SunArc.qml weather/Panel.qml manifest.json CHANGELOG.md docs/superpowers
git commit -m "Release 1.4.0: the moon crosses the sun arc at night"
```

// Tests for the helpers this plugin added to weather/Model.js.
//   node tests/model.test.js
const assert = require("node:assert")
const path = require("node:path")
const Model = require(path.join(__dirname, "..", "weather", "Model.js"))

// iconMotion: every glyph the panel can show has a motion, and the clear,
// rain, snow and storm ones their own.
assert.strictEqual(Model.iconMotion(""), "")
assert.strictEqual(Model.iconMotion(Model.iconForCode(113, false)), "sun")
assert.strictEqual(Model.iconMotion(Model.iconForCode(113, true)), "moon")
assert.strictEqual(Model.iconMotion(Model.iconForCode(119, false)), "cloud")
assert.strictEqual(Model.iconMotion(Model.iconForCode(143, true)), "cloud")
assert.strictEqual(Model.iconMotion(Model.iconForOpenMeteoCode(61, false)), "rain")
assert.strictEqual(Model.iconMotion(Model.iconForOpenMeteoCode(65, true)), "rain")
assert.strictEqual(Model.iconMotion(Model.iconForOpenMeteoCode(73, false)), "snow")
assert.strictEqual(Model.iconMotion(Model.iconForOpenMeteoCode(95, false)), "storm")
assert.strictEqual(Model.iconMotion("<img src=x>"), "cloud")

// minuteOfDayAt: the place's own clock, whatever this machine's time zone.
const noonUtc = Date.UTC(2026, 11, 9, 12, 0)
assert.strictEqual(Model.minuteOfDayAt({ utc_offset_seconds: 0 }, noonUtc), 720)
assert.strictEqual(Model.minuteOfDayAt({ utc_offset_seconds: -21600 }, noonUtc), 360)
assert.strictEqual(Model.minuteOfDayAt({ utc_offset_seconds: 39600 }, noonUtc), 1380)
assert.strictEqual(Model.minuteOfDayAt({ utc_offset_seconds: 46800 }, noonUtc), 60)
assert.strictEqual(Model.minuteOfDayAt({ utc_offset_seconds: -43200 }, Date.UTC(2026, 11, 9, 1, 30)), 810)
const local = new Date(noonUtc)
assert.strictEqual(Model.minuteOfDayAt(null, noonUtc), local.getHours() * 60 + local.getMinutes())
assert.strictEqual(Model.minuteOfDayAt({ utc_offset_seconds: "junk" }, noonUtc), local.getHours() * 60 + local.getMinutes())

// unitSetting: the weather's spelling or the world clock's.
assert.strictEqual(Model.unitSetting("imperial", ""), "imperial")
assert.strictEqual(Model.unitSetting("", "F"), "imperial")
assert.strictEqual(Model.unitSetting(" Metric ", "F"), "metric")
assert.strictEqual(Model.unitSetting("", "c"), "metric")
assert.strictEqual(Model.unitSetting("", ""), "")
assert.strictEqual(Model.unitSetting("kelvin", ""), "")

// openMeteoToday: today's row only, and times as hour and minute.
const report = { daily: {
  time: ["2026-12-09", "2026-12-10"],
  temperature_2m_max: [20, 21], temperature_2m_min: [10, 11],
  precipitation_probability_max: [2, 80],
  sunrise: ["2026-12-09T07:17", "2026-12-10T07:18"], sunset: ["2026-12-09T17:36", "2026-12-10T17:36"]
} }
const today = Model.openMeteoToday(report, "2026-12-09")
assert.deepStrictEqual(today.sunrise, { hour: 7, minute: 17 })
assert.deepStrictEqual(today.sunset, { hour: 17, minute: 36 })
assert.strictEqual(today.rain, "2")
assert.strictEqual(Model.openMeteoToday(report, "2026-12-25"), null)
assert.strictEqual(Model.openMeteoToday(null, "2026-12-09"), null)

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

console.log("Model helpers: all passed")

#!/bin/bash
# Tests for scripts/switch-bar.sh and scripts/restore-bar.sh. Each case runs
# against a settings file in a temporary folder; nothing of yours is touched.
#   tests/run.sh
set -uo pipefail

ROOT="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
ID="io.github.coryabarnes.time-weather"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
failures=0
count=0

# A bar as Omarchy ships it, with a setting only the stock weather has
# ("stockOnly") and a neighbour on each side that must never change.
stock_bar() {
  cat <<'JSON'
{
  "theme": {"name": "kept"},
  "bar": {
    "position": "top",
    "layout": {
      "left": [{"id": "omarchy.workspaces"}],
      "center": [{"id": "omarchy.clock", "format": "HH:mm"}],
      "centerEnd": [
        {"id": "omarchy.elsewhen", "cities": [{"name": "Tokyo"}]},
        {"id": "omarchy.weather", "unit": "C", "stockOnly": 7},
        {"id": "omarchy.media"}
      ],
      "right": [{"id": "omarchy.battery"}]
    }
  }
}
JSON
}

# What the version 1.1 README command left: one combined entry, no stock ones.
migrated_bar() {
  stock_bar | jq --arg id "$ID" '
    .bar.layout.center = [{id: $id, format: "ddd HH:mm", cities: [{name: "Tokyo"}, {name: "Lima"}], unit: "C"}]
    | .bar.layout.centerEnd = [{id: "omarchy.media"}]'
}

begin() {
  count=$((count + 1))
  name="$1"
  dir="$WORK/$count"
  mkdir -p "$dir/state"
  export OMARCHY_SHELL_CONFIG="$dir/shell.json" XDG_STATE_HOME="$dir/state"
  cfg="$OMARCHY_SHELL_CONFIG"
}

check() {
  if "${@:2}"; then return 0; fi
  failures=$((failures + 1))
  echo "FAIL: $name: $1"
}

same() { [[ "$(jq -cS . "$1")" == "$(jq -cS . "$2")" ]]; }
ids() { jq -c "[.bar.layout.$2[].id]" "$1"; }
is() { [[ $1 == "$2" ]]; }
switch_bar() { "$ROOT/scripts/switch-bar.sh" >"$dir/out" 2>&1; }
restore_bar() { "$ROOT/scripts/restore-bar.sh" >"$dir/out" 2>&1; }

begin "switch, then restore, gives the bar back unchanged"
stock_bar >"$cfg"; cp "$cfg" "$dir/original"
check "switch runs" switch_bar
check "one combined entry in the clock's place" is "$(ids "$cfg" center)" "[\"$ID\"]"
check "stock entries gone, neighbour kept" is "$(ids "$cfg" centerEnd)" '["omarchy.media"]'
check "settings carried over" is "$(jq -c '.bar.layout.center[0] | [.format, .unit, .cities[0].name]' "$cfg")" '["HH:mm","C","Tokyo"]'
check "first copy kept" same "$cfg.before-time-weather" "$dir/original"
check "restore runs" restore_bar
check "bar is as it was" same "$cfg" "$dir/original"

begin "switch twice changes nothing the second time"
stock_bar >"$cfg"
switch_bar; cp "$cfg" "$dir/once"
check "second run succeeds" switch_bar
check "same result" same "$cfg" "$dir/once"

begin "restore keeps settings changed since the switch"
stock_bar >"$cfg"; switch_bar
jq '.bar.layout.center[0].format = "h:mm AP" | .bar.layout.center[0].unit = "F"' "$cfg" >"$dir/t" && mv "$dir/t" "$cfg"
check "restore runs" restore_bar
check "clock has the new format" is "$(jq -r '.bar.layout.center[0].format' "$cfg")" "h:mm AP"
check "weather has the new unit and its own setting" is "$(jq -c '.bar.layout.centerEnd[1] | [.id, .unit, .stockOnly]' "$cfg")" '["omarchy.weather","F",7]'
check "clock did not get weather settings" is "$(jq -c '.bar.layout.center[0] | has("unit")' "$cfg")" "false"

begin "a version 1.1 switch is recovered from its backup"
stock_bar >"$cfg.bak.before-time-weather"; migrated_bar >"$cfg"
check "restore runs" restore_bar
check "clock is back" is "$(ids "$cfg" center)" '["omarchy.clock"]'
check "the others are back in order" is "$(ids "$cfg" centerEnd)" '["omarchy.elsewhen","omarchy.weather","omarchy.media"]'
check "stock-only setting kept" is "$(jq -c '.bar.layout.centerEnd[1].stockOnly' "$cfg")" "7"
check "cities added since are kept" is "$(jq -c '.bar.layout.centerEnd[0].cities | length' "$cfg")" "2"

# The same bar with the world clock moved to the left, carrying a setting of
# its own, so a restore that falls back to the stock places shows up.
moved_bar() {
  stock_bar | jq '.bar.layout.left += [{id: "omarchy.elsewhen", cities: [{name: "Tokyo"}], keep: 1}]
    | .bar.layout.centerEnd |= map(select(.id != "omarchy.elsewhen"))'
}

begin "version 1.1 switch, one stock widget already put back"
moved_bar >"$cfg.bak.before-time-weather"
migrated_bar | jq '.bar.layout.right = [{id: "omarchy.weather", unit: "F", mine: true}] + .bar.layout.right' >"$cfg"
check "restore runs" restore_bar
check "the weather stays where its owner put it" is "$(jq -c '.bar.layout.right[0]' "$cfg")" '{"id":"omarchy.weather","unit":"F","mine":true}'
check "only one weather" is "$(jq '[.bar.layout[][] | select(.id == "omarchy.weather")] | length' "$cfg")" "1"
check "clock back in place" is "$(ids "$cfg" center)" '["omarchy.clock"]'
check "world clock back where it was, with its own setting and the new cities" is "$(jq -c '.bar.layout.left[1] | [.id, .keep, (.cities | length)]' "$cfg")" '["omarchy.elsewhen",1,2]'
check "combined widget gone" is "$(jq --arg id "$ID" '[.bar.layout[][] | select(.id == $id)] | length' "$cfg")" "0"

begin "version 1.1 switch, one widget put back, then the switch script, then restore"
moved_bar >"$cfg.bak.before-time-weather"
migrated_bar | jq '.bar.layout.right = [{id: "omarchy.weather", unit: "F"}] + .bar.layout.right' >"$cfg"
check "switch runs" switch_bar
check "no stock widgets left" is "$(jq '[.bar.layout[][] | select(.id == "omarchy.clock" or .id == "omarchy.elsewhen" or .id == "omarchy.weather")] | length' "$cfg")" "0"
check "restore runs" restore_bar
check "clock back" is "$(ids "$cfg" center)" '["omarchy.clock"]'
check "world clock back where it was" is "$(jq -c '.bar.layout.left[1] | [.id, .keep]' "$cfg")" '["omarchy.elsewhen",1]'
check "weather back where it was put" is "$(jq -r '.bar.layout.right[0].id' "$cfg")" "omarchy.weather"

begin "a backup with two stock widgets brings back two, not three"
stock_bar | jq '.bar.layout.centerEnd |= map(select(.id != "omarchy.elsewhen"))' >"$cfg.bak.before-time-weather"
migrated_bar >"$cfg"
check "restore runs" restore_bar
check "no world clock added" is "$(jq '[.bar.layout[][] | select(.id == "omarchy.elsewhen")] | length' "$cfg")" "0"
check "clock and weather back" is "$(jq -c '[.bar.layout[][] | .id | select(. == "omarchy.clock" or . == "omarchy.weather")]' "$cfg")" '["omarchy.clock","omarchy.weather"]'

begin "a bar that never had the world clock gets two widgets back"
stock_bar | jq '.bar.layout.centerEnd |= map(select(.id != "omarchy.elsewhen"))' >"$cfg"; cp "$cfg" "$dir/original"
switch_bar
check "restore runs" restore_bar
check "bar is as it was" same "$cfg" "$dir/original"

begin "nothing remembered and no backup gives the stock three"
migrated_bar >"$cfg"
check "restore runs" restore_bar
check "clock where the widget was" is "$(ids "$cfg" center)" '["omarchy.clock"]'
check "the others beside it" is "$(ids "$cfg" centerEnd)" '["omarchy.elsewhen","omarchy.weather","omarchy.media"]'

begin "settings without a bar layout are refused and left alone"
echo '{"bar": {"layout": "nope"}}' >"$cfg"; cp "$cfg" "$dir/original"
check "switch refuses" bash -c '! "$0/scripts/switch-bar.sh" >/dev/null 2>&1' "$ROOT"
check "restore refuses" bash -c '! "$0/scripts/restore-bar.sh" >/dev/null 2>&1' "$ROOT"
check "file untouched" cmp -s "$cfg" "$dir/original"

begin "other widgets and settings never change"
stock_bar >"$cfg"
switch_bar
check "theme kept" is "$(jq -r '.theme.name' "$cfg")" "kept"
check "left and right kept" is "$(jq -c '[.bar.layout.left, .bar.layout.right]' "$cfg")" '[[{"id":"omarchy.workspaces"}],[{"id":"omarchy.battery"}]]'
check "no stray temporary files" is "$(find "$dir" -name 'shell.json.??????' | wc -l)" "0"

if (( failures )); then
  echo "$failures check(s) failed in $count cases"
  exit 1
fi
echo "All $count cases passed"

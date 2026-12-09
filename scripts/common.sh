# Shared by switch-bar.sh and restore-bar.sh. Sourced, not run.

ID="io.github.coryabarnes.time-weather"
CONFIG="${OMARCHY_SHELL_CONFIG:-$HOME/.config/omarchy/shell.json}"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy-time-weather"
SAVED="$STATE_DIR/stock-widgets.json"
BACKUP="$CONFIG.before-time-weather"

# The settings each stock widget owns, which this widget keeps in one entry.
KEYS='{
  "omarchy.clock": ["format", "formatAlt", "verticalFormat", "verticalFormatAlt", "weekStartDay", "birthYear", "lifeExpectancy"],
  "omarchy.elsewhen": ["cities", "zones", "here", "homeCity", "hour24", "offsetMode", "units", "globeEnabled", "smoothMotion"],
  "omarchy.weather": ["unit", "refreshMinutes"]
}'

fail() {
  printf 'time-weather: %s\n' "$*" >&2
  exit 1
}

check_config() {
  command -v jq >/dev/null || fail "jq is needed"
  [[ -f $CONFIG ]] || fail "no bar settings at $CONFIG"
  jq -e '.bar.layout | type == "object" and all(.[]; type == "array")' "$CONFIG" >/dev/null 2>&1 ||
    fail "$CONFIG has no bar layout this script understands; nothing was changed"
}

# Every bar widget id except the four this script moves, in order, one per
# line with its section: what must come out of a change exactly as it went in.
other_widgets() {
  jq -c --arg id "$ID" '[.bar.layout | to_entries[] | .key as $section | .value[]
    | select(.id != $id and .id != "omarchy.clock" and .id != "omarchy.elsewhen" and .id != "omarchy.weather")
    | [$section, .]]' "$1"
}

# Everything outside the bar layout, which no change here may touch.
outside_layout() {
  jq -cS 'del(.bar.layout)' "$1"
}

# Replaces the settings file with a checked new one in a single step, so the
# file is never empty or half-written, whatever interrupts this.
replace_config() {
  local next="$1"
  chmod --reference="$CONFIG" "$next" 2>/dev/null || true
  mv -f "$next" "$CONFIG"
}

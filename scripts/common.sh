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

# Where the stock widgets sit in a settings file, with their full entries.
stock_entries_in() {
  jq -c '[.bar.layout | to_entries[] | .key as $section | .value | to_entries[]
    | select(.value.id == "omarchy.clock" or .value.id == "omarchy.elsewhen" or .value.id == "omarchy.weather")
    | {section: $section, index: .key, entry: .value}]' "$1" 2>/dev/null
}

# Version 1.1 switched the bar with a command in the README that kept only a
# full copy of the old settings, shell.json.bak.before-time-weather, and
# recorded nothing else. When this widget is on the bar and nothing is
# recorded, read where the stock widgets were, and their own settings, from
# that copy (or from this script's own first copy), and record it for
# restore-bar.sh. A stock widget that is back on the bar already is left out:
# it stays where its owner put it.
recover_saved_from_backup() {
  [[ -s $SAVED ]] && jq -e 'type == "array" and length > 0' "$SAVED" >/dev/null 2>&1 && return 0
  jq -e --arg id "$ID" '[.bar.layout[][] | select(.id == $id)] | length > 0' "$CONFIG" >/dev/null 2>&1 || return 0

  local copy found present
  present=$(stock_entries_in "$CONFIG")
  for copy in "$CONFIG.bak.before-time-weather" "$BACKUP"; do
    [[ -f $copy ]] || continue
    jq -e '.bar.layout | type == "object" and all(.[]; type == "array")' "$copy" >/dev/null 2>&1 || continue
    found=$(stock_entries_in "$copy" | jq -c --argjson present "${present:-[]}" \
      '($present | map(.entry.id)) as $here | map(select(.entry.id as $i | $here | index($i) | not))')
    [[ -n $found && $found != "[]" ]] || continue

    mkdir -p "$STATE_DIR"
    local next
    next=$(mktemp "$STATE_DIR/.stock-widgets.XXXXXX")
    printf '%s\n' "$found" >"$next"
    mv -f "$next" "$SAVED"
    echo "Recovered where the stock widgets were from $copy."
    return 0
  done
  return 0
}

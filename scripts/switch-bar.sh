#!/bin/bash
# Puts Time & Weather on the bar in place of the stock Clock, World clock
# (Elsewhen) and Weather widgets, carrying their settings over.
#
# Only those bar entries change. The new settings are written to a temporary
# file and checked before they replace the real one, the stock entries are
# remembered so restore-bar.sh can put them back where they were, and a full
# copy of the settings as they were the first time is kept and never
# overwritten. Safe to run again.
set -euo pipefail
. "$(dirname "$(readlink -f "$0")")/common.sh"

check_config

stock=$(jq -c '[.bar.layout | to_entries[] | .key as $section | .value | to_entries[]
  | select(.value.id == "omarchy.clock" or .value.id == "omarchy.elsewhen" or .value.id == "omarchy.weather")
  | {section: $section, index: .key, entry: .value}]' "$CONFIG")
mine=$(jq --arg id "$ID" '[.bar.layout[][] | select(.id == $id)] | length' "$CONFIG")

if [[ $stock == "[]" ]]; then
  if (( mine > 0 )); then
    echo "Time & Weather is already on the bar and the stock widgets are off it. Nothing to do."
  else
    echo "Neither Time & Weather nor the stock widgets are on the bar. Add it with:"
    echo "  omarchy plugin enable $ID"
  fi
  exit 0
fi

next=$(mktemp "$CONFIG.XXXXXX")
trap 'rm -f "$next"' EXIT

jq --arg id "$ID" '
  def first_entry($wanted): [.bar.layout[][] | select(.id == $wanted)][0] // {};
  (first_entry("omarchy.clock") + first_entry("omarchy.elsewhen") + first_entry("omarchy.weather")
    + first_entry($id) + {id: $id}) as $merged
  # It takes the place of the clock; with no clock, its own; else that of the first stock widget.
  | ([.bar.layout[][] | .id] | if index("omarchy.clock") then "omarchy.clock"
     elif index($id) then $id
     elif index("omarchy.elsewhen") then "omarchy.elsewhen"
     else "omarchy.weather" end) as $slot
  | .bar.layout |= with_entries(.value |= (
      reduce .[] as $entry ({seen: false, out: []};
        if $entry.id == $slot and (.seen | not) then .seen = true | .out += [$merged]
        elif $entry.id == $id or $entry.id == "omarchy.clock" or $entry.id == "omarchy.elsewhen" or $entry.id == "omarchy.weather" then .
        else .out += [$entry] end)
      | .out))
' "$CONFIG" >"$next" || fail "could not work out the new bar; nothing was changed"

# The result must be whole and differ only as intended.
[[ -s $next ]] || fail "the new settings came out empty; nothing was changed"
jq -e --arg id "$ID" '
  ([.bar.layout[][] | select(.id == $id)] | length) == 1
  and ([.bar.layout[][] | select(.id == "omarchy.clock" or .id == "omarchy.elsewhen" or .id == "omarchy.weather")] | length) == 0
' "$next" >/dev/null || fail "the new bar did not come out as expected; nothing was changed"
[[ $(other_widgets "$next") == "$(other_widgets "$CONFIG")" ]] ||
  fail "the change would have touched other widgets; nothing was changed"
[[ $(outside_layout "$next") == "$(outside_layout "$CONFIG")" ]] ||
  fail "the change would have touched other settings; nothing was changed"

# The first full copy is the one from before this widget, so it is kept.
if [[ ! -e $BACKUP ]]; then
  cp -p "$CONFIG" "$BACKUP"
  echo "Saved your settings as they were: $BACKUP"
fi

# Where each stock widget sat, for restore-bar.sh. A widget remembered from an
# earlier run stays remembered unless it was just taken off again.
mkdir -p "$STATE_DIR"
saved_next=$(mktemp "$STATE_DIR/.stock-widgets.XXXXXX")
if [[ -s $SAVED ]] && jq -e 'type == "array"' "$SAVED" >/dev/null 2>&1; then
  jq -n --argjson now "$stock" --slurpfile before "$SAVED" \
    '($now | map(.entry.id)) as $ids | ($before[0] | map(select(.entry.id as $i | $ids | index($i) | not))) + $now' >"$saved_next"
else
  printf '%s\n' "$stock" >"$saved_next"
fi
mv -f "$saved_next" "$SAVED"

replace_config "$next"
trap - EXIT

echo "Time & Weather now stands in for the Clock, World clock and Weather on your bar."
echo "To undo: $(dirname "$(readlink -f "$0")")/restore-bar.sh"

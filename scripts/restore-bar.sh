#!/bin/bash
# Takes Time & Weather off the bar and puts the stock Clock, World clock
# (Elsewhen) and Weather widgets back where they were, with the settings as
# they are now (cities, people and clock format changed since are kept).
#
# Only those bar entries change: everything else in your settings stays as it
# is today. The new settings are written to a temporary file and checked
# before they replace the real one.
set -euo pipefail
. "$(dirname "$(readlink -f "$0")")/common.sh"

check_config

recover_saved_from_backup

saved="[]"
if [[ -s $SAVED ]] && jq -e 'type == "array"' "$SAVED" >/dev/null 2>&1; then
  saved=$(jq -c . "$SAVED")
fi

mine=$(jq --arg id "$ID" '[.bar.layout[][] | select(.id == $id)] | length' "$CONFIG")
if (( mine == 0 )) && [[ $saved == "[]" ]]; then
  echo "Time & Weather is not on the bar and there is nothing remembered to put back. Nothing to do."
  exit 0
fi

next=$(mktemp "$CONFIG.XXXXXX")
trap 'rm -f "$next"' EXIT

jq --arg id "$ID" --argjson saved "$saved" --argjson keys "$KEYS" '
  ([.bar.layout | to_entries[] | .key as $section | .value | to_entries[]
    | select(.value.id == $id) | {section: $section, index: .key, entry: .value}][0]) as $mine
  | [.bar.layout[][] | .id] as $present
  # Where each stock widget goes: where it was; with nothing remembered, the
  # clock where this widget is and the other two beside the clock, as Omarchy
  # ships them.
  | ["omarchy.clock", "omarchy.elsewhen", "omarchy.weather"] as $stock
  | [$stock | to_entries[] | .value as $sid | .key as $order
      | select($present | index($sid) | not)
      | ([$saved[] | select(.entry.id == $sid)][0]) as $was
      | {
          section: ($was.section // (if $sid == "omarchy.clock" then ($mine.section // "center") else "centerEnd" end)),
          index: ($was.index // (if $sid == "omarchy.clock" then ($mine.index // 0) else $order - 1 end)),
          entry: (($was.entry // {})
            + (($mine.entry // {}) | with_entries(select(.key as $k | $keys[$sid] | index($k))))
            + {id: $sid})
        }] as $back
  | .bar.layout |= with_entries(.value |= map(select(.id != $id)))
  | reduce ($back | sort_by(.index)[]) as $w (.;
      .bar.layout[$w.section] = ((.bar.layout[$w.section] // []) as $list
        | ([$w.index, ($list | length)] | min) as $at
        | $list[:$at] + [$w.entry] + $list[$at:]))
' "$CONFIG" >"$next" || fail "could not work out the new bar; nothing was changed"

[[ -s $next ]] || fail "the new settings came out empty; nothing was changed"
jq -e --arg id "$ID" '
  ([.bar.layout[][] | select(.id == $id)] | length) == 0
  and ([.bar.layout[][] | select(.id == "omarchy.clock")] | length) == 1
  and ([.bar.layout[][] | select(.id == "omarchy.elsewhen")] | length) == 1
  and ([.bar.layout[][] | select(.id == "omarchy.weather")] | length) == 1
' "$next" >/dev/null || fail "the new bar did not come out as expected; nothing was changed"
[[ $(other_widgets "$next") == "$(other_widgets "$CONFIG")" ]] ||
  fail "the change would have touched other widgets; nothing was changed"
[[ $(outside_layout "$next") == "$(outside_layout "$CONFIG")" ]] ||
  fail "the change would have touched other settings; nothing was changed"

replace_config "$next"
trap - EXIT
rm -f "$SAVED"
rmdir "$STATE_DIR" 2>/dev/null || true

echo "The Clock, World clock and Weather are back on your bar, and Time & Weather is off it."
echo "To remove the plugin: omarchy plugin remove $ID"
[[ -e $BACKUP ]] && echo "The copy of your settings from before it was installed is still at $BACKUP; delete it when you like."
exit 0

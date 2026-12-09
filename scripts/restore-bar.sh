#!/bin/bash
# Takes Time & Weather off the bar and puts the stock Clock, World clock
# (Elsewhen) and Weather widgets it replaced back where they were, with the
# settings as they are now (cities, people and clock format changed since are
# kept). Only the widgets it replaced come back, and one you have already put
# back yourself stays where it is. With nothing remembered, the three come
# back the way Omarchy ships them.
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
  # Which stock widgets come back: the remembered ones, each where it was.
  # With nothing remembered, all three: the clock where this widget is and
  # the other two beside the clock, as Omarchy ships them. One that is on the
  # bar already is left alone.
  | ["omarchy.clock", "omarchy.elsewhen", "omarchy.weather"] as $stock
  | [$stock | to_entries[] | .value as $sid | .key as $order
      | select($present | index($sid) | not)
      | ([$saved[] | select(.entry.id == $sid)][0]) as $was
      | select(($saved | length) == 0 or $was != null)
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
# The stock widgets on the new bar must be the ones there now plus the ones
# remembered (all three with nothing remembered), each once.
expected=$(jq -c --argjson saved "$saved" '
  [.bar.layout[][] | .id | select(. == "omarchy.clock" or . == "omarchy.elsewhen" or . == "omarchy.weather")] as $present
  | (if ($saved | length) == 0 then ["omarchy.clock", "omarchy.elsewhen", "omarchy.weather"] else $saved | map(.entry.id) end) as $back
  | $present + ($back - $present) | sort' "$CONFIG")
jq -e --arg id "$ID" --argjson expected "$expected" '
  ([.bar.layout[][] | select(.id == $id)] | length) == 0
  and ([.bar.layout[][] | .id | select(. == "omarchy.clock" or . == "omarchy.elsewhen" or . == "omarchy.weather")] | sort) == $expected
' "$next" >/dev/null || fail "the new bar did not come out as expected; nothing was changed"
[[ $(other_widgets "$next") == "$(other_widgets "$CONFIG")" ]] ||
  fail "the change would have touched other widgets; nothing was changed"
[[ $(outside_layout "$next") == "$(outside_layout "$CONFIG")" ]] ||
  fail "the change would have touched other settings; nothing was changed"

replace_config "$next"
trap - EXIT
rm -f "$SAVED"
rmdir "$STATE_DIR" 2>/dev/null || true

echo "Time & Weather is off your bar. Stock widgets on it now: $(jq -r 'map(sub("omarchy\\."; "")) | join(", ")' <<<"$expected")."
echo "To remove the plugin: omarchy plugin remove $ID"
[[ -e $BACKUP ]] && echo "The copy of your settings from before it was installed is still at $BACKUP; delete it when you like."
exit 0

#!/usr/bin/env bash
#
# Make every window but the focused one translucent.
#
#   dim-inactive <opacity>
#
# Follows Sway's window events: each time the focus moves, all windows get
# the given opacity (0 to 1) and the focused one goes back to 1. A window
# that opens without taking the focus is covered too. On exit every window
# is opaque again.

set -uo pipefail

opacity="${1:?usage: ${0##*/} <opacity>}"

focused() {
  swaymsg -t get_tree | jq -r 'first(.. | select(.focused? and .pid?) | .id) // empty'
}

apply() {
  local id
  id="$(focused)"
  swaymsg -q "[tiling] opacity $opacity; [floating] opacity $opacity${id:+; [con_id=$id] opacity 1}"
}

restore() { swaymsg -q "[tiling] opacity 1; [floating] opacity 1"; }
trap restore EXIT
trap 'exit 0' TERM INT

apply
while read -r _; do
  apply
done < <(swaymsg -t subscribe -m '["window"]' |
  jq --unbuffered -c 'select(.change == "focus" or .change == "new")')

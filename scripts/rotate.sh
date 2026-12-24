#!/usr/bin/env bash
# Turns the laptop's own screen, and the touchscreen and pen along with it.
#   rotate.sh normal|left-up|bottom-up|right-up [output]
# The names say which edge of the laptop points up. 'output' is only needed for
# a built-in screen that is not called eDP, LVDS or DSI.
set -euo pipefail

case "${1:-}" in
    normal)    turn=0 ;;
    left-up)   turn=1 ;;
    bottom-up) turn=2 ;;
    right-up)  turn=3 ;;
    *) echo "usage: rotate.sh normal|left-up|bottom-up|right-up [output]" >&2; exit 1 ;;
esac

screen="$(hyprctl monitors -j | jq -r --arg name "${2:-}" '
    [.[] | select(if $name != "" then .name == $name else .name | test("^(eDP|LVDS|DSI)-") end)][0]
    | if . then [.name, .transform, "\(.width)x\(.height)@\(.refreshRate)", "\(.x)x\(.y)", .scale] | @tsv else empty end')"
[[ -n "$screen" ]] || { echo "rotate.sh: the laptop's own screen is not on" >&2; exit 1; }
IFS=$'\t' read -r name now mode position scale <<<"$screen"

# Some tablets have a panel that is mounted sideways: your config turns it even
# in the normal position. Remember that turn. If the screen is not the way this
# script left it, the config was reloaded, and what is set now is the config's.
memory="${XDG_RUNTIME_DIR:?}/aether-rotation"
base="$now"
if [[ -r "$memory" ]]; then
    read -r saved_base left_at or_at <"$memory" || true
    [[ "$now" != "${left_at:-}" && "$now" != "${or_at:-}" ]] || base="$saved_base"
fi
transform=$(((base + turn) % 4))
[[ "$transform" != "$now" ]] || exit 0

# While Hyprland is busy, for example when the laptop wakes up, it can turn the
# screen and still not answer in time. So until it says ok, note both positions.
echo "$base $now $transform" >"$memory"

# Hyprland resets everything that a rule for a screen leaves out, so pass the
# current mode, position and scale along.
answer="$(hyprctl eval "
    hl.monitor({ output = '$name', mode = '$mode', position = '$position', scale = $scale, transform = $transform })
    hl.config({ input = { touchdevice = { transform = $transform }, tablet = { transform = $transform } } })
" 2>&1)" || true
[[ "$answer" == ok ]] || { echo "rotate.sh: Hyprland did not confirm: $answer" >&2; exit 1; }
echo "$base $transform" >"$memory"

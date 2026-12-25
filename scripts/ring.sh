#!/usr/bin/env bash
# A notification that stays and rings until you answer it, for a minute at most.
#   ring.sh <sound or ""> <icon> <title> <text> [name=Button]...
# Prints the name of the button that was pressed.
here="$(dirname "$(readlink -f "$0")")"
sound=$1 icon=$2 title=$3 text=$4
shift 4
buttons=()
for button in "$@"; do buttons+=(--action="$button"); done

if [[ -n $sound ]]; then
    (for _ in $(seq 24); do "$here/sound.sh" "$sound"; sleep 1.2; done) &
    ringing=$!
    trap 'pkill -P "$ringing"; kill "$ringing"' EXIT 2>/dev/null
fi
notify-send --app-name="Clock" --icon="$icon" --urgency=critical --hint=boolean:suppress-sound:true --wait "${buttons[@]}" -- "$title" "$text"

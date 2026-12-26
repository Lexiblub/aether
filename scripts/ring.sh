#!/usr/bin/env bash
# A notification that stays and rings until you answer it, for a minute at most.
#   ring.sh <sound or ""> <icon> <title> <text> [name=Button]...
# Prints the name of the button that was pressed.
here="$(dirname "$(readlink -f "$0")")"
sound=$1 icon=$2 title=$3 text=$4
shift 4
buttons=()
for button in "$@"; do buttons+=(--action="$button"); done

# Whatever ends this script also ends what it started, even if there is no time to clean up
ringing="" shown=""
end() {
    [[ -n $ringing ]] && pkill -P "$ringing"
    kill $ringing $shown
} 2>/dev/null
trap end EXIT
trap exit TERM INT HUP

if [[ -n $sound ]]; then
    (for _ in $(seq 24); do kill -0 $$ || exit; "$here/sound.sh" "$sound"; sleep 1.2; done) 2>/dev/null &
    ringing=$!
fi
setpriv --pdeathsig TERM notify-send --app-name="Clock" --icon="$icon" --urgency=critical --hint=boolean:suppress-sound:true --wait "${buttons[@]}" -- "$title" "$text" &
shown=$!
wait "$shown"

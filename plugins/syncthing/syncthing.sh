#!/usr/bin/env bash
# Asks the Syncthing of this laptop, with the key from its own settings.
#   syncthing.sh look                    everything as one JSON
#   syncthing.sh pause|resume|scan
#   syncthing.sh page                    the address of its page
# Exit codes: 127 = not installed, 3 = does not run
set -uo pipefail
for config in "${XDG_STATE_HOME:-$HOME/.local/state}/syncthing/config.xml" "${XDG_CONFIG_HOME:-$HOME/.config}/syncthing/config.xml" ""; do
    [[ -r $config ]] && break
done
[[ $config ]] || { command -v syncthing >/dev/null && exit 3 || exit 127; }
gui="$(sed -n '/<gui/,/<\/gui>/p' "$config")"
value() { sed -n "s#.*<$1>\(.*\)</$1>.*#\1#p" <<<"$gui" | head -n 1; }
address="$(value address)"
[[ $address =~ ^(0\.0\.0\.0|\[::\]|): ]] && address="127.0.0.1:${address##*:}"
[[ $gui == *'tls="true"'* ]] && site="https://$address" || site="http://$address"

# The key goes through stdin, never through the command line. Its certificate is its own, and
# it is this laptop that answers, so nobody could stand in between
ask() { printf 'header = "X-API-Key: %s"\n' "$(value apikey)" | curl -sS --fail --insecure --noproxy '*' --max-time 5 --config - "$@"; }

case $1 in
    page) printf '%s\n' "$site" ;;
    pause | resume) ask -X POST "$site/rest/system/$1" >/dev/null || exit 3 ;;
    scan) ask -X POST "$site/rest/db/scan" >/dev/null || exit 3 ;;
    look)
        me="$(ask "$site/rest/system/status")" || exit 3
        folders="$(ask "$site/rest/config/folders")" || exit 3
        states="$(jq -r '.[] | select(.paused | not) | .id | @uri' <<<"$folders" | while IFS= read -r id; do
            ask "$site/rest/db/status?folder=$id" | jq -c --arg id "$id" '{ ($id): { state, needBytes, globalBytes, errors: ([.errors, .pullErrors] | map(. // 0) | max) } }'
        done | jq -s 'add // {}')"
        jq -cn --argjson me "$me" --argjson folders "$folders" --argjson states "$states" \
            --argjson devices "$(ask "$site/rest/config/devices")" --argjson links "$(ask "$site/rest/system/connections")" '
            { folders: [$folders[] | { id, name: (if (.label // "") == "" then .id else .label end), path, paused } + ($states[.id | @uri] // {})],
              devices: [$devices[] | select(.deviceID != $me.myID) | { id: .deviceID, name: (if .name == "" then .deviceID[0:7] else .name end), paused, on: ($links.connections[.deviceID].connected // false) }] }' ;;
esac

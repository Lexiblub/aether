#!/usr/bin/env bash
# Asks Home Assistant, and tells it what to do.
#   home.sh list <address>                              JSON: [[id, name, state, room, brightness, temperature, wanted temperature, unit]…]
#   home.sh call <address> <domain>/<service> <JSON>
# Exit codes: 21 = no key, 22 = the key is refused, 6, 7 and 28 = no answer
set -uo pipefail
here=$(dirname "$(readlink -f "$0")")
what=$1 address=${2%/}
key=$("$here/../../scripts/secret.sh" get home 2>/dev/null)
[[ $key ]] || exit 21

# The key goes through a pipe, others could read it in the list of processes
ask() { printf 'header = "Authorization: Bearer %s"\n' "$key" | curl -sS --max-time 10 --config - -H "Content-Type: application/json" -w '\n%{http_code}' "$@"; }
answer=""
check() {       # check <curl's options…>: puts the answer into $answer
    local said code
    said=$(ask "$@") || return $?
    code=${said##*$'\n'} answer=${said%$'\n'*}
    case $code in 2*) return 0 ;; 401 | 403) return 22 ;; *) return 1 ;; esac
}

if [[ $what == call ]]; then
    check -X POST -d "$4" "$address/api/services/$3" >/dev/null
    exit
fi

kinds='["light","switch","input_boolean","fan","cover","lock","climate","media_player","vacuum","scene","script"]'
# Home Assistant makes the list short itself, and knows the rooms. That is only for administrators
template='{% set ns = namespace(out=[]) %}{% for s in states if s.domain in '$kinds' or (s.domain == "sensor" and s.attributes.device_class in ["temperature", "humidity"]) %}{% if not is_hidden_entity(s.entity_id) %}{% set ns.out = ns.out + [[s.entity_id, s.name, s.state, area_name(s.entity_id) or "", s.attributes.brightness | default(none), s.attributes.current_temperature | default(none), s.attributes.temperature | default(none), s.attributes.unit_of_measurement | default("")]] %}{% endif %}{% endfor %}{{ ns.out | to_json }}'
if check -X POST -d "$(jq -n --arg template "$template" '$ARGS.named')" "$address/api/template" && [[ $answer == '['* ]]; then
    printf '%s\n' "$answer"
    exit
fi
check "$address/api/states" || exit $?
jq -c --argjson kinds "$kinds" '[.[] | (.entity_id | split(".")[0]) as $kind | select(($kinds | index($kind)) or ($kind == "sensor" and (.attributes.device_class | IN("temperature", "humidity"))))
    | [.entity_id, (.attributes.friendly_name // .entity_id), .state, "", .attributes.brightness, .attributes.current_temperature, .attributes.temperature, (.attributes.unit_of_measurement // "")]]' <<<"$answer"

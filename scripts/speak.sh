#!/usr/bin/env bash
# Reads the text from its input aloud. Ends when it is done, and with it the voice.
#   speak.sh <words per minute> [language, such as de]
#   speak.sh --who        which program does it: own, piper-tts, espeak-ng, spd-say, or nothing
#   speak.sh --voices     the languages that there are, as <short name> <tab> <name>
# AETHER_SPEAK can be a command of your own. It gets the text as its input.
set -uo pipefail
own="${AETHER_SPEAK:-}"
speed="${1:-175}" language="${2:-}"

# Voices of Piper sound like a person. They come from the AUR (piper-voices-…), or you put them here
piper_voices() {
    find -L /usr/share/piper-voices "${XDG_DATA_HOME:-$HOME/.local/share}/aether-data/voices" -name '*.onnx' 2>/dev/null | sort
}
who() {
    if [[ $own ]]; then echo own
    elif command -v piper-tts >/dev/null && [[ $(piper_voices) ]]; then echo piper-tts
    elif command -v espeak-ng >/dev/null; then echo espeak-ng
    elif command -v spd-say >/dev/null; then echo spd-say
    fi
}

case "$speed" in
    --who) who; exit ;;
    --voices)
        case "$(who)" in
            piper-tts) piper_voices | sed 's/.*\/\([a-z]*\)_[^/]*$/\1/' | sort -u | sed 's/.*/&\t&/' ;;
            espeak-ng) espeak-ng --voices | awk 'NR > 1 && $2 ~ /^[a-z]+(-[a-z]+)?$/ && !seen[$2]++ { name = $4; gsub(/_/, " ", name); print $2 "\t" name }' ;;
        esac
        exit ;;
esac
[[ $speed =~ ^[0-9]+$ ]] || speed=175
[[ $language =~ ^[A-Za-z-]*$ ]] || language=""

program="$(who)"
set -m                                      # so that the job keeps its input, and stops as a whole
stop() {
    kill %1 2>/dev/null
    [[ $program == spd-say ]] && spd-say --cancel
    exit 143
}
trap stop TERM INT
case "$program" in
    own) bash -c "$own" & ;;
    piper-tts)
        voice="$(piper_voices | grep -E "/${language:-${LANG%%_*}}[_-]" | head -1)"
        [[ $voice ]] || voice="$(piper_voices | head -1)"
        rate="$(jq -r '.audio.sample_rate // 22050' "$voice.json" 2>/dev/null || echo 22050)"
        piper-tts --model "$voice" --length-scale "$(awk -v s="$speed" 'BEGIN { printf "%.2f", 175 / s }')" --output-raw |
            pw-cat --playback --raw --rate "$rate" --channels 1 --format s16 - & ;;
    espeak-ng) espeak-ng --stdin -s "$speed" ${language:+-v "$language"} & ;;
    spd-say)        # a line that begins with !-! would be a command for it
        sed 's/^!-!/ &/' | spd-say --pipe-mode --wait --rate "$(((speed - 175) / 2))" ${language:+--language "$language"} >/dev/null & ;;
    *) exit 4 ;;
esac
wait

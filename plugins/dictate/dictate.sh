#!/usr/bin/env bash
# Speech to text with whisper.cpp, all of it on this laptop.
#   dictate.sh listen <file>                      records until it gets a signal
#   dictate.sh write <file> <language> [model]    prints what was said, and removes the file
#   dictate.sh model [model]                      which model it uses
#   dictate.sh load <name>                        gets a model from the makers of whisper.cpp
set -uo pipefail
umask 077
own="${XDG_DATA_HOME:-$HOME/.local/share}/aether-data/whisper"

model() {
    local file
    for file in "${1:-}" "$own"/*.bin /usr/share/whisper.cpp-model*/*.bin /usr/share/whisper*/models/*.bin; do
        [[ -s $file ]] && { echo "$file"; return; }
    done
    return 1
}

case "${1:-}" in
    listen)
        exec timeout 5m pw-record --rate 16000 --channels 1 --format s16 --media-role Communication "$2" ;;
    write)
        trap 'rm -f -- "${sound:?}"' EXIT
        sound=$2
        for program in whisper-cli whisper-cpp; do command -v "$program" >/dev/null && break; done
        command -v "$program" >/dev/null || { echo "whisper.cpp is not installed" >&2; exit 1; }
        file="$(model "${4:-}")" || { echo "There is no model yet. The settings of this extension get one" >&2; exit 1; }
        # In a silent room it likes to make things up: "[BLANK_AUDIO]", "(music)", "*coughs*"
        "$program" --model "$file" --file "$sound" --language "${3:-auto}" --no-timestamps --no-prints --threads "$((($(nproc) + 1) / 2))" 2>/dev/null |
            sed -E 's/\[[^]]*\]//g; s/\([^)]*\)//g; s/\*[^*]*\*//g; s/  +/ /g; s/^[[:space:]]+//; s/[[:space:]]+$//' | grep -v '^$' | paste -sd' ' ;;
    model) model "${2:-}" ;;
    load)
        [[ $2 =~ ^[a-z0-9_.-]+$ ]] || exit 1
        mkdir -p "$own"
        if curl -fL --proto '=https' --max-time 1800 -o "$own/$2.part" "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-$2.bin" 2>/dev/null; then
            mv -- "$own/$2.part" "$own/$2.bin"
        else
            rm -f -- "${own:?}/${2:?}.part"
            exit 1
        fi ;;
    *) sed -n '2,6s/^# \?//p' "$0"; exit 1 ;;
esac

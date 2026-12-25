#!/usr/bin/env bash
# Records the screen. A bar button and a notification at the end show it: nothing is recorded secretly.
#
#   record.sh start [options]     toggle [options]     stop     status
#     --region "X,Y WxH"   only a part ("region" alone: choose it with slurp)
#     --screen NAME        this screen (default: the one in use)
#     --sound  --mic       what you hear, what you say
#     --gif                as a GIF, without sound
#     --frames N           pictures per second
#     --folder DIR
#
# Uses gpu-screen-recorder if it is installed, which hardly needs the processor, or wf-recorder.
set -uo pipefail

runtime="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
pidfile="$runtime/aether-record.pid"
state="$runtime/aether-recording"       # when it began, in seconds. Empty: nothing is running.

recording() { [[ -s $pidfile ]] && kill -0 "$(cat "$pidfile")" 2>/dev/null; }
tell() { timeout 1h notify-send --app-name=Aether --icon=video-x-generic "$@"; }

start() {
    recording && { echo "already recording" >&2; exit 1; }
    local region="" screen="" sound="" mic="" gif="" frames=30 folder="$HOME/Videos/Recordings"
    while (($#)); do
        case $1 in
            --region) region=$2; shift ;;
            --screen) screen=$2; shift ;;
            --frames) frames=$2; shift ;;
            --folder) folder=$2; shift ;;
            --sound) sound=1 ;;
            --mic) mic=1 ;;
            --gif) gif=1 ;;
            region) region="$(slurp -d)" || exit 0 ;;
        esac
        shift
    done
    [[ $gif ]] && sound="" mic=""
    [[ $screen ]] || screen="$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')"
    mkdir -p "$folder" && chmod 700 "$folder"
    umask 077
    local file log="$runtime/aether-record.log" command modules=()
    file="$folder/Recording_$(date +%Y-%m-%d_%H-%M-%S).mp4"

    if command -v gpu-screen-recorder >/dev/null; then
        command=(gpu-screen-recorder -f "$frames" -o "$file")
        if [[ $region =~ ^(-?[0-9]+),(-?[0-9]+)\ ([0-9]+)x([0-9]+)$ ]]; then
            command+=(-w region -region "${BASH_REMATCH[3]}x${BASH_REMATCH[4]}+${BASH_REMATCH[1]}+${BASH_REMATCH[2]}")
        else
            command+=(-w "$screen")
        fi
        case $sound$mic in
            11) command+=(-a "default_output|default_input") ;;
            1) command+=(-a "$([[ $sound ]] && echo default_output || echo default_input)") ;;
        esac
    elif command -v wf-recorder >/dev/null; then
        # Even sizes and plain colors, or many players can't show it
        command=(wf-recorder -f "$file" -r "$frames" -c libx264 -p preset=veryfast -x yuv420p -F "crop=trunc(iw/2)*2:trunc(ih/2)*2")
        if [[ $region ]]; then command+=(-g "$region"); else command+=(-o "$screen"); fi
        if [[ $sound && $mic ]]; then
            # Both go into a pretend loudspeaker, and that is what gets recorded
            modules+=("$(pactl load-module module-null-sink sink_name=aether_recording sink_properties=device.description=Recording)")
            modules+=("$(pactl load-module module-loopback sink=aether_recording source="$(pactl get-default-sink).monitor")")
            modules+=("$(pactl load-module module-loopback sink=aether_recording source="$(pactl get-default-source)")")
            command+=(--audio=aether_recording.monitor)
        elif [[ $sound ]]; then
            command+=("--audio=$(device SINK).monitor")
        elif [[ $mic ]]; then
            command+=("--audio=$(device SOURCE)")
        fi
    else
        tell "Recording needs a program" "Install wf-recorder or gpu-screen-recorder"
        exit 1
    fi

    "${command[@]}" >"$log" 2>&1 &
    local pid=$!
    echo "$pid" > "$pidfile"
    date +%s > "$state"
    trap '' INT
    wait "$pid"
    : > "$state"
    : > "$pidfile"
    for module in "${modules[@]}"; do pactl unload-module "$module" 2>/dev/null; done
    if [[ ! -s $file ]]; then
        tell --urgency=critical "The recording did not work" "$(grep -iE 'error|fail|cannot|unable' "$log" | tail -1 | cut -c1-200)"
        exit 1
    fi
    if [[ $gif ]]; then
        local picture="${file%.mp4}.gif"
        ffmpeg -v error -y -i "$file" -vf "fps=12,scale='min(1000,iw)':-1:flags=lanczos,split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=3" "$picture" && rm -f -- "$file" && file=$picture
    fi
    "$(dirname "$(readlink -f "$0")")/../bin/aether" event recording "$file" >/dev/null 2>&1
    case "$(tell --action=default=Open --action=open=Open --action=folder=Folder --action=copy=Copy --action=delete=Delete -- "Recording saved" "$(basename "$file"), $(du -h "$file" | cut -f1)")" in
        open | default) xdg-open "$file" ;;
        folder) xdg-open "$folder" ;;
        copy) printf 'file://%s\r\n' "$file" | wl-copy --type text/uri-list ;;     # paste it in a file manager or a chat
        delete) gio trash -- "$file" 2>/dev/null || rm -f -- "$file" ;;
    esac
}

# The name of the loudspeaker (SINK) or microphone (SOURCE) in use
device() { wpctl inspect "@DEFAULT_AUDIO_$1@" | sed -n 's/.*node\.name = "\(.*\)"/\1/p' | head -1; }

stop() {
    recording || { : > "$state"; echo "not recording" >&2; exit 1; }
    kill -INT "$(cat "$pidfile")"
}

case "${1:-toggle}" in
    start) shift; start "$@" ;;
    stop) stop ;;
    toggle) if recording; then stop; else shift; start "$@"; fi ;;
    status) if recording; then echo recording; else echo idle; fi ;;
    *) sed -n '2,12s/^# \{0,1\}//p' "$0" >&2; exit 1 ;;
esac

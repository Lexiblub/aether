#!/usr/bin/env bash
# Aether screen recorder: toggle | start | stop  (+ 'start region')
# State lives in XDG_RUNTIME_DIR (0700 tmpfs). Notifications on start AND stop.
set -euo pipefail

RUNTIME="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
PIDFILE="$RUNTIME/aether-record.pid"
METAFILE="$RUNTIME/aether-record.file"
NOTEFILE="$RUNTIME/aether-record.note"
DIR="$HOME/Videos/Recordings"

is_recording() { [[ -f "$PIDFILE" ]] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; }

start() {
    is_recording && { echo "already recording" >&2; exit 1; }
    mkdir -p "$DIR" && chmod 700 "$DIR"
    local file="$DIR/Recording_$(date +%Y-%m-%d_%H-%M-%S).mp4"
    local args=(-f "$file" -c libx264 -p preset=fast)
    if [[ "${1:-}" == "region" ]]; then
        local geom; geom="$(slurp -d)" || exit 0
        args+=(-g "$geom")
    else
        args+=(-o "$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')")
    fi
    wf-recorder "${args[@]}" >/dev/null 2>&1 &
    echo $! > "$PIDFILE"
    echo "$file" > "$METAFILE"
    chmod 600 "$PIDFILE" "$METAFILE"
    notify-send -a "Aether" -u critical -p "● Recording started" "Super+Shift+R to stop" > "$NOTEFILE"
}

stop() {
    is_recording || { echo "not recording" >&2; exit 1; }
    kill -INT "$(cat "$PIDFILE")" 2>/dev/null || true
    sleep 0.5
    local file=""; [[ -f "$METAFILE" ]] && file="$(cat "$METAFILE")"
    local note=""; [[ -f "$NOTEFILE" ]] && note="$(cat "$NOTEFILE")"
    rm -f "$PIDFILE" "$METAFILE" "$NOTEFILE"
    [[ -n "$file" && -f "$file" ]] && chmod 600 "$file"
    # It takes the place of "Recording started", which would stay otherwise
    notify-send -a "Aether" -r "${note:-0}" "Recording saved" "${file:-done}"
}

case "${1:-toggle}" in
    start)  start "${2:-}" ;;
    stop)   stop ;;
    status) is_recording && echo recording || echo idle ;;
    toggle) if is_recording; then stop; else start "${2:-}"; fi ;;
    *) echo "usage: record.sh [toggle|start [region]|stop|status]" >&2; exit 1 ;;
esac

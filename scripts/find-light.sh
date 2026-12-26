#!/usr/bin/env bash
# Prints the name of the light to control, or nothing if there is none.
#   find-light.sh screen      from /sys/class/backlight, e.g. intel_backlight
#   find-light.sh keyboard    from /sys/class/leds, e.g. tpacpi::kbd_backlight
set -euo pipefail
shopt -s nullglob

read_or() { local v; if v="$(cat "$1" 2>/dev/null)"; then printf '%s' "$v"; else printf '%s' "$2"; fi; }

case "${1:-}" in
    screen)
        # With two graphics cards there can be two. Prefer the one whose panel is
        # in use, then the kind that the kernel documentation recommends.
        best="" best_score=-1
        for dir in /sys/class/backlight/*; do
            [[ "$(read_or "$dir/max_brightness" 0)" -gt 0 ]] || continue
            case "$(read_or "$dir/type" raw)" in
                firmware) score=2 ;;
                platform) score=1 ;;
                *)        score=0 ;;
            esac
            [[ "$(read_or "$dir/device/enabled" unknown)" == disabled ]] || score=$((score + 10))
            if ((score > best_score)); then best="${dir##*/}" best_score=$score; fi
        done
        [[ -z "$best" ]] || echo "$best"
        ;;
    keyboard)
        for dir in /sys/class/leds/*kbd_backlight*; do
            [[ "$(read_or "$dir/max_brightness" 0)" -gt 0 ]] || continue
            echo "${dir##*/}"
            break
        done
        ;;
    *)
        echo "usage: find-light.sh screen|keyboard" >&2
        exit 1
        ;;
esac

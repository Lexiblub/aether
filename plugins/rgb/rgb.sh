#!/usr/bin/env bash
# Gives the lights a color.
#   rgb.sh <rrggbb> [command of your own, {color} becomes the color]
# Exit code 127 = there is no program for it
set -uo pipefail
color=${1#\#}
[[ $color =~ ^[0-9a-fA-F]{6}$ ]] || exit 1
if [[ ${2:-} ]]; then exec sh -c "${2//\{color\}/$color}"; fi

found=""
if command -v asusctl >/dev/null; then
    found=yes
    # The words for it changed from version to version
    asusctl aura effect static -c "$color" >/dev/null 2>&1 || asusctl aura static -c "$color" >/dev/null 2>&1 || asusctl led-mode static -c "$color" >/dev/null 2>&1
fi
if command -v openrgb >/dev/null; then
    found=yes
    timeout 60 openrgb --mode static --color "$color" >/dev/null 2>&1
fi
[[ $found ]] || exit 127

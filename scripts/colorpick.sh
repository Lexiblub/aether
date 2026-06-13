#!/usr/bin/env bash
# Aether color picker: pick a pixel, copy hex, notify.
set -euo pipefail
COLOR="$(hyprpicker --format=hex --no-fancy)" || exit 0
printf '%s' "$COLOR" | wl-copy
notify-send -a "Aether" "Color picked" "$COLOR copied to clipboard"

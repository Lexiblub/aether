#!/usr/bin/env bash
# Aether screenshot: region | window | screen
# Saves to ~/Pictures/Screenshots, copies to clipboard, fires a notification
# (transparency by design: no silent captures).
set -euo pipefail

MODE="${1:-region}"
DIR="$HOME/Pictures/Screenshots"
mkdir -p "$DIR" && chmod 700 "$DIR"
FILE="$DIR/Screenshot_$(date +%Y-%m-%d_%H-%M-%S).png"

case "$MODE" in
    region)
        GEOM="$(slurp -d)" || exit 0          # user cancelled
        grim -g "$GEOM" "$FILE"
        ;;
    window)
        GEOM="$(hyprctl activewindow -j | jq -r '"\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"')"
        grim -g "$GEOM" "$FILE"
        ;;
    screen)
        OUT="$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')"
        grim -o "$OUT" "$FILE"
        ;;
    *)
        echo "usage: screenshot.sh [region|window|screen]" >&2; exit 1
        ;;
esac

chmod 600 "$FILE"
wl-copy < "$FILE"
notify-send -a "Aether" -i "$FILE" "Screenshot captured" "Saved to $(basename "$FILE") and copied to clipboard"

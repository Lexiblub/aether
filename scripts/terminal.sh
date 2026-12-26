#!/usr/bin/env bash
# Opens a terminal, with a command in it if you give one.
#   terminal.sh [--hold] [command...]     --hold waits for Enter before it closes
# AETHER_TERMINAL is the one to use. Without it, the first one found.
set -euo pipefail

hold=0
[[ "${1:-}" != --hold ]] || { hold=1; shift; }
if ((hold)); then
    # shellcheck disable=SC2016
    set -- bash -c '"$@"; code=$?; echo; ((code == 0)) || echo "It ended with error $code."; read -r -p "Press Enter to close this window. " _' hold "$@"
fi

found=""
for terminal in ${AETHER_TERMINAL:-} kitty foot alacritty ghostty wezterm konsole gnome-terminal ptyxis kgx xfce4-terminal xterm; do
    command -v "${terminal%% *}" >/dev/null 2>&1 && { found="$terminal"; break; }
done
if [[ -z "$found" ]]; then
    notify-send -a Aether "No terminal found" "Install one, for example: sudo pacman -S kitty"
    exit 1
fi

(($#)) || exec "$found"
case "$(basename "$found")" in
    kitty | foot) exec "$found" "$@" ;;
    wezterm) exec "$found" start -- "$@" ;;
    gnome-terminal | ptyxis | kgx) exec "$found" -- "$@" ;;
    xfce4-terminal) exec "$found" -x "$@" ;;
    *) exec "$found" -e "$@" ;;
esac

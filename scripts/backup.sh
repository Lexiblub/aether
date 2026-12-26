#!/usr/bin/env bash
# All settings in one file, to keep them or to take them to another laptop. Passwords and keys
# are not in it: they are in the keyring. Neither are your notes, which are files in a folder of
# yours, nor speech models, which are large.
#   backup.sh save [file]     prints the name of the file
#   backup.sh show <file>     what is in it: a few lines for people. Fails if it is not such a file
#   backup.sh load <file>     only while Aether does not run. Prints where the old ones are now
#   backup.sh reset           the same, with the settings that Aether came with
set -euo pipefail
umask 077
config="${XDG_CONFIG_HOME:-$HOME/.config}/aether"
state="${XDG_STATE_HOME:-$HOME/.local/state}/aether"
data="${XDG_DATA_HOME:-$HOME/.local/share}/aether-data"
kept="$state-before"
# What the shell remembers, without what only belongs to this laptop or this moment
memory=(scheme.json wallpaper wallpapers.json colors.json timers.json usage.json)
yours=(calendar.ics todo.md)

work="$(mktemp -d)"
trap 'rm -rf -- "${work:?}"' EXIT

unpack() {
    local kind
    # Only plain files and folders, and only below these three
    while read -r kind _; do
        [[ $kind == [-d]* ]] || { echo "This file does not come from Aether" >&2; exit 1; }
    done < <(tar -tvzf "$1" 2>/dev/null || echo x)
    if tar -tzf "$1" | grep -qvE '^(config|state|data)(/|$)' || tar -tzf "$1" | grep -qE '(^|/)\.\.(/|$)'; then
        echo "This file does not come from Aether" >&2
        exit 1
    fi
    # The shell writes hyprland.lua itself, from hyprland.json
    tar --no-same-owner --no-same-permissions --exclude=config/hyprland.lua -xzf "$1" -C "$work"
    jq -e 'type == "object"' "$work/config/config.json" >/dev/null 2>&1 || { echo "There are no settings in this file" >&2; exit 1; }
}

# Puts the settings aside, and prints the folder
aside() {
    local to name
    to="$kept/$(date +%Y-%m-%d_%H-%M-%S)"
    mkdir -p "$to/state"
    [[ ! -d $config ]] || mv -- "$config" "$to/config"
    for name in "${memory[@]}"; do
        [[ ! -e $state/$name ]] || mv -- "$state/$name" "$to/state/"
    done
    echo "$to"
}

case "${1:-}" in
    save)
        file="${2:-$HOME/aether-settings-$(date +%Y-%m-%d).tar.gz}"
        mkdir -p "$work/state" "$work/data"
        # What links point to comes with it: they would point to nowhere on another laptop
        cp -rL -- "$config" "$work/config"
        for name in "${memory[@]}"; do [[ ! -f $state/$name ]] || cp -L -- "$state/$name" "$work/state/"; done
        for name in "${yours[@]}"; do [[ ! -f $data/$name ]] || cp -L -- "$data/$name" "$work/data/"; done
        tar --exclude='config/plugins/*/.git' --exclude=config/hyprland.lua -czf "$file" -C "$work" config state data
        echo "$file" ;;
    show)
        unpack "$2"
        echo "Saved on $(date -r "$2" '+%-d %B %Y, %H:%M')"
        # Everything in it that would run
        jq -r '[(.hooks.commands // [])[].command, ((.bar.buttons // [])[] | .command, .right, .middle, .text), ((.appearance.templates // [])[].run), ((.desktop.widgets // [])[].command)]
            | map(select(. != null and . != ""))[] | "Command: \(gsub("\\s+"; " ")[0:120])"' "$work/config/config.json"
        jq -r '(.autostart // [])[] | "Starts after the login: \(.command // "")"' "$work/config/hyprland.json" 2>/dev/null || true
        for name in "$work"/config/commands/* "$work"/config/plugins/*; do [[ ! -e $name ]] || echo "Program: ${name#"$work"/config/}"; done ;;
    load)
        unpack "$2"
        aside
        mkdir -p "$(dirname "$config")" "$state" "$data"
        cp -r -- "$work/config" "$config"
        cp -r -- "$work/state/." "$state/"
        for name in "${yours[@]}"; do
            [[ -f $work/data/$name ]] || continue
            [[ ! -f $data/$name ]] || cp -- "$data/$name" "$data/${name%.*}.before.${name##*.}"
            cp -- "$work/data/$name" "$data/"
        done ;;
    reset)
        aside ;;
    *) sed -n '2,8s/^# \?//p' "$0"; exit 1 ;;
esac

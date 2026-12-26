#!/usr/bin/env bash
# The programs that other desktops start after login: ~/.config/autostart and /etc/xdg/autostart.
#   autostart.sh login    what 'aether' runs after the login: your own list, then these if you want them
#   autostart.sh list     file <tab> name <tab> on|off
#   autostart.sh run      starts those that are on
#   autostart.sh set <file> on|off
mine="${XDG_CONFIG_HOME:-$HOME/.config}/autostart"
IFS=: read -ra shared <<<"${XDG_CONFIG_DIRS:-/etc/xdg}"

value() { sed -n "/^\[Desktop Entry\]/,/^\[/s/^$2=//p" "$1" | head -1; }

# Yours counts more than the one with the same name from the system
files() {
    local dir file; declare -A seen
    for dir in "$mine" "${shared[@]/%//autostart}"; do
        for file in "$dir"/*.desktop; do
            [[ -f $file && -z ${seen[${file##*/}]} ]] || continue
            seen[${file##*/}]=1
            echo "$file"
        done
    done
}

# For this desktop, and is the program there?
fits() {
    local only not try
    only="$(value "$1" OnlyShowIn)"; not="$(value "$1" NotShowIn)"; try="$(value "$1" TryExec)"
    [[ -z $only || ";$only;" == *";Hyprland;"* || ";$only;" == *";wlroots;"* ]] && [[ ";$not;" != *";Hyprland;"* ]] &&
        { [[ -z $try ]] || command -v "$try" >/dev/null; } && [[ -n $(value "$1" Exec) ]]
}

on() { [[ $(value "$1" Hidden) != true && $(value "$1" X-GNOME-Autostart-enabled) != false ]]; }

case "$1" in
    login)
        aether="${XDG_CONFIG_HOME:-$HOME/.config}/aether"
        while read -r command; do
            setsid sh -c "$command" >/dev/null 2>&1 </dev/null &
        done < <(jq -r '.autostart[]? | select(.on != false and (.command // "") != "") | .command | gsub("\n"; " ")' "$aether/hyprland.json" 2>/dev/null)
        [[ $(jq -r '.apps.autostart' "$aether/config.json" 2>/dev/null) == true ]] || exit 0
        # systemd does the same thing in sessions that uwsm starts
        ! systemctl --user --quiet is-active xdg-desktop-autostart.target 2>/dev/null || exit 0
        exec "$0" run
        ;;
    list)
        files | while read -r file; do
            fits "$file" && printf '%s\t%s\t%s\n' "${file##*/}" "$(value "$file" Name)" "$(on "$file" && echo on || echo off)"
        done
        ;;
    run)
        files | while read -r file; do
            fits "$file" && on "$file" || continue
            command="$(value "$file" Exec | sed 's/ *%[a-zA-Z]//g; s/%%/%/g')"
            setsid sh -c "exec $command" >/dev/null 2>&1 </dev/null &
            sleep 0.3
        done
        ;;
    set)
        [[ $2 =~ ^[^/]+\.desktop$ ]] || exit 1
        source="$(files | grep -F "/$2" | head -1)"
        [[ -n $source ]] || exit 1
        mkdir -p "$mine"
        [[ -f $mine/$2 ]] || cp -- "$source" "$mine/$2"
        sed -i '/^Hidden=/d; /^X-GNOME-Autostart-enabled=/d' "$mine/$2"
        if [[ $3 == off ]]; then
            sed -i '0,/^\[Desktop Entry\]/s//[Desktop Entry]\nHidden=true/' "$mine/$2"
        elif [[ $source != "$mine"/* ]] || cmp -s "$mine/$2" "/etc/xdg/autostart/$2"; then
            rm -f -- "$mine/$2"     # the same as the one from the system again
        fi
        ;;
    *) echo "usage: autostart.sh login | list | run | set <file> on|off" >&2; exit 1 ;;
esac

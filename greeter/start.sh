#!/usr/bin/env bash
# What greetd starts for the login screen: a bare Hyprland with nothing but greeter.qml on it.
here="$(dirname "$(readlink -f "$0")")"
AETHER_GREETER="$(dirname "$here")"
export AETHER_GREETER AETHER_LOOK="${AETHER_LOOK:-/var/lib/aether-greeter/look}" AETHER_MEMORY="${AETHER_MEMORY:-/var/lib/aether-greeter/memory}"
# The colors and fonts of the one who installed it, and a place for its own files
export XDG_CONFIG_HOME="$AETHER_LOOK/config" XDG_STATE_HOME="$AETHER_LOOK/state" XDG_CACHE_HOME="$AETHER_MEMORY/cache" XDG_DATA_HOME="$AETHER_MEMORY/data" HOME="$AETHER_MEMORY"
export XDG_CURRENT_DESKTOP=Hyprland XDG_SESSION_TYPE=wayland

rm -f "$XDG_RUNTIME_DIR/aether-login-done"
Hyprland --config "$here/hyprland.lua" > "$AETHER_MEMORY/log" 2>&1
[[ ! -e $XDG_RUNTIME_DIR/aether-login-done ]] || exit 0

# Something is broken. A login on the console is better than none
clear
echo "The login screen of Aether did not work. Its messages are in $AETHER_MEMORY/log"
echo "You can log in here. 'aether login-screen remove' brings back the one before."
start="$(sed -n 's/^Exec=//p' /usr/share/wayland-sessions/hyprland.desktop 2>/dev/null | head -1)"
exec agreety --cmd "\"\${SHELL:-/bin/sh}\" -l -c 'exec ${start:-start-hyprland}'"

#!/usr/bin/env bash
# A program wants to see your screen, for a video call as example. Hyprland's portal starts this
# to ask what it may see, and gets the answer on standard output:
#   [SELECTION]r/screen:eDP-1        r = it may see that again without asking
#   [SELECTION]/window:<number>  /workspace-id:<number>  /region:<screen>@<x>,<y>,<w>,<h>
#
#   share-picker.sh on|off|state     whether the portal uses it. Written into xdph.conf
set -euo pipefail

SELF="$(readlink -f "$0")"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/xdph.conf"
MARK="# Added by Aether: choose what to share from pictures of it"

without() { grep -vxF "$MARK" "$CONF" | grep -vE '^screencopy:custom_picker_binary = .*/share-picker\.sh$' || true; }

case "${1:-}" in
    state)
        grep -qxF "screencopy:custom_picker_binary = $SELF" "$CONF" 2>/dev/null && echo on || echo off
        exit ;;
    on|off)
        mkdir -p "$(dirname "$CONF")"
        new="$(mktemp "$CONF.XXXXXX")"
        if [[ -e "$CONF" ]]; then
            [[ -e "$CONF.before-aether" ]] || grep -qxF "$MARK" "$CONF" || cp -p "$CONF" "$CONF.before-aether"
            without > "$new"
        fi
        [[ "$1" == off ]] || printf '%s\n%s\n' "$MARK" "screencopy:custom_picker_binary = $SELF" >> "$new"
        if [[ -s "$new" ]]; then
            cat "$new" > "$CONF"        # keeps a link to your dotfiles as it is
        else
            rm -f "$CONF"
        fi
        rm -f "$new"
        ! cmp -s "$CONF" "$CONF.before-aether" || rm -f "$CONF.before-aether"
        # It only reads that when it starts
        systemctl --user try-restart xdg-desktop-portal-hyprland.service 2>/dev/null || true
        exit ;;
esac

its_own() { exec hyprland-share-picker "$@"; }      # the window that comes with the portal

FOLDER="$(mktemp -d "${XDG_RUNTIME_DIR:?}/aether-share.XXXXXX")"
trap 'rm -rf "${FOLDER:?}"' EXIT
printf '%s' "${XDPH_WINDOW_SHARING_LIST:-}" > "$FOLDER/windows"
printf '%s' "${XDPH_WORKSPACE_SHARING_LIST_V2:-}" > "$FOLDER/workspaces"
mkfifo "$FOLDER/answer"

remember=0
[[ "${1:-}" != --allow-token ]] || remember=1
said="$(timeout 5 "$(dirname "$SELF")/../bin/aether" ipc share ask "$FOLDER" "$remember" 2>/dev/null || true)"
[[ "$said" != locked ]] || exit 1
if [[ ! "$said" =~ ^[0-9]+$ ]]; then
    rm -rf "${FOLDER:?}"
    its_own "$@"
fi

# Until you have chosen. Not for ever if the shell quits: the portal waits for this
exec 3<> "$FOLDER/answer"
until read -r -t 2 -u 3 answer; do
    kill -0 "$said" 2>/dev/null || exit 1
done
[[ "$answer" == "[SELECTION]"* ]] || exit 1
printf '%s\n' "$answer"

#!/usr/bin/env bash
# Aether uninstaller. Removes the shell, CLI, symlinks and the managed block in
# hyprland.conf. Keeps ~/.config/aether and ~/.local/state/aether unless --purge.
set -euo pipefail

PURGE=0
[[ "${1:-}" == "--purge" ]] && PURGE=1
[[ $EUID -eq 0 ]] && { echo "Run as your user, not root." >&2; exit 1; }

DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/aether"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/aether"
CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/aether"
QS_LINK="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/aether"
HYPR_CONF="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland.conf"
SVC="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/aether-clipboard.service"

echo ":: Stopping shell..."
pkill -f 'qs -c aether' 2>/dev/null || true

if command -v systemctl >/dev/null 2>&1; then
    systemctl --user disable --now aether-clipboard.service 2>/dev/null || true
fi
rm -f "$SVC"

echo ":: Removing files..."
rm -f "$HOME/.local/bin/aether"
rm -f "$QS_LINK"
rm -rf "$DATA_DIR"

if [[ -f "$HYPR_CONF" ]] && grep -q '>>> aether' "$HYPR_CONF"; then
    cp "$HYPR_CONF" "$HYPR_CONF.bak.aether-uninstall"
    sed -i '/>>> aether/,/<<< aether/d' "$HYPR_CONF"
    echo ":: Removed managed block from hyprland.conf (backup: .bak.aether-uninstall)"
fi

if [[ $PURGE -eq 1 ]]; then
    rm -rf "$CONF_DIR" "$STATE_DIR"
    secret-tool clear service aether 2>/dev/null || true
    echo ":: Purged config, state and keyring entries."
else
    echo ":: Kept $CONF_DIR and $STATE_DIR (use --purge to remove)."
fi

echo ":: Aether uninstalled."

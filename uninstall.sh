#!/usr/bin/env bash
# Aether uninstaller. Removes the shell, CLI, symlinks and the managed block in
# your Hyprland config. Keeps ~/.config/aether and ~/.local/state/aether unless
# --purge. Packages stay installed: other programs may use them.
set -euo pipefail

PURGE=0
[[ "${1:-}" == "--purge" ]] && PURGE=1
[[ $EUID -eq 0 ]] && { echo "Run as your user, not root." >&2; exit 1; }

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/aether"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/aether"
CONF_DIR="$CONFIG_HOME/aether"
QS_LINK="$CONFIG_HOME/quickshell/aether"
SVC="$CONFIG_HOME/systemd/user/aether-clipboard.service"

echo ":: Stopping shell..."
"$DATA_DIR/bin/aether" quit >/dev/null 2>&1 || pkill -f 'qs -c aether' || true

if command -v systemctl >/dev/null 2>&1; then
    systemctl --user disable --now aether-clipboard.service 2>/dev/null || true
fi
rm -f "$SVC"

# Older versions of Aether put it in hyprland.conf. A block without an end is
# left alone: there is no telling where it should stop.
for conf in "$CONFIG_HOME/hypr/hyprland.lua" "$CONFIG_HOME/hypr/hyprland.conf"; do
    grep -qs '>>> aether' "$conf" || continue
    if [[ ! -w "$conf" ]]; then
        echo "!! I cannot write to $conf. Remove the aether block from it yourself."
        continue
    fi
    cp "$conf" "$conf.bak.aether-uninstall"
    config="$(awk '
        />>> aether/ && !held         { held = $0; next }
        held && /<<< aether/          { held = ""; gap = 1; next }
        held                          { held = held "\n" $0; next }
        gap && $0 == ""               { gap = 0; next }
                                      { gap = 0; print }
        END                           { if (held) print held }
    ' "$conf")"
    printf '%s\n' "$config" > "$conf"
    echo ":: Removed the managed block from $(basename "$conf") (backup: .bak.aether-uninstall)"
done

echo ":: Removing files..."
rm -f "$HOME/.local/bin/aether"
rm -f "$QS_LINK"
rm -rf "$DATA_DIR"

if [[ $PURGE -eq 1 ]]; then
    rm -rf "$CONF_DIR" "$STATE_DIR"
    secret-tool clear service aether 2>/dev/null || true
    echo ":: Purged config, state and keyring entries."
else
    echo ":: Kept $CONF_DIR and $STATE_DIR (use --purge to remove)."
fi

echo ":: Aether uninstalled."

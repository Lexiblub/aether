#!/usr/bin/env bash
# Aether uninstaller. Removes the shell, CLI, symlinks, the managed block in your
# Hyprland config, and the lines that load Aether's colors in other programs. Keeps
# ~/.config/aether and ~/.local/state/aether unless --purge. Your calendar and to-do
# list always stay. So do packages: other programs may use them.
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
FILES_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/aether-data"

# The login screen is a copy of its own that works without the rest of Aether, but
# without Aether there is no easy way back from it
login="$("$DATA_DIR/scripts/login-screen.sh" status 2>/dev/null || true)"
if [[ -n "$login" && "$login" != "not installed" ]]; then
    echo ":: The login screen comes from Aether, too."
    answer=n
    read -r -p ":: Put back the one from before (asks for your password)? [Y/n] " answer || answer=n
    if [[ "$answer" == [nN]* ]]; then
        echo "!! It stays. To remove it later, get Aether again and run: aether login-screen remove"
    else
        "$DATA_DIR/scripts/login-screen.sh" remove || { echo "EE That did not work, so I stop here. Nothing is removed yet." >&2; exit 1; }
    fi
fi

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

# Programs that got the colors of the theme load them from files of Aether
mapfile -t colored < <(jq -r '.appearance.apps[]?' "$CONF_DIR/config.json" 2>/dev/null || true)
if [[ ${#colored[@]} -gt 0 && -x "$DATA_DIR/scripts/app-colors.sh" ]]; then
    "$DATA_DIR/scripts/app-colors.sh" remove "${colored[@]}" >/dev/null 2>&1 || true
    echo ":: Other programs have their own colors again: ${colored[*]}"
fi

# When an app wants to see the screen, the window that comes with the portal asks again
if grep -qs 'share-picker\.sh$' "$CONFIG_HOME/hypr/xdph.conf"; then
    "$DATA_DIR/scripts/share-picker.sh" off >/dev/null 2>&1 || echo "!! Remove the line with share-picker.sh from $CONFIG_HOME/hypr/xdph.conf yourself."
fi

echo ":: Removing files..."
rm -f "$HOME/.local/bin/aether"
for link in "${XDG_DATA_HOME:-$HOME/.local/share}"/{bash-completion/completions/aether,fish/vendor_completions.d/aether.fish}; do
    [[ ! -L "$link" ]] || rm -f "$link"
done
rm -f "$QS_LINK"
rm -rf "$DATA_DIR" "${XDG_CACHE_HOME:-$HOME/.cache}/aether"

if [[ $PURGE -eq 1 ]]; then
    rm -rf "$CONF_DIR" "$STATE_DIR" "$STATE_DIR-before"
    secret-tool clear service aether 2>/dev/null || true
    cliphist wipe 2>/dev/null || true
    echo ":: Purged config, state, keyring entries and the clipboard history."
else
    echo ":: Kept $CONF_DIR and $STATE_DIR (use --purge to remove)."
fi
[[ ! -d "$FILES_DIR" ]] || echo ":: Your calendar, to-do list and the like are still in $FILES_DIR."

echo ":: Aether uninstalled."

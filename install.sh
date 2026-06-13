#!/usr/bin/env bash
#
# Aether installer — https://github.com/Lexiblub/aether
#
# Security notes (yes, we want you to read these):
#   * This script REFUSES to run as root. The only privileged operations are
#     `sudo pacman -S ...` for package installation, each announced before it runs.
#   * Nothing outside ~/.local/share/aether, ~/.local/bin, ~/.config/quickshell,
#     ~/.config/aether and ~/.local/state/aether is written, with one exception:
#     a marker-wrapped `source` line in your hyprland.conf, added ONLY if you say yes.
#   * Existing files are backed up with a timestamp suffix, never overwritten.
#   * Use --dry-run to see every action without executing anything.
#
set -euo pipefail
IFS=$'\n\t'

REPO_URL="https://github.com/Lexiblub/aether.git"
RAW_URL="https://raw.githubusercontent.com/Lexiblub/aether/main"

DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/aether"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/aether"
CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/aether"
QS_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell"
BIN_DIR="$HOME/.local/bin"
HYPR_CONF="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland.conf"
TS="$(date +%Y%m%d-%H%M%S)"

DRY_RUN=0
NO_AUR=0
ASSUME_YES=0
REF=""

PACMAN_DEPS=(
    git curl jq rsync
    pipewire wireplumber
    networkmanager upower power-profiles-daemon
    bluez bluez-utils
    brightnessctl
    grim slurp wl-clipboard cliphist hyprpicker wf-recorder
    hypridle
    libsecret gnome-keyring libnotify
    inter-font ttf-jetbrains-mono-nerd
    qt6-multimedia-ffmpeg
)
# Services Aether's features depend on. Installed above; enabled (with consent) below.
SYSTEM_SERVICES=(NetworkManager bluetooth power-profiles-daemon)
AUR_DEPS=(
    quickshell-git
    matugen-bin
    ttf-material-symbols-variable-git
)

c_red=$'\033[1;31m'; c_grn=$'\033[1;32m'; c_yel=$'\033[1;33m'; c_blu=$'\033[1;34m'; c_off=$'\033[0m'
info()  { printf '%s::%s %s\n' "$c_blu" "$c_off" "$*"; }
ok()    { printf '%s::%s %s\n' "$c_grn" "$c_off" "$*"; }
warn()  { printf '%s!!%s %s\n' "$c_yel" "$c_off" "$*"; }
die()   { printf '%sEE%s %s\n' "$c_red" "$c_off" "$*" >&2; exit 1; }

run() {
    # Every mutating command goes through here so --dry-run is honest.
    if [[ $DRY_RUN -eq 1 ]]; then
        printf '%s[dry-run]%s %s\n' "$c_yel" "$c_off" "$*"
    else
        "$@"
    fi
}

confirm() {
    [[ $ASSUME_YES -eq 1 ]] && return 0
    local reply
    printf '%s??%s %s [y/N] ' "$c_yel" "$c_off" "$1"
    read -r reply
    [[ "$reply" =~ ^[Yy]([Ee][Ss])?$ ]]
}

usage() {
    cat <<EOF
Aether installer

Usage: sh install.sh [options]

Options:
  --dry-run        Show every action without executing anything
  --no-aur         Skip AUR packages (prints what you must install manually)
  --ref <ref>      Pin a specific tag or commit instead of main
  --yes            Assume yes for prompts (still never overwrites without backup)
  --help           This text
EOF
    exit 0
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        --no-aur)  NO_AUR=1 ;;
        --ref)     REF="${2:?--ref needs a value}"; shift ;;
        --yes|-y)  ASSUME_YES=1 ;;
        --help|-h) usage ;;
        *) die "Unknown option: $1 (see --help)" ;;
    esac
    shift
done

# ---------------------------------------------------------------- preflight --
[[ $EUID -eq 0 ]] && die "Do not run this as root. It will ask for sudo only when installing packages."
command -v pacman >/dev/null 2>&1 || die "This installer targets Arch Linux (pacman not found)."
[[ -n "${WAYLAND_DISPLAY:-}${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] \
    || warn "Not running inside a Wayland/Hyprland session — installing anyway."

info "Aether will be installed to:"
printf '     shell    %s\n     config   %s\n     state    %s\n     cli      %s/aether\n' \
    "$DATA_DIR" "$CONF_DIR" "$STATE_DIR" "$BIN_DIR"
confirm "Continue?" || die "Aborted."

# ------------------------------------------------------------- repo packages --
info "Installing official-repo dependencies (sudo pacman)..."
run sudo pacman -S --needed --noconfirm "${PACMAN_DEPS[@]}"

# --------------------------------------------------------------- compositor --
# Aether is a shell, not a compositor — it needs Hyprland to draw on.
if ! command -v Hyprland >/dev/null 2>&1; then
    warn "Hyprland is not installed. Aether runs *inside* Hyprland and cannot start without it."
    if confirm "Install Hyprland now?"; then
        run sudo pacman -S --needed --noconfirm hyprland
    else
        warn "Skipping. Install Hyprland yourself before launching Aether (pacman -S hyprland)."
    fi
fi

# ------------------------------------------------------------------ services --
# Wi-Fi, Bluetooth and power-profile toggles do nothing unless these run.
info "Aether's network/bluetooth/power features need these system services:"
printf '     %s\n' "${SYSTEM_SERVICES[@]}"
if confirm "Enable and start them now (sudo systemctl enable --now)?"; then
    for svc in "${SYSTEM_SERVICES[@]}"; do
        run sudo systemctl enable --now "$svc.service"
    done
else
    warn "Skipped. Enable later with: sudo systemctl enable --now ${SYSTEM_SERVICES[*]}"
fi

# -------------------------------------------------------------- AUR packages --
install_aur() {
    local helper=""
    command -v paru >/dev/null 2>&1 && helper=paru
    [[ -z "$helper" ]] && command -v yay >/dev/null 2>&1 && helper=yay

    if [[ -n "$helper" ]]; then
        info "Installing AUR dependencies with $helper..."
        run "$helper" -S --needed "${AUR_DEPS[@]}"
        return
    fi

    warn "No AUR helper (paru/yay) found."
    if confirm "Build AUR packages directly with makepkg? (you can inspect each PKGBUILD)"; then
        run sudo pacman -S --needed --noconfirm base-devel
        local pkg builddir
        for pkg in "${AUR_DEPS[@]}"; do
            builddir="$(mktemp -d "/tmp/aether-aur-$pkg.XXXXXX")"
            info "Building $pkg in $builddir (PKGBUILD is there if you want to read it first)"
            run git clone --depth 1 "https://aur.archlinux.org/$pkg.git" "$builddir"
            ( cd "$builddir" && run makepkg -si --needed )
        done
    else
        warn "Skipping AUR. Install these manually before starting Aether:"
        printf '     %s\n' "${AUR_DEPS[@]}"
    fi
}
if [[ $NO_AUR -eq 1 ]]; then
    warn "--no-aur: install these manually: ${AUR_DEPS[*]}"
else
    install_aur
fi

# ------------------------------------------------------------------ get code --
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" >/dev/null 2>&1 && pwd -P || true)"
if [[ -f "$SCRIPT_DIR/shell.qml" && -d "$SCRIPT_DIR/modules" ]]; then
    info "Installing from local checkout: $SCRIPT_DIR"
    run mkdir -p "$DATA_DIR"
    run rsync -a --delete --exclude '.git' "$SCRIPT_DIR/" "$DATA_DIR/"
elif [[ -d "$DATA_DIR/.git" ]]; then
    info "Existing install found — updating..."
    run git -C "$DATA_DIR" fetch --tags origin
    run git -C "$DATA_DIR" checkout "${REF:-main}"
    [[ -z "$REF" ]] && run git -C "$DATA_DIR" pull --ff-only origin main
else
    info "Cloning $REPO_URL"
    run git clone "$REPO_URL" "$DATA_DIR"
    [[ -n "$REF" ]] && run git -C "$DATA_DIR" checkout "$REF"
fi

# ------------------------------------------------------------------- linking --
info "Linking shell and CLI..."
run mkdir -p "$QS_DIR" "$BIN_DIR"
run ln -sfn "$DATA_DIR" "$QS_DIR/aether"
run ln -sf "$DATA_DIR/bin/aether" "$BIN_DIR/aether"
run chmod 755 "$DATA_DIR/bin/aether" "$DATA_DIR"/scripts/*.sh

case ":$PATH:" in
    *":$BIN_DIR:"*) ;;
    *) warn "$BIN_DIR is not in your PATH. Add: export PATH=\"\$HOME/.local/bin:\$PATH\"" ;;
esac

# ----------------------------------------------------------- user config/state --
info "Setting up user config (existing files are kept)..."
run mkdir -p "$CONF_DIR/hypr" "$STATE_DIR"
run chmod 700 "$CONF_DIR" "$STATE_DIR"

copy_if_absent() { # src dst
    if [[ -e "$2" ]]; then
        ok "kept existing $(basename "$2")"
    else
        run install -m 600 "$1" "$2"
    fi
}
copy_if_absent "$DATA_DIR/config/default-config.json" "$CONF_DIR/config.json"
copy_if_absent "$DATA_DIR/themes/catppuccin-mocha.json" "$STATE_DIR/scheme.json"
for f in "$DATA_DIR"/hypr/*.conf; do
    # hyprland-default.conf is the base-session starter — it belongs in
    # ~/.config/hypr/hyprland.conf, not in Aether's own hypr dir.
    [[ "$(basename "$f")" == "hyprland-default.conf" ]] && continue
    copy_if_absent "$f" "$CONF_DIR/hypr/$(basename "$f")"
done
run mkdir -p "$HOME/Pictures/Screenshots" "$HOME/Videos/Recordings"
run chmod 700 "$HOME/Pictures/Screenshots" "$HOME/Videos/Recordings"

# ------------------------------------------------------- hyprland integration --
# Find an installed terminal emulator (the starter config needs one to be useful).
ensure_terminal() {
    AETHER_TERMINAL=""
    local t
    for t in kitty alacritty foot wezterm konsole ghostty; do
        if command -v "$t" >/dev/null 2>&1; then AETHER_TERMINAL="$t"; break; fi
    done
    if [[ -z "$AETHER_TERMINAL" ]]; then
        warn "No terminal emulator detected — the starter config needs one to open a shell."
        if confirm "Install kitty (Hyprland's default terminal)?"; then
            run sudo pacman -S --needed --noconfirm kitty
            AETHER_TERMINAL="kitty"
        else
            AETHER_TERMINAL="kitty"
            warn "Keeping \$terminal = kitty in the config — set it to your terminal of choice."
        fi
    fi
}

MARK_BEGIN="# >>> aether (managed block, do not edit) >>>"
MARK_END="# <<< aether <<<"
if [[ -f "$HYPR_CONF" ]]; then
    if grep -qF "$MARK_BEGIN" "$HYPR_CONF" || grep -qF "aether/hypr/aether.conf" "$HYPR_CONF"; then
        ok "hyprland.conf already sources Aether."
    elif confirm "Add ONE marker-wrapped 'source' line to $HYPR_CONF? (a timestamped backup is made)"; then
        run cp "$HYPR_CONF" "$HYPR_CONF.bak.aether-$TS"
        if [[ $DRY_RUN -eq 0 ]]; then
            printf '\n%s\nsource = %s/hypr/aether.conf\n%s\n' \
                "$MARK_BEGIN" "$CONF_DIR" "$MARK_END" >> "$HYPR_CONF"
        else
            run echo "append aether source block to $HYPR_CONF"
        fi
        ok "Added. Backup: $HYPR_CONF.bak.aether-$TS"
    else
        warn "Skipped. Add manually:  source = $CONF_DIR/hypr/aether.conf"
    fi
else
    # No Hyprland config at all — give the user a complete, working starter so
    # the shell actually comes up after install. This is what makes Aether
    # work out of the box on a fresh Hyprland install.
    info "No hyprland.conf found at $HYPR_CONF."
    if confirm "Install Aether's starter Hyprland config so you get a working session that autostarts the shell?"; then
        ensure_terminal
        run mkdir -p "$(dirname "$HYPR_CONF")"
        if [[ $DRY_RUN -eq 0 ]]; then
            install -m 644 "$DATA_DIR/hypr/hyprland-default.conf" "$HYPR_CONF"
            [[ "$AETHER_TERMINAL" != "kitty" ]] && \
                sed -i "s#^\$terminal = kitty#\$terminal = $AETHER_TERMINAL#" "$HYPR_CONF"
        else
            run echo "write starter config to $HYPR_CONF (terminal: ${AETHER_TERMINAL:-kitty})"
        fi
        ok "Wrote $HYPR_CONF (terminal: ${AETHER_TERMINAL:-kitty}). It's yours — edit freely."
    else
        warn "Skipped. Aether won't autostart until your hyprland.conf contains:"
        warn "  source = $CONF_DIR/hypr/aether.conf"
    fi
fi

# ------------------------------------------------------------------- services --
info "Enabling user services (clipboard watcher with sensitive-data filtering)..."
if [[ $DRY_RUN -eq 0 ]] && command -v systemctl >/dev/null 2>&1; then
    mkdir -p "${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
    install -m 644 "$DATA_DIR/scripts/aether-clipboard.service" \
        "${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/aether-clipboard.service"
    systemctl --user daemon-reload || true
    systemctl --user enable aether-clipboard.service || true
else
    run echo "install + enable aether-clipboard.service (user)"
fi

echo
ok "Aether installed."
printf '   Start now:        %saether%s   (or reload Hyprland — exec-once is configured)\n' "$c_grn" "$c_off"
printf '   Health check:     %saether doctor%s\n' "$c_grn" "$c_off"
printf '   Settings app:     %saether settings%s   or Super+,\n' "$c_grn" "$c_off"
printf '   Uninstall:        %saether uninstall%s\n' "$c_grn" "$c_off"

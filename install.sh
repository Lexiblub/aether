#!/usr/bin/env bash
#
# Aether installer — https://github.com/Lexiblub/aether
#
# Security notes (yes, we want you to read these):
#   * This script REFUSES to run as root. It uses sudo for two things: to install
#     packages, all of them from Arch's own repositories, and to start the system
#     services they bring. It says so before it does either.
#   * At the end it shows other programs that Aether can do more with. You choose
#     which ones you want. The few that come from the AUR are marked.
#   * Nothing outside ~/.local/share/aether, ~/.local/bin, ~/.config/quickshell,
#     ~/.config/aether, ~/.config/systemd/user and ~/.local/state/aether is
#     written, apart from the empty folders ~/Pictures/Screenshots and
#     ~/Videos/Recordings, two links for the tab key in bash and fish, and with
#     one exception: a marked block at the top of your hyprland.lua, added ONLY
#     if you say yes.
#   * Existing files are backed up with a timestamp suffix, never overwritten.
#   * Use --dry-run to see every action without executing anything.
#
set -euo pipefail

REPO_URL="https://github.com/Lexiblub/aether.git"

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/aether"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/aether"
CONF_DIR="$CONFIG_HOME/aether"
QS_DIR="$CONFIG_HOME/quickshell"
BIN_DIR="$HOME/.local/bin"
HYPR_CONF="$CONFIG_HOME/hypr/hyprland.lua"
HYPR_OLD_CONF="$CONFIG_HOME/hypr/hyprland.conf"
TS="$(date +%Y%m%d-%H%M%S)"

DRY_RUN=0
ASSUME_YES=0
EXTRAS=0
REF=""

PACKAGES=(
    git curl jq rsync
    quickshell matugen
    pipewire pipewire-audio wireplumber rtkit
    networkmanager upower udisks2
    bluez bluez-utils
    brightnessctl iio-sensor-proxy hyprsunset
    grim wl-clipboard cliphist wf-recorder wtype
    tesseract tesseract-data-eng zbar
    hypridle pacman-contrib
    xdg-desktop-portal-hyprland xdg-desktop-portal-gtk xdg-utils xdg-user-dirs
    libsecret gnome-keyring libnotify
    inter-font ttf-jetbrains-mono-nerd ttf-material-symbols-variable
    qt6-imageformats
)

# To copy text from the screen in your language, not only in English
declare -A READING=(
    [ar]=ara [bg]=bul [ca]=cat [cs]=ces [da]=dan [de]=deu [el]=ell [es]=spa [et]=est [eu]=eus [fi]=fin [fr]=fra
    [ga]=gle [gl]=glg [he]=heb [hi]=hin [hr]=hrv [hu]=hun [id]=ind [is]=isl [it]=ita [ja]=jpn [ko]=kor [lt]=lit
    [lv]=lav [nb]=nor [nl]=nld [nn]=nor [pl]=pol [pt]=por [ro]=ron [ru]=rus [sk]=slk [sl]=slv [sr]=srp [sv]=swe
    [th]=tha [tr]=tur [uk]=ukr [vi]=vie [zh_CN]=chi_sim [zh_SG]=chi_sim [zh]=chi_tra
)
language="${LC_ALL:-${LANG:-}}"
language="${language%%.*}"
if [[ $language =~ ^[a-z]{2} ]]; then
    reading="${READING[$language]:-${READING[${language%%_*}]:-}}"
    [[ -z $reading ]] || PACKAGES+=("tesseract-data-$reading")
fi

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

write() { # file — replaces its content with stdin; a symlink stays a symlink
    if [[ $DRY_RUN -eq 1 ]]; then
        printf '%s[dry-run]%s write %s\n' "$c_yel" "$c_off" "$1"
        cat >/dev/null
    else
        cat > "$1"
    fi
}

set_aside() { # path — keeps what is there as a backup
    run mv "$1" "$1.bak.aether-$TS"
    warn "Kept what was in $1 as $1.bak.aether-$TS"
}

confirm() {
    [[ $ASSUME_YES -eq 1 ]] && return 0
    local reply
    printf '%s??%s %s [y/N] ' "$c_yel" "$c_off" "$1"
    read -r reply || true
    [[ "$reply" =~ ^[Yy]([Ee][Ss])?$ ]]
}

at_least() { [[ "$(printf '%s\n' "$1" "$2" | sort -V | head -1)" == "$1" ]]; }

usage() {
    cat <<EOF
Aether installer

Usage: bash install.sh [options]

You can run it again at any time. It only does what is missing.

Options:
  --dry-run        Show every action without executing anything
  --ref <ref>      Pin a specific tag or commit instead of main
  --yes            Assume yes for prompts (still never overwrites without backup)
  --extras         Also install every program that Aether can do more with. Without
                   this, it shows them and you choose. See data/extras.tsv
  --help           This text
EOF
    exit 0
}

sure=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        --no-aur)  warn "--no-aur is not needed any more: everything comes from Arch's own repositories." ;;
        --ref)     REF="${2:?--ref needs a value}"; shift ;;
        --yes|-y)  ASSUME_YES=1; sure=(--yes) ;;
        --extras)  EXTRAS=1 ;;
        --help|-h) usage ;;
        *) die "Unknown option: $1 (see --help)" ;;
    esac
    shift
done

# ---------------------------------------------------------------- preflight --
[[ $EUID -eq 0 ]] && die "Do not run this as root. It asks for sudo only where it needs to."
command -v pacman >/dev/null 2>&1 || die "This installer targets Arch Linux (pacman not found)."

HYPR_VERSION="$(Hyprland --version 2>/dev/null | grep -oE '[0-9]+(\.[0-9]+)+' | head -1 || true)"
if [[ -n "$HYPR_VERSION" ]] && ! at_least 0.55 "$HYPR_VERSION"; then
    die "Hyprland $HYPR_VERSION is too old: Aether needs 0.55 or newer. Update your system first: sudo pacman -Syu"
fi

# Up to 0.56, Hyprland still reads the old hyprland.conf, unless there is a
# hyprland.lua. Creating one would switch off the config you have.
OLD_FORMAT=0
if [[ -f "$HYPR_OLD_CONF" && ! -e "$HYPR_CONF" && -n "$HYPR_VERSION" ]] && ! at_least 0.57 "$HYPR_VERSION"; then
    OLD_FORMAT=1
    warn "Your Hyprland config is in the old format, hyprland.conf. Aether needs the new"
    warn "one, hyprland.lua, and so does Hyprland itself from version 0.57 on."
    warn "How to move: https://hypr.land/news/26_lua/"
    confirm "Install Aether anyway? It has no keys and does not start by itself until you have moved." || die "Aborted."
fi

info "Aether will be installed to:"
printf '     shell    %s\n     config   %s\n     state    %s\n     cli      %s/aether\n' \
    "$DATA_DIR" "$CONF_DIR" "$STATE_DIR" "$BIN_DIR"
confirm "Continue?" || die "Aborted."

# ----------------------------------------------------------------- packages --
installed() { pacman -T "$1" >/dev/null 2>&1; }     # it, or something that provides it

# These manage the power by themselves, and do not mix with power-profiles-daemon
POWER_MANAGER=""
if ! installed power-profiles-daemon; then
    for other in tlp tuned auto-cpufreq laptop-mode-tools; do
        if installed "$other"; then POWER_MANAGER="$other"; break; fi
    done
fi
if [[ -n "$POWER_MANAGER" ]]; then
    warn "You use $POWER_MANAGER, so I leave out power-profiles-daemon. Aether then cannot switch to power saving."
else
    PACKAGES+=(power-profiles-daemon)
fi

# Browsers and most other programs play their sound through this
if installed pulseaudio; then
    warn "You use PulseAudio, so I leave it alone. Aether can only change the volume through PipeWire."
    warn "To switch: sudo pacman -S pipewire-pulse"
else
    PACKAGES+=(pipewire-pulse)
fi

# For the emoji picker
[[ -n "$(fc-list ':lang=und-zsye' family 2>/dev/null)" ]] || PACKAGES+=(noto-fonts-emoji)

# Aether is a shell, not a compositor — it needs Hyprland to draw on.
if ! installed hyprland; then
    warn "Hyprland is not installed. Aether runs *inside* Hyprland and cannot start without it."
    if confirm "Install Hyprland too?"; then
        PACKAGES+=(hyprland)
    else
        warn "Skipping. Install it yourself before launching Aether: sudo pacman -S hyprland"
    fi
fi

mapfile -t missing < <(pacman -T "${PACKAGES[@]}")
if [[ ${#missing[@]} -gt 0 ]]; then
    info "Installing from Arch's repositories (sudo pacman): ${missing[*]}"
    run sudo pacman -S --needed --noconfirm "${missing[@]}" ||
        die "pacman failed. If it did not find a package, update your system first: sudo pacman -Syu"
    # The desktop portal asks rtkit what it allows only once, when it starts
    [[ " ${missing[*]} " != *" rtkit "* ]] || run systemctl --user try-restart xdg-desktop-portal.service 2>/dev/null || true
else
    ok "All packages are already installed."
fi

# ---------------------------------------------------------- system services --
# Wi-Fi, Bluetooth and power-profile toggles do nothing unless these run.
services=()
want_service() {
    systemctl cat "$1" >/dev/null 2>&1 || [[ $DRY_RUN -eq 1 ]] || return 0      # no such service
    systemctl is-enabled --quiet "$1" 2>/dev/null || services+=("$1")
}

want_service bluetooth.service
[[ -n "$POWER_MANAGER" ]] || want_service power-profiles-daemon.service

# Two programs that manage the same network card would cut you off
if ! systemctl is-active --quiet NetworkManager.service; then
    other="$(systemctl list-units --state=active --plain --no-legend \
        iwd.service systemd-networkd.service connman.service 'dhcpcd*' 'netctl*' 'wpa_supplicant@*' 2>/dev/null |
        awk 'NR == 1 { print $1 }')"
    if [[ -n "$other" ]]; then
        warn "Your network is managed by $other, so I leave it alone. Aether can only show and"
        warn "change Wi-Fi through NetworkManager. To switch (you will have to connect again):"
        warn "  sudo systemctl disable --now $other && sudo systemctl enable --now NetworkManager"
    else
        want_service NetworkManager.service
    fi
fi

if [[ ${#services[@]} -gt 0 ]]; then
    info "Aether's network, Bluetooth and power features need these services: ${services[*]}"
    if confirm "Enable and start them now (sudo systemctl enable --now)?"; then
        for service in "${services[@]}"; do
            run sudo systemctl enable --now "$service" || warn "Could not start $service."
        done
    else
        warn "Skipped. Enable later with: sudo systemctl enable --now ${services[*]}"
    fi
fi

# The tilt sensor of a 2-in-1 is set up when it appears, which normally is at boot
if compgen -G '/sys/bus/iio/devices/*/in_accel*' >/dev/null && ! systemctl is-active --quiet iio-sensor-proxy.service; then
    info "This laptop has a tilt sensor. Setting it up for automatic rotation (sudo udevadm trigger)..."
    run sudo udevadm trigger --subsystem-match=iio || warn "That failed. It will work after the next restart."
fi

# ----------------------------------------------------------------- get code --
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" >/dev/null 2>&1 && pwd -P || true)"
if [[ -f "$SCRIPT_DIR/shell.qml" && -d "$SCRIPT_DIR/modules" ]]; then
    if [[ "$SCRIPT_DIR" -ef "$DATA_DIR" ]]; then
        ok "Aether's files are already in place."
    else
        info "Installing from local checkout: $SCRIPT_DIR"
        # A clone from an earlier install. Its history would not match the files
        # from your checkout, and 'aether update' could not work with the mix.
        [[ -d "$DATA_DIR/.git" ]] && set_aside "$DATA_DIR"
        run mkdir -p "$DATA_DIR"
        run rsync -a --delete --exclude '.git' "$SCRIPT_DIR/" "$DATA_DIR/"
    fi
else
    UPDATE=0
    if [[ -d "$DATA_DIR/.git" ]]; then
        # Earlier versions of this script made files executable. To git, that
        # would look like changes of yours.
        run git -C "$DATA_DIR" config core.fileMode false
        if [[ -z "$(git -C "$DATA_DIR" -c core.fileMode=false status --porcelain)" ]]; then
            UPDATE=1
        else
            warn "You changed files in $DATA_DIR."
        fi
    fi
    if [[ $UPDATE -eq 1 ]]; then
        info "Existing install found — updating..."
        run git -C "$DATA_DIR" fetch --tags origin
        run git -C "$DATA_DIR" checkout --quiet "${REF:-main}"
        [[ -n "$REF" ]] || run git -C "$DATA_DIR" pull --ff-only origin main
    else
        [[ -e "$DATA_DIR" ]] && set_aside "$DATA_DIR"
        info "Cloning $REPO_URL"
        run git clone "$REPO_URL" "$DATA_DIR"
        [[ -z "$REF" ]] || run git -C "$DATA_DIR" checkout --quiet "$REF"
    fi
fi

# ------------------------------------------------------------------ linking --
info "Linking shell and CLI..."
run mkdir -p "$QS_DIR" "$BIN_DIR"
[[ -d "$QS_DIR/aether" && ! -L "$QS_DIR/aether" ]] && set_aside "$QS_DIR/aether"
run ln -sfn "$DATA_DIR" "$QS_DIR/aether"
run ln -sf "$DATA_DIR/bin/aether" "$BIN_DIR/aether"
# So that the tab key knows what 'aether' can do. For zsh, docs/CONFIGURING.md tells how
SHARE_DIR="${XDG_DATA_HOME:-$HOME/.local/share}"
run mkdir -p "$SHARE_DIR/bash-completion/completions" "$SHARE_DIR/fish/vendor_completions.d"
run ln -sf "$DATA_DIR/completions/aether.bash" "$SHARE_DIR/bash-completion/completions/aether"
run ln -sf "$DATA_DIR/completions/aether.fish" "$SHARE_DIR/fish/vendor_completions.d/aether.fish"

case ":$PATH:" in
    *":$BIN_DIR:"*) ;;
    *) warn "$BIN_DIR is not in your PATH. Add: export PATH=\"\$HOME/.local/bin:\$PATH\"" ;;
esac

# ---------------------------------------------------------- user config/state --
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
[[ -e "$CONF_DIR/config.json" ]] || run touch "$STATE_DIR/first-start"      # the shell says welcome
copy_if_absent "$DATA_DIR/themes/catppuccin-mocha.json" "$STATE_DIR/scheme.json"
run mkdir -p "$HOME/Pictures/Screenshots" "$HOME/Videos/Recordings"
run chmod 700 "$HOME/Pictures/Screenshots" "$HOME/Videos/Recordings"

if compgen -G "$CONF_DIR/hypr/*.conf" >/dev/null; then
    warn "The .conf files in $CONF_DIR/hypr belong to an older Aether and are not used any more."
    warn "If you changed any of them, make the change again as docs/KEYBINDS.md describes. Then delete them."
fi

# ----------------------------------------------------- hyprland integration --
MARK_BEGIN="-- >>> aether (managed block, do not edit) >>>"
MARK_END="-- <<< aether <<<"

lua_path() { # a path as Lua, without your user name in it, so you can share the file
    if [[ "$1" == "$HOME"/* ]]; then
        printf 'os.getenv("HOME") .. "%s"' "${1#"$HOME"}"
    else
        printf '"%s"' "$1"
    fi
}

# Loads your own copies of Aether's files, or else the ones that come with it.
# If Aether is gone, it does nothing.
hypr_block() {
    cat <<EOF
$MARK_BEGIN
package.path = package.path
    .. ";" .. $(lua_path "$CONF_DIR/hypr/?.lua")
    .. ";" .. $(lua_path "$DATA_DIR/hypr/?.lua")
pcall(require, "aether")
$MARK_END
EOF
}

has_block() { # file
    [[ "$(head -n "$(hypr_block | wc -l)" "$1")" == "$(hypr_block)" ]]
}

with_block() { # file — prints it with the block at the top, and without an older one
    hypr_block
    echo
    awk -v begin="$MARK_BEGIN" -v end="$MARK_END" '
        $0 == begin && !held   { held = $0; next }
        held && $0 == end      { held = ""; gap = 1; next }
        held                   { held = held "\n" $0; next }
        gap && $0 == ""        { gap = 0; next }
                               { gap = 0; print }
        END                    { if (held) print held }     # no end: not ours to touch
    ' "$1"
}

# The starter config needs a terminal to be useful.
find_terminal() {
    local t
    for t in kitty alacritty foot ghostty wezterm konsole; do
        if command -v "$t" >/dev/null 2>&1; then TERMINAL="$t"; return; fi
    done
    TERMINAL=kitty
    warn "No terminal emulator found — the starter config needs one to open a shell."
    if confirm "Install kitty (Hyprland's default terminal)?"; then
        run sudo pacman -S --needed --noconfirm kitty
    else
        warn "Then set 'terminal' in the config to the one you want."
    fi
}

# The keyboard layout that this system already uses
find_keyboard() {
    local settings keymap map=/usr/share/systemd/kbd-model-map
    settings="$(localectl status 2>/dev/null || true)"
    LAYOUT="$(sed -n 's/^ *X11 Layout: *//p' <<<"$settings")"
    VARIANT="$(sed -n 's/^ *X11 Variant: *//p' <<<"$settings")"
    if [[ ! "$LAYOUT" =~ ^[a-z] && -r /etc/vconsole.conf && -r $map ]]; then
        # Only set for the console, which has names of its own, such as "de-latin1"
        keymap="$(sed -n 's/^KEYMAP=//p' /etc/vconsole.conf | tr -d "\"'")"
        LAYOUT="$(awk -v k="$keymap" '$1 == k { print $2; exit }' $map)"
        VARIANT="$(awk -v k="$keymap" '$1 == k { print $4; exit }' $map)"
    fi
    [[ "$LAYOUT" =~ ^[a-z,]+$ ]] || LAYOUT=us
    [[ "$VARIANT" =~ ^[a-z0-9_,]+$ ]] || VARIANT=""
}

starter_config() {
    hypr_block
    echo
    sed -e "s/^local terminal = \"kitty\"$/local terminal = \"$TERMINAL\"/" \
        -e "s/^\( *\)kb_layout = \"us\",$/\1kb_layout = \"$LAYOUT\",${VARIANT:+\n\1kb_variant = \"$VARIANT\",}/" \
        "$DATA_DIR/hypr/hyprland-default.lua"
}

if [[ $OLD_FORMAT -eq 1 ]]; then
    warn "When you have moved to hyprland.lua, run this installer again to add Aether to it."
elif [[ -f "$HYPR_CONF" ]]; then
    if has_block "$HYPR_CONF"; then
        ok "Your hyprland.lua already loads Aether."
    elif [[ ! -w "$HYPR_CONF" ]]; then
        warn "I cannot write to $HYPR_CONF. Add this at its top yourself:"
        hypr_block | sed 's/^/     /'
    elif confirm "Add a small marked block at the top of $HYPR_CONF that loads Aether? (a timestamped backup is made)"; then
        run cp "$HYPR_CONF" "$HYPR_CONF.bak.aether-$TS"
        config="$(with_block "$HYPR_CONF")"
        printf '%s\n' "$config" | write "$HYPR_CONF"
        ok "Added. Backup: $HYPR_CONF.bak.aether-$TS"
    else
        warn "Skipped. Aether has no keys and does not start by itself until this is at the top:"
        hypr_block | sed 's/^/     /'
    fi
else
    # No Hyprland config at all — give the user a complete, working starter so
    # the shell actually comes up after install. This is what makes Aether
    # work out of the box on a fresh Hyprland install.
    info "There is no Hyprland config at $HYPR_CONF."
    [[ -f "$HYPR_OLD_CONF" ]] && warn "Your hyprland.conf stays where it is, but Hyprland no longer reads that format."
    if confirm "Install Aether's starter config so you get a working session that starts the shell?"; then
        find_terminal
        find_keyboard
        run xdg-user-dirs-update || true        # a fresh system has no Documents, Downloads and so on yet
        run mkdir -p "$(dirname "$HYPR_CONF")"
        if [[ $DRY_RUN -eq 0 ]]; then
            starter_config | write "$HYPR_CONF"
        else
            run write "$HYPR_CONF"
        fi
        ok "Wrote $HYPR_CONF (terminal: $TERMINAL, keyboard: $LAYOUT${VARIANT:+ $VARIANT}). It's yours — edit freely."
    else
        warn "Skipped. Aether has no keys and does not start by itself until this is in it:"
        hypr_block | sed 's/^/     /'
    fi
fi

# -------------------------------------------------------- clipboard history --
info "Enabling the clipboard history (it leaves out what password managers mark as secret)..."
UNIT="$CONFIG_HOME/systemd/user/aether-clipboard.service"
run mkdir -p "$(dirname "$UNIT")"
run install -m 644 "$DATA_DIR/scripts/aether-clipboard.service" "$UNIT"
[[ "$DATA_DIR" == "$HOME/.local/share/aether" ]] || run sed -i "s#%h/.local/share/aether#$DATA_DIR#" "$UNIT"
run systemctl --user daemon-reload || true
run systemctl --user enable --quiet aether-clipboard.service || true

# ----------------------------------------------------------- more programs --
# Everything that Aether needs is there now. If you stop here, nothing is missing.
if [[ $EXTRAS -eq 1 ]]; then
    run "$DATA_DIR/scripts/extras.sh" install all --later "${sure[@]}" || warn "Try it again later: aether extras"
elif [[ $ASSUME_YES -eq 0 && $DRY_RUN -eq 0 ]]; then
    echo
    "$DATA_DIR/scripts/extras.sh" ask --later || warn "Try it again later: aether extras"
fi

# -------------------------------------------------------------------- start --
echo
if [[ $DRY_RUN -eq 1 ]]; then
    ok "That was a dry run. Nothing has changed."
    exit 0
fi
ok "Aether installed."
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] && confirm "Start it now?"; then
    "$BIN_DIR/aether" restart || true
    if [[ $OLD_FORMAT -eq 0 ]]; then
        hyprctl reload >/dev/null 2>&1 || true
        sleep 1
        echo
        info "Its keys ('aether keys' shows them again):"
        "$BIN_DIR/aether" keys || true
        echo
        info "What 'aether doctor' has to say:"
        problems="$("$BIN_DIR/aether" doctor | grep -E '^  (MISS|WARN) ' || true)"
        echo "${problems:-  everything is fine}"
        echo
    fi
else
    printf '   Start:            log out and in again, or run %saether daemon%s inside Hyprland\n' "$c_grn" "$c_off"
fi
printf '   Health check:     %saether doctor%s\n' "$c_grn" "$c_off"
printf '   Settings app:     %saether settings%s   or Super+,\n' "$c_grn" "$c_off"
printf '   More programs:    %saether extras%s\n' "$c_grn" "$c_off"
printf '   Uninstall:        %saether uninstall%s\n' "$c_grn" "$c_off"

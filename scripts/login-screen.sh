#!/usr/bin/env bash
# A login screen that looks like Aether, with greetd.
#   login-screen.sh install [--auto]    sets it up instead of the login screen you have. --auto logs
#                                       you in after the start of the laptop without a question. Only
#                                       good if the disk is encrypted and asks for a password anyway
#   login-screen.sh remove              back to what was there before
#   login-screen.sh status
#   login-screen.sh sync                gives it your colors, wallpaper, picture and keyboard layout
set -euo pipefail
shell="$(dirname "$(dirname "$(readlink -f "$0")")")"
program=/usr/local/share/aether-greeter         # root owns it: nobody else can change what asks for passwords
place=/var/lib/aether-greeter
settings=/etc/greetd/config.toml
manager=/etc/systemd/system/display-manager.service
[[ $shell != /usr/share/* ]] || program=$shell  # from a package, where it is safe already

say() { echo ":: $*"; }

sync_look() {
    [[ -w $place/look ]] || exit 0
    umask 022
    local config="${XDG_CONFIG_HOME:-$HOME/.config}/aether/config.json" state="${XDG_STATE_HOME:-$HOME/.local/state}/aether" picture
    mkdir -p "$place/look/config/aether" "$place/look/state/aether"
    # Only what a login screen needs: other settings can be private
    { cat "$config" 2>/dev/null || echo '{}'; } | jq '{appearance: (.appearance | {scheme, darkMode, rounding, spacing, fontScale, animationSpeed, panelOpacity, fontFamily, monoFontFamily}), bar: (.bar | {clock24h}), lock: (.lock | {blurWallpaper})}
        | map_values(with_entries(select(.value != null)))' \
        > "$place/look/config/aether/config.json.new" && mv "$place/look/config/aether/config.json.new" "$place/look/config/aether/config.json"
    install -m 644 "$state/scheme.json" "$place/look/state/aether/scheme.json"

    picture="$(cat "$state/wallpaper" 2>/dev/null || true)"
    if [[ -f $picture ]] && file -b --mime-type "$picture" | grep -q '^image/'; then
        # As large as a screen is enough, and faster
        { command -v magick >/dev/null && magick "$picture" -auto-orient -resize '2560x1600^>' -quality 88 "jpg:$place/look/wallpaper.new" 2>/dev/null; } || cp -- "$picture" "$place/look/wallpaper.new"
        chmod 644 "$place/look/wallpaper.new"
        mv -f "$place/look/wallpaper.new" "$place/look/wallpaper"
    else
        : > "$place/look/wallpaper"
    fi
    # Or one that Aether draws
    sed -n 's/^aether:\([a-z]*\)$/\1/p' <<<"$picture" > "$place/look/drawing"
    if [[ -s $HOME/.face ]]; then install -m 644 "$HOME/.face" "$place/look/face"; else : > "$place/look/face"; fi
    if hyprctl version >/dev/null 2>&1; then
        printf '%s|%s|%s\n' "$(option input:kb_layout)" "$(option input:kb_variant)" "$(option input:kb_options)" > "$place/look/keyboard"
    fi
}
option() { hyprctl getoption "$1" -j | jq -r '.str | if . == "[[EMPTY]]" then "" else . end'; }

install_it() {
    local auto="${1:-}" before="" start answer
    if ! command -v greetd >/dev/null; then
        read -r -p ":: This needs the package greetd. Install it? [Y/n] " answer
        [[ $answer =~ ^[Nn] ]] || sudo pacman -S --needed --noconfirm greetd || true
        command -v greetd >/dev/null || { say "Nothing was changed."; exit 1; }
    fi
    getent passwd greeter >/dev/null || { say "greetd is there, but not its user 'greeter'"; exit 1; }
    # A link with this name says which login screen starts
    [[ ! -L $manager ]] || before="$(basename "$(readlink -f "$manager")")"

    say "This makes Aether the login screen${before:+ instead of $before}. It changes $settings and which service starts."
    read -r -p ":: Go on? [y/N] " answer
    [[ $answer =~ ^[Yy] ]] || exit 1
    if [[ $auto == --auto ]] && ! lsblk -no TYPE | grep -q '^crypt$'; then
        read -r -p ":: No disk here is encrypted, so everyone who starts this laptop would be you. Really log in without a question? [y/N] " answer
        [[ $answer =~ ^[Yy] ]] || auto=""
    fi

    if [[ $program != "$shell" ]]; then
        sudo mkdir -p "$program"
        # Exactly the files of this version, without what an extension or git put there
        tar -C "$shell" --exclude=.git -cf - greeter.qml greeter config services widgets utils modules assets themes data | sudo tar -C "$program" --no-same-owner -xf -
        sudo chown -R root:root "$program"
        sudo chmod -R go-w,a+rX "$program"
    fi
    sudo install -d -m 755 "$place"
    sudo install -d -m 755 -o "$(id -un)" -g "$(id -gn)" "$place/look"
    sudo install -d -m 700 -o greeter -g "$(id -gn greeter)" "$place/memory"
    # Offers you at the first start, and whoever was here last from then on
    sudo test -e "$place/memory/last" || printf 'last\t%s\t\n' "$(id -un)" | sudo install -m 600 -o greeter -g "$(id -gn greeter)" /dev/stdin "$place/memory/last"
    [[ -z $before || $before == greetd.service ]] || echo "$before" | sudo tee "$place/before" >/dev/null

    [[ ! -f $settings || -f $settings.before-aether ]] || sudo cp "$settings" "$settings.before-aether"
    start="$(sed -n 's/^Exec=//p' /usr/share/wayland-sessions/hyprland.desktop 2>/dev/null | head -1)"
    {
        echo "# Written by 'aether login-screen install'. 'aether login-screen remove' takes it back."
        echo "[terminal]"
        echo "vt = 1"
        echo
        echo "[default_session]"
        echo "command = \"$program/greeter/start.sh\""
        echo "user = \"greeter\""
        if [[ $auto == --auto ]]; then
            echo
            echo "# Once after the start of the laptop, without a question"
            echo "[initial_session]"
            echo "command = \"\\\"\$SHELL\\\" -l -c 'exec ${start:-start-hyprland}' >/dev/null 2>&1\""
            echo "user = \"$(id -un)\""
        fi
    } | sudo tee "$settings" >/dev/null
    sync_look
    [[ -z $before || $before == greetd.service ]] || sudo systemctl disable "$before"
    sudo systemctl enable greetd.service
    say "Done. You see it after the next restart."
    say "If it does not work: Ctrl + Alt + F3, log in there, and run: aether login-screen remove"
}

remove_it() {
    local before
    before="$(cat "$place/before" 2>/dev/null || true)"
    say "This removes the login screen of Aether${before:+ and brings $before back}."
    read -r -p ":: Go on? [y/N] " answer
    [[ $answer =~ ^[Yy] ]] || exit 1
    if [[ -f $settings.before-aether ]]; then sudo mv "$settings.before-aether" "$settings"; fi
    sudo systemctl disable greetd.service || true
    [[ -z $before ]] || sudo systemctl enable "$before"
    sudo rm -rf /usr/local/share/aether-greeter /var/lib/aether-greeter
    say "Done.${before:+ $before} ${before:-You log in on the console} from the next restart on."
}

case "${1:-}" in
    install) install_it "${2:-}" ;;
    remove) remove_it ;;
    sync) sync_look ;;
    status)
        if [[ ! -d $place/look ]] || ! grep -qs "aether login-screen" "$settings"; then echo "not installed"; exit 0; fi
        if systemctl is-enabled --quiet greetd.service; then echo "installed"; else echo "installed, but greetd does not start"; fi
        [[ $program == "$shell" ]] || diff -rq "$shell/greeter" "$program/greeter" >/dev/null 2>&1 || echo "from another version. Run 'aether login-screen install' again" ;;
    *) sed -n '2,9s/^# \?//p' "$0"; exit 1 ;;
esac

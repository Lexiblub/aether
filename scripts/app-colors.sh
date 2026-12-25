#!/usr/bin/env bash
# Gives other programs the colors of the theme (Settings -> Appearance).
#   app-colors.sh found                      which of them are there
#   app-colors.sh apply <app...> [-- <from> <to> <command>]...
#   app-colors.sh remove <app...>
#
# The colors go into files of their own, and your config gets a line that loads them.
# Before the first change, a copy of your config is kept as <name>.before-aether.
set -u

config="${XDG_CONFIG_HOME:-$HOME/.config}"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
cache="${XDG_CACHE_HOME:-$HOME/.cache}"
colors="${XDG_STATE_HOME:-$HOME/.local/state}/aether/colors"      # "name #rrggbb" lines
templates="$(dirname "$(readlink -f "$0")")/../data/colors"
changed=0

has() { command -v "$1" >/dev/null 2>&1; }
color() { sed -n "s/^$1 //p" "$colors"; }

# ----- templates: {{primary}} is #rrggbb, {{primary:x}} rrggbb and {{primary:rgb}} r,g,b -----

rules() {
    local name value
    while read -r name value; do
        if [[ $value =~ ^#[0-9a-fA-F]{6}$ ]]; then
            printf 's/{{%s}}/%s/g\ns/{{%s:x}}/%s/g\ns/{{%s:rgb}}/%d,%d,%d/g\n' "$name" "$value" "$name" "${value:1}" "$name" "0x${value:1:2}" "0x${value:3:2}" "0x${value:5:2}"
        else
            printf 's\001{{%s}}\001%s\001g\n' "$name" "$(sed 's/[\\&]/\\&/g' <<<"$value")"
        fi
    done <"$colors"
}

# fill <template> <file>: writes it, but only if something is different
fill() {
    local text
    text="$(sed -f <(rules) "$1")" || return 1
    changed=0
    [[ $text != "$(cat -- "$2" 2>/dev/null)" ]] || return 0
    mkdir -p "$(dirname "$2")" && printf '%s\n' "$text" >"$2" && changed=1
}

# tell <signal> <program>: to read its config again, if there was something new
tell() { ((!changed)) || pkill "$1" -x -u "$UID" "$2" || true; }

# ----- your own config files -----

keep_copy() { [[ ! -f $1 || -e $1.before-aether ]] || cp -L -- "$1" "$1.before-aether"; }

# Written through links, for those who keep their config files elsewhere
write() { local text; text="$(cat)"; mkdir -p "$(dirname "$1")"; printf '%s\n' "$text" >"$1"; }

# first <file> <line>: adds a line at the top
first() {
    ! grep -qxF -- "$2" "$1" 2>/dev/null || return 0
    keep_copy "$1"
    { echo "$2"; cat -- "$1" 2>/dev/null; } | write "$1"
}

# last <file> <line...>: adds lines at the end, where they count more than what is above
mark="# Aether: the colors of the theme"
last() {
    ! grep -qxF -- "$mark" "$1" 2>/dev/null || return 0
    keep_copy "$1"
    { [[ ! -s $1 ]] || { cat -- "$1"; echo; }; echo "$mark"; printf '%s\n' "${@:2}"; } | write "$1"
}

# leave <file> <line>: takes it out again, together with what last() put above it
leave() {
    [[ -f $1 ]] && grep -qxF -- "$2" "$1" || return 0
    awk -v mark="$mark" -v line="$2" '$0 == mark { skip = 1 } !skip && $0 != line { print } $0 == line { skip = 0 }' "$1" | write "$1"
}

# ini <file> <section> <key> <value>: sets it, or takes it out if there is no value
ini() {
    local new
    new="$(awk -v section="[$2]" -v key="$3" -v value="${4-}" '
        function put() { if (value != "" && !done) { print key "=" value; done = 1 } }
        /^\[/ { if (inside) put(); inside = $0 == section; if (inside) seen = 1 }
        inside && $0 ~ "^" key "[ \t]*=" { put(); next }
        { if ($0 == "" && inside) { blank = blank "\n"; next } ; printf "%s", blank; blank = ""; print }
        END { if (inside) put(); if (!seen && value != "") { print "\n" section; put() } }' "$1" 2>/dev/null)"
    [[ $new != "$(cat -- "$1" 2>/dev/null)" ]] || return 0
    keep_copy "$1"
    write "$1" <<<"$new"
}

# ----- one function per kind of program: with "remove" it goes back -----

gtk() {
    local version theme=adw-gtk3
    for version in 3.0 4.0; do
        if [[ ${1-} == remove ]]; then
            leave "$config/gtk-$version/gtk.css" '@import url("aether.css");'
            rm -f -- "$config/gtk-$version/aether.css"
        else
            fill "$templates/gtk.css" "$config/gtk-$version/aether.css"
            first "$config/gtk-$version/gtk.css" '@import url("aether.css");'
        fi
    done
    gsettings get org.gnome.desktop.interface color-scheme >/dev/null 2>&1 || return 0
    if [[ ${1-} == remove ]]; then
        gsettings reset org.gnome.desktop.interface color-scheme
        [[ $(gsettings get org.gnome.desktop.interface gtk-theme) != \'adw-gtk3* ]] || gsettings reset org.gnome.desktop.interface gtk-theme
        return 0
    fi
    [[ $(color mode) == light ]] || theme=adw-gtk3-dark
    # Going back and forth makes open GTK 3 windows read the colors again
    if [[ -d /usr/share/themes/$theme || -d $data/themes/$theme ]] && { ((changed)) || [[ $(gsettings get org.gnome.desktop.interface gtk-theme) != "'$theme'" ]]; }; then
        gsettings set org.gnome.desktop.interface gtk-theme Adwaita
        gsettings set org.gnome.desktop.interface gtk-theme "$theme"
    fi
    gsettings set org.gnome.desktop.interface color-scheme "prefer-$(color mode)"
}

qt() {
    local version file
    for version in 5 6; do
        file="$config/qt${version}ct/qt${version}ct.conf"
        if [[ ${1-} == remove ]]; then
            [[ -f $file ]] || continue
            ini "$file" Appearance custom_palette false
            ini "$file" Appearance color_scheme_path
            rm -f -- "$config/qt${version}ct/colors/aether.conf"
        elif has "qt${version}ct"; then
            fill "$templates/qt.conf" "$config/qt${version}ct/colors/aether.conf"
            ini "$file" Appearance color_scheme_path "$config/qt${version}ct/colors/aether.conf"
            ini "$file" Appearance custom_palette true
        fi
    done
    # KDE's programs take theirs from here
    file="$config/kdeglobals"
    if [[ ${1-} == remove ]]; then
        rm -f -- "$data/color-schemes/Aether.colors"
        [[ -f $file ]] && grep -q '^ColorScheme=Aether$' "$file" || return 0
        # Back to those from before
        { without_kde_colors "$file"; only_kde_colors "$file.before-aether"; } | write "$file"
        ini "$file" General ColorScheme "$(sed -n 's/^ColorScheme=//p' "$file.before-aether" 2>/dev/null | head -1)"
        return 0
    fi
    fill "$templates/kde.colors" "$data/color-schemes/Aether.colors"
    ((changed)) || ! grep -q '^ColorScheme=Aether$' "$file" 2>/dev/null || return 0
    keep_copy "$file"
    { without_kde_colors "$file"; echo; sed -n '/^\[Colors:/,$p' "$data/color-schemes/Aether.colors"; } | write "$file"
    ini "$file" General ColorScheme Aether
}
without_kde_colors() { awk '/^\[/ { skip = /^\[(Colors:|WM\])/ } !skip' "$1" 2>/dev/null; }
only_kde_colors() { awk '/^\[/ { keep = /^\[(Colors:|WM\])/ } keep' "$1" 2>/dev/null; }

terminals() {
    local remove="${1-}" number version file
    if [[ $remove ]]; then
        leave "$config/kitty/kitty.conf" "include aether.conf"
        leave "$config/foot/foot.ini" "include=$config/foot/aether.ini"
        leave "$config/ghostty/config" "config-file = ?aether"
        file="$config/alacritty/alacritty.toml"
        [[ ! -f $file ]] || sed -i --follow-symlinks "s#, \"$config/alacritty/aether.toml\"##; /^\(general\.\)\?import = \[\"${config//\//\\/}\/alacritty\/aether.toml\"\]\$/d" "$file"
        rm -f -- "$config"/kitty/aether.conf "$config"/foot/aether.ini "$config"/ghostty/aether "$config"/alacritty/aether.toml "$data/konsole/Aether.colorscheme"
        printf '\e]104\a\e]110\a\e]111\a\e]112\a\e]117\a\e]119\a' | to_all_terminals
        return 0
    fi
    if has kitty; then
        fill "$templates/kitty.conf" "$config/kitty/aether.conf"
        last "$config/kitty/kitty.conf" "include aether.conf"
        tell -USR1 kitty
    fi
    if has foot; then
        version="$(foot --version | grep -oE '[0-9]+\.[0-9]+' | head -1)"
        # The section got a new name in foot 1.26
        [[ $(printf '%s\n' 1.26 "$version" | sort -V | head -1) == 1.26 ]] && version=colors-dark || version=colors
        fill <(sed "s/{{foot}}/$version/" "$templates/foot.ini") "$config/foot/aether.ini"
        last "$config/foot/foot.ini" "[main]" "include=$config/foot/aether.ini"
    fi
    if has ghostty; then
        fill "$templates/ghostty" "$config/ghostty/aether"
        last "$config/ghostty/config" "config-file = ?aether"
        tell -USR2 ghostty
    fi
    if has alacritty; then
        fill "$templates/alacritty.toml" "$config/alacritty/aether.toml"
        # A table can only be in a TOML file once, and so can a key
        file="$config/alacritty/alacritty.toml"
        if ! grep -qsF "$config/alacritty/aether.toml" "$file"; then
            keep_copy "$file"
            if grep -qsE '^(general\.)?import *= *\[.*\] *$' "$file"; then
                sed -i --follow-symlinks -E "s#^((general\.)?import *= *\[.*)\] *\$#\1, \"$config/alacritty/aether.toml\"]#" "$file"
            elif grep -qs '^\[general\]' "$file"; then
                sed -i --follow-symlinks "/^\[general\]/a import = [\"$config/alacritty/aether.toml\"]" "$file"
            else
                first "$file" "general.import = [\"$config/alacritty/aether.toml\"]"
            fi
        fi
    fi
    # Terminals that are open now take new colors through a signal of their own
    {
        for number in {0..15}; do printf '\e]4;%d;%s\a' "$number" "$(color "color$number")"; done
        printf '\e]10;%s\a\e]11;%s\a\e]12;%s\a\e]17;%s\a\e]19;%s\a' "$(color onSurface)" "$(color surface)" "$(color primary)" "$(color primary)" "$(color onPrimary)"
    } | to_all_terminals
}
to_all_terminals() {
    local text tty
    text="$(cat)"
    for tty in /dev/pts/[0-9]*; do
        # Not to one that stands still (Ctrl+S), it would keep us waiting
        [[ ! -O $tty ]] || printf '%s' "$text" | timeout 1 dd of="$tty" oflag=nonblock,nocreat conv=notrunc status=none 2>/dev/null || true
    done
}

btop() {
    local file="$config/btop/btop.conf"
    if [[ ${1-} == remove ]]; then
        [[ ! -f $file ]] || sed -i --follow-symlinks 's/^color_theme = .*/color_theme = "Default"/' "$file"
        rm -f -- "$config/btop/themes/aether.theme"
        return 0
    fi
    fill "$templates/btop.theme" "$config/btop/themes/aether.theme"
    if ! grep -qs '^color_theme = "aether"' "$file"; then
        keep_copy "$file"
        mkdir -p "$config/btop"
        if grep -qs '^color_theme' "$file"; then
            sed -i --follow-symlinks 's/^color_theme = .*/color_theme = "aether"/' "$file"
        else
            echo 'color_theme = "aether"' >>"$file"
        fi
    fi
    tell -USR2 btop
}

cava() {
    local file="$config/cava/config"
    if [[ ${1-} == remove ]]; then
        [[ ! -f $file ]] || ini "$file" color theme
        rm -f -- "$config/cava/themes/aether"
        return 0
    fi
    fill "$templates/cava" "$config/cava/themes/aether"
    ini "$file" color theme "'aether'"
    tell -USR2 cava
}

neovim() {
    local socket
    if [[ ${1-} == remove ]]; then rm -f -- "$config/nvim/colors/aether.lua"; return 0; fi
    fill "$templates/nvim.lua" "$config/nvim/colors/aether.lua"
    ((changed)) && has nvim || return 0
    for socket in "${XDG_RUNTIME_DIR:-/tmp}"/nvim.*; do
        # Only those that use these colors already
        [[ ! -S $socket ]] || timeout 2 nvim --server "$socket" --remote-expr 'execute("if get(g:, \"colors_name\", \"\") ==# \"aether\" | colorscheme aether | endif")' >/dev/null 2>&1
    done
}

helix() {
    if [[ ${1-} == remove ]]; then rm -f -- "$config/helix/themes/aether.toml"; return 0; fi
    fill "$templates/helix.toml" "$config/helix/themes/aether.toml"
    tell -USR1 'hx|helix'
}

zathura() {
    if [[ ${1-} == remove ]]; then
        leave "$config/zathura/zathurarc" "include aether"
        rm -f -- "$config/zathura/aether"
        return 0
    fi
    fill "$templates/zathura" "$config/zathura/aether"
    last "$config/zathura/zathurarc" "include aether"
}

# The files that pywal writes. Many programs know them, such as Pywalfox for Firefox.
pywal() {
    if [[ ${1-} == remove ]]; then
        ! grep -qs "Written by Aether" "$cache/wal/colors.sh" || rm -f -- "$cache"/wal/colors.json "$cache"/wal/colors.sh "$cache"/wal/colors
        return 0
    fi
    fill "$templates/wal.json" "$cache/wal/colors.json"
    fill "$templates/wal.sh" "$cache/wal/colors.sh"
    ((changed)) || return 0
    for number in {0..15}; do color "color$number"; done >"$cache/wal/colors"
    ! has pywalfox || timeout 5 pywalfox update >/dev/null 2>&1
}

all="gtk qt terminals btop cava neovim helix zathura pywal"
case "${1-}" in
    found)
        echo gtk
        ! { has qt6ct || has qt5ct || has dolphin || has kate || has okular; } || echo qt
        echo terminals
        for name in btop cava zathura; do ! type -P "$name" >/dev/null || echo "$name"; done
        ! has nvim || echo neovim
        ! { has hx || type -P helix >/dev/null; } || echo helix
        echo pywal
        ;;
    apply)
        [[ -s $colors ]] || exit 1
        shift
        while (($#)) && [[ $1 != -- ]]; do
            [[ " $all " != *" $1 "* ]] || "$1" || echo "$1: did not work" >&2
            shift
        done
        # Your own templates
        while (($# >= 4)); do
            fill "${2/#\~/$HOME}" "${3/#\~/$HOME}" || echo "$2: did not work" >&2
            ((!changed)) || [[ -z $4 ]] || setsid sh -c "$4" >/dev/null 2>&1 </dev/null &
            shift 3
        done
        ;;
    remove)
        shift
        for name in "$@"; do [[ " $all " != *" $name "* ]] || "$name" remove; done
        # Your config is what it was, so the copy of it is not needed any more
        find "$config" -maxdepth 3 -type f -name '*.before-aether' 2>/dev/null | while IFS= read -r copy; do
            ! cmp -s -- "$copy" "${copy%.before-aether}" || rm -f -- "$copy"
        done
        ;;
    *) echo "usage: app-colors.sh found | apply <app...> | remove <app...>" >&2; exit 1 ;;
esac
exit 0

#!/usr/bin/env bash
# Fonts, cursors and icons for all apps.
#   app-look.sh list                          what there is, and what is used now: kind <tab> value
#   app-look.sh font|mono|document <"Name 11">
#   app-look.sh scale <1.0>                   the size of all text in GTK apps
#   app-look.sh icons <theme>
#   app-look.sh cursor <theme> <size>
#   app-look.sh animations true|false
desk="org.gnome.desktop.interface"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
config="${XDG_CONFIG_HOME:-$HOME/.config}"

setting() { gsettings get "$desk" "$1" 2>/dev/null | sed "s/^'\(.*\)'$/\1/"; }
change() { ! command -v gsettings >/dev/null || gsettings set "$desk" "$1" "$2"; }

# Qt programs read theirs from qt5ct and qt6ct, if you use those
qt() {
    local file
    for file in "$config"/qt5ct/qt5ct.conf "$config"/qt6ct/qt6ct.conf; do
        [[ ! -f $file ]] || ! grep -q "^$1=" "$file" || sed -i --follow-symlinks "s|^$1=.*|$1=${2//|/}|" "$file"
    done
}

case "$1" in
    list)
        fc-list --format '%{family[0]}\n' | sort -fu | sed 's/^/font\t/'
        fc-list :spacing=100 --format '%{family[0]}\n' | sort -fu | sed 's/^/mono\t/'
        for place in "$HOME/.icons" "$data/icons" /usr/local/share/icons /usr/share/icons; do
            for theme in "$place"/*/; do
                theme="${theme%/}"
                [[ -d $theme && ${theme##*/} != default ]] || continue
                [[ ! -d $theme/cursors && ! -f $theme/manifest.hl && ! -f $theme/manifest.toml ]] || printf 'cursor\t%s\n' "${theme##*/}"
                ! grep -qs '^Directories=.' "$theme/index.theme" || grep -qs '^Hidden=true' "$theme/index.theme" || printf 'icons\t%s\n' "${theme##*/}"
            done
        done | sort -fu
        for name in font-name monospace-font-name document-font-name text-scaling-factor icon-theme cursor-theme cursor-size enable-animations; do
            printf 'now\t%s\t%s\n' "$name" "$(setting "$name")"
        done
        ;;
    font) change font-name "$2" ;;
    mono) change monospace-font-name "$2" ;;
    document) change document-font-name "$2" ;;
    scale) change text-scaling-factor "$2" ;;
    animations) change enable-animations "$2" ;;
    icons)
        change icon-theme "$2"
        qt icon_theme "$2"
        ;;
    cursor)
        change cursor-theme "$2"
        change cursor-size "$3"
        # Programs for X11 look here
        if [[ ! -e $data/icons/default/index.theme ]] || grep -qs '^Comment=Written by Aether' "$data/icons/default/index.theme"; then
            mkdir -p "$data/icons/default"
            printf '[Icon Theme]\nName=Default\nComment=Written by Aether\nInherits=%s\n' "$2" >"$data/icons/default/index.theme"
        fi
        ;;
    *) echo "usage: app-look.sh list | font|mono|document|scale|icons|animations <value> | cursor <theme> <size>" >&2; exit 1 ;;
esac

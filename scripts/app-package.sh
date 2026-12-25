#!/usr/bin/env bash
# Where an app comes from, and how to get rid of it. For the menu of an app in the launcher.
#   app-package.sh about <id of its desktop file>    kind <tab> name <tab> version <tab> size <tab> from <tab> web page
#   app-package.sh remove <id of its desktop file>   asks first. Needs a terminal
#   app-package.sh add <file.AppImage>               makes an app of a program that is a single file
# Kinds: package, flatpak, web (a web page as an app), appimage, own (only a desktop file)
set -uo pipefail
export LC_ALL=C.UTF-8
here="$(dirname "$(readlink -f "$0")")"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
own="$data/applications"
pictures="$data/aether-data/appimages"

fail() { echo "EE $*" >&2; exit 1; }
ask() { local answer; read -r -p ":: $1 [y/N] " answer; [[ $answer =~ ^[Yy] ]]; }
value() { sed -n "s/^$1=//p" "$2" | head -1; }     # of a desktop file

# Prints the file for an id. In a subfolder, the slash is a '-' in the id
desktop_file() {
    local id=$1 folder file dirs
    [[ $id =~ ^[^/]+$ && $id != .* ]] || return 1
    IFS=: read -ra dirs <<<"$data:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}:$data/flatpak/exports/share:/var/lib/flatpak/exports/share"
    for folder in "${dirs[@]}"; do
        file="$folder/applications/$id.desktop"
        [[ -f $file ]] && { echo "$file"; return; }
    done
    for folder in "${dirs[@]}"; do
        [[ $id == *-* && -d $folder/applications ]] || continue
        while IFS= read -r file; do
            [[ "$(sed 's/\//-/g' <<<"${file#"$folder/applications/"}")" == "$id.desktop" ]] && { echo "$file"; return; }
        done < <(find -L "$folder/applications" -mindepth 2 -maxdepth 3 -name '*.desktop' 2>/dev/null)
    done
    return 1
}

# Sets kind and name
look() {
    file="$(desktop_file "$1")" || fail "There is no app '$1'"
    if [[ $(basename "$file") == aether-web-*.desktop ]]; then
        kind=web name="$(value X-Aether-Address "$file")"
    elif name="$(value X-Aether-AppImage "$file")"; [[ $name ]]; then
        kind=appimage
    elif name="$(value X-Flatpak "$file")"; [[ $name ]]; then
        kind=flatpak
    elif name="$(pacman -Qqo -- "$file" 2>/dev/null | head -1)"; [[ $name ]]; then
        kind=package
    else
        kind=own name="$file"
    fi
}

about() {
    local info version="" size="" from="" page=""
    look "$1"
    case $kind in
        package)
            info="$(pacman -Qi -- "$name")"
            field() { sed -n "s/^$1 *: //p" <<<"$info" | head -1; }
            version="$(field Version)" size="$(field 'Installed Size')" page="$(field URL)"
            from="$(pacman -Sl 2>/dev/null | awk -v name="$name" '$2 == name { print $1; exit }')"
            from="${from:-AUR or a file}" ;;
        flatpak)
            info="$(flatpak info "$name" 2>/dev/null)"
            field() { sed -n "s/^ *$1: *//p" <<<"$info" | head -1; }
            version="$(field Version)" size="$(field 'Installed')" from="$(field Origin)" ;;
        appimage)
            [[ -f $name ]] && size="$(numfmt --to=iec-i --suffix=B --format=%.1f "$(stat -c %s -- "$name")")" ;;
        web) page=$name ;;
    esac
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$kind" "$name" "$version" "$size" "$from" "$page"
}

remove() {
    local title icon
    look "$1"
    title="$(value Name "$file")"
    case $kind in
        package)
            echo ":: $title is from the package $name. pacman shows what goes, and asks before it starts."
            sudo pacman -Rs -- "$name" ;;
        flatpak)
            echo ":: $title is a Flatpak"
            if ask "Delete its settings and files in ~/.var/app, too?"; then flatpak uninstall --delete-data "$name"; else flatpak uninstall "$name"; fi ;;
        web)
            ask "Remove the web app $title?" && "$here/web-app.sh" remove "$(basename "$file")" && echo ":: Done" ;;
        appimage)
            ask "Delete $name?" || exit 1
            icon="$(value Icon "$file")"
            [[ $icon != "$pictures"/* ]] || rm -f -- "${icon:?}"
            rm -f -- "${name:?}" "${file:?}"
            echo ":: Done" ;;
        own)
            [[ -w $file ]] || fail "No package has $file, and it does not belong to you"
            echo ":: $title does not belong to a package. The launcher shows it because of this file:"
            echo "   $file"
            ask "Delete that file? The program itself stays where it is" && rm -f -- "$file" && echo ":: Done" ;;
    esac
}

# Puts the program into ~/Applications, and its own desktop file and picture where the launcher finds them
add() {
    local from=$1 to entry icon id line start what
    [[ -f $from ]] || fail "There is no file $from"
    [[ "$(head -c 11 -- "$from" | tail -c 3 | od -An -tx1 | tr -d ' \n')" =~ ^41490[12]$ ]] || fail "$(basename "$from") is not an AppImage"
    mkdir -p "$HOME/Applications" "$own" "$pictures"
    to="$HOME/Applications/$(basename "$from" | sed 's/[^A-Za-z0-9._+-]\+/-/g')"
    [[ "$(readlink -f -- "$from")" == "$(readlink -f -- "$to")" ]] || mv -n -- "$from" "$to"
    [[ -f $to && ! -f $from || "$(readlink -f -- "$from")" == "$(readlink -f -- "$to")" ]] || fail "$to is there already"
    chmod u+x -- "$to"

    work="$(mktemp -d)"
    trap 'rm -rf -- "${work:?}"' EXIT
    # It can take itself apart. That does not start the program in it
    (cd "$work" && for what in '*.desktop' 'usr/share/applications/*' .DirIcon '*.png' '*.svg' 'usr/share/icons/hicolor/*/apps/*'; do timeout 60 "$to" --appimage-extract "$what"; done) >/dev/null 2>&1
    # Often the one at the top is only a link to the other
    entry="$(find -L "$work/squashfs-root" -name '*.desktop' -type f -printf '%d %p\n' 2>/dev/null | sort -n | head -1 | cut -d' ' -f2-)"
    id="appimage-$(basename "$to" | sed 's/\.[Aa]pp[Ii]mage$//; s/[^A-Za-z0-9]\+/-/g' | tr '[:upper:]' '[:lower:]')"

    icon=""
    if [[ $entry ]]; then
        line="$(value Icon "$entry")"
        # The largest one, or the drawing
        icon="$(find -L "$work/squashfs-root" -type f \( -name "$line.svg" -o -name "$line.png" \) -printf '%s %p\n' 2>/dev/null | sort -rn | head -1 | cut -d' ' -f2-)"
    fi
    [[ $icon ]] || icon="$(readlink -f "$work/squashfs-root/.DirIcon" 2>/dev/null)"
    if [[ -f $icon ]]; then
        case "$(file -b --mime-type "$icon")" in
            image/svg*) line=svg ;;
            *) line=png ;;
        esac
        cp -- "$icon" "$pictures/$id.$line" && icon="$pictures/$id.$line"
    else
        icon=application-x-executable
    fi

    # Older ones need FUSE 2, which many systems do not have any more. Without it they unpack themselves
    start="\"$to\""
    ldconfig -p 2>/dev/null | grep -q 'libfuse\.so\.2' || start="env APPIMAGE_EXTRACT_AND_RUN=1 $start"
    {
        if [[ $entry ]]; then
            awk -v start="$start" -v icon="$icon" -v file="$to" '
                /^\[/ { if ($0 == "[Desktop Entry]") print $0 "\nX-Aether-AppImage=" file; else print; next }
                /^Exec=/ { sub(/^Exec=("[^"]*"|[^ ]+)/, ""); print "Exec=" start $0; next }
                /^Icon=/ { print "Icon=" icon; next }
                /^(TryExec|DBusActivatable|X-AppImage)/ { next }
                { print }' "$entry"
        else
            printf '[Desktop Entry]\nX-Aether-AppImage=%s\nType=Application\nName=%s\nExec=%s\nIcon=%s\n' "$to" "$(basename "$to" | sed 's/\.[Aa]pp[Ii]mage$//')" "$start" "$icon"
        fi
    } >"$work/new" && install -m 644 "$work/new" "$own/.$id.new" && mv -f -- "$own/.$id.new" "$own/$id.desktop"    # all at once, the launcher looks right away
    echo "$id"
}

case "${1:-}" in
    about) about "${2:?which app?}" ;;
    remove) remove "${2:?which app?}" ;;
    add) add "${2:?which file?}" ;;
    *) sed -n '2,6s/^# //p' "$0"; exit 1 ;;
esac

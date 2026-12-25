#!/usr/bin/env bash
# For the launcher: lists files and folders, one per line. Folders end with a slash.
#   find-files.sh ""            what you opened last
#   find-files.sh report        everything in your home folder with "report" in its name
#   find-files.sh etc/fst       what starts with "fst" in /etc; ~/ works too
set -uo pipefail
want="${1:-}"

mark_folders() {
    local path
    while IFS= read -r path; do
        if [[ -d "$path" ]]; then printf '%s/\n' "${path%/}"; elif [[ -e "$path" ]]; then printf '%s\n' "$path"; fi
    done
}

if [[ -z "$want" ]]; then
    # GTK and KDE programs note here what they opened
    list="${XDG_DATA_HOME:-$HOME/.local/share}/recently-used.xbel"
    [[ -r "$list" ]] || exit 0
    sed -n 's/.*<bookmark href="file:\/\/\([^"]*\)".* modified="\([^"]*\)".*/\2 \1/p' "$list" | sort -r | head -40 | cut -d' ' -f2- |
        while IFS= read -r url; do
            url="${url//&amp;/&}"
            printf '%b\n' "${url//%/\\x}"
        done | mark_folders
elif [[ "$want" == */* || "$want" == "~" ]]; then
    [[ "$want" == "~"* ]] && path="$HOME${want#"~"}" || path="/$want"
    [[ "$want" == "~" ]] && path="$HOME/"
    folder="${path%/*}/" start="${path##*/}"
    shopt -s nullglob nocaseglob
    [[ "$start" == .* ]] && shopt -s dotglob
    printf '%s\n' "$folder$start"* "$folder"*"$start"* | awk '!seen[$0]++' | head -200 | mark_folders
elif command -v fd >/dev/null 2>&1; then
    pattern="$(sed 's/[][\\.*^$+?(){}|]/\\&/g; s/ \+/.*/g' <<<"$want")"
    timeout 5 fd --color never --ignore-case --absolute-path --type f --type d --type l \
        --exclude node_modules --exclude __pycache__ --max-results 400 -- "$pattern" "$HOME"
else
    pattern="*$(sed 's/[][\\*?]/\\&/g; s/ \+/*/g' <<<"$want")*"
    timeout 5 find "$HOME" -mindepth 1 \( -name '.*' -o -name node_modules -o -name __pycache__ \) -prune -o \
        -iname "$pattern" \( -type d -printf '%p/\n' -o -printf '%p\n' \) 2>/dev/null | head -400
fi
exit 0

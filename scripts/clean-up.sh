#!/usr/bin/env bash
# Frees space on the disk, step by step. Shows what each step would delete, and asks first.
size() { du -sh "$@" 2>/dev/null | tail -1 | cut -f1; }
ask() { local a; read -rp "$1 [y/N] " a; [[ $a == [yY]* ]]; }
title() { printf '\n\e[1m%s\e[0m\n' "$1"; }

free() { df -h --output=avail / | tail -1 | tr -d ' '; }
echo "Free on this disk: $(free)"

if command -v pacman >/dev/null; then
    title "Old packages ($(size /var/cache/pacman/pkg))"
    echo "pacman keeps every version that you ever installed. The last two are enough to go back."
    if command -v paccache >/dev/null; then
        paccache -dvk2 2>/dev/null | tail -1
        ask "Delete older ones?" && sudo paccache -rk2 && sudo paccache -ruk0
    else
        echo "Install pacman-contrib, then this can delete them."
    fi

    mapfile -t orphans < <(pacman -Qtdq 2>/dev/null)
    if (( ${#orphans[@]} )); then
        title "Packages that nothing needs any more (${#orphans[@]})"
        printf '%s ' "${orphans[@]}"; echo
        echo "Read the list first: one of them may be something that you use."
        ask "Remove them?" && sudo pacman -Rns "${orphans[@]}"
    fi
fi

for helper in paru yay; do
    cache="${XDG_CACHE_HOME:-$HOME/.cache}/$helper"
    [[ -d $cache ]] || continue
    title "What $helper downloaded to build packages ($(size "$cache"))"
    ask "Delete it?" && rm -rf -- "$cache"
done

if command -v journalctl >/dev/null; then
    title "Logs of the system ($(journalctl --disk-usage 2>/dev/null | grep -oE '[0-9.]+[KMGT]' | head -1))"
    ask "Keep only the newest 200 MB?" && sudo journalctl --vacuum-size=200M
fi

trash="${XDG_DATA_HOME:-$HOME/.local/share}/Trash"
if [[ -n "$(ls -A "$trash/files" 2>/dev/null)" ]]; then
    title "Trash ($(size "$trash"), $(find "$trash/files" -mindepth 1 -maxdepth 1 | wc -l) things)"
    find "$trash/files" -mindepth 1 -maxdepth 1 -printf "%f\n" | head -10
    ask "Empty it for good?" && rm -rf -- "$trash/files" "$trash/info"
fi

if command -v flatpak >/dev/null; then
    title "Flatpak: parts that no app uses"
    flatpak uninstall --unused
fi

title "Your biggest folders"
du -xh --max-depth=2 "$HOME" 2>/dev/null | sort -rh | sed 1d | head -12

printf '\nFree now: %s\n' "$(free)"
read -rsn1 -p $'\nPress any key to close '

#!/usr/bin/env bash
# Package updates for Aether.
#   updates.sh list [--news]          what could be updated, one per line, separated by tabs
#   updates.sh install [--snapshot]   updates everything, in the terminal that this runs in
#   updates.sh undo                   back to the packages from before the last update, in the terminal, too
helper="$(command -v paru || command -v yay)"

list() {
    # checkupdates works on a copy of the package list. It needs no password, and never
    # leaves the system half updated, like 'pacman -Sy' would.
    checkupdates --nocolor 2>/dev/null | while read -r name from _ to; do printf 'package\t\t%s\t%s\t%s\n' "$name" "$from" "$to"; done
    [[ -n $helper ]] && "$helper" -Qua --color never 2>/dev/null | while read -r name from _ to _; do printf 'package\taur\t%s\t%s\t%s\n' "$name" "$from" "$to"; done
    command -v flatpak >/dev/null && flatpak remote-ls --updates --columns=name,version 2>/dev/null |
        while IFS=$'\t' read -r name to; do printf 'package\tflatpak\t%s\t\t%s\n' "$name" "$to"; done
    command -v fwupdmgr >/dev/null && fwupdmgr refresh >/dev/null 2>&1; firmware | sed 's/^/package\tfirmware\t/'
    [[ -d /usr/lib/modules/$(uname -r) ]] || echo restart
    [[ $1 == --news ]] && news
}

# The mainboard, the disk, a dock... with name, version now and next version
firmware() {
    command -v fwupdmgr >/dev/null || return 0
    fwupdmgr get-updates --json --no-metadata-check 2>/dev/null | jq -r '.Devices[]? | select(.Releases | length > 0) | [.Name, .Version, .Releases[0].Version] | @tsv' 2>/dev/null
}

# A way back if an update breaks something. Not if there is a hook that does it for each update
snapshot() {
    if command -v snapper >/dev/null && [[ -e /etc/snapper/configs/root && ! -e /usr/share/libalpm/hooks/05-snap-pac-pre.hook ]]; then
        echo "A snapshot first, with snapper. It needs your password."
        sudo snapper --config root create --cleanup-algorithm number --description "Before an update" && return
    elif command -v timeshift >/dev/null && grep -qs '"do_first_run" *: *"false"' /etc/timeshift/timeshift.json && [[ ! -e /etc/pacman.d/hooks/00-timeshift-autosnap.hook ]]; then
        echo "A snapshot first, with Timeshift. It needs your password."
        sudo timeshift --create --comments "Before an update" --scripted && return
    else
        return
    fi
    read -rp $'\nThe snapshot did not work. Update without one? [y/N] ' answer
    [[ $answer == [yY]* ]] || exit 1
}

# What archlinux.org announced since the last full update
news() {
    local last title link date
    last="$(grep -a 'starting full system upgrade' /var/log/pacman.log 2>/dev/null | tail -1 | sed 's/^\[\([^]]*\)\].*/\1/')"
    last="$(date -d "${last:-30 days ago}" +%s)"
    curl -sfL --max-time 10 https://archlinux.org/feeds/news/ | tr '\n' ' ' | sed 's/<item>/\n&/g' |
        sed -nE 's|^<item><title>(.*)</title><link>(https://[^<]*)</link>.*<pubDate>([^<]*)</pubDate>.*|\1\t\2\t\3|p' |
        sed 's/&lt;/</g; s/&gt;/>/g; s/&quot;/"/g; s/&#39;/'"'"'/g; s/&amp;/\&/g' |
        while IFS=$'\t' read -r title link date; do
            (( $(date -d "$date" +%s) > last )) && printf 'news\t%s\t%s\t%s\n' "$title" "$link" "$(date -d "$date" +%Y-%m-%d)"
        done
}

install() {
    local headlines answer
    headlines="$(news)"
    if [[ -n $headlines ]]; then
        printf '\n\e[1mArch news since your last update:\e[0m\n'
        cut -f2,3 <<<"$headlines" | sed 's/^/  /; s/\t/\n    /'
        read -rp $'\nRead them first, some updates need a step by hand. Go on? [y/N] ' answer
        [[ $answer == [yY]* ]] || exit 0
    fi
    [[ $1 == --snapshot ]] && snapshot
    if [[ -n $helper ]]; then "$helper" -Syu; else sudo pacman -Syu; fi
    command -v flatpak >/dev/null && flatpak update
    if [[ -n $(firmware) ]]; then
        printf '\n\e[1mThere is new firmware:\e[0m\n'
        firmware | awk -F '\t' '{ print "  " $1 "  " $2 " -> " $3 }'
        read -rp $'\nPlug in the charger. Install it, too? [y/N] ' answer
        [[ $answer == [yY]* ]] && fwupdmgr update
    fi
    local changed
    changed="$(find /etc -name '*.pacnew' 2>/dev/null)"
    [[ -n $changed ]] && printf '\nThese files have a new version beside yours. Compare them with "sudo pacdiff":\n%s\n' "$changed"
    [[ -d /usr/lib/modules/$(uname -r) ]] || printf '\n\e[1mThere is a new kernel. Restart soon, or USB sticks and the like may not work.\e[0m\n'
    finish
}

finish() {
    "$(dirname "$(readlink -f "$0")")/../bin/aether" "do" checkUpdates >/dev/null 2>&1
    read -rsn1 -p $'\nPress any key to close '
}

# The packages from before the last update. pacman keeps old ones for a while
undo() {
    local date name old new file answer files=() missing=()
    # Only the last update that did something counts
    { read -r date; mapfile -t changes; } < <(awk '
        /\] \[PACMAN\] starting full system upgrade/ { if (n) last = all; when = $1; n = 0; all = "" }
        /\] \[ALPM\] upgraded / { if (!n++) all = when; all = all "\n" $4 "\t" substr($5, 2) "\t" substr($7, 1, length($7) - 1) }
        END { if (n) last = all; print last }' /var/log/pacman.log 2>/dev/null)
    if [[ -z $date ]]; then
        echo "There was no update that Aether could take back."
        finish; return
    fi
    date="$(date -d "$(tr -d '[]' <<<"$date")" '+%-d %B, %H:%M')"
    printf '\n\e[1mThe last update was on %s. This would go back:\e[0m\n' "$date"
    for change in "${changes[@]}"; do
        IFS=$'\t' read -r name old new <<<"$change"
        file="$(find /var/cache/pacman/pkg "${XDG_CACHE_HOME:-$HOME/.cache}"/{paru/clone,yay} -maxdepth 2 -name "$name-$old-*.pkg.tar.*" ! -name '*.sig' 2>/dev/null | head -1)"
        if [[ -n $file ]]; then files+=("$file"); printf '  %s  %s -> %s\n' "$name" "$new" "$old"; else missing+=("$name $old"); fi
    done
    if (( ${#missing[@]} )); then
        printf '\n\e[1mThe old version of these is gone, so they stay as they are:\e[0m\n'
        printf '  %s\n' "${missing[@]}"
    fi
    if (( ! ${#files[@]} )); then
        echo; echo "Nothing is left to go back to."
        finish; return
    fi
    printf '\nDo this only if the update broke something, and update again in a few days.\n'
    (( ${#missing[@]} )) && echo "Programs that belong together may not fit any more if only some of them go back."
    read -rp $'\nGo back? [y/N] ' answer
    [[ $answer == [yY]* ]] || exit 0
    sudo pacman -U "${files[@]}"
    [[ -d /usr/lib/modules/$(uname -r) ]] || printf '\n\e[1mThat was the kernel, too. Restart now.\e[0m\n'
    finish
}

case "$1" in
    list) list "$2" ;;
    install) install "$2" ;;
    undo) undo ;;
    *) echo "usage: updates.sh list [--news] | install [--snapshot] | undo" >&2; exit 1 ;;
esac

#!/usr/bin/env bash
# Package updates for Aether.
#   updates.sh list [--news]   what could be updated, one per line, separated by tabs
#   updates.sh install         updates everything, in the terminal that this runs in
helper="$(command -v paru || command -v yay)"

list() {
    # checkupdates works on a copy of the package list. It needs no password, and never
    # leaves the system half updated, like 'pacman -Sy' would.
    checkupdates --nocolor 2>/dev/null | while read -r name from _ to; do printf 'package\t\t%s\t%s\t%s\n' "$name" "$from" "$to"; done
    [[ -n $helper ]] && "$helper" -Qua --color never 2>/dev/null | while read -r name from _ to _; do printf 'package\taur\t%s\t%s\t%s\n' "$name" "$from" "$to"; done
    command -v flatpak >/dev/null && flatpak remote-ls --updates --columns=name,version 2>/dev/null |
        while IFS=$'\t' read -r name to; do printf 'package\tflatpak\t%s\t\t%s\n' "$name" "$to"; done
    [[ -d /usr/lib/modules/$(uname -r) ]] || echo restart
    [[ $1 == --news ]] && news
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
    local headlines
    headlines="$(news)"
    if [[ -n $headlines ]]; then
        printf '\n\e[1mArch news since your last update:\e[0m\n'
        cut -f2,3 <<<"$headlines" | sed 's/^/  /; s/\t/\n    /'
        read -rp $'\nRead them first, some updates need a step by hand. Go on? [y/N] ' answer
        [[ $answer == [yY]* ]] || exit 0
    fi
    if [[ -n $helper ]]; then "$helper" -Syu; else sudo pacman -Syu; fi
    command -v flatpak >/dev/null && flatpak update
    local changed
    changed="$(find /etc -name '*.pacnew' 2>/dev/null)"
    [[ -n $changed ]] && printf '\nThese files have a new version beside yours. Compare them with "sudo pacdiff":\n%s\n' "$changed"
    [[ -d /usr/lib/modules/$(uname -r) ]] || printf '\n\e[1mThere is a new kernel. Restart soon, or USB sticks and the like may not work.\e[0m\n'
    "$(dirname "$(readlink -f "$0")")/../bin/aether" do checkUpdates >/dev/null 2>&1
    read -rsn1 -p $'\nPress any key to close '
}

case "$1" in
    list) list "$2" ;;
    install) install ;;
    *) echo "usage: updates.sh list [--news] | install" >&2; exit 1 ;;
esac

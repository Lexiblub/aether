#!/usr/bin/env bash
# Programs that Aether can do more with, from data/extras.tsv.
#   extras.sh list                 for the settings app. One line each: there|missing|aur, packages,
#                                  name, what for, symbol, extension. "aur" = missing, and there is
#                                  no paru or yay
#   extras.sh missing              the names of those that are not there
#   extras.sh ask                  lets you choose, and installs them
#   extras.sh install all|<name>…  installs these
# Options for the last two: --yes: pacman does not ask again. --later: no word about a restart
set -euo pipefail
here="$(dirname "$(readlink -f "$0")")"
config="${XDG_CONFIG_HOME:-$HOME/.config}/aether/config.json"
helper="$(command -v paru || command -v yay || true)"
kinds=""        # for which kinds of files there is an app

there() { # check
    local one
    case $1 in
        cmd:*) for one in ${1#cmd:}; do command -v "$one" >/dev/null && return 0; done; return 1 ;;
        file:*) [[ -e ${1#file:} ]] ;;
        app:*)
            [[ $kinds ]] || kinds=" $("$here/default-apps.sh" list | awk -F'\t' '$3 != "" { print $1 }' | tr '\n' ' ')"
            [[ $kinds == *" ${1#app:} "* ]] ;;
    esac
}

checks=() packages=() names=() texts=() symbols=() services=() extensions=() states=()
# A tab would swallow empty fields
while IFS='|' read -r check package name text symbol service extension; do
    [[ $check && $check != \#* ]] || continue
    checks+=("$check") packages+=("$package") names+=("$name") texts+=("$text") symbols+=("$symbol") services+=("$service") extensions+=("$extension")
done < <(tr '\t' '|' <"$here/../data/extras.tsv")
for i in "${!checks[@]}"; do
    if there "${checks[i]}"; then states[i]=there
    elif [[ ${packages[i]} == aur/* && ! $helper ]]; then states[i]=aur
    else states[i]=missing; fi
done

# Extensions are off until you want them. Who installs a program for one wants it.
switch_on() { # id
    local aether="$here/../bin/aether"
    if [[ -x $aether ]] || aether="$(command -v aether)"; then
        "$aether" ipc ping ping >/dev/null 2>&1 && "$aether" plugin on "$1" && return
    fi
    [[ -f $config ]] || (umask 077; mkdir -p "$(dirname "$config")"; echo '{}' >"$config")
    local piece=""
    [[ ! $(jq -r '.bar // empty' "$here/../plugins/$1/plugin.json") ]] || piece="plugin:$1"
    # The file has only what you changed. The bar's own list is in the defaults
    (umask 077; jq --arg id "$1" --arg piece "$piece" --slurpfile usual "$here/../config/default-config.json" '
        .plugins.on = ((.plugins.on // []) + [$id] | unique)
        | (.bar.end // $usual[0].bar.end) as $end
        | if $piece != "" and ($end | index($piece) | not) then .bar.end = [$piece] + $end else . end' "$config" >"$config.new") &&
        [[ -s $config.new ]] && cat "$config.new" >"$config"
    rm -f -- "$config.new"
}

install() { # numbers of lines
    local i own=() aur=() start=()
    for i in "$@"; do
        read -ra words <<<"${packages[i]}"
        for word in "${words[@]}"; do if [[ $word == aur/* ]]; then aur+=("${word#aur/}"); else own+=("$word"); fi; done
        read -ra words <<<"${services[i]}"
        start+=("${words[@]}")
    done
    if ((${#own[@]})); then
        sudo pacman -S --needed "${sure[@]}" "${own[@]}" ||
            { echo "EE That did not work. If pacman did not find a package, update your system first: sudo pacman -Syu" >&2; return 1; }
    fi
    if ((${#aur[@]})); then
        if [[ $helper ]]; then "$helper" -S --needed "${aur[@]}" || echo "!! ${aur[*]} did not work." >&2
        else echo "!! Only the AUR has these, so install them by hand: ${aur[*]}" >&2; fi
    fi
    ((!${#start[@]})) || sudo systemctl enable --now "${start[@]}" || true
    for i in "$@"; do
        [[ ! ${extensions[i]} ]] || ! there "${checks[i]}" || switch_on "${extensions[i]}"
    done
    echo ":: Done."

    # Most programs are only looked for at the start
    local answer aether="$here/../bin/aether"
    [[ ! $later ]] && { [[ -x $aether ]] || aether="$(command -v aether)"; } && "$aether" ipc ping ping >/dev/null 2>&1 || return 0
    read -r -p ":: Aether finds them after a restart of its own, which takes a second. Now? [Y/n] " answer || return 0
    [[ $answer == [nN]* ]] || "$aether" restart
}

sure=() later="" words=()
for word in "$@"; do
    case $word in
        --yes) sure=(--noconfirm) ;;
        --later) later=1 ;;
        *) words+=("$word") ;;
    esac
done
set -- "${words[@]}"

case "${1:-}" in
    list) for i in "${!checks[@]}"; do printf '%s\t%s\t%s\t%s\t%s\t%s\n' "${states[i]}" "${packages[i]//aur\//}" "${names[i]}" "${texts[i]}" "${symbols[i]}" "${extensions[i]}"; done ;;
    missing) for i in "${!checks[@]}"; do [[ ${states[i]} == there ]] || echo "${names[i]}"; done ;;
    ask)
        left=()
        for i in "${!checks[@]}"; do [[ ${states[i]} == there ]] || left+=("$i"); done
        ((${#left[@]})) || { echo ":: Everything that Aether can use is installed."; exit 0; }
        echo ":: Aether can do more with some other programs. These are not here yet:"
        echo
        for n in "${!left[@]}"; do
            i=${left[n]}
            printf '  %3d  %-24s %s\n' $((n + 1)) "${names[i]}" "${texts[i]:+${texts[i]}  }$([[ ${states[i]} != aur ]] || echo "(only in the AUR)")"
        done
        echo
        read -r -p ":: Which ones? For example: 1 3 6-9, or all. Enter for none: " answer || true
        [[ $answer ]] || exit 0
        chosen=()
        if [[ $answer == [Aa]ll ]]; then
            for i in "${left[@]}"; do [[ ${states[i]} == aur ]] || chosen+=("$i"); done
        else
            for word in ${answer//,/ }; do
                [[ $word =~ ^([0-9]{1,3})(-([0-9]{1,3}))?$ ]] || { echo "EE I do not understand '$word'." >&2; exit 1; }
                for ((n = 10#${BASH_REMATCH[1]}; n <= 10#${BASH_REMATCH[3]:-${BASH_REMATCH[1]}}; n++)); do
                    ((n >= 1 && n <= ${#left[@]})) || { echo "EE There is no number $n." >&2; exit 1; }
                    chosen+=("${left[n - 1]}")
                done
            done
        fi
        install "${chosen[@]}" ;;
    install)
        shift
        chosen=()
        for word in "$@"; do
            found=""
            for i in "${!checks[@]}"; do
                if [[ $word == all && ${states[i]} == missing || $word == "${names[i]}" ]]; then chosen+=("$i") found=1; fi
            done
            [[ $found || $word == all ]] || { echo "EE There is no '$word' in the list." >&2; exit 1; }
        done
        ((${#chosen[@]})) || { echo ":: Nothing to install."; exit 0; }
        install "${chosen[@]}" ;;
    *) sed -n '2,10s/^# \?//p' "$0"; exit 1 ;;
esac

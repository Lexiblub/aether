#!/usr/bin/env bash
# Which graphics card a laptop with two of them uses.
#   graphics.sh look           what it is now, then all that it can be, then "next" and what it will be after a restart
#   graphics.sh set <mode>     prints "logout" or "restart" if it needs that
# Exit codes: 127 = there is no program for it, 1 = did not work
set -uo pipefail
tool=""
for one in supergfxctl envycontrol system76-power; do command -v $one >/dev/null && { tool=$one; break; }; done
[[ $tool ]] || exit 127
wait_for="${XDG_RUNTIME_DIR:?}/aether-graphics"        # what it will be. A restart empties this folder

case $1 in
    look)
        case $tool in
            supergfxctl)
                supergfxctl --get || exit 1
                supergfxctl --supported | tr -d '[] ' | tr ',' '\n'
                ;;
            envycontrol)
                envycontrol --query || exit 1
                printf '%s\n' integrated hybrid nvidia
                ;;
            system76-power)
                system76-power graphics || exit 1
                printf '%s\n' integrated hybrid nvidia compute
                ;;
        esac
        [[ -s $wait_for ]] && printf 'next %s\n' "$(<"$wait_for")"
        true
        ;;
    set)
        mode=$2
        [[ $mode =~ ^[A-Za-z0-9]+$ ]] || exit 1
        case $tool in
            supergfxctl)
                supergfxctl --mode "$mode" >/dev/null || exit 1
                case $(supergfxctl --pend-action 2>/dev/null) in *[Ll]ogout*) echo logout ;; *[Rr]eboot*) echo restart ;; *) exit 0 ;; esac
                ;;
            envycontrol)
                pkexec envycontrol --switch "$mode" >/dev/null || exit 1
                echo restart
                ;;
            system76-power)
                system76-power graphics "$mode" >/dev/null || exit 1
                echo restart
                ;;
        esac
        printf '%s' "$mode" >"$wait_for"
        ;;
esac

#!/usr/bin/env bash
# Containers and virtual machines.
#   containers.sh list [quiet]     kind <tab> id <tab> name <tab> on|off <tab> image <tab> what it says <tab> ports
#                                  quiet: wakes nobody up. For those that sleep: asleep <tab> docker|vm
#   containers.sh start|stop|restart <kind> <id>
#   containers.sh logs|shell <kind> <id>           in a terminal
# Exit code 5 = Docker is there, but you may not use it
set -uo pipefail

engines=()
command -v podman >/dev/null && engines+=(podman)
# With podman-docker, podman calls itself docker, too
command -v docker >/dev/null && [[ $(docker --version 2>/dev/null) != *podman* ]] && engines+=(docker)

case ${1:-} in
    list)
        code=0
        for engine in "${engines[@]}"; do
            if [[ $engine == docker && ${2:-} && ! $(pidof dockerd) ]]; then
                printf 'asleep\tdocker\n'
                continue
            fi
            if ! said=$("$engine" ps --all --format '{{.ID}}|{{.Names}}|{{.State}}|{{.Image}}|{{.Status}}|{{.Ports}}|{{.Labels}}' 2>&1); then
                [[ $said == *"ermission denied"* ]] && code=5
                continue
            fi
            while IFS='|' read -r id name state image status ports labels; do
                [[ $id ]] || continue
                kind=$engine
                [[ $labels == *distrobox* ]] && kind=distrobox-$engine
                on=off
                [[ $state == [Rr]unning ]] && on=on
                printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$kind" "$id" "$name" "$on" "$image" "$status" "$ports"
            done <<<"$said"
        done
        if command -v virsh >/dev/null && [[ ${2:-} && ! $(pidof libvirtd virtqemud) ]]; then
            printf 'asleep\tvm\n'
        elif command -v virsh >/dev/null; then
            for place in system session; do
                on=$(timeout 5 virsh -q -c "qemu:///$place" list --name --state-running --state-paused 2>/dev/null) || continue
                while read -r name; do
                    [[ $name ]] && printf 'vm-%s\t%s\t%s\t%s\tVirtual machine\t\t\n' "$place" "$name" "$name" "$(grep -qxF -- "$name" <<<"$on" && echo on || echo off)"
                done < <(timeout 5 virsh -q -c "qemu:///$place" list --all --name 2>/dev/null)
            done
        fi
        exit $code
        ;;
    start | stop | restart | logs | shell)
        what=$1 kind=$2 id=$3
        if [[ $kind == vm-* ]]; then
            place=qemu:///${kind#vm-}
            case $what in
                stop) what=shutdown ;;
                restart) what=reboot ;;
                shell) exec virt-viewer --connect "$place" --wait -- "$id" ;;
                logs) exit 1 ;;
            esac
            exec virsh -q -c "$place" "$what" -- "$id"
        fi
        engine=${kind#distrobox-}
        case $what in
            logs) exec "$engine" logs --tail 200 --follow "$id" ;;
            shell)
                [[ $kind == distrobox-* ]] && exec distrobox enter "$4"
                exec "$engine" exec -it "$id" sh -c 'command -v bash >/dev/null && exec bash || exec sh'
                ;;
            *) exec "$engine" "$what" "$id" >/dev/null ;;
        esac
        ;;
esac

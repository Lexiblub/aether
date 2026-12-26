#!/usr/bin/env bash
# What the disks say about themselves, through udisks and without a password. One line each:
#   good|failing <tab> model <tab> what else is known
# Nothing at all for disks that say nothing, such as USB sticks.
export SYSTEMD_BUS_TIMEOUT=10
bus=(busctl --json=short call org.freedesktop.UDisks2)

"${bus[@]}" /org/freedesktop/UDisks2 org.freedesktop.DBus.ObjectManager GetManagedObjects 2>/dev/null | jq -r '
    .data[0] | to_entries[] | .key as $path | .value |
    (."org.freedesktop.UDisks2.Drive".Model.data // "Disk") as $model |
    if ."org.freedesktop.UDisks2.NVMe.Controller" then ."org.freedesktop.UDisks2.NVMe.Controller" |
        select((.SmartUpdated.data // 0) > 0) |
        [$path, $model, (.SmartCriticalWarning.data // [] | length), (.SmartTemperature.data // 0), (.SmartPowerOnHours.data // 0), 0, "nvme"]
    elif ."org.freedesktop.UDisks2.Drive.Ata" then ."org.freedesktop.UDisks2.Drive.Ata" |
        select(.SmartEnabled.data == true and (.SmartUpdated.data // 0) > 0) |
        [$path, $model, (if .SmartFailing.data then 1 else 0 end), (.SmartTemperature.data // 0 | floor), ((.SmartPowerOnSeconds.data // 0) / 3600 | floor), (.SmartNumBadSectors.data // 0), "ata"]
    else empty end | @tsv' 2>/dev/null |
    while IFS=$'\t' read -r path model warnings kelvin hours bad kind; do
        facts=()
        if [[ $kind == nvme ]]; then
            worn="$("${bus[@]}" "$path" org.freedesktop.UDisks2.NVMe.Controller SmartGetAttributes 'a{sv}' 0 2>/dev/null | jq -r '.data[0].percent_used.data // empty' 2>/dev/null)"
            [[ -n $worn ]] && facts+=("$worn% worn")
        fi
        (( bad > 0 )) && facts+=("$bad bad sectors")
        (( kelvin > 200 )) && facts+=("$((kelvin - 273)) °C")
        (( hours > 0 )) && facts+=("$hours hours of work")
        text="$(printf '%s, ' "${facts[@]}")"
        if (( warnings > 0 )); then state=failing; else state=good; fi
        printf '%s\t%s\t%s\n' "$state" "$model" "${text%, }"
    done

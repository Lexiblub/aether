#!/usr/bin/env bash
# What this laptop is made of, one "name<tab>value" per line. For the settings app.
say() { [[ -n ${2// /} ]] && printf '%s\t%s\n' "$1" "$2"; }

. /etc/os-release 2>/dev/null
say System "$PRETTY_NAME"
say Kernel "$(uname -r)"
dmi=/sys/class/dmi/id
model="$(cat $dmi/product_version 2>/dev/null)"        # Lenovo writes the name here
[[ $model =~ ^(|None|[Nn]ot.*|Default.*|To\ be.*|[0-9.]+|Rev.*)$ ]] && model="$(cat $dmi/product_name 2>/dev/null)"
say Laptop "$(cat $dmi/sys_vendor 2>/dev/null) $model"
say Processor "$(sed -n 's/^model name[^:]*: //p' /proc/cpuinfo | head -1 | sed 's/(R)\|(TM)\| CPU//g; s/  */ /g') ($(nproc) threads)"
if command -v lspci >/dev/null; then
    say Graphics "$(lspci | sed -nE 's/^.*(VGA|3D|Display)[^:]*: //p' | sed -E 's/ \(rev .*\)//; s/Corporation |Advanced Micro Devices, Inc\. //g' | paste -sd ';' | sed 's/;/, /g')"
fi
say Memory "$(awk '/MemTotal/ { printf "%.1f GiB", $2 / 1048576 }' /proc/meminfo)"
say Disk "$(df -h --output=used,size,pcent / | awk 'NR == 2 { print $1 "iB of " $2 "iB used (" $3 ")" }')"
while IFS=$'\t' read -r state model facts; do
    if [[ $state == good ]]; then say "Disk health" "Good${facts:+, $facts} ($model)"; else say problem "The disk $model may fail soon. Save your files somewhere else"; fi
done < <("$(dirname "$0")/disk-health.sh")
say Hyprland "$(hyprctl version -j 2>/dev/null | jq -r '.version // .tag // empty' 2>/dev/null)"
command -v pacman >/dev/null && say Packages "$(pacman -Qq | wc -l), $(pacman -Qqm | wc -l) of them not from Arch"
say Running "$(awk '{ d = int($1 / 86400); h = int($1 % 86400 / 3600); m = int($1 % 3600 / 60); printf "%s%s%d min", d ? d " d " : "", h ? h " h " : "", m }' /proc/uptime)"

# Things that need a look
while read -r unit _; do say problem "$unit has failed"; done < <(systemctl --failed --plain --no-legend 2>/dev/null)
while read -r unit _; do say problem "$unit has failed (yours)"; done < <(systemctl --user --failed --plain --no-legend 2>/dev/null)
[[ -d /usr/lib/modules/$(uname -r) || ! -d /usr/lib/modules ]] || say problem "There is a new kernel. Restart soon"
exit 0

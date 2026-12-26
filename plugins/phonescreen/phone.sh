#!/usr/bin/env bash
# The screen of an Android phone in a window, or its camera as a webcam. Runs until the window is closed.
#   phone.sh screen <file that remembers the address, or nothing> [options for scrcpy]
#   phone.sh camera <file that remembers the address, or nothing> <front|back>
# Says "ask" while the phone asks whether this laptop may do that, and "on" when it works.
# Exit codes: 127 = no scrcpy, 30 = no phone, 31 = not allowed, 32 = no program for webcams
set -uo pipefail
what=$1 known=$2
shift 2
command -v scrcpy >/dev/null && command -v adb >/dev/null || exit 127

# adb leaves a server behind, which nobody needs afterwards
pgrep -x adb >/dev/null && mine="" || mine=yes
child=""
trap '[[ -z $child ]] || kill "$child" 2>/dev/null; [[ -z $mine ]] || adb kill-server >/dev/null 2>&1' EXIT
trap 'exit 143' TERM INT
state() { adb devices 2>/dev/null | sed 1d | awk -F '\t' -v s="$1" '$2 == s { print $1; exit }'; }

phone="$(state device)"
if [[ -z $phone && -s $known ]]; then
    address="$(<"$known")"
    [[ $address =~ ^[0-9.]+:[0-9]+$ ]] && timeout 6 adb connect "$address" >/dev/null 2>&1
    phone="$(state device)"
fi
if [[ -z $phone && $(state unauthorized) ]]; then
    echo ask
    for ((i = 0; i < 60 && ${#phone} == 0; i++)); do sleep 1; phone="$(state device)"; [[ $(state unauthorized)$phone ]] || break; done
    [[ $phone ]] || exit 31
fi
[[ $phone ]] || exit 30

# From now on it also works through the Wi-Fi, until the phone is switched off
if [[ $known && $phone != *:* && $phone != *._tcp* ]]; then
    address="$(adb -s "$phone" shell ip -f inet addr show wlan0 2>/dev/null | sed -n 's/^ *inet \([0-9.]*\).*/\1/p' | head -n 1)"
    if [[ $address ]] && adb -s "$phone" tcpip 5555 >/dev/null 2>&1; then
        (umask 077; printf '%s:5555' "$address" >"$known")
        timeout 10 adb -s "$phone" wait-for-device
    fi
fi

if [[ $what == camera ]]; then
    webcam() { grep -lsi 'phone\|loopback\|dummy video' /sys/devices/virtual/video4linux/video*/name | head -n 1 | sed 's#/name$##; s#.*/#/dev/#'; }
    if [[ -z $(webcam) ]]; then
        modinfo v4l2loopback >/dev/null 2>&1 || exit 32
        echo password
        pkexec modprobe v4l2loopback devices=1 exclusive_caps=1 card_label=Phone || exit 1
        for ((i = 0; i < 20; i++)); do [[ $(webcam) && -w $(webcam) ]] && break; sleep 0.2; done
    fi
    [[ $(webcam) ]] || exit 32
    set -- --video-source=camera "--camera-facing=$1" --camera-size=1280x720 --no-audio --no-window "--v4l2-sink=$(webcam)"
fi

echo on
scrcpy --serial="$phone" "$@" </dev/null >/dev/null 2> >(grep -i 'error' | tail -n 1 >&2) &
child=$!
wait "$child"
code=$?
child=""
exit $((code == 0 ? 0 : 1))

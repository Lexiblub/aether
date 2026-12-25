#!/usr/bin/env bash
# Stops a program and everything it started, or lets it go on: pause-app.sh <process id> <the shell's own id>
# Says "paused", "running" or "no" (Aether itself is among them). A paused program uses no processor time.
set -euo pipefail
[[ $1 =~ ^[0-9]+$ ]] || exit 1
family=("$1")
for ((i = 0; i < ${#family[@]}; i++)); do
    mapfile -t -O "${#family[@]}" family < <(pgrep -P "${family[i]}" || true)
done
for pid in "${family[@]}"; do
    [[ $pid != "${2:-}" ]] || { echo no; exit; }
done
if [[ $(ps -o state= -p "$1") == T* ]]; then
    kill -CONT "${family[@]}"
    echo running
else
    kill -STOP "${family[@]}"
    echo paused
fi

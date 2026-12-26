#!/usr/bin/env bash
# What each of these processes was started with, one JSON line per process id: { pid, command, folder }.
# The folder is where the shell inside a terminal is right now. For opening the same windows after the next login.
for pid in "$@"; do
    [[ $pid =~ ^[0-9]+$ && -r /proc/$pid/cmdline ]] || continue
    folder="$(readlink "/proc/$pid/cwd")"
    child="$(pgrep -P "$pid" -x 'bash|zsh|fish|nu|sh|elvish|xonsh' | head -1)"
    [[ -z $child ]] || folder="$(readlink "/proc/$child/cwd")"
    jq -cn --argjson pid "$pid" --rawfile line "/proc/$pid/cmdline" --arg folder "$folder" '{ pid: $pid, command: ($line | split("\u0000") | if last == "" then .[:-1] else . end), folder: $folder }'
done

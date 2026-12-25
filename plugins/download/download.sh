#!/usr/bin/env bash
# download.sh <folder> <temporary folder> <yt-dlp with its options…>
# Loads into the temporary folder. After a stop or an error it stays, so that it can go on from there.
# Then it moves what came into the folder, without replacing anything there: yt-dlp alone would take
# a video that is there already apart if you ask for its sound. Prints file|path for each.
set -uo pipefail
folder=$1 here=$2
shift 2
mkdir -p "$folder" "$here" || exit 1
find "${here%/*}" -mindepth 1 -maxdepth 1 -type d -mtime +7 -exec rm -rf -- {} + 2>/dev/null

"$@" &
child=$!
trap 'kill "$child" 2>/dev/null; wait "$child"; exit 143' TERM INT HUP
wait "$child"
code=$?
((code == 0)) || exit "$code"

shopt -s nullglob dotglob
for file in "$here"/*; do
    name=${file##*/} to=$folder/${file##*/} n=2
    while [[ -e $to ]]; do
        if [[ $name == *.* ]]; then to="$folder/${name%.*} ($n).${name##*.}"; else to="$folder/$name ($n)"; fi
        ((n++))
    done
    mv -- "$file" "$to" && echo "file|$to"
done
rmdir -- "$here"

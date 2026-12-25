#!/usr/bin/env bash
# Plays a sound: one of Aether's (message, alarm, done) or a file. sound.sh <sound> [volume 0-100]
file=$1
[[ $file == */* ]] || file="$(dirname "$(readlink -f "$0")")/../assets/sounds/$file.wav"
[[ -f $file ]] || exit 1
part="$((${2:-100})).0"
# Without a sound card they would wait forever
if command -v pw-play >/dev/null; then exec timeout 60 pw-play --volume "$(awk "BEGIN { print $part / 100 }")" "$file"
elif command -v paplay >/dev/null; then exec timeout 60 paplay --volume "$((65536 * ${2:-100} / 100))" "$file"
elif command -v aplay >/dev/null; then exec timeout 60 aplay -q "$file"
fi

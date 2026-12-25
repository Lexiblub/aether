#!/usr/bin/env bash
# Puts a file on the internet, and prints its link.
#   upload.sh <service> <file> [command of your own, {file} becomes the file]
set -euo pipefail
service=$1 file=$2 own=${3:-}
[[ -r $file && -f $file ]] || { echo "This file cannot be read" >&2; exit 1; }

# With a simple name, because names tell a lot, and curl reads some letters in them as commands
folder="$(mktemp -d "${XDG_RUNTIME_DIR:?}/aether-upload.XXXXXX")"
trap 'rm -rf "${folder:?}"' EXIT
ending="${file##*.}"
[[ $ending =~ ^[A-Za-z0-9]{1,8}$ && $file == *.* ]] || ending=bin
plain="$folder/file.${ending,,}"
ln -s -- "$(realpath -- "$file")" "$plain"
# Photos tell where they were taken
if command -v exiftool >/dev/null && exiftool -q -gps:all= -xmp:geotag= -o "$folder/clean.${ending,,}" "$plain" 2>/dev/null; then
    plain="$folder/clean.${ending,,}"
fi
send() { curl -sS --fail --max-time 300 --user-agent "Aether desktop shell" "$@"; }

case $service in
    hour | day | days3)
        case $service in hour) time=1h ;; day) time=24h ;; *) time=72h ;; esac
        link="$(send -F reqtype=fileupload -F "time=$time" -F "fileToUpload=@$plain" https://litterbox.catbox.moe/resources/internals/api.php)" ;;
    stay) link="$(send -F reqtype=fileupload -F "fileToUpload=@$plain" https://catbox.moe/user/api.php)" ;;
    0x0) link="$(send -F "file=@$plain" https://0x0.st)" ;;
    own)
        [[ $own ]] || { echo "Choose a command in the settings first" >&2; exit 1; }
        link="$(sh -c "${own//\{file\}/\"\$1\"}" sh "$plain" | grep -oE 'https?://[^[:space:]"<>]+' | head -n 1)" ;;
    *) exit 1 ;;
esac
link="${link//[$'\r\n']/}"
[[ $link =~ ^https?://[^[:space:]]+$ ]] || { echo "${link:-No answer}" | head -c 200 >&2; exit 1; }
printf '%s\n' "$link"

#!/usr/bin/env bash
# Makes another file out of one, next to it, and prints its name. The original stays.
#   convert.sh <how> <file>
set -euo pipefail
[[ -e $2 ]] || { echo "This file is gone" >&2; exit 1; }
how=$1 file="$(realpath -- "$2")"
folder="$(dirname "$file")" name="$(basename "$file")"
plain="${name%.*}"
[[ $plain ]] || plain=$name

need() { command -v "$1" >/dev/null || { echo "This needs ${2:-$1}" >&2; exit 1; }; }

# A name that is still free: free <name> [ending]
free() {
    local try="$folder/$1${2:+.$2}" i=2
    while [[ -e $try ]]; do try="$folder/$1 ($i)${2:+.$2}"; i=$((i + 1)); done
    echo "$try"
}

work="$(mktemp -d "$folder/.convert.XXXXXX")"
trap 'rm -rf -- "${work:?}"' EXIT

# Saves it under its real name only when it is complete
finish() {
    mv -- "$1" "$2"
    chmod --reference="$file" "$2" 2>/dev/null || true
    echo "$2"
}
picture() { need magick imagemagick; magick "$file" "${@:2}" "$work/out.$1"; }
film() { need ffmpeg; ffmpeg -v error -nostdin -i "$file" "${@:2}" "$work/out.$1"; }

case $how in
    jpg) picture jpg -auto-orient -background white -flatten -quality 90; finish "$work/out.jpg" "$(free "$plain" jpg)" ;;
    png) picture png -auto-orient; finish "$work/out.png" "$(free "$plain" png)" ;;
    webp) picture webp -auto-orient -quality 85; finish "$work/out.webp" "$(free "$plain" webp)" ;;
    half) end="${name##*.}"; picture "$end" -auto-orient -resize 50%; finish "$work/out.$end" "$(free "$plain, smaller" "$end")" ;;
    clean) end="${name##*.}"; picture "$end" -auto-orient -strip; finish "$work/out.$end" "$(free "$plain, without data" "$end")" ;;
    picture-pdf) picture pdf -auto-orient -background white -flatten; finish "$work/out.pdf" "$(free "$plain" pdf)" ;;
    mp4) film mp4 -c:v libx264 -crf 21 -preset medium -pix_fmt yuv420p -vf "scale=trunc(iw/2)*2:trunc(ih/2)*2" -c:a aac -b:a 160k -movflags +faststart; finish "$work/out.mp4" "$(free "$plain" mp4)" ;;
    small) film mp4 -c:v libx264 -crf 28 -preset medium -pix_fmt yuv420p -vf "scale='min(1280,iw)':-2" -r 30 -c:a aac -b:a 96k -movflags +faststart; finish "$work/out.mp4" "$(free "$plain, smaller" mp4)" ;;
    gif) film gif -vf "fps=12,scale='min(640,iw)':-2:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse"; finish "$work/out.gif" "$(free "$plain" gif)" ;;
    mp3 | opus)
        need ffmpeg
        [[ $(ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$file") ]] || { echo "There is no sound in it" >&2; exit 1; } ;;&
    mp3) film mp3 -vn -q:a 2; finish "$work/out.mp3" "$(free "$plain" mp3)" ;;
    opus) film opus -vn -c:a libopus -b:a 96k; finish "$work/out.opus" "$(free "$plain" opus)" ;;
    office-pdf)
        need soffice libreoffice
        soffice --headless --convert-to pdf --outdir "$work" "$file" >/dev/null 2>&1
        finish "$work/$plain.pdf" "$(free "$plain" pdf)" ;;
    pdf-text)
        need pdftotext poppler
        pdftotext -layout "$file" "$work/out.txt"
        grep -q '[[:alnum:]]' "$work/out.txt" || { echo "There is no text in it, only pictures" >&2; exit 1; }
        finish "$work/out.txt" "$(free "$plain" txt)" ;;
    pdf-pictures) need pdftoppm poppler; mkdir "$work/pages"; pdftoppm -r 150 -png "$file" "$work/pages/page"; finish "$work/pages" "$(free "$plain, pages")" ;;
    zip) need bsdtar libarchive; bsdtar -a -cf "$work/out.zip" -C "$folder" -- "$name"; finish "$work/out.zip" "$(free "$name" zip)" ;;
    unpack)
        need bsdtar libarchive
        mkdir "$work/inside"
        bsdtar -xf "$file" -C "$work/inside"
        finish "$work/inside" "$(free "${plain%.tar}")" ;;
    *) echo "unknown: $how" >&2; exit 1 ;;
esac

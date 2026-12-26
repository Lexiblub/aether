#!/usr/bin/env bash
# What is in a file, for the preview in the launcher.
#   look-into.sh <file or folder> <name for a picture that has to be made>
# First line: picture, text, list or nothing, <tab> how large and how old it is, <tab> the picture.
# Below that, the text or the list.
set -uo pipefail
export LC_ALL=C.UTF-8
path=${1:?} made=${2:?}
[[ -e $path ]] || exit 0

ago() {
    local s=$(($(date +%s) - $1))
    if ((s < 120)); then echo "just now"
    elif ((s < 7200)); then echo "$((s / 60)) minutes ago"
    elif ((s < 172800)); then echo "$((s / 3600)) hours ago"
    elif ((s < 5184000)); then echo "$((s / 86400)) days ago"
    else date -d "@$1" +%F; fi
}
answer() { printf '%s\t%s\t%s\n' "$1" "$facts" "${2:-}"; }
limit() { timeout 5 "$@" 2>/dev/null; }

kind="$(file -Lb --mime-type -- "$path")"
facts="$(ago "$(stat -Lc %Y -- "$path")")"
if [[ -d $path ]]; then
    list="$(limit ls -A -p --group-directories-first -- "$path" | head -200)"
    count="$(grep -c . <<<"$list")"
    ((count < 200)) || count="more than 199"
    facts="$count inside, changed $facts"
    answer list
    head -60 <<<"$list"
    exit
fi
facts="$(numfmt --to=si --suffix=B --format=%.1f "$(stat -Lc %s -- "$path")" | sed 's/\([0-9]\)\([A-Za-z]\)/\1 \2/; s/\.0 B$/ B/'), $facts"
# Many programs call these simply an archive
[[ ! ${path,,} =~ \.(docx|xlsx|pptx|odt|ods|odp)$ ]] || kind=application/vnd.oasis.opendocument

case "$kind" in
    image/*)
        size="$(file -Lb -- "$path" | grep -oE '[0-9]{2,} ?x ?[0-9]{2,}' | tail -1 | sed 's/ \?x \?/ × /')"
        facts="${size:+$size, }$facts"
        answer picture "$path" ;;
    application/pdf)
        [[ -s $made.png ]] || limit pdftoppm -png -singlefile -f 1 -l 1 -scale-to 900 "$path" "$made"
        pages="$(limit pdfinfo "$path" | sed -n 's/^Pages: *//p')"
        [[ -z $pages ]] || facts="$pages page$([[ $pages == 1 ]] || echo s), $facts"
        if [[ -s $made.png ]]; then answer picture "$made.png"; else answer nothing; fi ;;
    video/*)
        [[ -s $made.png ]] || limit ffmpeg -v error -ss 3 -i "$path" -frames:v 1 -vf scale=720:-2 -y "$made.png" </dev/null
        [[ -s $made.png ]] || limit ffmpeg -v error -i "$path" -frames:v 1 -vf scale=720:-2 -y "$made.png" </dev/null
        long="$(limit ffprobe -v error -show_entries format=duration -of csv=p=0 "$path" | cut -d. -f1)"
        [[ ! $long =~ ^[0-9]+$ ]] || facts="$(printf '%d:%02d' $((long / 60)) $((long % 60))), $facts"
        if [[ -s $made.png ]]; then answer picture "$made.png"; else answer nothing; fi ;;
    audio/*)
        [[ -s $made.png ]] || limit ffmpeg -v error -i "$path" -an -frames:v 1 -vf scale=600:-2 -y "$made.png" </dev/null
        tags="$(limit ffprobe -v error -show_entries format=duration:format_tags=title,artist,album,date -of default=nw=1 "$path")"
        tag() { sed -n "s/^\(TAG:\)\?$1=//Ip" <<<"$tags" | head -1; }
        long="$(tag duration | cut -d. -f1)"
        [[ ! $long =~ ^[0-9]+$ ]] || facts="$(printf '%d:%02d' $((long / 60)) $((long % 60))), $facts"
        if [[ -s $made.png ]]; then answer picture "$made.png"; else answer text; fi
        for name in title artist album date; do tag "$name"; done ;;
    application/zip | application/x-tar | application/gzip | application/x-7z-compressed | application/x-rar | application/zstd | application/x-xz | application/x-bzip2 | application/java-archive | application/vnd.android.package-archive)
        list="$(limit bsdtar -tf "$path" | head -200)"
        if [[ $list ]]; then answer list; head -60 <<<"$list"; else answer nothing; fi ;;
    application/vnd.openxmlformats* | application/vnd.oasis.opendocument*)
        # Their text is in one of the files inside
        text="$(limit bsdtar -xOf "$path" word/document.xml content.xml xl/sharedStrings.xml ppt/slides/slide1.xml | head -c 400000 | sed 's/<\/\(w:p\|text:p\|text:h\|si\|a:p\)>/\n/g; s/<[^>]*>//g; s/&lt;/</g; s/&gt;/>/g; s/&amp;/\&/g' | head -c 6000)"
        if [[ $text ]]; then answer text; printf '%s\n' "$text"; else answer nothing; fi ;;
    *)
        if [[ "$(file -Lb --mime-encoding -- "$path")" != binary ]]; then
            answer text
            head -c 6000 -- "$path" | head -80 | cut -c1-200
        else
            answer nothing
        fi ;;
esac
exit 0

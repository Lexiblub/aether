#!/usr/bin/env bash
# Which program opens what.
#   default-apps.sh list                 one line per kind: kind <tab> current <tab> all that could, with spaces
#   default-apps.sh set <kind> <app>     app is the name of its .desktop file, such as firefox.desktop
declare -A types=(
    [browser]="x-scheme-handler/https x-scheme-handler/http text/html application/xhtml+xml"
    [mail]="x-scheme-handler/mailto"
    [files]="inode/directory"
    [text]="text/plain text/markdown text/x-log text/x-shellscript application/x-shellscript application/json text/x-python text/css text/x-csrc text/x-lua application/toml application/yaml"
    [pictures]="image/png image/jpeg image/gif image/webp image/svg+xml image/bmp image/tiff image/avif image/heif image/jxl"
    [videos]="video/mp4 video/x-matroska video/webm video/quicktime video/x-msvideo video/mpeg video/ogg"
    [music]="audio/mpeg audio/flac audio/ogg audio/x-wav audio/mp4 audio/aac audio/opus audio/x-vorbis+ogg"
    [pdf]="application/pdf"
    [archives]="application/zip application/x-tar application/x-7z-compressed application/x-compressed-tar application/x-xz-compressed-tar application/vnd.rar application/gzip"
)

IFS=: read -ra places <<<"${XDG_DATA_HOME:-$HOME/.local/share}:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}:/var/lib/flatpak/exports/share"

case "$1" in
    list)
        for kind in "${!types[@]}"; do
            {
                type="${types[$kind]%% *}"
                all="$(for place in "${places[@]}"; do grep -lsE "^MimeType=(.*;)?$type(;|$)" "$place"/applications/*.desktop; done | sed 's#.*/##' | sort -u | tr '\n' ' ')"
                printf '%s\t%s\t%s\n' "$kind" "$(xdg-mime query default "$type" 2>/dev/null)" "$all"
            } &
        done
        wait
        ;;
    set)
        [[ -n ${types[$2]} && $3 =~ ^[A-Za-z0-9._@+-]+\.desktop$ ]] || { echo "unknown kind or app" >&2; exit 1; }
        read -ra list <<<"${types[$2]}"
        xdg-mime default "$3" "${list[@]}"
        [[ $2 != browser ]] || xdg-settings set default-web-browser "$3" 2>/dev/null || true
        ;;
    *) echo "usage: default-apps.sh list | set <kind> <app.desktop>" >&2; exit 1 ;;
esac

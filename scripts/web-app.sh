#!/usr/bin/env bash
# Web pages as apps: an entry in the launcher and a window without the parts of a browser.
#   web-app.sh list                     file <tab> name <tab> address <tab> picture
#   web-app.sh add <name> <address>     looks for the picture of the page, on that page
#   web-app.sh remove <file>
set -uo pipefail
apps="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
pictures="${XDG_DATA_HOME:-$HOME/.local/share}/aether-data/web"

get() { curl -fsSL --max-time 12 --max-filesize 4000000 --proto '=http,https' --compressed -A "Mozilla/5.0 (X11; Linux x86_64)" "$@"; }

# Makes a whole address of one that stands in a page
whole() {
    local base=$1 link=$2 site
    link="${link//&amp;/&}"
    site="$(grep -oE '^https?://[^/?#]+' <<<"$base")"
    case "$link" in
        http://* | https://*) echo "$link" ;;
        //*) echo "${base%%:*}:$link" ;;
        /*) echo "$site$link" ;;
        *) base="${base%%[?#]*}"; [[ $base == "$site" ]] && base+=/; echo "${base%/*}/$link" ;;
    esac
}

# The <link> elements of a page with this kind of rel, the largest picture first: address only
links() {
    tr '\n' ' ' <<<"$2" | grep -oiE '<link [^>]*>' | grep -iE "rel=[\"']?([^\"'>]* )?$1[\"' >]" | while IFS= read -r tag; do
        size="$(grep -oiE "sizes=[\"']?[0-9]+" <<<"$tag" | grep -oE '[0-9]+$')"
        link="$(sed -nE "s/.*[ ]href=(\"([^\"]*)\"|'([^']*)'|([^ >]+)).*/\2\3\4/Ip" <<<"$tag")"
        [[ $link ]] && printf '%s\t%s\n' "${size:-0}" "$link"
    done | sort -rn | cut -f2
}

# Saves the picture of the page as $1 and an ending that fits, and prints the name of the file
picture() {
    local file=$1 address=$2 page list link kind temporary
    page="$(get "$address" | head -c 1500000)" || true
    list="$(
        while IFS= read -r link; do
            link="$(whole "$address" "$link")"
            get "$link" | jq -r '[.icons[]? | select((.purpose // "any") | test("any")) | {src, size: ((.sizes // "0") | split("x")[0] | tonumber? // 0)}] | sort_by(-.size)[].src' 2>/dev/null |
                while IFS= read -r inside; do whole "$link" "$inside"; done
        done < <(links manifest "$page" | head -1)
        for kind in apple-touch-icon apple-touch-icon-precomposed icon; do
            links "$kind" "$page" | while IFS= read -r link; do whole "$address" "$link"; done
        done
        whole "$address" /apple-touch-icon.png
        whole "$address" /favicon.ico
    )"
    mkdir -p "$pictures"
    temporary="$file.part"
    while IFS= read -r link; do
        get -o "$temporary" "$link" 2>/dev/null || continue
        case "$(file -b --mime-type "$temporary")" in
            image/png) kind=png ;;
            image/svg+xml) kind=svg ;;
            image/webp) kind=webp ;;
            image/jpeg) kind=jpg ;;
            image/vnd.microsoft.icon | image/x-icon) kind=ico ;;
            *) continue ;;
        esac
        mv -- "$temporary" "$file.$kind" && echo "$file.$kind"
        return
    done < <(awk '!seen[$0]++' <<<"$list" | head -8)
    rm -f -- "${temporary:?}"
}

case "${1:-}" in
    list)
        for file in "$apps"/aether-web-*.desktop; do
            [[ -f $file ]] || continue
            printf '%s\t%s\t%s\t%s\n' "$(basename "$file")" "$(sed -n 's/^Name=//p' "$file" | head -1)" "$(sed -n 's/^X-Aether-Address=//p' "$file")" "$(sed -n 's/^Icon=//p' "$file")"
        done ;;
    add)
        name="$(tr -d '\n\r\t' <<<"${2:?name}" | cut -c1-80)" address=${3:?address}
        [[ $address =~ ^https?:// ]] || address="https://$address"
        allowed='^https?://[A-Za-z0-9.-]+(:[0-9]+)?([/?#][]A-Za-z0-9._~:/?#@!&()*+,;=%[-]*)?$'
        [[ $address =~ $allowed ]] || { echo "This is not an address of the web" >&2; exit 1; }
        id="$(tr '[:upper:]' '[:lower:]' <<<"$name" | sed 's/[^a-z0-9]\+/-/g; s/^-//; s/-$//')"
        [[ $id ]] || id="$(sha256sum <<<"$name" | cut -c1-12)"

        # Browsers on the base of Chromium can do it. With others, it opens as a normal page
        browser=""
        usual="$(xdg-mime query default x-scheme-handler/https 2>/dev/null | cut -d. -f1)"
        for try in chromium google-chrome-stable brave brave-browser vivaldi-stable microsoft-edge-stable helium-browser thorium-browser; do
            command -v "$try" >/dev/null || continue
            [[ $browser && ! ( $usual && $try == "$usual"* ) ]] || browser=$try
        done
        host="$(sed -E 's#^https?://([^/:?#]+).*#\1#' <<<"$address")"
        path="$(sed -E 's#^https?://[^/?#]+##; s#[?#].*##' <<<"$address")"
        case "$browser" in
            brave*) class=brave ;;
            vivaldi*) class=vivaldi ;;
            microsoft-edge*) class=msedge ;;
            *) class=chrome ;;
        esac
        icon="$(picture "$pictures/$id" "$address")"
        mkdir -p "$apps"
        {
            echo "[Desktop Entry]"
            echo "Type=Application"
            echo "Name=$name"
            echo "Comment=${host#www.}"
            if [[ $browser ]]; then
                echo "Exec=$browser \"--app=${address//%/%%}\""
                # How the window calls itself, for its icon in the bar and the dock
                echo "StartupWMClass=$class-${host}_$(tr / _ <<<"${path:-/}")-Default"
            else
                echo "Exec=xdg-open \"${address//%/%%}\""
            fi
            echo "Icon=${icon:-web-browser}"
            echo "Categories=Network;"
            echo "X-Aether-Address=$address"
        } > "$apps/.aether-web-$id.new" && mv -f -- "$apps/.aether-web-$id.new" "$apps/aether-web-$id.desktop"      # all at once, the launcher looks right away
        [[ $browser ]] || echo "opens in your normal browser" ;;
    remove)
        file=${2:-}
        [[ $file =~ ^aether-web-[a-z0-9-]+\.desktop$ && -f $apps/$file ]] || { echo "no such app" >&2; exit 1; }
        icon="$(sed -n 's/^Icon=//p' "$apps/$file")"
        [[ $icon != "$pictures"/* ]] || rm -f -- "${icon:?}"
        rm -f -- "${apps:?}/${file:?}" ;;
    *) sed -n '2,5s/^# \?//p' "$0"; exit 1 ;;
esac

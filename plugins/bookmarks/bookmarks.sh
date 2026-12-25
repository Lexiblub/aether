#!/usr/bin/env bash
# The bookmarks of all browsers: name <tab> address. With "often", also the pages you visit often.
often=${1:-}
config="${XDG_CONFIG_HOME:-$HOME/.config}"
shopt -s nullglob

# Chromium and its relatives keep them as JSON
for file in "$config"/{chromium,google-chrome,vivaldi,microsoft-edge,opera,thorium,net.imput.helium,BraveSoftware/Brave-Browser}/{Default,Profile*,.}/Bookmarks; do
    jq -r '.. | objects | select(.type == "url") | [(.name | gsub("[\t\n]"; " ")), .url] | @tsv' "$file" 2>/dev/null
done

# Firefox and its relatives in a database. A browser that is open has it locked: this reads past the lock
command -v sqlite3 >/dev/null || exit 0
for file in "$HOME"/{.mozilla/firefox,.librewolf,.zen,.floorp,.waterfox}/*/places.sqlite "$config"/{mozilla/firefox,librewolf,zen,floorp}/*/places.sqlite; do
    place="file:${file// /%20}?immutable=1"
    sqlite3 -readonly -separator $'\t' "$place" "SELECT replace(b.title, char(9), ' '), p.url FROM moz_bookmarks b JOIN moz_places p ON p.id = b.fk
        WHERE b.type = 1 AND b.title <> '' AND p.url LIKE 'http%'" 2>/dev/null
    [[ $often ]] && sqlite3 -readonly -separator $'\t' "$place" "SELECT replace(replace(title, char(9), ' '), char(10), ' '), url FROM moz_places
        WHERE title <> '' AND url LIKE 'http%' AND visit_count > 3 AND hidden = 0 ORDER BY frecency DESC LIMIT 400" 2>/dev/null
done
true

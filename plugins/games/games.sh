#!/usr/bin/env bash
# The games on this laptop: name <tab> address <tab> picture
data="${XDG_DATA_HOME:-$HOME/.local/share}"
config="${XDG_CONFIG_HOME:-$HOME/.config}"
shopt -s nullglob

# Steam. Its folders can be on several disks
for steam in "$data/Steam" "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam"; do
    [[ -f $steam/steamapps/libraryfolders.vdf ]] || continue
    while IFS= read -r library; do
        for file in "$library"/steamapps/appmanifest_*.acf; do
            id="$(sed -n 's/^\s*"appid"\s*"\([0-9]*\)".*/\1/p' "$file")"
            name="$(sed -n 's/^\s*"name"\s*"\(.*\)".*/\1/p' "$file")"
            [[ $id && ! $name =~ ^(Proton|Steam\ Linux\ Runtime|Steamworks) ]] || continue
            pictures=("$steam/appcache/librarycache/$id"/library_600x900.jpg "$steam/appcache/librarycache/$id"/*/library_600x900.jpg "$steam/appcache/librarycache/${id}_library_600x900.jpg")
            picture=""
            for try in "${pictures[@]}"; do [[ -f $try ]] && picture=$try && break; done
            printf '%s\tsteam://rungameid/%s\t%s\n' "$name" "$id" "$picture"
        done
    done < <(sed -n 's/^\s*"path"\s*"\(.*\)".*/\1/p' "$steam/steamapps/libraryfolders.vdf")
done

if [[ -f $data/lutris/pga.db ]] && command -v sqlite3 >/dev/null; then
    sqlite3 -readonly -separator $'\t' "file:$data/lutris/pga.db?immutable=1" "SELECT replace(name, char(9), ' '), 'lutris:rungame/' || slug, '' FROM games WHERE installed = 1" 2>/dev/null
fi

jq -r 'to_entries[] | [.value.title, "heroic://launch/legendary/" + .key, ""] | @tsv' "$config/heroic/legendaryConfig/legendary/installed.json" 2>/dev/null
true

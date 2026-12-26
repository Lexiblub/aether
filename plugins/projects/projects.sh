#!/usr/bin/env bash
# The projects that editors know, the latest first, then folders with git in the given folders:
#   name of the editor <tab> its command <tab> path or address
config="${XDG_CONFIG_HOME:-$HOME/.config}"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
shopt -s nullglob

if command -v sqlite3 >/dev/null; then
    # VS Code and its relatives
    while IFS='|' read -r folder name command; do
        file="$config/$folder/User/globalStorage/state.vscdb"
        [[ -f $file ]] || continue
        sqlite3 -readonly "$file" "SELECT value FROM ItemTable WHERE key = 'history.recentlyOpenedPathsList'" 2>/dev/null |
            jq -r '.entries[] | .folderUri // .workspace.configPath // empty' 2>/dev/null |
            while read -r address; do
                if [[ $address == file://* ]]; then
                    address=${address#file://}
                    printf -v address '%b' "${address//%/\\x}"
                    [[ -e $address ]] || continue           # gone
                fi
                printf '%s\t%s\t%s\n' "$name" "$command" "$address"
            done
    done <<'END'
Code|VS Code|code
Code - OSS|VS Code|code
Code - Insiders|VS Code Insiders|code-insiders
VSCodium|VSCodium|codium
Cursor|Cursor|cursor
Windsurf|Windsurf|windsurf
END
    # Zed keeps the folders of a window as lines: the first one. Those on other computers have a connection
    for file in "$data"/zed/db/0-{stable,preview}/db.sqlite; do
        command=zed
        command -v zeditor >/dev/null && command=zeditor
        sqlite3 -readonly "$file" "SELECT substr(paths, 1, instr(paths || char(10), char(10)) - 1) FROM workspaces WHERE paths <> '' AND remote_connection_id IS NULL ORDER BY timestamp DESC LIMIT 60" 2>/dev/null |
            while read -r path; do [[ -e $path ]] && printf 'Zed\t%s\t%s\n' "$command" "$path"; done
    done
fi

# JetBrains: <entry key="$USER_HOME$/thing"> … <option name="activationTimestamp" value="…" />
for file in "$config"/JetBrains/*/options/recentProjects.xml "$config"/Google/AndroidStudio*/options/recentProjects.xml; do
    name=${file%/options/*}
    name=${name##*/}
    name=${name%%[0-9]*}
    case $name in
        IntelliJIdea | IdeaIC) name="IntelliJ IDEA" command=idea ;;
        PyCharm | PyCharmCE) name=PyCharm command=pycharm ;;
        AndroidStudio) name="Android Studio" command=android-studio ;;
        *) command=${name,,} ;;
    esac
    awk -v home="$HOME" '
        match($0, /<entry key="[^"]+"/) { path = substr($0, RSTART + 12, RLENGTH - 13); at[path] = 0 }
        /"activationTimestamp"/ && match($0, /value="[0-9]+"/) { at[path] = substr($0, RSTART + 7, RLENGTH - 8) }
        END { for (p in at) { q = p; sub(/^\$USER_HOME\$/, home, q); gsub(/&amp;/, "\\&", q); print at[p] "\t" q } }' "$file" |
        sort -rn | cut -f 2 | while read -r path; do [[ -d $path ]] && printf '%s\t%s\t%s\n' "$name" "$command" "$path"; done
done | awk -F'\t' '!seen[$1 $3]++'

# Those with git in them, the last used first
folders=()
for folder in "$@"; do [[ -d ${folder/#\~/$HOME} ]] && folders+=("${folder/#\~/$HOME}"); done
((${#folders[@]})) || exit 0
timeout 10 find -L "${folders[@]}" -maxdepth 4 \( -name node_modules -o -name .cache -o -name target \) -prune -o -name .git -printf '%T@\t%h\n' -prune 2>/dev/null |
    sort -rn | cut -f 2 | head -n 400 | while read -r path; do printf '\t\t%s\n' "$path"; done
true

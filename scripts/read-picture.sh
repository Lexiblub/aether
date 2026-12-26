#!/usr/bin/env bash
# What stands on a picture: read-picture.sh text|code <file> [languages, such as eng+deu]
kind=$1 file=$2 languages=${3:-}
case $kind in
    text)
        command -v tesseract >/dev/null || { notify-send -a Aether "Reading text needs a program" "Install tesseract and tesseract-data-eng (or your language)"; exit 1; }
        # Without a choice: every language that is installed, up to four
        [[ $languages ]] || languages=$(tesseract --list-langs 2>/dev/null | tail -n +2 | grep -vE '^(osd|equ)$' | head -4 | paste -sd+)
        # As a page, as one block, and as one line: the first that finds something
        for layout in 3 6 7; do
            text=$(tesseract "$file" - -l "${languages:-eng}" --psm "$layout" 2>/dev/null | sed 's/[[:space:]]*$//' | cat -s)
            [[ $text =~ [[:alnum:]] ]] && { printf '%s' "$text"; break; }
        done ;;
    code)
        command -v zbarimg >/dev/null || { notify-send -a Aether "Scanning codes needs a program" "Install zbar"; exit 1; }
        zbarimg --quiet --raw "$file" 2>/dev/null ;;
esac
rm -f -- "$file"

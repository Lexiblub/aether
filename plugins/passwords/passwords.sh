#!/usr/bin/env bash
# Reads passwords from 'pass' and from Bitwarden through 'rbw'. Both ask for the main password
# in a window of their own. A password is never part of a command line and never shown.
#   passwords.sh list                              store <tab> name <tab> user
#   passwords.sh copy|type <store> <name> <user> [user|code]
set -euo pipefail
folder="${PASSWORD_STORE_DIR:-$HOME/.password-store}"
tell() { notify-send --app-name=Passwords --icon=dialog-password --hint=boolean:transient:true -- "$@"; }

if [[ $1 == list ]]; then
    if command -v pass >/dev/null && [[ -d $folder ]]; then
        find -L "$folder" -name '*.gpg' -printf 'pass\t%P\t\n' | sed 's/\.gpg\t$/\t/' | sort
    fi
    if command -v rbw >/dev/null && rbw config show >/dev/null 2>&1; then
        rbw ls --fields name,user | sed 's/^/rbw\t/'
    fi
    exit
fi

how=$1 store=$2 name=$3 user=$4 what=${5:-password}
secret=""
case "$store $what" in
    "pass password") secret="$(pass show -- "$name" | head -n 1)" ;;
    "pass user") secret="$(pass show -- "$name" | sed -n 's/^\(login\|user\|username\|email\): *//Ip' | head -n 1)"
        [[ $secret ]] || secret="${name##*/}" ;;
    "pass code") secret="$(pass otp -- "$name")" ;;
    "rbw password") secret="$(rbw get -- "$name" ${user:+"$user"})" ;;
    "rbw user") secret="$user" ;;
    "rbw code") secret="$(rbw code -- "$name" ${user:+"$user"})" ;;
esac || true
[[ $secret ]] || { tell "Could not get it" "$name"; exit 1; }

if [[ $how == type ]]; then
    printf '%s' "$secret" | wtype -
    exit
fi
# Marked as a secret, so no clipboard history keeps it. After 45 seconds it is gone.
if [[ $what != user ]] && ! wl-copy --help 2>&1 | grep -q -- --sensitive; then
    tell "Not copied" "wl-clipboard is too old to keep a password out of the clipboard history. Update it, or let it be typed."
    exit 1
fi
if [[ $what == user ]]; then
    printf '%s' "$secret" | wl-copy
    exit
fi
printf '%s' "$secret" | wl-copy --sensitive
tell "Copied for 45 seconds" "${name##*/}"
sleep 45
[[ "$(wl-paste -n 2>/dev/null)" != "$secret" ]] || wl-copy --clear

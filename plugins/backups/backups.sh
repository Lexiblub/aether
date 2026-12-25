#!/usr/bin/env bash
# Keeps copies of your files with restic: encrypted, and only what has changed since the last time.
#   backups.sh now <place> <tidy yes|no> <folder>...   prints what restic says, one JSON object a line
#   backups.sh open <place> <folder>                   shows all copies as folders, until it is stopped
#   backups.sh list <place>                            the copies as JSON
# <place> is a folder, for example on a USB disk, or whatever restic knows: sftp:me@server:/copies,
# rest:https://…, s3:…, rclone:… The password is in the keyring under the name "backups".
# Exit codes: 20 = the disk is not there, 21 = no password yet, 127 = no restic, others as restic has them
# (3 = some files could not be read, 11 = busy, 12 = another password)
set -uo pipefail
here="$(dirname "$(readlink -f "$0")")"
secret="$here/../../scripts/secret.sh"
do=$1 place=${2/#\~/$HOME}
shift 2

command -v restic >/dev/null || exit 127
# A disk that is not plugged in must not become a folder on this one
if [[ $place == /* && ! -d $(dirname "$place") ]]; then exit 20; fi
"$secret" has backups || exit 21
export RESTIC_REPOSITORY=$place RESTIC_PROGRESS_FPS=1 GOMAXPROCS=2
export RESTIC_PASSWORD_COMMAND="\"$secret\" get backups"
quietly=(nice -n 19)
command -v ionice >/dev/null && quietly+=(ionice -c 3)

# Whoever stops this script also stops restic, and lets it leave the place tidy
child=""
trap 'kill $child 2>/dev/null; wait; exit 143' TERM INT
run() {
    "${quietly[@]}" restic "$@" &
    child=$!
    wait "$child"
    local code=$?
    child=""
    return "$code"
}

case "$do" in
    now)
        tidy=$1
        shift
        restic cat config >/dev/null 2>&1
        code=$?
        if [[ $code == 10 ]]; then restic init >/dev/null || exit; elif [[ $code != 0 ]]; then exit "$code"; fi
        folders=()
        for folder in "$@"; do folders+=("${folder/#\~/$HOME}"); done
        # Files that somebody else may not read are no reason to stop (3)
        run backup --json --tag aether --exclude-caches --one-file-system --exclude-file "$here/leave-out" \
            --exclude "$place" -- "${folders[@]}"
        code=$?
        [[ $code == 0 || $code == 3 ]] || exit "$code"
        if [[ $tidy == yes ]]; then
            run forget --quiet --tag aether --group-by host --keep-last 3 --keep-daily 14 --keep-weekly 8 --keep-monthly 24 --keep-yearly 10 --prune >/dev/null
        fi
        exit "$code"
        ;;
    open)
        if ! command -v fusermount >/dev/null; then
            # restic knows this program only by its older name
            command -v fusermount3 >/dev/null || exit 22
            tools="${XDG_RUNTIME_DIR:?}/aether-tools"
            mkdir -p "$tools"
            ln -sf "$(command -v fusermount3)" "$tools/fusermount"
            PATH="$tools:$PATH"
        fi
        if mountpoint -q "$1"; then fusermount -u -z "$1"; fi      # left over
        mkdir -p "$1"
        exec restic mount --no-lock --tag aether --path-template "days/%T" --time-template "2006-01-02 15.04" "$1"
        ;;
    list) exec restic snapshots --json --no-lock --tag aether ;;
esac

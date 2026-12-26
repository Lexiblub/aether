#!/usr/bin/env bash
# Aether clipboard watcher with sensitive-data filtering.
# Stores history via cliphist, but NEVER stores entries that password managers
# mark with x-kde-passwordManagerHint (KeePassXC, Bitwarden, ...).
set -euo pipefail
umask 077   # the history is for your eyes only

FILTER="$(dirname -- "$(readlink -f -- "$0")")/clipboard-store-filtered.sh"

# Two watchers: text and images. Each invokes the filter with the clipboard
# content on stdin; the filter inspects offered MIME types before storing.
wl-paste --type text  --watch "$FILTER" &
wl-paste --type image --watch "$FILTER" &
wait

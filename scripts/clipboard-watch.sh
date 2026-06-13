#!/usr/bin/env bash
# Aether clipboard watcher with sensitive-data filtering.
# Stores history via cliphist, but NEVER stores entries that password managers
# mark with x-kde-passwordManagerHint (KeePassXC, Bitwarden, ...).
set -euo pipefail

FILTER="${XDG_DATA_HOME:-$HOME/.local/share}/aether/scripts/clipboard-store-filtered.sh"

# Two watchers: text and images. Each invokes the filter with the clipboard
# content on stdin; the filter inspects offered MIME types before storing.
wl-paste --type text  --watch "$FILTER" &
wl-paste --type image --watch "$FILTER" &
wait

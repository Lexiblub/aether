#!/usr/bin/env bash
# Invoked by wl-paste --watch with clipboard content on stdin.
# Drops anything a password manager flagged as sensitive.
set -euo pipefail

# Newer versions of wl-paste say so themselves. If the entry is gone already, there is
# no way to tell any more, so it counts as a secret.
types="$(wl-paste --list-types 2>/dev/null)" || types=x-kde-passwordManagerHint
if [[ "${CLIPBOARD_STATE:-}" == sensitive ]] || grep -qi 'x-kde-passwordManagerHint' <<<"$types"; then
    cat > /dev/null   # consume and discard — never store secrets
    exit 0
fi
exec cliphist store

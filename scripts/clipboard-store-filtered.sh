#!/usr/bin/env bash
# Invoked by wl-paste --watch with clipboard content on stdin.
# Drops anything a password manager flagged as sensitive.
set -euo pipefail

if wl-paste --list-types 2>/dev/null | grep -qi 'x-kde-passwordManagerHint'; then
    cat > /dev/null   # consume and discard — never store secrets
    exit 0
fi
exec cliphist store

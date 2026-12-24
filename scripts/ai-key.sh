#!/usr/bin/env bash
# Aether keyring helper. API keys live ONLY in the system keyring (libsecret).
#   ai-key.sh set <provider>     reads the key from stdin (never argv — argv leaks via ps)
#   ai-key.sh get <provider>     prints the key to stdout
#   ai-key.sh del <provider>
#   ai-key.sh has <provider>     exit 0 if a key exists
set -euo pipefail

PROVIDER="${2:?usage: ai-key.sh set|get|del|has <provider>}"
case "${1:?}" in
    set) secret-tool store --label="Aether AI key ($PROVIDER)" service aether provider "$PROVIDER" ;;
    get) secret-tool lookup service aether provider "$PROVIDER" ;;
    del) secret-tool clear service aether provider "$PROVIDER" ;;
    has) secret-tool lookup service aether provider "$PROVIDER" >/dev/null 2>&1 ;;
    *)   echo "usage: ai-key.sh set|get|del|has <provider>" >&2; exit 1 ;;
esac

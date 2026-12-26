#!/usr/bin/env bash
# Passwords and keys. They live ONLY in the keyring of the system (libsecret).
#   secret.sh set <name>     reads it from stdin (never as an argument, others see those in ps)
#   secret.sh get <name>     prints it
#   secret.sh del <name>
#   secret.sh has <name>     exit 0 if there is one
# Names are "anthropic" and "openai" for the assistant, and those that extensions use.
set -euo pipefail

name="${2:?usage: secret.sh set|get|del|has <name>}"
case "${1:?}" in
    set) secret-tool store --label="Aether ($name)" service aether provider "$name" ;;
    get) secret-tool lookup service aether provider "$name" ;;
    del) secret-tool clear service aether provider "$name" ;;
    has) secret-tool lookup service aether provider "$name" >/dev/null 2>&1 ;;
    *)   echo "usage: secret.sh set|get|del|has <name>" >&2; exit 1 ;;
esac

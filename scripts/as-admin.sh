#!/bin/sh
# as-admin.sh <polkit action> <command...>
# For commands that let systemd ask for your password. It gives up after 25 seconds, even while
# you type. pkexec waits. If you may do this without a password, nobody asks.
action="$1"
shift
pkcheck --action-id "$action" --process $$ >/dev/null 2>&1 && exec "$@"
exec pkexec "$@"

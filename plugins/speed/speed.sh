#!/usr/bin/env bash
# How fast the internet is, with the servers of Cloudflare. Prints one line for each part:
#   delay <milliseconds>, down <bits per second>, up <bits per second>
# Each part takes at most 7 seconds. Four transfers at the same time, because one alone
# does not fill a fast line.
set -uo pipefail
site=https://speed.cloudflare.com
ask() { curl -sS --fail --max-time "$1" --user-agent "Aether desktop shell" "${@:2}"; }
sum() { awk '{ bytes += $1; if ($2 > time) time = $2 } END { printf "%.0f", time ? bytes * 8 / time : 0 }'; }

# Five times through the same connection. The fastest one counts
delay="$(ask 6 -o /dev/null -o /dev/null -o /dev/null -o /dev/null -o /dev/null -w '%{time_pretransfer} %{time_starttransfer}\n' \
    "$site/__down?bytes=0"{,,,,} | awk 'NR > 1 { ms = ($2 - $1) * 1000; if (!least || ms < least) least = ms } END { if (least) printf "%.0f", least }')"
[[ $delay ]] || exit 1
echo "delay $delay"

for _ in 1 2 3 4; do ask 7 -o /dev/null -w '%{size_download} %{time_total}\n' "$site/__down?bytes=100000000" 2>/dev/null & done | sum | sed 's/^/down /; s/$/\n/'

# Zeros are enough: nobody presses them together on the way
for _ in 1 2 3 4; do
    head -c 40000000 /dev/zero | ask 7 -o /dev/null -w '%{size_upload} %{time_total}\n' -H 'Content-Type: application/octet-stream' -T - -X POST "$site/__up" 2>/dev/null &
done | sum | sed 's/^/up /; s/$/\n/'

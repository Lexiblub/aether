#!/usr/bin/env bash
# Notifications of GitHub, or of a server with Forgejo or Gitea.
#   github.sh look <server> <when it changed last, as the server wrote it>
#       prints "changed <tab> when", "wait <tab> seconds", and one line of JSON with what is unread
#   github.sh read <server> <id>|all
# Exit codes: 10 = nothing new, 21 = no key, 22 = the key is refused, 6 and 7 = no answer
set -uo pipefail
here=$(dirname "$(readlink -f "$0")")
what=$1 server=${2:-github.com}

key=$("$here/../../scripts/secret.sh" get "github:$server" 2>/dev/null)
[[ $key || $server != github.com ]] || key=$(gh auth token 2>/dev/null)
[[ $key ]] || exit 21
if [[ $server == github.com ]]; then
    api=https://api.github.com say="Authorization: Bearer $key"
else
    api=https://$server/api/v1 say="Authorization: token $key"
fi

# The key goes through a pipe, others could read it in the list of processes
ask() { printf 'header = "%s"\n' "$say" | curl -sS --max-time 20 --config - -H "Accept: application/json" "$@"; }

if [[ $what == read ]]; then
    if [[ $3 == all ]]; then set -- -X PUT "$api/notifications"; else set -- -X PATCH "$api/notifications/threads/$3"; fi
    code=$(ask -o /dev/null -w '%{http_code}' "$@") || exit $?
    [[ $code == 2* ]]
    exit
fi

heads=$(mktemp) body=$(mktemp)
trap 'rm -f -- "$heads" "$body"' EXIT
code=$(ask -D "$heads" -o "$body" -w '%{http_code}' ${3:+-H "If-Modified-Since: $3"} "$api/notifications?per_page=50&limit=50") || exit $?
head_of() { sed -n "s/^$1: *//Ip" "$heads" | tr -d '\r' | tail -n 1; }
printf 'changed\t%s\nwait\t%s\n' "$(head_of last-modified)" "$(head_of x-poll-interval)"
case $code in
    200) jq -c '[.[] | select(.unread) | {id: (.id | tostring), title: .subject.title, kind: .subject.type, repo: .repository.full_name, why: .reason, at: .updated_at, api: .subject.url, page: (.subject.latest_comment_html_url // .subject.html_url), home: .repository.html_url}]' "$body" ;;
    304) exit 10 ;;
    401 | 403) exit 22 ;;
    *) exit 1 ;;
esac

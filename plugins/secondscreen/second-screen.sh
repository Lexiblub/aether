#!/usr/bin/env bash
# Another device as a screen, over the network, with VNC. Runs until it is stopped.
#   second-screen.sh extend <width>x<height> <scale> <auto-right|auto-left|auto-up|auto-down> <look|touch>
#   second-screen.sh show <screen> <look|touch>        what one of the screens of this laptop shows
# Prints "ready <address> <port> <password>" when the other device may connect.
# Exit codes: 127 = no wayvnc, 30 = no network, 31 = Hyprland made no new screen
set -uo pipefail
command -v wayvnc >/dev/null || exit 127
umask 077
keys="${XDG_STATE_HOME:-$HOME/.local/state}/aether/second-screen"
run="${XDG_RUNTIME_DIR:?}/aether-second-screen"
mkdir -p "$keys" "$run"
name=AETHER

address=$(ip -4 route get 1.1.1.1 2>/dev/null | sed -n 's/.* src \([0-9.]*\).*/\1/p')
# Without the internet, for example if this laptop is the hotspot
[[ $address ]] || address=$(ip -4 -o addr show scope global up 2>/dev/null | grep -Ev ' (docker|br-|virbr|veth|podman)' | sed -n 's/.* inet \([0-9.]*\).*/\1/p' | head -n 1)
[[ $address ]] || exit 30
# The firewall lets these in, see scripts/firewall.sh
for port in $(seq 47119 -1 47110); do [[ $(ss -Htln "sport = :$port" 2>/dev/null) ]] || break; done

server=""
end() {
    [[ $server ]] && kill "$server" 2>/dev/null
    [[ ${made:-} ]] && hyprctl output remove "$name" >/dev/null
    rm -f "$run/config"
}
trap end EXIT
trap 'exit 143' TERM INT HUP

if [[ $1 == extend ]]; then
    size=$2 scale=$3 side=$4 how=$5
    hyprctl output remove "$name" >/dev/null 2>&1        # left over
    hyprctl output create headless "$name" >/dev/null
    made=yes
    hyprctl eval "hl.monitor({ output = \"$name\", mode = \"$size@60\", position = \"$side\", scale = $scale, disabled = false, mirror = \"\" })" >/dev/null
    there=""
    for _ in $(seq 30); do
        if hyprctl monitors -j | grep -q "\"name\": \"$name\""; then there=yes; break; fi
        sleep 0.1
    done
    [[ $there ]] || exit 31
    screen=$name
else
    screen=$2 how=$3
fi

# For apps that can encrypt. The others only send the password in a scrambled form, so it is a new one each time
if [[ ! -s $keys/cert.pem ]] && command -v openssl >/dev/null; then
    openssl req -x509 -newkey rsa:2048 -nodes -keyout "$keys/key.pem" -out "$keys/cert.pem" -days 3650 -subj /CN=Aether 2>/dev/null
fi
if [[ ! -s $keys/rsa.pem ]] && command -v ssh-keygen >/dev/null; then ssh-keygen -q -m pem -t rsa -N "" -f "$keys/rsa.pem"; fi
password=$(tr -dc 'abcdefghjkmnpqrstuvwxyz23456789' </dev/urandom | head -c 8)
{
    printf '%s\n' enable_auth=true username=aether "password=$password" allow_broken_crypto=true relax_encryption=true
    [[ -s $keys/cert.pem ]] && printf '%s\n' "private_key_file=$keys/key.pem" "certificate_file=$keys/cert.pem"
    [[ -s $keys/rsa.pem ]] && printf '%s\n' "rsa_private_key_file=$keys/rsa.pem"
} >"$run/config"

more=(--render-cursor)
[[ $how == look ]] && more+=(--disable-input)
[[ $1 == show ]] && more+=(--disable-resizing)
wayvnc --config="$run/config" --socket="$run/socket" --output="$screen" --name="$HOSTNAME" "${more[@]}" "$address:$port" >"$run/log" 2>&1 &
server=$!
for _ in $(seq 40); do
    kill -0 "$server" 2>/dev/null || break
    [[ $(ss -Htln "sport = :$port") ]] && { echo "ready $address $port $password"; break; }
    sleep 0.1
done
wait "$server"

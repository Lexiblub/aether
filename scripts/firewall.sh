#!/usr/bin/env bash
# The firewall, if there is one: ufw or firewalld.
#   firewall.sh status      "ufw on open", "ufw on closed", "firewalld off"... or nothing. "open": what
#                           Aether does with others in the network gets through, see let_in below
#   firewall.sh on|off      from now on, also after a restart. "on" lets those in, too
#   firewall.sh let-in      only that, for a firewall that is on already
# All but the first ask for the password.
export SYSTEMD_BUS_TIMEOUT=180      # time enough to type a password
set -euo pipefail

# Only what you start yourself listens there: KDE Connect for the phone (1714 to 1764), files that
# you share with a QR code (47110 to 47119, see plugins/share), SSH if it runs, and the hotspot, whose
# guests need an address, names and a way out. NetworkManager gives them addresses that start with 10.42
# shellcheck disable=SC2016     # the shell of root fills these in
let_in_ufw='
    ufw allow 1714:1764/tcp comment "Phone (KDE Connect)"
    ufw allow 1714:1764/udp comment "Phone (KDE Connect)"
    ufw allow 47110:47119/tcp comment "Files that Aether shares"
    if systemctl --quiet is-active sshd.service; then
        for port in $(sshd -T 2>/dev/null | sed -n "s/^port //Ip"); do ufw allow "$port/tcp" comment "Log in from elsewhere (SSH)"; done
    fi
    ufw route allow from 10.42.0.0/16 comment "Hotspot"
    for card in /sys/class/net/*/wireless; do
        [ -d "$card" ] || continue
        card="${card%/wireless}"
        ufw allow in on "${card##*/}" to any port 67 proto udp comment "Hotspot"
        ufw allow in on "${card##*/}" from 10.42.0.0/16 to any port 53 comment "Hotspot"
    done'
# It knows the hotspot already, and lets in SSH at port 22
# shellcheck disable=SC2016
let_in_firewalld='
    if systemctl --quiet is-active sshd.service; then
        for port in $(sshd -T 2>/dev/null | sed -n "s/^port //Ip"); do firewall-cmd --permanent --add-port="$port/tcp"; done
    fi
    firewall-cmd --permanent --add-port=1714-1764/tcp --add-port=1714-1764/udp --add-port=47110-47119/tcp
    firewall-cmd --reload'

# Only root can read the rules, so remember what was done
done_file="${XDG_STATE_HOME:-$HOME/.local/state}/aether/firewall"
version=1
is_open() { if [[ "$(cat "$done_file" 2>/dev/null)" == "$1 $version" ]]; then echo open; else echo closed; fi; }
remember() { mkdir -p "$(dirname "$done_file")" && echo "$1 $version" >"$done_file"; }

if command -v ufw >/dev/null; then
    case "${1:-}" in
        status) if grep -qs '^ENABLED=yes' /etc/ufw/ufw.conf && systemctl --quiet is-active ufw.service; then echo "ufw on $(is_open ufw)"; else echo "ufw off"; fi ;;
        on) pkexec sh -ec "$let_in_ufw"'; ufw --force enable; systemctl enable --now ufw.service' && remember ufw ;;
        off) pkexec sh -c 'ufw disable && systemctl disable --now ufw.service' ;;
        let-in) pkexec sh -ec "$let_in_ufw" && remember ufw ;;
    esac
elif command -v firewall-cmd >/dev/null; then
    case "${1:-}" in
        status) if systemctl --quiet is-active firewalld.service; then echo "firewalld on $(is_open firewalld)"; else echo "firewalld off"; fi ;;
        on) pkexec sh -ec "systemctl enable --now firewalld.service; $let_in_firewalld" && remember firewalld ;;
        off) systemctl disable --now firewalld.service ;;
        let-in) pkexec sh -ec "$let_in_firewalld" && remember firewalld ;;
    esac
elif [[ ${1:-} == status ]] && systemctl --quiet is-active nftables.service iptables.service; then
    echo "rules on"
fi

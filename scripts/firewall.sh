#!/usr/bin/env bash
# The firewall, if there is one: ufw or firewalld.
#   firewall.sh status      "ufw on", "firewalld off"... or nothing
#   firewall.sh on|off      from now on, also after a restart. Asks for the password
export SYSTEMD_BUS_TIMEOUT=180      # time enough to type a password
set -euo pipefail

if command -v ufw >/dev/null; then
    case "${1:-}" in
        status) if grep -qs '^ENABLED=yes' /etc/ufw/ufw.conf && systemctl --quiet is-active ufw.service; then echo "ufw on"; else echo "ufw off"; fi ;;
        on) pkexec sh -c 'ufw --force enable && systemctl enable --now ufw.service' ;;
        off) pkexec sh -c 'ufw disable && systemctl disable --now ufw.service' ;;
    esac
elif command -v firewall-cmd >/dev/null; then
    case "${1:-}" in
        status) if systemctl --quiet is-active firewalld.service; then echo "firewalld on"; else echo "firewalld off"; fi ;;
        on) systemctl enable --now firewalld.service ;;
        off) systemctl disable --now firewalld.service ;;
    esac
elif [[ ${1:-} == status ]] && systemctl --quiet is-active nftables.service iptables.service; then
    echo "rules on"
fi

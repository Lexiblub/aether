#!/usr/bin/env bash
# Logging in to this laptop from other computers, with SSH.
#   ssh-login.sh status          "missing", or "on|off <port> <password|key> <how many keys may log in>"
#   ssh-login.sh on|off          from now on, also after a restart. A firewall that is on lets it in
#   ssh-login.sh key|password    only with a key, or also with the password of the account
# All but the first ask for the password.
export SYSTEMD_BUS_TIMEOUT=180      # time enough to type a password
set -euo pipefail

rule=/etc/ssh/sshd_config.d/10-aether.conf

# shellcheck disable=SC2016     # the shell of root fills these in
door='
    port=$(sshd -T 2>/dev/null | sed -n "s/^port //Ip" | head -n 1)
    port="${port:-22}/tcp"
    ufw=$(grep -qs "^ENABLED=yes" /etc/ufw/ufw.conf && command -v ufw || true)
    firewalld=$(systemctl --quiet is-active firewalld.service && command -v firewall-cmd || true)'

# shellcheck disable=SC2016
case "${1:-}" in
    status)
        command -v sshd >/dev/null || { echo missing; exit; }
        said() { grep -hisE "^$1[[:space:]]" /etc/ssh/sshd_config.d/*.conf /etc/ssh/sshd_config | head -n 1 | tr -s '[:space:]' ' ' | cut -d ' ' -f 2 || true; }
        port=$(said Port) password=$(said PasswordAuthentication)
        systemctl --quiet is-active sshd.service && on=on || on=off
        [[ ${password,,} == no ]] && with=key || with=password
        keys=$(grep -cs '^[^#]' "$HOME/.ssh/authorized_keys" || true)
        echo "$on ${port:-22} $with ${keys:-0}"
        ;;
    on)
        pkexec sh -ec "systemctl enable --now sshd.service; $door"'
            if [ "$ufw" ]; then ufw allow "$port" comment "Log in from elsewhere (SSH)"; fi
            if [ "$firewalld" ]; then firewall-cmd --permanent --add-port="$port"; firewall-cmd --reload; fi'
        ;;
    off)
        pkexec sh -ec "systemctl disable --now sshd.service; $door"'
            if [ "$ufw" ]; then ufw delete allow "$port"; fi
            if [ "$firewalld" ]; then firewall-cmd --permanent --remove-port="$port"; firewall-cmd --reload; fi'
        ;;
    key)
        # Nobody shall be locked out: this needs a key that may log in, and it counts only if SSH agrees
        grep -qs '^[^#]' "$HOME/.ssh/authorized_keys"
        pkexec sh -ec '
            printf "%s\n" "# Written by Aether, Settings, Security" "PasswordAuthentication no" "KbdInteractiveAuthentication no" >"$1"
            if ! sshd -T | grep -qi "^passwordauthentication no"; then rm -f -- "$1"; exit 1; fi
            systemctl try-reload-or-restart sshd.service' sh "$rule"
        ;;
    password) pkexec sh -ec 'rm -f -- "$1"; systemctl try-reload-or-restart sshd.service' sh "$rule" ;;
esac

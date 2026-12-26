#!/usr/bin/env bash
#
# Try Aether in a virtual laptop with Arch Linux and Hyprland, in a window of its own.
# Nothing on your computer changes.
#
#   bash try-in-vm.sh             open it (the first time, this builds it)
#   bash try-in-vm.sh --fresh     build it again, with the Aether that is in this folder now
#   bash try-in-vm.sh --no-gl     open it without graphics acceleration, if the window stays black
#   bash try-in-vm.sh --remove    delete it
#
# It needs QEMU (sudo pacman -S qemu-desktop) and about 5 GB of space. Everything
# it makes is in ~/.local/share/aether-vm.
#
set -euo pipefail

IMAGE=https://geo.mirror.pkgbuild.com/images/latest/Arch-Linux-x86_64-cloudimg.qcow2
DIR="${XDG_DATA_HOME:-$HOME/.local/share}/aether-vm"
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

info() { echo ":: $*"; }
die()  { echo "EE $*" >&2; exit 1; }

GL=1 FRESH=0 REMOVE=0
for arg in "$@"; do
    case "$arg" in
        --fresh)  FRESH=1 ;;
        --no-gl)  GL=0 ;;
        --remove) REMOVE=1 ;;
        *)        sed -n '3,/^set /{/^#/s/^# \{0,1\}//p}' "${BASH_SOURCE[0]}"; exit 1 ;;
    esac
done

mkdir -p "$DIR/seed"
cd "$DIR"
exec 9>lock     # held until the window closes
flock -n 9 || die "Your virtual laptop is still open. Shut it down first."
if [[ $REMOVE -eq 1 ]]; then rm -rf "$DIR"; info "Removed $DIR"; exit; fi

command -v qemu-system-x86_64 >/dev/null || die "QEMU is missing. Install it with: sudo pacman -S qemu-desktop"
[[ -w /dev/kvm ]] || die "There is no /dev/kvm. Turn on virtualization (Intel VT-x or AMD SVM) in your computer's BIOS."
[[ -f "$HERE/install.sh" ]] || die "This needs the rest of Aether next to it: git clone https://github.com/Lexiblub/aether"

# Start over if you ask for it, or if the last time did not get to the end
if [[ $FRESH -eq 1 ]] || ! grep -qs "Your virtual laptop is ready" build.log; then
    rm -f disk.qcow2 build.log
    find . -maxdepth 1 -name arch.qcow2 -mtime +30 -delete
fi

# ------------------------------------------------------------- Arch's image --
if [[ ! -f arch.qcow2 ]]; then
    info "Downloading the official Arch Linux image (about 550 MB)..."
    curl -fL --progress-bar -C - -o arch.part "$IMAGE"
    sum="$(curl -fsSL "$IMAGE.SHA256" | awk '{ print $1; exit }')"
    if ! sha256sum --check --status <<<"$sum  arch.part"; then
        rm -f arch.part
        die "The download is damaged. Please run this again."
    fi
    mv arch.part arch.qcow2
fi

# ------------------------------------------- what the first start does in it --
serial=null
if [[ ! -f disk.qcow2 ]]; then
    serial=file:build.log
    tar -C "$HERE" --exclude=.git -czf seed/aether.tgz .
    printf 'instance-id: aether\nlocal-hostname: aether\n' > seed/meta-data

    # It gets your keyboard and your time zone
    setting() { hyprctl getoption "input:$1" 2>/dev/null | sed -n 's/^str: \([a-z,][a-z0-9_,-]*\)$/\1/p' || true; }
    layout="$(setting kb_layout)"
    [[ -n "$layout" ]] || layout="$(localectl status 2>/dev/null | sed -n 's/^ *X11 Layout: \([a-z,]*\)$/\1/p' || true)"
    zone="$(timedatectl show -p Timezone --value 2>/dev/null || true)"
    printf '%s\n' "layout=${layout:-us}" "variant=$(setting kb_variant)" "zone=${zone:-UTC}" > seed/settings

    cat > seed/user-data <<'EOF'
Content-Type: multipart/mixed; boundary="aether"
MIME-Version: 1.0

--aether
Content-Type: text/cloud-config

#cloud-config
bootcmd:
# The clock comes from your computer, so don't wait for a time server
- systemctl disable --now systemd-time-wait-sync.service
- systemctl mask --runtime getty@tty1.service
- |
  printf '\033c:: Building your virtual laptop. This takes a few minutes, then Aether appears.\n\n' > /dev/tty1

--aether
Content-Type: text/x-shellscript

#!/usr/bin/env bash
exec > >(tee /dev/ttyS0 >/dev/tty1) 2>&1    # ttyS0 is build.log on your computer
trap 'printf "\nEE That failed. Close this window and open it again: then it starts over.\n"' ERR
set -eE

useradd -m -G wheel,video,input aether
echo aether:aether | chpasswd
echo 'aether ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/aether

pacman -Syu --noconfirm --needed hyprland foot firefox
mount -o ro /dev/disk/by-label/cidata /mnt
. /mnt/settings
timedatectl set-timezone "$zone"
localectl set-x11-keymap "$layout" "" "$variant"
install -d -o aether -g aether /home/aether/aether
runuser -l aether -c 'tar -xzf - -C aether' < /mnt/aether.tgz
umount /mnt
runuser -l aether -c 'bash aether/install.sh --yes'

# A wallpaper, for colors to match
runuser -l aether -c 'mkdir -p Pictures/Wallpapers && rsvg-convert -w 2560 -o Pictures/Wallpapers/hills.png' <<'X'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1600 1000">
<linearGradient id="s" x2="0" y2="1"><stop stop-color="#1d1a38"/><stop offset=".4" stop-color="#4b3270"/><stop offset=".6" stop-color="#b75f82"/><stop offset=".72" stop-color="#e8927c"/></linearGradient>
<path fill="url(#s)" d="M0 0h1600v1000H0z"/><circle cx="1025" cy="625" r="88" fill="#fff0d6"/>
<path fill="#96557f" d="M0 666c180-40 330 80 500 60s250-40 420-12 260-70 420-66 180 40 260 20v332H0Z"/>
<path fill="#673e6e" d="M0 740c160-40 300 60 480 90s300-70 480-60 280-90 440-70 140 30 200 20v280H0Z"/>
<path fill="#432c56" d="M0 806c180-60 330 40 520 20s300 30 500 60 300-90 580-60v174H0Z"/>
<path fill="#231c3c" d="M0 896c200-30 330-20 500 30s420-40 580 0 340-30 520-40v114H0Z"/></svg>
X

# A battery, so that it is a laptop
echo test_power > /etc/modules-load.d/battery.conf
echo 'options test_power ac_online=off usb_online=off battery_status=discharging battery_capacity=64 battery_current=-18' \
    > /etc/modprobe.d/battery.conf
systemctl mask suspend.target       # the virtual screen would stay black after that

# Without Hyprland's news in front of it
echo 'hl.config({ ecosystem = { no_update_news = true } })' >> /home/aether/.config/hypr/hyprland.lua

# From now on: NetworkManager, and straight into Hyprland
systemctl disable systemd-networkd.service systemd-networkd.socket
systemctl enable NetworkManager.service
touch /etc/cloud/cloud-init.disabled
mkdir -p /etc/systemd/system/getty@tty1.service.d
cat > /etc/systemd/system/getty@tty1.service.d/autologin.conf <<'X'
[Service]
ExecStart=
ExecStart=-/usr/bin/agetty --autologin aether --noclear %I $TERM
X
cat >> /home/aether/.bash_profile <<'X'
PATH="$HOME/.local/bin:$PATH"
if [[ "$(tty)" == /dev/tty1 ]]; then
    if [[ ! -e ~/.local/state/aether/wallpaper ]]; then     # the first time
        (export WAYLAND_DISPLAY=wayland-1
        until aether ipc ping ping; do sleep 1; done; aether scheme dynamic; aether wallpaper -r) &>/dev/null &
    fi
    exec start-hyprland
fi
X
sync
printf '\n:: Your virtual laptop is ready. It restarts now.\n'
sleep 3
systemctl reboot
--aether--
EOF
    qemu-img create -q -f qcow2 -b arch.qcow2 -F qcow2 disk.new 20G
    mv disk.new disk.qcow2
    info "The first start builds the laptop. The window shows how far it is."
fi

# ------------------------------------------------------------------ open it --
screen=(-device virtio-vga-gl -display "gtk,gl=on,grab-on-hover=on")
[[ $GL -eq 1 ]] || screen=(-device virtio-vga -display "gtk,grab-on-hover=on")
sound=none
if systemctl --user --quiet is-active pipewire.service 2>/dev/null; then sound=pipewire; fi

info "While the pointer is over the virtual laptop, all keys go there. If not, move it a little."
info "Over the menu above it, or outside the window, the keys are yours."
info "The password is: aether. Shut it down from Aether's power menu."
[[ $GL -eq 0 ]] || info "If the window stays black, close it and run: bash try-in-vm.sh --no-gl"
exec qemu-system-x86_64 -name Aether -machine q35,accel=kvm -cpu host -smp 4 -m 4G \
    -drive file=disk.qcow2,if=none,id=disk -device virtio-blk-pci,drive=disk,bootindex=0 \
    -blockdev "driver=vvfat,node-name=seed,dir=$DIR/seed,label=cidata,read-only=on" \
    -device virtio-blk-pci,drive=seed \
    -nic user,model=virtio-net-pci \
    -audiodev "$sound,id=sound" -device ich9-intel-hda -device hda-duplex,audiodev=sound \
    -device qemu-xhci -device usb-tablet -serial "$serial" \
    "${screen[@]}"

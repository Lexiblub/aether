#!/usr/bin/env bash
# Your camera in a small window on top, as in a mirror. Run it again to close it.
pkill -f "title=Camera [m]irror" && exit 0
camera=""
for device in /dev/video*; do
    # Many cameras have a second device without pictures
    [[ -e $device ]] || continue
    command -v v4l2-ctl >/dev/null && ! v4l2-ctl --device "$device" --list-formats 2>/dev/null | grep -q "'" && continue
    camera=$device && break
done
[[ $camera ]] || { notify-send -a Aether "No camera found"; exit 1; }
if command -v mpv >/dev/null; then
    exec mpv --title="Camera mirror" --profile=low-latency --untimed --vf=hflip --autofit=25% --geometry=-20-20 --no-osc --no-audio --really-quiet "av://v4l2:$camera"
fi
exec ffplay -v error -window_title "Camera mirror" -x 480 -vf hflip -fflags nobuffer "$camera"

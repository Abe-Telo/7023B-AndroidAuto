#!/bin/sh
# Invoked only by a supervisor. No boot hook, USB setup, GPIO or UART here.
set -eu
bb=/bin/busybox
conf=/etc/zcd-aa
root=/mnt/zcd-p2/ostree/deploy/buildroot/deploy/08efc416b4682689f0130b1aa0018bb49dca3b14c5c92bcfb6370cfc3b0eeb60.0
mode=${1:-check}
case "$mode" in check|prepare|decoders|run) ;; *) exit 64;; esac
fail() { echo "AA refused: $*" >&2; exit 1; }
mark() {
    [ "${ZCD_AA_TIMING:-}" = 1 ] || return 0
    if read -r t rest </proc/uptime; then
        printf 'uptime_s=%s stage=%s\n' "$t" "$1" >>/tmp/zcd-aa-times || :
    fi
}
mark mounted
unset LD_PRELOAD LD_LIBRARY_PATH LD_AUDIT
[ -x "$root/usr/bin/lehu" ] || fail "pinned deployment missing"
[ "$("$bb" readlink -f "$root")" = "$root" ] || fail "deployment redirected"
cd "$root"
cache=/tmp/zcd-aa-verified
token=$("$bb" sha256sum "$conf/lehu-p2.sha256")
token=${token%% *}
reuse=0
cached=""
[ -f "$cache" ] && read -r cached <"$cache" || true
if [ -n "$cached" ] && [ "$cached" = "$token" ]; then
    # This boot already hashed the saved deployment. Recheck the pin and LEHU only.
    set -- $("$bb" sha256sum "$root/usr/bin/lehu")
    lehu_hash=$1
    if "$bb" grep -q "^$lehu_hash  usr/bin/lehu\$" "$conf/lehu-p2.sha256"; then
        reuse=1
        mark cached
    fi
fi
if [ "$reuse" = 0 ]; then
    "$bb" sha256sum -cs "$conf/lehu-p2.sha256" || { "$bb" rm -f "$cache"; fail "runtime differs from saved deployment"; }
    printf '%s\n' "$token" >"$cache"
fi
mark verified
# Restrict dynamic loader search to the reviewed library names.
umask 077
work=/tmp/zcd-aa-session/run
"$bb" mkdir "$work" || fail "session directory already exists"
trap '"$bb" rm -rf /tmp/zcd-aa-session/run' EXIT
"$bb" mkdir "$work/lib"
while read -r hash path; do
    case "$path" in
        usr/lib/*)
            real=$("$bb" readlink -f "$root/$path") || fail "missing $path"
            case "$real" in "$root"/usr/lib/*) ;; *) fail "library outside deployment";; esac
            "$bb" ln -s "$real" "$work/lib/${path##*/}" ;;
    esac
done < "$conf/lehu-p2.sha256"
cd "$work"
export HOME="$work" ALSA_CONFIG_PATH="$root/usr/share/alsa/alsa.conf" ALSA_CONFIG_DIR="$root/usr/share/alsa"
export LEHU_CONFIG="$conf/wired.toml" LEHU_USER_CONFIG="$work/settings.toml"
: > "$LEHU_USER_CONFIG"
loader="$work/lib/ld-linux.so.3"
app="$root/usr/bin/lehu"
lehu() { "$loader" --inhibit-cache --library-path "$work/lib" "$app" "$@"; }
mark linked
lehu --version
lehu --check-config
mark configured
if [ "$mode" = prepare ]; then
    [ -f "$conf/allow-wired" ] && [ "$ZCD_AA_OWNER" = ui ] || fail "no live integration"
    mark prepared
    kill -STOP "$$"
    [ -f "$work/start" ] || fail "no explicit start"
    mark resumed
    mode=run
fi
if [ "$mode" = check ]; then
    lehu --print-config
    mark phone_skipped
    mark video_skipped
    mark first_frame_skipped
    exit 0
fi
if [ "$mode" = run ]; then
    [ -f "$conf/allow-wired" ] || fail "no live integration"
    [ "${ZCD_AA_OWNER:-}" = ui ] || fail "no ownership"
    [ ! -e /tmp/zcd-ui-rev ] || fail "reverse"
    [ -e /dev/dri/card0 ] && [ -e /dev/input/event1 ] && [ -d /dev/bus/usb ] || fail "devices"
    [ "$("$bb" cat /sys/class/input/event1/device/name)" = 1c24800.rtp ] || fail "touch device moved"
    # Same dependency order as the camera. Do not claim the TVD input.
    mods=/lib/modules/$("$bb" uname -r)/kernel/drivers
    [ -d /sys/module/v4l2_jpeg ] || "$bb" insmod "$mods/media/v4l2-core/v4l2-jpeg.ko" || fail "jpeg"
    [ -d /sys/module/sunxi_cedrus ] || "$bb" insmod "$mods/staging/media/sunxi/cedrus/sunxi-cedrus.ko" || fail "cedrus"
fi
mark decoder_probe
lehu --decoders >"$work/decoder.log"
"$bb" cat "$work/decoder.log"
[ "$mode" = run ] || exit 0
"$bb" grep -q "^h264: decodes " "$work/decoder.log" || fail "missing hardware decoder"
[ "${ZCD_AA_OWNER:-}" = ui ] || fail "no ownership"
mark exec
trap - EXIT
exec "$loader" --inhibit-cache --library-path "$work/lib" "$app"

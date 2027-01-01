#!/bin/bash
# Isolated Linux container with ARM binfmt, no host devices. Only regular image files.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
img=$(realpath "$1")
cpio=$(realpath "$2")
test -f "$img" && test -f "$cpio" || exit 2
base=$(mktemp -d)
trap 'rm -rf "$base"' EXIT
cd "$base"
gzip -dc "$cpio" | cpio -idm --quiet
p=/ostree/deploy/buildroot/deploy/08efc416b4682689f0130b1aa0018bb49dca3b14c5c92bcfb6370cfc3b0eeb60.0
d=mnt/zcd-p2$p/usr
mkdir -p "$d/bin" "$d/share" etc/zcd-aa tmp/zcd-aa-session dev
: >dev/null
# No device nodes, host mounts or host network in the test root.
test -z "$(find dev \( -type b -o -type c \) -print -quit)"
debugfs -R "dump -p $p/usr/bin/lehu $d/bin/lehu" "$img"
debugfs -R "rdump $p/usr/lib $d" "$img"
debugfs -R "rdump $p/usr/share/alsa $d/share" "$img"
cp "$here"/{lehu-p2.sha256,wired.toml,p2-runtime.sh} etc/zcd-aa/
run() { chroot . /bin/busybox sh /etc/zcd-aa/p2-runtime.sh "$@"; }
run check >config.log
grep -E 'lehu 0.3|^ok:|resolution =|invert-x|volume-control|fps =' config.log
grep -q 'invert-x = true' config.log
grep -q 'volume-control = "software"' config.log
grep -q 'video-path = "hw"' config.log
run decoders >decoders.log
grep -E 'h264:|android auto:' decoders.log
if run run >refused.log 2>&1; then exit 1; fi
grep 'no live integration' refused.log
test ! -d tmp/zcd-aa-session/run
# Isolated real application startup. This root has no proc, sys, USB or DRM.
test ! -e dev/dri && test ! -e dev/bus/usb && test ! -e sys/bus
rc=0
timeout -k 1 8 chroot . "/mnt/zcd-p2$p/usr/lib/ld-linux.so.3" --library-path "/mnt/zcd-p2$p/usr/lib" "/mnt/zcd-p2$p/usr/bin/lehu" --image /etc/zcd-aa/wired.toml --user /tmp/wired-user >startup.log 2>&1 || rc=$?
cat startup.log | head -9
echo "start status $rc"
test "$rc" = 1 && grep -q 'display:' startup.log || exit 1
echo damaged >> "$d/lib/libcrypto.so.3"
if run check >bad.log 2>&1; then exit 1; fi
grep 'runtime differs' bad.log
mv "$d/bin/lehu" "$d/bin/away"
if run check >absent.log 2>&1; then exit 1; fi
grep 'deployment missing' absent.log
echo LEHU_P2_OFFLINE_OK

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
# Windows checkouts can present CRLF even when the archived manifest is LF.
for aa in lehu-p2.sha256 wired.toml p2-runtime.sh; do
    tr -d '\r' < "$here/$aa" > "etc/zcd-aa/$aa"
done
run() { chroot . /bin/busybox sh /etc/zcd-aa/p2-runtime.sh "$@"; }
run check >config.log
grep -E 'lehu 0.3|^ok:|resolution =|invert-x|volume-control|fps =' config.log
grep -q 'invert-x = true' config.log
grep -q 'volume-control = "software"' config.log
grep -q 'video-path = "hw"' config.log
# Prepare in a device-free disposable root. Never touch a real permit.
mkdir -p proc
echo '123.45 0.00' >proc/uptime
touch etc/zcd-aa/allow-wired
ZCD_AA_TIMING=1 ZCD_AA_OWNER=ui chroot . /bin/busybox sh /etc/zcd-aa/p2-runtime.sh prepare >warm.log 2>&1 &
pid=$!
for i in {1..200}; do
    grep -q '^State:.*T' "/proc/$pid/status" 2>/dev/null && break
    sleep 0.05
done
if ! grep -q '^State:.*T' "/proc/$pid/status" 2>/dev/null; then
    kill -KILL "$pid" 2>/dev/null || :
    cat warm.log
    exit 1
fi
test -e tmp/zcd-aa-session/run/lib/ld-linux.so.3 || test -L tmp/zcd-aa-session/run/lib/ld-linux.so.3
touch tmp/zcd-aa-session/run/start
rm etc/zcd-aa/allow-wired
kill -CONT "$pid"
if wait "$pid"; then exit 1; fi
grep -q 'no live integration' warm.log
test "$(grep -c 'stage=verified' tmp/zcd-aa-times)" = 1
grep -q 'stage=resumed' tmp/zcd-aa-times
cat tmp/zcd-aa-times
echo WARM_REVOKED_OK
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
# A later check on this boot reuses the saved full-hash token.
ZCD_AA_TIMING=1 run check >cached.log
grep -q 'stage=cached' tmp/zcd-aa-times
rm -f tmp/zcd-aa-verified
echo damaged >> "$d/lib/libcrypto.so.3"
if run check >bad.log 2>&1; then exit 1; fi
grep 'runtime differs' bad.log
mv "$d/bin/lehu" "$d/bin/away"
if run check >absent.log 2>&1; then exit 1; fi
grep 'deployment missing' absent.log
echo LEHU_P2_OFFLINE_OK

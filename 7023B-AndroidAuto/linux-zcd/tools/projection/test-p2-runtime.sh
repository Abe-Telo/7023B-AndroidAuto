#!/bin/bash
# Isolated Linux container with ARM binfmt, no host devices. Only regular image files.
# Tests the packaged /etc/zcd-aa files from the unpacked initramfs. Source copies are not overlaid.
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
# Packaged files from the initramfs. Do not overlay source copies.
test -f etc/zcd-aa/p2-runtime.sh
test -f etc/zcd-aa/lehu-p2.sha256
test -f etc/zcd-aa/wired.toml
test ! -e etc/zcd-aa/allow-wired
! grep -q $'\r' etc/zcd-aa/p2-runtime.sh
! grep -q $'\r' etc/zcd-aa/lehu-p2.sha256
! grep -q $'\r' etc/zcd-aa/wired.toml
echo PACKAGED_AA_RUNTIME_OK
run() { chroot . /bin/busybox sh /etc/zcd-aa/p2-runtime.sh "$@"; }
run check >config.log
grep -E 'lehu 0.3|^ok:|resolution =|invert-x|volume-control|fps =' config.log
grep -q 'invert-x = true' config.log
grep -q 'volume-control = "software"' config.log
grep -q 'video-path = "hw"' config.log
test -f tmp/zcd-aa-verified
echo FIRST_FULL_HASH_OK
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
echo CACHED_CHECK_OK
# Keep the cache. A later library change is skipped by the designed LEHU-only recheck.
cp "$d/lib/libcrypto.so.3" "$base/libcrypto.so.3.orig"
echo damaged >> "$d/lib/libcrypto.so.3"
ZCD_AA_TIMING=1 run check >cached-lib.log
grep -q 'stage=cached' tmp/zcd-aa-times
echo CACHED_SKIPS_LIBRARY_OK
cp "$base/libcrypto.so.3.orig" "$d/lib/libcrypto.so.3"
# Cache still present. A later LEHU change must fail the LEHU recheck.
cp "$d/bin/lehu" "$base/lehu.orig"
echo damaged >> "$d/bin/lehu"
if run check >cached-lehu.log 2>&1; then exit 1; fi
grep 'runtime differs' cached-lehu.log
echo CACHED_LEHU_RECHECK_OK
cp "$base/lehu.orig" "$d/bin/lehu"
# Without the cache, a damaged library fails the full hash.
rm -f tmp/zcd-aa-verified
echo damaged >> "$d/lib/libcrypto.so.3"
if run check >bad.log 2>&1; then exit 1; fi
grep 'runtime differs' bad.log
cp "$base/libcrypto.so.3.orig" "$d/lib/libcrypto.so.3"
mv "$d/bin/lehu" "$d/bin/away"
if run check >absent.log 2>&1; then exit 1; fi
grep 'deployment missing' absent.log
echo LEHU_P2_OFFLINE_OK

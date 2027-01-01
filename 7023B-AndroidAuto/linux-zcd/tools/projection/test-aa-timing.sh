#!/bin/bash
# Isolated Android Auto first-hash and cached-check timing on the development computer.
# Uses packaged p2-runtime.sh from the unpacked initramfs. Not a radio result.
set -euo pipefail
img=$(realpath "$1")
cpio=$(realpath "$2")
test -f "$img" && test -f "$cpio" || exit 2
base=$(mktemp -d)
trap 'rm -rf "$base"' EXIT
cd "$base"
gzip -dc "$cpio" | cpio -idm --quiet
p=/ostree/deploy/buildroot/deploy/08efc416b4682689f0130b1aa0018bb49dca3b14c5c92bcfb6370cfc3b0eeb60.0
d=mnt/zcd-p2$p/usr
mkdir -p "$d/bin" "$d/share" etc/zcd-aa tmp/zcd-aa-session dev proc
: >dev/null
echo '1.00 0.00' >proc/uptime
test -z "$(find dev \( -type b -o -type c \) -print -quit)"
debugfs -R "dump -p $p/usr/bin/lehu $d/bin/lehu" "$img"
debugfs -R "rdump $p/usr/lib $d" "$img"
debugfs -R "rdump $p/usr/share/alsa $d/share" "$img"
test -f etc/zcd-aa/p2-runtime.sh
test -f etc/zcd-aa/lehu-p2.sha256
test ! -e etc/zcd-aa/allow-wired
! grep -q $'\r' etc/zcd-aa/p2-runtime.sh
run() { chroot . /bin/busybox sh /etc/zcd-aa/p2-runtime.sh "$@"; }
ms() { python3 -c 'import time; print(int(time.time()*1000))'; }
rm -f tmp/zcd-aa-verified tmp/zcd-aa-times
t0=$(ms)
ZCD_AA_TIMING=1 run check >first.log
t1=$(ms)
echo "AA_FIRST_CHECK_MS $((t1-t0))"
grep -q 'lehu 0.3' first.log
test -f tmp/zcd-aa-verified
grep -q 'stage=verified' tmp/zcd-aa-times
t2=$(ms)
ZCD_AA_TIMING=1 run check >cached.log
t3=$(ms)
echo "AA_CACHED_CHECK_MS $((t3-t2))"
grep -q 'stage=cached' tmp/zcd-aa-times
echo AA_TIMING_OFFLINE_OK

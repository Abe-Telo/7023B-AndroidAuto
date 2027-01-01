#!/bin/bash
# Isolated staging replay. Original 0108 worker uses the returned 0108 initramfs.
# Repaired cases unpack final 0109 and use the packaged worker. No source overlay.
# Does not write the SD card, SPI or MCU. Simulated mounts are not radio results.
set -euo pipefail
[[ -f /.dockerenv ]] || exit 2
TOOLS=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
INIT=${1:-/out/p2-boot/zcd-0103.cpio.gz}
KIT=${2:-/out/p2-boot/zcd-wifi-0108.tar.gz}
DUMP=${3:-/out/p2-0108-return.ext4}
PKG=${4:-/pkg}
INIT0109=${5:-$PKG/zcd-0103.cpio.gz}
ORIGINIT=${ZCD_0108_INIT:-/work/f1c200s-linux-zcd/output/0108/zcd-0103.cpio.gz}

need() { command -v "$1" >/dev/null; }
need qemu-arm-static
need losetup
need mkfs.ext4
if [ ! -e /proc/sys/fs/binfmt_misc/qemu-arm ]; then
  mount -t binfmt_misc binfmt_misc /proc/sys/fs/binfmt_misc 2>/dev/null || true
  if [ -x /usr/libexec/qemu-binfmt-conf.sh ]; then
    /usr/libexec/qemu-binfmt-conf.sh --qemu-path /usr/bin --persistent no || true
  fi
fi

work=$(mktemp -d)
LOOP=
ELOOP=
CLOOP=
root=
unmount_root() {
  [ -n "${root:-}" ] || return 0
  umount "$root/tmp" 2>/dev/null || true
  umount "$root/ram" 2>/dev/null || true
  umount "$root/mnt/zcd-wifi" 2>/dev/null || true
  umount "$root/mnt/zcd-p2" 2>/dev/null || true
  umount "$root/dev/mmcblk0p2" 2>/dev/null || true
  umount "$root/proc" 2>/dev/null || true
  umount "$root/sys" 2>/dev/null || true
  umount "$root/dev/pts" 2>/dev/null || true
  umount "$root/dev/shm" 2>/dev/null || true
  umount "$root/dev/mqueue" 2>/dev/null || true
  umount "$root/dev" 2>/dev/null || true
}
cleanup() {
  unmount_root
  [ -n "${LOOP:-}" ] && losetup -d "$LOOP" 2>/dev/null || true
  [ -n "${ELOOP:-}" ] && losetup -d "$ELOOP" 2>/dev/null || true
  [ -n "${CLOOP:-}" ] && losetup -d "$CLOOP" 2>/dev/null || true
  rm -rf "$work"
}
trap cleanup EXIT

unpack_root() {
  unmount_root
  root=$1
  archive=$2
  rm -rf "$root"
  mkdir -p "$root"
  gzip -dc "$archive" | (cd "$root" && cpio -id --quiet)
  mkdir -p "$root/usr/bin" "$root/proc" "$root/sys" "$root/dev" "$root/tmp" "$root/ram" "$root/mnt" "$root/var/log"
  cp /usr/bin/qemu-arm-static "$root/usr/bin/qemu-arm-static"
  mount --bind /proc "$root/proc"
  mount --bind /sys "$root/sys"
  mount --bind /dev "$root/dev"
  touch "$root/dev/mmcblk0p2"
  mount --bind "$LOOP" "$root/dev/mmcblk0p2"
}

cp "$DUMP" "$work/p2.ext4"
LOOP=$(losetup -f --show "$work/p2.ext4")

prep_live_tmp() {
  umount "$root/tmp" 2>/dev/null || true
  umount "$root/ram" 2>/dev/null || true
  umount "$root/mnt/zcd-wifi" 2>/dev/null || true
  umount "$root/mnt/zcd-p2" 2>/dev/null || true
  rm -rf "$root/tmp" "$root/ram" "$root/lib/zcd-net" "$root/lib/firmware/rtw88" \
    "$root/usr/sbin/wpa_supplicant" "$root/usr/sbin/wpa_cli" "$root/usr/sbin/dropbear" \
    "$root/usr/sbin/wpa_passphrase" "$root/home/diag"
  mkdir -p "$root/tmp" "$root/ram" "$root/mnt/zcd-wifi" "$root/mnt/zcd-p2" "$root/var/log"
  mount -t tmpfs -o size=4M,mode=0755 tmpfs "$root/tmp"
  mount -t tmpfs -o size=16M,mode=0755 tmpfs "$root/ram"
}

stage_helpers() {
  chroot "$root" /bin/sh -c 'set -- helpers; . /usr/diag/wifi-worker.sh; stage'
}

unpack_root "$work/root0108" "$INIT"

echo "=== packaged BusyBox hash and extract ==="
prep_live_tmp
cp "$KIT" "$root/tmp/kit.gz"
chroot "$root" /bin/sh -c 'cd /tmp; /bin/busybox sha256sum -c /etc/wifi-kit.sha256'
mkdir -p "$root/extract"
chroot "$root" /bin/sh -c '/bin/busybox gzip -dc /tmp/kit.gz | /bin/busybox tar -xf - -C /extract'
test -s "$root/extract/lib/zcd-net/order"
test -s "$root/extract/lib/firmware/rtw88/rtw8822b_fw.bin"
test -x "$root/extract/usr/sbin/wpa_supplicant"
echo ARM_HASH_EXTRACT_OK

echo "=== original 0108 worker against returned p2 ==="
prep_live_tmp
# Always replay the installed 0108 worker, even when INIT is a later image.
orig=$(mktemp -d)
gzip -dc "$ORIGINIT" | (cd "$orig" && cpio -id --quiet usr/diag/wifi-worker.sh)
cp "$orig/usr/diag/wifi-worker.sh" "$root/usr/diag/wifi-worker.sh"
rm -rf "$orig"
chroot "$root" /bin/sh -c 'set -- helpers; . /usr/diag/wifi-worker.sh; stage'
test -f "$root/tmp/zcd-net/ready"
echo ORIGINAL_STAGE_RETURNED_P2_OK

echo "=== original 0108 copy fails when 4M tmp is full ==="
prep_live_tmp
orig=$(mktemp -d)
gzip -dc "$ORIGINIT" | (cd "$orig" && cpio -id --quiet usr/diag/wifi-worker.sh)
cp "$orig/usr/diag/wifi-worker.sh" "$root/usr/diag/wifi-worker.sh"
rm -rf "$orig"
dd if=/dev/zero of="$root/tmp/fill" bs=1024 count=3000
if chroot "$root" /bin/sh -c 'set -- helpers; . /usr/diag/wifi-worker.sh; stage'; then
  echo original worker unexpectedly staged on full tmp
  exit 1
fi
echo ORIGINAL_TMP_COPY_ENOSPC_OK

echo "=== unpack final 0109 and use packaged worker ==="
test -f "$INIT0109"
unpack_root "$work/root0109" "$INIT0109"
test "$(cat "$root/etc/zcd-0103")" = ZCD7106-20270101-0109
test -f "$root/usr/diag/wifi-worker.sh"
sha256sum "$root/usr/diag/wifi-worker.sh"
# Packaged worker stays in the unpacked tree. Source copies are not overlaid.
! grep -q $'\r' "$root/usr/diag/wifi-worker.sh"
sh -n "$root/usr/diag/wifi-worker.sh"
grep -q 'Waiting for Android Auto check' "$root/usr/diag/wifi-worker.sh"
! grep -E 'dd if=.*kit.gz|cp .*zcd-wifi-0108.tar.gz.*/tmp' "$root/usr/diag/wifi-worker.sh"
! grep -q '/mnt/zcd-p2' "$root/usr/diag/wifi-worker.sh"
echo PACKAGED_WIFI_WORKER_OK

echo "=== repaired stage on empty 4M tmp ==="
prep_live_tmp
stage_helpers
test -f "$root/tmp/zcd-net/ready"
test -s "$root/lib/zcd-net/order"
test -x "$root/usr/sbin/wpa_supplicant"
grep -q 'step=staged' "$root/tmp/zcd-net/stage.log"
grep -q 'mem_kb=' "$root/ram/wifi-stage.log"
! grep -E 'ssid=|psk=|passphrase|BEGIN ' "$root/tmp/zcd-net/stage.log"
test ! -e "$root/tmp/zcd-net/kit.gz"
echo STAGE_EMPTY_TMP_OK

echo "=== repaired stage on live-like 4M tmp and full tmp ==="
prep_live_tmp
dd if=/dev/zero of="$root/tmp/fill" bs=1024 count=3000
stage_helpers
test -f "$root/tmp/zcd-net/ready"
grep -q 'step=staged' "$root/tmp/zcd-net/stage.log"
echo STAGE_FULL_TMP_OK

echo "=== independent mount alongside idle Android Auto mount ==="
prep_live_tmp
mount -t ext4 -o ro,noload "$LOOP" "$root/mnt/zcd-p2"
stage_helpers
test -f "$root/tmp/zcd-net/ready"
grep -q 'step=mounted' "$root/tmp/zcd-net/stage.log"
mountpoint -q "$root/mnt/zcd-p2"
umount "$root/mnt/zcd-p2"
echo STAGE_PRIVATE_MOUNT_OK

echo "=== missing archive ==="
prep_live_tmp
dd if=/dev/zero of="$work/empty.ext4" bs=1M count=8
mkfs.ext4 -F "$work/empty.ext4" >/dev/null
ELOOP=$(losetup -f --show "$work/empty.ext4")
umount "$root/dev/mmcblk0p2"
mount --bind "$ELOOP" "$root/dev/mmcblk0p2"
if stage_helpers; then echo missing archive staged; exit 1; fi
grep -q 'step=archive' "$root/tmp/zcd-net/stage.log"
umount "$root/dev/mmcblk0p2"
losetup -d "$ELOOP"
ELOOP=
mount --bind "$LOOP" "$root/dev/mmcblk0p2"
echo MISSING_ARCHIVE_OK

echo "=== corrupt archive ==="
prep_live_tmp
dd if=/dev/zero of="$work/corrupt.ext4" bs=1M count=8
mkfs.ext4 -F "$work/corrupt.ext4" >/dev/null
CLOOP=$(losetup -f --show "$work/corrupt.ext4")
mkdir -p "$work/cmnt"
mount "$CLOOP" "$work/cmnt"
mkdir -p "$work/cmnt/boot"
echo corrupt >"$work/cmnt/boot/zcd-wifi-0108.tar.gz"
umount "$work/cmnt"
umount "$root/dev/mmcblk0p2"
mount --bind "$CLOOP" "$root/dev/mmcblk0p2"
if stage_helpers; then echo corrupt archive staged; exit 1; fi
grep -q 'step=checksum' "$root/tmp/zcd-net/stage.log"
umount "$root/dev/mmcblk0p2"
losetup -d "$CLOOP"
CLOOP=
mount --bind "$LOOP" "$root/dev/mmcblk0p2"
echo CORRUPT_ARCHIVE_OK

echo "=== inaccessible p2 ==="
prep_live_tmp
umount "$root/dev/mmcblk0p2"
rm -f "$root/dev/mmcblk0p2"
if stage_helpers; then echo inaccessible p2 staged; exit 1; fi
grep -q 'step=mount' "$root/tmp/zcd-net/stage.log"
touch "$root/dev/mmcblk0p2"
mount --bind "$LOOP" "$root/dev/mmcblk0p2"
echo INACCESSIBLE_P2_OK

echo "=== supervisor reconnect with packaged worker ==="
if [ -d "$PKG" ]; then
  export ZCD_WIFI_WORKER="$root/usr/diag/wifi-worker.sh"
  python3 "$TOOLS/test-supervisor.py" "$PKG"
fi

echo "=== SSH key-only start and stop with packaged worker ==="
prep_live_tmp
stage_helpers
sed 's/\bwlan0\b/lo/g' "$root/usr/diag/wifi-worker.sh" >"$root/tmp/loop"
sed 's/dev wlan0/dev lo/g' "$root/usr/diag/net-status.sh" >"$root/usr/diag/net-status.sh.lo"
chmod 755 "$root/usr/diag/net-status.sh.lo"
mv "$root/usr/diag/net-status.sh.lo" "$root/usr/diag/net-status.sh"
ssh-keygen -t ed25519 -q -N '' -f "$work/key"
ssh-keygen -t ed25519 -q -N '' -f "$work/wrong"
mkdir -p "$root/home/diag/.ssh"
sed 's/^/no-pty,no-port-forwarding,no-agent-forwarding,no-X11-forwarding /' "$work/key.pub" >"$root/home/diag/.ssh/authorized_keys"
chown -R 1001:1001 "$root/home/diag" || true
chmod 700 "$root/home/diag/.ssh"
chmod 600 "$root/home/diag/.ssh/authorized_keys"
chroot "$root" /bin/sh -c 'set -- helpers; . /tmp/loop; addr=127.0.0.1; dh=1; matched(){ return 0; }; start_ssh || exit 1; sleep 8; stop_ssh' >"$work/sshlog" 2>&1 &
job=$!
sleep 2
chroot "$root" /usr/sbin/dropbearkey -y -f /tmp/zcd-net/host | awk '/^ssh-ed25519/{print "[127.0.0.1]:2222",$1,$2}' >"$work/known"
probe() {
  timeout 4 ssh -F /dev/null -T -o UserKnownHostsFile="$work/known" -o StrictHostKeyChecking=yes -o IdentitiesOnly=yes -o BatchMode=yes -i "$work/$1" -p 2222 "$2@127.0.0.1" echo unexpected
}
probe key diag >"$work/result"
grep -q 'Highlander 0109' "$work/result"
grep -q 'MemAvailable:' "$work/result"
! grep -q unexpected "$work/result"
for args in 'key root' 'wrong diag'; do
  if probe $args >"$work/reject" 2>&1; then exit 1; fi
  grep -q 'Permission denied' "$work/reject"
done
wait "$job"
if probe key diag >"$work/after" 2>&1; then exit 1; fi
grep -q 'Connection refused' "$work/after"
echo WIFI_SSH_AUTH_STOP_OK

echo TEST_STAGE_0109_OK

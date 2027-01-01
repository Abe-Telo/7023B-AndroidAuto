#!/bin/bash
# Isolated AA/Wi-Fi coordination checks. Fixtures only. No radio or card.
set -euo pipefail
[[ -f /.dockerenv ]] || exit 2
TOOLS=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
INIT=${1:?initramfs}
KIT=${2:?kit}
WORKER=${3:-$TOOLS/worker.sh}

root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
gzip -dc "$INIT" | (cd "$root" && cpio -id --quiet)
mkdir -p "$root/mnt/zcd-wifi/boot" "$root/mnt/zcd-p2/boot" "$root/proc" "$root/ram" "$root/tmp"
touch "$root/proc/mounts" "$root/dev/null"
cp "$KIT" "$root/mnt/zcd-wifi/boot/zcd-wifi-0108.tar.gz"
sed 's/\r$//' "$WORKER" >"$root/worker"
QEMU_CPU=arm926 chroot "$root" /bin/sh -e <<'CASE'
set -- helpers
. /worker
mount() {
 [ "$*" = "-t ext4 -o ro,noload,nosuid,nodev,noexec /dev/mmcblk0p2 /mnt/zcd-wifi" ] || exit 2
 return 0
}
umount() { [ "$1" = /mnt/zcd-wifi ]; }

# Wi-Fi starts first: no Android Auto markers, staging proceeds.
stage
[ -e "$R/ready" ]
[ "$mounted" = 0 ]
echo WIFI_FIRST_STAGE_OK
rm -f "$R/ready"
rm -rf /lib/zcd-net /lib/firmware/rtw88 /usr/sbin/wpa_supplicant

# Android Auto starts first: live busy defers without mounting.
mkdir /tmp/zcd-aa-session
touch /tmp/zcd-aa-busy
start=$(date +%s)
if stage; then echo aa-first unexpectedly staged; exit 5; fi
end=$(date +%s)
[ "$stage_error" = "Wi-Fi: aa-busy" ]
[ ! -e "$R/ready" ]
[ $((end-start)) -lt 5 ]
echo AA_FIRST_DEFER_OK

# Android Auto remains busy beyond 60 seconds: still defer, do not stage.
sleep 1
start=$(date +%s)
if stage; then echo long-busy unexpectedly staged; exit 5; fi
end=$(date +%s)
[ "$stage_error" = "Wi-Fi: aa-busy" ]
[ $((end-start)) -lt 5 ]
echo AA_BUSY_STILL_DEFER_OK

# Android Auto cancelled: busy and session gone, staging proceeds.
rm -f /tmp/zcd-aa-busy
rm -rf /tmp/zcd-aa-session
stage
[ -e "$R/ready" ]
[ "$mounted" = 0 ]
echo AA_CANCEL_THEN_STAGE_OK

# Cached ready path still retries a leftover private mount first.
mounted=1
stage
[ "$mounted" = 0 ]
echo READY_RELEASE_OK
CASE

# Simultaneous request markers are hints. Either order must be able to proceed
# once the other marker is gone. Reverse does not change the worker markers.
QEMU_CPU=arm926 chroot "$root" /bin/sh -e <<'CASE'
set -- helpers
. /worker
rm -f "$R/ready" "$R/staging"
mount() { return 0; }
umount() { return 0; }
touch "$R/staging"
[ -e "$R/staging" ]
rm -f "$R/staging"
touch /tmp/zcd-aa-busy
mkdir /tmp/zcd-aa-session
if stage; then echo simultaneous unexpectedly staged; exit 5; fi
rm -f /tmp/zcd-aa-busy
rm -rf /tmp/zcd-aa-session
# Reverse camera uses PE11 and does not own these markers.
stage
[ -e "$R/ready" ]
echo WIFI_AFTER_MARKERS_OK

# Unexpected process exit leaves a stale busy file without a session.
rm -f "$R/ready" "$R/staging"
rm -rf /lib/zcd-net /lib/firmware/rtw88 /usr/sbin/wpa_supplicant
touch /tmp/zcd-aa-busy
stage
[ -e "$R/ready" ]
[ ! -e /tmp/zcd-aa-busy ]
grep -q 'step=aa-stale' "$R/stage.log"
echo STALE_BUSY_CLEARED_OK

# Shutdown during extract: cleanup releases the private mount.
rm -f "$R/ready"
mounted=1
cleanup() { :; }
release_p2
[ "$mounted" = 0 ]
echo SHUTDOWN_RELEASE_OK
CASE

echo AA_WIFI_COORD_OK

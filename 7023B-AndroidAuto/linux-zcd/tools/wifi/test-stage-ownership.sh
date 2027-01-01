#!/bin/bash
# Run in network-isolated Docker with ARM binfmt. No device bind mounts.
# Pass the worker extracted from the proposed build as argument 3 for integration review.
set -euo pipefail
[[ -f /.dockerenv && -f $1 && -f $2 ]] || exit 2
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
gzip -dc "$1" | (cd "$root"; cpio -id --quiet)
mkdir -p "$root/mnt/zcd-wifi/boot" "$root/mnt/zcd-p2/boot" "$root/proc" "$root/ram"
touch "$root/proc/mounts" "$root/dev/null"
cp "$2" "$root/mnt/zcd-wifi/boot/zcd-wifi-0108.tar.gz"
echo bad >"$root/mnt/zcd-p2/boot/zcd-wifi-0108.tar.gz"
sed 's/\r$//' "${3:-$(dirname "$0")/worker.sh}" >"$root/worker"
QEMU_CPU=arm926 chroot "$root" /bin/sh -e <<'CASE'
set -- helpers
. /worker
: >/tmp/count
mount() {
 [ "$*" = "-t ext4 -o ro,noload,nosuid,nodev,noexec /dev/mmcblk0p2 /mnt/zcd-wifi" ] || exit 2
 [ -e "$R/staging" ] || exit 3
 echo call >>/tmp/count
 if [ "$mode" = mount ]; then echo "Device or resource busy" >&2; return 1; fi
 return 0
}
umount() {
 [ "$1" = /mnt/zcd-wifi ] || exit 4
 [ "$mode" != unmount ]
}
expect_failure() {
 mode=$1
 if stage; then echo "Unexpected success: $mode"; exit 5; fi
 [ "$stage_error" = "Wi-Fi: $mode" ]
 [ ! -e "$R/staging" ]
 [ ! -e "$R/ready" ]
}
mkdir /tmp/zcd-aa-session
touch /tmp/zcd-aa-busy
expect_failure aa-busy
[ "$(wc -l </tmp/count)" = 0 ]
rm /tmp/zcd-aa-busy
rm -rf /tmp/zcd-aa-session
touch /tmp/zcd-aa-busy
mode=normal
expect_failure mount
[ ! -e /tmp/zcd-aa-busy ]
grep -q 'step=aa-stale' "$R/stage.log"
grep -q step=mount-busy "$R/stage.log"
[ "$(wc -l </tmp/count)" = 1 ]
expect_failure unmount
[ "$mounted" = 1 ]
mode=normal
stage
[ "$mounted" = 0 ]
[ ! -e "$R/staging" ]
[ -e "$R/ready" ]
[ "$(wc -l </tmp/count)" = 3 ]
stage
[ "$(wc -l </tmp/count)" = 3 ]
while read -r mod; do [ -s "/lib/zcd-net/$mod" ]; done </lib/zcd-net/order
grep -q 'step=staged' /ram/wifi-stage.log
echo WIFI_STAGE_OWNERSHIP_OK
CASE

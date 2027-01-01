#!/bin/bash
# Disposable Docker with ARM binfmt. Two regular files from the offline return.
set -euo pipefail
test -f /.dockerenv && test -f "$1" && test -f "$2" || exit 2
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
gzip -dc "$1" | (cd "$root"; cpio -id --quiet)
mkdir -p "$root/mnt/zcd-wifi/boot"
cp "$2" "$root/mnt/zcd-wifi/boot/real"
cp "$(dirname "$0")/worker.sh" "$root/worker"
chroot "$root" /bin/sh -e <<'CASE'
set -- helpers
. /worker
mount() { [ "$fail" != mount ]; }
umount() { [ "$fail" != unmount ]; }
expect() {
 fail=$1
 stage_error=
 if stage; then exit 1; fi
 [ "$stage_error" = "Wi-Fi: $1" ]
 [ ! -f "$R/ready" ]
}
cd /mnt/zcd-wifi/boot
file=zcd-wifi-0108.tar.gz
expect mount
expect archive
echo invalid >"$file"
expect unmount
expect checksum
[ ! -e /lib/zcd-net/order ]
mv real "$file"
fail=
stage
[ -f "$R/ready" ]
fail=mount
stage
cat "$R/stage.log"
echo STAGE_RETURN_OK
CASE

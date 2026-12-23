#!/bin/bash
# Host validation for the 0088 RAM diagnostic. Does not write the SD card.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
OUT=$ROOT/output/0088

"$ROOT/tools/host-0088.sh"

# Mapping uses the driver range, then the 480-line panel.
test "$("$ROOT/tools/diag/zcd-touch-choice" --map-y 853 --min 0 --max 4095 --rows 12)" = "3"
test "$("$ROOT/tools/diag/zcd-touch-choice" --map-y 1429 --min 0 --max 4095 --rows 12)" = "5"
test "$("$ROOT/tools/diag/zcd-touch-choice" --calibrate 200 200 3800 200 200 3800 3800 3800)" = "swap=0 invert_x=0 invert_y=0"
test "$("$ROOT/tools/diag/zcd-touch-choice" --calibrate 200 3800 3800 3800 200 200 3800 200)" = "swap=0 invert_x=0 invert_y=1"
test "$("$ROOT/tools/diag/zcd-touch-choice" --map-x 0 --min 0 --max 4095)" = "0"
test "$("$ROOT/tools/diag/zcd-touch-choice" --map-x 4095 --min 0 --max 4095)" = "799"
test "$("$ROOT/tools/diag/zcd-touch-choice" --map-x 2048 --min 0 --max 4095)" = "400"

WORK=${TMPDIR:-/tmp}/zcd-menu-host-0088-ram
rm -rf "$WORK"
mkdir -p "$WORK/boot" "$WORK/log"
cp "$ROOT/tools/mcu/zcd-uart-listen" "$WORK/boot/zcd-uart-listen"
cp "$ROOT/tools/diag/zcd-uart-map" "$WORK/boot/zcd-uart-map"
cp "$ROOT/tools/diag/zcd-touch-choice" "$WORK/boot/zcd-touch-choice"
cp "$ROOT/output/decode-0087-dtb-uart.dts" "$WORK/boot/uart.dts"
cp "$ROOT/output/card-read/extract-0086-return/p3/messages" "$WORK/boot/uart-dmesg.txt"
chmod 755 "$WORK/boot/"*
ZCD_HOST_TEST=1 ZCD_FINISH_CONFIRM=1 ZCD_BOOTMNT="$WORK/boot" ZCD_LOGROOT="$WORK/log" \
	ZCD_MENU_ACTIONS='start back' ZCD_MENU_SCRIPT='10 12' \
	/bin/sh "$ROOT/tools/diag/zcd-menu.sh"
grep -q 'STEP OK touchcal' "$WORK/log/menu.log"
grep -q 'STEP OK runall' "$WORK/log/menu.log"
grep -q 'FINISH confirmed' "$WORK/log/menu.log"
grep -q 'raw_x=2048' "$WORK/log/menu.log"
if grep -q 'FINISH confirmed' "$WORK/log/menu.log" && ! grep -q 'RUN ALL independent tests' "$WORK/log/menu.log"; then
	echo "FAIL RUN ALL did not run"
	exit 1
fi

CANCEL=${TMPDIR:-/tmp}/zcd-menu-host-0088-cancel
rm -rf "$CANCEL"
mkdir -p "$CANCEL/boot" "$CANCEL/log"
cp "$WORK/boot/"* "$CANCEL/boot/"
ZCD_HOST_TEST=1 ZCD_FINISH_CONFIRM=0 ZCD_BOOTMNT="$CANCEL/boot" ZCD_LOGROOT="$CANCEL/log" \
	ZCD_MENU_SCRIPT='12' \
	/bin/sh "$ROOT/tools/diag/zcd-menu.sh"
grep -q 'FINISH cancelled' "$CANCEL/log/menu.log"
if grep -q 'FINISH confirmed' "$CANCEL/log/menu.log"; then
	echo "FAIL single FINISH tap shut down"
	exit 1
fi

test -f "$OUT/zcd-0088.cpio.gz"
test -f "$OUT/f1c-boot-0088.cmd"
grep -q 'load mmc 0:2 0x81000000 /boot/zcd-0088.cpio.gz' "$OUT/f1c-boot-0088.cmd"
grep -q 'bootz 0x80008000 0x81000000:${filesize} 0x80C00000' "$OUT/f1c-boot-0088.cmd"
grep -q 'rdinit=/init' "$OUT/f1c-boot-0088.cmd"
grep -q 'f1c_br_ostree_cur' "$OUT/f1c-boot-0088.cmd"
# Production OSTree boot remains in the script.
grep -q 'bootz 0x80008000 - 0x80C00000' "$OUT/f1c-boot-0088.cmd"

# Initramfs contents: pid 1 and helpers live in the archive.
cpio -it < "$OUT/zcd-0088.cpio" > "$OUT/initramfs.list"
grep -qx 'init' "$OUT/initramfs.list"
grep -qx 'bin/busybox' "$OUT/initramfs.list"
grep -qx 'usr/bin/zcd-menu.sh' "$OUT/initramfs.list"
grep -qx 'usr/diag/zcd-touch-choice' "$OUT/initramfs.list"
grep -qx 'usr/diag/zcd-uart-listen' "$OUT/initramfs.list"
grep -qx 'lib/libc.so.6' "$OUT/initramfs.list"
grep -qx 'lib/libresolv.so.2' "$OUT/initramfs.list"
grep -qx 'lib/libtinyalsa.so.2' "$OUT/initramfs.list"
file "$OUT/initramfs/init" | grep -q 'statically linked'
file "$OUT/initramfs/init" | grep -q 'ARM'

# Kernel image used by the card contains initramfs unpack support.
python3 - << 'PY'
from pathlib import Path
import zlib
data = Path("/src/output/images/zImage").read_bytes()
raw = zlib.decompress(data[27605:], 16 + zlib.MAX_WBITS)
assert raw.find(b"Unpacking initramfs") >= 0
assert raw.find(b"rdinit=") >= 0
print("kernel_initramfs_support yes")
PY

# RAM pid 1 workflow: mount a data disk, save a result, unmount, then safe.
IMG=$OUT/workflow.ext4
rm -f "$IMG"
dd if=/dev/zero of="$IMG" bs=1M count=8 status=none
mkfs.ext4 -F -q "$IMG"
LOOP=$(losetup -f --show "$IMG")
cleanup() { losetup -d "$LOOP" 2>/dev/null || true; }
trap cleanup EXIT
unshare --fork --pid --mount-proc "$ROOT/tools/ram/zcd-ram-init" --workflow-test --data "$LOOP" \
	| tee "$OUT/workflow.txt"
grep -q 'SAFE TO REMOVE SD CARD' "$OUT/workflow.txt"
if grep -q 'DO NOT REMOVE THE SD CARD' "$OUT/workflow.txt"; then
	echo "FAIL workflow reported detach failure"
	exit 1
fi
mkdir -p "$OUT/workflow-mnt"
mount "$LOOP" "$OUT/workflow-mnt"
grep -q '0088 workflow result' "$OUT/workflow-mnt/result.txt"
umount "$OUT/workflow-mnt"

# Memory budget from the build record.
UNPACKED=$(awk '/unpacked_bytes/ {print $2}' "$OUT/memory.txt")
test "$UNPACKED" -lt $((20 * 1024 * 1024))
echo "PASS host_0088_ram unpacked=$UNPACKED"

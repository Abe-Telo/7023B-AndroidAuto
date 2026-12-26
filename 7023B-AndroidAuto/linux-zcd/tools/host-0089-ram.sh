#!/bin/bash
# Host validation for the 0089 RAM diagnostic. Does not write the SD card.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
OUT=$ROOT/output/0089

"$ROOT/tools/host-0088.sh"

test "$("$ROOT/tools/diag/zcd-touch-choice" --map-y 853 --min 0 --max 4095 --rows 12)" = "3"
test "$("$ROOT/tools/diag/zcd-touch-choice" --map-y 1429 --min 0 --max 4095 --rows 12)" = "5"
test "$("$ROOT/tools/diag/zcd-touch-choice" --calibrate 200 200 3800 200 200 3800 3800 3800)" = "swap=0 invert_x=0 invert_y=0"
test "$("$ROOT/tools/diag/zcd-touch-choice" --map-x 2048 --min 0 --max 4095)" = "400"

WORK=${TMPDIR:-/tmp}/zcd-menu-host-0089-ram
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

CANCEL=${TMPDIR:-/tmp}/zcd-menu-host-0089-cancel
rm -rf "$CANCEL"
mkdir -p "$CANCEL/boot" "$CANCEL/log"
cp "$WORK/boot/"* "$CANCEL/boot/"
ZCD_HOST_TEST=1 ZCD_FINISH_CONFIRM=0 ZCD_BOOTMNT="$CANCEL/boot" ZCD_LOGROOT="$CANCEL/log" \
	ZCD_MENU_SCRIPT='12' \
	/bin/sh "$ROOT/tools/diag/zcd-menu.sh"
grep -q 'FINISH cancelled' "$CANCEL/log/menu.log"

test -f "$OUT/zcd-0089.cpio.gz"
test -f "$OUT/f1c-boot-0089.cmd"
test -f "$OUT/f1c-boot-0089.scr"
grep -q 'setenv f1c_rdsize ${filesize}' "$OUT/f1c-boot-0089.cmd"
grep -q 'bootz 0x80008000 0x81000000:${f1c_rdsize} 0x80C00000' "$OUT/f1c-boot-0089.cmd"
grep -q 'initrd_high ffffffff' "$OUT/f1c-boot-0089.cmd"
grep -q 'panic=0' "$OUT/f1c-boot-0089.cmd"
grep -q 'rdinit=/init' "$OUT/f1c-boot-0089.cmd"
grep -q '0089 FAIL bootz returned' "$OUT/f1c-boot-0089.cmd"
grep -q 'POWER OFF THE RADIO' "$OUT/f1c-boot-0089.cmd"
if grep -q 'root=/dev/mmcblk0p2' "$OUT/f1c-boot-0089.cmd"; then
	# The production OSTree base args may still name p2. The 0089 boot line must not.
	grep 'f1c_0089_boot' "$OUT/f1c-boot-0089.cmd" | grep -q 'root=/dev/mmcblk0p2' && {
		echo "FAIL 0089 diagnostic boot adds SD root"
		exit 1
	}
fi
if grep 'f1c_0089_boot' "$OUT/f1c-boot-0089.cmd" | grep -q 'panic=30'; then
	echo "FAIL 0089 diagnostic boot still reboots on panic"
	exit 1
fi
if grep 'f1c_0089_boot' "$OUT/f1c-boot-0089.cmd" | grep -q 'initrd_high 0x81800000'; then
	echo "FAIL 0089 still relocates initramfs into the FDT window"
	exit 1
fi
grep -q 'bootz 0x80008000 - 0x80C00000' "$OUT/f1c-boot-0089.cmd"

# Deployed-style script image must contain the same boot line.
python3 - <<'PY'
from pathlib import Path
scr = Path("/src/output/0089/f1c-boot-0089.scr").read_bytes()
text = scr[72:]
need = [
    b"setenv f1c_rdsize ${filesize}",
    b"bootz 0x80008000 0x81000000:${f1c_rdsize} 0x80C00000",
    b"initrd_high ffffffff",
    b"panic=0",
    b"rdinit=/init",
    b"0089 FAIL bootz returned",
]
for n in need:
    assert n in text, n
    print("scr", n.decode())
assert b"root=/dev/mmcblk0p2" not in text.split(b"f1c_0089_boot", 1)[1]
print("scr_0089_boot_line_ok")
PY

cpio -it < "$OUT/zcd-0089.cpio" > "$OUT/initramfs.list"
grep -qx 'init' "$OUT/initramfs.list"
grep -qx 'bin/busybox' "$OUT/initramfs.list"
grep -qx 'usr/bin/zcd-menu.sh' "$OUT/initramfs.list"
grep -qx 'usr/diag/zcd-touch-choice' "$OUT/initramfs.list"
grep -qx 'usr/diag/zcd-uart-listen' "$OUT/initramfs.list"
grep -qx 'lib/libc.so.6' "$OUT/initramfs.list"
file "$OUT/initramfs/init" | grep -q 'statically linked'
file "$OUT/initramfs/init" | grep -q 'ARM'
test -x "$OUT/initramfs/init"
gzip -t "$OUT/zcd-0089.cpio.gz"

python3 - <<'PY'
from pathlib import Path
import zlib
raw = zlib.decompress(Path("/src/output/images/zImage").read_bytes()[27605:], 16 + zlib.MAX_WBITS)
assert b"Unpacking initramfs" in raw
assert b"rdinit=" in raw
cfg_start = raw.find(b"IKCFG_ST")
cfg_end = raw.find(b"IKCFG_ED")
import gzip
cfg = gzip.decompress(raw[cfg_start+8:cfg_end]).decode()
assert "CONFIG_BLK_DEV_INITRD=y" in cfg
assert "CONFIG_RD_GZIP=y" in cfg
print("kernel_external_gzip_initramfs yes")
gz = Path("/src/output/0089/zcd-0089.cpio.gz").read_bytes()
assert gz[:2] == b"\x1f\x8b"
print("initramfs_gzip yes", len(gz))
# In-place initrd stays clear of decompressor relocation and relocated FDT.
initrd_start = 0x81000000
initrd_end = initrd_start + len(gz)
decomp_end = 0x80d162d0
fdt_reloc = 0x817fa000
cma = 0x82400000
assert initrd_start >= decomp_end
assert initrd_end < fdt_reloc
assert initrd_end < cma
print(f"inplace_initrd 0x{initrd_start:08x}-0x{initrd_end:08x}")
print("ADDRESS_0089_OK")
PY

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
mkdir -p "$OUT/workflow-mnt"
mount "$LOOP" "$OUT/workflow-mnt"
grep -q '0089 workflow result' "$OUT/workflow-mnt/result.txt"
umount "$OUT/workflow-mnt"

UNPACKED=$(awk '/unpacked_bytes/ {print $2}' "$OUT/memory.txt")
test "$UNPACKED" -lt $((20 * 1024 * 1024))
echo "PASS host_0089_ram unpacked=$UNPACKED"

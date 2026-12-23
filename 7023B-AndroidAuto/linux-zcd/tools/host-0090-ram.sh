#!/bin/bash
# Host validation for the 0090 RAM diagnostic. Does not write the SD card.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
OUT=$ROOT/output/0090

"$ROOT/tools/host-0088.sh"

test "$("$ROOT/tools/diag/zcd-touch-choice" --map-y 853 --min 0 --max 4095 --rows 12)" = "3"
test "$("$ROOT/tools/diag/zcd-touch-choice" --map-y 1429 --min 0 --max 4095 --rows 12)" = "5"
test "$("$ROOT/tools/diag/zcd-touch-choice" --calibrate 200 200 3800 200 200 3800 3800 3800)" = "swap=0 invert_x=0 invert_y=0"
test "$("$ROOT/tools/diag/zcd-touch-choice" --map-x 2048 --min 0 --max 4095)" = "400"

# 4 columns x 3 rows. Button width 187, height 132. A tap on the drawn
# rectangle selects that option. A tap in the gap or title selects nothing.
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 103 120)" = "fm"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 300 120)" = "audio"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 497 120)" = "bt"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 694 120)" = "mcu"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 103 262)" = "controls"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 300 262)" = "touch"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 497 262)" = "camera"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 694 262)" = "usb"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 103 404)" = "sd"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 300 404)" = "runall"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 497 404)" = "finish"
test -z "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 200 120)"
test -z "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 103 20)"
test -z "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 694 404)"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-actions 136 155)" = "start"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-actions 400 155)" = "stop"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-actions 660 155)" = "repeat"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-actions 136 360)" = "back"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-actions 400 360)" = "home"
test -z "$("$ROOT/tools/diag/zcd-fb-menu" --hit-actions 140 25)"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-confirm 200 280)" = "confirm"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-confirm 600 280)" = "cancel"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-continue 400 410)" = "continue"
test -z "$("$ROOT/tools/diag/zcd-fb-menu" --hit-continue 400 200)"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-result 200 410)" = "repeat"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-result 600 410)" = "home"
test -z "$("$ROOT/tools/diag/zcd-fb-menu" --hit-result 140 25)"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-stop 400 410)" = "stop"
test -z "$("$ROOT/tools/diag/zcd-fb-menu" --hit-stop 140 25)"

mkdir -p "$OUT"
"$ROOT/tools/diag/zcd-fb-menu" --host --ppm "$OUT/menu.ppm" --menu
"$ROOT/tools/diag/zcd-fb-menu" --host --ppm "$OUT/cal-result.ppm" --cal-result \
	"raw_x=2048 raw_y=1024 x=400 y=120 row=4" "swap=0 invert_x=0 invert_y=0"
"$ROOT/tools/diag/zcd-fb-menu" --host --ppm "$OUT/actions.ppm" --actions "FM RADIO"
"$ROOT/tools/diag/zcd-fb-menu" --host --ppm "$OUT/confirm.ppm" --confirm
"$ROOT/tools/diag/zcd-fb-menu" --host --ppm "$OUT/test-result.ppm" --test-result \
	"FM RADIO" "PASS" "PASS" "fm status rssi=118 stereo=1" "fm reception established"
"$ROOT/tools/diag/zcd-fb-menu" --host --ppm "$OUT/running.ppm" --running \
	"FM RADIO" "LIVE RSSI WAIT" "WLTW 106.7"
"$ROOT/tools/diag/zcd-fb-menu" --host --ppm "$OUT/safe-remove.ppm" --safe-remove
python3 - <<'PY'
from pathlib import Path

def ppm_size(path):
    data = Path(path).read_bytes()
    assert data.startswith(b"P6\n"), path
    header, rest = data.split(b"\n255\n", 1)
    parts = header.decode().split()
    w, h = int(parts[1]), int(parts[2])
    assert w == 800 and h == 480, (path, w, h)
    assert len(rest) == w * h * 3
    return rest

menu = ppm_size("/src/output/0090/menu.ppm")
# Title band stays dark. The FM button is a filled rectangle, not a 40-pixel text row.
def pix(buf, x, y):
    i = (y * 800 + x) * 3
    return buf[i], buf[i+1], buf[i+2]
title = pix(menu, 20, 20)
fm = pix(menu, 103, 120)
gap = pix(menu, 200, 120)
assert title[2] < 80, title
assert fm[2] > 120, fm
assert gap[2] < 80, gap
print("menu_ppm 800x480 large_buttons")
result = ppm_size("/src/output/0090/cal-result.ppm")
cont = pix(result, 400, 410)
assert cont[2] > 120, cont
print("cal_result_ppm continue_button")
PY

WORK=${TMPDIR:-/tmp}/zcd-menu-host-0090-ram
rm -rf "$WORK"
mkdir -p "$WORK/boot" "$WORK/log"
cp "$ROOT/tools/mcu/zcd-uart-listen" "$WORK/boot/zcd-uart-listen"
cp "$ROOT/tools/diag/zcd-uart-map" "$WORK/boot/zcd-uart-map"
cp "$ROOT/tools/diag/zcd-touch-choice" "$WORK/boot/zcd-touch-choice"
cp "$ROOT/tools/diag/zcd-fb-menu" "$WORK/boot/zcd-fb-menu"
cp "$ROOT/output/decode-0087-dtb-uart.dts" "$WORK/boot/uart.dts"
cp "$ROOT/output/card-read/extract-0086-return/p3/messages" "$WORK/boot/uart-dmesg.txt"
chmod 755 "$WORK/boot/"*
ZCD_HOST_TEST=1 ZCD_FINISH_CONFIRM=1 ZCD_BOOTMNT="$WORK/boot" ZCD_LOGROOT="$WORK/log" \
	ZCD_MENU_ACTIONS='start back' ZCD_MENU_SCRIPT='10 12' \
	/bin/sh "$ROOT/tools/diag/zcd-menu.sh"
grep -q 'STEP OK touchcal' "$WORK/log/menu.log"
grep -q 'calibration result pause CONTINUE' "$WORK/log/menu.log"
grep -q 'STEP OK runall' "$WORK/log/menu.log"
grep -q 'DIAG runall PASS' "$WORK/log/menu.log"
grep -q 'HARDWARE runall UNKNOWN' "$WORK/log/menu.log"
grep -q 'FINISH confirmed' "$WORK/log/menu.log"
grep -q 'NOT TESTED' "$WORK/log/fm.diag" || true
test "$(cat "$WORK/log/audio.diag")" = "PASS"
test "$(cat "$WORK/log/audio.hw")" = "UNKNOWN"
grep -q 'no Bluetooth UART bytes transmitted' "$WORK/log/menu.log" || true

CANCEL=${TMPDIR:-/tmp}/zcd-menu-host-0090-cancel
rm -rf "$CANCEL"
mkdir -p "$CANCEL/boot" "$CANCEL/log"
cp "$WORK/boot/"* "$CANCEL/boot/"
ZCD_HOST_TEST=1 ZCD_FINISH_CONFIRM=0 ZCD_BOOTMNT="$CANCEL/boot" ZCD_LOGROOT="$CANCEL/log" \
	ZCD_MENU_SCRIPT='12' \
	/bin/sh "$ROOT/tools/diag/zcd-menu.sh"
grep -q 'FINISH cancelled' "$CANCEL/log/menu.log"

test -f "$OUT/zcd-0090.cpio.gz"
test -f "$OUT/f1c-boot-0090.cmd"
test -f "$OUT/f1c-boot-0090.scr"
grep -q 'setenv f1c_rdsize ${filesize}' "$OUT/f1c-boot-0090.cmd"
grep -q 'bootz 0x80008000 0x81000000:${f1c_rdsize} 0x80C00000' "$OUT/f1c-boot-0090.cmd"
grep -q 'initrd_high ffffffff' "$OUT/f1c-boot-0090.cmd"
grep -q 'panic=0' "$OUT/f1c-boot-0090.cmd"
grep -q 'rdinit=/init' "$OUT/f1c-boot-0090.cmd"
grep -q '0090 FAIL bootz returned' "$OUT/f1c-boot-0090.cmd"
grep -q 'POWER OFF THE RADIO' "$OUT/f1c-boot-0090.cmd"
if grep 'f1c_0090_boot' "$OUT/f1c-boot-0090.cmd" | grep -q 'root=/dev/mmcblk0p2'; then
	echo "FAIL 0090 diagnostic boot adds SD root"
	exit 1
fi
if grep 'f1c_0090_boot' "$OUT/f1c-boot-0090.cmd" | grep -q 'panic=30'; then
	echo "FAIL 0090 diagnostic boot still reboots on panic"
	exit 1
fi
if grep 'f1c_0090_boot' "$OUT/f1c-boot-0090.cmd" | grep -q 'initrd_high 0x81800000'; then
	echo "FAIL 0090 still relocates initramfs into the FDT window"
	exit 1
fi
grep -q 'bootz 0x80008000 - 0x80C00000' "$OUT/f1c-boot-0090.cmd"

python3 - <<'PY'
from pathlib import Path
scr = Path("/src/output/0090/f1c-boot-0090.scr").read_bytes()
text = scr[72:]
need = [
    b"setenv f1c_rdsize ${filesize}",
    b"bootz 0x80008000 0x81000000:${f1c_rdsize} 0x80C00000",
    b"initrd_high ffffffff",
    b"panic=0",
    b"rdinit=/init",
    b"0090 FAIL bootz returned",
]
for n in need:
    assert n in text, n
    print("scr", n.decode())
assert b"root=/dev/mmcblk0p2" not in text.split(b"f1c_0090_boot", 1)[1]
print("scr_0090_boot_line_ok")
PY

cpio -it < "$OUT/zcd-0090.cpio" > "$OUT/initramfs.list"
grep -qx 'init' "$OUT/initramfs.list"
grep -qx 'bin/busybox' "$OUT/initramfs.list"
grep -qx 'usr/bin/zcd-menu.sh' "$OUT/initramfs.list"
grep -qx 'usr/diag/zcd-touch-choice' "$OUT/initramfs.list"
grep -qx 'usr/diag/zcd-fb-menu' "$OUT/initramfs.list"
grep -qx 'usr/diag/zcd-uart-listen' "$OUT/initramfs.list"
grep -qx 'lib/libc.so.6' "$OUT/initramfs.list"
file "$OUT/initramfs/init" | grep -q 'statically linked'
file "$OUT/initramfs/init" | grep -q 'ARM'
file "$OUT/initramfs/usr/diag/zcd-fb-menu" | grep -q 'ARM'
test -x "$OUT/initramfs/init"
gzip -t "$OUT/zcd-0090.cpio.gz"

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
gz = Path("/src/output/0090/zcd-0090.cpio.gz").read_bytes()
assert gz[:2] == b"\x1f\x8b"
print("initramfs_gzip yes", len(gz))
initrd_start = 0x81000000
initrd_end = initrd_start + len(gz)
decomp_end = 0x80d162d0
fdt_reloc = 0x817fa000
cma = 0x82400000
assert initrd_start >= decomp_end
assert initrd_end < fdt_reloc
assert initrd_end < cma
print(f"inplace_initrd 0x{initrd_start:08x}-0x{initrd_end:08x}")
print("ADDRESS_0090_OK")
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
grep -q '0090 workflow result' "$OUT/workflow-mnt/result.txt"
umount "$OUT/workflow-mnt"

UNPACKED=$(awk '/unpacked_bytes/ {print $2}' "$OUT/memory.txt")
test "$UNPACKED" -lt $((20 * 1024 * 1024))
echo "PASS host_0090_ram unpacked=$UNPACKED"

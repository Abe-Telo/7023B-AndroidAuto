#!/bin/sh
# Host validation for 0088 offline pieces. Does not write the SD card.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
make -C "$ROOT/tools/ram" test
make -C "$ROOT/tools/mcu" clean all
make -C "$ROOT/tools/diag" all
"$ROOT/tools/ram/zcd-ram-finish" --host-test | grep -q 'SAFE TO REMOVE SD CARD'
"$ROOT/tools/ram/zcd-ram-finish" --host-test | grep -q 'lazy unmount is not used'
"$ROOT/tools/ram/zcd-ram-finish" --host-test --simulate-fail | grep -q 'FAIL umount /oldroot errno=16'
"$ROOT/tools/ram/zcd-ram-finish" --host-test --simulate-fail | grep -q 'DO NOT REMOVE THE SD CARD'
if "$ROOT/tools/ram/zcd-ram-finish" --host-test --simulate-fail | grep -q 'SAFE TO REMOVE SD CARD'; then
	echo "FAIL failed detach still said safe to remove"
	exit 1
fi
if grep -q 'MNT_DETACH' "$ROOT/tools/ram/zcd-ram-finish.c"; then
	echo "FAIL ram finish uses lazy detach"
	exit 1
fi
if grep -q 'umount -l' "$ROOT/tools/ram/zcd-ram-finish.c"; then
	echo "FAIL ram finish uses lazy umount"
	exit 1
fi
grep -q 'pivot_root' "$ROOT/tools/ram/zcd-ram-finish.c"
if grep -q 'switch_root(' "$ROOT/tools/ram/zcd-ram-finish.c"; then
	echo "FAIL helper calls switch_root"
	exit 1
fi
# 0087 mapping treated raw Y as 0..479, so 853 and 1429 both became FINISH.
test "$("$ROOT/tools/diag/zcd-touch-choice" --map-y 853 --min 0 --max 4095 --rows 10)" = "3"
test "$("$ROOT/tools/diag/zcd-touch-choice" --map-y 1429 --min 0 --max 4095 --rows 10)" = "4"
test "$("$ROOT/tools/diag/zcd-touch-choice" --map-y 200 --min 0 --max 4095 --rows 10)" = "1"
test "$("$ROOT/tools/diag/zcd-touch-choice" --map-y 4000 --min 0 --max 4095 --rows 10)" = "10"
if "$ROOT/tools/mcu/zcd-uart-listen" --transmit; then
	echo "FAIL listen helper accepted transmit"
	exit 1
fi
WORK=${TMPDIR:-/tmp}/zcd-menu-host-0088
rm -rf "$WORK"
mkdir -p "$WORK/boot" "$WORK/log"
cp "$ROOT/tools/mcu/zcd-uart-listen" "$WORK/boot/zcd-uart-listen"
cp "$ROOT/tools/diag/zcd-uart-map" "$WORK/boot/zcd-uart-map"
cp "$ROOT/output/decode-0087-dtb-uart.dts" "$WORK/boot/uart.dts"
cp "$ROOT/output/card-read/extract-0086-return/p3/messages" "$WORK/boot/uart-dmesg.txt"
cp "$ROOT/output/card-read/extract-0081/uart2-raw.bin" "$WORK/boot/uart2-sample.bin"
chmod 755 "$WORK/boot/zcd-uart-listen" "$WORK/boot/zcd-uart-map"
ZCD_HOST_TEST=1 ZCD_FINISH_CONFIRM=1 ZCD_BOOTMNT="$WORK/boot" ZCD_LOGROOT="$WORK/log" \
	ZCD_MENU_ACTIONS='start repeat back' \
	/bin/sh "$ROOT/tools/diag/zcd-menu.sh"
grep -q 'STEP OK fm' "$WORK/log/menu.log"
grep -q 'STEP OK audio' "$WORK/log/menu.log"
grep -q 'STEP OK bt' "$WORK/log/menu.log"
grep -q 'STEP OK mcu' "$WORK/log/menu.log"
grep -q 'STEP OK controls' "$WORK/log/menu.log"
grep -q 'STEP OK touch' "$WORK/log/menu.log"
grep -q 'STEP OK camera' "$WORK/log/menu.log"
grep -q 'STEP OK usb' "$WORK/log/menu.log"
grep -q 'STEP OK sd' "$WORK/log/menu.log"
grep -q 'RESULT bluetooth LISTEN' "$WORK/log/menu.log"
grep -q 'no Bluetooth UART bytes transmitted' "$WORK/log/menu.log"
grep -q 'no MCU UART bytes transmitted' "$WORK/log/menu.log"
grep -q 'SAFE TO REMOVE only after RAM detach' "$WORK/log/menu.log"
test -f "$WORK/log/fm-result.txt"
test -f "$WORK/log/bluetooth-result.txt"
test -f "$WORK/log/mcu-result.txt"
echo "PASS host_0088"

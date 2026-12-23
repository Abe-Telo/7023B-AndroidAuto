#!/bin/sh
# Host validation for 0087 offline pieces. Does not write the SD card.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
make -C "$ROOT/tools/ram" test
make -C "$ROOT/tools/mcu" all
make -C "$ROOT/tools/diag" all
"$ROOT/tools/ram/zcd-ram-finish" --host-test | grep -q 'SAFE TO REMOVE SD CARD'
"$ROOT/tools/ram/zcd-ram-finish" --host-test | grep -q 'card-removal detection uses mmcblk0'
"$ROOT/tools/ram/zcd-ram-finish" --host-test --simulate-removed | grep -q 'CARD REMOVED'
"$ROOT/tools/ram/zcd-ram-finish" --host-test --simulate-fail | grep -q 'DO NOT REMOVE THE SD CARD'
if "$ROOT/tools/mcu/zcd-uart-listen" --transmit; then
	echo "FAIL listen helper accepted transmit"
	exit 1
fi
if "$ROOT/tools/mcu/zcd-uart-listen" --listen-both --seconds 1 >/tmp/zcd-listen-both.out 2>/tmp/zcd-listen-both.err; then
	echo "listen-both opened host UART devices"
else
	grep -q 'open read-only failed' /tmp/zcd-listen-both.err
fi
"$ROOT/tools/mcu/zcd-uart-listen" --file "$ROOT/output/card-read/extract-0081/uart2-raw.bin" | grep -q '55AA 0'
"$ROOT/tools/mcu/zcd-uart-listen" --file "$ROOT/output/card-read/extract-0081/uart2-raw.bin" | grep -q 'E366 '
"$ROOT/tools/mcu/zcd-uart-listen" --file "$ROOT/output/card-read/extract-0081/uart2-raw.bin" | grep -q 'listen-only: no bytes transmitted'
WORK=${TMPDIR:-/tmp}/zcd-menu-host
rm -rf "$WORK"
mkdir -p "$WORK/boot" "$WORK/log"
cp "$ROOT/tools/mcu/zcd-uart-listen" "$WORK/boot/zcd-uart-listen"
cp "$ROOT/output/card-read/extract-0081/uart2-raw.bin" "$WORK/boot/uart2-sample.bin"
ZCD_HOST_TEST=1 ZCD_BOOTMNT="$WORK/boot" ZCD_LOGROOT="$WORK/log" \
	/bin/sh "$ROOT/tools/diag/zcd-menu.sh"
grep -q 'STEP OK fm' "$WORK/log/menu.log"
grep -q 'STEP OK bt' "$WORK/log/menu.log"
grep -q 'STEP OK audio' "$WORK/log/menu.log"
grep -q 'STEP OK controls' "$WORK/log/menu.log"
grep -q 'STEP OK touch' "$WORK/log/menu.log"
grep -q 'STEP OK camera' "$WORK/log/menu.log"
grep -q 'STEP OK usb-mcu' "$WORK/log/menu.log"
grep -q 'no Bluetooth UART bytes transmitted' "$WORK/log/menu.log"
grep -q 'no MCU UART bytes transmitted' "$WORK/log/menu.log"
grep -q 'SAFE TO REMOVE only after RAM detach' "$WORK/log/menu.log"
echo "PASS host_0087"

#!/bin/sh
# Host validation for 0087 offline pieces. Does not write the SD card.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
make -C "$ROOT/tools/ram" test
make -C "$ROOT/tools/mcu" clean all
make -C "$ROOT/tools/diag" all
"$ROOT/tools/ram/zcd-ram-finish" --host-test | grep -q 'SAFE TO REMOVE SD CARD'
"$ROOT/tools/ram/zcd-ram-finish" --host-test | grep -q 'card-removal detection uses mmcblk0'
"$ROOT/tools/ram/zcd-ram-finish" --host-test | grep -q 'touchscreen remains available after verified detach'
"$ROOT/tools/ram/zcd-ram-finish" --host-test | grep -q 'factory reboot uses the kernel restart syscall'
"$ROOT/tools/ram/zcd-ram-finish" --host-test | grep -q 'lazy unmount is not used'
"$ROOT/tools/ram/zcd-ram-finish" --host-test | grep -q 'diagnostic results flushed to RAM'
if grep -q 'MNT_DETACH' "$ROOT/tools/ram/zcd-ram-finish.c"; then
	echo "FAIL ram finish uses lazy detach"
	exit 1
fi
if grep -q 'umount -l' "$ROOT/tools/ram/zcd-ram-finish.c"; then
	echo "FAIL ram finish uses lazy umount"
	exit 1
fi
"$ROOT/tools/ram/zcd-ram-finish" --host-test --simulate-removed | grep -q 'CARD REMOVED'
"$ROOT/tools/ram/zcd-ram-finish" --host-test --simulate-fail | grep -q 'DO NOT REMOVE THE SD CARD'
if "$ROOT/tools/mcu/zcd-uart-listen" --transmit; then
	echo "FAIL listen helper accepted transmit"
	exit 1
fi
if "$ROOT/tools/diag/zcd-uart-map" --transmit; then
	echo "FAIL uart map accepted transmit"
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
"$ROOT/tools/diag/zcd-uart-map" --host-test \
	--dts "$ROOT/output/decode-0087-dtb-uart.dts" \
	--dmesg "$ROOT/output/card-read/extract-0086-return/p3/messages" \
	--pe-cfg0 0x37707755 --pe-cfg1 0x00047663 | tee /tmp/zcd-uart-map.out
grep -q 'dts serial0 UART1 OK' /tmp/zcd-uart-map.out
grep -q 'dts serial1 UART0 OK' /tmp/zcd-uart-map.out
grep -q 'dts serial2 UART2 OK' /tmp/zcd-uart-map.out
grep -q 'dts UART1 disabled OK' /tmp/zcd-uart-map.out
grep -q 'dmesg UART0 ttyS1 MMIO 0x01C25000' /tmp/zcd-uart-map.out
grep -q 'dmesg UART2 ttyS2 MMIO 0x01C25800' /tmp/zcd-uart-map.out
grep -q 'ttyS0 UART1 not registered' /tmp/zcd-uart-map.out
grep -q 'pinmux PE0 mux=5 expect=5 UART0 MATCH' /tmp/zcd-uart-map.out
grep -q 'pinmux PE7 mux=3 expect=3 UART2 MATCH' /tmp/zcd-uart-map.out
grep -q 'pinmux PE8 mux=3 expect=3 UART2 MATCH' /tmp/zcd-uart-map.out
grep -q 'expected 115200 divisor 54' /tmp/zcd-uart-map.out
grep -q 'listen-only: no UART bytes transmitted' /tmp/zcd-uart-map.out
WORK=${TMPDIR:-/tmp}/zcd-menu-host
rm -rf "$WORK"
mkdir -p "$WORK/boot" "$WORK/log"
cp "$ROOT/tools/mcu/zcd-uart-listen" "$WORK/boot/zcd-uart-listen"
cp "$ROOT/tools/diag/zcd-uart-map" "$WORK/boot/zcd-uart-map"
cp "$ROOT/output/decode-0087-dtb-uart.dts" "$WORK/boot/uart.dts"
cp "$ROOT/output/card-read/extract-0086-return/p3/messages" "$WORK/boot/uart-dmesg.txt"
cp "$ROOT/output/card-read/extract-0081/uart2-raw.bin" "$WORK/boot/uart2-sample.bin"
chmod 755 "$WORK/boot/zcd-uart-listen" "$WORK/boot/zcd-uart-map"
ZCD_HOST_TEST=1 ZCD_BOOTMNT="$WORK/boot" ZCD_LOGROOT="$WORK/log" \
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
grep -q 'RESULT fm FUNCTIONAL' "$WORK/log/menu.log"
grep -q 'RESULT bluetooth LISTEN' "$WORK/log/menu.log"
grep -q 'BACK bt' "$WORK/log/menu.log"
grep -c 'MENU BLUETOOTH START' "$WORK/log/menu.log" | grep -q '^2$'
grep -q 'E366 ' "$WORK/log/menu.log"
grep -q 'RESULT mcu LISTEN' "$WORK/log/menu.log"
grep -q 'RESULT sd OBSERVE' "$WORK/log/menu.log"
grep -q 'FM station selection other than 106.7 is UNVERIFIED' "$WORK/log/menu.log"
grep -q 'Bluetooth discovery transmit is UNSUPPORTED' "$WORK/log/menu.log"
grep -q 'BT WINDOW search' "$WORK/log/menu.log"
grep -q 'BT WINDOW connect' "$WORK/log/menu.log"
grep -q 'BT WINDOW play' "$WORK/log/menu.log"
grep -q 'BT WINDOW pause' "$WORK/log/menu.log"
grep -q 'BT WINDOW disconnect' "$WORK/log/menu.log"
ZCD_HOST_TEST=1 ZCD_BOOTMNT="$WORK/boot" ZCD_LOGROOT="$WORK/log-stop" \
	ZCD_MENU_SCRIPT='1 10' ZCD_MENU_ACTIONS='start stop back' \
	/bin/sh "$ROOT/tools/diag/zcd-menu.sh"
grep -q 'STOP fm' "$WORK/log-stop/menu.log"
grep -q 'BACK fm' "$WORK/log-stop/menu.log"
grep -q 'no Bluetooth UART bytes transmitted' "$WORK/log/menu.log"
grep -q 'no MCU UART bytes transmitted' "$WORK/log/menu.log"
grep -q 'SAFE TO REMOVE only after RAM detach' "$WORK/log/menu.log"
test -f "$WORK/log/fm-result.txt"
test -f "$WORK/log/audio-result.txt"
test -f "$WORK/log/bluetooth-result.txt"
test -f "$WORK/log/mcu-result.txt"
test -f "$WORK/log/controls-result.txt"
test -f "$WORK/log/touch-result.txt"
test -f "$WORK/log/camera-result.txt"
test -f "$WORK/log/usb-result.txt"
test -f "$WORK/log/sd-result.txt"
test -f "$WORK/log/test-classes.txt"
grep -q 'BLUETOOTH LISTEN' "$WORK/log/test-classes.txt"
grep -q 'FINISH RAM detach' "$WORK/log/test-classes.txt"
echo "PASS host_0087"

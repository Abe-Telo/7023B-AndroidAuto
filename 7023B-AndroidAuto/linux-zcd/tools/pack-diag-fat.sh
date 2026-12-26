#!/bin/sh
# Stage FAT-updatable diagnostic files. Does not write the SD card.
set -eu
HERE=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
OUT="$HERE/output/diag-fat"
mkdir -p "$OUT"
sed 's/\r$//' "$HERE/rootfs-overlay/etc/zcd-tests.conf" > "$OUT/zcd-tests.conf"
# Keep the full FAT runner. Do not replace it with the p2 launcher.
if [ ! -s "$OUT/zcd-runner.sh" ]; then
	echo "missing $OUT/zcd-runner.sh" >&2
	exit 1
fi
tmp=$(mktemp)
sed 's/\r$//' "$OUT/zcd-runner.sh" > "$tmp"
mv "$tmp" "$OUT/zcd-runner.sh"
sed 's/\r$//' "$HERE/tools/diag/zcd-menu.sh" > "$OUT/zcd-menu.sh"
sed 's/\r$//' "$HERE/rootfs-overlay/usr/bin/usb-observe" > "$OUT/usb-observe"
sed 's/\r$//' "$HERE/rootfs-overlay/usr/bin/zcd-hw-observe" > "$OUT/zcd-hw-observe"
sed 's/\r$//' "$HERE/rootfs-overlay/usr/bin/zcd-aux" > "$OUT/zcd-aux"
sed 's/\r$//' "$HERE/rootfs-overlay/usr/bin/zcd-fm-plan" > "$OUT/zcd-fm-plan"
sed 's/\r$//' "$HERE/rootfs-overlay/usr/bin/zcd-fm-identify.sh" > "$OUT/zcd-fm-identify.sh"
sed 's/\r$//' "$HERE/rootfs-overlay/usr/bin/zcd-audio-test.sh" > "$OUT/zcd-audio-test.sh"
sed 's/\r$//' "$HERE/rootfs-overlay/usr/bin/zcd-fm-test.sh" > "$OUT/zcd-fm-test.sh"
if [ -f "$HERE/tools/mcu/zcd-mcu-parse.arm" ]; then
	cp "$HERE/tools/mcu/zcd-mcu-parse.arm" "$OUT/zcd-mcu-parse"
fi
if [ -f "$HERE/tools/mcu/zcd-uart-listen.arm" ]; then
	cp "$HERE/tools/mcu/zcd-uart-listen.arm" "$OUT/zcd-uart-listen"
fi
if [ -f "$HERE/tools/diag/zcd-uart-map.arm" ]; then
	cp "$HERE/tools/diag/zcd-uart-map.arm" "$OUT/zcd-uart-map"
fi
if [ -f "$HERE/tools/diag/zcd-touch-choice.arm" ]; then
	cp "$HERE/tools/diag/zcd-touch-choice.arm" "$OUT/zcd-touch-choice"
fi
if [ -f "$HERE/tools/audio/zcd-aux.arm" ]; then
	cp "$HERE/tools/audio/zcd-aux.arm" "$OUT/zcd-aux.bin"
fi
if [ -f "$HERE/tools/fm/zcd-fm.arm" ]; then
	cp "$HERE/tools/fm/zcd-fm.arm" "$OUT/zcd-fm.bin"
fi
if [ -f "$HERE/tools/ram/zcd-ram-finish.arm" ]; then
	cp "$HERE/tools/ram/zcd-ram-finish.arm" "$OUT/zcd-ram-finish.bin"
fi
if [ -f "$HERE/tools/ram/zcd-ram-init.arm" ]; then
	cp "$HERE/tools/ram/zcd-ram-init.arm" "$OUT/zcd-ram-init.bin"
fi
chmod 0755 "$OUT/usb-observe" "$OUT/zcd-hw-observe" "$OUT/zcd-runner.sh" \
	"$OUT/zcd-menu.sh" "$OUT/zcd-aux" "$OUT/zcd-fm-plan" "$OUT/zcd-fm-identify.sh" \
	"$OUT/zcd-audio-test.sh" "$OUT/zcd-fm-test.sh" 2>/dev/null || true
chmod 0755 "$OUT/zcd-mcu-parse" "$OUT/zcd-uart-listen" "$OUT/zcd-uart-map" \
	"$OUT/zcd-touch-choice" "$OUT/zcd-aux.bin" "$OUT/zcd-fm.bin" \
	"$OUT/zcd-ram-finish.bin" "$OUT/zcd-ram-init.bin" 2>/dev/null || true
if [ -f "$HERE/rootfs-overlay/usr/share/sounds/zcd-tone-low.wav" ]; then
	cp "$HERE/rootfs-overlay/usr/share/sounds/zcd-tone-low.wav" "$OUT/zcd-tone-low.wav"
fi
echo "staged $OUT"
ls -l "$OUT"

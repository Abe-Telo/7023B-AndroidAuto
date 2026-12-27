#!/bin/sh
# Host-side diagnostic flow test. Does not write the SD card and does not
# transmit UART bytes.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
WORK=${TMPDIR:-/tmp}/zcd-diag-flow
rm -rf "$WORK"
mkdir -p "$WORK/boot" "$WORK/log" "$WORK/bin"
cp "$ROOT/output/diag-fat/zcd-runner.sh" "$WORK/boot/zcd-runner.sh"
cp "$ROOT/rootfs-overlay/etc/zcd-tests.conf" "$WORK/boot/zcd-tests.conf"
cp "$ROOT/rootfs-overlay/usr/bin/usb-observe" "$WORK/boot/usb-observe"
cp "$ROOT/rootfs-overlay/usr/bin/zcd-aux" "$WORK/boot/zcd-aux"
cp "$ROOT/rootfs-overlay/usr/bin/zcd-fm-plan" "$WORK/boot/zcd-fm-plan"
cp "$ROOT/rootfs-overlay/usr/bin/zcd-fm-identify.sh" "$WORK/boot/zcd-fm-identify.sh"
cp "$ROOT/rootfs-overlay/usr/bin/zcd-audio-test.sh" "$WORK/boot/zcd-audio-test.sh"
cp "$ROOT/rootfs-overlay/usr/bin/zcd-fm-test.sh" "$WORK/boot/zcd-fm-test.sh"
cp "$ROOT/tools/audio/zcd-aux" "$WORK/boot/zcd-aux.bin"
cp "$ROOT/tools/fm/zcd-fm" "$WORK/boot/zcd-fm.bin"
make -C "$ROOT/tools/ram" all
cp "$ROOT/tools/ram/zcd-ram-finish" "$WORK/boot/zcd-ram-finish.bin"
cp "$ROOT/rootfs-overlay/usr/share/sounds/zcd-tone-low.wav" "$WORK/boot/zcd-tone-low.wav"
cp "$ROOT/rootfs-overlay/etc/init.d/S47board-probe" "$WORK/launcher"
# Keep a fake previous 0081 log in the host log root's parent sense by
# checking the runner does not require deleting /var/log files.
printf 'old-0081\n' > "$WORK/old-board-probe.log"

# Missing parser and a failing helper must not stop later steps.
cat > "$WORK/boot/usb-observe" <<'EOF'
#!/bin/sh
echo "usb observe forced failure"
exit 7
EOF
chmod 755 "$WORK/boot/zcd-runner.sh" "$WORK/boot/usb-observe" "$WORK/launcher" \
	"$WORK/boot/zcd-aux.bin" "$WORK/boot/zcd-fm.bin" "$WORK/boot/zcd-audio-test.sh" \
	"$WORK/boot/zcd-fm-test.sh" "$WORK/boot/zcd-fm-identify.sh" \
	"$WORK/boot/zcd-ram-finish.bin"

# Syntax
sh -n "$WORK/launcher"
sh -n "$WORK/boot/zcd-runner.sh"
sh -n "$ROOT/rootfs-overlay/usr/bin/usb-observe"
sh -n "$ROOT/rootfs-overlay/usr/bin/zcd-hw-observe"
sh -n "$ROOT/rootfs-overlay/usr/bin/zcd-aux"
sh -n "$ROOT/rootfs-overlay/usr/bin/zcd-fm-plan"
sh -n "$ROOT/rootfs-overlay/usr/bin/zcd-fm-identify.sh"
sh -n "$ROOT/rootfs-overlay/usr/bin/zcd-audio-test.sh"
sh -n "$ROOT/rootfs-overlay/usr/bin/zcd-fm-test.sh"
sh -n "$ROOT/rootfs-overlay/etc/init.d/S00ostree"
sh -n "$ROOT/rootfs-overlay/usr/bin/bt"
sh -n "$ROOT/rootfs-overlay/usr/bin/wifi"
sh -n "$ROOT/rootfs-overlay/etc/init.d/S48lehu"
sh -n "$ROOT/rootfs-overlay/etc/init.d/S41audio"
sh -n "$ROOT/rootfs-overlay/etc/init.d/S43wifi"

# Launcher refuses to invent a runner when FAT is absent. Host test only
# checks syntax and the diagnostic-image guard.
if grep -q 'zcd-runner.sh' "$WORK/launcher" && grep -q 'ZCD7106-20261222-0086' "$WORK/launcher"; then
	echo "PASS launcher_revision"
else
	echo "FAIL launcher_revision"
	exit 1
fi

ZCD_HOST_TEST=1 ZCD_FAST=1 ZCD_BOOTMNT="$WORK/boot" ZCD_LOGROOT="$WORK/log" \
	/bin/sh "$WORK/boot/zcd-runner.sh" start

test -f "$WORK/log/STARTED"
test -f "$WORK/log/DONE"
test -f "$WORK/log/diag-report.txt"
grep -q 'ZCD7106-20261222-0086' "$WORK/log/STARTED"
grep -q 'DIAG DONE ZCD7106-20261222-0086' "$WORK/log/diag-report.txt"
grep -q 'STEP FAIL usb' "$WORK/log/step-results.log"
grep -q 'STEP OK wait' "$WORK/log/step-results.log"
grep -q 'STEP OK fm' "$WORK/log/step-results.log"
grep -q 'audio restore mute requested' "$WORK/log/board-probe.log"
grep -q 'host-test FM listen' "$WORK/log/board-probe.log"
grep -q 'host-test factory FM analog' "$WORK/log/board-probe.log"
grep -q 'during FM listen' "$WORK/log/fm-commands.log"
grep -q 'WLTW 106.7' "$WORK/log/screen.log"
grep -q 'LISTEN' "$WORK/log/screen.log"
grep -q 'host-test status WLTW 106.7' "$WORK/log/fm-commands.log"
grep -q 'phase 1 standard approved factory init' "$WORK/log/fm-commands.log"
grep -q 'host-test FM listen gain 3' "$WORK/log/board-probe.log"
grep -q 'FM second listen skipped after standby' "$WORK/log/fm-commands.log"
if grep -q 'host-test FM listen gain 7' "$WORK/log/board-probe.log"; then
	echo "FAIL FM attempted a second listen after standby"
	exit 1
fi
if grep -q 'host-test tinyplay' "$WORK/log/board-probe.log"; then
	echo "FAIL 0086 replayed the 0084 tones"
	exit 1
fi
grep -q 'cabin sound: software cannot observe the speakers' "$WORK/log/diag-report.txt"
grep -q 'mmc throughput host-test' "$WORK/log/board-probe.log"
if grep -q 'STEP OK uart' "$WORK/log/step-results.log"; then
	echo "FAIL 0084 repeated UART observe"
	exit 1
fi
if grep -q 'STEP OK audio' "$WORK/log/step-results.log"; then
	echo "FAIL 0086 repeated the 0084 tone step"
	exit 1
fi
grep -q 'STEP OK mmc' "$WORK/log/step-results.log"
grep -q 'STEP OK mem' "$WORK/log/step-results.log"
grep -q 'STEP OK bt' "$WORK/log/step-results.log"
grep -q 'STEP OK report' "$WORK/log/step-results.log"
grep -q 'uart capture skipped' "$WORK/log/board-probe.log"
grep -q 'ram finish host-test' "$WORK/log/board-probe.log"
grep -q 'SAFE TO REMOVE only after RAM detach' "$WORK/log/board-probe.log"
grep -q 'switch_root is not used' "$WORK/log/board-probe.log"
grep -q 'old-0081' "$WORK/old-board-probe.log"
# The prepared list must still be the preserved observe list.
grep -q 'step wait Baseline idle capture' "$WORK/boot/zcd-tests.conf"
grep -q 'step report Write diagnostic report' "$WORK/boot/zcd-tests.conf"
if grep -q 'step buttons' "$WORK/boot/zcd-tests.conf"; then
	echo "FAIL test list changed"
	exit 1
fi
echo "PASS diagnostic_flow"
echo "all host diagnostic flow tests passed"

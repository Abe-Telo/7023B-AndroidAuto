#!/bin/bash
# Host validation for the 0105 RAM diagnostic. Does not write the SD card.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
BUILD=${ZCD_BUILD_OUTPUT:-$ROOT/output}
OUT=${ZCD_0103_OUT:-$BUILD/0107r4}
BUSYBOX=${ZCD_TEST_BUSYBOX:-$(command -v busybox || true)}

make -C "$ROOT/tools/ram" test
make -C "$ROOT/tools/mcu" clean all
make -C "$ROOT/tools/diag" all
make -C "$ROOT/tools/audio" all
"$ROOT/tools/audio/test_zcd_aux_proto"
python3 "$ROOT/tools/mcu/test_0102_mcu_tx.py"
python3 "$ROOT/tools/diag/test_0103_offline.py"

test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 103 120)" = "fm"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu-0103 100 100)" = "full"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu-0103 300 100)" = "audio"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu-0103 500 100)" = "bt"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu-0103 700 100)" = "phone"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu-0103 400 420)" = "camsteer"

test -f "$OUT/zcd-0103.cpio.gz"
test -f "$OUT/f1c-boot-0103.scr"
gzip -t "$OUT/zcd-0103.cpio.gz"
grep -q 'zcd-0103.sh' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'aux_run plan-media-factory' "$OUT/initramfs/usr/diag/zcd-audio-func.sh"
test "$(cat "$OUT/initramfs/etc/zcd-0103")" = ZCD7106-20270101-0107R4
test -x "$OUT/initramfs/usr/diag/zcd-gain-recover.sh" || test -f "$OUT/initramfs/usr/diag/zcd-gain-recover.sh"
grep -q 'restore-gain-keep' "$OUT/initramfs/usr/diag/zcd-audio-func.sh"
grep -q 'GAIN recover' "$OUT/initramfs/usr/diag/zcd-gain-recover.sh"
test -x "$OUT/initramfs/usr/diag/zcd-highlander"
test -f "$OUT/initramfs/usr/share/zcd/highlander.zrgb"
grep -q 'highlander ' "$OUT/initramfs/etc/zcd-0103-hashes"
grep -q -- '--latest --stream' "$OUT/initramfs/usr/diag/zcd-0103.sh"
grep -q -- '--stream /tmp/zcd-ui-tap' "$OUT/initramfs/usr/diag/zcd-ui.sh"
grep -q 'ZCD7106-20270101-0107R4' "$OUT/initramfs/usr/diag/zcd-ui.sh"
if grep -R -l 'ZCD7106-20261229-0107R1' "$OUT/initramfs/usr/diag" "$OUT/initramfs/usr/bin" "$OUT/initramfs/etc" >/dev/null 2>&1; then
	echo "FAIL leftover 0107R1 identifier in packaged files"
	exit 1
fi
if grep -R -l 'ZCD7106-20261230-0107R2' "$OUT/initramfs/usr/diag" "$OUT/initramfs/usr/bin" "$OUT/initramfs/etc" >/dev/null 2>&1; then
	echo "FAIL leftover 0107R2 identifier in packaged files"
	exit 1
fi
if grep -R -l 'ZCD7106-20261230-0107R3' "$OUT/initramfs/usr/diag" "$OUT/initramfs/usr/bin" "$OUT/initramfs/etc" >/dev/null 2>&1; then
	echo "FAIL leftover 0107R3 identifier in packaged files"
	exit 1
fi
grep -q 'zcd-highlander' "$OUT/initramfs/usr/diag/zcd-ui.sh"
grep -q 'start_prod_helpers' "$OUT/initramfs/usr/diag/zcd-ui.sh"
grep -q -- '--persist' "$OUT/initramfs/usr/diag/zcd-ui.sh"
test -x "$OUT/initramfs/usr/diag/zcd-panel-svc"
grep -q 'zcd-panel-svc' "$OUT/initramfs/usr/diag/zcd-ui.sh"
grep -q 'zcd-camera-preview.sh' "$OUT/initramfs/usr/diag/zcd-highlander"
grep -q 'prepare-fm-dac' "$OUT/initramfs/usr/diag/zcd-audio-func.sh"
grep -q 'gain-fgain' "$OUT/initramfs/usr/diag/zcd-audio-func.sh"
grep -q 'a_fgain' "$OUT/initramfs/usr/diag/zcd-0103.sh"
grep -q 'a_fgain' "$OUT/initramfs/usr/diag/zcd-fgain.sh"
test -f "$OUT/initramfs/usr/share/sounds/zcd-tone-fgain-2s.wav"
python3 -B "$ROOT/tools/diag/test_zcd_play.py"
test -x "$OUT/initramfs/usr/diag/zcd-mcu-svc"
test -x "$OUT/initramfs/usr/diag/zcd-aux.bin"
file "$OUT/initramfs/init" | grep -q ARM

if [ -z "$BUSYBOX" ]; then
	echo "FAIL set ZCD_TEST_BUSYBOX to a host BusyBox binary"
	exit 1
fi
mkdir -p "$OUT/package-tests"
python3 -B "$ROOT/tools/ui/test_packaged_learning.py" "$OUT/zcd-0103.cpio.gz" "$OUT/package-tests/learning"
python3 -B "$ROOT/tools/diag/test_0103_package.py" "$OUT/zcd-0103.cpio.gz" "$BUSYBOX" \
	"$OUT/package-tests" | tee "$OUT/package-tests/results.txt"
grep -q '^PACKAGE_TESTS passed=[0-9]* failed=0$' "$OUT/package-tests/results.txt"
echo PREDEPLOY_0103_OK

#!/bin/bash
# Host validation for the 0103 RAM diagnostic. Does not write the SD card.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
BUILD=${ZCD_BUILD_OUTPUT:-$ROOT/output}
OUT=${ZCD_0103_OUT:-$BUILD/0103}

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
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-heard-0103 140 200)" = "heard"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-ask-0103 140 200)" = "pass"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-guide-0103 80 400)" = "next"

test -f "$OUT/zcd-0103.cpio.gz"
test -f "$OUT/f1c-boot-0103.scr"
gzip -t "$OUT/zcd-0103.cpio.gz"
grep -q 'zcd-0103.sh' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'plan-media-factory' "$OUT/initramfs/usr/diag/zcd-0103.sh"
test -f "$OUT/initramfs/etc/zcd-0103"
test -x "$OUT/initramfs/usr/diag/zcd-mcu-svc"
test -x "$OUT/initramfs/usr/diag/zcd-aux.bin"
file "$OUT/initramfs/init" | grep -q ARM
echo PREDEPLOY_0103_OK

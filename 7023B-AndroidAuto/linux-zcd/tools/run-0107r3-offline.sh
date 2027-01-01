#!/bin/bash
# Offline 0107R3 rebuild. Does not write the SD card.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
export ZCD_BUILD_OUTPUT=${ZCD_BUILD_OUTPUT:-/work/f1c200s-linux-zcd/output}
export ZCD_0103_OUT=${ZCD_0103_OUT:-$ZCD_BUILD_OUTPUT/0107r4}
export ZCD_SPI=${ZCD_SPI:-/fw/original/spi-original.bin}
export ZCD_SPI_BACKUP=${ZCD_SPI_BACKUP:-/work/wt-gh-linux-da59/7023B-AndroidAuto/backups/spi-original.bin}
export ZCD_TEST_BUSYBOX=${ZCD_TEST_BUSYBOX:-/work/f1c200s-linux-zcd/output/0104/busybox-host/busybox}
cd "$ROOT"
# Preserve the previous 0107R3, 0107R2, 0107R1, 0107 and 0106 packages.
test -d "$ZCD_BUILD_OUTPUT/0107r3"
test -d "$ZCD_BUILD_OUTPUT/0107r2"
test -d "$ZCD_BUILD_OUTPUT/0107r1"
test -d "$ZCD_BUILD_OUTPUT/0107"
test "$ZCD_0103_OUT" != "$ZCD_BUILD_OUTPUT/0107r3"
test "$ZCD_0103_OUT" != "$ZCD_BUILD_OUTPUT/0107r3-deploy"
test "$ZCD_0103_OUT" != "$ZCD_BUILD_OUTPUT/0107r3-return"
bash "$ROOT/tools/run-0103-offline.sh"
python3 -B "$ROOT/tools/ui/test_0107r3.py"
sh "$ROOT/tools/projection/test-controller.sh"
bash "$ROOT/tools/projection/test-p2-runtime.sh" \
	/work/f1c200s-linux-zcd/output/0107r2-return/p2-0107r2-return.ext4 \
	"$ZCD_0103_OUT/zcd-0103.cpio.gz"
test ! -e "$ZCD_0103_OUT/allow-wired"
test "$(stat -c %s "$ZCD_0103_OUT/zcd-0103.cpio.gz")" -le 6291456
python3 -B "$ROOT/tools/diag/test_return_touch.py" "$ROOT/tools/diag/zcd-fb-menu.arm"
python3 -B "$ROOT/tools/diag/test_return_prod_touch.py" "$ROOT/tools/ui/zcd-highlander.arm"
python3 -B "$ROOT/tools/diag/test_return_diag_live.py" \
	"$ROOT/tools/diag/zcd-fb-menu.arm" "$ROOT/tools/diag/zcd-0103.sh" "$ROOT/tools/diag/zcd-menu.sh"
echo RUN_0107R3_OFFLINE_OK

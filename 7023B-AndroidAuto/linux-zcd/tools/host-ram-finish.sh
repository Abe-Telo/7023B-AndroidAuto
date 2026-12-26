#!/bin/sh
# Host test for the RAM-resident finish helper. Does not write the SD card.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
make -C "$ROOT/tools/ram" test
"$ROOT/tools/ram/zcd-ram-finish" --host-test | grep -q 'SAFE TO REMOVE SD CARD'
"$ROOT/tools/ram/zcd-ram-finish" --host-test | grep -q 'switch_root is not used'
"$ROOT/tools/ram/zcd-ram-finish" --host-test | grep -q 'card-removal detection uses mmcblk0'
"$ROOT/tools/ram/zcd-ram-finish" --host-test --simulate-fail | grep -q 'POWER OFF THE RADIO'
if "$ROOT/tools/ram/zcd-ram-finish" --host-test --simulate-fail | grep -q 'SAFE TO REMOVE SD CARD'; then
	echo "FAIL failed detach still said safe to remove"
	exit 1
fi
grep -q 'pivot_root' "$ROOT/tools/ram/zcd-ram-finish.c"
if grep -q 'switch_root(' "$ROOT/tools/ram/zcd-ram-finish.c"; then
	echo "FAIL helper calls switch_root"
	exit 1
fi
echo "PASS ram_finish_host"

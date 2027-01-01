#!/bin/bash
# Offline 0109 validation. Does not write the SD card, SPI or MCU.
set -eu
ROOT=${ZCD_0109_TOOLS:-$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)}
if [ -z "${ZCD_SPI:-}" ] || [ ! -f "$ZCD_SPI" ]; then
	spi=""
	dir=$ROOT
	while [ "$dir" != / ] && [ -n "$dir" ]; do
		if [ -f "$dir/backups/spi-original.bin" ]; then
			spi=$dir/backups/spi-original.bin
			break
		fi
		parent=$(dirname "$dir")
		[ "$parent" = "$dir" ] && break
		dir=$parent
	done
	ZCD_SPI=${spi:-$ROOT/../../backups/spi-original.bin}
fi
export ZCD_SPI
PKG=${1:-/work/f1c200s-linux-zcd/output/0109}
LOG=${2:-/tmp/0109-offline.log}
BUSYBOX=${ZCD_TEST_BUSYBOX:-/work/f1c200s-linux-zcd/output/0104/busybox-host/busybox}
PREFS=/work/f1c200s-linux-zcd/output/0107r3-return/p3/zcd-ui/prefs.conf
exec > >(tee "$LOG") 2>&1

echo "=== package hashes ==="
(cd "$PKG" && sha256sum -c <(grep -v '  kit/' SHA256SUMS))
grep -q '  kit/usr/sbin/wpa_supplicant$' "$PKG/SHA256SUMS"
test "$(sha256sum "$PKG/zcd-wifi-0108.tar.gz" | awk '{print $1}')" = "56fccb71736770dd66631807fdf29a6463c534f4df2242d2ca80e609ccf0ad52"
echo WIFI_ARCHIVE_INTEGRITY_OK
test "$(stat -c%s "$PKG/zcd-0103.cpio.gz")" -lt 6291456
test "$(sha256sum /work/f1c200s-linux-zcd/output/0107r3/zcd-0103.cpio.gz | awk '{print $1}')" = "76efc7ed1c6e5d65bfed94de605fbc360202a0e4764fa8033fcb922a70973aa5"
test "$(sha256sum /work/f1c200s-linux-zcd/output/0108/zcd-0103.cpio.gz | awk '{print $1}')" = "111f640c096975f0e8422468c16897f12ac1c8d5087e9e5c2564bf3219d259e5"
echo PREVIOUS_PACKAGES_PRESERVED_OK

if ! command -v qemu-arm-static >/dev/null; then
	export DEBIAN_FRONTEND=noninteractive
	apt-get update -qq
	apt-get install -y -qq qemu-user-static
fi
qemu-arm-static --version | head -1

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -a "$ROOT" "$work/tools"
find "$work/tools" -type f \( -name '*.sh' -o -name '*.py' -o -name '*.c' -o -name '*.h' \) -exec sed -i 's/\r$//' {} +
cd "$work/tools/ui"
export ZCD_HIGHLANDER_ART=/work/f1c200s-linux-zcd/output/0107r3/highlander.zrgb
sh ./test_return.sh
cc -std=c99 -O2 -Wall -Wextra -Werror test_art_lookup.c zcd_draw.c -lm -o "$work/test-art-lookup"
"$work/test-art-lookup"
python3 test_art_pack.py

echo "=== packaged unpack ==="
ram="$work/ram"
mkdir "$ram"
(cd "$ram" && gzip -dc "$PKG/zcd-0103.cpio.gz" | cpio -id --quiet)
python3 - <<PY
from pathlib import Path
root=Path("$ram")
total=sum(p.stat().st_size for p in root.rglob("*") if p.is_file() and not p.is_symlink())
print("UNPACKED_BYTES", total)
assert total < 20971520, total
art=root/"etc/highlander-fallback.zrgb"
assert art.is_file() and art.stat().st_nlink==1 and art.stat().st_size>1000000
print("ART_EARLY_FILE_OK", art.stat().st_size, art.stat().st_nlink)
print("PANEL_BYTES", (root/"usr/diag/zcd-panel-svc").stat().st_size)
print("UI_BYTES", (root/"usr/diag/zcd-highlander").stat().st_size)
helper=(root/"usr/diag/zcd-audio-func.sh").read_text(encoding="utf-8")
assert "prepare_fm_only_0109" in helper and "fat-snap)" in helper and "fat-apply)" in helper
print("FAT_HELPER_PACKAGED_OK")
PY

echo "=== ARM render with copied 0107R3 prefs ==="
mkdir -p "$work/arm"
cp "$PREFS" "$work/arm/prefs.conf"
cp /work/f1c200s-linux-zcd/output/0107r3/highlander.zrgb "$work/arm/highlander.zrgb"
ZCD_UI_PREFS="$work/arm/prefs.conf" qemu-arm-static "$ram/usr/diag/zcd-highlander" --host --ppm "$work/arm/home.ppm" --page home --art "$work/arm/highlander.zrgb"
test -s "$work/arm/home.ppm"
ZCD_UI_PREFS="$work/arm/prefs.conf" qemu-arm-static "$ram/usr/diag/zcd-highlander" --host --ppm "$work/arm/display.ppm" --page display
test -s "$work/arm/display.ppm"
echo ARM_RENDER_REAL_PREFS_OK

echo "=== Wi-Fi and SSH ==="
bash "$ROOT/wifi/test-probe.sh"
bash "$ROOT/wifi/test-candidate.sh" "$PKG"
python3 "$ROOT/wifi/test-supervisor.py" "$PKG"
cc -std=c99 -O2 -Wall -Wextra -Werror -I"$work/tools/ui" "$ROOT/wifi/test-network-ui.c" "$work/tools/ui/zcd_draw.c" -lm -o "$work/test-network-ui"
(cd "$work" && ./test-network-ui)
bash "$ROOT/wifi/test-0109-extra.sh" "$PKG"
mkdir -p "$work/packaged"
(cd "$work/packaged" && gzip -dc "$PKG/zcd-0103.cpio.gz" | cpio -id --quiet usr/diag/wifi-worker.sh)
bash "$ROOT/wifi/test-stage-ownership.sh" "$PKG/zcd-0103.cpio.gz" "$PKG/zcd-wifi-0108.tar.gz" \
	"$work/packaged/usr/diag/wifi-worker.sh"
bash "$ROOT/wifi/test-aa-wifi-coord.sh" "$PKG/zcd-0103.cpio.gz" "$PKG/zcd-wifi-0108.tar.gz" \
	"$work/packaged/usr/diag/wifi-worker.sh"
echo WIFI_PACKAGED_WORKER_OK
grep -q 'Waiting for Android Auto check' "$ram/usr/diag/wifi-worker.sh"
! grep -E 'dd if=.*kit.gz|cp .*zcd-wifi-0108.tar.gz.*/tmp' "$ram/usr/diag/wifi-worker.sh"
! grep -q '/mnt/zcd-p2' "$ram/usr/diag/wifi-worker.sh"
echo WIFI_WORKER_P2_STAGE_OK
if [ -f /work/f1c200s-linux-zcd/output/0108-return/p2-0108-return.ext4 ]; then
	bash "$ROOT/wifi/test-stage-0109.sh" \
		/work/f1c200s-linux-zcd/output/0108-return/p2-boot/zcd-0103.cpio.gz \
		/work/f1c200s-linux-zcd/output/0108-return/p2-boot/zcd-wifi-0108.tar.gz \
		/work/f1c200s-linux-zcd/output/0108-return/p2-0108-return.ext4 \
		"$PKG"
else
	echo "0108 return dump missing; Wi-Fi staging replay skipped"
	exit 1
fi

echo "=== panel extra evidence ==="
python3 "$ROOT/audio/audit_panel_extra.py" "$ZCD_SPI"
make -C "$work/tools/diag" zcd-panel-svc
python3 "$work/tools/diag/replay_panel_extra.py" "$work/tools/diag/zcd-panel-svc"
grep -q 'panel-rx.log' "$ram/usr/diag/zcd-ui.sh"
grep -q 'panel-actions.log' "$ram/usr/diag/zcd-ui.sh"
echo PANEL_LOG_PERSIST_PACKAGED_OK

echo "=== Android Auto check stays off the UI thread ==="
test ! -e "$ram/etc/zcd-aa/allow-wired"
test -f "$ram/etc/zcd-aa/p2-runtime.sh"
(cd "$work/tools/ui" && cc -std=c99 -O2 -Wall -Wextra -Werror \
	test_aa_responsive.c zcd_draw.c -lm -o "$work/test-aa-responsive")
(cd "$work" && timeout 20 ./test-aa-responsive)
echo AA_UI_RESPONSIVE_PACKAGED_TREE_OK
bash "$ROOT/projection/test-controller.sh"
bash "$ROOT/projection/test-p2-runtime.sh" \
	/work/f1c200s-linux-zcd/output/0107r2-return/p2-0107r2-return.ext4 \
	"$PKG/zcd-0103.cpio.gz"
echo AA_RUNTIME_CHECK_OK
echo "=== isolated Android Auto timing against saved p2 extract ==="
bash "$ROOT/projection/test-aa-timing.sh" \
	/work/f1c200s-linux-zcd/output/0107r2-return/p2-0107r2-return.ext4 \
	"$PKG/zcd-0103.cpio.gz"
echo AA_TIMING_PACKAGED_OK

echo "=== diagnostic package regression ==="
python3 -B "$ROOT/diag/test_0103_package.py" "$PKG/zcd-0103.cpio.gz" "$BUSYBOX" "$work/pkg-tests"

echo RUN_0109_OFFLINE_OK

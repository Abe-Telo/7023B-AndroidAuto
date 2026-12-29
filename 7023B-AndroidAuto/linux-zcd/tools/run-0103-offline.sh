#!/bin/bash
# Offline 0103 compile, firmware hash check, build and host validation.
# Does not access or write the SD card.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
BUILD=${ZCD_BUILD_OUTPUT:-$ROOT/output}
SPI=${ZCD_SPI:-/fw/original/spi-original.bin}
BACKUP=${ZCD_SPI_BACKUP:-/work/wt-gh-linux-da59/7023B-AndroidAuto/backups/spi-original.bin}

strip_cr() {
	for f in "$@"; do
		[ -f "$f" ] || continue
		sed -i 's/\r$//' "$f"
	done
}

strip_cr \
	"$ROOT/tools/diag/zcd-menu.sh" "$ROOT/tools/diag/zcd-0103.sh" \
	"$ROOT/tools/diag/zcd-0103-collect.sh" "$ROOT/tools/diag/zcd-audio-func.sh" \
	"$ROOT/tools/build-0103-initramfs.sh" "$ROOT/tools/host-0103-ram.sh" \
	"$ROOT/tools/run-0103-offline.sh" "$ROOT/tools/diag/zcd-camera-preview.sh" \
	"$ROOT/overlay/usr/bin/zcd-fm-test.sh" "$ROOT/diag-fat/zcd-fm-test.sh"

echo "=== SPI hashes ==="
sha256sum "$SPI" "$BACKUP"
test "$(sha256sum "$SPI" | awk '{print $1}')" = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"
test "$(sha256sum "$BACKUP" | awk '{print $1}')" = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"

echo "=== compile and tests ==="
make -C "$ROOT/tools/ram" all
make -C "$ROOT/tools/mcu" all
make -C "$ROOT/tools/diag" all
make -C "$ROOT/tools/audio" all
python3 "$ROOT/tools/mcu/test_0102_mcu_tx.py"
python3 "$ROOT/tools/diag/test_0103_offline.py"
python3 -B "$ROOT/tools/diag/test_zcd_play.py"
TINYALSA=${ZCD_TINYALSA_TARBALL:-$(dirname "$BUILD")/buildroot/dl/tinyalsa/tinyalsa-2.0.0.tar.gz}
[ -f "$TINYALSA" ] || TINYALSA=/work/f1c200s-linux-zcd/buildroot/dl/tinyalsa/tinyalsa-2.0.0.tar.gz
python3 -B "$ROOT/tools/diag/test_play_kernel.py" "$TINYALSA"
TLIB=$(mktemp -d)
tar xzf "$TINYALSA" -C "$TLIB"
make -C "$ROOT/tools/diag" test-arm-sync TINYALSA_SRC="$TLIB/tinyalsa-2.0.0"
rm -rf "$TLIB" "$ROOT/tools/diag/test-arm-sync"
make -C "$ROOT/tools/diag" test-drain \
	TINYALSA_INC="$BUILD/host/arm-buildroot-linux-gnueabi/sysroot/usr/include"
rm -f "$ROOT/tools/diag/test-drain"
python3 -B "$ROOT/tools/diag/test_suniv_mix.py"
python3 -B "$ROOT/tools/diag/test_panel_windows.py"
make -C "$ROOT/tools/fm" zcd-fm zcd-fm-tuner
python3 -B "$ROOT/tools/diag/test_0105_offline.py" "$SPI"
python3 -B "$ROOT/tools/audio/audit_steer_music.py" "$SPI"
python3 -B "$ROOT/tools/audio/audit_0104_reverse.py" "$SPI"
python3 -B "$ROOT/tools/audio/audit_0104_eq.py" "$SPI"
python3 -B "$ROOT/tools/diag/test_0104_angle.py"
python3 -B "$ROOT/tools/audio/audit_factory_config.py" "$SPI"
python3 -B "$ROOT/tools/diag/test_0105r1_splash.py" "$SPI"
python3 -B "$ROOT/tools/diag/test_0105r2_camsteer.py" "$SPI"
if [ -n "${ZCD_TOYOTA_KIT:-}" ]; then
	python3 -B "$ROOT/tools/audio/camsteer_preset.py" "$ROOT/tools/diag/toyota-highlander.json" \
		--kit "$ZCD_TOYOTA_KIT" --spi "$SPI"
fi

echo "=== build 0105R2 ==="
OUT=${ZCD_0103_OUT:-$BUILD/0105r2}
mkdir -p "$OUT"
# Side-by-side asset for the FAT root. Embedding is opt-in for local builds.
if python3 -B "$ROOT/tools/audio/extract_toyota_splash.py" "$SPI" "$OUT/zcd-splash.zsp"; then
	if [ "${ZCD_SPLASH_EMBED:-0}" = 1 ]; then
		export ZCD_SPLASH_ASSET="$OUT/zcd-splash.zsp"
	fi
elif [ "${ZCD_SPLASH_EMBED:-0}" = 1 ]; then
	exit 1
else
	echo "splash asset not extracted"
fi
bash "$ROOT/tools/build-0103-initramfs.sh"

echo "=== host 0103 ==="
bash "$ROOT/tools/host-0103-ram.sh"

echo "=== SPI hashes after ==="
test "$(sha256sum "$SPI" | awk '{print $1}')" = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"
test "$(sha256sum "$BACKUP" | awk '{print $1}')" = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"
echo RUN_0103_OFFLINE_OK

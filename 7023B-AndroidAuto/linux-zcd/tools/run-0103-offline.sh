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
	"$ROOT/tools/diag/zcd-menu.sh" "$ROOT/tools/diag/zcd-0103.sh" "$ROOT/tools/diag/zcd-fgain.sh" \
	"$ROOT/tools/diag/zcd-0103-collect.sh" "$ROOT/tools/diag/zcd-audio-func.sh" \
	"$ROOT/tools/build-0103-initramfs.sh" "$ROOT/tools/host-0103-ram.sh" \
	"$ROOT/tools/run-0103-offline.sh" "$ROOT/tools/diag/zcd-camera-preview.sh" \
	"$ROOT/tools/ui/zcd-ui.sh" \
	"$ROOT/overlay/usr/bin/zcd-fm-test.sh" "$ROOT/diag-fat/zcd-fm-test.sh" \
	"$ROOT/tools/ui/highlander-touch.cal" "$ROOT/tools/ui/test_return.sh" \
	"$ROOT/tools/diag/zcd-gain-recover.sh" "$ROOT/tools/diag/test_focused_gain.sh" \
	"$ROOT/tools/diag/test_gain_recover.sh" "$ROOT/tools/diag/test_panel_timing_r1.sh" \
	"$ROOT/tools/projection/zcd-aa-launch.sh" "$ROOT/tools/projection/p2-runtime.sh" \
	"$ROOT/tools/projection/wired.toml" "$ROOT/tools/projection/lehu-p2.sha256" \
	"$ROOT/tools/projection/aa-session.h"

echo "=== SPI hashes ==="
sha256sum "$SPI" "$BACKUP"
test "$(sha256sum "$SPI" | awk '{print $1}')" = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"
test "$(sha256sum "$BACKUP" | awk '{print $1}')" = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"

echo "=== factory PLAY cache and HPCOM ==="
if ! command -v qemu-arm-static >/dev/null; then
	export DEBIAN_FRONTEND=noninteractive
	apt-get update -qq
	apt-get install -y -qq qemu-user-static
fi
python3 -B "$ROOT/tools/audio/verify_play_cache_independent.py" \
	--spi "$SPI" \
	--audio /fw/extracted/drv/audio.drv.sec0.dec \
	--log /work/f1c200s-linux-zcd/output/card-read/extract-0105r2-return/ZCD7106-20261228-0105R2/audio-commands.log \
	--kernel /work/f1c200s-linux-zcd/output/build/linux-headers-custom/sound/soc/sunxi/sun4i-codec.c \
	--dtb /work/f1c200s-linux-zcd/output/dtb-check/suniv-f1c200s-lctech-pi-12mhz.dtb
python3 -B "$ROOT/tools/audio/replay_gain_cache.py" \
	"$SPI" /fw/extracted \
	/work/f1c200s-linux-zcd/output/card-read/extract-0105r2-return/ZCD7106-20261228-0105R2/audio-commands.log \
	--cc "$BUILD/host/bin/arm-buildroot-linux-gnueabi-gcc" \
	--runner qemu-arm-static
python3 -B "$ROOT/tools/audio/check_hpcom_route.py" \
	/work/f1c200s-linux-zcd/output/dtb-check/suniv-f1c200s-lctech-pi-12mhz.dtb \
	/work/f1c200s-linux-zcd/output/build/linux-headers-custom/sound/soc/sunxi/sun4i-codec.c \
	/usr/bin

echo "=== compile and tests ==="
make -C "$ROOT/tools/ram" all
make -C "$ROOT/tools/mcu" all
make -C "$ROOT/tools/diag" all
make -C "$ROOT/tools/audio" all
if [ -f "$BUILD/0107r2/highlander.zrgb" ]; then
	export ZCD_HIGHLANDER_ART="$BUILD/0107r2/highlander.zrgb"
fi
make -C "$ROOT/tools/ui" all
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
sh "$ROOT/tools/diag/test_panel_timing_r1.sh"
if [ -x "${ZCD_TEST_BUSYBOX:-}" ]; then
	BB=$(mktemp -d)
	"$ZCD_TEST_BUSYBOX" --install -s "$BB"
	PATH="$BB" "$ZCD_TEST_BUSYBOX" sh "$ROOT/tools/diag/test_panel_timing_r1.sh"
	rm -rf "$BB"
fi
python3 -B "$ROOT/tools/diag/replay_panel_timing.py" \
	/work/f1c200s-linux-zcd/output/card-read/extract-0105r2-return/ZCD7106-20261228-0105R2/panel-correlation.log
make -C "$ROOT/tools/fm" zcd-fm zcd-fm-tuner
python3 -B "$ROOT/tools/diag/test_0105_offline.py" "$SPI"
python3 -B "$ROOT/tools/audio/audit_steer_music.py" "$SPI"
python3 -B "$ROOT/tools/audio/audit_0104_reverse.py" "$SPI"
python3 -B "$ROOT/tools/audio/audit_0104_eq.py" "$SPI"
python3 -B "$ROOT/tools/diag/test_0104_angle.py"
python3 -B "$ROOT/tools/audio/audit_factory_config.py" "$SPI"
python3 -B "$ROOT/tools/diag/test_0105r1_splash.py" "$SPI"
python3 -B "$ROOT/tools/diag/test_0105r2_camsteer.py" "$SPI"
if [ -f "$BUILD/0107r2/highlander.zrgb" ]; then
	export ZCD_HIGHLANDER_ART="$BUILD/0107r2/highlander.zrgb"
fi
make -C "$ROOT/tools/ui" all
python3 -B "$ROOT/tools/ui/test_0106_ui.py"
python3 -B "$ROOT/tools/ui/test_0107_ui.py"
python3 -B "$ROOT/tools/ui/test_0107r3.py"
python3 -B "$ROOT/tools/ui/test_0107_panel.py"
python3 -B "$ROOT/tools/audio/audit_panel_edges.py" "$SPI" </dev/null
python3 -B "$ROOT/tools/audio/audit_sel_mute.py" "$SPI"
python3 -B "$ROOT/tools/audio/make_fgain_tone.py"
python3 -B "$ROOT/tools/audio/verify_0107_panel.py" "$SPI"
(cd "$ROOT/tools/ui" && sh test_return.sh)
sh "$ROOT/tools/diag/test_focused_gain.sh"
sh "$ROOT/tools/diag/test_gain_recover.sh"
if [ -n "${ZCD_TOYOTA_KIT:-}" ]; then
	python3 -B "$ROOT/tools/audio/camsteer_preset.py" "$ROOT/tools/diag/toyota-highlander.json" \
		--kit "$ZCD_TOYOTA_KIT" --spi "$SPI"
fi

echo "=== build 0107R3 ==="
OUT=${ZCD_0103_OUT:-$BUILD/0107r3}
mkdir -p "$OUT"
# Side-by-side asset for the FAT root. Embedding is opt-in for local builds.
# Factory splash stays outside the Git checkout. Copy the verified file into OUT.
if python3 -B "$ROOT/tools/audio/extract_toyota_splash.py" "$SPI" /tmp/zcd-0106-splash.zsp; then
	cp /tmp/zcd-0106-splash.zsp "$OUT/zcd-splash.zsp"
	export ZCD_SPLASH_ASSET="$OUT/zcd-splash.zsp"
elif [ -f "$BUILD/0105r2/zcd-splash.zsp" ]; then
	cp "$BUILD/0105r2/zcd-splash.zsp" "$OUT/zcd-splash.zsp"
	export ZCD_SPLASH_ASSET="$OUT/zcd-splash.zsp"
else
	echo "splash asset not extracted"
	exit 1
fi
ART_PNG=${ZCD_HIGHLANDER_PNG:-/work/wt-codex-uart-deep/7023B-AndroidAuto/linux-zcd/preview/highlander.local.png}
if [ ! -f "$ART_PNG" ]; then
	ART_PNG="$ROOT/preview/highlander.local.png"
fi
if [ -f "$ART_PNG" ]; then
	python3 -B "$ROOT/tools/ui/png_to_zrgb.py" "$ART_PNG" "$OUT/highlander.zrgb"
	export ZCD_HIGHLANDER_ART="$OUT/highlander.zrgb"
fi
bash "$ROOT/tools/build-0103-initramfs.sh"

echo "=== host 0103 ==="
bash "$ROOT/tools/host-0103-ram.sh"

echo "=== SPI hashes after ==="
test "$(sha256sum "$SPI" | awk '{print $1}')" = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"
test "$(sha256sum "$BACKUP" | awk '{print $1}')" = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"
echo RUN_0103_OFFLINE_OK

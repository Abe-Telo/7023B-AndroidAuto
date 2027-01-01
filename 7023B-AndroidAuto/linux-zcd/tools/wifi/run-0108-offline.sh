#!/bin/bash
# Offline 0108 validation. Does not write the SD card, SPI or MCU.
set -eu
ROOT=${ZCD_0108_TOOLS:-$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)}
export ZCD_SPI=${ZCD_SPI:-$ROOT/../../backups/spi-original.bin}
PKG=${1:-/work/f1c200s-linux-zcd/output/0108}
LOG=${2:-/tmp/0108-offline.log}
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
test "$(sha256sum /work/wifi-0108-local/candidate4/zcd-0103.cpio.gz | awk '{print $1}')" = "59c04bbf35a740794c8b7eaeab9ccf77f7111080ce74767691a7f06e3067de61"
echo PREVIOUS_PACKAGES_PRESERVED_OK

if ! command -v qemu-arm-static >/dev/null; then
	export DEBIAN_FRONTEND=noninteractive
	apt-get update -qq
	apt-get install -y -qq qemu-user-static
fi
if [ -d /proc/sys/fs/binfmt_misc ] && [ ! -e /proc/sys/fs/binfmt_misc/qemu-arm ]; then
	mount -t binfmt_misc binfmt_misc /proc/sys/fs/binfmt_misc 2>/dev/null || true
	if [ -x /usr/libexec/qemu-binfmt-conf.sh ]; then
		/usr/libexec/qemu-binfmt-conf.sh --qemu-path /usr/bin --persistent no || true
	fi
fi
ls /proc/sys/fs/binfmt_misc 2>/dev/null || true
qemu-arm-static --version | head -1

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -a "$ROOT" "$work/tools"
find "$work/tools" -type f \( -name '*.sh' -o -name '*.py' -o -name '*.c' -o -name '*.h' \) -exec sed -i 's/\r$//' {} +
# Host UI suites compile from the copied tree.
cd "$work/tools/ui"
export ZCD_HIGHLANDER_ART=/work/f1c200s-linux-zcd/output/0107r3/highlander.zrgb
sh ./test_return.sh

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
art=root/"usr/share/zcd/highlander.zrgb"
fb=root/"etc/highlander-fallback.zrgb"
assert art.stat().st_ino == fb.stat().st_ino
assert art.stat().st_nlink >= 2
print("ART_HARDLINK_OK", art.stat().st_size, art.stat().st_nlink)
print("PANEL_BYTES", (root/"usr/diag/zcd-panel-svc").stat().st_size)
print("UI_BYTES", (root/"usr/diag/zcd-highlander").stat().st_size)
PY

echo "=== ARM render with copied 0107R3 prefs ==="
mkdir -p "$work/arm"
cp "$PREFS" "$work/arm/prefs.conf"
cp /work/f1c200s-linux-zcd/output/0107r3/highlander.zrgb "$work/arm/highlander.zrgb"
ZCD_UI_PREFS="$work/arm/prefs.conf" qemu-arm-static "$ram/usr/diag/zcd-highlander" --host --ppm "$work/arm/home.ppm" --page home --art "$work/arm/highlander.zrgb"
test -s "$work/arm/home.ppm"
ZCD_UI_PREFS="$work/arm/prefs.conf" qemu-arm-static "$ram/usr/diag/zcd-highlander" --host --ppm "$work/arm/display.ppm" --page display
test -s "$work/arm/display.ppm"
# After host load the copied prefs stay the original file until a save. Reload via display fixture.
cc -std=c99 -O2 -Wall -Wextra -Werror "$work/tools/ui/test_display_return.c" "$work/tools/ui/zcd_draw.c" -lm -o "$work/arm/test-display-return"
(cd "$work/arm" && ./test-display-return "$PREFS")
echo ARM_RENDER_REAL_PREFS_OK

echo "=== Wi-Fi and SSH ==="
bash "$ROOT/wifi/test-probe.sh"
bash "$ROOT/wifi/test-candidate.sh" "$PKG"
python3 "$ROOT/wifi/test-supervisor.py" "$PKG"
cc -std=c99 -O2 -Wall -Wextra -Werror -I"$work/tools/ui" "$ROOT/wifi/test-network-ui.c" "$work/tools/ui/zcd_draw.c" -lm -o "$work/test-network-ui"
(cd "$work" && ./test-network-ui)
bash "$ROOT/wifi/test-0108-extra.sh" "$PKG"

echo "=== panel extra evidence ==="
python3 "$ROOT/audio/audit_panel_extra.py" "$ROOT/../../backups/spi-original.bin"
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

echo "=== diagnostic package regression ==="
python3 -B "$ROOT/diag/test_0103_package.py" "$PKG/zcd-0103.cpio.gz" "$BUSYBOX" "$work/pkg-tests"

echo RUN_0108_OFFLINE_OK

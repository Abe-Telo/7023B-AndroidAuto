#!/bin/bash
# Offline 0102 compile, independent 0097 replay, build and host check.
# Does not access or write the SD card.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
cd "$ROOT"

strip_cr() {
	for f in "$@"; do
		[ -f "$f" ] || continue
		sed -i 's/\r$//' "$f"
	done
}

strip_cr \
	tools/diag/zcd-play.c tools/diag/test_real_drain.c tools/diag/Makefile tools/diag/zcd-menu.sh \
	tools/diag/zcd-audio-func.sh tools/diag/test_zcd_play.py \
	tools/diag/test_fm_listen.py tools/diag/test_0097_menu.py \
	tools/diag/test_player_capture.py tools/diag/test_0100_routes.py \
	tools/diag/test_0101_bt.py tools/diag/zcd-branding.sh \
	tools/diag/test_live_route.py \
	tools/ram/zcd-ram-init.c tools/build-0102-initramfs.sh \
	tools/host-0102-ram.sh tools/run-0102-offline.sh \
	rootfs-overlay/usr/bin/zcd-fm-test.sh overlay/usr/bin/zcd-fm-test.sh \
	diag-fat/zcd-fm-test.sh output/diag-fat/zcd-fm-test.sh \
	tools/audio/review_0097_return.py tools/audio/test_review_0097_return.py \
	tools/audio/audit_0098_independent.py tools/audio/audit_0098_sources.py \
	tools/audio/audit_0098_windows.py tools/audio/audit_0100_gain.py \
	tools/audio/make_0100_tones.py tools/mcu/review_rx_history.py \
	tools/audio/audit_bt_reverse.py tools/audio/audit_0101_independent.py \
	tools/audio/audit_0101_bt_route.py tools/audio/test_0101_speaker.py \
	tools/audio/test_0101_offline.py tools/audio/test_0102_live.py \
	tools/mcu/replay_0100_bt.py tools/mcu/test_0101_mcu_gate.py \
	tools/mcu/test_0102_mcu_tx.py tools/diag/test_0101_speaker_menu.py \
	overlay/etc/zcd-live.conf overlay/etc/zcd-live-sim.conf

echo "=== SPI hashes ==="
sha256sum /fw/original/spi-original.bin /work/wt-gh-linux-da59/7023B-AndroidAuto/backups/spi-original.bin
test "$(sha256sum /fw/original/spi-original.bin | awk '{print $1}')" = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"
test "$(sha256sum /work/wt-gh-linux-da59/7023B-AndroidAuto/backups/spi-original.bin | awk '{print $1}')" = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"

echo "=== 0097 copied log hashes ==="
LOG=$ROOT/output/card-read/extract-0097-return/ZCD7106-20261226-0097
sha256sum "$LOG/audio-pcm-watch.log" "$LOG/mcu-svc-rx.bin" "$LOG/fm-commands.log"

echo "=== tinyplay disassembly ==="
"$ROOT/output/host/bin/arm-buildroot-linux-gnueabi-objdump" -d "$ROOT/output/0097-staging/initramfs/usr/bin/tinyplay" | awk '/20e[0-9a-f]:|20f[0-9a-f]:|210[0-9a-f]:|211[0-9a-f]:|20b[0-9a-f]:|20c[0-9a-f]:/'

echo "=== tinyalsa source ==="
echo "sysroot headers only; pcm.c reviewed from TinyALSA 2.0.0 public source"

echo "=== compile player ==="
make -C "$ROOT/tools/diag" clean
make -C "$ROOT/tools/diag" all
make -C "$ROOT/tools/mcu" all
make -C "$ROOT/tools/audio" all
make -C "$ROOT/tools/diag" arm ARM_CC="$ROOT/output/host/bin/arm-buildroot-linux-gnueabi-gcc"
file "$ROOT/tools/diag/zcd-play" "$ROOT/tools/diag/zcd-play.arm"
python3 "$ROOT/tools/diag/test_zcd_play.py"
make -C "$ROOT/tools/diag" test-drain
python3 "$ROOT/tools/diag/test_fm_listen.py"
python3 "$ROOT/tools/diag/test_player_capture.py"
python3 "$ROOT/tools/audio/make_0100_tones.py"
python3 "$ROOT/tools/diag/test_0100_routes.py"
python3 "$ROOT/tools/diag/test_0100_menu_workflow.py"
python3 "$ROOT/tools/diag/test_0101_bt.py"
python3 "$ROOT/tools/diag/test_0101_speaker_menu.py"
python3 "$ROOT/tools/audio/test_0101_offline.py"
python3 "$ROOT/tools/audio/test_0101_speaker.py"
python3 "$ROOT/tools/audio/test_0102_live.py"
python3 "$ROOT/tools/mcu/test_0101_mcu_gate.py"
python3 "$ROOT/tools/mcu/test_0102_mcu_tx.py"
python3 "$ROOT/tools/diag/test_live_route.py"
python3 "$ROOT/tools/diag/replay_0099_gate.py" "$ROOT/output/card-read/extract-0099-return/ZCD7106-20261227-0099"
python3 "$ROOT/tools/diag/audit_packaged_commands.py"
python3 "$ROOT/tools/diag/test_0097_menu.py"
python3 "$ROOT/tools/audio/test_review_0097_return.py"
python3 "$ROOT/tools/audio/review_0097_return.py" "$LOG"
python3 -B "$ROOT/tools/audio/audit_0098_independent.py" /fw/original/spi-original.bin /fw/extracted "$LOG"
python3 -B "$ROOT/tools/audio/audit_0098_sources.py" /fw/original/spi-original.bin "$LOG"
python3 -B "$ROOT/tools/audio/audit_0098_windows.py" "$ROOT/output/card-read/extract-0098-return/ZCD7106-20261227-0098"
python3 -B "$ROOT/tools/audio/audit_0100_gain.py" "$ROOT/overlay/usr/share/sounds/zcd-tone-low.wav"
python3 -B "$ROOT/tools/audio/audit_bt_reverse.py" /fw/original/spi-original.bin "$ROOT/output/card-read/extract-0100-return/ZCD7106-20261227-0100"
python3 -B "$ROOT/tools/audio/audit_0101_independent.py" /fw/original/spi-original.bin "$ROOT/output/card-read/extract-0100-return/ZCD7106-20261227-0100"
python3 -B "$ROOT/tools/audio/audit_0101_bt_route.py" /fw/original/spi-original.bin "$ROOT/output/card-read/extract-0100-return/ZCD7106-20261227-0100"
python3 "$ROOT/tools/mcu/replay_0100_bt.py" "$ROOT/output/card-read/extract-0100-return/ZCD7106-20261227-0100/mcu-svc-rx.bin"
python3 "$ROOT/tools/audio/test_amp_trace.py"
python3 "$ROOT/tools/audio/test_mute_enable.py"
python3 "$ROOT/tools/audio/test_factory_audio.py"
python3 "$ROOT/tools/audio/test_0097_gain.py"

echo "=== MCU replay ==="
python3 "$ROOT/tools/mcu/test_0097_mcu.py"
python3 "$ROOT/tools/mcu/review_rx_history.py" "$LOG/mcu-svc-rx.bin"
python3 "$ROOT/tools/mcu/review_rx_history.py" "$ROOT/output/card-read/extract-0096-return/ZCD7106-20261225-0096/mcu-svc-rx.bin"

echo "=== build 0102 ==="
bash "$ROOT/tools/build-0102-initramfs.sh"

echo "=== host 0102 ==="
bash "$ROOT/tools/host-0102-ram.sh"
apt-get update -qq
apt-get install -y -qq qemu-user-static
command -v qemu-arm-static >/dev/null
OUT=${ZCD_0102_OUT:-$ROOT/output/0102}
python3 "$ROOT/tools/diag/audit_packaged_commands.py" \
	"$OUT/initramfs" \
	"$OUT/initramfs/bin/busybox" \
	qemu-arm-static \
	"$OUT/initramfs"
python3 "$ROOT/tools/diag/replay_packaged_hearing.py" \
	"$ROOT/output/card-read/extract-0099-return/ZCD7106-20261227-0099" \
	"$OUT/initramfs/bin/busybox" \
	qemu-arm-static \
	"$OUT/initramfs"
grep -q '_audio_touch_hit=' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q '_controls_touch_hit=' "$OUT/initramfs/usr/bin/zcd-menu.sh"
echo RUN_0102_OFFLINE_OK

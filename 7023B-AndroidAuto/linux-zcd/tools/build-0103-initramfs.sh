#!/bin/bash
# Build the 0103 RAM diagnostic initramfs and boot script offline.
# Does not write the SD card.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
BUILD=${ZCD_BUILD_OUTPUT:-$ROOT/output}
# The reviewed 0103 candidate stays in $BUILD/0103. 0103R2 stays in $BUILD/0103R2.
OUT=${ZCD_0103_OUT:-$BUILD/0107r3}
BUILD_ID=ZCD7106-20261230-0107R3
ARM_CC=${ARM_CC:-$BUILD/host/bin/arm-buildroot-linux-gnueabi-gcc}
BOOTCMD=${ZCD_BOOTCMD:-$ROOT/board/lctech/pi-f1c200s/uboot-menu/f1c-boot.cmd}
if [ ! -f "$BOOTCMD" ] && [ -f /work/f1c200s-linux-zcd/board/lctech/pi-f1c200s/uboot-menu/f1c-boot.cmd ]; then
	BOOTCMD=/work/f1c200s-linux-zcd/board/lctech/pi-f1c200s/uboot-menu/f1c-boot.cmd
fi
test -f "$BOOTCMD"
STAGE=$OUT/initramfs
CPIO=$OUT/zcd-0103.cpio
GZ=$OUT/zcd-0103.cpio.gz

mkdir -p "$OUT"
rm -rf "$STAGE"
mkdir -p "$STAGE/bin" "$STAGE/sbin" "$STAGE/usr/bin" "$STAGE/usr/sbin" \
	"$STAGE/usr/diag" "$STAGE/lib" "$STAGE/proc" "$STAGE/sys" "$STAGE/dev" \
	"$STAGE/tmp" "$STAGE/ram" "$STAGE/var/log" "$STAGE/mnt/zcd-boot" "$STAGE/etc" \
	"$STAGE/usr/share/sounds" "$STAGE/usr/share/zcd"

make -C "$ROOT/tools/ram" arm ARM_CC="$ARM_CC"
make -C "$ROOT/tools/diag" arm ARM_CC="$ARM_CC" \
	TINYALSA_INC="$BUILD/host/arm-buildroot-linux-gnueabi/sysroot/usr/include" \
	TINYALSA_LIB="$BUILD/target/lib"
make -C "$ROOT/tools/mcu" arm ARM_CC="$ARM_CC"
make -C "$ROOT/tools/audio" arm ARM_CC="$ARM_CC"
make -C "$ROOT/tools/fm" tuner-arm ARM_CC="$ARM_CC"
# Builtin artwork compiles whenever the packaged ZRGB is present.
if [ -z "${ZCD_HIGHLANDER_ART:-}" ] && [ -f "$OUT/highlander.zrgb" ]; then
	export ZCD_HIGHLANDER_ART="$OUT/highlander.zrgb"
fi
make -C "$ROOT/tools/ui" arm ARM_CC="$ARM_CC"

cp "$ROOT/tools/ram/zcd-ram-init.arm" "$STAGE/init"
chmod 755 "$STAGE/init"
cp "$BUILD/target/bin/busybox" "$STAGE/bin/busybox"
chmod 755 "$STAGE/bin/busybox"
ln -sf busybox "$STAGE/bin/sh"
for app in mount umount sync mkdir cat ls grep dd od sleep echo cp date cut \
	head awk cksum dmesg tee chmod rm mv wc tr sed uname devmem printf kill touch usleep \
	tail dirname basename stat readlink cmp df du; do
	ln -sf busybox "$STAGE/bin/$app"
done
for app in insmod lsmod rmmod modprobe; do
	ln -sf ../bin/busybox "$STAGE/sbin/$app"
done
for app in i2cget i2cset i2cdump i2cdetect; do
	ln -sf ../../bin/busybox "$STAGE/usr/sbin/$app"
	ln -sf ../../bin/busybox "$STAGE/usr/bin/$app"
done

cp "$BUILD/target/lib/ld-linux.so.3" "$STAGE/lib/"
cp "$BUILD/target/lib/libc.so.6" "$STAGE/lib/"
cp "$BUILD/target/lib/libm.so.6" "$STAGE/lib/"
cp "$BUILD/target/lib/libresolv.so.2" "$STAGE/lib/"
cp "$BUILD/target/lib/libtinyalsa.so.2.0.0" "$STAGE/lib/"
ln -sf libtinyalsa.so.2.0.0 "$STAGE/lib/libtinyalsa.so.2"
if [ -e "$BUILD/target/lib/libi2c.so.0" ]; then
	cp "$BUILD/target/lib/libi2c.so.0" "$STAGE/lib/"
fi

cp "$ROOT/tools/diag/zcd-touch-choice.arm" "$STAGE/usr/diag/zcd-touch-choice"
cp "$ROOT/tools/diag/zcd-fb-menu.arm" "$STAGE/usr/diag/zcd-fb-menu"
cp "$ROOT/tools/diag/zcd-reg.arm" "$STAGE/usr/diag/zcd-reg"
cp "$ROOT/tools/diag/zcd-input-watch.arm" "$STAGE/usr/diag/zcd-input-watch"
cp "$ROOT/tools/diag/zcd-panel-svc.arm" "$STAGE/usr/diag/zcd-panel-svc"
cp "$ROOT/tools/diag/zcd-cam-preview.arm" "$STAGE/usr/diag/zcd-cam-preview"
cp "$ROOT/tools/diag/zcd-play.arm" "$STAGE/usr/diag/zcd-play"
cp "$ROOT/tools/mcu/zcd-mcu-svc.arm" "$STAGE/usr/diag/zcd-mcu-svc"
cp "$ROOT/tools/fm/zcd-fm-tuner.arm" "$STAGE/usr/diag/zcd-fm-tuner"
chmod 755 "$STAGE/usr/diag/zcd-fm-tuner"
cp "$ROOT/tools/ui/zcd-highlander.arm" "$STAGE/usr/diag/zcd-highlander"
chmod 755 "$STAGE/usr/diag/zcd-highlander"

# Every packaged text file is written with LF endings.
text() {
	tr -d '\r' < "$1" > "$2"
	chmod "$3" "$2"
}
text "$ROOT/tools/ui/zcd-ui.sh" "$STAGE/usr/diag/zcd-ui.sh" 755
for s in zcd-camera-preview.sh zcd-0103.sh zcd-0103-collect.sh zcd-audio-func.sh zcd-fgain.sh zcd-gain-recover.sh; do
	text "$ROOT/tools/diag/$s" "$STAGE/usr/diag/$s" 755
done
text "$ROOT/tools/projection/zcd-aa-launch.sh" "$STAGE/usr/diag/zcd-aa-launch.sh" 755
# Read-only LEHU discovery. Offline images ship no allow-wired permit.
mkdir -p "$STAGE/mnt" "$STAGE/etc/zcd-aa"
for aa in wired.toml lehu-p2.sha256 p2-runtime.sh; do
	text "$ROOT/tools/projection/$aa" "$STAGE/etc/zcd-aa/$aa" 644
done
text "$ROOT/tools/diag/zcd-0103-coverage.csv" "$STAGE/usr/diag/zcd-0103-coverage.csv" 644
text "$ROOT/tools/diag/zcd-menu.sh" "$STAGE/usr/bin/zcd-menu.sh" 755
text "$ROOT/overlay/etc/zcd-0103" "$STAGE/etc/zcd-0103" 644
text "$ROOT/overlay/etc/zcd-speaker-map.conf" "$STAGE/etc/zcd-speaker-map.conf" 644
# Display and diagnostic preset only. The logo artwork stays a separate asset.
python3 -B "$ROOT/tools/audio/camsteer_preset.py" "$ROOT/tools/diag/toyota-highlander.json"
text "$ROOT/tools/diag/toyota-highlander.json" "$STAGE/etc/zcd-vehicle-preset.json" 644
# Matching saved four-corner calibrations from 0103R2, 0104 and 0105R2.
text "$ROOT/tools/ui/highlander-touch.cal" "$STAGE/etc/zcd-touch.cal" 644
# The 0103 marker is one exact line. The shared 0102 file keeps its comments.
tr -d '\r' < "$ROOT/overlay/etc/zcd-live.conf" | grep -qx 'ZCD_LIVE_PACKAGE=1'
printf 'ZCD_LIVE_PACKAGE=1\n' > "$STAGE/etc/zcd-live.conf"
test "$(cat "$STAGE/etc/zcd-0103")" = "$BUILD_ID"

fm_source="$ROOT/rootfs-overlay/usr/bin/zcd-fm-test.sh"
[ -f "$fm_source" ] || fm_source="$ROOT/overlay/usr/bin/zcd-fm-test.sh"
grep -q 'plan-fm-factory' "$fm_source"
text "$fm_source" "$STAGE/usr/diag/zcd-fm-test.sh" 755
chmod 755 "$STAGE/usr/diag/zcd-touch-choice" "$STAGE/usr/diag/zcd-fb-menu" "$STAGE/usr/diag/zcd-reg" \
	"$STAGE/usr/diag/zcd-input-watch" "$STAGE/usr/diag/zcd-panel-svc" \
	"$STAGE/usr/diag/zcd-cam-preview" "$STAGE/usr/diag/zcd-play" \
	"$STAGE/usr/diag/zcd-mcu-svc"
if [ -f "$BUILD/card-read/0087-fat-return/zcd-fm.bin" ]; then
	cp "$BUILD/card-read/0087-fat-return/zcd-fm.bin" "$STAGE/usr/diag/zcd-fm.bin"
elif [ -f "$BUILD/diag-fat/zcd-fm.bin" ]; then
	cp "$BUILD/diag-fat/zcd-fm.bin" "$STAGE/usr/diag/zcd-fm.bin"
fi
if [ -x "$ROOT/tools/audio/zcd-aux.arm" ]; then
	cp "$ROOT/tools/audio/zcd-aux.arm" "$STAGE/usr/diag/zcd-aux.bin"
elif [ -f "$BUILD/card-read/0087-fat-return/zcd-aux.bin" ]; then
	cp "$BUILD/card-read/0087-fat-return/zcd-aux.bin" "$STAGE/usr/diag/zcd-aux.bin"
fi
chmod 755 "$STAGE/usr/diag/zcd-fm.bin" "$STAGE/usr/diag/zcd-aux.bin" 2>/dev/null || true
if [ -x "$BUILD/target/usr/bin/tinymix" ]; then
	cp "$BUILD/target/usr/bin/tinymix" "$STAGE/usr/bin/tinymix"
fi
test -x "$STAGE/usr/bin/tinymix"
for tone in zcd-tone-2s.wav zcd-tone-left-2s.wav zcd-tone-right-2s.wav zcd-tone-fgain-2s.wav; do
	if [ -f "$ROOT/rootfs-overlay/usr/share/sounds/$tone" ]; then
		cp "$ROOT/rootfs-overlay/usr/share/sounds/$tone" "$STAGE/usr/share/sounds/$tone"
	elif [ -f "$ROOT/overlay/usr/share/sounds/$tone" ]; then
		cp "$ROOT/overlay/usr/share/sounds/$tone" "$STAGE/usr/share/sounds/$tone"
	fi
done
test -f "$STAGE/usr/share/sounds/zcd-tone-2s.wav"
test -f "$STAGE/usr/share/sounds/zcd-tone-left-2s.wav"
test -f "$STAGE/usr/share/sounds/zcd-tone-right-2s.wav"
test -f "$STAGE/usr/share/sounds/zcd-tone-fgain-2s.wav"
MODSRC=$BUILD/target/lib/modules/6.18.42
mkdir -p "$STAGE/lib/modules/6.18.42/kernel/drivers/media/v4l2-core" \
	"$STAGE/lib/modules/6.18.42/kernel/drivers/media/platform/sunxi/sun4i-tvd" \
	"$STAGE/lib/modules/6.18.42/kernel/drivers/staging/media/sunxi/cedrus"
cp "$MODSRC/kernel/drivers/media/v4l2-core/v4l2-jpeg.ko" \
	"$STAGE/lib/modules/6.18.42/kernel/drivers/media/v4l2-core/v4l2-jpeg.ko"
cp "$MODSRC/kernel/drivers/media/platform/sunxi/sun4i-tvd/sun4i_tvd.ko" \
	"$STAGE/lib/modules/6.18.42/kernel/drivers/media/platform/sunxi/sun4i-tvd/sun4i_tvd.ko"
cp "$MODSRC/kernel/drivers/staging/media/sunxi/cedrus/sunxi-cedrus.ko" \
	"$STAGE/lib/modules/6.18.42/kernel/drivers/staging/media/sunxi/cedrus/sunxi-cedrus.ko"
# The factory splash is packaged only when a local build supplies it.
SPLASH=${ZCD_SPLASH_ASSET:-}
if [ -n "$SPLASH" ]; then
	python3 -B "$ROOT/tools/audio/extract_toyota_splash.py" --check --outside /tmp/zcd-0106-splash-stage "$SPLASH"
	mkdir -p "$STAGE/usr/share/zcd" "$STAGE/etc"
	cp "$SPLASH" "$STAGE/etc/toyota-fallback.zsp"
	chmod 644 "$STAGE/etc/toyota-fallback.zsp"
	ln -s ../../../etc/toyota-fallback.zsp "$STAGE/usr/share/zcd/splash.zsp"
else
	echo "splash not packaged; init reads /zcd-splash.zsp from the FAT partition when present"
fi
# Highlander artwork stays local. Package it whenever the ZRGB file is present.
if [ -z "${ZCD_HIGHLANDER_ART:-}" ] && [ -f "$OUT/highlander.zrgb" ]; then
	ZCD_HIGHLANDER_ART="$OUT/highlander.zrgb"
fi
if [ -n "${ZCD_HIGHLANDER_ART:-}" ] && [ -f "$ZCD_HIGHLANDER_ART" ]; then
	mkdir -p "$STAGE/usr/share/zcd" "$STAGE/etc"
	cp "$ZCD_HIGHLANDER_ART" "$STAGE/etc/highlander-fallback.zrgb"
	chmod 644 "$STAGE/etc/highlander-fallback.zrgb"
	ln -s ../../../etc/highlander-fallback.zrgb "$STAGE/usr/share/zcd/highlander.zrgb"
fi
chmod -R a+rX "$STAGE"
{
	for pair in init:init menu:usr/bin/zcd-menu.sh guide:usr/diag/zcd-0103.sh \
		collect:usr/diag/zcd-0103-collect.sh coverage:usr/diag/zcd-0103-coverage.csv \
		mcu:usr/diag/zcd-mcu-svc aux:usr/diag/zcd-aux.bin audio:usr/diag/zcd-audio-func.sh \
		fm:usr/diag/zcd-fm-test.sh fmbin:usr/diag/zcd-fm.bin play:usr/diag/zcd-play \
		fb:usr/diag/zcd-fb-menu touch:usr/diag/zcd-touch-choice input:usr/diag/zcd-input-watch \
		panel:usr/diag/zcd-panel-svc \
		reg:usr/diag/zcd-reg camera:usr/diag/zcd-camera-preview.sh campreview:usr/diag/zcd-cam-preview \
		live:etc/zcd-live.conf fmtuner:usr/diag/zcd-fm-tuner speakermap:etc/zcd-speaker-map.conf \
		preset:etc/zcd-vehicle-preset.json ui:usr/diag/zcd-highlander \
		uish:usr/diag/zcd-ui.sh recover:usr/diag/zcd-gain-recover.sh; do
		echo "${pair%%:*} $(sha256sum "$STAGE/${pair#*:}" | awk '{print $1}')"
	done
	if [ -n "$SPLASH" ]; then
		echo "splash $(sha256sum "$STAGE/usr/share/zcd/splash.zsp" | awk '{print $1}')"
	fi
	if [ -f "$STAGE/usr/share/zcd/highlander.zrgb" ]; then
		echo "highlander $(sha256sum "$STAGE/usr/share/zcd/highlander.zrgb" | awk '{print $1}')"
	fi
} > "$STAGE/etc/zcd-0103-hashes"
cp "$STAGE/etc/zcd-0103-hashes" "$OUT/zcd-0103-hashes"

UNPACKED=$(du -sb "$STAGE" | awk '{print $1}')
echo "unpacked_bytes $UNPACKED" | tee "$OUT/memory.txt"

( cd "$STAGE" && {
	echo .
	[ -d etc ] && echo ./etc
	[ -f etc/highlander-fallback.zrgb ] && echo ./etc/highlander-fallback.zrgb
	[ -f etc/toyota-fallback.zsp ] && echo ./etc/toyota-fallback.zsp
	find . | grep -v -e '^\.$' -e '^./etc$' -e '^./etc/highlander-fallback.zrgb$' -e '^./etc/toyota-fallback.zsp$'
} | cpio -o -H newc ) > "$CPIO"
gzip -9 -c "$CPIO" > "$GZ"
echo "cpio_bytes $(wc -c < "$CPIO")" | tee -a "$OUT/memory.txt"
echo "gzip_bytes $(wc -c < "$GZ")" | tee -a "$OUT/memory.txt"
echo "available_ram_kb 26696" | tee -a "$OUT/memory.txt"
if [ "$UNPACKED" -gt $((20 * 1024 * 1024)) ]; then
	echo "FAIL unpacked initramfs exceeds 20 MB budget" | tee -a "$OUT/memory.txt"
	exit 1
fi
if [ "$(wc -c < "$GZ")" -gt $((6 * 1024 * 1024)) ]; then
	echo "FAIL compressed initramfs exceeds 6 MB load slot" | tee -a "$OUT/memory.txt"
	exit 1
fi

# Validate the bytes that were actually packaged.
CHECK=$(mktemp -d)
( cd "$CHECK" && gzip -dc "$GZ" | cpio -idm --quiet )
printf 'ZCD_LIVE_PACKAGE=1\n' | cmp - "$CHECK/etc/zcd-live.conf"
grep -qx 'ZCD_LIVE_PACKAGE=1' "$CHECK/etc/zcd-live.conf"
for f in "$CHECK"/etc/* "$CHECK"/usr/diag/*.sh "$CHECK"/usr/diag/*.csv "$CHECK/usr/bin/zcd-menu.sh"; do
	if grep -q "$(printf '\r')" "$f"; then
		echo "FAIL CR in $f"
		exit 1
	fi
done
for f in "$CHECK"/usr/diag/*.sh "$CHECK/usr/bin/zcd-menu.sh"; do
	sh -n "$f"
done
rm -rf "$CHECK"

tr -d '\r' < "$BOOTCMD" > "$OUT/f1c-boot-0103.cmd"
python3 - "$OUT/f1c-boot-0103.cmd" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
text = p.read_text()
old = "run f1c_dram_sync\n"
new = (
    "if test -e mmc 0:2 /boot/zcd-0103.flag; then "
    "echo \"0103 skip inherited DRAM header rewrite\"; "
    "else run f1c_dram_sync; fi\n"
)
if old not in text:
    raise SystemExit("missing inherited f1c_dram_sync")
p.write_text(text.replace(old, new, 1))
PY
cat >> "$OUT/f1c-boot-0103.cmd" << 'EOF'

# 0103 RAM diagnostic. Production OSTree boot stays the default when the
# flag is absent. The diagnostic path loads the 12 MHz OSTree DTB and the
# initramfs, and starts pid 1 from RAM. SD partitions are not the root.
setenv f1c_0103_halt 'echo "0103 HALT"; echo "POWER OFF THE RADIO"; while true; do sleep 30; done'
setenv f1c_0103_boot 'echo "0103 skip inherited PE4 LED pulse"; setenv bootargs "console=ttyS0,115200 vt.global_cursor_default=0 panic=0 rdinit=/init cma=28M musb_hdrc.use_dma=0 snd_soc_core.prealloc_buffer_size_kbytes=64"; echo "0103 STAGE load kernel"; if load mmc 0:2 0x80008000 ${f1c_br_kernel}; then echo "0103 STAGE kernel ${filesize}"; else echo "0103 FAIL kernel load"; run f1c_0103_halt; fi; echo "0103 STAGE load 12 MHz dtb"; if load mmc 0:2 0x80C00000 ${f1c_br_fdt}; then echo "0103 STAGE dtb ${filesize}"; else echo "0103 FAIL dtb load"; run f1c_0103_halt; fi; echo "0103 STAGE load initramfs"; if load mmc 0:2 0x81000000 /boot/zcd-0103.cpio.gz; then setenv f1c_rdsize ${filesize}; echo "0103 STAGE initramfs ${f1c_rdsize} at 0x81000000"; else echo "0103 FAIL initramfs load"; run f1c_0103_halt; fi; setenv fdt_high 0x81800000; setenv initrd_high ffffffff; echo "0103 STAGE bootz 0x80008000 0x81000000:${f1c_rdsize} 0x80C00000"; echo "0103 STAGE initrd_high ${initrd_high} fdt_high ${fdt_high}"; bootz 0x80008000 0x81000000:${f1c_rdsize} 0x80C00000; echo "0103 FAIL bootz returned"; run f1c_0103_halt'
if test -e mmc 0:2 /boot/zcd-0103.flag; then
	setenv f1c_bt_reset 'echo "0103 skip inherited PE4 LED pulse"'
	setenv bootcmd 'run f1c_0103_boot'
	setenv bootmenu_default 0
	setenv bootmenu_0 '0103 RAM diagnostic=run f1c_0103_boot'
	run f1c_0103_boot
fi
EOF

"$BUILD/host/bin/mkimage" -A arm -T script -C none -n "ZCD7106 0107R3" \
	-d "$OUT/f1c-boot-0103.cmd" "$OUT/f1c-boot-0103.scr"

echo "init_sha $(sha256sum "$STAGE/init" | awk '{print $1}')"
echo "gz_sha $(sha256sum "$GZ" | awk '{print $1}')"
echo "scr_sha $(sha256sum "$OUT/f1c-boot-0103.scr" | awk '{print $1}')"
echo "cmd_sha $(sha256sum "$OUT/f1c-boot-0103.cmd" | awk '{print $1}')"
file "$STAGE/init" "$STAGE/bin/busybox" "$STAGE/usr/diag/zcd-touch-choice" "$STAGE/usr/diag/zcd-fb-menu"
echo BUILD_0103_OK

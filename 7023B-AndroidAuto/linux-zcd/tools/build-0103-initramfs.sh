#!/bin/bash
# Build the 0103 RAM diagnostic initramfs and boot script offline.
# Does not write the SD card.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
BUILD=${ZCD_BUILD_OUTPUT:-$ROOT/output}
OUT=${ZCD_0103_OUT:-$BUILD/0103}
ARM_CC=${ARM_CC:-$BUILD/host/bin/arm-buildroot-linux-gnueabi-gcc}
BOOTCMD=${ZCD_BOOTCMD:-$ROOT/board/lctech/pi-f1c200s/uboot-menu/f1c-boot.cmd}
STAGE=$OUT/initramfs
CPIO=$OUT/zcd-0103.cpio
GZ=$OUT/zcd-0103.cpio.gz

mkdir -p "$OUT"
rm -rf "$STAGE"
mkdir -p "$STAGE/bin" "$STAGE/sbin" "$STAGE/usr/bin" "$STAGE/usr/sbin" \
	"$STAGE/usr/diag" "$STAGE/lib" "$STAGE/proc" "$STAGE/sys" "$STAGE/dev" \
	"$STAGE/tmp" "$STAGE/ram" "$STAGE/var/log" "$STAGE/mnt/zcd-boot" "$STAGE/etc" \
	"$STAGE/usr/share/sounds"

make -C "$ROOT/tools/ram" arm ARM_CC="$ARM_CC"
make -C "$ROOT/tools/diag" arm ARM_CC="$ARM_CC" \
	TINYALSA_INC="$BUILD/host/arm-buildroot-linux-gnueabi/sysroot/usr/include" \
	TINYALSA_LIB="$BUILD/target/lib"
make -C "$ROOT/tools/mcu" arm ARM_CC="$ARM_CC"
make -C "$ROOT/tools/audio" arm ARM_CC="$ARM_CC"

cp "$ROOT/tools/ram/zcd-ram-init.arm" "$STAGE/init"
chmod 755 "$STAGE/init"
cp "$BUILD/target/bin/busybox" "$STAGE/bin/busybox"
chmod 755 "$STAGE/bin/busybox"
ln -sf busybox "$STAGE/bin/sh"
for app in mount umount sync mkdir cat ls grep dd od sleep echo cp date cut \
	head awk cksum dmesg tee chmod rm mv wc tr sed uname devmem printf kill touch usleep \
	tail dirname basename stat readlink; do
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
cp "$ROOT/tools/diag/zcd-cam-preview.arm" "$STAGE/usr/diag/zcd-cam-preview"
cp "$ROOT/tools/diag/zcd-pcm-snap.arm" "$STAGE/usr/diag/zcd-pcm-snap"
cp "$ROOT/tools/diag/zcd-play.arm" "$STAGE/usr/diag/zcd-play"
cp "$ROOT/tools/diag/zcd-play.arm" "$STAGE/usr/bin/zcd-play"
cp "$ROOT/tools/diag/zcd-camera-preview.sh" "$STAGE/usr/diag/zcd-camera-preview.sh"
cp "$ROOT/tools/diag/zcd-reverse-watch.sh" "$STAGE/usr/diag/zcd-reverse-watch.sh"
cp "$ROOT/tools/diag/zcd-branding.sh" "$STAGE/usr/diag/zcd-branding.sh"
cp "$ROOT/tools/diag/zcd-0103.sh" "$STAGE/usr/diag/zcd-0103.sh"
cp "$ROOT/tools/diag/zcd-0103-collect.sh" "$STAGE/usr/diag/zcd-0103-collect.sh"
cp "$ROOT/tools/diag/zcd-0103-coverage.csv" "$STAGE/usr/diag/zcd-0103-coverage.csv"
cp "$ROOT/overlay/etc/zcd-branding.conf" "$STAGE/etc/zcd-branding.conf"
cp "$ROOT/overlay/etc/zcd-live.conf" "$STAGE/etc/zcd-live.conf"
cp "$ROOT/overlay/etc/zcd-live-sim.conf" "$STAGE/etc/zcd-live-sim.conf"
cp "$ROOT/overlay/etc/zcd-0103" "$STAGE/etc/zcd-0103"
cp "$ROOT/tools/diag/zcd-uart-map.arm" "$STAGE/usr/diag/zcd-uart-map"
cp "$ROOT/tools/mcu/zcd-uart-listen.arm" "$STAGE/usr/diag/zcd-uart-listen"
cp "$ROOT/tools/mcu/zcd-mcu-parse.arm" "$STAGE/usr/diag/zcd-mcu-parse"
cp "$ROOT/tools/mcu/zcd-mcu-svc.arm" "$STAGE/usr/diag/zcd-mcu-svc"
cp "$ROOT/tools/diag/zcd-menu.sh" "$STAGE/usr/bin/zcd-menu.sh"
cp "$ROOT/tools/diag/zcd-menu.sh" "$STAGE/usr/diag/zcd-menu.sh"
cp "$ROOT/tools/diag/zcd-audio-listen.sh" "$STAGE/usr/bin/zcd-audio-listen.sh"
cp "$ROOT/tools/diag/zcd-audio-listen.sh" "$STAGE/usr/diag/zcd-audio-listen.sh"
cp "$ROOT/tools/diag/zcd-audio-func.sh" "$STAGE/usr/bin/zcd-audio-func.sh"
cp "$ROOT/tools/diag/zcd-audio-func.sh" "$STAGE/usr/diag/zcd-audio-func.sh"
cp "$BUILD/target-touch-cal.txt" "$STAGE/etc/zcd-touch.cal"
chmod 755 "$STAGE/usr/diag/"* "$STAGE/usr/bin/zcd-menu.sh" "$STAGE/usr/bin/zcd-audio-listen.sh" "$STAGE/usr/bin/zcd-audio-func.sh"

for helper in zcd-fm-identify.sh zcd-fm-test.sh zcd-audio-test.sh usb-observe zcd-hw-observe; do
	if [ "$helper" = zcd-fm-test.sh ]; then
		fm_source="$ROOT/rootfs-overlay/usr/bin/$helper"
		[ -f "$fm_source" ] || fm_source="$ROOT/overlay/usr/bin/$helper"
		grep -q 'FM second listen skipped after standby' "$fm_source" || exit 1
		sed 's/\r$//' "$fm_source" > "$STAGE/usr/diag/$helper"
		chmod 755 "$STAGE/usr/diag/$helper"
	elif [ -f "$BUILD/diag-fat/$helper" ]; then
		cp "$BUILD/diag-fat/$helper" "$STAGE/usr/diag/$helper"
	elif [ -f "$BUILD/card-read/0087-fat-return/$helper" ]; then
		cp "$BUILD/card-read/0087-fat-return/$helper" "$STAGE/usr/diag/$helper"
	fi
done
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
if [ -x "$BUILD/target/usr/bin/tinyplay" ]; then
	cp "$BUILD/target/usr/bin/tinyplay" "$STAGE/usr/bin/tinyplay"
fi
for tone in zcd-tone-low.wav zcd-tone-left.wav zcd-tone-right.wav \
	zcd-tone-2s.wav zcd-tone-left-2s.wav zcd-tone-right-2s.wav zcd-tone.wav; do
	if [ -f "$ROOT/rootfs-overlay/usr/share/sounds/$tone" ]; then
		cp "$ROOT/rootfs-overlay/usr/share/sounds/$tone" "$STAGE/usr/share/sounds/$tone"
	elif [ -f "$ROOT/overlay/usr/share/sounds/$tone" ]; then
		cp "$ROOT/overlay/usr/share/sounds/$tone" "$STAGE/usr/share/sounds/$tone"
	fi
done
test -f "$STAGE/usr/share/sounds/zcd-tone-2s.wav"
test -f "$STAGE/usr/share/sounds/zcd-tone-left-2s.wav"
test -f "$STAGE/usr/share/sounds/zcd-tone-right-2s.wav"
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
chmod -R a+rX "$STAGE"
{
	echo "init $(sha256sum "$STAGE/init" | awk '{print $1}')"
	echo "menu $(sha256sum "$STAGE/usr/bin/zcd-menu.sh" | awk '{print $1}')"
	echo "guide $(sha256sum "$STAGE/usr/diag/zcd-0103.sh" | awk '{print $1}')"
	echo "mcu $(sha256sum "$STAGE/usr/diag/zcd-mcu-svc" | awk '{print $1}')"
	echo "aux $(sha256sum "$STAGE/usr/diag/zcd-aux.bin" | awk '{print $1}')"
	echo "play $(sha256sum "$STAGE/usr/diag/zcd-play" | awk '{print $1}')"
	echo "fb $(sha256sum "$STAGE/usr/diag/zcd-fb-menu" | awk '{print $1}')"
} > "$STAGE/etc/zcd-0103-hashes"

UNPACKED=$(du -sb "$STAGE" | awk '{print $1}')
echo "unpacked_bytes $UNPACKED" | tee "$OUT/memory.txt"

( cd "$STAGE" && find . | cpio -o -H newc ) > "$CPIO"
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

cp "$BOOTCMD" "$OUT/f1c-boot-0103.cmd"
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
setenv f1c_0103_boot 'echo "0103 skip inherited PE4 LED pulse"; setenv bootargs "console=ttyS0,115200 console=tty0 panic=0 rdinit=/init cma=28M musb_hdrc.use_dma=0 snd_soc_core.prealloc_buffer_size_kbytes=64"; echo "0103 STAGE load kernel"; if load mmc 0:2 0x80008000 ${f1c_br_kernel}; then echo "0103 STAGE kernel ${filesize}"; else echo "0103 FAIL kernel load"; run f1c_0103_halt; fi; echo "0103 STAGE load 12 MHz dtb"; if load mmc 0:2 0x80C00000 ${f1c_br_fdt}; then echo "0103 STAGE dtb ${filesize}"; else echo "0103 FAIL dtb load"; run f1c_0103_halt; fi; echo "0103 STAGE load initramfs"; if load mmc 0:2 0x81000000 /boot/zcd-0103.cpio.gz; then setenv f1c_rdsize ${filesize}; echo "0103 STAGE initramfs ${f1c_rdsize} at 0x81000000"; else echo "0103 FAIL initramfs load"; run f1c_0103_halt; fi; setenv fdt_high 0x81800000; setenv initrd_high ffffffff; echo "0103 STAGE bootz 0x80008000 0x81000000:${f1c_rdsize} 0x80C00000"; echo "0103 STAGE initrd_high ${initrd_high} fdt_high ${fdt_high}"; bootz 0x80008000 0x81000000:${f1c_rdsize} 0x80C00000; echo "0103 FAIL bootz returned"; run f1c_0103_halt'
if test -e mmc 0:2 /boot/zcd-0103.flag; then
	setenv f1c_bt_reset 'echo "0103 skip inherited PE4 LED pulse"'
	setenv bootcmd 'run f1c_0103_boot'
	setenv bootmenu_default 0
	setenv bootmenu_0 '0103 RAM diagnostic=run f1c_0103_boot'
	run f1c_0103_boot
fi
EOF

"$BUILD/host/bin/mkimage" -A arm -T script -C none -n "ZCD7106 0103" \
	-d "$OUT/f1c-boot-0103.cmd" "$OUT/f1c-boot-0103.scr"

echo "init_sha $(sha256sum "$STAGE/init" | awk '{print $1}')"
echo "gz_sha $(sha256sum "$GZ" | awk '{print $1}')"
echo "scr_sha $(sha256sum "$OUT/f1c-boot-0103.scr" | awk '{print $1}')"
file "$STAGE/init" "$STAGE/bin/busybox" "$STAGE/usr/diag/zcd-touch-choice" "$STAGE/usr/diag/zcd-fb-menu"
echo BUILD_0103_OK

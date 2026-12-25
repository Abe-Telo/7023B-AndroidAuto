#!/bin/bash
# Host validation for the 0092 RAM diagnostic. Does not write the SD card.
# Graphical buttons must execute through the production dispatch path.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
OUT=$ROOT/output/0092

"$ROOT/tools/host-0088.sh"

test "$("$ROOT/tools/diag/zcd-touch-choice" --map-y 853 --min 0 --max 4095 --rows 12)" = "3"
test "$("$ROOT/tools/diag/zcd-touch-choice" --map-y 1429 --min 0 --max 4095 --rows 12)" = "5"
test "$("$ROOT/tools/diag/zcd-touch-choice" --calibrate 200 200 3800 200 200 3800 3800 3800)" = "swap=0 invert_x=0 invert_y=0"
test "$("$ROOT/tools/diag/zcd-touch-choice" --map-x 2048 --min 0 --max 4095)" = "400"
grep -q 'One intentional press-and-release is one action' "$ROOT/tools/diag/zcd-touch-choice.c"
grep -q 'armed' "$ROOT/tools/diag/zcd-touch-choice.c"
PRESS=${TMPDIR:-/tmp}/zcd-touch-press-0092
rm -rf "$PRESS"
mkdir -p "$PRESS"
printf 'already_down\nup\n' > "$PRESS/held.txt"
if "$ROOT/tools/diag/zcd-touch-choice" --xy --host-replay "$PRESS/held.txt" > "$PRESS/held.out"; then
	echo "FAIL already-down finger produced a selection"
	exit 1
fi
test ! -s "$PRESS/held.out"
printf 'down 2048 1024\nup\n' > "$PRESS/unarmed.txt"
if "$ROOT/tools/diag/zcd-touch-choice" --xy --host-replay "$PRESS/unarmed.txt" > "$PRESS/unarmed.out"; then
	echo "FAIL press before idle arm produced a selection"
	exit 1
fi
printf 'idle\ndown 2048 1024\nup\ndown 2048 1024\nup\n' > "$PRESS/once.txt"
test "$("$ROOT/tools/diag/zcd-touch-choice" --xy --host-replay "$PRESS/once.txt")" = "400 120"
echo "PASS press_release_one_action"

# 4 columns x 3 rows. Button width 187, height 132. Layout is unchanged from 0090.
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 103 120)" = "fm"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 300 120)" = "audio"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 497 120)" = "bt"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 694 120)" = "mcu"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 103 262)" = "controls"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 300 262)" = "touch"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 497 262)" = "camera"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 694 262)" = "usb"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 103 404)" = "sd"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 300 404)" = "runall"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 497 404)" = "finish"
test -z "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 200 120)"
test -z "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 103 20)"
test -z "$("$ROOT/tools/diag/zcd-fb-menu" --hit-menu 694 404)"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-actions 136 155)" = "start"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-actions 400 155)" = "stop"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-actions 660 155)" = "repeat"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-actions 136 360)" = "back"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-actions 400 360)" = "home"
test -z "$("$ROOT/tools/diag/zcd-fb-menu" --hit-actions 140 25)"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-confirm 200 280)" = "confirm"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-confirm 600 280)" = "cancel"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-heard 200 220)" = "heard"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-heard 600 220)" = "notheard"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-heard 200 380)" = "repeat"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-heard 600 380)" = "skip"
test -z "$("$ROOT/tools/diag/zcd-fb-menu" --hit-heard 400 40)"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-continue 400 410)" = "continue"
test -z "$("$ROOT/tools/diag/zcd-fb-menu" --hit-continue 400 200)"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-result 200 410)" = "repeat"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-result 600 410)" = "home"
test -z "$("$ROOT/tools/diag/zcd-fb-menu" --hit-result 140 25)"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-stop 400 410)" = "stop"
test -z "$("$ROOT/tools/diag/zcd-fb-menu" --hit-stop 140 25)"

if grep -n 'echo "\$\*"' "$ROOT/tools/diag/zcd-menu.sh" | grep -q 'log()'; then
	echo "FAIL log() still prints to stdout"
	exit 1
fi
python3 - <<'PY'
from pathlib import Path
text = Path("/src/tools/diag/zcd-menu.sh").read_text()
start = text.index("log() {")
end = text.index("}", start)
body = text[start:end]
assert 'echo "$*" >> "$LOG"' in body
assert body.count("echo") == 1, body
print("log_stdout_separated")
PY

mkdir -p "$OUT"
"$ROOT/tools/diag/zcd-fb-menu" --host --ppm "$OUT/menu.ppm" --menu
"$ROOT/tools/diag/zcd-fb-menu" --host --ppm "$OUT/cal-result.ppm" --cal-result \
	"raw_x=2048 raw_y=1024 x=400 y=120 row=4" "swap=0 invert_x=0 invert_y=0"
"$ROOT/tools/diag/zcd-fb-menu" --host --ppm "$OUT/actions.ppm" --actions "FM RADIO"
"$ROOT/tools/diag/zcd-fb-menu" --host --ppm "$OUT/confirm.ppm" --confirm
"$ROOT/tools/diag/zcd-fb-menu" --host --ppm "$OUT/heard.ppm" --heard "CODEC TONE"
"$ROOT/tools/diag/zcd-fb-menu" --host --ppm "$OUT/test-result.ppm" --test-result \
	"FM RADIO" "PASS" "PASS" "fm status rssi=118 stereo=1" "fm reception established"
"$ROOT/tools/diag/zcd-fb-menu" --host --ppm "$OUT/running.ppm" --running \
	"FM RADIO" "LIVE RSSI WAIT" "WLTW 106.7"
"$ROOT/tools/diag/zcd-fb-menu" --host --ppm "$OUT/safe-remove.ppm" --safe-remove
python3 - <<'PY'
from pathlib import Path

def ppm_size(path):
    data = Path(path).read_bytes()
    assert data.startswith(b"P6\n"), path
    header, rest = data.split(b"\n255\n", 1)
    parts = header.decode().split()
    w, h = int(parts[1]), int(parts[2])
    assert w == 800 and h == 480, (path, w, h)
    assert len(rest) == w * h * 3
    return rest

menu = ppm_size("/src/output/0092/menu.ppm")
def pix(buf, x, y):
    i = (y * 800 + x) * 3
    return buf[i], buf[i+1], buf[i+2]
title = pix(menu, 20, 20)
fm = pix(menu, 103, 120)
gap = pix(menu, 200, 120)
assert title[2] < 80, title
assert fm[2] > 120, fm
assert gap[2] < 80, gap
print("menu_ppm 800x480 large_buttons")
result = ppm_size("/src/output/0092/cal-result.ppm")
cont = pix(result, 400, 410)
assert cont[2] > 120, cont
print("cal_result_ppm continue_button")
PY

make -C "$ROOT/tools/audio" all
make -C "$ROOT/tools/diag" all
"$ROOT/tools/audio/zcd-aux" plan-vol --vol 30 | grep -q 'cmd 0x09'
"$ROOT/tools/audio/zcd-aux" plan-fm --vol 30 | grep -q 'cmd 0x42'
"$ROOT/tools/audio/zcd-aux" plan-aux --vol 30 | grep -q 'cmd 0x41'
"$ROOT/tools/audio/zcd-aux" plan-bt --vol 30 | grep -q 'cmd 0x50'
"$ROOT/tools/audio/test_zcd_aux_proto"
if "$ROOT/tools/diag/zcd-reg" write 0x01C20810 0; then
	echo "FAIL zcd-reg accepted a non-codec register"
	exit 1
fi
LISTEN=${TMPDIR:-/tmp}/zcd-audio-listen-0092
rm -rf "$LISTEN"
mkdir -p "$LISTEN"
ZCD_HOST_TEST=1 ZCD_LOGROOT="$LISTEN" /bin/sh "$ROOT/tools/diag/zcd-audio-listen.sh" codec-tone
ZCD_HOST_TEST=1 ZCD_LOGROOT="$LISTEN" /bin/sh "$ROOT/tools/diag/zcd-audio-listen.sh" aux-tone
ZCD_HOST_TEST=1 ZCD_LOGROOT="$LISTEN" /bin/sh "$ROOT/tools/diag/zcd-audio-listen.sh" fm-listen
ZCD_HOST_TEST=1 ZCD_LOGROOT="$LISTEN" /bin/sh "$ROOT/tools/diag/zcd-audio-listen.sh" bt-listen
ZCD_HOST_TEST=1 ZCD_LOGROOT="$LISTEN" /bin/sh "$ROOT/tools/diag/zcd-audio-listen.sh" line-listen
grep -q 'AUDIO STEP codec-tone done' "$LISTEN/audio-commands.log"
grep -q 'AUDIO STEP aux-tone done' "$LISTEN/audio-commands.log"
grep -q 'AUDIO STEP fm-listen done' "$LISTEN/audio-commands.log"
grep -q 'AUDIO STEP bt-listen done' "$LISTEN/audio-commands.log"
grep -q 'AUDIO STEP line-listen done' "$LISTEN/audio-commands.log"
grep -q 'plan-vol --vol 30' "$LISTEN/audio-commands.log"
grep -q 'plan-bt --vol 30' "$LISTEN/audio-commands.log"
grep -q 'plan-aux --vol 30' "$LISTEN/audio-commands.log"
grep -q 'repeats=4' "$LISTEN/audio-commands.log"
grep -q 'VOLUME start muted then ramp to 30' "$LISTEN/audio-commands.log"
grep -q 'REGISTER before-codec' "$LISTEN/audio-commands.log"
grep -q 'AUDIO STEP codec-tone source DAC' "$LISTEN/audio-commands.log"
grep -q 'AUDIO STEP bt-listen CAR-KIT source 0x50' "$LISTEN/audio-commands.log"
grep -q 'AUDIO STEP line-listen source 0x41' "$LISTEN/audio-commands.log"
grep -q 'helper.err' "$ROOT/tools/diag/zcd-menu.sh"
grep -q 'Tap the $_corner corner' "$ROOT/tools/diag/zcd-menu.sh"
"$ROOT/tools/diag/zcd-fb-menu" --hit-heard 200 220 | grep -q heard
"$ROOT/tools/diag/zcd-fb-menu" --hit-heard 600 220 | grep -q notheard
"$ROOT/tools/diag/zcd-fb-menu" --hit-heard 200 380 | grep -q repeat
"$ROOT/tools/diag/zcd-fb-menu" --hit-heard 600 380 | grep -q skip
"$ROOT/tools/diag/zcd-fb-menu" --hit-ready 200 280 | grep -q ready
"$ROOT/tools/diag/zcd-fb-menu" --hit-ready 600 280 | grep -q skip
"$ROOT/tools/diag/zcd-input-watch" --host-test | grep -q 'input-watch host-test'
echo "PASS audio_listen_host"

WORK=${TMPDIR:-/tmp}/zcd-menu-host-0092-ram
rm -rf "$WORK"
mkdir -p "$WORK/boot" "$WORK/log"
cp "$ROOT/tools/mcu/zcd-uart-listen" "$WORK/boot/zcd-uart-listen"
cp "$ROOT/tools/diag/zcd-uart-map" "$WORK/boot/zcd-uart-map"
cp "$ROOT/tools/diag/zcd-touch-choice" "$WORK/boot/zcd-touch-choice"
cp "$ROOT/tools/diag/zcd-fb-menu" "$WORK/boot/zcd-fb-menu"
cp "$ROOT/tools/diag/zcd-audio-listen.sh" "$WORK/boot/zcd-audio-listen.sh"
cp "$ROOT/tools/audio/zcd-aux" "$WORK/boot/zcd-aux"
cp "$ROOT/output/decode-0087-dtb-uart.dts" "$WORK/boot/uart.dts"
cp "$ROOT/output/card-read/extract-0086-return/p3/messages" "$WORK/boot/uart-dmesg.txt"
chmod 755 "$WORK/boot/"*
ZCD_HOST_TEST=1 ZCD_FINISH_CONFIRM=1 ZCD_BOOTMNT="$WORK/boot" ZCD_LOGROOT="$WORK/log" \
	ZCD_MENU_ACTIONS='start back' ZCD_MENU_SCRIPT='10 12' \
	/bin/sh "$ROOT/tools/diag/zcd-menu.sh"
grep -q 'STEP OK touchcal' "$WORK/log/menu.log"
grep -q 'STEP OK runall' "$WORK/log/menu.log"
grep -q 'FINISH confirmed' "$WORK/log/menu.log"
grep -q 'AUDIO listen skipped' "$WORK/log/menu.log"
test "$(cat "$WORK/log/audio.diag")" = "PASS"

# Production dispatch: each graphical button must execute its function.
DISP=${TMPDIR:-/tmp}/zcd-menu-host-0092-dispatch
rm -rf "$DISP"
mkdir -p "$DISP/boot" "$DISP/log" "$DISP/sd"
cp "$WORK/boot/"* "$DISP/boot/"
cat > "$DISP/taps.txt" << 'EOF'
400 410
200 120
103 120
136 155
600 410
136 360
300 120
136 155
600 220
200 220
600 220
200 280
600 220
600 280
600 410
136 360
497 120
136 155
600 410
136 360
694 120
136 155
600 410
136 360
103 262
136 155
600 410
136 360
300 262
136 155
600 410
136 360
497 262
136 155
600 410
136 360
694 262
136 155
600 410
136 360
103 404
136 155
600 410
136 360
103 120
400 155
136 360
103 120
660 155
600 410
136 360
300 120
136 360
694 120
400 360
103 120
136 155
400 410
600 410
136 360
300 404
600 410
497 404
600 280
497 404
200 280
EOF
ZCD_DISPATCH_TEST=1 ZCD_BOOTMNT="$DISP/boot" ZCD_LOGROOT="$DISP/log" \
	ZCD_SDLOG="$DISP/sd" ZCD_TOUCH_XY="$DISP/taps.txt" \
	/bin/sh "$ROOT/tools/diag/zcd-menu.sh" > "$DISP/stdout.txt" 2> "$DISP/stderr.txt"
if grep -q 'ignored choice' "$DISP/log/menu.log"; then
	echo "FAIL production dispatch ignored a graphical button"
	exit 1
fi
if grep -q 'tap menu' "$DISP/stdout.txt"; then
	echo "FAIL button selection stdout still contains diagnostic log lines"
	exit 1
fi
grep -q 'CONTINUE after calibration result' "$DISP/log/menu.log"
grep -q 'tap menu x=200 y=120 missed button' "$DISP/log/menu.log"
grep -q 'tap menu x=103 y=120 hit=fm' "$DISP/log/menu.log"
grep -q 'tap menu x=300 y=120 hit=audio' "$DISP/log/menu.log"
grep -q 'tap menu x=497 y=120 hit=bt' "$DISP/log/menu.log"
grep -q 'tap menu x=694 y=120 hit=mcu' "$DISP/log/menu.log"
grep -q 'tap menu x=103 y=262 hit=controls' "$DISP/log/menu.log"
grep -q 'tap menu x=300 y=262 hit=touch' "$DISP/log/menu.log"
grep -q 'tap menu x=497 y=262 hit=camera' "$DISP/log/menu.log"
grep -q 'tap menu x=694 y=262 hit=usb' "$DISP/log/menu.log"
grep -q 'tap menu x=103 y=404 hit=sd' "$DISP/log/menu.log"
grep -q 'tap menu x=300 y=404 hit=runall' "$DISP/log/menu.log"
grep -q 'tap menu x=497 y=404 hit=finish' "$DISP/log/menu.log"
grep -q 'tap actions x=136 y=155 hit=start' "$DISP/log/menu.log"
grep -q 'tap actions x=400 y=155 hit=stop' "$DISP/log/menu.log"
grep -q 'tap actions x=660 y=155 hit=repeat' "$DISP/log/menu.log"
grep -q 'tap actions x=136 y=360 hit=back' "$DISP/log/menu.log"
grep -q 'tap actions x=400 y=360 hit=home' "$DISP/log/menu.log"
grep -q 'tap confirm x=200 y=280 hit=confirm' "$DISP/log/menu.log"
grep -q 'tap confirm x=600 y=280 hit=cancel' "$DISP/log/menu.log"
grep -q 'STEP OK fm' "$DISP/log/menu.log"
grep -q 'STEP OK audio' "$DISP/log/menu.log"
grep -q 'tap heard x=600 y=220 hit=notheard step=CODEC TONE' "$DISP/log/menu.log"
grep -q 'tap heard x=200 y=220 hit=heard step=AUXDEVICE TONE' "$DISP/log/menu.log"
grep -q 'tap heard x=600 y=220 hit=notheard step=FM 106.7' "$DISP/log/menu.log"
grep -q 'tap ready x=200 y=280 hit=ready step=PLAY CAR-KIT AUDIO' "$DISP/log/menu.log"
grep -q 'tap heard x=600 y=220 hit=notheard step=PLAY CAR-KIT AUDIO' "$DISP/log/menu.log"
grep -q 'tap ready x=600 y=280 hit=skip step=LINE IN CABLE' "$DISP/log/menu.log"
grep -q 'AUDIO HEARD aux-tone' "$DISP/log/menu.log"
grep -q 'AUDIO SKIP line-listen' "$DISP/log/menu.log"
grep -q 'AUDIO NOT HEARD codec-tone' "$DISP/log/menu.log"
grep -q 'AUDIO NOT HEARD bt-listen' "$DISP/log/menu.log"
grep -q 'AUDIO listen skipped' "$DISP/log/menu.log"
grep -q 'STEP OK bt' "$DISP/log/menu.log"
grep -q 'STEP OK mcu' "$DISP/log/menu.log"
grep -q 'STEP OK controls' "$DISP/log/menu.log"
grep -q 'STEP OK touch' "$DISP/log/menu.log"
grep -q 'STEP OK camera' "$DISP/log/menu.log"
grep -q 'STEP OK usb' "$DISP/log/menu.log"
grep -q 'STEP OK sd' "$DISP/log/menu.log"
grep -q 'STEP OK runall' "$DISP/log/menu.log"
grep -q 'STOP fm' "$DISP/log/menu.log"
grep -q 'STOP fm during run' "$DISP/log/menu.log"
grep -q 'BACK fm' "$DISP/log/menu.log"
grep -q 'BACK audio' "$DISP/log/menu.log"
grep -q 'HOME fm' "$DISP/log/menu.log"
grep -q 'HOME mcu' "$DISP/log/menu.log"
grep -q 'FINISH cancelled' "$DISP/log/menu.log"
grep -q 'FINISH confirmed' "$DISP/log/menu.log"
grep -q 'MENU FM START' "$DISP/log/menu.log"
grep -q 'MENU AUDIO START' "$DISP/log/menu.log"
grep -q 'MENU BLUETOOTH START' "$DISP/log/menu.log"
grep -q 'MENU MCU UART START' "$DISP/log/menu.log"
grep -q 'MENU CONTROLS START' "$DISP/log/menu.log"
grep -q 'MENU TOUCH START' "$DISP/log/menu.log"
grep -q 'MENU CAMERA START' "$DISP/log/menu.log"
grep -q 'MENU USB START' "$DISP/log/menu.log"
grep -q 'MENU SD START' "$DISP/log/menu.log"
grep -q 'RUN ALL independent tests' "$DISP/log/menu.log"
grep -q 'SD SAVE OK' "$DISP/log/menu.log"
test "$(cat "$DISP/sd/fm.diag")" = "PASS"
test "$(cat "$DISP/sd/audio.diag")" = "PASS"
test "$(cat "$DISP/sd/audio.hw")" = "UNKNOWN"
python3 - <<'PY'
from pathlib import Path
text = Path("/tmp/zcd-menu-host-0092-dispatch/log/menu.log").read_text()
runall = text.index("RUN ALL independent tests")
need = [
    "tap menu x=103 y=120 hit=fm",
    "MENU FM START",
    "STEP OK fm",
    "tap menu x=300 y=120 hit=audio",
    "MENU AUDIO START",
    "STEP OK audio",
    "tap menu x=497 y=120 hit=bt",
    "MENU BLUETOOTH START",
    "STEP OK bt",
    "tap menu x=694 y=120 hit=mcu",
    "MENU MCU UART START",
    "STEP OK mcu",
    "tap menu x=103 y=262 hit=controls",
    "MENU CONTROLS START",
    "STEP OK controls",
    "tap menu x=300 y=262 hit=touch",
    "MENU TOUCH START",
    "STEP OK touch",
    "tap menu x=497 y=262 hit=camera",
    "MENU CAMERA START",
    "STEP OK camera",
    "tap menu x=694 y=262 hit=usb",
    "MENU USB START",
    "STEP OK usb",
    "tap menu x=103 y=404 hit=sd",
    "MENU SD START",
    "STEP OK sd",
    "BACK fm",
    "BACK audio",
    "HOME mcu",
    "STOP fm during run",
]
for item in need:
    pos = text.index(item)
    assert pos < runall, item
print("each_button_ran_before_runall")
PY
# REPEAT on the FM action screen starts FM a second time after the first START/BACK path.
test "$(grep -c 'MENU FM START' "$DISP/log/menu.log")" -eq 2
echo "PASS production_dispatch"

# Log-write failure must not flood stderr or block FINISH.
FAILLOG=${TMPDIR:-/tmp}/zcd-menu-host-0092-logfail
rm -rf "$FAILLOG"
mkdir -p "$FAILLOG/boot" "$FAILLOG/sd"
cp "$WORK/boot/"* "$FAILLOG/boot/"
printf '400 410\n497 404\n200 280\n' > "$FAILLOG/taps.txt"
# LOGROOT parent is a file, so menu.log cannot be created.
echo blocked > "$FAILLOG/notadir"
ZCD_DISPATCH_TEST=1 ZCD_BOOTMNT="$FAILLOG/boot" ZCD_LOGROOT="$FAILLOG/notadir/log" \
	ZCD_SDLOG="$FAILLOG/sd" ZCD_TOUCH_XY="$FAILLOG/taps.txt" \
	/bin/sh "$ROOT/tools/diag/zcd-menu.sh" > "$FAILLOG/stdout.txt" 2> "$FAILLOG/stderr.txt" || true
if grep -q "can't create" "$FAILLOG/stderr.txt"; then
	echo "FAIL log-write errors flooded stderr"
	exit 1
fi
if [ "$(grep -c "can't create" "$FAILLOG/stderr.txt" || true)" -gt 0 ]; then
	echo "FAIL repeated log-write errors"
	exit 1
fi
echo "PASS log_write_fail_contained"

test -f "$OUT/zcd-0092.cpio.gz"
test -f "$OUT/f1c-boot-0092.cmd"
test -f "$OUT/f1c-boot-0092.scr"
grep -q 'setenv f1c_rdsize ${filesize}' "$OUT/f1c-boot-0092.cmd"
grep -q 'bootz 0x80008000 0x81000000:${f1c_rdsize} 0x80C00000' "$OUT/f1c-boot-0092.cmd"
grep -q 'initrd_high ffffffff' "$OUT/f1c-boot-0092.cmd"
grep -q 'panic=0' "$OUT/f1c-boot-0092.cmd"
grep -q 'rdinit=/init' "$OUT/f1c-boot-0092.cmd"
grep -q '0092 FAIL bootz returned' "$OUT/f1c-boot-0092.cmd"
grep -q 'POWER OFF THE RADIO' "$OUT/f1c-boot-0092.cmd"
if grep 'f1c_0092_boot' "$OUT/f1c-boot-0092.cmd" | grep -q 'root=/dev/mmcblk0p2'; then
	echo "FAIL 0092 diagnostic boot adds SD root"
	exit 1
fi
if grep 'f1c_0092_boot' "$OUT/f1c-boot-0092.cmd" | grep -q 'panic=30'; then
	echo "FAIL 0092 diagnostic boot still reboots on panic"
	exit 1
fi
if grep 'f1c_0092_boot' "$OUT/f1c-boot-0092.cmd" | grep -q 'initrd_high 0x81800000'; then
	echo "FAIL 0092 still relocates initramfs into the FDT window"
	exit 1
fi
grep -q 'bootz 0x80008000 - 0x80C00000' "$OUT/f1c-boot-0092.cmd"

python3 - <<'PY'
from pathlib import Path
scr = Path("/src/output/0092/f1c-boot-0092.scr").read_bytes()
text = scr[72:]
need = [
    b"setenv f1c_rdsize ${filesize}",
    b"bootz 0x80008000 0x81000000:${f1c_rdsize} 0x80C00000",
    b"initrd_high ffffffff",
    b"panic=0",
    b"rdinit=/init",
    b"0092 FAIL bootz returned",
]
for n in need:
    assert n in text, n
    print("scr", n.decode())
assert b"root=/dev/mmcblk0p2" not in text.split(b"f1c_0092_boot", 1)[1]
print("scr_0092_boot_line_ok")
PY

cpio -it < "$OUT/zcd-0092.cpio" > "$OUT/initramfs.list"
grep -qx 'init' "$OUT/initramfs.list"
grep -qx 'bin/busybox' "$OUT/initramfs.list"
grep -qx 'usr/bin/zcd-menu.sh' "$OUT/initramfs.list"
grep -qx 'usr/diag/zcd-touch-choice' "$OUT/initramfs.list"
grep -qx 'usr/diag/zcd-fb-menu' "$OUT/initramfs.list"
grep -qx 'usr/diag/zcd-reg' "$OUT/initramfs.list"
grep -qx 'usr/diag/zcd-audio-listen.sh' "$OUT/initramfs.list"
grep -qx 'usr/bin/tinyplay' "$OUT/initramfs.list"
grep -qx 'usr/bin/tinymix' "$OUT/initramfs.list"
grep -qx 'usr/share/sounds/zcd-tone-low.wav' "$OUT/initramfs.list"
grep -qx 'bin/devmem' "$OUT/initramfs.list"
grep -qx 'usr/bin/i2cdetect' "$OUT/initramfs.list"
grep -qx 'usr/bin/i2cset' "$OUT/initramfs.list"
grep -qx 'usr/bin/i2cdump' "$OUT/initramfs.list"
grep -qx 'usr/diag/zcd-input-watch' "$OUT/initramfs.list"
grep -qx 'usr/diag/zcd-aux.bin' "$OUT/initramfs.list"
grep -qx 'usr/diag/zcd-fm.bin' "$OUT/initramfs.list"
grep -qx 'usr/diag/zcd-uart-listen' "$OUT/initramfs.list"
grep -qx 'lib/libc.so.6' "$OUT/initramfs.list"
file "$OUT/initramfs/init" | grep -q 'statically linked'
file "$OUT/initramfs/init" | grep -q 'ARM'
file "$OUT/initramfs/usr/diag/zcd-fb-menu" | grep -q 'ARM'
test -x "$OUT/initramfs/init"
test -e "$OUT/initramfs/bin/devmem"
test -x "$OUT/initramfs/bin/devmem"
test -e "$OUT/initramfs/usr/bin/i2cdetect"
test -x "$OUT/initramfs/usr/bin/i2cdetect"
test -e "$OUT/initramfs/usr/bin/i2cset"
test -x "$OUT/initramfs/usr/bin/i2cdump"
test -x "$OUT/initramfs/usr/diag/zcd-input-watch"
gzip -t "$OUT/zcd-0092.cpio.gz"
grep -q 'ZCD7106-20261224-0092' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'UI volume 30' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'NOT HEARD' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'preview not implemented' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'DID YOU HEAR THAT?' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q '/ram/$REV' "$OUT/initramfs/usr/bin/zcd-menu.sh"

python3 - <<'PY'
from pathlib import Path
import zlib
raw = zlib.decompress(Path("/src/output/images/zImage").read_bytes()[27605:], 16 + zlib.MAX_WBITS)
assert b"Unpacking initramfs" in raw
assert b"rdinit=" in raw
cfg_start = raw.find(b"IKCFG_ST")
cfg_end = raw.find(b"IKCFG_ED")
import gzip
cfg = gzip.decompress(raw[cfg_start+8:cfg_end]).decode()
assert "CONFIG_BLK_DEV_INITRD=y" in cfg
assert "CONFIG_RD_GZIP=y" in cfg
print("kernel_external_gzip_initramfs yes")
gz = Path("/src/output/0092/zcd-0092.cpio.gz").read_bytes()
assert gz[:2] == b"\x1f\x8b"
print("initramfs_gzip yes", len(gz))
initrd_start = 0x81000000
initrd_end = initrd_start + len(gz)
decomp_end = 0x80d162d0
fdt_reloc = 0x817fa000
cma = 0x82400000
assert initrd_start >= decomp_end
assert initrd_end < fdt_reloc
assert initrd_end < cma
print(f"inplace_initrd 0x{initrd_start:08x}-0x{initrd_end:08x}")
print("ADDRESS_0092_OK")
PY

IMG=$OUT/workflow.ext4
rm -f "$IMG"
dd if=/dev/zero of="$IMG" bs=1M count=8 status=none
mkfs.ext4 -F -q "$IMG"
LOOP=$(losetup -f --show "$IMG")
cleanup() { losetup -d "$LOOP" 2>/dev/null || true; }
trap cleanup EXIT
unshare --fork --pid --mount-proc "$ROOT/tools/ram/zcd-ram-init" --workflow-test --data "$LOOP" \
	| tee "$OUT/workflow.txt"
grep -q 'SAFE TO REMOVE SD CARD' "$OUT/workflow.txt"
mkdir -p "$OUT/workflow-mnt"
mount "$LOOP" "$OUT/workflow-mnt"
grep -q '0092 workflow result' "$OUT/workflow-mnt/result.txt"
umount "$OUT/workflow-mnt"

unshare --fork --pid --mount-proc "$ROOT/tools/ram/zcd-ram-init" --workflow-fail --data "$LOOP" \
	| tee "$OUT/workflow-fail.txt" || true
grep -q 'SAFE DETACH FAILED' "$OUT/workflow-fail.txt"
grep -q 'DO NOT REMOVE THE SD CARD' "$OUT/workflow-fail.txt"
if grep -q 'SAFE TO REMOVE SD CARD' "$OUT/workflow-fail.txt"; then
	echo "FAIL failed detach still said safe to remove"
	exit 1
fi

# Offline listen-only MCU parse of the saved UART2 capture. No transmit.
"$ROOT/tools/mcu/zcd-mcu-parse" "$ROOT/output/card-read/extract-0081/uart2-raw.bin" \
	| tee "$OUT/mcu-parse-uart2.txt"
if "$ROOT/tools/mcu/zcd-uart-listen" --transmit; then
	echo "FAIL listen helper accepted transmit"
	exit 1
fi

UNPACKED=$(awk '/unpacked_bytes/ {print $2}' "$OUT/memory.txt")
test "$UNPACKED" -lt $((20 * 1024 * 1024))
echo "PASS host_0092_ram unpacked=$UNPACKED"

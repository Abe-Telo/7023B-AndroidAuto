#!/bin/bash
# Host validation for the 0102 RAM diagnostic. Does not write the SD card.
# Graphical buttons must execute through the production dispatch path.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
OUT=${ZCD_0102_OUT:-$ROOT/output/0102}

"$ROOT/tools/host-0088.sh"

test "$("$ROOT/tools/diag/zcd-touch-choice" --map-y 853 --min 0 --max 4095 --rows 12)" = "3"
test "$("$ROOT/tools/diag/zcd-touch-choice" --map-y 1429 --min 0 --max 4095 --rows 12)" = "5"
test "$("$ROOT/tools/diag/zcd-touch-choice" --calibrate 200 200 3800 200 200 3800 3800 3800)" = "swap=0 invert_x=0 invert_y=0"
test "$("$ROOT/tools/diag/zcd-touch-choice" --map-x 2048 --min 0 --max 4095)" = "400"
grep -q 'One intentional press-and-release is one action' "$ROOT/tools/diag/zcd-touch-choice.c"
grep -q 'armed' "$ROOT/tools/diag/zcd-touch-choice.c"
PRESS=${TMPDIR:-/tmp}/zcd-touch-press-0102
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
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-heard 400 448)" = "stop"
test -z "$("$ROOT/tools/diag/zcd-fb-menu" --hit-heard 400 40)"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-connect 200 140)" = "connected"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-connect 600 250)" = "stop"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-btheard 200 130)" = "heard"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-btheard 400 390)" = "stop"
test "$("$ROOT/tools/diag/zcd-fb-menu" --hit-btchoice 200 280)" = "speaker"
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

import os
menu = ppm_size(os.environ.get("ZCD_0102_OUT", "/src/output/0102") + "/menu.ppm")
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
result = ppm_size(os.environ.get("ZCD_0102_OUT", "/src/output/0102") + "/cal-result.ppm")
cont = pix(result, 400, 410)
assert cont[2] > 120, cont
print("cal_result_ppm continue_button")
PY

make -C "$ROOT/tools/ram" all
make -C "$ROOT/tools/audio" all
make -C "$ROOT/tools/diag" all
make -C "$ROOT/tools/mcu" all
chmod 755 "$ROOT/tools/diag/zcd-camera-preview.sh" "$ROOT/tools/diag/zcd-reverse-watch.sh" "$ROOT/tools/diag/zcd-audio-func.sh" "$ROOT/tools/diag/zcd-menu.sh"
"$ROOT/tools/audio/zcd-aux" plan-vol --vol 30 | grep -q 'cmd 0x09'
"$ROOT/tools/audio/zcd-aux" plan-vol-only --vol 20 | grep -q 'cmd 0x13'
test "$("$ROOT/tools/audio/zcd-aux" plan-vol-only --vol 20 | grep -c 'cmd 0x')" = 1
"$ROOT/tools/audio/zcd-aux" plan-fm --vol 30 | grep -q 'cmd 0x42'
"$ROOT/tools/audio/zcd-aux" plan-aux --vol 30 | grep -q 'cmd 0x41'
"$ROOT/tools/audio/zcd-aux" plan-bt --vol 30 | grep -q 'cmd 0x50'
"$ROOT/tools/audio/test_zcd_aux_proto"
if "$ROOT/tools/diag/zcd-reg" write 0x01C20810 0; then
	echo "FAIL zcd-reg accepted a non-codec register"
	exit 1
fi
LISTEN=${TMPDIR:-/tmp}/zcd-audio-listen-0102
rm -rf "$LISTEN"
mkdir -p "$LISTEN"
ZCD_HOST_TEST=1 ZCD_LOGROOT="$LISTEN" /bin/sh "$ROOT/tools/diag/zcd-audio-listen.sh" factory-startup
ZCD_HOST_TEST=1 ZCD_LOGROOT="$LISTEN" /bin/sh "$ROOT/tools/diag/zcd-audio-listen.sh" codec-tone
grep -q 'AUDIO STEP factory-startup done' "$LISTEN/audio-commands.log"
grep -q 'AUDIO STEP codec-tone done' "$LISTEN/audio-commands.log"
grep -q 'plan-vol --vol 30' "$LISTEN/audio-commands.log"
grep -q 'FACTORY init order src src 0x80 0xC0 0xA0 0xE0 0x67 0x77 vol 0x67 0x77' "$LISTEN/audio-commands.log"
grep -q 'repeats=2' "$LISTEN/audio-commands.log"
grep -q 'VOLUME start muted then ramp to 30' "$LISTEN/audio-commands.log"
grep -q 'REGISTER before-factory' "$LISTEN/audio-commands.log"
grep -q 'COMPARE Linux 0092 codec-tone left SRC=codec' "$LISTEN/audio-commands.log"
grep -q 'VOLUME UI 30 ceiling 30 source codec' "$LISTEN/audio-commands.log"
grep -q 'helper.err' "$ROOT/tools/diag/zcd-menu.sh"
grep -q 'Tap the $_corner corner' "$ROOT/tools/diag/zcd-menu.sh"
"$ROOT/tools/diag/zcd-fb-menu" --hit-heard 200 220 | grep -q heard
"$ROOT/tools/diag/zcd-fb-menu" --hit-heard 600 220 | grep -q notheard
"$ROOT/tools/diag/zcd-fb-menu" --hit-heard 200 380 | grep -q repeat
"$ROOT/tools/diag/zcd-fb-menu" --hit-heard 600 380 | grep -q skip
"$ROOT/tools/diag/zcd-fb-menu" --hit-heard 400 448 | grep -q stop
"$ROOT/tools/diag/zcd-fb-menu" --hit-ready 200 280 | grep -q ready
"$ROOT/tools/diag/zcd-fb-menu" --hit-ready 600 280 | grep -q skip
"$ROOT/tools/diag/zcd-fb-menu" --hit-seen 200 220 | grep -q seen
"$ROOT/tools/diag/zcd-fb-menu" --hit-seen 600 220 | grep -q notseen
"$ROOT/tools/diag/zcd-input-watch" --host-test | grep -q 'input-watch host-test'
"$ROOT/tools/diag/zcd-input-watch" --host-test --vol-start 20 --vol-max 30 --vol-file "$LISTEN/audio.vol" --invert-knob | grep -q 'dir=ccw vol=19'
"$ROOT/tools/diag/zcd-input-watch" --host-test --vol-start 20 --vol-max 30 --vol-file "$LISTEN/audio.vol" --invert-knob | grep -q 'dir=cw vol=20'
"$ROOT/tools/diag/zcd-input-watch" --host-test --vol-start 20 --vol-max 30 --vol-file "$LISTEN/audio.vol" --invert-knob | grep -q 'CONTROLS UI VOLUME start 20 unmuted invert=1'
"$ROOT/tools/diag/zcd-input-watch" --host-test --vol-start 20 --vol-max 30 --vol-file "$LISTEN/audio.vol" | grep -q 'CONTROLS SUMMARY knob_cw=1 knob_ccw=1 touch=1 panel=0'
"$ROOT/tools/diag/zcd-fb-menu" --hit-volume-live 100 200 | grep -q mute
"$ROOT/tools/diag/zcd-fb-menu" --hit-volume-live 500 200 | grep -q unmute
"$ROOT/tools/diag/zcd-fb-menu" --hit-volume-live 100 360 | grep -q stop
"$ROOT/tools/diag/zcd-fb-menu" --hit-volume-live 500 360 | grep -q home
"$ROOT/tools/diag/zcd-fb-menu" --host --ppm "$OUT/volume-live.ppm" --volume-live "UNMUTED" "20"
test "$(cat "$LISTEN/audio.vol")" = "20"
"$ROOT/tools/diag/zcd-cam-preview" --host-test | grep -q 'cam-preview host-test stride='
"$ROOT/tools/diag/zcd-cam-preview" --host-test | grep -q 'timeout=elapsed-monotonic'
"$ROOT/tools/diag/zcd-cam-preview" --host-test | grep -q 's_input_fail=stop'
if "$ROOT/tools/diag/zcd-cam-preview" --unknown; then
	echo "FAIL cam-preview accepted an unsupported argument"
	exit 1
fi
ZCD_HOST_TEST=1 ZCD_LOGROOT="$LISTEN" /bin/sh "$ROOT/tools/diag/zcd-camera-preview.sh" | grep -q 'CAMERA host-test preview'
# Host discovery must use the same TVD selection path as the radio.
DISC=${TMPDIR:-/tmp}/zcd-camera-discover-0102
rm -rf "$DISC"
mkdir -p "$DISC/sys/video0" "$DISC/sys/video3" "$DISC/dev" "$DISC/log"
echo sun4i-frontend-m2m > "$DISC/sys/video0/name"
echo sun4i-tvd > "$DISC/sys/video3/name"
: > "$DISC/dev/video0"
: > "$DISC/dev/video3"
ZCD_HOST_TEST=1 ZCD_CAMERA_SYSFS="$DISC/sys" ZCD_CAMERA_DEVROOT="$DISC/dev" \
	ZCD_LOGROOT="$DISC/log" /bin/sh "$ROOT/tools/diag/zcd-camera-preview.sh" \
	| grep -q "CAMERA chosen $DISC/dev/video3 name=sun4i-tvd"
ZCD_HOST_TEST=1 ZCD_LOGROOT="$LISTEN" /bin/sh "$ROOT/tools/diag/zcd-reverse-watch.sh" | grep -q 'REVERSE host-test'
if grep -E '(^|[^$])basename[[:space:]]' "$ROOT/tools/diag/zcd-camera-preview.sh"; then
	echo "FAIL camera preview still uses basename"
	exit 1
fi
"$ROOT/tools/mcu/zcd-uart-listen" --help >/dev/null 2>&1 || true
if "$ROOT/tools/mcu/zcd-uart-listen" --listen /dev/null --baud 230400 --seconds 1; then
	echo "FAIL listen helper accepted an unverified baud"
	exit 1
fi
if "$ROOT/tools/mcu/zcd-uart-listen" --listen /dev/null --unknown; then
	echo "FAIL listen helper accepted an unsupported argument"
	exit 1
fi
"$ROOT/tools/mcu/zcd-uart-listen" --file "$ROOT/output/card-read/extract-0081/uart2-raw.bin" \
	| grep -q 'factory_checksum_ok'
"$ROOT/tools/mcu/test_zcd_mcu_frame"
MCUDIR=${TMPDIR:-/tmp}/zcd-mcu-svc-0102
rm -rf "$MCUDIR"
mkdir -p "$MCUDIR"
"$ROOT/tools/mcu/zcd-mcu-svc" --host-test --dir "$MCUDIR" | grep -q 'MCU CLOCK 2020-01-04 00:50:50'
"$ROOT/tools/mcu/zcd-mcu-svc" --file "$ROOT/output/card-read/extract-0095-return/ZCD7106-20261225-0095/mcu-ttyS2-460800.bin" --dir "$MCUDIR" \
	| grep -q 'MCU CLOCK'
if "$ROOT/tools/mcu/zcd-mcu-svc" --tx-cmd 0x83 --dir "$MCUDIR"; then
	echo "FAIL MCU service transmitted without the gate"
	exit 1
fi
make -C "$ROOT/tools/mcu" test test-replay
make -C "$ROOT/tools/audio" test
make -C "$ROOT/tools/diag" all
python3 "$ROOT/tools/diag/test_0096_menu.py"
python3 "$ROOT/tools/diag/test_0096_playback.py"
python3 "$ROOT/tools/diag/test_0096_aux_restore.py"
python3 "$ROOT/tools/diag/test_0097_menu.py"
python3 "$ROOT/tools/diag/test_0097_playback.py"
python3 "$ROOT/tools/audio/test_0097_gain.py"
python3 "$ROOT/tools/mcu/test_0097_mcu.py"
python3 "$ROOT/tools/diag/test_zcd_play.py"
make -C "$ROOT/tools/diag" test-drain
python3 "$ROOT/tools/diag/test_fm_listen.py"
python3 "$ROOT/tools/audio/test_review_0097_return.py"
mkdir -p "$OUT"
python3 "$ROOT/tools/audio/review_0097_return.py" "$ROOT/output/card-read/extract-0097-return/ZCD7106-20261226-0097" > "$OUT/review-0097-return.json"
ZCD_HOST_TEST=1 ZCD_LOGROOT="$LISTEN" /bin/sh "$ROOT/tools/diag/zcd-audio-func.sh" host-test
grep -q 'AUDIO FUNCTIONAL host-test unmuted vol=20' "$LISTEN/audio-commands.log"
grep -q 'STATUS UNMUTED' "$LISTEN/audio-commands.log"
grep -q 'Headphone Playback Volume 21' "$LISTEN/audio-commands.log"
grep -q 'plan-vol --vol 20' "$LISTEN/audio-commands.log"
grep -q 'plan-vol --vol 21' "$LISTEN/audio-commands.log"
grep -q 'AUX PLAN plan-vol reason=restore_speakers_and_master' "$LISTEN/audio-commands.log"
grep -q 'SOFTWARE UNMUTE requested; cabin sound remains SEPARATE' "$LISTEN/audio-commands.log"
grep -q 'DAC Playback Volume 20' "$LISTEN/audio-commands.log"
if grep -q 'DAC Playback Volume 21' "$LISTEN/audio-commands.log"; then
	echo "FAIL live UI volume still drives DAC Playback Volume"
	exit 1
fi
grep -q 'REGISTER before-playback' "$LISTEN/audio-commands.log"
grep -q 'REGISTER during-playback' "$LISTEN/audio-commands.log"
grep -q 'REGISTER after-shutdown' "$LISTEN/audio-commands.log"
grep -q 'PE2 before-prepare observe-only' "$LISTEN/audio-commands.log"
grep -q 'PE2 during-playback observe-only' "$LISTEN/audio-commands.log"
grep -q 'registers_written=0' "$LISTEN/audio-commands.log"
grep -q 'electrical_output=UNMEASURED' "$LISTEN/audio-commands.log"
echo "PASS audio_listen_host"

WORK=${TMPDIR:-/tmp}/zcd-menu-host-0102-ram
rm -rf "$WORK"
mkdir -p "$WORK/boot" "$WORK/log"
cp "$ROOT/tools/mcu/zcd-uart-listen" "$WORK/boot/zcd-uart-listen"
cp "$ROOT/tools/diag/zcd-uart-map" "$WORK/boot/zcd-uart-map"
cp "$ROOT/tools/diag/zcd-touch-choice" "$WORK/boot/zcd-touch-choice"
cp "$ROOT/tools/diag/zcd-fb-menu" "$WORK/boot/zcd-fb-menu"
cp "$ROOT/tools/diag/zcd-audio-listen.sh" "$WORK/boot/zcd-audio-listen.sh"
cp "$ROOT/tools/diag/zcd-camera-preview.sh" "$WORK/boot/zcd-camera-preview.sh"
cp "$ROOT/tools/diag/zcd-reverse-watch.sh" "$WORK/boot/zcd-reverse-watch.sh"
cp "$ROOT/tools/diag/zcd-input-watch" "$WORK/boot/zcd-input-watch"
cp "$ROOT/tools/diag/zcd-reg" "$WORK/boot/zcd-reg"
cp "$ROOT/tools/mcu/zcd-mcu-parse" "$WORK/boot/zcd-mcu-parse"
cp "$ROOT/tools/mcu/zcd-mcu-svc" "$WORK/boot/zcd-mcu-svc"
cp "$ROOT/tools/diag/zcd-audio-func.sh" "$WORK/boot/zcd-audio-func.sh"
cp "$ROOT/output/card-read/extract-0095-return/ZCD7106-20261225-0095/mcu-ttyS2-460800.bin" "$WORK/boot/uart2-sample.bin"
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
DISP=${TMPDIR:-/tmp}/zcd-menu-host-0102-dispatch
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
600 410
136 360
497 120
136 155
600 220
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
600 220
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
grep -q 'AUDIO FUNCTIONAL host-test unmuted vol=20' "$DISP/log/menu.log"
grep -q 'FACTORY recovered MCU frames:' "$DISP/log/menu.log"
grep -q 'HARDWARE audio UNKNOWN' "$DISP/log/menu.log"
grep -q 'snapshot 10 seconds' "$ROOT/tools/diag/zcd-menu.sh"
grep -q 'CONTROLS UI VOLUME start 20' "$DISP/log/menu.log"
grep -q 'CONTROLS default unmuted at conservative volume 20' "$DISP/log/menu.log"
grep -q 'CONTROLS knob invert enabled' "$DISP/log/menu.log"
grep -q 'MCU SERVICE host-test UART2 460800' "$DISP/log/menu.log"
grep -q 'REVERSE host-test PE11 unread' "$DISP/log/menu.log"
grep -q 'tap seen x=600 y=220 hit=notseen step=CAMERA PREVIEW' "$DISP/log/menu.log"
grep -q 'CAMERA NOT SEEN preview' "$DISP/log/menu.log"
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
text = Path("/tmp/zcd-menu-host-0102-dispatch/log/menu.log").read_text()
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
FAILLOG=${TMPDIR:-/tmp}/zcd-menu-host-0102-logfail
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

test -f "$OUT/zcd-0102.cpio.gz"
test -f "$OUT/f1c-boot-0102.cmd"
test -f "$OUT/f1c-boot-0102.scr"
grep -q 'setenv f1c_rdsize ${filesize}' "$OUT/f1c-boot-0102.cmd"
grep -q 'bootz 0x80008000 0x81000000:${f1c_rdsize} 0x80C00000' "$OUT/f1c-boot-0102.cmd"
grep -q 'initrd_high ffffffff' "$OUT/f1c-boot-0102.cmd"
grep -q 'panic=0' "$OUT/f1c-boot-0102.cmd"
grep -q 'rdinit=/init' "$OUT/f1c-boot-0102.cmd"
grep -q '0102 FAIL bootz returned' "$OUT/f1c-boot-0102.cmd"
grep -q 'POWER OFF THE RADIO' "$OUT/f1c-boot-0102.cmd"
if grep 'f1c_0102_boot' "$OUT/f1c-boot-0102.cmd" | grep -q 'root=/dev/mmcblk0p2'; then
	echo "FAIL 0102 diagnostic boot adds SD root"
	exit 1
fi
if grep 'f1c_0102_boot' "$OUT/f1c-boot-0102.cmd" | grep -q 'panic=30'; then
	echo "FAIL 0102 diagnostic boot still reboots on panic"
	exit 1
fi
if grep 'f1c_0102_boot' "$OUT/f1c-boot-0102.cmd" | grep -q 'initrd_high 0x81800000'; then
	echo "FAIL 0102 still relocates initramfs into the FDT window"
	exit 1
fi
if grep 'f1c_0102_boot' "$OUT/f1c-boot-0102.cmd" | grep -q 'f1c_bt_reset'; then
	echo "FAIL 0102 diagnostic boot still runs inherited PE4 reset"
	exit 1
fi
grep -q '0102 skip inherited PE4 LED pulse' "$OUT/f1c-boot-0102.cmd"
grep -q '0102 skip inherited DRAM header rewrite' "$OUT/f1c-boot-0102.cmd"
grep -q 'bootz 0x80008000 - 0x80C00000' "$OUT/f1c-boot-0102.cmd"

python3 - <<'PY'
from pathlib import Path
import os
scr = Path(os.environ.get("ZCD_0102_OUT", "/src/output/0102") + "/f1c-boot-0102.scr").read_bytes()
text = scr[72:]
need = [
    b"setenv f1c_rdsize ${filesize}",
    b"bootz 0x80008000 0x81000000:${f1c_rdsize} 0x80C00000",
    b"initrd_high ffffffff",
    b"panic=0",
    b"rdinit=/init",
    b"0102 FAIL bootz returned",
]
for n in need:
    assert n in text, n
    print("scr", n.decode())
assert b"root=/dev/mmcblk0p2" not in text.split(b"f1c_0102_boot", 1)[1]
print("scr_0102_boot_line_ok")
PY

cpio -it < "$OUT/zcd-0102.cpio" > "$OUT/initramfs.list"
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
grep -qx 'usr/diag/zcd-mcu-svc' "$OUT/initramfs.list"
grep -qx 'usr/diag/zcd-audio-func.sh' "$OUT/initramfs.list"
grep -qx 'usr/diag/zcd-pcm-snap' "$OUT/initramfs.list"
grep -qx 'usr/diag/zcd-play' "$OUT/initramfs.list"
test -x "$OUT/initramfs/usr/diag/zcd-pcm-snap"
test -x "$OUT/initramfs/usr/diag/zcd-play"
grep -q 'FM second listen skipped after standby' "$OUT/initramfs/usr/diag/zcd-fm-test.sh"
grep -q 'plan-fm --vol 20' "$OUT/initramfs/usr/diag/zcd-fm-test.sh"
grep -q 'ZCD_PLAY result=OK' "$OUT/initramfs/usr/bin/zcd-menu.sh"
if grep -q 'cabin_listen 7' "$OUT/initramfs/usr/diag/zcd-fm-test.sh"; then
	echo "FAIL packaged FM helper still starts a second listen"
	exit 1
fi
if grep -q 'exec tinyplay' "$OUT/initramfs/usr/diag/zcd-audio-func.sh"; then
	echo "FAIL packaged audio helper still execs tinyplay"
	exit 1
fi
if grep -q 'ZCD7106-20261225-0096' "$OUT/initramfs/usr/bin/zcd-menu.sh" "$OUT/initramfs/usr/diag/zcd-audio-func.sh"; then
	echo "FAIL packaged scripts still name the 0096 revision"
	exit 1
fi
cmp "$ROOT/tools/diag/zcd-menu.sh" "$OUT/initramfs/usr/bin/zcd-menu.sh"
cmp "$ROOT/tools/diag/zcd-audio-func.sh" "$OUT/initramfs/usr/diag/zcd-audio-func.sh"
cmp "$ROOT/tools/diag/zcd-pcm-snap.arm" "$OUT/initramfs/usr/diag/zcd-pcm-snap"
cmp "$ROOT/tools/diag/zcd-play.arm" "$OUT/initramfs/usr/diag/zcd-play"
cmp "$ROOT/tools/diag/zcd-play.arm" "$OUT/initramfs/usr/bin/zcd-play"
grep -q 'drain_setup' "$ROOT/tools/diag/zcd-play.c"
if grep -q 'pcm_get_delay' "$ROOT/tools/diag/zcd-play.c"; then
	echo "FAIL packaged player still polls delay while RUNNING"
	exit 1
fi
grep -a -q 'drain_setup' "$OUT/initramfs/usr/diag/zcd-play"
grep -a -q 'drain_setup' "$OUT/initramfs/usr/bin/zcd-play"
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
gzip -t "$OUT/zcd-0102.cpio.gz"
grep -q 'ZCD7106-20261227-0102' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'BLUETOOTH 0101 isolation remains available' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'BT ROUTE live restore remains gated' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'BLUETOOTH SPEAKER TEST' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'SIMULATION ONLY — AUDIO ROUTE NOT APPLIED' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'plan-bt-factory --vol 20' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'STAGE 3 FACTORY ROUTE WITH MCU 0x84' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'STAGE 4 ALTERNATE ROUTE WITH MCU 0x84' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'PE2 stage DISABLED' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'PLAY tap is not cabin proof' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'connection unconfirmed; no route attempted' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'playback unconfirmed; no route attempted' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'factory setup failed; hearing unknown' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'if \[ "$_ans" = notheard \]' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'BT SPEAKER listen host-test' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'LIVE HARDWARE OPERATION' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'ZCD_BT_SPEAKER_EXECUTE=1' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'ZCD_AUX_EXECUTE=1' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'ZCD_MCU_TX=1' "$OUT/initramfs/usr/bin/zcd-menu.sh"
test -f "$OUT/initramfs/etc/zcd-live.conf"
grep -qx 'ZCD_LIVE_PACKAGE=1' "$OUT/initramfs/etc/zcd-live.conf"
test -f "$OUT/initramfs/etc/zcd-live-sim.conf"
grep -qx 'ZCD_LIVE_PACKAGE=0' "$OUT/initramfs/etc/zcd-live-sim.conf"
grep -a -q 'only 0x83 and 0x84' "$OUT/initramfs/usr/diag/zcd-mcu-svc"
test -f "$OUT/initramfs/etc/zcd-branding.conf"
test -x "$OUT/initramfs/usr/diag/zcd-branding.sh"
grep -q 'brand=generic' "$OUT/initramfs/etc/zcd-branding.conf"
grep -q 'CONTROLS default unmuted at conservative volume 20' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'AUDIO GUIDED two-second tone at volume 20' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'run_audio_routes' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'START FULL TEST' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q '_audio_touch_hit=' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q '_controls_touch_hit=' "$OUT/initramfs/usr/bin/zcd-menu.sh"
if grep 'hit-volume-live' "$OUT/initramfs/usr/bin/zcd-menu.sh" | grep -E '^[[:space:]]*_hit=' >/dev/null; then
	echo "FAIL packaged live volume touch still writes _hit"
	exit 1
fi
grep -q 'ZCD_PLAY_CAPTURE=1' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'ROUTE mixer' "$OUT/initramfs/usr/diag/zcd-audio-func.sh"
grep -q 'xruns=0' "$OUT/initramfs/usr/bin/zcd-menu.sh"
test -f "$OUT/initramfs/usr/share/sounds/zcd-tone-2s.wav"
test -f "$OUT/initramfs/usr/share/sounds/zcd-tone-left-2s.wav"
test -f "$OUT/initramfs/usr/share/sounds/zcd-tone-right-2s.wav"
test -e "$OUT/initramfs/bin/tail"
test -e "$OUT/initramfs/bin/dirname"
test -e "$OUT/initramfs/bin/basename"
test -e "$OUT/initramfs/bin/stat"
test -e "$OUT/initramfs/bin/readlink"
"$ROOT/tools/diag/zcd-fb-menu" --hit-routes 103 120 | grep -q startfull
"$ROOT/tools/diag/zcd-fb-menu" --hit-routes 300 120 | grep -q individual
"$ROOT/tools/diag/zcd-fb-menu" --hit-routes 497 120 | grep -q repeat
"$ROOT/tools/diag/zcd-fb-menu" --hit-routes 694 120 | grep -q save
"$ROOT/tools/diag/zcd-fb-menu" --hit-routes 103 262 | grep -q stop
"$ROOT/tools/diag/zcd-fb-menu" --hit-routes 300 262 | grep -q disabled
"$ROOT/tools/diag/zcd-fb-menu" --hit-routes 497 262 | grep -q back
"$ROOT/tools/diag/zcd-fb-menu" --hit-tests 103 120 | grep -q dac
"$ROOT/tools/diag/zcd-fb-menu" --hit-tests 300 120 | grep -q mixer
"$ROOT/tools/diag/zcd-fb-menu" --hit-heard 200 220 | grep -q heard
"$ROOT/tools/diag/zcd-fb-menu" --hit-heard 600 220 | grep -q notheard
"$ROOT/tools/diag/zcd-fb-menu" --hit-heard 200 380 | grep -q repeat
"$ROOT/tools/diag/zcd-fb-menu" --hit-heard 600 380 | grep -q skip
"$ROOT/tools/diag/zcd-fb-menu" --hit-heard 400 448 | grep -q stop
"$ROOT/tools/diag/zcd-fb-menu" --hit-route-ask 120 280 | grep -q start
"$ROOT/tools/diag/zcd-fb-menu" --hit-route-ask 400 280 | grep -q skip
"$ROOT/tools/diag/zcd-fb-menu" --hit-route-ask 680 280 | grep -q back
"$ROOT/tools/diag/zcd-fb-menu" --host --ppm "$OUT/routes.ppm" --routes
python3 "$ROOT/tools/diag/test_player_capture.py"
python3 "$ROOT/tools/diag/test_0100_routes.py"
python3 "$ROOT/tools/diag/test_0100_menu_workflow.py"
python3 "$ROOT/tools/diag/test_0101_bt.py"
python3 "$ROOT/tools/diag/test_0101_speaker_menu.py"
python3 "$ROOT/tools/audio/test_0101_offline.py"
python3 "$ROOT/tools/audio/test_0101_speaker.py"
python3 "$ROOT/tools/audio/test_0102_live.py"
python3 "$ROOT/tools/mcu/test_0102_mcu_tx.py"
python3 "$ROOT/tools/diag/test_live_route.py"
grep -q 'invert-knob' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'UART2 ttyS2 460800' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'CAMERA PREVIEW' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'Independent PE11 watch' "$OUT/initramfs/usr/bin/zcd-menu.sh"
if grep -E '(^|[^$])basename[[:space:]]' "$OUT/initramfs/usr/diag/zcd-camera-preview.sh"; then
	echo "FAIL packaged camera preview still uses basename"
	exit 1
fi
grep -qx 'usr/diag/zcd-reverse-watch.sh' "$OUT/initramfs.list"
grep -q 'aux_run plan-mute' "$OUT/initramfs/usr/diag/zcd-audio-func.sh"
grep -q '"$_controls_func" stop' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -q 'COMMAND touch volume AuxDevice plan-vol' "$OUT/initramfs/usr/bin/zcd-menu.sh"
grep -qx 'bin/touch' "$OUT/initramfs.list"
grep -qx 'sbin/insmod' "$OUT/initramfs.list"
grep -qx 'usr/diag/zcd-cam-preview' "$OUT/initramfs.list"
test -x "$OUT/initramfs/bin/touch"
test -x "$OUT/initramfs/sbin/insmod"
test -x "$OUT/initramfs/usr/diag/zcd-cam-preview"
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
import os
gz = Path(os.environ.get("ZCD_0102_OUT", "/src/output/0102") + "/zcd-0102.cpio.gz").read_bytes()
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
print("ADDRESS_0102_OK")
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
grep -q '0102 workflow result' "$OUT/workflow-mnt/result.txt"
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
echo "PASS host_0102_ram unpacked=$UNPACKED"
echo "PREDEPLOY_0102_OK"

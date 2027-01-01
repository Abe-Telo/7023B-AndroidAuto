"""End-to-end control-flow tests over the extracted 0105 package.

The extracted initramfs runs in a chroot. Packaged scripts and configs are
used byte for byte. ARM binaries are replaced by host builds of the same
sources or by recording stand-ins. No radio, UART or SD card is touched.

usage: python3 test_0103_package.py IMAGE.cpio.gz HOST_BUSYBOX [OUTDIR]
"""
import concurrent.futures
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BUILD = "ZCD7106-20270101-0109"
IMAGE = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else None
BUSYBOX = Path(sys.argv[2]).resolve() if len(sys.argv) > 2 else None
KEEP = Path(sys.argv[3]).resolve() if len(sys.argv) > 3 else None

MENU = ["full", "audio", "bt", "phone", "fm", "panel", "angle", "camera",
        "vehicle", "usb", "mcu", "review", "keyoff", "finish", "steer", "speakers", "camsteer"]
LAYOUTS = {
    "run": (["run", "skip", "back", "stop"], 4),
    "consent": (["run", "skip", "back", "stop"], 4),
    "watch": (["done", "skip", "back", "stop"], 4),
    "heard": (["heard", "notheard", "blip", "wrong", "partial", "na", "repeat", "skip", "back", "stop"], 5),
    "tone": (["heard", "blip", "notheard", "skip", "back", "stop"], 3),
    "ask": (["pass", "fail", "partial", "na", "repeat", "skip", "back", "stop"], 4),
    "after": (["next", "repeat", "back", "stop"], 4),
    "review": (["next", "prev", "back"], 3),
    "info": (["next"], 1),
    "busy": (["stop"], 1),
    "stage": (["done", "skip", "stop"], 3),
    "strip": (["done", "skip", "stop"], 3),
    "yesno": (["yes", "no", "partial", "unknown", "repeat", "skip", "stop"], 4),
    "motion": (["fixed", "moving", "partial", "unknown", "repeat", "skip", "stop"], 4),
    "where": (["fl", "fr", "rl", "rr", "multi", "notheard", "unknown", "repeat", "skip", "stop"], 5),
    "side": (["left", "right", "front", "rear", "all", "notheard", "unknown", "repeat", "skip", "stop"], 5),
    "spk": (["correct", "wrong", "multi", "notheard", "repeat", "skip", "back", "stop"], 4),
    "adjust": (["down5", "down", "up", "up5", "reset", "done", "repeat", "skip", "back", "stop"], 5),
    "call": (["answer", "hangup", "transfer", "mute", "voldown", "volup", "done", "repeat", "skip", "stop"], 5),
    "source": (["voldown", "volup", "mute", "skip", "back", "stop"], 3),
    "resume": (["resume", "restart", "back", "stop"], 4),
    "scope": (["new", "all", "back", "stop"], 4),
    "tuner": (["seekdn", "down", "up", "seekup", "mhz", "done", "repeat", "skip", "back", "stop"], 5),
    "preset": (["prevst", "nextst", "done", "repeat", "skip", "stop"], 3),
    "camsteer": (["live", "auto", "pe11", "park", "reverse", "combined", "monitor", "results",
                  "factory", "checklist", "remote", "back"], 3),
}
DEFAULT = {"run": "run", "consent": "run", "watch": "done", "heard": "heard",
           "ask": "pass", "after": "next", "review": "back", "info": "next",
           "yesno": "yes", "motion": "moving", "where": "fl", "side": "left",
           "spk": "correct", "adjust": "done", "resume": "restart",
           "scope": "all", "tuner": "done", "preset": "done", "camsteer": "back",
           "tone": "heard"}
CONSENT = ("p_book", "p_hist", "m_raw", "p_autoon", "f_station", "f_scan", "r_pe11")
CYCLES = {"p_frombt": ("bt", 2), "p_fromfm": ("fm", 2), "p_fromlinux": ("linux", 2), "p_frommenu": ("menu", 2),
          "p_out": ("bt", 3), "p_muted": ("bt", 2)}
SECTIONS = {"m": "mcu", "b": "bt", "k": "speakers", "a": "audio", "f": "fm", "c": "panel",
            "g": "angle", "r": "camera", "v": "vehicle", "u": "usb", "p": "phone"}
CALLS = {"p_in": (4, 2), "p_reject": (4, 2), "p_answer": (4, 2), "p_audio": (4, 4), "p_key": (4, 4),
         "p_xfer": (4, 4), "p_end": (4, 4)}


def button_xy(layout, hit):
    ids, cols = LAYOUTS[layout]
    i = ids.index(hit)
    rows = (len(ids) + cols - 1) // cols
    w = 790 // cols
    if layout == "strip":
        return 10 + i * w + 20, 440
    h = 86 if layout == "camsteer" else 72
    return 10 + (i % cols) * w + 20, 480 - (rows - i // cols) * h + 20


def menu_xy(name):
    if name == "camsteer":
        return 400, 420
    i = MENU.index(name)
    bw = (800 - 50) // 4
    return 10 + (i % 4) * (bw + 10) + 20, 46 + (i // 4) * 80 + 20


def frame(cmd, payload):
    body = bytes([len(payload), cmd]) + bytes(payload)
    return b"\x55\xaa" + body + bytes([(-sum(body)) & 0xFF])


HEARTBEAT = [10] + list(b"5550100123") + [0]


STANDINS = {
    "usr/diag/zcd-fb-menu": r'''#!/bin/sh
case "$1" in
--hit-*) exec /mock/fb "$@" ;;
--page-0103)
	n=$(cat /mock/pagen 2>/dev/null || echo 0); n=$((n+1)); echo $n > /mock/pagen
	cp "$2" /mock/page.tmp; echo "$n" > /mock/pageid.tmp
	mv /mock/page.tmp /mock/page; mv /mock/pageid.tmp /mock/pageid
	echo page > /mock/screen
	i=0; while [ "$(cat /mock/ack 2>/dev/null)" != "$n" ] && [ $i -lt 400 ]; do usleep 5000; i=$((i+1)); done
	;;
--menu-0103) echo menu > /mock/screen; echo "$2" > /mock/menutitle ;;
--confirm) echo confirm > /mock/screen ;;
--cal-result) echo continue > /mock/screen ;;
--text) echo "$2" >> /mock/text ;;
esac
exit 0
''',
    "usr/diag/zcd-touch-choice": r'''#!/bin/sh
next_seq() {
	seq=$(cat /mock/tapseq 2>/dev/null || echo 0)
	seq=$((seq + 1))
	echo "$seq" > /mock/tapseq
}
feed_latest() {
	mkdir -p /tmp/zcd0103
	while :; do
		scr=$(cat /mock/screen 2>/dev/null)
		if [ "$scr" = menu ]; then
			if [ -f /mock/menuwait ]; then
				rm /mock/menuwait
				echo 1 > /mock/menuheld
				i=0; while [ ! -f /mock/menugo ] && [ $i -lt 2400 ]; do usleep 50000; i=$((i+1)); done
			fi
			[ "$(cat /mock/screen 2>/dev/null)" = menu ] || { usleep 20000; continue; }
			l=$(head -n 1 /mock/menuq 2>/dev/null)
			[ -n "$l" ] || { usleep 20000; continue; }
			sed -i 1d /mock/menuq
			next_seq
			echo "$seq $l" > /tmp/zcd0103/tap.c
			mv /tmp/zcd0103/tap.c /tmp/zcd0103/tap
			echo menudone > /mock/screen
		elif [ "$scr" = confirm ]; then
			next_seq
			echo "$seq 100 200" > /tmp/zcd0103/tap.c
			mv /tmp/zcd0103/tap.c /tmp/zcd0103/tap
			echo confirmdone > /mock/screen
		fi
		usleep 20000
	done
}
case "$1" in
--latest|--stream) feed_latest ;;
--raw) echo "raw_x=100 raw_y=100" ;;
--calibrate) echo "swap=0" ;;
--coords) echo "raw_x=1 raw_y=1 x=400 y=240" ;;
--xy)
	case "$(cat /mock/screen 2>/dev/null)" in
	continue) echo "400 400" ;;
	confirm) echo "100 200" ;;
	menu)
		if [ -f /mock/menuwait ]; then
			rm /mock/menuwait
			echo 1 > /mock/menuheld
			i=0; while [ ! -f /mock/menugo ] && [ $i -lt 2400 ]; do usleep 50000; i=$((i+1)); done
		fi
		l=$(head -n 1 /mock/menuq); sed -i 1d /mock/menuq
		echo "$l" ;;
	esac ;;
esac
exit 0
''',
    "usr/diag/zcd-mcu-svc": r'''#!/bin/sh
[ -f /mock/nosvc ] && exit 1
exec /mock/svc "$@" --mock-uart
''',
    "usr/diag/zcd-aux.bin": r'''#!/bin/sh
if [ -f /mock/auxstop ] && [ "$1" = "$(cat /mock/auxstop)" ]; then
	rm /mock/auxstop
	echo "900 30 430" > /tmp/zcd0103/tap.c; mv /tmp/zcd0103/tap.c /tmp/zcd0103/tap
	usleep 300000
fi
if [ -f /mock/auxfail ] && [ "$1" = "$(cat /mock/auxfail)" ]; then
	/mock/aux "$1" --vol 20
	echo "nack i2c 0x44 cmd 0x49" >&2
	exit 1
fi
echo "AUX $*" >> /mock/hw
ZCD_AUX_MOCK_LOG=/mock/auxlog exec /mock/aux "$@"
''',
    "usr/diag/zcd-reg": r'''#!/bin/sh
if [ "$1" = pe11 ]; then
	[ "$ZCD_PE11_EXECUTE" = 1 ] || exit 3
	cfg=$(devmem 0x01C20894 32)
	out=$(ZCD_PE11_MOCK=$cfg /mock/reg "$@") || exit $?
	cfg=$(echo "$out" | head -n 1 | sed 's/.*cfg=//')
	pl=$(echo "$out" | sed -n 's/^host pe_pull=//p')
	pl=$(( pl & ~5 ))
	echo "$cfg" > /mock/reg0x01C20894
	printf '0x%08X\n' "$pl" > /mock/reg0x01C208AC
	echo "PE11 $2 $3 $4" >> /mock/hw
	if [ "$2" = input ]; then echo 0x00001800 > /mock/reg0x01C208A0; else rm -f /mock/reg0x01C208A0; fi
	echo "$out" | head -n 1
	exit 0
fi
f=/mock/reg$2
if [ "$1" = write ]; then echo "$3" > $f; echo "REG $2 $3" >> /mock/hw; fi
cat $f 2>/dev/null || echo 0xCC068614
''',
    "bin/devmem": r'''#!/bin/sh
f=/mock/reg$1
if [ -n "$3" ]; then echo "$3" > $f; echo "DEVMEM $1 $3" >> /mock/hw; exit 0; fi
if [ "$1" = 0x01C23C00 ] && [ -f /mock/downwait ] && grep -q 'FM DAC MIX released' $ZCD_LOGROOT/audio-commands.log; then
	n=$(cat /mock/downwait)
	if [ "$n" -gt 0 ]; then echo $((n - 1)) > /mock/downwait
	else
		rm /mock/downwait; printf '0x%08X\n' $(($(cat $f) & 0x7FFFFFFF)) > $f
		printf '0x%08X\n' $(($(cat /mock/reg0x01C23C20) & 0x0FFF7FFF)) > /mock/reg0x01C23C20
	fi
fi
if [ -f $f ]; then cat $f; exit 0; fi
case "$1" in
0x01C208A0) echo 0x00001000 ;;
0x01C20894) echo 0x00047663 ;;
0x01C208C4) echo 0x00000000 ;;
0x01C2340C) echo 0x00000020 ;;
0x01C23C20) echo 0xCC068614 ;;
*) echo 0x00000000 ;;
esac
''',
    "usr/bin/tinymix": r'''#!/bin/sh
if [ "$3" = set ]; then echo "MIX $4 $5" >> /mock/hw; else echo 20; fi
# Minimal suniv switch model. A string enum sets only item[0].
[ "$3" = set ] || exit 0
r=/mock/reg0x01C23C20
om=$(cat "$r" 2>/dev/null || echo 0)
case "$4" in
"DAC Playback Volume")
    old=$(cat /mock/reg0x01C23C00 2>/dev/null || echo 0)
    printf '0x%08X\n' $((($old & 0x80000000) | ((63 - $5) << 12))) > /mock/reg0x01C23C00
    exit 0 ;;
"Headphone Playback Volume") om=$(( (om & ~63) | $5 )) ;;
"Headphone Source Playback Route")
    case "$5" in Mixer) sel=1 ;; DAC) sel=0 ;; *) sel=$(( $5 + 2 * ${6:-0} )) ;; esac
    om=$(( (om & ~0x03000000) | (sel << 24) )) ;;
"Left Mixer Left DAC Playback Switch") om=$(( (om & ~512) | ($5 << 9) )) ;;
"Right Mixer Right DAC Playback Switch") om=$(( (om & ~131072) | ($5 << 17) )) ;;
"Left Mixer FM In Playback Switch") om=$(( (om & ~1024) | ($5 << 10) )) ;;
"Right Mixer FM In Playback Switch") om=$(( (om & ~262144) | ($5 << 18) )) ;;
*) exit 0 ;;
esac
printf '0x%08X\n' "$om" > "$r"
''',
    "usr/diag/zcd-play": r'''#!/bin/sh
st=/proc/asound/card0/pcm0p/sub0/status
rep=${ZCD_PLAY_REPEAT:-1}
[ -f /mock/noplay ] && { echo "ZCD_PLAY open_failed"; exit 3; }
echo "PLAY $$ $1 rep=$rep" >> /mock/hw
g=$(printf '0x%08X' $((0x80000000 | $(cat /mock/reg0x01C23C00 2>/dev/null || echo 0x0002B000))))
echo "$g step=$(cat $ZCD_LOGROOT/audio.gain 2>/dev/null || echo none)" >> /mock/playgain
echo "$(cat /mock/dpc 2>/dev/null || echo $g)" >/mock/reg0x01C23C00
if [ -f /mock/gainstop ] && [ "$g" != 0x8002B000 ]; then
	rm /mock/gainstop
	echo "900 30 430" > /tmp/zcd0103/tap.c; mv /tmp/zcd0103/tap.c /tmp/zcd0103/tap
fi
if [ -e $ZCD_LOGROOT/audio.gain ]; then
	if [ -f /mock/gainfail ]; then
		printf '0x%08X\n' $((g & 0x7FFFFFFF)) > /mock/reg0x01C23C00
		echo "ZCD_PLAY open_failed"; exit 3
	fi
fi
if [ "$ZCD_AUDIO_ROUTE" = mixer ] || [ "$ZCD_AUDIO_ROUTE" = fm-dac ]; then
    # Power the DACs and mixers at start. Do not synthesize input selection.
    r=/mock/reg0x01C23C20
    om=$(cat "$r")
    printf '0x%08X\n' "$((om | 0xF0000000))" > "$r"
fi
off() {
	printf '0x%08X\n' $(($(cat /mock/reg0x01C23C00) & 0x7FFFFFFF)) > /mock/reg0x01C23C00
	[ "$ZCD_AUDIO_ROUTE" = mixer ] || [ "$ZCD_AUDIO_ROUTE" = fm-dac ] && printf '0x%08X\n' $(($(cat /mock/reg0x01C23C20) & 0x0FFF7FFF)) > /mock/reg0x01C23C20
	return 0
}
trap 'echo closed > $st; off; echo "ZCD_PLAY result=FAIL"; exit 7' TERM
hw=0; pass=0
while [ $pass -lt $rep ]; do
	if [ $pass -gt 0 ] && [ -e "$ZCD_PLAY_END" ]; then break; fi
	i=0
	while [ $i -lt 8 ]; do
		hw=$((hw+12000))
		printf 'state: RUNNING\nowner_pid   : %s\nhw_ptr      : %s\nappl_ptr    : %s\n' $$ $hw $hw > $st.t
		mv $st.t $st
		usleep 40000
		i=$((i+1))
	done
	if [ -f /mock/gaincall ] && [ -e $ZCD_LOGROOT/audio.gain ]; then
		# Ring only after the raised step is inside its playback wait.
		w=0
		while [ $w -lt 100 ]; do
			[ "$(grep -c 'AUDIO snapshot during-playback' $ZCD_LOGROOT/commands.log)" -ge 2 ] && break
			usleep 40000; w=$((w+1))
		done
		usleep 400000
		: > /mock/menuheld
		w=0
		while [ $w -lt 100 ]; do usleep 50000; w=$((w+1)); done
	fi
	pass=$((pass+1))
done
echo closed > $st
fr=$((pass*96000))
# Stand in for the kernel's delayed codec power-down.
if [ -f /mock/latedown ]; then
	echo 3 > /mock/latedown
	mv /mock/latedown /mock/downwait
else
	off
fi
[ -f /mock/nodrain ] || echo "ZCD_PLAY threshold state=3 appl=4096 hw=0 accepted=4096"
echo "ZCD_PLAY drain_setup hw=$fr appl=$fr draining=1"
echo "ZCD_PLAY pid=$$ wav_frames=96000 rate=48000 channels=2 bits=16"
echo "ZCD_PLAY negotiated period=1024 periods=4 buffer=4096 rate=48000 start_threshold=4096 stop_threshold=4096"
echo "ZCD_PLAY requested=$fr accepted=$fr discarded=0 retried=0"
echo "ZCD_PLAY writes=1 partials=0 zero_writes=0 xruns=0 prepares=1 restarts=0 regressions=0"
echo "ZCD_PLAY delay_first=1 delay_last=0 drain=OK timeout=0 stop=0"
echo "ZCD_PLAY result=OK"
''',
    "usr/diag/zcd-fm.bin": r'''#!/bin/sh
echo "FM $1" >> /mock/hw
if [ -f /mock/fmstop ]; then
	rm /mock/fmstop
	echo "900 30 430" > /tmp/zcd0103/tap.c; mv /tmp/zcd0103/tap.c /tmp/zcd0103/tap
	usleep 300000
fi
case "$1" in
rx|phase2) echo on > /mock/fm ;;
standby) echo off > /mock/fm ;;
status)
	if [ "$(cat /mock/fm 2>/dev/null)" = on ]; then echo "fm reception established rssi=98 stereo=1"; exit 0; fi
	echo "fm reception not established rssi=0 fsm=0"; exit 1 ;;
esac
exit 0
''',
    "usr/diag/zcd-fm-tuner": r'''#!/bin/sh
[ "$ZCD_FM_EXECUTE$ZCD_FM_TUNER_CONSENT" = 11 ] || exit 3
args=
for a in "$@"; do [ "$a" = --execute ] || args="$args $a"; done
echo "TUNER $1" >> /mock/hw
if [ "$1" = open ]; then echo on > /mock/fm; fi
if [ -f /mock/tunerstop ] && [ "$1" = scan ]; then
	trap 'echo term > /mock/tunerterm; exit 143' TERM
	echo "900 30 430" > /tmp/zcd0103/tap.c; mv /tmp/zcd0103/tap.c /tmp/zcd0103/tap
	i=0; while [ $i -lt 100 ]; do usleep 20000; i=$((i+1)); done
fi
exec /mock/tuner $args --model
''',
    "sbin/insmod": "#!/bin/sh\nexit 0\n",
    "usr/diag/zcd-cam-preview": r'''#!/bin/sh
echo "CAMERA $*" >> /mock/hw
sess=; snapd=; allow=0
while [ $# -gt 0 ]; do
	case "$1" in
	--session) sess=$2; shift ;;
	--snap-dir) snapd=$2; shift ;;
	--allow-snap) allow=1 ;;
	esac
	shift
done
if [ -n "$sess" ]; then
	trap 'echo term > /mock/sessterm; exit 143' TERM
	n=0; snaps=0; last=
	while :; do
		n=$((n+1))
		lock=1
		[ -f /mock/nolock ] && lock=0
		show=$(cat $sess/show 2>/dev/null || echo 0)
		tag=$(cat $sess/snap 2>/dev/null)
		if [ -n "$snapd" ] && [ "$allow" = 1 ] && [ -n "$tag" ] && [ "$tag" != "$last" ]; then
			last=$tag; snaps=$((snaps+1)); echo frame > $snapd/cam-$tag.nv12
		fi
		ref=$(cat $sess/ref 2>/dev/null)
		case "$ref" in c*) cref=$ref; lref=; rref= ;; l*) lref=$ref ;; r*) rref=$ref ;; esac
		echo "t=1 phase=run frames=$n shown=$n lock=$lock status=0x0 display=$show color=1 luma=100 chroma=20 marks=40 mark_x=300 mark_top=0 snaps=$snaps fps10=250 mdiff=2 cref=${cref:-none} dref=3 dx=0 lref=${lref:-none} dl=3 rref=${rref:-none} dr=3" > $sess/st.t
		mv $sess/st.t $sess/state
		usleep 20000
	done
fi
if [ -f /mock/camhold ]; then
	echo $$ > /mock/campid
	trap 'echo term > /mock/camterm; exit 143' TERM
	echo "900 30 430" > /tmp/zcd0103/tap.c; mv /tmp/zcd0103/tap.c /tmp/zcd0103/tap
	i=0; while [ $i -lt 200 ]; do usleep 50000; i=$((i+1)); done
	echo late > /mock/camterm
fi
echo "cam-preview frames=50"
''',
    "usr/diag/zcd-input-watch": r'''#!/bin/sh
case "$1" in
--angle-record) ZCD_ANGLE_PIO=/mock/pio ZCD_ANGLE_ADC=/mock/adc exec /mock/iw "$@" ;;
--angle-report|--camsteer-report) exec /mock/iw "$@" ;;
esac
[ "$1" = --observe ] || exit 1
echo "OBS start devices=4 pio=1 lradc=1" >> "$2"
exec /bin/busybox sleep 1000
''',
    "bin/sleep": r'''#!/bin/sh
# Shorten only the FM settle delay and the cleanup-failure pause.
case "$1" in 1|2|3) exec /bin/busybox usleep 20000 ;; esac
exec /bin/busybox sleep "$@"
''',
}


class Harness:
    def __init__(self, work):
        self.work = Path(work)
        self.img = self.work / "img"
        self.img.mkdir()
        subprocess.run(f"gzip -dc '{IMAGE}' | cpio -idm --quiet", shell=True, cwd=self.img, check=True)
        self.libs = []
        extra = os.environ.get("ZCD_TEST_LIBS")
        if extra:
            self.libs = [p for p in Path(extra).iterdir() if p.is_file()]
        else:
            ldd = subprocess.run(["ldd", str(BUSYBOX)], capture_output=True, text=True).stdout
            for tok in ldd.split():
                if tok.startswith("/") and Path(tok).exists():
                    self.libs.append(Path(tok))
        self.bins = self.work / "bins"
        self.bins.mkdir()
        cc = ["gcc", "-std=c99", "-O2", "-static"]
        t = ROOT / "tools"
        subprocess.run(cc + ["-o", str(self.bins / "svc"), str(t / "mcu/zcd-mcu-svc.c"), str(t / "mcu/zcd_mcu_frame.c")], check=True)
        subprocess.run(cc + ["-o", str(self.bins / "aux"), str(t / "audio/zcd-aux.c"), str(t / "audio/zcd_aux_proto.c")], check=True)
        subprocess.run(cc + ["-o", str(self.bins / "fb"), str(t / "diag/zcd-fb-menu.c")], check=True)
        subprocess.run(cc + ["-o", str(self.bins / "iw"), str(t / "diag/zcd-input-watch.c")], check=True)
        subprocess.run(cc + ["-DZCD_FM_MODEL", "-o", str(self.bins / "tuner"), str(t / "fm/zcd-fm-tuner.c")], check=True)
        subprocess.run(cc + ["-DZCD_REG_HOST", "-o", str(self.bins / "reg"), str(t / "diag/zcd-reg.c")], check=True)

    def session(self, name, menu=("full",), rules=None, setup=None, calls=True, bt=(5, 5),
                sd=True, timeout=400):
        root = self.work / name
        # Every session owns its files so concurrent sessions cannot
        # overwrite a library another session has mapped.
        shutil.copytree(self.img, root, symlinks=True, copy_function=shutil.copy2)
        mock = root / "mock"
        mock.mkdir()
        for b in ("svc", "aux", "fb", "iw", "tuner", "reg"):
            shutil.copy(self.bins / b, mock / b)
        pio = bytearray(4096)
        pio[0x8A0:0x8A4] = (0x1800).to_bytes(4, "little")
        (mock / "pio").write_bytes(pio)
        adc = bytearray(4096)
        adc[0x40C] = 32
        (mock / "adc").write_bytes(adc)
        (root / "bin/busybox").unlink()
        shutil.copy(BUSYBOX, root / "bin/busybox")
        for lib in self.libs:
            dst = root / "lib" / lib.name
            dst.unlink(missing_ok=True)
            shutil.copy(lib, dst)
        # BusyBox ash can treat insmod as a builtin and skip the stand-in.
        dash = Path("/bin/dash")
        if dash.exists():
            shutil.copy(dash, root / "bin/dash")
            ldd = subprocess.run(["ldd", str(dash)], capture_output=True, text=True).stdout
            for tok in ldd.split():
                if tok.startswith("/") and Path(tok).exists():
                    dst = root / "lib" / Path(tok).name
                    dst.unlink(missing_ok=True)
                    shutil.copy(tok, dst)
            sh = root / "bin/sh"
            if sh.exists() or sh.is_symlink():
                sh.unlink()
            sh.symlink_to("dash")
        for rel, body in STANDINS.items():
            p = root / rel
            p.unlink()
            p.write_text(body)
            p.chmod(0o755)
        try:
            os.mknod(root / "dev/null", 0o20666, os.makedev(1, 3))
        except OSError:
            (root / "dev/null").touch()
        (root / "dev/fb0").touch()
        (root / "proc/asound/card0/pcm0p/sub0").mkdir(parents=True)
        (root / "proc/asound/card0/pcm0p/sub0/status").write_text("closed\n")
        (root / "proc/meminfo").write_text("MemAvailable: 20000 kB\n")
        (root / "proc/mounts").write_text("/dev/mmcblk0p3 /var/log ext4 rw,relatime 0 0\n" if sd else "")
        (root / "proc/uptime").write_text(Path("/proc/uptime").read_text())
        (root / "sys/class/video4linux/video3").mkdir(parents=True)
        (root / "sys/class/video4linux/video3/name").write_text("sun4i-tvd\n")
        (root / "sys/bus/platform/devices/1c23400.lradc/driver").mkdir(parents=True)
        usb = root / "sys/bus/usb/devices/1-1"
        usb.mkdir(parents=True)
        (usb / "idVendor").write_text("18d1\n")
        (usb / "idProduct").write_text("4ee7\n")
        (mock / "menuq").write_text("".join("%d %d\n" % menu_xy(m) for m in list(menu) + ["finish"]))
        (mock / "hw").write_text("")
        if setup:
            setup(root)
        logs = root / "ram" / BUILD
        s = Session(root, logs, rules or {}, calls, bt)
        env = {"ZCD_RAM_ROOT": "1", "ZCD_BOOTMNT": "/usr/diag", "ZCD_LOGROOT": f"/ram/{BUILD}",
               "ZCD_SDLOG": f"/var/log/{BUILD}", "ZCD_MENU_REV": BUILD, "ZCD_MCU_TX_PROFILE": "0103",
               "ZCD_MCU_REDACT": "1", "PATH": "/bin:/usr/bin:/usr/sbin:/usr/diag:/sbin",
               "ZCD_0103_HOLD_S": "0", "ZCD_0103_WATCH_S": "2", "ZCD_0103_IDLE_S": "20",
               "ZCD_COLLECT_SECONDS": "5", "ZCD_ANGLE_MS": "80", "ZCD_0105_PRESS_S": "1"}
        if (mock / "splashresult").exists():
            env["ZCD_SPLASH_RESULT"] = (mock / "splashresult").read_text()
        # Device overrides a live image must ignore.
        if name == "full":
            env.update({"ZCD_PCM_STATUS": "/missing", "ZCD_ASOUND_ROOT": "/missing", "ZCD_TONE": "/missing",
                        "ZCD_FM_BIN": "/missing", "ZCD_AUX_BIN": "/missing", "ZCD_CAMERA_SYSFS": "/missing",
                        "ZCD_GAIN_CONSENT": "1", "ZCD_ANGLE_PIO": "/missing"})
        with open(mock / "stdout", "wb") as sink:
            proc = subprocess.Popen(["chroot", str(root), "/bin/sh", "/usr/bin/zcd-menu.sh"], env=env,
                                    stdout=sink, stderr=subprocess.STDOUT, start_new_session=True)
        stop = threading.Event()
        th = threading.Thread(target=s.drive, args=(stop,), daemon=True)
        th.start()
        try:
            proc.wait(timeout=timeout)
        except subprocess.TimeoutExpired:
            os.killpg(proc.pid, 9)
            proc.wait()
            s.error = "timeout"
        out = (mock / "stdout").read_bytes()
        stop.set()
        th.join()
        try:
            os.killpg(proc.pid, 9)
        except ProcessLookupError:
            pass
        s.rc = proc.returncode
        s.out = out.decode(errors="replace")
        if not logs.exists():
            print(s.rc, s.out)
            raise SystemExit("menu did not start")
        if KEEP and name in ("full", "sim"):
            dst = KEEP / name
            shutil.rmtree(dst, ignore_errors=True)
            shutil.copytree(logs, dst)
            (dst / "pages.log").write_text("\n".join(s.pages))
        # Keep only the evidence so many sessions fit in /tmp.
        for child in root.iterdir():
            if child.name not in ("ram", "var", "mock"):
                shutil.rmtree(child, ignore_errors=True) if child.is_dir() else child.unlink()
        for b in ("svc", "aux", "fb", "iw", "tuner", "reg"):
            (mock / b).unlink(missing_ok=True)
        return s


class Session:
    def __init__(self, root, logs, rules, calls, bt):
        self.root, self.logs, self.rules, self.calls, self.bt = root, logs, rules, calls, bt
        self.mock = root / "mock"
        self.pages = []
        self.taps = []
        self.seen = {}
        self.error = None
        self.tapn = 0
        self.evn = 0
        self.fed = None
        self.cycle = None
        self.windows = set()

    def read(self, rel):
        p = self.logs / rel
        return p.read_text(errors="replace") if p.exists() else ""

    def cmds(self, tid=None):
        out = []
        for line in self.read("commands.log").splitlines():
            parts = line.split(" ", 5)
            if len(parts) < 6:
                continue
            if tid is None or parts[1] == f"id={tid}":
                out.append(parts[5])
        return out

    def attempts(self):
        return [l.split("\t") for l in self.read("attempts.tsv").splitlines() if l]

    def results(self):
        return {a[1]: a[3] for a in self.attempts()}

    def report(self):
        return json.loads(self.read("zcd-0103-report.json"))

    def tx_bytes(self):
        p = self.logs / "mcu-mock-tx.bin"
        data = p.read_bytes() if p.exists() else b""
        out, i = [], 0
        while i + 4 < len(data):
            n = data[i + 2]
            out.append(data[i + 3])
            i += n + 5
        return out

    def tap(self, x, y):
        seqp = self.mock / "tapseq"
        try:
            self.tapn = int(seqp.read_text().strip() or "0")
        except (OSError, ValueError):
            pass
        self.tapn += 1
        seqp.write_text(f"{self.tapn}\n")
        d = self.root / "tmp/zcd0103"
        d.mkdir(parents=True, exist_ok=True)
        (d / "tap.t").write_text(f"{self.tapn} {x} {y}\n")
        os.replace(d / "tap.t", d / "tap")

    def choose(self, tid, layout):
        key = (tid, layout)
        n = self.seen.get(key, 0)
        self.seen[key] = n + 1
        for k in ((tid, layout, n), (tid, layout), ("*", layout)):
            if k in self.rules:
                v = self.rules[k]
                return v(self) if callable(v) else v
        if tid in ("m_raw", "g_angle") and layout == "consent":
            return "skip"
        return DEFAULT.get(layout)

    def sync_feed(self, tid):
        rx = self.logs / "mcu-mock-rx.bin"
        for _ in range(100):
            if not rx.exists():
                break
            time.sleep(0.01)
        else:
            return
        self.feed(tid)
        for _ in range(100):
            if not rx.exists():
                break
            time.sleep(0.01)
        time.sleep(0.15)

    def panel_window(self, tid, page):
        """Feed one guided panel window."""
        m = re.search(r"PRESS (\d) OF 3", page)
        kind = f"press{m[1]}" if m else "idle" if "TOUCH NOTHING" in page else None
        if kind is None or (tid, kind) in self.windows:
            return
        self.windows.add((tid, kind))
        if not (self.logs / "input-events.log.panel").exists():
            (self.mock / "nopanelflag").touch()
        up = float(Path("/proc/uptime").read_text().split()[0])
        ms = int(up * 1000)
        self.evn += 1
        with open(self.logs / "input-events.log", "a") as fp:
            fp.write(f"OBS adc_window start={ms} t={ms + 100} time=00:00:00 samples=51 min=32 max=32 last=32\n")
            fp.write(f"EV {self.evn} t={ms} time=00:00:00 KNOB dev=event2 code=8 value=1 adc=32\n")
            if kind != "idle" and (self.mock / "signals").exists() and tid == "c_home":
                fp.write(f"OBS touch t={ms + 50} time=00:00:00 down dev=event1 raw_x=4000 raw_y=100\n")
        if kind == "idle" or not (self.mock / "signals").exists() or tid != "c_mode":
            return
        rx = self.logs / "mcu-mock-rx.bin"
        for _ in range(100):
            if not rx.exists():
                break
            time.sleep(0.01)
        tmp = self.logs / "rx.t"
        tmp.write_bytes(frame(0x10, [0, 0, 0, 0, 0, 7]) + frame(0x11, [0, 0, 0, 0, 0, 7]))
        os.replace(tmp, rx)
        for _ in range(100):
            if not rx.exists():
                break
            time.sleep(0.01)
        time.sleep(0.2)

    def drop_bt(self):
        # Disconnect while the Bluetooth route is being prepared.
        self.bt = (1, 0)
        self.sync_feed("b_pause")
        return None

    def feed(self, tid):
        rx = self.logs / "mcu-mock-rx.bin"
        if not self.logs.exists() or rx.exists() or not (self.logs / "mcu-svc.pid").exists():
            return
        state = CALLS.get(tid, self.bt) if self.calls else self.bt
        if self.cycle:
            state = self.cycle
        data = frame(0x12, [7, 0xE4, 1, 4, 0, 0, 0x32, 0x32])
        data += frame(0x13, [0, 1, 0, 0, 0])
        if (self.mock / "sparse").exists():
            # One 0x14 report, then only clock and key traffic.
            if not (self.mock / "sparsed").exists():
                (self.mock / "sparsed").touch()
                data += frame(0x14, [3, 5])
            state = None
        if state:
            data += frame(0x14, list(state))
            if state[0] == 4:
                data += frame(0x15, HEARTBEAT)
        if not (self.mock / "sparse").exists():
            data += frame(0x30, list(b"SONG")) + frame(0x31, list(b"BAND")) + frame(0x32, list(b"DISC"))
            data += frame(0x33, [3, 25]) + frame(0x34, [1, 5])
        if tid == "g_angle":
            try:
                _, _, phase, gear, wheel = (self.root / "tmp/zcd0103/angle/stage").read_text().split()
            except (OSError, ValueError):
                phase = ""
            if phase:
                # A synthetic unknown field follows the wheel; PE11 follows reverse.
                data += frame(0x60, [{"left": 20, "center": 100, "right": 180}[wheel], 0])
                with open(self.mock / "pio", "r+b") as fp:
                    fp.seek(0x8A0)
                    fp.write((0x1000 if gear == "reverse" else 0x1800).to_bytes(4, "little"))
        if tid.startswith("t_") and not (self.mock / "quiet").exists():
            try:
                _, _, phase, gear, wheel = (self.root / "tmp/zcd0103/angle/stage").read_text().split()
            except (OSError, ValueError):
                phase = ""
            if phase:
                data += frame(0x60, [{"left": 20, "right": 180}.get(wheel, 100), 0])
                with open(self.mock / "pio", "r+b") as fp:
                    fp.seek(0x8A0)
                    fp.write((0x1000 if gear == "reverse" else 0x1800).to_bytes(4, "little"))
        if tid in ("p_book", "p_hist"):
            data += frame(0x16 if tid == "p_book" else 0x17, [0, 0, 1, 2, 0x41, 0x42])
        tmp = self.logs / "rx.t"
        tmp.write_bytes(data)
        os.replace(tmp, rx)

    def set_cycle(self, state, tid):
        self.cycle = state
        self.sync_feed(tid)

    def drive(self, stop):
        last = None
        nextfeed = 0
        tid = "none"
        while not stop.is_set():
            up = self.root / "proc/uptime.t"
            up.write_text(Path("/proc/uptime").read_text())
            os.replace(up, self.root / "proc/uptime")
            try:
                tid = (self.logs / "collect.testid").read_text().strip() or "none"
            except OSError:
                pass
            now = time.monotonic()
            if (self.mock / "menuheld").exists() and not (self.mock / "menucalled").exists():
                (self.mock / "menucalled").touch()
                self.cycle = (4, 2)
            if now >= nextfeed:
                self.feed(tid)
                nextfeed = now + 0.15
            try:
                pid = (self.mock / "pageid").read_text().strip()
            except OSError:
                pid = last
            if pid != last:
                last = pid
                page = (self.mock / "page").read_text(errors="replace")
                lines = page.split("\n")
                layout = lines[1] if len(lines) > 1 else "none"
                self.pages.append(f"[{tid}] " + page.replace("\n", " | "))
                if layout in ("run", "consent") and tid[:2] in ("p_", "b_", "k_") and tid != self.fed and \
                        (self.logs / "mcu-svc.pid").exists() and not (self.mock / "nosvc").exists():
                    self.fed = tid
                    self.sync_feed(tid)
                if layout == "busy" and "WAITING FOR RECORDS" in page:
                    self.sync_feed(tid)
                if layout == "busy" and tid.startswith("c_") and (self.logs / "input-events.log").exists():
                    self.panel_window(tid, page)
                if layout == "watch" and (self.logs / "input-events.log").exists():
                    self.evn += 1
                    with open(self.logs / "input-events.log", "a") as fp:
                        fp.write(f"EV {self.evn} t=1 time=00:00:00 KNOB dev=event2 code=8 value=1 adc=32\n")
                if (self.mock / "signals").exists():
                    if tid == "r_pe11":
                        if layout == "watch" and "shift into REVERSE" in page:
                            (self.mock / "reg0x01C208A0").write_text("0x00001000\n")
                        elif layout == "watch":
                            (self.mock / "reg0x01C208A0").write_text("0x00001800\n")
                    if tid == "v_lights":
                        on = layout == "watch" and "headlights ON" in page
                        (self.mock / "reg0x01C2340C").write_text("0x00000020\n" if on else "0x00000027\n")
                if layout.startswith("target:"):
                    _, x, y = layout.split(":")
                    if self.rules.get((tid, "target")) == "stop":
                        self.tap(*button_xy("busy", "stop"))
                    else:
                        self.tap(int(x), int(y))
                elif layout == "watch" and tid in CALLS and self.calls and "WAITING FOR A FRESH" in page:
                    # Let the mock MCU report the call before answering.
                    self.feed(tid)
                elif layout == "watch" and tid == "c_knob_ccw" and not self.seen.get((tid, layout)):
                    self.seen[(tid, layout)] = 1
                elif layout == "source" and tid in CYCLES and self.calls and (tid, "source") not in self.rules:
                    if self.cycle is None:
                        self.set_cycle((4, CYCLES[tid][1]), tid)
                elif layout == "call" and (tid, "call") not in self.rules and self.cycle:
                    if self.cycle[1] != 4:
                        self.set_cycle((4, 4), tid)
                    else:
                        self.set_cycle(None, tid)
                        (self.mock / "menugo").touch()
                elif layout == "call" and not self.cycle and (self.logs / "mcu-svc.pid").exists() and \
                        (tid, "call") not in self.rules:
                    pass
                elif layout == "call" and not (self.logs / "mcu-svc.pid").exists() and (tid, "call") not in self.rules:
                    self.taps.append((tid, layout, "done", len(self.cmds())))
                    self.tap(*button_xy(layout, "done"))
                elif layout != "none":
                    hit = self.choose(tid, layout)
                    if hit:
                        self.taps.append((tid, layout, hit, len(self.cmds())))
                        self.tap(*button_xy(layout, hit))
                (self.mock / "ack").write_text(pid + "\n")
            time.sleep(0.005)


FAILS = []
PASSES = []


def check(name, cond, detail=""):
    (PASSES if cond else FAILS).append(name)
    print(("PASS " if cond else "FAIL ") + name + ("" if cond else f" :: {detail}"), flush=True)


def order(seq, wanted):
    i = 0
    for s in seq:
        if i < len(wanted) and s.startswith(wanted[i]):
            i += 1
    return i == len(wanted)


def iso_note(s):
    return next((a[5] for a in s.attempts() if a[1] == "f_daconfm"), "")


def functional(cmds):
    return [c for c in cmds if c.startswith(("TX ", "AUX ", "AUDIO ", "FM ", "PLAY start", "CAMERA open"))
            and "REFUSED" not in c]


def after_tap(s, tid, hit):
    for t, layout, h, n in s.taps:
        if t == tid and h == hit:
            lines = s.read("commands.log").splitlines()[n:]
            return [l.split(" ", 5)[5] for l in lines if "stage=cleanup" not in l]
    return None


def main():
    work = tempfile.mkdtemp(prefix="zcd0103r2-")
    h = Harness(work)
    img = h.img

    # Package bytes.
    global BUILD
    packaged = (img / "etc/zcd-0103").read_text().strip()
    if packaged:
        BUILD = packaged
    check("build id exact", packaged == BUILD)
    check("gain recover packaged", (img / "usr/diag/zcd-gain-recover.sh").exists())
    check("restore-gain-keep packaged", "restore-gain-keep" in (img / "usr/diag/zcd-audio-func.sh").read_text())
    check("live marker exact", (img / "etc/zcd-live.conf").read_bytes() == b"ZCD_LIVE_PACKAGE=1\n")
    check("busybox grep live marker", subprocess.run([str(BUSYBOX), "grep", "-qx", "ZCD_LIVE_PACKAGE=1",
                                                      str(img / "etc/zcd-live.conf")]).returncode == 0)
    texts = [p for p in (img / "etc").iterdir() if p.is_file()] + list((img / "usr/diag").glob("*.sh")) + \
        [img / "usr/bin/zcd-menu.sh", img / "usr/diag/zcd-0103-coverage.csv"]
    if (img / "etc/zcd-aa").is_dir():
        texts += [p for p in (img / "etc/zcd-aa").iterdir() if p.is_file()]
    check("no CR in packaged text", all(
        b"\r" not in data for p in texts
        for data in (p.read_bytes(),)
        if b"\0" not in data))
    check("aa runtime packaged", (img / "etc/zcd-aa/p2-runtime.sh").is_file()
          and (img / "etc/zcd-aa/lehu-p2.sha256").is_file()
          and (img / "etc/zcd-aa/wired.toml").is_file())
    check("aa permit absent", not (img / "etc/zcd-aa/allow-wired").exists())
    for p in texts:
        if p.suffix == ".sh":
            r = subprocess.run([str(BUSYBOX), "sh", "-n", str(p)], capture_output=True, text=True)
            check(f"busybox syntax {p.name}", r.returncode == 0, r.stderr)
    manifest = dict(l.split() for l in (img / "etc/zcd-0103-hashes").read_text().splitlines())
    import hashlib
    check("manifest guide hash", manifest["guide"] == hashlib.sha256((img / "usr/diag/zcd-0103.sh").read_bytes()).hexdigest())
    check("manifest audio hash", manifest.get("audio") == hashlib.sha256((img / "usr/diag/zcd-audio-func.sh").read_bytes()).hexdigest())
    if BUILD.endswith("0109"):
        check("0109 fat helper packaged", "prepare_fm_only_0109" in (img / "usr/diag/zcd-audio-func.sh").read_text()
              and "fat-snap)" in (img / "usr/diag/zcd-audio-func.sh").read_text())
    player = (img / "usr/diag/zcd-play").read_bytes()
    check("packaged player writes directly", b"pcm_writei\0" not in player and b"ZCD_PLAY threshold state=" in player)
    check("packaged player streams wav", b"ZCD_PLAY stream period=" in player)
    smap_img = (img / "etc/zcd-speaker-map.conf").read_text()
    check("verified speaker map packaged", all(x in smap_img.splitlines() for x in (
        "channel_80=fl", "channel_A0=fr", "channel_C0=rl", "channel_E0=rr", "verified=1")), smap_img)
    tuner = (img / "usr/diag/zcd-fm-tuner").read_bytes()
    check("packaged tuner needs consent and has no model", b"ZCD_FM_TUNER_CONSENT" in tuner and b"--model" not in tuner
          and b"tuner needs --execute on the radio" in tuner)
    check("packaged pe11 helper has no mock", b"ZCD_PE11_MOCK" not in (img / "usr/diag/zcd-reg").read_bytes())
    leftovers = [(p.name, k) for p in (img / "usr/diag").iterdir() if p.is_file()
                 and p.read_bytes()[:4] == b"\x7fELF"
                 for k in (b"ZCD_AUX_MOCK_LOG", b"mock ack", b"--mock-uart", b"ZCD_ANGLE_PIO", b"ZCD_ANGLE_ADC",
                           b"--model", b"ZCD_FAKE_MODE", b"ZCD_PE11_MOCK", b"host pe_pull")
                 if k in p.read_bytes()]
    check("packaged binaries carry no device stand-ins", not leftovers, leftovers)
    for name, dev in (("zcd-aux.bin", b"/dev/i2c-0"), ("zcd-fm-tuner", b"/dev/i2c-0"), ("zcd-reg", b"/dev/mem"),
                      ("zcd-input-watch", b"/dev/input"), ("zcd-cam-preview", b"/dev/fb0")):
        check(f"packaged {name} opens {dev.decode()}", dev in (img / "usr/diag" / name).read_bytes())
    check("no host test helpers packaged", not [p.name for p in img.rglob("*")
                                                if re.match(r"(test_|test-|mock)", p.name)])
    wav = img / "usr/share/sounds/zcd-tone-2s.wav"
    check("known diagnostic tone packaged", hashlib.sha256(wav.read_bytes()).hexdigest() ==
          "45dd80da89f026b4c075b7438e2bceda9e8b48f90888ca614da4122bed83c27e")
    check("106.7 fm binary unchanged", manifest["fmbin"] ==
          "708b8759dbf61347cd78dd824b8590dae22519851a6e7063678f8dc59dfa487a", manifest["fmbin"])
    for layout, (ids, _) in LAYOUTS.items():
        for hit in ids:
            x, y = button_xy(layout, hit)
            got = subprocess.check_output([str(h.bins / "fb"), "--hit-page-0103", layout, str(x), str(y)], text=True).strip()
            if got != hit:
                check(f"hit {layout} {hit}", False, got)
    for m in MENU:
        x, y = menu_xy(m)
        got = subprocess.check_output([str(h.bins / "fb"), "--hit-menu-0103", str(x), str(y)], text=True).strip()
        if got != m:
            check(f"menu hit {m}", False, got)
    check("button hit testing", not any(f.startswith(("hit ", "menu hit")) for f in FAILS))
    init = (img / "init").read_bytes()
    check("packaged init can load the splash",
          (b"/etc/toyota-fallback.zsp" in init or b"/usr/share/zcd/splash.zsp" in init) and
          b"/mnt/zcd-boot/zcd-splash.zsp" in init and b"SPLASH drawn " in (img / "usr/diag/zcd-fb-menu").read_bytes())
    r = subprocess.run([str(h.bins / "fb"), "--host", "--splash", str(img / "absent.zsp")],
                       capture_output=True, text=True)
    check("missing splash falls back", r.returncode == 2 and "SPLASH missing" in r.stderr, r)
    splash = img / "usr/share/zcd/splash.zsp"
    if splash.exists():
        r = subprocess.run([str(h.bins / "fb"), "--host", "--splash", str(splash)], capture_output=True, text=True)
        check("packaged splash renders", r.returncode == 0 and "SPLASH drawn 800x480 bpp=32" in r.stdout and
              manifest.get("splash") == hashlib.sha256(splash.read_bytes()).hexdigest(), r)
    else:
        check("no splash manifest without a splash", "splash" not in manifest)

    # Complete guided session.
    full = h.session("full")
    res = full.results()
    check("full session exits", full.error is None and full.rc == 0, full.out[-2000:])
    check("hardware mode entered", full.read("mode").strip() == "hardware")
    check("no idle timeout", "idle timeout" not in full.read("menu.log"))
    stages = []
    for t, layout, hit, _ in full.taps:
        if layout in ("run", "consent") and t not in stages:
            stages.append(t)
    check("full session covers every section", {t[0] for t in stages} >= set(SECTIONS), stages)
    bad = {k: v for k, v in res.items() if v in ("FAILED", "STOPPED", "SIMULATED")}
    # SD block device is absent in the chroot.
    check("full session no failures", not bad, bad)
    print("FULL RESULTS", json.dumps(res))
    print("FULL STAGES", len(stages), " ".join(stages))

    media = full.cmds("a_media")
    check("fm dac mix packaged", "f_daconfm" in res and "prepare-fm-dac" in (img / "usr/diag/zcd-audio-func.sh").read_text())
    samples = re.findall(r"REGISTER first-running .*? OM_DACA=(0x[0-9A-Fa-f]+)", full.read("audio-commands.log"))
    for name, mask in (("stereo DAC mixer", 0xff028200), ("FM and stereo DAC", 0xff068600)):
        check(name, any(int(v, 16) & 0xff1f9f00 == mask for v in samples), samples)
    audio_log = full.read("audio-commands.log")
    verified = set(re.findall(r"MIXER VERIFIED test=(\S+) .*dvol=43 hpvol=20", audio_log))
    played = {l.split()[1][3:] for l in full.read("commands.log").splitlines() if " PLAY start " in l}
    check("every playback run verifies running registers", played and played == verified
          and "MIXER UNVERIFIED" not in audio_log, (played, verified))
    dac = set(re.findall(r"COMMAND tinymix -D 0 set DAC Playback Volume (\d+)", audio_log))
    hp = set(re.findall(r"COMMAND tinymix -D 0 set Headphone Playback Volume (\d+)", audio_log))
    check("codec gain held at 20", dac == {"20"} and hp <= {"20", "0"} and "20" in hp, (dac, hp))
    check("media order", order(media, ["ARM audio", "TX 0x83 OK", "AUDIO prepare-codec rc=0",
                                       "AUDIO restore-media rc=0", "TX 0x84 OK", "PLAY start", "PLAY ready",
                                       "PLAY verify OK frames=96000 drain=OK", "DISARM audio", "TX 0x83 OK",
                                       "AUDIO stop rc=0", "CLEANUP done rc=0"]), media)
    aux = (full.mock / "auxlog").read_text().splitlines()
    check("pre-unmute order", order(full.cmds("a_pre"), ["TX 0x83 OK", "AUDIO prepare-codec", "AUDIO restore-media",
                                                         "PLAY start", "PLAY ready", "PCM active", "TX 0x84 OK",
                                                         "PCM active", "PLAY verify OK"]), full.cmds("a_pre"))
    check("mute during playback", order(full.cmds("a_mute"), ["PLAY ready", "PCM active", "TX 0x83 OK", "PCM active",
                                                              "TX 0x84 OK", "PCM active", "PLAY verify OK"]))
    check("volume during playback", order(full.cmds("a_vol"), ["PLAY ready", "PCM active", "AUDIO apply rc=0",
                                                               "PCM active", "AUDIO apply rc=0", "PCM active",
                                                               "PLAY verify OK"]))
    check("knob volume applied", "AUDIO apply rc=0 route=dac bal=15 fad=15" in full.cmds("a_knob"))
    alog = full.read("audio-commands.log")
    check("no raw plan-vol", "COMMAND zcd-aux plan-vol " not in alog)
    seg = alog.split("EVIDENCE test=a_media ")[1].split("EVIDENCE test=")[0]
    during = seg.split("RESULT during-playback")[0]
    acks = [l.split()[-1] for l in during.splitlines() if l.startswith("ack i2c")]
    check("routing bytes preserved", acks[-7:] == ["0x77", "0x4d", "0x80", "0xc0", "0xa0", "0xe0", "0x13"]
          and acks.index("0x49") < acks.index("0x4d"), acks)
    seg = alog.split("EVIDENCE test=a_vol ")[1].split("EVIDENCE test=")[0]
    after = seg.split("MEDIA RESTORED")[1].split("PROTECTIVE MUTE")[0]
    acks = [l.split()[-1] for l in after.splitlines() if l.startswith("ack i2c")]
    check("volume keeps routing", len(acks) == 2 and all(int(a, 16) < 0x40 for a in acks), acks)
    check("volume separate from codec gain", "VOLUME applied aux=12 hp_hold=20 dac_hold=20" in after
          and "Headphone Playback Volume 12" not in (full.mock / "hw").read_text()
          and "set Headphone Playback Volume" not in after, after)
    check("linux tone speaker tests removed", not any(k in res for k in ("a_left", "a_right", "a_fad0", "a_bal0")))
    spots = {"k_c80": (0, 30, "80"), "k_ca0": (30, 30, "A0"), "k_cc0": (0, 0, "C0"), "k_ce0": (30, 0, "E0"),
             "k_bal0": (0, 15, "80+C0"), "k_bal30": (30, 15, "A0+E0"), "k_fad0": (15, 0, "C0+E0"),
             "k_fad30": (15, 30, "80+A0")}
    smap = full.read("speaker-map.log")
    check("speaker section opens bluetooth once", order(full.cmds("k_base"), ["AUX plan-bt-factory --vol 20 OK",
                                                                              "TX 0x84 OK", "KEEP bluetooth music"]))
    for k, (b, f, o) in spots.items():
        c = full.cmds(k)
        check(f"speaker {k} over bluetooth", order(c, ["KEEP reused bluetooth route base=0x50",
                                                       f"AUX plan-speakers --bal {b} --fad {f} OK",
                                                       "AUX plan-speakers --bal 15 --fad 15 OK",
                                                       "SPEAKERS restored"])
              and not any(x.startswith(("PLAY", "AUDIO", "TX ")) for x in c)
              and res.get(k) == "PASS" and f"{k} try=1 open={o} bal={b} fad={f} expected=" in smap, c)
    chans = full.read("speaker-channels.conf")
    check("speaker channel mapping saved", all(x in chans for x in (
        "channel_80=fl", "channel_A0=fr", "channel_C0=rl", "channel_E0=rr", "verified=1"))
        and (full.root / f"var/log/{BUILD}/speaker-channels.conf").exists(), chans)
    check("restore all speakers", order(full.cmds("k_restore"), ["AUX plan-speakers --bal 0 --fad 30 OK",
                                                                 "AUX plan-speakers --bal 15 --fad 15 OK"]))
    check("speaker section ends muted", order(full.cmds("k_pop"), ["EQ restored", "TX 0x83 OK", "CLEANUP done rc=0"]),
          full.cmds("k_pop"))
    for t in ("bass", "treble"):
        c = full.cmds(f"k_{t}")
        check(f"{t} full range", order(c, [f"AUX plan-{t} --step 7 OK", f"AUX plan-{t} --step -7 OK",
                                           f"AUX plan-{t} --step 0 OK", f"TONE restored {t}=0"])
              and res.get(f"k_{t}") == "PASS", c)
    for k in ("k_balance", "k_fade"):
        check(f"{k} recentered", "SPEAKERS restored bal=15 fad=15" in full.cmds(k) and res.get(k) == "PASS")
    c = full.cmds("k_loud")
    check("loudness both directions from base source", order(c, [
        "AUX plan-mod --src 0x50 --loudness 1 OK", "AUX plan-mod --src 0x50 --loudness 0 OK",
        "AUX plan-mod --src 0x50 --loudness 1 OK", "AUX plan-mod --src 0x50 --loudness 0 OK"])
          and "LOUDNESS on base=0x50 final=0x50" in c and "LOUDNESS off base=0x50 final=0x54" in c, c)
    for k, b, off in (("a_loud", "0x49", "0x4D"), ("f_loud", "0x42", "0x46")):
        c = full.cmds(k)
        check(f"{k} loudness base source", order(c, [f"AUX plan-mod --src {b} --loudness 1 OK",
                                                     f"LOUDNESS on base={b} final={b}",
                                                     f"AUX plan-mod --src {b} --loudness 0 OK",
                                                     f"LOUDNESS off base={b} final={off}"]), c)
    check("flat and user eq", order(full.cmds("k_flat"), ["AUX plan-eq --preset 2 OK", "AUX plan-eq --preset 0 OK"])
          and order(full.cmds("k_user"), ["EQ user bass=0 treble=0", "AUX plan-eq --preset 1 OK",
                                          "AUX plan-bass --step 0 OK", "AUX plan-treble --step 0 OK",
                                          "AUX plan-eq --preset 0 OK"]))
    for k, n in (("k_classic", 1), ("k_rock", 2), ("k_pop", 3)):
        c = full.cmds(k)
        check(f"eq preset {k}", order(c, [f"AUX plan-eq --preset {n} OK", "AUX plan-eq --preset 0 OK",
                                          "EQ restored preset=0"]) and res.get(k) == "PASS", c)
    check("bluetooth volume steps", order(full.cmds("k_vol"), ["AUX plan-vol-only --vol 12 OK",
                                                               "AUX plan-vol-only --vol 20 OK"]))
    check("rca needs separate outputs", res.get("k_rca") == "NOT_AVAILABLE")
    c = full.cmds("p_audio")
    check("explicit call route", order(c, ["CALLROUTE before mute=1", "ARM phone", "TX 0x83 OK",
                                           "AUX plan-bt-factory --vol 20 OK", "AUX plan-vol-only --vol 20 OK",
                                           "TX 0x84 OK", "ROUTE base=0x50 final=0x54",
                                           "CALLROUTE open base=0x50 final=0x54 aux_vol=20 mute=0 bt=4 call=4",
                                           "CALLROUTE output-checked", "CALLROUTE answered", "TX 0x83 OK"]), c)
    note = next((a[5] for a in full.attempts() if a[1] == "p_audio"), "")
    check("separate call answers", res.get("p_audio") == "PASS"
          and all(x in note for x in ("output=yes", "heard_caller=yes", "caller_heard=yes")), note)
    check("answer opens call route", order(full.cmds("p_answer"), ["CALLROUTE open", "TX 0x87 OK",
                                                                   "CALLROUTE after-0x87"]))
    notes = {a[1]: a[5] for a in full.attempts()}
    check("navigation voice", res.get("b_nav") == "PASS" and all(f"{k}=yes" in notes.get("b_nav", "") for k in (
        "prompt", "duck", "paused", "clear", "returned", "recover")), notes.get("b_nav"))
    check("automatic reconnect recorded", res.get("b_auto") == "PASS" and "first_state=5" in notes.get("b_auto", ""),
          notes.get("b_auto"))
    check("metadata fields confirmed", res.get("b_meta") == "PASS" and all(f"{k}=yes" in notes.get("b_meta", "")
          for k in ("title", "artist", "album", "duration", "position")), notes.get("b_meta"))
    check("metadata fields labeled", any("TITLE: SONG" in p and "ARTIST: BAND" in p and "ALBUM: DISC" in p
                                         and "TIME: 1:05 / 3:25" in p for p in full.pages))
    check("passed bluetooth controls left to menu", not any(k in res for k in (
        "b_connect", "b_pause", "b_resume", "b_next", "b_prev", "b_seek", "b_manual", "b_disc", "b_reconn")))
    check("call transfer both ways", sum(c.startswith("TX 0x93 OK") for c in full.cmds("p_xfer")) == 2
          and res.get("p_xfer") == "PASS", full.cmds("p_xfer"))
    for k, (src, first) in CYCLES.items():
        c = full.cmds(k)
        mute = 1 if k == "p_muted" else 0
        end = 1 if mute or src == "menu" else 0
        check(f"call cycle {k}", order(c, [f"SOURCE open {src} vol=16", f"CALLCYCLE begin source={src} vol=16 user_mute={mute}",
                                           "TX 0x83 OK", f"SOURCE closed {src}",
                                           "CALLROUTE open base=0x50 final=0x54 aux_vol=20 mute=0",
                                           "MICROUTE host=none", "CALLCYCLE ended", "SOURCE closed call",
                                           f"CALLCYCLE restored source={src} vol=16 user_mute={mute} mute={end}"])
              and res.get(k) == "PASS" and f"first_call={first}" in notes.get(k, ""), (c, notes.get(k)))
        check(f"call cycle answers {k}", all(f"{q}=yes" in notes.get(k, "") for q in (
            "heard_caller", "caller_heard", "music_paused", "music_resumed", "caller_number", "caller_name",
            "restored")) and "number_len=10" in notes.get(k, ""), notes.get(k))
    c = full.cmds("p_muted")
    check("user mute preserved around call", sum(x.startswith("TX 0x84 OK") for x in c) == 1, c)
    check("fm call cycle restores fm", order(full.cmds("p_fromfm"), ["FM route rc=0", "AUX plan-vol-only --vol 16 OK",
                                                                    "FM stop rc=0", "CALLROUTE open", "FM route rc=0",
                                                                    "AUX plan-vol-only --vol 16 OK", "TX 0x84 OK"]))
    check("linux call cycle restores linux", order(full.cmds("p_fromlinux"), [
        "PLAY ready", "SOURCE player stopped", "AUDIO stop rc=0", "CALLROUTE open", "AUDIO restore-media rc=0",
        "AUDIO apply rc=0", "TX 0x84 OK", "PLAY ready"]), full.cmds("p_fromlinux"))
    check("caller number shown", any("CALLER NUMBER: 5550100123" in p for p in full.pages))
    ev = {l.split("\t")[0]: l.split("\t") for l in full.read("evidence.tsv").splitlines()[1:]}
    check("evidence classes", ev["a_media"][6] == "user_confirmed" and "pcm_running=1" in ev["a_media"][4]
          and ev["a_media"][3].startswith("completed") and ev["m_link"][6] == "hardware_observed"
          and ev["m_raw"][6] == "skipped" and ev["k_rca"][6] == "unknown", ev.get("a_media"))
    check("progress saved", (full.root / f"var/log/{BUILD}/progress.txt").exists()
          and (full.root / f"var/log/{BUILD}/evidence.tsv").exists())
    check("cleanup mute reason", any(c.startswith("MUTE reason=cleanup user_mute=0") for c in full.cmds("a_media")))
    check("automatic call handling offered", "AUTOCALL on" in full.cmds("p_autoon"))
    check("optional phone tests left to menu", not any(k in res for k in ("p_key", "p_book", "p_hist")))
    fseg = full.read("fm-commands.log").split("FM 0103 route")[1].split("FM 0103 status")[0]
    acks = [l.split()[-1] for l in fseg.splitlines() if l.startswith("ack i2c")]
    check("fm routing bytes", "0x42" in acks and acks.index("0x42") < acks.index("0x46") and acks[-1] == "0x13", acks)
    check("media stays centered", "MEDIA RESTORED final_src=0x4D bal=15 fad=15 vol=20" in alog)
    fm = full.cmds("f_listen")
    check("fm active listening", order(fm, ["TX 0x83 OK", "FM tune rc=0", "FM route rc=0", "TX 0x84 OK",
                                            "FM status rc=0", "FM status rc=0", "TX 0x83 OK", "FM stop rc=0"]), fm)
    iso = full.cmds("f_daconfm")
    check("audio isolation order", order(iso, [
        "TX 0x83 OK", "FM tune rc=0", "FM route rc=0", "TX 0x84 OK", "ISOLATION heard baseline=yes",
        "TX 0x83 OK", "AUDIO prepare-fm-dac rc=0 route=mixer", "ISOLATION diagnostic mode=fm-dac fm_src=0x46 dvol=43",
        "TX 0x84 OK", "PLAY start", "PLAY ready", "PLAY pointers ok", "PLAY verify OK frames=192000 drain=OK",
        "FM status rc=0", "ISOLATION heard fm_during=yes", "ISOLATION heard tone_mix=yes",
        "TX 0x83 OK", "AUDIO leave-fm-dac rc=0", "FM route rc=0", "TX 0x84 OK", "ISOLATION heard fm_restored=yes",
        "ISOLATION class=investigate_external_media_source", "TX 0x83 OK", "FM stop rc=0",
        "AUDIO prepare-codec rc=0 route=dac", "AUDIO restore-media rc=0 route=dac", "TX 0x84 OK",
        "PLAY verify OK frames=96000 drain=OK", "ISOLATION heard tone_direct=yes", "CLEANUP done rc=0"])
          and res.get("f_daconfm") == "HEARD", iso)
    iseg = alog.split("EVIDENCE test=f_daconfm route=fm-dac")[1].split("EVIDENCE test=")[0]
    acks = [l.split()[-1] for l in iseg.split("FM DAC MIX RESTORED")[0].splitlines() if l.startswith("ack i2c")]
    check("isolation keeps the FM speaker route", "FM DAC MIX RESTORED final_src=0x46 bal=15 fad=15 vol=20" in iseg
          and acks[-1] == "0x13" and "0x46" in acks and "0x4d" not in acks, acks)
    starts = len([c for c in full.cmds() if c.startswith("PLAY start")])
    drained = len([c for c in full.cmds() if c.startswith("PLAY pointers ok")])
    cut = len([c for c in full.cmds() if c.startswith("CLEANUP player stopped")])
    check("every completed playback checks pointers", drained and cut <= 1 and drained + cut == starts,
          (starts, drained, cut))
    check("call source playback checks pointers", "TX 0x83 OK" in " ".join(full.cmds("p_fromlinux")) and
          order(full.cmds("p_fromlinux"), ["CALLCYCLE begin", "PLAY pointers ok", "PLAY verify OK",
                                           "SOURCE player stopped"]), full.cmds("p_fromlinux"))
    check("no gain step by default", all(l == "0x8002B000 step=none" for l in
                                         (full.mock / "playgain").read_text().splitlines()))
    check("isolation and panel logs saved", (full.root / f"var/log/{BUILD}/audio-isolation.log").exists()
          and (full.root / f"var/log/{BUILD}/panel-correlation.log").exists())
    check("fm station and scan need consent", all(any(t == k and l == "consent" for t, l, *_ in full.taps)
                                                  for k in ("f_station", "f_scan", "r_pe11")))
    c = full.cmds("f_station")
    check("fm station selection", order(c, ["ARM fm", "FM TUNER consent", "TX 0x83 OK", "AUX plan-mute OK",
                                            "FM tuner open --freq 10670 rc=0", "FM route rc=0", "TX 0x84 OK",
                                            "FM tuner status rc=0", "TX 0x83 OK", "FM stop rc=0", "CLEANUP done rc=0"])
          and res.get("f_station") == "HEARD", c)
    check("fm scan stores stations", res.get("f_scan") == "PASS" and len(full.read("fm-stations.log").splitlines()) == 2
          and "FM scan stations=2 last=95.50" in notes.get("f_scan", ""), notes.get("f_scan"))
    check("pe11 restored after test", order(full.cmds("r_pe11"), ["PE11 input PE11 mux=0 pull=1",
                                                                  "PE11 restored PE11 mux=7 pull=0 level=0 cfg=0x00047663"]),
          full.cmds("r_pe11"))
    check("headlight classification recorded", "factory_lights=on/on/on" in notes.get("v_lights", ""),
          notes.get("v_lights"))
    check("panel noise is not a press", res.get("c_mode") == "UNKNOWN" and
          "panel_keys=0 candidate=none presses=0/3 idle_adc=32..32" in notes.get("c_mode", ""), notes.get("c_mode"))
    pcor = full.read("panel-correlation.log")
    check("panel timeline windows", res.get("c_idle") == "OBSERVED" and "c_idle try=1 WINDOW idle" in pcor and
          all(f"c_home try=1 WINDOW press{i} " in pcor for i in (1, 2, 3)) and
          "c_home try=1 press1 " in pcor and "adc_window" in pcor and not (full.mock / "nopanelflag").exists()
          and not (full.logs / "input-events.log.panel").exists(), pcor[:600])
    check("panel tests send nothing", not any(functional(full.cmds(k)) for k in res if k.startswith("c_")))
    check("verified speaker map saved", "channel_80=fl" in full.read("speaker-map-verified.conf"))
    tx = full.tx_bytes()
    allowed = {0x83, 0x84, 0x85, 0x86, 0x87, 0x88, 0x8A, 0x8B, 0x8C, 0x90, 0x91, 0x93}
    check("full session commands", set(tx) == {0x83, 0x84, 0x85, 0x86, 0x87, 0x93}, sorted(hex(c) for c in set(tx)))
    print("FULL TX", " ".join(f"{c:02X}" for c in tx))
    check("tx only in stages", all("stage=none" not in l for l in full.read("commands.log").splitlines() if " TX " in l))
    check("usb detection", res.get("u_usb") == "PASS")
    check("google vid is not aoap", res.get("u_accessory") == "NOT_AVAILABLE" and res.get("u_aoap") == "NOT_AVAILABLE"
          and res.get("u_projection") == "NOT_AVAILABLE")
    check("reverse discovery", res.get("r_reverse") == "OBSERVED" and res.get("r_auto") == "NOT_AVAILABLE")
    obs = full.read("observations.log")
    check("reverse baseline during after", all(f"r_reverse {p} PE_DAT=" in obs for p in ("baseline", "during", "after")))
    check("camera audio restore", order(full.cmds("r_audio"), ["PLAY verify OK", "TX 0x83 OK", "CAMERA open",
                                                               "CAMERA closed rc=0", "AUDIO restore-media", "TX 0x84 OK",
                                                               "PLAY verify OK"]))
    check("full sequence omits wheel buttons", not any(k.startswith("s_") for k in res), list(res))
    check("steering angle recorded", res.get("g_angle") == "OBSERVED", res.get("g_angle"))
    rep_a = full.read("angle-report.txt")
    sig = full.read("angle-signals.log")
    check("twelve angle stages", all(f" {n} done " in sig for n in range(1, 13)), sig[:500])
    check("angle before during after", all(f" 2 {p} park left" in sig for p in ("before", "move", "hold", "after")))
    check("angle pe11 mux pull", "pe11=1 mux=0 pull=0" in sig and "adc=32" in sig and "can_interfaces=0" in sig)
    check("angle camera state", "phase=run" in sig and "display=1" in sig)
    check("angle strip shown", any(p.startswith("[g_angle]") and "| strip |" in p for p in full.pages))
    check("angle mcu candidate", "rx60.b0 park=yes reverse=yes reproduced" in rep_a, rep_a)
    check("angle reverse candidate", "REVERSE GEAR CANDIDATES\n  PE11" in rep_a, rep_a)
    check("angle excludes clock", "0x12 known" in rep_a and "excluded=clock" in rep_a and "rx12." not in rep_a)
    check("angle findings", all(k in rep_a for k in (
        "camera_embedded_guidelines: yes", "mcu_steering: candidate field reproduced",
        "automatic_reverse: possible from PE11", "steering_outside_reverse: candidate", "UNVERIFIED")), rep_a)
    ans = full.read("angle-answers.log")
    check("angle answers", all(f" {k} " in ans for k in (
        "visible", "color", "guides", "motion", "left", "right", "center", "outside", "parkoff", "audio")), ans)
    mcu_a = full.read("angle-mcu.log")
    check("angle mcu trace redacted", " 30 4 redacted" in mcu_a and "534f4e47" not in mcu_a)
    check("angle trace closed", not (full.logs / "mcu-trace").exists())
    ga = full.cmds("g_angle")
    check("angle camera and audio order", order(ga, ["CAMERA snapshots declined", "FM tune rc=0", "CLEANUP done rc=0",
                                                     "ANGLE recorder started", "CAMERA open session", "CAMERA closed",
                                                     "ANGLE recorder stopped", "FM tune rc=0", "CLEANUP done rc=0",
                                                     "ANGLE report written"]), ga)
    i0 = next((i for i, c in enumerate(ga) if c.startswith("ANGLE recorder started")), 0)
    i1 = next((i for i, c in enumerate(ga) if c.startswith("ANGLE recorder stopped")), 0)
    check("no transmit during angle recording", i1 > i0 and not any(c.startswith(("TX ", "AUX ", "FM ", "AUDIO "))
                                                                    for c in ga[i0:i1]), ga)
    check("no default camera snapshots", not list((full.root / "var/log").rglob("*.nv12")))
    check("angle camera reaped", (full.mock / "sessterm").exists())
    check("angle report saved", (full.root / f"var/log/{BUILD}/angle-report.txt").exists())
    check("timestamped adc events", "c_home try=1 IN EV" in obs and "adc=32" in obs)
    check("live feedback shown", any("DETECTED EVENTS" in p and ">IN" in p for p in full.pages))
    check("no power hold prompt", not any("THEN HOLD" in p.upper() for p in full.pages))
    check("touch targets", res.get("c_touch") == "PASS")
    check("missing sd device unavailable", res.get("v_sd") == "NOT_AVAILABLE")
    check("metadata shown but not saved", any("TITLE: SONG" in p for p in full.pages) and
          "SONG" not in full.read("mcu-svc.log") + full.read("mcu-events.log") + obs)
    check("raw uart private", (full.logs / "private/mcu-svc-rx.bin").exists() and not (full.logs / "mcu-svc-rx.bin").exists())
    # The harness injects mock UART input through these two files.
    leaks = [p.name for base in (full.logs, full.root / "var/log") for p in base.rglob("*")
             if p.is_file() and p.name not in ("mcu-mock-rx.bin", "rx.t")
             and any(x in p.read_bytes() for x in (b"SONG", b"5550100123"))]
    check("default capture holds no private text", not leaks
          and not list((full.logs / "private").glob("mcu-svc-sensitive*")), leaks)
    check("privacy prompts are accurate", any("blanked in the saved logs" in p for p in full.pages)
          and not any("Only record counts are saved" in p or "SENSITIVE CAPTURE IS ON" in p for p in full.pages))
    rep = full.report()
    check("json report hashes", rep["hashes"] == manifest)
    check("json report volume", rep["volume_ceiling"] == 39 and rep["start_volume"] == 20)
    check("json report results", rep["results"] == res)
    check("final cleanup in history", bool(rep["commands"]) and rep["commands"][-1].endswith("FINISH services stopped"))
    check("review shows results", any(p.startswith("[review] REVIEW PAGE") and "PASS:" in p for p in full.pages))
    check("keyoff after save", res.get("v_keyoff") == "OBSERVED" and (full.root / f"var/log/{BUILD}/keyoff-events.log").exists())
    check("sd copy matches", (full.root / f"var/log/{BUILD}/attempts.tsv").read_text() == full.read("attempts.tsv"))
    check("no tmp finish copy", not (full.root / "tmp/zcd-menu-results").exists())
    check("aux bytes recorded", len(aux) > 50)
    mem = full.read("memory.log").splitlines()
    print("FULL MEMORY", mem[-1] if mem else "none")
    shutil.rmtree(full.root)

    pool = concurrent.futures.ThreadPoolExecutor(max_workers=max(2, os.cpu_count() or 2))
    jobs = {}

    def run(name, **kw):
        jobs[name] = pool.submit(h.session, name, **kw)

    def get(name):
        s = jobs[name].result()
        if s.error or s.rc != 0:
            check(f"{name} exits", False, (s.error or "") + s.out[-1500:])
        return s

    # Simulation and invalid mode.
    run("sim", setup=lambda r: (r / "etc/zcd-live.conf").write_bytes(b"ZCD_LIVE_PACKAGE=0\n"))
    run("crlf", setup=lambda r: (r / "etc/zcd-live.conf").write_bytes(b"ZCD_LIVE_PACKAGE=1\r\n"))
    cats = {"a_btbase": "notheard", "a_media": "blip", "a_pre": "wrong", "a_mixer": "partial", "a_long": "na"}
    run("cats", menu=["audio", "review"], rules={**{(k, "heard"): v for k, v in cats.items()},
                                                 ("a_mute", "ask"): "skip", ("a_vol", "ask"): "fail"})
    run("optional", menu=["bt", "phone"], rules={("p_audio", "yesno", 2): "no"})
    run("spk", menu=["speakers"], rules={("k_c80", "spk"): "multi", ("k_ca0", "spk"): "notheard",
                                         ("k_cc0", "spk"): "skip", ("k_ce0", "spk", 0): "repeat",
                                         ("k_ce0", "spk", 1): "wrong", ("k_ce0", "where"): "rl",
                                         ("k_vol", "adjust", 0): "up5", ("k_vol", "adjust", 1): "up5",
                                         ("k_vol", "adjust", 2): "up5", ("k_vol", "adjust", 3): "up5",
                                         ("k_bass", "watch", 1): "skip", ("k_loud", "watch", 1): "skip",
                                         ("k_rock", "watch", 1): "stop"})

    def only(*ids):
        rules = {("*", "run"): "skip", ("*", "consent"): "skip"}
        for i in ids:
            rules[(i, "consent" if i in CONSENT else "run")] = "run"
        return rules

    def cycle_buttons(s):
        n = s.seen[("p_frombt", "call")] - 1
        if n == 0:
            return "answer"
        if n == 1:
            s.set_cycle((4, 4), "p_frombt")
            return None
        if n == 2:
            return "transfer"
        if n == 3:
            return "volup"
        if n == 4:
            return "hangup"
        s.set_cycle(None, "p_frombt")
        return None

    def source_buttons(s):
        n = s.seen[("p_frombt", "source")] - 1
        if n == 0:
            return "volup"
        if n == 1:
            return "mute"
        s.set_cycle((4, 2), "p_frombt")
        return None

    def reject_button(s):
        n = s.seen[("p_frommenu", "call")] - 1
        if n == 0:
            return "hangup"
        s.set_cycle(None, "p_frommenu")
        return None

    run("callbtn", menu=["phone"], rules={**only("p_frombt", "p_frommenu"), ("p_frombt", "source"): source_buttons,
                                          ("p_frombt", "call"): cycle_buttons, ("p_frombt", "consent"): "run",
                                          ("p_frommenu", "call"): reject_button, ("p_frommenu", "consent"): "run"})
    run("keepmute", menu=["phone"], rules={**only("p_muted", "p_audio"), ("p_muted", "consent"): "skip",
                                           ("p_audio", "yesno", 1): "skip"})

    def ring_between(s):
        if not (s.mock / "rang").exists():
            (s.mock / "rang").touch()
            s.set_cycle((4, 2), "a_media")
            return None
        return "skip"
    run("autocall", menu=["phone", "audio"], rules={**only("p_autoon"), ("a_media", "run"): ring_between})
    def hold_menu(s):
        (s.mock / "menuwait").touch()
        return "next"
    run("menucall", menu=["phone", "review"], rules={**only("p_autoon"), ("p_autoon", "after"): hold_menu})

    def prev(r):
        d = r / f"var/log/{BUILD}"
        d.mkdir(parents=True)
        (d / "attempts.tsv").write_text("t\ta_btbase\t1\tHEARD\thardware\tearlier\n"
                                        "t\ta_media\t1\tSTOPPED\thardware\tearlier\n")
        (d / "evidence.tsv").write_text("test\tattempt\tresult\tsoftware_command\thardware_response\tuser_result\tclass\n"
                                        "a_btbase\t1\tHEARD\tnone\tnone\tHEARD\tuser_confirmed\n"
                                        "a_media\t1\tSTOPPED\tnone\tnone\tnone\tunknown\n")
        (d / "ram-init.log").write_text("init\n")
    run("resume", menu=["audio", "audio"], setup=prev,
        rules={("resume", "resume"): "resume", ("a_pre", "run"): "back"})
    run("spknobt", menu=["speakers"], bt=(1, 0))
    run("nav", menu=["audio"], rules={("a_btbase", "heard", 0): "repeat", ("a_media", "run"): "back"})
    run("uartfail", menu=["audio"], setup=lambda r: (r / "mock/nosvc").touch())
    run("auxfail", menu=["audio"], setup=lambda r: (r / "mock/auxfail").write_text("plan-media-factory\n"))
    run("mutefail", menu=["bt"], setup=lambda r: (r / "mock/auxfail").write_text("plan-mute\n"))
    run("noplay", menu=["audio"], setup=lambda r: (r / "mock/noplay").touch())
    run("nocall", menu=["phone"], calls=False)
    run("nobt", menu=["bt"], bt=(1, 0))
    run("deny", menu=["phone"], rules={("p_book", "consent"): "skip", ("p_reject", "consent"): "skip"})
    run("savesd", menu=["keyoff"], sd=False)
    run("busystop", menu=["audio"], rules={("a_media", "busy", 1): "stop"})
    run("watchstop", menu=["panel"], rules={("c_knob_cw", "watch"): "stop"})
    run("phonestop", menu=["full"], rules={("*", "run"): "skip", ("*", "consent"): "skip",
                                           ("p_in", "run"): "run", ("p_in", "ask"): "stop", ("p_in", "after"): "stop"})
    run("resultback", menu=["bt"], rules={("b_play", "heard"): "back"})
    run("fullback", menu=["full"], rules={("m_link", "run"): "back", ("*", "run"): "stop"})
    run("setupstop", menu=["audio"], rules={("a_btbase", "busy", 0): "stop"})
    run("failrepeat", menu=["audio"], setup=lambda r: (r / "mock/noplay").touch(),
        rules={("a_media", "after", 0): "repeat", ("a_media", "after", 1): "stop"})
    run("txrefuse", menu=["bt"], rules={("b_pause", "busy", 0): lambda s: s.drop_bt()})
    run("copyfail", menu=["keyoff"], setup=lambda r: (r / f"var/log/{BUILD}").write_text("blocked"))
    run("touchstop", menu=["panel"], rules={("c_touch", "target"): "stop"})

    def missing(r):
        shutil.rmtree(r / "sys/class/video4linux")
        shutil.rmtree(r / "sys/bus/usb")
        (r / "usr/diag/zcd-fm.bin").unlink()
    run("missing", menu=["camera", "usb", "fm"], setup=missing)
    run("camstop", menu=["camera"], setup=lambda r: (r / "mock/camhold").touch())
    run("camaudio", menu=["camera"], setup=lambda r: (r / "mock/camhold").touch(),
        rules={("r_preview", "run"): "skip", ("r_reverse", "run"): "skip", ("r_pe11", "consent"): "skip"})
    run("fmstop", menu=["fm"], setup=lambda r: (r / "mock/fmstop").touch())
    run("audiostop", menu=["audio"], setup=lambda r: (r / "mock/auxstop").write_text("plan-media-factory"))
    run("auxstop", menu=["audio"], setup=lambda r: (r / "mock/auxstop").write_text("plan-bt-factory"))

    def age(s):
        end = time.monotonic() + 5.6
        while time.monotonic() < end:
            s.feed("b_pause")
            time.sleep(0.2)
        return "run"
    sparse = {("*", "run"): "skip", ("b_pause", "run"): age}
    run("btconfirm", menu=["bt"], setup=lambda r: (r / "mock/sparse").touch(), rules=dict(sparse))
    run("btdeny", menu=["bt"], setup=lambda r: (r / "mock/sparse").touch(),
        rules={**sparse, ("b_pause", "consent"): "skip"})
    run("sensitive", menu=["mcu", "bt"], rules={("*", "run"): "skip", ("m_raw", "consent"): "run"})
    run("wheel", menu=["steer", "camera"])
    run("snap", menu=["angle"], rules={("g_angle", "consent"): "run", ("g_angle", "yesno", 2): "no"})
    run("nolock", menu=["angle"], setup=lambda r: (r / "mock/nolock").touch(),
        rules={("g_angle", "stage", 0): "skip"})
    run("anglestop", menu=["angle"], rules={("g_angle", "strip", 3): "stop"})
    run("anglerepeat", menu=["angle"], rules={("g_angle", "yesno", 0): "repeat"})

    run("newonly", menu=["full"], rules={("scope", "scope"): "new"})
    run("tuner", menu=["fm", "camera", "vehicle", "panel"], setup=lambda r: (r / "mock/signals").touch(),
        rules={**only("f_station", "f_scan", "r_pe11", "v_lights", "c_mode"),
               ("f_station", "tuner", 0): "up", ("f_station", "tuner", 1): "mhz", ("f_station", "tuner", 2): "mhz",
               ("f_station", "tuner", 3): "down", ("f_station", "tuner", 4): "seekdn",
               ("f_station", "tuner", 5): "seekup", ("f_scan", "preset", 0): "nextst",
               ("c_idle", "run"): "run", ("c_home", "run"): "run"})
    # yesno order: 0 baseline, 1 fm_during, 2 tone_mix, 3 fm_restored,
    # 4 tone_direct, 5 gain_baseline, then pairs of gain fm/tone.
    silent = {**only("f_daconfm"), ("f_daconfm", "yesno", 2): "no", ("f_daconfm", "yesno", 4): "no"}
    ladder = {**silent, ("f_daconfm", "consent"): "run"}
    for n in range(6):
        ladder[("f_daconfm", "yesno", 7 + 2 * n)] = "no"
    run("gain", menu=["fm"], setup=lambda r: (r / "mock/latedown").touch(), rules=dict(ladder))
    run("gainheard", menu=["fm"], rules={**ladder, ("f_daconfm", "yesno", 9): "yes"})
    run("gainstop", menu=["fm"], setup=lambda r: (r / "mock/gainstop").touch(), rules=dict(ladder))
    run("gaindecline", menu=["fm"], rules=dict(silent))
    run("gainone", menu=["fm"], rules={**ladder, ("f_daconfm", "consent", 2): "skip"})
    run("isolost", menu=["fm"], rules={**only("f_daconfm"), ("f_daconfm", "yesno", 1): "no"})
    run("isoback", menu=["fm"], rules={**only("f_daconfm"), ("f_daconfm", "yesno", 3): "no"})
    run("isonofm", menu=["fm"], rules={**only("f_daconfm"), ("f_daconfm", "yesno", 0): "no"})
    run("nodrain", menu=["audio"], setup=lambda r: (r / "mock/nodrain").touch(), rules=only("a_media"))
    fgain_silent = {**only("a_fgain"), ("a_fgain", "heard"): "notheard",
                    ("a_fgain", "consent"): "run"}
    run("fgainheard", menu=["audio"], rules={**only("a_fgain"), ("a_fgain", "consent"): "run"})
    run("fgaindigital", menu=["audio"], rules={**fgain_silent, ("a_fgain", "heard", 1): "heard", ("a_fgain", "heard", 2): "heard"})
    run("fgainanalog", menu=["audio"], rules={**fgain_silent, ("a_fgain", "consent", 0): "skip",
                                             ("a_fgain", "heard", 1): "heard", ("a_fgain", "heard", 2): "heard"})
    run("fgainstop", menu=["audio"], rules={**fgain_silent, ("a_fgain", "busy", 0): "stop"})
    run("fgainskip", menu=["audio"], rules={**only("a_fgain"), ("a_fgain", "heard", 0): "skip"})
    run("fgainbad", menu=["audio"], setup=lambda r: (r / "mock/dpc").write_text("0x80028000\n"),
        rules=only("a_fgain"))
    run("fgainfail", menu=["audio"], setup=lambda r: (r / "mock/noplay").touch(), rules=only("a_fgain"))
    run("fgainroute", menu=["audio"], rules={**fgain_silent, ("a_fgain", "consent", 0): "skip",
                                            ("a_fgain", "consent", 1): "skip"})
    run("fgainback", menu=["audio"], rules={**only("a_fgain"), ("a_fgain", "heard", 0): "back"})
    run("fgainmcu", menu=["audio"], setup=lambda r: (r / "mock/nosvc").touch(), rules=only("a_fgain"))
    run("fgrainstop", menu=["audio"], setup=lambda r: (r / "mock/gainstop").touch(), rules=dict(fgain_silent))
    run("fgrainfail", menu=["audio"], setup=lambda r: (r / "mock/gainfail").touch(), rules=dict(fgain_silent))
    run("fgraincall", menu=["audio"], setup=lambda r: (r / "mock/gaincall").touch(), rules=dict(fgain_silent))
    run("fgrainskip", menu=["audio"], rules={**fgain_silent, ("a_fgain", "heard", 1): "skip"})
    run("fgrainback", menu=["audio"], rules={**fgain_silent, ("a_fgain", "heard", 1): "back"})
    run("fgrainblip", menu=["audio"], rules={**fgain_silent, ("a_fgain", "heard", 1): "blip",
                                             ("a_fgain", "consent", 2): "skip", ("a_fgain", "consent", 3): "skip",
                                             ("a_fgain", "consent", 4): "skip"})
    run("panelstop", menu=["panel"], rules={**only("c_idle"), ("c_idle", "busy", 0): "stop"})
    run("noobs", menu=["panel"], setup=lambda r: (r / "usr/diag/zcd-input-watch").write_text("#!/bin/sh\nexit 1\n"),
        rules=only("c_idle"))
    run("tunerstop", menu=["fm"], setup=lambda r: (r / "mock/tunerstop").touch(), rules=only("f_scan"))
    run("badgain", menu=["audio"], setup=lambda r: (r / "mock/dpc").write_text("0x80028000\n"),
        rules=only("a_media"))
    run("pe11busy", menu=["camera"], setup=lambda r: (r / "mock/reg0x01C20894").write_text("0x00041663\n"),
        rules=only("r_pe11"))
    run("scopeback", menu=["full"], rules={("scope", "scope"): "back"})
    run("notuner", menu=["fm"], setup=lambda r: (r / "usr/diag/zcd-fm-tuner").unlink(), rules=only("f_station"))
    s = get("notuner")
    check("missing fm tuner fails", s.results().get("f_station") == "FAILED" and
          "FM tuner open --freq 10670 FAIL missing" in s.cmds("f_station") and
          "CLEANUP done rc=0" in s.cmds("f_station"), s.cmds("f_station"))

    s = get("newonly")
    shown = {t for t, l, *_ in s.taps if l in ("run", "consent") and t != "v_keyoff"}
    guide = (img / "usr/diag/zcd-0103.sh").read_text()
    want_new = set(re.search(r'Z_NEW_TESTS="([^"]+)"', guide).group(1).split())
    check("new tests only scope", shown == want_new, shown ^ want_new)
    s = get("scopeback")
    check("back from scope runs nothing", not s.results() and not s.tx_bytes(), s.results())
    s = get("tuner")
    c = [x.removeprefix("FM tuner ") for x in s.cmds("f_station") if x.startswith("FM tuner ")]
    check("fm tuning controls", order(c, ["open", "status", "tune --freq 10680 rc=0", "status",
                                          "tune --freq 10780 rc=0", "status", "tune --freq 10800 rc=0", "status",
                                          "tune --freq 10790 rc=0", "status",
                                          "seek-down --freq 10790 rc=0 tuner tuned freq=10670", "status",
                                          "seek-up --freq 10670 rc=0 tuner tuned freq=9550"]), c)
    check("fm retune while muted", order(s.cmds("f_station"), ["FM tuner status rc=0", "TX 0x83 OK",
                                                               "FM tuner tune --freq 10680", "TX 0x84 OK"]))
    check("fm scan browsing", any(x.startswith("FM tuner tune --freq 10670 rc=0") for x in s.cmds("f_scan")))
    r5 = s.results()
    check("reverse input classification", r5.get("r_pe11") == "PASS" and
          (s.mock / "reg0x01C20894").read_text().strip() == "0x00047663", s.cmds("r_pe11"))
    check("headlight input classification", r5.get("v_lights") == "PASS", r5.get("v_lights"))
    check("factory panel key decoded", "press type=00 index=07" in s.read("observations.log") and
          "release type=00 index=07" in s.read("observations.log"), s.read("observations.log")[-800:])
    pn = {a[1]: a[5] for a in s.attempts()}
    check("repeated panel key correlated", r5.get("c_mode") == "PASS" and
          "panel_keys=6 candidate=mcu_10_type00_index07/factory_key=0x20c presses=3/3" in pn.get("c_mode", ""),
          pn.get("c_mode"))
    check("repeated touch strip correlated", r5.get("c_home") == "PASS" and "candidate=touch_7_0 presses=3/3"
          in pn.get("c_home", ""), pn.get("c_home"))
    rows = [int(l.split()[3]) for l in s.read("panel-correlation.log").splitlines() if l.startswith("c_mode try=1 press1 ")]
    check("panel timeline ordered", len(rows) >= 3 and rows == sorted(rows), rows)

    s = get("gain")
    g = (s.mock / "playgain").read_text().splitlines()
    steps = (40, 32, 24, 16, 8, 0)
    check("gain ladder applies each factory step", g == ["0x8002B000 step=none"] * 2 +
          [f"0x{0x80000000 | d << 12:08X} step={d}" for d in steps], g)
    c = s.cmds("f_daconfm")
    wanted = ["ISOLATION class=investigate_dac_delivery", "AUDIO stop rc=0", "ISOLATION heard gain_baseline=yes"]
    for d in steps:
        wanted += [f"ISOLATION gain consent dvol={d}", "TX 0x83 OK", f"AUDIO gain-fm-dac {d} rc=0 route=mixer",
                   "TX 0x84 OK", "PLAY verify OK frames=192000", "TX 0x83 OK", "AUDIO restore-gain rc=0"]
    wanted += ["ISOLATION gain silent_through dvol=0", "AUDIO leave-fm-dac rc=0", "FM route rc=0",
               "ISOLATION heard gain_fm_restored=yes", "CLEANUP done rc=0"]
    check("gain ladder sequence", order(c, wanted) and s.results().get("f_daconfm") == "NOT_HEARD", c)
    la = s.read("audio-commands.log")
    check("gain steps verified while running", re.findall(r"MIXER VERIFIED test=f_daconfm .*dvol=(\d+) hpvol=20", la)
          == ["43", "43"] + [str(d) for d in steps] and la.count("GAIN restored dvol=43") == 6)
    check("gain ladder leaves headphone unchanged",
          set(re.findall(r"set Headphone Playback Volume (\d+)", la)) == {"20"})
    check("fm restoration waits for codec power-down", order(s.cmds("f_daconfm"), [
        "AUDIO leave-fm-dac rc=0", "CODEC idle", "FM route rc=0"]), s.cmds("f_daconfm"))
    check("gain restored after ladder", (s.mock / "reg0x01C23C00").read_text().strip() == "0x0002B000"
          and not (s.logs / "audio.gain").exists())
    s = get("gainheard")
    check("gain ladder stops at first tone", "gain=stopped_at_32" in iso_note(s)
          and len((s.mock / "playgain").read_text().splitlines()) == 4, s.attempts())
    s = get("gainstop")
    c = s.cmds("f_daconfm")
    check("stop during gain step restores gain", s.results().get("f_daconfm") == "STOPPED"
          and order(c, ["AUDIO gain-fm-dac 40 rc=0", "PLAY start", "CLEANUP player stopped", "TX 0x83 OK",
                        "AUDIO stop rc=0", "CLEANUP done rc=0"])
          and (s.mock / "reg0x01C23C00").read_text().strip() == "0x0002B000" and not (s.logs / "audio.gain").exists()
          and "GAIN restored dvol=43" in s.read("audio-commands.log"), c)
    s = get("gaindecline")
    check("declined gain comparison changes nothing", s.results().get("f_daconfm") == "NOT_HEARD"
          and "gain=declined" in iso_note(s) and "GAIN comparison" not in s.read("audio-commands.log"), s.attempts())
    s = get("gainone")
    check("each gain step needs permission", "gain=declined_at_32" in iso_note(s)
          and "gain_fm_restored=yes" in iso_note(s), s.attempts())
    s = get("isolost")
    note = iso_note(s)
    check("lost FM invalidates isolation", s.results().get("f_daconfm") == "UNKNOWN" and "class=invalid_fm_lost" in note
          and "gain" not in note and not any(t == "f_daconfm" and l == "consent" for t, l, *_ in s.taps), note)
    s = get("isoback")
    check("unrestored FM fails isolation", s.results().get("f_daconfm") == "FAILED"
          and not any(x.startswith("AUDIO prepare-codec") for x in s.cmds("f_daconfm"))
          and "CLEANUP done rc=0" in s.cmds("f_daconfm"), s.attempts())
    s = get("isonofm")
    check("isolation needs FM baseline", s.results().get("f_daconfm") == "NOT_AVAILABLE"
          and not any(x.startswith("PLAY") for x in s.cmds("f_daconfm")), s.attempts())
    s = get("nodrain")
    check("missing pointer evidence fails playback", s.results().get("a_media") == "FAILED"
          and "PLAY verify FAIL pointers" in s.cmds("a_media") and not any(l == "heard" for _, l, *_ in s.taps),
          s.cmds("a_media"))
    s = get("panelstop")
    check("stop inside panel window", s.results().get("c_idle") == "STOPPED"
          and not (s.logs / "input-events.log.panel").exists(), s.results())
    s = get("noobs")
    check("panel baseline needs the observer", s.results().get("c_idle") == "FAILED", s.results())
    s = get("tunerstop")
    c = s.cmds("f_scan")
    check("stop cancels fm scan", s.results().get("f_scan") == "STOPPED" and (s.mock / "tunerterm").exists()
          and 0x84 not in s.tx_bytes() and "FM stop rc=0" in " ".join(c) and "CLEANUP done rc=0" in c, c)
    s = get("badgain")
    check("wrong running gain stops playback", s.results().get("a_media") == "FAILED" and
          "MIXER UNVERIFIED test=a_media" in s.read("audio-commands.log") and
          "CLEANUP done rc=0" in s.cmds("a_media"), s.cmds("a_media"))
    s = get("fgainheard")
    check("factory gain comparison keeps reference when heard",
          s.results().get("a_fgain") in ("HEARD", "BLIP_ONLY", "NOT_HEARD")
          and "gain-fgain" not in " ".join(s.cmds("a_fgain"))
          and not (s.logs / "audio.gain").exists(), (s.results().get("a_fgain"), s.cmds("a_fgain")))
    check("factory gain comparison restores headphone",
          (s.mock / "reg0x01C23C20").read_text().strip().endswith("14")
          or "hpvol=20" in s.read("audio-fgain.log"), s.read("audio-fgain.log")[-400:])
    s = get("fgaindigital")
    check("digital comparison applies a consented step",
          any("gain-fgain 40 20" in c for c in s.cmds("a_fgain"))
          and "GAIN restored dvol=43" in s.read("audio-commands.log")
          and not (s.logs / "audio.gain").exists(), s.cmds("a_fgain"))
    s = get("fgainanalog")
    check("analog comparison keeps digital at 43",
          any("gain-fgain 43 22" in c for c in s.cmds("a_fgain"))
          and not any("gain-fgain 0 " in c for c in s.cmds("a_fgain"))
          and not (s.logs / "audio.gain").exists(), s.cmds("a_fgain"))
    s = get("fgainstop")
    check("stop during factory gain comparison restores",
          s.results().get("a_fgain") == "STOPPED" and not (s.logs / "audio.gain").exists()
          and "CLEANUP done rc=0" in s.cmds("a_fgain"), s.cmds("a_fgain"))
    s = get("fgainskip")
    check("skip during factory gain comparison restores",
          s.results().get("a_fgain") == "SKIPPED" and not (s.logs / "audio.gain").exists(), s.results())
    s = get("fgainbad")
    check("factory gain rejects incorrect registers",
          s.results().get("a_fgain") == "FAILED" and "MIXER UNVERIFIED test=a_fgain" in s.read("audio-commands.log"),
          s.cmds("a_fgain"))
    s = get("fgainfail")
    check("factory gain player failure restores",
          s.results().get("a_fgain") == "FAILED" and not (s.logs / "audio.gain").exists(), s.cmds("a_fgain"))
    s = get("fgainroute")
    check("routing comparison stays at reference gain",
          "gain-fgain" not in " ".join(s.cmds("a_fgain"))
          and any("prepare-fm-dac" in c or "route=mixer" in c or "ROUTE" in c for c in s.cmds("a_fgain")),
          s.cmds("a_fgain"))
    s = get("fgainback")
    check("back during factory gain comparison restores",
          s.results().get("a_fgain") == "STOPPED" and not (s.logs / "audio.gain").exists()
          and "CLEANUP done rc=0" in s.cmds("a_fgain"), s.cmds("a_fgain"))
    s = get("fgainmcu")
    check("factory gain MCU failure restores",
          s.results().get("a_fgain") == "FAILED" and not (s.logs / "audio.gain").exists(), s.cmds("a_fgain"))
    for name, want in (("fgrainstop", "STOPPED"), ("fgrainfail", "FAILED"), ("fgraincall", "STOPPED"),
                       ("fgrainskip", "SKIPPED"), ("fgrainback", "STOPPED"), ("fgrainblip", "BLIP_ONLY")):
        s = get(name)
        c = s.cmds("a_fgain")
        dpc = int((s.mock / "reg0x01C23C00").read_text().strip(), 16)
        om = int((s.mock / "reg0x01C23C20").read_text().strip(), 16)
        check(f"{name} restores raised factory gain",
              s.results().get("a_fgain") == want and any("gain-fgain 40 20 rc=0" in x for x in c)
              and (dpc >> 12) & 63 == 43 and om & 63 == 20 and not (s.logs / "audio.gain").exists()
              and not (s.logs / "audio.fgain.success").exists() and "CLEANUP done rc=0" in c,
              (s.results().get("a_fgain"), hex(dpc), hex(om), c))
        if name == "fgrainskip":
            routes = [x for x in c if x.startswith("ROUTE planned=")]
            check("factory gain route log keeps headphone gain",
                  routes and all(" hpvol=20 " in x for x in routes)
                  and not any(" dvol=43 hpvol=20 " in x and "snapshot=elevated" in x for x in c), routes)
        if name == "fgraincall":
            check("incoming call interrupts raised factory gain", "PLAY interrupted call" in c
                  and "FGAIN interrupt call" in c, c)
    s = get("pe11busy")
    check("claimed pe11 left alone", s.results().get("r_pe11") == "NOT_AVAILABLE" and
          not ((s.mock / "hw").exists() and "PE11" in (s.mock / "hw").read_text()), s.results())

    s = get("callbtn")
    c = s.cmds("p_frombt")
    check("call buttons", order(c, ["AUX plan-vol-only --vol 17 OK", "MUTE user on",
                                    "CALLCYCLE begin source=bt vol=17 user_mute=1", "CALLROUTE open",
                                    "TX 0x87 OK", "TX 0x93 OK", "AUX plan-vol-only --vol 21 OK", "TX 0x85 OK",
                                    "CALLCYCLE restored source=bt vol=17 user_mute=1 mute=1"]), c)
    note = next((a[5] for a in s.attempts() if a[1] == "p_frommenu"), "")
    check("rejected call is not two-way audio", any(x.startswith("TX 0x86 OK") for x in s.cmds("p_frommenu"))
          and s.results().get("p_frommenu") == "PARTIAL" and "heard_caller=no_conversation" in note, note)
    s = get("keepmute")
    c = s.cmds("p_muted")
    check("declined call keeps user mute", "CALLCYCLE user mute kept" in c
          and not any(x.startswith("TX 0x84") for x in c), c)
    note = next((a[5] for a in s.attempts() if a[1] == "p_audio"), "")
    check("skip ends question sequence", s.results().get("p_audio") == "SKIPPED" and "output=yes" in note
          and "caller_heard" not in note and "CLEANUP done rc=0" in s.cmds("p_audio"), note)
    s = get("autocall")
    c = s.cmds("p_auto")
    check("automatic call between tests", order(c, ["AUTOCALL from=a_media", "CALLROUTE open",
                                                    "CALLCYCLE restored source=menu", "CLEANUP done rc=0"])
          and s.results().get("p_auto") == "PASS" and s.results().get("a_media") == "SKIPPED", (c, s.results()))
    s = get("menucall")
    c = s.cmds("p_auto")
    check("automatic call on main menu", order(c, ["AUTOCALL from=menu", "CALLROUTE open",
                                                   "CALLCYCLE restored source=menu", "CLEANUP done rc=0"])
          and s.results().get("p_auto") == "PASS" and any(p.startswith("[review]") for p in s.pages), (c, s.results()))
    s = get("resume")
    old = s.root / f"var/log/{BUILD}-prev-1/attempts.tsv"
    check("earlier boot results preserved", old.exists() and "earlier" in old.read_text()
          and (s.root / f"var/log/{BUILD}/ram-init.log").exists())
    check("resume skips completed tests", not s.cmds("a_btbase") and s.results().get("a_media") == "HEARD",
          s.results())
    att = [l.split("\t") for l in (s.root / f"var/log/{BUILD}/attempts.tsv").read_text().splitlines()]
    evs = [l.split("\t") for l in s.read("evidence.tsv").splitlines()]
    check("resume carries earlier history once",
          [a[5] for a in att if a[1] == "a_btbase"] == [f"resumed from {BUILD}-prev-1: earlier"]
          and [(a[2], a[3]) for a in att if a[1] == "a_media"] == [("1", "STOPPED"), ("2", "HEARD")]
          and [(e[1], e[6]) for e in evs if e[0] == "a_btbase"] == [("1", "user_confirmed")]
          and [e[1] for e in evs if e[0] == "a_media"] == ["1", "2"]
          and "a_btbase" in s.read("zcd-0103-summary.txt"), (att, evs))

    s = get("wheel")
    steer = [k for k in s.results() if k.startswith("s_") and k[2].isdigit()]
    check("optional eight steering assignments", len(steer) == 8, steer)
    check("remote button wording", any("REMOTE: PREV" in p for p in s.pages))
    check("grayscale fallback preview", s.results().get("r_gray") == "PASS" and "--gray" in (s.mock / "hw").read_text())
    s = get("snap")
    snaps = list((s.root / f"var/log/{BUILD}/private/camera").glob("*.nv12"))
    check("consented snapshots on sd only", len(snaps) >= 10 and not list(s.logs.rglob("*.nv12")), len(snaps))
    check("no guidelines skips motion questions", "motion=skip" in s.read("angle-report.txt")
          and "camera_embedded_guidelines: no" in s.read("angle-report.txt"))
    s = get("nolock")
    check("no signal uses full page", any("| stage |" in p for p in s.pages) and not any("| strip |" in p for p in s.pages))
    check("skipped angle stage", s.results().get("g_angle") == "PARTIAL" and " 1 skip " in s.read("angle-signals.log"),
          s.results())
    s = get("anglestop")
    check("stop inside angle stage", s.results().get("g_angle") == "STOPPED" and (s.mock / "sessterm").exists()
          and not (s.logs / "mcu-trace").exists() and "FINDINGS" in s.read("angle-report.txt"), s.results())
    s = get("anglerepeat")
    check("angle repeat keeps previous", len([a for a in s.attempts() if a[1] == "g_angle"]) == 2
          and (s.logs / "prev-angle-report.txt").exists())

    s = get("camstop")
    check("stop during camera preview", s.results().get("r_preview") == "STOPPED" and "r_reverse" not in s.results()
          and not any(t == "r_preview" and l == "ask" for t, l, *_ in s.taps), s.results())
    term = s.mock / "camterm"
    check("camera helper terminated and reaped", term.exists() and term.read_text().strip() == "term"
          and "CAMERA preview cancelled" in s.read("camera-preview.log")
          and any(c.startswith("CAMERA closed rc=143") for c in s.cmds("r_preview")), s.cmds("r_preview"))
    s = get("camaudio")
    c = s.cmds("r_audio")
    i = c.index("CAMERA open") if "CAMERA open" in c else len(c)
    check("stop during camera audio restore", s.results().get("r_audio") == "STOPPED"
          and not any(x.startswith(("AUDIO restore-media", "TX 0x84", "PLAY start")) for x in c[i:])
          and "CLEANUP done rc=0" in c, c)
    s = get("fmstop")
    c = s.cmds("f_listen")
    check("stop during fm helper", s.results().get("f_listen") == "STOPPED" and 0x84 not in s.tx_bytes()
          and not any(x.startswith("FM route") for x in c) and "CLEANUP done rc=0" in c, c)
    s = get("audiostop")
    c = s.cmds("a_media")
    check("stop during audio helper", s.results().get("a_media") == "STOPPED"
          and not any(x.startswith(("TX 0x84", "PLAY start")) for x in c) and "CLEANUP done rc=0" in c, c)
    s = get("auxstop")
    c = s.cmds("a_btbase")
    check("stop during aux helper", s.results().get("a_btbase") == "STOPPED" and 0x84 not in s.tx_bytes()
          and "CLEANUP done rc=0" in c, c)
    s = get("btconfirm")
    check("uncertain bt asks and sends once confirmed",
          any(x.startswith("TX 0x88 OK") and "bt_confirmed=" in x for x in s.cmds("b_pause")), s.cmds("b_pause"))
    s = get("btdeny")
    check("declined bt confirmation sends nothing", s.results().get("b_pause") == "SKIPPED"
          and not s.tx_bytes(), s.cmds("b_pause"))
    s = get("sensitive")
    sens = s.logs / "private/mcu-svc-sensitive.bin"
    check("sensitive capture needs its own permission", sens.exists() and b"SONG" in sens.read_bytes()
          and b"SONG" not in (s.logs / "private/mcu-svc-rx.bin").read_bytes()
          and any("SENSITIVE CAPTURE IS ON" in p for p in s.pages) and not (s.logs / "mcu-sensitive").exists())

    s = get("sim")
    check("simulation mode", s.read("mode").strip() == "simulation")
    check("simulation writes nothing", (s.mock / "hw").read_text() == "" and not s.tx_bytes())
    check("simulation never success", set(s.results().values()) <= {"SIMULATED", "NOT_AVAILABLE", "SKIPPED"},
          set(s.results().values()))
    s = jobs["crlf"].result()
    check("crlf marker refused", s.rc != 0 and "invalid /etc/zcd-live.conf" in s.read("menu.log") and
          (s.mock / "hw").read_text() == "")
    s = get("cats")
    want = {"a_btbase": "NOT_HEARD", "a_media": "BLIP_ONLY", "a_pre": "WRONG_SPEAKER", "a_mixer": "PARTIAL",
            "a_long": "NOT_AVAILABLE", "a_mute": "SKIPPED", "a_vol": "FAILED"}
    check("exclusive categories", all(s.results().get(k) == v for k, v in want.items()), s.results())
    summary = s.read("zcd-0103-summary.txt")
    listed = [l.split()[0] for l in summary.split("EVIDENCE:")[0].splitlines() if l.startswith("  ")]
    check("summary lists each once", len(listed) == len(set(listed)) == len(s.results()))
    heard_block = summary.split("\nHEARD:")[1].split("\nOBSERVED:")[0]
    check("not heard not under heard", "a_btbase" not in heard_block)
    s.report()
    s = get("optional")
    r = s.results()
    check("all runtime commands exercised", set(s.tx_bytes()) == allowed, sorted(hex(c) for c in set(s.tx_bytes())))
    check("menu keeps bluetooth and optional phone tests", all(k in r for k in (
        "b_pause", "b_resume", "b_next", "b_prev", "b_meta", "b_seek", "b_manual", "b_disc", "b_reconn",
        "p_key", "p_book", "p_hist")), r)
    check("one-way call audio is partial", r.get("p_audio") == "PARTIAL", r.get("p_audio"))
    s = get("spk")
    r = s.results()
    check("speaker answers", r.get("k_c80") == "PARTIAL" and r.get("k_ca0") == "NOT_HEARD"
          and r.get("k_cc0") == "SKIPPED" and r.get("k_ce0") == "WRONG_SPEAKER", r)
    chans = s.read("speaker-channels.conf")
    check("corrected speaker location recorded", "channel_E0=rl" in chans and "channel_80=unverified_multi" in chans
          and "channel_C0=unverified\n" in chans and "verified=0" in chans, chans)
    c = s.cmds("k_vol")
    check("manual volume reaches factory maximum and returns", order(c, [
        "AUX plan-vol-only --vol 25 OK", "AUX plan-vol-only --vol 30 OK", "AUX plan-vol-only --vol 35 OK",
        "AUX plan-vol-only --vol 39 OK", "AUX plan-vol-only --vol 20 OK", "VOLUME restored aux=20"]), c)
    c = s.cmds("k_loud")
    check("skipped loudness restored in cleanup", r.get("k_loud") == "SKIPPED" and order(c, [
        "AUX plan-mod --src 0x50 --loudness 1 OK", "TX 0x83 OK", "AUX plan-mod --src 0x50 --loudness 0 OK"]), c)
    check("speaker skip recenters", "SPEAKERS restored bal=15 fad=15" in s.cmds("k_cc0"))
    check("speaker repeat", len([a for a in s.attempts() if a[1] == "k_ce0"]) == 2)
    c = s.cmds("k_bass")
    check("skipped bass restored in cleanup", r.get("k_bass") == "SKIPPED"
          and order(c, ["AUX plan-bass --step 7 OK", "TX 0x83 OK", "AUX plan-eq --preset 0 OK", "AUX plan-mute OK"]), c)
    c = s.cmds("k_rock")
    check("stopped eq restored in cleanup", r.get("k_rock") == "STOPPED" and "k_pop" not in r
          and order(c, ["AUX plan-eq --preset 2 OK", "TX 0x83 OK", "AUX plan-eq --preset 0 OK", "CLEANUP done rc=0"]), c)
    s = get("spknobt")
    check("speakers need bluetooth", s.results().get("k_base") == "NOT_AVAILABLE" and not s.tx_bytes(), s.results())
    s = get("nav")
    att = [a for a in s.attempts() if a[1] == "a_btbase"]
    check("repeat keeps both attempts", [a[2] for a in att] == ["1", "2"] and att[1][3] == "HEARD", att)
    check("repeat reruns hardware", sum(c.startswith("TX 0x84 OK") for c in s.cmds("a_btbase")) == 2)
    check("back leaves section", s.results().get("a_media") == "STOPPED" and "a_pre" not in s.results())
    s = get("uartfail")
    check("failed uart recorded", s.results().get("a_btbase") == "FAILED" and
          not any(c.startswith("PLAY start") for c in s.cmds()))
    s = get("auxfail")
    check("failed aux recorded", s.results().get("a_media") == "FAILED")
    check("failed aux blocks unmute", not any(c.startswith(("TX 0x84", "PLAY start")) for c in s.cmds("a_media")))
    check("failed aux cleaned up", "CLEANUP done rc=0" in s.cmds("a_media"))
    s = get("mutefail")
    check("failed cleanup stops session", s.results().get("b_play") == "FAILED" and "b_pause" not in s.results())
    check("failed cleanup reported", s.report()["safe_state"] is False)
    s = get("noplay")
    check("missing playback fails", s.results().get("a_media") == "FAILED")
    s = get("nocall")
    check("no call commands without call", not ({0x85, 0x86, 0x87, 0x8C, 0x93} & set(s.tx_bytes())))
    check("no call is unavailable", s.results().get("p_reject") == "NOT_AVAILABLE"
          and s.results().get("p_frombt") == "NOT_AVAILABLE", s.results())
    s = get("nobt")
    check("no bt controls when disconnected", not ({0x88, 0x8A, 0x8B} & set(s.tx_bytes())))
    s = get("deny")
    check("separate consent", 0x90 not in s.tx_bytes() and 0x91 in s.tx_bytes() and 0x86 not in s.tx_bytes())
    s = get("savesd")
    check("keyoff withheld on save failure", s.results().get("v_keyoff") == "FAILED" and
          not any("Switch the ignition off" in p for p in s.pages))
    s = get("busystop")
    rest = after_tap(s, "a_media", "stop")
    check("stop during playback", rest is not None and not functional(rest) and "a_pre" not in s.results(), rest)
    check("stop during playback cleans up", "CLEANUP done rc=0" in s.cmds("a_media"))
    s = get("watchstop")
    check("stop during observation", s.results().get("c_knob_cw") == "STOPPED" and "c_knob_ccw" not in s.results())
    s = get("phonestop")
    check("no telephone commands after stop", not s.tx_bytes() and "p_reject" not in s.results(), s.results())
    s = get("fullback")
    check("BACK in full returns to menu before next section",
          s.results() == {"m_link": "STOPPED"} and not s.tx_bytes()
          and not any(p.startswith("[review]") for p in s.pages), s.results())
    s = get("resultback")
    check("back from result leaves section", s.results().get("b_play") == "STOPPED" and "b_pause" not in s.results()
          and "CLEANUP done rc=0" in s.cmds("b_play"))
    s = get("setupstop")
    rest = after_tap(s, "a_btbase", "stop")
    check("stop during setup", rest is not None and not functional(rest)
          and s.tx_bytes() in ([], [0x83]) and "a_media" not in s.results()
          and (not s.tx_bytes() or "CLEANUP done rc=0" in s.cmds("a_btbase")), rest)
    s = get("failrepeat")
    att = [a for a in s.attempts() if a[1] == "a_media"]
    check("repeat after failure", [a[2] for a in att] == ["1", "2"] and "a_pre" not in s.results(), att)
    s = get("txrefuse")
    check("refused uart command fails", s.results().get("b_pause") == "FAILED" and
          any(c.startswith("TX 0x88 FAIL") for c in s.cmds("b_pause")), s.cmds("b_pause"))
    s = get("copyfail")
    check("keyoff withheld on copy failure", s.results().get("v_keyoff") == "FAILED" and
          not any("Switch the ignition off" in p for p in s.pages))
    s = get("touchstop")
    check("stop during touch test", s.results().get("c_touch") == "STOPPED")
    s = get("missing")
    check("missing camera fails", s.results().get("r_preview") == "FAILED")
    check("missing usb fails", s.results().get("u_usb") == "FAILED")
    check("missing fm fails", s.results().get("f_listen") == "FAILED")

    for name in list(jobs):
        shutil.rmtree(jobs[name].result().root, ignore_errors=True)
    jobs.clear()

    # STOP and SKIP at every stage.
    by_sec = {}
    for t in stages:
        if t != "v_keyoff":
            by_sec.setdefault(SECTIONS[t[0]], []).append(t)
    for sec, ids in by_sec.items():
        run(f"skip-{sec}", menu=[sec], rules={("*", "run"): "skip", ("*", "consent"): "skip"})
        for t in ids:
            lay = "consent" if t in CONSENT else "run"
            rules = {("*", "run"): "skip", ("*", "consent"): "skip", (t, lay): "stop"}
            run(f"stop-{t}", menu=[sec], rules=rules)
            inner = {("*", "run"): "skip", ("*", "consent"): "skip", (t, lay, 0): "run"}
            for l2 in ("watch", "heard", "tone", "ask", "after", "yesno", "motion", "stage", "strip", "where", "side",
                       "spk", "adjust", "call", "source", "tuner", "preset"):
                inner[(t, l2)] = "stop"
            if lay == "run":
                inner[(t, "consent")] = "stop"
            inner[(t, "target")] = "stop"
            run(f"inner-{t}", menu=[sec], rules=inner)
    run("stop-full", menu=["full"], rules={("m_link", "run"): "stop"})
    run("skip-full", menu=["full"], rules={("*", "run"): "skip", ("*", "consent"): "skip"})
    for sec, ids in by_sec.items():
        s = get(f"skip-{sec}")
        check(f"skip all {sec}", all(s.results().get(t) == "SKIPPED" for t in ids) and
              not functional(s.cmds()) and (s.mock / "hw").read_text() == "", s.results())
        shutil.rmtree(s.root)
        ok = True
        for i, t in enumerate(ids):
            s = get(f"stop-{t}")
            r = s.results()
            if r.get(t) != "STOPPED" or any(n in r for n in ids[i + 1:]) or functional(s.cmds()):
                ok = False
                check(f"stop at {t}", False, r)
            shutil.rmtree(s.root)
        check(f"stop at every {sec} stage ({len(ids)})", ok)
        ok = True
        for i, t in enumerate(ids):
            s = get(f"inner-{t}")
            r = s.results()
            rest = after_tap(s, t, "stop")
            if t == "r_pe11" and (s.mock / "reg0x01C20894").read_text().strip() != "0x00047663":
                check("inner stop restores pe11", False)
            if t == "c_touch":
                rest = [] if r.get(t) == "STOPPED" else None
            if rest is None or functional(rest) or any(n in r for n in ids[i + 1:]) or \
                    (s.logs / "mcu-stage").exists() or not s.report()["safe_state"]:
                ok = False
                check(f"inner stop at {t}", False, (rest, r))
            shutil.rmtree(s.root)
        check(f"stop inside every {sec} stage ({len(ids)})", ok)
    s = get("stop-full")
    check("stop cancels full session", set(s.results()) == {"m_link"} and not s.tx_bytes(), s.results())
    s = get("skip-full")
    check("skip full session sends nothing", not functional(s.cmds()) and not s.tx_bytes())
    pool.shutdown()
    camsteer_tests(h)

    # Service authorization.
    service_tests(h)

    shutil.rmtree(work, ignore_errors=True)
    print(f"PACKAGE_TESTS passed={len(PASSES)} failed={len(FAILS)}")
    return 1 if FAILS else 0


def cs_rules(*choices, **extra):
    rules = {("camsteer", "camsteer", i): c for i, c in enumerate(choices)}
    rules.update(extra.get("rules", {}))
    return rules


def when(text, hit=None, act=None, once=True):
    state = {"done": False}

    def rule(s):
        if (state["done"] and once) or text not in s.pages[-1]:
            return None
        state["done"] = True
        if act:
            act(s)
        return hit
    return rule


def reg(s, value, name="reg0x01C208A0"):
    (s.mock / name).write_text(value + "\n")


def camsteer_tests(h):
    manifest = dict(l.split() for l in (h.img / "etc/zcd-0103-hashes").read_text().splitlines())
    import hashlib
    preset = h.img / "etc/zcd-vehicle-preset.json"
    data = json.loads(preset.read_text())
    check("camsteer preset packaged", data["schema"] == "highlander-preview-v1" and
          manifest.get("preset") == hashlib.sha256(preset.read_bytes()).hexdigest())
    names = {p.name.lower() for p in h.img.rglob("*")}
    check("no update or factory configuration files staged", not names & {
        "config.bin", "app_config.bin", "setting.bin", "epdkv100.img", "toyota.png", "bg_default6.bgd"})

    def flag(*fs, **vals):
        def setup(r):
            for f in fs:
                (r / "mock" / f).touch()
            for k, v in vals.items():
                (r / "mock" / k).write_text(v)
        return setup

    def run(name, rules, setup=None, menu=("camsteer",)):
        s = h.session(name, menu=menu, rules=rules, setup=setup)
        check(f"{name} exits", s.error is None and s.rc == 0, s.out[-1500:] + "\n".join(s.pages[-5:]))
        check(f"{name} sends no MCU command", not s.tx_bytes() and
              not [c for c in s.cmds() if c.startswith(("TX ", "AUX ", "ARM "))], s.cmds())
        hw = (s.mock / "hw").read_text().splitlines()
        pe = [l.split()[1] for l in hw if l.startswith("PE11 ")]
        cfg = (s.mock / "reg0x01C20894")
        check(f"{name} PE11 restored", pe.count("input") == pe.count("restore") and
              (not pe or int(cfg.read_text(), 16) == 0x47663), (pe, cfg.read_text() if cfg.exists() else ""))
        opens = sum(c.startswith("CAMERA open") for c in s.cmds())
        closes = sum(c.startswith("CAMERA closed") for c in s.cmds())
        check(f"{name} cleanup", opens == closes and not (s.logs / "mcu-trace").exists() and
              not [c for c in s.cmds() if "cleanup failed" in c] and
              not list(s.root.rglob("*.nv12")) and "--snap-dir" not in "\n".join(hw), (opens, closes))
        return s

    # Live camera, loss and recovery.
    def live_seq(s):
        page = s.pages[-1]
        if "LIVE CAMERA  FRAMES" in page and not (s.mock / "lost").exists():
            (s.mock / "lost").touch()
            (s.mock / "nolock").touch()
            return None
        if "NO VIDEO SIGNAL" in page and (s.mock / "lost").exists():
            (s.mock / "nolock").unlink(missing_ok=True)
            (s.mock / "back").touch()
            return None
        if "LIVE CAMERA  FRAMES" in page and (s.mock / "back").exists():
            return "done"
        return None

    def auto_seq(s):
        page = s.pages[-1]
        if "WAITING FOR REVERSE" in page:
            reg(s, "0x00001000")
        elif "REVERSE DETECTED ON PE11" in page:
            reg(s, "0x00001800")
        elif "REVERSE RELEASED" in page:
            return "done"
        return None

    rules = cs_rules("live", "auto", "pe11", "monitor", "checklist", "factory", "results", rules={
        ("t_live", "strip"): live_seq, ("t_live", "stage"): live_seq,
        ("t_auto", "strip"): auto_seq, ("t_auto", "stage"): auto_seq,
        ("t_monitor", "stage"): "done"})
    s1 = run("cs-views", rules, flag("signals", splashresult="SPLASH drawn 800x480 bpp=32 source=x ms=5"))

    no_page = run("cs-nosignal", cs_rules("live", "auto", "park", rules={
        ("t_live", "stage", 0): "done", ("t_auto", "stage", 1): "done"}), flag("nolock", "quiet"))
    stopped = run("cs-stop", cs_rules("combined", rules={
        ("t_combined", "strip"): when("REVERSE 1/2 TURN LEFT", "stop")}))
    skipped = run("cs-skip", cs_rules("park", rules={("t_park", "strip"): when("NOW: PARK 1/2 TURN RIGHT", "skip"),
                                                      ("t_park", "after", 0): "repeat"}))

    def missing(r):
        (r / "etc/zcd-vehicle-preset.json").unlink()
        (r / "usr/share/zcd/splash.zsp").unlink(missing_ok=True)
        (r / "mock/splashresult").write_text("SPLASH missing")

    gone = run("cs-missing", cs_rules("results"), missing)

    def nocam(r):
        (r / "usr/diag/zcd-camera-preview.sh").unlink()

    remote = {("camsteer", "camsteer", 0): "remote", ("*", "run"): "skip"}
    with concurrent.futures.ThreadPoolExecutor(4) as pool:
        jobs = {
            "cam": pool.submit(run, "cs-nocam", cs_rules("combined"), nocam),
            "comb": pool.submit(run, "cs-combined", cs_rules("combined", "factory", "results")),
            "guided": pool.submit(run, "cs-guided", cs_rules("park", "reverse", "results")),
            "remote": pool.submit(run, "cs-remote", remote),
        }
        nc, comb, guided, rem = (jobs[k].result() for k in ("cam", "comb", "guided", "remote"))

    res = s1.results()
    notes = {a[1]: a[5] for a in s1.attempts()}
    check("live camera video loss and recovery", res.get("t_live") == "OBSERVED" and "losses=1" in notes["t_live"], notes)
    check("automatic reverse follows PE11", res.get("t_auto") == "OBSERVED" and
          "reverse_events=1 releases=1" in notes["t_auto"], notes)
    check("reverse input reuses r_pe11", res.get("r_pe11") == "PASS", notes)
    check("signal monitor shows live values", any("PE11=1 MUX=0 PULL=1" in p and "NO ANGLE DATA" in p
                                                  for p in s1.pages))
    check("splash render recorded", "splash_rendered=1" in s1.read("startup-preset.txt") and
          s1.read("vehicle-preset.json") == preset.read_text())
    csv = s1.read("camsteer-observations.csv").splitlines()
    check("factory comparison entry saved", len(csv) == 5 and csv[1].startswith("Factory,park,yes,yes,yes"), csv)
    check("checklist shown", any("ORIGINAL RADIO COMPARISON" in p for p in s1.pages))
    check("results screen shown", any("CAMERA & STEERING REVIEW 1/" in p for p in s1.pages))

    notes = {a[1]: a[5] for a in no_page.attempts()}
    rep = no_page.read("camsteer-park/report.txt")
    check("no video signal distinct", notes.get("t_live", "").startswith("NO VIDEO SIGNAL"), notes)
    check("no reverse event distinct", notes.get("t_auto", "").startswith("NO REVERSE EVENT"), notes)
    check("no angle data distinct", "PARK SIGNAL: NO ANGLE DATA" in rep and "NO VIDEO SIGNAL" in rep, rep[-800:])

    check("camsteer STOP", stopped.results().get("t_combined") == "STOPPED" and
          "stop reverse left" in stopped.read("camsteer-combined/angle-signals.log"),
          stopped.results())
    pk = skipped.read("camsteer-park.prev/angle-signals.log")
    check("camsteer skip recorded", " skip park right" in pk)
    check("camsteer retry keeps earlier run", len([a for a in skipped.attempts() if a[1] == "t_park"]) == 2 and
          skipped.results().get("t_park") == "OBSERVED")
    check("missing preset falls back", "preset=missing" in gone.read("startup-preset.txt") and
          "splash_rendered=0 SPLASH missing" in gone.read("startup-preset.txt"))
    check("missing camera helper fails cleanly", nc.results().get("t_combined") == "FAILED", nc.results())

    rep = comb.read("camsteer-combined/report.txt")
    sig = comb.read("camsteer-combined/angle-signals.log")
    done = re.findall(r"^S \d+ \d+ (\d+) done (\w+) (\w+)", sig, re.M)
    cycle = ["center", "left", "center", "right", "center"] * 2
    check("combined repeated windows", [w for _, g, w in done if g == "park"] == ["still"] + cycle + ["still"] and
          [w for _, g, w in done if g == "reverse"] == ["still", "still"] + cycle and done[-1][0] == "24", done)
    check("combined logs signals", all(k in sig for k in ("mux=0 pull=", "fps10=250", "mdiff=2", "cref=c13", "lref=l3"))
          and " 60 2 " in comb.read("camsteer-combined/angle-mcu.log"))
    check("combined report finds repeated candidate", "SAME CANDIDATE IN BOTH" in rep, rep[-900:])
    check("combined report keeps observations", "Linux.reverse.curved yes" in rep, rep[-1400:])
    pages = comb.pages
    last_rev = max(i for i, p in enumerate(pages) if "HOLD STILL: REVERSE" in p)
    first_q = min(i for i, p in enumerate(pages) if "| yesno |" in p)
    check("questions only after returning to park", first_q > last_rev and
          any("RETURN TO PARK" in p for p in pages[last_rev:first_q]))
    check("hands-free countdown drawn", any(re.search(r"\[t_combined\] \d+S  NOW:", p) for p in pages))
    check("factory and linux compared", "REVERSE LINES: FACTORY YES / LINUX YES" in comb.read("camsteer-review.txt"))
    check("no private data in camsteer logs", b"SONG" not in b"".join(
        p.read_bytes() for p in (comb.logs / "camsteer-combined").iterdir()) and
        b"SONG".hex() not in comb.read("camsteer-combined/angle-mcu.log"))
    check("park and reverse tests separate", guided.results().get("t_park") == "OBSERVED" and
          guided.results().get("t_reverse") == "OBSERVED" and
          "REVERSE SIGNAL: REPEATED CANDIDATE FIELD" in guided.read("camsteer-reverse/report.txt") and
          "REVERSE SIGNAL" not in guided.read("camsteer-park/report.txt"), guided.results())
    check("remote buttons reachable", "s_0_PREV" in rem.results() and "s_learn" in rem.results(), rem.results())
    for x in (s1, no_page, stopped, skipped, gone, nc, comb, guided, rem):
        shutil.rmtree(x.root, ignore_errors=True)


def service_tests(h):
    d = Path(tempfile.mkdtemp(dir=h.work))
    env = dict(os.environ, ZCD_MCU_TX="1", ZCD_MCU_TX_PROFILE="0103", ZCD_MCU_TX_OPTIONAL="1",
               ZCD_MCU_LOG_MAX="4000", ZCD_MCU_RAW_MAX="2000")
    p = subprocess.Popen([str(h.bins / "svc"), "--tx-enable", "--dir", str(d), "--mock-uart"], env=env,
                         stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    seq = [0]

    def rx(data):
        while (d / "mcu-mock-rx.bin").exists():
            time.sleep(0.01)
        (d / "t").write_bytes(data)
        os.replace(d / "t", d / "mcu-mock-rx.bin")
        while (d / "mcu-mock-rx.bin").exists():
            time.sleep(0.01)
        time.sleep(0.15)

    def tx(cmd, stage, consent="none", grant=None, nonce="n1", arg=""):
        seq[0] += 1
        r = d / "mcu-tx.result"
        r.unlink(missing_ok=True)
        if grant:
            (d / "mcu-consent").write_text(f"{seq[0]} {grant}\n")
        (d / "c").write_text(f"{seq[0]} {cmd} {stage} {nonce} {consent} {arg}\n")
        os.replace(d / "c", d / "mcu-tx.cmd")
        for _ in range(200):
            if r.exists():
                return r.read_text().split()
            time.sleep(0.01)
        return ["TIMEOUT"]

    def stage(name):
        (d / "mcu-stage").write_text(f"{name} n1\n")

    time.sleep(0.2)
    check("svc refuses without stage", tx("84", "audio")[-1] == "inactive")
    stage("audio")
    check("svc refuses wrong nonce", tx("84", "audio", nonce="x")[-1] == "inactive")
    check("svc audio unmute", tx("84", "audio")[0] == "OK")
    check("svc refuses bt cmd in audio", tx("88", "audio")[-1] == "stage")
    stage("cleanup")
    check("svc cleanup only mute", tx("84", "cleanup")[-1] == "stage" and tx("83", "cleanup")[0] == "OK")
    stage("bt")
    check("svc bt needs connection", tx("88", "bt")[-1] == "bt_state")
    rx(frame(0x14, [5, 5]))
    check("svc bt control", tx("88", "bt")[0] == "OK")
    check("svc first connection recorded", "bt_first=5\n" in (d / "mcu-state").read_text())
    rx(frame(0x10, [0, 0, 0, 0, 0, 0x14]) + frame(0x11, [1, 0, 0, 0, 0, 0x14]) + frame(0x11, [0, 0, 0, 0, 0, 0x14]))
    rx(frame(0x1C, list(range(1, 12))))
    ev = (d / "mcu-events.log").read_text()
    check("svc logs upper factory panel index",
          "cmd=0x10 len=6 data=00 00 00 00 00 14 candidate=0x0216 hold_ms=-1" in ev, ev[-600:])
    check("svc keeps panel payload types separate",
          "cmd=0x11 len=6 data=01 00 00 00 00 14 candidate=0x0216 hold_ms=-1" in ev
          and re.search(r"cmd=0x11 len=6 data=00 00 00 00 00 14 candidate=0x0216 hold_ms=\d+", ev), ev[-600:])
    check("svc keeps raw 0x1c evidence", "cmd=0x1c len=11 data=01 02 03 04 05 06 07 08 09 0A 0B" in ev, ev[-600:])
    stage("phone")
    check("svc optional env ignored", tx("90", "phone")[-1] == "consent")
    check("svc consent must be granted", tx("90", "phone", "phonebook")[-1] == "consent")
    check("svc consent is specific", tx("91", "phone", "phonebook", "phonebook")[-1] == "consent")
    check("svc phonebook once", tx("90", "phone", "phonebook", "phonebook")[0] == "OK")
    check("svc consent consumed", tx("90", "phone", "phonebook")[-1] == "consent")
    check("svc history once", tx("91", "phone", "history", "history")[0] == "OK")
    for c in ("8d", "8f", "92", "9c", "9d", "9e", "9f", "82", "99", "9a", "95", "b9"):
        if tx(c, "phone", "call", "call")[-1] != "closed":
            check(f"svc closed {c}", False)
    check("svc closed commands", not any(f.startswith("svc closed ") for f in FAILS))
    check("svc call needs call state", tx("87", "phone", "call", "call")[-1] == "call_state")
    rx(frame(0x14, [4, 2]))
    check("svc answer incoming", tx("87", "phone", "call", "call")[0] == "OK")
    check("svc transfer needs speaking", tx("93", "phone", "call", "call")[-1] == "call_state")
    rx(frame(0x14, [4, 4]))
    check("svc keypad digit", tx("8c", "phone", "keypad", "keypad", arg="1")[0] == "OK")
    check("svc keypad payload", tx("8c", "phone", "keypad", "keypad", arg="x")[0] == "FAIL")
    time.sleep(4.2)
    check("svc stale call refused", tx("85", "phone", "call", "call")[-1] == "call_state")
    rx(frame(0x15, [0x0A, 0x31]))
    check("svc malformed heartbeat refused", tx("85", "phone", "call", "call")[-1] == "call_state")
    rx(frame(0x15, HEARTBEAT))
    check("svc heartbeat cannot revive expired call", tx("85", "phone", "call", "call")[-1] == "call_state")
    rx(frame(0x14, [4, 4]) + frame(0x15, HEARTBEAT))
    for _ in range(3):
        time.sleep(1.5)
        rx(frame(0x15, HEARTBEAT))
    check("svc call heartbeat keeps state", tx("85", "phone", "call", "call")[0] == "OK")
    rx(frame(0x15, HEARTBEAT))
    check("svc phase change needs new state", tx("85", "phone", "call", "call")[-1] == "call_state")
    for i in range(120):
        while (d / "mcu-mock-rx.bin").exists():
            time.sleep(0.005)
        (d / "t").write_bytes(frame(0x14, [3, 5]) + frame(0x14, [5, 5]) + frame(0x13, [i + 1, 1, 0, 0, 0]))
        os.replace(d / "t", d / "mcu-mock-rx.bin")
    time.sleep(0.3)
    check("svc rotates log and raw", (d / "mcu-svc.log.prev").exists() and (d / "private/mcu-svc-rx.bin.prev").exists())
    p.terminate()
    out, _ = p.communicate(timeout=5)
    check("svc does not duplicate to stdout", out == b"")
    edge_tests(h)
    long_session(h)


class Svc:
    def __init__(self, h):
        self.d = Path(tempfile.mkdtemp(dir=h.work))
        env = dict(os.environ, ZCD_MCU_TX="1", ZCD_MCU_TX_PROFILE="0103")
        self.p = subprocess.Popen([str(h.bins / "svc"), "--tx-enable", "--dir", str(self.d), "--mock-uart"],
                                  env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        self.seq = 0
        time.sleep(0.2)

    def put(self, name, data):
        (self.d / "t").write_bytes(data)
        os.replace(self.d / "t", self.d / name)

    def rx(self, data, settle=0.15):
        r = self.d / "mcu-mock-rx.bin"
        for i in range(0, len(data), 128):
            while r.exists():
                time.sleep(0.002)
            self.put("mcu-mock-rx.bin", data[i:i + 128])
        while r.exists():
            time.sleep(0.002)
        time.sleep(settle)

    def state(self):
        return dict(l.split("=") for l in (self.d / "mcu-state").read_text().split())

    def tx(self, cmd, stage, consent="none", confirm=None):
        self.seq += 1
        r = self.d / "mcu-tx.result"
        r.unlink(missing_ok=True)
        self.put("mcu-stage", f"{stage} n1\n".encode())
        if consent != "none":
            self.put("mcu-consent", f"{self.seq} {consent}\n".encode())
        if confirm is not None:
            self.put("mcu-btconfirm", f"{self.seq} {confirm}\n".encode())
        self.put("mcu-tx.cmd", f"{self.seq} {cmd} {stage} n1 {consent}\n".encode())
        for _ in range(200):
            if r.exists():
                return r.read_text().split()[-1]
            time.sleep(0.01)
        return "timeout"

    def close(self):
        self.p.terminate()
        self.p.wait(timeout=5)


def frames(data):
    out, i = [], 0
    while i + 5 <= len(data):
        if data[i] == 0x55 and data[i + 1] == 0xAA:
            e = i + 5 + data[i + 2]
            if e <= len(data) and sum(data[i + 2:e]) % 256 == 0:
                out.append((data[i + 3], data[i + 4:e - 1]))
                i = e
                continue
        i += 1
    return out


def capture(rev):
    p = ROOT / f"output/card-read/extract-0102-return/ZCD7106-20261227-{rev}/mcu-svc-rx.bin"
    return p.read_bytes() if p.exists() else None


def edge_tests(h):
    clock = frame(0x12, [7, 0xE4, 1, 4, 0, 0, 0, 1])

    def call_edges():
        s = Svc(h)
        s.rx(frame(0x14, [4, 2]) + frame(0x15, HEARTBEAT))
        check("svc caller number length", s.state().get("call_num_len") == "10" and s.state().get("call_trail") == "0")
        time.sleep(2.5)
        for bad in ([10, 49], [0, 0], [1, 0x01, 0], [1, 0x31, 7], [1, 0x31, 0, 0], [0x31]):
            s.rx(frame(0x15, bad), 0.05)
        s.rx(clock + frame(0x13, [0, 1, 0, 0, 0]) + frame(0x33, [1, 2]) + frame(0x30, list(b"X")))
        time.sleep(1.6)
        check("svc malformed and unrelated traffic do not extend call",
              s.tx("87", "phone", "call") == "call_state" and s.state()["hb_bad"] == "6", s.state())
        s.rx(frame(0x14, [4, 2]) + frame(0x15, HEARTBEAT))
        s.rx(frame(0x15, [10] + list(b"5550100999") + [0]))
        check("svc different number drops call", s.tx("87", "phone", "call") == "call_state")
        s.rx(frame(0x14, [4, 2]) + frame(0x14, [4, 2, 0]))
        check("svc malformed state drops call", s.tx("87", "phone", "call") == "call_state")
        s.close()

    def bt_edges():
        s = Svc(h)
        s.rx(frame(0x14, [5, 5]))
        time.sleep(5.2)
        s.rx(clock + frame(0x13, [0, 1, 0, 0, 0]) + frame(0x33, [1]))
        check("svc clock does not refresh bt", s.tx("88", "bt") == "bt_state")
        gen = int(s.state()["bt_gen"])
        check("svc bt confirmation is bound to state", s.tx("88", "bt", confirm=gen + 1) == "bt_state")
        check("svc bt confirmation sends once", s.tx("88", "bt", confirm=gen) == "sent"
              and s.tx("88", "bt") == "bt_state")
        s.rx(frame(0x33, [3, 10]) + frame(0x34, [0, 20]))
        check("svc media reports refresh bt", s.tx("88", "bt") == "sent")
        s.rx(frame(0x14, [1, 0]) + frame(0x33, [3, 10]))
        gen = int(s.state()["bt_gen"])
        check("svc disconnected bt cannot be confirmed", s.tx("88", "bt", confirm=gen) == "bt_state")
        s.close()

    def privacy():
        s = Svc(h)
        secret = b"SYNTHETIC_METADATA"
        data = b"".join(frame(c, list(secret)) for c in (0x15, 0x16, 0x17, 0x18, 0x19, 0x1A, 0x1E, 0x1F,
                                                          0x30, 0x31, 0x32))
        data += frame(0x15, [len(secret)] + list(secret) + [0])
        data += frame(0x16, [1, 0, 2, len(secret)] + list(secret))
        broken = bytearray(frame(0x30, list(secret)))
        broken[-1] ^= 0xFF
        data += bytes(broken) + clock
        s.rx(data)
        s.close()
        raw = (s.d / "private/mcu-svc-rx.bin").read_bytes()
        kept = frames(raw)
        check("svc scrubs sensitive and corrupt bytes", len(raw) == len(data) and secret not in raw
              and len(kept) == 14 and kept[-1][0] == 0x12 and kept[-2][1][:4] == bytes([1, 0, 2, len(secret)]),
              len(kept))

    def saved():
        caps = {r: capture(r) for r in ("0100", "0102")}
        if not all(caps.values()):
            print("SKIP saved capture replay: captures are not present")
            return
        total = incoming = under = 0
        for r, data in caps.items():
            st = None
            for c, p in frames(data):
                if c == 0x14:
                    st = tuple(p)
                    incoming += r == "0100" and st == (4, 2)
                elif c == 0x15:
                    total += 1
                    under += r == "0100" and st == (4, 2)
            s = Svc(h)
            s.rx(data, 0.3)
            state = s.state()
            s.close()
            n15 = sum(c == 0x15 for c, _ in frames(data))
            check(f"saved {r} heartbeats validate", state.get("hb_ok") == str(n15) and state.get("hb_bad") == "0",
                  (state.get("hb_ok"), state.get("hb_bad")))
            raw = (s.d / "private/mcu-svc-rx.bin").read_bytes()
            before, after = frames(data), frames(raw)
            private = {p[1:-1] for c, p in before if c == 0x15} | {p for c, p in before if c in (0x30, 0x31, 0x32)}
            check(f"saved {r} replay is scrubbed", len(raw) == len(data) and len(before) == len(after)
                  and all(a[0] == b[0] and len(a[1]) == len(b[1]) for a, b in zip(before, after))
                  and not any(x in raw for x in private))
        check("saved capture counts", (total, incoming, under) == (329, 20, 52), (total, incoming, under))

        # Replay the 0100 incoming call at its recorded pace.
        seq = frames(caps["0100"])
        start = next(i for i, (c, p) in enumerate(seq) if c == 0x14 and tuple(p) == (4, 2))
        end = next(i for i, (c, p) in enumerate(seq) if c == 0x14 and tuple(p) == (4, 4))
        ring = [(c, p) for c, p in seq[start:end] if c in (0x14, 0x15)]
        last14 = max(i for i, (c, _) in enumerate(ring) if c == 0x14)
        s = Svc(h)
        s.rx(b"".join(frame(c, p) for c, p in ring[:last14 + 1]))
        tail = [frame(c, p) for c, p in ring[last14 + 1:]]
        for f in tail[:20]:
            s.rx(f, 0.25)
        check("saved 0100 incoming call stays fresh", s.tx("87", "phone", "call") == "sent")
        s.close()

    with concurrent.futures.ThreadPoolExecutor(4) as pool:
        for f in [pool.submit(x) for x in (call_edges, bt_edges, privacy, saved)]:
            f.result()


def long_session(h):
    # Replay the saved 0102 capture several times through the 0103 service
    # with one-eighth of the shipped limits and an SD spill directory.
    cap = ROOT / "output/card-read/extract-0102-return/ZCD7106-20261227-0102/mcu-svc-rx.bin"
    data = cap.read_bytes() if cap.exists() else (frame(0x12, [7, 0xE4, 1, 4, 0, 0, 0, 0]) +
                                                  frame(0x13, [0, 1, 0, 0, 0])) * 4000
    d = Path(tempfile.mkdtemp(dir=h.work))
    spill = Path(tempfile.mkdtemp(dir=h.work))
    env = dict(os.environ, ZCD_MCU_TX="1", ZCD_MCU_TX_PROFILE="0103", ZCD_MCU_SPILL=str(spill),
               ZCD_MCU_LOG_MAX=str(96 * 1024), ZCD_MCU_RAW_MAX=str(48 * 1024))
    p = subprocess.Popen([str(h.bins / "svc"), "--tx-enable", "--dir", str(d), "--mock-uart"], env=env,
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    rx = d / "mcu-mock-rx.bin"
    total = 0
    while total < 200 * 1024:
        for i in range(0, len(data), 128):
            while rx.exists():
                time.sleep(0.0005)
            (d / "t").write_bytes(data[i:i + 128])
            os.replace(d / "t", rx)
        total += len(data)
    while rx.exists():
        time.sleep(0.01)
    time.sleep(0.3)
    rss = [l for l in Path(f"/proc/{p.pid}/status").read_text().splitlines() if l.startswith("VmRSS")]
    p.terminate()
    p.wait(timeout=5)
    ram = sum(f.stat().st_size for f in d.rglob("*") if f.is_file())
    spilled = sum(f.stat().st_size for f in spill.rglob("*") if f.is_file())
    raw = (d / "private/mcu-svc-rx.bin").stat().st_size + sum(
        f.stat().st_size for f in (spill / "private").glob("*")) if (spill / "private").exists() else 0
    print(f"LONG SESSION fed={total} ram_files={ram} spilled={spilled} raw_kept={raw} {rss[0] if rss else ''}")
    check("long session keeps every raw byte", raw == total, raw)
    check("long session bounds ram", ram < 512 * 1024, ram)


if __name__ == "__main__":
    sys.exit(main())

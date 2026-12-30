#!/bin/sh
# Load the recovered TVD path and show a reverse-camera preview.
# Factory cvbs_para channel 1. 0080 used /dev/video1 input 1.
# Live 0092 /dev/video0 is sun4i-frontend-m2m, not the camera.
# Open only a node whose name is the TVD decoder. Do not guess another node.
# Node names come from ${path##*/}. Does not transmit UART bytes. Does not write SPI or MCU.

REV=${ZCD_MENU_REV:-ZCD7106-20261225-0096}
LOGROOT=${ZCD_LOGROOT:-/ram/$REV}
HOST=${ZCD_HOST_TEST:-0}
MODDIR=${ZCD_MODDIR:-/lib/modules/6.18.42}
SYSFS=${ZCD_CAMERA_SYSFS:-/sys/class/video4linux}
DEVROOT=${ZCD_CAMERA_DEVROOT:-/dev}
LOG=$LOGROOT/camera-preview.log
SELECT_ONLY=${ZCD_CAMERA_SELECT_ONLY:-0}
if [ -f /etc/zcd-0103 ]; then
	# The packaged image uses only the radio's own camera devices.
	[ "$HOST" = 1 ] && { echo "zcd-camera-preview: host test refused" >&2; exit 3; }
	MODDIR=/lib/modules/6.18.42
	SYSFS=/sys/class/video4linux
	DEVROOT=/dev
	SELECT_ONLY=0
fi

mkdir -p "$LOGROOT"
: >> "$LOG"

log() {
	echo "$*" >> "$LOG"
	echo "$*"
}

node_base() {
	_nb=$1
	echo "${_nb##*/}"
}

tvd_loaded() {
	if [ -r /proc/modules ] && grep -q '^sun4i_tvd ' /proc/modules 2>/dev/null; then
		return 0
	fi
	if command -v lsmod >/dev/null 2>&1; then
		lsmod 2>/dev/null | grep -q '^sun4i_tvd ' && return 0
	fi
	return 1
}

load_mod() {
	_lm_name=$1
	_lm_path=$2
	if [ ! -f "$_lm_path" ]; then
		log "COMMAND $_lm_name.ko missing"
		return 1
	fi
	log "COMMAND insmod $_lm_name.ko"
	if insmod "$_lm_path" >> "$LOG" 2>&1; then
		return 0
	fi
	if [ "$_lm_name" = sun4i_tvd ] && tvd_loaded; then
		log "COMMAND insmod sun4i_tvd already loaded"
		return 0
	fi
	if [ "$_lm_name" != sun4i_tvd ]; then
		log "COMMAND $_lm_name already loaded or failed"
		return 0
	fi
	log "COMMAND insmod sun4i_tvd failed"
	return 1
}

discover_tvd() {
	ls "$SYSFS" >> "$LOG" 2>/dev/null || log "no video4linux class"
	ls "$DEVROOT"/video* >> "$LOG" 2>/dev/null || log "no $DEVROOT/video nodes"
	DEV=
	for n in "$SYSFS"/video*; do
		[ -e "$n/name" ] || continue
		_name=$(cat "$n/name" 2>/dev/null || true)
		_node=$(node_base "$n")
		log "VIDEO node $_node name=$_name"
		case "$_name" in
		*tvd*|*TVD*|*"TV decoder"*)
			DEV=$DEVROOT/$_node
			;;
		esac
	done
	if [ -z "$DEV" ]; then
		log "COMMAND camera TVD node missing"
		return 1
	fi
	_chosen=$(node_base "$DEV")
	_chosen_name=$(cat "$SYSFS/$_chosen/name" 2>/dev/null || true)
	log "CAMERA chosen $DEV name=$_chosen_name"
	case "$_chosen_name" in
	*tvd*|*TVD*|*"TV decoder"*)
		;;
	*)
		log "COMMAND camera refused non-TVD node $DEV name=$_chosen_name"
		return 1
		;;
	esac
	return 0
}

if [ "$HOST" = 1 ]; then
	log "CAMERA host-test preview"
	log "COMMAND host-test insmod sun4i_tvd"
	if [ -d "$SYSFS" ]; then
		if discover_tvd; then
			log "COMMAND host-test discovered $DEV"
		else
			log "COMMAND host-test discovery failed"
			exit 1
		fi
	fi
	log "COMMAND host-test cam-preview --device ${DEV:-/dev/video1} --input 1"
	exit 0
fi

# 0103 can cancel the preview. Stop and reap the running child first.
CHILD=
CANCEL=0
cancel_preview() {
	CANCEL=1
	[ -n "$CHILD" ] && kill "$CHILD" 2>/dev/null
}
check_cancel() {
	[ "$CANCEL" = 1 ] || return 0
	log "CAMERA preview cancelled"
	exit 143
}
run_child() {
	check_cancel
	"$@" >> "$LOG" 2>&1 &
	CHILD=$!
	[ "$CANCEL" = 1 ] && kill "$CHILD" 2>/dev/null
	wait "$CHILD"
	_crc=$?
	if [ "$CANCEL" = 1 ]; then
		kill "$CHILD" 2>/dev/null
		wait "$CHILD" 2>/dev/null
		CHILD=
		check_cancel
	fi
	CHILD=
	return "$_crc"
}
if [ "${ZCD_CAMERA_CANCEL:-0}" = 1 ]; then
	trap cancel_preview TERM INT
fi

log "CAMERA preview start factory cvbs channel 1"
ls "$SYSFS" >> "$LOG" 2>/dev/null || log "no video4linux class"
ls "$DEVROOT"/video* >> "$LOG" 2>/dev/null || log "no $DEVROOT/video nodes before load"

load_mod v4l2-jpeg "$MODDIR/kernel/drivers/media/v4l2-core/v4l2-jpeg.ko" || true
load_mod sunxi-cedrus "$MODDIR/kernel/drivers/staging/media/sunxi/cedrus/sunxi-cedrus.ko" || true
if ! load_mod sun4i_tvd "$MODDIR/kernel/drivers/media/platform/sunxi/sun4i-tvd/sun4i_tvd.ko"; then
	exit 1
fi

if [ "${ZCD_CAMERA_CANCEL:-0}" = 1 ]; then
	run_child sleep 1
else
	sleep 1
fi
if ! discover_tvd; then
	exit 1
fi

if [ "$SELECT_ONLY" = 1 ]; then
	log "CAMERA select-only $DEV"
	exit 0
fi

PREVIEW=
for p in /usr/diag/zcd-cam-preview /usr/bin/zcd-cam-preview; do
	if [ -x "$p" ]; then
		PREVIEW=$p
		break
	fi
done
if [ -z "$PREVIEW" ]; then
	log "COMMAND zcd-cam-preview missing"
	exit 1
fi

set -- --device "$DEV" --input 1 --seconds 8
if [ -n "${ZCD_CAMERA_SESSION:-}" ]; then
	set -- --device "$DEV" --input 1 --seconds "${ZCD_CAMERA_SECONDS:-600}" --session "$ZCD_CAMERA_SESSION"
	[ "${ZCD_CAMERA_FULLSCREEN:-0}" = 1 ] && set -- "$@" --fullscreen
	if [ -n "${ZCD_CAMERA_SNAPDIR:-}" ] && [ "${ZCD_CAMERA_SNAP_ALLOW:-0}" = 1 ]; then
		set -- "$@" --snap-dir "$ZCD_CAMERA_SNAPDIR" --allow-snap
	fi
fi
[ "${ZCD_CAMERA_GRAY:-0}" = 1 ] && set -- "$@" --gray
log "COMMAND $PREVIEW $*"
if [ "${ZCD_CAMERA_CANCEL:-0}" = 1 ]; then
	run_child "$PREVIEW" "$@"
	_rc=$?
else
	"$PREVIEW" "$@" >> "$LOG" 2>&1
	_rc=$?
fi
log "COMMAND cam-preview result rc=$_rc device=$DEV input=1"
exit $_rc

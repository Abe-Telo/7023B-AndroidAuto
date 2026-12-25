#!/bin/sh
# Load the recovered TVD path and show a reverse-camera preview.
# Factory cvbs_para channel 1. 0080 used /dev/video1 input 1.
# Live 0092 /dev/video0 is sun4i-frontend-m2m, not the camera.
# Open only a node whose name is the TVD decoder. Do not guess another node.
# Does not transmit UART bytes. Does not write SPI or MCU.

REV=${ZCD_MENU_REV:-ZCD7106-20261225-0093}
LOGROOT=${ZCD_LOGROOT:-/ram/$REV}
HOST=${ZCD_HOST_TEST:-0}
MODDIR=${ZCD_MODDIR:-/lib/modules/6.18.42}
LOG=$LOGROOT/camera-preview.log

mkdir -p "$LOGROOT"
: >> "$LOG"

log() {
	echo "$*" >> "$LOG"
	echo "$*"
}

if [ "$HOST" = 1 ]; then
	log "CAMERA host-test preview"
	log "COMMAND host-test insmod sun4i_tvd"
	log "COMMAND host-test cam-preview --device /dev/video1 --input 1"
	exit 0
fi

log "CAMERA preview start factory cvbs channel 1"
ls /sys/class/video4linux >> "$LOG" 2>/dev/null || log "no video4linux class"
ls /dev/video* >> "$LOG" 2>/dev/null || log "no /dev/video nodes before load"

if [ -f "$MODDIR/kernel/drivers/media/v4l2-core/v4l2-jpeg.ko" ]; then
	log "COMMAND insmod v4l2-jpeg.ko"
	insmod "$MODDIR/kernel/drivers/media/v4l2-core/v4l2-jpeg.ko" >> "$LOG" 2>&1 || log "v4l2-jpeg already loaded or failed"
fi
if [ -f "$MODDIR/kernel/drivers/staging/media/sunxi/cedrus/sunxi-cedrus.ko" ]; then
	log "COMMAND insmod sunxi-cedrus.ko"
	insmod "$MODDIR/kernel/drivers/staging/media/sunxi/cedrus/sunxi-cedrus.ko" >> "$LOG" 2>&1 || log "cedrus already loaded or failed"
fi
if [ -f "$MODDIR/kernel/drivers/media/platform/sunxi/sun4i-tvd/sun4i_tvd.ko" ]; then
	log "COMMAND insmod sun4i_tvd.ko"
	insmod "$MODDIR/kernel/drivers/media/platform/sunxi/sun4i-tvd/sun4i_tvd.ko" >> "$LOG" 2>&1 || {
		log "COMMAND insmod sun4i_tvd failed"
		exit 1
	}
else
	log "COMMAND sun4i_tvd.ko missing"
	exit 1
fi

sleep 1
ls /sys/class/video4linux >> "$LOG" 2>/dev/null || true
ls /dev/video* >> "$LOG" 2>/dev/null || true

DEV=
for n in /sys/class/video4linux/video*; do
	[ -e "$n/name" ] || continue
	_name=$(cat "$n/name" 2>/dev/null || true)
	log "VIDEO node $(basename "$n") name=$_name"
	case "$_name" in
	*tvd*|*TVD*|*"TV decoder"*)
		DEV=/dev/$(basename "$n")
		;;
	esac
done
if [ -z "$DEV" ]; then
	log "COMMAND camera TVD node missing"
	exit 1
fi
_chosen=$(basename "$DEV")
_chosen_name=$(cat "/sys/class/video4linux/$_chosen/name" 2>/dev/null || true)
log "CAMERA chosen $DEV name=$_chosen_name"
case "$_chosen_name" in
*tvd*|*TVD*|*"TV decoder"*)
	;;
*)
	log "COMMAND camera refused non-TVD node $DEV name=$_chosen_name"
	exit 1
	;;
esac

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

log "COMMAND $PREVIEW --device $DEV --input 1 --seconds 8"
"$PREVIEW" --device "$DEV" --input 1 --seconds 8 >> "$LOG" 2>&1
_rc=$?
log "COMMAND cam-preview result rc=$_rc device=$DEV input=1"
exit $_rc

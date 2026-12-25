#!/bin/sh
# Independent reverse-trigger watch for ZCD7106.
# Reads PE11 only. Does not drive GPIO. Does not open the camera.
# Does not transmit UART bytes. Does not write SPI or MCU.

REV=${ZCD_MENU_REV:-ZCD7106-20261225-0095}
LOGROOT=${ZCD_LOGROOT:-/ram/$REV}
HOST=${ZCD_HOST_TEST:-0}
SECONDS_WATCH=${ZCD_REVERSE_SECONDS:-8}
LOG=$LOGROOT/reverse-watch.log
PE_DAT=0x01C208A0

mkdir -p "$LOGROOT"
: > "$LOG"

log() {
	echo "$*" >> "$LOG"
	echo "$*"
}

if [ "$HOST" = 1 ]; then
	log "REVERSE host-test PE11 unread"
	log "REVERSE independent of camera preview"
	exit 0
fi

if ! command -v devmem >/dev/null 2>&1; then
	log "REVERSE devmem missing"
	exit 1
fi

log "REVERSE watch start PE11 read-only seconds=$SECONDS_WATCH"
_prev=
_i=0
_changes=0
_high=0
while [ "$_i" -lt "$SECONDS_WATCH" ]; do
	_raw=$(devmem "$PE_DAT" 32 2>/dev/null || echo unread)
	_pe11=unread
	case "$_raw" in
	0x*|0X*)
		_val=$((_raw))
		_pe11=$(( (_val >> 11) & 1 ))
		;;
	esac
	log "REVERSE sample t=$_i PE_DAT=$_raw PE11=$_pe11"
	if [ "$_pe11" = 1 ]; then
		_high=1
	fi
	if [ -n "$_prev" ] && [ "$_pe11" != "$_prev" ]; then
		_changes=$((_changes + 1))
		log "REVERSE change PE11 $_prev -> $_pe11"
	fi
	_prev=$_pe11
	_i=$((_i + 1))
	sleep 1
done
log "REVERSE watch done changes=$_changes high=$_high"
if [ "$_high" = 1 ]; then
	log "REVERSE PE11 went high"
else
	log "REVERSE PE11 stayed low or unread"
fi
exit 0

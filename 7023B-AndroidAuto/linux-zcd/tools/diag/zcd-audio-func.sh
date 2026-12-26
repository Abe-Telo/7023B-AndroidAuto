#!/bin/sh
# 0096 functional audio path.
# Protective mute during init, then unmuted playback at conservative volume.
# Volume and mute can change during playback.
# MCU 0x83/0x84 stay unsent. A5 stays undriven. Does not write SPI or MCU.

REV=${ZCD_AUDIO_REV:-ZCD7106-20261225-0096}
LOGROOT=${ZCD_LOGROOT:-/ram/$REV}
HOST=${ZCD_HOST_TEST:-0}
VOL_START=${ZCD_AUDIO_VOL:-20}
BOOTMNT=${ZCD_BOOTMNT:-/mnt/zcd-boot}
TONE=${ZCD_TONE:-}
VOLFILE=${ZCD_AUDIO_VOLFILE:-$LOGROOT/audio.vol}
MUTEFILE=${ZCD_AUDIO_MUTEFILE:-$LOGROOT/audio.mute}
CMDLOG=$LOGROOT/audio-commands.log
SRC=0x49

mkdir -p "$LOGROOT"
: >> "$CMDLOG" 2>/dev/null || true

log() {
	echo "$*" >> "$CMDLOG"
	echo "$*" >> "$LOGROOT/menu.log"
}

find_bin() {
	_name=$1
	shift
	for p in "$@"; do
		if [ -n "$p" ] && [ -x "$p" ]; then
			echo "$p"
			return 0
		fi
	done
	return 1
}

if [ -z "$TONE" ]; then
	if [ -f /usr/share/sounds/zcd-tone-low.wav ]; then
		TONE=/usr/share/sounds/zcd-tone-low.wav
	elif [ -f "$BOOTMNT/zcd-tone-low.wav" ]; then
		TONE=$BOOTMNT/zcd-tone-low.wav
	elif [ -f /src/rootfs-overlay/usr/share/sounds/zcd-tone-low.wav ]; then
		TONE=/src/rootfs-overlay/usr/share/sounds/zcd-tone-low.wav
	fi
fi

aux_bin() {
	find_bin aux /usr/diag/zcd-aux.bin /usr/diag/zcd-aux \
		/src/tools/audio/zcd-aux "${0%/*}/../audio/zcd-aux"
}

aux_run() {
	_aux=$(aux_bin) || {
		log "COMMAND zcd-aux missing"
		return 1
	}
	log "COMMAND zcd-aux $*"
	if [ "$HOST" = 1 ]; then
		log "COMMAND host-test aux $*"
		return 0
	fi
	ZCD_AUX_EXECUTE=1 "$_aux" "$@" --execute >> "$CMDLOG" 2>&1
}

codec_set() {
	log "COMMAND tinymix -D 0 set $*"
	if [ "$HOST" = 1 ]; then
		log "COMMAND host-test codec $*"
		return 0
	fi
	tinymix -D 0 set "$@" >> "$CMDLOG" 2>&1
}

protective_mute() {
	log "PROTECTIVE MUTE $1"
	_failed=0
	echo 1 > "$MUTEFILE" || _failed=1
	aux_run plan-mute || _failed=1
	codec_set "Headphone Playback Switch" 0 0 || _failed=1
	return "$_failed"
}

apply_live_volume() {
	_v=$(cat "$VOLFILE") || return 1
	case "$_v" in 0|[1-9]|[12][0-9]|30) ;; *) return 1 ;; esac
	if [ "$(cat "$MUTEFILE")" != 0 ] || [ "$_v" = 0 ]; then
		log "VOLUME $_v STATUS MUTED"
		aux_run plan-mute || return 1
		codec_set "Headphone Playback Switch" 0 0
		return $?
	fi
	log "VOLUME $_v STATUS UNMUTED source $SRC"
	codec_set "Headphone Playback Volume" "$_v" || return 1
	codec_set "DAC Playback Volume" "$_v" || return 1
	codec_set "Headphone Playback Switch" 1 1 || return 1
	aux_run plan-vol --vol "$_v"
}

apply_codec_analog() {
	log "factory analog method=1 OM_DACA=0xCC068614"
	if [ "$HOST" = 1 ]; then
		log "REGISTER host-test analog 0xCC068614"
		return 0
	fi
	_reg=$(find_bin reg /usr/diag/zcd-reg) || return 1
	_rb=$("$_reg" write 0x01C23C20 0xCC068614 2>> "$CMDLOG") || return 1
	log "REGISTER readback OM_DACA=$_rb"
	[ "$_rb" = 0xCC068614 ]
}

start_playback() {
	log "AUDIO FUNCTIONAL unmuted playback start vol=$VOL_START"
	log "FACTORY MCU 0x83 mute and 0x84 unmute remain unsent"
	log "A5 not driven"
	[ "$HOST" = 1 ] || [ -f "$TONE" ] || return 1
	echo "$VOL_START" > "$VOLFILE" || return 1
	protective_mute init || return 1
	codec_set "Headphone Source Playback Route" DAC || return 1
	apply_codec_analog || return 1
	echo 0 > "$MUTEFILE" || return 1
	apply_live_volume || return 1
	if [ "$HOST" = 1 ]; then
		log "COMMAND host-test tinyplay $TONE"
		log "AUDIO FUNCTIONAL host-test unmuted vol=$VOL_START"
		return 0
	fi
}

stop_playback() {
	protective_mute shutdown || return 1
	log "AUDIO FUNCTIONAL playback stopped"
}

case "${1:-}" in
prepare) start_playback || { protective_mute failure; exit 1; } ;;
play)
	[ "$HOST" != 1 ] || exit 0
	exec tinyplay "$TONE" >> "$CMDLOG" 2>&1
	;;
apply) apply_live_volume || { protective_mute failure; exit 1; } ;;
mute|unmute)
	if [ "$1" = mute ]; then echo 1; else echo 0; fi > "$MUTEFILE" || exit 1
	apply_live_volume || { protective_mute failure; exit 1; }
	;;
stop) stop_playback ;;
host-test)
	set -e
	HOST=1
	start_playback
	echo 1 > "$MUTEFILE"
	apply_live_volume
	echo 0 > "$MUTEFILE"
	echo 21 > "$VOLFILE"
	apply_live_volume
	stop_playback
	;;
*)
	echo "usage: zcd-audio-func.sh prepare|play|apply|mute|unmute|stop|host-test" >&2
	exit 2
	;;
esac

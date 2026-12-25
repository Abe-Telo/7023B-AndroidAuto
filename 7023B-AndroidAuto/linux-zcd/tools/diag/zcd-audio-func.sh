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
		/src/tools/audio/zcd-aux "$(dirname "$0")/../audio/zcd-aux"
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
	tinymix -D 0 set "$@"
}

read_ui_vol() {
	_v=$(cat "$VOLFILE" 2>/dev/null || echo "$VOL_START")
	echo "$_v"
}

is_muted() {
	[ "$(cat "$MUTEFILE" 2>/dev/null || echo 0)" = 1 ]
}

protective_mute() {
	log "PROTECTIVE MUTE $1"
	echo 1 > "$MUTEFILE"
	aux_run plan-mute || true
	if [ "$HOST" != 1 ]; then
		tinymix -D 0 set "Headphone Playback Switch" 0 0 >/dev/null 2>&1 || true
	fi
}

apply_live_volume() {
	_v=$(read_ui_vol)
	if is_muted; then
		log "VOLUME $_v STATUS MUTED"
		aux_run plan-mute || true
		if [ "$HOST" != 1 ]; then
			tinymix -D 0 set "Headphone Playback Switch" 0 0 >/dev/null 2>&1 || true
		fi
		return 0
	fi
	log "VOLUME $_v STATUS UNMUTED source $SRC"
	codec_set "Headphone Playback Switch" 1 1 || true
	codec_set "Headphone Playback Volume" "$_v" || true
	codec_set "DAC Playback Volume" "$_v" || true
	aux_run plan-vol --vol "$_v" || true
}

apply_codec_analog() {
	log "factory analog method=1 OM_DACA=0xCC068614"
	if [ "$HOST" = 1 ]; then
		log "REGISTER host-test analog 0xCC068614"
		return 0
	fi
	_reg=$(find_bin reg /usr/diag/zcd-reg) || return 1
	"$_reg" write 0x01C23C20 0xCC068614 >> "$CMDLOG" 2>&1 || true
}

start_playback() {
	log "AUDIO FUNCTIONAL unmuted playback start vol=$VOL_START"
	log "FACTORY MCU 0x83 mute and 0x84 unmute remain unsent"
	log "A5 not driven"
	echo "$VOL_START" > "$VOLFILE"
	protective_mute init
	codec_set "Headphone Source Playback Route" DAC || return 1
	apply_codec_analog || return 1
	echo 0 > "$MUTEFILE"
	apply_live_volume
	if [ "$HOST" = 1 ]; then
		log "COMMAND host-test tinyplay $TONE"
		log "AUDIO FUNCTIONAL host-test unmuted vol=$VOL_START"
		return 0
	fi
	if [ ! -f "$TONE" ]; then
		log "COMMAND tone missing $TONE"
		return 1
	fi
	tinyplay "$TONE" >> "$CMDLOG" 2>&1 &
	echo $! > "$LOGROOT/audio.playpid"
	log "COMMAND playback started pid=$(cat "$LOGROOT/audio.playpid")"
}

stop_playback() {
	protective_mute shutdown
	if [ -f "$LOGROOT/audio.playpid" ]; then
		kill "$(cat "$LOGROOT/audio.playpid")" 2>/dev/null || true
		rm -f "$LOGROOT/audio.playpid"
	fi
	log "AUDIO FUNCTIONAL playback stopped"
}

case "${1:-}" in
start) start_playback ;;
apply) apply_live_volume ;;
mute)
	echo 1 > "$MUTEFILE"
	apply_live_volume
	;;
unmute)
	echo 0 > "$MUTEFILE"
	apply_live_volume
	;;
stop) stop_playback ;;
host-test)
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
	echo "usage: zcd-audio-func.sh start|apply|mute|unmute|stop|host-test" >&2
	exit 2
	;;
esac

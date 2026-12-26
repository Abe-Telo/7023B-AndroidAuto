#!/bin/sh
# 0096 functional audio path.
# Protective mute during init, then unmuted playback at conservative volume.
# Digital DAC, analog headphone and AuxDevice volume stay separate.
# DAC Playback Volume is held at the conservative start value.
# Headphone and AuxDevice follow the UI volume within the existing ceiling.
# MCU 0x83/0x84 stay unsent. A5 stays undriven. PE2 is observe-only.
# Does not write SPI or MCU. Does not configure or drive PE2.

REV=${ZCD_AUDIO_REV:-ZCD7106-20261225-0096}
LOGROOT=${ZCD_LOGROOT:-/ram/$REV}
HOST=${ZCD_HOST_TEST:-0}
VOL_START=${ZCD_AUDIO_VOL:-20}
BOOTMNT=${ZCD_BOOTMNT:-/mnt/zcd-boot}
TONE=${ZCD_TONE:-}
VOLFILE=${ZCD_AUDIO_VOLFILE:-$LOGROOT/audio.vol}
MUTEFILE=${ZCD_AUDIO_MUTEFILE:-$LOGROOT/audio.mute}
INITFILE=${ZCD_AUDIO_INITFILE:-$LOGROOT/audio.auxinit}
CMDLOG=$LOGROOT/audio-commands.log
SRC=0x49
DAC_HOLD=$VOL_START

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
		log "AUX RESULT host-test $*"
		return 0
	fi
	ZCD_AUX_EXECUTE=1 "$_aux" "$@" --execute >> "$CMDLOG" 2>&1
	_rc=$?
	log "AUX RESULT rc=$_rc $*"
	return "$_rc"
}

codec_set() {
	log "COMMAND tinymix -D 0 set $*"
	if [ "$HOST" = 1 ]; then
		log "COMMAND host-test codec $*"
		return 0
	fi
	tinymix -D 0 set "$@" >> "$CMDLOG" 2>&1
}

codec_get() {
	if [ "$HOST" = 1 ]; then
		echo "host-test $*"
		return 0
	fi
	tinymix -D 0 get "$@" 2>> "$CMDLOG"
}

reg_read() {
	if [ "$HOST" = 1 ]; then
		echo host
		return 0
	fi
	_reg=$(find_bin reg /usr/diag/zcd-reg) || return 1
	"$_reg" read "$1"
}

# Observe-only PE2 snapshot. Reads PE_CFG0, PE_PULL0 and PE_DAT.
# Never writes those registers and never changes mux, pull or data.
pe2_observe() {
	_tag=$1
	if [ "$HOST" = 1 ]; then
		log "PE2 $_tag observe-only host-test PE_CFG0=host PE_PULL0=host PE_DAT=host mux=unread pull=unread data=unread registers_written=0"
		return 0
	fi
	_cfg=$(devmem 0x01C20890 32) || return 1
	_pull=$(devmem 0x01C208AC 32) || return 1
	_dat=$(devmem 0x01C208A0 32) || return 1
	_mux=$(( (_cfg >> 8) & 7 ))
	_pv=$(( (_pull >> 4) & 3 ))
	_bit=$(( (_dat >> 2) & 1 ))
	log "PE2 $_tag observe-only PE_CFG0=$_cfg PE_PULL0=$_pull PE_DAT=$_dat mux=$_mux pull=$_pv data=$_bit registers_written=0"
}

snapshot_audio() {
	_tag=$1
	log "REGISTER $_tag DAC_DPC=$(reg_read 0x01C23C00) OM_DACA=$(reg_read 0x01C23C20) ADC_MIXER=$(reg_read 0x01C23C24)"
	log "MIXER $_tag Headphone Playback Volume=$(codec_get 'Headphone Playback Volume')"
	log "MIXER $_tag DAC Playback Volume=$(codec_get 'DAC Playback Volume')"
	log "MIXER $_tag Headphone Playback Switch=$(codec_get 'Headphone Playback Switch')"
	pe2_observe "$_tag" || log "PE2 $_tag observe-only read failed; PE2 left unchanged"
	log "RESULT $_tag software_playback=recorded codec_config=recorded electrical_output=UNMEASURED cabin_audibility=SEPARATE"
}

protective_mute() {
	log "PROTECTIVE MUTE $1"
	_failed=0
	echo 1 > "$MUTEFILE" || _failed=1
	aux_run plan-mute || _failed=1
	codec_set "Headphone Playback Switch" 0 0 || _failed=1
	return "$_failed"
}

hold_dac() {
	log "GAIN DAC hold $DAC_HOLD; UI volume does not drive DAC Playback Volume"
	codec_set "DAC Playback Volume" "$DAC_HOLD"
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
	log "VOLUME $_v STATUS UNMUTED source $SRC hp=$_v dac_hold=$DAC_HOLD aux=$_v"
	codec_set "Headphone Playback Volume" "$_v" || return 1
	codec_set "Headphone Playback Switch" 1 1 || return 1
	if [ "$(cat "$INITFILE" 2>/dev/null || echo 0)" = 1 ]; then
		aux_run plan-vol-only --vol "$_v" || return 1
	else
		aux_run plan-vol --vol "$_v" || return 1
		echo 1 > "$INITFILE"
	fi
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
	log "PE2 observe-only; mux, pull and data are not written"
	log "GAIN stages separate: DAC hold, headphone UI, AuxDevice UI"
	log "TONE one second; live controls exist only during that playback"
	[ "$HOST" = 1 ] || [ -f "$TONE" ] || return 1
	echo "$VOL_START" > "$VOLFILE" || return 1
	echo 0 > "$INITFILE" || return 1
	snapshot_audio before-prepare
	protective_mute init || return 1
	codec_set "Headphone Source Playback Route" DAC || return 1
	apply_codec_analog || return 1
	hold_dac || return 1
	echo 0 > "$MUTEFILE" || return 1
	apply_live_volume || return 1
	snapshot_audio before-playback
	if [ "$HOST" = 1 ]; then
		log "COMMAND host-test tinyplay $TONE"
		snapshot_audio during-playback
		log "AUDIO FUNCTIONAL host-test unmuted vol=$VOL_START"
		return 0
	fi
}

stop_playback() {
	protective_mute shutdown || return 1
	snapshot_audio after-shutdown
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
snapshot) snapshot_audio "${2:-manual}" ;;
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
	echo "usage: zcd-audio-func.sh prepare|play|apply|mute|unmute|snapshot|stop|host-test" >&2
	exit 2
	;;
esac

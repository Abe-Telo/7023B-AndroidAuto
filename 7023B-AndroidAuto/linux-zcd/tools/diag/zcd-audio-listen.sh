#!/bin/sh
# 0093 factory audio startup.
# Uses recovered AuxDevice.drv and audio.drv operations.
# Does not repeat the five 0092 listen paths.
# MCU 0x83/0x84 stay unsent. Does not write SPI or MCU.

REV=${ZCD_AUDIO_REV:-ZCD7106-20261225-0095}
LOGROOT=${ZCD_LOGROOT:-/ram/$REV}
HOST=${ZCD_HOST_TEST:-0}
VOL_MAX=${ZCD_AUDIO_VOL:-30}
BOOTMNT=${ZCD_BOOTMNT:-/mnt/zcd-boot}
TONE=${ZCD_TONE:-}
VOLFILE=${ZCD_AUDIO_VOLFILE:-$LOGROOT/audio.vol}
CMDLOG=$LOGROOT/audio-commands.log
SRC=none
PATHVOL=0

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
	fi
fi

reg_read() {
	_reg=$(find_bin reg /usr/diag/zcd-reg) || {
		echo missing
		return 1
	}
	"$_reg" read "$1"
}

reg_write() {
	_reg=$(find_bin reg /usr/diag/zcd-reg) || return 1
	"$_reg" write "$1" "$2"
}

snapshot_regs() {
	_tag=$1
	if [ "$HOST" = 1 ]; then
		log "REGISTER $_tag host-test DAC_DPC=host OM_DACA=host ADC_MIXER=host"
		return 0
	fi
	log "REGISTER $_tag DAC_DPC=$(reg_read 0x01C23C00) OM_DACA=$(reg_read 0x01C23C20) ADC_MIXER=$(reg_read 0x01C23C24)"
}

read_ui_vol() {
	_v=$PATHVOL
	if [ -f "$VOLFILE" ]; then
		_v=$(cat "$VOLFILE" 2>/dev/null || echo "$PATHVOL")
	fi
	case "$_v" in
	''|*[!0-9]*) _v=0 ;;
	esac
	if [ "$_v" -gt "$VOL_MAX" ]; then
		_v=$VOL_MAX
	fi
	echo "$_v"
}

aux_run() {
	if [ "$HOST" = 1 ]; then
		_bin=$(find_bin aux /usr/diag/zcd-aux.bin /usr/diag/zcd-aux "$BOOTMNT/zcd-aux.bin" "$BOOTMNT/zcd-aux" || true)
		if [ -n "${_bin:-}" ]; then
			"$_bin" "$@" || true
		fi
		log "COMMAND host-test aux $*"
		return 0
	fi
	_bin=$(find_bin aux /usr/diag/zcd-aux.bin /usr/diag/zcd-aux "$BOOTMNT/zcd-aux.bin") || {
		log "COMMAND zcd-aux missing"
		return 1
	}
	log "COMMAND aux $_bin $*"
	ZCD_AUX_EXECUTE=1 "$_bin" "$@" --execute
	_rc=$?
	log "COMMAND aux result rc=$_rc $*"
	return $_rc
}

codec_set() {
	log "COMMAND tinymix -D 0 set $*"
	if [ "$HOST" = 1 ]; then
		log "COMMAND host-test codec $*"
		return 0
	fi
	tinymix -D 0 set "$@"
	_rc=$?
	log "COMMAND tinymix result rc=$_rc $*"
	return $_rc
}

restore_mute() {
	log "restore mute start"
	log "FACTORY mute AuxDevice 0x3F 0x9F 0xBF 0xDF 0xFF"
	aux_run plan-mute || true
	if [ "$HOST" != 1 ]; then
		tinymix -D 0 set "Headphone Playback Switch" 0 0 >/dev/null 2>&1 || true
		tinymix -D 0 set "Headphone Playback Volume" 0 >/dev/null 2>&1 || true
	fi
	PATHVOL=0
	echo 0 > "$VOLFILE" 2>/dev/null || true
	snapshot_regs after-mute
	log "restore mute done"
}

apply_codec_analog() {
	log "factory analog method=1 OM_DACA=0xCC068614"
	log "FACTORY init.axf opens b:\\AUDIO\\CTRL then ioctl 0x2D CLOSE_DEV arg 1 on shutdown paths"
	log "FACTORY audio.drv paNotMuteBit is the SoC codec, not a cabin GPIO"
	snapshot_regs before-codec-analog
	if [ "$HOST" = 1 ]; then
		log "REGISTER host-test analog 0xCC068614"
		return 0
	fi
	reg_write 0x01C23C20 0xCC068614
	_rb=$(reg_read 0x01C23C20)
	log "REGISTER readback OM_DACA=$_rb expected=0xCC068614"
}

apply_ui_vol() {
	_v=$(read_ui_vol)
	PATHVOL=$_v
	log "VOLUME UI $_v ceiling $VOL_MAX source $SRC"
	codec_set "Headphone Playback Volume" "$_v" || true
	codec_set "DAC Playback Volume" "$_v" || true
	case "$SRC" in
	0x49|0x42|0x50|0x41|codec)
		# Codec-only 0092 left AuxDevice muted. Factory music uses 0x49.
		aux_run plan-vol --vol "$_v" || true
		;;
	esac
}

ramp_volume() {
	log "VOLUME start muted then ramp to $VOL_MAX"
	echo 0 > "$VOLFILE" 2>/dev/null || true
	apply_ui_vol
	if [ "$HOST" = 1 ]; then
		echo "$VOL_MAX" > "$VOLFILE" 2>/dev/null || true
		apply_ui_vol
		log "VOLUME host-test ramp 0 to $VOL_MAX"
		return 0
	fi
	_step=0
	while [ "$_step" -lt "$VOL_MAX" ]; do
		_cur=$(read_ui_vol)
		if [ "$_cur" -ge "$VOL_MAX" ]; then
			break
		fi
		if [ ! -f "$LOGROOT/audio.manual" ]; then
			_next=$((_cur + 5))
			if [ "$_next" -gt "$VOL_MAX" ]; then
				_next=$VOL_MAX
			fi
			echo "$_next" > "$VOLFILE"
		fi
		apply_ui_vol
		sleep 1
		_step=$((_step + 5))
	done
	apply_ui_vol
}

play_tone() {
	log "playback tone file=$TONE repeats=2"
	if [ "$HOST" = 1 ]; then
		log "COMMAND host-test tinyplay $TONE"
		log "COMMAND host-test tinyplay $TONE"
		return 0
	fi
	if [ ! -f "$TONE" ]; then
		log "COMMAND tone missing $TONE"
		return 1
	fi
	_n=1
	while [ "$_n" -le 2 ]; do
		apply_ui_vol
		tinyplay "$TONE"
		_rc=$?
		log "COMMAND playback result rc=$_rc pass=$_n"
		[ "$_rc" -eq 0 ] || return $_rc
		_n=$((_n + 1))
	done
}

step_factory_startup() {
	SRC=0x49
	log "AUDIO STEP factory-startup recovered AuxDevice.drv 0xf20"
	log "FACTORY I2C slave 0x44 write 0x88 one command byte"
	log "FACTORY init order src src 0x80 0xC0 0xA0 0xE0 0x67 0x77 vol 0x67 0x77"
	log "FACTORY desktop source ioctl 1 then delay 10 ticks"
	log "FACTORY desktop volume ioctl 5; ioctl 9 modifies source"
	log "FACTORY MCU 0x83 mute and 0x84 unmute remain unsent"
	log "COMPARE Linux 0092 codec-tone left SRC=codec so AuxDevice stayed muted"
	snapshot_regs before-factory
	restore_mute
	codec_set "Headphone Source Playback Route" DAC || return 1
	codec_set "Headphone Playback Switch" 1 1 || return 1
	apply_codec_analog || return 1
	aux_run plan-vol --vol 0 || return 1
	ramp_volume
	play_tone || return 1
	snapshot_regs after-factory
	restore_mute
	log "AUDIO STEP factory-startup done"
}

trap restore_mute EXIT INT TERM

case "${1:-}" in
factory-startup) step_factory_startup ;;
codec-tone)
	# Kept only so the 0092 mute bug can be regression-checked on the host.
	SRC=codec
	log "AUDIO STEP codec-tone source DAC UI ceiling $VOL_MAX"
	restore_mute
	codec_set "Headphone Source Playback Route" DAC || exit 1
	codec_set "Headphone Playback Switch" 1 1 || exit 1
	apply_codec_analog || exit 1
	ramp_volume
	play_tone || exit 1
	restore_mute
	log "AUDIO STEP codec-tone done"
	;;
*)
	echo "usage: zcd-audio-listen.sh factory-startup" >&2
	exit 2
	;;
esac

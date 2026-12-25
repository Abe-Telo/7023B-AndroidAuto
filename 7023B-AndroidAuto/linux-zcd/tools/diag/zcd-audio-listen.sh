#!/bin/sh
# 0092 verified audio listen steps.
# Starts muted, ramps to the UI volume ceiling 30, and logs commands plus register readback.
# MCU 0x83/0x84 stay unsent. Does not write SPI or MCU.
# Each step plays one sound path. The menu asks HEARD, NOT HEARD, REPEAT, or SKIP.

REV=${ZCD_AUDIO_REV:-ZCD7106-20261224-0092}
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
touch "$CMDLOG"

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

fm_run() {
	if [ "$HOST" = 1 ]; then
		_bin=$(find_bin fm /usr/diag/zcd-fm.bin "$BOOTMNT/zcd-fm.bin" "$BOOTMNT/zcd-fm" || true)
		if [ -n "${_bin:-}" ]; then
			"$_bin" "$@" || true
		fi
		log "COMMAND host-test fm $*"
		return 0
	fi
	_bin=$(find_bin fm /usr/diag/zcd-fm.bin "$BOOTMNT/zcd-fm.bin") || {
		log "COMMAND zcd-fm missing"
		return 1
	}
	log "COMMAND fm $_bin $*"
	ZCD_FM_EXECUTE=1 "$_bin" "$@" --execute
	_rc=$?
	log "COMMAND fm result rc=$_rc $*"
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
	aux_run plan-mute || true
	if [ "$HOST" != 1 ]; then
		tinymix -D 0 set "Headphone Playback Switch" 0 0 >/dev/null 2>&1 || true
		tinymix -D 0 set "Headphone Playback Volume" 0 >/dev/null 2>&1 || true
	fi
	fm_run standby >/dev/null 2>&1 || true
	PATHVOL=0
	echo 0 > "$VOLFILE" 2>/dev/null || true
	snapshot_regs after-mute
	log "restore mute done"
}

apply_codec_analog() {
	log "factory analog method=1 OM_DACA=0xCC068614"
	snapshot_regs before-codec-analog
	if [ "$HOST" = 1 ]; then
		log "REGISTER host-test analog 0xCC068614"
		return 0
	fi
	reg_write 0x01C23C20 0xCC068614
	_rb=$(reg_read 0x01C23C20)
	log "REGISTER readback OM_DACA=$_rb expected=0xCC068614"
}

apply_fm_analog() {
	log "factory FM analog mixer path"
	snapshot_regs before-fm-analog
	if [ "$HOST" = 1 ]; then
		log "REGISTER host-test FM analog"
		return 0
	fi
	_cur=$(reg_read 0x01C23C20)
	_val=$(printf '%d' "$_cur")
	_val=$((_val & ~0x1f00))
	_val=$((_val & ~0x1f0000))
	_val=$((_val | (4 << 8) | (4 << 16)))
	_val=$((_val | 0x01000000 | 0x02000000 | 0x04000000 | 0x08000000))
	_val=$((_val | 0x10000000 | 0x20000000 | 0x00008000))
	_hex=$(printf '0x%08X' "$_val")
	log "factory FM analog target OM_DACA=$_hex"
	reg_write 0x01C23C20 "$_hex"
	_rb=$(reg_read 0x01C23C20)
	log "REGISTER readback OM_DACA=$_rb expected=$_hex"
}

apply_ui_vol() {
	_v=$(read_ui_vol)
	PATHVOL=$_v
	log "VOLUME UI $_v ceiling $VOL_MAX source $SRC"
	codec_set "Headphone Playback Volume" "$_v" || true
	codec_set "DAC Playback Volume" "$_v" || true
	case "$SRC" in
	0x49) aux_run plan-vol --vol "$_v" || true ;;
	0x42) aux_run plan-fm --vol "$_v" || true ;;
	0x50) aux_run plan-bt --vol "$_v" || true ;;
	0x41) aux_run plan-aux --vol "$_v" || true ;;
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
	log "playback tone file=$TONE repeats=4"
	if [ "$HOST" = 1 ]; then
		log "COMMAND host-test tinyplay $TONE"
		log "COMMAND host-test tinyplay $TONE"
		log "COMMAND host-test tinyplay $TONE"
		log "COMMAND host-test tinyplay $TONE"
		return 0
	fi
	if [ ! -f "$TONE" ]; then
		log "COMMAND tone missing $TONE"
		return 1
	fi
	_n=1
	while [ "$_n" -le 4 ]; do
		apply_ui_vol
		tinyplay "$TONE"
		_rc=$?
		log "COMMAND playback result rc=$_rc pass=$_n"
		[ "$_rc" -eq 0 ] || return $_rc
		_n=$((_n + 1))
	done
}

listen_window() {
	_secs=$1
	log "LISTEN window seconds=$_secs source=$SRC"
	if [ "$HOST" = 1 ]; then
		log "LISTEN host-test"
		return 0
	fi
	_i=0
	while [ "$_i" -lt "$_secs" ]; do
		apply_ui_vol
		sleep 1
		_i=$((_i + 1))
	done
}

step_codec_tone() {
	SRC=codec
	log "AUDIO STEP codec-tone source DAC UI ceiling $VOL_MAX"
	snapshot_regs before-codec
	restore_mute
	codec_set "Headphone Source Playback Route" DAC || return 1
	codec_set "Headphone Playback Switch" 1 1 || return 1
	apply_codec_analog || return 1
	ramp_volume
	play_tone || return 1
	snapshot_regs after-codec
	restore_mute
	log "AUDIO STEP codec-tone done"
}

step_aux_tone() {
	SRC=0x49
	log "AUDIO STEP aux-tone source 0x49 UI ceiling $VOL_MAX"
	snapshot_regs before-aux
	restore_mute
	aux_run plan-vol --vol 0 || return 1
	codec_set "Headphone Source Playback Route" DAC || return 1
	codec_set "Headphone Playback Switch" 1 1 || return 1
	apply_codec_analog || return 1
	ramp_volume
	play_tone || return 1
	snapshot_regs after-aux
	restore_mute
	log "AUDIO STEP aux-tone done"
}

step_fm_listen() {
	SRC=0x42
	log "AUDIO STEP fm-listen WLTW 106.7 source 0x42 UI ceiling $VOL_MAX"
	snapshot_regs before-fm
	restore_mute
	fm_run identify || return 1
	fm_run init || return 1
	fm_run tune --freq 10670 || return 1
	fm_run rx --gain 3 || return 1
	fm_run status || true
	if [ "$HOST" != 1 ]; then
		tinymix -D 0 set "Headphone Playback Switch" 0 0 >/dev/null 2>&1 || true
		tinymix -D 0 set "Headphone Playback Volume" 0 >/dev/null 2>&1 || true
	fi
	aux_run plan-mute || return 1
	fm_run gain --gain 3 || return 1
	codec_set "Headphone Source Playback Route" Mixer || true
	codec_set "Left Mixer FM In Playback Switch" 1 || true
	codec_set "Right Mixer FM In Playback Switch" 1 || true
	codec_set "FM In Playback Volume" 4 || true
	apply_fm_analog || return 1
	aux_run plan-fm --vol 0 || return 1
	codec_set "Headphone Playback Switch" 1 1 || true
	apply_fm_analog || return 1
	ramp_volume
	listen_window 8
	snapshot_regs after-fm
	restore_mute
	log "AUDIO STEP fm-listen done"
}

step_bt_listen() {
	SRC=0x50
	log "AUDIO STEP bt-listen CAR-KIT source 0x50 UI ceiling $VOL_MAX"
	snapshot_regs before-bt
	restore_mute
	aux_run plan-bt --vol 0 || return 1
	codec_set "Headphone Playback Switch" 1 1 || true
	apply_codec_analog || return 1
	ramp_volume
	listen_window 8
	snapshot_regs after-bt
	restore_mute
	log "AUDIO STEP bt-listen done"
}

step_line_listen() {
	SRC=0x41
	log "AUDIO STEP line-listen source 0x41 UI ceiling $VOL_MAX"
	snapshot_regs before-line
	restore_mute
	aux_run plan-aux --vol 0 || return 1
	codec_set "Headphone Source Playback Route" Mixer || true
	codec_set "Left Mixer FM In Playback Switch" 1 || true
	codec_set "Right Mixer FM In Playback Switch" 1 || true
	codec_set "FM In Playback Volume" 4 || true
	codec_set "Headphone Playback Switch" 1 1 || true
	apply_fm_analog || return 1
	ramp_volume
	listen_window 8
	snapshot_regs after-line
	restore_mute
	log "AUDIO STEP line-listen done"
}

trap restore_mute EXIT INT TERM

case "${1:-}" in
codec-tone) step_codec_tone ;;
aux-tone) step_aux_tone ;;
fm-listen) step_fm_listen ;;
bt-listen) step_bt_listen ;;
line-listen) step_line_listen ;;
*)
	echo "usage: zcd-audio-listen.sh codec-tone|aux-tone|fm-listen|bt-listen|line-listen" >&2
	exit 2
	;;
esac

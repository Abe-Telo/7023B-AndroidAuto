#!/bin/sh
# 0092 verified audio listen steps. Volume UI 30 is inside the factory 0..39 table.
# Uses recovered AuxDevice 0x44 bytes, codec mixer names, and 0084/0086 analog registers.
# MCU 0x83/0x84 stay unsent. Does not write SPI or MCU.
# Each step plays one sound path. The menu asks whether it was heard.

REV=${ZCD_AUDIO_REV:-ZCD7106-20261224-0092}
LOGROOT=${ZCD_LOGROOT:-/ram/$REV}
HOST=${ZCD_HOST_TEST:-0}
VOL=${ZCD_AUDIO_VOL:-30}
BOOTMNT=${ZCD_BOOTMNT:-/mnt/zcd-boot}
TONE=${ZCD_TONE:-}
CMDLOG=$LOGROOT/audio-commands.log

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

aux_run() {
	if [ "$HOST" = 1 ]; then
		_bin=$(find_bin aux /usr/diag/zcd-aux.bin /usr/diag/zcd-aux "$BOOTMNT/zcd-aux.bin" "$BOOTMNT/zcd-aux" || true)
		if [ -n "${_bin:-}" ]; then
			"$_bin" "$@" || true
		fi
		log "host-test aux $*"
		return 0
	fi
	_bin=$(find_bin aux /usr/diag/zcd-aux.bin /usr/diag/zcd-aux "$BOOTMNT/zcd-aux.bin") || {
		log "zcd-aux missing"
		return 1
	}
	log "aux $_bin $*"
	ZCD_AUX_EXECUTE=1 "$_bin" "$@" --execute
	_rc=$?
	log "aux result rc=$_rc $*"
	return $_rc
}

fm_run() {
	if [ "$HOST" = 1 ]; then
		_bin=$(find_bin fm /usr/diag/zcd-fm.bin "$BOOTMNT/zcd-fm.bin" "$BOOTMNT/zcd-fm" || true)
		if [ -n "${_bin:-}" ]; then
			"$_bin" "$@" || true
		fi
		log "host-test fm $*"
		return 0
	fi
	_bin=$(find_bin fm /usr/diag/zcd-fm.bin "$BOOTMNT/zcd-fm.bin") || {
		log "zcd-fm missing"
		return 1
	}
	log "fm $_bin $*"
	ZCD_FM_EXECUTE=1 "$_bin" "$@" --execute
	_rc=$?
	log "fm result rc=$_rc $*"
	return $_rc
}

codec_set() {
	log "codec tinymix -D 0 set $*"
	if [ "$HOST" = 1 ]; then
		log "host-test codec $*"
		return 0
	fi
	tinymix -D 0 set "$@"
}

restore_mute() {
	log "restore mute start"
	aux_run plan-mute || true
	if [ "$HOST" != 1 ]; then
		tinymix -D 0 set "Headphone Playback Switch" 0 0 >/dev/null 2>&1 || true
		tinymix -D 0 set "Headphone Playback Volume" 0 >/dev/null 2>&1 || true
	fi
	fm_run standby >/dev/null 2>&1 || true
	log "restore mute done"
}

apply_codec_analog() {
	log "factory analog method=1 OM_DACA=0xCC068614 HPVOL $VOL"
	if [ "$HOST" = 1 ]; then
		log "host-test analog 0xCC068614"
		return 0
	fi
	reg_write 0x01C23C20 0xCC068614
	log "OM_DACA=$(reg_read 0x01C23C20)"
}

apply_fm_analog() {
	log "factory FM analog mixer path"
	if [ "$HOST" = 1 ]; then
		log "host-test FM analog"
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
	log "OM_DACA=$(reg_read 0x01C23C20)"
}

play_tone() {
	log "playback tone file=$TONE vol=$VOL repeats=2"
	if [ "$HOST" = 1 ]; then
		log "host-test tinyplay $TONE"
		log "host-test tinyplay $TONE"
		return 0
	fi
	if [ ! -f "$TONE" ]; then
		log "tone missing $TONE"
		return 1
	fi
	tinyplay "$TONE"
	_rc=$?
	log "playback result rc=$_rc pass=1"
	[ "$_rc" -eq 0 ] || return $_rc
	tinyplay "$TONE"
	_rc=$?
	log "playback result rc=$_rc pass=2"
	return $_rc
}

step_codec_tone() {
	log "AUDIO STEP codec-tone UI volume $VOL"
	restore_mute
	codec_set "Headphone Source Playback Route" DAC || return 1
	codec_set "DAC Playback Volume" "$VOL" || return 1
	codec_set "Headphone Playback Volume" "$VOL" || return 1
	codec_set "Headphone Playback Switch" 1 1 || return 1
	apply_codec_analog || return 1
	play_tone || return 1
	restore_mute
	log "AUDIO STEP codec-tone done"
}

step_aux_tone() {
	log "AUDIO STEP aux-tone UI volume $VOL chip from factory table"
	restore_mute
	aux_run plan-vol --vol "$VOL" || return 1
	codec_set "Headphone Source Playback Route" DAC || return 1
	codec_set "DAC Playback Volume" "$VOL" || return 1
	codec_set "Headphone Playback Volume" "$VOL" || return 1
	codec_set "Headphone Playback Switch" 1 1 || return 1
	apply_codec_analog || return 1
	play_tone || return 1
	restore_mute
	log "AUDIO STEP aux-tone done"
}

step_fm_listen() {
	log "AUDIO STEP fm-listen WLTW 106.7 UI volume $VOL"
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
	codec_set "Headphone Playback Volume" "$VOL" || true
	apply_fm_analog || return 1
	aux_run plan-fm --vol "$VOL" || return 1
	codec_set "Headphone Playback Switch" 1 1 || true
	apply_fm_analog || return 1
	log "FM listen start station=WLTW freq_mhz=106.7 gain=3 seconds=8"
	if [ "$HOST" = 1 ]; then
		log "host-test FM listen"
	else
		sleep 8
	fi
	restore_mute
	log "AUDIO STEP fm-listen done"
}

step_bt_listen() {
	log "AUDIO STEP bt-listen CAR-KIT source 0x50 UI volume $VOL"
	log "play phone audio to CAR-KIT during this window"
	restore_mute
	aux_run plan-bt --vol "$VOL" || return 1
	codec_set "Headphone Playback Volume" "$VOL" || true
	codec_set "Headphone Playback Switch" 1 1 || true
	apply_codec_analog || return 1
	log "BT listen start source=0x50 seconds=8"
	if [ "$HOST" = 1 ]; then
		log "host-test BT listen"
	else
		sleep 8
	fi
	restore_mute
	log "AUDIO STEP bt-listen done"
}

step_line_listen() {
	log "AUDIO STEP line-listen source 0x41 UI volume $VOL"
	log "plug a LINE IN cable if one is available"
	restore_mute
	aux_run plan-aux --vol "$VOL" || return 1
	codec_set "Headphone Source Playback Route" Mixer || true
	codec_set "Left Mixer FM In Playback Switch" 1 || true
	codec_set "Right Mixer FM In Playback Switch" 1 || true
	codec_set "FM In Playback Volume" 4 || true
	codec_set "Headphone Playback Volume" "$VOL" || true
	codec_set "Headphone Playback Switch" 1 1 || true
	apply_fm_analog || return 1
	log "LINE IN listen start source=0x41 seconds=8"
	if [ "$HOST" = 1 ]; then
		log "host-test LINE IN listen"
	else
		sleep 8
	fi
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

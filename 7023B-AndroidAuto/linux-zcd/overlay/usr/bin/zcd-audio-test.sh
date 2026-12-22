#!/bin/sh
# Controlled ZCD7106 cabin playback test.
# Uses factory AuxDevice.drv bytes at slave 0x44 and the SoC codec mixer
# names recovered from this radio. Starts muted. Restores mute on exit,
# failure, or timeout. ALSA success is not cabin sound.

REV=${ZCD_AUDIO_REV:-ZCD7106-20261222-0082}
LOGROOT=${ZCD_LOGROOT:-/var/log/$REV}
AUX=${ZCD_AUX_BIN:-}
BOOTMNT=${ZCD_BOOTMNT:-/mnt/zcd-boot}
TONE=${ZCD_TONE:-}
if [ -z "$TONE" ]; then
	if [ -f "$BOOTMNT/zcd-tone-low.wav" ]; then
		TONE=$BOOTMNT/zcd-tone-low.wav
	else
		TONE=/usr/share/sounds/zcd-tone-low.wav
	fi
fi
HOST=${ZCD_HOST_TEST:-0}

mkdir -p "$LOGROOT"
CMDLOG=$LOGROOT/audio-commands.log
: > "$CMDLOG"

log() {
	echo "$*" | tee -a "$CMDLOG"
}

screen() {
	if [ "$HOST" = 1 ]; then
		printf '%s\n' "$*" >> "$LOGROOT/screen.log"
		return 0
	fi
	printf '\033[2J\033[H' > /dev/tty0 2>/dev/null || true
	printf '%s\n' "$*" > /dev/tty0 2>/dev/null || true
}

find_aux() {
	if [ -n "$AUX" ] && [ -x "$AUX" ]; then
		echo "$AUX"
		return 0
	fi
	for p in "$BOOTMNT/zcd-aux.bin" /mnt/zcd-boot/zcd-aux.bin /usr/bin/zcd-aux.bin /usr/bin/zcd-aux; do
		if [ -x "$p" ]; then
			echo "$p"
			return 0
		fi
	done
	return 1
}

codec_set() {
	_name=$1
	shift
	log "codec tinymix -D 0 set $_name $*"
	if [ "$HOST" = 1 ]; then
		echo "host-test codec $_name $*"
		return 0
	fi
	tinymix -D 0 set "$_name" "$@"
	_rc=$?
	log "codec result rc=$_rc $_name $*"
	tinymix -D 0 get "$_name" 2>/dev/null | tee -a "$CMDLOG" || true
	return $_rc
}

aux_run() {
	_mode=$1
	shift
	_bin=$(find_aux) || {
		log "zcd-aux binary missing"
		return 1
	}
	log "aux $_bin $_mode $* --execute"
	if [ "$HOST" = 1 ]; then
		"$_bin" "$_mode" "$@" || true
		echo "host-test aux $_mode"
		return 0
	fi
	ZCD_AUX_EXECUTE=1 "$_bin" "$_mode" "$@" --execute
	_rc=$?
	log "aux result rc=$_rc $_mode"
	return $_rc
}

restore_mute() {
	log "restore mute start"
	aux_run plan-mute || log "restore aux mute failed"
	if [ "$HOST" != 1 ]; then
		tinymix -D 0 set "Headphone Playback Switch" 0 0 >/dev/null 2>&1 || true
		tinymix -D 0 set "Headphone Playback Volume" 0 >/dev/null 2>&1 || true
		log "codec restore Headphone Playback Switch 0 0"
		log "codec restore Headphone Playback Volume 0"
		echo "DAC_DPC=$(devmem 0x01C23C00 32)" | tee -a "$CMDLOG"
		echo "OM_DACA=$(devmem 0x01C23C20 32)" | tee -a "$CMDLOG"
		tinymix -D 0 contents >> "$CMDLOG" 2>/dev/null || true
	fi
	log "restore mute done"
}

play_tone() {
	_label=$1
	screen "ZCD7106 DIAG $REV
LISTEN
$_label
ALSA success is not cabin sound"
	log "playback $_label file=$TONE"
	if [ "$HOST" = 1 ]; then
		echo "host-test tinyplay $TONE"
		log "playback result host-test"
		return 0
	fi
	if [ ! -f "$TONE" ]; then
		log "tone missing $TONE"
		return 1
	fi
	tinyplay "$TONE"
	_rc=$?
	log "playback result rc=$_rc"
	echo "DAC_DPC=$(devmem 0x01C23C00 32)" | tee -a "$CMDLOG"
	echo "OM_DACA=$(devmem 0x01C23C20 32)" | tee -a "$CMDLOG"
	tinymix -D 0 contents >> "$CMDLOG" 2>/dev/null || true
	log "note: playback result is ALSA/codec state, not cabin sound"
	return $_rc
}

trap restore_mute EXIT INT TERM

log "audio test start $REV"
screen "ZCD7106 DIAG $REV
Audio test
Starting muted"

aux_run plan-mute || exit 1
codec_set "Headphone Playback Switch" 0 0 || true
codec_set "Headphone Playback Volume" 0 || true

codec_set "Headphone Source Playback Route" DAC || exit 1
codec_set "DAC Playback Volume" 20 || exit 1
codec_set "Headphone Playback Volume" 20 || exit 1

aux_run plan-vol --vol 5 || exit 1
codec_set "Headphone Playback Switch" 1 1 || exit 1
play_tone "low tone UI volume 5 chip 0x31" || exit 1

aux_run plan-mute || exit 1
codec_set "Headphone Playback Switch" 0 0 || true

# Factory default UI volume 20. This is the recovered factory setting,
# not maximum volume. Codec stays at 20/20.
aux_run plan-vol --vol 20 || exit 1
codec_set "Headphone Playback Switch" 1 1 || exit 1
play_tone "factory UI volume 20 chip 0x13" || exit 1

log "cabin sound: software cannot observe the speakers"
log "audio test complete"
exit 0

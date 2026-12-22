#!/bin/sh
# Controlled ZCD7106 FM reception and cabin listen test for 0085.
# Uses factory fm.drv writes at slave 0x10, factory audio.drv FM analog bits,
# and AuxDevice source 0x42. Starts muted. Restores mute and tuner standby
# on exit, failure, or timeout. Does not replay the 0084 tones. Does not
# send MCU 0x83/0x84. Does not raise AuxDevice volume above UI 5.
# RSSI and ALSA/codec state are not cabin sound.

REV=${ZCD_FM_REV:-ZCD7106-20261222-0085}
LOGROOT=${ZCD_LOGROOT:-/var/log/$REV}
FM=${ZCD_FM_BIN:-}
AUX=${ZCD_AUX_BIN:-}
BOOTMNT=${ZCD_BOOTMNT:-/mnt/zcd-boot}
HOST=${ZCD_HOST_TEST:-0}
LISTEN=${ZCD_FM_LISTEN:-20}

mkdir -p "$LOGROOT"
CMDLOG=$LOGROOT/fm-commands.log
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

find_fm() {
	find_bin fm "$FM" "$BOOTMNT/zcd-fm.bin" /mnt/zcd-boot/zcd-fm.bin \
		/usr/bin/zcd-fm.bin /usr/bin/zcd-fm
}

find_aux() {
	find_bin aux "$AUX" "$BOOTMNT/zcd-aux.bin" /mnt/zcd-boot/zcd-aux.bin \
		/usr/bin/zcd-aux.bin /usr/bin/zcd-aux
}

fm_run() {
	_bin=$(find_fm) || {
		log "zcd-fm binary missing"
		return 1
	}
	log "fm $_bin $*"
	if [ "$HOST" = 1 ]; then
		"$_bin" "$@" || true
		echo "host-test fm $*"
		return 0
	fi
	ZCD_FM_EXECUTE=1 "$_bin" "$@" --execute
	_rc=$?
	log "fm result rc=$_rc $*"
	return $_rc
}

aux_run() {
	_bin=$(find_aux) || {
		log "zcd-aux binary missing"
		return 1
	}
	log "aux $_bin $*"
	if [ "$HOST" = 1 ]; then
		"$_bin" "$@" || true
		echo "host-test aux $*"
		return 0
	fi
	ZCD_AUX_EXECUTE=1 "$_bin" "$@" --execute
	_rc=$?
	log "aux result rc=$_rc $*"
	return $_rc
}

dump_codec() {
	_when=$1
	log "codec dump $_when"
	if [ "$HOST" = 1 ]; then
		log "OM_DACA=host-test"
		return 0
	fi
	tinymix -D 0 contents 2>/dev/null | tee -a "$CMDLOG" || log "tinymix failed"
	log "DAC_DPC=$(devmem 0x01C23C00 32)"
	log "OM_DACA=$(devmem 0x01C23C20 32)"
	log "ADC_MIXER=$(devmem 0x01C23C24 32)"
}

apply_factory_fm_analog() {
	log "factory audio.drv FM init 0x817c: FMIN mixer, LHPIS/RHPIS, HPPA"
	if [ "$HOST" = 1 ]; then
		echo "host-test factory FM analog"
		return 0
	fi
	_cur=$(devmem 0x01C23C20 32)
	log "OM_DACA before FM analog $_cur"
	# Reproduce factory RMW on codec +0x20:
	# clear FMIN volume fields, set both to 4, enable mixer FM and HP
	# mixer source bits, enable HPPA.
	_val=$(printf '%d' "$_cur")
	_val=$((_val & ~0x1f00))
	_val=$((_val & ~0x1f0000))
	_val=$((_val | (4 << 8) | (4 << 16)))
	_val=$((_val | 0x01000000 | 0x02000000 | 0x04000000 | 0x08000000))
	_val=$((_val | 0x10000000 | 0x20000000 | 0x00008000))
	_hex=$(printf '0x%08X' "$_val")
	log "factory FM analog target OM_DACA=$_hex"
	devmem 0x01C23C20 32 "$_hex"
	_rc=$?
	log "factory FM analog write rc=$_rc OM_DACA=$(devmem 0x01C23C20 32)"
	return $_rc
}

restore_mute() {
	log "restore mute start"
	aux_run plan-mute || log "restore aux mute failed"
	fm_run standby || log "restore tuner standby failed"
	if [ "$HOST" != 1 ]; then
		tinymix -D 0 set "Headphone Playback Switch" 0 0 >/dev/null 2>&1 || true
		tinymix -D 0 set "Headphone Playback Volume" 0 >/dev/null 2>&1 || true
		log "codec restore Headphone Playback Switch 0 0"
		dump_codec "after mute restore"
	fi
	log "restore mute done"
}

pick_freq() {
	_best=10110
	_best_rssi=-1
	for _freq in 10110 8810 9810 10790; do
		fm_run tune --freq "$_freq" || return 1
		fm_run rx || return 1
		if [ "$HOST" = 1 ]; then
			log "host-test rssi freq=$_freq"
			continue
		fi
		sleep 1
		_line=$(ZCD_FM_EXECUTE=1 "$(find_fm)" rssi --execute | tee -a "$CMDLOG" | grep 'fm rssi=')
		_rssi=$(printf '%s\n' "$_line" | sed -n 's/.*rssi=0x\([0-9a-fA-F]*\).*/\1/p')
		_rssi_n=$((0x${_rssi:-0}))
		log "channel freq_10k=$_freq rssi=$_rssi_n"
		if [ "$_rssi_n" -gt "$_best_rssi" ]; then
			_best_rssi=$_rssi_n
			_best=$_freq
		fi
	done
	log "selected freq_10k=$_best rssi=$_best_rssi"
	fm_run tune --freq "$_best" || return 1
	fm_run rx || return 1
	echo "$_best"
}

trap restore_mute EXIT INT TERM

log "fm test start $REV"
log "0084 tones are not replayed"
log "MCU 0x83/0x84 are not sent"
screen "ZCD7106 DIAG $REV
FM test
Starting muted"

aux_run plan-mute || exit 1
if [ "$HOST" != 1 ]; then
	tinymix -D 0 set "Headphone Playback Switch" 0 0 >/dev/null 2>&1 || true
	tinymix -D 0 set "Headphone Playback Volume" 0 >/dev/null 2>&1 || true
fi

fm_run init || exit 1
_sel=$(pick_freq) || exit 1
log "listen freq_10k=$_sel"

if [ "$HOST" != 1 ]; then
	tinymix -D 0 set "Headphone Source Playback Route" Mixer >/dev/null 2>&1 || true
	tinymix -D 0 set "Left Mixer FM In Playback Switch" 1 >/dev/null 2>&1 || true
	tinymix -D 0 set "Right Mixer FM In Playback Switch" 1 >/dev/null 2>&1 || true
	tinymix -D 0 set "FM In Playback Volume" 4 >/dev/null 2>&1 || true
	tinymix -D 0 set "Headphone Playback Volume" 20 >/dev/null 2>&1 || true
fi
apply_factory_fm_analog || exit 1
dump_codec "after factory FM analog"

# Factory FM AuxDevice source is 0x42. UI volume 5 is the low test level.
aux_run plan-fm --vol 5 || exit 1
if [ "$HOST" != 1 ]; then
	tinymix -D 0 set "Headphone Playback Switch" 1 1 >/dev/null 2>&1 || true
fi
apply_factory_fm_analog || exit 1
dump_codec "during FM listen"

screen "ZCD7106 DIAG $REV
LISTEN FM
freq $_sel
UI volume 5
Cabin sound is Abe's observation"
log "FM listen start freq_10k=$_sel seconds=$LISTEN"
if [ "$HOST" = 1 ]; then
	echo "host-test FM listen"
else
	sleep "$LISTEN"
fi
log "FM listen done"
dump_codec "after FM listen"
log "cabin sound: software cannot observe the speakers"
log "fm test complete"
exit 0

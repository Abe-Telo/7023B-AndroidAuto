#!/bin/sh
# Controlled ZCD7106 FM reception and cabin listen test for 0086.
# Phase 1: standard approved QN8035 init, tune WLTW 106.7, record reception.
# Phase 2: if phase 1 fails, complete approved factory init and station-set.
# Phase 3: one listen at analog gain 3 while the tuner is in RX.
# Cabin volume stays at UI 20. Mute is restored between transitions.
# Seek helpers are not used. 0084 tones are not replayed.
# The menu may send qualified MCU 0x83/0x84 around this path.
# Starts muted. Restores mute and standby.

REV=${ZCD_FM_REV:-ZCD7106-20261222-0086}
LOGROOT=${ZCD_LOGROOT:-/var/log/$REV}
FM=${ZCD_FM_BIN:-}
AUX=${ZCD_AUX_BIN:-}
BOOTMNT=${ZCD_BOOTMNT:-/mnt/zcd-boot}
HOST=${ZCD_HOST_TEST:-0}
LISTEN=${ZCD_FM_LISTEN:-15}

P0103=0
if [ -f /etc/zcd-0103 ]; then
	P0103=1
	if [ "$(cksum < /etc/zcd-live.conf 2>/dev/null)" != "$(printf 'ZCD_LIVE_PACKAGE=1\n' | cksum)" ] || [ "$HOST" = 1 ]; then
		echo "zcd-fm-test: 0103 live marker absent; no hardware write" >&2
		exit 3
	fi
	# The packaged image uses only the packaged device helpers.
	FM=/usr/diag/zcd-fm.bin
	AUX=/usr/diag/zcd-aux.bin
	BOOTMNT=/usr/diag
fi

mkdir -p "$LOGROOT"
CMDLOG=$LOGROOT/fm-commands.log
if [ "$P0103" = 1 ]; then
	: >> "$CMDLOG"
else
	: > "$CMDLOG"
fi

log() {
	if [ "$P0103" = 1 ]; then
		echo "$*" >> "$CMDLOG"
		return
	fi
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
	if [ "$P0103" = 1 ]; then
		ZCD_FM_EXECUTE=1 "$_bin" "$@" --execute >> "$CMDLOG" 2>&1
	else
		ZCD_FM_EXECUTE=1 "$_bin" "$@" --execute
	fi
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
	if [ "$P0103" = 1 ]; then
		_out=$(ZCD_AUX_EXECUTE=1 "$_bin" "$@" --execute 2>&1)
		_rc=$?
		printf '%s\n' "$_out" >> "$CMDLOG"
		_want=$(printf '%s\n' "$_out" | grep -c '^  i2c ')
		_got=$(printf '%s\n' "$_out" | grep -c '^ack i2c ')
		[ "$_want" -gt 0 ] && [ "$_want" = "$_got" ] && [ "$_rc" = 0 ]
	else
		ZCD_AUX_EXECUTE=1 "$_bin" "$@" --execute
	fi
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

poll_reception() {
	_tag=$1
	_n=0
	while [ "$_n" -lt 8 ]; do
		_status=$(ZCD_FM_EXECUTE=1 "$(find_fm)" status --execute)
		_rc=$?
		log "$_status"
		if [ "$_rc" = 0 ] && printf '%s\n' "$_status" | grep -q '^fm reception established '; then
			log "FM reception established on WLTW 106.7 $_tag"
			return 0
		fi
		_n=$((_n + 1))
		sleep 1
	done
	log "FM reception not established $_tag"
	log "cabin silence is not a confirmed amplifier failure"
	return 1
}

phase1_standard() {
	log "phase 1 standard approved factory init"
	fm_run identify || return 1
	fm_run init || return 1
	fm_run tune --freq 10670 || return 1
	fm_run rx --gain 3 || return 1
	if [ "$HOST" = 1 ]; then
		log "host-test status WLTW 106.7"
		log "fm reception host-test"
		return 0
	fi
	sleep 1
	poll_reception "phase1"
}

phase2_complete() {
	log "phase 2 complete approved factory init and station-set"
	fm_run standby || log "phase 2 pre-reset standby failed"
	fm_run identify || return 1
	fm_run phase2 --gain 3 || return 1
	if [ "$HOST" = 1 ]; then
		log "host-test phase2 WLTW 106.7"
		return 0
	fi
	sleep 1
	poll_reception "phase2"
}

cabin_listen() {
	_gain=$1
	_label=$2
	log "phase 3 cabin listen analog_gain=$_gain $_label"
	if [ "$HOST" != 1 ]; then
		tinymix -D 0 set "Headphone Playback Switch" 0 0 >/dev/null 2>&1 || true
		tinymix -D 0 set "Headphone Playback Volume" 0 >/dev/null 2>&1 || true
	fi
	aux_run plan-mute || return 1
	fm_run gain --gain "$_gain" || return 1
	if [ "$HOST" != 1 ]; then
		tinymix -D 0 set "Headphone Source Playback Route" Mixer >/dev/null 2>&1 || true
		tinymix -D 0 set "Left Mixer FM In Playback Switch" 1 >/dev/null 2>&1 || true
		tinymix -D 0 set "Right Mixer FM In Playback Switch" 1 >/dev/null 2>&1 || true
		tinymix -D 0 set "FM In Playback Volume" 4 >/dev/null 2>&1 || true
		tinymix -D 0 set "Headphone Playback Volume" 20 >/dev/null 2>&1 || true
	fi
	apply_factory_fm_analog || return 1
	aux_run plan-fm --vol 20 || return 1
	if [ "$HOST" != 1 ]; then
		tinymix -D 0 set "Headphone Playback Switch" 1 1 >/dev/null 2>&1 || true
	fi
	apply_factory_fm_analog || return 1
	dump_codec "during FM listen gain $_gain"
	screen "ZCD7106 DIAG $REV
LISTEN
WLTW 106.7 FM
UI volume 20
Tuner analog gain $_gain
Listen at the cabin speakers"
	log "FM listen start station=WLTW freq_mhz=106.7 gain=$_gain seconds=$LISTEN"
	if [ "$HOST" = 1 ]; then
		echo "host-test FM listen gain $_gain"
	else
		sleep "$LISTEN"
	fi
	log "FM listen done gain=$_gain"
	restore_mute
}

# 0103 splits tuning, routing and cleanup so the tuner stays in RX while
# the menu unmutes and collects the hearing result.
mix_0103() {
	log "codec set $*"
	tinymix -D 0 set "$@" >> "$CMDLOG" 2>&1
}

stop_0103() {
	_bad=0
	aux_run plan-mute || _bad=1
	fm_run standby || _bad=1
	mix_0103 "Headphone Playback Switch" 0 0 || _bad=1
	mix_0103 "Left Mixer FM In Playback Switch" 0 || _bad=1
	mix_0103 "Right Mixer FM In Playback Switch" 0 || _bad=1
	mix_0103 "Headphone Source Playback Route" 0 0 || _bad=1
	log "FM 0103 stopped rc=$_bad"
	return $_bad
}

if [ "$P0103" = 1 ]; then
	log "FM 0103 ${1:-none} $(date '+%Y-%m-%d %H:%M:%S')"
	case "${1:-}" in
	tune)
		aux_run plan-mute || exit 1
		mix_0103 "Headphone Playback Switch" 0 0 || exit 1
		phase1_standard || phase2_complete || exit 1
		exit 0
		;;
	route)
		fm_run gain --gain 3 || exit 1
		mix_0103 "Headphone Source Playback Route" Mixer || exit 1
		mix_0103 "Left Mixer FM In Playback Switch" 1 || exit 1
		mix_0103 "Right Mixer FM In Playback Switch" 1 || exit 1
		mix_0103 "FM In Playback Volume" 4 || exit 1
		mix_0103 "Headphone Playback Volume" 20 || exit 1
		apply_factory_fm_analog || exit 1
		mix_0103 "Headphone Playback Switch" 1 1 || exit 1
		apply_factory_fm_analog || exit 1
		log "AUX PLAN plan-fm-factory src=0x42 then 0x46"
		aux_run plan-fm-factory --vol 20 || exit 1
		aux_run plan-speakers --bal 15 --fad 15 || exit 1
		aux_run plan-vol-only --vol 20 || exit 1
		log "FM 0103 routed final_src=0x46 OM_DACA=$(devmem 0x01C23C20 32) base_src=0x42"
		exit 0
		;;
	status)
		_status=$(ZCD_FM_EXECUTE=1 "$(find_fm)" status --execute 2>&1) || {
			log "$_status"
			exit 1
		}
		log "$_status"
		printf '%s\n' "$_status" | grep '^fm reception established '
		exit $?
		;;
	stop)
		stop_0103
		exit $?
		;;
	*)
		echo "usage: zcd-fm-test.sh tune|route|status|stop" >&2
		exit 2
		;;
	esac
fi

trap restore_mute EXIT INT TERM

log "fm test start $REV"
log "0084 tones are not replayed"
log "MCU 0x83/0x84 are sent only by the live menu around this path"
log "seek helpers are not used"
screen "ZCD7106 DIAG $REV
FM test
Starting muted"

aux_run plan-mute || exit 1
if [ "$HOST" != 1 ]; then
	tinymix -D 0 set "Headphone Playback Switch" 0 0 >/dev/null 2>&1 || true
	tinymix -D 0 set "Headphone Playback Volume" 0 >/dev/null 2>&1 || true
fi

phase1_standard
_rx=$?
if [ "$_rx" -ne 0 ]; then
	phase2_complete
	_rx=$?
fi
log "listen station=WLTW freq_mhz=106.7"

if [ "$_rx" -ne 0 ] && [ "$HOST" != 1 ]; then
	log "FM cabin audio skipped because reception is not established"
	screen "ZCD7106 DIAG $REV
FM reception not established
Cabin audio skipped
WLTW 106.7"
	log "cabin sound: software cannot observe the speakers"
	log "fm test complete"
	exit 0
fi

cabin_listen 3 "first controlled listen" || exit 1
# restore_mute put the tuner in standby. Gain alone cannot restart it.
log "FM second listen skipped after standby"
if [ "$HOST" != 1 ]; then
	ZCD_FM_EXECUTE=1 "$(find_fm)" status --execute | tee -a "$CMDLOG" || true
fi
if [ "$HOST" != 1 ] && ! grep -q '^FM reception established on WLTW 106.7 phase' "$CMDLOG"; then
	log "FM reception not established"
	log "cabin silence is not a confirmed amplifier failure"
	exit 1
fi
log "cabin sound: software cannot observe the speakers"
log "fm test complete"
exit 0

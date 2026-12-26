#!/bin/sh
# 0096 functional audio path.
# Protective mute during init, then unmuted playback at conservative volume.
# Digital DAC, analog headphone and AuxDevice volume stay separate.
# DAC Playback Volume is held at the conservative start value.
# Headphone and AuxDevice follow the UI volume within the existing ceiling.
# MCU 0x83/0x84 stay unsent. A5 stays undriven. PE2 is observe-only.
# Playback snapshots wait for bounded ALSA PCM readiness.
# Does not write SPI or MCU. Does not configure or drive PE2.
# Does not increase DAC, headphone or AuxDevice gain.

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
PCMFILE=$LOGROOT/audio.pcm
PLAYERFILE=${ZCD_AUDIO_PLAYERFILE:-$LOGROOT/audio.player}
ASOUND=${ZCD_ASOUND_ROOT:-/proc/asound}
READY_MS=${ZCD_PLAY_READY_MS:-600}
SRC=0x49
DAC_HOLD=$VOL_START

mkdir -p "$LOGROOT"
: >> "$CMDLOG" 2>/dev/null || true

log() {
	echo "$*" >> "$CMDLOG"
	echo "$*" >> "$LOGROOT/menu.log"
}

stamp() {
	date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date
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

# Short pause for bounded PCM polls. Never used as proof of playback.
pcm_pause() {
	if command -v usleep >/dev/null 2>&1; then
		usleep 50000
	elif sleep 0.05 2>/dev/null; then
		:
	else
		sleep 1
	fi
}

# tinyplay without -D/-d uses card 0 device 0. Prefer that playback node.
pcm_status_path() {
	if [ -n "${ZCD_PCM_STATUS:-}" ]; then
		if [ -r "$ZCD_PCM_STATUS" ]; then
			echo "$ZCD_PCM_STATUS"
			return 0
		fi
		return 1
	fi
	if [ -r "$ASOUND/card0/pcm0p/sub0/status" ]; then
		echo "$ASOUND/card0/pcm0p/sub0/status"
		return 0
	fi
	for f in "$ASOUND"/card*/pcm*p/sub*/status; do
		if [ -r "$f" ]; then
			echo "$f"
			return 0
		fi
	done
	return 1
}

pcm_read_field() {
	_file=$1
	_key=$2
	if [ ! -r "$_file" ]; then
		return 1
	fi
	if grep -q '^closed' "$_file" 2>/dev/null; then
		if [ "$_key" = state ]; then
			echo closed
			return 0
		fi
		return 1
	fi
	if [ "$_key" = state ]; then
		_line=$(grep '^state:' "$_file" 2>/dev/null | head -n 1)
		_val=${_line#state:}
		_val=$(echo "$_val" | tr -d ' \t')
		[ -n "$_val" ] || return 1
		echo "$_val"
		return 0
	fi
	if [ "$_key" = hw_ptr ]; then
		_line=$(grep 'hw_ptr' "$_file" 2>/dev/null | head -n 1)
		_val=${_line#*:}
		_val=$(echo "$_val" | tr -d ' \t')
		[ -n "$_val" ] || return 1
		echo "$_val"
		return 0
	fi
	return 1
}

player_status() {
	_pid=${1:-}
	if [ -z "$_pid" ] && [ -f "$PLAYERFILE" ]; then
		_pid=$(cat "$PLAYERFILE" 2>/dev/null || true)
	fi
	if [ -z "$_pid" ]; then
		echo "player=unknown pid="
		return 0
	fi
	if kill -0 "$_pid" 2>/dev/null; then
		echo "player=alive pid=$_pid"
	else
		echo "player=exited pid=$_pid"
	fi
}

pcm_sample() {
	_tag=$1
	_path=$(pcm_status_path) || _path=
	_player=$(player_status "${2:-}")
	_ts=$(stamp)
	if [ -z "$_path" ]; then
		log "PCM $_tag time=$_ts status=UNAVAILABLE path=none $_player hw_ptr=unavailable limitation=pcm_status_unavailable"
		echo "UNAVAILABLE" > "$PCMFILE"
		return 0
	fi
	_state=$(pcm_read_field "$_path" state) || _state=UNREADABLE
	_hw=$(pcm_read_field "$_path" hw_ptr) || _hw=unavailable
	log "PCM $_tag time=$_ts path=$_path state=$_state hw_ptr=$_hw $_player"
	_prev=$(cat "$PCMFILE" 2>/dev/null || true)
	case "$_prev" in
	ACTIVE*|STALLED*|TIMEOUT*|FAILED*|UNAVAILABLE*|UNCONFIRMED*|HOST*)
		;;
	*)
		echo "$_state $_hw" > "$PCMFILE"
		;;
	esac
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
	_ts=$(stamp)
	log "SNAPSHOT $_tag time=$_ts"
	log "AUX $_tag init=$(cat "$INITFILE" 2>/dev/null || echo missing) vol=$(cat "$VOLFILE" 2>/dev/null || echo missing) mute=$(cat "$MUTEFILE" 2>/dev/null || echo missing)"
	pcm_sample "$_tag" "${ZCD_PLAYER_PID:-}"
	log "REGISTER $_tag DAC_DPC=$(reg_read 0x01C23C00) OM_DACA=$(reg_read 0x01C23C20) ADC_MIXER=$(reg_read 0x01C23C24)"
	log "MIXER $_tag Headphone Playback Volume=$(codec_get 'Headphone Playback Volume')"
	log "MIXER $_tag DAC Playback Volume=$(codec_get 'DAC Playback Volume')"
	log "MIXER $_tag Headphone Playback Switch=$(codec_get 'Headphone Playback Switch')"
	pe2_observe "$_tag" || log "PE2 $_tag observe-only read failed; PE2 left unchanged"
	_play=$(cat "$PCMFILE" 2>/dev/null || echo UNCONFIRMED)
	_class=UNCONFIRMED
	case "$_play" in
	ACTIVE*) _class=ACTIVE ;;
	STALLED*) _class=STALLED ;;
	TIMEOUT*) _class=TIMEOUT ;;
	FAILED*|PLAYER_EXIT*) _class=FAILED ;;
	UNAVAILABLE*) _class=UNAVAILABLE ;;
	esac
	if [ "$_tag" = during-sustained ]; then
		_path=$(pcm_status_path) || _path=
		_state=
		_hw=
		if [ -n "$_path" ]; then
			_state=$(pcm_read_field "$_path" state) || _state=
			_hw=$(pcm_read_field "$_path" hw_ptr) || _hw=
		fi
		_prevhw=$(echo "$_play" | awk '{print $2}')
		if [ "$_state" = RUNNING ] && [ -n "$_hw" ] && [ -n "$_prevhw" ] && [ "$_hw" -gt "$_prevhw" ] 2>/dev/null; then
			_class=ACTIVE
			echo "ACTIVE $_hw" > "$PCMFILE"
			log "PLAY SUSTAINED classification=ACTIVE hw_ptr=$_prevhw->$_hw"
		elif [ -z "$_path" ]; then
			_class=UNAVAILABLE
			log "PLAY SUSTAINED classification=UNAVAILABLE limitation=pcm_status_unavailable confirmed_active=0"
		else
			_class=UNCONFIRMED
			log "PLAY SUSTAINED classification=UNCONFIRMED state=${_state:-none} hw_ptr=${_hw:-unavailable} confirmed_active=0"
		fi
	elif [ "$_tag" = during-playback ]; then
		:
	else
		_class=RECORDED
	fi
	log "RESULT $_tag software_playback=recorded pcm_playback=$_class codec_config=recorded electrical_output=UNMEASURED cabin_audibility=SEPARATE"
}

invalidate_aux_init() {
	# A mute or a partial plan can change the four speaker attenuators.
	echo 0 > "$INITFILE"
}

protective_mute() {
	log "PROTECTIVE MUTE $1"
	_failed=0
	echo 1 > "$MUTEFILE" || _failed=1
	# Even a partial mute can leave the speaker channels attenuated.
	invalidate_aux_init || _failed=1
	log "AUX PLAN plan-mute reason=protective_mute_$1"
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
		log "SOFTWARE MUTE requested; cabin sound remains SEPARATE"
		# The next audible request must restore all channels before master-only updates.
		invalidate_aux_init || return 1
		log "AUX PLAN plan-mute reason=live_mute_or_volume_zero"
		aux_run plan-mute || return 1
		codec_set "Headphone Playback Switch" 0 0
		return $?
	fi
	log "VOLUME $_v STATUS UNMUTED source $SRC hp=$_v dac_hold=$DAC_HOLD aux=$_v"
	log "SOFTWARE UNMUTE requested; cabin sound remains SEPARATE"
	codec_set "Headphone Playback Volume" "$_v" || return 1
	codec_set "Headphone Playback Switch" 1 1 || return 1
	if [ "$(cat "$INITFILE" 2>/dev/null || echo 0)" = 1 ]; then
		log "AUX PLAN plan-vol-only reason=cached_init_valid"
		if ! aux_run plan-vol-only --vol "$_v"; then
			invalidate_aux_init || true
			return 1
		fi
	else
		log "AUX PLAN plan-vol reason=restore_speakers_and_master"
		# Do not keep a stale success flag across a partial restore.
		invalidate_aux_init || return 1
		if ! aux_run plan-vol --vol "$_v"; then
			invalidate_aux_init || true
			return 1
		fi
		echo 1 > "$INITFILE" || return 1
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

# Bounded readiness. Confirmed active playback requires a live player,
# PCM RUNNING, and an advancing hardware pointer. Process existence or a
# delay alone never classifies playback as active.
wait_playback_ready() {
	_pid=${1:-${ZCD_PLAYER_PID:-}}
	_limit_ms=$READY_MS
	_elapsed=0
	_step=50
	_first_hw=
	_saw_running=0
	_status_missing=0
	log "PLAY READY wait pid=${_pid:-none} bound_ms=$_limit_ms tinyplay_default=card0_device0"
	if [ -n "$_pid" ]; then
		echo "$_pid" > "$PLAYERFILE"
	fi
	while [ "$_elapsed" -le "$_limit_ms" ]; do
		_ts=$(stamp)
		if [ -n "$_pid" ] && ! kill -0 "$_pid" 2>/dev/null; then
			log "PLAY READY $_ts player=exited pid=$_pid classification=FAILED"
			echo "FAILED player_exited" > "$PCMFILE"
			return 1
		fi
		_path=$(pcm_status_path) || _path=
		if [ -z "$_path" ]; then
			_status_missing=1
			log "PCM wait time=$_ts status=UNAVAILABLE limitation=pcm_status_unavailable player=$(player_status "$_pid")"
			pcm_pause
			_elapsed=$((_elapsed + _step))
			continue
		fi
		_state=$(pcm_read_field "$_path" state) || _state=UNREADABLE
		_hw=$(pcm_read_field "$_path" hw_ptr) || _hw=
		log "PCM wait time=$_ts path=$_path state=$_state hw_ptr=${_hw:-unavailable} $(player_status "$_pid")"
		if [ "$_state" = RUNNING ]; then
			_saw_running=1
			if [ -z "$_hw" ]; then
				log "PLAY READY $_ts limitation=hw_ptr_unavailable classification=UNCONFIRMED"
			elif [ -z "$_first_hw" ]; then
				_first_hw=$_hw
			elif [ "$_hw" -gt "$_first_hw" ] 2>/dev/null; then
				if [ -n "$_pid" ] && ! kill -0 "$_pid" 2>/dev/null; then
					log "PLAY READY $_ts player=exited pid=$_pid classification=FAILED"
					echo "FAILED player_exited" > "$PCMFILE"
					return 1
				fi
				log "PLAY READY $_ts classification=ACTIVE state=RUNNING hw_ptr=$_first_hw->$_hw"
				echo "ACTIVE $_hw" > "$PCMFILE"
				return 0
			fi
		fi
		pcm_pause
		_elapsed=$((_elapsed + _step))
	done
	_ts=$(stamp)
	if [ "$_status_missing" = 1 ]; then
		log "PLAY READY $_ts classification=UNAVAILABLE limitation=pcm_status_unavailable confirmed_active=0"
		echo "UNAVAILABLE pcm_status" > "$PCMFILE"
		return 1
	fi
	if [ "$_saw_running" = 1 ] && [ -z "$_first_hw" ]; then
		log "PLAY READY $_ts classification=UNCONFIRMED limitation=hw_ptr_unavailable confirmed_active=0"
		echo "UNCONFIRMED hw_ptr" > "$PCMFILE"
		return 1
	fi
	if [ "$_saw_running" = 1 ]; then
		log "PLAY READY $_ts classification=STALLED hw_ptr=${_first_hw:-unavailable} confirmed_active=0"
		echo "STALLED ${_first_hw:-unavailable}" > "$PCMFILE"
		return 1
	fi
	log "PLAY READY $_ts classification=TIMEOUT confirmed_active=0"
	echo "TIMEOUT" > "$PCMFILE"
	return 1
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
		echo "HOST" > "$PCMFILE"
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
wait-ready)
	wait_playback_ready "${2:-}"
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
	echo "usage: zcd-audio-func.sh prepare|play|wait-ready|apply|mute|unmute|snapshot|stop|host-test" >&2
	exit 2
	;;
esac

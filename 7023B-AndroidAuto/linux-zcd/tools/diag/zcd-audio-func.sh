#!/bin/sh
# 0100 functional audio path.
# Protective mute during init, then unmuted playback at conservative volume.
# Digital DAC, analog headphone and AuxDevice volume stay separate.
# DAC Playback Volume is held at the conservative start value.
# In 0104 only AuxDevice follows the UI volume. Earlier packages couple
# headphone gain to it.
# MCU 0x83/0x84 stay unsent. A5 stays undriven. PE2 is observe-only.
# Playback snapshots wait for bounded ALSA PCM readiness.
# Does not write SPI or MCU. Does not configure or drive PE2.
# Consented diagnostic gain changes stay inside f_daconfm and a_fgain.
# Every step is restored to DAC mixer 20 and headphone volume 20.
# Production playback never raises those holds.

REV=${ZCD_AUDIO_REV:-ZCD7106-20261227-0100}
ROUTE=${ZCD_AUDIO_ROUTE:-dac}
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
# The suniv Speaker power-on event can sleep 700 ms before RUNNING.
# This is a polling budget, not a delay before sampling.
READY_MS=${ZCD_PLAY_READY_MS:-1200}
SRC=0x49
DAC_HOLD=$VOL_START

# The 0103 package only touches hardware with an exact live marker.
P0103=0
if [ -f /etc/zcd-0103 ]; then
	P0103=1
	if [ "$(cksum < /etc/zcd-live.conf 2>/dev/null)" != "$(printf 'ZCD_LIVE_PACKAGE=1\n' | cksum)" ] || [ "$HOST" = 1 ]; then
		echo "zcd-audio-func: 0103 live marker absent; no hardware write" >&2
		exit 3
	fi
	# The packaged image uses only the radio's own devices.
	unset ZCD_PCM_STATUS
	BOOTMNT=/usr/diag
	TONE=
	VOLFILE=$LOGROOT/audio.vol
	MUTEFILE=$LOGROOT/audio.mute
	INITFILE=$LOGROOT/audio.auxinit
	PLAYERFILE=$LOGROOT/audio.player
	ASOUND=/proc/asound
	READY_MS=1200
	VOL_START=20
	DAC_HOLD=20
	# Codec gain is fixed. UI volume changes only the AuxDevice master.
	HP_HOLD=20
	# Diagnostic analog steps stay off the production hold.
	HP_DIAG=20
	# Factory AuxDevice range is 0..39. Playback starts at 20 and only a
	# deliberate user change moves it higher.
	VOL_CEILING=39
	# Unmodified factory media source. Loudness is derived from it.
	SRC=0x49
	BAL=${ZCD_AUDIO_BAL:-15}
	FAD=${ZCD_AUDIO_FAD:-15}
	case "$BAL" in 0|15|30) ;; *) exit 2 ;; esac
	case "$FAD" in 0|15|30) ;; *) exit 2 ;; esac
fi

mkdir -p "$LOGROOT"
: >> "$CMDLOG" 2>/dev/null || true

# 0105 optional DAC comparison. Factory audio.drv clears DVOL when PLAY
# opens and its special setter writes multiples of four. This ladder
# walks toward that factory value while HPVOL and AuxDevice stay at 20.
# The step file exists from the first change until restoration is read back.
GAINFILE=$LOGROOT/audio.gain
if [ "$P0103" = 1 ] && [ -e "$GAINFILE" ]; then
	_step=$(cat "$GAINFILE" 2>/dev/null)
	case "${ZCD_AUDIO_TESTID:-none}:$_step" in
	f_daconfm:40|f_daconfm:32|f_daconfm:24|f_daconfm:16|f_daconfm:8|f_daconfm:0)
		DAC_HOLD=$(( 63 - _step )) ;;
	esac
	# Leftover diagnostic gain is restored by zcd-gain-recover.sh.
	# Production never reloads an elevated leftover step.
	if [ "${ZCD_AUDIO_TESTID:-none}" = a_fgain ] || [ "${ZCD_AUDIO_TESTID:-none}" = fat_speaker ]; then
		_fd=$(sed -n 's/^dvol=\([0-9][0-9]*\).*/\1/p' "$GAINFILE" 2>/dev/null)
		_fh=$(sed -n 's/.*hpvol=\([0-9][0-9]*\).*/\1/p' "$GAINFILE" 2>/dev/null)
		case "$_fd:$_fh" in
		40:20|36:20|32:20|28:20|24:20|20:20|16:20|12:20|8:20|4:20|0:20|\
		43:22|43:24|43:28|43:32|43:36|43:39|43:43|43:47|43:51|43:55|43:59)
			DAC_HOLD=$(( 63 - _fd ))
			HP_DIAG=$_fh
			;;
		esac
	fi
fi

log() {
	echo "$*" >> "$CMDLOG"
	[ "$P0103" = 1 ] || echo "$*" >> "$LOGROOT/menu.log"
}

# Read the digital attenuation field back from DAC_DPC.
check_dvol() {
	_rd=$(reg_read 0x01C23C00) || return 1
	case "$_rd" in 0x????????) ;; *) return 1 ;; esac
	[ $(( _rd >> 12 & 63 )) = "$1" ]
}

check_hpvol() {
	_rh=$(reg_read 0x01C23C20) || return 1
	case "$_rh" in 0x????????) ;; *) return 1 ;; esac
	[ $(( _rh & 63 )) = "$1" ]
}

hp_now() {
	_hpnow=$HP_HOLD
	if [ "${ZCD_AUDIO_TESTID:-none}" = a_fgain ] || [ "${ZCD_AUDIO_TESTID:-none}" = fat_speaker ]; then
		_hpnow=${HP_DIAG:-20}
	fi
}

# Return DVOL to 43 and HPVOL to 20, then prove both by readback.
# The caller has already applied the protective mute.
restore_gain_0105() {
	[ -e "$GAINFILE" ] || return 0
	DAC_HOLD=20
	HP_DIAG=20
	codec_set "DAC Playback Volume" 20 || return 1
	codec_set "Headphone Playback Volume" 20 || return 1
	check_dvol 43 || { log "GAIN restore FAILED DAC_DPC=${_rd:-unread}"; return 1; }
	check_hpvol 20 || { log "GAIN restore FAILED OM_DACA=${_rh:-unread}"; return 1; }
	rm -f "$GAINFILE" || return 1
	log "GAIN restored dvol=43 dac_ctl=20 hpvol=20"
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

tone_name() {
	if [ "${ZCD_AUDIO_TESTID:-}" = a_fgain ] || [ "${ZCD_AUDIO_TESTID:-}" = fat_speaker ] || [ "${ZCD_FGAIN_TONE:-0}" = 1 ]; then
		case "$ROUTE" in
		left) echo zcd-tone-left-2s.wav ;;
		right) echo zcd-tone-right-2s.wav ;;
		*) echo zcd-tone-fgain-2s.wav ;;
		esac
		return 0
	fi
	case "$ROUTE" in
	left) echo zcd-tone-left-2s.wav ;;
	right) echo zcd-tone-right-2s.wav ;;
	*) echo zcd-tone-2s.wav ;;
	esac
}

if [ -z "$TONE" ]; then
	_tone_name=$(tone_name)
	if [ -f "/usr/share/sounds/$_tone_name" ]; then
		TONE=/usr/share/sounds/$_tone_name
	elif [ -f "$BOOTMNT/$_tone_name" ]; then
		TONE=$BOOTMNT/$_tone_name
	elif [ -f "/src/rootfs-overlay/usr/share/sounds/$_tone_name" ]; then
		TONE=/src/rootfs-overlay/usr/share/sounds/$_tone_name
	elif [ -f /usr/share/sounds/zcd-tone-2s.wav ]; then
		TONE=/usr/share/sounds/zcd-tone-2s.wav
	elif [ -f "$BOOTMNT/zcd-tone-2s.wav" ]; then
		TONE=$BOOTMNT/zcd-tone-2s.wav
	fi
fi

aux_bin() {
	find_bin aux /usr/diag/zcd-aux.bin /usr/diag/zcd-aux \
		/src/tools/audio/zcd-aux "${0%/*}/../audio/zcd-aux"
}

aux_run() {
	log "COMMAND zcd-aux $*"
	if [ "$HOST" = 1 ]; then
		log "COMMAND host-test aux $*"
		log "AUX RESULT host-test $*"
		return 0
	fi
	_aux=$(aux_bin) || {
		log "COMMAND zcd-aux missing"
		return 1
	}
	if [ "$P0103" = 1 ]; then
		_out=$(ZCD_AUX_EXECUTE=1 "$_aux" "$@" --execute 2>&1)
		_rc=$?
		printf '%s\n' "$_out" >> "$CMDLOG"
		_want=$(printf '%s\n' "$_out" | grep -c '^  i2c ')
		_got=$(printf '%s\n' "$_out" | grep -c '^ack i2c ')
		if [ "$_want" -eq 0 ] || [ "$_want" != "$_got" ]; then
			_rc=1
		fi
	else
		ZCD_AUX_EXECUTE=1 "$_aux" "$@" --execute >> "$CMDLOG" 2>&1
		_rc=$?
	fi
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

# One procfs read per observation. Avoid combining fields from different
# PCM states and avoid a dozen grep/head/tr processes per short poll.
pcm_observe() {
	_state=UNREADABLE
	_hw=
	_owner=
	[ -r "$1" ] || return 0
	while read -r _field _sep _value; do
		case "$_field" in
		closed) _state=closed; break ;;
		state:) _state=$_sep ;;
		hw_ptr) _hw=$_value ;;
		hw_ptr:) _hw=$_sep ;;
		owner_pid) _owner=$_value ;;
		owner_pid:) _owner=$_sep ;;
		esac
	done < "$1"
	case "$_hw" in *[!0-9]*) _hw= ;; esac
	case "$_owner" in *[!0-9]*) _owner= ;; esac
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
	_path=$(pcm_status_path) || _path=
	pcm_observe "$_path"
	log "PCM $1 time=$(stamp) path=${_path:-none} state=$_state hw_ptr=${_hw:-unavailable} owner=${_owner:-unknown} $(player_status "${2:-}")"
}

# Classify only the interval bracketing the register reads. The earlier
# wait-ready result remains separate and cannot certify a later snapshot.
pcm_interval() {
	_class=UNCONFIRMED
	_id=${ZCD_PLAYER_PID:-}
	if [ -z "$_path" ]; then
		_class=UNAVAILABLE
	elif [ -n "$_id" ] && ! kill -0 "$_id" 2>/dev/null; then
		_class=FAILED
	elif [ -n "$_id" ] && [ "$_begin_state" = RUNNING ] && [ "$_state" = RUNNING ] &&
	     [ "${_begin_owner:-$_id}" = "$_id" ] && [ "${_owner:-$_id}" = "$_id" ] &&
	     [ -n "$_begin_hw" ] && [ -n "$_hw" ] && [ "$_hw" -gt "$_begin_hw" ] 2>/dev/null; then
		_class=ACTIVE
	fi
	log "PCM INTERVAL $_tag classification=$_class state=$_begin_state->$_state hw_ptr=${_begin_hw:-unknown}->${_hw:-unknown} owner=${_begin_owner:-unknown}->${_owner:-unknown} pid=${_id:-unknown}"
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

# Decode the three allowed codec registers. This is a software field read,
# not an electrical measurement and not a cabin result.
decode_codec() {
	_tag=$1
	_dpc=$2
	_om=$3
	case "$_dpc" in
	0x*|0X*) ;;
	*) log "FIELDS $_tag unread"; return 0 ;;
	esac
	case "$_om" in
	0x*|0X*) ;;
	*) log "FIELDS $_tag unread"; return 0 ;;
	esac
	_dpcn=$((_dpc))
	_omn=$((_om))
	log "FIELDS $_tag dvol=$(( (_dpcn >> 12) & 63 )) dac_en=$(( (_dpcn >> 31) & 1 )) hpvol=$(( _omn & 63 )) hppa=$(( (_omn >> 15) & 1 )) compten=$(( (_omn >> 21) & 1 )) hpcom=$(( (_omn >> 22) & 3 )) lhpis=$(( (_omn >> 24) & 1 )) rhpis=$(( (_omn >> 25) & 1 )) lmute=$(( (_omn >> 26) & 1 )) rmute=$(( (_omn >> 27) & 1 )) ldac=$(( (_omn >> 30) & 1 )) rdac=$(( (_omn >> 31) & 1 ))"
}

mcu_observe() {
	_tag=$1
	_mcu=$LOGROOT/mcu-svc.log
	if [ "${P0103:-0}" = 1 ]; then
		log "MCU $_tag observe-only $(tr '\n' ' ' < "$LOGROOT/mcu-state" 2>/dev/null)"
	elif [ -f "$_mcu" ]; then
		_bytes=$(wc -c < "$_mcu" | tr -d ' ')
		_frames=$(grep -c 'cmd=0x' "$_mcu" 2>/dev/null || true)
		_raw_bytes=unknown
		if [ -r "$LOGROOT/mcu-svc-rx.bin" ]; then
			_raw_bytes=$(wc -c < "$LOGROOT/mcu-svc-rx.bin" | tr -d ' ')
		fi
		log "MCU $_tag observe-only log_bytes=${_bytes:-0} rx_bytes=${_raw_bytes} frames=${_frames:-0} transmit=gated"
	else
		log "MCU $_tag observe-only log=missing transmit=gated"
	fi
}

snapshot_audio() {
	_tag=$1
	_ts=$(stamp)
	log "SNAPSHOT $_tag time=$_ts"
	log "AUX $_tag init=$(cat "$INITFILE" 2>/dev/null || echo missing) vol=$(cat "$VOLFILE" 2>/dev/null || echo missing) mute=$(cat "$MUTEFILE" 2>/dev/null || echo missing)"
	pcm_sample "$_tag" "${ZCD_PLAYER_PID:-}"
	_begin_state=$_state _begin_hw=$_hw _begin_owner=$_owner
	_dpc=$(reg_read 0x01C23C00)
	_om=$(reg_read 0x01C23C20)
	_adc=$(reg_read 0x01C23C24)
	log "REGISTER $_tag DAC_DPC=$_dpc OM_DACA=$_om ADC_MIXER=$_adc"
	_class=RECORDED
	case "$_tag" in
	during-playback|during-sustained)
		pcm_observe "$_path"
		pcm_interval
		;;
	esac
	decode_codec "$_tag" "$_dpc" "$_om"
	log "MIXER $_tag Headphone Playback Volume=$(codec_get 'Headphone Playback Volume')"
	log "MIXER $_tag DAC Playback Volume=$(codec_get 'DAC Playback Volume')"
	log "MIXER $_tag Headphone Playback Switch=$(codec_get 'Headphone Playback Switch')"
	log "MIXER $_tag Headphone Source Playback Route=$(codec_get 'Headphone Source Playback Route')"
	pe2_observe "$_tag" || log "PE2 $_tag observe-only read failed; PE2 left unchanged"
	mcu_observe "$_tag"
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
	hp_now
	if [ "$P0103" = 1 ] && { [ "$DAC_HOLD" != 20 ] || [ "$_hpnow" != 20 ]; }; then
		log "GAIN comparison dvol=$((63 - DAC_HOLD)) dac_ctl=$DAC_HOLD hpvol=$_hpnow aux=$VOL_START"
		codec_set "DAC Playback Volume" "$DAC_HOLD" || return 1
		codec_set "Headphone Playback Volume" "$_hpnow" || return 1
		check_dvol $((63 - DAC_HOLD)) || { log "GAIN readback FAILED DAC_DPC=${_rd:-unread}"; return 1; }
		check_hpvol "$_hpnow" || { log "GAIN readback FAILED OM_DACA=${_rh:-unread}"; return 1; }
		return 0
	fi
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
	log "VOLUME requested=$_v applied_pending hp=$_v dac_hold=$DAC_HOLD aux=$_v"
	log "VOLUME $_v STATUS UNMUTED source $SRC hp=$_v dac_hold=$DAC_HOLD aux=$_v"
	log "VOLUME stages dac_hold=$DAC_HOLD headphone=$_v auxdevice=$_v; applied values are read back after the write"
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
	log "VOLUME applied hp=$(codec_get 'Headphone Playback Volume') dac=$(codec_get 'DAC Playback Volume') aux_requested=$_v"
	apply_processor || return 1
}

apply_processor() {
	# Factory-verified AuxDevice stages that 0099 did not apply.
	# ioctl 9 saved-flag-0 media modifier is 0x4D. Balance and fade use
	# the recovered speaker-group helper. Physical speaker labels stay unverified.
	case "$ROUTE" in
	mod9)
		log "AUX PLAN plan-mod reason=factory_ioctl9_saved_flag0 src=0x49 loudness=0"
		aux_run plan-mod --src 0x49 --loudness 0 || return 1
		;;
	bal0)
		log "AUX PLAN plan-speakers reason=factory_balance_0 fade_15"
		aux_run plan-speakers --bal 0 --fad 15 || return 1
		;;
	bal30)
		log "AUX PLAN plan-speakers reason=factory_balance_30 fade_15"
		aux_run plan-speakers --bal 30 --fad 15 || return 1
		;;
	fad0)
		log "AUX PLAN plan-speakers reason=factory_balance_15 fade_0"
		aux_run plan-speakers --bal 15 --fad 0 || return 1
		;;
	fad30)
		log "AUX PLAN plan-speakers reason=factory_balance_15 fade_30"
		aux_run plan-speakers --bal 15 --fad 30 || return 1
		;;
	esac
	return 0
}

# Gain experiments stay disabled. Ordinary tests keep the existing ceiling.
refuse_gain_experiment() {
	if [ "${ZCD_GAIN_EXPERIMENT:-0}" != 0 ]; then
		log "GAIN experiment refused; separate approval required; gain unchanged"
		return 1
	fi
	log "GAIN experiment disabled; DAC hold $DAC_HOLD; UI ceiling 30"
	return 0
}

# 0096 captured only one RUNNING poll. Record gain fields at the first
# RUNNING observation. A later close is a missed window, not proof that
# playback never started. Register reads stay read-only.
first_pcm_gain() {
	_tag=first-running
	_begin_state=$_state
	_begin_hw=$_hw
	_begin_owner=$_owner
	_dpc=$(reg_read 0x01C23C00) || _dpc=unread
	_om=$(reg_read 0x01C23C20) || _om=unread
	pcm_observe "$_path"
	_class=CAPTURED
	_id=${ZCD_PLAYER_PID:-}
	if [ -n "$_id" ] && ! kill -0 "$_id" 2>/dev/null; then
		_class=MISSED
	elif [ "$_state" = closed ] || [ "$_begin_state" != RUNNING ]; then
		_class=MISSED
	elif [ "$_state" = XRUN ]; then
		_class=XRUN
	elif [ -n "$_owner" ] && [ "$_owner" != "${_id:-$_pid}" ]; then
		# Also discard this sample as a baseline for the outer ready loop.
		_state=OTHER_PLAYER
		_class=UNCONFIRMED
	elif [ "$_state" = RUNNING ] && [ -n "$_begin_hw" ] && [ -n "$_hw" ] &&
	     [ "$_hw" -gt "$_begin_hw" ] 2>/dev/null; then
		_class=ACTIVE
	elif [ "$_state" = RUNNING ] && [ -n "$_begin_hw" ] && [ "$_hw" = "$_begin_hw" ]; then
		_class=STALLED
	fi
	log "REGISTER $_tag DAC_DPC=$_dpc OM_DACA=$_om pcm_playback=$_class hw_ptr=${_begin_hw:-unknown}->${_hw:-unknown}"
	decode_codec "$_tag" "$_dpc" "$_om"
	log "PCM INTERVAL first-running classification=$_class state=$_begin_state->$_state hw_ptr=${_begin_hw:-unknown}->${_hw:-unknown} owner=${_begin_owner:-unknown}->${_owner:-unknown} pid=${_id:-unknown}"
}

# Require the actual stereo path while PCM is running. DAPM can change
# power and mux fields on stream start. Do not infer this from I2C ACKs.
check_mixer_sample() {
	case "$1" in
	f_daconfm) _want_mix=0xFF068600 ;;
	a_mixer) _want_mix=0xFF028200 ;;
	a_fgain)
		case "$ROUTE" in
		mixer) _want_mix=0xFF028200 ;;
		fm-dac) _want_mix=0xFF068600 ;;
		*) return 0 ;;
		esac
		;;
	*) return 0 ;;
	esac
	for _sample in "$2" "$3"; do
		case "$_sample" in 0x????????|0X????????) ;; *) return 1 ;; esac
		case "${_sample#??}" in *[!a-fA-F0-9]*) return 1 ;; esac
	done
	# DAC_EN, both DACs, mixer power, HP switches, HP muxes, HPPA
	# and both 5-bit source masks. Gain and common-mode are independent.
	[ $(( $2 >> 31 & 1 )) = 1 ] &&
		[ $(( ($3 ^ _want_mix) & 0xFF1F9F00 )) = 0 ]
}

# Every 0105 playback run checks its own route and the held codec gain.
# The direct route expects both DACs, both HP switches, the DAC mux on
# both sides and HPPA, as sampled during 0103R2 playback.
check_running_sample() {
	case "$1" in
	f_daconfm|a_mixer) check_mixer_sample "$@" || return 1 ;;
	a_fgain)
		case "$ROUTE" in
		mixer|fm-dac) check_mixer_sample "$@" || return 1 ;;
		*)
			for _sample in "$2" "$3"; do
				case "$_sample" in 0x????????|0X????????) ;; *) return 1 ;; esac
				case "${_sample#??}" in *[!a-fA-F0-9]*) return 1 ;; esac
			done
			[ $(( $2 >> 31 & 1 )) = 1 ] &&
				[ $(( ($3 ^ 0xCC008000) & 0xCF008000 )) = 0 ] || return 1
			;;
		esac
		;;
	*)
		for _sample in "$2" "$3"; do
			case "$_sample" in 0x????????|0X????????) ;; *) return 1 ;; esac
			case "${_sample#??}" in *[!a-fA-F0-9]*) return 1 ;; esac
		done
		[ $(( $2 >> 31 & 1 )) = 1 ] &&
			[ $(( ($3 ^ 0xCC008000) & 0xCF008000 )) = 0 ] || return 1
		;;
	esac
	_dvol=$(( $2 >> 12 & 63 ))
	_hpvol=$(( $3 & 63 ))
	_hpwant=$HP_HOLD
	{ [ "${ZCD_AUDIO_TESTID:-none}" = a_fgain ] || [ "${ZCD_AUDIO_TESTID:-none}" = fat_speaker ]; } && _hpwant=${HP_DIAG:-20}
	[ "$_dvol" = $(( 63 - DAC_HOLD )) ] && [ "$_hpvol" = "$_hpwant" ]
}

apply_fm_analog() {
	# Used only for the FM + DAC experiment. FM-only uses its own helper.
	log "factory FM analog restore for DAC mix"
	if [ "$HOST" = 1 ]; then
		log "REGISTER host-test FM plus DAC selectors 0x00060600"
		return 0
	fi
	_cur=$(reg_read 0x01C23C20) || return 1
	case "$_cur" in
	0x*|0X*) ;;
	*) return 1 ;;
	esac
	_val=$(printf '%d' "$_cur") || return 1
	_val=$((_val & ~0x1f00))
	_val=$((_val & ~0x1f0000))
	# FMIN (bit 2) plus same-side DAC (bit 1) in EACH mixer.
	# Restoring just 4 here would clear both DAC switches set by tinymix.
	_val=$((_val | (6 << 8) | (6 << 16)))
	_val=$((_val | 0x01000000 | 0x02000000 | 0x04000000 | 0x08000000))
	_val=$((_val | 0x10000000 | 0x20000000 | 0x00008000))
	_hex=$(printf '0x%08X' "$_val")
	log "factory FM analog target OM_DACA=$_hex"
	_reg=$(find_bin reg /usr/diag/zcd-reg) || return 1
	_rb=$("$_reg" write 0x01C23C20 "$_hex" 2>> "$CMDLOG") || return 1
	log "REGISTER readback OM_DACA=$_rb"
	[ "$_rb" = "$_hex" ]
}

# FM-only analog: FMIN in each mixer, DAC switches left off.
apply_fm_only_analog() {
	log "factory FM analog restore without Linux DAC"
	if [ "$HOST" = 1 ]; then
		log "REGISTER host-test FM-only selectors 0x00040400"
		return 0
	fi
	_cur=$(reg_read 0x01C23C20) || return 1
	case "$_cur" in
	0x*|0X*) ;;
	*) return 1 ;;
	esac
	_val=$(printf '%d' "$_cur") || return 1
	_val=$((_val & ~0x1f00))
	_val=$((_val & ~0x1f0000))
	_val=$((_val | (4 << 8) | (4 << 16)))
	_val=$((_val | 0x01000000 | 0x02000000 | 0x04000000 | 0x08000000))
	_val=$((_val | 0x10000000 | 0x20000000 | 0x00008000))
	_hex=$(printf '0x%08X' "$_val")
	log "factory FM-only analog target OM_DACA=$_hex"
	_reg=$(find_bin reg /usr/diag/zcd-reg) || return 1
	_rb=$("$_reg" write 0x01C23C20 "$_hex" 2>> "$CMDLOG") || return 1
	log "REGISTER readback OM_DACA=$_rb"
	[ "$_rb" = "$_hex" ]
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

select_dac_mux() {
	if [ "$P0103" = 1 ]; then
		# Both mux items, as for the mixer route.
		codec_set "Headphone Source Playback Route" 0 0
	else
		codec_set "Headphone Source Playback Route" DAC
	fi
}

apply_route() {
	# Verified suniv paths only. Both reach the same HP pins.
	# Mixer is the alternate codec mux. DAC is the factory play-start mux.
	case "$ROUTE" in
	mixer)
		log "ROUTE mixer Headphone Source Playback Route Mixer"
		codec_set "Left Mixer Left DAC Playback Switch" 1 || return 1
		codec_set "Left Mixer Right DAC Playback Switch" 0 || return 1
		codec_set "Right Mixer Right DAC Playback Switch" 1 || return 1
		codec_set "Right Mixer Left DAC Playback Switch" 0 || return 1
		codec_set "Left Mixer FM In Playback Switch" 0 || return 1
		codec_set "Right Mixer FM In Playback Switch" 0 || return 1
		codec_set "Left Mixer Line In Playback Switch" 0 || return 1
		codec_set "Right Mixer Line In Playback Switch" 0 || return 1
		# The TinyALSA string setter initializes item[0] only.
		codec_set "Headphone Source Playback Route" 1 1 || return 1
		;;
	left|right|dac|mod9|bal0|bal30|fad0|fad30|*)
		log "ROUTE ${ROUTE} Headphone Source Playback Route DAC"
		select_dac_mux || return 1
		codec_set "Left Mixer Left DAC Playback Switch" 0 || return 1
		codec_set "Right Mixer Right DAC Playback Switch" 0 || return 1
		;;
	esac
}

restore_route() {
	log "ROUTE restore Headphone Source Playback Route DAC"
	select_dac_mux || return 1
	codec_set "Left Mixer Left DAC Playback Switch" 0 || return 1
	codec_set "Right Mixer Right DAC Playback Switch" 0 || return 1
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
	_probed=0
	_status_missing=0
	log "PLAY READY wait pid=${_pid:-none} bound_ms=$_limit_ms player=zcd-play card0_device0"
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
		pcm_observe "$_path"
		if [ -n "$_owner" ] && [ "$_owner" != "$_pid" ]; then
			log "PCM wait owner_mismatch owner=$_owner pid=$_pid"
			_state=OTHER_PLAYER
		fi
		if [ "${ZCD_FIRST_PCM:-0}" = 1 ] && [ "$_probed" = 0 ] &&
		   [ "$_state" = RUNNING ] && [ -n "$_pid" ]; then
			_probed=1
			_saw_running=1
			first_pcm_gain
			if [ "$P0103" = 1 ]; then
				_kind=${ZCD_AUDIO_TESTID:-none}
				# The isolation test also plays the direct media route.
				[ "$_kind" = f_daconfm ] && [ "$ROUTE" = dac ] && _kind=direct
				if [ "$_kind" = direct ] && [ "$DAC_HOLD" != 20 ]; then
					_kind=refused
					_dpc=refused
				fi
				if ! check_running_sample "$_kind" "$_dpc" "$_om"; then
					log "MIXER UNVERIFIED test=${ZCD_AUDIO_TESTID:-none} DAC_DPC=$_dpc OM_DACA=$_om pcm_playback=$_class"
					echo "FAILED mixer_unverified" > "$PCMFILE"
					return 1
				fi
				log "MIXER VERIFIED test=${ZCD_AUDIO_TESTID:-none} DAC_DPC=$_dpc OM_DACA=$_om dvol=$_dvol hpvol=$_hpvol"
			fi
			if [ "$_class" = ACTIVE ]; then
				log "PLAY READY $_ts classification=ACTIVE state=RUNNING hw_ptr=$_begin_hw->$_hw"
				echo "ACTIVE $_hw" > "$PCMFILE"
				return 0
			fi
			log "PLAY READY $_ts first-running classification=$_class confirmed_active=0"
		fi
		[ "$_state" = RUNNING ] || _first_hw=
		log "PCM wait time=$_ts path=$_path state=$_state hw_ptr=${_hw:-unavailable} $(player_status "$_pid")"
		if [ "$_state" = RUNNING ] && [ -n "$_pid" ]; then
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
	log "EVIDENCE test=${ZCD_AUDIO_TESTID:-A0100-DAC2S} route=$ROUTE intended_mcu=none actual_tx=none pe2=observe-only a5=undriven gain=unchanged"
	log "FACTORY MCU 0x83 mute and 0x84 unmute remain unsent"
	log "A5 not driven"
	log "PE2 observe-only; mux, pull and data are not written"
	refuse_gain_experiment || return 1
	log "GAIN stages separate: DAC hold, headphone UI, AuxDevice UI"
	log "TONE two seconds 96000 frames; live controls exist only during that playback"
	[ "$HOST" = 1 ] || [ -f "$TONE" ] || return 1
	echo "$VOL_START" > "$VOLFILE" || return 1
	echo 0 > "$INITFILE" || return 1
	snapshot_audio before-prepare
	protective_mute init || return 1
	select_dac_mux || return 1
	apply_codec_analog || return 1
	apply_route || return 1
	log "ROUTE selected $ROUTE tone=$(tone_name)"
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
	restore_route || true
	snapshot_audio after-shutdown
	log "AUDIO FUNCTIONAL playback stopped"
}

# 0103: codec preparation leaves AuxDevice muted. The final factory media
# plan follows, then the requested speakers and master volume.
prepare_codec_0103() {
	refuse_gain_experiment || return 1
	[ -f "$TONE" ] || return 1
	log "EVIDENCE test=${ZCD_AUDIO_TESTID:-0103} route=$ROUTE bal=$BAL fad=$FAD"
	echo "$VOL_START" > "$VOLFILE" || return 1
	snapshot_audio before-prepare
	protective_mute init || return 1
	restore_gain_0105 || return 1
	select_dac_mux || return 1
	apply_codec_analog || return 1
	apply_route || return 1
	hold_dac || return 1
	hp_now
	codec_set "Headphone Playback Volume" "$_hpnow" || return 1
	codec_set "Headphone Playback Switch" 1 1 || return 1
	log "CODEC PREPARED aux=muted"
}

# Accept a factory AuxDevice volume 0..39 within the diagnostic ceiling.
aux_volume_0104() {
	_v=$(cat "$VOLFILE") || return 1
	case "$_v" in
	[0-9]|[1-3][0-9]) ;;
	*) log "VOLUME refused '$_v' outside factory range 0..39"; return 1 ;;
	esac
	if [ "$_v" -gt "$VOL_CEILING" ]; then
		log "VOLUME refused $_v above diagnostic ceiling $VOL_CEILING"
		return 1
	fi
	return 0
}

restore_aux_0103() {
	aux_volume_0104 || return 1
	[ "$_v" -gt 0 ] || return 1
	invalidate_aux_init || return 1
	log "AUX PLAN plan-aux src=0x41"
	aux_run plan-aux --vol "$_v" || return 1
	log "AUX PLAN plan-speakers bal=$BAL fad=$FAD"
	aux_run plan-speakers --bal "$BAL" --fad "$FAD" || return 1
	log "AUX PLAN plan-vol-only vol=$_v"
	aux_run plan-vol-only --vol "$_v" || return 1
	hp_now
	codec_set "Headphone Playback Volume" "$_hpnow" || return 1
	codec_set "Headphone Playback Switch" 1 1 || return 1
	echo 0 > "$MUTEFILE" || return 1
	echo 1 > "$INITFILE" || return 1
	log "AUX RESTORED final_src=0x41 bal=$BAL fad=$FAD vol=$_v"
}

restore_media_0103() {
	aux_volume_0104 || return 1
	[ "$_v" -gt 0 ] || return 1
	invalidate_aux_init || return 1
	log "AUX PLAN plan-media-factory src=0x49 then 0x4D"
	aux_run plan-media-factory --vol "$_v" || return 1
	log "AUX PLAN plan-speakers bal=$BAL fad=$FAD"
	aux_run plan-speakers --bal "$BAL" --fad "$FAD" || return 1
	log "AUX PLAN plan-vol-only vol=$_v"
	aux_run plan-vol-only --vol "$_v" || return 1
	hp_now
	codec_set "Headphone Playback Volume" "$_hpnow" || return 1
	codec_set "Headphone Playback Switch" 1 1 || return 1
	echo 0 > "$MUTEFILE" || return 1
	echo 1 > "$INITFILE" || return 1
	log "MEDIA RESTORED final_src=0x4D bal=$BAL fad=$FAD vol=$_v base_src=$SRC"
}

# Keep the heard FM mixer and AuxDevice source, then add the Linux DAC
# into that mixer. This does not copy FM analog onto the media route.
prepare_fm_dac_0104() {
	refuse_gain_experiment || return 1
	[ -f "$TONE" ] || return 1
	log "EVIDENCE test=${ZCD_AUDIO_TESTID:-0104} route=fm-dac bal=$BAL fad=$FAD"
	echo "$VOL_START" > "$VOLFILE" || return 1
	snapshot_audio before-prepare
	protective_mute init || return 1
	restore_gain_0105 || return 1
	if [ -n "${1:-}" ]; then
		[ "${ZCD_GAIN_CONSENT:-0}" = 1 ] && [ "${ZCD_AUDIO_TESTID:-none}" = f_daconfm ] || return 1
		case "$1" in 40|32|24|16|8|0) ;; *) return 1 ;; esac
		echo "$1" > "$GAINFILE" || return 1
		DAC_HOLD=$(( 63 - $1 ))
	fi
	codec_set "Headphone Source Playback Route" 1 1 || return 1
	codec_set "Left Mixer FM In Playback Switch" 1 || return 1
	codec_set "Right Mixer FM In Playback Switch" 1 || return 1
	codec_set "Left Mixer Left DAC Playback Switch" 1 || return 1
	codec_set "Right Mixer Right DAC Playback Switch" 1 || return 1
	codec_set "FM In Playback Volume" 4 || return 1
	apply_fm_analog || return 1
	hold_dac || return 1
	hp_now
	codec_set "Headphone Playback Volume" "$_hpnow" || return 1
	codec_set "Headphone Playback Switch" 1 1 || return 1
	apply_fm_analog || return 1
	log "CODEC PREPARED fm-dac aux=muted"
}

restore_fm_dac_0104() {
	aux_volume_0104 || return 1
	[ "$_v" -gt 0 ] || return 1
	invalidate_aux_init || return 1
	log "AUX PLAN plan-fm-factory src=0x42 then 0x46"
	aux_run plan-fm-factory --vol "$_v" || return 1
	log "AUX PLAN plan-speakers bal=$BAL fad=$FAD"
	aux_run plan-speakers --bal "$BAL" --fad "$FAD" || return 1
	log "AUX PLAN plan-vol-only vol=$_v"
	aux_run plan-vol-only --vol "$_v" || return 1
	hp_now
	codec_set "Headphone Playback Volume" "$_hpnow" || return 1
	codec_set "Headphone Playback Switch" 1 1 || return 1
	apply_fm_analog || return 1
	echo 0 > "$MUTEFILE" || return 1
	echo 1 > "$INITFILE" || return 1
	log "FM DAC MIX RESTORED final_src=0x46 bal=$BAL fad=$FAD vol=$_v base_src=0x42"
}

prepare_fm_only_0109() {
	refuse_gain_experiment || return 1
	log "EVIDENCE test=${ZCD_AUDIO_TESTID:-0109} route=fm bal=$BAL fad=$FAD pcm=none"
	echo "$VOL_START" > "$VOLFILE" || return 1
	snapshot_audio before-prepare
	protective_mute init || return 1
	restore_gain_0105 || return 1
	codec_set "Headphone Source Playback Route" 1 1 || return 1
	codec_set "Left Mixer FM In Playback Switch" 1 || return 1
	codec_set "Right Mixer FM In Playback Switch" 1 || return 1
	codec_set "Left Mixer Left DAC Playback Switch" 0 || return 1
	codec_set "Right Mixer Right DAC Playback Switch" 0 || return 1
	codec_set "FM In Playback Volume" 4 || return 1
	apply_fm_only_analog || return 1
	hold_dac || return 1
	hp_now
	codec_set "Headphone Playback Volume" "$_hpnow" || return 1
	codec_set "Headphone Playback Switch" 1 1 || return 1
	apply_fm_only_analog || return 1
	log "CODEC PREPARED fm-only aux=muted"
}

restore_fm_only_0109() {
	aux_volume_0104 || return 1
	[ "$_v" -gt 0 ] || return 1
	invalidate_aux_init || return 1
	log "AUX PLAN plan-fm-factory src=0x42 then 0x46"
	aux_run plan-fm-factory --vol "$_v" || return 1
	log "AUX PLAN plan-speakers bal=$BAL fad=$FAD"
	aux_run plan-speakers --bal "$BAL" --fad "$FAD" || return 1
	log "AUX PLAN plan-vol-only vol=$_v"
	aux_run plan-vol-only --vol "$_v" || return 1
	hp_now
	codec_set "Headphone Playback Volume" "$_hpnow" || return 1
	codec_set "Headphone Playback Switch" 1 1 || return 1
	apply_fm_only_analog || return 1
	echo 0 > "$MUTEFILE" || return 1
	echo 1 > "$INITFILE" || return 1
	log "FM ONLY RESTORED final_src=0x46 bal=$BAL fad=$FAD vol=$_v base_src=0x42 pcm=none"
}

fat_snapshot() {
	_tag=${1:-manual}
	snapshot_audio "fat-$_tag"
	log "MIXER fat-$_tag Left Mixer FM In Playback Switch=$(codec_get 'Left Mixer FM In Playback Switch')"
	log "MIXER fat-$_tag Right Mixer FM In Playback Switch=$(codec_get 'Right Mixer FM In Playback Switch')"
	log "MIXER fat-$_tag Left Mixer Left DAC Playback Switch=$(codec_get 'Left Mixer Left DAC Playback Switch')"
	log "MIXER fat-$_tag Right Mixer Right DAC Playback Switch=$(codec_get 'Right Mixer Right DAC Playback Switch')"
	log "MIXER fat-$_tag FM In Playback Volume=$(codec_get 'FM In Playback Volume')"
}

apply_0103() {
	aux_volume_0104 || return 1
	if [ "$(cat "$MUTEFILE")" != 0 ] || [ "$_v" = 0 ]; then
		invalidate_aux_init || return 1
		aux_run plan-mute || return 1
		codec_set "Headphone Playback Switch" 0 0
		return $?
	fi
	if [ "$(cat "$INITFILE" 2>/dev/null)" != 1 ]; then
		restore_media_0103
		return $?
	fi
	aux_run plan-vol-only --vol "$_v" || return 1
	log "VOLUME applied aux=$_v hp_hold=$HP_HOLD dac_hold=$DAC_HOLD final_src=0x4D bal=$BAL fad=$FAD preserved"
}

# Production must not resume with leftover elevated diagnostic gain.
if [ "${P0103:-0}" = 1 ] && [ -e "$GAINFILE" ] && [ "${ZCD_AUDIO_TESTID:-none}" != a_fgain ] &&
   [ "${ZCD_AUDIO_TESTID:-none}" != f_daconfm ]; then
	restore_gain_0105 || {
		log "GAIN leftover restore FAILED"
		exit 1
	}
fi

if [ "${P0103:-0}" = 1 ]; then
	_mode=${1:-}
	case "$_mode" in
	prepare|prepare-codec)
		prepare_codec_0103 || { protective_mute failure; exit 1; }
		exit 0
		;;
	restore-media)
		[ ! -e "$GAINFILE" ] || { protective_mute failure; exit 1; }
		restore_media_0103 || { protective_mute failure; exit 1; }
		exit 0
		;;
	prepare-fm-dac)
		prepare_fm_dac_0104 || { protective_mute failure; exit 1; }
		restore_fm_dac_0104 || { protective_mute failure; exit 1; }
		exit 0
		;;
	gain-fm-dac)
		case "${2:-}" in 40|32|24|16|8|0) ;; *) exit 2 ;; esac
		if ! prepare_fm_dac_0104 "$2" || ! restore_fm_dac_0104; then
			protective_mute failure && restore_gain_0105
			exit 1
		fi
		exit 0
		;;
	fat-apply)
		[ "${ZCD_FAT_SPEAKER:-0}" = 1 ] || exit 2
		ZCD_AUDIO_TESTID=fat_speaker
		echo 20 > "$VOLFILE" || exit 1
		VOL_START=20
		case "${2:-}" in
		A)
			ROUTE=dac
			restore_gain_0105 || exit 1
			prepare_codec_0103 || { protective_mute failure; exit 1; }
			restore_media_0103 || { protective_mute failure; exit 1; }
			;;
		B)
			ROUTE=mixer
			restore_gain_0105 || exit 1
			prepare_codec_0103 || { protective_mute failure; exit 1; }
			restore_media_0103 || { protective_mute failure; exit 1; }
			;;
		C|D|E|F)
			case "${2:-}" in
			C) _fd=40; _fh=20 ;;
			D) _fd=24; _fh=20 ;;
			E) _fd=43; _fh=22 ;;
			F) _fd=43; _fh=32 ;;
			esac
			# Never combine a raised digital step with a raised analog step.
			if [ "$_fd" != 43 ] && [ "$_fh" != 20 ]; then
				exit 2
			fi
			ROUTE=dac
			restore_gain_0105 || exit 1
			if ! prepare_codec_0103; then
				protective_mute failure && restore_gain_0105
				exit 1
			fi
			printf 'dvol=%s hpvol=%s\n' "$_fd" "$_fh" > "$GAINFILE" || exit 1
			DAC_HOLD=$(( 63 - $_fd ))
			HP_DIAG=$_fh
			if ! hold_dac || ! restore_media_0103; then
				protective_mute failure && restore_gain_0105
				exit 1
			fi
			;;
		G)
			ROUTE=dac
			restore_gain_0105 || exit 1
			prepare_codec_0103 || { protective_mute failure; exit 1; }
			restore_aux_0103 || { protective_mute failure; exit 1; }
			;;
		H)
			ROUTE=fm
			restore_gain_0105 || exit 1
			prepare_fm_only_0109 || { protective_mute failure; exit 1; }
			restore_fm_only_0109 || { protective_mute failure; exit 1; }
			;;
		I)
			ROUTE=fm-silence
			restore_gain_0105 || exit 1
			prepare_fm_dac_0104 || { protective_mute failure; exit 1; }
			restore_fm_dac_0104 || { protective_mute failure; exit 1; }
			;;
		J)
			ROUTE=fm-dac
			restore_gain_0105 || exit 1
			prepare_fm_dac_0104 || { protective_mute failure; exit 1; }
			restore_fm_dac_0104 || { protective_mute failure; exit 1; }
			;;
		*)
			exit 2
			;;
		esac
		log "FAT PROFILE code=${2:-} route=$ROUTE aux_vol=20 dac_ctl=$DAC_HOLD hp=${HP_DIAG:-20}"
		exit 0
		;;
	fat-restore)
		[ "${ZCD_FAT_SPEAKER:-0}" = 1 ] || exit 2
		protective_mute fat-restore || exit 1
		restore_gain_0105 || exit 1
		restore_route || exit 1
		codec_set "Left Mixer FM In Playback Switch" 0 || true
		codec_set "Right Mixer FM In Playback Switch" 0 || true
		codec_set "Left Mixer Left DAC Playback Switch" 0 || true
		codec_set "Right Mixer Right DAC Playback Switch" 0 || true
		log "FAT PROFILE restored dvol=43 hpvol=20"
		exit 0
		;;
	fat-snap)
		[ "${ZCD_FAT_SPEAKER:-0}" = 1 ] || exit 2
		ZCD_AUDIO_TESTID=fat_speaker
		case "${2:-}" in
		after-prepare|after-unmute|before-pcm|after-pcm|fm-listen|after-listen|route-transition) ;;
		*) exit 2 ;;
		esac
		fat_snapshot "${2:-manual}"
		exit 0
		;;
	gain-fgain)
		[ "${ZCD_GAIN_CONSENT:-0}" = 1 ] && [ "${ZCD_AUDIO_TESTID:-none}" = a_fgain ] || exit 2
		case "${2:-}:${3:-}" in
		40:20|36:20|32:20|28:20|24:20|20:20|16:20|12:20|8:20|4:20|0:20|\
		43:22|43:24|43:28|43:32|43:36|43:39|43:43|43:47|43:51|43:55|43:59) ;;
		*) exit 2 ;;
		esac
		# Never combine a raised digital step with a raised analog step.
		if [ "$2" != 43 ] && [ "$3" != 20 ]; then
			exit 2
		fi
		restore_gain_0105 || exit 1
		if ! prepare_codec_0103; then
			protective_mute failure && restore_gain_0105
			exit 1
		fi
		printf 'dvol=%s hpvol=%s\n' "$2" "$3" > "$GAINFILE" || exit 1
		DAC_HOLD=$(( 63 - $2 ))
		HP_DIAG=$3
		if ! hold_dac || ! restore_media_0103; then
			protective_mute failure && restore_gain_0105
			exit 1
		fi
		exit 0
		;;
	restore-gain)
		protective_mute gain-restore || exit 1
		restore_gain_0105 || exit 1
		exit 0
		;;
	restore-gain-keep)
		# Restore diagnostic gain without muting a live FM station.
		restore_gain_0105 || exit 1
		exit 0
		;;
	leave-fm-dac)
		# Remove the Linux DAC from both mixers before FM is routed again.
		protective_mute leave-fm-dac || exit 1
		restore_gain_0105 || exit 1
		codec_set "Left Mixer Left DAC Playback Switch" 0 || exit 1
		codec_set "Right Mixer Right DAC Playback Switch" 0 || exit 1
		log "FM DAC MIX released"
		exit 0
		;;
	apply)
		apply_0103 || { protective_mute failure; exit 1; }
		exit 0
		;;
	mute|unmute)
		if [ "$1" = mute ]; then echo 1; else echo 0; fi > "$MUTEFILE" || exit 1
		apply_0103 || { protective_mute failure; exit 1; }
		exit 0
		;;
	stop)
		if ! protective_mute shutdown; then
			restore_gain_0105 || true
			exit 1
		fi
		restore_gain_0105 || exit 1
		restore_route || exit 1
		snapshot_audio after-shutdown
		log "AUDIO FUNCTIONAL playback stopped"
		exit 0
		;;
	host-test) exit 3 ;;
	esac
fi

case "${1:-}" in
prepare) start_playback || { protective_mute failure; exit 1; } ;;
play)
	[ "$HOST" != 1 ] || exit 0
	# The interactive menu captures this process and archives it after wait.
	if [ "${ZCD_PLAY_CAPTURE:-0}" != 1 ]; then
		exec >> "$CMDLOG" 2>&1
	fi
	if [ -x /usr/diag/zcd-play ]; then
		exec /usr/diag/zcd-play "$TONE"
	fi
	exec zcd-play "$TONE"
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
gain-experiment)
	refuse_gain_experiment
	exit 1
	;;
stop) stop_playback ;;
restore-route) restore_route ;;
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
	echo "usage: zcd-audio-func.sh prepare|play|wait-ready|apply|mute|unmute|snapshot|stop|restore-route|host-test" >&2
	exit 2
	;;
esac

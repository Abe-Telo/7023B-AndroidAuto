#!/bin/sh
# 0105 comprehensive parked-vehicle hardware diagnostic.
# Sourced by zcd-menu.sh. Every test goes through z_step, which owns
# RUN, SKIP, BACK, STOP and REPEAT. Hardware writes need the exact live
# marker and an armed stage. PE2 and A5 stay undriven.

Z_BUILD=ZCD7106-20261230-0107R3
Z_TMP=/tmp/zcd0103
Z_ATT=$LOGROOT/attempts.tsv
Z_CMD=$LOGROOT/commands.log
Z_OBS=$LOGROOT/observations.log
Z_MODE=
Z_STOP=0
Z_BACK=0
Z_STAGE=
Z_NONCE=
Z_SEQ=0
Z_ID=none
Z_TRY=0
Z_PLAYER=
Z_AUDIO=0
Z_FM=0
Z_AUXON=0
Z_HWACT=0
Z_SAFE=1
Z_MUTED=1
Z_TAP=0
Z_ROUTE=dac
Z_BAL=15
Z_FAD=15
Z_WATCH_S=${ZCD_0103_WATCH_S:-45}
Z_HOLD_S=${ZCD_0103_HOLD_S:-2}
Z_PCM=/proc/asound/card0/pcm0p/sub0/status
Z_INACT=0
Z_SENS=0
Z_BTCONF=
# Unmodified factory Bluetooth source. Loudness is always derived from it.
Z_BT_SRC=0x50
Z_FM_SRC=0x42
Z_MEDIA_SRC=0x49
Z_TONE=0
Z_LOUD=0
Z_VOL0=20
Z_VOLMAX=39
# Why audio is muted: boot, cleanup, transition, user or none.
Z_MUTEWHY=boot
Z_USERMUTE=0
Z_HOLD_MUTE=0
Z_AUTOCALL=0
Z_INCALL=0
Z_CALLSEEN=0
Z_KEEP=0
Z_KEPT=0
Z_RESUME=0
Z_SECTION=none
Z_EVID=
Z_NEWONLY=0
Z_PE11=
Z_TUNER=0
Z_GAIN=0
Z_PANEL0=
# Window for each guided panel press.
Z_PRESS_S=${ZCD_0105_PRESS_S:-4}
# The 0105 objectives first. Earlier audio checks stay in ALL TESTS and
# the audio menu.
Z_NEW_TESTS=" f_daconfm f_station f_scan c_idle c_knob_push c_home c_mode c_next c_prev c_power a_media a_mixer a_fgain r_preview r_pe11 v_lights "

z_in_scope() {
	[ "$Z_NEWONLY" = 1 ] || return 0
	case "$Z_NEW_TESTS" in *" $1 "*) return 0 ;; esac
	return 1
}

zcd_0103_active() { [ -n "$Z_MODE" ]; }

z_now() {
	# BusyBox tr treats '\r' as the letter r, so strip CR without tr.
	# The production UI writes the last sample, then exits. Advance that
	# sample with the monotonic clock so diagnostic stamps keep moving.
	_clk=
	_mono=
	if [ -s /tmp/zcd-ui/clock ]; then
		IFS= read -r _clk < /tmp/zcd-ui/clock || _clk=
		_cr=$(printf '\r')
		_clk=${_clk%"$_cr"}
		case $_clk in
		[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9])
			if [ -s /tmp/zcd-ui/clock.mono ]; then
				IFS= read -r _mono < /tmp/zcd-ui/clock.mono || _mono=
				_mono=${_mono%"$_cr"}
			fi
			case $_mono in
			''|*[!0-9]*)
				echo "$_clk"
				return 0
				;;
			esac
			read -r _up _rest < /proc/uptime
			_cs=${_up#*.}
			_cs=${_cs#0}
			_now=$(( ${_up%.*} * 1000 + ${_cs:-0} * 10 ))
			_elapsed=$(( (_now - _mono) / 1000 ))
			[ "$_elapsed" -lt 0 ] && _elapsed=0
			awk -v clk="$_clk" -v add="$_elapsed" 'BEGIN {
				split(clk, a, /[-T:]/)
				s = a[6] + add
				m = a[5] + int(s / 60); s %= 60
				h = a[4] + int(m / 60); m %= 60
				d = a[3] + int(h / 24); h %= 24
				mdays[1]=31; mdays[2]=28; mdays[3]=31; mdays[4]=30
				mdays[5]=31; mdays[6]=30; mdays[7]=31; mdays[8]=31
				mdays[9]=30; mdays[10]=31; mdays[11]=30; mdays[12]=31
				if ((a[1] % 4) == 0) mdays[2] = 29
				while (d > mdays[a[2] + 0]) {
					d -= mdays[a[2] + 0]
					a[2]++
					if (a[2] > 12) { a[2] = 1; a[1]++ }
					if ((a[1] % 4) == 0) mdays[2] = 29; else mdays[2] = 28
				}
				printf "%04d-%02d-%02dT%02d:%02d:%02d\n", a[1], a[2], d, h, m, s
			}'
			return 0
			;;
		esac
	fi
	date '+%Y-%m-%dT%H:%M:%S'
}

z_ms() {
	read -r _up _rest < /proc/uptime
	_cs=${_up#*.}
	_cs=${_cs#0}
	echo $(( ${_up%.*} * 1000 + ${_cs:-0} * 10 ))
}

z_pause() { usleep "${1:-100000}"; }

z_live() { [ "$Z_MODE" = hardware ]; }

# Exact bytes only. CRLF, comments or extra lines fail closed.
z_read_mode() {
	_conf=/etc/zcd-live.conf
	[ -f "$_conf" ] || return 1
	printf 'ZCD_LIVE_PACKAGE=1\n' > "$Z_TMP/m1"
	printf 'ZCD_LIVE_PACKAGE=0\n' > "$Z_TMP/m0"
	if cmp -s "$_conf" "$Z_TMP/m1"; then
		Z_MODE=hardware
	elif cmp -s "$_conf" "$Z_TMP/m0"; then
		Z_MODE=simulation
	else
		return 1
	fi
}

zcd_0103_boot() {
	mkdir -p "$Z_TMP" || return 1
	if [ "$REV" != "$Z_BUILD" ] || [ "$(cat /etc/zcd-0103 2>/dev/null)" != "$Z_BUILD" ]; then
		screen "0103 BUILD MISMATCH
POWER OFF THE RADIO"
		log "0103 boot refused build mismatch rev=$REV"
		return 1
	fi
	if ! z_read_mode; then
		screen "0103 LIVE CONFIG INVALID
NO HARDWARE OPERATION
POWER OFF THE RADIO"
		log "0103 boot refused invalid /etc/zcd-live.conf"
		return 1
	fi
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		Z_MODE=simulation
	fi
	unset ZCD_LIVE_PACKAGE ZCD_LIVE_STAGE ZCD_MCU_TX ZCD_MCU_TX_OPTIONAL ZCD_AUX_EXECUTE \
		ZCD_FM_EXECUTE ZCD_FM_TUNER_CONSENT ZCD_PE11_EXECUTE ZCD_BT_SPEAKER_EXECUTE ZCD_GAIN_EXPERIMENT \
		ZCD_GAIN_CONSENT
	if z_live; then
		# Hardware mode reads and drives the radio's own devices.
		unset ZCD_ASOUND_ROOT ZCD_PCM_STATUS ZCD_TONE ZCD_FM_BIN ZCD_AUX_BIN ZCD_AUDIO_VOL \
			ZCD_AUDIO_VOLFILE ZCD_AUDIO_MUTEFILE ZCD_AUDIO_INITFILE ZCD_AUDIO_PLAYERFILE \
			ZCD_PLAY_READY_MS ZCD_CAMERA_DEVROOT ZCD_CAMERA_SYSFS ZCD_MODDIR ZCD_CAMERA_SELECT_ONLY \
			ZCD_AUX_MOCK_LOG ZCD_PE11_MOCK ZCD_ANGLE_PIO ZCD_ANGLE_ADC
	fi
	export ZCD_MCU_TX_PROFILE=0103 ZCD_MCU_REDACT=1 ZCD_LOGROOT="$LOGROOT"
	export ZCD_BOOTMNT="$BOOTMNT" ZCD_AUDIO_REV="$REV" ZCD_FM_REV="$REV" ZCD_MENU_REV="$REV"
	rm -f "$LOGROOT"/*.diag "$LOGROOT"/*.hw
	{
		echo "revision $REV"
		echo "mode $Z_MODE"
		echo "MCU TX only inside an armed stage; optional commands need one-shot consent"
		echo "PE2 observe-only; A5 undriven; start volume 20"
		echo "AuxDevice volume range 0..39; codec gain held at 20"
		echo "Optional consented DAC comparison inside f_daconfm: DVOL 40 32 24 16 8 0, HPVOL 20, restored to DVOL 43"
		echo "Front-panel tests are observe-only and send no MCU command"
		echo "PE11 input-only with consent; restored afterward"
		echo "FM station selection and scanning need consent"
		echo "CAMERA & STEERING records real camera video and passive inputs; no MCU transmit, no overlay, no saved images"
	} > "$LOGROOT/test-classes.txt"
	: >> "$Z_ATT"
	: >> "$Z_CMD"
	: >> "$Z_OBS"
	cp "$BOOTMNT/zcd-0103-coverage.csv" "$LOGROOT/mcu-coverage.csv" 2>/dev/null || note_log_fail
	Z_FB=$(helper_path zcd-fb-menu)
	Z_TOUCH=$(helper_path zcd-touch-choice)
	log "0103 MODE $Z_MODE build=$REV"
	echo "$Z_MODE" > "$LOGROOT/mode"
	z_keep_previous
	cp /etc/zcd-speaker-map.conf "$LOGROOT/speaker-map-verified.conf" 2>/dev/null || note_log_fail
	t_boot
	return 0
}

# Move results of an earlier boot aside before this boot saves over them.
z_keep_previous() {
	z_sd_mounted || return 0
	_pn=1
	while [ -e "$SDROOT-prev-$_pn" ]; do
		_pn=$((_pn + 1))
	done
	if [ ! -s "$SDROOT/attempts.tsv" ]; then
		# The last boot saved no results, so offer the ones before it.
		[ "$_pn" -gt 1 ] && Z_PREV=$SDROOT-prev-$((_pn - 1))
		return 0
	fi
	Z_PREV=$SDROOT-prev-$_pn
	mkdir -p "$Z_PREV" || { note_log_fail; return 0; }
	for _pf in "$SDROOT"/*; do
		[ -e "$_pf" ] || continue
		# Init keeps its own log open.
		[ "${_pf##*/}" = ram-init.log ] && continue
		mv "$_pf" "$Z_PREV/" || { log "0104 could not preserve $_pf"; note_log_fail; }
	done
	sync
	log "0104 earlier results kept in $Z_PREV"
	return 0
}

z_sd_mounted() {
	[ -n "$SDROOT" ] || return 1
	case "$SDROOT" in
	/var/log/*) grep -q '^/dev/mmcblk0p3 /var/log ext4 rw' /proc/mounts ;;
	*) return 1 ;;
	esac
}

# Overrides the legacy starter. The service owns UART2 for the whole boot.
start_mcu_service() {
	_spill=
	if z_sd_mounted && mkdir -p "$SDROOT/spill"; then
		_spill=$SDROOT/spill
	fi
	if [ -n "$Z_TOUCH" ] && [ -z "${Z_TOUCH_PID:-}" ]; then
		rm -f "$Z_TMP/tap" "$Z_TMP/tap.q"
		Z_TAP=0
		"$Z_TOUCH" --latest --stream "$Z_TMP/tap" 2>>"$ERRDST" &
		Z_TOUCH_PID=$!
	fi
	if ! z_live; then
		log "0103 SIMULATION: MCU, observer and collector stay off"
		return 0
	fi
	_svc=$(helper_path zcd-mcu-svc)
	if z_svc_ok; then
		z_kill "$(cat "$LOGROOT/mcu-svc.pid")"
		rm -f "$LOGROOT/mcu-svc.pid"
		log "0103 MCU SERVICE previous owner stopped"
	fi
	rm -f "$LOGROOT/mcu-stage" "$LOGROOT/mcu-tx.cmd" "$LOGROOT/mcu-consent" \
		"$LOGROOT/mcu-btconfirm" "$LOGROOT/mcu-sensitive"
	if [ -n "$_svc" ]; then
		ZCD_MCU_TX=1 ZCD_MCU_SPILL="$_spill" ZCD_MCU_DISPLAY="$Z_TMP/meta" \
			"$_svc" --tx-enable --device /dev/ttyS2 --baud 460800 --dir "$LOGROOT" --seconds 0 \
			>> "$ERRDST" 2>&1 &
		echo $! > "$LOGROOT/mcu-svc.pid"
		z_pause 300000
		if z_svc_ok; then
			log "0103 MCU SERVICE persistent pid=$(cat "$LOGROOT/mcu-svc.pid")"
		else
			log "0103 MCU SERVICE failed to start"
		fi
	fi
	_w=$(helper_path zcd-input-watch)
	if [ -n "$_w" ]; then
		ZCD_MCU_SPILL="$_spill" "$_w" --observe "$LOGROOT/input-events.log" 2>>"$ERRDST" &
		Z_OBS_PID=$!
	fi
	_c=$(helper_path zcd-0103-collect.sh)
	if [ -n "$_c" ]; then
		ZCD_MCU_SPILL="$_spill" /bin/sh "$_c" 2>>"$ERRDST" &
		Z_COL_PID=$!
	fi
	z_svc_ok
}

z_svc_ok() {
	[ -f "$LOGROOT/mcu-svc.pid" ] && kill -0 "$(cat "$LOGROOT/mcu-svc.pid")" 2>/dev/null
}

# Terminate and reap a child. Escalate if it ignores SIGTERM.
z_kill() {
	[ -n "${1:-}" ] || return 0
	kill "$1" 2>/dev/null
	_ki=0
	while kill -0 "$1" 2>/dev/null && [ "$_ki" -lt 60 ]; do
		usleep 50000
		_ki=$((_ki + 1))
	done
	kill -0 "$1" 2>/dev/null && kill -9 "$1" 2>/dev/null
	wait "$1" 2>/dev/null
	return 0
}

# ---------- UI ----------

z_tap_read() {
	Z_X=
	[ -f "$Z_TMP/tap" ] || return 1
	read -r _ts _tx _ty < "$Z_TMP/tap" || return 1
	[ "$_ts" != "$Z_TAP" ] || return 1
	Z_TAP=$_ts
	Z_X=$_tx
	Z_Y=$_ty
	return 0
}

# Menu and question screens share the diagnostic --latest stream.
z_wait_xy() {
	while :; do
		if z_tap_read; then
			echo "$Z_X $Z_Y"
			return 0
		fi
		if [ -n "${Z_TOUCH_PID:-}" ] && ! kill -0 "$Z_TOUCH_PID" 2>/dev/null; then
			return 1
		fi
		z_pause 40000
	done
}

# Honor a STOP that arrived on the layout being replaced.
z_pending_stop() {
	[ "$Z_INACT" = 1 ] && [ "$Z_STOP" = 0 ] && [ -n "${Z_LAYOUT:-}" ] || return 0
	[ -f "$Z_TMP/tap" ] || return 0
	read -r _ps _px _py < "$Z_TMP/tap" || return 0
	[ "$_ps" != "$Z_TAP" ] || return 0
	if [ "$("$Z_FB" --hit-page-0103 "$Z_LAYOUT" "$_px" "$_py" 2>>"$ERRDST")" = stop ]; then
		Z_TAP=$_ps
		log "0103 pending STOP id=$Z_ID layout=$Z_LAYOUT"
		z_nav stop
	fi
	return 0
}

z_draw() {
	# z_draw layout title body
	if [ "$1" != "${Z_LAYOUT:-}" ]; then
		z_pending_stop
	fi
	printf '%s\n%s\n%s\n' "$2" "$1" "$3" > "$Z_TMP/page"
	Z_LAYOUT=$1
	if [ -n "$Z_FB" ] && [ -e /dev/fb0 ]; then
		"$Z_FB" --page-0103 "$Z_TMP/page" 2>>"$ERRDST" || log "0103 draw failed"
	else
		screen "$2
$3"
	fi
}

z_hit() {
	z_tap_read || return 1
	Z_HIT=$("$Z_FB" --hit-page-0103 "$Z_LAYOUT" "$Z_X" "$Z_Y" 2>>"$ERRDST")
	if [ -z "$Z_HIT" ]; then
		[ "${Z_FILTER:-}" = press ] && echo "$(z_now) $Z_ID try=$Z_TRY off_button_touch t=$(z_ms) x=$Z_X y=$Z_Y" >> "$Z_OBS"
		return 1
	fi
	log "0103 tap id=$Z_ID layout=$Z_LAYOUT hit=$Z_HIT x=$Z_X y=$Z_Y"
	return 0
}

z_flush_tap() {
	z_pending_stop
	z_tap_read
	return 0
}

# Waits for a button. A timeout becomes stop so an unattended radio is muted.
z_ask() {
	z_flush_tap
	if [ "$Z_INACT" = 1 ] && [ "$Z_STOP" = 1 ]; then
		Z_HIT=stop
		return 0
	fi
	z_draw "$1" "$2" "$3"
	_t0=$(z_ms)
	_ac=0
	while :; do
		if z_hit; then
			# STOP on a question must disarm before any later restore write.
			[ "$Z_HIT" = stop ] && z_nav stop
			return 0
		fi
		if [ "$Z_AUTOCALL" = 1 ] && [ "$Z_INACT" = 0 ] && [ "$Z_INCALL" = 0 ]; then
			case "$1" in
			run|after|consent)
				_ac=$((_ac + 1))
				if [ $((_ac % 6)) = 0 ] && z_autocall_due; then
					z_autocall "$Z_ID"
					if [ "$Z_STOP" = 1 ]; then
						Z_HIT=stop
						return 0
					fi
					z_flush_tap
					z_draw "$1" "$2" "$3"
					_t0=$(z_ms)
				fi
				;;
			esac
		fi
		if [ $(( $(z_ms) - _t0 )) -gt $(( ${ZCD_0103_IDLE_S:-600} * 1000 )) ]; then
			log "0103 idle timeout id=$Z_ID"
			Z_HIT=stop
			z_nav stop
			return 0
		fi
		z_pause 50000
	done
}

z_busy() {
	z_draw busy "$Z_TITLE" "$1"
}

z_poll_stop() {
	[ "$Z_STOP" = 1 ] && return 0
	if z_hit && [ "$Z_HIT" = stop ]; then
		z_nav stop
		return 0
	fi
	return 1
}

z_nav() {
	case "$1" in
	stop)
		Z_STOP=1
		z_disarm
		log "0103 STOP id=$Z_ID"
		if [ "$Z_AUTOCALL" = 1 ]; then
			Z_AUTOCALL=0
			z_cmd "AUTOCALL off reason=stop"
		fi
		;;
	back)
		Z_BACK=1
		z_disarm
		log "0103 BACK id=$Z_ID"
		;;
	esac
}

z_going() { [ "$Z_STOP" = 0 ] && [ "$Z_BACK" = 0 ]; }

# ---------- results ----------

z_record() {
	# z_record id category note
	_cat=$2
	case "$_cat" in
	PASS|HEARD|NOT_HEARD|WRONG_SPEAKER|BLIP_ONLY|PARTIAL|NOT_AVAILABLE|FAILED|SKIPPED|OBSERVED|UNKNOWN|STOPPED|SIMULATED) ;;
	*) _cat=FAILED ;;
	esac
	if ! z_live; then
		case "$_cat" in
		SKIPPED|NOT_AVAILABLE|STOPPED) ;;
		*) _cat=SIMULATED ;;
		esac
	fi
	_note=$(printf '%s' "$3" | tr '\t\r\n' '   ')
	_n=$(awk -F '\t' -v i="$1" '$2==i{c++} END{print c+1}' "$Z_ATT")
	printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$(z_now)" "$1" "$_n" "$_cat" "$Z_MODE" "$_note" >> "$Z_ATT" || note_log_fail
	log "0103 RESULT $1 attempt=$_n $_cat $_note"
	z_evidence "$1" "$_n" "$_cat"
	z_progress
}

# Separate what software did, what hardware reported and what the user saw.
z_evidence() {
	_ev=$LOGROOT/evidence.tsv
	[ -s "$_ev" ] || printf 'test\tattempt\tresult\tsoftware_command\thardware_response\tuser_result\tclass\n' > "$_ev"
	_sw=none
	_hw=none
	if [ "$1" = "$Z_ID" ] && [ -n "${Z_C0:-}" ]; then
		set -- "$1" "$2" "$3" $(awk -v s="$Z_C0" -v id="id=$1" 'NR>s && $2==id && $4!="stage=cleanup" {
			if ($6=="TX" && $8=="OK") tx++
			if ($6=="AUX" && $0 ~ / OK acks=/) aux++
			if (($6=="AUDIO" || $6=="FM") && $0 ~ / rc=0 /) cmd++
			if ($6=="PLAY" && $7=="ready") pcm++
			if ($6=="FM" && $7=="status" && $8=="rc=0") fm++
		} END { print tx+0, aux+0, cmd+0, pcm+0, fm+0 }' "$Z_CMD")
		[ $(($4 + $5 + $6)) -gt 0 ] && _sw="completed tx=$4 aux=$5 helper=$6"
		[ "$5" -gt 0 ] && _hw="i2c_ack=$5"
		[ "$7" -gt 0 ] && _hw="$_hw pcm_running=$7"
		[ "$8" -gt 0 ] && _hw="$_hw fm_reception=$8"
		if [ "${Z_COUNT:-0}" -gt 0 ] 2>/dev/null; then
			_hw="$_hw events=$Z_COUNT"
		fi
		if [ -n "$Z_EVID" ]; then
			_hw="$_hw $Z_EVID"
		fi
		_hw=${_hw#none }
	fi
	_us=none
	if [ "$1" = "$Z_ID" ] && [ "${Z_USERANS:-0}" = 1 ]; then
		_us=$3
	fi
	case "$3" in
	SKIPPED) _cl=skipped ;;
	FAILED|NOT_HEARD) _cl=failed ;;
	UNKNOWN|NOT_AVAILABLE|STOPPED|SIMULATED) _cl=unknown ;;
	*)
		if [ "$_us" != none ]; then
			_cl=user_confirmed
		elif [ "$_hw" != none ]; then
			_cl=hardware_observed
		elif [ "$_sw" != none ]; then
			_cl=software_completed
		else
			_cl=unknown
		fi
		;;
	esac
	printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$_sw" "$_hw" "$_us" "$_cl" >> "$_ev" || note_log_fail
}

# Save completed results after every test.
z_progress() {
	echo "section=$Z_SECTION last=$Z_ID time=$(z_now)" > "$LOGROOT/progress.txt"
	z_sd_mounted || return 0
	[ -d "$SDROOT" ] || mkdir -p "$SDROOT" 2>/dev/null || return 0
	for _gf in attempts.tsv evidence.tsv progress.txt speaker-map.log speaker-channels.conf \
		audio-isolation.log panel-correlation.log; do
		[ -f "$LOGROOT/$_gf" ] || continue
		cp "$LOGROOT/$_gf" "$SDROOT/$_gf.tmp" 2>/dev/null && mv "$SDROOT/$_gf.tmp" "$SDROOT/$_gf" ||
			log "0104 progress save failed $_gf"
	done
	sync
	return 0
}

z_cat_of() {
	case "$1" in
	heard) echo HEARD ;;
	correct) echo PASS ;;
	fl|fr|rl|rr|left|right|front|rear) echo OBSERVED ;;
	multi|all) echo PARTIAL ;;
	unknown) echo UNKNOWN ;;
	notheard) echo NOT_HEARD ;;
	blip) echo BLIP_ONLY ;;
	wrong) echo WRONG_SPEAKER ;;
	pass) echo PASS ;;
	fail) echo FAILED ;;
	partial) echo PARTIAL ;;
	na) echo NOT_AVAILABLE ;;
	skip) echo SKIPPED ;;
	repeat) echo OBSERVED ;;
	back|stop) echo STOPPED ;;
	*) echo FAILED ;;
	esac
}

# Collect a human result. Navigation is applied by z_step after cleanup.
z_result() {
	z_ask "$1" "$Z_TITLE" "$2"
	Z_RES=$(z_cat_of "$Z_HIT")
	case "$Z_HIT" in
	repeat|back|stop) Z_AFTER=$Z_HIT ;;
	esac
	Z_ASKED=1
	case "$Z_HIT" in
	repeat|back|stop|skip) ;;
	*) Z_USERANS=1 ;;
	esac
}

z_fail() {
	Z_RES=FAILED
	Z_NOTE=$1
	log "0103 FAIL $Z_ID $1"
	return 1
}

z_na() {
	Z_RES=NOT_AVAILABLE
	Z_NOTE=$1
	return 1
}

# z_step id title prompt action [layout]
z_step() {
	z_going || return 1
	z_in_scope "$1" || { log "0105 left out $1; available from its menu"; return 0; }
	if [ "$Z_RESUME" = 1 ] && grep -qx "$1" "$Z_TMP/resume" 2>/dev/null; then
		log "0104 RESUME kept earlier result of $1"
		return 0
	fi
	Z_ID=$1
	Z_TITLE=$2
	_prompt=$3
	_action=$4
	_lay=${5:-run}
	Z_TRY=0
	Z_C0=
	Z_USERANS=0
	Z_EVID=
	Z_COUNT=0
	echo "$Z_ID" > "$LOGROOT/collect.testid"
	z_ask "$_lay" "$Z_TITLE" "$_prompt"
	case "$Z_HIT" in
	run) ;;
	skip)
		z_record "$Z_ID" SKIPPED "skipped before any hardware action"
		return 0
		;;
	back|stop)
		z_nav "$Z_HIT"
		z_record "$Z_ID" STOPPED "$Z_HIT before any hardware action"
		return 1
		;;
	esac
	while :; do
		Z_TRY=$((Z_TRY + 1))
		Z_RES=
		Z_NOTE=
		Z_AFTER=
		Z_ASKED=0
		Z_USERANS=0
		Z_EVID=
		Z_COUNT=0
		Z_C0=$(wc -l < "$Z_CMD" | tr -d ' ')
		log "0103 STEP begin $Z_ID try=$Z_TRY"
		z_flush_tap
		Z_INACT=1
		"$_action"
		_src_rc=$?
		z_pending_stop
		Z_INACT=0
		Z_BTCONF=
		if [ "$Z_STOP" = 1 ]; then
			Z_AFTER=stop
			Z_RES=STOPPED
		fi
		if k_keep_ok; then
			Z_KEPT=1
			z_cmd "KEEP bluetooth music playing between speaker tests"
		elif ! z_cleanup; then
			Z_NOTE="$Z_NOTE cleanup failed"
			Z_RES=FAILED
		fi
		if [ -z "$Z_RES" ]; then
			if [ "$_src_rc" = 0 ]; then Z_RES=OBSERVED; else Z_RES=FAILED; fi
		fi
		[ "$Z_AFTER" = repeat ] && Z_NOTE="$Z_NOTE repeated by user"
		z_record "$Z_ID" "$Z_RES" "$Z_NOTE"
		if [ "$Z_SAFE" = 0 ]; then
			z_nav stop
			z_draw none "CLEANUP FAILED" "!The protective mute did not complete. The session is stopped."
			sleep 2
			return 1
		fi
		Z_C0=
		if [ -z "$Z_AFTER" ] && [ "$Z_ASKED" = 0 ]; then
			z_ask after "$Z_TITLE" "!RESULT: $Z_RES
$Z_NOTE"
			Z_AFTER=$Z_HIT
		fi
		case "$Z_AFTER" in
		repeat)
			log "0103 REPEAT $Z_ID"
			continue
			;;
		back|stop)
			z_nav "$Z_AFTER"
			return 1
			;;
		esac
		return 0
	done
}

# Records a function this package cannot perform, without asking.
z_absent() {
	z_going || return 1
	z_in_scope "$1" || return 0
	if [ "$Z_RESUME" = 1 ] && grep -qx "$1" "$Z_TMP/resume" 2>/dev/null; then
		return 0
	fi
	z_record "$1" NOT_AVAILABLE "$2"
}

# ---------- hardware ----------

z_cmd() {
	echo "$(z_now) id=$Z_ID try=$Z_TRY stage=${Z_STAGE:-none} mode=$Z_MODE $*" >> "$Z_CMD" || note_log_fail
}

z_arm() {
	z_going || return 1
	Z_HWACT=1
	Z_STAGE=$1
	Z_NONCE=$$-$(z_ms)-$Z_SEQ
	if z_live; then
		echo "$Z_STAGE $Z_NONCE" > "$LOGROOT/mcu-stage.tmp" && mv "$LOGROOT/mcu-stage.tmp" "$LOGROOT/mcu-stage" || return 1
	fi
	z_cmd "ARM $Z_STAGE"
}

z_disarm() {
	rm -f "$LOGROOT/mcu-stage" "$LOGROOT/mcu-tx.cmd" "$LOGROOT/mcu-consent" "$LOGROOT/mcu-btconfirm"
	[ -n "$Z_STAGE" ] && z_cmd "DISARM $Z_STAGE"
	Z_STAGE=
	Z_NONCE=
}

z_can_write() {
	[ -n "$Z_STAGE" ] || return 1
	[ "$Z_STAGE" = cleanup ] && return 0
	# A pending STOP tap cancels before the next write.
	z_pending_stop
	z_going
}

# Wait for a background helper while watching for STOP.
# z_wait_helper pid cancel|finish
z_wait_helper() {
	_whp=$1
	while kill -0 "$_whp" 2>/dev/null; do
		if [ "$Z_STAGE" != cleanup ]; then
			z_pending_stop
			if [ "$Z_STOP" = 1 ] && [ "$2" = cancel ]; then
				z_kill "$_whp"
				return 143
			fi
		fi
		z_pause 20000
	done
	wait "$_whp"
	_hrc=$?
	if [ "$Z_STAGE" != cleanup ]; then
		z_pending_stop
		[ "$Z_STOP" = 1 ] && return 143
	fi
	return "$_hrc"
}

z_muted_now() {
	Z_MUTED=1
	if [ "$Z_USERMUTE" = 1 ]; then
		Z_MUTEWHY=user
	elif [ "$Z_STAGE" = cleanup ]; then
		Z_MUTEWHY=cleanup
	else
		Z_MUTEWHY=transition
	fi
}

# z_tx cmd [consent [payload]]
z_tx() {
	_c=$1
	_k=${2:-none}
	_p=${3:-}
	if ! z_can_write; then
		z_cmd "TX 0x$_c REFUSED no_active_stage"
		return 1
	fi
	if [ "$_c" = 84 ]; then
		Z_MUTED=0
		Z_MUTEWHY=none
	fi
	if ! z_live; then
		z_cmd "TX 0x$_c SIMULATED"
		[ "$_c" = 83 ] && z_muted_now
		return 0
	fi
	if ! z_svc_ok; then
		z_cmd "TX 0x$_c FAIL service_down"
		return 1
	fi
	Z_SEQ=$((Z_SEQ + 1))
	rm -f "$LOGROOT/mcu-tx.result"
	if [ "$_k" != none ]; then
		echo "$Z_SEQ $_k" > "$LOGROOT/mcu-consent"
	fi
	_bc=
	case "$_c" in
	88|8a|8b|90|91)
		if [ -n "$Z_BTCONF" ]; then
			echo "$Z_SEQ $Z_BTCONF" > "$LOGROOT/mcu-btconfirm"
			_bc=" bt_confirmed=$Z_BTCONF"
			Z_BTCONF=
		fi
		;;
	esac
	echo "$Z_SEQ $_c $Z_STAGE $Z_NONCE $_k $_p" > "$LOGROOT/mcu-tx.cmd.tmp" &&
		mv "$LOGROOT/mcu-tx.cmd.tmp" "$LOGROOT/mcu-tx.cmd" || return 1
	_i=0
	_r=
	while [ "$_i" -lt 60 ]; do
		if [ -f "$LOGROOT/mcu-tx.result" ]; then
			_r=$(cat "$LOGROOT/mcu-tx.result")
			break
		fi
		if [ "$Z_STAGE" != cleanup ]; then
			z_pending_stop
			if [ "$Z_STOP" = 1 ] && [ "$_i" -lt 56 ]; then
				_i=56
			fi
		fi
		_i=$((_i + 1))
		z_pause 50000
	done
	_lc=$(echo "$_c" | tr 'A-F' 'a-f')
	if [ "$_r" = "OK $Z_SEQ 0x$_lc sent" ]; then
		z_cmd "TX 0x$_c OK seq=$Z_SEQ consent=$_k$_bc"
		[ "$_c" = 83 ] && z_muted_now
		[ "$Z_STAGE" = cleanup ] || z_going
		return $?
	fi
	rm -f "$LOGROOT/mcu-tx.cmd" "$LOGROOT/mcu-consent" "$LOGROOT/mcu-btconfirm"
	z_cmd "TX 0x$_c FAIL seq=$Z_SEQ ${_r:-timeout}"
	return 1
}

z_aux() {
	z_can_write || { z_cmd "AUX $* REFUSED"; return 1; }
	z_live || { z_cmd "AUX $* SIMULATED"; return 0; }
	_a=$(helper_path zcd-aux.bin)
	[ -n "$_a" ] || { z_cmd "AUX $* FAIL missing"; return 1; }
	Z_AUXON=1
	ZCD_AUX_EXECUTE=1 "$_a" "$@" --execute > "$Z_TMP/aux.out" 2>&1 &
	z_wait_helper $! finish
	_rc=$?
	cat "$Z_TMP/aux.out" >> "$LOGROOT/audio-commands.log"
	_aw=$(grep -c '^  i2c ' "$Z_TMP/aux.out")
	_got=$(grep -c '^ack i2c ' "$Z_TMP/aux.out")
	if [ "$_rc" = 0 ] && [ "$_aw" -gt 0 ] && [ "$_aw" = "$_got" ]; then
		z_cmd "AUX $* OK acks=$_got"
		return 0
	fi
	z_cmd "AUX $* FAIL rc=$_rc acks=$_got/$_aw"
	return 1
}

z_audio() {
	z_can_write || { z_cmd "AUDIO $* REFUSED"; return 1; }
	z_live || { z_cmd "AUDIO $* SIMULATED"; return 0; }
	_f=$(helper_path zcd-audio-func.sh)
	[ -n "$_f" ] || { z_cmd "AUDIO $* FAIL missing"; return 1; }
	Z_AUDIO=1
	ZCD_AUDIO_TESTID="$Z_ID" ZCD_AUDIO_ROUTE="$Z_ROUTE" ZCD_AUDIO_BAL="$Z_BAL" ZCD_AUDIO_FAD="$Z_FAD" \
		ZCD_PLAYER_PID="$Z_PLAYER" ZCD_GAIN_CONSENT="$Z_GAIN" /bin/sh "$_f" "$@" >> "$ERRDST" 2>&1 &
	z_wait_helper $! finish
	_rc=$?
	z_cmd "AUDIO $* rc=$_rc route=$Z_ROUTE bal=$Z_BAL fad=$Z_FAD"
	return "$_rc"
}

# The kernel powers the codec path down five seconds after playback closes.
# That late shutdown also clears the mixers and output amplifier FM uses.
z_dac_idle() {
	_di=0
	while :; do
		_dv=$(devmem 0x01C23C00 32 2>/dev/null)
		case "$_dv" in 0x????????) ;; *) return 1 ;; esac
		if [ $(( _dv >> 31 & 1 )) = 0 ]; then
			if [ "$_di" != 0 ]; then
				# The remaining supplies go down in the same kernel pass.
				z_pause 100000
				z_cmd "CODEC idle DAC_DPC=$_dv waited_ms=$(( _di * 100 ))"
			fi
			return 0
		fi
		[ "$_di" -lt 80 ] || return 1
		z_poll_stop && return 1
		z_pause 100000
		_di=$((_di + 1))
	done
}

z_fm() {
	z_can_write || { z_cmd "FM $* REFUSED"; return 1; }
	z_live || { z_cmd "FM $* SIMULATED"; return 0; }
	_f=$(helper_path zcd-fm-test.sh)
	[ -n "$_f" ] || { z_cmd "FM $* FAIL missing"; return 1; }
	Z_FM=1
	if [ "$1" = route ] && ! z_dac_idle; then
		z_cmd "FM $* FAIL dac_still_powered"
		return 1
	fi
	/bin/sh "$_f" "$@" > "$Z_TMP/fm.out" 2>>"$ERRDST" &
	z_wait_helper $! finish
	_rc=$?
	z_cmd "FM $* rc=$_rc $(head -n 1 "$Z_TMP/fm.out")"
	return "$_rc"
}

z_cleanup() {
	if [ "${T_OPEN:-0}" = 1 ]; then
		t_close
	fi
	Z_KEPT=0
	Z_TUNER=0
	Z_GAIN=0
	if [ -e "$LOGROOT/audio.gain" ]; then
		Z_AUDIO=1
	fi
	if [ -n "$Z_PE11" ] && ! z_pe11_restore; then
		Z_SAFE=0
		return 1
	fi
	_need=0
	[ -n "$Z_PLAYER" ] && _need=1
	[ "${Z_HWACT:-0}" = 1 ] && _need=1
	[ "$Z_AUDIO" = 1 ] || [ "$Z_FM" = 1 ] || [ "$Z_AUXON" = 1 ] || [ "$Z_MUTED" = 0 ] && _need=1
	z_disarm
	if [ -n "$Z_PLAYER" ]; then
		z_kill "$Z_PLAYER"
		Z_PLAYER=
		z_cmd "CLEANUP player stopped"
	fi
	[ "$_need" = 1 ] || return 0
	Z_STAGE=cleanup
	Z_NONCE=$$-$(z_ms)-c$Z_SEQ
	z_live && echo "cleanup $Z_NONCE" > "$LOGROOT/mcu-stage"
	_ok=0
	z_tx 83 || _ok=1
	if [ "$Z_FM" = 1 ]; then
		z_fm stop || _ok=1
	fi
	if [ "$Z_TONE" = 1 ] && [ "$Z_AUXON" = 1 ]; then
		z_aux plan-eq --preset 0 || _ok=1
	fi
	Z_TONE=0
	if [ "$Z_LOUD" = 1 ] && [ "$Z_AUXON" = 1 ]; then
		z_aux plan-mod --src "$Z_LOUDSRC" --loudness 0 || _ok=1
	fi
	Z_LOUD=0
	if [ "$Z_AUDIO" = 1 ]; then
		z_audio stop || _ok=1
	elif [ "$Z_AUXON" = 1 ]; then
		z_aux plan-mute || _ok=1
	fi
	if [ -e "$LOGROOT/audio.gain" ]; then
		_rf=$(helper_path zcd-gain-recover.sh)
		if [ -n "$_rf" ]; then
			/bin/sh "$_rf" || _ok=1
		else
			_ok=1
		fi
	fi
	if [ -e "$LOGROOT/audio.gain" ]; then
		z_cmd "GAIN restore FAIL"
		_ok=1
	fi
	Z_FM=0
	Z_AUDIO=0
	Z_AUXON=0
	Z_HWACT=0
	z_cmd "MUTE reason=$Z_MUTEWHY user_mute=$Z_USERMUTE"
	z_cmd "CLEANUP done rc=$_ok"
	z_disarm
	if [ "$_ok" != 0 ]; then
		Z_SAFE=0
		return 1
	fi
	return 0
}

# ---------- state ----------

z_st() {
	_v=$(sed -n "s/^$1=//p" "$LOGROOT/mcu-state" 2>/dev/null)
	echo "${_v:--1}"
}

z_bt_name() {
	case "$(z_st bt)" in
	5) echo PLAYING ;;
	3) echo CONNECTED ;;
	4)
		case "$(z_st call)" in
		2) echo INCOMING CALL ;;
		3|6) echo OUTGOING CALL ;;
		4) echo SPEAKING ;;
		*) echo CALL ;;
		esac
		;;
	-1) echo NO REPORT YET ;;
	-2) echo INVALID REPORT ;;
	*) echo NOT CONNECTED ;;
	esac
}

# Deadlines come from the MCU service, which applies the same limits.
z_until() {
	_u=$(z_st "$1")
	[ "$_u" -ge 0 ] && [ "$(z_ms)" -le "$_u" ]
}

z_bt_up() {
	z_live || return 0
	case "$(z_st bt)" in 3|5) ;; *) return 1 ;; esac
	z_until link_until && z_until bt_until
}

# Accept a fresh Bluetooth state, or ask for one confirmation when the
# connection state is uncertain.
z_bt_ready() {
	Z_BTCONF=
	z_bt_up && return 0
	case "$(z_st bt)" in
	3|5|-1) ;;
	*) z_na "Bluetooth not connected: $(z_bt_name)"; return 1 ;;
	esac
	z_until link_until || { z_na "MCU link is not live"; return 1; }
	_bg=$(z_st bt_gen)
	z_ask consent "$Z_TITLE" "!BLUETOOTH STATE IS UNCERTAIN
LAST REPORT: $(z_bt_name)
Is the phone connected to CAR-KIT now? Allowing sends this one command."
	case "$Z_HIT" in
	run) ;;
	skip) Z_RES=SKIPPED; Z_NOTE="Bluetooth connection not confirmed"; Z_ASKED=1; return 1 ;;
	*) Z_RES=STOPPED; Z_AFTER=$Z_HIT; Z_ASKED=1; return 1 ;;
	esac
	[ "$(z_st bt_gen)" = "$_bg" ] || { z_na "Bluetooth state changed during confirmation"; return 1; }
	Z_BTCONF=$_bg
	z_cmd "BTCONFIRMED gen=$_bg last=$(z_bt_name)"
	return 0
}

z_call_is() {
	z_live || return 0
	[ "$(z_st bt)" = 4 ] || return 1
	case " $1 " in *" $(z_st call) "*) ;; *) return 1 ;; esac
	z_until call_until
}

z_ev_last() {
	[ -f "$1" ] || { echo 0; return; }
	_el=$(awk '$1=="EV"{n=$2} END{print n+0}' "$1")
	if [ "$_el" = 0 ] && [ -f "$1.prev" ]; then
		_el=$(awk '$1=="EV"{n=$2} END{print n+0}' "$1.prev")
	fi
	echo "$_el"
}

z_mark() {
	Z_MARK_MS=$(z_ms)
	Z_M0=$(z_ev_last "$LOGROOT/mcu-events.log")
	Z_I0=$(z_ev_last "$LOGROOT/input-events.log")
	echo "$(z_now) BEGIN $Z_ID try=$Z_TRY mcu_ev=$Z_M0 input_ev=$Z_I0 mark_ms=$Z_MARK_MS $(z_gpio)" >> "$Z_OBS"
}

# Timestamp is the authority when it is comparable to the mark.
# MCU event ids restart after a service restart, so a same-window event
# with a lower id is still accepted. Package-test mocks use t=1, which is
# not comparable to a live mark and falls back to the event id.
z_in_window() {
	awk -v start="${Z_MARK_MS:-0}" -v n="$1" '
		$1=="EV" {
			t = substr($3, 3) + 0
			if (t >= 1000 || start + 0 < 1000) {
				if (t > 0) { if (t >= start + 0) print }
				else if ($2 > n) print
			} else if ($2 > n) print
		}'
}

z_events() {
	[ -f "$LOGROOT/mcu-events.log" ] && z_in_window "$Z_M0" < "$LOGROOT/mcu-events.log" |
		awk -v f="${Z_FILTER:-}" '{
			if (f == "press" && $6 ~ /^cmd=0x(14|16|17|19|30|31|32|33)$/) next
			print "MCU " $0 }'
	[ -f "$LOGROOT/input-events.log" ] && z_in_window "$Z_I0" < "$LOGROOT/input-events.log" |
		awk '{ print "IN " $0 }'
	return 0
}

z_capture() {
	z_events | sed "s/^/$Z_ID try=$Z_TRY /" >> "$Z_OBS"
	Z_COUNT=$(z_events | wc -l | tr -d ' ')
	echo "$(z_now) END $Z_ID try=$Z_TRY events=$Z_COUNT $(z_gpio)" >> "$Z_OBS"
}

# Factory app_root 0xbab8 headlight classification of LRADC data0.
z_lights() {
	if [ "$1" -le 35 ] || { [ "$1" -ge 46 ] && [ "$1" -le 57 ]; }; then echo on; else echo off; fi
}

z_gpio() {
	z_live || { echo "gpio=simulated"; return; }
	_pe=$(devmem 0x01C208A0 32 2>/dev/null || echo unread)
	_pf=$(devmem 0x01C208C4 32 2>/dev/null || echo unread)
	_adc=unread
	[ -e /sys/bus/platform/devices/1c23400.lradc/driver ] && _adc=$(devmem 0x01C2340C 32 2>/dev/null || echo unread)
	_p11=unread
	case "$_pe" in 0x*) _p11=$(( (_pe >> 11) & 1 )) ;; esac
	_c1=$(devmem 0x01C20894 32 2>/dev/null || echo unread)
	_pu=$(devmem 0x01C208AC 32 2>/dev/null || echo unread)
	_m11=unread
	_u11=unread
	case "$_c1" in 0x*) _m11=$(( (_c1 >> 12) & 15 )) ;; esac
	case "$_pu" in 0x*) _u11=$(( (_pu >> 22) & 3 )) ;; esac
	_lt=unread
	case "$_adc" in 0x*) _lt=$(z_lights $(( _adc & 63 ))) ;; esac
	echo "PE_DAT=$_pe PE11=$_p11 PF_DAT=$_pf LRADC=$_adc mcu_key=$(z_st key) flags=$(z_st flags) map=$(z_st map) PE11_MUX=$_m11 PE11_PULL=$_u11 factory_lights=$_lt"
}

z_feed() {
	z_events | tail -n "${1:-6}" | awk '{
		s = ">" $1
		for (i = 5; i <= NF; i++) {
			if ($i ~ /^time=/) { $i = substr($i, 6); if ($i ~ /^[0-9]+-/) continue }
			s = s " " $i
		}
		print s }'
}

# Live observation window. Returns 0 on DONE, 1 on navigation.
z_watch() {
	_wtext=$1
	_wmax=${2:-$Z_WATCH_S}
	_wfn=${3:-z_feed}
	z_mark
	z_flush_tap
	_w0=$(z_ms)
	_last=-10000
	Z_WHIT=timeout
	while :; do
		if [ "$Z_STOP" = 1 ]; then
			Z_WHIT=stop
			break
		fi
		_wn=$(z_ms)
		if [ $((_wn - _last)) -ge 700 ]; then
			_last=$_wn
			_fb_text=$("$_wfn")
			z_draw watch "$Z_TITLE" "$_wtext
!DETECTED EVENTS: $(z_events | wc -l | tr -d ' ')
${_fb_text:->NONE YET}"
		fi
		if z_hit; then
			Z_WHIT=$Z_HIT
			break
		fi
		[ $((_wn - _w0)) -ge $((_wmax * 1000)) ] && break
		z_pause 50000
	done
	z_capture
	case "$Z_WHIT" in
	done|timeout) return 0 ;;
	skip) Z_RES=SKIPPED; Z_NOTE="skipped during observation"; Z_ASKED=1 ;;
	*) Z_RES=STOPPED; Z_AFTER=$Z_WHIT; Z_ASKED=1 ;;
	esac
	return 1
}

# ---------- audio ----------

z_pcm_hw() {
	Z_HW=
	[ -r "$Z_PCM" ] || return 1
	_s=
	_h=
	while read -r _k _a _b; do
		case "$_k" in
		state:) _s=$_a ;;
		hw_ptr) _h=$_b ;;
		hw_ptr:) _h=$_a ;;
		esac
	done < "$Z_PCM"
	[ "$_s" = RUNNING ] && [ -n "$_h" ] || return 1
	Z_HW=$_h
}

z_play_start() {
	_rep=${1:-1}
	Z_REP=$_rep
	Z_PLOG=$LOGROOT/play-$Z_ID-$Z_TRY-$(z_ms).log
	rm -f "$Z_TMP/play.end"
	z_can_write || return 1
	if ! z_live; then
		z_cmd "PLAY SIMULATED repeat=$_rep"
		return 0
	fi
	_f=$(helper_path zcd-audio-func.sh)
	[ -n "$_f" ] || return 1
	ZCD_PLAY_CAPTURE=1 ZCD_PLAY_REPEAT="$_rep" ZCD_PLAY_END="$Z_TMP/play.end" ZCD_AUDIO_ROUTE="$Z_ROUTE" \
		ZCD_AUDIO_TESTID="$Z_ID" ZCD_FGAIN_TONE=$([ "$Z_ID" = a_fgain ] && echo 1 || echo 0) \
		/bin/sh "$_f" play > "$Z_PLOG" 2>&1 &
	Z_PLAYER=$!
	Z_PSTART=$(z_ms)
	z_cmd "PLAY start pid=$Z_PLAYER repeat=$_rep route=$Z_ROUTE"
	ZCD_AUDIO_TESTID="$Z_ID" ZCD_AUDIO_ROUTE="$Z_ROUTE" ZCD_FIRST_PCM=1 ZCD_PLAYER_PID="$Z_PLAYER" /bin/sh "$_f" wait-ready "$Z_PLAYER" >> "$ERRDST" 2>&1 &
	if ! z_wait_helper $! finish; then
		_pcm=$(cat "$LOGROOT/audio.pcm" 2>/dev/null)
		case "$_pcm" in
		ACTIVE*)
			if [ "$Z_STOP" = 1 ]; then
				z_cmd "PLAY ready before STOP $_pcm"
				z_audio snapshot during-playback
				return 0
			fi
			;;
		esac
		z_cmd "PLAY not ready $_pcm"
		return 1
	fi
	z_cmd "PLAY ready $(cat "$LOGROOT/audio.pcm")"
	z_audio snapshot during-playback
}

# Hold while PCM advances by the requested frames. STOP is polled.
z_hold() {
	z_live || return 0
	_need=$(( $1 * 48000 ))
	z_pcm_hw || return 1
	_h0=$Z_HW
	_t0=$(z_ms)
	while :; do
		z_poll_stop && return 1
		kill -0 "$Z_PLAYER" 2>/dev/null || return 1
		z_pcm_hw || return 1
		[ $((Z_HW - _h0)) -ge "$_need" ] && break
		[ $(( $(z_ms) - _t0 )) -gt $(( $1 * 1000 + 3000 )) ] && return 1
		z_pause 50000
	done
	z_cmd "PCM active hw_ptr=$_h0->$Z_HW"
}

z_play_end() {
	z_live || return 0
	_whole=${1:-}
	[ "$_whole" = all ] || : > "$Z_TMP/play.end"
	_t0=$(z_ms)
	_fw=0
	while kill -0 "$Z_PLAYER" 2>/dev/null; do
		z_poll_stop && return 1
		if [ "${Z_FG_WATCH:-0}" = 1 ]; then
			_fw=$((_fw + 1))
			if [ $((_fw % 4)) = 0 ] && z_call_is "2 3 4 6"; then
				z_cmd "PLAY interrupted call"
				return 1
			fi
		fi
		if [ $(( $(z_ms) - _t0 )) -gt 8000 ]; then
			z_cmd "PLAY timeout"
			return 1
		fi
		z_pause 50000
	done
	wait "$Z_PLAYER"
	_rc=$?
	_pid=$Z_PLAYER
	Z_PLAYER=
	cat "$Z_PLOG" >> "$LOGROOT/audio-commands.log"
	_req=$(sed -n 's/^ZCD_PLAY requested=\([0-9]*\) accepted=\([0-9]*\) .*/\1 \2/p' "$Z_PLOG")
	set -- $_req
	if [ "$_rc" != 0 ] || ! grep -qx 'ZCD_PLAY result=OK' "$Z_PLOG" ||
	   ! grep -q "^ZCD_PLAY pid=$_pid wav_frames=96000 " "$Z_PLOG" ||
	   [ -z "${1:-}" ] || [ "$1" != "${2:-}" ] || [ "$1" -lt 96000 ] ||
	   ! grep -q 'drain=OK' "$Z_PLOG" || ! grep -q 'xruns=0 ' "$Z_PLOG"; then
		z_cmd "PLAY verify FAIL rc=$_rc"
		return 1
	fi
	# Pointers: RUNNING at the start threshold with appl_ptr equal to the
	# accepted frames, and a drained hardware pointer at the end.
	if ! grep -q 'prepares=1 restarts=0 regressions=0$' "$Z_PLOG" ||
	   ! grep -q ' discarded=0 ' "$Z_PLOG" ||
	   ! grep -q '^ZCD_PLAY negotiated period=1024 periods=4 buffer=4096 rate=48000 ' "$Z_PLOG" ||
	   ! grep -Eq '^ZCD_PLAY threshold state=3 appl=4096 hw=[0-9]+ accepted=4096$' "$Z_PLOG" ||
	   ! grep -Eq "^ZCD_PLAY drain_setup hw=[0-9]+ appl=$1 draining=1$" "$Z_PLOG"; then
		z_cmd "PLAY verify FAIL pointers"
		return 1
	fi
	z_cmd "PLAY pointers ok elapsed_ms=$(( $(z_ms) - Z_PSTART )) expected_ms=$(( $1 / 48 ))"
	if { [ "$Z_REP" = 1 ] || [ "$_whole" = all ]; } && [ "$1" != $(( Z_REP * 96000 )) ]; then
		z_cmd "PLAY verify FAIL frames=$1"
		return 1
	fi
	z_cmd "PLAY verify OK frames=$1 drain=OK"
	Z_NOTE="pcm frames=$1 drain=OK route=$Z_ROUTE bal=$Z_BAL fad=$Z_FAD"
}

z_media_setup() {
	Z_ROUTE=${1:-dac}
	Z_BAL=${2:-15}
	Z_FAD=${3:-15}
	z_busy "PREPARING AUDIO"
	z_arm "${4:-audio}" || return 1
	z_tx 83 || { z_fail "MCU mute failed"; return 1; }
	z_audio prepare-codec || { z_fail "codec preparation failed"; return 1; }
	z_audio restore-media || { z_fail "factory media restoration failed"; return 1; }
	z_cmd "ROUTE base=$Z_MEDIA_SRC final=0x4D loudness=off aux_vol=$Z_VOL0"
}

# AuxDevice master volume within the factory range.
z_auxvol() {
	case "$1" in
	[0-9]|[1-3][0-9]) ;;
	*) z_cmd "VOLUME refused $1"; return 1 ;;
	esac
	z_aux plan-vol-only --vol "$1" || return 1
	z_cmd "VOLUME aux=$1 range=0-$Z_VOLMAX codec_gain=held"
}

# Loudness is always derived from the unmodified base source.
z_loud() {
	case "$1" in
	"$Z_BT_SRC"|"$Z_FM_SRC"|"$Z_MEDIA_SRC") ;;
	*) z_cmd "LOUDNESS refused base=$1"; return 1 ;;
	esac
	Z_LOUD=1
	Z_LOUDSRC=$1
	z_aux plan-mod --src "$1" --loudness "$2" || return 1
	Z_LOUD=$2
	if [ "$2" = 1 ]; then
		z_cmd "LOUDNESS on base=$1 final=$(printf '0x%02X' $(( $1 | 0x40 )))"
	else
		z_cmd "LOUDNESS off base=$1 final=$(printf '0x%02X' $(( $1 | 0x44 )))"
	fi
}

z_media() {
	z_media_setup "$@" || return 1
	z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
	z_busy "PLAYING TWO SECOND TONE"
	z_play_start 1 || { z_fail "playback did not become active"; return 1; }
	z_play_end || { z_fail "playback or drain not verified"; return 1; }
	z_result heard "!DID YOU HEAR THE TONE?
$Z_NOTE"
}

z_bt_setup() {
	z_busy "${2:-PREPARING BLUETOOTH AUDIO}"
	z_arm "${1:-bt}" || return 1
	z_tx 83 || { z_fail "MCU mute failed"; return 1; }
	z_aux plan-mute || { z_fail "AuxDevice mute failed"; return 1; }
	_bv=${3:-$Z_VOL0}
	z_aux plan-bt-factory --vol "$_bv" || { z_fail "Bluetooth route failed"; return 1; }
	z_aux plan-speakers --bal 15 --fad 15 || { z_fail "speaker restore failed"; return 1; }
	z_aux plan-vol-only --vol "$_bv" || { z_fail "volume restore failed"; return 1; }
	if [ "$Z_HOLD_MUTE" = 0 ]; then
		z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
	fi
	z_cmd "ROUTE base=$Z_BT_SRC final=0x54 loudness=off bal=15 fad=15 bass=0 treble=0 aux_vol=$_bv mute=$Z_MUTED"
}

# Ask one question inside a test. STOP and REPEAT end the test.
z_part() {
	z_ask "$1" "$Z_TITLE" "$2"
	case "$Z_HIT" in
	stop|back) Z_RES=STOPPED; Z_AFTER=$Z_HIT; Z_ASKED=1; return 1 ;;
	repeat) Z_RES=OBSERVED; Z_AFTER=repeat; Z_ASKED=1; return 1 ;;
	skip)
		# SKIP ends a question sequence. Answers already given stay recorded.
		if [ "$1" = yesno ]; then
			Z_RES=SKIPPED
			Z_NOTE="$Z_NOTE skipped during questions"
			Z_ASKED=1
			return 1
		fi
		;;
	esac
	return 0
}

# Record one answer of a multi-question test.
z_answer() {
	echo "$(z_now) $Z_ID try=$Z_TRY answer $1=$Z_HIT" >> "$Z_OBS" || note_log_fail
	Z_NOTE="$Z_NOTE $1=$Z_HIT"
	case "$Z_HIT" in skip) ;; *) Z_USERANS=1 ;; esac
}

# Combine yes/no answers into one result.
z_combine() {
	Z_ASKED=1
	_yes=0
	_all=0
	for _x in "$@"; do
		_all=$((_all + 1))
		[ "$_x" = yes ] && _yes=$((_yes + 1))
	done
	if [ "$_yes" = "$_all" ]; then
		Z_RES=PASS
	elif [ "$_yes" -gt 0 ]; then
		Z_RES=PARTIAL
	else
		case " $* " in
		*" no "*) Z_RES=FAILED ;;
		*" partial "*) Z_RES=PARTIAL ;;
		*" unknown "*) Z_RES=UNKNOWN ;;
		*) Z_RES=OBSERVED ;;
		esac
	fi
}

a_btbase() {
	z_bt_setup audio || return 1
	Z_NOTE="factory BT 0x50 then 0x54 plus MCU 0x84; bt=$(z_bt_name)"
	z_result heard "!IS PHONE MUSIC AUDIBLE IN THE CABIN?
BLUETOOTH: $(z_bt_name)"
}
a_media() { z_media dac; }
a_mixer() { z_media mixer; }

a_pre() {
	z_media_setup dac || return 1
	z_busy "TONE STARTING WHILE MUTED"
	z_play_start 3 || { z_fail "playback did not become active"; return 1; }
	z_hold 1 || { z_fail "playback stopped before unmute"; return 1; }
	z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
	z_busy "UNMUTED DURING PLAYBACK"
	z_hold "$Z_HOLD_S" || { z_fail "playback stopped after unmute"; return 1; }
	z_play_end || { z_fail "playback or drain not verified"; return 1; }
	z_result heard "!DID YOU HEAR THE TONE AFTER UNMUTE?
$Z_NOTE"
}

a_mute() {
	z_media_setup dac || return 1
	z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
	z_busy "TONE PLAYING"
	z_play_start 8 || { z_fail "playback did not become active"; return 1; }
	z_hold "$Z_HOLD_S" || { z_fail "playback stopped"; return 1; }
	z_busy "MUTED WHILE TONE CONTINUES"
	z_tx 83 || { z_fail "MCU mute failed"; return 1; }
	z_hold "$Z_HOLD_S" || { z_fail "playback stopped during mute"; return 1; }
	z_busy "UNMUTED WHILE TONE CONTINUES"
	z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
	z_hold "$Z_HOLD_S" || { z_fail "playback stopped during unmute"; return 1; }
	z_play_end || { z_fail "playback or drain not verified"; return 1; }
	z_result ask "!DID MUTE SILENCE THE TONE AND UNMUTE BRING IT BACK?
$Z_NOTE"
}

z_vol() {
	z_live && echo "$1" > "$LOGROOT/audio.vol"
	z_audio apply
}

a_vol() {
	z_media_setup dac || return 1
	z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
	z_busy "VOLUME 20"
	z_play_start 8 || { z_fail "playback did not become active"; return 1; }
	z_hold "$Z_HOLD_S" || { z_fail "playback stopped"; return 1; }
	z_busy "VOLUME 12"
	z_vol 12 || { z_fail "volume change failed"; return 1; }
	z_hold "$Z_HOLD_S" || { z_fail "playback stopped during volume change"; return 1; }
	z_busy "VOLUME 20"
	z_vol 20 || { z_fail "volume restore failed"; return 1; }
	z_hold "$Z_HOLD_S" || { z_fail "playback stopped during volume change"; return 1; }
	z_play_end || { z_fail "playback or drain not verified"; return 1; }
	z_result ask "!DID THE TONE GET QUIETER AND THEN RETURN?
$Z_NOTE"
}

a_long() {
	z_media_setup dac || return 1
	z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
	z_busy "SUSTAINED PLAYBACK"
	z_play_start 6 || { z_fail "playback did not become active"; return 1; }
	z_hold $((Z_HOLD_S * 3)) || { z_fail "sustained playback stopped"; return 1; }
	z_audio snapshot during-sustained || { z_fail "snapshot failed"; return 1; }
	z_play_end || { z_fail "playback or drain not verified"; return 1; }
	z_result heard "!DID THE TONE PLAY STEADILY?
$Z_NOTE"
}

a_knob() {
	z_media_setup dac || return 1
	z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
	z_play_start 12 || { z_fail "playback did not become active"; return 1; }
	z_mark
	_kv=20
	_seen=$Z_I0
	_t0=$(z_ms)
	_chg=0
	z_flush_tap
	z_draw watch "$Z_TITLE" "TURN THE VOLUME KNOB WHILE THE TONE PLAYS
!VOLUME $_kv"
	while [ $(( $(z_ms) - _t0 )) -lt 16000 ]; do
		[ "$Z_STOP" = 1 ] && return 1
		_kh=
		if z_hit; then
			_kh=$Z_HIT
			case "$_kh" in
			done) ;;
			skip) Z_RES=SKIPPED; Z_NOTE="skipped during knob test"; Z_ASKED=1; return 1 ;;
			*) Z_RES=STOPPED; Z_AFTER=$_kh; Z_ASKED=1; return 1 ;;
			esac
		fi
		if z_live; then
			kill -0 "$Z_PLAYER" 2>/dev/null || break
			_upto=$(z_ev_last "$LOGROOT/input-events.log")
			_d=$(awk -v n="$_seen" -v u="$_upto" '$1=="EV" && $2>n && $2<=u && $5=="KNOB" && $7=="code=8"{split($8,a,"="); d-=a[2]} END{print d+0}' "$LOGROOT/input-events.log" 2>/dev/null)
			_seen=$_upto
			if [ "${_d:-0}" != 0 ]; then
				_nv=$((_kv + _d))
				[ "$_nv" -gt "$Z_VOLMAX" ] && _nv=$Z_VOLMAX
				[ "$_nv" -lt 1 ] && _nv=1
				if [ "$_nv" != "$_kv" ]; then
					z_pcm_hw || { z_fail "playback inactive during knob change"; return 1; }
					z_vol "$_nv" || { z_fail "knob volume change failed"; return 1; }
					_kv=$_nv
					_chg=$((_chg + 1))
					z_draw watch "$Z_TITLE" "TURN THE VOLUME KNOB WHILE THE TONE PLAYS
!VOLUME $_kv"
				fi
			fi
		fi
		[ -n "$_kh" ] && break
		z_pause 100000
	done
	z_capture
	if [ "$_kv" != "$Z_VOL0" ]; then
		z_vol "$Z_VOL0" || { z_fail "volume restore failed"; return 1; }
		z_cmd "VOLUME restored aux=$Z_VOL0"
	fi
	z_play_end || { z_fail "playback or drain not verified"; return 1; }
	Z_NOTE="$Z_NOTE knob_changes=$_chg"
	if z_live && [ "$_chg" = 0 ]; then
		z_fail "$Z_NOTE no knob change applied"
		return 1
	fi
	z_result ask "!DID THE KNOB CHANGE THE VOLUME?
CHANGES APPLIED: $_chg"
}

a_loud() {
	z_media_setup dac || return 1
	z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
	z_busy "MEDIA LOUDNESS OFF"
	z_play_start 8 || { z_fail "playback did not become active"; return 1; }
	z_hold "$Z_HOLD_S" || { z_fail "playback stopped"; return 1; }
	z_loud "$Z_MEDIA_SRC" 1 || { z_fail "media loudness on failed"; return 1; }
	z_busy "MEDIA LOUDNESS ON"
	z_hold "$Z_HOLD_S" || { z_fail "playback stopped during loudness"; return 1; }
	z_loud "$Z_MEDIA_SRC" 0 || { z_fail "media loudness off failed"; return 1; }
	z_busy "MEDIA LOUDNESS OFF"
	z_hold "$Z_HOLD_S" || { z_fail "playback stopped during loudness"; return 1; }
	z_play_end || { z_fail "playback or drain not verified"; return 1; }
	Z_NOTE="$Z_NOTE loudness off on off from base=$Z_MEDIA_SRC"
	z_result heard "!DID YOU HEAR THE TONE WITH LOUDNESS ON?
$Z_NOTE"
}

run_0103_gain() {
	z_step a_fgain "LINUX SPEAKER TONE" "!Listen for a steady two-second beep. A click or pop alone is BLIP ONLY. If unsure, tap SKIP." a_fgain
}

run_0103_audio() {
	z_step a_btbase "AUDIO: BLUETOOTH BASELINE" "Play music on the connected phone. This reapplies the Bluetooth route heard on 0102." a_btbase
	z_step a_media "AUDIO: LINUX MEDIA" "A two second tone plays on the factory media route 0x49 then 0x4D." a_media
	z_step a_pre "AUDIO: PLAY BEFORE UNMUTE" "The tone starts while muted and is unmuted during playback." a_pre
	z_step a_mixer "AUDIO: MIXER ROUTE" "A two second tone plays through the codec mixer route." a_mixer
	z_step a_mute "AUDIO: MUTE AND UNMUTE" "A continuous tone is muted and then unmuted." a_mute
	z_step a_vol "AUDIO: VOLUME STEPS" "A continuous tone goes from volume 20 to 12 and back to 20. Only the AuxDevice volume changes." a_vol
	z_step a_knob "AUDIO: VOLUME KNOB" "Turn the volume knob while a continuous tone plays. The factory range goes up to 39. Volume returns to 20 afterward." a_knob
	z_step a_loud "AUDIO: MEDIA LOUDNESS" "A continuous tone plays while loudness is turned on and off from the media base source 0x49." a_loud
	z_step a_long "AUDIO: SUSTAINED" "A continuous tone plays for several seconds." a_long
	z_step a_fgain "AUDIO: FACTORY GAIN COMPARISON" "Linux Audio Factory Gain Comparison. Bluetooth baseline, then a Linux tone. Gain rises only after a separate confirmation and always returns to the reference." a_fgain
}

# ---------- speakers and EQ over Bluetooth music ----------

# Leave Bluetooth music playing between speaker tests.
k_keep_ok() {
	[ "$Z_KEEP" = 1 ] && z_going && [ "$Z_SAFE" = 1 ] && [ "$Z_MUTED" = 0 ] &&
		[ "$Z_STAGE" = audio ] && [ "$Z_TONE" = 0 ] && [ "$Z_LOUD" = 0 ] && [ "$_src_rc" = 0 ] || return 1
	case "$Z_AFTER" in stop|back) return 1 ;; esac
	case "$Z_RES" in FAILED|STOPPED|NOT_AVAILABLE) return 1 ;; esac
	return 0
}

k_up() {
	if z_live; then
		case "$(z_st bt)" in
		3|5|-1) ;;
		*) z_na "Bluetooth music unavailable: $(z_bt_name)"; return 1 ;;
		esac
	fi
	if [ "$Z_KEPT" = 1 ] && [ "$Z_STAGE" = audio ] && [ "$Z_MUTED" = 0 ]; then
		Z_KEPT=0
		z_cmd "KEEP reused bluetooth route base=$Z_BT_SRC"
		return 0
	fi
	z_bt_setup audio
}

k_center() {
	z_aux plan-speakers --bal 15 --fad 15 || { z_fail "speaker center restore failed"; return 1; }
	z_cmd "SPEAKERS restored bal=15 fad=15"
}

k_name() {
	case "$1" in
	fl) echo "FRONT LEFT" ;;
	fr) echo "FRONT RIGHT" ;;
	rl) echo "REAR LEFT" ;;
	rr) echo "REAR RIGHT" ;;
	left) echo "LEFT SPEAKERS" ;;
	right) echo "RIGHT SPEAKERS" ;;
	front) echo "FRONT SPEAKERS" ;;
	rear) echo "REAR SPEAKERS" ;;
	*) echo "ALL SPEAKERS" ;;
	esac
}

# Write the listener-verified channel mapping for production use.
k_channels() {
	[ -f "$LOGROOT/speaker-map.log" ] || return 0
	awk -v b="$REV" -v md="$Z_MODE" '
	{
		delete f
		for (i = 2; i <= NF; i++) { split($i, kv, "="); f[kv[1]] = kv[2] }
		if (f["open"] ~ /^(80|A0|C0|E0)$/ && f["answer"] != "skip") {
			ch = f["open"]
			if (!(ch in got)) order[++n] = ch
			got[ch] = f["heard"]; ans[ch] = f["answer"]; exp_[ch] = f["expected"]
		}
	}
	END {
		printf "# Speaker channel mapping recorded by %s mode=%s\n", b, md
		split("80 A0 C0 E0", all, " ")
		ok = (md == "hardware")
		for (i = 1; i <= 4; i++) {
			ch = all[i]
			if (!(ch in got)) { printf "channel_%s=unverified\n", ch; ok = 0; continue }
			g = got[ch]
			if (g ~ /^(fl|fr|rl|rr)$/) {
				printf "channel_%s=%s\n", ch, g
				if (g in used) ok = 0
				used[g] = 1
			} else {
				printf "channel_%s=unverified_%s\n", ch, g
				ok = 0
			}
		}
		printf "verified=%d\n", ok
	}' "$LOGROOT/speaker-map.log" > "$LOGROOT/speaker-channels.conf.tmp" &&
		mv "$LOGROOT/speaker-channels.conf.tmp" "$LOGROOT/speaker-channels.conf" || note_log_fail
}

k_where() {
	k_up || return 1
	z_aux plan-speakers --bal "$K_BAL" --fad "$K_FAD" || { z_fail "speaker setting failed"; return 1; }
	z_cmd "SPEAKERS bal=$K_BAL fad=$K_FAD open=$K_OPEN expected=$K_EXP"
	_kn=$(k_name "$K_EXP")
	z_part spk "!IS THE MUSIC COMING FROM $_kn?
>LOCATION CONFIRMED BY LISTENING ON 0104.
>PROCESSOR CHANNELS: $K_OPEN
>BALANCE $K_BAL  FADE $K_FAD
>BLUETOOTH: $(z_bt_name)" || return 1
	_ka=$Z_HIT
	_kh=$_ka
	case "$_ka" in
	correct) _kh=$K_EXP ;;
	wrong)
		z_part "$K_LAY" "!WHERE DO YOU ACTUALLY HEAR THE MUSIC?
>EXPECTED: $_kn
>PROCESSOR CHANNELS: $K_OPEN" || return 1
		_kh=$Z_HIT
		;;
	esac
	Z_RES=$(z_cat_of "$_ka")
	Z_ASKED=1
	[ "$_ka" = skip ] || Z_USERANS=1
	Z_NOTE="open=$K_OPEN bal=$K_BAL fad=$K_FAD expected=$K_EXP answer=$_ka heard=$_kh"
	echo "$(z_now) $Z_ID try=$Z_TRY $Z_NOTE" >> "$LOGROOT/speaker-map.log" || note_log_fail
	k_channels
	k_center
}

k_mapped() {
	_km=$(sed -n "s/^channel_$1=//p" /etc/zcd-speaker-map.conf 2>/dev/null)
	case "$_km" in fl|fr|rl|rr) echo "$_km" ;; *) echo "$2" ;; esac
}

# k_spot id expected layout bal fad open
k_spot() {
	K_EXP=$2
	K_LAY=$3
	K_BAL=$4
	K_FAD=$5
	K_OPEN=$6
	_kt=$(k_name "$2")
	z_step "$1" "SPEAKER: $_kt" "Bluetooth music plays on processor channels $6, confirmed at $_kt on 0104. Confirm or correct the location. The speakers return to center afterward." k_where
}

k_base() {
	k_up || return 1
	Z_NOTE="BT base=$Z_BT_SRC final=0x54 centered neutral aux_vol=$Z_VOL0 bt=$(z_bt_name)"
	z_result heard "!IS PHONE MUSIC AUDIBLE FROM ALL CABIN SPEAKERS?
BLUETOOTH: $(z_bt_name)"
}

k_restore() {
	k_up || return 1
	z_aux plan-speakers --bal 0 --fad 30 || { z_fail "speaker setting failed"; return 1; }
	z_cmd "SPEAKERS bal=0 fad=30 open=80"
	k_listen "!ONE SPEAKER IS PLAYING" || return 1
	k_center || return 1
	Z_NOTE="restored bal=15 fad=15 open=80+C0+A0+E0"
	z_result ask "!DID ALL SPEAKERS RETURN?"
}

# Hold one setting while the listener compares it.
k_listen() {
	z_part watch "$1
>BLUETOOTH: $(z_bt_name)
Tap DONE when you have listened." || return 1
	if [ "$Z_HIT" = skip ]; then
		Z_RES=SKIPPED
		Z_NOTE="skipped while listening"
		Z_ASKED=1
		return 1
	fi
	return 0
}

# Manual adjustment. k_adjust name value min max default apply
# apply receives the new value. Leaves K_VAL, K_LO and K_HI.
k_adjust() {
	_an=$1
	K_VAL=$2
	_amin=$3
	_amax=$4
	_adef=$5
	_aapply=$6
	K_LO=$K_VAL
	K_HI=$K_VAL
	K_MOVES=0
	while :; do
		z_part adjust "!$_an: $K_VAL
>RANGE $_amin TO $_amax
>BLUETOOTH: $(z_bt_name)
Adjust while the music plays. Tap DONE when finished." || return 1
		case "$Z_HIT" in
		done) return 0 ;;
		skip) Z_RES=SKIPPED; Z_NOTE="skipped while adjusting"; Z_ASKED=1; return 1 ;;
		down5) _av=$((K_VAL - 5)) ;;
		down) _av=$((K_VAL - 1)) ;;
		up) _av=$((K_VAL + 1)) ;;
		up5) _av=$((K_VAL + 5)) ;;
		reset) _av=$_adef ;;
		*) continue ;;
		esac
		[ "$_av" -lt "$_amin" ] && _av=$_amin
		[ "$_av" -gt "$_amax" ] && _av=$_amax
		[ "$_av" = "$K_VAL" ] && continue
		"$_aapply" "$_av" || { z_fail "$_an change failed"; return 1; }
		K_VAL=$_av
		K_MOVES=$((K_MOVES + 1))
		[ "$K_VAL" -lt "$K_LO" ] && K_LO=$K_VAL
		[ "$K_VAL" -gt "$K_HI" ] && K_HI=$K_VAL
	done
}

k_set_tone() {
	z_aux "plan-$K_PLAN" --step "$1" || return 1
	z_cmd "TONE $K_PLAN=$1"
}

k_tone() {
	k_up || return 1
	Z_TONE=1
	k_listen "!$K_NAME NEUTRAL 0" || return 1
	k_set_tone 7 || { z_fail "$K_PLAN change failed"; return 1; }
	k_listen "!$K_NAME MAXIMUM 7" || return 1
	k_set_tone -7 || { z_fail "$K_PLAN change failed"; return 1; }
	k_listen "!$K_NAME MINIMUM -7" || return 1
	k_set_tone 0 || { z_fail "$K_PLAN restore failed"; return 1; }
	k_adjust "$K_NAME" 0 -7 7 0 k_set_tone || return 1
	k_set_tone 0 || { z_fail "$K_PLAN restore failed"; return 1; }
	Z_TONE=0
	z_cmd "TONE restored $K_PLAN=0"
	Z_NOTE="$K_PLAN 0 7 -7 0 manual=$K_LO..$K_HI moves=$K_MOVES"
	z_result ask "!DID THE $K_NAME CHANGE WITH EACH SETTING?
$K_NAME is back at neutral."
}

k_bass() { K_PLAN=bass; K_NAME=BASS; k_tone; }
k_treble() { K_PLAN=treble; K_NAME=TREBLE; k_tone; }

k_set_bal() {
	z_aux plan-speakers --bal "$1" --fad 15 || return 1
	z_cmd "BALANCE $1"
}

k_set_fad() {
	z_aux plan-speakers --bal 15 --fad "$1" || return 1
	z_cmd "FADE $1"
}

k_axis() {
	k_up || return 1
	k_adjust "$K_NAME" 15 0 30 15 "$K_SET" || return 1
	k_center || return 1
	Z_NOTE="$K_NAME manual=$K_LO..$K_HI moves=$K_MOVES restored=15"
	z_result ask "!DID THE SOUND MOVE AS YOU ADJUSTED $K_NAME?
$K_NAME is back at center."
}

k_balance() { K_NAME=BALANCE; K_SET=k_set_bal; k_axis; }
k_fade() { K_NAME=FADE; K_SET=k_set_fad; k_axis; }

k_loud() {
	k_up || return 1
	k_listen "!LOUDNESS OFF" || return 1
	z_loud "$Z_BT_SRC" 1 || { z_fail "loudness on failed"; return 1; }
	k_listen "!LOUDNESS ON" || return 1
	z_loud "$Z_BT_SRC" 0 || { z_fail "loudness off failed"; return 1; }
	k_listen "!LOUDNESS OFF AGAIN" || return 1
	z_loud "$Z_BT_SRC" 1 || { z_fail "loudness on failed"; return 1; }
	k_listen "!LOUDNESS ON AGAIN" || return 1
	z_loud "$Z_BT_SRC" 0 || { z_fail "loudness off failed"; return 1; }
	Z_NOTE="loudness off on off on off from base=$Z_BT_SRC"
	z_result ask "!DID LOUDNESS ON SOUND DIFFERENT FROM OFF BOTH TIMES?
Loudness is off again."
}

k_neutral() {
	z_aux plan-eq --preset 0 || { z_fail "EQ restore failed"; return 1; }
	Z_TONE=0
	z_cmd "EQ restored preset=0 bass=0 treble=0"
}

k_eq() {
	k_up || return 1
	k_listen "!EQ NEUTRAL" || return 1
	Z_TONE=1
	z_aux plan-eq --preset "$K_EQ" || { z_fail "EQ preset failed"; return 1; }
	z_cmd "EQ preset=$K_EQ $K_EQV"
	k_listen "!EQ $K_EQN
>$K_EQV" || return 1
	k_neutral || return 1
	Z_NOTE="eq=$K_EQN preset=$K_EQ $K_EQV restored neutral"
	z_result ask "!DID $K_EQN SOUND DIFFERENT FROM NEUTRAL?
EQ is back at neutral."
}

k_preset() {
	K_EQ=$2
	K_EQN=$3
	K_EQV=$4
	z_step "$1" "EQ: $3" "Bluetooth music plays with the factory $3 preset, then returns to neutral." k_eq
}

k_flat() {
	k_up || return 1
	Z_TONE=1
	z_aux plan-eq --preset 2 || { z_fail "EQ preset failed"; return 1; }
	z_cmd "EQ preset=2 bass=4 treble=6"
	k_listen "!ROCK EQ FOR COMPARISON" || return 1
	k_neutral || return 1
	k_listen "!FLAT EQ
>BASS 0 TREBLE 0" || return 1
	Z_NOTE="eq=FLAT preset=0 bass=0 treble=0"
	z_result ask "!DID FLAT EQ SOUND NEUTRAL AFTER ROCK?"
}

k_user() {
	k_up || return 1
	Z_TONE=1
	K_PLAN=bass
	k_adjust "USER BASS" 0 -7 7 0 k_set_tone || return 1
	_ub=$K_VAL
	K_PLAN=treble
	k_adjust "USER TREBLE" 0 -7 7 0 k_set_tone || return 1
	_ut=$K_VAL
	z_cmd "EQ user bass=$_ub treble=$_ut"
	k_listen "!USER EQ
>BASS $_ub TREBLE $_ut" || return 1
	z_aux plan-eq --preset 1 || { z_fail "EQ preset failed"; return 1; }
	k_listen "!CLASSIC EQ FOR COMPARISON" || return 1
	# Factory firmware reapplies the user's own bass and treble for User.
	z_aux plan-bass --step "$_ub" && z_aux plan-treble --step "$_ut" || { z_fail "user EQ restore failed"; return 1; }
	z_cmd "EQ user reapplied bass=$_ub treble=$_ut"
	k_listen "!USER EQ AGAIN
>BASS $_ub TREBLE $_ut" || return 1
	k_neutral || return 1
	Z_NOTE="eq=USER bass=$_ub treble=$_ut restored neutral"
	z_result ask "!DID YOUR USER EQ RETURN AFTER CLASSIC?
EQ is back at neutral."
}

k_vol() {
	k_up || return 1
	k_listen "!VOLUME $Z_VOL0" || return 1
	z_auxvol 12 || { z_fail "volume change failed"; return 1; }
	k_listen "!VOLUME 12" || return 1
	z_auxvol "$Z_VOL0" || { z_fail "volume restore failed"; return 1; }
	k_adjust "VOLUME" "$Z_VOL0" 0 "$Z_VOLMAX" "$Z_VOL0" z_auxvol || return 1
	z_auxvol "$Z_VOL0" || { z_fail "volume restore failed"; return 1; }
	z_cmd "VOLUME restored aux=$Z_VOL0"
	Z_NOTE="aux volume $Z_VOL0 12 $Z_VOL0 manual=$K_LO..$K_HI moves=$K_MOVES"
	z_result ask "!DID THE MUSIC VOLUME FOLLOW EACH CHANGE?
Volume is back at $Z_VOL0."
}

run_0103_speakers() {
	Z_KEEP=1
	z_step k_base "SPEAKERS: ALL CENTERED" "Play familiar music on the connected phone. The music keeps playing through the speaker and EQ tests." k_base
	# Verified physical mapping from /etc/zcd-speaker-map.conf.
	k_spot k_c80 "$(k_mapped 80 fl)" where 0 30 80
	k_spot k_ca0 "$(k_mapped A0 fr)" where 30 30 A0
	k_spot k_cc0 "$(k_mapped C0 rl)" where 0 0 C0
	k_spot k_ce0 "$(k_mapped E0 rr)" where 30 0 E0
	k_spot k_bal0 left side 0 15 "80+C0"
	k_spot k_bal30 right side 30 15 "A0+E0"
	k_spot k_fad30 front side 15 30 "80+A0"
	k_spot k_fad0 rear side 15 0 "C0+E0"
	z_step k_restore "SPEAKERS: RESTORE ALL" "One speaker plays, then all speakers are restored." k_restore
	z_step k_vol "SPEAKERS: VOLUME" "Volume goes from 20 to 12 and back. You can then adjust it yourself from 0 to 39. It returns to 20 afterward." k_vol
	z_step k_bass "EQ: BASS" "Bass goes to 7 and -7. You can then adjust it yourself. It returns to 0 afterward." k_bass
	z_step k_treble "EQ: TREBLE" "Treble goes to 7 and -7. You can then adjust it yourself. It returns to 0 afterward." k_treble
	z_step k_balance "EQ: BALANCE" "Adjust balance from 0 to 30. It returns to center afterward." k_balance
	z_step k_fade "EQ: FADE" "Adjust fade from 0 to 30. It returns to center afterward." k_fade
	z_step k_loud "EQ: LOUDNESS" "Loudness is turned on and off twice." k_loud
	z_step k_flat "EQ: FLAT" "Compares Rock with flat EQ." k_flat
	z_step k_user "EQ: USER" "Set your own bass and treble, compare with Classic, and return to your setting." k_user
	k_preset k_classic 1 CLASSIC "bass=3 treble=1"
	k_preset k_rock 2 ROCK "bass=4 treble=6"
	k_preset k_pop 3 POP "bass=0 treble=4"
	Z_KEEP=0
	z_cleanup || { z_nav stop; return 1; }
	z_absent k_rca "RCA and subwoofer outputs need separately connected equipment"
}

# ---------- bluetooth ----------

z_privacy() {
	if [ "$Z_SENS" = 1 ]; then
		echo "SENSITIVE CAPTURE IS ON. Phone numbers, names, contacts and track text are saved to the SD card."
	else
		echo "Phone numbers, names, contacts and track text are blanked in the saved logs. Only lengths and counts are kept."
	fi
}

# 0x33 and 0x34 carry minutes in the high byte and seconds in the low byte.
z_mmss() {
	_tw=$(z_st "$1")
	if [ "$_tw" -lt 0 ]; then
		echo "--:--"
	else
		printf '%d:%02d\n' $((_tw >> 8)) $((_tw & 255))
	fi
}

z_meta() {
	[ -f "$Z_TMP/meta" ] && sed -n "s/^$1=//p" "$Z_TMP/meta"
	return 0
}

z_bt_feed() {
	echo ">BLUETOOTH: $(z_bt_name)"
	if [ -f "$Z_TMP/meta" ]; then
		sed -n 's/^19=\(..*\)/>PHONE: \1/p; s/^30=\(..*\)/>TITLE: \1/p; s/^31=\(..*\)/>ARTIST: \1/p; s/^32=\(..*\)/>ALBUM: \1/p; s/^15=\(..*\)/>CALLER: \1/p' "$Z_TMP/meta"
	fi
	echo ">TIME: $(z_mmss w34) / $(z_mmss w33)"
	z_feed 3
}

z_bt_watch() {
	z_watch "$1" "$Z_WATCH_S" z_bt_feed || return 1
	Z_NOTE="bt=$(z_bt_name) events=$Z_COUNT"
	z_result ask "!$2
BLUETOOTH: $(z_bt_name)
EVENTS: $Z_COUNT"
}

b_connect() { z_bt_watch "Connect the phone to CAR-KIT. Tap DONE when connected." "DID THE PHONE CONNECT?"; }
b_seek() { z_bt_watch "Seek forward and back on the phone. Tap DONE." "DID THE PLAYBACK TIME FOLLOW THE SEEK?"; }
b_manual() { z_bt_watch "Change the track on the phone. Tap DONE." "DID THE METADATA CHANGE WITH THE TRACK?"; }

b_auto() {
	z_watch "Do not touch the phone. Wait for it to reconnect to CAR-KIT by itself. Tap DONE when connected." "$Z_WATCH_S" z_bt_feed || return 1
	_bf=$(z_st bt_first_ms)
	Z_NOTE="first_connected_ms=$_bf first_state=$(z_st bt_first) now=$(z_bt_name) events=$Z_COUNT"
	_bs=NONE
	if [ "$_bf" -ge 0 ]; then
		Z_EVID="bt_connected_at_ms=$_bf"
		_bs="$((_bf / 1000)) S AFTER BOOT"
	fi
	z_part yesno "!DID THE PHONE RECONNECT BY ITSELF WITHOUT MANUAL SELECTION?
>NOW: $(z_bt_name)
>FIRST CONNECTION REPORT: $_bs" || return 1
	z_answer auto_reconnect
	z_combine "$Z_HIT"
	if z_live && [ "$_bf" -lt 0 ] && [ "$Z_RES" = PASS ]; then
		Z_RES=PARTIAL
		Z_NOTE="$Z_NOTE no MCU connection report"
	fi
}

b_meta() {
	z_watch "Compare each field shown here with the phone. Tap DONE." "$Z_WATCH_S" z_bt_feed || return 1
	Z_NOTE="bt=$(z_bt_name) events=$Z_COUNT duration=$(z_mmss w33) position=$(z_mmss w34)"
	_ma=
	for _mf in title:30 artist:31 album:32 duration:w33 position:w34; do
		_mk=${_mf%:*}
		_ms=${_mf#*:}
		case "$_ms" in
		w3*) _mv=$(z_mmss "$_ms") ;;
		*) _mv=$(z_meta "$_ms") ;;
		esac
		z_part yesno "!IS THE $_mk CORRECT?
>${_mv:-NOT RECEIVED}" || return 1
		z_answer "$_mk"
		_ma="$_ma $Z_HIT"
	done
	# shellcheck disable=SC2086
	z_combine $_ma
}
b_disc() { z_bt_watch "Disconnect Bluetooth on the phone. Tap DONE." "DID THE STATE SHOW NOT CONNECTED?"; }
b_reconn() { z_bt_watch "Reconnect the phone. Tap DONE." "DID THE PHONE RECONNECT?"; }

b_play() {
	z_bt_setup bt || return 1
	Z_NOTE="factory BT route plus 0x84; bt=$(z_bt_name)"
	z_result heard "!IS PHONE MUSIC AUDIBLE?
BLUETOOTH: $(z_bt_name)"
}

z_bt_cmd() {
	z_bt_ready || return 1
	z_bt_setup bt || return 1
	# Ask now if the state went stale while the route was prepared.
	if [ -z "$Z_BTCONF" ] && z_live && ! z_bt_up; then
		case "$(z_st bt)" in
		3|5|-1) z_bt_ready || return 1 ;;
		esac
	fi
	z_mark
	z_tx "$1" || { z_fail "TX 0x$1 failed"; return 1; }
	z_busy "COMMAND 0x$1 SENT"
	_t0=$(z_ms)
	while [ $(( $(z_ms) - _t0 )) -lt $((Z_HOLD_S * 1000)) ]; do
		z_poll_stop && return 1
		z_pause 100000
	done
	z_capture
	Z_NOTE="TX 0x$1 bt=$(z_bt_name) events=$Z_COUNT"
	z_result ask "!$2
$(z_bt_feed)"
}

b_pause() { z_bt_cmd 88 "DID THE MUSIC PAUSE?"; }
b_resume() { z_bt_cmd 88 "DID THE MUSIC RESUME?"; }
b_next() { z_bt_cmd 8a "DID THE NEXT TRACK START?"; }
b_prev() { z_bt_cmd 8b "DID THE PREVIOUS TRACK START?"; }

b_nav() {
	z_bt_setup bt || return 1
	z_watch "Keep music playing and play a Waze or Google Maps sample voice instruction on the phone. Tap DONE after the instruction ends." "$Z_WATCH_S" z_bt_feed || return 1
	Z_NOTE="bt=$(z_bt_name) events=$Z_COUNT aux_vol=$Z_VOL0"
	z_part yesno "!WERE THE NAVIGATION INSTRUCTIONS HEARD?" || return 1
	z_answer prompt
	_np=$Z_HIT
	z_part yesno "!WAS THE MUSIC VOLUME REDUCED?" || return 1
	z_answer duck
	_nd=$Z_HIT
	z_part yesno "!WAS THE MUSIC PAUSED?" || return 1
	z_answer paused
	_nz=$Z_HIT
	z_part yesno "!WERE THE NAVIGATION INSTRUCTIONS CLEAR?" || return 1
	z_answer clear
	_nc=$Z_HIT
	z_part yesno "!DID THE MUSIC RETURN AFTERWARD?" || return 1
	z_answer returned
	_nr=$Z_HIT
	z_part yesno "!WAS THE PREVIOUS VOLUME RESTORED?" || return 1
	z_answer recover
	# Either ducking or pausing is a valid way to make room for the prompt.
	_nm=$_nd
	[ "$_nz" = yes ] && _nm=yes
	z_combine "$_np" "$_nm" "$_nc" "$_nr" "$Z_HIT"
}

run_0103_bt() {
	z_step b_auto "BLUETOOTH: AUTOMATIC RECONNECT" "Checks whether the phone reconnects to CAR-KIT after boot without manual selection." b_auto
	z_step b_play "BLUETOOTH: MUSIC" "Start music on the phone. The cabin Bluetooth route is then opened." b_play
	z_step b_meta "BLUETOOTH: METADATA FIELDS" "Confirms title, artist, album, duration and playback position one at a time. $(z_privacy)" b_meta
	z_step b_nav "BLUETOOTH: NAVIGATION VOICE" "Optional. While parked, play a Waze or Google Maps sample voice instruction over Bluetooth music." b_nav
	if [ "${Z_FULL:-0}" = 1 ]; then
		log "0104 Bluetooth controls passed on 0103R2; available from the BLUETOOTH menu"
		return 0
	fi
	z_step b_connect "BLUETOOTH: CONNECT" "Observe the phone connecting to CAR-KIT." b_connect
	z_step b_pause "BLUETOOTH: PAUSE" "Sends the factory play/pause command 0x88." b_pause
	z_step b_resume "BLUETOOTH: RESUME" "Sends the factory play/pause command 0x88 again." b_resume
	z_step b_next "BLUETOOTH: NEXT" "Sends the factory next track command 0x8A." b_next
	z_step b_prev "BLUETOOTH: PREVIOUS" "Sends the factory previous track command 0x8B." b_prev
	z_step b_seek "BLUETOOTH: SEEK" "Observe the time reports while seeking on the phone." b_seek
	z_step b_manual "BLUETOOTH: PHONE TRACK CHANGE" "Observe a track change made on the phone." b_manual
	z_step b_disc "BLUETOOTH: DISCONNECT" "Observe a Bluetooth disconnect." b_disc
	z_step b_reconn "BLUETOOTH: RECONNECT" "Observe a Bluetooth reconnect." b_reconn
}

# ---------- telephone ----------

# Wait for a fresh matching call state.
z_call_wait() {
	_want=$1
	_what=$2
	z_flush_tap
	_t0=$(z_ms)
	_last=-10000
	[ "$Z_STOP" = 1 ] && return 1
	while ! z_call_is "$_want"; do
		[ "$Z_STOP" = 1 ] && return 1
		_n=$(z_ms)
		if [ $((_n - _last)) -ge 700 ]; then
			_last=$_n
			z_draw watch "$Z_TITLE" "$_what
!WAITING FOR A FRESH MATCHING CALL STATE
>NOW: $(z_bt_name)"
		fi
		if z_hit; then
			case "$Z_HIT" in
			done) z_na "no matching call state: $(z_bt_name)"; return 1 ;;
			skip) Z_RES=SKIPPED; Z_NOTE="skipped while waiting for call"; Z_ASKED=1; return 1 ;;
			*) Z_RES=STOPPED; Z_AFTER=$Z_HIT; Z_ASKED=1; return 1 ;;
			esac
		fi
		if [ $((_n - _t0)) -ge $((Z_WATCH_S * 1000)) ]; then
			z_na "no matching call state: $(z_bt_name)"
			return 1
		fi
		z_pause 50000
	done
}

z_call_log() {
	z_cmd "CALLROUTE $1 base=$Z_BT_SRC final=0x54 aux_vol=${Z_CVOL:-$Z_VOL0} mute=$Z_MUTED bt=$(z_st bt) call=$(z_st call) reason=$Z_MUTEWHY mcu_flags=$(z_st flags)"
}

# Factory app_bt opens source 0x50 and unmutes for every call state.
z_call_route() {
	Z_CVOL=${1:-$Z_VOL0}
	z_cmd "CALLROUTE before mute=$Z_MUTED bt=$(z_st bt) call=$(z_st call) reason=$Z_MUTEWHY user_mute=$Z_USERMUTE"
	z_bt_setup phone "OPENING THE TELEPHONE CALL ROUTE" "$Z_CVOL" || return 1
	if [ "$Z_MUTED" != 0 ]; then
		z_fail "call route still muted"
		return 1
	fi
	z_call_log open
	# No host microphone path was found in the factory Bluetooth app.
	z_cmd "MICROUTE host=none factory_host_route=not_found"
}

# Require a deliberate tap before each call command.
z_call_cmd() {
	_cc=$1
	_ck=$3
	_cp=$4
	z_call_wait "$2" "$5" || return 1
	z_ask consent "$Z_TITLE" "!CALL STATE: $(z_bt_name)
Send command 0x$_cc once?"
	case "$Z_HIT" in
	run) ;;
	skip) Z_RES=SKIPPED; Z_NOTE="call command not confirmed"; Z_ASKED=1; return 1 ;;
	*) Z_RES=STOPPED; Z_AFTER=$Z_HIT; Z_ASKED=1; return 1 ;;
	esac
	z_call_is "$_want" || { z_na "call state changed before send"; return 1; }
	if [ -n "${6:-}" ]; then
		z_call_route || return 1
		z_call_is "$_want" || { z_na "call state changed before send"; return 1; }
	else
		z_arm phone || return 1
	fi
	z_mark
	z_tx "$_cc" "$_ck" "$_cp" || { z_fail "TX 0x$_cc failed"; return 1; }
	z_busy "COMMAND 0x$_cc SENT"
	_t0=$(z_ms)
	while [ $(( $(z_ms) - _t0 )) -lt $((Z_HOLD_S * 1000)) ]; do
		z_poll_stop && return 1
		z_pause 100000
	done
	z_capture
	[ -n "${6:-}" ] && z_call_log "after-0x$_cc"
	Z_NOTE="TX 0x$_cc after=$(z_bt_name) events=$Z_COUNT"
}

p_in() {
	z_watch "Have a consenting caller call the phone. Tap DONE while it rings." "$Z_WATCH_S" z_bt_feed || return 1
	Z_NOTE="bt=$(z_bt_name) events=$Z_COUNT"
	if z_live && ! z_call_is "2 3 4 6"; then
		z_na "no fresh call state reported: $(z_bt_name)"
		return 1
	fi
	z_result ask "!WAS THE INCOMING CALL REPORTED?
NOW: $(z_bt_name)"
}
p_reject() { z_call_cmd 86 "2" call "" "Start an incoming call." && z_result ask "!DID THE CALL GET REJECTED?
NOW: $(z_bt_name)"; }
p_answer() { z_call_cmd 87 "2" call "" "Start another incoming call." audio && z_result ask "!WAS THE CALL ANSWERED?
NOW: $(z_bt_name)"; }

# Two-way call audio needs both directions confirmed by the user.
z_twoway() {
	z_part yesno "!CAN YOU HEAR THE CALLER THROUGH THE CAR SPEAKERS?
>CALL: $(z_bt_name)" || return 1
	z_answer heard_caller
	Z_HEARD=$Z_HIT
	z_part yesno "!CAN THE CALLER HEAR YOU THROUGH THE RADIO MICROPHONE?
>CALL: $(z_bt_name)" || return 1
	z_answer caller_heard
	Z_MIC=$Z_HIT
	z_call_log answered
}

p_audio() {
	z_call_wait 4 "Keep the call active." || return 1
	z_call_route || return 1
	z_call_is 4 || { z_na "call ended while opening the call route"; return 1; }
	Z_NOTE="call route base=$Z_BT_SRC final=0x54 aux_vol=$Z_CVOL unmute=0x84"
	Z_EVID="call_state=4"
	z_part yesno "!IS CAR-KIT SELECTED AS THE CALL AUDIO OUTPUT ON THE PHONE?
>CALL ROUTE OPEN, VOLUME $Z_CVOL, UNMUTED
>CALL: $(z_bt_name)" || return 1
	z_answer output
	z_call_log output-checked
	z_twoway || return 1
	z_combine "$Z_HEARD" "$Z_MIC"
}
p_key() { z_call_cmd 8c "4" keypad 1 "Keep the call active." audio && z_result ask "!WAS KEYPAD DIGIT 1 SENT?
NOW: $(z_bt_name)"; }
p_xfer() {
	z_call_cmd 93 "4" call "" "Keep the call active." audio || return 1
	z_part yesno "!DID CALL AUDIO MOVE TO THE PHONE?" || return 1
	z_answer to_phone
	_x1=$Z_HIT
	z_call_wait 4 "Wait for the call state to return." || return 1
	z_part consent "!SWITCH CALL AUDIO BACK TO THE RADIO?
Send command 0x93 once?" || return 1
	if [ "$Z_HIT" != run ]; then
		Z_RES=PARTIAL
		Z_ASKED=1
		return 0
	fi
	z_call_is 4 || { z_na "call state changed before send"; return 1; }
	z_tx 93 call || { z_fail "TX 0x93 failed"; return 1; }
	z_call_log back-0x93
	z_part yesno "!DID CALL AUDIO RETURN TO THE RADIO?" || return 1
	z_answer to_radio
	z_combine "$_x1" "$Z_HIT"
}
p_end() { z_call_cmd 85 "3 4 6" call "" "Keep the call active." && z_result ask "!DID THE CALL END?
NOW: $(z_bt_name)"; }
p_return() {
	z_bt_setup phone || return 1
	Z_NOTE="music after call; $(z_bt_name)"
	z_result heard "!DID PHONE MUSIC RETURN AFTER THE CALL?"
}

# ---------- automatic call handling ----------

# Open one audio source at a given volume.
z_src_open() {
	# z_src_open source volume
	# A user mute keeps the MCU muted while the route is prepared.
	Z_HOLD_MUTE=$Z_USERMUTE
	case "$1" in
	bt)
		z_bt_setup phone "OPENING BLUETOOTH MUSIC" "$2" || { Z_HOLD_MUTE=0; return 1; }
		;;
	fm)
		z_fm_up phone "$2" || { Z_HOLD_MUTE=0; return 1; }
		;;
	linux)
		z_media_setup dac 15 15 phone || { Z_HOLD_MUTE=0; return 1; }
		if [ "$2" != "$Z_VOL0" ]; then
			z_vol "$2" || { Z_HOLD_MUTE=0; z_fail "Linux volume failed"; return 1; }
		fi
		if [ "$Z_HOLD_MUTE" = 0 ]; then
			z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
		fi
		z_play_start 15 || { Z_HOLD_MUTE=0; z_fail "playback did not become active"; return 1; }
		;;
	menu)
		z_arm phone || { Z_HOLD_MUTE=0; return 1; }
		;;
	esac
	Z_HOLD_MUTE=0
	z_cmd "SOURCE open $1 vol=$2 mute=$Z_MUTED reason=$Z_MUTEWHY mcu_flags=$(z_st flags)"
}

# Close the open source while muted and keep the phone stage armed.
z_src_close() {
	[ "$Z_STAGE" = phone ] || z_arm phone || return 1
	z_tx 83 || { z_fail "MCU mute failed"; return 1; }
	if [ -n "$Z_PLAYER" ]; then
		_snote=$Z_NOTE
		z_play_end || { z_fail "$_snote playback or drain not verified"; return 1; }
		Z_NOTE=$_snote
		z_cmd "SOURCE player stopped"
	fi
	if [ "$Z_FM" = 1 ]; then
		z_fm stop || { z_fail "FM stop failed"; return 1; }
		Z_FM=0
	fi
	if [ "$Z_AUDIO" = 1 ]; then
		z_audio stop || { z_fail "audio stop failed"; return 1; }
		Z_AUDIO=0
	elif [ "$Z_AUXON" = 1 ]; then
		z_aux plan-mute || { z_fail "AuxDevice mute failed"; return 1; }
	fi
	z_cmd "SOURCE closed $1"
}

z_src_vol() {
	if [ "$1" = linux ]; then
		z_vol "$2" || return 1
		z_cmd "VOLUME aux=$2 range=0-$Z_VOLMAX codec_gain=held"
	elif [ "$1" = menu ]; then
		z_cmd "VOLUME stored aux=$2"
	else
		z_auxvol "$2"
	fi
}

z_src_mute() {
	# z_src_mute source 1|0
	if [ "$2" = 1 ]; then
		Z_USERMUTE=1
		z_tx 83 || return 1
		z_cmd "MUTE user on"
	else
		Z_USERMUTE=0
		if [ "$1" != menu ]; then
			z_tx 84 || return 1
		else
			Z_MUTEWHY=cleanup
		fi
		z_cmd "MUTE user off"
	fi
}

z_src_name() {
	case "$1" in
	bt) echo "BLUETOOTH MUSIC" ;;
	fm) echo "FM 106.7" ;;
	linux) echo "LINUX AUDIO" ;;
	*) echo "MAIN MENU" ;;
	esac
}

# Keep the Linux tone running while a call is awaited.
z_src_keep() {
	[ "$1" = linux ] && z_live || return 0
	if [ -n "$Z_PLAYER" ] && ! kill -0 "$Z_PLAYER" 2>/dev/null; then
		_snote=$Z_NOTE
		z_play_end || { z_fail "$_snote playback or drain not verified"; return 1; }
		Z_NOTE=$_snote
		z_play_start 15 || { z_fail "playback restart failed"; return 1; }
	fi
	return 0
}

# Hold a source open until a call arrives.
z_src_wait() {
	z_flush_tap
	_s0=$(z_ms)
	_sl=-10000
	while :; do
		[ "$Z_STOP" = 1 ] && return 1
		if ! z_live; then
			z_draw source "$Z_TITLE" "$P_WHAT"
			return 0
		fi
		z_call_is "$P_WANT" && return 0
		z_src_keep "$P_SRC" || return 1
		_sn=$(z_ms)
		if [ $((_sn - _sl)) -ge 700 ]; then
			_sl=$_sn
			z_draw source "$Z_TITLE" "$P_WHAT
!WAITING FOR A CALL. THE RADIO SWITCHES TO THE CALL BY ITSELF.
>SOURCE: $(z_src_name "$P_SRC")
>VOLUME $P_VOL  USER MUTE $Z_USERMUTE
>NOW: $(z_bt_name)"
		fi
		if z_hit; then
			case "$Z_HIT" in
			volup|voldown)
				_nv=$((P_VOL + 1))
				[ "$Z_HIT" = voldown ] && _nv=$((P_VOL - 1))
				if [ "$_nv" -ge 1 ] && [ "$_nv" -le "$Z_VOLMAX" ]; then
					z_src_vol "$P_SRC" "$_nv" || { z_fail "volume change failed"; return 1; }
					P_VOL=$_nv
				fi
				_sl=-10000
				;;
			mute)
				z_src_mute "$P_SRC" $((1 - Z_USERMUTE)) || { z_fail "mute change failed"; return 1; }
				_sl=-10000
				;;
			skip) Z_RES=SKIPPED; Z_NOTE="skipped while waiting for call"; Z_ASKED=1; return 1 ;;
			*) Z_RES=STOPPED; Z_AFTER=$Z_HIT; Z_ASKED=1; return 1 ;;
			esac
		fi
		if [ $((_sn - _s0)) -ge $((Z_WATCH_S * 2000)) ]; then
			z_na "no call arrived: $(z_bt_name)"
			return 1
		fi
		z_pause 50000
	done
}

# Send one call command chosen on the call page.
z_call_btn() {
	case "$1" in
	answer) _bc=87; _bw=2 ;;
	hangup)
		if z_live && [ "$(z_st call)" = 2 ]; then
			_bc=86; _bw=2
		else
			_bc=85; _bw="3 4 6"
		fi
		;;
	transfer) _bc=93; _bw=4 ;;
	esac
	if ! z_call_is "$_bw"; then
		z_cmd "CALLBTN $1 ignored state=$(z_bt_name)"
		return 0
	fi
	z_part consent "!CALL STATE: $(z_bt_name)
Send $1 command 0x$_bc once?" || return 1
	[ "$Z_HIT" = run ] || return 0
	z_call_is "$_bw" || { z_cmd "CALLBTN $1 ignored state changed"; return 0; }
	z_tx "$_bc" call || { z_fail "TX 0x$_bc failed"; return 1; }
	P_ACTS="$P_ACTS $1"
	z_call_log "after-0x$_bc"
}

# Run one call from the current source and restore that source afterward.
# Uses P_SRC and P_VOL.
z_call_cycle() {
	_pv=$P_VOL
	_pm=$Z_USERMUTE
	_pr=$Z_MUTEWHY
	_pc=$(z_st call)
	P_ACTS=
	P_SPOKE=0
	P_NUM=
	z_cmd "CALLCYCLE begin source=$P_SRC vol=$_pv user_mute=$_pm reason=$_pr call=$_pc"
	Z_EVID="call_state=$_pc"
	z_src_close "$P_SRC" || return 1
	_open=1
	if [ "$_pm" = 1 ]; then
		z_part consent "!A CALL ARRIVED WHILE YOU HAD AUDIO MUTED.
Open call audio for this call? Your mute returns after the call." || return 1
		if [ "$Z_HIT" != run ]; then
			_open=0
			z_cmd "CALLCYCLE user mute kept"
		fi
	fi
	if [ "$_open" = 1 ]; then
		Z_USERMUTE=0
		z_call_route "$Z_VOL0" || return 1
	fi
	z_flush_tap
	_c0=$(z_ms)
	_cl=-10000
	_gone=-1
	while :; do
		[ "$Z_STOP" = 1 ] && return 1
		_cn=$(z_ms)
		_cst=$(z_st call)
		if z_live; then
			if [ "$(z_st bt)" = 4 ]; then
				[ "$_cst" = 4 ] && P_SPOKE=1
				_num=$(z_meta 15)
				[ -n "$_num" ] && P_NUM=$_num
				_hb=$(z_st rx15_ms)
				if z_until call_until || { [ "$_hb" -ge 0 ] && [ $((_cn - _hb)) -lt 4000 ]; }; then
					_gone=-1
				elif [ "$_gone" -lt 0 ]; then
					_gone=$_cn
				elif [ $((_cn - _gone)) -ge 10000 ]; then
					z_cmd "CALLCYCLE call state expired"
					break
				fi
			else
				z_cmd "CALLCYCLE ended bt=$(z_st bt)"
				break
			fi
		else
			P_SPOKE=1
		fi
		if [ $((_cn - _cl)) -ge 700 ]; then
			_cl=$_cn
			_rt="CALL AUDIO OPEN VOLUME $Z_CVOL"
			[ "$Z_MUTED" = 1 ] && _rt="CALL AUDIO MUTED"
			z_draw call "$Z_TITLE" "!$(z_bt_name)
>CALLER NUMBER: ${P_NUM:-NOT RECEIVED}
>CALLER NAME: NOT SENT BY THE RADIO
>$_rt
>RETURNS TO: $(z_src_name "$P_SRC")
Answer on the radio or the phone. End the call when finished."
		fi
		if z_hit; then
			case "$Z_HIT" in
			done) z_cmd "CALLCYCLE left by user"; break ;;
			skip) Z_RES=SKIPPED; Z_NOTE="skipped during call"; Z_ASKED=1; return 1 ;;
			repeat) Z_RES=OBSERVED; Z_AFTER=repeat; Z_ASKED=1; return 1 ;;
			stop|back) Z_RES=STOPPED; Z_AFTER=$Z_HIT; Z_ASKED=1; return 1 ;;
			answer|hangup|transfer) z_call_btn "$Z_HIT" || return 1 ;;
			mute)
				if [ "$Z_MUTED" = 1 ]; then
					if [ "$_open" = 1 ]; then
						z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
					else
						Z_USERMUTE=0
						z_call_route "$Z_VOL0" || return 1
						_open=1
					fi
				else
					z_tx 83 || { z_fail "MCU mute failed"; return 1; }
				fi
				z_call_log mute-toggle
				;;
			volup|voldown)
				if [ "$_open" = 1 ]; then
					_nv=$((Z_CVOL + 1))
					[ "$Z_HIT" = voldown ] && _nv=$((Z_CVOL - 1))
					if [ "$_nv" -ge 1 ] && [ "$_nv" -le "$Z_VOLMAX" ]; then
						z_auxvol "$_nv" || { z_fail "volume change failed"; return 1; }
						Z_CVOL=$_nv
					fi
				fi
				;;
			esac
			_cl=-10000
		fi
		[ $((_cn - _c0)) -ge $(( ${ZCD_0103_IDLE_S:-600} * 1000 )) ] && { z_nav stop; return 1; }
		z_pause 50000
	done
	z_call_log closing
	z_src_close call || return 1
	Z_USERMUTE=$_pm
	if [ "$P_SRC" != menu ]; then
		z_src_open "$P_SRC" "$_pv" || return 1
	fi
	if [ "$_pm" = 1 ]; then
		Z_MUTEWHY=user
	elif [ "$P_SRC" = menu ]; then
		Z_MUTEWHY=cleanup
	fi
	z_cmd "CALLCYCLE restored source=$P_SRC vol=$_pv user_mute=$Z_USERMUTE mute=$Z_MUTED reason=$Z_MUTEWHY"
	Z_NOTE="call cycle source=$P_SRC first_call=$_pc spoke=$P_SPOKE route=$_open restored_vol=$_pv restored_mute=$_pm number_len=${#P_NUM} actions=${P_ACTS:- none}"
}

z_call_questions() {
	if [ "$P_SPOKE" = 1 ]; then
		z_twoway || return 1
	else
		Z_HEARD=unknown
		Z_MIC=unknown
		Z_NOTE="$Z_NOTE heard_caller=no_conversation caller_heard=no_conversation"
	fi
	z_part yesno "!DID THE MUSIC PAUSE WHEN THE CALL STARTED?" || return 1
	z_answer music_paused
	z_part yesno "!DID THE MUSIC RESUME AFTER THE CALL?
>SOURCE: $(z_src_name "$P_SRC") VOLUME $P_VOL" || return 1
	z_answer music_resumed
	_mr=$Z_HIT
	z_part yesno "!WAS THE CALLER NUMBER CORRECT?
>${P_NUM:-NOT RECEIVED}" || return 1
	z_answer caller_number
	z_part yesno "!WAS THE CALLER NAME CORRECT?
>THE RADIO HAS NOT SENT A CALLER NAME FIELD." || return 1
	z_answer caller_name
	P_NUM=
	z_part yesno "!WERE THE PREVIOUS SOURCE, VOLUME AND MUTE RESTORED?" || return 1
	z_answer restored
	if [ "$P_SRC" = menu ] || [ "$Z_USERMUTE" = 1 ]; then
		z_combine "$Z_HEARD" "$Z_MIC" "$Z_HIT"
	else
		z_combine "$Z_HEARD" "$Z_MIC" "$_mr" "$Z_HIT"
	fi
	# An active call alone never passes two-way audio.
	if [ "$P_SPOKE" = 0 ] && [ "$Z_RES" = PASS ]; then
		Z_RES=PARTIAL
	fi
}

p_cycle() {
	P_VOL=16
	Z_USERMUTE=${P_MUTE:-0}
	if [ "$P_SRC" = bt ] && z_live; then
		case "$(z_st bt)" in
		3|5|-1) ;;
		*) z_na "Bluetooth music unavailable: $(z_bt_name)"; return 1 ;;
		esac
	fi
	Z_INCALL=1
	p_cycle_run
	_prc=$?
	Z_INCALL=0
	Z_USERMUTE=0
	P_NUM=
	return "$_prc"
}

p_cycle_run() {
	z_src_open "$P_SRC" "$P_VOL" || return 1
	z_src_wait || return 1
	z_call_cycle || return 1
	z_call_questions
}

# p_scenario id title source want what [mute]
p_scenario() {
	P_SRC=$3
	P_WANT=$4
	P_WHAT=$5
	P_MUTE=${6:-0}
	z_step "$1" "$2" "$5 The radio switches to the call by itself and restores the previous source, volume and mute afterward." p_cycle
}

z_autocall_on() {
	Z_AUTOCALL=1
	Z_CALLSEEN=0
	z_cmd "AUTOCALL on"
	Z_RES=OBSERVED
	Z_NOTE="automatic call handling enabled for this boot until STOP"
}

# A new fresh call while automatic handling is enabled.
z_autocall_due() {
	[ "$Z_AUTOCALL" = 1 ] && z_live && [ "$Z_SAFE" = 1 ] && [ "$Z_STOP" = 0 ] || return 1
	# The telephone tests handle their own calls.
	[ "$Z_SECTION" = phone ] && return 1
	[ "$Z_ID" = v_keyoff ] && return 1
	if [ "$(z_st bt)" != 4 ]; then
		Z_CALLSEEN=0
		return 1
	fi
	[ "$Z_CALLSEEN" = 0 ] && z_call_is "2 3 4 6"
}

# Handle a call that arrives outside the telephone tests.
z_autocall() {
	_oid=$Z_ID
	_otitle=${Z_TITLE:-}
	_otry=$Z_TRY
	_ores=${Z_RES:-}
	_onote=${Z_NOTE:-}
	_oafter=${Z_AFTER:-}
	_oasked=${Z_ASKED:-0}
	_ouser=${Z_USERANS:-0}
	_oc0=${Z_C0:-}
	_oevid=$Z_EVID
	_ocount=${Z_COUNT:-0}
	_osrc=$P_SRC
	_ovol=$P_VOL
	Z_CALLSEEN=1
	Z_INCALL=1
	Z_ID=p_auto
	Z_TITLE="AUTOMATIC CALL"
	Z_TRY=1
	Z_RES=
	Z_NOTE=
	Z_AFTER=
	Z_ASKED=0
	Z_USERANS=0
	Z_EVID=
	Z_COUNT=0
	Z_C0=$(wc -l < "$Z_CMD" | tr -d ' ')
	echo p_auto > "$LOGROOT/collect.testid"
	z_cmd "AUTOCALL from=$1"
	P_SRC=menu
	if [ "$Z_KEPT" = 1 ] && [ "$Z_MUTED" = 0 ]; then
		P_SRC=bt
	fi
	Z_KEPT=0
	P_VOL=$Z_VOL0
	Z_INACT=1
	if z_call_cycle; then
		z_call_questions
	fi
	z_pending_stop
	Z_INACT=0
	[ "$Z_STOP" = 1 ] && Z_RES=STOPPED
	if ! z_cleanup; then
		Z_RES=FAILED
		z_nav stop
	fi
	[ -n "$Z_RES" ] || Z_RES=FAILED
	z_record p_auto "$Z_RES" "from=$1 $Z_NOTE"
	case "$Z_AFTER" in stop) z_nav stop ;; esac
	P_NUM=
	Z_INCALL=0
	Z_ID=$_oid
	Z_TITLE=$_otitle
	Z_TRY=$_otry
	Z_RES=$_ores
	Z_NOTE=$_onote
	Z_AFTER=$_oafter
	Z_ASKED=$_oasked
	Z_USERANS=$_ouser
	Z_C0=$_oc0
	Z_EVID=$_oevid
	Z_COUNT=$_ocount
	P_SRC=$_osrc
	P_VOL=$_ovol
	echo "$Z_ID" > "$LOGROOT/collect.testid"
	return 0
}

z_records() {
	z_bt_ready || return 1
	z_arm phone || return 1
	_r0=$(( $(z_st rec16) + $(z_st rec17) ))
	z_mark
	z_tx "$1" "$2" || { z_fail "TX 0x$1 failed"; return 1; }
	z_busy "WAITING FOR RECORDS"
	_t0=$(z_ms)
	while [ $(( $(z_ms) - _t0 )) -lt $((Z_HOLD_S * 4000)) ]; do
		z_poll_stop && return 1
		z_pause 100000
	done
	z_capture
	_rn=$(( $(z_st rec16) + $(z_st rec17) - _r0 ))
	Z_NOTE="TX 0x$1 records=$_rn sensitive_capture=$Z_SENS"
	if [ "$_rn" -gt 0 ]; then Z_RES=OBSERVED; else Z_RES=FAILED; fi
}

p_book() { z_records 90 phonebook; }
p_hist() { z_records 91 history; }

z_autocall_step() {
	[ "$Z_AUTOCALL" = 1 ] && return 0
	z_step "$1" "AUTOMATIC CALL HANDLING" "Optional. While this is on, a call that arrives on the main menu or between tests opens call audio by itself. STOP turns it off." z_autocall_on consent
}

run_0103_phone() {
	log "0104 telephone tests were not completed during 0103R2"
	if [ "${Z_FULL:-0}" != 1 ]; then
		z_autocall_step p_autoon
	fi
	z_step p_in "PHONE: INCOMING CALL" "Needs a consenting caller. Skip if nobody is available. $(z_privacy)" p_in
	z_step p_reject "PHONE: REJECT" "Reject an incoming call with 0x86 after confirmation." p_reject
	z_step p_answer "PHONE: ANSWER" "Answer an incoming call with 0x87 after confirmation." p_answer
	z_step p_audio "PHONE: CALL AUDIO" "Opens and unmutes the factory telephone route during an active call. Select CAR-KIT as the call output on the phone." p_audio
	if [ "${Z_FULL:-0}" != 1 ]; then
		z_step p_key "PHONE: KEYPAD" "Optional. Sends keypad digit 1 during the call." p_key
	fi
	z_step p_xfer "PHONE: TRANSFER" "Switches call audio to the phone and back to the radio with 0x93." p_xfer
	z_step p_end "PHONE: END CALL" "Ends the call with 0x85 after confirmation." p_end
	z_step p_return "PHONE: MUSIC RETURN" "Reopens Bluetooth music after the call." p_return
	p_scenario p_frombt "CALL DURING BLUETOOTH" bt 2 "Play phone music, then have someone call the phone."
	p_scenario p_fromfm "CALL DURING FM" fm 2 "FM 106.7 plays. Have someone call the phone."
	p_scenario p_fromlinux "CALL DURING LINUX AUDIO" linux 2 "A Linux tone plays. Have someone call the phone."
	p_scenario p_frommenu "CALL FROM MAIN MENU" menu 2 "No audio is playing. Have someone call the phone."
	p_scenario p_out "OUTGOING CALL FROM PHONE" bt "3 6" "Play phone music, then place a call from the phone."
	p_scenario p_muted "CALL WHILE MUTED" bt 2 "Bluetooth music is muted by you. Have someone call the phone." 1
	if [ "${Z_FULL:-0}" != 1 ]; then
		z_step p_book "PHONE: PHONEBOOK" "Optional. Requests the phonebook once. $(z_privacy)" p_book consent
		z_step p_hist "PHONE: CALL HISTORY" "Optional. Requests call history once. $(z_privacy)" p_hist consent
	fi
	z_absent p_dial "dial 0x8D and redial 0x8F are excluded"
	z_absent p_clear "record deletion 0x92 is excluded"
}

# ---------- FM ----------

z_fm_up() {
	z_busy "TUNING FM 106.7"
	z_arm "${1:-fm}" || return 1
	z_tx 83 || { z_fail "MCU mute failed"; return 1; }
	z_fm tune || { z_fail "FM reception not established"; return 1; }
	z_fm route || { z_fail "FM routing failed"; return 1; }
	_fv=${2:-$Z_VOL0}
	if [ "$_fv" != "$Z_VOL0" ]; then
		z_auxvol "$_fv" || { z_fail "FM volume failed"; return 1; }
	fi
	if [ "$Z_HOLD_MUTE" = 0 ]; then
		z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
	fi
	z_cmd "ROUTE base=$Z_FM_SRC final=0x46 loudness=off aux_vol=$_fv mute=$Z_MUTED"
	z_fm status || { z_fail "FM tuner not active"; return 1; }
	Z_FMST=$(cat "$Z_TMP/fm.out" 2>/dev/null)
	z_live || Z_FMST=simulated
}

z_fm_hold() {
	_t0=$(z_ms)
	while [ $(( $(z_ms) - _t0 )) -lt $((Z_HOLD_S * 1000)) ]; do
		z_poll_stop && return 1
		z_pause 100000
	done
	z_fm status
}

f_listen() {
	z_fm_up || return 1
	z_result heard "!IS FM 106.7 AUDIBLE NOW?
$Z_FMST"
	[ -z "$Z_AFTER" ] || return 0
	z_fm status || { z_fail "FM tuner stopped during listening"; return 1; }
	Z_NOTE="FM active during listening; $(cat "$Z_TMP/fm.out" 2>/dev/null)"
	case "$Z_NOTE" in
	*stereo=1*) z_record f_stereo PASS "$Z_NOTE" ;;
	*stereo=0*) z_record f_stereo PARTIAL "$Z_NOTE" ;;
	*) z_record f_stereo OBSERVED "$Z_NOTE" ;;
	esac
}

f_vol() {
	z_fm_up || return 1
	z_busy "FM VOLUME 20"
	z_fm_hold || { z_fail "FM tuner not active"; return 1; }
	z_busy "FM VOLUME 12"
	z_auxvol 12 || { z_fail "FM volume change failed"; return 1; }
	z_fm_hold || { z_fail "FM tuner not active"; return 1; }
	z_busy "FM VOLUME 20"
	z_auxvol 20 || { z_fail "FM volume restore failed"; return 1; }
	z_fm_hold || { z_fail "FM tuner not active"; return 1; }
	Z_NOTE="FM volume 20 12 20 while active"
	z_result ask "!DID FM VOLUME DROP AND RETURN?"
}

f_mute() {
	z_fm_up || return 1
	z_busy "FM PLAYING"
	z_fm_hold || { z_fail "FM tuner not active"; return 1; }
	z_busy "FM MUTED"
	z_tx 83 || { z_fail "MCU mute failed"; return 1; }
	z_fm_hold || { z_fail "FM tuner not active"; return 1; }
	z_busy "FM UNMUTED"
	z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
	z_fm_hold || { z_fail "FM tuner not active"; return 1; }
	Z_NOTE="FM mute and unmute while active"
	z_result ask "!DID FM MUTE AND RETURN?"
}

f_loud() {
	z_fm_up || return 1
	z_busy "FM LOUDNESS OFF"
	z_fm_hold || { z_fail "FM tuner not active"; return 1; }
	z_loud "$Z_FM_SRC" 1 || { z_fail "FM loudness on failed"; return 1; }
	z_busy "FM LOUDNESS ON"
	z_fm_hold || { z_fail "FM tuner not active"; return 1; }
	z_loud "$Z_FM_SRC" 0 || { z_fail "FM loudness off failed"; return 1; }
	z_busy "FM LOUDNESS OFF"
	z_fm_hold || { z_fail "FM tuner not active"; return 1; }
	Z_NOTE="FM loudness off on off from base=$Z_FM_SRC"
	z_result ask "!DID FM LOUDNESS CHANGE ON AND THEN OFF?"
}

z_fm_leave() {
	z_fm_up || return 1
	z_busy "FM PLAYING BEFORE SOURCE CHANGE"
	z_fm_hold || { z_fail "FM tuner not active"; return 1; }
	z_tx 83 || { z_fail "MCU mute failed"; return 1; }
	z_fm stop || { z_fail "FM stop failed"; return 1; }
	Z_FM=0
}

# ---------- audio isolation ----------

Z_ISOLOG=$LOGROOT/audio-isolation.log

iso_log() {
	echo "$(z_now) $Z_ID try=$Z_TRY $*" >> "$Z_ISOLOG" || note_log_fail
	z_cmd "ISOLATION $*"
}

# Ask one isolation question and keep the answers together.
iso_ask() {
	z_part yesno "$2" || return 1
	Z_ISO=$Z_HIT
	z_answer "$1"
	iso_log "heard $1=$Z_ISO"
}

# Add the Linux DAC to the FM path that is already playing. The optional
# argument is one consented DVOL step.
iso_mix() {
	Z_ROUTE=mixer
	Z_BAL=15
	Z_FAD=15
	z_busy "ADDING THE LINUX DAC TO THE FM MIXER"
	z_arm fm || return 1
	z_tx 83 || { z_fail "$Z_NOTE MCU mute failed"; return 1; }
	_keep=$Z_NOTE
	if [ -n "${1:-}" ]; then
		Z_GAIN=1
		z_audio gain-fm-dac "$1"
		_gr=$?
		Z_GAIN=0
		[ "$_gr" = 0 ] || { z_fail "$_keep gain step dvol=$1 failed"; return 1; }
	else
		z_audio prepare-fm-dac || { z_fail "$_keep FM DAC mix preparation failed"; return 1; }
	fi
	iso_log "diagnostic mode=fm-dac fm_src=0x46 dvol=${1:-43} hpvol=20 aux_vol=20"
	z_tx 84 || { z_fail "$_keep MCU unmute failed"; return 1; }
	z_busy "!LISTEN NOW
FM 106.7 AND THE LINUX TONE SHARE ONE MIXER FOR FOUR SECONDS."
	z_play_start 2 || { z_fail "$_keep playback or stereo mixer not verified"; return 1; }
	if ! z_play_end all; then
		z_fail "$_keep playback or drain not verified"
		return 1
	fi
	iso_log "diagnostic pcm=verified mixer=stereo_verified dvol=${1:-43} $Z_NOTE"
	Z_NOTE=$_keep
	z_fm status || { z_fail "$Z_NOTE FM tuner stopped during DAC mix"; return 1; }
}

iso_restore_fm() {
	z_busy "RESTORING FM"
	z_tx 83 || { z_fail "$Z_NOTE MCU mute failed"; return 1; }
	z_audio leave-fm-dac || { z_fail "$Z_NOTE could not release the DAC mix"; return 1; }
	z_fm route || { z_fail "$Z_NOTE FM restoration failed"; return 1; }
	z_tx 84 || { z_fail "$Z_NOTE MCU unmute failed"; return 1; }
	z_fm status || { z_fail "$Z_NOTE FM tuner not active after restoration"; return 1; }
	_iso_om=simulated
	if z_live; then
		_iso_om=$(devmem 0x01C23C20 32 2>/dev/null)
		# The FM-only route recorded on the radio: mixer, FM input, HPVOL 20.
		[ "$_iso_om" = 0x3F048414 ] || { z_fail "$Z_NOTE restored FM route differs OM_DACA=$_iso_om"; return 1; }
	fi
	iso_log "diagnostic fm_restored dvol=43 OM_DACA=$_iso_om"
}

# One DVOL at a time, toward the factory value 0. Each step needs its own
# permission and is restored before the next question.
iso_gain() {
	_next=
	for _dvol in 40 32 24 16 8 0; do
		_step="DVOL $_dvol (DAC VOLUME $((63 - _dvol))), +$(iso_rise "$_dvol") DB"
		z_ask consent "$Z_TITLE" "!GAIN STEP $_step
Headphone gain and speaker volume stay at 20.
FM and a four second tone play together.
SKIP ends the comparison."
		case "$Z_HIT" in
		run) ;;
		skip) Z_NOTE="$Z_NOTE gain=declined_at_$_dvol"; iso_log "gain declined dvol=$_dvol"; return 0 ;;
		*) Z_RES=STOPPED; Z_AFTER=$Z_HIT; Z_ASKED=1; return 1 ;;
		esac
		iso_log "gain consent dvol=$_dvol"
		iso_mix "$_dvol" || return 1
		z_busy "RESTORING THE ORIGINAL GAIN"
		z_tx 83 || { z_fail "$Z_NOTE MCU mute failed"; return 1; }
		z_audio restore-gain || { z_fail "$Z_NOTE gain restoration failed"; return 1; }
		iso_log "gain restored dvol=43"
		iso_ask "gain_fm_$_dvol" "!WAS FM STILL AUDIBLE DURING THAT STEP?
$_step" || return 1
		if [ "$Z_ISO" != yes ]; then
			Z_NOTE="$Z_NOTE gain=invalid_at_$_dvol"
			iso_log "gain invalid dvol=$_dvol reason=fm_not_confirmed"
			return 0
		fi
		iso_ask "gain_tone_$_dvol" "!DID YOU HEAR THE LINUX TONE DURING THAT STEP?
$_step" || return 1
		if [ "$Z_ISO" != no ]; then
			Z_NOTE="$Z_NOTE gain=stopped_at_$_dvol"
			iso_log "gain stopped dvol=$_dvol tone=$Z_ISO"
			return 0
		fi
		_next=$_dvol
	done
	Z_NOTE="$Z_NOTE gain=silent_through_$_next"
	iso_log "gain silent_through dvol=$_next"
}

# Level above the held DVOL 43: 1.16 dB per DVOL count.
iso_rise() {
	_h=$(( (43 - $1) * 116 ))
	printf '%d.%02d' $((_h / 100)) $((_h % 100))
}

f_daconfm() {
	iso_log "start steps=A-I dvol=43 hpvol=20 aux_vol=20"
	z_fm_up || return 1
	z_busy "FM BASELINE"
	z_fm_hold || { z_fail "FM tuner not active"; return 1; }
	Z_NOTE="isolation"
	iso_ask baseline "!A. IS FM 106.7 AUDIBLE?
>$Z_FMST" || return 1
	if [ "$Z_ISO" != yes ]; then
		z_na "$Z_NOTE isolation needs an audible FM baseline"
		return 1
	fi
	iso_mix || return 1
	iso_ask fm_during "!E. DID FM STAY AUDIBLE WHILE THE LINUX TONE WAS PLAYING?" || return 1
	_fmd=$Z_ISO
	iso_ask tone_mix "!F. DID YOU HEAR THE LINUX TONE OVER THE FM?" || return 1
	_mix=$Z_ISO
	iso_restore_fm || return 1
	iso_ask fm_restored "!G. IS FM AUDIBLE AGAIN?" || return 1
	_back=$Z_ISO
	if [ "$_fmd" != yes ]; then
		_cls=invalid_fm_lost
		_why="FM was lost, so this comparison is invalid."
	elif [ "$_mix" = yes ]; then
		_cls=investigate_external_media_source
		_why="Both were heard. Check the external media source."
	elif [ "$_mix" = no ]; then
		_cls=investigate_dac_delivery
		_why="FM was heard and the tone was silent. Check DAC gain, routing and signal delivery."
	else
		_cls=inconclusive
		_why="The tone answer was not definite."
	fi
	Z_NOTE="$Z_NOTE class=$_cls"
	iso_log "class=$_cls"
	if [ "$_back" != yes ]; then
		Z_RES=FAILED
		Z_ASKED=1
		Z_NOTE="$Z_NOTE comparison stopped because FM did not return"
		return 1
	fi
	_keep=$Z_NOTE
	z_busy "SWITCHING TO THE DIRECT MEDIA ROUTE"
	z_tx 83 || { z_fail "$_keep MCU mute failed"; return 1; }
	z_fm stop || { z_fail "$_keep FM stop failed"; return 1; }
	Z_FM=0
	z_media_setup dac 15 15 fm || { Z_NOTE="$_keep $Z_NOTE"; return 1; }
	z_tx 84 || { z_fail "$_keep MCU unmute failed"; return 1; }
	z_busy "!H. DIRECT MEDIA ROUTE
TWO SECOND LINUX TONE"
	z_play_start 1 || { z_fail "$_keep direct playback did not become active"; return 1; }
	z_play_end || { z_fail "$_keep direct playback or drain not verified"; return 1; }
	iso_log "diagnostic mode=direct src=0x4D dvol=43 hpvol=20 aux_vol=20 $Z_NOTE"
	Z_NOTE=$_keep
	iso_ask tone_direct "!H. DID YOU HEAR THE LINUX TONE ON THE DIRECT MEDIA ROUTE?
$_why" || return 1
	Z_ASKED=1
	case "$_cls" in
	invalid_fm_lost|inconclusive) Z_RES=UNKNOWN; return 0 ;;
	investigate_external_media_source) Z_RES=HEARD; return 0 ;;
	esac
	Z_RES=NOT_HEARD
	if [ "$Z_ISO" = yes ]; then
		Z_RES=PARTIAL
		Z_NOTE="$Z_NOTE gain=skipped_direct_heard"
		iso_log "gain skipped reason=direct_heard"
		return 0
	fi
	z_tx 83 || { z_fail "$Z_NOTE MCU mute failed"; return 1; }
	z_audio stop || { z_fail "$Z_NOTE audio stop failed"; return 1; }
	z_ask consent "$Z_TITLE" "!I. OPTIONAL DAC GAIN COMPARISON
$_why
FM plays again. Only the DAC digital gain is raised, one confirmed step at a time, and restored after each step.
SKIP leaves the gain unchanged."
	case "$Z_HIT" in
	run) ;;
	skip) Z_NOTE="$Z_NOTE gain=declined"; iso_log "gain declined"; return 0 ;;
	*) Z_RES=STOPPED; Z_AFTER=$Z_HIT; return 1 ;;
	esac
	_keep=$Z_NOTE
	z_fm_up || { Z_NOTE="$_keep $Z_NOTE"; return 1; }
	iso_ask gain_baseline "!IS FM 106.7 AUDIBLE AGAIN?" || return 1
	[ "$Z_ISO" = yes ] || { Z_NOTE="$Z_NOTE gain=no_fm_baseline"; return 0; }
	iso_gain || return 1
	iso_restore_fm || return 1
	iso_ask gain_fm_restored "!IS FM AUDIBLE AFTER THE GAIN COMPARISON?" || return 1
	[ "$Z_ISO" = yes ] || Z_RES=FAILED
	return 0
}

f_bt() {
	z_fm_leave || return 1
	z_bt_setup fm || return 1
	Z_NOTE="FM to Bluetooth; bt=$(z_bt_name)"
	z_result heard "!IS PHONE MUSIC AUDIBLE AFTER FM?"
}

# FM station selection. Frequencies are in 10 kHz units.
F_MIN=8750
F_MAX=10800

f_mhz() { printf '%d.%02d' $(( $1 / 100 )) $(( $1 % 100 )); }

z_tuner() {
	z_can_write && [ "$Z_TUNER" = 1 ] || { z_cmd "FM tuner $* REFUSED"; return 1; }
	z_live || { z_cmd "FM tuner $* SIMULATED"; : > "$Z_TMP/tuner.out"; return 0; }
	_f=$(helper_path zcd-fm-tuner)
	[ -n "$_f" ] || { z_cmd "FM tuner $* FAIL missing"; return 1; }
	Z_FM=1
	ZCD_FM_EXECUTE=1 ZCD_FM_TUNER_CONSENT=1 "$_f" "$@" --execute > "$Z_TMP/tuner.out" 2>>"$ERRDST" &
	z_wait_helper $! cancel
	_rc=$?
	cat "$Z_TMP/tuner.out" >> "$LOGROOT/fm-commands.log"
	z_cmd "FM tuner $* rc=$_rc $(grep '^tuner ' "$Z_TMP/tuner.out" | tail -n 1)"
	return "$_rc"
}

f_readback() {
	z_live || return 0
	_rb=$(sed -n 's/^tuner tuned freq=[0-9]* readback=\([0-9]*\)$/\1/p' "$Z_TMP/tuner.out" | tail -n 1)
	case "$_rb" in [0-9]*) F_CUR=$_rb ;; *) return 1 ;; esac
}

# f_retune mode freq
f_retune() {
	case "$1" in seek-*) z_busy "SEEKING THE NEXT STATION
This can take up to a minute." ;; *) z_busy "TUNING FM $(f_mhz "$3") MHZ" ;; esac
	z_tx 83 || { z_fail "MCU mute failed"; return 1; }
	z_tuner "$@" || { z_fail "FM tuner $1 failed"; return 1; }
	F_CUR=$3
	f_readback || { z_fail "FM tuner readback missing"; return 1; }
	z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
	f_status
}

f_status() {
	z_tuner status || { z_fail "FM tuner status failed"; return 1; }
	F_STAT=$(grep '^tuner status ' "$Z_TMP/tuner.out" | cut -d ' ' -f 3-)
	z_live || F_STAT=simulated
	return 0
}

f_open() {
	z_busy "STARTING THE FM TUNER"
	z_arm fm || return 1
	Z_TUNER=1
	z_cmd "FM TUNER consent"
	z_tx 83 || { z_fail "MCU mute failed"; return 1; }
	z_aux plan-mute || { z_fail "AuxDevice mute failed"; return 1; }
	F_CUR=10670
	z_tuner open --freq "$F_CUR" || { z_fail "FM tuner open failed"; return 1; }
	f_readback || { z_fail "FM tuner readback missing"; return 1; }
	z_fm route || { z_fail "FM routing failed"; return 1; }
}

f_result_skip() {
	Z_RES=SKIPPED
	Z_NOTE="$Z_NOTE skipped while tuning"
	Z_ASKED=1
	return 1
}

f_station() {
	f_open || return 1
	z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
	f_status || return 1
	_moves=0
	while :; do
		z_part tuner "!FM $(f_mhz "$F_CUR") MHZ
>RANGE 87.50 TO 108.00
>$F_STAT
Choose a station, then tap DONE." || return 1
		case "$Z_HIT" in
		done) break ;;
		skip) f_result_skip; return 1 ;;
		seekup) _md=seek-up; _to=$F_CUR ;;
		seekdn) _md=seek-down; _to=$F_CUR ;;
		down|up|mhz)
			_md=tune
			case "$Z_HIT" in down) _to=$((F_CUR - 10)) ;; up) _to=$((F_CUR + 10)) ;; *) _to=$((F_CUR + 100)) ;; esac
			[ "$_to" -gt "$F_MAX" ] && _to=$F_MAX
			[ "$_to" -lt "$F_MIN" ] && _to=$F_MIN
			;;
		*) continue ;;
		esac
		f_retune "$_md" --freq "$_to" || return 1
		_moves=$((_moves + 1))
	done
	Z_NOTE="FM selection final=$(f_mhz "$F_CUR") moves=$_moves $F_STAT"
	z_result heard "!DID YOU HEAR FM $(f_mhz "$F_CUR") MHZ?
>$F_STAT"
}

f_scan() {
	f_open || return 1
	z_busy "SCANNING 87.5 TO 108.0 MHZ
This can take up to two minutes."
	z_tuner scan || { z_fail "FM scan failed"; return 1; }
	grep '^tuner station ' "$Z_TMP/tuner.out" > "$LOGROOT/fm-stations.log"
	f_readback || { z_fail "FM tuner readback missing"; return 1; }
	_cnt=$(wc -l < "$LOGROOT/fm-stations.log" | tr -d ' ')
	Z_NOTE="FM scan stations=$_cnt"
	if [ "$_cnt" = 0 ]; then
		z_live || return 0
		Z_RES=PARTIAL
		return 0
	fi
	z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
	f_status || return 1
	_ix=1
	while :; do
		z_part preset "!STATION $_ix OF $_cnt: $(f_mhz "$F_CUR") MHZ
>$F_STAT
Browse the stations found by the factory scan, then tap DONE." || return 1
		case "$Z_HIT" in
		done) break ;;
		skip) f_result_skip; return 1 ;;
		nextst) _ix=$(( _ix % _cnt + 1 )) ;;
		prevst) _ix=$(( (_ix + _cnt - 2) % _cnt + 1 )) ;;
		*) continue ;;
		esac
		_to=$(sed -n "${_ix}s/^tuner station freq=\([0-9]*\) .*/\1/p" "$LOGROOT/fm-stations.log")
		f_retune tune --freq "$_to" || return 1
	done
	Z_NOTE="$Z_NOTE last=$(f_mhz "$F_CUR") $F_STAT"
	z_result ask "!DID THE SCAN FIND WORKING STATIONS?"
}

run_0103_fm() {
	z_step f_listen "FM: LISTEN 106.7" "Tunes 106.7 and keeps the tuner on while you listen." f_listen
	z_step f_vol "FM: VOLUME" "Lowers and restores FM volume while the tuner stays on." f_vol
	z_step f_mute "FM: MUTE" "Mutes and unmutes FM while the tuner stays on." f_mute
	z_step f_loud "FM: LOUDNESS" "Turns loudness on and off from the FM base source 0x42 while the tuner stays on." f_loud
	z_step f_daconfm "AUDIO ISOLATION" "Confirms FM, mixes the Linux tone into that FM path, restores FM and compares the direct media route. Gain stays unchanged unless you allow the optional comparison afterward." f_daconfm
	z_step f_bt "FM TO BLUETOOTH" "Plays FM, then switches to phone music." f_bt
	z_step f_station "FM: SELECT STATION" "New. Uses the factory tuning and seek sequence from 87.5 to 108.0 MHz. Audio stays at volume 20." f_station consent
	z_step f_scan "FM: STATION SCAN" "New. Runs the factory automatic station scan while muted, then plays the first station found." f_scan consent
}

# ---------- panel and steering ----------

z_press_feed() {
	echo ">$(z_gpio | awk '{print $4, $5, $6, $7}')"
	z_feed 5
}

# Factory KEY_IC 0x1238 reads RX 0x10 and 0x11: byte 0 is the type and
# byte 5 is the key index.
z_panel_keys() {
	[ -f "$LOGROOT/mcu-events.log" ] || return 0
	z_in_window "$Z_M0" < "$LOGROOT/mcu-events.log" |
		awk '$6 ~ /^cmd=0x1[01]$/ {
			type = "none"
			indexv = "none"
			for (i = 1; i <= NF; i++) {
				if ($i ~ /^data=/) {
					d = $i
					sub(/^data=/, "", d)
					if (length(d) >= 2) {
						type = substr(d, 1, 2)
						# Payload byte 5 is the sixth data byte, the factory key index.
						if (i + 5 <= NF && $(i + 5) !~ /^(candidate|hold_ms)=/)
							indexv = $(i + 5)
					} else if (i < NF) {
						type = $(i + 1)
						if (i + 6 <= NF && $(i + 6) !~ /^(candidate|hold_ms)=/)
							indexv = $(i + 6)
					}
				}
			}
			if (indexv == "none" && NF >= 13)
				indexv = $13
			state = ($6 == "cmd=0x10") ? "press" : "release"
			printf "PANELKEY %s %s type=%s index=%s\n", $3, state, type, indexv
		}'
	return 0
}

z_press() {
	Z_FILTER=press
	if ! z_watch "$1
Tap DONE after pressing." "$Z_WATCH_S" z_press_feed; then
		Z_FILTER=
		return 1
	fi
	Z_NOTE="events=$Z_COUNT last=$(z_events | tail -n 1)"
	_keys=$(z_panel_keys)
	if [ -n "$_keys" ]; then
		printf '%s\n' "$_keys" | sed "s/^/$Z_ID try=$Z_TRY /" >> "$Z_OBS"
		Z_NOTE="$Z_NOTE panel_keys=$(printf '%s\n' "$_keys" | wc -l | tr -d ' ')"
	else
		Z_NOTE="$Z_NOTE panel_keys=0"
	fi
	_pf=$(z_feed)
	Z_FILTER=
	if z_live && { [ "$Z_COUNT" = 0 ] || { [ "${Z_ID%%_*}" = s ] && [ -z "$_keys" ]; }; }; then
		z_result ask "!NO QUALIFYING EVENT. RECORD THE RESULT."
		[ "$Z_RES" = PASS ] && Z_RES=PARTIAL
		return 0
	fi
	z_result ask "!WERE THE PRESSES DETECTED?
EVENTS: $Z_COUNT
$_pf"
}

c_one() { z_press "$Z_PRESS"; }

Z_PLOGF=$LOGROOT/panel-correlation.log
Z_PFLAG=$LOGROOT/input-events.log.panel

# One timeline for every input source seen since z_mark. MCU and observer
# records share CLOCK_MONOTONIC milliseconds.
panel_timeline() {
	z_live || return 0
	{
		# Both sources can rotate their logs inside a window.
		for _lg in mcu-events.log.prev mcu-events.log input-events.log.prev input-events.log; do
			[ -f "$LOGROOT/$_lg" ] || continue
			case "$_lg" in
			mcu*) awk -v start="${Z_MARK_MS:-0}" -v n="$Z_M0" '$1=="EV" && $6 !~ /^cmd=0x(14|16|17|19|30|31|32|33)$/ {
				t = substr($3, 3) + 0
				keep = 0
				if (t >= 1000 || start + 0 < 1000) {
					if ((t > 0 && t >= start + 0) || (t == 0 && $2 > n)) keep = 1
				} else if ($2 > n) keep = 1
				if (keep) print substr($3, 3), "MCU", $0
			}' "$LOGROOT/$_lg" ;;
			*) awk -v start="${Z_MARK_MS:-0}" -v n="$Z_I0" -v a="$1" -v b="$2" '
			$1 == "EV" {
				t = substr($3, 3) + 0
				keep = 0
				if (t >= 1000 || start + 0 < 1000) {
					if ((t > 0 && t >= start + 0) || (t == 0 && $2 > n)) keep = 1
				} else if ($2 > n) keep = 1
				if (keep) print substr($3, 3), "IN", $0
			}
			$1 == "OBS" && $2 == "adc_window" { s = substr($3, 7)+0; t = substr($4, 3)+0; if (s >= a+0 && t >= s && t <= b+0) print t, "IN", $0; else if (t >= a+0 && s <= b+0) print t, "PARTIAL", $0 }
			$1 == "OBS" && $2 == "touch" { t = substr($3, 3)+0; if (t >= a+0 && t <= b+0) print t, "IN", $0 }' "$LOGROOT/$_lg" ;;
			esac
		done
		cat "$Z_TMP/ptouch"
	} | panel_sort
	return 0
}

# Order records by their monotonic timestamp. Sources are merged.
panel_sort() {
	awk '{ n++; t[n] = $1 + 0; r[n] = $0 }
	END {
		for (i = 2; i <= n; i++) {
			k = t[i]; v = r[i]
			for (j = i - 1; j > 0 && t[j] > k; j--) { t[j + 1] = t[j]; r[j + 1] = r[j] }
			t[j + 1] = k; r[j + 1] = v
		}
		for (i = 1; i <= n; i++) print r[i]
	}'
}

# A fixed window. Touches during it are evidence, and only STOP acts.
panel_window() {
	: > "$Z_PFLAG"
	Z_FILTER=press
	z_mark
	z_flush_tap
	_wa=$(z_ms)
	_left=-1
	: > "$Z_TMP/ptouch"
	while :; do
		z_pending_stop
		[ "$Z_STOP" = 1 ] && break
		_now=$(z_ms)
		_rem=$(( ($2 * 1000 - (_now - _wa) + 999) / 1000 ))
		[ $((_now - _wa)) -ge $(($2 * 1000)) ] && break
		if [ "$_rem" != "$_left" ]; then
			_left=$_rem
			z_busy "$1
!$_left SECONDS"
		fi
		if z_tap_read; then
			if [ "$("$Z_FB" --hit-page-0103 busy "$Z_X" "$Z_Y" 2>>"$ERRDST")" = stop ]; then
				z_nav stop
				break
			fi
			echo "$_now UI screen_touch x=$Z_X y=$Z_Y" >> "$Z_TMP/ptouch"
		fi
		z_pause 50000
	done
	_wb=$(z_ms)
	# Let the observer close its current one-second ADC window.
	[ "$Z_STOP" = 0 ] && z_live && [ "$Z_HOLD_S" != 0 ] && z_pause 1100000
	z_capture
	echo "$(z_now) $Z_ID try=$Z_TRY WINDOW $3 start=$_wa end=$_wb" >> "$Z_PLOGF" || note_log_fail
	panel_timeline "$_wa" "$_wb" > "$Z_TMP/pline"
	sed "s/^/$Z_ID try=$Z_TRY $3 /" "$Z_TMP/pline" >> "$Z_PLOGF" || note_log_fail
	z_panel_keys | sed "s/^/$Z_ID try=$Z_TRY /" >> "$Z_OBS"
	Z_PK=$(( Z_PK + $(z_panel_keys | wc -l) ))
	Z_FILTER=
	rm -f "$Z_PFLAG"
	[ "$Z_STOP" = 0 ]
}

# Reduce one window to signal names.
panel_signals() {
	awk -v lo="$Z_ALO" -v hi="$Z_AHI" '
	function val(s) { sub(/^[^=]*=/, "", s); return s }
	function hex(s,   i, n, c, h) { h = "0123456789abcdef"; n = 0
		for (i = 3; i <= length(s); i++) { c = index(h, substr(s, i, 1)) - 1; n = n * 16 + c }
		return n }
	function adc(v) { if (v < lo - 2) print "adc_low"; if (v > hi + 2) print "adc_high" }
	{
		if ($2 == "PARTIAL") next
		if ($2 == "MCU") {
			c = val($8)
			if (c == "0x10" || c == "0x11")
				print "mcu_" substr(c, 3) "_type" val($10) "_index" (NF >= 15 ? $15 : "none")
			else if (c == "0x13") { if (val($9) != "0x00") print "mcu_13_key" val($9) }
			else print "mcu_" substr(c, 3) "_" val($10)
			next
		}
		if ($2 == "UI") { print "screen_touch"; next }
		if ($3 == "OBS" && $4 == "adc_window") { adc(val($9)); adc(val($10)); next }
		k = $7; a = $8; b = $9
		if ($3 == "OBS" && $4 == "touch") {
			if ($7 == "down") print "touch_" int(val($9) / 512) "_" int(val($10) / 512)
			next
		}
		if (k == "ADC") adc(val(a))
		else if (k == "KEY") print "key_" val(a) "_" val(b)
		else if (k == "GPIO") {
			port = substr(a, 1, 2)
			ch = hex(val(b))
			for (bit = 0; ch > 0; bit++) {
				if (ch % 2 == 1 && port == "PE" && bit != 9 && bit != 10) print "gpio_PE" bit
				ch = int(ch / 2)
			}
		}
	}' "$Z_TMP/pline"
}

# Idle ADC range of the current window.
panel_range() {
	awk -v cur="$1" '
	function val(s) { sub(/^[^=]*=/, "", s); return s + 0 }
	function see(v) { if (!n || v < lo) lo = v; if (!n || v > hi) hi = v; n++ }
	BEGIN { if (cur != "") see(cur) }
	$2 == "PARTIAL" { next }
	$3 == "OBS" && $4 == "adc_window" { see(val($9)); see(val($10)) }
	$7 == "ADC" { see(val($8)); see(val($9)) }
	END { if (n) print lo, hi; else print -100, 200 }' "$Z_TMP/pline"
}

# Factory profile 0 lookup indexed by MCU RX 0x10 payload byte 5.
# KEY_IC 0xe0a03bc0.
panel_factory_key() {
	case "$1" in
	00|0C|19) echo 0x223 ;; 01|11) echo 0x22f ;; 02) echo 0x212 ;;
	03|13) echo 0x215 ;; 04|14) echo 0x216 ;; 07) echo 0x20c ;;
	08) echo 0x20d ;; 09|17) echo 0x229 ;; 0A) echo 0x217 ;;
	0B) echo 0x224 ;; 0D) echo 0x22b ;; 12) echo 0x202 ;;
	15) echo 0x206 ;; 16) echo 0x207 ;; 18) echo 0x225 ;;
	1A) echo 0x218 ;; 1B|1C) echo 0x211 ;; 1F) echo 0x22a ;;
	*) echo none ;;
	esac
}

panel_idle() {
	if z_live && { [ -z "${Z_OBS_PID:-}" ] || ! kill -0 "$Z_OBS_PID" 2>/dev/null; }; then
		z_fail "input observer is not running"
		return 1
	fi
	panel_window "TOUCH NOTHING. HANDS OFF THE PANEL AND SCREEN." "${1:-$Z_PRESS_S}" idle || return 1
	_adcnow=
	if z_live && [ -e /sys/bus/platform/devices/1c23400.lradc/driver ]; then
		_r=$(devmem 0x01C2340C 32 2>/dev/null)
		case "$_r" in 0x*) _adcnow=$(( _r & 63 )) ;; esac
	fi
	set -- $(panel_range "$_adcnow")
	Z_ALO=$1
	Z_AHI=$2
	panel_signals | awk '!s[$0]++' > "$Z_TMP/pidle"
	Z_PANEL0=1
	echo "$Z_ID try=$Z_TRY IDLE adc=$Z_ALO..$Z_AHI noise=$(tr '\n' ',' < "$Z_TMP/pidle")" >> "$Z_PLOGF" || note_log_fail
}

c_idle() {
	Z_PK=0
	panel_idle $((Z_PRESS_S * 2)) || return 1
	Z_RES=OBSERVED
	Z_NOTE="idle baseline adc=$Z_ALO..$Z_AHI events=$Z_COUNT panel_keys=$Z_PK"
}

c_button() {
	Z_PK=0
	if [ -z "$Z_PANEL0" ]; then
		panel_idle || return 1
	fi
	: > "$Z_TMP/ppress"
	_seen=0
	for _pn in 1 2 3; do
		panel_window "$Z_PRESS
PRESS $_pn OF 3: PRESS ONCE, BRIEFLY, THEN RELEASE." "$Z_PRESS_S" "press$_pn" || return 1
		_seen=$((_seen + Z_COUNT))
		panel_signals | awk -v n="$_pn" '!s[$0]++ { print n, $0 }' >> "$Z_TMP/ppress"
		panel_gap || return 1
	done
	Z_COUNT=$_seen
	_cand=$(awk 'FILENAME == ARGV[1] { idle[$0] = 1; next }
		!($2 in idle) { c[$2]++ }
		END { for (s in c) if (c[s] > best || (c[s] == best && s < top)) { best = c[s]; top = s }
			if (best == 0) print "none 0"; else print top, best }' "$Z_TMP/pidle" "$Z_TMP/ppress")
	set -- $_cand
	_cand=$1
	_hits=$2
	case "$_cand" in
	mcu_1[01]_type0[01]_index*) _cand="$_cand/factory_key=$(panel_factory_key "${_cand##*_index}")" ;;
	esac
	echo "$Z_ID try=$Z_TRY RESULT candidate=$_cand presses=$_hits/3" >> "$Z_PLOGF" || note_log_fail
	Z_NOTE="events=$_seen panel_keys=$Z_PK candidate=$_cand presses=$_hits/3 idle_adc=$Z_ALO..$Z_AHI"
	z_result ask "!DID YOU MAKE THREE SEPARATE PRESSES?
MATCHING SIGNAL: $_cand
SEEN ON $_hits OF 3 PRESSES"
	if [ "$Z_RES" = PASS ]; then
		z_live || return 0
		case "$_hits" in
		3) Z_RES=PASS ;;
		2) Z_RES=PARTIAL ;;
		*) Z_RES=UNKNOWN ;;
		esac
	fi
}

panel_gap() {
	z_busy "RELEASE THE BUTTON"
	_g0=$(z_ms)
	while [ $(( $(z_ms) - _g0 )) -lt $((Z_HOLD_S * 500)) ]; do
		z_poll_stop && return 1
		z_pause 50000
	done
	z_pending_stop
	[ "$Z_STOP" = 0 ]
}

z_button() {
	Z_PRESS=$3
	z_step "$1" "$2" "$3" c_button
}

z_control() {
	Z_PRESS=$3
	z_step "$1" "$2" "$3" c_one
}

c_touch() {
	_hits=0
	for _pt in "80 140" "720 140" "80 350" "720 350" "400 250"; do
		set -- $_pt
		z_flush_tap
		[ "$Z_STOP" = 1 ] && return 1
		z_draw "target:$1:$2" "$Z_TITLE" "TAP THE YELLOW TARGET
!TARGETS HIT: $_hits OF 5"
		_t0=$(z_ms)
		while [ $(( $(z_ms) - _t0 )) -lt 15000 ]; do
			if z_tap_read; then
				if [ "$("$Z_FB" --hit-page-0103 "$Z_LAYOUT" "$Z_X" "$Z_Y" 2>>"$ERRDST")" = stop ]; then
					z_nav stop
					return 1
				fi
				echo "$(z_now) $Z_ID touch target=$1,$2 got=$Z_X,$Z_Y" >> "$Z_OBS"
				_dx=$((Z_X - $1)); _dy=$((Z_Y - $2))
				[ "${_dx#-}" -le 80 ] && [ "${_dy#-}" -le 80 ] && _hits=$((_hits + 1))
				break
			fi
			z_pause 50000
		done
	done
	Z_NOTE="touch targets hit=$_hits/5"
	case "$_hits" in 5) Z_RES=PASS ;; 0) Z_RES=FAILED ;; *) Z_RES=PARTIAL ;; esac
}

run_0103_panel() {
	log "0105 front-panel observe only; factory keys arrive as MCU RX 0x10 and 0x11"
	z_control c_knob_cw "PANEL: KNOB CLOCKWISE" "Turn the volume knob clockwise three clicks."
	z_control c_knob_ccw "PANEL: KNOB COUNTERCLOCKWISE" "Turn the volume knob counterclockwise three clicks."
	z_control c_knob2 "PANEL: SECOND KNOB" "Turn the second knob each way if present."
	Z_PANEL0=
	z_step c_idle "PANEL: IDLE BASELINE" "Records the idle panel signals. Keep your hands off the panel, knobs and screen." c_idle
	z_button c_knob_push "PANEL: KNOB PUSH" "Press the volume knob once on each prompt. Do not hold it."
	z_button c_home "PANEL: HOME" "Press HOME once on each prompt."
	z_button c_mode "PANEL: MODE" "Press MODE once on each prompt."
	z_button c_next "PANEL: NEXT" "Press NEXT once on each prompt."
	z_button c_prev "PANEL: PREVIOUS" "Press PREVIOUS once on each prompt."
	z_button c_power "PANEL: POWER SHORT PRESS" "Press POWER once briefly on each prompt. Never hold it. Skip if a short press turns this radio off."
	z_button c_mute "PANEL: MUTE" "Press MUTE once on each prompt."
	z_button c_other "PANEL: OTHER BUTTON" "Use the same other panel button on each prompt. Do not hold POWER."
	z_step c_touch "PANEL: TOUCHSCREEN" "Tap five positions on the screen." c_touch
}

run_0103_steer() {
	log "0103 STEER observe only; 0x9C 0x9D 0x9E unsent"
	_si=0
	for _s in PREV:0x215 MUTE:0x224 NEXT:0x216 VOLDOWN:0x20D POWER:0x26D VOLUP:0x20C HANGUP:0x218 ANSWER:0x217; do
		_sn=${_s%:*}
		_sk=${_s#*:}
		z_control "s_${_si}_$_sn" "REMOTE: $_sn" "Optional remote accessory. Factory index $_si $_sn key $_sk. Press the matching remote button briefly three times. Do not hold it."
		_si=$((_si + 1))
	done
	z_control s_other "REMOTE: OTHER BUTTONS" "Press any remaining remote button briefly."
	z_absent s_learn "steering learning and reset are excluded; assignments preserved"
}

# ---------- steering angle and parking guidelines ----------

G_DIR=$Z_TMP/angle
G_UNIT=${ZCD_ANGLE_MS:-1000}
G_REC=
G_CAM=

g_put() {
	echo "$2" > "$G_DIR/$1.tmp" && mv "$G_DIR/$1.tmp" "$G_DIR/$1"
}

g_cam() {
	_gv=$(sed -n "s/.* $1=\([^ ]*\).*/\1/p" "$G_DIR/state" 2>/dev/null)
	echo "${_gv:-${2:--1}}"
}

g_mark() {
	G_SEQ=$((G_SEQ + 1))
	_gm="$G_SEQ $G_N $1 $G_GEAR $G_WHEEL"
	if [ -n "$G_REC" ]; then
		g_put stage "$_gm"
		_gi=0
		while [ "$(cat "$G_DIR/ack" 2>/dev/null)" != "$G_SEQ" ] && [ "$_gi" -lt 50 ]; do
			z_pause 20000
			_gi=$((_gi + 1))
		done
	else
		echo "S $(z_ms) $_gm" >> "${G_LOG:-$LOGROOT}/angle-signals.log"
	fi
	echo "$(z_now) ${G_ID:-g_angle} try=$Z_TRY stage=$G_N phase=$1 gear=$G_GEAR wheel=$G_WHEEL" >> "$Z_OBS"
}

# Camera video is shown only while the decoder reports a usable signal.
g_video() {
	[ -n "$G_CAM" ] && kill -0 "$G_CAM" 2>/dev/null || return 1
	[ "$(g_cam phase none)" = run ] || return 1
	[ "$(g_cam frames 0)" -gt 0 ] && [ "$(g_cam lock)" != 0 ]
}

g_hide() {
	g_put show 0
	_gi=0
	while [ -n "$G_CAM" ] && kill -0 "$G_CAM" 2>/dev/null && [ "$(g_cam display 0)" = 1 ] && [ "$_gi" -lt 30 ]; do
		z_pause 50000
		_gi=$((_gi + 1))
	done
}

g_screen() {
	_gs="$G_N/12 $1"
	if g_video; then
		z_draw strip "$_gs" ""
		g_put show 1
		G_SHOWN=1
	else
		g_hide
		z_draw stage "STEERING ANGLE $G_N OF 12" "!$1
GEAR: $G_GEAR   WHEEL: $G_WHEEL
Keep the vehicle stationary with the brake pressed.
>NO CAMERA SIGNAL. RECORDING CONTINUES.
Stages advance on their own. DONE moves on early."
		G_SHOWN=0
	fi
}

# g_phase name units text. Returns 0 to continue, 1 on skip, 2 on stop.
g_phase() {
	g_mark "$1"
	_gt=$3
	g_screen "$_gt"
	_g0=$(z_ms)
	_gc=$_g0
	while :; do
		[ "$Z_STOP" = 1 ] && return 2
		if z_hit; then
			case "$Z_HIT" in
			done) return 0 ;;
			skip) return 1 ;;
			stop) z_nav stop; return 2 ;;
			esac
		fi
		_gn=$(z_ms)
		[ $((_gn - _g0)) -ge $(( $2 * G_UNIT )) ] && return 0
		if [ $((_gn - _gc)) -ge 500 ]; then
			_gc=$_gn
			if g_video; then _gv=1; else _gv=0; fi
			[ "$_gv" = "$G_SHOWN" ] || g_screen "$_gt"
		fi
		z_pause 50000
	done
}

g_stage() {
	G_N=$1
	G_GEAR=$2
	G_WHEEL=$3
	_ga=$4
	z_flush_tap
	g_phase before 2 "WAIT. NEXT: $_ga"
	_gr=$?
	[ "$_gr" = 0 ] && { g_phase move "$5" "NOW: $_ga"; _gr=$?; }
	if [ "$_gr" = 0 ]; then
		[ "$G_SNAP" = 1 ] && g_put snap "s${G_N}_${G_GEAR}_${G_WHEEL}"
		g_phase hold 4 "HOLD STILL: $_ga"
		_gr=$?
	fi
	[ "$_gr" = 0 ] && { g_phase after 2 "KEEP HOLDING"; _gr=$?; }
	case "$_gr" in
	0) g_mark done; G_DONE=$((G_DONE + 1)); return 0 ;;
	1) g_mark skip; return 0 ;;
	esac
	g_mark stop
	return 1
}

g_close() {
	[ -d "$G_DIR" ] && g_hide
	if [ -n "$G_CAM" ]; then
		z_kill "$G_CAM"
		z_cmd "CAMERA closed pid=$G_CAM"
		G_CAM=
	fi
	rm -f "$LOGROOT/mcu-trace"
	if [ -n "$G_REC" ]; then
		z_kill "$G_REC"
		z_cmd "ANGLE recorder stopped"
		G_REC=
	fi
}

g_report() {
	_gw=$(helper_path zcd-input-watch)
	if [ -n "$_gw" ] && "$_gw" --angle-report "$LOGROOT" 2>>"$ERRDST"; then
		z_cmd "ANGLE report written"
		return 0
	fi
	z_cmd "ANGLE report failed"
	return 1
}

g_ask() {
	# g_ask key layout question
	z_ask "$2" "STEERING ANGLE AND PARKING GUIDELINES" "!$3
Answer from what you saw during the sequence."
	case "$Z_HIT" in
	stop) z_nav stop; return 1 ;;
	repeat) Z_AFTER=repeat; return 1 ;;
	esac
	echo "A $(z_ms) $1 $Z_HIT" >> "$LOGROOT/angle-answers.log"
	echo "$(z_now) g_angle try=$Z_TRY answer $1=$Z_HIT" >> "$Z_OBS"
	G_ANS=$Z_HIT
	return 0
}

# FM 106.7 is the reference source that was heard on 0103R2.
g_audio_on() {
	if z_fm_up; then
		return 0
	fi
	z_cmd "ANGLE reference audio unavailable: $Z_NOTE"
	z_cleanup
	Z_RES=
	Z_NOTE=
	return 1
}

g_angle() {
	G_SNAP=0
	G_SNAPDIR=
	G_SEQ=0
	G_DONE=0
	G_SHOWN=0
	if z_live && z_sd_mounted; then
		z_ask consent "$Z_TITLE" "!SAVE ORIGINAL CAMERA FRAMES?
Optional. SKIP keeps every camera image off the SD card.
ALLOW ONCE saves up to 12 unmodified frames to private/camera on this SD card. They can show your surroundings."
		case "$Z_HIT" in
		run)
			G_SNAPDIR=$SDROOT/private/camera
			if mkdir -p "$G_SNAPDIR"; then
				G_SNAP=1
				z_cmd "CAMERA snapshots allowed"
			fi
			;;
		skip) z_cmd "CAMERA snapshots declined" ;;
		*) Z_RES=STOPPED; Z_AFTER=$Z_HIT; Z_ASKED=1; return 1 ;;
		esac
	fi
	_gaudio=0
	if g_audio_on; then
		_gaudio=1
		z_busy "FM 106.7 REFERENCE AUDIO"
		z_fm_hold || z_cmd "ANGLE reference audio hold incomplete"
		z_cleanup || return 1
	fi
	z_going || return 1

	for _gf in angle-signals.log angle-mcu.log angle-answers.log angle-report.txt; do
		[ -f "$LOGROOT/$_gf" ] && mv "$LOGROOT/$_gf" "$LOGROOT/prev-$_gf"
	done
	rm -rf "$G_DIR"
	mkdir -p "$G_DIR" || { z_fail "angle directory failed"; return 1; }
	g_put show 0
	G_N=0
	G_GEAR=park
	G_WHEEL=center
	z_busy "STARTING CAMERA AND SIGNAL RECORDING"
	if z_live; then
		_gw=$(helper_path zcd-input-watch)
		[ -n "$_gw" ] || { z_fail "signal recorder missing"; return 1; }
		: > "$LOGROOT/angle-mcu.log"
		: > "$LOGROOT/mcu-trace"
		"$_gw" --angle-record "$LOGROOT" "$G_DIR" 2>>"$ERRDST" &
		G_REC=$!
		z_cmd "ANGLE recorder started pid=$G_REC"
		_gc=$(helper_path zcd-camera-preview.sh)
		if [ -n "$_gc" ]; then
			z_cmd "CAMERA open session"
			ZCD_CAMERA_CANCEL=1 ZCD_CAMERA_SESSION="$G_DIR" ZCD_CAMERA_SNAPDIR="$G_SNAPDIR" \
				ZCD_CAMERA_SNAP_ALLOW="$G_SNAP" /bin/sh "$_gc" > /dev/null 2>>"$ERRDST" &
			G_CAM=$!
		fi
		g_mark start
		_g0=$(z_ms)
		while [ -n "$G_CAM" ] && kill -0 "$G_CAM" 2>/dev/null && [ "$(g_cam phase none)" != run ] &&
		      [ $(( $(z_ms) - _g0 )) -lt 8000 ]; do
			z_poll_stop && break
			z_pause 100000
		done
		# Let the decoder settle before judging the signal.
		_g0=$(z_ms)
		while [ "$Z_STOP" = 0 ] && [ $(( $(z_ms) - _g0 )) -lt "$G_UNIT" ]; do
			z_poll_stop && break
			z_pause 50000
		done
	else
		z_cmd "CAMERA SIMULATED"
		g_mark start
	fi

	if z_going; then
		g_stage 1 park center "PARK: STEERING CENTERED" 5 &&
		g_stage 2 park left "PARK: TURN LEFT" 6 &&
		g_stage 3 park center "PARK: RETURN TO CENTER" 6 &&
		g_stage 4 park right "PARK: TURN RIGHT" 6 &&
		g_stage 5 park center "PARK: RETURN TO CENTER" 6 &&
		g_stage 6 reverse center "SHIFT INTO REVERSE. BRAKE ON" 10 &&
		g_stage 7 reverse center "REVERSE: STEERING CENTERED" 5 &&
		g_stage 8 reverse left "REVERSE: TURN LEFT" 6 &&
		g_stage 9 reverse center "REVERSE: RETURN TO CENTER" 6 &&
		g_stage 10 reverse right "REVERSE: TURN RIGHT" 6 &&
		g_stage 11 reverse center "REVERSE: RETURN TO CENTER" 6 &&
		g_stage 12 park center "RETURN TO PARK" 10
	fi
	G_N=0
	g_mark end
	g_close
	Z_NOTE="stages recorded=$G_DONE/12 snapshots_allowed=$G_SNAP"
	if ! z_going; then
		g_report
		return 1
	fi
	_gnote=$Z_NOTE
	g_ask visible yesno "WAS THE CAMERA IMAGE VISIBLE?" &&
	g_ask color yesno "WAS THE IMAGE IN COLOR?" &&
	g_ask guides yesno "WERE PARKING GUIDELINES VISIBLE?"
	if z_going && [ -z "$Z_AFTER" ]; then
		case "$G_ANS" in
		no)
			for _gk in motion left right center outside; do
				echo "A $(z_ms) $_gk skip" >> "$LOGROOT/angle-answers.log"
			done
			;;
		*)
			g_ask motion motion "WERE THE GUIDELINES FIXED OR MOVING?" &&
			g_ask left yesno "DID THEY FOLLOW STEERING LEFT?" &&
			g_ask right yesno "DID THEY FOLLOW STEERING RIGHT?" &&
			g_ask center yesno "DID THEY RETURN TO CENTER?" &&
			g_ask outside yesno "WERE GUIDELINES AVAILABLE OUTSIDE REVERSE?"
			;;
		esac
	fi
	if z_going && [ -z "$Z_AFTER" ]; then
		g_ask parkoff yesno "DID THE CAMERA DISAPPEAR WHEN RETURNING TO PARK?"
	fi
	if z_going && [ -z "$Z_AFTER" ]; then
		if [ "$_gaudio" = 1 ] && g_audio_on; then
			g_ask audio yesno "DID THE PREVIOUS FM AUDIO RETURN?"
			z_cleanup || return 1
		elif z_going; then
			echo "A $(z_ms) audio unknown" >> "$LOGROOT/angle-answers.log"
		fi
	fi
	Z_NOTE=$_gnote
	g_report || { z_fail "$_gnote report failed"; return 1; }
	z_going || return 1
	[ -n "$Z_AFTER" ] && return 0
	if [ "$G_DONE" = 12 ]; then Z_RES=OBSERVED; else Z_RES=PARTIAL; fi
	_gsum=$(sed -n '/^FINDINGS$/,/^UNVERIFIED$/p' "$LOGROOT/angle-report.txt" | sed '1d;$d' | tr 'a-z' 'A-Z' | tr -c 'A-Z0-9 .:/?=\n_-' ' ')
	z_ask after "$Z_TITLE" "!$Z_NOTE
$_gsum"
	Z_AFTER=$Z_HIT
	Z_ASKED=1
	return 0
}

run_0103_angle() {
	log "0104 STEERING ANGLE observe only; no MCU transmit during recording; no GPIO writes"
	z_step g_angle "STEERING ANGLE AND PARKING GUIDELINES" "Twelve guided stages in PARK and REVERSE. Keep the vehicle stationary and the brake pressed. The camera preview stays on whenever video is present. Stages advance on their own, so no touch is needed while steering. SKIP and STOP are always available." g_angle
	g_close
}

# ---------- CAMERA & STEERING ----------
# Reuses the session camera, the angle recorder, the PE11 input setup and
# the MCU receive trace. Nothing here transmits to the MCU or draws over
# the camera image.

T_OPEN=0
T_HELD=0
T_VEHICLE="GENERIC RADIO"
T_PROMPTS="center left center right center"
T_PRESET=fallback
T_SPLASH="NOT RECORDED"

# Load the display and diagnostic preset and record the splash outcome.
t_boot() {
	_tp=/etc/zcd-vehicle-preset.json
	_tj=
	[ -f "$_tp" ] && _tj=$(tr -d ' \t\r\n' < "$_tp")
	_tok=1
	for _tk in '"schema":"highlander-preview-v1"' '"platform":"ZCD7106-6925C-V2.0"' \
		'"width":800' '"height":480' '"delay_ms":0' '"manual_preview":true' \
		'"modes":["park","reverse"]' '"prompts":["center","left","center","right","center"]' \
		'"repetitions":2' '"angle_source":null' '"overlay":false' '"save_images":false' '"mcu_tx":false'; do
		case "$_tj" in *"$_tk"*) ;; *) _tok=0 ;; esac
	done
	_tv=$(sed -n 's/.*"vehicle": *"\([A-Za-z0-9 -]*\)".*/\1/p' "$_tp" 2>/dev/null)
	if [ "$_tok" = 1 ] && [ -n "$_tv" ]; then
		T_PRESET=loaded
		T_VEHICLE=$_tv
		T_PROMPTS=$(echo "$_tj" | sed -n 's/.*"prompts":\[\([^]]*\)\].*/\1/p' | tr -d '"' | tr ',' ' ')
		cp "$_tp" "$LOGROOT/vehicle-preset.json" 2>/dev/null || note_log_fail
	elif [ -f "$_tp" ]; then
		T_PRESET=rejected
	else
		T_PRESET=missing
	fi
	_ts=${ZCD_SPLASH_RESULT:-}
	case "$_ts" in
	"SPLASH drawn "*) T_SPLASH="RENDERED" ;;
	"") _ts="SPLASH not reported" ;;
	*) T_SPLASH="FALLBACK" ;;
	esac
	{
		echo "splash_rendered=$([ "$T_SPLASH" = RENDERED ] && echo 1 || echo 0) $_ts"
		echo "preset=$T_PRESET vehicle=$T_VEHICLE prompts=$T_PROMPTS repetitions=2"
		echo "angle_source=none overlay=off save_images=off mcu_tx=off delay_ms=0"
		echo "logo artwork is display only and is not a steering source"
	} > "$LOGROOT/startup-preset.txt" || note_log_fail
	log "0105R2 preset=$T_PRESET splash=$T_SPLASH"
	return 0
}

t_up() { printf '%s\n' "$1" | tr 'a-z' 'A-Z' | tr -c 'A-Z0-9 .:/?=\n_&-' ' '; }

t_event() { echo "T $(z_ms) $Z_ID $*" >> "$LOGROOT/camsteer-events.log"; }

# Read PE11 through the same registers r_pe11 uses. Sets T_MUX T_PULL T_PIN.
t_pin() {
	_tc=$(devmem 0x01C20894 32 2>/dev/null)
	_tu=$(devmem 0x01C208AC 32 2>/dev/null)
	_td=$(devmem 0x01C208A0 32 2>/dev/null)
	T_MUX=-1 T_PULL=-1 T_PIN=-1
	case "$_tc$_tu$_td" in
	0x*0x*0x*)
		T_MUX=$(( (_tc >> 12) & 15 ))
		T_PULL=$(( (_tu >> 22) & 3 ))
		T_PIN=$(( (_td >> 11) & 1 ))
		;;
	esac
}

# Video is present only while frames keep arriving and the decoder is locked.
t_video() {
	g_video || return 1
	_tf=$(g_cam frames 0)
	_tn=$(z_ms)
	if [ "$_tf" != "${T_FR:-}" ]; then
		T_FR=$_tf
		T_FT=$_tn
	fi
	[ $((_tn - T_FT)) -lt 2000 ]
}

t_open() {
	z_live || { z_na "CAMERA & STEERING needs the radio hardware"; return 1; }
	z_disarm
	_tw=$(helper_path zcd-input-watch)
	_tk=$(helper_path zcd-camera-preview.sh)
	[ -n "$_tw" ] || { z_fail "signal recorder missing"; return 1; }
	[ -n "$_tk" ] || { z_fail "camera preview missing"; return 1; }
	G_LOG=$LOGROOT/camsteer-$1
	if [ -d "$G_LOG" ]; then
		rm -rf "$G_LOG.prev"
		mv "$G_LOG" "$G_LOG.prev"
	fi
	mkdir -p "$G_LOG" || { G_LOG=; z_fail "recording directory failed"; return 1; }
	rm -rf "$G_DIR"
	mkdir -p "$G_DIR" || { G_LOG=; z_fail "session directory failed"; return 1; }
	G_ID=$Z_ID
	G_SEQ=0
	G_N=0
	G_GEAR=park
	G_WHEEL=still
	G_DONE=0
	G_SHOWN=0
	T_TOTAL=0
	T_FR=
	T_OPEN=1
	z_busy "STARTING CAMERA AND SIGNAL RECORDING"
	g_put show 0
	# Borrow the MCU trace file and give the earlier angle trace back afterward.
	if [ -f "$LOGROOT/angle-mcu.log" ]; then
		mv "$LOGROOT/angle-mcu.log" "$Z_TMP/angle-mcu.held" || { z_fail "could not keep the earlier trace"; return 1; }
		T_HELD=1
	fi
	: > "$LOGROOT/angle-mcu.log"
	: > "$G_LOG/angle-signals.log"
	: > "$G_LOG/angle-answers.log"
	: > "$LOGROOT/mcu-trace"
	"$_tw" --angle-record "$G_LOG" "$G_DIR" 2>>"$ERRDST" &
	G_REC=$!
	z_cmd "CAMSTEER recorder started pid=$G_REC"
	z_cmd "CAMERA open session save_images=0"
	ZCD_CAMERA_CANCEL=1 ZCD_CAMERA_SESSION="$G_DIR" ZCD_CAMERA_SNAPDIR= \
		ZCD_CAMERA_SNAP_ALLOW=0 /bin/sh "$_tk" > /dev/null 2>>"$ERRDST" &
	G_CAM=$!
	g_mark start
	_t1=$(z_ms)
	while [ -n "$G_CAM" ] && kill -0 "$G_CAM" 2>/dev/null && [ "$(g_cam phase none)" != run ] &&
	      [ $(( $(z_ms) - _t1 )) -lt 8000 ]; do
		z_poll_stop && break
		z_pause 100000
	done
	_t1=$(z_ms)
	while [ "$Z_STOP" = 0 ] && [ $(( $(z_ms) - _t1 )) -lt "$G_UNIT" ]; do
		z_poll_stop && break
		z_pause 50000
	done
	if [ "$Z_STOP" = 0 ] && ! kill -0 "$G_REC" 2>/dev/null; then
		z_fail "signal recorder stopped"
		return 1
	fi
	z_going
}

t_close() {
	[ "$T_OPEN" = 1 ] || return 0
	T_OPEN=0
	T_LAST=$(cat "$G_DIR/state" 2>/dev/null)
	g_close
	# Let the MCU service notice that tracing is off.
	z_pause 80000
	[ -f "$LOGROOT/angle-mcu.log" ] && mv "$LOGROOT/angle-mcu.log" "$G_LOG/angle-mcu.log"
	if [ "$T_HELD" = 1 ]; then
		mv "$Z_TMP/angle-mcu.held" "$LOGROOT/angle-mcu.log" || note_log_fail
		T_HELD=0
	fi
	echo "${T_LAST:-phase=absent}" > "$G_LOG/camera-last.txt"
	rm -rf "$G_DIR"
	G_LOG=
	G_ID=
	return 0
}

# Finish an action: recording closed and PE11 restored on every path.
t_end() {
	t_close
	if [ -n "$Z_PE11" ] && ! z_pe11_restore; then
		Z_SAFE=0
		return 1
	fi
	return 0
}

# Take PE11 as an input. The caller decides whether failure is fatal.
t_pe11() {
	z_live || { z_na "CAMERA & STEERING needs the radio hardware"; return 1; }
	z_pe11_input || return 1
	t_pin
	if [ "$T_MUX" != 0 ] || [ "$T_PULL" != 1 ]; then
		z_fail "PE11 input not confirmed mux=$T_MUX pull=$T_PULL"
		return 1
	fi
	t_event "pe11 input mux=$T_MUX pull=$T_PULL level=$T_PIN"
	return 0
}

t_status() {
	_f10=$(g_cam fps10 0)
	echo "FRAMES $(g_cam frames 0)  FPS $((_f10 / 10)).$((_f10 % 10))  LOCK $(g_cam lock)"
}

t_live() {
	t_open live || { t_end; return 1; }
	z_flush_tap
	_seen=0 _loss=0 _was=-1 _t1=$(z_ms) _last=-10000
	while z_going && [ $(( $(z_ms) - _t1 )) -lt $((120 * G_UNIT)) ]; do
		if t_video; then _v=1; else _v=0; fi
		if [ "$_v" != "$_was" ]; then
			[ "$_was" = 1 ] && _loss=$((_loss + 1))
			[ "$_v" = 1 ] && _seen=1
			t_event "video=$_v"
			_was=$_v
			_last=-10000
		fi
		if [ $(( $(z_ms) - _last )) -ge 1000 ]; then
			_last=$(z_ms)
			if [ "$_v" = 1 ]; then
				z_draw strip "LIVE CAMERA  $(t_status)" ""
				g_put show 1
			else
				g_hide
				z_draw stage "$Z_TITLE" "!NO VIDEO SIGNAL
The camera input is open and waiting for video.
>$(t_status)"
			fi
		fi
		if z_hit; then
			[ "$Z_HIT" = stop ] && z_nav stop
			break
		fi
		z_pause 50000
	done
	Z_NOTE="video_seen=$_seen losses=$_loss $(t_status)"
	Z_EVID="camera frames=$(g_cam frames 0) video=$_seen"
	t_end || return 1
	if [ "$_seen" = 1 ]; then Z_RES=OBSERVED; else Z_RES=PARTIAL; Z_NOTE="NO VIDEO SIGNAL. $Z_NOTE"; fi
	return 0
}

# Show the camera only while the PE11 input reads the factory reverse level.
t_auto() {
	t_pe11 || { t_end; return 1; }
	t_open auto || { t_end; return 1; }
	z_flush_tap
	_ev=0 _rel=0 _st=0 _seq=0 _was=-1 _t1=$(z_ms) _last=-10000
	_low0=$T_PIN
	while z_going && [ $(( $(z_ms) - _t1 )) -lt $((180 * G_UNIT)) ]; do
		t_pin
		if [ "$T_MUX" != 0 ]; then
			z_fail "PE11 left input mode"
			break
		fi
		# Three matching reads debounce the pin.
		if { [ "$T_PIN" = 0 ] && [ "$_st" = 0 ]; } || { [ "$T_PIN" = 1 ] && [ "$_st" = 1 ]; }; then
			_seq=$((_seq + 1))
		else
			_seq=0
		fi
		if [ "$_seq" -ge 3 ]; then
			_st=$((1 - _st))
			_seq=0
			if [ "$_st" = 1 ]; then
				_ev=$((_ev + 1)); G_GEAR=reverse
				t_event "reverse entered pe11=0"
			else
				_rel=$((_rel + 1)); G_GEAR=park
				t_event "reverse released pe11=1"
			fi
			g_mark edge
			_last=-10000
		fi
		_v=0
		[ "$_st" = 1 ] && t_video && _v=1
		if [ "$_v" != "$_was" ] || [ $(( $(z_ms) - _last )) -ge 1000 ]; then
			_was=$_v
			_last=$(z_ms)
			if [ "$_v" = 1 ]; then
				z_draw strip "REVERSE DETECTED ON PE11  RELEASE BY RETURNING TO PARK" ""
				g_put show 1
			else
				g_hide
				if [ "$_st" = 1 ]; then
					_m="!REVERSE DETECTED BUT NO VIDEO SIGNAL"
				elif [ "$_ev" = 0 ]; then
					_m="!WAITING FOR REVERSE. NO REVERSE EVENT YET"
				else
					_m="!REVERSE RELEASED. CAMERA HIDDEN"
				fi
				z_draw stage "$Z_TITLE" "$_m
>PE11=$T_PIN MUX=$T_MUX PULL=$T_PULL  EVENTS=$_ev RELEASES=$_rel
>$(t_status)
Hands off in REVERSE. Brake on. Return to PARK to hide the camera."
			fi
		fi
		if z_hit; then
			case "$Z_HIT" in
			stop) z_nav stop; break ;;
			done|skip) break ;;
			esac
		fi
		z_pause 50000
	done
	_note="reverse_events=$_ev releases=$_rel start_level=$_low0 factory_active=0"
	[ -n "$Z_RES" ] && _note="$Z_NOTE $_note"
	Z_NOTE=$_note
	Z_EVID="pe11 reverse_events=$_ev releases=$_rel"
	t_end || return 1
	[ "$Z_RES" = FAILED ] && return 1
	if [ "$_ev" = 0 ]; then
		Z_RES=PARTIAL; Z_NOTE="NO REVERSE EVENT. $Z_NOTE"
	elif [ "$_rel" -ge "$_ev" ] && [ "$_low0" = 1 ]; then
		Z_RES=OBSERVED
	else
		Z_RES=PARTIAL
	fi
	return 0
}

t_monitor_text() {
	t_pin
	if t_video; then _mv=PRESENT; else _mv="NO VIDEO SIGNAL"; fi
	_md=$(g_cam mdiff -1)
	if [ "$_md" -ge 0 ]; then _md="$((_md / 10)).$((_md % 10))"; else _md=NONE; fi
	echo "!SIGNALS READ FROM THE RADIO"
	echo ">PE11=$T_PIN MUX=$T_MUX PULL=$T_PULL"
	z_gpio | fold_gpio
	echo ">VIDEO: $_mv"
	echo ">$(t_status)"
	echo ">VIDEO FRAME CHANGE: $_md"
	echo ">MCU RX FRAMES $(z_st frames)  UNKNOWN $(z_st unknown)"
	if [ -s "$LOGROOT/angle-mcu.log" ]; then
		tail -n 40 "$LOGROOT/angle-mcu.log" | awk '{c[$3]++} END {s=">RECENT MCU RX"; for (k in c) s=s " 0X" toupper(k) "=" c[k]; print s}'
	fi
	echo "!DECODED STEERING ANGLE: NO ANGLE DATA"
	echo "No verified steering angle source exists on this radio."
}

fold_gpio() {
	awk '{ for (i = 1; i <= NF; i++) if ($i ~ /^(PE_DAT|PF_DAT|LRADC|mcu_key|flags|factory_lights)=/) s = s " " $i; print ">" toupper(s) }'
}

t_monitor() {
	t_pe11 || { t_end; return 1; }
	t_open monitor || { t_end; return 1; }
	g_mark watch
	z_flush_tap
	_t1=$(z_ms) _last=-10000
	while z_going && [ $(( $(z_ms) - _t1 )) -lt $((300 * G_UNIT)) ]; do
		if [ $(( $(z_ms) - _last )) -ge 1000 ]; then
			_last=$(z_ms)
			z_draw stage "$Z_TITLE" "$(t_monitor_text)"
		fi
		if z_hit; then
			[ "$Z_HIT" = stop ] && z_nav stop
			break
		fi
		z_pause 50000
	done
	t_pin
	Z_NOTE="monitor pe11=$T_PIN mux=$T_MUX pull=$T_PULL $(t_status) angle=none"
	Z_EVID="passive signals recorded"
	t_end || return 1
	Z_RES=OBSERVED
	return 0
}

# ---------- guided repeated steering windows ----------

t_screen() {
	if t_video; then
		z_draw strip "$1S  $2" ""
		g_put show 1
	else
		g_hide
		z_draw stage "$Z_TITLE" "!$2
!COUNTDOWN $1
GEAR: $G_GEAR   WHEEL: $G_WHEEL
>NO VIDEO SIGNAL. RECORDING CONTINUES.
This step advances on its own. Brake on and vehicle stationary."
	fi
}

# t_phase name units text. Returns 0 to continue, 1 on skip, 2 on stop.
t_phase() {
	g_mark "$1"
	_p0=$(z_ms)
	_pl=$(( $2 * G_UNIT ))
	_ps=-1
	while :; do
		[ "$Z_STOP" = 1 ] && return 2
		_pe=$(( $(z_ms) - _p0 ))
		[ "$_pe" -ge "$_pl" ] && return 0
		_pc=$(( (_pl - _pe + G_UNIT - 1) / G_UNIT ))
		if [ "$_pc" != "$_ps" ]; then
			_ps=$_pc
			t_screen "$_pc" "$3"
		fi
		if z_hit; then
			case "$Z_HIT" in
			done) return 0 ;;
			skip) return 1 ;;
			stop) z_nav stop; return 2 ;;
			esac
		fi
		z_pause 50000
	done
}

# Ask the camera to keep this frame in memory for numeric comparison.
t_ref() {
	[ -n "$1" ] || return 0
	t_video || { t_event "reference $1 unavailable"; return 0; }
	case "$1" in c*) _rq=cref ;; l*) _rq=lref ;; *) _rq=rref ;; esac
	g_put ref "$1"
	_ri=0
	while [ "$(g_cam "$_rq" none)" != "$1" ] && [ "$_ri" -lt 40 ]; do
		z_pause 25000
		_ri=$((_ri + 1))
	done
	t_event "reference $1 acknowledged=$(g_cam "$_rq" none)"
	rm -f "$G_DIR/ref"
	return 0
}

# t_stage n gear wheel text move_units [ref]
t_stage() {
	G_N=$1
	G_GEAR=$2
	G_WHEEL=$3
	T_TOTAL=$((T_TOTAL + 1))
	z_flush_tap
	t_phase move "$5" "NOW: $4"
	_tr=$?
	if [ "$_tr" = 0 ]; then
		t_ref "${6:-}"
		t_phase hold 4 "HOLD STILL: $4"
		_tr=$?
	fi
	case "$_tr" in
	0) g_mark done; G_DONE=$((G_DONE + 1)); return 0 ;;
	1) g_mark skip; return 0 ;;
	esac
	g_mark stop
	return 1
}

# One gear: stationary baseline, then two center left center right center cycles.
t_block() {
	_b=$1 _g=$2 _gu=$(t_up "$2")
	t_stage "$_b" "$_g" still "$_gu BASELINE: HOLD CENTER" 3 "c$_b" || return 1
	_k=0
	while [ "$_k" -lt 2 ]; do
		_k=$((_k + 1))
		_i=0
		for _w in $T_PROMPTS; do
			_i=$((_i + 1))
			_sn=$(( _b + (_k - 1) * 5 + _i ))
			_rf=
			case "$_w" in
			left) _tx="$_gu $_k/2 TURN LEFT"; [ "$_k" = 1 ] && _rf=l$_sn ;;
			right) _tx="$_gu $_k/2 TURN RIGHT"; [ "$_k" = 1 ] && _rf=r$_sn ;;
			*) _tx="$_gu $_k/2 CENTER THE WHEEL" ;;
			esac
			t_stage "$_sn" "$_g" "$_w" "$_tx" 5 "$_rf" || return 1
		done
	done
}

t_ask() {
	# t_ask file key question
	z_ask yesno "$Z_TITLE" "!$3
Answer from what you actually saw."
	case "$Z_HIT" in
	stop) z_nav stop; return 1 ;;
	repeat) Z_AFTER=repeat; return 1 ;;
	esac
	echo "A $(z_ms) $2 $Z_HIT" >> "$1"
	echo "$(z_now) $Z_ID try=$Z_TRY answer $2=$Z_HIT" >> "$Z_OBS"
	T_ANS=$Z_HIT
	return 0
}

t_report() {
	_tw=$(helper_path zcd-input-watch)
	if [ -n "$_tw" ] && "$_tw" --camsteer-report "$LOGROOT" "$1" 2>>"$ERRDST"; then
		z_cmd "CAMSTEER report $1"
		return 0
	fi
	z_cmd "CAMSTEER report $1 failed"
	return 1
}

t_csv() {
	_out=$LOGROOT/camsteer-observations.csv
	echo "system,mode,automatic_preview,video_visible,lines_visible,lines_changed_left,lines_changed_right,returned_to_center,notes" > "$_out"
	for _sys in Factory Linux; do
		for _md in park reverse; do
			_row=
			for _kk in auto video lines left right center; do
				_vv=$(awk -v k="$_sys.$_md.$_kk" '$3 == k { v = $4 } END { print (v == "" ? "unanswered" : v) }' \
					"$LOGROOT/camsteer-answers.log" 2>/dev/null)
				_row="$_row,${_vv:-unanswered}"
			done
			echo "$_sys,$_md$_row,manual entry" >> "$_out"
		done
	done
}

t_questions() {
	# t_questions system gear
	_qf=$LOGROOT/camsteer-answers.log
	_qk=$1.$2
	_qu=$(t_up "$1 $2")
	if [ "$2" = park ]; then
		t_ask "$_qf" "$_qk.auto" "$_qu: DID THE CAMERA APPEAR AUTOMATICALLY?" || return 1
	else
		t_ask "$_qf" "$_qk.auto" "$_qu: DID THE CAMERA APPEAR AUTOMATICALLY IN REVERSE?" || return 1
	fi
	t_ask "$_qf" "$_qk.video" "$_qu: WAS THE CAMERA VIDEO VISIBLE?" || return 1
	t_ask "$_qf" "$_qk.lines" "$_qu: WERE PARKING LINES VISIBLE?" || return 1
	[ "$T_ANS" = no ] && return 0
	t_ask "$_qf" "$_qk.curved" "$_qu: DID THE LINES ACTUALLY CURVE WITH THE WHEEL?" || return 1
	t_ask "$_qf" "$_qk.left" "$_qu: DID THE LINES CHANGE ON A LEFT TURN?" || return 1
	t_ask "$_qf" "$_qk.right" "$_qu: DID THE LINES CHANGE ON A RIGHT TURN?" || return 1
	t_ask "$_qf" "$_qk.center" "$_qu: DID THE LINES RETURN TO CENTER?" || return 1
}

t_guided() {
	_mode=$1
	# PE11 is read as an input when that pin is free.
	if ! t_pe11; then
		z_going || { t_end; return 1; }
		[ -n "$Z_PE11" ] && { t_end; return 1; }
		t_event "pe11 unavailable $Z_NOTE"
		Z_RES=
		Z_NOTE=
	fi
	t_open "$_mode" || { t_end; return 1; }
	_dir=$G_LOG
	case "$_mode" in
	park) t_block 1 park ;;
	reverse)
		t_stage 12 reverse still "SHIFT TO REVERSE. BRAKE ON" 8 &&
			t_block 13 reverse
		;;
	combined)
		t_block 1 park &&
			t_stage 12 reverse still "SHIFT TO REVERSE. BRAKE ON" 8 &&
			t_block 13 reverse
		;;
	esac
	if [ "$_mode" != park ] && z_going; then
		t_stage 24 park still "RETURN TO PARK" 8
	fi
	G_N=0
	g_mark end
	Z_NOTE="windows recorded=$G_DONE/$T_TOTAL save_images=0 mcu_tx=0"
	Z_EVID="camsteer windows=$G_DONE"
	t_end || return 1
	if ! z_going; then
		t_report "$_mode"
		return 1
	fi
	_keep=$Z_NOTE
	_af=$LOGROOT/camsteer-answers.log
	_a0=0
	[ -f "$_af" ] && _a0=$(wc -l < "$_af" | tr -d ' ')
	if [ "$_mode" != park ]; then
		z_ask info "$Z_TITLE" "!CONFIRM THE VEHICLE IS IN PARK
The questions below are only asked after returning to PARK."
	fi
	case "$_mode" in park|combined) t_questions Linux park ;; esac
	if z_going && [ -z "$Z_AFTER" ]; then
		case "$_mode" in reverse|combined) t_questions Linux reverse ;; esac
	fi
	[ -f "$_af" ] && tail -n +$((_a0 + 1)) "$_af" >> "$_dir/angle-answers.log"
	t_csv
	Z_NOTE=$_keep
	t_report "$_mode" || { z_fail "$_keep report failed"; return 1; }
	z_going || return 1
	[ -n "$Z_AFTER" ] && return 0
	if [ "$G_DONE" = "$T_TOTAL" ]; then Z_RES=OBSERVED; else Z_RES=PARTIAL; fi
	z_ask after "$Z_TITLE" "!$Z_NOTE
$(cat "$_dir/summary.txt")"
	Z_AFTER=$Z_HIT
	Z_ASKED=1
	return 0
}

t_park() { t_guided park; }
t_reverse() { t_guided reverse; }
t_combined() { t_guided combined; }

t_factory() {
	t_questions Factory park
	if z_going && [ -z "$Z_AFTER" ]; then
		t_questions Factory reverse
	fi
	t_csv
	Z_NOTE="factory comparison entered by hand in camsteer-observations.csv"
	z_going || return 1
	Z_USERANS=1
	Z_RES=OBSERVED
	return 0
}

T_CHECKLIST="!ORIGINAL RADIO COMPARISON
Power off and boot the original firmware with this SD card removed.
1 In Park: is there any camera view or are lines shown?
2 Brake on in Reverse: does the camera appear automatically?
3 Is real video visible and are parking lines visible?
4 Turn left then center then right then center while parked.
5 Note whether the lines truly curve and return to center.
6 Return to Park and enter the answers under FACTORY ENTRY.
Do not open factory settings. Do not insert update files."

t_results() {
	Z_ID=t_results
	echo t_results > "$LOGROOT/collect.testid"
	_rs=$Z_TMP/camsteer-review
	{
		echo "!STARTUP: SPLASH $T_SPLASH  PRESET $(t_up "$T_PRESET")"
		for _nm in live auto monitor; do
			_rl=$(awk -F '\t' -v i="t_$_nm" '$2 == i { v = $4 " " $6 } END { print v }' "$Z_ATT")
			[ -n "$_rl" ] && echo "$(t_up "$_nm"): $(t_up "$_rl")"
		done
		_rl=$(awk -F '\t' '$2 == "r_pe11" { v = $4 " " $6 } END { print v }' "$Z_ATT")
		[ -n "$_rl" ] && echo "REVERSE INPUT: $(t_up "$_rl")"
		for _nm in park reverse combined; do
			[ -f "$LOGROOT/camsteer-$_nm/summary.txt" ] || continue
			echo "!$(t_up "$_nm") TEST"
			cat "$LOGROOT/camsteer-$_nm/summary.txt"
		done
		if [ -s "$LOGROOT/camsteer-answers.log" ]; then
			echo "!FACTORY / LINUX COMPARISON"
			for _md in park reverse; do
				for _kk in auto:auto-camera video:video lines:lines curved:curved left:left right:right center:center; do
					_k=${_kk%%:*}
					_fa=$(awk -v k="Factory.$_md.$_k" '$3 == k { v = $4 } END { print (v == "" ? "-" : v) }' "$LOGROOT/camsteer-answers.log")
					_li=$(awk -v k="Linux.$_md.$_k" '$3 == k { v = $4 } END { print (v == "" ? "-" : v) }' "$LOGROOT/camsteer-answers.log")
					echo "$(t_up "$_md ${_kk#*:}: FACTORY $_fa / LINUX $_li")"
				done
			done
		fi
		echo "!DECODED STEERING ANGLE: NONE. VIDEO CHANGE IS NOT AN ANGLE."
	} > "$_rs"
	cp "$_rs" "$LOGROOT/camsteer-review.txt"
	_cnt=$(wc -l < "$_rs" | tr -d ' ')
	_pg=0
	while :; do
		_from=$((_pg * 12 + 1))
		z_ask review "CAMERA & STEERING REVIEW $((_pg + 1))/$(( (_cnt + 11) / 12 ))" "$(sed -n "$_from,$((_from + 11))p" "$_rs")"
		case "$Z_HIT" in
		next) [ $((_from + 11)) -lt "$_cnt" ] && _pg=$((_pg + 1)) ;;
		prev) [ "$_pg" -gt 0 ] && _pg=$((_pg - 1)) ;;
		*) return 0 ;;
		esac
	done
}

# PE11 changes reuse the r_pe11 consent prompt.
T_PINNOTE="PE11 is set only as a pulled-up input and restored afterward."
T_GUIDE="Vehicle stationary. Brake on. Each step has its own countdown and advances without a touch. SKIP and STOP stay available."

run_0103_camsteer() {
	Z_SECTION=camsteer
	while z_going && [ "$Z_SAFE" = 1 ]; do
		Z_ID=camsteer
		echo camsteer > "$LOGROOT/collect.testid"
		z_ask camsteer "CAMERA & STEERING" "!$(t_up "$T_VEHICLE")   PRESET $(t_up "$T_PRESET")
SPLASH $T_SPLASH. Real hardware readings only. Keep the vehicle stationary with the brake pressed."
		_ch=$Z_HIT
		log "0105R2 CAMERA & STEERING $_ch"
		case "$_ch" in
		live)
			z_step t_live "LIVE CAMERA" "Opens the camera now in any gear. Video is shown whenever a signal is present. Nothing is drawn over the image." t_live
			;;
		auto)
			z_step t_auto "AUTOMATIC REVERSE" "$T_PINNOTE The camera appears while PE11 reads the factory reverse level and hides when it is released. Start in PARK." t_auto consent
			;;
		pe11)
			z_step r_pe11 "CAMERA: REVERSE INPUT PE11" "New. Sets only PE11 as a pulled-up input, the way the factory firmware reads reverse, and restores it afterward. Stay parked with the brake pressed." r_pe11 consent
			;;
		park)
			z_step t_park "STEERING IN PARK" "$T_GUIDE A baseline and two center left center right center cycles. $T_PINNOTE" t_park consent
			;;
		reverse)
			z_step t_reverse "STEERING IN REVERSE" "$T_GUIDE Shift to REVERSE on the prompt and back to PARK at the end. $T_PINNOTE" t_reverse consent
			;;
		combined)
			z_step t_combined "COMBINED TEST" "$T_GUIDE PARK cycles then REVERSE cycles then back to PARK. About four minutes. $T_PINNOTE" t_combined consent
			;;
		monitor)
			z_step t_monitor "SIGNAL MONITOR" "Shows live PE11, passive inputs, camera status and MCU receive counts. $T_PINNOTE No MCU command is sent." t_monitor consent
			;;
		results) t_results ;;
		factory)
			z_step t_factory "FACTORY COMPARISON" "Enter what you saw on the original radio software. This only stores your answers." t_factory
			;;
		checklist)
			Z_ID=t_checklist
			echo t_checklist > "$LOGROOT/collect.testid"
			z_ask info "ORIGINAL RADIO CHECKLIST" "$T_CHECKLIST"
			;;
		remote) z_resume_offer steer && z_section steer; Z_RESUME=0 ;;
		*) break ;;
		esac
		t_end
		z_cleanup
		z_mem camsteer
		z_save || log "0105R2 checkpoint after $_ch not saved"
		Z_SECTION=camsteer
		if [ "$Z_BACK" = 1 ]; then
			Z_BACK=0
		fi
		if [ "${Z_LOWMEM:-0}" = 1 ]; then
			z_nav stop
		fi
	done
	t_end
	return 0
}

# ---------- camera and vehicle ----------

z_preview() {
	if ! z_live; then
		z_cmd "CAMERA SIMULATED"
		return 0
	fi
	_c=$(helper_path zcd-camera-preview.sh)
	[ -n "$_c" ] || { z_cmd "CAMERA FAIL missing"; return 1; }
	z_pending_stop
	z_going || { z_cmd "CAMERA REFUSED"; return 1; }
	z_cmd "CAMERA open"
	ZCD_CAMERA_CANCEL=1 ZCD_CAMERA_GRAY="${Z_GRAY:-0}" /bin/sh "$_c" > /dev/null 2>>"$ERRDST" &
	_cpid=$!
	z_wait_helper "$_cpid" cancel
	_rc=$?
	z_cmd "CAMERA closed rc=$_rc pid=$_cpid"
	return "$_rc"
}

# The preview covers the screen, so the bottom STOP strip stays active.
z_camera() {
	z_busy "OPENING CAMERA
!TAP THE BOTTOM OF THE SCREEN TO STOP"
	z_preview
	_camrc=$?
	z_poll_stop && return 1
	return "$_camrc"
}

r_preview() {
	z_camera || { z_fail "camera preview failed"; return 1; }
	Z_NOTE="manual TVD preview opened and closed"
	z_result ask "!DID THE CAMERA IMAGE OPEN AND THEN CLOSE?"
}

z_signal() {
	# baseline, action, release
	Z_FILTER=press
	z_signal_run "$@"
	_sr=$?
	Z_FILTER=
	return "$_sr"
}

z_signal_feed() {
	echo ">$(z_gpio | awk '{print $1, $2, $6, $10}')"
	z_feed 5
}

z_signal_run() {
	z_busy "RECORDING BASELINE. WAIT."
	z_mark
	_base=$(z_gpio)
	_t0=$(z_ms)
	while [ $(( $(z_ms) - _t0 )) -lt $((Z_HOLD_S * 1000)) ]; do
		z_poll_stop && return 1
		z_pause 100000
	done
	z_capture
	_nb=$Z_COUNT
	z_watch "$1" "$Z_WATCH_S" z_signal_feed || return 1
	_during=$(z_gpio)
	_nd=$Z_COUNT
	z_watch "$2" "$Z_WATCH_S" z_signal_feed || return 1
	_after=$(z_gpio)
	_na=$Z_COUNT
	{
		echo "$(z_now) $Z_ID baseline $_base"
		echo "$(z_now) $Z_ID during $_during"
		echo "$(z_now) $Z_ID after $_after"
	} >> "$Z_OBS"
	Z_NOTE="signal discovery baseline_events=$_nb during_events=$_nd after_events=$_na during=[$_during]"
	if [ "$_during" != "$_base" ] || [ "$_nd" -gt 0 ]; then Z_RES=OBSERVED; else Z_RES=PARTIAL; fi
}

r_reverse() {
	z_signal "Keep the brake pressed and shift into REVERSE. Tap DONE while still in reverse." \
		"Shift back into PARK. Tap DONE."
}

# PE11 only as a pulled-up input, as factory desktop 0x2c30 configures it.
z_pe11_restore() {
	_rm=${Z_PE11% *}
	_rp=${Z_PE11#* }
	_o=$(ZCD_PE11_EXECUTE=1 "$(helper_path zcd-reg)" pe11 restore "$_rm" "$_rp" 2>>"$ERRDST") || { z_cmd "PE11 restore FAIL"; return 1; }
	Z_PE11=
	z_cmd "PE11 restored $_o"
}

r_level() { echo "$1" | sed -n 's/.* PE11=\([^ ]*\) .*/\1/p'; }

z_pe11_input() {
	if z_live; then
		_rg=$(helper_path zcd-reg)
		_c=$(devmem 0x01C20894 32 2>/dev/null)
		_u=$(devmem 0x01C208AC 32 2>/dev/null)
		case "$_c$_u" in 0x*0x*) ;; *) z_fail "PE11 registers unreadable"; return 1 ;; esac
		_m0=$(( (_c >> 12) & 15 ))
		_u0=$(( (_u >> 22) & 3 ))
		case "$_m0:$_u0" in
		0:[0-2]|7:[0-2]) ;;
		*) z_na "PE11 is in use mux=$_m0 pull=$_u0"; return 1 ;;
		esac
		[ -n "$_rg" ] || { z_fail "PE11 helper missing"; return 1; }
		z_pending_stop
		z_going || return 1
		Z_PE11="$_m0 $_u0"
		_o=$(ZCD_PE11_EXECUTE=1 "$_rg" pe11 input 2>>"$ERRDST") || { z_fail "PE11 input setup failed"; return 1; }
		z_cmd "PE11 input $_o"
	else
		z_cmd "PE11 input SIMULATED"
	fi
	return 0
}

r_pe11() {
	z_pe11_input || return 1
	z_signal "Keep the brake pressed and shift into REVERSE. Tap DONE while still in reverse." \
		"Shift back into PARK. Tap DONE." || return 1
	_l0=$(r_level "$_base")
	_l1=$(r_level "$_during")
	_l2=$(r_level "$_after")
	if [ -n "$Z_PE11" ] && ! z_pe11_restore; then
		z_fail "PE11 restore failed"
		return 1
	fi
	Z_NOTE="PE11 input park=$_l0 reverse=$_l1 park_again=$_l2 factory_active=0"
	case "$_l0$_l1$_l2" in
	101) Z_RES=PASS ;;
	*) Z_RES=PARTIAL ;;
	esac
}

r_audio() {
	z_media_setup dac 15 15 camera || return 1
	z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
	z_busy "TONE BEFORE CAMERA"
	z_play_start 1 || { z_fail "playback did not become active"; return 1; }
	z_play_end || { z_fail "playback before camera failed"; return 1; }
	z_tx 83 || { z_fail "MCU mute failed"; return 1; }
	z_audio stop || { z_fail "audio stop failed"; return 1; }
	z_camera || { z_fail "camera preview failed"; return 1; }
	z_media dac 15 15 camera
}

r_gray() {
	Z_GRAY=1
	z_camera
	_grc=$?
	Z_GRAY=0
	[ "$_grc" = 0 ] || { z_fail "grayscale camera preview failed"; return 1; }
	Z_NOTE="grayscale fallback TVD preview opened and closed"
	z_result ask "!DID THE GRAYSCALE CAMERA IMAGE OPEN AND THEN CLOSE?"
}

run_0103_camera() {
	z_step r_preview "CAMERA: PREVIEW" "Opens the reverse camera in color for eight seconds with the faster renderer and records the frame rate. Tap the bottom of the screen to stop." r_preview
	z_step r_reverse "CAMERA: REVERSE SIGNAL DISCOVERY" "Records signals before, during and after reverse. Stay parked with the brake pressed." r_reverse
	z_step r_pe11 "CAMERA: REVERSE INPUT PE11" "New. Sets only PE11 as a pulled-up input, the way the factory firmware reads reverse, and restores it afterward. Stay parked with the brake pressed." r_pe11 consent
	z_absent r_auto "automatic reverse preview needs a verified reverse trigger"
	z_step r_audio "CAMERA: AUDIO RESTORE" "Plays a tone, opens and closes the camera, then plays the tone again." r_audio
	if [ "${Z_FULL:-0}" != 1 ]; then
		z_step r_gray "CAMERA: GRAYSCALE FALLBACK" "Optional. Opens the reverse camera with the earlier luma-only preview." r_gray
	fi
}

v_lights() {
	z_signal "Turn the headlights ON. Tap DONE." "Turn the headlights OFF. Tap DONE." || return 1
	z_live || return 0
	_v0=${_base##*factory_lights=}
	_v1=${_during##*factory_lights=}
	_v2=${_after##*factory_lights=}
	Z_NOTE="$Z_NOTE factory_lights=$_v0/$_v1/$_v2"
	[ "$_v0/$_v1/$_v2" = off/on/off ] && Z_RES=PASS
	return 0
}
v_other() { z_signal "Operate one other vehicle input. Tap DONE." "Release that input. Tap DONE."; }

v_sd() {
	z_live || { Z_NOTE=simulated; return 0; }
	[ -b /dev/mmcblk0p2 ] || { z_na "SD block device missing"; return 1; }
	z_busy "READING SD BLOCKS"
	_s1=$(dd if=/dev/mmcblk0p2 bs=65536 count=16 iflag=direct 2>/dev/null | cksum)
	z_poll_stop && return 1
	_s2=$(dd if=/dev/mmcblk0p2 bs=65536 count=16 iflag=direct 2>/dev/null | cksum)
	z_poll_stop && return 1
	Z_NOTE="read-only p2 cksum $_s1 / $_s2"
	case "$_s1" in *" 1048576") ;; *) z_fail "SD read failed"; return 1 ;; esac
	if [ "$_s1" = "$_s2" ]; then Z_RES=PASS; else Z_RES=FAILED; fi
}

run_0103_vehicle() {
	z_step v_lights "VEHICLE: HEADLIGHTS" "Records signals before, during and after the headlights are on." v_lights
	z_step v_other "VEHICLE: OTHER INPUT" "Records any other vehicle input you choose." v_other
	z_step v_sd "VEHICLE: SD READ CHECK" "Reads the same SD blocks twice and compares them." v_sd
}

# ---------- USB ----------

z_usb_list() {
	for _d in /sys/bus/usb/devices/*; do
		[ -r "$_d/idVendor" ] || continue
		_vid=$(cat "$_d/idVendor")
		_pid=$(cat "$_d/idProduct" 2>/dev/null)
		[ "$_vid" = 1d6b ] && continue
		echo "$_vid:$_pid"
	done
}

z_usb_feed() { z_usb_list | sed 's/^/>USB /'; }

u_usb() {
	z_watch "Plug the phone into the front USB port. Tap DONE." "$Z_WATCH_S" z_usb_feed || return 1
	_list=$(z_usb_list | tr '\n' ' ')
	Z_NOTE="usb devices: ${_list:-none}"
	if [ -n "$_list" ]; then Z_RES=PASS; else Z_RES=FAILED; fi
	_acc=none
	for _u in $_list; do
		case "$_u" in 18d1:2d0[0-5]) _acc=$_u ;; esac
	done
	if [ "$_acc" != none ]; then
		z_record u_accessory OBSERVED "accessory-mode device id $_acc present; this package did not negotiate it"
	else
		z_record u_accessory NOT_AVAILABLE "no accessory-mode device; AOAP negotiation is not implemented here"
	fi
}

run_0103_usb() {
	z_step u_usb "USB: DEVICE DETECTION" "Detects a device on the front USB port." u_usb
	z_absent u_aoap "AOAP negotiation is not implemented in this diagnostic"
	z_absent u_projection "Android Auto projection is not packaged in this diagnostic"
}

# ---------- MCU ----------

z_mcu_feed() {
	echo ">FRAMES $(z_st frames) BAD $(z_st bad) UNKNOWN $(z_st unknown)"
	echo ">BLUETOOTH $(z_bt_name)"
	z_feed
}

m_link() {
	if z_live && ! z_svc_ok; then
		z_fail "MCU service is not running"
		return 1
	fi
	_f0=$(z_st frames)
	z_watch "Watching MCU traffic on UART2. Tap DONE." "$Z_WATCH_S" z_mcu_feed || return 1
	_f1=$(z_st frames)
	Z_NOTE="frames $_f0->$_f1 bad=$(z_st bad) unknown=$(z_st unknown)"
	_l=$(z_st link_ms)
	if [ "$_f1" -gt 0 ] && [ "$_l" -ge 0 ] && [ $(( $(z_ms) - _l )) -le 5000 ]; then
		Z_RES=PASS
	else
		Z_RES=FAILED
	fi
}

m_raw() {
	z_live || { Z_NOTE=simulated; return 0; }
	z_svc_ok || { z_fail "MCU service is not running"; return 1; }
	echo allow > "$LOGROOT/mcu-sensitive" || { z_fail "could not enable capture"; return 1; }
	Z_SENS=1
	z_cmd "SENSITIVE capture allowed"
	Z_RES=OBSERVED
	Z_NOTE="sensitive raw capture allowed for this boot"
}

run_0103_mcu() {
	z_step m_link "MCU: LINK MONITOR" "Checks that MCU reports are arriving." m_link
	z_going || return 1
	z_sens_off
	z_step m_raw "MCU: SENSITIVE RAW CAPTURE" "Optional. Skip to keep phone numbers, names, contacts and track text blanked. Allowing saves them unredacted to private/mcu-svc-sensitive.bin on the SD card until power off." m_raw consent || z_sens_off
}

z_sens_off() {
	rm -f "$LOGROOT/mcu-sensitive"
	[ "$Z_SENS" = 1 ] && z_cmd "SENSITIVE capture off"
	Z_SENS=0
}

# ---------- report and save ----------

z_mem() {
	_m=$(awk '/^MemAvailable:/{print $2}' /proc/meminfo 2>/dev/null)
	_u=$(du -sk "$LOGROOT" 2>/dev/null | awk '{print $1}')
	_r=$(du -sk "$LOGROOT/private" 2>/dev/null | awk '{print $1}')
	echo "$(z_now) $1 mem_available_kb=${_m:-0} results_kb=${_u:-0} raw_uart_kb=${_r:-0}" >> "$LOGROOT/memory.log"
	# Preserve evidence on SD and stop before the RAM results area fills.
	if [ "${_u:-0}" -gt 10240 ] || { [ -n "$_m" ] && [ "$_m" -lt 3072 ]; }; then
		log "0103 LOW MEMORY results_kb=${_u:-0} mem_available_kb=${_m:-0}"
		Z_LOWMEM=1
	fi
}

z_report() {
	awk -F '\t' -v b="$REV" -v md="$Z_MODE" -v now="$(z_now)" -v sf="$Z_SAFE" '
	function q(s) { gsub(/\\/, "\\\\", s); gsub(/"/, "\\\"", s); gsub(/[\001-\037]/, " ", s); return "\"" s "\"" }
	FILENAME == ARGV[1] { split($0, h, " "); if (h[1] != "") { hn++; hk[hn]=h[1]; hv[hn]=h[2] } next }
	FILENAME == ARGV[2] { if ($2 == "") next; n++; t[n]=$1; id[n]=$2; a[n]=$3; c[n]=$4; m[n]=$5; o[n]=$6
		if (!($2 in last)) order[++k]=$2; last[$2]=$4; next }
	FILENAME == ARGV[3] { cmd[++cn]=$0; next }
	END {
		printf "{\n  \"build\": %s,\n  \"mode\": %s,\n  \"time\": %s,\n  \"volume_ceiling\": 39,\n  \"start_volume\": 20,\n  \"aux_volume_range\": \"0-39\",\n  \"codec_gain_hold\": 20,\n  \"pe2\": \"observe-only\",\n", q(b), q(md), q(now)
		printf "  \"safe_state\": %s,\n  \"hashes\": {", (sf == 1 ? "true" : "false")
		for (i=1; i<=hn; i++) printf "%s\n    %s: %s", (i>1?",":""), q(hk[i]), q(hv[i])
		printf "\n  },\n  \"results\": {"
		for (i=1; i<=k; i++) printf "%s\n    %s: %s", (i>1?",":""), q(order[i]), q(last[order[i]])
		printf "\n  },\n  \"attempts\": ["
		for (i=1; i<=n; i++) printf "%s\n    {\"time\": %s, \"test\": %s, \"attempt\": %d, \"result\": %s, \"mode\": %s, \"note\": %s}", (i>1?",":""), q(t[i]), q(id[i]), a[i], q(c[i]), q(m[i]), q(o[i])
		printf "\n  ],\n  \"commands\": ["
		for (i=1; i<=cn; i++) printf "%s\n    %s", (i>1?",":""), q(cmd[i])
		printf "\n  ]\n}\n"
	}' /etc/zcd-0103-hashes "$Z_ATT" "$Z_CMD" > "$LOGROOT/zcd-0103-report.json.tmp" || return 1
	mv "$LOGROOT/zcd-0103-report.json.tmp" "$LOGROOT/zcd-0103-report.json" || return 1
	awk -F '\t' '
	$2 != "" { if (!($2 in l)) o[++k]=$2; l[$2]=$4; n[$2]++ }
	END {
		split("PASS HEARD OBSERVED PARTIAL WRONG_SPEAKER BLIP_ONLY NOT_HEARD FAILED UNKNOWN NOT_AVAILABLE SKIPPED STOPPED SIMULATED", cats, " ")
		for (i=1; i<=13; i++) {
			cnt=0
			for (j=1; j<=k; j++) if (l[o[j]] == cats[i]) cnt++
			printf "%s: %d\n", cats[i], cnt
			for (j=1; j<=k; j++) if (l[o[j]] == cats[i]) printf "  %s attempts=%d\n", o[j], n[o[j]]
		}
	}' "$Z_ATT" > "$LOGROOT/zcd-0103-summary.txt"
	if [ -s "$LOGROOT/evidence.tsv" ]; then
		awk -F '\t' '
		NR > 1 { l[$1] = $7 }
		END {
			print "EVIDENCE:"
			split("user_confirmed hardware_observed software_completed unknown skipped failed", c, " ")
			for (i = 1; i <= 6; i++) {
				n = 0
				for (t in l) if (l[t] == c[i]) n++
				printf "  %s %d\n", c[i], n
			}
		}' "$LOGROOT/evidence.tsv" >> "$LOGROOT/zcd-0103-summary.txt"
	fi
	if [ -s "$LOGROOT/speaker-channels.conf" ]; then
		echo "SPEAKER CHANNELS:" >> "$LOGROOT/zcd-0103-summary.txt"
		sed -n '/^#/!s/^/  /p' "$LOGROOT/speaker-channels.conf" >> "$LOGROOT/zcd-0103-summary.txt"
	fi
}

z_save() {
	z_mem save
	z_report || { log "0103 SAVE FAIL report"; return 1; }
	[ "${LOG_FAIL:-0}" = 0 ] || { log "0103 SAVE FAIL earlier log write"; return 1; }
	z_sd_mounted || { log "0103 SAVE FAIL SD not mounted"; return 1; }
	mkdir -p "$SDROOT" 2>/dev/null || { log "0103 SAVE FAIL mkdir"; return 1; }
	# One retry covers a transient service file renamed during the copy.
	cp -R "$LOGROOT/." "$SDROOT/" 2>/dev/null || cp -R "$LOGROOT/." "$SDROOT/" 2>/dev/null ||
		{ log "0103 SAVE FAIL copy"; return 1; }
	sync || { log "0103 SAVE FAIL sync"; return 1; }
	for _f in attempts.tsv commands.log zcd-0103-report.json zcd-0103-summary.txt; do
		cmp -s "$LOGROOT/$_f" "$SDROOT/$_f" || { log "0103 SAVE FAIL verify $_f"; return 1; }
	done
	log "0103 SAVE OK"
}

run_0103_review() {
	Z_ID=review
	echo review > "$LOGROOT/collect.testid"
	z_report || note_log_fail
	_total=$(wc -l < "$LOGROOT/zcd-0103-summary.txt")
	_pg=0
	while :; do
		_from=$((_pg * 17 + 1))
		_to=$((_from + 16))
		_body=$(sed -n "${_from},${_to}p" "$LOGROOT/zcd-0103-summary.txt" | sed 's/^\([A-Z]\)/!\1/')
		z_ask review "REVIEW PAGE $((_pg + 1)) OF $(( (_total + 16) / 17 ))" "$_body"
		case "$Z_HIT" in
		next) [ "$_to" -lt "$_total" ] && _pg=$((_pg + 1)) ;;
		prev) [ "$_pg" -gt 0 ] && _pg=$((_pg - 1)) ;;
		*) return 0 ;;
		esac
	done
}

z_safe_state() {
	z_cleanup || return 1
	[ "$Z_SAFE" = 1 ] && [ -z "$Z_STAGE" ] && [ -z "$Z_PLAYER" ] && [ ! -f "$LOGROOT/mcu-stage" ]
}

run_0103_keyoff() {
	Z_ID=v_keyoff
	Z_TITLE="KEY OFF"
	echo v_keyoff > "$LOGROOT/collect.testid"
	if ! z_safe_state; then
		z_record v_keyoff FAILED "key-off withheld: safe state not confirmed"
		z_ask info "$Z_TITLE" "!KEY OFF WITHHELD. SAFE STATE NOT CONFIRMED."
		return 1
	fi
	if ! z_save; then
		z_record v_keyoff FAILED "key-off withheld: SD save failed"
		z_ask info "$Z_TITLE" "!KEY OFF WITHHELD. RESULTS WERE NOT SAVED TO SD."
		return 1
	fi
	z_ask run "$Z_TITLE" "Results are saved to SD and audio is muted.
Run this only when you are ready to switch the ignition off."
	case "$Z_HIT" in
	run) ;;
	skip) z_record v_keyoff SKIPPED "key-off skipped"; z_save; return $? ;;
	*) z_nav "$Z_HIT"; return 1 ;;
	esac
	z_record v_keyoff OBSERVED "key-off observation started after verified save"
	z_save || { z_ask info "$Z_TITLE" "!KEY OFF WITHHELD. SAVE FAILED."; return 1; }
	z_mark
	z_flush_tap
	_t0=$(z_ms)
	_last=-10000
	while [ $(( $(z_ms) - _t0 )) -lt $((Z_WATCH_S * 1000)) ]; do
		if [ $(( $(z_ms) - _last )) -ge 1000 ]; then
			_last=$(z_ms)
			{
				echo "$(z_now) $(z_gpio)"
				z_events
			} > "$SDROOT/keyoff-events.log" 2>/dev/null && sync || {
				z_record v_keyoff FAILED "key-off log write failed"
				z_ask info "$Z_TITLE" "!KEY OFF LOG WRITE FAILED. DO NOT SWITCH OFF."
				return 1
			}
			z_draw watch "$Z_TITLE" "Switch the ignition off now. Tap DONE to cancel.
$(z_feed)"
		fi
		if z_hit; then
			case "$Z_HIT" in stop|back) z_nav "$Z_HIT" ;; esac
			break
		fi
		z_pause 100000
	done
	z_capture
	z_save
}

# Main menu while automatic call handling is on.
zcd_0103_menu_choice() {
	Z_CHOICE=
	Z_STOP=0
	Z_BACK=0
	Z_INACT=0
	Z_LAYOUT=
	Z_ID=menu
	Z_SECTION=menu
	echo menu > "$LOGROOT/collect.testid"
	while [ -z "$Z_CHOICE" ]; do
		_mc=0
		set --
		while [ -z "${2:-}" ]; do
			if z_tap_read; then
				set -- "$Z_X" "$Z_Y"
				break
			fi
			_mc=$((_mc + 1))
			if [ $((_mc % 6)) = 0 ] && z_autocall_due; then
				z_autocall menu
				z_save || log "0104 autocall save failed"
				Z_STOP=0
				Z_BACK=0
				Z_LAYOUT=
				Z_ID=menu
				echo menu > "$LOGROOT/collect.testid"
				show_menu_0103
				[ "$Z_AUTOCALL" = 1 ] || return 0
			fi
			if [ -n "${Z_TOUCH_PID:-}" ] && ! kill -0 "$Z_TOUCH_PID" 2>/dev/null; then
				return 0
			fi
			z_pause 50000
		done
		[ -n "${2:-}" ] || continue
		if [ "${ZCD_UI_RETURN:-0}" = 1 ] && [ "$2" -ge 0 ] && [ "$2" -lt 40 ]; then
			Z_CHOICE=uihome
		else
			Z_CHOICE=$("$Z_FB" --hit-menu-0103 "$1" "$2" 2>>"$ERRDST")
		fi
		if [ -n "$Z_CHOICE" ]; then
			log "tap menu x=$1 y=$2 hit=$Z_CHOICE"
		else
			log "tap menu x=$1 y=$2 missed button"
		fi
	done
}

# Put the earlier boot's history in front of this boot's, once.
z_resume_import() {
	_src=$Z_PREV
	awk -F '\t' -v OFS='\t' -v from="${_src##*/}" '
	$2 == "" { next }
	{
		$3 = ++n[$2]
		if (FILENAME == ARGV[1] && $6 !~ /^resumed from /) $6 = "resumed from " from ": " $6
		print
	}' "$_src/attempts.tsv" "$Z_ATT" > "$Z_ATT.tmp" && mv "$Z_ATT.tmp" "$Z_ATT" || { note_log_fail; return 1; }
	_ev=$LOGROOT/evidence.tsv
	[ -s "$_ev" ] || printf 'test\tattempt\tresult\tsoftware_command\thardware_response\tuser_result\tclass\n' > "$_ev"
	_pe=$_src/evidence.tsv
	[ -f "$_pe" ] || _pe=/dev/null
	{
		head -n 1 "$_ev"
		awk -F '\t' -v OFS='\t' 'FNR > 1 && $1 != "" { $2 = ++n[$1]; print }' "$_pe" "$_ev"
	} > "$_ev.tmp" && mv "$_ev.tmp" "$_ev" || { note_log_fail; return 1; }
	if [ -s "$_src/speaker-map.log" ]; then
		: >> "$LOGROOT/speaker-map.log"
		cat "$_src/speaker-map.log" "$LOGROOT/speaker-map.log" > "$LOGROOT/speaker-map.log.tmp" &&
			mv "$LOGROOT/speaker-map.log.tmp" "$LOGROOT/speaker-map.log" && k_channels || note_log_fail
	fi
	Z_IMPORTED=1
	log "0104 RESUME imported history from $_src"
	z_progress
}

# Offer to continue after earlier completed tests.
z_resume_offer() {
	Z_RESUME=0
	: > "$Z_TMP/resume"
	_prev=
	[ -n "${Z_PREV:-}" ] && [ "${Z_IMPORTED:-0}" = 0 ] && [ -s "$Z_PREV/attempts.tsv" ] && _prev=$Z_PREV/attempts.tsv
	# shellcheck disable=SC2086
	awk -F '\t' -v s="$1" '
	$2 != "" { l[$2] = $4 }
	END {
		split("mcu:m_ bt:b_ speakers:k_ audio:a_ fm:f_ panel:c_ angle:g_ steer:s_ camera:r_ vehicle:v_ usb:u_ phone:p_", pre, " ")
		for (i in pre) { split(pre[i], kv, ":"); px[kv[1]] = kv[2] }
		for (id in l) {
			if (s != "full" && index(id, px[s]) != 1) continue
			if (id ~ /^(p_auto|p_autoon|m_raw|v_keyoff)$/) continue
			if (id ~ /^t_/) continue
			if (l[id] ~ /^(STOPPED|FAILED|NOT_AVAILABLE|SKIPPED)$/) continue
			print id
		}
	}' $_prev "$Z_ATT" > "$Z_TMP/resume"
	_rc_n=$(wc -l < "$Z_TMP/resume" | tr -d ' ')
	[ "$_rc_n" -gt 0 ] || return 0
	Z_ID=resume
	echo resume > "$LOGROOT/collect.testid"
	z_ask resume "CONTINUE EARLIER TESTS" "!$_rc_n TESTS ALREADY HAVE RESULTS.
RESUME keeps those results and runs the remaining tests.
START OVER runs every test again. Earlier results stay recorded."
	case "$Z_HIT" in
	resume)
		Z_RESUME=1
		log "0104 RESUME $1 kept=$_rc_n"
		if [ -n "$_prev" ]; then
			z_resume_import || { Z_RESUME=0; z_nav stop; return 1; }
		fi
		;;
	restart) log "0104 START OVER $1" ;;
	*) z_nav "$Z_HIT"; return 1 ;;
	esac
	return 0
}

z_section() {
	z_going || return 1
	Z_SECTION=$1
	log "0103 SECTION $1"
	"run_0103_$1"
	z_cleanup
	z_mem "$1"
	z_save || log "0103 checkpoint after $1 not saved"
	if [ "${Z_LOWMEM:-0}" = 1 ] && [ "$Z_STOP" = 0 ]; then
		z_nav stop
		z_ask info "LOW MEMORY" "!The session stopped to protect the saved results. Choose FINISH."
	fi
	# Preserve BACK through the checkpoint so FULL can return to the menu.
	z_going
}

run_0103_full() {
	z_resume_offer full || return 1
	Z_ID=scope
	echo scope > "$LOGROOT/collect.testid"
	z_ask scope "CHOOSE TEST SCOPE" "!NEW TESTS ONLY runs audio isolation, front-panel buttons and the other 0105 checks.
ALL TESTS runs the complete sequence again.
Every test remains available from the main menu."
	case "$Z_HIT" in
	new) Z_NEWONLY=1; log "0105 SCOPE new tests only" ;;
	all) Z_NEWONLY=0; log "0105 SCOPE all tests" ;;
	*) Z_RESUME=0; z_nav "$Z_HIT"; return 1 ;;
	esac
	Z_FULL=1
	_secs="mcu bt speakers audio fm panel angle camera vehicle usb phone"
	# z_step skips tests outside the scope of Z_NEW_TESTS.
	[ "$Z_NEWONLY" = 1 ] && _secs="fm panel audio camera vehicle"
	for _sec in $_secs; do
		z_section "$_sec" || break
		if [ "$_sec" = bt ]; then
			Z_SECTION=autocall
			z_autocall_step p_autoon
			z_going || break
		fi
	done
	Z_FULL=0
	Z_RESUME=0
	Z_NEWONLY=0
	[ "$Z_BACK" = 0 ] || return 0
	run_0103_review
	if [ "$Z_STOP" = 0 ]; then
		run_0103_keyoff
	fi
}

show_menu_0103() {
	_t="ZCD7106 0105R2 HARDWARE TEST"
	z_live || _t="ZCD7106 0105R2 SIMULATION"
	if [ "${ZCD_UI_RETURN:-0}" = 1 ]; then
		_t="TAP TITLE FOR HOME  0107R3 CHECKS"
	fi
	if [ -n "$Z_FB" ] && [ -e /dev/fb0 ]; then
		"$Z_FB" --menu-0103 "$_t" 2>>"$ERRDST" && return 0
	fi
	screen "$_t"
}

run_choice_0103() {
	Z_STOP=0
	Z_BACK=0
	Z_INACT=0
	Z_LAYOUT=
	z_tap_read
	if [ "$Z_SAFE" = 0 ]; then
		case "$1" in
		review|finish) ;;
		*)
			z_ask info "HARDWARE LOCKED" "!A protective cleanup failed. Only REVIEW and FINISH remain."
			return 0
			;;
		esac
	fi
	case "$1" in
	gain) Z_RESUME=0; Z_NEWONLY=0; z_section gain ;;
	full) run_0103_full ;;
	audio|speakers|bt|phone|fm|panel|angle|steer|camera|vehicle|usb|mcu)
		z_resume_offer "$1" && z_section "$1"
		Z_RESUME=0
		;;
	camsteer) run_0103_camsteer ;;
	review) run_0103_review ;;
	keyoff) run_0103_keyoff ;;
	finish)
		confirm_finish && return 1
		;;
	*) log "ignored 0103 choice $1" ;;
	esac
	z_cleanup
	echo none > "$LOGROOT/collect.testid"
	return 0
}

zcd_0103_finish() {
	Z_ID=finish
	z_cleanup
	z_disarm
	z_sens_off
	g_close
	z_draw none "FINISH" "SAVING RESULTS"
	z_kill "${Z_COL_PID:-}"
	z_kill "${Z_OBS_PID:-}"
	z_cmd "CLEANUP collector and observer stopped"
	stop_mcu_service
	z_cmd "FINISH services stopped"
	z_kill "${Z_TOUCH_PID:-}"
	rm -f "$Z_TMP/meta"
	if ! z_save; then
		log "0103 FINISH save failed"
		z_draw none "FINISH" "!SD SAVE FAILED"
		sleep 3
	fi
	sync
}

# Factory Gain Comparison lives beside the other audio tests.
_zcd_fgain=${_0103_src%/*}/zcd-fgain.sh
[ -f "$_zcd_fgain" ] || _zcd_fgain=/usr/diag/zcd-fgain.sh
[ -f "$_zcd_fgain" ] || _zcd_fgain=${0%/*}/zcd-fgain.sh
if [ -f "$_zcd_fgain" ]; then
	# shellcheck disable=SC1090
	. "$_zcd_fgain"
fi

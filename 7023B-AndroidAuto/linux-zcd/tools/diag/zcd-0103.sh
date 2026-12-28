#!/bin/sh
# 0104 comprehensive parked-vehicle hardware diagnostic.
# Sourced by zcd-menu.sh. Every test goes through z_step, which owns
# RUN, SKIP, BACK, STOP and REPEAT. Hardware writes need the exact live
# marker and an armed stage. PE2 and A5 stay undriven.

Z_BUILD=ZCD7106-20261228-0104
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
Z_TONE=0

zcd_0103_active() { [ -n "$Z_MODE" ]; }

z_now() { date '+%Y-%m-%dT%H:%M:%S'; }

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
		ZCD_FM_EXECUTE ZCD_BT_SPEAKER_EXECUTE ZCD_GAIN_EXPERIMENT
	export ZCD_MCU_TX_PROFILE=0103 ZCD_MCU_REDACT=1 ZCD_LOGROOT="$LOGROOT"
	export ZCD_BOOTMNT="$BOOTMNT" ZCD_AUDIO_REV="$REV" ZCD_FM_REV="$REV" ZCD_MENU_REV="$REV"
	rm -f "$LOGROOT"/*.diag "$LOGROOT"/*.hw
	{
		echo "revision $REV"
		echo "mode $Z_MODE"
		echo "MCU TX only inside an armed stage; optional commands need one-shot consent"
		echo "PE2 observe-only; A5 undriven; volume ceiling 20"
		echo "AuxDevice volume range 0..39; codec gain held at 20"
	} > "$LOGROOT/test-classes.txt"
	: >> "$Z_ATT"
	: >> "$Z_CMD"
	: >> "$Z_OBS"
	cp "$BOOTMNT/zcd-0103-coverage.csv" "$LOGROOT/mcu-coverage.csv" 2>/dev/null || note_log_fail
	Z_FB=$(helper_path zcd-fb-menu)
	Z_TOUCH=$(helper_path zcd-touch-choice)
	log "0103 MODE $Z_MODE build=$REV"
	echo "$Z_MODE" > "$LOGROOT/mode"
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
		"$Z_TOUCH" --stream "$Z_TMP/tap" 2>>"$ERRDST" &
		Z_TOUCH_PID=$!
	fi
	if ! z_live; then
		log "0103 SIMULATION: MCU, observer and collector stay off"
		return 0
	fi
	_svc=$(helper_path zcd-mcu-svc)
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
	[ -n "$Z_HIT" ] || return 1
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
	while :; do
		if z_hit; then
			return 0
		fi
		if [ $(( $(z_ms) - _t0 )) -gt $(( ${ZCD_0103_IDLE_S:-600} * 1000 )) ]; then
			log "0103 idle timeout id=$Z_ID"
			Z_HIT=stop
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
	PASS|HEARD|NOT_HEARD|WRONG_SPEAKER|BLIP_ONLY|PARTIAL|NOT_AVAILABLE|FAILED|SKIPPED|OBSERVED|STOPPED|SIMULATED) ;;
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
}

z_cat_of() {
	case "$1" in
	heard) echo HEARD ;;
	fl|fr|rl|rr|left|right|front|rear) echo OBSERVED ;;
	multi|all|unknown) echo PARTIAL ;;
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
	Z_ID=$1
	Z_TITLE=$2
	_prompt=$3
	_action=$4
	_lay=${5:-run}
	Z_TRY=0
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
		if ! z_cleanup; then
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
	z_record "$1" NOT_AVAILABLE "$2"
}

# ---------- hardware ----------

z_cmd() {
	echo "$(z_now) id=$Z_ID try=$Z_TRY stage=${Z_STAGE:-none} mode=$Z_MODE $*" >> "$Z_CMD" || note_log_fail
}

z_arm() {
	z_going || return 1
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
	_hp=$1
	while kill -0 "$_hp" 2>/dev/null; do
		if [ "$Z_STAGE" != cleanup ]; then
			z_pending_stop
			if [ "$Z_STOP" = 1 ] && [ "$2" = cancel ]; then
				z_kill "$_hp"
				return 143
			fi
		fi
		z_pause 20000
	done
	wait "$_hp"
	_hrc=$?
	if [ "$Z_STAGE" != cleanup ]; then
		z_pending_stop
		[ "$Z_STOP" = 1 ] && return 143
	fi
	return "$_hrc"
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
	[ "$_c" = 84 ] && Z_MUTED=0
	if ! z_live; then
		z_cmd "TX 0x$_c SIMULATED"
		[ "$_c" = 83 ] && Z_MUTED=1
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
		[ "$_c" = 83 ] && Z_MUTED=1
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
		ZCD_PLAYER_PID="$Z_PLAYER" /bin/sh "$_f" "$@" >> "$ERRDST" 2>&1 &
	z_wait_helper $! finish
	_rc=$?
	z_cmd "AUDIO $* rc=$_rc route=$Z_ROUTE bal=$Z_BAL fad=$Z_FAD"
	return "$_rc"
}

z_fm() {
	z_can_write || { z_cmd "FM $* REFUSED"; return 1; }
	z_live || { z_cmd "FM $* SIMULATED"; return 0; }
	_f=$(helper_path zcd-fm-test.sh)
	[ -n "$_f" ] || { z_cmd "FM $* FAIL missing"; return 1; }
	Z_FM=1
	/bin/sh "$_f" "$@" > "$Z_TMP/fm.out" 2>>"$ERRDST" &
	z_wait_helper $! finish
	_rc=$?
	z_cmd "FM $* rc=$_rc $(head -n 1 "$Z_TMP/fm.out")"
	return "$_rc"
}

z_cleanup() {
	_need=0
	[ -n "$Z_PLAYER" ] && _need=1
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
	if [ "$Z_AUDIO" = 1 ]; then
		z_audio stop || _ok=1
	elif [ "$Z_AUXON" = 1 ]; then
		z_aux plan-mute || _ok=1
	fi
	Z_FM=0
	Z_AUDIO=0
	Z_AUXON=0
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
	awk '$1=="EV"{n=$2} END{print n+0}' "$1"
}

z_mark() {
	Z_M0=$(z_ev_last "$LOGROOT/mcu-events.log")
	Z_I0=$(z_ev_last "$LOGROOT/input-events.log")
	echo "$(z_now) BEGIN $Z_ID try=$Z_TRY mcu_ev=$Z_M0 input_ev=$Z_I0 $(z_gpio)" >> "$Z_OBS"
}

z_events() {
	[ -f "$LOGROOT/mcu-events.log" ] && awk -v n="$Z_M0" -v f="${Z_FILTER:-}" '$1=="EV" && $2>n{
		if (f == "press" && $6 ~ /^cmd=0x(14|16|17|19|30|31|32|33)$/) next
		print "MCU " $0 }' "$LOGROOT/mcu-events.log"
	[ -f "$LOGROOT/input-events.log" ] && awk -v n="$Z_I0" '$1=="EV" && $2>n{print "IN " $0}' "$LOGROOT/input-events.log"
	return 0
}

z_capture() {
	z_events | sed "s/^/$Z_ID try=$Z_TRY /" >> "$Z_OBS"
	Z_COUNT=$(z_events | wc -l | tr -d ' ')
	echo "$(z_now) END $Z_ID try=$Z_TRY events=$Z_COUNT $(z_gpio)" >> "$Z_OBS"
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
	echo "PE_DAT=$_pe PE11=$_p11 PF_DAT=$_pf LRADC=$_adc mcu_key=$(z_st key) flags=$(z_st flags) map=$(z_st map) PE11_MUX=$_m11 PE11_PULL=$_u11"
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
		/bin/sh "$_f" play > "$Z_PLOG" 2>&1 &
	Z_PLAYER=$!
	z_cmd "PLAY start pid=$Z_PLAYER repeat=$_rep route=$Z_ROUTE"
	ZCD_FIRST_PCM=1 ZCD_PLAYER_PID="$Z_PLAYER" /bin/sh "$_f" wait-ready "$Z_PLAYER" >> "$ERRDST" 2>&1 &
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
	: > "$Z_TMP/play.end"
	_t0=$(z_ms)
	while kill -0 "$Z_PLAYER" 2>/dev/null; do
		z_poll_stop && return 1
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
	if [ "$Z_REP" = 1 ] && [ "$1" != 96000 ]; then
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
	z_aux plan-bt-factory --vol 20 || { z_fail "Bluetooth route failed"; return 1; }
	z_aux plan-speakers --bal 15 --fad 15 || { z_fail "speaker restore failed"; return 1; }
	z_aux plan-vol-only --vol 20 || { z_fail "volume restore failed"; return 1; }
	z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
	z_cmd "ROUTE base=$Z_BT_SRC final=0x54 loudness=off bal=15 fad=15 bass=0 treble=0 aux_vol=20 mute=0"
}

# Ask one question inside a test. STOP and REPEAT end the test.
z_part() {
	z_ask "$1" "$Z_TITLE" "$2"
	case "$Z_HIT" in
	stop|back) Z_RES=STOPPED; Z_AFTER=$Z_HIT; Z_ASKED=1; return 1 ;;
	repeat) Z_RES=OBSERVED; Z_AFTER=repeat; Z_ASKED=1; return 1 ;;
	esac
	return 0
}

# Record one answer of a multi-question test.
z_answer() {
	echo "$(z_now) $Z_ID try=$Z_TRY answer $1=$Z_HIT" >> "$Z_OBS" || note_log_fail
	Z_NOTE="$Z_NOTE $1=$Z_HIT"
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
				[ "$_nv" -gt 20 ] && _nv=20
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
	z_play_end || { z_fail "playback or drain not verified"; return 1; }
	Z_NOTE="$Z_NOTE knob_changes=$_chg"
	if z_live && [ "$_chg" = 0 ]; then
		z_fail "$Z_NOTE no knob change applied"
		return 1
	fi
	z_result ask "!DID THE KNOB CHANGE THE VOLUME?
CHANGES APPLIED: $_chg"
}

run_0103_audio() {
	z_step a_btbase "AUDIO: BLUETOOTH BASELINE" "Play music on the connected phone. This reapplies the Bluetooth route heard on 0102." a_btbase
	z_step a_media "AUDIO: LINUX MEDIA" "A two second tone plays on the factory media route 0x49 then 0x4D." a_media
	z_step a_pre "AUDIO: PLAY BEFORE UNMUTE" "The tone starts while muted and is unmuted during playback." a_pre
	z_step a_mixer "AUDIO: MIXER ROUTE" "A two second tone plays through the codec mixer route." a_mixer
	z_step a_mute "AUDIO: MUTE AND UNMUTE" "A continuous tone is muted and then unmuted." a_mute
	z_step a_vol "AUDIO: VOLUME STEPS" "A continuous tone goes from volume 20 to 12 and back to 20. Only the AuxDevice volume changes." a_vol
	z_step a_knob "AUDIO: VOLUME KNOB" "Turn the volume knob while a continuous tone plays." a_knob
	z_step a_long "AUDIO: SUSTAINED" "A continuous tone plays for several seconds." a_long
}

# ---------- speakers and EQ over Bluetooth music ----------

k_up() {
	if z_live; then
		case "$(z_st bt)" in
		3|5|-1) ;;
		*) z_na "Bluetooth music unavailable: $(z_bt_name)"; return 1 ;;
		esac
	fi
	z_bt_setup audio
}

k_center() {
	z_aux plan-speakers --bal 15 --fad 15 || { z_fail "speaker center restore failed"; return 1; }
	z_cmd "SPEAKERS restored bal=15 fad=15"
}

k_where() {
	k_up || return 1
	z_aux plan-speakers --bal "$K_BAL" --fad "$K_FAD" || { z_fail "speaker setting failed"; return 1; }
	z_cmd "SPEAKERS bal=$K_BAL fad=$K_FAD open=$K_OPEN"
	z_part "$K_LAY" "!WHERE DO YOU HEAR THE MUSIC?
>PROCESSOR CHANNELS: $K_OPEN
>BALANCE $K_BAL  FADE $K_FAD
>BLUETOOTH: $(z_bt_name)" || return 1
	Z_RES=$(z_cat_of "$Z_HIT")
	Z_ASKED=1
	Z_NOTE="open=$K_OPEN bal=$K_BAL fad=$K_FAD heard=$Z_HIT"
	echo "$(z_now) $Z_ID try=$Z_TRY $Z_NOTE" >> "$LOGROOT/speaker-map.log" || note_log_fail
	k_center
}

# k_spot id title layout bal fad open
k_spot() {
	K_LAY=$3
	K_BAL=$4
	K_FAD=$5
	K_OPEN=$6
	z_step "$1" "$2" "Bluetooth music plays on processor channels $6. Identify where you hear it. The speakers return to center afterward." k_where
}

k_base() {
	k_up || return 1
	Z_NOTE="BT base=$Z_BT_SRC final=0x54 centered neutral aux_vol=20 bt=$(z_bt_name)"
	z_result heard "!IS PHONE MUSIC AUDIBLE FROM THE CABIN SPEAKERS?
BLUETOOTH: $(z_bt_name)"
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

k_tone() {
	k_up || return 1
	Z_TONE=1
	k_listen "!$K_NAME NEUTRAL (0)" || return 1
	z_aux "plan-$K_PLAN" --step 4 || { z_fail "$K_PLAN change failed"; return 1; }
	z_cmd "TONE $K_PLAN=+4"
	k_listen "!$K_NAME RAISED (+4)" || return 1
	z_aux "plan-$K_PLAN" --step -4 || { z_fail "$K_PLAN change failed"; return 1; }
	z_cmd "TONE $K_PLAN=-4"
	k_listen "!$K_NAME LOWERED (-4)" || return 1
	z_aux "plan-$K_PLAN" --step 0 || { z_fail "$K_PLAN restore failed"; return 1; }
	Z_TONE=0
	z_cmd "TONE restored $K_PLAN=0"
	Z_NOTE="$K_PLAN 0 +4 -4 0"
	z_result ask "!DID THE $K_NAME CHANGE WITH EACH SETTING?
$K_NAME is back at neutral."
}

k_bass() { K_PLAN=bass; K_NAME=BASS; k_tone; }
k_treble() { K_PLAN=treble; K_NAME=TREBLE; k_tone; }

k_loud() {
	k_up || return 1
	k_listen "!LOUDNESS OFF" || return 1
	z_aux plan-mod --src "$Z_BT_SRC" --loudness 1 || { z_fail "loudness on failed"; return 1; }
	z_cmd "LOUDNESS on base=$Z_BT_SRC final=0x50"
	k_listen "!LOUDNESS ON" || return 1
	z_aux plan-mod --src "$Z_BT_SRC" --loudness 0 || { z_fail "loudness off failed"; return 1; }
	z_cmd "LOUDNESS off base=$Z_BT_SRC final=0x54"
	Z_NOTE="loudness off on off from base=$Z_BT_SRC"
	z_result ask "!DID LOUDNESS ON SOUND DIFFERENT FROM OFF?
Loudness is off again."
}

k_eq() {
	k_up || return 1
	k_listen "!EQ NEUTRAL" || return 1
	Z_TONE=1
	z_aux plan-eq --preset "$K_EQ" || { z_fail "EQ preset failed"; return 1; }
	z_cmd "EQ preset=$K_EQ $K_EQV"
	k_listen "!EQ $K_EQN
>$K_EQV" || return 1
	z_aux plan-eq --preset 0 || { z_fail "EQ restore failed"; return 1; }
	Z_TONE=0
	z_cmd "EQ restored preset=0 bass=0 treble=0"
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

k_vol() {
	k_up || return 1
	k_listen "!VOLUME 20" || return 1
	z_aux plan-vol-only --vol 12 || { z_fail "volume change failed"; return 1; }
	z_cmd "VOLUME aux=12"
	k_listen "!VOLUME 12" || return 1
	z_aux plan-vol-only --vol 20 || { z_fail "volume restore failed"; return 1; }
	z_cmd "VOLUME restored aux=20"
	Z_NOTE="aux volume 20 12 20"
	z_result ask "!DID THE MUSIC GET QUIETER AND THEN RETURN?"
}

run_0103_speakers() {
	z_step k_base "SPEAKERS: BLUETOOTH BASELINE" "Play music on the connected phone. All speaker and EQ tests use this music." k_base
	k_spot k_c80 "SPEAKER: CHANNEL 80" where 0 30 80
	k_spot k_ca0 "SPEAKER: CHANNEL A0" where 30 30 A0
	k_spot k_cc0 "SPEAKER: CHANNEL C0" where 0 0 C0
	k_spot k_ce0 "SPEAKER: CHANNEL E0" where 30 0 E0
	k_spot k_bal0 "SPEAKERS: BALANCE 0" side 0 15 "80+C0"
	k_spot k_bal30 "SPEAKERS: BALANCE 30" side 30 15 "A0+E0"
	k_spot k_fad0 "SPEAKERS: FADE 0" side 15 0 "C0+E0"
	k_spot k_fad30 "SPEAKERS: FADE 30" side 15 30 "80+A0"
	z_step k_vol "SPEAKERS: VOLUME" "Bluetooth music volume goes from 20 to 12 and back to 20." k_vol
	z_step k_bass "EQ: BASS" "Bass goes from neutral to +4, then -4, then back to neutral." k_bass
	z_step k_treble "EQ: TREBLE" "Treble goes from neutral to +4, then -4, then back to neutral." k_treble
	z_step k_loud "EQ: LOUDNESS" "Loudness is turned on and then off again." k_loud
	k_preset k_classic 1 CLASSIC "bass=+3 treble=+1"
	k_preset k_rock 2 ROCK "bass=+4 treble=+6"
	k_preset k_pop 3 POP "bass=0 treble=+4"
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

z_bt_feed() {
	echo ">BLUETOOTH: $(z_bt_name)"
	if [ -f "$Z_TMP/meta" ]; then
		sed -n 's/^19=\(..*\)/>NAME: \1/p; s/^30=\(..*\)/>30: \1/p; s/^31=\(..*\)/>31: \1/p; s/^32=\(..*\)/>32: \1/p' "$Z_TMP/meta"
	fi
	echo ">TIME WORDS: $(z_st w33) $(z_st w34)"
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
b_seek() { z_bt_watch "Seek forward and back on the phone. Tap DONE." "DID THE TIME WORDS FOLLOW THE SEEK?"; }
b_manual() { z_bt_watch "Change the track on the phone. Tap DONE." "DID THE METADATA CHANGE WITH THE TRACK?"; }
b_meta() { z_bt_watch "Compare the metadata shown here with the phone. Tap DONE." "DOES THE METADATA MATCH THE PHONE?"; }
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
	z_watch "Keep music playing and start a navigation voice sample on the phone. Tap DONE after the prompt ends." "$Z_WATCH_S" z_bt_feed || return 1
	Z_NOTE="bt=$(z_bt_name) events=$Z_COUNT"
	z_part yesno "!WAS THE NAVIGATION VOICE AUDIBLE?" || return 1
	z_answer prompt
	_np=$Z_HIT
	z_part yesno "!DID THE MUSIC GET QUIETER DURING THE PROMPT?" || return 1
	z_answer duck
	_nd=$Z_HIT
	z_part yesno "!DID THE MUSIC RETURN TO ITS EARLIER LEVEL?" || return 1
	z_answer recover
	z_combine "$_np" "$_nd" "$Z_HIT"
}

run_0103_bt() {
	z_step b_connect "BLUETOOTH: CONNECT" "Observe the phone connecting to CAR-KIT." b_connect
	z_step b_play "BLUETOOTH: MUSIC" "Start music on the phone. The cabin Bluetooth route is then opened." b_play
	z_step b_nav "BLUETOOTH: NAVIGATION VOICE" "While parked, play a phone navigation voice sample over Bluetooth music." b_nav
	if [ "${Z_FULL:-0}" = 1 ]; then
		log "0104 Bluetooth controls passed on 0103R2; available from the BLUETOOTH menu"
		return 0
	fi
	z_step b_pause "BLUETOOTH: PAUSE" "Sends the factory play/pause command 0x88." b_pause
	z_step b_resume "BLUETOOTH: RESUME" "Sends the factory play/pause command 0x88 again." b_resume
	z_step b_next "BLUETOOTH: NEXT" "Sends the factory next track command 0x8A." b_next
	z_step b_prev "BLUETOOTH: PREVIOUS" "Sends the factory previous track command 0x8B." b_prev
	z_step b_meta "BLUETOOTH: METADATA" "Shows received track metadata. Use a known track to identify each field. $(z_privacy)" b_meta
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
	z_cmd "CALLROUTE $1 base=$Z_BT_SRC final=0x54 aux_vol=20 mute=$Z_MUTED bt=$(z_st bt) call=$(z_st call)"
}

# Factory app_bt opens source 0x50 and unmutes for every call state.
z_call_route() {
	z_cmd "CALLROUTE before mute=$Z_MUTED bt=$(z_st bt) call=$(z_st call)"
	z_bt_setup phone "OPENING THE TELEPHONE CALL ROUTE" || return 1
	if [ "$Z_MUTED" != 0 ]; then
		z_fail "call route still muted"
		return 1
	fi
	z_call_log open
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
p_audio() {
	z_call_wait 4 "Keep the call active." || return 1
	z_call_route || return 1
	z_call_is 4 || { z_na "call ended while opening the call route"; return 1; }
	Z_NOTE="call route base=$Z_BT_SRC final=0x54 aux_vol=20 unmute=0x84"
	z_part yesno "!IS CAR-KIT SELECTED AS THE CALL AUDIO OUTPUT ON THE PHONE?
>CALL ROUTE OPEN, VOLUME 20, UNMUTED
>CALL: $(z_bt_name)" || return 1
	z_answer output
	z_call_log output-checked
	z_part yesno "!CAN YOU HEAR THE CALLER IN THE CABIN?
>CALL: $(z_bt_name)" || return 1
	z_answer heard_caller
	_ph=$Z_HIT
	z_part yesno "!CAN THE CALLER HEAR YOU?
>CALL: $(z_bt_name)" || return 1
	z_answer caller_heard
	z_call_log answered
	z_combine "$_ph" "$Z_HIT"
}
p_key() { z_call_cmd 8c "4" keypad 1 "Keep the call active." audio && z_result ask "!WAS KEYPAD DIGIT 1 SENT?
NOW: $(z_bt_name)"; }
p_xfer() { z_call_cmd 93 "4" call "" "Keep the call active." audio && z_result ask "!DID CALL AUDIO TRANSFER?
NOW: $(z_bt_name)"; }
p_end() { z_call_cmd 85 "3 4 6" call "" "Keep the call active." && z_result ask "!DID THE CALL END?
NOW: $(z_bt_name)"; }
p_return() {
	z_bt_setup phone || return 1
	Z_NOTE="music after call; $(z_bt_name)"
	z_result heard "!DID PHONE MUSIC RETURN AFTER THE CALL?"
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

run_0103_phone() {
	log "0104 telephone tests were not completed during 0103R2"
	z_step p_in "PHONE: INCOMING CALL" "Needs a consenting caller. Skip if nobody is available. $(z_privacy)" p_in
	z_step p_reject "PHONE: REJECT" "Reject an incoming call with 0x86 after confirmation." p_reject
	z_step p_answer "PHONE: ANSWER" "Answer an incoming call with 0x87 after confirmation." p_answer
	z_step p_audio "PHONE: CALL AUDIO" "Opens and unmutes the factory telephone route during an active call. Select CAR-KIT as the call output on the phone." p_audio
	if [ "${Z_FULL:-0}" != 1 ]; then
		z_step p_key "PHONE: KEYPAD" "Optional. Sends keypad digit 1 during the call." p_key
	fi
	z_step p_xfer "PHONE: TRANSFER" "Sends the call audio transfer command 0x93." p_xfer
	z_step p_end "PHONE: END CALL" "Ends the call with 0x85 after confirmation." p_end
	z_step p_return "PHONE: MUSIC RETURN" "Reopens Bluetooth music after the call." p_return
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
	z_arm fm || return 1
	z_tx 83 || { z_fail "MCU mute failed"; return 1; }
	z_fm tune || { z_fail "FM reception not established"; return 1; }
	z_fm route || { z_fail "FM routing failed"; return 1; }
	z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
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
	z_aux plan-vol-only --vol 12 || { z_fail "FM volume change failed"; return 1; }
	z_fm_hold || { z_fail "FM tuner not active"; return 1; }
	z_busy "FM VOLUME 20"
	z_aux plan-vol-only --vol 20 || { z_fail "FM volume restore failed"; return 1; }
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

z_fm_leave() {
	z_fm_up || return 1
	z_busy "FM PLAYING BEFORE SOURCE CHANGE"
	z_fm_hold || { z_fail "FM tuner not active"; return 1; }
	z_tx 83 || { z_fail "MCU mute failed"; return 1; }
	z_fm stop || { z_fail "FM stop failed"; return 1; }
	Z_FM=0
}

f_daconfm() {
	z_fm_up || return 1
	z_busy "FM PLAYING BEFORE LINUX DAC MIX"
	z_fm_hold || { z_fail "FM tuner not active"; return 1; }
	Z_ROUTE=mixer
	Z_BAL=15
	Z_FAD=15
	z_arm fm || return 1
	z_tx 83 || { z_fail "MCU mute failed"; return 1; }
	z_audio prepare-fm-dac || { z_fail "FM DAC mix preparation failed"; return 1; }
	z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
	z_busy "LINUX TONE ON THE HEARD FM PATH"
	z_play_start 1 || { z_fail "playback did not become active"; return 1; }
	z_play_end || { z_fail "playback or drain not verified"; return 1; }
	z_fm status || { z_fail "FM tuner stopped during DAC mix"; return 1; }
	Z_NOTE="$Z_NOTE fm_src=0x46 dac_mix=1"
	z_result heard "!DID YOU HEAR THE LINUX TONE WITH FM STILL SELECTED?
$Z_NOTE"
}

f_media() {
	z_fm_leave || return 1
	z_media dac 15 15 fm
}

f_bt() {
	z_fm_leave || return 1
	z_bt_setup fm || return 1
	Z_NOTE="FM to Bluetooth; bt=$(z_bt_name)"
	z_result heard "!IS PHONE MUSIC AUDIBLE AFTER FM?"
}

run_0103_fm() {
	z_step f_listen "FM: LISTEN 106.7" "Tunes 106.7 and keeps the tuner on while you listen." f_listen
	z_step f_vol "FM: VOLUME" "Lowers and restores FM volume while the tuner stays on." f_vol
	z_step f_mute "FM: MUTE" "Mutes and unmutes FM while the tuner stays on." f_mute
	z_absent f_station "only the verified 106.7 MHz tuning path exists"
	z_step f_daconfm "FM PATH LINUX DAC" "Keeps the heard FM source and mixer, then plays the Linux tone into that path." f_daconfm
	z_step f_media "FM TO LINUX MEDIA" "Plays FM, then switches to the Linux media tone." f_media
	z_step f_bt "FM TO BLUETOOTH" "Plays FM, then switches to phone music." f_bt
}

# ---------- panel and steering ----------

z_press_feed() {
	echo ">$(z_gpio | awk '{print $4, $5, $6, $7}')"
	z_feed 5
}

z_press() {
	Z_FILTER=press
	if ! z_watch "$1
Tap DONE after pressing." "$Z_WATCH_S" z_press_feed; then
		Z_FILTER=
		return 1
	fi
	Z_NOTE="events=$Z_COUNT last=$(z_events | tail -n 1)"
	_pf=$(z_feed)
	Z_FILTER=
	if z_live && [ "$Z_COUNT" = 0 ]; then
		z_result ask "!NO EVENT WAS DETECTED. RECORD THE RESULT."
		[ "$Z_RES" = PASS ] && Z_RES=PARTIAL
		return 0
	fi
	z_result ask "!WERE THE PRESSES DETECTED?
EVENTS: $Z_COUNT
$_pf"
}

c_one() { z_press "$Z_PRESS"; }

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
	log "0104 front-panel tests were not completed during 0103R2"
	z_control c_knob_cw "PANEL: KNOB CLOCKWISE" "Turn the volume knob clockwise three clicks."
	z_control c_knob_ccw "PANEL: KNOB COUNTERCLOCKWISE" "Turn the volume knob counterclockwise three clicks."
	z_control c_knob_push "PANEL: KNOB PUSH" "Press the volume knob briefly three times. Do not hold it."
	z_control c_knob2 "PANEL: SECOND KNOB" "Turn the second knob each way if present."
	z_control c_home "PANEL: HOME" "Press HOME briefly three times."
	z_control c_mode "PANEL: MODE" "Press MODE briefly three times."
	z_control c_next "PANEL: NEXT" "Press NEXT briefly three times."
	z_control c_prev "PANEL: PREVIOUS" "Press PREVIOUS briefly three times."
	z_control c_mute "PANEL: MUTE" "Press MUTE briefly three times."
	z_control c_other "PANEL: OTHER BUTTONS" "Press any other panel button briefly. Do not hold POWER."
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
		echo "S $(z_ms) $_gm" >> "$LOGROOT/angle-signals.log"
	fi
	echo "$(z_now) g_angle try=$Z_TRY stage=$G_N phase=$1 gear=$G_GEAR wheel=$G_WHEEL" >> "$Z_OBS"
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
	echo ">$(z_gpio | awk '{print $1, $2, $6}')"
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
	z_step r_preview "CAMERA: PREVIEW" "Opens the reverse camera in color for eight seconds and closes it. Tap the bottom of the screen to stop." r_preview
	z_step r_reverse "CAMERA: REVERSE SIGNAL DISCOVERY" "Records signals before, during and after reverse. Stay parked with the brake pressed." r_reverse
	z_absent r_auto "automatic reverse preview needs a verified reverse trigger"
	z_step r_audio "CAMERA: AUDIO RESTORE" "Plays a tone, opens and closes the camera, then plays the tone again." r_audio
	if [ "${Z_FULL:-0}" != 1 ]; then
		z_step r_gray "CAMERA: GRAYSCALE FALLBACK" "Optional. Opens the reverse camera with the earlier luma-only preview." r_gray
	fi
}

v_lights() { z_signal "Turn the headlights ON. Tap DONE." "Turn the headlights OFF. Tap DONE."; }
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
		printf "{\n  \"build\": %s,\n  \"mode\": %s,\n  \"time\": %s,\n  \"volume_ceiling\": 20,\n  \"aux_volume_range\": \"0-39\",\n  \"codec_gain_hold\": 20,\n  \"pe2\": \"observe-only\",\n", q(b), q(md), q(now)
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
		split("PASS HEARD OBSERVED PARTIAL WRONG_SPEAKER BLIP_ONLY NOT_HEARD FAILED NOT_AVAILABLE SKIPPED STOPPED SIMULATED", cats, " ")
		for (i=1; i<=12; i++) {
			cnt=0
			for (j=1; j<=k; j++) if (l[o[j]] == cats[i]) cnt++
			printf "%s: %d\n", cats[i], cnt
			for (j=1; j<=k; j++) if (l[o[j]] == cats[i]) printf "  %s attempts=%d\n", o[j], n[o[j]]
		}
	}' "$Z_ATT" > "$LOGROOT/zcd-0103-summary.txt"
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

z_section() {
	z_going || return 1
	log "0103 SECTION $1"
	"run_0103_$1"
	z_cleanup
	z_mem "$1"
	z_save || log "0103 checkpoint after $1 not saved"
	if [ "${Z_LOWMEM:-0}" = 1 ] && [ "$Z_STOP" = 0 ]; then
		z_nav stop
		z_ask info "LOW MEMORY" "!The session stopped to protect the saved results. Choose FINISH."
	fi
	Z_BACK=0
	[ "$Z_STOP" = 0 ]
}

run_0103_full() {
	Z_FULL=1
	for _sec in mcu bt speakers audio fm panel angle camera vehicle usb phone; do
		z_section "$_sec" || break
	done
	Z_FULL=0
	run_0103_review
	if [ "$Z_STOP" = 0 ]; then
		run_0103_keyoff
	fi
}

show_menu_0103() {
	_t="ZCD7106 0104 HARDWARE TEST"
	z_live || _t="ZCD7106 0104 SIMULATION"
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
	full) run_0103_full ;;
	audio|speakers|bt|phone|fm|panel|angle|steer|camera|vehicle|usb|mcu) z_section "$1" ;;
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

#!/bin/sh
# Interactive hardware diagnostic menu for ZCD7106.
# Multiple tests can start, stop, and repeat in one boot.
# MCU receive uses UART2 ttyS2 at 460800.
# Live package may transmit only factory mute 0x83 and unmute 0x84.
# AUDIO is a guided two-second tone at volume 20 with MCU unmute.
# Hearing proof uses the WAV frame count. 96000 frames is two seconds at 48 kHz.
# CONTROLS uses corrected knob direction and live mute/unmute.
# CAMERA keeps the 0095 TVD preview. Reverse PE11 watch stays independent.
# FM execute stays on the approved 106.7 path with MCU unmute.
# Diagnostic logs stay off the button-selection stdout.

REV=${ZCD_MENU_REV:-ZCD7106-20261227-0102}
EXPECT_FRAMES=${ZCD_EXPECT_FRAMES:-96000}
BOOTMNT=${ZCD_BOOTMNT:-/mnt/zcd-boot}
LOG_FAIL=0
LOG_FAIL_SHOWN=0
SAVE_OK=1

if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
	LOGROOT=${ZCD_LOGROOT:-/tmp/zcd-menu-log}
	BOOTMNT=${ZCD_BOOTMNT:-/tmp/zcd-menu-boot}
	SDROOT=${ZCD_SDLOG:-}
else
	LOGROOT=${ZCD_LOGROOT:-/ram/$REV}
	SDROOT=${ZCD_SDLOG:-/var/log/$REV}
fi

LOG=$LOGROOT/menu.log
RAMERR=$LOGROOT/helper.err
ERRDST=$RAMERR
if ! mkdir -p "$LOGROOT" 2>/dev/null; then
	LOG_FAIL=1
	ERRDST=/dev/null
fi
: > "$LOG" 2>/dev/null || LOG_FAIL=1
: > "$RAMERR" 2>/dev/null || ERRDST=/dev/null
{
	echo "revision $REV"
	echo "FM FUNCTIONAL approved 106.7 path; other stations UNSUPPORTED"
	echo "AUDIO GUIDED two-second tone at volume 20; live package may send MCU 0x83/0x84"
	echo "BLUETOOTH 0101 isolation remains available; speaker test is the guided path"
	echo "BLUETOOTH SPEAKER TEST; live package applies factory restore; PE2 observe-only"
	echo "MCU SERVICE UART2 ttyS2 460800; live package TX limited to 0x83 and 0x84"
	echo "CONTROLS FUNCTIONAL knob cw increases, ccw decreases; touch mute; volume 20 unmuted"
	echo "TOUCH OBSERVE event1; menu navigation FUNCTIONAL"
	echo "CAMERA PREVIEW TVD input 1 preserved from 0095; reverse PE11 watch independent"
	echo "USB OBSERVE devices; AOAP UNSUPPORTED"
	echo "SD OBSERVE 12 MHz configured limit and integrity"
	echo "FINISH RAM detach; lazy unmount unused"
} > "$LOGROOT/test-classes.txt" 2>/dev/null || LOG_FAIL=1
for _st in fm audio bluetooth mcu controls touch camera usb sd runall; do
	echo "NOT TESTED" > "$LOGROOT/${_st}.diag" 2>/dev/null || LOG_FAIL=1
	echo "NOT TESTED" > "$LOGROOT/${_st}.hw" 2>/dev/null || LOG_FAIL=1
done

fb_helper() {
	helper_path zcd-fb-menu
}

fb_ready() {
	_fb=$(fb_helper)
	[ -n "$_fb" ] || return 1
	if [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		return 0
	fi
	[ -e /dev/fb0 ]
}

fb_draw() {
	_fb=$(fb_helper)
	[ -n "$_fb" ] || return 1
	if [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		if [ -d "$LOGROOT" ]; then
			"$_fb" --host "$@" >>"$LOGROOT/screen.log" 2>>"$ERRDST" && return 0
		else
			"$_fb" --host "$@" >/dev/null 2>>"$ERRDST" && return 0
		fi
		return 1
	fi
	"$_fb" "$@" 2>>"$ERRDST"
}

note_log_fail() {
	LOG_FAIL=1
	if [ "$LOG_FAIL_SHOWN" != 1 ]; then
		LOG_FAIL_SHOWN=1
		screen "LOG WRITE FAILED
RESULTS STAY IN RAM
MENU STILL USABLE"
	fi
}

log() {
	if ! echo "$*" >> "$LOG" 2>/dev/null; then
		note_log_fail
	fi
}

save_results_to_sd() {
	if [ -z "$SDROOT" ]; then
		return 0
	fi
	if ! mkdir -p "$SDROOT" 2>/dev/null; then
		SAVE_OK=0
		log "SD SAVE FAILED mkdir"
		return 1
	fi
	if ! cp -R "$LOGROOT/." "$SDROOT/" 2>/dev/null; then
		SAVE_OK=0
		log "SD SAVE FAILED copy"
		return 1
	fi
	sync
	SAVE_OK=1
	log "SD SAVE OK"
	return 0
}

screen() {
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		printf '%s\n' "$*" >> "$LOGROOT/screen.log" 2>/dev/null || true
		return 0
	fi
	if fb_ready; then
		fb_draw --text "$*" && return 0
	fi
	if [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		printf '%s\n' "$*" >> "$LOGROOT/screen.log" 2>/dev/null || true
		return 0
	fi
	printf '\033[2J\033[H' > /dev/tty0 2>/dev/null || true
	printf '%s\n' "$*" > /dev/tty0 2>/dev/null || true
}

save_result() {
	_res_name=$1
	_status=$2
	shift 2
	{
		echo "test $_res_name"
		echo "status $_status"
		echo "revision $REV"
		echo "$*"
	} > "$LOGROOT/${_res_name}-result.txt" 2>/dev/null || note_log_fail
	log "RESULT $_res_name $_status"
}

append_history() {
	_hist_name=$1
	_hist_diag=$2
	_hist_hw=$3
	_hist_note=$4
	_hist_ts=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date)
	echo "$_hist_ts diag=$_hist_diag hardware=$_hist_hw $_hist_note" >> "$LOGROOT/${_hist_name}-history.log" 2>/dev/null || note_log_fail
}

prior_physical() {
	_prior_name=$1
	_prior_hw=$(cat "$LOGROOT/${_prior_name}.hw" 2>/dev/null || echo "")
	case "$_prior_hw" in
	PASS|FAIL) return 0 ;;
	esac
	return 1
}

record_pair() {
	_pair_name=$1
	_pair_diag=$2
	_pair_hw=$3
	_pair_class=$4
	shift 4
	# A later skip or UNKNOWN must not erase an explicit HEARD, NOT HEARD,
	# SEEN or NOT SEEN observation.
	_pair_retain=0
	case "$*" in
	*skip*|*SKIP*|*skipped*|*"stopped by user"*) _pair_retain=1 ;;
	esac
	if [ "$_pair_retain" = 1 ] && [ "$_pair_hw" = UNKNOWN ] && prior_physical "$_pair_name"; then
		_pair_hw=$(cat "$LOGROOT/${_pair_name}.hw")
		_pair_diag=$(cat "$LOGROOT/${_pair_name}.diag" 2>/dev/null || echo "$_pair_diag")
		log "RESULT $_pair_name retained prior hardware $_pair_hw"
		append_history "$_pair_name" "$_pair_diag" "$_pair_hw" "retained $*"
		save_result "$_pair_name" "$_pair_class" "diagnostic $_pair_diag hardware $_pair_hw retained prior observation"
		log "DIAG $_pair_name $_pair_diag"
		log "HARDWARE $_pair_name $_pair_hw"
		return 0
	fi
	echo "$_pair_diag" > "$LOGROOT/${_pair_name}.diag" 2>/dev/null || note_log_fail
	echo "$_pair_hw" > "$LOGROOT/${_pair_name}.hw" 2>/dev/null || note_log_fail
	append_history "$_pair_name" "$_pair_diag" "$_pair_hw" "$*"
	save_result "$_pair_name" "$_pair_class" "diagnostic $_pair_diag hardware $_pair_hw $*"
	log "DIAG $_pair_name $_pair_diag"
	log "HARDWARE $_pair_name $_pair_hw"
}

helper_path() {
	_helper_name=$1
	if [ -x "$BOOTMNT/$_helper_name" ]; then
		echo "$BOOTMNT/$_helper_name"
	elif [ -x "/usr/diag/$_helper_name" ]; then
		echo "/usr/diag/$_helper_name"
	elif [ -x "/usr/bin/$_helper_name" ]; then
		echo "/usr/bin/$_helper_name"
	elif [ -x "${0%/*}/$_helper_name" ]; then
		echo "${0%/*}/$_helper_name"
	elif [ -f "$BOOTMNT/$_helper_name" ]; then
		echo "$BOOTMNT/$_helper_name"
	elif [ -f "/usr/diag/$_helper_name" ]; then
		echo "/usr/diag/$_helper_name"
	elif [ -f "${0%/*}/$_helper_name" ]; then
		echo "${0%/*}/$_helper_name"
	fi
}

last_line() {
	_file=$1
	_pat=$2
	if [ -f "$_file" ]; then
		grep "$_pat" "$_file" | sed -n '$p'
	fi
}

show_running() {
	_fb=$(fb_helper)
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		screen "$1
$2
$3
STOP"
		return 0
	fi
	if fb_ready; then
		fb_draw --running "$1" "$2" "$3" && return 0
	fi
	screen "$1
$2
$3
STOP"
}

show_test_result() {
	_fb=$(fb_helper)
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		screen "$1
DIAG $2
HARDWARE $3
$4
$5"
		return 0
	fi
	if fb_ready; then
		fb_draw --test-result "$1" "$2" "$3" "$4" "$5" && return 0
	fi
	screen "$1
DIAG $2
HARDWARE $3
$4
$5
REPEAT OR HOME"
}

measure_lines() {
	_mname=$1
	_l1="WAITING FOR MEASUREMENT"
	_l2=""
	case "$_mname" in
	fm)
		_l1=$(last_line "$LOGROOT/fm-commands.log" "fm status rssi=")
		_l2=$(last_line "$LOGROOT/fm-commands.log" "fm reception")
		[ -z "$_l1" ] && _l1=$(last_line "$LOG" "fm status rssi=")
		[ -z "$_l2" ] && _l2=$(last_line "$LOG" "reception")
		;;
	audio)
		_l1=$(last_line "$LOG" "AUDIO HEARD")
		_l2=$(last_line "$LOG" "AUDIO NOT HEARD")
		[ -z "$_l1" ] && _l1=$(last_line "$LOG" "AUDIO STEP")
		;;
	sd)
		_l1=$(last_line "$LOG" "mmc integrity")
		;;
	touch)
		_l1=$(last_line "$LOG" "touch sample")
		;;
	controls)
		_l1=$(last_line "$LOGROOT/controls-watch.log" "KNOB ")
		_cvol_live=0
		if [ -f "$LOGROOT/audio.vol" ]; then
			_cvol_live=$(cat "$LOGROOT/audio.vol" 2>/dev/null || echo 0)
		fi
		_l2="UI VOLUME $_cvol_live"
		_ckey=$(last_line "$LOGROOT/controls-watch.log" "KEY ")
		[ -z "$_ckey" ] && _ckey=$(last_line "$LOG" "KEY ")
		[ -n "$_ckey" ] && _l2="UI VOLUME $_cvol_live $_ckey"
		[ -z "$_l1" ] && _l1=$(last_line "$LOG" "KNOB ")
		[ -z "$_l1" ] && _l1="TURN THE VOLUME KNOB"
		;;
	esac
	[ -z "$_l1" ] && _l1="DIAGNOSTIC RUNNING"
}

wait_result() {
	_fb=$(fb_helper)
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		echo home
		return 0
	fi
	while true; do
		_xy=$(read_touch_xy)
		[ -z "$_xy" ] && continue
		set -- $_xy
		_hit=$("$_fb" --hit-result "$1" "$2" 2>>"$ERRDST" || true)
		if [ "$_hit" = repeat ] || [ "$_hit" = home ]; then
			log "tap result x=$1 y=$2 hit=$_hit"
			echo "$_hit"
			return 0
		fi
		log "tap result x=$1 y=$2 missed button"
	done
}

run_named_live() {
	_live_name=$1
	_live_title=$2
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		run_named "$_live_name"
		return 0
	fi
	if [ "$_live_name" = audio ]; then
		run_named audio
		return 0
	fi
	if [ "$_live_name" = bt ]; then
		run_named bt
		return 0
	fi
	if [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		measure_lines "$_live_name"
		show_running "$_live_title" "$_l1" "$_l2"
		_fb=$(fb_helper)
		# Host tests finish at once, so the next tap usually belongs to
		# the result screen. The running STOP band overlaps result HOME.
		# Consume the tap here only when it is STOP and not REPEAT/HOME.
		if [ -n "${ZCD_TOUCH_XY:-}" ] && [ -f "$ZCD_TOUCH_XY" ]; then
			_xy=$(sed -n '1p' "$ZCD_TOUCH_XY")
			if [ -n "$_xy" ]; then
				set -- $_xy
				_hit=$("$_fb" --hit-stop "$1" "$2" 2>>"$ERRDST" || true)
				_res=$("$_fb" --hit-result "$1" "$2" 2>>"$ERRDST" || true)
				if [ "$_hit" = stop ] && [ -z "$_res" ]; then
					next_dispatch_xy >/dev/null
					log "STOP $_live_name during run"
					return 0
				fi
			fi
		fi
		run_named "$_live_name"
		return 0
	fi
	run_named "$_live_name" &
	_live_pid=$!
	while kill -0 "$_live_pid" 2>/dev/null; do
		measure_lines "$_live_name"
		show_running "$_live_title" "$_l1" "$_l2"
		_touch=$(helper_path zcd-touch-choice)
		_fb=$(fb_helper)
		if [ -n "$_touch" ] && [ -n "$_fb" ]; then
			_xy=$("$_touch" --xy --wait-ms 400 2>>"$ERRDST" || true)
			if [ -n "$_xy" ]; then
				set -- $_xy
				_hit=$("$_fb" --hit-stop "$1" "$2" 2>>"$ERRDST" || true)
				if [ "$_hit" = stop ]; then
					log "STOP $_live_name during run"
					kill "$_live_pid" 2>/dev/null || true
					wait "$_live_pid" 2>/dev/null || true
					return 0
				fi
			fi
		else
			sleep 1
		fi
	done
	wait "$_live_pid" 2>/dev/null || true
}

present_result() {
	_pr_name=$1
	_pr_title=$2
	_pr_diag=$(cat "$LOGROOT/${_pr_name}.diag" 2>/dev/null || echo UNKNOWN)
	_pr_hw=$(cat "$LOGROOT/${_pr_name}.hw" 2>/dev/null || echo UNKNOWN)
	measure_lines "$_pr_name"
	show_test_result "$_pr_title" "$_pr_diag" "$_pr_hw" "$_l1" "$_l2"
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		return 0
	fi
	while true; do
		_pr_hit=$(wait_result)
		if [ "$_pr_hit" = home ]; then
			log "HOME $_pr_name"
			return 0
		fi
		if [ "$_pr_hit" = repeat ]; then
			log "REPEAT $_pr_name"
			run_named_live "$_pr_name" "$_pr_title"
			_pr_diag=$(cat "$LOGROOT/${_pr_name}.diag" 2>/dev/null || echo UNKNOWN)
			_pr_hw=$(cat "$LOGROOT/${_pr_name}.hw" 2>/dev/null || echo UNKNOWN)
			measure_lines "$_pr_name"
			show_test_result "$_pr_title" "$_pr_diag" "$_pr_hw" "$_l1" "$_l2"
		fi
	done
}

run_fm() {
	log "MENU FM START"
	screen "FM RADIO
START approved 106.7 path
Other stations UNVERIFIED
STOP returns to menu"
	live_stage_begin "FM WLTW 106.7"
	if [ "${ZCD_HOST_TEST:-0}" != 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		if ! mcu_tx_cmd 83; then
			live_stage_end fm
			record_pair fm FAIL UNKNOWN FUNCTIONAL "protective MCU mute failed; FM withheld"
			log "STEP FAIL fm"
			return 1
		fi
	fi
	_id=$(helper_path zcd-fm-identify.sh)
	if [ -n "$_id" ]; then
		/bin/sh "$_id" >> "$LOG" 2>&1 || log "fm identify failed"
	else
		log "zcd-fm-identify missing"
	fi
	_fm=$(helper_path zcd-fm)
	if [ -z "$_fm" ]; then
		_fm=$(helper_path zcd-fm.bin)
	fi
	if [ -n "$_fm" ]; then
		"$_fm" status >> "$LOG" 2>&1 || log "fm status dry-run"
	fi
	log "FM station selection other than 106.7 is UNVERIFIED"
	log "FM execute remains the approved 0086 106.7 path"
	_fm_diag=PASS
	_fm_hw=UNKNOWN
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		log "host-test FM menu skips live tuner writes"
	else
		_fmtest=$(helper_path zcd-fm-test.sh)
		if [ -n "$_fmtest" ]; then
			if ! ZCD_LOGROOT="$LOGROOT" ZCD_FM_REV="$REV" /bin/sh "$_fmtest" >> "$LOG" 2>&1; then
				_fm_diag=FAIL
				log "fm approved path failed"
			elif grep -q '^FM reception established on WLTW 106.7 phase' "$LOGROOT/fm-commands.log" 2>/dev/null; then
				_fm_hw=PASS
			else
				_fm_hw=FAIL
			fi
		else
			_fm_diag=FAIL
			log "zcd-fm-test missing"
		fi
	fi
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		mcu_tx_cmd 84 || true
		record_pair fm "$_fm_diag" "$_fm_hw" FUNCTIONAL "approved 106.7 path; other stations UNVERIFIED; cabin UNKNOWN"
	elif [ "$_fm_hw" = PASS ]; then
		if ! mcu_tx_cmd 84; then
			live_stage_end fm
			record_pair fm FAIL UNKNOWN FUNCTIONAL "MCU unmute failed; FM listen withheld"
			log "STEP FAIL fm"
			return 1
		fi
		screen "LIVE FM LISTEN
WLTW 106.7
MCU 0x84 SENT
LISTEN ON THE CAR SPEAKERS"
		while true; do
			_ans=$(ask_heard "FM WLTW 106.7")
			if [ "$_ans" = repeat ]; then
				log "FM REPEAT listen WLTW 106.7"
				continue
			fi
			break
		done
		if [ "$_ans" = heard ]; then
			record_pair fm "$_fm_diag" PASS FUNCTIONAL "approved 106.7 path; MCU 0x84; cabin HEARD"
			echo "fm winner MCU 0x84 WLTW 106.7" > "$LOGROOT/fm-success.conf" 2>/dev/null || true
		elif [ "$_ans" = notheard ]; then
			record_pair fm "$_fm_diag" FAIL FUNCTIONAL "approved 106.7 path; MCU 0x84; cabin NOT HEARD"
		else
			record_pair fm "$_fm_diag" UNKNOWN FUNCTIONAL "approved 106.7 path; MCU 0x84; cabin $_ans"
		fi
	else
		record_pair fm "$_fm_diag" "$_fm_hw" FUNCTIONAL "approved 106.7 path; other stations UNVERIFIED; cabin UNKNOWN"
	fi
	live_stage_end fm
	if [ "$_fm_diag" != PASS ]; then
		log "STEP FAIL fm"
		return 1
	fi
	log "STEP OK fm"
}

ask_heard() {
	_heard_step=$1
	_fb=$(fb_helper)
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		log "AUDIO NOT HEARD $_heard_step host-test"
		echo notheard
		return 0
	fi
	if fb_ready; then
		fb_draw --heard "$_heard_step" || true
	else
		screen "DID YOU HEAR THAT?
$_heard_step
1 HEARD
2 NOT HEARD
3 REPEAT
4 SKIP
5 STOP"
	fi
	while true; do
		_xy=$(read_touch_xy)
		if [ -z "$_xy" ]; then
			if [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
				log "DISPATCH SCRIPT EMPTY during heard"
				echo notheard
				return 0
			fi
			continue
		fi
		set -- $_xy
		if [ -n "$_fb" ]; then
			_hit=$("$_fb" --hit-heard "$1" "$2" 2>>"$ERRDST" || true)
		else
			_hit=
		fi
		if [ "$_hit" = heard ] || [ "$_hit" = notheard ] || [ "$_hit" = repeat ] || [ "$_hit" = skip ] || [ "$_hit" = stop ]; then
			log "tap heard x=$1 y=$2 hit=$_hit step=$_heard_step"
			echo "$_hit"
			return 0
		fi
		log "tap heard x=$1 y=$2 missed button"
	done
}

ask_ready() {
	_ready_step=$1
	_fb=$(fb_helper)
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		echo ready
		return 0
	fi
	if fb_ready; then
		fb_draw --ready "$_ready_step" || true
	else
		screen "WAIT FOR AUDIO SOURCE
$_ready_step
1 READY
2 SKIP"
	fi
	while true; do
		_xy=$(read_touch_xy)
		if [ -z "$_xy" ]; then
			if [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
				log "DISPATCH SCRIPT EMPTY during ready"
				echo skip
				return 0
			fi
			continue
		fi
		set -- $_xy
		if [ -n "$_fb" ]; then
			_hit=$("$_fb" --hit-ready "$1" "$2" 2>>"$ERRDST" || true)
		else
			_hit=
		fi
		if [ "$_hit" = ready ] || [ "$_hit" = skip ]; then
			log "tap ready x=$1 y=$2 hit=$_hit step=$_ready_step"
			echo "$_hit"
			return 0
		fi
		log "tap ready x=$1 y=$2 missed button"
	done
}

write_audio_vol() {
	_wv=$1
	if [ "$_wv" -lt 0 ]; then
		_wv=0
	fi
	if [ "$_wv" -gt 30 ]; then
		_wv=30
	fi
	echo "$_wv" > "$LOGROOT/audio.vol" 2>/dev/null || true
	echo "$_wv"
}

run_audio_listen_live() {
	_listen=$1
	_step_id=$2
	_step_label=$3
	_vol=0
	write_audio_vol 0 >/dev/null
	rm -f "$LOGROOT/audio.manual"
	ZCD_LOGROOT="$LOGROOT" ZCD_AUDIO_REV="$REV" ZCD_AUDIO_VOL=30 ZCD_AUDIO_VOLFILE="$LOGROOT/audio.vol" \
		/bin/sh "$_listen" "$_step_id" >> "$LOG" 2>&1 &
	_apid=$!
	_fb=$(fb_helper)
	while kill -0 "$_apid" 2>/dev/null; do
		_vol=$(cat "$LOGROOT/audio.vol" 2>/dev/null || echo 0)
		if fb_ready; then
			fb_draw --volume "$_step_label" "$_vol" || true
		else
			screen "AUDIO VOLUME
$_step_label
UI VOLUME $_vol
CEILING 30"
		fi
		_touch=$(helper_path zcd-touch-choice)
		if [ -n "$_touch" ] && [ -n "$_fb" ]; then
			_xy=$("$_touch" --xy --wait-ms 400 2>>"$ERRDST" || true)
			if [ -n "$_xy" ]; then
				set -- $_xy
				_hit=$("$_fb" --hit-volume "$1" "$2" 2>>"$ERRDST" || true)
				_vol=$(cat "$LOGROOT/audio.vol" 2>/dev/null || echo 0)
				case "$_vol" in
				''|*[!0-9]*) _vol=0 ;;
				esac
				if [ "$_hit" = volup ]; then
					_vol=$((_vol + 1))
					write_audio_vol "$_vol" >/dev/null
					echo manual > "$LOGROOT/audio.manual"
					log "VOLUME manual up UI $_vol step=$_step_id"
					log "COMMAND touch volume AuxDevice plan-vol --vol $_vol"
				elif [ "$_hit" = voldown ]; then
					_vol=$((_vol - 1))
					write_audio_vol "$_vol" >/dev/null
					echo manual > "$LOGROOT/audio.manual"
					log "VOLUME manual down UI $_vol step=$_step_id"
					log "COMMAND touch volume AuxDevice plan-vol --vol $_vol"
				fi
			fi
		else
			sleep 1
		fi
	done
	wait "$_apid" 2>/dev/null || true
	rm -f "$LOGROOT/audio.manual"
}

run_audio_step() {
	_step_id=$1
	_step_label=$2
	_need_ready=$3
	_listen=$(helper_path zcd-audio-listen.sh)
	while true; do
		log "AUDIO STEP $_step_id UI ceiling 30"
		screen "AUDIO AND VOLUME
$_step_label
START MUTED
RAMP TO 30"
		if [ "$_need_ready" = ready ]; then
			_ready=$(ask_ready "$_step_label")
			if [ "$_ready" = skip ]; then
				log "AUDIO SKIP $_step_id source-unavailable"
				log "PHYSICAL $_step_id UNKNOWN skip"
				echo "SKIP" > "$LOGROOT/audio-${_step_id}.heard" 2>/dev/null || note_log_fail
				return 0
			fi
			log "AUDIO READY $_step_id"
		fi
		if [ -z "$_listen" ]; then
			log "zcd-audio-listen missing"
			_audio_diag=FAIL
			log "COMMAND $_step_id missing"
			log "PHYSICAL $_step_id UNKNOWN"
			return 1
		fi
		if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
			ZCD_HOST_TEST=1 ZCD_LOGROOT="$LOGROOT" ZCD_AUDIO_REV="$REV" ZCD_AUDIO_VOL=30 \
				/bin/sh "$_listen" "$_step_id" >> "$LOG" 2>&1 || log "audio step $_step_id host failed"
		else
			run_audio_listen_live "$_listen" "$_step_id" "$_step_label" || log "audio step $_step_id send failed"
		fi
		_ans=$(ask_heard "$_step_label")
		if [ "$_ans" = repeat ]; then
			log "AUDIO REPEAT $_step_id"
			continue
		fi
		if [ "$_ans" = heard ]; then
			log "AUDIO HEARD $_step_id"
			log "PHYSICAL $_step_id PASS heard"
			_audio_heard=1
			echo "HEARD" > "$LOGROOT/audio-${_step_id}.heard" 2>/dev/null || note_log_fail
		elif [ "$_ans" = skip ]; then
			log "AUDIO SKIP $_step_id"
			log "PHYSICAL $_step_id UNKNOWN skip"
			echo "SKIP" > "$LOGROOT/audio-${_step_id}.heard" 2>/dev/null || note_log_fail
		else
			log "AUDIO NOT HEARD $_step_id"
			log "PHYSICAL $_step_id FAIL not-heard"
			_audio_notheard=1
			echo "NOT HEARD" > "$LOGROOT/audio-${_step_id}.heard" 2>/dev/null || note_log_fail
		fi
		return 0
	done
}

live_package() {
	if [ "${ZCD_LIVE_PACKAGE:-}" = 1 ]; then
		return 0
	fi
	if [ -f /etc/zcd-live.conf ] && grep -qx 'ZCD_LIVE_PACKAGE=1' /etc/zcd-live.conf; then
		return 0
	fi
	return 1
}

live_stage_ok() {
	live_package && [ "${ZCD_LIVE_STAGE:-0}" = 1 ]
}

mcu_tx_ok() {
	if zcd_0103_active 2>/dev/null && live_package; then
		return 0
	fi
	live_stage_ok && [ "${ZCD_MCU_TX:-0}" = 1 ]
}

live_stage_begin() {
	_live_name=$1
	if live_package; then
		export ZCD_LIVE_STAGE=1
		export ZCD_BT_SPEAKER_EXECUTE=1
		export ZCD_AUX_EXECUTE=1
		export ZCD_MCU_TX=1
		log "LIVE STAGE begin $_live_name"
		screen "LIVE HARDWARE OPERATION
$_live_name
MCU 0x83/0x84 allowed
PE2 AND A5 UNDRIVEN"
	else
		log "SIMULATION STAGE begin $_live_name"
	fi
}

live_stage_end() {
	_live_name=$1
	if [ "${ZCD_LIVE_STAGE:-0}" = 1 ]; then
		mcu_tx_cmd 83 || log "LIVE STAGE protective MCU mute failed $_live_name"
	fi
	unset ZCD_LIVE_STAGE
	unset ZCD_BT_SPEAKER_EXECUTE
	unset ZCD_AUX_EXECUTE
	unset ZCD_MCU_TX
	if [ "${ZCD_HOST_TEST:-0}" != 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		if zcd_0103_active 2>/dev/null; then
			log "0103 keeps the persistent MCU UART2 service"
		else
			stop_mcu_service
			start_mcu_service || true
		fi
	fi
	log "LIVE STAGE end $_live_name"
}

mcu_tx_cmd() {
	_mcu_cmd=$1
	_mcu_pay=${2:-}
	_mcu_hex=
	case "$_mcu_cmd" in
	83|0x83) _mcu_cmd=83; _mcu_hex="55 AA 01 83 00 7C" ;;
	84|0x84) _mcu_cmd=84; _mcu_hex="55 AA 01 84 00 7B" ;;
	85|0x85|86|0x86|87|0x87|88|0x88|8A|0x8A|8B|0x8B|8C|0x8C|8D|0x8D|8F|0x8F|90|0x90|91|0x91|93|0x93)
		if ! zcd_0103_active 2>/dev/null; then
			log "MCU TX refused; command $_mcu_cmd is not 0x83 or 0x84"
			return 1
		fi
		_mcu_cmd=$(echo "$_mcu_cmd" | sed 's/^0x//;s/^0X//' | tr 'A-F' 'a-f')
		_mcu_hex="0103 runtime 0x$_mcu_cmd"
		;;
	*)
		log "MCU TX refused; command $_mcu_cmd is not 0x83 or 0x84"
		return 1
		;;
	esac
	log "MCU TX request cmd=0x$_mcu_cmd frame=$_mcu_hex"
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		log "MCU TX host-test mock cmd=0x$_mcu_cmd frame=$_mcu_hex write=complete"
		echo "OK 0x$_mcu_cmd" | tr 'A-F' 'a-f' > "$LOGROOT/mcu-tx.result" 2>/dev/null || true
		echo "0x$_mcu_cmd $_mcu_hex" >> "$LOGROOT/mcu-tx-history.txt" 2>/dev/null || true
		return 0
	fi
	if ! mcu_tx_ok; then
		log "MCU TX simulation only; frame $_mcu_hex not sent"
		echo "SIM 0x$_mcu_cmd" > "$LOGROOT/mcu-tx.result" 2>/dev/null || true
		return 0
	fi
	_svc=$(helper_path zcd-mcu-svc)
	if [ -z "$_svc" ]; then
		log "MCU TX failed; service missing"
		return 1
	fi
	if zcd_0103_active 2>/dev/null && [ -f "$LOGROOT/mcu-svc.pid" ] && kill -0 "$(cat "$LOGROOT/mcu-svc.pid")" 2>/dev/null; then
		log "0103 MCU TX uses the persistent service"
	else
		stop_mcu_service
		ZCD_MCU_TX=1 "$_svc" --tx-enable --device /dev/ttyS2 --baud 460800 --dir "$LOGROOT" --seconds 0 \
			>> "$LOG" 2>&1 &
		echo $! > "$LOGROOT/mcu-svc.pid"
		sleep 1
		if ! kill -0 "$(cat "$LOGROOT/mcu-svc.pid")" 2>/dev/null; then
			log "MCU TX failed; exclusive UART owner did not start"
			return 1
		fi
	fi
	rm -f "$LOGROOT/mcu-tx.result"
	if [ -n "$_mcu_pay" ]; then
		echo "0x$_mcu_cmd $_mcu_pay" > "$LOGROOT/mcu-tx.cmd"
	else
		echo "0x$_mcu_cmd" > "$LOGROOT/mcu-tx.cmd"
	fi
	_wait=0
	while [ "$_wait" -lt 20 ]; do
		if [ -f "$LOGROOT/mcu-tx.result" ]; then
			break
		fi
		_wait=$((_wait + 1))
		if command -v usleep >/dev/null 2>&1; then
			usleep 100000
		else
			sleep 1
		fi
	done
	if ! grep -qi "OK 0x$_mcu_cmd" "$LOGROOT/mcu-tx.result" 2>/dev/null; then
		if [ "$_mcu_cmd" = 83 ]; then
			log "MCU TX failed; mute write did not complete"
			return 1
		fi
		if [ "$_mcu_cmd" = 84 ]; then
			log "MCU TX failed; unmute write did not complete"
			return 1
		fi
		log "MCU TX failed; write did not complete cmd=0x$_mcu_cmd"
		return 1
	fi
	log "MCU TX menu complete cmd=0x$_mcu_cmd"
	echo "0x$_mcu_cmd $_mcu_hex" >> "$LOGROOT/mcu-tx-history.txt" 2>/dev/null || true
	return 0
}

start_mcu_service() {
	_svc=$(helper_path zcd-mcu-svc)
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		if [ -n "$_svc" ]; then
			"$_svc" --host-test --dir "$LOGROOT" >> "$LOG" 2>&1 || log "MCU service host-test failed"
		else
			log "MCU SERVICE host-test"
		fi
		return 0
	fi
	if [ -z "$_svc" ]; then
		log "zcd-mcu-svc missing"
		return 1
	fi
	if [ -f "$LOGROOT/mcu-svc.pid" ] && kill -0 "$(cat "$LOGROOT/mcu-svc.pid")" 2>/dev/null; then
		return 0
	fi
	if mcu_tx_ok || { zcd_0103_active 2>/dev/null && live_package; }; then
		export ZCD_MCU_TX=1
		if zcd_0103_active 2>/dev/null; then
			export ZCD_MCU_TX_PROFILE=0103
			export ZCD_MCU_REDACT=1
			export ZCD_LIVE_STAGE=1
		fi
		ZCD_MCU_TX=1 "$_svc" --tx-enable --device /dev/ttyS2 --baud 460800 --dir "$LOGROOT" --seconds 0 \
			>> "$LOG" 2>&1 &
	else
		"$_svc" --device /dev/ttyS2 --baud 460800 --dir "$LOGROOT" --seconds 0 \
			>> "$LOG" 2>&1 &
	fi
	echo $! > "$LOGROOT/mcu-svc.pid"
	sleep 1
	if ! kill -0 "$(cat "$LOGROOT/mcu-svc.pid")" 2>/dev/null; then
		log "MCU SERVICE startup failed"
		return 1
	fi
	log "MCU SERVICE started UART2 460800 pid=$(cat "$LOGROOT/mcu-svc.pid")"
}

stop_mcu_service() {
	if [ -f "$LOGROOT/mcu-svc.pid" ]; then
		_pid=$(cat "$LOGROOT/mcu-svc.pid")
		kill "$_pid" 2>/dev/null || true
		wait "$_pid" 2>/dev/null || true
		rm -f "$LOGROOT/mcu-svc.pid"
		log "MCU SERVICE stopped"
	fi
}

simulate_audio_run() {
	# Host/dispatch simulation of the live playback-to-hearing path.
	# Writes a current-run player proof, applies the same gate, then asks
	# HEARD, NOT HEARD, REPEAT or SKIP. Does not touch hardware.
	_audio_diag=PASS
	_func=$(helper_path zcd-audio-func.sh)
	_route=${ZCD_AUDIO_ROUTE:-dac}
	_run=$(( $(cat "$LOGROOT/audio.run" 2>/dev/null || echo 0) + 1 ))
	echo "$_run" > "$LOGROOT/audio.run"
	_rundir="$LOGROOT/audio-run-${_run}"
	mkdir -p "$_rundir"
	: > "$_rundir/play.log"
	log "AUDIO RUN id=$_run test=${ZCD_AUDIO_TESTID:-A0100-DAC2S} route=$_route start=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date)"
	_frames=${EXPECT_FRAMES:-96000}
	if [ "${ZCD_AUDIO_SIM_STOP:-0}" = 1 ]; then
		_audio_diag=STOP
		_player=0
		_play_rc=0
	else
		if [ "${ZCD_AUDIO_SIM_FAIL:-0}" = 1 ]; then
			/bin/sh -c 'echo "ZCD_PLAY pid=$$ wav_frames='"${_frames}"' rate=48000 channels=2 bits=16"; echo "ZCD_PLAY requested='"${_frames}"' accepted=1024 discarded=0 retried=0"; echo "ZCD_PLAY writes=1 partials=0 zero_writes=0 xruns=0 prepares=1 restarts=0 regressions=0"; echo "ZCD_PLAY delay_first=0 delay_last=0 drain=FAIL timeout=1 stop=0"; echo "ZCD_PLAY result=FAIL"; exit 1' > "$_rundir/play.log" 2>&1 &
		else
			/bin/sh -c 'echo "ZCD_PLAY pid=$$ wav_frames='"${_frames}"' rate=48000 channels=2 bits=16"; echo "ZCD_PLAY requested='"${_frames}"' accepted='"${_frames}"' discarded=0 retried=0"; echo "ZCD_PLAY writes=1 partials=0 zero_writes=0 xruns=0 prepares=1 restarts=0 regressions=0"; echo "ZCD_PLAY delay_first=0 delay_last=0 drain=OK timeout=0 stop=0"; echo "ZCD_PLAY result=OK"' > "$_rundir/play.log" 2>&1 &
		fi
		_player=$!
		echo "$_player" > "$_rundir/player.pid"
		wait "$_player"
		_play_rc=$?
		log "PLAYER exit rc=$_play_rc"
		if [ -f "$_rundir/play.log" ] && [ ! -f "$_rundir/play.archived" ]; then
			cat "$_rundir/play.log" >> "$LOGROOT/audio-commands.log"
			cat "$_rundir/play.log" >> "$LOG"
			echo archived > "$_rundir/play.archived"
		fi
		log "PLAYBACK completion run=$_run pid=$_player player_rc=$_play_rc end=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date)"
		_play_pid=$(sed -n 's/^ZCD_PLAY pid=\([0-9][0-9]*\) .*/\1/p' "$_rundir/play.log" 2>/dev/null)
		_wav_frames=$(sed -n 's/^ZCD_PLAY pid=[0-9][0-9]* wav_frames=\([0-9][0-9]*\).*/\1/p' "$_rundir/play.log" 2>/dev/null)
		_expect_frames=${EXPECT_FRAMES:-${ZCD_EXPECT_FRAMES:-96000}}
		if [ "$_play_rc" != 0 ] || ! grep -qx 'ZCD_PLAY result=OK' "$_rundir/play.log" 2>/dev/null \
			|| [ -z "$_wav_frames" ] || [ "$_wav_frames" != "$_expect_frames" ] \
			|| ! grep -q "ZCD_PLAY requested=${_wav_frames} accepted=${_wav_frames}" "$_rundir/play.log" 2>/dev/null \
			|| ! grep -q 'drain=OK' "$_rundir/play.log" 2>/dev/null \
			|| ! grep -q 'xruns=0' "$_rundir/play.log" 2>/dev/null \
			|| [ -z "$_play_pid" ] || [ "$_play_pid" != "$_player" ]; then
			log "AUDIO player did not prove accepted frames and drain"
			_audio_diag=FAIL
		fi
	fi
	if [ "$_audio_diag" = STOP ]; then
		record_pair audio PASS UNKNOWN FUNCTIONAL "playback stopped by user"
		echo STOP > "$_rundir/hearing" 2>/dev/null || true
		echo STOP > "$LOGROOT/audio-run-${_run}.heard" 2>/dev/null || true
		return 0
	fi
	if [ "$_audio_diag" = FAIL ]; then
		record_pair audio FAIL UNKNOWN FUNCTIONAL "setup, playback or shutdown failed; see audio-commands.log"
		log "STEP FAIL audio"
		return 1
	fi
	log "HEARING HOLD analog path stays unmuted until HEARD, NOT HEARD, SKIP or STOP"
	_ans=$(ask_heard "ROUTE $_route")
	echo "$_ans" > "$_rundir/hearing" 2>/dev/null || true
	echo "$_ans" > "$LOGROOT/audio-run-${_run}.heard" 2>/dev/null || true
	echo "$_ans" > "$LOGROOT/audio-route-${_route}.heard" 2>/dev/null || true
	echo "run=$_run pid=$_player test=${ZCD_AUDIO_TESTID:-A0100-DAC2S} route=$_route hearing=$_ans player_rc=$_play_rc" >> "$LOGROOT/audio-runs.log"
	echo "route=$_route hearing=$_ans" >> "$LOGROOT/audio-routes.log"
	{
		echo "run=$_run"
		echo "test=${ZCD_AUDIO_TESTID:-A0100-DAC2S}"
		echo "route=$_route"
		echo "pid=$_player"
		echo "player_rc=$_play_rc"
		echo "hearing=$_ans"
		echo "intended_mcu=none"
		echo "actual_tx=none"
	} > "$_rundir/evidence.txt" 2>/dev/null || true
	if [ "$_ans" = repeat ]; then
		log "AUDIO REPEAT from hearing route=$_route"
		echo repeat > "$LOGROOT/audio.repeat" 2>/dev/null || true
		return 0
	fi
	rm -f "$LOGROOT/audio.repeat" 2>/dev/null || true
	if [ "$_ans" = heard ]; then
		echo "route=$_route run=$_run pid=$_player" > "$LOGROOT/audio-success.conf" 2>/dev/null || true
		record_pair audio "$_audio_diag" PASS FUNCTIONAL "route $_route; cabin HEARD; 0x83/0x84 unsent"
	elif [ "$_ans" = notheard ]; then
		record_pair audio "$_audio_diag" FAIL FUNCTIONAL "route $_route; cabin NOT HEARD; 0x83/0x84 unsent"
	else
		record_pair audio "$_audio_diag" UNKNOWN FUNCTIONAL "route $_route; cabin $_ans; 0x83/0x84 unsent"
	fi
	log "STEP OK audio"
	return 0
}

run_audio() {
	log "MENU AUDIO START"
	screen "AUDIO GUIDED TEST
Two second tone at volume 20
Listen on the car speakers
Mark HEARD or NOT HEARD after
MCU unmute on live package"
	_audio_diag=PASS
	_func=$(helper_path zcd-audio-func.sh)
	if [ "${ZCD_AUDIO_SKIP_LISTEN:-0}" = 1 ]; then
		log "AUDIO listen skipped"
		if prior_physical audio; then
			log "RUN ALL skipped interactive audio; retained prior result"
			append_history audio "$(cat "$LOGROOT/audio.diag" 2>/dev/null || echo PASS)" "$(cat "$LOGROOT/audio.hw")" "RUN ALL skip retained"
		else
			record_pair audio PASS UNKNOWN OBSERVE "RUN ALL skipped interactive audio"
		fi
		log "STEP OK audio"
		return 0
	fi
	if [ -z "$_func" ]; then
		log "zcd-audio-func missing"
		record_pair audio FAIL UNKNOWN FUNCTIONAL "functional audio helper missing"
		log "STEP FAIL audio"
		return 1
	fi
	if [ "${ZCD_AUDIO_SIM:-0}" = 1 ]; then
		simulate_audio_run
		return $?
	fi
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		ZCD_HOST_TEST=1 ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" host-test >> "$LOG" 2>&1 || {
			log "audio functional host-test failed"
			_audio_diag=FAIL
		}
		log "AUDIO FUNCTIONAL host-test unmuted vol=20"
		mcu_tx_cmd 83 || true
		mcu_tx_cmd 84 || true
		log "FACTORY recovered MCU frames: 55 AA 01 83 00 7C and 55 AA 01 84 00 7B"
		record_pair audio "$_audio_diag" UNKNOWN FUNCTIONAL "host-test unmuted playback; cabin UNKNOWN; MCU mock 0x83/0x84"
		log "STEP OK audio"
		return 0
	fi
	live_stage_begin "LINUX AUDIO"
	start_mcu_service || true
	log "MCU before-audio rx=$(rx_count)"
	write_audio_vol 20 >/dev/null
	echo 0 > "$LOGROOT/audio.mute"
	if ! mcu_tx_cmd 83; then
		live_stage_end audio
		record_pair audio FAIL UNKNOWN FUNCTIONAL "protective MCU mute failed; playback withheld"
		log "STEP FAIL audio"
		return 1
	fi
	if ! ZCD_AUDIO_TESTID="${ZCD_AUDIO_TESTID:-A0102-DAC2S}" ZCD_AUDIO_ROUTE="${ZCD_AUDIO_ROUTE:-dac}" ZCD_LOGROOT="$LOGROOT" ZCD_AUDIO_REV="$REV" /bin/sh "$_func" prepare >> "$LOG" 2>&1; then
		live_stage_end audio
		record_pair audio FAIL UNKNOWN FUNCTIONAL "setup failed; playback withheld"
		log "STEP FAIL audio"
		return 1
	fi
	if ! mcu_tx_cmd 84; then
		ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" stop >> "$LOG" 2>&1 || true
		live_stage_end audio
		record_pair audio FAIL UNKNOWN FUNCTIONAL "MCU unmute failed; playback withheld"
		log "STEP FAIL audio"
		return 1
	fi
	log "AUDIO LIVE Linux digital path restored; MCU 0x84 applied; volume 20"
	_watch=$(helper_path zcd-input-watch)
	if [ -n "$_watch" ]; then
		"$_watch" --seconds 40 --vol-start 20 --vol-max 30 --vol-file "$LOGROOT/audio.vol" \
			--invert-knob --mute-file "$LOGROOT/audio.mute" >> "$LOGROOT/audio-watch.log" 2>&1 &
		_wpid=$!
	else
		_wpid=
	fi
	_fb=$(fb_helper)
	_lastvol=20
	_lastmute=0
	_run=$(( $(cat "$LOGROOT/audio.run" 2>/dev/null || echo 0) + 1 ))
	echo "$_run" > "$LOGROOT/audio.run"
	_rundir="$LOGROOT/audio-run-${_run}"
	mkdir -p "$_rundir"
	: > "$_rundir/play.log"
	log "AUDIO RUN id=$_run test=${ZCD_AUDIO_TESTID:-A0102-DAC2S} route=${ZCD_AUDIO_ROUTE:-dac} start=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date)"
	ZCD_PLAY_CAPTURE=1 ZCD_AUDIO_TESTID="${ZCD_AUDIO_TESTID:-A0102-DAC2S}" ZCD_AUDIO_ROUTE="${ZCD_AUDIO_ROUTE:-dac}" ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" play > "$_rundir/play.log" 2>&1 &
	_player=$!
	echo "$_player" > "$LOGROOT/audio.player"
	echo "$_player" > "$_rundir/player.pid"
	log "AUDIO RUN id=$_run pid=$_player"
	_snap=$(helper_path zcd-pcm-snap)
	_snap_pid=
	if [ -n "$_snap" ]; then
		"$_snap" --status /proc/asound/card0/pcm0p/sub0/status --pid "$_player" --watch-ms 8000 \
			>> "$_rundir/pcm-watch.log" 2>&1 &
		_snap_pid=$!
	fi
	ZCD_FIRST_PCM=1 ZCD_PLAYER_PID="$_player" ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" wait-ready "$_player" >> "$LOG" 2>&1 || true
	ZCD_PLAYER_PID="$_player" ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" snapshot during-playback >> "$LOG" 2>&1 || true
	_play_start=$(date +%s)
	_sustained=0
	while kill -0 "$_player" 2>/dev/null; do
		if [ "$_sustained" = 0 ]; then
			ZCD_PLAYER_PID="$_player" ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" snapshot during-sustained >> "$LOG" 2>&1 || true
			_sustained=1
		fi
		_now=$(date +%s)
		if [ $((_now - _play_start)) -gt 16 ]; then
			log "audio player timeout"
			_audio_diag=FAIL
			break
		fi
		_cvol=$(cat "$LOGROOT/audio.vol" 2>/dev/null || echo 20)
		_mute=$(cat "$LOGROOT/audio.mute" 2>/dev/null || echo 0)
		if [ "$_cvol" != "$_lastvol" ] || [ "$_mute" != "$_lastmute" ]; then
			ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" apply >> "$LOG" 2>&1 || { _audio_diag=FAIL; break; }
			_lastvol=$_cvol
			_lastmute=$_mute
		fi
		if fb_ready; then
			if [ "$_mute" = 1 ] || [ "$_cvol" = 0 ]; then
				fb_draw --volume-live "MUTED" "$_cvol" || true
			else
				fb_draw --volume-live "UNMUTED" "$_cvol" || true
			fi
		fi
		_touch=$(helper_path zcd-touch-choice)
		if [ -n "$_touch" ] && [ -n "$_fb" ]; then
			_xy=$("$_touch" --xy --wait-ms 400 2>>"$ERRDST" || true)
			if [ -n "$_xy" ]; then
				set -- $_xy
				_audio_touch_hit=$("$_fb" --hit-volume-live "$1" "$2" 2>>"$ERRDST" || true)
				if [ "$_audio_touch_hit" = mute ]; then
					log "AUDIO touch MUTE"
					echo 1 > "$LOGROOT/audio.mute"
					ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" apply >> "$LOG" 2>&1 || { _audio_diag=FAIL; break; }
					_lastmute=1
				elif [ "$_audio_touch_hit" = unmute ]; then
					log "AUDIO touch UNMUTE"
					echo 0 > "$LOGROOT/audio.mute"
					ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" apply >> "$LOG" 2>&1 || { _audio_diag=FAIL; break; }
					_lastmute=0
				elif [ "$_audio_touch_hit" = stop ] || [ "$_audio_touch_hit" = home ]; then
					log "STOP audio during run"
					_audio_diag=STOP
					break
				fi
			fi
		else
			sleep 1
		fi
		if [ -n "$_wpid" ] && ! kill -0 "$_wpid" 2>/dev/null; then
			_audio_diag=FAIL
			break
		fi
	done
	if [ -n "$_wpid" ]; then
		kill "$_wpid" 2>/dev/null || true
		wait "$_wpid" 2>/dev/null || true
	fi
	if [ "$_audio_diag" != PASS ]; then
		kill "$_player" 2>/dev/null || true
	fi
	wait "$_player"
	_play_rc=$?
	log "PLAYER exit rc=$_play_rc"
	if [ -n "${_snap_pid:-}" ]; then
		wait "$_snap_pid" 2>/dev/null || true
		if [ -f "$_rundir/pcm-watch.log" ]; then
			cat "$_rundir/pcm-watch.log" >> "$LOGROOT/audio-pcm-watch.log"
			log "PCM WATCH run=$_run pid=$_player $(grep 'PCM POINTERS' "$_rundir/pcm-watch.log" | sed -n '$p')"
		fi
	fi
	if [ -f "$_rundir/play.log" ] && [ ! -f "$_rundir/play.archived" ]; then
		cat "$_rundir/play.log" >> "$LOGROOT/audio-commands.log"
		cat "$_rundir/play.log" >> "$LOG"
		echo archived > "$_rundir/play.archived"
	fi
	log "PLAYBACK completion run=$_run pid=$_player player_rc=$_play_rc end=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date)"
	if [ "$_audio_diag" != STOP ]; then
		# A fresh run must have exactly one player. Multiple IDs fail comparison.
		_play_pid=$(sed -n 's/^ZCD_PLAY pid=\([0-9][0-9]*\) .*/\1/p' "$_rundir/play.log" 2>/dev/null)
		_wav_frames=$(sed -n 's/^ZCD_PLAY pid=[0-9][0-9]* wav_frames=\([0-9][0-9]*\).*/\1/p' "$_rundir/play.log" 2>/dev/null)
		_expect_frames=${EXPECT_FRAMES:-${ZCD_EXPECT_FRAMES:-96000}}
		if [ "$_play_rc" != 0 ] || ! grep -qx 'ZCD_PLAY result=OK' "$_rundir/play.log" 2>/dev/null \
			|| [ -z "$_wav_frames" ] || [ "$_wav_frames" != "$_expect_frames" ] \
			|| ! grep -q "ZCD_PLAY requested=${_wav_frames} accepted=${_wav_frames}" "$_rundir/play.log" 2>/dev/null \
			|| ! grep -q 'drain=OK' "$_rundir/play.log" 2>/dev/null \
			|| ! grep -q 'xruns=0' "$_rundir/play.log" 2>/dev/null \
			|| [ -z "$_play_pid" ] || [ "$_play_pid" != "$_player" ]; then
			log "AUDIO player did not prove accepted frames and drain"
			_audio_diag=FAIL
		fi
	fi
	ZCD_PLAYER_PID="$_player" ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" snapshot after-playback >> "$LOG" 2>&1 || true
	log "MCU after-audio rx=$(rx_count)"
	if [ "$_audio_diag" = STOP ]; then
		ZCD_AUDIO_ROUTE="${ZCD_AUDIO_ROUTE:-dac}" ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" stop >> "$LOG" 2>&1 || true
		live_stage_end audio
		record_pair audio PASS UNKNOWN FUNCTIONAL "playback stopped by user"
		echo STOP > "$_rundir/hearing" 2>/dev/null || true
		echo STOP > "$LOGROOT/audio-run-${_run}.heard" 2>/dev/null || true
		return 0
	fi
	if [ "$_audio_diag" = FAIL ]; then
		ZCD_AUDIO_ROUTE="${ZCD_AUDIO_ROUTE:-dac}" ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" stop >> "$LOG" 2>&1 || true
		live_stage_end audio
		record_pair audio FAIL UNKNOWN FUNCTIONAL "setup, playback or shutdown failed; see audio-commands.log"
		log "STEP FAIL audio"
		return 1
	fi
	log "FACTORY recovered MCU frames used when live: 55 AA 01 83 00 7C and 55 AA 01 84 00 7B"
	log "A5 not driven"
	log "HEARING HOLD analog path stays unmuted until HEARD, NOT HEARD, SKIP or STOP"
	_route=${ZCD_AUDIO_ROUTE:-dac}
	_ans=$(ask_heard "ROUTE $_route")
	ZCD_AUDIO_ROUTE="${ZCD_AUDIO_ROUTE:-dac}" ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" stop >> "$LOG" 2>&1 || _audio_diag=FAIL
	live_stage_end audio
	echo "$_ans" > "$_rundir/hearing" 2>/dev/null || true
	echo "$_ans" > "$LOGROOT/audio-run-${_run}.heard" 2>/dev/null || true
	echo "$_ans" > "$LOGROOT/audio-route-${_route}.heard" 2>/dev/null || true
	echo "run=$_run pid=$_player test=${ZCD_AUDIO_TESTID:-A0100-DAC2S} route=$_route hearing=$_ans player_rc=$_play_rc" >> "$LOGROOT/audio-runs.log"
	echo "route=$_route hearing=$_ans" >> "$LOGROOT/audio-routes.log"
	{
		echo "run=$_run"
		echo "test=${ZCD_AUDIO_TESTID:-A0100-DAC2S}"
		echo "route=$_route"
		echo "pid=$_player"
		echo "player_rc=$_play_rc"
		echo "hearing=$_ans"
		echo "intended_mcu=0x84"
		echo "actual_tx=$(tr '\n' ';' < "$LOGROOT/mcu-tx-history.txt" 2>/dev/null)"
		echo "end=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date)"
		cat "$_rundir/play.log" 2>/dev/null || true
	} > "$_rundir/evidence.txt" 2>/dev/null || true
	if [ "$_ans" = repeat ]; then
		log "AUDIO REPEAT from hearing route=$_route"
		echo repeat > "$LOGROOT/audio.repeat" 2>/dev/null || true
		if [ "${ZCD_AUDIO_FULL:-0}" != 1 ]; then
			rm -f "$LOGROOT/audio.repeat" 2>/dev/null || true
			run_audio
			return $?
		fi
		return 0
	fi
	rm -f "$LOGROOT/audio.repeat" 2>/dev/null || true
	if [ "$_ans" = heard ]; then
		echo "route=$_route run=$_run pid=$_player" > "$LOGROOT/audio-success.conf" 2>/dev/null || true
		log "AUDIO SUCCESS preserved route=$_route run=$_run"
		record_pair audio "$_audio_diag" PASS FUNCTIONAL "route $_route; cabin HEARD; MCU 0x84"
	elif [ "$_ans" = stop ]; then
		record_pair audio "$_audio_diag" UNKNOWN FUNCTIONAL "route $_route; cabin STOP"
	elif [ "$(cat "$LOGROOT/audio.hw" 2>/dev/null || echo "")" = PASS ]; then
		record_pair audio "$_audio_diag" PASS FUNCTIONAL "route $_route; cabin $_ans; retained earlier HEARD; MCU 0x84"
	elif [ "$_ans" = notheard ]; then
		record_pair audio "$_audio_diag" FAIL FUNCTIONAL "route $_route; cabin NOT HEARD; MCU 0x84"
	else
		record_pair audio "$_audio_diag" UNKNOWN FUNCTIONAL "route $_route; cabin $_ans; MCU 0x84"
	fi
	if [ "$_audio_diag" = FAIL ]; then
		log "STEP FAIL audio"
	else
		log "STEP OK audio"
	fi
}

show_routes() {
	_fb=$(fb_helper)
	if fb_ready; then
		fb_draw --routes && return 0
	fi
	screen "AUDIO FULL DIAGNOSTIC
1 START FULL TEST
2 INDIVIDUAL TEST
3 REPEAT CURRENT TEST
4 SAVE RESULTS
5 STOP
6 DISABLED
7 BACK"
}

show_tests() {
	_fb=$(fb_helper)
	if fb_ready; then
		fb_draw --tests && return 0
	fi
	screen "INDIVIDUAL TEST
DAC MIXER LEFT RIGHT
IOCTL9 BAL0 BAL30 FADE0 FADE30
SAVE BACK"
}

save_audio_results() {
	_stamp=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date)
	{
		echo "saved $_stamp"
		echo "rev $REV"
		echo "intended_mcu none"
		echo "actual_tx none"
		cat "$LOGROOT/audio-runs.log" 2>/dev/null || true
		cat "$LOGROOT/audio-routes.log" 2>/dev/null || true
		cat "$LOGROOT/audio-success.conf" 2>/dev/null || true
	} > "$LOGROOT/audio-save-${_stamp%% *}-$(date +%H%M%S 2>/dev/null || echo now).txt"
	log "SAVE RESULTS $_stamp"
	if [ -n "${SDROOT:-}" ] && [ -d "$SDROOT" ]; then
		cp -R "$LOGROOT/." "$SDROOT/" 2>/dev/null || log "SAVE RESULTS sd copy failed"
	fi
}

audio_test_id() {
	case "$1" in
	dac) echo A0100-DAC2S ;;
	mixer) echo A0100-MIX2S ;;
	left) echo A0100-LEFT2S ;;
	right) echo A0100-RIGHT2S ;;
	mod9) echo A0100-MOD9 ;;
	bal0) echo A0100-BAL0 ;;
	bal30) echo A0100-BAL30 ;;
	fad0) echo A0100-FAD0 ;;
	fad30) echo A0100-FAD30 ;;
	*) echo A0100-UNKNOWN ;;
	esac
}

run_one_audio_test() {
	_hit=$1
	_tid=$(audio_test_id "$_hit")
	_ask=$(ask_route_start "$_tid")
	if [ "$_ask" = skip ]; then
		echo skip > "$LOGROOT/audio-route-${_hit}.heard"
		echo "route=$_hit test=$_tid hearing=skip" >> "$LOGROOT/audio-routes.log"
		log "AUDIO SKIP route=$_hit test=$_tid"
		return 0
	fi
	if [ "$_ask" = back ]; then
		return 0
	fi
	echo "$_hit" > "$LOGROOT/audio.current"
	while true; do
		rm -f "$LOGROOT/audio.repeat" 2>/dev/null || true
		ZCD_AUDIO_TESTID=$_tid ZCD_AUDIO_ROUTE=$_hit run_audio
		if [ "$(cat "$LOGROOT/audio.repeat" 2>/dev/null)" = repeat ]; then
			log "REPEAT CURRENT TEST from hearing $_tid"
			continue
		fi
		break
	done
	if [ "$(cat "$LOGROOT/audio-route-${_hit}.heard" 2>/dev/null)" = heard ]; then
		log "AUDIO HEARD route=$_hit test=$_tid; REPEAT or FINISH"
		screen "SOUND HEARD
$_tid
REPEAT CURRENT OR FINISH
FROM THE AUDIO MENU"
	fi
}

ask_route_start() {
	_route_label=$1
	_fb=$(fb_helper)
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		echo start
		return 0
	fi
	if fb_ready; then
		fb_draw --route-ask "$_route_label" || true
	else
		screen "$_route_label
1 START
2 SKIP
3 BACK"
	fi
	while true; do
		_xy=$(read_touch_xy)
		[ -z "$_xy" ] && continue
		set -- $_xy
		if [ -n "$_fb" ]; then
			_hit=$("$_fb" --hit-route-ask "$1" "$2" 2>>"$ERRDST" || true)
		else
			_hit=
		fi
		case "$_hit" in
		start|skip|back) echo "$_hit"; return 0 ;;
		esac
	done
}

run_audio_routes() {
	log "MENU AUDIO FULL DIAGNOSTIC START"
	_found=0
	_page=home
	while true; do
		if [ "$_page" = tests ]; then
			show_tests
		else
			show_routes
		fi
		_fb=$(fb_helper)
		if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
			_rchoice=${ZCD_ROUTE_SCRIPT:-startfull back}
			set -- $_rchoice
			_hit=$1
			shift
			ZCD_ROUTE_SCRIPT=$*
		else
			_xy=$(read_touch_xy)
			[ -z "$_xy" ] && continue
			set -- $_xy
			if [ "$_page" = tests ]; then
				_hit=$("$_fb" --hit-tests "$1" "$2" 2>>"$ERRDST" || true)
			else
				_hit=$("$_fb" --hit-routes "$1" "$2" 2>>"$ERRDST" || true)
			fi
		fi
		case "$_hit" in
		startfull)
			log "START FULL TEST"
			for _hit in dac mixer left right mod9 bal0 bal30 fad0 fad30; do
				run_one_audio_test "$_hit"
				if [ "$(cat "$LOGROOT/audio-route-${_hit}.heard" 2>/dev/null)" = heard ]; then
					_found=1
					break
				fi
			done
			;;
		individual)
			_page=tests
			;;
		repeat)
			_cur=$(cat "$LOGROOT/audio.current" 2>/dev/null || echo dac)
			log "REPEAT CURRENT TEST $_cur"
			run_one_audio_test "$_cur"
			;;
		save)
			save_audio_results
			;;
		stop)
			log "STOP audio full diagnostic"
			;;
		dac|mixer|left|right|mod9|bal0|bal30|fad0|fad30)
			run_one_audio_test "$_hit"
			if [ "$(cat "$LOGROOT/audio-route-${_hit}.heard" 2>/dev/null)" = heard ]; then
				_found=1
			fi
			;;
		disabled)
			log "AUDIO DISABLED routes: 0x43 shutdown; raw 0x46/0x4D without ioctl 9 path; individual speaker ioctls 10-13 unverified; LINEOUT absent; I2S LCD conflict; MCU 0x84 unsent; PE2 observe-only; A5 undriven; gain experiment disabled; FM 0099 NOT HEARD stands"
			screen "DISABLED ROUTES
0x43 IS SHUTDOWN
SPEAKER IOCTL 10-13 UNVERIFIED
NO LINEOUT ON THIS SOC
MCU 0x84 AND PE2 STAY OFF
GAIN STAYS AT 20
FM 0099 NOT HEARD STANDS
TAP TO RETURN"
			if [ "${ZCD_HOST_TEST:-0}" != 1 ]; then
				read_touch_xy >/dev/null || true
			fi
			;;
		back|home|"")
			if [ "$_page" = tests ]; then
				_page=home
				continue
			fi
			log "BACK audio full diagnostic found=$_found"
			return 0
			;;
		esac
		if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ] && [ -z "${ZCD_ROUTE_SCRIPT:-}" ]; then
			return 0
		fi
	done
}

rx_count() {
	# Count checksum-valid dispatch lines only. Timestamped, unknown-time and
	# legacy logs are accepted. Bad-checksum lines are not.
	if [ ! -f "$LOGROOT/mcu-svc.log" ]; then
		echo 0
		return 0
	fi
	grep -Ec '^MCU RX (time=(unknown|[0-9-]+ [0-9:]+) )?cmd=0x[[:xdigit:]]{2}([[:space:]]|$)' \
		"$LOGROOT/mcu-svc.log" || [ "$?" = 1 ]
}

rx_mark() {
	_rx_pid=$(cat "$LOGROOT/mcu-svc.pid") || return 1
	_rx_start=$(wc -c < "$LOGROOT/mcu-svc-rx.bin") || return 1
	_rx_count=$(rx_count) || return 1
	log "UART2 $1 start_bytes=$_rx_start frames=$_rx_count"
}

rx_check() {
	_rx_end=$(wc -c < "$LOGROOT/mcu-svc-rx.bin") || return 1
	_rx_now=$(rx_count) || return 1
	log "UART2 $1 end_bytes=$_rx_end frames=$_rx_now"
	if ! kill -0 "$_rx_pid" 2>/dev/null || [ "$_rx_end" -le "$_rx_start" ] ||
	   [ "$_rx_now" -le "$_rx_count" ]; then
		log "UART2 $1 missing fresh checksum-valid MCU evidence"
		return 1
	fi
}

bt_window() {
	_label=$1
	_prompt=$2
	_secs=$3
	_listen=$4
	log "BT WINDOW $_label"
	screen "$_prompt"
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		log "bt window host-test $_label"
		return 0
	fi
	if [ -z "$_listen" ]; then
		log "bt listen helper missing"
		return 1
	fi
	if [ -f /proc/tty/driver/serial ]; then
		echo "serial_before $_label" >> "$LOG"
		cat /proc/tty/driver/serial >> "$LOG"
	fi
	_p1=
	_p2=
	_bt_rc=0
	start_mcu_service && rx_mark "$_label" || return 1
	log "BT WINDOW $_label UART2 owned by MCU service at 460800"
	if [ -c /dev/ttyS1 ]; then
		"$_listen" --listen /dev/ttyS1 --baud 460800 --seconds "$_secs" \
			--raw "$LOGROOT/bt-${_label}-ttyS1-460800.bin" \
			--stamp "$LOGROOT/bt-${_label}-ttyS1-460800.stamp" \
			--label "$_label-ttyS1-460800" >> "$LOG" 2>&1 &
		_p1=$!
	else
		log "ttyS1 missing"
		sleep "$_secs"
	fi
	if [ -n "$_p1" ]; then
		wait "$_p1" || _bt_rc=1
	fi
	rx_check "$_label" || _bt_rc=1
	if [ "$_bt_rc" != 0 ]; then
		log "BT WINDOW $_label capture failed"
		return 1
	fi
	if [ -f /proc/tty/driver/serial ]; then
		echo "serial_after $_label" >> "$LOG"
		cat /proc/tty/driver/serial >> "$LOG"
	fi
}

bt_last_aux() {
	_ack=$(grep '^ack i2c 0x44 cmd ' "$LOG" 2>/dev/null | awk '{ line[NR]=$0 } END { start=NR-4; if (start<1) start=1; for (i=start; i<=NR; i++) print line[i] }')
	if [ -z "$_ack" ]; then
		log "AUX last-ack none"
		return 0
	fi
	log "AUX last-ack begin"
	printf '%s\n' "$_ack" >> "$LOG"
	log "AUX last-ack end"
	if printf '%s\n' "$_ack" | grep -q 'cmd 0x3f' &&
	   printf '%s\n' "$_ack" | grep -q 'cmd 0x9f' &&
	   printf '%s\n' "$_ack" | grep -q 'cmd 0xbf' &&
	   printf '%s\n' "$_ack" | grep -q 'cmd 0xdf' &&
	   printf '%s\n' "$_ack" | grep -q 'cmd 0xff'; then
		log "AUX intended-state MUTE speakers-max"
	else
		log "AUX intended-state UNKNOWN"
	fi
}

bt_aux_helper() {
	_aux=$(helper_path zcd-aux.bin)
	[ -n "$_aux" ] || _aux=$(helper_path zcd-aux)
	echo "$_aux"
}

bt_route_live_ok() {
	[ "${ZCD_BT_SPEAKER_EXECUTE:-0}" = 1 ] && [ "${ZCD_AUX_EXECUTE:-0}" = 1 ]
}

bt_prepare_route() {
	_aux=$(bt_aux_helper)
	log "BT ROUTE prepare factory source 0x50; execute gated"
	log "BT ROUTE factory switch-in writes source 0x50 after reverse software 1"
	log "BT ROUTE desktop 0x8408 then ioctl 9; saved flag 0 writes 0x54"
	log "BT ROUTE plan-bt-factory restores speakers and ordinary volume 20"
	if [ -z "$_aux" ]; then
		if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
			log "BT ROUTE host-test zcd-aux missing; dry-run skipped"
			log "BT ROUTE live restore remains gated until named approval"
			return 0
		fi
		log "BT ROUTE zcd-aux missing"
		return 1
	fi
	"$_aux" plan-bt-factory --vol 20 >> "$LOG" 2>&1 || return 1
	log "BT ROUTE dry-run complete; no I2C bytes sent"
	log "BT ROUTE live restore remains gated until named approval"
	return 0
}

bt_ask() {
	_ask_mode=$1
	_ask_step=$2
	_ask_host=$3
	_fb=$(fb_helper)
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		echo "$_ask_host"
		return 0
	fi
	if fb_ready; then
		fb_draw "--$_ask_mode" "$_ask_step" || true
	else
		screen "$_ask_step
1 first
2 second
3 third
4 STOP"
	fi
	while true; do
		_xy=$(read_touch_xy)
		if [ -z "$_xy" ]; then
			if [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
				log "DISPATCH SCRIPT EMPTY during $_ask_mode"
				echo stop
				return 0
			fi
			continue
		fi
		set -- $_xy
		_hit=
		if [ -n "$_fb" ]; then
			_hit=$("$_fb" --hit-"$_ask_mode" "$1" "$2" 2>>"$ERRDST" || true)
		fi
		case "$_hit" in
		connected|retry|skip|stop|playing|heard|notheard|repeat|speaker|observe)
			log "tap $_ask_mode x=$1 y=$2 hit=$_hit step=$_ask_step"
			echo "$_hit"
			return 0
			;;
		esac
		if [ -z "$_fb" ]; then
			case "$_xy" in
			1) echo "$_ask_host"; return 0 ;;
			4) echo stop; return 0 ;;
			esac
		fi
		log "tap $_ask_mode x=$1 y=$2 missed button"
	done
}

bt_pe2_observe() {
	_func=$(helper_path zcd-audio-func.sh)
	if [ -n "$_func" ]; then
		ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" snapshot bt-speaker >> "$LOG" 2>&1 || \
			log "PE2 bt-speaker snapshot failed; PE2 left unchanged"
	else
		log "PE2 observe-only helper missing; PE2 left unchanged"
	fi
}

bt_restore_safe() {
	_aux=$(bt_aux_helper)
	log "BT SPEAKER restore safe mute begin"
	if [ -z "$_aux" ]; then
		log "BT SPEAKER restore helper missing"
		return 1
	fi
	if bt_route_live_ok && [ "${BT_ROUTE_APPLIED:-0}" = 1 ]; then
		ZCD_AUX_EXECUTE=1 "$_aux" plan-mute --execute >> "$LOG" 2>&1 || {
			log "BT SPEAKER restore mute execute failed"
			return 1
		}
		log "BT SPEAKER live mute restored"
	else
		"$_aux" plan-mute >> "$LOG" 2>&1 || return 1
		log "SIMULATION ONLY — AUDIO ROUTE NOT APPLIED"
		log "BT SPEAKER mute restore dry-run; no I2C bytes sent"
	fi
	BT_ROUTE_APPLIED=0
	return 0
}

bt_apply_stage() {
	_stage=$1
	_plan=$2
	_aux=$(bt_aux_helper)
	log "BT SPEAKER stage $_stage plan $_plan"
	if [ -z "$_aux" ]; then
		log "BT SPEAKER zcd-aux missing"
		return 1
	fi
	"$_aux" plan-mute >> "$LOG" 2>&1 || return 1
	"$_aux" "$_plan" --vol 20 >> "$LOG" 2>&1 || return 1
	if bt_route_live_ok; then
		# A partial mute also requires cleanup by the caller.
		BT_ROUTE_APPLIED=1
		mcu_tx_cmd 83 || {
			log "BT SPEAKER protective MCU mute failed"
			return 1
		}
		ZCD_AUX_EXECUTE=1 "$_aux" plan-mute --execute >> "$LOG" 2>&1 || {
			log "BT SPEAKER protective mute failed"
			return 1
		}
		if ! ZCD_AUX_EXECUTE=1 "$_aux" "$_plan" --vol 20 --execute >> "$LOG" 2>&1; then
			log "BT SPEAKER live restore failed; rolling back mute"
			return 1
		fi
		log "BT SPEAKER live route applied stage=$_stage"
		log "BT SPEAKER classification LIVE AUX ROUTE"
	else
		log "SIMULATION ONLY — AUDIO ROUTE NOT APPLIED"
		log "BT SPEAKER classification SIMULATION; not a live speaker test"
	fi
	return 0
}

bt_speaker_cleanup() {
	_cleanup_rc=0
	if [ "${ZCD_LIVE_STAGE:-0}" = 1 ]; then
		mcu_tx_cmd 83 || {
			log "BT SPEAKER protective MCU mute failed"
			_cleanup_rc=1
		}
	fi
	if ! bt_restore_safe; then
		log "BT SPEAKER cleanup failed"
		_cleanup_rc=1
	fi
	live_stage_end bt-speaker
	trap - INT TERM
	return "$_cleanup_rc"
}

bt_save_answer() {
	_stage=$1
	_ans=$2
	echo "$_stage $_ans" >> "$LOGROOT/bluetooth-speaker-answers.txt" 2>/dev/null || true
	log "BT SPEAKER ANSWER stage=$_stage result=$_ans"
}

bt_listen_answer() {
	_listen_label=$1
	_listen_prompt=$2
	_listen_host=$3
	while true; do
		if [ "${ZCD_HOST_TEST:-0}" != 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
			screen "$_listen_label
25 SECONDS"
			sleep 25
		else
			log "BT SPEAKER listen host-test $_listen_label 25s"
		fi
		_listen_ans=$(bt_ask btheard "$_listen_prompt" "$_listen_host")
		if [ "$_listen_ans" = repeat ]; then
			log "BT SPEAKER REPEAT listen $_listen_label"
			continue
		fi
		echo "$_listen_ans"
		return 0
	done
}

bt_win() {
	_win_stage=$1
	echo "winner=$_win_stage" > "$LOGROOT/bluetooth-speaker-winner.txt" 2>/dev/null || true
	log "BT SPEAKER winning configuration preserved stage=$_win_stage"
}

run_bt_speaker() {
	log "MENU BLUETOOTH SPEAKER TEST START"
	live_stage_begin "BLUETOOTH SPEAKER TEST"
	screen "BLUETOOTH SPEAKER TEST
Factory source 0x50
Speaker restore prepared
LIVE routing on hardware package"
	BT_ROUTE_APPLIED=0
	trap 'bt_speaker_cleanup' INT TERM
	: > "$LOGROOT/bluetooth-speaker-answers.txt" 2>/dev/null || true
	_bt_diag=PASS
	_live=0
	_factory_ans=none
	_raw_ans=none
	_mcu_factory_ans=none
	_mcu_raw_ans=none
	_winner=none
	bt_route_live_ok && _live=1
	if [ "$_live" = 0 ]; then
		log "SIMULATION ONLY — AUDIO ROUTE NOT APPLIED"
		screen "SIMULATION ONLY
AUDIO ROUTE NOT APPLIED
MCU frames logged only"
	else
		screen "LIVE HARDWARE OPERATION
BLUETOOTH SPEAKER RESTORE
MCU 0x83/0x84 ALLOWED"
		mcu_tx_cmd 83 || {
			bt_speaker_cleanup
			record_pair bluetooth FAIL UNKNOWN LISTEN "protective MCU mute failed; no route attempted"
			return 0
		}
	fi

	log "STEP 1 INITIAL STATE"
	bt_last_aux
	bt_pe2_observe
	_reverse=$(helper_path zcd-reverse-watch.sh)
	if [ -n "$_reverse" ]; then
		log "PE11 reverse observe-only before Bluetooth speaker test"
		if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
			ZCD_HOST_TEST=1 /bin/sh "$_reverse" >> "$LOG" 2>&1 || true
		else
			/bin/sh "$_reverse" >> "$LOG" 2>&1 || log "PE11 watch failed"
		fi
	fi
	_func=$(helper_path zcd-audio-func.sh)
	if [ -n "$_func" ]; then
		ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" snapshot bt-initial >> "$LOG" 2>&1 || true
	fi

	log "STEP 2 CONNECT PHONE"
	_listen=$(helper_path zcd-uart-listen)
	while true; do
		bt_window connect "CONNECT YOUR PHONE TO CAR-KIT
Listen-only UART" 30 "$_listen" || _bt_diag=FAIL
		_conn=$(bt_ask connect "CONNECT YOUR PHONE TO CAR-KIT" connected)
		log "BT SPEAKER CONNECT user=$_conn mcu=observe-only"
		if [ "$_conn" = retry ]; then
			continue
		fi
		if [ "$_conn" = stop ]; then
			bt_save_answer connect stop
			bt_speaker_cleanup
			record_pair bluetooth "$_bt_diag" UNKNOWN LISTEN "speaker test STOP; restore attempted; simulation or live recorded separately"
			return 0
		fi
		break
	done
	bt_save_answer connect "$_conn"
	if [ "$_conn" != connected ]; then
		bt_speaker_cleanup
		record_pair bluetooth "$_bt_diag" UNKNOWN LISTEN "connection unconfirmed; no route attempted"
		return 0
	fi
	bt_classify_mcu

	log "STEP 3 PLAY MUSIC"
	while true; do
		_play=$(bt_ask playask "START MUSIC ON YOUR PHONE" playing)
		log "BT SPEAKER PLAY user=$_play mcu=observe-only"
		if [ "$_play" = retry ]; then
			bt_window play "START MUSIC ON YOUR PHONE
Listen-only UART" 25 "$_listen" || true
			continue
		fi
		if [ "$_play" = stop ]; then
			bt_save_answer play stop
			bt_speaker_cleanup
			record_pair bluetooth "$_bt_diag" UNKNOWN LISTEN "speaker test STOP during play; restore attempted"
			return 0
		fi
		break
	done
	bt_save_answer play "$_play"
	if [ "$_play" != playing ]; then
		bt_speaker_cleanup
		record_pair bluetooth "$_bt_diag" UNKNOWN LISTEN "playback unconfirmed; no route attempted"
		return 0
	fi
	bt_window play "START MUSIC ON YOUR PHONE
Listen-only UART
PLAY tap is not cabin proof" 25 "$_listen" || _bt_diag=FAIL
	bt_classify_mcu

	log "STEP 4 STAGE 1 FACTORY BLUETOOTH RESTORE ENDING 0x54"
	if [ "$_live" = 0 ]; then
		screen "SIMULATION ONLY
AUDIO ROUTE NOT APPLIED"
	else
		screen "LIVE STAGE 1
FACTORY RESTORE ENDING 0x54"
	fi
	if ! bt_apply_stage factory plan-bt-factory; then
		bt_speaker_cleanup
		record_pair bluetooth FAIL UNKNOWN LISTEN "factory setup failed; hearing unknown"
		return 0
	fi
	_ans=$(bt_listen_answer factory "DO YOU HEAR MUSIC THROUGH THE CAR SPEAKERS?" notheard)
	_factory_ans=$_ans
	bt_save_answer factory "$_ans"
	if [ "$_live" = 0 ]; then
		log "BT SPEAKER HEARING $_ans classification=SIMULATION cabin=$_ans"
	else
		log "BT SPEAKER HEARING $_ans classification=LIVE-AUX cabin=$_ans"
	fi
	if [ "$_ans" = heard ]; then
		_winner=factory
		bt_win factory
	fi

	log "STEP 5 STAGE 2 ALTERNATE RESTORE ENDING 0x50"
	if [ "$_ans" = notheard ]; then
		if ! bt_apply_stage raw plan-bt-raw; then
			bt_speaker_cleanup
			record_pair bluetooth FAIL UNKNOWN LISTEN "raw setup failed; factory $_factory_ans"
			return 0
		fi
		_ans=$(bt_listen_answer raw "RAW SOURCE 0x50 WITHOUT MODIFIER" skip)
		_raw_ans=$_ans
		bt_save_answer raw "$_ans"
		if [ "$_ans" = heard ]; then
			_winner=raw
			bt_win raw
		fi
	fi

	log "STEP 6 STAGE 3 FACTORY ROUTE WITH MCU 0x84"
	if [ "$_ans" = notheard ]; then
		if ! bt_apply_stage factory-mcu plan-bt-factory; then
			bt_speaker_cleanup
			record_pair bluetooth FAIL UNKNOWN LISTEN "factory MCU setup failed; factory $_factory_ans; raw $_raw_ans"
			return 0
		fi
		if ! mcu_tx_cmd 84; then
			bt_speaker_cleanup
			record_pair bluetooth FAIL UNKNOWN LISTEN "MCU unmute failed after factory restore"
			return 0
		fi
		_ans=$(bt_listen_answer factory-mcu "FACTORY ROUTE WITH MCU UNMUTE" skip)
		_mcu_factory_ans=$_ans
		bt_save_answer factory-mcu "$_ans"
		if [ "$_ans" = heard ]; then
			_winner=factory-mcu
			bt_win factory-mcu
		fi
	fi

	log "STEP 7 STAGE 4 ALTERNATE ROUTE WITH MCU 0x84"
	if [ "$_ans" = notheard ]; then
		if ! bt_apply_stage raw-mcu plan-bt-raw; then
			bt_speaker_cleanup
			record_pair bluetooth FAIL UNKNOWN LISTEN "raw MCU setup failed; prior answers preserved"
			return 0
		fi
		if ! mcu_tx_cmd 84; then
			bt_speaker_cleanup
			record_pair bluetooth FAIL UNKNOWN LISTEN "MCU unmute failed after alternate restore"
			return 0
		fi
		_ans=$(bt_listen_answer raw-mcu "ALTERNATE ROUTE WITH MCU UNMUTE" skip)
		_mcu_raw_ans=$_ans
		bt_save_answer raw-mcu "$_ans"
		if [ "$_ans" = heard ]; then
			_winner=raw-mcu
			bt_win raw-mcu
		fi
	fi

	log "STEP 8 RESTORE AND SAVE"
	bt_speaker_cleanup || _bt_diag=FAIL
	log "PE2 stage DISABLED observe-only"
	log "PE11 observe-only; not driven"
	log "A5 undriven"
	log "no Bluetooth UART bytes transmitted"
	if [ "$_live" = 0 ]; then
		record_pair bluetooth "$_bt_diag" UNKNOWN LISTEN "SIMULATION ONLY; AUDIO ROUTE NOT APPLIED; factory $_factory_ans; raw $_raw_ans; factory-mcu $_mcu_factory_ans; raw-mcu $_mcu_raw_ans; winner $_winner; cabin $_ans; not a live speaker test"
	elif [ "$_ans" = heard ]; then
		record_pair bluetooth "$_bt_diag" PASS LISTEN "LIVE AUX ROUTE applied; MCU 0x84 used if needed; factory $_factory_ans; raw $_raw_ans; factory-mcu $_mcu_factory_ans; raw-mcu $_mcu_raw_ans; winner $_winner; cabin HEARD"
	else
		record_pair bluetooth "$_bt_diag" FAIL LISTEN "LIVE AUX ROUTE applied; MCU 0x84 used if needed; factory $_factory_ans; raw $_raw_ans; factory-mcu $_mcu_factory_ans; raw-mcu $_mcu_raw_ans; winner $_winner; cabin $_ans"
	fi
	if [ "$_bt_diag" = FAIL ]; then
		log "STEP FAIL bt-speaker"
	else
		log "STEP OK bt-speaker"
	fi
}

run_bt_entry() {
	_choice=$(bt_ask btchoice "BLUETOOTH" speaker)
	if [ "$_choice" = observe ]; then
		run_bt
	else
		run_bt_speaker
	fi
}

bt_classify_mcu() {
	log "MCU classify begin"
	grep 'cmd=0x14' "$LOG" 2>/dev/null | awk '{ pair=$(NF-1) " " $NF; c[pair]++ } END { for (p in c) print c[p], p }' >> "$LOG" || true
	_n15=$(grep -c 'cmd=0x15' "$LOG" 2>/dev/null || true)
	log "MCU 0x15 count=${_n15:-0} payload redacted"
	log "MCU classify end"
}

run_bt() {
	log "MENU BLUETOOTH START"
	screen "BLUETOOTH 0101
Listen-only UART
Aux restore gated
MCU 0x83/0x84 unsent"
	ls /sys/class/bluetooth >> "$LOG" 2>/dev/null || log "no bluetooth class"
	_map=$(helper_path zcd-uart-map)
	if [ -n "$_map" ]; then
		if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
			"$_map" --host-test --dts "$BOOTMNT/uart.dts" --dmesg "$BOOTMNT/uart-dmesg.txt" >> "$LOG" 2>&1 || log "uart map host failed"
		else
			"$_map" >> "$LOG" 2>&1 || log "uart map failed"
		fi
	fi
	_reverse=$(helper_path zcd-reverse-watch.sh)
	if [ -n "$_reverse" ]; then
		log "PE11 reverse observe-only before Bluetooth"
		if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
			ZCD_HOST_TEST=1 /bin/sh "$_reverse" >> "$LOG" 2>&1 || true
		else
			/bin/sh "$_reverse" >> "$LOG" 2>&1 || log "PE11 watch failed"
		fi
	else
		log "PE11 reverse watch missing"
	fi
	bt_last_aux
	_listen=$(helper_path zcd-uart-listen)
	_bt_diag=PASS
	if [ -z "$_listen" ] && [ "${ZCD_HOST_TEST:-0}" != 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		log "zcd-uart-listen missing"
		_bt_diag=FAIL
	fi
	bt_window search "SEARCH CAR-KIT
FROM YOUR PHONE
Listen-only UART" 30 "$_listen" || _bt_diag=FAIL
	bt_window connect "CONNECT CAR-KIT
FROM YOUR PHONE
Listen-only UART" 30 "$_listen" || _bt_diag=FAIL
	bt_classify_mcu
	bt_prepare_route || _bt_diag=FAIL
	while true; do
		bt_window play "START PHONE MUSIC
THEN WAIT
Listen-only UART
PLAY tap is not cabin proof" 45 "$_listen" || _bt_diag=FAIL
		_ans=$(ask_heard "BLUETOOTH MUSIC")
		if [ "$_ans" = repeat ]; then
			log "BT REPEAT music listen"
			continue
		fi
		break
	done
	log "BT HEARING $_ans restore=gated cabin=$_ans"
	bt_window pause "PAUSE PHONE MUSIC
Listen-only UART" 20 "$_listen" || _bt_diag=FAIL
	bt_window disconnect "DISCONNECT BLUETOOTH
Listen-only UART" 20 "$_listen" || _bt_diag=FAIL
	bt_classify_mcu
	log "MCU observe screen does not transmit; speaker test is the live MCU path"
	log "PE2 stage DISABLED observe-only"
	log "FACTORY Bluetooth audio uses AuxDevice source 0x50 after CAR-KIT play"
	log "FACTORY Bluetooth volume UART command remains unrecovered"
	log "Bluetooth discovery transmit is UNSUPPORTED"
	log "no Bluetooth UART bytes transmitted"
	log "protective mute remains; Bluetooth restore was not executed"
	if [ "$_ans" = heard ]; then
		record_pair bluetooth "$_bt_diag" UNKNOWN LISTEN "0101 observe; restore gated; cabin HEARD; processor unrestored"
	elif [ "$_ans" = notheard ]; then
		record_pair bluetooth "$_bt_diag" UNKNOWN LISTEN "0101 observe; restore gated; cabin NOT HEARD; not a Bluetooth hardware verdict"
	else
		record_pair bluetooth "$_bt_diag" UNKNOWN LISTEN "0101 observe; restore gated; cabin $_ans"
	fi
	if [ "$_bt_diag" = FAIL ]; then
		log "STEP FAIL bt"
	else
		log "STEP OK bt"
	fi
}

run_mcu() {
	log "MENU MCU UART START"
	screen "MCU SERVICE
UART2 ttyS2
460800 verified
Clock frames
TX only in AUDIO FM BT
No firmware update"
	_map=$(helper_path zcd-uart-map)
	if [ -n "$_map" ]; then
		if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
			"$_map" --host-test --dts "$BOOTMNT/uart.dts" --dmesg "$BOOTMNT/uart-dmesg.txt" >> "$LOG" 2>&1 || log "uart map host failed"
		else
			"$_map" >> "$LOG" 2>&1 || log "uart map failed"
		fi
	fi
	_svc=$(helper_path zcd-mcu-svc)
	_mcu_diag=PASS
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		start_mcu_service || _mcu_diag=FAIL
		log "MCU SERVICE host-test UART2 460800"
		if [ -f "$BOOTMNT/uart2-sample.bin" ] && [ -n "$_svc" ]; then
			"$_svc" --file "$BOOTMNT/uart2-sample.bin" --dir "$LOGROOT" >> "$LOG" 2>&1 || {
				log "MCU service sample parse failed"
				_mcu_diag=FAIL
			}
		fi
	else
		start_mcu_service || {
			log "MCU service start failed"
			_mcu_diag=FAIL
		}
		log "MCU SERVICE live UART2 460800 snapshot 10 seconds"
		rx_mark mcu || _mcu_diag=FAIL
		sleep 10
		if [ "$_mcu_diag" != FAIL ]; then
			rx_check mcu || _mcu_diag=FAIL
		fi
	fi
	_parse=$(helper_path zcd-mcu-parse)
	if [ -n "$_parse" ]; then
		if [ -f "$LOGROOT/mcu-svc-rx.bin" ]; then
			"$_parse" "$LOGROOT/mcu-svc-rx.bin" >> "$LOG" 2>&1 || true
		elif [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
			log "mcu parse host-test 55AA clock"
		fi
	fi
	log "FACTORY recovered MCU frames reserved for AUDIO FM BT stages: 55 AA 01 83 00 7C and 55 AA 01 84 00 7B"
	log "FACTORY recovered host ack stays unsent: 55 AA 01 0F 00 F0"
	log "FACTORY recovered name frame stays unsent: 55 AA 07 95 43 41 52 2D 4B 49 54 79"
	log "no MCU UART bytes transmitted"
	record_pair mcu "$_mcu_diag" UNKNOWN SERVICE "UART2 460800 persistent receive; this screen does not transmit"
	if [ "$_mcu_diag" = FAIL ]; then
		log "STEP FAIL mcu"
	else
		log "STEP OK mcu"
	fi
}

apply_controls_vol() {
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		log "COMMAND host-test aux plan-vol --vol $1"
		log "COMMAND host-test codec Headphone Playback Volume $1"
		return 0
	fi
	ZCD_LOGROOT="$LOGROOT" /bin/sh "$_controls_func" apply >> "$LOG" 2>&1
}

run_controls() {
	log "MENU CONTROLS START"
	screen "VOLUME AND MUTE
Clockwise increases
Counterclockwise decreases
Touch MUTE or UNMUTE
Volume starts 20 unmuted
STOP ends watch"
	: > "$LOGROOT/controls-watch.log" 2>/dev/null || true
	_controls_hw=UNKNOWN
	_cvol=20
	write_audio_vol 20 >/dev/null
	echo 0 > "$LOGROOT/audio.mute"
	start_mcu_service || true
	_controls_func=$(helper_path zcd-audio-func.sh)
	_controls_diag=PASS
	log "CONTROLS UI VOLUME start 20"
	log "CONTROLS default unmuted at conservative volume 20"
	log "CONTROLS knob invert enabled; physical clockwise increases volume"
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		log "gpio host-test"
		_watch=$(helper_path zcd-input-watch)
		if [ -n "$_watch" ]; then
			"$_watch" --host-test --vol-start 20 --vol-max 30 --vol-file "$LOGROOT/audio.vol" \
				--invert-knob --mute-file "$LOGROOT/audio.mute" >> "$LOGROOT/controls-watch.log" 2>&1 || true
		else
			log "input-watch host-test REL_WHEEL=0 keys=0"
			echo "CONTROLS UI VOLUME start 20 unmuted invert=1" >> "$LOGROOT/controls-watch.log"
			echo "KNOB host-test REL_WHEEL value=1 dir=ccw vol=19" >> "$LOGROOT/controls-watch.log"
			echo "KNOB host-test REL_WHEEL value=-1 dir=cw vol=20" >> "$LOGROOT/controls-watch.log"
			echo "TOUCH host-test code=330 value=1" >> "$LOGROOT/controls-watch.log"
			echo "CONTROLS SUMMARY knob_cw=1 knob_ccw=1 touch=1 panel=0" >> "$LOGROOT/controls-watch.log"
		fi
		cat "$LOGROOT/controls-watch.log" >> "$LOG" 2>/dev/null || true
		_cvol=$(cat "$LOGROOT/audio.vol" 2>/dev/null || echo 20)
		log "CONTROLS UI VOLUME $_cvol"
		log "PHYSICAL controls UNKNOWN host-test"
	else
		log "COMMAND controls devmem PA PE PF"
		echo "REGISTER PA_DAT=$(devmem 0x01C20810 32)" >> "$LOG"
		echo "REGISTER PE_DAT=$(devmem 0x01C208A0 32)" >> "$LOG"
		echo "REGISTER PF_DAT=$(devmem 0x01C208C4 32)" >> "$LOG"
		ls /dev/input >> "$LOG" 2>/dev/null || true
		_watch=$(helper_path zcd-input-watch)
		if [ -z "$_watch" ]; then
			log "zcd-input-watch missing"
			record_pair controls FAIL UNKNOWN OBSERVE "input-watch missing"
			log "STEP OK controls"
			return 1
		fi
		if [ -z "$_controls_func" ] || ! apply_controls_vol 20; then
			record_pair controls FAIL UNKNOWN FUNCTIONAL "initial volume setup failed"
			log "STEP FAIL controls"
			return 1
		fi
		"$_watch" --seconds 32 --vol-start 20 --vol-max 30 --vol-file "$LOGROOT/audio.vol" \
			--invert-knob --mute-file "$LOGROOT/audio.mute" \
			>> "$LOGROOT/controls-watch.log" 2>&1 &
		_wpid=$!
		_fb=$(fb_helper)
		_lastvol=20
		_lastmute=0
		while kill -0 "$_wpid" 2>/dev/null; do
			_cvol=$(cat "$LOGROOT/audio.vol" 2>/dev/null || echo 20)
			_mute=$(cat "$LOGROOT/audio.mute" 2>/dev/null || echo 0)
			if [ "$_cvol" != "$_lastvol" ] || [ "$_mute" != "$_lastmute" ]; then
				if ! apply_controls_vol "$_cvol"; then
					_controls_diag=FAIL
					kill "$_wpid" 2>/dev/null || true
					break
				fi
				_lastvol=$_cvol
				_lastmute=$_mute
			fi
			if fb_ready; then
				if [ "$_mute" = 1 ] || [ "$_cvol" = 0 ]; then
					fb_draw --volume-live "MUTED" "$_cvol" || true
				else
					fb_draw --volume-live "UNMUTED" "$_cvol" || true
				fi
			else
				screen "CONTROLS VOLUME
UI VOLUME $_cvol
STATUS $_mute
START 20 UNMUTED"
			fi
			_touch=$(helper_path zcd-touch-choice)
			if [ -n "$_touch" ] && [ -n "$_fb" ]; then
				_xy=$("$_touch" --xy --wait-ms 400 2>>"$ERRDST" || true)
				if [ -n "$_xy" ]; then
					set -- $_xy
					_controls_touch_hit=$("$_fb" --hit-volume-live "$1" "$2" 2>>"$ERRDST" || true)
					if [ "$_controls_touch_hit" = mute ]; then
						log "CONTROLS touch MUTE"
						echo 1 > "$LOGROOT/audio.mute"
					elif [ "$_controls_touch_hit" = unmute ]; then
						log "CONTROLS touch UNMUTE"
						echo 0 > "$LOGROOT/audio.mute"
					elif [ "$_controls_touch_hit" = stop ] || [ "$_controls_touch_hit" = home ]; then
						log "STOP controls during run"
						kill "$_wpid" 2>/dev/null || true
						break
					fi
				fi
			else
				sleep 1
			fi
		done
		wait "$_wpid" 2>/dev/null || true
		ZCD_LOGROOT="$LOGROOT" /bin/sh "$_controls_func" stop >> "$LOG" 2>&1 || _controls_diag=FAIL
		if [ "$_controls_diag" = FAIL ]; then
			record_pair controls FAIL UNKNOWN FUNCTIONAL "volume update or shutdown failed"
			log "STEP FAIL controls"
			return 1
		fi
		cat "$LOGROOT/controls-watch.log" >> "$LOG" 2>/dev/null || true
		_cvol=$(cat "$LOGROOT/audio.vol" 2>/dev/null || echo 20)
		log "CONTROLS UI VOLUME $_cvol"
		_knob_cw=0
		_knob_ccw=0
		_touch_n=0
		_panel_n=0
		if grep -q 'dir=cw' "$LOGROOT/controls-watch.log" 2>/dev/null; then
			_knob_cw=1
			log "CONTROLS knob clockwise seen"
		else
			log "CONTROLS knob clockwise not seen"
		fi
		if grep -q 'dir=ccw' "$LOGROOT/controls-watch.log" 2>/dev/null; then
			_knob_ccw=1
			log "CONTROLS knob counterclockwise seen"
		else
			log "CONTROLS knob counterclockwise not seen"
		fi
		if grep -q '^TOUCH ' "$LOGROOT/controls-watch.log" 2>/dev/null; then
			_touch_n=1
			log "CONTROLS touchscreen events recorded separately"
		else
			log "CONTROLS no touchscreen event in this watch"
		fi
		if grep -q '^PANEL ' "$LOGROOT/controls-watch.log" 2>/dev/null; then
			_panel_n=1
			log "CONTROLS panel-key events recorded; mapping still under investigation"
		else
			log "CONTROLS no panel-key event; A3 KEY function unverified"
		fi
		if [ "$_knob_cw" = 1 ] && [ "$_knob_ccw" = 1 ]; then
			_controls_hw=PASS
			log "PHYSICAL knob PASS both directions"
		elif [ "$_knob_cw" = 1 ] || [ "$_knob_ccw" = 1 ]; then
			_controls_hw=UNKNOWN
			log "PHYSICAL knob UNKNOWN one direction only"
		else
			_controls_hw=UNKNOWN
			log "PHYSICAL knob UNKNOWN no knob event"
		fi
		if [ "$_panel_n" = 1 ]; then
			log "PHYSICAL panel UNKNOWN mapping unverified"
		else
			log "PHYSICAL panel UNKNOWN no panel-key event"
		fi
		if [ "$_touch_n" = 1 ]; then
			log "PHYSICAL touch events seen during controls; touchscreen result stays on TOUCH"
		fi
		log "PHYSICAL controls not marked working from a single event class"
	fi
	record_pair controls PASS "$_controls_hw" FUNCTIONAL "knob invert; clockwise increases; unmuted default 20; touch mute"
	log "STEP OK controls"
}

run_touch() {
	log "MENU TOUCH START"
	screen "TOUCHSCREEN
Touch the glass
Coordinates stay on screen
STOP ends watch"
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		log "touch host-test raw_x=2048 raw_y=1024 x=400 y=120"
		screen "TOUCHSCREEN
raw_x=2048 raw_y=1024
x=400 y=120"
	elif [ -e /dev/input/event1 ]; then
		_touch=$(helper_path zcd-touch-choice)
		if [ -n "$_touch" ]; then
			_coords=$("$_touch" --coords --rows 11 2>>"$ERRDST" || true)
			log "touch sample $_coords"
			screen "TOUCHSCREEN
$_coords
Touch recorded"
		else
			log "touch helper missing"
		fi
	else
		log "touch device event1 missing"
	fi
	_touch_hw=UNKNOWN
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ] || echo "${_coords:-}" | grep -q 'x='; then
		_touch_hw=PASS
	elif [ ! -e /dev/input/event1 ]; then
		_touch_hw=FAIL
	fi
	record_pair touch PASS "$_touch_hw" OBSERVE "event1 coordinates from driver axis ranges"
	log "STEP OK touch"
}

ask_seen() {
	_seen_step=$1
	_fb=$(fb_helper)
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		log "CAMERA NOT SEEN $_seen_step host-test"
		echo notseen
		return 0
	fi
	if fb_ready; then
		fb_draw --seen "$_seen_step" || true
	else
		screen "DID YOU SEE THE PICTURE?
$_seen_step
1 SEEN
2 NOT SEEN
3 REPEAT
4 SKIP"
	fi
	while true; do
		_xy=$(read_touch_xy)
		if [ -z "$_xy" ]; then
			if [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
				log "DISPATCH SCRIPT EMPTY during seen"
				echo notseen
				return 0
			fi
			continue
		fi
		set -- $_xy
		if [ -n "$_fb" ]; then
			_hit=$("$_fb" --hit-seen "$1" "$2" 2>>"$ERRDST" || true)
		else
			_hit=
		fi
		if [ "$_hit" = seen ] || [ "$_hit" = notseen ] || [ "$_hit" = repeat ] || [ "$_hit" = skip ]; then
			log "tap seen x=$1 y=$2 hit=$_hit step=$_seen_step"
			echo "$_hit"
			return 0
		fi
		log "tap seen x=$1 y=$2 missed button"
	done
}

run_camera() {
	log "MENU CAMERA START"
	screen "REVERSE CAMERA
Independent PE11 watch
Factory TVD channel 1
Preview on screen
SEEN NOT SEEN REPEAT SKIP"
	_camera_hw=UNKNOWN
	_camera_diag=PASS
	_preview=$(helper_path zcd-camera-preview.sh)
	_reverse=$(helper_path zcd-reverse-watch.sh)
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		log "REVERSE host-test PE11 unread"
		if [ -n "$_reverse" ]; then
			ZCD_HOST_TEST=1 /bin/sh "$_reverse" >> "$LOG" 2>&1 || true
		fi
	else
		if [ -z "$_reverse" ]; then
			log "zcd-reverse-watch missing"
			_camera_diag=FAIL
		else
			/bin/sh "$_reverse" >> "$LOG" 2>&1 || {
				log "reverse watch failed"
				_camera_diag=FAIL
			}
		fi
	fi
	while true; do
		if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
			log "CAMERA host-test preview"
			if [ -n "$_preview" ]; then
				ZCD_HOST_TEST=1 /bin/sh "$_preview" >> "$LOG" 2>&1 || {
					log "camera preview host-test failed"
					_camera_diag=FAIL
				}
			fi
		else
			if [ -z "$_preview" ]; then
				log "zcd-camera-preview missing"
				record_pair camera FAIL UNKNOWN OBSERVE "preview helper missing"
				log "STEP FAIL camera"
				return 1
			fi
			/bin/sh "$_preview" >> "$LOG" 2>&1
			_preview_rc=$?
			if [ "$_preview_rc" != 0 ]; then
				log "camera preview failed rc=$_preview_rc"
				_camera_diag=FAIL
			fi
		fi
		if [ "${ZCD_CAMERA_SKIP_ASK:-0}" = 1 ]; then
			_ans=skip
			log "CAMERA SKIP preview runall"
		elif [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
			_ans=notseen
			log "CAMERA NOT SEEN host-test"
		else
			_ans=$(ask_seen "CAMERA PREVIEW")
		fi
		if [ "$_ans" = repeat ]; then
			log "CAMERA REPEAT preview"
			continue
		fi
		if [ "$_ans" = seen ]; then
			log "CAMERA SEEN preview"
			log "PHYSICAL camera PASS seen"
			_camera_hw=PASS
		elif [ "$_ans" = skip ]; then
			log "CAMERA SKIP preview"
			if prior_physical camera; then
				_camera_hw=$(cat "$LOGROOT/camera.hw")
				log "PHYSICAL camera retained $_camera_hw skip"
			else
				log "PHYSICAL camera UNKNOWN skip"
				_camera_hw=UNKNOWN
			fi
		else
			log "CAMERA NOT SEEN preview"
			log "PHYSICAL camera FAIL not-seen"
			_camera_hw=FAIL
		fi
		break
	done
	record_pair camera "$_camera_diag" "$_camera_hw" PREVIEW "TVD input 1 preview; SKIP is not a failed path"
	if [ "$_camera_diag" = FAIL ]; then
		log "STEP FAIL camera"
	else
		log "STEP OK camera"
	fi
}

run_usb() {
	log "MENU USB START"
	screen "USB
Observe devices
No AOAP switch"
	_usb=$(helper_path usb-observe)
	if [ -n "$_usb" ]; then
		/bin/sh "$_usb" >> "$LOG" 2>&1 || log "usb-observe failed"
	else
		ls /sys/bus/usb/devices >> "$LOG" 2>/dev/null || true
	fi
	record_pair usb PASS UNKNOWN OBSERVE "USB device observe"
	log "STEP OK usb"
}

run_sd() {
	log "MENU SD START"
	screen "SD SPEED AND INTEGRITY
Read-only p2 sample
12 MHz DTB is the configured limit"
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		log "mmc host-test"
		log "mmc integrity repeated reads match"
	else
		if [ -r /proc/device-tree/soc/mmc@1c0f000/max-frequency ]; then
			od -An -tx4 /proc/device-tree/soc/mmc@1c0f000/max-frequency >> "$LOG"
		fi
		dd if=/dev/mmcblk0p2 of=/dev/null bs=65536 count=16 iflag=direct >> "$LOG" 2>&1 || log "mmc read failed"
		_sum1=$(dd if=/dev/mmcblk0p2 bs=65536 count=16 iflag=direct 2>/dev/null | cksum | awk '{print $1}')
		_sum2=$(dd if=/dev/mmcblk0p2 bs=65536 count=16 iflag=direct 2>/dev/null | cksum | awk '{print $1}')
		log "mmc integrity read1=$_sum1 read2=$_sum2"
		if [ -n "$_sum1" ] && [ "$_sum1" = "$_sum2" ]; then
			log "mmc integrity repeated reads match"
		else
			log "mmc integrity FAIL repeated reads differ"
		fi
		dmesg | grep -i mmc0 >> "$LOG" 2>/dev/null || true
	fi
	_sd_hw=UNKNOWN
	if grep -q 'mmc integrity repeated reads match' "$LOG"; then
		_sd_hw=PASS
	elif grep -q 'mmc integrity FAIL' "$LOG"; then
		_sd_hw=FAIL
	fi
	record_pair sd PASS "$_sd_hw" OBSERVE "read-only throughput and integrity; 12 MHz configured limit"
	log "STEP OK sd"
}

show_menu() {
	if zcd_0103_active 2>/dev/null; then
		show_menu_0103
		return 0
	fi
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		screen "ZCD7106 MENU $REV
FM AUDIO BLUETOOTH MCU
CONTROLS TOUCH CAMERA USB
SD RUN ALL FINISH"
		return 0
	fi
	if fb_ready; then
		fb_draw --menu && return 0
	fi
	screen "ZCD7106 MENU $REV
1 FM
2 AUDIO
3 BLUETOOTH
4 MCU/UART
5 CONTROLS
6 TOUCH
7 CAMERA
8 USB
9 SD
10 RUN ALL

12 FINISH"
}

show_actions() {
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		screen "$1
1 START
2 STOP
3 REPEAT
4 BACK
5 HOME"
		return 0
	fi
	if fb_ready; then
		fb_draw --actions "$1" && return 0
	fi
	screen "$1
1 START
2 STOP
3 REPEAT
4 BACK
5 HOME"
}

run_named() {
	case "$1" in
	fm) run_fm ;;
	audio) run_audio ;;
	bt|bluetooth)
		if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
			if [ "${ZCD_BT_SPEAKER_TEST:-0}" = 1 ]; then
				run_bt_speaker
			else
				run_bt
			fi
		else
			run_bt_entry
		fi
		;;
	mcu) run_mcu ;;
	controls) run_controls ;;
	touch) run_touch ;;
	camera) run_camera ;;
	usb) run_usb ;;
	sd) run_sd ;;
	esac
}

run_test_screen() {
	_menu_name=$1
	_title=$2
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		show_actions "$_title"
		for _menu_act in ${ZCD_MENU_ACTIONS:-start back}; do
			case "$_menu_act" in
			start|1) run_named "$_menu_name"; present_result "$_menu_name" "$_title" ;;
			stop|2) log "STOP $_menu_name" ;;
			repeat|3) run_named "$_menu_name"; present_result "$_menu_name" "$_title" ;;
			back|home|4|5) log "HOME $_menu_name"; return 0 ;;
			esac
		done
		return 0
	fi
	while true; do
		show_actions "$_title"
		_choice=$(read_menu_choice actions)
		case "$_choice" in
		1|start|3|repeat)
			run_named_live "$_menu_name" "$_title"
			present_result "$_menu_name" "$_title"
			;;
		2|stop) log "STOP $_menu_name" ;;
		4|back) log "BACK $_menu_name"; return 0 ;;
		5|home|"") log "HOME $_menu_name"; return 0 ;;
		esac
	done
}

run_choice() {
	if zcd_0103_active 2>/dev/null; then
		run_choice_0103 "$1"
		return $?
	fi
	case "$1" in
	1|fm) run_test_screen fm "FM RADIO" ;;
	2|audio)
		if [ "${ZCD_AUDIO_FULL:-0}" = 1 ]; then
			run_audio_routes
		else
			run_test_screen audio "AUDIO AND VOLUME"
		fi
		;;
	3|bt) run_test_screen bt "BLUETOOTH SPEAKER TEST" ;;
	4|mcu|uart) run_test_screen mcu "MCU AND UART" ;;
	5|controls) run_test_screen controls "PHYSICAL CONTROLS" ;;
	6|touch) run_test_screen touch "TOUCHSCREEN" ;;
	7|camera) run_test_screen camera "REVERSE CAMERA" ;;
	8|usb) run_test_screen usb "USB" ;;
	9|sd) run_test_screen sd "SD SPEED" ;;
	10|all|runall) run_all ;;
	11) log "ignored spacer row" ;;
	12|finish)
		if confirm_finish; then
			return 1
		fi
		;;
	*) log "ignored choice $1" ;;
	esac
	return 0
}

confirm_finish() {
	log "FINISH requested; confirmation required"
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		if [ "${ZCD_FINISH_CONFIRM:-0}" = 1 ]; then
			log "FINISH confirmed"
			return 0
		fi
		log "FINISH cancelled"
		return 1
	fi
	_fb=$(fb_helper)
	if fb_ready; then
		fb_draw --confirm || true
	else
		screen "CONFIRM FINISH
1 CONFIRM SHUTDOWN
2 CANCEL
A single tap does not shut down"
	fi
	_choice=$(read_menu_choice confirm)
	if [ "$_choice" = 1 ] || [ "$_choice" = confirm ]; then
		log "FINISH confirmed"
		return 0
	fi
	log "FINISH cancelled"
	return 1
}

run_all() {
	log "RUN ALL independent tests"
	screen "RUN ALL
Independent observe and listen tests
FM write and guided Bluetooth stay on their screens"
	ZCD_AUDIO_SKIP_LISTEN=1 run_audio
	run_mcu
	run_controls
	run_touch
	ZCD_CAMERA_SKIP_ASK=1 run_camera
	run_usb
	run_sd
	log "RUN ALL skipped FM tuner writes"
	log "RUN ALL skipped guided Bluetooth phone session"
	log "RUN ALL skipped interactive audio listen"
	record_pair runall PASS UNKNOWN OBSERVE "independent tests only; FM, guided Bluetooth, and audio listen skipped"
	log "STEP OK runall"
	present_result runall "RUN ALL"
}

finish_menu() {
	log "MENU FINISH"
	if zcd_0103_active 2>/dev/null; then
		zcd_0103_write_report
		zcd_0103_stop_collect
	fi
	if live_package; then
		export ZCD_LIVE_STAGE=1
		export ZCD_MCU_TX=1
		mcu_tx_cmd 83 || log "FINISH protective MCU mute failed"
		unset ZCD_LIVE_STAGE
		unset ZCD_MCU_TX
	fi
	stop_mcu_service
	_fb=$(fb_helper)
	if [ "${ZCD_HOST_TEST:-0}" != 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ] && fb_ready; then
		fb_draw --text "FINISH
SAVING RESULTS
WAIT FOR SAFE TO REMOVE" || true
	fi
	sync
	mkdir -p /tmp/zcd-menu-results 2>/dev/null || true
	cp -R "$LOGROOT/." /tmp/zcd-menu-results/ 2>/dev/null || true
	if ! save_results_to_sd; then
		screen "POWER OFF THE RADIO
DO NOT REMOVE THE SD CARD"
		log "SAFE TO REMOVE withheld; SD save failed"
	fi
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		log "SAFE TO REMOVE only after RAM detach"
		return 0
	fi
	if [ "${ZCD_RAM_ROOT:-0}" = 1 ]; then
		sync
		log "RAM pid 1 will detach SD storage"
		return 0
	fi
	_finish=$(helper_path zcd-ram-finish.bin)
	if [ -z "$_finish" ]; then
		_finish=$(helper_path zcd-ram-finish)
	fi
	if [ -z "$_finish" ]; then
		screen "POWER OFF THE RADIO
DO NOT REMOVE THE SD CARD"
		return 0
	fi
	mkdir -p /ram/finish
	if ! mount -t tmpfs -o size=16M,mode=0755 tmpfs /ram/finish; then
		screen "POWER OFF THE RADIO
DO NOT REMOVE THE SD CARD"
		return 0
	fi
	cp "$_finish" /ram/finish/zcd-ram-finish
	chmod 755 /ram/finish/zcd-ram-finish
	cp -R "$LOGROOT" /ram/finish/results 2>/dev/null || true
	sync
	exec /ram/finish/zcd-ram-finish
}

read_raw_touch() {
	_touch=$(helper_path zcd-touch-choice)
	if [ -n "$_touch" ]; then
		"$_touch" --raw 2>>"$ERRDST" || true
	fi
}

next_dispatch_xy() {
	if [ -z "${ZCD_TOUCH_XY:-}" ] || [ ! -f "$ZCD_TOUCH_XY" ]; then
		return 1
	fi
	_line=$(sed -n '1p' "$ZCD_TOUCH_XY")
	[ -z "$_line" ] && return 1
	sed -n '2,$p' "$ZCD_TOUCH_XY" > "$ZCD_TOUCH_XY.next"
	mv "$ZCD_TOUCH_XY.next" "$ZCD_TOUCH_XY"
	echo "$_line"
}

calibrate_touch() {
	log "TOUCH CALIBRATION START"
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		_touch=$(helper_path zcd-touch-choice)
		if [ -n "$_touch" ]; then
			_cal=$("$_touch" --calibrate 200 200 3800 200 200 3800 3800 3800)
			log "touch calibration $_cal"
		fi
		log "calibration result pause CONTINUE"
		log "STEP OK touchcal"
		return 0
	fi
	if [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		_touch=$(helper_path zcd-touch-choice)
		if [ -n "$_touch" ]; then
			_cal=$("$_touch" --calibrate 200 200 3800 200 200 3800 3800 3800)
			log "touch calibration $_cal"
		fi
		_fb=$(fb_helper)
		if [ -n "$_fb" ]; then
			fb_draw --cal-result "raw_x=2048 raw_y=1024 x=400 y=120 row=4" "$_cal" || true
		fi
		wait_continue
		save_result touchcal OBSERVE "four-corner calibration and center check"
		log "STEP OK touchcal"
		return 0
	fi
	_tl=
	_tr=
	_bl=
	_br=
	for _corner in "TOP LEFT" "TOP RIGHT" "BOTTOM LEFT" "BOTTOM RIGHT"; do
		_fb=$(fb_helper)
		if fb_ready; then
			fb_draw --cal-corner "$_corner" || true
		else
			screen "TOUCH CALIBRATION
Tap the $_corner corner
Then release"
		fi
		_sample=$(read_raw_touch)
		log "corner $_corner $_sample"
		case "$_corner" in
		"TOP LEFT") _tl=$_sample ;;
		"TOP RIGHT") _tr=$_sample ;;
		"BOTTOM LEFT") _bl=$_sample ;;
		"BOTTOM RIGHT") _br=$_sample ;;
		esac
	done
	_tlx=$(echo "$_tl" | sed -n 's/.*raw_x=\([0-9]*\).*/\1/p')
	_tly=$(echo "$_tl" | sed -n 's/.*raw_y=\([0-9]*\).*/\1/p')
	_trx=$(echo "$_tr" | sed -n 's/.*raw_x=\([0-9]*\).*/\1/p')
	_try=$(echo "$_tr" | sed -n 's/.*raw_y=\([0-9]*\).*/\1/p')
	_blx=$(echo "$_bl" | sed -n 's/.*raw_x=\([0-9]*\).*/\1/p')
	_bly=$(echo "$_bl" | sed -n 's/.*raw_y=\([0-9]*\).*/\1/p')
	_brx=$(echo "$_br" | sed -n 's/.*raw_x=\([0-9]*\).*/\1/p')
	_bry=$(echo "$_br" | sed -n 's/.*raw_y=\([0-9]*\).*/\1/p')
	_touch=$(helper_path zcd-touch-choice)
	if [ -n "$_touch" ] && [ -n "$_tlx" ] && [ -n "$_brx" ]; then
		_cal=$("$_touch" --calibrate "$_tlx" "$_tly" "$_trx" "$_try" "$_blx" "$_bly" "$_brx" "$_bry")
		log "touch calibration $_cal"
		cp /etc/zcd-touch.cal "$LOGROOT/zcd-touch.cal" 2>/dev/null || true
	else
		log "touch calibration incomplete"
	fi
	_fb=$(fb_helper)
	if fb_ready; then
		fb_draw --cal-center || true
	else
		screen "TOUCH CALIBRATION
Tap the CENTER
Coordinates will show"
	fi
	_coords=$("$_touch" --coords --rows 12 2>>"$ERRDST" || true)
	log "center $_coords"
	if fb_ready; then
		fb_draw --cal-result "$_coords" "$_cal" || true
		wait_continue
	else
		screen "TOUCH CALIBRATION
$_coords
$_cal
Tap CONTINUE when ready"
		read_touch_choice 12 >/dev/null || true
	fi
	save_result touchcal OBSERVE "four-corner calibration and center check"
	log "STEP OK touchcal"
}

read_touch_choice() {
	_rows=${1:-12}
	_touch=$(helper_path zcd-touch-choice)
	if [ -n "$_touch" ]; then
		"$_touch" --rows "$_rows" 2>>"$ERRDST" || true
	fi
}

read_touch_xy() {
	if [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		next_dispatch_xy
		return 0
	fi
	_touch=$(helper_path zcd-touch-choice)
	if [ -n "$_touch" ]; then
		"$_touch" --xy 2>>"$ERRDST" || true
	fi
}

wait_continue() {
	_fb=$(fb_helper)
	while true; do
		_xy=$(read_touch_xy)
		[ -z "$_xy" ] && continue
		set -- $_xy
		_hit=$("$_fb" --hit-continue "$1" "$2" 2>>"$ERRDST" || true)
		if [ "$_hit" = continue ]; then
			log "CONTINUE after calibration result"
			return 0
		fi
	done
}

read_menu_choice() {
	_kind=$1
	_fb=$(fb_helper)
	if fb_ready; then
		while true; do
			_xy=$(read_touch_xy)
			if [ -z "$_xy" ]; then
				if [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
					log "DISPATCH SCRIPT EMPTY"
					return 1
				fi
				continue
			fi
			set -- $_xy
			case "$_kind" in
			menu)
				if zcd_0103_active 2>/dev/null; then
					_hit=$("$_fb" --hit-menu-0103 "$1" "$2" 2>>"$ERRDST" || true)
				else
					_hit=$("$_fb" --hit-menu "$1" "$2" 2>>"$ERRDST" || true)
				fi
				;;
			actions) _hit=$("$_fb" --hit-actions "$1" "$2" 2>>"$ERRDST" || true) ;;
			confirm) _hit=$("$_fb" --hit-confirm "$1" "$2" 2>>"$ERRDST" || true) ;;
			heard) _hit=$("$_fb" --hit-heard "$1" "$2" 2>>"$ERRDST" || true) ;;
			result) _hit=$("$_fb" --hit-result "$1" "$2" 2>>"$ERRDST" || true) ;;
			*) _hit= ;;
			esac
			if [ -n "$_hit" ]; then
				log "tap $_kind x=$1 y=$2 hit=$_hit"
				echo "$_hit"
				return 0
			fi
			log "tap $_kind x=$1 y=$2 missed button"
		done
	fi
	case "$_kind" in
	menu) read_touch_choice 12 ;;
	actions) read_touch_choice 6 ;;
	confirm) read_touch_choice 2 ;;
	esac
}

_0103_src=$(helper_path zcd-0103.sh)
if [ -n "$_0103_src" ]; then
	# shellcheck disable=SC1090
	. "$_0103_src"
elif [ -f "${0%/*}/zcd-0103.sh" ]; then
	. "${0%/*}/zcd-0103.sh"
fi

if [ "$LOG_FAIL" = 1 ]; then
	note_log_fail
fi

if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
	calibrate_touch
	start_mcu_service || true
	show_menu
	for _choice in ${ZCD_MENU_SCRIPT:-1 2 3 4 5 6 7 8 9 10 12}; do
		run_choice "$_choice" || break
	done
	if zcd_0103_active 2>/dev/null; then
		zcd_0103_write_report
	fi
	finish_menu
	exit 0
fi

calibrate_touch
start_mcu_service || true
if zcd_0103_active 2>/dev/null; then
	zcd_0103_start_collect || true
fi
while true; do
	show_menu
	_choice=$(read_menu_choice menu)
	if [ -z "$_choice" ]; then
		if [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
			break
		fi
		continue
	fi
	run_choice "$_choice" || break
done
finish_menu

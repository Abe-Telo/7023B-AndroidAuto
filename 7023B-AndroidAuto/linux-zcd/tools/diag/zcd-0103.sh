#!/bin/sh
# 0103 comprehensive factory hardware diagnostic.
# Extends the existing menu. Does not create a second framework.
# Physical success is never inferred from a software return.
# Repeats append history and do not erase an earlier result.

zcd_0103_active() {
	case "${REV:-}" in
	*0103*) return 0 ;;
	esac
	[ -f /etc/zcd-0103 ]
}

zcd_0103_mark() {
	echo "$1" > "$LOGROOT/collect.testid" 2>/dev/null || true
	echo "$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date) MARK $1 $2" >> "$LOGROOT/user-markers.log"
	log "USER MARK $1 $2"
}

zcd_0103_start_collect() {
	_col=$(helper_path zcd-0103-collect.sh)
	if [ -z "$_col" ]; then
		log "0103 collector missing"
		return 1
	fi
	if [ -f "$LOGROOT/collect.pid" ] && kill -0 "$(cat "$LOGROOT/collect.pid")" 2>/dev/null; then
		return 0
	fi
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		ZCD_HOST_TEST=1 ZCD_LOGROOT="$LOGROOT" /bin/sh "$_col" once >> "$LOG" 2>&1 || true
		return 0
	fi
	ZCD_LOGROOT="$LOGROOT" /bin/sh "$_col" >> "$LOG" 2>&1 &
	echo $! > "$LOGROOT/collect.pid"
	log "0103 collector started pid=$(cat "$LOGROOT/collect.pid")"
}

zcd_0103_stop_collect() {
	if [ -f "$LOGROOT/collect.pid" ]; then
		kill "$(cat "$LOGROOT/collect.pid")" 2>/dev/null || true
		rm -f "$LOGROOT/collect.pid"
	fi
}

zcd_0103_prev() {
	_n=$1
	if [ -f "$LOGROOT/${_n}.hw" ]; then
		cat "$LOGROOT/${_n}.hw"
	else
		echo "NOT TESTED"
	fi
}

zcd_0103_map_heard() {
	case "$1" in
	heard) echo HEARD ;;
	notheard) echo "NOT HEARD" ;;
	blip) echo "BLIP ONLY" ;;
	wrong) echo "WRONG SPEAKER" ;;
	skip) echo SKIP ;;
	*) echo "$1" ;;
	esac
}

zcd_0103_map_ask() {
	case "$1" in
	pass) echo PASS ;;
	fail) echo FAIL ;;
	partial) echo PARTIAL ;;
	na) echo "NOT AVAILABLE" ;;
	skip) echo SKIP ;;
	*) echo "$1" ;;
	esac
}

zcd_0103_save() {
	_n=$1
	_hw=$2
	_note=$3
	_old=$(zcd_0103_prev "$_n")
	append_history "$_n" PASS "$_hw" "$_note previous=$_old"
	# Keep the first explicit physical result. Later repeats stay in history.
	case "$_old" in
	PASS|FAIL|PARTIAL|HEARD|NOT\ HEARD|BLIP\ ONLY|WRONG\ SPEAKER|NOT\ AVAILABLE)
		log "RESULT $_n retained $_old new=$_hw"
		;;
	*)
		echo "$_hw" > "$LOGROOT/${_n}.hw"
		echo PASS > "$LOGROOT/${_n}.diag"
		;;
	esac
	save_result "$_n" "$_hw" "$_note previous=$_old"
}

zcd_0103_last_rx() {
	_cmd=$1
	if [ -f "$LOGROOT/mcu-svc.log" ]; then
		grep "cmd=$_cmd" "$LOGROOT/mcu-svc.log" | sed -n '$p'
	fi
}

zcd_0103_decode() {
	_bt=$(zcd_0103_last_rx 0x14)
	_key=$(zcd_0103_last_rx 0x13)
	_meta=$(zcd_0103_last_rx 0x33)
	_pos=$(zcd_0103_last_rx 0x34)
	_clk=$(zcd_0103_last_rx 0x12)
	{
		echo "DETECTED 0103"
		echo "RX14 ${_bt:-none}"
		echo "RX13 ${_key:-none}"
		echo "RX33 ${_meta:-none}"
		echo "RX34 ${_pos:-none}"
		echo "RX12 ${_clk:-none}"
	} > "$LOGROOT/detected.txt"
	log "DETECTED last RX14=${_bt:-none}"
	if [ -n "$_bt" ]; then
		echo "$_bt" | sed 's/^/MCU /'
	else
		echo "NO RX 0x14 YET"
	fi
}

zcd_0103_guide() {
	_title=$1
	_prog=$2
	_inst=$3
	_prev=$4
	_fb=$(fb_helper)
	_det=$(zcd_0103_decode)
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		screen "$_title
$_prog
$_inst
PREVIOUS $_prev
DETECTED $_det
NEXT REPEAT SKIP STOP BACK"
		echo "${ZCD_0103_GUIDE:-next}"
		return 0
	fi
	if fb_ready; then
		fb_draw --guide-0103 "$_title" "$_prog PREV $_prev" "$_inst" "$_det" || true
	else
		screen "$_title
$_prog
$_inst
PREVIOUS $_prev
DETECTED $_det"
	fi
	while true; do
		_xy=$(read_touch_xy)
		[ -z "$_xy" ] && continue
		set -- $_xy
		_hit=$("$_fb" --hit-guide-0103 "$1" "$2" 2>>"$ERRDST" || true)
		case "$_hit" in
		next|repeat|skip|stop|back)
			log "tap guide x=$1 y=$2 hit=$_hit"
			echo "$_hit"
			return 0
			;;
		esac
	done
}

zcd_0103_nav_stop() {
	case "$1" in
	stop|back) return 0 ;;
	esac
	return 1
}

zcd_0103_ask() {
	_title=$1
	_fb=$(fb_helper)
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		echo "${ZCD_0103_ASK:-pass}"
		return 0
	fi
	if fb_ready; then
		fb_draw --ask-0103 "$_title" || true
	fi
	while true; do
		_xy=$(read_touch_xy)
		[ -z "$_xy" ] && continue
		set -- $_xy
		_hit=$("$_fb" --hit-ask-0103 "$1" "$2" 2>>"$ERRDST" || true)
		case "$_hit" in
		pass|fail|partial|na|repeat|skip)
			echo "$_hit"
			return 0
			;;
		esac
	done
}

zcd_0103_heard() {
	_title=$1
	_fb=$(fb_helper)
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		echo "${ZCD_0103_HEARD:-notheard}"
		return 0
	fi
	if fb_ready; then
		fb_draw --heard-0103 "$_title" || true
	fi
	while true; do
		_xy=$(read_touch_xy)
		[ -z "$_xy" ] && continue
		set -- $_xy
		_hit=$("$_fb" --hit-heard-0103 "$1" "$2" 2>>"$ERRDST" || true)
		case "$_hit" in
		heard|notheard|blip|wrong|repeat|skip)
			echo "$_hit"
			return 0
			;;
		esac
	done
}

zcd_0103_aux() {
	_aux=$(helper_path zcd-aux.bin)
	[ -n "$_aux" ] || _aux=$(helper_path zcd-aux)
	log "AUX PLAN $*"
	if [ -z "$_aux" ]; then
		log "zcd-aux missing"
		return 1
	fi
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ] || ! live_package; then
		"$_aux" "$@" --vol 20 >> "$LOG" 2>&1 || true
		log "AUX dry-run $*"
		return 0
	fi
	ZCD_AUX_EXECUTE=1 "$_aux" "$@" --vol 20 --execute >> "$LOG" 2>&1
}

zcd_0103_play() {
	_route=$1
	_loops=${2:-1}
	_func=$(helper_path zcd-audio-func.sh)
	_i=0
	if [ -z "$_func" ]; then
		log "audio helper missing"
		return 1
	fi
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		log "AUDIO host-test route=$_route loops=$_loops"
		return 0
	fi
	ZCD_AUDIO_ROUTE="$_route" ZCD_AUDIO_VOL=20 ZCD_LOGROOT="$LOGROOT" ZCD_AUDIO_REV="$REV" \
		/bin/sh "$_func" prepare >> "$LOG" 2>&1 || return 1
	while [ "$_i" -lt "$_loops" ]; do
		ZCD_PLAY_CAPTURE=1 ZCD_AUDIO_ROUTE="$_route" ZCD_LOGROOT="$LOGROOT" \
			/bin/sh "$_func" play >> "$LOG" 2>&1 || return 1
		_i=$((_i + 1))
	done
	ZCD_AUDIO_ROUTE="$_route" ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" stop >> "$LOG" 2>&1 || true
}

zcd_0103_play_vol() {
	_func=$(helper_path zcd-audio-func.sh)
	if [ -z "$_func" ]; then
		return 1
	fi
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		log "AUDIO host-test volume during playback"
		return 0
	fi
	ZCD_AUDIO_ROUTE=dac ZCD_AUDIO_VOL=20 ZCD_LOGROOT="$LOGROOT" ZCD_AUDIO_REV="$REV" \
		/bin/sh "$_func" prepare >> "$LOG" 2>&1 || return 1
	ZCD_PLAY_CAPTURE=1 ZCD_AUDIO_ROUTE=dac ZCD_LOGROOT="$LOGROOT" \
		/bin/sh "$_func" play >> "$LOG" 2>&1 &
	_pid=$!
	sleep 1
	echo 15 > "$LOGROOT/audio.vol"
	ZCD_AUDIO_ROUTE=dac ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" apply >> "$LOG" 2>&1 || true
	log "VOLUME during playback requested 15; ceiling remains 20"
	sleep 1
	echo 20 > "$LOGROOT/audio.vol"
	ZCD_AUDIO_ROUTE=dac ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" apply >> "$LOG" 2>&1 || true
	log "VOLUME during playback restored 20"
	wait "$_pid" 2>/dev/null || true
	ZCD_AUDIO_ROUTE=dac ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" stop >> "$LOG" 2>&1 || true
}

zcd_0103_mcu_snap() {
	if [ -f "$LOGROOT/mcu-svc.log" ]; then
		tail -n 8 "$LOGROOT/mcu-svc.log" >> "$LOGROOT/mcu-snaps.log" 2>/dev/null || true
		grep -E 'cmd=0x1[0-9a-f]|cmd=0x3[0-4]|cmd=0x4[0-2]|cmd=0x50|paired_key_map|MCU SOURCE|MCU KEY' \
			"$LOGROOT/mcu-svc.log" | tail -n 12 >> "$LOGROOT/mcu-snaps.log" 2>/dev/null || true
	fi
	zcd_0103_decode >/dev/null
}

zcd_0103_tx() {
	_cmd=$1
	_pay=${2:-}
	if [ -n "$_pay" ]; then
		mcu_tx_cmd "$_cmd" "$_pay"
	else
		mcu_tx_cmd "$_cmd"
	fi
}

zcd_0103_step_guide() {
	# $1 title $2 progress $3 instruction $4 previous-id
	while true; do
		_g=$(zcd_0103_guide "$1" "$2" "$3" "$(zcd_0103_prev "$4")")
		if [ "$_g" = repeat ]; then
			log "GUIDE REPEAT $1 $2"
			continue
		fi
		echo "$_g"
		return 0
	done
}

run_0103_audio() {
	log "MENU 0103 AUDIO START"
	log "A94610 is the optional boot-logo path; music handler is A65970 A65A04 A65A0C source 0x49 A65A1C ON D8408 D8484 D8FC D974"
	live_stage_begin "0103 AUDIO"
	zcd_0103_mark A0103-BTBASE "Bluetooth restore baseline"
	_g=$(zcd_0103_step_guide "AUDIO" "1 OF 16 BASELINE" "CONNECT CAR-KIT AND PLAY MUSIC" a0103_btbase)
	if zcd_0103_nav_stop "$_g"; then live_stage_end audio; return 0; fi
	if [ "$_g" != skip ]; then
		mcu_tx_cmd 83 || true
		zcd_0103_aux plan-bt-factory
		mcu_tx_cmd 84 || true
		while true; do
			_h=$(zcd_0103_heard "BT RESTORE PLUS 0x84")
			[ "$_h" = repeat ] || break
			mcu_tx_cmd 83 || true
			zcd_0103_aux plan-bt-factory
			mcu_tx_cmd 84 || true
		done
		zcd_0103_save a0103_btbase "$(zcd_0103_map_heard "$_h")" "factory BT restore plus MCU 0x84"
	else
		zcd_0103_save a0103_btbase SKIP "baseline skipped"
	fi

	zcd_0103_mark A0103-MEDIA "factory media 0x49 then 0x4D"
	_g=$(zcd_0103_step_guide "AUDIO" "2 OF 16 MEDIA" "LISTEN FOR A TWO SECOND TONE" a0103_media)
	if zcd_0103_nav_stop "$_g"; then live_stage_end audio; return 0; fi
	if [ "$_g" != skip ]; then
		mcu_tx_cmd 83 || true
		zcd_0103_aux plan-media-factory
		zcd_0103_play dac 1
		mcu_tx_cmd 84 || true
		_h=$(zcd_0103_heard "MEDIA 0x49 THEN 0x4D")
		zcd_0103_save a0103_media "$(zcd_0103_map_heard "$_h")" "A65A0C 0x49 then ioctl 9 0x4D"
	else
		zcd_0103_save a0103_media SKIP "media path skipped"
	fi

	zcd_0103_mark A0103-PREUNMUTE "playback before unmute"
	_g=$(zcd_0103_step_guide "AUDIO" "3 OF 16 PRE UNMUTE" "TONE STARTS MUTED THEN UNMUTE" a0103_preunmute)
	if zcd_0103_nav_stop "$_g"; then live_stage_end audio; return 0; fi
	if [ "$_g" != skip ]; then
		mcu_tx_cmd 83 || true
		zcd_0103_aux plan-media-factory
		_func=$(helper_path zcd-audio-func.sh)
		if [ -n "$_func" ] && [ "${ZCD_HOST_TEST:-0}" != 1 ]; then
			ZCD_AUDIO_ROUTE=dac ZCD_AUDIO_VOL=20 ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" prepare >> "$LOG" 2>&1 || true
			ZCD_PLAY_CAPTURE=1 ZCD_AUDIO_ROUTE=dac ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" play >> "$LOG" 2>&1 &
			_pid=$!
			sleep 1
			mcu_tx_cmd 84 || true
			wait "$_pid" 2>/dev/null || true
			ZCD_AUDIO_ROUTE=dac ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" stop >> "$LOG" 2>&1 || true
		fi
		_h=$(zcd_0103_heard "PLAYBACK BEFORE UNMUTE")
		zcd_0103_save a0103_preunmute "$(zcd_0103_map_heard "$_h")" "player started while muted then 0x84"
	else
		zcd_0103_save a0103_preunmute SKIP "pre-unmute skipped"
	fi

	zcd_0103_mark A0103-MIXER "mixer route"
	_g=$(zcd_0103_step_guide "AUDIO" "4 OF 16 MIXER" "LISTEN ON THE MIXER ROUTE" a0103_mixer)
	if zcd_0103_nav_stop "$_g"; then live_stage_end audio; return 0; fi
	if [ "$_g" != skip ]; then
		zcd_0103_play mixer 1
		_h=$(zcd_0103_heard "MIXER ROUTE TONE")
		zcd_0103_save a0103_mixer "$(zcd_0103_map_heard "$_h")" "Headphone Source Playback Route Mixer"
	else
		zcd_0103_save a0103_mixer SKIP "mixer skipped"
	fi

	zcd_0103_mark A0103-LEFT "left channel"
	zcd_0103_play left 1
	_h=$(zcd_0103_heard "LEFT CHANNEL TONE")
	zcd_0103_save a0103_left "$(zcd_0103_map_heard "$_h")" "two-second left tone"

	zcd_0103_mark A0103-RIGHT "right channel"
	zcd_0103_play right 1
	_h=$(zcd_0103_heard "RIGHT CHANNEL TONE")
	zcd_0103_save a0103_right "$(zcd_0103_map_heard "$_h")" "two-second right tone"

	zcd_0103_mark A0103-FADE "front rear fade"
	zcd_0103_aux plan-speakers --bal 15 --fad 0 || true
	zcd_0103_play dac 1
	_h=$(zcd_0103_heard "FADE FRONT")
	zcd_0103_save a0103_front "$(zcd_0103_map_heard "$_h")" "factory fade 0"
	zcd_0103_aux plan-speakers --bal 15 --fad 30 || true
	zcd_0103_play dac 1
	_h=$(zcd_0103_heard "FADE REAR")
	zcd_0103_save a0103_rear "$(zcd_0103_map_heard "$_h")" "factory fade 30"
	zcd_0103_aux plan-speakers --bal 15 --fad 15 || true

	zcd_0103_mark A0103-BAL "balance"
	zcd_0103_aux plan-speakers --bal 0 --fad 15 || true
	zcd_0103_play dac 1
	_h=$(zcd_0103_heard "BALANCE LEFT")
	zcd_0103_save a0103_bal0 "$(zcd_0103_map_heard "$_h")" "factory balance 0"
	zcd_0103_aux plan-speakers --bal 30 --fad 15 || true
	zcd_0103_play dac 1
	_h=$(zcd_0103_heard "BALANCE RIGHT")
	zcd_0103_save a0103_bal30 "$(zcd_0103_map_heard "$_h")" "factory balance 30"
	zcd_0103_aux plan-speakers --bal 15 --fad 15 || true

	zcd_0103_mark A0103-MUTE "mute unmute"
	mcu_tx_cmd 83 || true
	_h=$(zcd_0103_heard "AFTER MCU MUTE")
	zcd_0103_save a0103_mute "$(zcd_0103_map_heard "$_h")" "MCU 0x83 during session"
	mcu_tx_cmd 84 || true
	zcd_0103_play dac 4
	_h=$(zcd_0103_heard "SUSTAINED PLAYBACK VOLUME 20")
	zcd_0103_save a0103_volume "$(zcd_0103_map_heard "$_h")" "four two-second tones; volume stays 20"

	zcd_0103_mark A0103-VOLDUR "volume during playback"
	_g=$(zcd_0103_step_guide "AUDIO" "VOLUME LIVE" "LISTEN WHILE VOLUME MOVES 20 TO 15 TO 20" a0103_voldur)
	if [ "$_g" != skip ]; then
		zcd_0103_play_vol
		_h=$(zcd_0103_heard "VOLUME CHANGED DURING PLAYBACK")
		zcd_0103_save a0103_voldur "$(zcd_0103_map_heard "$_h")" "volume 20 to 15 to 20; no gain increase"
	else
		zcd_0103_save a0103_voldur SKIP "volume during playback skipped"
	fi

	zcd_0103_mark A0103-OM "OM_DACA snapshots"
	_func=$(helper_path zcd-audio-func.sh)
	if [ -n "$_func" ]; then
		ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" snapshot 0103-audio >> "$LOG" 2>&1 || true
	fi
	log "OM_DACA 0102 factory 0xCC068614 before 0xCC048414 during 0xCCE48414"
	log "OM_DACA 0102 before-playback cleared mixer DAC bits; during-playback set COMPTEN and HPCOM 3 from Linux DAPM"
	zcd_0103_save a0103_omdac UNKNOWN "register observe only; analog waveform unmeasured"

	live_stage_end audio
	record_pair audio PASS UNKNOWN FUNCTIONAL "0103 audio paths recorded; cabin stays a human result"
}

run_0103_bt() {
	log "MENU 0103 BLUETOOTH START"
	live_stage_begin "0103 BLUETOOTH"
	zcd_0103_mark B0103-CONNECT "connect phone"
	_g=$(zcd_0103_step_guide "BLUETOOTH" "CONNECT" "PAIR THE PHONE TO CAR-KIT" b0103_connect)
	if zcd_0103_nav_stop "$_g"; then live_stage_end bt; return 0; fi
	zcd_0103_mcu_snap
	_a=$(zcd_0103_ask "PHONE CONNECTED")
	zcd_0103_save b0103_connect "$(zcd_0103_map_ask "$_a")" "RX 0x14 connection observe"

	zcd_0103_mark B0103-PLAY "start music"
	_g=$(zcd_0103_step_guide "BLUETOOTH" "PLAY" "START MUSIC ON THE PHONE" b0103_play)
	mcu_tx_cmd 83 || true
	zcd_0103_aux plan-bt-factory
	mcu_tx_cmd 84 || true
	_h=$(zcd_0103_heard "CABIN BLUETOOTH MUSIC")
	zcd_0103_save b0103_play "$(zcd_0103_map_heard "$_h")" "heard baseline restore plus 0x84"

	zcd_0103_tx 0x88
	_a=$(zcd_0103_ask "PAUSE AFTER 0x88")
	zcd_0103_save b0103_pause "$(zcd_0103_map_ask "$_a")" "TX 0x88 play/pause"
	zcd_0103_tx 0x88
	_a=$(zcd_0103_ask "RESUME AFTER 0x88")
	zcd_0103_save b0103_resume "$(zcd_0103_map_ask "$_a")" "TX 0x88 second press"
	zcd_0103_tx 0x8A
	_a=$(zcd_0103_ask "NEXT TRACK AFTER 0x8A")
	zcd_0103_save b0103_next "$(zcd_0103_map_ask "$_a")" "TX 0x8A"
	zcd_0103_tx 0x8B
	_a=$(zcd_0103_ask "PREVIOUS TRACK AFTER 0x8B")
	zcd_0103_save b0103_prev "$(zcd_0103_map_ask "$_a")" "TX 0x8B"
	_g=$(zcd_0103_step_guide "BLUETOOTH" "SEEK" "SEEK FORWARD AND BACK ON THE PHONE" b0103_seek)
	zcd_0103_mcu_snap
	_a=$(zcd_0103_ask "SEEK CHANGED RX 0x34")
	zcd_0103_save b0103_seek "$(zcd_0103_map_ask "$_a")" "phone seek; RX 0x33/0x34 observe"
	_g=$(zcd_0103_step_guide "BLUETOOTH" "TRACK" "CHANGE TRACK ON THE PHONE" b0103_manual)
	zcd_0103_mcu_snap
	_a=$(zcd_0103_ask "MANUAL TRACK CHANGE SEEN")
	zcd_0103_save b0103_manual "$(zcd_0103_map_ask "$_a")" "phone track change; metadata redacted"
	_g=$(zcd_0103_step_guide "BLUETOOTH" "METADATA" "COMPARE PHONE TITLE ARTIST ALBUM TIME" b0103_meta)
	zcd_0103_mcu_snap
	_a=$(zcd_0103_ask "METADATA MATCHES PHONE")
	zcd_0103_save b0103_meta "$(zcd_0103_map_ask "$_a")" "RX 0x30-0x34 redacted lengths only"
	_g=$(zcd_0103_step_guide "BLUETOOTH" "DISCONNECT" "DISCONNECT THE PHONE" b0103_disc)
	_a=$(zcd_0103_ask "PHONE DISCONNECTED")
	zcd_0103_save b0103_disc "$(zcd_0103_map_ask "$_a")" "RX 0x14 state"
	_g=$(zcd_0103_step_guide "BLUETOOTH" "RECONNECT" "RECONNECT THE PHONE" b0103_reconn)
	_a=$(zcd_0103_ask "PHONE RECONNECTED")
	zcd_0103_save b0103_reconn "$(zcd_0103_map_ask "$_a")" "RX 0x14 and redacted RX 0x19"
	log "TX 0x94 and 0x95 stay unsent; 0x94 is UART_COM automatic; 0x95 would change saved identity"
	live_stage_end bt
}

run_0103_phone() {
	log "MENU 0103 TELEPHONE START"
	_g=$(zcd_0103_step_guide "TELEPHONE" "OPTIONAL" "USE A CONSENTING CALLER OR SKIP" p0103_in)
	if [ "$_g" = skip ] || [ "$_g" = back ] || [ "$_g" = stop ]; then
		zcd_0103_save p0103_in SKIP "telephone skipped"
		return 0
	fi
	live_stage_begin "0103 TELEPHONE"
	zcd_0103_mark P0103-IN "incoming call"
	_g=$(zcd_0103_step_guide "TELEPHONE" "INCOMING" "PLACE A CONTROLLED INCOMING CALL" p0103_in)
	zcd_0103_mcu_snap
	_a=$(zcd_0103_ask "INCOMING CALL STATE SEEN")
	zcd_0103_save p0103_in "$(zcd_0103_map_ask "$_a")" "RX 0x14 call state; RX 0x15 redacted"
	zcd_0103_tx 0x86
	_a=$(zcd_0103_ask "REJECT 0x86 WORKED")
	zcd_0103_save p0103_reject "$(zcd_0103_map_ask "$_a")" "TX 0x86"
	_g=$(zcd_0103_step_guide "TELEPHONE" "ANSWER" "PLACE ANOTHER INCOMING CALL" p0103_answer)
	zcd_0103_tx 0x87
	_a=$(zcd_0103_ask "ANSWER 0x87 WORKED")
	zcd_0103_save p0103_answer "$(zcd_0103_map_ask "$_a")" "TX 0x87"
	_a=$(zcd_0103_ask "MICROPHONE AND CABIN CALL AUDIO")
	zcd_0103_save p0103_mic "$(zcd_0103_map_ask "$_a")" "speaking state observe"
	_g=$(zcd_0103_step_guide "TELEPHONE" "KEYPAD" "OPTIONAL DIGIT SEND OR SKIP" p0103_key)
	if [ "$_g" = next ]; then
		export ZCD_MCU_TX_OPTIONAL=1
		zcd_0103_tx 0x8C 1
		unset ZCD_MCU_TX_OPTIONAL
		_a=$(zcd_0103_ask "KEYPAD DIGIT 0x8C")
		zcd_0103_save p0103_key "$(zcd_0103_map_ask "$_a")" "optional TX 0x8C digit 1; never automatic"
	else
		zcd_0103_save p0103_key SKIP "keypad not requested"
	fi
	zcd_0103_tx 0x93
	_a=$(zcd_0103_ask "CALL TRANSFER 0x93")
	zcd_0103_save p0103_xfer "$(zcd_0103_map_ask "$_a")" "TX 0x93 direction unproven"
	zcd_0103_tx 0x85
	_a=$(zcd_0103_ask "END CALL 0x85")
	zcd_0103_save p0103_end "$(zcd_0103_map_ask "$_a")" "TX 0x85"
	_a=$(zcd_0103_ask "MUSIC RETURNED AFTER CALL")
	zcd_0103_save p0103_return "$(zcd_0103_map_ask "$_a")" "return to music"
	_g=$(zcd_0103_step_guide "TELEPHONE" "OPTIONAL DATA" "RETRIEVE BOOK OR HISTORY ONLY IF YOU CHOOSE" p0103_book)
	if [ "$_g" = next ]; then
		export ZCD_MCU_TX_OPTIONAL=1
		zcd_0103_tx 0x90
		zcd_0103_tx 0x91
		unset ZCD_MCU_TX_OPTIONAL
		_a=$(zcd_0103_ask "BOOK OR HISTORY ARRIVED")
		zcd_0103_save p0103_book "$(zcd_0103_map_ask "$_a")" "optional 0x90/0x91; records stay redacted"
	else
		zcd_0103_save p0103_book SKIP "phonebook and history not requested"
	fi
	log "0x8D 0x8F 0x92 stay unsent; dial and clear are not automatic"
	live_stage_end phone
}

run_0103_fm() {
	log "MENU 0103 FM START"
	live_stage_begin "0103 FM"
	zcd_0103_mark F0103 "FM 106.7"
	mcu_tx_cmd 83 || true
	_id=$(helper_path zcd-fm-identify.sh)
	if [ -n "$_id" ]; then
		/bin/sh "$_id" >> "$LOG" 2>&1 || log "fm identify failed"
	fi
	_fm_hw=UNKNOWN
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] || [ "${ZCD_DISPATCH_TEST:-0}" = 1 ]; then
		log "host-test FM skips live tuner writes"
		_fm_hw=UNKNOWN
	else
		_fmtest=$(helper_path zcd-fm-test.sh)
		if [ -n "$_fmtest" ]; then
			ZCD_LOGROOT="$LOGROOT" ZCD_FM_REV="$REV" /bin/sh "$_fmtest" >> "$LOG" 2>&1 || true
			if grep -q '^FM reception established on WLTW 106.7 phase' "$LOGROOT/fm-commands.log" 2>/dev/null; then
				_fm_hw=PASS
			else
				_fm_hw=FAIL
			fi
		else
			_fm_hw=FAIL
			log "zcd-fm-test missing"
		fi
	fi
	zcd_0103_save f0103_rx "$_fm_hw" "FM reception stays separate from cabin hearing"
	zcd_0103_aux plan-fm-factory
	mcu_tx_cmd 84 || true
	_h=$(zcd_0103_heard "FM CABIN SOUND")
	zcd_0103_save f0103_hear "$(zcd_0103_map_heard "$_h")" "factory FM 0x42 then 0x46 plus MCU 0x84"
	_g=$(zcd_0103_step_guide "FM RADIO" "STEREO" "CONFIRM STEREO LOCK IF THE SCREEN SHOWS IT" f0103_stereo)
	_a=$(zcd_0103_ask "STEREO RECEPTION")
	zcd_0103_save f0103_stereo "$(zcd_0103_map_ask "$_a")" "stereo observe; reception already recorded"
	_g=$(zcd_0103_step_guide "FM RADIO" "STATION" "OTHER STATIONS ARE UNVERIFIED; SKIP IF NEEDED" f0103_station)
	if [ "$_g" = skip ]; then
		zcd_0103_save f0103_station SKIP "only verified 106.7 path"
	else
		_a=$(zcd_0103_ask "STATION CHANGE AVAILABLE")
		zcd_0103_save f0103_station "$(zcd_0103_map_ask "$_a")" "unverified stations stay optional"
	fi
	_g=$(zcd_0103_step_guide "FM RADIO" "VOLUME" "CHANGE VOLUME WHILE FM IS AUDIBLE" f0103_vol)
	_a=$(zcd_0103_ask "FM VOLUME CHANGED")
	zcd_0103_save f0103_vol "$(zcd_0103_map_ask "$_a")" "volume during FM"
	mcu_tx_cmd 83 || true
	_h=$(zcd_0103_heard "FM AFTER MUTE")
	zcd_0103_save f0103_mute "$(zcd_0103_map_heard "$_h")" "MCU 0x83 during FM"
	mcu_tx_cmd 84 || true
	_g=$(zcd_0103_step_guide "FM RADIO" "TO BLUETOOTH" "SWITCH BACK TO PHONE MUSIC" f0103_to_bt)
	mcu_tx_cmd 83 || true
	zcd_0103_aux plan-bt-factory
	mcu_tx_cmd 84 || true
	_h=$(zcd_0103_heard "FM TO BLUETOOTH")
	zcd_0103_save f0103_to_bt "$(zcd_0103_map_heard "$_h")" "source transition"
	_g=$(zcd_0103_step_guide "FM RADIO" "TO LINUX" "LISTEN FOR THE LINUX TONE AFTER FM" f0103_to_linux)
	mcu_tx_cmd 83 || true
	zcd_0103_aux plan-media-factory
	zcd_0103_play dac 1
	mcu_tx_cmd 84 || true
	_h=$(zcd_0103_heard "FM TO LINUX MEDIA")
	zcd_0103_save f0103_to_linux "$(zcd_0103_map_heard "$_h")" "FM to Linux media transition"
	live_stage_end fm
}

run_0103_panel() {
	log "MENU 0103 FRONT PANEL START"
	zcd_0103_mark C0103 "front panel"
	_g=$(zcd_0103_step_guide "FRONT PANEL" "LIVE" "PRESS KNOB HOME MODE NEXT PREV MUTE VOL" c0103_panel)
	if zcd_0103_nav_stop "$_g"; then return 0; fi
	screen "FRONT PANEL LIVE
PRESS EACH CONTROL
WATCH THE LOG FOR DETECTED EVENTS
KNOB PUSH HOLD VOLUME MUTE HOME MODE NEXT PREV"
	_watch=$(helper_path zcd-input-watch)
	if [ -n "$_watch" ] && [ "${ZCD_HOST_TEST:-0}" != 1 ]; then
		"$_watch" --seconds 20 >> "$LOGROOT/panel-events.log" 2>&1 || true
	elif [ -n "$_watch" ]; then
		"$_watch" --host-test --vol-start 20 --vol-max 30 --vol-file "$LOGROOT/audio.vol" \
			--invert-knob --mute-file "$LOGROOT/audio.mute" >> "$LOGROOT/panel-events.log" 2>&1 || true
	fi
	if [ -f "$LOGROOT/panel-events.log" ]; then
		tail -n 8 "$LOGROOT/panel-events.log" >> "$LOG"
		_a=$(zcd_0103_ask "EVERY PANEL CONTROL DETECTED")
	else
		_a=$(zcd_0103_ask "EVERY PANEL CONTROL DETECTED")
	fi
	zcd_0103_save c0103_panel "$(zcd_0103_map_ask "$_a")" "Linux input events; unexpected button can be named"
	_g=$(zcd_0103_step_guide "FRONT PANEL" "UNEXPECTED" "IF A BUTTON WAS MISSED MARK PARTIAL AND NAME IT" c0103_unexpected)
	_a=$(zcd_0103_ask "UNEXPECTED BUTTON IDENTIFIED OR NONE")
	zcd_0103_save c0103_unexpected "$(zcd_0103_map_ask "$_a")" "manual unexpected-button identification"
}

run_0103_steer() {
	log "MENU 0103 STEERING START"
	zcd_0103_mark S0103 "steering"
	log "STEER assignments index0 PREV 0x215 mute 0x224 next 0x216 voldown 0x20D power 0x26D volup 0x20C hangup 0x218 answer 0x217 index8 unresolved 0x223"
	log "STEER UI artwork is not the physical button map"
	log "STEER TX 0x9C 0x9D 0x9E stay unsent; learned table is preserved"
	_names="PREV MUTE NEXT VOLDOWN POWER VOLUP HANGUP ANSWER UNRESOLVED"
	_i=0
	for _name in $_names; do
		_g=$(zcd_0103_step_guide "STEERING" "INDEX $_i $_name" "PRESS THIS WHEEL BUTTON THREE TIMES THEN HOLD" "s0103_$_i")
		if [ "$_g" = skip ] || [ "$_g" = stop ] || [ "$_g" = back ]; then
			zcd_0103_save "s0103_$_i" SKIP "steering index skipped"
			_i=$((_i + 1))
			continue
		fi
		zcd_0103_mcu_snap
		_a=$(zcd_0103_ask "INDEX $_i $_name DETECTED")
		zcd_0103_save "s0103_$_i" "$(zcd_0103_map_ask "$_a")" "observe RX 0x10 0x11 0x13 0x1C 0x40 0x41 0x42; UI $_name is not proof of wiring"
		_i=$((_i + 1))
	done
}

run_0103_camera() {
	log "MENU 0103 CAMERA START"
	zcd_0103_mark R0103 "reverse camera"
	log "CAMERA preview already working; this section tests automatic activation"
	_g=$(zcd_0103_step_guide "REVERSE CAMERA" "STATIONARY" "SHIFT TO REVERSE ONLY WHILE PARKED" r0103_rev)
	if zcd_0103_nav_stop "$_g" || [ "$_g" = skip ]; then
		zcd_0103_save r0103_rev SKIP "reverse skipped"
		return 0
	fi
	_rev=$(helper_path zcd-reverse-watch.sh)
	if [ -n "$_rev" ]; then
		ZCD_REVERSE_SECONDS=8 /bin/sh "$_rev" >> "$LOG" 2>&1 || true
	fi
	zcd_0103_mcu_snap
	if [ "${ZCD_HOST_TEST:-0}" != 1 ]; then
		echo "PE_DAT=$(devmem 0x01C208A0 32 2>/dev/null || echo unread)" >> "$LOG"
	fi
	_a=$(zcd_0103_ask "CAMERA OPENED ON REVERSE")
	zcd_0103_save r0103_rev "$(zcd_0103_map_ask "$_a")" "PE11 observe; MCU reports compared"
	_g=$(zcd_0103_step_guide "REVERSE CAMERA" "PARK" "RETURN TO PARK" r0103_park)
	_a=$(zcd_0103_ask "CAMERA RELEASED AND AUDIO RESTORED")
	zcd_0103_save r0103_park "$(zcd_0103_map_ask "$_a")" "audio during and after reverse"
}

run_0103_vehicle() {
	log "MENU 0103 VEHICLE START"
	zcd_0103_mark V0103 "vehicle inputs"
	_g=$(zcd_0103_step_guide "VEHICLE INPUTS" "LIGHTS" "SWITCH HEADLIGHTS WHILE STATIONARY" v0103_lamp)
	if zcd_0103_nav_stop "$_g" || [ "$_g" = skip ]; then
		zcd_0103_save v0103_lamp SKIP "lights skipped"
	else
		zcd_0103_mcu_snap
		if [ "${ZCD_HOST_TEST:-0}" != 1 ]; then
			echo "PE_DAT=$(devmem 0x01C208A0 32 2>/dev/null || echo unread)" >> "$LOG"
		fi
		_a=$(zcd_0103_ask "ILLUMINATION CHANGED")
		zcd_0103_save v0103_lamp "$(zcd_0103_map_ask "$_a")" "headlight observe; PE2 undriven"
	fi
	log "STEERING AND REVERSE ARE NOT ASSUMED TO SHARE A CIRCUIT"
	_g=$(zcd_0103_step_guide "VEHICLE INPUTS" "OTHER" "TRY ANY OTHER AVAILABLE VEHICLE INPUT OR SKIP" v0103_other)
	if [ "$_g" = skip ]; then
		zcd_0103_save v0103_other SKIP "other inputs skipped"
	else
		zcd_0103_mcu_snap
		_a=$(zcd_0103_ask "OTHER VEHICLE INPUT SEEN")
		zcd_0103_save v0103_other "$(zcd_0103_map_ask "$_a")" "observe only"
	fi
	log "KEY OFF is deferred until results are saved at the end of the session"
}

run_0103_usb() {
	log "MENU 0103 USB START"
	zcd_0103_mark U0103 "usb android auto"
	_g=$(zcd_0103_step_guide "USB AND AA" "DETECT" "PLUG THE PHONE INTO THE FRONT USB-A HOST" u0103_usb)
	run_usb
	_aoap=0
	if [ -d /sys/bus/usb/devices ]; then
		for _d in /sys/bus/usb/devices/*; do
			_vid=$(cat "$_d/idVendor" 2>/dev/null || true)
			_pid=$(cat "$_d/idProduct" 2>/dev/null || true)
			if [ "$_vid" = 18d1 ]; then
				_aoap=1
				log "USB AOAP id $_vid:$_pid"
			elif [ -n "$_vid" ]; then
				log "USB device id $_vid:$_pid"
			fi
		done
	fi
	log "ANDROID AUTO projection is not packaged in this diagnostic initramfs"
	log "REASON diagnostic RAM boot skips LEHU; saved Linux logs show no completed AOAP session"
	log "REMAINING production runtime with AOAP H.264 touch and audio on the front USB-A host"
	_a=$(zcd_0103_ask "PHONE USB DETECTED")
	zcd_0103_save u0103_usb "$(zcd_0103_map_ask "$_a")" "AOAP seen=$_aoap; projection not started"
	zcd_0103_save u0103_aa "NOT AVAILABLE" "Android Auto runtime is not in the diagnostic initramfs"
}

run_0103_mcu() {
	log "MENU 0103 MCU MONITOR START"
	run_mcu
	zcd_0103_mcu_snap
	_cov=$(helper_path zcd-0103-coverage.csv)
	[ -n "$_cov" ] && cp "$_cov" "$LOGROOT/mcu-coverage.csv" 2>/dev/null || true
	screen "MCU MONITOR
UART2 460800
64 COMMANDS ACCOUNTED
TX ONLY ORDINARY RUNTIME"
	_a=$(zcd_0103_ask "MCU FRAMES STILL ARRIVING")
	zcd_0103_save m0103 "$(zcd_0103_map_ask "$_a")" "persistent receive; coverage matrix saved"
}

zcd_0103_write_report() {
	_rep=$LOGROOT/zcd-0103-report.json
	_hashfile=/etc/zcd-0103-hashes
	[ -f "$_hashfile" ] || _hashfile=$LOGROOT/zcd-0103-hashes
	{
		echo "{"
		echo "  \"build\": \"$REV\","
		echo "  \"time\": \"$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date)\","
		echo "  \"volume\": 20,"
		echo "  \"pe2\": \"observe-only\","
		echo "  \"redaction\": \"phone names numbers contacts media and bluetooth addresses stay off GitHub\","
		echo "  \"hashes\": {"
		if [ -f "$_hashfile" ]; then
			sed 's/^/    /' "$_hashfile"
		else
			echo "    \"note\": \"hashes file missing\""
		fi
		echo "  },"
		echo "  \"results\": {"
		_first=1
		for _f in "$LOGROOT"/*.hw; do
			[ -f "$_f" ] || continue
			_n=$(basename "$_f" .hw)
			_v=$(cat "$_f")
			if [ "$_first" = 1 ]; then
				_first=0
			else
				echo ","
			fi
			printf '    "%s": "%s"' "$_n" "$_v"
		done
		echo
		echo "  },"
		echo "  \"tx_history\": ["
		if [ -f "$LOGROOT/mcu-tx-history.txt" ]; then
			sed 's/.*/    "&"/' "$LOGROOT/mcu-tx-history.txt" | sed '$!s/$/,/'
		fi
		echo "  ]"
		echo "}"
	} > "$_rep"
	{
		echo "WORKING"
		grep -l -E 'PASS|HEARD' "$LOGROOT"/*.hw 2>/dev/null || true
		echo "PARTIALLY WORKING"
		grep -l PARTIAL "$LOGROOT"/*.hw 2>/dev/null || true
		echo "FAILED"
		grep -l -E 'FAIL|NOT HEARD|BLIP' "$LOGROOT"/*.hw 2>/dev/null || true
		echo "SKIPPED"
		grep -l SKIP "$LOGROOT"/*.hw 2>/dev/null || true
		echo "NOT TESTED"
		grep -l 'NOT TESTED' "$LOGROOT"/*.hw 2>/dev/null || true
		echo "UNKNOWN"
		grep -l UNKNOWN "$LOGROOT"/*.hw 2>/dev/null || true
	} > "$LOGROOT/zcd-0103-summary.txt"
	log "0103 report written"
}

run_0103_review() {
	log "MENU 0103 REVIEW START"
	zcd_0103_write_report
	screen "REVIEW RESULTS
WORKING PARTIAL FAILED
NOT TESTED SKIPPED UNKNOWN
REPORT SAVED"
	if [ "${ZCD_HOST_TEST:-0}" != 1 ]; then
		fb_draw --summary-0103 "REVIEW SEE SAVED 0103 REPORT TAP TO RETURN" || true
		read_touch_xy >/dev/null || true
	fi
}

run_0103_keyoff() {
	log "MENU 0103 KEY OFF LAST"
	zcd_0103_write_report
	save_results_to_sd || true
	_g=$(zcd_0103_step_guide "VEHICLE INPUTS" "KEY OFF LAST" "ACCESSORY KEY-OFF ONLY AFTER RESULTS ARE SAVED" v0103_keyoff)
	if [ "$_g" = next ]; then
		zcd_0103_mcu_snap
		zcd_0103_save v0103_keyoff UNKNOWN "key-off requested after save; observe only"
	else
		zcd_0103_save v0103_keyoff SKIP "key-off skipped"
	fi
}

run_0103_full() {
	log "MENU 0103 FULL HARDWARE TEST START"
	run_0103_mcu
	run_0103_bt
	run_0103_audio
	run_0103_fm
	run_0103_panel
	run_0103_steer
	run_0103_camera
	run_0103_vehicle
	run_0103_usb
	run_0103_phone
	run_0103_review
	run_0103_keyoff
}

show_menu_0103() {
	if [ "${ZCD_HOST_TEST:-0}" = 1 ] && [ "${ZCD_DISPATCH_TEST:-0}" != 1 ]; then
		screen "ZCD7106 0103
START FULL HARDWARE TEST
AUDIO BLUETOOTH TELEPHONE
FM RADIO FRONT PANEL STEERING CAMERA
VEHICLE USB MCU REVIEW FINISH"
		return 0
	fi
	if fb_ready; then
		fb_draw --menu-0103 && return 0
	fi
	screen "ZCD7106 0103"
}

run_choice_0103() {
	case "$1" in
	full|start) run_0103_full ;;
	audio) run_0103_audio ;;
	bt|bluetooth) run_0103_bt ;;
	phone|telephone) run_0103_phone ;;
	fm) run_0103_fm ;;
	panel|controls) run_0103_panel ;;
	steer|steering) run_0103_steer ;;
	camera) run_0103_camera ;;
	vehicle) run_0103_vehicle; run_0103_keyoff ;;
	usb) run_0103_usb ;;
	mcu) run_0103_mcu ;;
	review) run_0103_review ;;
	finish)
		zcd_0103_write_report
		if confirm_finish; then
			return 1
		fi
		;;
	*) log "ignored 0103 choice $1" ;;
	esac
	return 0
}

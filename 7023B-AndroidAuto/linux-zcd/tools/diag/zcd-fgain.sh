# Factory Gain Comparison. Sourced by zcd-0103.sh.
# Diagnostic gain exists only inside a_fgain and is restored to DVOL 43 / HPVOL 20.
# PCM completion is never treated as cabin sound.

Z_FGAINLOG=$LOGROOT/audio-fgain.log
Z_FG_HEAR=
Z_FG_OK=0
Z_FG_BLIP=0
Z_FG_DVOL=43
Z_FG_HP=20
Z_FG_ROUTE=dac
Z_FG_MUTED=0

fg_log() {
	echo "$(z_now) $Z_ID try=$Z_TRY $*" >> "$Z_FGAINLOG" || note_log_fail
	z_cmd "FGAIN $*"
}

fg_restore() {
	# STOP already disarmed the stage. Cleanup owns mute and gain restore.
	[ "${Z_STOP:-0}" = 1 ] && return 0
	z_tx 83 || return 1
	z_audio restore-gain || return 1
	Z_FG_MUTED=1
	fg_log "restore dvol=43 hpvol=20 user_mute=$Z_USERMUTE muted=1"
	return 0
}

fg_restore_gain_only() {
	# Restore elevated diagnostic gain without muting a live FM station.
	z_audio restore-gain-keep || return 1
	fg_log "restore-gain-keep dvol=43 hpvol=20 station_unmuted=1"
	return 0
}

fg_interrupt() {
	_why=${ZCD_FGAIN_INTERRUPT:-}
	if [ -z "$_why" ] && z_live && z_call_is "2 3 4 6"; then
		_why=call
	fi
	[ -n "$_why" ] || return 0
	fg_log "interrupt $_why"
	case "$_why" in
	player) z_fail "unexpected player termination"; return 1 ;;
	diag) z_fail "unexpected diagnostic termination"; return 1 ;;
	mcu) z_fail "MCU service failure"; return 1 ;;
	mixer) z_fail "mixer failure"; return 1 ;;
	restore) z_fail "failed gain restoration"; return 1 ;;
	call|reverse|bt)
		if [ -n "${Z_PLAYER:-}" ]; then
			z_kill "$Z_PLAYER"
			Z_PLAYER=
		fi
		fg_restore || true
		Z_RES=STOPPED
		Z_NOTE="$Z_NOTE interrupt=$_why"
		Z_ASKED=1
		return 1
		;;
	esac
	return 0
}

fg_ask_heard() {
	if [ "${ZCD_UI_RETURN:-0}" = 1 ] && [ "$1" != fm_during ]; then
		z_ask tone "$Z_TITLE" "$2"
	else
		z_ask heard "$Z_TITLE" "$2"
	fi
	Z_FG_HEAR=$Z_HIT
	z_answer "$1"
	fg_log "heard $1=$Z_FG_HEAR muted=$Z_FG_MUTED"
	case "$Z_HIT" in
	stop|back) Z_RES=STOPPED; Z_AFTER=$Z_HIT; Z_ASKED=1; return 1 ;;
	repeat) Z_RES=OBSERVED; Z_AFTER=repeat; Z_ASKED=1; return 1 ;;
	skip) Z_RES=SKIPPED; Z_NOTE="$Z_NOTE skipped during $1"; Z_ASKED=1; return 1 ;;
	esac
	return 0
}

fg_om_fields() {
	_om=$1
	case "$_om" in
	0x????????|0X????????)
		_n=$((_om))
		echo "hpvol=$((_n & 63)) hpcom=$(( (_n >> 22) & 3 )) compten=$(( (_n >> 21) & 1 ))"
		;;
	*) echo "hpvol=unread hpcom=unread compten=unread" ;;
	esac
}

fg_sample_regs() {
	_dpc=unread
	_om=unread
	if z_live; then
		_dpc=$(devmem 0x01C23C00 32 2>/dev/null || echo unread)
		_om=$(devmem 0x01C23C20 32 2>/dev/null || echo unread)
	elif [ -n "${ZCD_FGAIN_DPC:-}" ]; then
		_dpc=$ZCD_FGAIN_DPC
		_om=${ZCD_FGAIN_OM:-unread}
	fi
	echo "$_dpc $_om"
}

fg_evidence() {
	_stage=$1
	_dvol=$2
	_hp=$3
	_route=$4
	_snap=${5:-after_restore}
	_dpc=unread
	_om=unread
	_before=unread
	_first=unread
	_during=unread
	_req=unknown
	_acc=unknown
	_drain=unknown
	_xrun=unknown
	_dur=unknown
	_ptr=unknown
	set -- $(fg_sample_regs)
	_dpc=$1
	_om=$2
	_alog=$LOGROOT/audio-commands.log
	if [ -f "$_alog" ]; then
		sed -n "${FG_BEGIN},\$p" "$_alog" > "$Z_TMP/fgain.sample" || return 1
		_alog=$Z_TMP/fgain.sample
		_before=$(sed -n 's/.*REGISTER before-playback DAC_DPC=\([^ ]*\) OM_DACA=\([^ ]*\).*/\1\/\2/p' "$_alog" | tail -n 1)
		_first=$(sed -n 's/.*REGISTER first-running DAC_DPC=\([^ ]*\) OM_DACA=\([^ ]*\).*/\1\/\2/p' "$_alog" | tail -n 1)
		_during=$(sed -n 's/.*REGISTER during-playback DAC_DPC=\([^ ]*\) OM_DACA=\([^ ]*\).*/\1\/\2/p' "$_alog" | tail -n 1)
		_ptr=$(sed -n 's/.*REGISTER first-running .*hw_ptr=\([^ ]*\).*/\1/p' "$_alog" | tail -n 1)
	fi
	if [ -n "${Z_PLOG:-}" ] && [ -f "$Z_PLOG" ]; then
		_req=$(sed -n 's/^ZCD_PLAY requested=\([0-9]*\) accepted=\([0-9]*\).*/\1/p' "$Z_PLOG" | tail -n 1)
		_acc=$(sed -n 's/^ZCD_PLAY requested=\([0-9]*\) accepted=\([0-9]*\).*/\2/p' "$Z_PLOG" | tail -n 1)
		grep -q 'drain=OK' "$Z_PLOG" && _drain=OK || _drain=FAIL
		_xrun=$(sed -n 's/.*xruns=\([0-9]*\).*/\1/p' "$Z_PLOG" | tail -n 1)
		_dur=unknown
	fi
	_aux=$(cat "$LOGROOT/audio.vol" 2>/dev/null || echo 20)
	_fields=$(fg_om_fields "$_om")
	fg_log "evidence test=$Z_ID try=$Z_TRY stage=$_stage source_plan=$FG_SRC aux=$_aux bal=$Z_BAL fad=$Z_FAD mixer=$((63 - _dvol)) dvol=$_dvol hpvol=$_hp route=$_route DAC_DPC=$_dpc OM_DACA=$_om $_fields before=${_before:-unread} first=${_first:-unread} during=${_during:-unread} requested=${_req:-unknown} accepted=${_acc:-unknown} ptr=${_ptr:-unknown} nominal_ms=2000 drain=${_drain:-unknown} xruns=${_xrun:-unknown} answers=separate snapshot=$_snap"
	z_audio snapshot "fgain-$_stage-$_snap" || true
}

fg_play() {
	_dvol=$1
	_hp=$2
	_route=${3:-dac}
	Z_ROUTE=$_route
	Z_BAL=15
	Z_FAD=15
	Z_FG_MUTED=0
	FG_BEGIN=1
	if [ -f "$LOGROOT/audio-commands.log" ]; then
		FG_BEGIN=$(( $(sed -n '$=' "$LOGROOT/audio-commands.log") + 1 ))
	fi
	z_busy "LISTEN FOR A TWO-SECOND BEEP
DVOL $_dvol  HPVOL $_hp  ROUTE $_route"
	z_arm audio || return 1
	z_tx 83 || { z_fail "MCU mute failed"; return 1; }
	if [ "$_dvol" = 43 ] && [ "$_hp" = 20 ] && [ "$_route" != fm-dac ]; then
		z_audio prepare-codec || { z_fail "codec preparation failed"; return 1; }
		z_audio restore-media || { z_fail "factory media restoration failed"; return 1; }
	elif [ "$_route" = fm-dac ]; then
		z_audio prepare-fm-dac || { z_fail "FM DAC mix preparation failed"; return 1; }
	else
		fg_interrupt || return 1
		Z_GAIN=1
		z_audio gain-fgain "$_dvol" "$_hp" || { Z_GAIN=0; z_fail "gain step dvol=$_dvol hpvol=$_hp failed"; return 1; }
		Z_GAIN=0
	fi
	FG_SRC=0x49/0x4D
	[ "$_route" = fm-dac ] && FG_SRC=0x42/0x46
	z_cmd "ROUTE planned=$FG_SRC loudness=off aux_vol=$Z_VOL0 dvol=$_dvol hpvol=$_hp route=$_route"
	if [ "$Z_USERMUTE" = 1 ]; then
		fg_log "user mute preserved; 0x84 not sent"
	else
		z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
	fi
	z_play_start 1 || { z_fail "playback did not become active"; fg_restore; return 1; }
	fg_interrupt || { fg_restore; return 1; }
	Z_FG_WATCH=1
	z_play_end all || {
		Z_FG_WATCH=0
		fg_interrupt || return 1
		z_fail "playback or drain not verified"; fg_restore; return 1
	}
	Z_FG_WATCH=0
	fg_interrupt || return 1
	# Sample live elevated-step registers while gain is still raised.
	if [ "$_dvol" != 43 ] || [ "$_hp" != 20 ]; then
		fg_evidence play "$1" "$2" "${3:-dac}" elevated || { z_fail "elevated sample logging failed"; fg_restore; return 1; }
	fi
	# Restore diagnostic gain before asking. FM keeps the station unmuted.
	if [ "$_route" = fm-dac ]; then
		fg_restore_gain_only || { z_fail "gain restoration failed"; return 1; }
	else
		fg_restore || { z_fail "gain restoration failed"; return 1; }
	fi
	fg_evidence play "$1" "$2" "${3:-dac}" after_restore || { z_fail "sample logging failed"; return 1; }
	return 0
}

fg_need_consent() {
	z_ask consent "$Z_TITLE" "$1"
	case "$Z_HIT" in
	run) return 0 ;;
	skip) return 2 ;;
	*) Z_RES=STOPPED; Z_AFTER=$Z_HIT; Z_ASKED=1; return 1 ;;
	esac
}

fg_mark_heard() {
	case "$Z_FG_HEAR" in
	heard)
		Z_FG_OK=1
		Z_FG_DVOL=$1
		Z_FG_HP=$2
		Z_FG_ROUTE=$3
		;;
	blip) Z_FG_BLIP=1 ;;
	esac
}

fg_classify() {
	Z_ASKED=1
	if [ "$Z_FG_OK" = 1 ]; then
		Z_RES=HEARD
	elif [ "$Z_FG_BLIP" = 1 ]; then
		Z_RES=BLIP_ONLY
	else
		Z_RES=NOT_HEARD
	fi
}

a_fgain() {
	Z_FG_HEAR=
	Z_FG_OK=0
	Z_FG_BLIP=0
	Z_FG_DVOL=43
	Z_FG_HP=20
	Z_FG_ROUTE=dac
	Z_FG_MUTED=0
	Z_NOTE="factory_gain"
	fg_log "start focused dvol=43 hpvol=20 aux_vol=20 production_gain=unchanged"

	# A previous success file cannot represent this new run.
	rm -f "$LOGROOT/audio.fgain.success" || return 1
	if [ "$Z_USERMUTE" = 1 ]; then
		Z_RES=SKIPPED; Z_NOTE="Muted. Unmute first to test."; Z_ASKED=1
		return 0
	fi
	fg_play 43 20 dac || return 1
	fg_ask_heard linux_ref "!Did you hear a steady beep for two seconds?
A click or pop alone is CLICK ONLY. Unsure? Tap SKIP." || { fg_restore; return 1; }
	_ref=$Z_FG_HEAR

	fg_mark_heard 43 20 dac
	fg_log "stage=B hear=$_ref"

	# Stages C-E only when the reference tone was not a sustained HEARD.
	if [ "$Z_FG_OK" != 1 ]; then
		fg_need_consent "!C. START DIGITAL GAIN COMPARISON?
Headphone gain stays at 20. Each step needs its own confirmation.
STOP ends immediately. Gain returns to the reference after every step."
		_gc=$?
		if [ "$_gc" = 1 ]; then
			fg_restore
			return 1
		fi
		if [ "$_gc" = 0 ]; then
			for _dvol in 40 36 32 28 24 20 16 12 8 4 0; do
				fg_need_consent "!C. DIGITAL STEP DVOL $_dvol
Linux mixer $((63 - _dvol)). Headphone stays 20.
This raises digital gain only."
				_gc=$?
				if [ "$_gc" = 1 ]; then
					fg_restore
					return 1
				fi
				if [ "$_gc" = 2 ]; then
					Z_NOTE="$Z_NOTE digital=declined_at_$_dvol"
					fg_log "digital declined dvol=$_dvol"
					break
				fi
				fg_log "digital consent dvol=$_dvol mixer=$((63 - _dvol))"
				fg_play "$_dvol" 20 dac || { fg_restore; return 1; }
				fg_ask_heard "digital_$_dvol" "!Did you hear a steady beep? A click alone is CLICK ONLY." || { fg_restore; return 1; }

				fg_mark_heard "$_dvol" 20 dac
				if [ "$Z_FG_OK" = 1 ]; then
					Z_NOTE="$Z_NOTE digital=stopped_at_$_dvol"
					fg_log "digital stopped dvol=$_dvol"
					break
				fi
			done
		fi
	fi

	if [ "$Z_FG_OK" != 1 ]; then
		fg_need_consent "!D. START ANALOG GAIN COMPARISON?
Digital gain returns to DVOL 43 first.
Do not combine maximum digital and analog gain."
		_gc=$?
		if [ "$_gc" = 1 ]; then
			fg_restore
			return 1
		fi
		if [ "$_gc" = 0 ]; then
			for _hp in 22 24 28 32 36 39 43 47 51 55 59; do
				fg_need_consent "!D. ANALOG STEP HPVOL $_hp
Digital DVOL stays 43. Mixer stays 20."
				_gc=$?
				if [ "$_gc" = 1 ]; then
					fg_restore
					return 1
				fi
				if [ "$_gc" = 2 ]; then
					Z_NOTE="$Z_NOTE analog=declined_at_$_hp"
					fg_log "analog declined hpvol=$_hp"
					break
				fi
				fg_log "analog consent hpvol=$_hp dvol=43"
				fg_play 43 "$_hp" dac || { fg_restore; return 1; }
				fg_ask_heard "analog_$_hp" "!Did you hear a steady beep? A click alone is CLICK ONLY." || { fg_restore; return 1; }

				fg_mark_heard 43 "$_hp" dac
				if [ "$Z_FG_OK" = 1 ]; then
					Z_NOTE="$Z_NOTE analog=stopped_at_$_hp"
					fg_log "analog stopped hpvol=$_hp"
					break
				fi
			done
		fi
	fi

	if [ "$Z_FG_OK" != 1 ]; then
		fg_need_consent "!E. START ROUTING COMPARISON?
Gain stays at DVOL 43 HPVOL 20.
FM heard and Linux tone heard are separate questions."
		_gc=$?
		if [ "$_gc" = 1 ]; then
			fg_restore
			return 1
		fi
		if [ "$_gc" = 0 ]; then
			fg_log "stage=E factory_media_route already used in stage B"
			for _route in mixer fm-dac; do
				fg_need_consent "!E. ROUTE $_route AT REFERENCE GAIN
DVOL 43 HPVOL 20."
				_gc=$?
				if [ "$_gc" = 1 ]; then
					fg_restore
					return 1
				fi
				if [ "$_gc" = 2 ]; then
					fg_log "route declined $_route"
					break
				fi
				if [ "$_route" = fm-dac ]; then
					z_fm_up || { fg_restore; return 1; }
				fi
				fg_play 43 20 "$_route" || { fg_restore; return 1; }
				if [ "$_route" = fm-dac ]; then
					# Station remains audible. Gain is already restored.
					fg_ask_heard fm_during "!Was the station audible during the beep test?" || { fg_restore; z_fm stop; return 1; }
					_fm=$Z_FG_HEAR
					fg_ask_heard tone_fmdac "!Was there a steady beep over the station?" || { fg_restore; z_fm stop; return 1; }
					fg_log "route=fm-dac fm=$_fm tone=$Z_FG_HEAR muted=$Z_FG_MUTED"
					fg_restore || { z_fail "protective mute after FM questions failed"; return 1; }
					z_fm stop || { z_fail "FM stop failed"; return 1; }
					Z_FM=0
				else
					fg_ask_heard "route_$_route" "!Did you hear a steady two-second beep?" || { fg_restore; return 1; }
				fi

				fg_mark_heard 43 20 "$_route"
				if [ "$Z_FG_OK" = 1 ]; then
					Z_NOTE="$Z_NOTE route=$_route"
					break
				fi
			done
			fg_log "stage=E method1_observe production_dtb=unchanged hpcom_linux_dapm=separate electrical=unverified"
		fi
	fi

	# Confirm only the first sustained result. A negative answer ends the run.
	if [ "$Z_FG_OK" = 1 ]; then
		fg_need_consent "!Replay the same sound once to confirm?
Only a steady beep counts. SKIP leaves it unconfirmed."
		_gc=$?
		if [ "$_gc" != 0 ]; then
			[ "$_gc" = 1 ] && return 1
			Z_FG_OK=0
			Z_RES=OBSERVED; Z_NOTE="$Z_NOTE unconfirmed"; Z_ASKED=1
			fg_log "unconfirmed confirm_consent=$Z_HIT"
			return 0
		fi
		if [ "$Z_FG_ROUTE" = fm-dac ]; then
			z_fm_up || return 1
		fi
		fg_play "$Z_FG_DVOL" "$Z_FG_HP" "$Z_FG_ROUTE" || { fg_restore; return 1; }
		if [ "$Z_FG_ROUTE" = fm-dac ]; then
			fg_ask_heard fm_during "!Was the station audible during the confirmation beep?" || { fg_restore; z_fm stop; return 1; }
			_fm=$Z_FG_HEAR
		fi
		fg_ask_heard confirm "!Did you hear the steady beep again?
A click alone is CLICK ONLY. Unsure? Tap SKIP." || {
			if [ "$Z_HIT" = skip ]; then
				Z_FG_OK=0
				Z_RES=OBSERVED
				Z_NOTE="$Z_NOTE unconfirmed"
				Z_ASKED=1
				fg_log "unconfirmed repeat=skip"
				[ "$Z_FG_ROUTE" = fm-dac ] && { fg_restore; z_fm stop; }
				return 0
			fi
			[ "$Z_FG_ROUTE" = fm-dac ] && { fg_restore; z_fm stop; }
			return 1
		}
		[ "$Z_FG_ROUTE" = fm-dac ] && { fg_restore; z_fm stop; Z_FM=0; }
		case "$Z_FG_HEAR" in
		heard)
			echo "dvol=$Z_FG_DVOL hpvol=$Z_FG_HP mixer=$((63 - Z_FG_DVOL)) route=$Z_FG_ROUTE hear=heard" > "$LOGROOT/audio.fgain.success" || note_log_fail ;;
		*) Z_FG_OK=0; Z_RES=OBSERVED; Z_NOTE="$Z_NOTE conflicting_hearing_answers first=heard confirm=$Z_FG_HEAR"; Z_ASKED=1
			fg_log "unconfirmed repeat=$Z_FG_HEAR first=heard"; return 0 ;;
		esac
	fi
	fg_log "done ok=$Z_FG_OK blip=$Z_FG_BLIP restored=1"
	Z_NOTE="$Z_NOTE ref=$_ref ok=$Z_FG_OK blip=$Z_FG_BLIP restored=dvol43_hpvol20"
	fg_classify
	return 0
}

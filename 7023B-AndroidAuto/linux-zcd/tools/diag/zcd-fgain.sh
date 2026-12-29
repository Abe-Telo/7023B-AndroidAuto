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

fg_log() {
	echo "$(z_now) $Z_ID try=$Z_TRY $*" >> "$Z_FGAINLOG" || note_log_fail
	z_cmd "FGAIN $*"
}

fg_restore() {
	z_tx 83 || return 1
	z_audio restore-gain || return 1
	fg_log "restore dvol=43 hpvol=20 user_mute=$Z_USERMUTE"
	return 0
}

fg_ask_heard() {
	z_ask heard "$Z_TITLE" "$2"
	Z_FG_HEAR=$Z_HIT
	z_answer "$1"
	fg_log "heard $1=$Z_FG_HEAR"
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

fg_evidence() {
	_stage=$1
	_dvol=$2
	_hp=$3
	_route=$4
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
	if z_live; then
		_dpc=$(devmem 0x01C23C00 32 2>/dev/null || echo unread)
		_om=$(devmem 0x01C23C20 32 2>/dev/null || echo unread)
	fi
	_alog=$LOGROOT/audio-commands.log
	if [ -f "$_alog" ]; then
		_before=$(sed -n 's/.*REGISTER before-playback DAC_DPC=\([^ ]*\) OM_DACA=\([^ ]*\).*/\1\/\2/p' "$_alog" | tail -n 1)
		_first=$(sed -n 's/.*REGISTER first-running DAC_DPC=\([^ ]*\) OM_DACA=\([^ ]*\).*/\1\/\2/p' "$_alog" | tail -n 1)
		_during=$(sed -n 's/.*REGISTER during-playback DAC_DPC=\([^ ]*\) OM_DACA=\([^ ]*\).*/\1\/\2/p' "$_alog" | tail -n 1)
		_ptr=$(sed -n 's/.*PCM active hw_ptr=\(.*\)/\1/p' "$Z_CMD" 2>/dev/null | tail -n 1)
	fi
	if [ -n "${Z_PLOG:-}" ] && [ -f "$Z_PLOG" ]; then
		_req=$(sed -n 's/^ZCD_PLAY requested=\([0-9]*\) accepted=\([0-9]*\).*/\1/p' "$Z_PLOG" | tail -n 1)
		_acc=$(sed -n 's/^ZCD_PLAY requested=\([0-9]*\) accepted=\([0-9]*\).*/\2/p' "$Z_PLOG" | tail -n 1)
		grep -q 'drain=OK' "$Z_PLOG" && _drain=OK || _drain=FAIL
		_xrun=$(sed -n 's/.*xruns=\([0-9]*\).*/\1/p' "$Z_PLOG" | tail -n 1)
		_dur=2000
	fi
	_aux=$(cat "$LOGROOT/audio.vol" 2>/dev/null || echo 20)
	_fields=$(fg_om_fields "$_om")
	fg_log "evidence test=$Z_ID try=$Z_TRY stage=$_stage src=0x49 mod=0x4D mcu=0x83/0x84 aux=$_aux bal=$Z_BAL fad=$Z_FAD mixer=$((63 - _dvol)) dvol=$_dvol hpvol=$_hp route=$_route DAC_DPC=$_dpc OM_DACA=$_om $_fields before=${_before:-unread} first=${_first:-unread} during=${_during:-unread} requested=${_req:-unknown} accepted=${_acc:-unknown} ptr=${_ptr:-unknown} duration_ms=${_dur:-unknown} drain=${_drain:-unknown} xruns=${_xrun:-unknown} hear=${Z_FG_HEAR:-none} restore=pending"
	z_audio snapshot "fgain-$_stage" || true
}

fg_play() {
	_dvol=$1
	_hp=$2
	_route=${3:-dac}
	Z_ROUTE=$_route
	Z_BAL=15
	Z_FAD=15
	z_busy "FACTORY GAIN COMPARISON
DVOL $_dvol  HPVOL $_hp  ROUTE $_route"
	z_arm audio || return 1
	z_tx 83 || { z_fail "MCU mute failed"; return 1; }
	if [ "$_dvol" = 43 ] && [ "$_hp" = 20 ] && [ "$_route" != fm-dac ]; then
		z_audio prepare-codec || { z_fail "codec preparation failed"; return 1; }
		z_audio restore-media || { z_fail "factory media restoration failed"; return 1; }
	elif [ "$_route" = fm-dac ]; then
		z_audio prepare-fm-dac || { z_fail "FM DAC mix preparation failed"; return 1; }
	else
		Z_GAIN=1
		z_audio gain-fgain "$_dvol" "$_hp" || { Z_GAIN=0; z_fail "gain step dvol=$_dvol hpvol=$_hp failed"; return 1; }
		Z_GAIN=0
	fi
	z_cmd "ROUTE base=0x49 final=0x4D loudness=off aux_vol=$Z_VOL0 dvol=$_dvol hpvol=$_hp route=$_route"
	if [ "$Z_USERMUTE" = 1 ]; then
		fg_log "user mute preserved; 0x84 not sent"
	else
		z_tx 84 || { z_fail "MCU unmute failed"; return 1; }
	fi
	z_play_start 1 || { z_fail "playback did not become active"; return 1; }
	z_play_end || { z_fail "playback or drain not verified"; return 1; }
	fg_evidence play "$_dvol" "$_hp" "$_route"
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
	Z_NOTE="factory_gain"
	fg_log "start stages=A-F dvol=43 hpvol=20 aux_vol=20 production_gain=unchanged"

	# Stage A. Known working speaker baseline.
	z_bt_setup audio || return 1
	fg_ask_heard bt_base "!A. IS BLUETOOTH MUSIC AUDIBLE?
This is the known speaker baseline. BLIP ONLY is not a sustained tone." || return 1
	_bt=$Z_FG_HEAR
	fg_log "stage=A bt=$_bt"
	z_tx 83 || { z_fail "MCU mute failed"; return 1; }
	z_aux plan-mute || { z_fail "AuxDevice mute failed"; return 1; }
	z_tx 88 || fg_log "bt pause 0x88 not confirmed"
	fg_log "stage=A bluetooth isolated"

	# Stage B. Existing Linux reference.
	fg_play 43 20 dac || return 1
	fg_ask_heard linux_ref "!B. DID YOU HEAR THE LINUX TONE?
Reference gain DVOL 43 HPVOL 20. HEARD means a sustained tone." || { fg_restore; return 1; }
	_ref=$Z_FG_HEAR
	fg_restore || { z_fail "reference restoration failed"; return 1; }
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
				fg_ask_heard "digital_$_dvol" "!C. DID YOU HEAR A SUSTAINED TONE?
DVOL $_dvol mixer $((63 - _dvol))" || { fg_restore; return 1; }
				fg_restore || { z_fail "digital restoration failed"; return 1; }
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
				fg_ask_heard "analog_$_hp" "!D. DID YOU HEAR A SUSTAINED TONE?
HPVOL $_hp DVOL 43" || { fg_restore; return 1; }
				fg_restore || { z_fail "analog restoration failed"; return 1; }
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
					fg_ask_heard fm_during "!E. WAS FM STILL AUDIBLE?" || { fg_restore; return 1; }
					_fm=$Z_FG_HEAR
					fg_ask_heard tone_fmdac "!E. DID YOU HEAR THE LINUX TONE OVER FM?" || { fg_restore; return 1; }
					fg_log "route=fm-dac fm=$_fm tone=$Z_FG_HEAR"
					z_fm stop || true
					Z_FM=0
				else
					fg_ask_heard "route_$_route" "!E. DID YOU HEAR THE LINUX TONE ON $_route?" || { fg_restore; return 1; }
				fi
				fg_restore || { z_fail "route restoration failed"; return 1; }
				fg_mark_heard 43 20 "$_route"
				if [ "$Z_FG_OK" = 1 ]; then
					Z_NOTE="$Z_NOTE route=$_route"
					break
				fi
			done
			fg_log "stage=E method1_observe production_dtb=unchanged hpcom_linux_dapm=separate electrical=unverified"
		fi
	fi

	# Stage F. Confirmation only after a sustained HEARD, and only with consent.
	if [ "$Z_FG_OK" = 1 ]; then
		fg_need_consent "!F. CONFIRM THE SUCCESSFUL LINUX CONFIGURATION?
Repeats DVOL $Z_FG_DVOL HPVOL $Z_FG_HP on $Z_FG_ROUTE, then left, right, mute and Bluetooth restore.
Gain returns to DVOL 43 HPVOL 20 before other sources."
		_gc=$?
		if [ "$_gc" = 1 ]; then
			fg_restore
			return 1
		fi
		if [ "$_gc" = 0 ]; then
			fg_play "$Z_FG_DVOL" "$Z_FG_HP" "$Z_FG_ROUTE" || { fg_restore; return 1; }
			fg_ask_heard confirm "!F. WAS THAT A SUSTAINED TONE, NOT ONLY A BLIP?" || { fg_restore; return 1; }
			[ "$Z_FG_HEAR" = heard ] || Z_FG_OK=0
			fg_restore || { z_fail "confirmation restoration failed"; return 1; }
			Z_ROUTE=left
			fg_play "$Z_FG_DVOL" "$Z_FG_HP" left || { fg_restore; return 1; }
			fg_ask_heard left "!F. DID YOU HEAR THE LEFT TONE?" || { fg_restore; return 1; }
			fg_restore || { z_fail "left restoration failed"; return 1; }
			Z_ROUTE=right
			fg_play "$Z_FG_DVOL" "$Z_FG_HP" right || { fg_restore; return 1; }
			fg_ask_heard right "!F. DID YOU HEAR THE RIGHT TONE?" || { fg_restore; return 1; }
			fg_restore || { z_fail "right restoration failed"; return 1; }
			fg_play "$Z_FG_DVOL" "$Z_FG_HP" dac || { fg_restore; return 1; }
			z_tx 83 || { fg_restore; z_fail "MCU mute failed"; return 1; }
			z_busy "MUTED"
			if [ "$Z_USERMUTE" != 1 ]; then
				z_tx 84 || { fg_restore; z_fail "MCU unmute failed"; return 1; }
			fi
			fg_ask_heard mute "!F. DID MUTE AND UNMUTE WORK?" || { fg_restore; return 1; }
			fg_ask_heard knob "!F. DID THE VOLUME KNOB CHANGE THE TONE?" || { fg_restore; return 1; }
			fg_restore || { z_fail "mute restoration failed"; return 1; }
			z_bt_setup audio || { z_fail "Bluetooth restoration failed"; return 1; }
			fg_ask_heard source "!F. AFTER THE SOURCE CHANGE, IS AUDIO STILL PRESENT?" || { fg_restore; return 1; }
			fg_ask_heard bt_back "!F. IS BLUETOOTH MUSIC AUDIBLE AGAIN?" || return 1
			fg_log "stage=F confirm=$Z_FG_OK dvol=$Z_FG_DVOL hpvol=$Z_FG_HP route=$Z_FG_ROUTE saved=diagnostic_only production_gain=unchanged"
			echo "dvol=$Z_FG_DVOL hpvol=$Z_FG_HP mixer=$((63 - Z_FG_DVOL)) route=$Z_FG_ROUTE hear=heard" > "$LOGROOT/audio.fgain.success" || true
		fi
	fi

	fg_restore || { z_fail "final gain restoration failed"; return 1; }
	fg_log "done ok=$Z_FG_OK blip=$Z_FG_BLIP restored=1"
	Z_NOTE="$Z_NOTE bt=$_bt ref=$_ref ok=$Z_FG_OK blip=$Z_FG_BLIP restored=dvol43_hpvol20"
	fg_classify
	return 0
}

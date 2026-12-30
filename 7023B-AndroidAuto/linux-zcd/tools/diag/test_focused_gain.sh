#!/bin/sh
# Host sh test of the real gain flow with stubs. This is not an ARM BusyBox run.
# No hardware, UART, I2C, SPI or SD card is touched.
set -eu
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
LOGROOT=$d Z_TMP=$d ZCD_UI_RETURN=1
printf "REGISTER first-running DAC_DPC=stale OM_DACA=stale\n" > "$d/audio-commands.log"
Z_TITLE=Linux Z_ID=a_fgain Z_TRY=1 Z_USERMUTE=0 Z_VOL0=20 Z_STOP=0
. "$(dirname "$0")/zcd-fgain.sh"
z_now(){ echo 0; }
z_cmd(){ :; }
z_arm(){ :; }
z_tx(){
	echo "TX $1 muted_ask=${ask_open:-0} raised=${raised:-0}" >> "$d/tx.log"
	case "$1" in 83|84) ;; *) exit 2;; esac
}
z_busy(){ :; }
z_live(){ return 1; }
z_answer(){ :; }
z_fail(){ Z_RES=FAILED; Z_NOTE="$Z_NOTE $*"; return 1; }
z_fm_up(){ fm_up=1; return 0; }
z_fm(){ fm_up=0; return 0; }
z_audio(){
	echo "AUDIO $*" >> "$d/audio.log"
	case "$1" in
	gain-fgain) raised=1 ;;
	restore-gain) raised=0; muted=1 ;;
	restore-gain-keep) raised=0 ;;
	esac
	return 0
}
z_play_start(){ plays=$((plays+1)); }
z_play_end(){ [ "$1" = all ]; }
z_ask(){
	ask_open=1
	[ "${raised:-0}" = 0 ] || exit 3
	echo "ASK layout=$1 muted=${muted:-0} raised=${raised:-0}" >> "$d/ask.log"
	case "$1" in
	consent) Z_HIT=run ;;
	tone|heard)
		answers=$((answers+1))
		case ${answers_mode:-digital} in
		digital)
			case $answers in
			1) Z_HIT=blip ;;
			2) Z_HIT=heard ;;
			3) Z_HIT=$answer ;;
			*) exit 4 ;;
			esac ;;
		conflict)
			case $answers in
			1) Z_HIT=heard ;;
			2) Z_HIT=notheard ;;
			*) exit 4 ;;
			esac ;;
		skipconfirm)
			case $answers in
			1) Z_HIT=heard ;;
			2) Z_HIT=skip ;;
			*) exit 4 ;;
			esac ;;
		back)
			Z_HIT=back ;;
		stop)
			Z_HIT=stop ;;
		fm)
			case $answers in
			1) Z_HIT=notheard ;;
			*) Z_HIT=${fm_hit:-heard} ;;
			esac ;;
		esac ;;
	*) exit 5 ;;
	esac
	ask_open=0
}

# Original focused success and conflict paths.
for answer in heard notheard blip skip; do
	plays=0 answers=0 raised=0 answers_mode=digital
	a_fgain || [ "$answer" = skip ]
	[ "$plays" = 3 ] && [ "$answers" = 3 ] || exit 6
	if [ "$answer" = heard ]; then
		[ "$Z_RES" = HEARD ]
		grep -q "dvol=40 hpvol=20" "$d/audio.fgain.success"
	else
		[ "$Z_RES" != HEARD ]
		[ ! -e "$d/audio.fgain.success" ]
	fi
done
if grep -q stale "$d/audio-fgain.log"; then exit 7; fi

# HEARD then SILENCE is not success. Previous success cannot represent a new run.
echo "dvol=40 hpvol=20 mixer=23 route=dac hear=heard" > "$d/audio.fgain.success"
plays=0 answers=0 raised=0 answers_mode=conflict
a_fgain
[ "$Z_RES" != HEARD ]
[ ! -e "$d/audio.fgain.success" ] || exit 8

# HEARD then SKIP stays unconfirmed.
plays=0 answers=0 raised=0 answers_mode=skipconfirm
a_fgain
[ "$Z_RES" != HEARD ]
[ ! -e "$d/audio.fgain.success" ] || exit 9

# BACK and STOP never create success.
for answers_mode in back stop; do
	plays=0 answers=0 raised=0
	a_fgain || true
	[ ! -e "$d/audio.fgain.success" ] || exit 10
done

# Elevated evidence is sampled while raised, then restored before asking.
plays=0 answers=0 raised=0 answers_mode=digital answer=heard
: > "$d/audio.log"
a_fgain
grep -q 'snapshot=elevated' "$d/audio-fgain.log" || exit 11
grep -q 'snapshot=after_restore' "$d/audio-fgain.log" || exit 12
grep -q 'restore-gain' "$d/audio.log" || exit 13

# Interruption injection against the real script.
for why in player diag mcu mixer restore call reverse bt; do
	plays=0 answers=0 raised=0 answers_mode=digital answer=heard
	ZCD_FGAIN_INTERRUPT=$why
	a_fgain || true
	[ ! -e "$d/audio.fgain.success" ] || exit 14
	[ "${raised:-0}" = 0 ] || exit 15
done
unset ZCD_FGAIN_INTERRUPT

# FM mixed tone: restore gain without 0x83, ask station vs Linux tone, then mute.
plays=0 answers=0 raised=0 muted=0 answers_mode=fm fm_hit=heard
: > "$d/tx.log"
: > "$d/audio.log"
: > "$d/ask.log"
z_fm_up
fg_play 43 20 fm-dac
grep -q 'restore-gain-keep' "$d/audio.log" || exit 16
grep -q 'restore-gain$' "$d/audio.log" && exit 17
fg_ask_heard fm_during "!Was the station audible during the beep test?"
fg_ask_heard tone_fmdac "!Was there a steady beep over the station?"
grep -q 'ASK layout=heard muted=0' "$d/ask.log" || exit 18
grep -q 'ASK layout=tone muted=0' "$d/ask.log" || exit 19
grep -q 'TX 83 muted_ask=1' "$d/tx.log" && exit 20
fg_restore
grep -q 'TX 83 muted_ask=0' "$d/tx.log" || exit 21
z_fm stop

_sh=$(readlink /proc/$$/exe 2>/dev/null || true)
case "$_sh" in
*busybox*|*qemu-arm*) echo "FOCUSED_GAIN_ARM_BUSYBOX_OK shell=$_sh" ;;
*) echo "FOCUSED_GAIN_HOST_SH_OK not_arm_busybox=1" ;;
esac
echo FOCUSED_GAIN_OK

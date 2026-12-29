#!/bin/sh
# Test the real gain flow with no hardware or persistent device files.
set -eu
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
LOGROOT=$d Z_TMP=$d ZCD_UI_RETURN=1
printf "REGISTER first-running DAC_DPC=stale OM_DACA=stale\n" > "$d/audio-commands.log"
Z_TITLE=Linux Z_ID=a_fgain Z_TRY=1 Z_USERMUTE=0 Z_VOL0=20
. "$(dirname "$0")/zcd-fgain.sh"
z_now(){ echo 0; }
z_cmd(){ :; }
z_arm(){ :; }
z_tx(){ case "$1" in 83|84) ;; *) exit 2;; esac; }
z_busy(){ :; }
z_live(){ return 1; }
z_answer(){ :; }
z_audio(){
	case "$1" in
	gain-fgain) raised=1 ;;
	restore-gain) raised=0 ;;
	esac
	return 0
}
z_play_start(){ plays=$((plays+1)); }
z_play_end(){ [ "$1" = all ]; }
z_ask(){
	[ "$raised" = 0 ] || exit 3
	case "$1" in
	consent) Z_HIT=run ;;
	tone)
		answers=$((answers+1))
		case $answers in
		1) Z_HIT=blip ;;
		2) Z_HIT=heard ;;
		3) Z_HIT=$answer ;;
		*) exit 4 ;;
		esac ;;
	*) exit 5 ;;
	esac
}
for answer in heard notheard blip skip; do
	plays=0 answers=0 raised=0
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
echo FOCUSED_GAIN_OK

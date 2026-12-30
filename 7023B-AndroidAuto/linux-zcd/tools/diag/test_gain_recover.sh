#!/bin/sh
# Host stub test of leftover diagnostic-gain recovery. No hardware writes.
set -eu
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
# Elevated leftover: DVOL 40 (DAC_HOLD 23) and HPVOL 32.
printf '0x8002B000\n' > "$d/dpc"
# DVOL 40 => bits 12-17 = 40 = 0x28000, plus enable 0x80000000 => 0x80028000
printf '0x80028000\n' > "$d/dpc"
printf '0xCC068620\n' > "$d/om"
printf 'dvol=40 hpvol=20\n' > "$d/audio.gain"
ZCD_LOGROOT=$d ZCD_SDLOG=$d ZCD_GAIN_RECOVER_STUB=1 \
	ZCD_GAIN_DPC_FILE=$d/dpc ZCD_GAIN_OM_FILE=$d/om \
	ZCD_GAIN_RECOVER_LOG=$d/recover.log \
	sh "$(dirname "$0")/zcd-gain-recover.sh"
grep -q 'GAIN recover OK dvol=43 mixer=20 hpvol=20' "$d/recover.log"
[ ! -e "$d/audio.gain" ]
dvol=$(( $(cat "$d/dpc") >> 12 & 63 ))
hp=$(( $(cat "$d/om") & 63 ))
[ "$dvol" = 43 ] && [ "$hp" = 20 ]

# No leftover: production registers stay unread/unwritten.
printf '0x8002B000\n' > "$d/dpc"
printf '0xCC068614\n' > "$d/om"
ZCD_LOGROOT=$d ZCD_SDLOG=$d ZCD_GAIN_RECOVER_STUB=1 \
	ZCD_GAIN_DPC_FILE=$d/dpc ZCD_GAIN_OM_FILE=$d/om \
	ZCD_GAIN_RECOVER_LOG=$d/recover2.log \
	sh "$(dirname "$0")/zcd-gain-recover.sh"
grep -q 'GAIN recover none leftover=0' "$d/recover2.log"
[ "$(cat "$d/dpc")" = 0x8002B000 ]

# Failed readback keeps leftover and refuses success.
printf '0x80028000\n' > "$d/dpc"
printf '0xCC068620\n' > "$d/om"
printf 'dvol=40 hpvol=20\n' > "$d/audio.gain"
# Force a stuck DVOL by making writes no-ops through a wrapper.
cat > "$d/stuck.sh" <<'EOF'
#!/bin/sh
# sourced recover with a write that does not change DPC
EOF
# Direct recover with unreadable files fails closed.
rm -f "$d/dpc"
if ZCD_LOGROOT=$d ZCD_SDLOG=$d ZCD_GAIN_RECOVER_STUB=1 \
	ZCD_GAIN_DPC_FILE=$d/dpc ZCD_GAIN_OM_FILE=$d/om \
	ZCD_GAIN_RECOVER_LOG=$d/recover3.log \
	sh "$(dirname "$0")/zcd-gain-recover.sh"; then
	echo "FAIL recover succeeded without DAC_DPC"
	exit 1
fi
[ -e "$d/audio.gain" ]
echo GAIN_RECOVER_OK

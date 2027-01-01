#!/bin/sh
# Independent leftover diagnostic-gain recovery.
# Restores production DVOL 43 / mixer 20 / HPVOL 20 when audio.gain remains.
# Never raises production gain. Never writes UART, MCU, SPI or PE2.

REV=${ZCD_MENU_REV:-${ZCD_AUDIO_REV:-ZCD7106-20261230-0107R3}}
LOGROOT=${ZCD_LOGROOT:-/ram/$REV}
SDLOG=${ZCD_SDLOG:-/var/log/$REV}
HOST=${ZCD_HOST_TEST:-0}
STUB=${ZCD_GAIN_RECOVER_STUB:-0}
DPCFILE=${ZCD_GAIN_DPC_FILE:-}
OMFILE=${ZCD_GAIN_OM_FILE:-}
LOG=${ZCD_GAIN_RECOVER_LOG:-$LOGROOT/gain-recover.log}

mkdir -p "$LOGROOT" 2>/dev/null || true

log() {
	echo "$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo 0) $*" >> "$LOG" 2>/dev/null || true
	echo "$*"
}

find_gain() {
	for f in "$LOGROOT/audio.gain" "$SDLOG/audio.gain" /var/log/zcd-ui/audio.gain; do
		[ -e "$f" ] && { echo "$f"; return 0; }
	done
	return 1
}

reg_read() {
	if [ "$STUB" = 1 ]; then
		case "$1" in
		0x01C23C00|0x01c23c00) [ -f "$DPCFILE" ] && cat "$DPCFILE" ;;
		0x01C23C20|0x01c23c20) [ -f "$OMFILE" ] && cat "$OMFILE" ;;
		*) return 1 ;;
		esac
		return 0
	fi
	if [ "$HOST" = 1 ]; then
		echo host
		return 0
	fi
	_reg=
	for p in /usr/diag/zcd-reg "${0%/*}/zcd-reg"; do
		[ -x "$p" ] && { _reg=$p; break; }
	done
	[ -n "$_reg" ] || return 1
	"$_reg" read "$1"
}

reg_write() {
	if [ "$STUB" = 1 ]; then
		case "$1" in
		0x01C23C00|0x01c23c00) printf '%s\n' "$2" > "$DPCFILE" ;;
		0x01C23C20|0x01c23c20) printf '%s\n' "$2" > "$OMFILE" ;;
		*) return 1 ;;
		esac
		return 0
	fi
	if [ "$HOST" = 1 ]; then
		return 0
	fi
	_reg=
	for p in /usr/diag/zcd-reg "${0%/*}/zcd-reg"; do
		[ -x "$p" ] && { _reg=$p; break; }
	done
	[ -n "$_reg" ] || return 1
	"$_reg" write "$1" "$2" >/dev/null
}

GAIN=$(find_gain) || {
	log "GAIN recover none leftover=0 production=dvol43_mixer20_hpvol20"
	exit 0
}

if [ "$HOST" = 1 ] && [ "$STUB" != 1 ]; then
	log "GAIN recover host leftover=$GAIN no hardware write"
	exit 0
fi

_dpc=$(reg_read 0x01C23C00) || { log "GAIN recover FAIL unread DAC_DPC"; exit 1; }
_om=$(reg_read 0x01C23C20) || { log "GAIN recover FAIL unread OM_DACA"; exit 1; }
case "$_dpc" in 0x????????|0X????????) ;; *) log "GAIN recover FAIL bad DAC_DPC=$_dpc"; exit 1 ;; esac
case "$_om" in 0x????????|0X????????) ;; *) log "GAIN recover FAIL bad OM_DACA=$_om"; exit 1 ;; esac

_dvol=$((_dpc >> 12 & 63))
_hp=$((_om & 63))
log "GAIN recover leftover=$GAIN dvol=$_dvol hpvol=$_hp DAC_DPC=$_dpc OM_DACA=$_om"

# Production is DVOL 43 / mixer 20 / HPVOL 20. Recovery never writes a louder value.
_want_dvol=43
_want_hp=20
_ndpc=$(printf '0x%08X' $(( (_dpc & ~(63 << 12)) | (_want_dvol << 12) )))
_nom=$(printf '0x%08X' $(( (_om & ~63) | _want_hp )))

if [ "$_want_dvol" -lt 43 ] || [ "$_want_hp" -gt 20 ]; then
	log "GAIN recover FAIL refused raise dvol=$_want_dvol hpvol=$_want_hp"
	exit 1
fi

reg_write 0x01C23C00 "$_ndpc" || { log "GAIN recover FAIL write DAC_DPC"; exit 1; }
reg_write 0x01C23C20 "$_nom" || { log "GAIN recover FAIL write OM_DACA"; exit 1; }

_rd=$(reg_read 0x01C23C00) || { log "GAIN recover FAIL readback DAC_DPC"; exit 1; }
_rh=$(reg_read 0x01C23C20) || { log "GAIN recover FAIL readback OM_DACA"; exit 1; }
_rdvol=$((_rd >> 12 & 63))
_rhp=$((_rh & 63))
if [ "$_rdvol" != 43 ] || [ "$_rhp" != 20 ]; then
	log "GAIN recover FAIL readback dvol=$_rdvol hpvol=$_rhp want=43/20"
	exit 1
fi

rm -f "$GAIN" "$LOGROOT/audio.gain" "$SDLOG/audio.gain" 2>/dev/null || true
if [ -e "$LOGROOT/audio.gain" ] || [ -e "$SDLOG/audio.gain" ]; then
	log "GAIN recover FAIL leftover remains"
	exit 1
fi
log "GAIN recover OK dvol=43 mixer=20 hpvol=20 DAC_DPC=$_rd OM_DACA=$_rh"
exit 0

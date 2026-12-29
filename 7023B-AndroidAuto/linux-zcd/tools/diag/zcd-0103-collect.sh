#!/bin/sh
# Persistent 0103 background collector.
# Observe-only. Does not transmit UART, I2C, GPIO, PE2 or A5.
# Logs stay bounded. The MCU service rotates its own files.

REV=${ZCD_MENU_REV:-ZCD7106-20261228-0105R1}
LOGROOT=${ZCD_LOGROOT:-/ram/$REV}
INTERVAL=${ZCD_COLLECT_SECONDS:-5}
MAX_BYTES=${ZCD_COLLECT_MAX:-393216}
SPILL=${ZCD_MCU_SPILL:-}
LOG=$LOGROOT/collect.log
SEG=0

mkdir -p "$LOGROOT"
: >> "$LOG"

bound() {
	_f=$1
	[ -f "$_f" ] || return 0
	_sz=$(wc -c < "$_f" 2>/dev/null || echo 0)
	[ "$_sz" -gt "$MAX_BYTES" ] || return 0
	SEG=$((SEG + 1))
	if [ -n "$SPILL" ] && cp "$_f" "$SPILL/${_f##*/}.$SEG" 2>/dev/null && sync; then
		: > "$_f"
		echo "COLLECT spilled ${_f##*/} segment=$SEG bytes=$_sz" >> "$LOG"
		return 0
	fi
	cp "$_f" "$_f.prev" 2>/dev/null
	: > "$_f"
	echo "COLLECT rotate ${_f##*/} bytes=$_sz" >> "$LOG"
}

sample() {
	_tid=$(cat "$LOGROOT/collect.testid" 2>/dev/null || echo none)
	_when=$(date '+%Y-%m-%d %H:%M:%S')
	_pe=$(devmem 0x01C208A0 32 2>/dev/null || echo unread)
	_cfg=$(devmem 0x01C20890 32 2>/dev/null || echo unread)
	_om=$(devmem 0x01C23C20 32 2>/dev/null || echo unread)
	_dpc=$(devmem 0x01C23C00 32 2>/dev/null || echo unread)
	_pe11=unread
	_pe2=unread
	case "$_pe" in
	0x*) _pv=$((_pe)); _pe11=$(( (_pv >> 11) & 1 )); _pe2=$(( (_pv >> 2) & 1 )) ;;
	esac
	_hpvol=unread
	case "$_om" in
	0x*) _hpvol=$((_om & 63)) ;;
	esac
	_adc=unread
	if [ -e /sys/bus/platform/devices/1c23400.lradc/driver ]; then
		_adc=$(devmem 0x01C2340C 32 2>/dev/null || echo unread)
	fi
	_pcm=$(head -n 1 /proc/asound/card0/pcm0p/sub0/status 2>/dev/null | tr -d ' ')
	_usb=$(ls /sys/bus/usb/devices 2>/dev/null | tr '\n' ',')
	_mem=$(awk '/^MemAvailable:/{print $2}' /proc/meminfo 2>/dev/null)
	_ram=$(df -k /ram 2>/dev/null | awk 'NR==2{print $3}')
	echo "COLLECT $_when test=$_tid PE_DAT=$_pe PE_CFG0=$_cfg PE11=$_pe11 PE2=$_pe2 DAC_DPC=$_dpc OM_DACA=$_om hpvol=$_hpvol lradc=$_adc pcm=${_pcm:-none} usb=${_usb:-none} mem_kb=${_mem:-unread} ram_used_kb=${_ram:-unread} registers_written=0" >> "$LOG"
	for _n in collect.log menu.log audio-commands.log fm-commands.log camera-preview.log helper.err observations.log; do
		bound "$LOGROOT/$_n"
	done
}

if [ "${1:-}" = once ]; then
	sample
	exit 0
fi

echo "COLLECT start interval=$INTERVAL max=$MAX_BYTES" >> "$LOG"
_nap=
trap '[ -n "$_nap" ] && kill "$_nap" 2>/dev/null; exit 0' TERM INT
while true; do
	sample
	sleep "$INTERVAL" &
	_nap=$!
	wait "$_nap"
done

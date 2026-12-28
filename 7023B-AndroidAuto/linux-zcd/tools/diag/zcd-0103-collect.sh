#!/bin/sh
# Persistent 0103 background collector.
# Observe-only. Does not transmit UART, I2C, GPIO, PE2 or A5.
# Logs stay bounded. Private phone, contact, media and Bluetooth identity
# text is not written here.

REV=${ZCD_MENU_REV:-ZCD7106-20261228-0103}
LOGROOT=${ZCD_LOGROOT:-/ram/$REV}
HOST=${ZCD_HOST_TEST:-0}
INTERVAL=${ZCD_COLLECT_SECONDS:-2}
MAX_BYTES=${ZCD_COLLECT_MAX:-262144}
LOG=$LOGROOT/collect.log
MARK=$LOGROOT/collect.testid

mkdir -p "$LOGROOT"
: >> "$LOG"

bound() {
	_f=$1
	[ -f "$_f" ] || return 0
	_sz=$(wc -c < "$_f" 2>/dev/null || echo 0)
	if [ "$_sz" -gt "$MAX_BYTES" ]; then
		mv "$_f" "$_f.1" 2>/dev/null || true
		: > "$_f"
		echo "COLLECT rotate $_f bytes=$_sz" >> "$LOG"
	fi
}

stamp() {
	date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date
}

decode_om() {
	_om=$1
	case "$_om" in
	0x*|0X*)
		_v=$((_om))
		_hp=$(( (_v >> 26) & 3 ))
		_dac=$(( (_v >> 23) & 1 ))
		echo "om_hp=$_hp om_dac=$_dac"
		;;
	*)
		echo "om_hp=unread om_dac=unread"
		;;
	esac
}

sample() {
	_tid=$(cat "$MARK" 2>/dev/null || echo none)
	_when=$(stamp)
	if [ "$HOST" = 1 ]; then
		echo "COLLECT $_when test=$_tid host-test PE_DAT=host PE11=unread PE2=unread OM_DACA=host pcm=host usb=host mem=host" >> "$LOG"
		return 0
	fi
	_pe=$(devmem 0x01C208A0 32 2>/dev/null || echo unread)
	_cfg=$(devmem 0x01C20890 32 2>/dev/null || echo unread)
	_om=$(devmem 0x01C23C20 32 2>/dev/null || echo unread)
	_dpc=$(devmem 0x01C23C00 32 2>/dev/null || echo unread)
	_pe11=unread
	_pe2=unread
	case "$_pe" in
	0x*|0X*)
		_pv=$((_pe))
		_pe11=$(( (_pv >> 11) & 1 ))
		_pe2=$(( (_pv >> 2) & 1 ))
		;;
	esac
	_pcm=none
	if [ -r /proc/asound/card0/pcm0p/sub0/status ]; then
		_pcm=$(awk '/^state:/{print $2}' /proc/asound/card0/pcm0p/sub0/status 2>/dev/null || echo unread)
	fi
	_usb=$(ls /sys/bus/usb/devices 2>/dev/null | tr '\n' ',' )
	_mem=$(awk '/MemAvailable:/{print $2}' /proc/meminfo 2>/dev/null || echo unread)
	_adc=unread
	if [ -d /sys/bus/iio/devices ]; then
		_adc=$(ls /sys/bus/iio/devices 2>/dev/null | tr '\n' ',')
	fi
	_fields=$(decode_om "$_om")
	_hpvol=unread
	_hpcom=unread
	_compten=unread
	case "$_om" in
	0x*|0X*)
		_ov=$((_om))
		_hpvol=$((_ov & 63))
		_hpcom=$(( (_ov >> 22) & 3 ))
		_compten=$(( (_ov >> 21) & 1 ))
		;;
	esac
	echo "COLLECT $_when test=$_tid PE_DAT=$_pe PE_CFG0=$_cfg PE11=$_pe11 PE2=$_pe2 DAC_DPC=$_dpc OM_DACA=$_om $_fields hpvol=$_hpvol hpcom=$_hpcom compten=$_compten pcm=$_pcm adc=$_adc usb=${_usb:-none} mem_kb=$_mem registers_written=0" >> "$LOG"
	if [ -f "$LOGROOT/mcu-svc.log" ]; then
		tail -n 3 "$LOGROOT/mcu-svc.log" 2>/dev/null | sed 's/^/COLLECT MCU /' >> "$LOG"
	fi
	bound "$LOG"
	bound "$LOGROOT/mcu-svc.log"
	bound "$LOGROOT/menu.log"
	bound "$LOGROOT/audio-commands.log"
}

if [ "${1:-}" = once ]; then
	sample
	exit 0
fi

echo "COLLECT start interval=$INTERVAL max=$MAX_BYTES" >> "$LOG"
while true; do
	sample
	sleep "$INTERVAL"
done

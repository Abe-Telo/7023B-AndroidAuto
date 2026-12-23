#!/bin/sh
# Interactive hardware diagnostic menu for ZCD7106.
# Multiple tests can run in one boot. Listen-only for UART/MCU/Bluetooth.
# Does not transmit unidentified commands. Does not write SPI or MCU.
# Does not replay 0084 tones. MCU 0x83/0x84 stay unsent.

REV=${ZCD_MENU_REV:-ZCD7106-20261222-0087}
BOOTMNT=${ZCD_BOOTMNT:-/mnt/zcd-boot}

if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
	LOGROOT=${ZCD_LOGROOT:-/tmp/zcd-menu-log}
	BOOTMNT=${ZCD_BOOTMNT:-/tmp/zcd-menu-boot}
else
	LOGROOT=/var/log/$REV
fi

LOG=$LOGROOT/menu.log
mkdir -p "$LOGROOT"
: > "$LOG"

screen() {
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		printf '%s\n' "$*" >> "$LOGROOT/screen.log"
		return 0
	fi
	printf '\033[2J\033[H' > /dev/tty0 2>/dev/null || true
	printf '%s\n' "$*" > /dev/tty0 2>/dev/null || true
}

log() {
	echo "$*" >> "$LOG"
	echo "$*"
}

helper_path() {
	_name=$1
	if [ -x "$BOOTMNT/$_name" ]; then
		echo "$BOOTMNT/$_name"
	elif [ -x "/usr/bin/$_name" ]; then
		echo "/usr/bin/$_name"
	fi
}

run_fm() {
	log "MENU FM"
	screen "FM RADIO
Observe and approved 106.7 path
No seek until approved"
	_id=$(helper_path zcd-fm-identify.sh)
	if [ -n "$_id" ]; then
		/bin/sh "$_id" >> "$LOG" 2>&1 || log "fm identify failed"
	else
		log "zcd-fm-identify missing"
	fi
	_test=$(helper_path zcd-fm-test.sh)
	if [ -n "$_test" ]; then
		log "FM execute remains the approved 0086 106.7 path"
		if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
			log "host-test FM menu skips live tuner writes"
		fi
	fi
	log "STEP OK fm"
}

run_bt() {
	log "MENU BLUETOOTH"
	screen "BLUETOOTH
Listen-only
No unverified commands"
	ls /sys/class/bluetooth >> "$LOG" 2>/dev/null || log "no bluetooth class"
	_listen=$(helper_path zcd-uart-listen)
	if [ -n "$_listen" ] && [ "${ZCD_HOST_TEST:-0}" != 1 ]; then
		if [ -c /dev/ttyS1 ]; then
			"$_listen" --listen /dev/ttyS1 --seconds 3 >> "$LOG" 2>&1 || log "bt uart0 listen failed"
		else
			log "ttyS1 missing"
		fi
		if [ -c /dev/ttyS2 ]; then
			"$_listen" --listen /dev/ttyS2 --seconds 3 >> "$LOG" 2>&1 || log "bt uart2 listen failed"
		else
			log "ttyS2 missing"
		fi
	else
		log "bt listen host-test or device missing"
	fi
	log "no Bluetooth UART bytes transmitted"
	log "STEP OK bt"
}

run_audio() {
	log "MENU AUDIO"
	screen "AUDIO
Observe mixer and mute path
No MCU 0x83/0x84
No 0084 tones"
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		log "tinymix host-test"
	else
		tinymix -D 0 contents >> "$LOG" 2>/dev/null || log "tinymix failed"
	fi
	log "cabin sound: software cannot observe the speakers"
	log "STEP OK audio"
}

run_controls() {
	log "MENU CONTROLS"
	screen "PHYSICAL CONTROLS
Watch GPIO and input
Press panel keys"
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		log "gpio host-test"
	else
		echo "PA_DAT=$(devmem 0x01C20810 32)" >> "$LOG"
		echo "PE_DAT=$(devmem 0x01C208A0 32)" >> "$LOG"
		echo "PF_DAT=$(devmem 0x01C208C4 32)" >> "$LOG"
		ls /dev/input >> "$LOG" 2>/dev/null || true
	fi
	log "STEP OK controls"
}

run_touch() {
	log "MENU TOUCH"
	screen "TOUCHSCREEN
Touch the glass"
	if [ -e /dev/input/event1 ] || [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		log "touch device event1 present or host-test"
	else
		log "touch device event1 missing"
	fi
	log "STEP OK touch"
}

run_camera() {
	log "MENU CAMERA"
	screen "REVERSE CAMERA
Observe only"
	ls /sys/class/video4linux >> "$LOG" 2>/dev/null || log "no video4linux class"
	log "STEP OK camera"
}

run_usb_mcu() {
	log "MENU USB MCU"
	screen "USB AND MCU
Listen-only UART
No transmit"
	_usb=$(helper_path usb-observe)
	if [ -n "$_usb" ]; then
		/bin/sh "$_usb" >> "$LOG" 2>&1 || log "usb-observe failed"
	else
		ls /sys/bus/usb/devices >> "$LOG" 2>/dev/null || true
	fi
	_listen=$(helper_path zcd-uart-listen)
	if [ -n "$_listen" ]; then
		if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
			if [ -f "$BOOTMNT/uart2-sample.bin" ]; then
				"$_listen" --file "$BOOTMNT/uart2-sample.bin" >> "$LOG" 2>&1 || true
			else
				log "listen-only host-test"
			fi
		else
			if [ -c /dev/ttyS1 ]; then
				"$_listen" --listen /dev/ttyS1 --seconds 3 >> "$LOG" 2>&1 || log "uart0 listen failed"
			else
				log "ttyS1 missing"
			fi
			if [ -c /dev/ttyS2 ]; then
				"$_listen" --listen /dev/ttyS2 --seconds 3 >> "$LOG" 2>&1 || log "uart2 listen failed"
			else
				log "ttyS2 missing"
			fi
		fi
	fi
	log "no MCU UART bytes transmitted"
	log "STEP OK usb-mcu"
}

show_menu() {
	screen "ZCD7106 MENU $REV
1 FM  2 BT  3 AUDIO
4 CONTROLS  5 TOUCH
6 CAMERA  7 USB/MCU
8 FINISH"
}

run_choice() {
	case "$1" in
	1|fm) run_fm ;;
	2|bt) run_bt ;;
	3|audio) run_audio ;;
	4|controls) run_controls ;;
	5|touch) run_touch ;;
	6|camera) run_camera ;;
	7|usb|mcu|usb-mcu) run_usb_mcu ;;
	8|finish) return 1 ;;
	*) log "ignored choice $1" ;;
	esac
	return 0
}

finish_menu() {
	log "MENU FINISH"
	sync
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		log "SAFE TO REMOVE only after RAM detach"
		return 0
	fi
	_finish=$(helper_path zcd-ram-finish.bin)
	if [ -z "$_finish" ]; then
		screen "POWER OFF THE RADIO
DO NOT REMOVE THE SD CARD"
		return 0
	fi
	mkdir -p /ram/finish
	if ! mount -t tmpfs -o size=4M,mode=0755 tmpfs /ram/finish; then
		screen "POWER OFF THE RADIO
DO NOT REMOVE THE SD CARD"
		return 0
	fi
	cp "$_finish" /ram/finish/zcd-ram-finish
	chmod 755 /ram/finish/zcd-ram-finish
	sync
	exec /ram/finish/zcd-ram-finish
}

if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
	show_menu
	for _choice in ${ZCD_MENU_SCRIPT:-1 2 3 4 5 6 7 8}; do
		run_choice "$_choice" || break
	done
	finish_menu
	exit 0
fi

read_touch_choice() {
	_touch=$(helper_path zcd-touch-choice)
	if [ -n "$_touch" ]; then
		"$_touch" 2>/dev/null || true
	fi
}

while true; do
	show_menu
	_choice=$(read_touch_choice)
	if [ -z "$_choice" ]; then
		continue
	fi
	run_choice "$_choice" || break
done
finish_menu

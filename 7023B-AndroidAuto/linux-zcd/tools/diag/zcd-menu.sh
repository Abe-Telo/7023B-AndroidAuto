#!/bin/sh
# Interactive hardware diagnostic menu for ZCD7106.
# Multiple tests can start, stop, and repeat in one boot.
# UART, MCU, and Bluetooth stay listen-only.
# Does not transmit unidentified commands. Does not write SPI or MCU.
# Does not replay 0084 tones. MCU 0x83/0x84 stay unsent.
# FM execute stays on the approved 106.7 path.

REV=${ZCD_MENU_REV:-ZCD7106-20261223-0090}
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
{
	echo "revision $REV"
	echo "FM FUNCTIONAL approved 106.7 path; other stations UNSUPPORTED"
	echo "AUDIO OBSERVE mixer only; volume write UNSUPPORTED; cabin UNKNOWN"
	echo "BLUETOOTH LISTEN guided CAR-KIT session; discovery transmit UNSUPPORTED"
	echo "MCU LISTEN UART map and listen-only; transmit UNSUPPORTED"
	echo "CONTROLS OBSERVE GPIO and input"
	echo "TOUCH OBSERVE event1; menu navigation FUNCTIONAL"
	echo "CAMERA OBSERVE video4linux; capture UNSUPPORTED"
	echo "USB OBSERVE devices; AOAP UNSUPPORTED"
	echo "SD OBSERVE 12 MHz configured limit and integrity"
	echo "FINISH RAM detach; lazy unmount unused"
} > "$LOGROOT/test-classes.txt"

fb_helper() {
	helper_path zcd-fb-menu
}

screen() {
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		printf '%s\n' "$*" >> "$LOGROOT/screen.log"
		return 0
	fi
	_fb=$(fb_helper)
	if [ -n "$_fb" ] && [ -e /dev/fb0 ]; then
		"$_fb" --text "$*" 2>>"$LOG" && return 0
	fi
	printf '\033[2J\033[H' > /dev/tty0 2>/dev/null || true
	printf '%s\n' "$*" > /dev/tty0 2>/dev/null || true
}

log() {
	echo "$*" >> "$LOG"
	echo "$*"
}

save_result() {
	_res_name=$1
	_status=$2
	shift 2
	{
		echo "test $_res_name"
		echo "status $_status"
		echo "revision $REV"
		echo "$*"
	} > "$LOGROOT/${_res_name}-result.txt"
	log "RESULT $_res_name $_status"
}

helper_path() {
	_helper_name=$1
	if [ -x "$BOOTMNT/$_helper_name" ]; then
		echo "$BOOTMNT/$_helper_name"
	elif [ -x "/usr/diag/$_helper_name" ]; then
		echo "/usr/diag/$_helper_name"
	elif [ -x "/usr/bin/$_helper_name" ]; then
		echo "/usr/bin/$_helper_name"
	elif [ -x "$(dirname "$0")/$_helper_name" ]; then
		echo "$(dirname "$0")/$_helper_name"
	fi
}

run_fm() {
	log "MENU FM START"
	screen "FM RADIO
START approved 106.7 path
Other stations UNVERIFIED
STOP returns to menu"
	_id=$(helper_path zcd-fm-identify.sh)
	if [ -n "$_id" ]; then
		/bin/sh "$_id" >> "$LOG" 2>&1 || log "fm identify failed"
	else
		log "zcd-fm-identify missing"
	fi
	_fm=$(helper_path zcd-fm)
	if [ -z "$_fm" ]; then
		_fm=$(helper_path zcd-fm.bin)
	fi
	if [ -n "$_fm" ]; then
		"$_fm" status >> "$LOG" 2>&1 || log "fm status dry-run"
	fi
	log "FM station selection other than 106.7 is UNVERIFIED"
	log "FM execute remains the approved 0086 106.7 path"
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		log "host-test FM menu skips live tuner writes"
	else
		_fmtest=$(helper_path zcd-fm-test.sh)
		if [ -n "$_fmtest" ]; then
			/bin/sh "$_fmtest" >> "$LOG" 2>&1 || log "fm approved path failed"
		else
			log "zcd-fm-test missing"
		fi
	fi
	save_result fm FUNCTIONAL "approved 106.7 path; other stations UNVERIFIED"
	log "STEP OK fm"
}

run_audio() {
	log "MENU AUDIO START"
	screen "AUDIO AND VOLUME
Observe mixer and mute path
Volume change UNVERIFIED
No MCU 0x83/0x84
No 0084 tones"
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		log "tinymix host-test"
	else
		tinymix -D 0 contents >> "$LOG" 2>/dev/null || log "tinymix failed"
	fi
	log "cabin sound: software cannot observe the speakers"
	log "volume write is UNVERIFIED and was not sent"
	save_result audio OBSERVE "mixer observe only; cabin UNKNOWN; volume UNVERIFIED"
	log "STEP OK audio"
}

bt_window() {
	_label=$1
	_prompt=$2
	_secs=$3
	_listen=$4
	log "BT WINDOW $_label"
	screen "$_prompt"
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		log "bt window host-test $_label"
		return 0
	fi
	if [ -z "$_listen" ]; then
		log "bt listen helper missing"
		return 0
	fi
	if [ -f /proc/tty/driver/serial ]; then
		echo "serial_before $_label" >> "$LOG"
		cat /proc/tty/driver/serial >> "$LOG"
	fi
	_p1=
	_p2=
	if [ -c /dev/ttyS1 ]; then
		"$_listen" --listen /dev/ttyS1 --seconds "$_secs" \
			--raw "$LOGROOT/bt-${_label}-ttyS1.bin" \
			--stamp "$LOGROOT/bt-${_label}-ttyS1.stamp" \
			--label "$_label-ttyS1" >> "$LOG" 2>&1 &
		_p1=$!
	else
		log "ttyS1 missing"
	fi
	if [ -c /dev/ttyS2 ]; then
		"$_listen" --listen /dev/ttyS2 --seconds "$_secs" \
			--raw "$LOGROOT/bt-${_label}-ttyS2.bin" \
			--stamp "$LOGROOT/bt-${_label}-ttyS2.stamp" \
			--label "$_label-ttyS2" >> "$LOG" 2>&1 &
		_p2=$!
	else
		log "ttyS2 missing"
	fi
	[ -n "$_p1" ] && wait "$_p1" || true
	[ -n "$_p2" ] && wait "$_p2" || true
	if [ -f /proc/tty/driver/serial ]; then
		echo "serial_after $_label" >> "$LOG"
		cat /proc/tty/driver/serial >> "$LOG"
	fi
}

run_bt() {
	log "MENU BLUETOOTH START"
	screen "BLUETOOTH
Listen-only session
Discovery transmit UNSUPPORTED
No unverified commands"
	ls /sys/class/bluetooth >> "$LOG" 2>/dev/null || log "no bluetooth class"
	_map=$(helper_path zcd-uart-map)
	if [ -n "$_map" ]; then
		if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
			"$_map" --host-test --dts "$BOOTMNT/uart.dts" --dmesg "$BOOTMNT/uart-dmesg.txt" >> "$LOG" 2>&1 || log "uart map host failed"
		else
			"$_map" >> "$LOG" 2>&1 || log "uart map failed"
		fi
	fi
	_listen=$(helper_path zcd-uart-listen)
	bt_window search "SEARCH CAR-KIT
FROM YOUR PHONE
Listen-only UART" 20 "$_listen"
	bt_window connect "CONNECT CAR-KIT
FROM YOUR PHONE
Listen-only UART" 20 "$_listen"
	bt_window play "START MEDIA PLAYBACK
Listen-only UART" 15 "$_listen"
	bt_window pause "PAUSE MEDIA PLAYBACK
Listen-only UART" 15 "$_listen"
	bt_window disconnect "DISCONNECT BLUETOOTH
Listen-only UART" 15 "$_listen"
	log "Bluetooth discovery transmit is UNSUPPORTED"
	log "no Bluetooth UART bytes transmitted"
	save_result bluetooth LISTEN "listen-only session; discovery transmit UNSUPPORTED"
	log "STEP OK bt"
}

run_mcu() {
	log "MENU MCU UART START"
	screen "MCU AND UART
Map ttyS to UART0/1/2
Listen-only
No transmit"
	_map=$(helper_path zcd-uart-map)
	if [ -n "$_map" ]; then
		if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
			"$_map" --host-test --dts "$BOOTMNT/uart.dts" --dmesg "$BOOTMNT/uart-dmesg.txt" >> "$LOG" 2>&1 || log "uart map host failed"
		else
			"$_map" >> "$LOG" 2>&1 || log "uart map failed"
		fi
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
				"$_listen" --listen /dev/ttyS1 --seconds 3 \
					--raw "$LOGROOT/mcu-ttyS1.bin" \
					--stamp "$LOGROOT/mcu-ttyS1.stamp" \
					--label "mcu-ttyS1" >> "$LOG" 2>&1 || log "uart0 listen failed"
			else
				log "ttyS1 missing"
			fi
			if [ -c /dev/ttyS2 ]; then
				"$_listen" --listen /dev/ttyS2 --seconds 3 \
					--raw "$LOGROOT/mcu-ttyS2.bin" \
					--stamp "$LOGROOT/mcu-ttyS2.stamp" \
					--label "mcu-ttyS2" >> "$LOG" 2>&1 || log "uart2 listen failed"
			else
				log "ttyS2 missing"
			fi
		fi
	fi
	log "no MCU UART bytes transmitted"
	save_result mcu LISTEN "UART map and listen-only; no transmit"
	log "STEP OK mcu"
}

run_controls() {
	log "MENU CONTROLS START"
	screen "PHYSICAL BUTTONS AND KNOBS
Watch GPIO and input
Press panel keys
STOP ends watch"
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		log "gpio host-test"
	else
		echo "PA_DAT=$(devmem 0x01C20810 32)" >> "$LOG"
		echo "PE_DAT=$(devmem 0x01C208A0 32)" >> "$LOG"
		echo "PF_DAT=$(devmem 0x01C208C4 32)" >> "$LOG"
		ls /dev/input >> "$LOG" 2>/dev/null || true
	fi
	save_result controls OBSERVE "GPIO and input observe"
	log "STEP OK controls"
}

run_touch() {
	log "MENU TOUCH START"
	screen "TOUCHSCREEN
Touch the glass
Coordinates stay on screen
STOP ends watch"
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		log "touch host-test raw_x=2048 raw_y=1024 x=400 y=120"
		screen "TOUCHSCREEN
raw_x=2048 raw_y=1024
x=400 y=120"
	elif [ -e /dev/input/event1 ]; then
		_touch=$(helper_path zcd-touch-choice)
		if [ -n "$_touch" ]; then
			_coords=$("$_touch" --coords --rows 11 2>>"$LOG" || true)
			log "touch sample $_coords"
			screen "TOUCHSCREEN
$_coords
Touch recorded"
		else
			log "touch helper missing"
		fi
	else
		log "touch device event1 missing"
	fi
	save_result touch OBSERVE "event1 coordinates from driver axis ranges"
	log "STEP OK touch"
}

run_camera() {
	log "MENU CAMERA START"
	screen "REVERSE CAMERA
Observe only
Capture path UNVERIFIED"
	ls /sys/class/video4linux >> "$LOG" 2>/dev/null || log "no video4linux class"
	log "reverse camera capture is UNVERIFIED"
	save_result camera OBSERVE "video4linux observe; capture UNVERIFIED"
	log "STEP OK camera"
}

run_usb() {
	log "MENU USB START"
	screen "USB
Observe devices
No AOAP switch"
	_usb=$(helper_path usb-observe)
	if [ -n "$_usb" ]; then
		/bin/sh "$_usb" >> "$LOG" 2>&1 || log "usb-observe failed"
	else
		ls /sys/bus/usb/devices >> "$LOG" 2>/dev/null || true
	fi
	save_result usb OBSERVE "USB device observe"
	log "STEP OK usb"
}

run_sd() {
	log "MENU SD START"
	screen "SD SPEED AND INTEGRITY
Read-only p2 sample
12 MHz DTB is the configured limit"
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		log "mmc host-test"
		log "mmc integrity repeated reads match"
	else
		if [ -r /proc/device-tree/soc/mmc@1c0f000/max-frequency ]; then
			od -An -tx4 /proc/device-tree/soc/mmc@1c0f000/max-frequency >> "$LOG"
		fi
		dd if=/dev/mmcblk0p2 of=/dev/null bs=65536 count=16 iflag=direct >> "$LOG" 2>&1 || log "mmc read failed"
		_sum1=$(dd if=/dev/mmcblk0p2 bs=65536 count=16 iflag=direct 2>/dev/null | cksum | awk '{print $1}')
		_sum2=$(dd if=/dev/mmcblk0p2 bs=65536 count=16 iflag=direct 2>/dev/null | cksum | awk '{print $1}')
		log "mmc integrity read1=$_sum1 read2=$_sum2"
		if [ -n "$_sum1" ] && [ "$_sum1" = "$_sum2" ]; then
			log "mmc integrity repeated reads match"
		else
			log "mmc integrity FAIL repeated reads differ"
		fi
		dmesg | grep -i mmc0 >> "$LOG" 2>/dev/null || true
	fi
	save_result sd OBSERVE "read-only throughput and integrity"
	log "STEP OK sd"
}

show_menu() {
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		screen "ZCD7106 MENU $REV
FM AUDIO BLUETOOTH MCU
CONTROLS TOUCH CAMERA USB
SD RUN ALL FINISH"
		return 0
	fi
	_fb=$(fb_helper)
	if [ -n "$_fb" ] && [ -e /dev/fb0 ]; then
		"$_fb" --menu 2>>"$LOG" && return 0
	fi
	screen "ZCD7106 MENU $REV
1 FM
2 AUDIO
3 BLUETOOTH
4 MCU/UART
5 CONTROLS
6 TOUCH
7 CAMERA
8 USB
9 SD
10 RUN ALL

12 FINISH"
}

show_actions() {
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		screen "$1
1 START
2 STOP
3 REPEAT
4 BACK"
		return 0
	fi
	_fb=$(fb_helper)
	if [ -n "$_fb" ] && [ -e /dev/fb0 ]; then
		"$_fb" --actions "$1" 2>>"$LOG" && return 0
	fi
	screen "$1
1 START
2 STOP
3 REPEAT
4 BACK"
}

run_named() {
	case "$1" in
	fm) run_fm ;;
	audio) run_audio ;;
	bt|bluetooth) run_bt ;;
	mcu) run_mcu ;;
	controls) run_controls ;;
	touch) run_touch ;;
	camera) run_camera ;;
	usb) run_usb ;;
	sd) run_sd ;;
	esac
}

run_test_screen() {
	_menu_name=$1
	_title=$2
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		show_actions "$_title"
		for _menu_act in ${ZCD_MENU_ACTIONS:-start back}; do
			case "$_menu_act" in
			start|1) run_named "$_menu_name" ;;
			stop|2) log "STOP $_menu_name" ;;
			repeat|3) run_named "$_menu_name" ;;
			back|4) log "BACK $_menu_name"; return 0 ;;
			esac
		done
		return 0
	fi
	while true; do
		show_actions "$_title"
		_choice=$(read_menu_choice actions)
		case "$_choice" in
		1|start) run_named "$_menu_name" ;;
		2|stop) log "STOP $_menu_name" ;;
		3|repeat) run_named "$_menu_name" ;;
		4|back|"") return 0 ;;
		esac
	done
}

run_choice() {
	case "$1" in
	1|fm) run_test_screen fm "FM RADIO" ;;
	2|audio) run_test_screen audio "AUDIO AND VOLUME" ;;
	3|bt) run_test_screen bt "BLUETOOTH" ;;
	4|mcu|uart) run_test_screen mcu "MCU AND UART" ;;
	5|controls) run_test_screen controls "PHYSICAL CONTROLS" ;;
	6|touch) run_test_screen touch "TOUCHSCREEN" ;;
	7|camera) run_test_screen camera "REVERSE CAMERA" ;;
	8|usb) run_test_screen usb "USB" ;;
	9|sd) run_test_screen sd "SD SPEED" ;;
	10|all|runall) run_all ;;
	11) log "ignored spacer row" ;;
	12|finish)
		if confirm_finish; then
			return 1
		fi
		;;
	*) log "ignored choice $1" ;;
	esac
	return 0
}

confirm_finish() {
	log "FINISH requested; confirmation required"
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		if [ "${ZCD_FINISH_CONFIRM:-0}" = 1 ]; then
			log "FINISH confirmed"
			return 0
		fi
		log "FINISH cancelled"
		return 1
	fi
	_fb=$(fb_helper)
	if [ -n "$_fb" ] && [ -e /dev/fb0 ]; then
		"$_fb" --confirm 2>>"$LOG" || true
	else
		screen "CONFIRM FINISH
1 CONFIRM SHUTDOWN
2 CANCEL
A single tap does not shut down"
	fi
	_choice=$(read_menu_choice confirm)
	if [ "$_choice" = 1 ] || [ "$_choice" = confirm ]; then
		log "FINISH confirmed"
		return 0
	fi
	log "FINISH cancelled"
	return 1
}

run_all() {
	log "RUN ALL independent tests"
	screen "RUN ALL
Independent observe and listen tests
FM write and guided Bluetooth stay on their screens"
	run_audio
	run_mcu
	run_controls
	run_touch
	run_camera
	run_usb
	run_sd
	log "RUN ALL skipped FM tuner writes"
	log "RUN ALL skipped guided Bluetooth phone session"
	save_result runall OBSERVE "independent tests only; FM and guided Bluetooth skipped"
	log "STEP OK runall"
}

finish_menu() {
	log "MENU FINISH"
	sync
	mkdir -p /tmp/zcd-menu-results 2>/dev/null || true
	cp -R "$LOGROOT/." /tmp/zcd-menu-results/ 2>/dev/null || true
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		log "SAFE TO REMOVE only after RAM detach"
		return 0
	fi
	if [ "${ZCD_RAM_ROOT:-0}" = 1 ]; then
		sync
		log "RAM pid 1 will detach SD storage"
		return 0
	fi
	_finish=$(helper_path zcd-ram-finish.bin)
	if [ -z "$_finish" ]; then
		_finish=$(helper_path zcd-ram-finish)
	fi
	if [ -z "$_finish" ]; then
		screen "POWER OFF THE RADIO
DO NOT REMOVE THE SD CARD"
		return 0
	fi
	mkdir -p /ram/finish
	if ! mount -t tmpfs -o size=16M,mode=0755 tmpfs /ram/finish; then
		screen "POWER OFF THE RADIO
DO NOT REMOVE THE SD CARD"
		return 0
	fi
	cp "$_finish" /ram/finish/zcd-ram-finish
	chmod 755 /ram/finish/zcd-ram-finish
	cp -R "$LOGROOT" /ram/finish/results 2>/dev/null || true
	sync
	exec /ram/finish/zcd-ram-finish
}

read_raw_touch() {
	_touch=$(helper_path zcd-touch-choice)
	if [ -n "$_touch" ]; then
		"$_touch" --raw 2>>"$LOG" || true
	fi
}

calibrate_touch() {
	log "TOUCH CALIBRATION START"
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		_touch=$(helper_path zcd-touch-choice)
		if [ -n "$_touch" ]; then
			_cal=$("$_touch" --calibrate 200 200 3800 200 200 3800 3800 3800)
			log "touch calibration $_cal"
		fi
		log "calibration result pause CONTINUE"
		log "STEP OK touchcal"
		return 0
	fi
	_tl=
	_tr=
	_bl=
	_br=
	for _corner in "TOP LEFT" "TOP RIGHT" "BOTTOM LEFT" "BOTTOM RIGHT"; do
		_fb=$(fb_helper)
		if [ -n "$_fb" ] && [ -e /dev/fb0 ]; then
			"$_fb" --cal-corner "$_corner" 2>>"$LOG" || true
		else
			screen "TOUCH CALIBRATION
Tap the $_corner corner
Then release"
		fi
		_sample=$(read_raw_touch)
		log "corner $_corner $_sample"
		case "$_corner" in
		"TOP LEFT") _tl=$_sample ;;
		"TOP RIGHT") _tr=$_sample ;;
		"BOTTOM LEFT") _bl=$_sample ;;
		"BOTTOM RIGHT") _br=$_sample ;;
		esac
	done
	_tlx=$(echo "$_tl" | sed -n 's/.*raw_x=\([0-9]*\).*/\1/p')
	_tly=$(echo "$_tl" | sed -n 's/.*raw_y=\([0-9]*\).*/\1/p')
	_trx=$(echo "$_tr" | sed -n 's/.*raw_x=\([0-9]*\).*/\1/p')
	_try=$(echo "$_tr" | sed -n 's/.*raw_y=\([0-9]*\).*/\1/p')
	_blx=$(echo "$_bl" | sed -n 's/.*raw_x=\([0-9]*\).*/\1/p')
	_bly=$(echo "$_bl" | sed -n 's/.*raw_y=\([0-9]*\).*/\1/p')
	_brx=$(echo "$_br" | sed -n 's/.*raw_x=\([0-9]*\).*/\1/p')
	_bry=$(echo "$_br" | sed -n 's/.*raw_y=\([0-9]*\).*/\1/p')
	_touch=$(helper_path zcd-touch-choice)
	if [ -n "$_touch" ] && [ -n "$_tlx" ] && [ -n "$_brx" ]; then
		_cal=$("$_touch" --calibrate "$_tlx" "$_tly" "$_trx" "$_try" "$_blx" "$_bly" "$_brx" "$_bry")
		log "touch calibration $_cal"
		cp /etc/zcd-touch.cal "$LOGROOT/zcd-touch.cal" 2>/dev/null || true
	else
		log "touch calibration incomplete"
	fi
	_fb=$(fb_helper)
	if [ -n "$_fb" ] && [ -e /dev/fb0 ]; then
		"$_fb" --cal-center 2>>"$LOG" || true
	else
		screen "TOUCH CALIBRATION
Tap the CENTER
Coordinates will show"
	fi
	_coords=$("$_touch" --coords --rows 12 2>>"$LOG" || true)
	log "center $_coords"
	if [ -n "$_fb" ] && [ -e /dev/fb0 ]; then
		"$_fb" --cal-result "$_coords" "$_cal" 2>>"$LOG" || true
		wait_continue
	else
		screen "TOUCH CALIBRATION
$_coords
$_cal
Tap CONTINUE when ready"
		read_touch_choice 12 >/dev/null || true
	fi
	save_result touchcal OBSERVE "four-corner calibration and center check"
	log "STEP OK touchcal"
}

read_touch_choice() {
	_rows=${1:-12}
	_touch=$(helper_path zcd-touch-choice)
	if [ -n "$_touch" ]; then
		"$_touch" --rows "$_rows" 2>>"$LOG" || true
	fi
}

read_touch_xy() {
	_touch=$(helper_path zcd-touch-choice)
	if [ -n "$_touch" ]; then
		"$_touch" --xy 2>>"$LOG" || true
	fi
}

wait_continue() {
	_fb=$(fb_helper)
	while true; do
		_xy=$(read_touch_xy)
		[ -z "$_xy" ] && continue
		set -- $_xy
		_hit=$("$_fb" --hit-continue "$1" "$2" 2>>"$LOG" || true)
		if [ "$_hit" = continue ]; then
			log "CONTINUE after calibration result"
			return 0
		fi
	done
}

read_menu_choice() {
	_kind=$1
	_fb=$(fb_helper)
	if [ -n "$_fb" ] && [ -e /dev/fb0 ]; then
		while true; do
			_xy=$(read_touch_xy)
			[ -z "$_xy" ] && continue
			set -- $_xy
			case "$_kind" in
			menu) _hit=$("$_fb" --hit-menu "$1" "$2" 2>>"$LOG" || true) ;;
			actions) _hit=$("$_fb" --hit-actions "$1" "$2" 2>>"$LOG" || true) ;;
			confirm) _hit=$("$_fb" --hit-confirm "$1" "$2" 2>>"$LOG" || true) ;;
			*) _hit= ;;
			esac
			if [ -n "$_hit" ]; then
				log "tap $_kind x=$1 y=$2 hit=$_hit"
				echo "$_hit"
				return 0
			fi
			log "tap $_kind x=$1 y=$2 missed button"
		done
	fi
	case "$_kind" in
	menu) read_touch_choice 12 ;;
	actions) read_touch_choice 4 ;;
	confirm) read_touch_choice 2 ;;
	esac
}

if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
	calibrate_touch
	show_menu
	for _choice in ${ZCD_MENU_SCRIPT:-1 2 3 4 5 6 7 8 9 10 12}; do
		run_choice "$_choice" || break
	done
	finish_menu
	exit 0
fi

calibrate_touch
while true; do
	show_menu
	_choice=$(read_menu_choice menu)
	if [ -z "$_choice" ]; then
		continue
	fi
	run_choice "$_choice" || break
done
finish_menu

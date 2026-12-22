#!/bin/sh
# ZCD7106 diagnostic runner.
# Loaded from the FAT boot partition by the p2 launcher.
# Does not send UART bytes. Does not write MCU or SPI.
# The FM step runs factory QN8035 reception and a cabin listen window.
# 0084 tones are not replayed. MCU 0x83/0x84 are not sent. A failed step is
# recorded and the next independent step still runs. Previous logs under
# /var/log are left in place.

REV=ZCD7106-20261222-0086
BOOTMNT=/mnt/zcd-boot
COUNTDOWN=0
STEP_LIMIT=40

if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
	LOGROOT=${ZCD_LOGROOT:-/tmp/zcd-host-log}
	BOOTMNT=${ZCD_BOOTMNT:-/tmp/zcd-host-boot}
else
	LOGROOT=/var/log/$REV
fi

LOG=$LOGROOT/board-probe.log
MARKS=$LOGROOT/diag-marks.log
REPORT=$LOGROOT/diag-report.txt

screen() {
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		printf '%s\n' "$*" >> "$LOGROOT/screen.log"
		return 0
	fi
	printf '\033[2J\033[H' > /dev/tty0 2>/dev/null || true
	printf '%s\n' "$*" > /dev/tty0 2>/dev/null || true
}

stamp() {
	echo "$(cut -d. -f1 /proc/uptime 2>/dev/null)s $(date 2>/dev/null)"
}

mark() {
	_now=$(cut -d. -f1 /proc/uptime 2>/dev/null)
	echo "MARK ${_now} $*"
	echo "MARK ${_now} $*" >> "$MARKS"
	sync
}

run_limited() {
	_limit=$1
	shift
	"$@" &
	_pid=$!
	_n=0
	while [ "$_n" -lt "$_limit" ]; do
		if ! kill -0 "$_pid" 2>/dev/null; then
			wait "$_pid"
			return $?
		fi
		sleep 1
		_n=$((_n + 1))
	done
	kill "$_pid" 2>/dev/null || true
	wait "$_pid" 2>/dev/null || true
	echo "timeout ${_limit}s $*"
	return 124
}

gpio_sample() {
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		echo "gpio: host-test"
		return 0
	fi
	echo "gpio:"
	echo "PA_DAT=$(devmem 0x01C20810 32)"
	echo "PE_DAT=$(devmem 0x01C208A0 32)"
	echo "PF_DAT=$(devmem 0x01C208C4 32)"
}

helper_path() {
	_name=$1
	if [ -x "$BOOTMNT/$_name" ]; then
		echo "$BOOTMNT/$_name"
	elif [ -x "/usr/bin/$_name" ]; then
		echo "/usr/bin/$_name"
	elif [ -x "/usr/sbin/$_name" ]; then
		echo "/usr/sbin/$_name"
	fi
}

mount_boot() {
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		echo "fat boot host-test $BOOTMNT"
		return 0
	fi
	mkdir -p "$BOOTMNT"
	if mount -t vfat -o ro /dev/mmcblk0p1 "$BOOTMNT" 2>/dev/null; then
		echo "fat boot mounted ro"
		return 0
	fi
	if grep -q " $BOOTMNT " /proc/mounts 2>/dev/null; then
		echo "fat boot already mounted"
		return 0
	fi
	echo "fat boot mount failed"
	return 1
}

mcu_scan() {
	_raw=$1
	if [ ! -f "$_raw" ]; then
		echo "mcu scan missing $_raw"
		return 0
	fi
	_parser=$(helper_path zcd-mcu-parse)
	_legacy=$(helper_path uart-55aa)
	if [ -n "$_parser" ]; then
		run_limited 15 "$_parser" "$_raw" || echo "mcu parser failed $_raw"
	elif [ -n "$_legacy" ]; then
		run_limited 15 "$_legacy" "$_raw" || echo "legacy parser failed $_raw"
	else
		echo "mcu parser missing"
	fi
}

usb_observe_step() {
	_usb=$(helper_path usb-observe)
	if [ -n "$_usb" ]; then
		if ! run_limited 10 /bin/sh "$_usb"; then
			echo "usb-observe failed"
			return 1
		fi
	else
		echo "usb-observe missing"
		echo "usb:"
		ls /sys/bus/usb/devices 2>/dev/null || true
	fi
	return 0
}

audio_observe() {
	echo "audio observe read-only:"
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		echo "tinymix host-test"
		echo "note: mixer values are codec configuration, not cabin electrical audio"
		return 0
	fi
	tinymix -D 0 contents 2>/dev/null || echo "tinymix failed"
	echo "DAC_DPC=$(devmem 0x01C23C00 32)"
	echo "OM_DACA=$(devmem 0x01C23C20 32)"
	echo "ADC_MIXER=$(devmem 0x01C23C24 32)"
	echo "factory method=1 analog uses HPCOM floating and mixer DAC+FM bits"
	echo "0082 Linux used HPCOM direct, mixer off, HPVOL 20, OM_DACA=0xCCE08014"
	echo "0084 target OM_DACA=0xCC068614 HPVOL 20"
	echo "note: mixer values are codec configuration, not cabin electrical audio"
	_aux=$(helper_path zcd-aux)
	if [ -n "$_aux" ]; then
		"$_aux" plan-factory || echo "zcd-aux plan failed"
	else
		echo "zcd-aux missing"
	fi
}

fm_observe() {
	echo "fm observe read-only:"
	_i2c=$(helper_path i2cdetect)
	if [ -n "$_i2c" ]; then
		run_limited 15 "$_i2c" -y 0 || echo "i2cdetect bus 0 failed"
	else
		echo "i2cdetect missing"
	fi
	ls /sys/bus/i2c/devices 2>/dev/null || true
	_fm=$(helper_path zcd-fm-plan)
	if [ -n "$_fm" ]; then
		"$_fm" || echo "zcd-fm-plan failed"
	fi
	_id=$(helper_path zcd-fm-identify.sh)
	if [ -n "$_id" ]; then
		run_limited 15 /bin/sh "$_id" || echo "fm identify failed"
	else
		echo "zcd-fm-identify missing"
	fi
}

audio_restore() {
	_aux=$(helper_path zcd-aux.bin)
	if [ -n "$_aux" ] && [ "${ZCD_HOST_TEST:-0}" != 1 ]; then
		ZCD_AUX_EXECUTE=1 "$_aux" plan-mute --execute || echo "audio restore mute failed"
		tinymix -D 0 set "Headphone Playback Switch" 0 0 >/dev/null 2>&1 || true
		tinymix -D 0 set "Headphone Playback Volume" 0 >/dev/null 2>&1 || true
	fi
	_fm=$(helper_path zcd-fm.bin)
	if [ -n "$_fm" ] && [ "${ZCD_HOST_TEST:-0}" != 1 ]; then
		ZCD_FM_EXECUTE=1 "$_fm" standby --execute || echo "fm restore standby failed"
	fi
	echo "audio restore mute requested"
}

fm_playback() {
	echo "fm playback controlled:"
	_test=$(helper_path zcd-fm-test.sh)
	if [ -z "$_test" ]; then
		echo "zcd-fm-test missing"
		audio_restore
		return 1
	fi
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		ZCD_HOST_TEST=1 ZCD_LOGROOT="$LOGROOT" /bin/sh "$_test" || {
			echo "fm test failed"
			audio_restore
			return 1
		}
		echo "note: FM RSSI is not cabin sound"
		return 0
	fi
	run_limited 160 /bin/sh "$_test"
	_rc=$?
	audio_restore
	echo "note: FM RSSI is not cabin sound"
	return $_rc
}

audio_playback() {
	echo "audio playback controlled:"
	_test=$(helper_path zcd-audio-test.sh)
	if [ -z "$_test" ]; then
		echo "zcd-audio-test missing"
		audio_restore
		return 1
	fi
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		ZCD_HOST_TEST=1 ZCD_LOGROOT="$LOGROOT" /bin/sh "$_test" || {
			echo "audio test failed"
			audio_restore
			return 1
		}
		echo "note: ALSA success is not cabin sound"
		return 0
	fi
	run_limited 40 /bin/sh "$_test"
	_rc=$?
	audio_restore
	echo "note: ALSA success is not cabin sound"
	return $_rc
}

dt_u32() {
	_f=$1
	[ -r "$_f" ] || return 1
	set -- $(od -An -tu1 "$_f" 2>/dev/null)
	[ $# -ge 4 ] || return 1
	echo $(( $1 * 16777216 + $2 * 65536 + $3 * 256 + $4 ))
}

mmc_dt_observe() {
	for _dt in /proc/device-tree/soc/mmc@1c0f000 \
		/sys/firmware/devicetree/base/soc/mmc@1c0f000; do
		[ -d "$_dt" ] || continue
		echo "mmc0 dt $_dt"
		_bw=$(dt_u32 "$_dt/bus-width" || true)
		_mf=$(dt_u32 "$_dt/max-frequency" || true)
		[ -n "${_bw:-}" ] && echo "mmc0 dt bus-width=$_bw"
		[ -n "${_mf:-}" ] && echo "mmc0 dt max-frequency=$_mf"
		if [ "${_mf:-}" = 12000000 ]; then
			echo "boot dt selected 12 MHz"
		elif [ "${_mf:-}" = 4000000 ]; then
			echo "boot dt selected 4 MHz"
		elif [ "${_mf:-}" = 1000000 ]; then
			echo "boot dt selected 1 MHz"
		elif [ "${_mf:-}" = 400000 ]; then
			echo "boot dt selected 400 kHz"
		elif [ -n "${_mf:-}" ]; then
			echo "boot dt selected max-frequency=$_mf"
		fi
		return 0
	done
	echo "mmc0 dt missing"
}

mmc_observe() {
	echo "mmc observe read-only:"
	dmesg 2>/dev/null | grep -E 'mmc0|mmcblk0|sunxi-mmc' | tail -n 20 || true
	mmc_dt_observe
	if [ -r /proc/config.gz ]; then
		zcat /proc/config.gz 2>/dev/null | grep '^CONFIG_DEBUG_FS' || true
	fi
	if [ ! -e /sys/kernel/debug ]; then
		echo "debugfs absent"
	elif ! grep -q ' /sys/kernel/debug ' /proc/mounts 2>/dev/null; then
		mkdir -p /sys/kernel/debug
		mount -t debugfs debugfs /sys/kernel/debug 2>/dev/null || echo "debugfs mount failed"
	fi
	if [ -f /sys/kernel/debug/mmc0/ios ]; then
		echo "mmc0 ios:"
		cat /sys/kernel/debug/mmc0/ios
	else
		echo "mmc0 ios missing"
	fi
	echo "mmc0 dt max-frequency is the configured limit, not the measured clock"
	echo "mmc clock sources:"
	ls /sys/bus/mmc/devices 2>/dev/null || true
	if [ -r /sys/kernel/debug/clk/clk_summary ]; then
		grep -E 'mmc|sdc|sdmmc' /sys/kernel/debug/clk/clk_summary 2>/dev/null || true
	else
		echo "clk_summary missing"
	fi
	for _clk in /sys/kernel/debug/clk/mmc0/clk_rate \
		/sys/kernel/debug/clk/sdc0/clk_rate \
		/sys/kernel/debug/mmc0/ios; do
		if [ -r "$_clk" ]; then
			echo "mmc clock $_clk"
			cat "$_clk"
		fi
	done
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		echo "mmc throughput host-test"
		return 0
	fi
	_src=/dev/mmcblk0p2
	if [ ! -r "$_src" ]; then
		_src=/dev/mmcblk0
	fi
	if [ ! -r "$_src" ]; then
		echo "mmc throughput source missing"
		return 1
	fi
	if [ -w /proc/sys/vm/drop_caches ]; then
		sync
		echo 3 > /proc/sys/vm/drop_caches 2>/dev/null || true
	fi
	_t0=$(cut -d' ' -f1 /proc/uptime 2>/dev/null || echo 0)
	if ! dd if="$_src" of=/dev/null bs=65536 count=16 iflag=direct 2>/dev/null; then
		dd if="$_src" of=/dev/null bs=65536 count=16 2>/dev/null || true
	fi
	_t1=$(cut -d' ' -f1 /proc/uptime 2>/dev/null || echo 0)
	echo "mmc throughput read $_src bytes=1048576 start=$_t0 end=$_t1"
	echo "mmc throughput is a timed SD device read, not a cached rootfs file"
	_mf=
	for _dt in /proc/device-tree/soc/mmc@1c0f000 \
		/sys/firmware/devicetree/base/soc/mmc@1c0f000; do
		[ -r "$_dt/max-frequency" ] || continue
		_mf=$(dt_u32 "$_dt/max-frequency" || true)
		break
	done
	if [ "${_mf:-}" != 12000000 ]; then
		echo "mmc integrity FAIL active boot max-frequency=${_mf:-missing}"
		return 1
	fi
	echo "mmc integrity active boot max-frequency=12000000"
	if dmesg 2>/dev/null | grep -E 'mmc0:.*(error|timeout|CRC)' >/dev/null; then
		echo "mmc integrity FAIL dmesg reported an mmc0 error"
		return 1
	fi
	echo "mmc integrity no mmc0 error in dmesg"
	_sum1=$(dd if="$_src" bs=65536 count=16 iflag=direct 2>/dev/null | cksum | awk '{print $1}')
	_sum2=$(dd if="$_src" bs=65536 count=16 iflag=direct 2>/dev/null | cksum | awk '{print $1}')
	echo "mmc integrity read1=$_sum1 read2=$_sum2"
	if [ -z "$_sum1" ] || [ "$_sum1" != "$_sum2" ]; then
		echo "mmc integrity FAIL repeated reads differ"
		return 1
	fi
	echo "mmc integrity repeated reads match"
}

mem_observe() {
	echo "mem observe:"
	cat /proc/meminfo 2>/dev/null || true
	echo "uptime $(cut -d. -f1 /proc/uptime 2>/dev/null)"
}

baud_observe() {
	echo "baud observe listen-only:"
	_uart=$(helper_path uart-ts)
	for _baud in 9600 19200 38400 57600 115200; do
		_log=$LOGROOT/uart2-baud-$_baud.log
		_raw=$LOGROOT/uart2-baud-$_baud.bin
		rm -f "$_log" "$_raw"
		if [ -n "$_uart" ] && [ -c /dev/ttyS2 ]; then
			"$_uart" /dev/ttyS2 "$_baud" "$_log" "$_raw" &
			_bp=$!
			sleep 2
			kill "$_bp" 2>/dev/null || true
			wait "$_bp" 2>/dev/null || true
		elif [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
			echo "host-test baud $_baud" > "$_log"
			printf '' > "$_raw"
		else
			echo "uart-ts or ttyS2 missing"
		fi
		_n=$(wc -c < "$_raw" 2>/dev/null || echo 0)
		echo "uart2 baud $_baud bytes=$_n"
		mcu_scan "$_raw"
	done
}

bt_observe() {
	echo "bt observe:"
	usb_observe_step
	echo "bluetooth sys:"
	ls /sys/class/bluetooth 2>/dev/null || echo "no bluetooth class"
}

write_report() {
	{
		echo "ZCD7106 diagnostic report"
		echo "revision $REV"
		echo "start ${START_STAMP:-unknown}"
		echo "now $(stamp)"
		echo "uptime $(cut -d. -f1 /proc/uptime 2>/dev/null)"
		echo "build $(cat /etc/zcd-diag 2>/dev/null | head -n 1)"
		echo "test file ${TESTS:-none}"
		echo "uart2 bytes $(wc -c < $LOGROOT/uart2-raw.bin 2>/dev/null || echo 0)"
		echo "uart0 bytes $(wc -c < $LOGROOT/uart0-raw.bin 2>/dev/null || echo 0)"
		echo "step results:"
		cat "$LOGROOT/step-results.log" 2>/dev/null || true
		echo "marks:"
		cat "$MARKS" 2>/dev/null || true
		echo "usb:"
		usb_observe_step
		echo "mcu uart2:"
		mcu_scan "$LOGROOT/uart2-raw.bin"
		echo "mcu uart0:"
		mcu_scan "$LOGROOT/uart0-raw.bin"
		mmc_observe
		mem_observe
		audio_observe
		echo "cabin sound: software cannot observe the speakers"
		echo "0086 plays FM through the factory tuner path after reception"
		echo "0084 tones are not replayed"
		echo "DIAG DONE $REV"
	} > "$REPORT"
	echo "report $REPORT"
	cat "$REPORT"
}

allowed_kind() {
	case "$1" in
	wait|buttons|knob2|sound|bt|wheel|reverse|camera|usb|uart|mcu|audio|fm|mmc|mem|baud|report)
		return 0
		;;
	esac
	return 1
}

forbidden_line() {
	case "$1" in
	*ttyS*|*uart-ts*|*devmem*|*tinymix\ set*|*tinyplay*|*i2cset*|*i2ctransfer*|*zcd-aux*--execute*|*mmcblk*|*spi*|*flash*)
		return 0
		;;
	esac
	return 1
}

load_tests() {
	_src=/etc/zcd-tests.conf
	mount_boot
	if [ -f "$BOOTMNT/zcd-tests.conf" ]; then
		_src="$BOOTMNT/zcd-tests.conf"
	fi
	echo "test file $_src"
	TESTS=$LOGROOT/zcd-tests.loaded
	rm -f "$TESTS"
	while IFS= read -r _line || [ -n "$_line" ]; do
		_line=$(printf '%s' "$_line" | tr -d '\r')
		case "$_line" in
		''|\#*)
			continue
			;;
		esac
		if forbidden_line "$_line"; then
			echo "ignored forbidden line: $_line"
			continue
		fi
		echo "$_line" >> "$TESTS"
	done < "$_src"
	if [ ! -s "$TESTS" ]; then
		echo "test file empty"
	fi
}

countdown() {
	_prompt=$1
	_n=$COUNTDOWN
	if [ "${ZCD_FAST:-0}" = 1 ]; then
		_n=0
	fi
	mark "phase ${_prompt}"
	if [ "$_n" -le 0 ]; then
		echo "COUNT ${_prompt} 0"
		mark "phase done ${_prompt}"
		return 0
	fi
	while [ "$_n" -ge 1 ]; do
		screen "ZCD7106 DIAG $REV
${_prompt}
${_n}"
		echo "COUNT ${_prompt} ${_n}"
		gpio_sample
		if [ "${ZCD_FAST:-0}" != 1 ]; then
			sleep 1
		fi
		_n=$((_n - 1))
	done
	mark "phase done ${_prompt}"
}

run_step() {
	_kind=$1
	_prompt=$2
	echo "STEP ${_kind} ${_prompt}"
	case "$_kind" in
	usb)
		_usb_rc=0
		usb_observe_step || _usb_rc=1
		countdown "$_prompt"
		usb_observe_step || _usb_rc=1
		return $_usb_rc
		;;
	uart|mcu)
		echo "uart/mcu observe listen-only:"
		mcu_scan "$LOGROOT/uart2-raw.bin"
		mcu_scan "$LOGROOT/uart0-raw.bin"
		countdown "$_prompt"
		mcu_scan "$LOGROOT/uart2-raw.bin"
		mcu_scan "$LOGROOT/uart0-raw.bin"
		;;
	audio)
		audio_observe
		audio_playback
		_arc=$?
		countdown "$_prompt"
		audio_observe
		audio_restore
		return $_arc
		;;
	fm)
		fm_playback
		_frc=$?
		countdown "$_prompt"
		audio_restore
		return $_frc
		;;
	mmc)
		mmc_observe
		countdown "$_prompt"
		;;
	mem)
		mem_observe
		countdown "$_prompt"
		mem_observe
		;;
	baud)
		baud_observe
		countdown "$_prompt"
		;;
	bt)
		bt_observe
		countdown "$_prompt"
		bt_observe
		;;
	report)
		write_report
		countdown "$_prompt"
		;;
	*)
		countdown "$_prompt"
		;;
	esac
}

run_step_isolated() {
	_kind=$1
	_prompt=$2
	(
		set +e
		run_step "$_kind" "$_prompt"
	)
	_rc=$?
	if [ "$_rc" -eq 0 ]; then
		echo "STEP OK ${_kind}" >> "$LOGROOT/step-results.log"
	else
		echo "STEP FAIL ${_kind} rc=${_rc}" >> "$LOGROOT/step-results.log"
		echo "STEP FAIL ${_kind} rc=${_rc}"
		mark "step fail ${_kind}"
	fi
	return 0
}

start_uart() {
	_uart=$(helper_path uart-ts)
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		printf 'host-uart2\n' > "$LOGROOT/uart2-raw.bin"
		printf 'host-uart0\n' > "$LOGROOT/uart0-raw.bin"
		echo "uart capture host-test"
		return 0
	fi
	if [ -z "$_uart" ]; then
		echo "uart-ts missing"
		return 0
	fi
	if [ -c /dev/ttyS2 ]; then
		"$_uart" /dev/ttyS2 115200 "$LOGROOT/uart2-ts.log" "$LOGROOT/uart2-raw.bin" &
		P2=$!
	fi
	if [ -c /dev/ttyS1 ]; then
		"$_uart" /dev/ttyS1 115200 "$LOGROOT/uart0-ts.log" "$LOGROOT/uart0-raw.bin" &
		P0=$!
	fi
}

diag_probe() {
	set +e
	mkdir -p "$LOGROOT"
	exec >> "$LOG" 2>&1
	START_STAMP=$(stamp)
	echo "--- diag start rev=$REV $START_STAMP ---"
	echo "STARTED $REV $START_STAMP" > "$LOGROOT/STARTED"
	echo "RUNNING $REV $START_STAMP" > "$LOGROOT/RUNNING"
	rm -f "$LOGROOT/DONE"
	: > "$MARKS"
	: > "$LOGROOT/step-results.log"
	sync
	screen "ZCD7106 DIAG $REV
Starting"
	echo "cmdline: $(cat /proc/cmdline 2>/dev/null)"
	echo "preserved /var/log/board-probe.log $(wc -c < /var/log/board-probe.log 2>/dev/null || echo 0)"
	echo "preserved /var/log/uart2-raw.bin $(wc -c < /var/log/uart2-raw.bin 2>/dev/null || echo 0)"
	mount_boot
	gpio_sample
	audio_observe
	usb_observe_step
	bt_observe
	echo "uart capture skipped: 0086 does not repeat unchanged UART windows"
	: > "$LOGROOT/uart2-raw.bin"
	: > "$LOGROOT/uart0-raw.bin"
	sync

	load_tests
	echo "loaded tests:"
	cat "$TESTS" 2>/dev/null || true
	while IFS= read -r _line || [ -n "$_line" ]; do
		_line=$(printf '%s' "$_line" | tr -d '\r')
		case "$_line" in
		''|\#*)
			continue
			;;
		countdown\ *)
			_cd=${_line#countdown }
			case "$_cd" in
			0|[1-9]|[12][0-9]|30)
				COUNTDOWN=$_cd
				;;
			esac
			echo "countdown $COUNTDOWN"
			;;
		step\ *)
			_rest=${_line#step }
			_kind=${_rest%% *}
			_prompt=${_rest#$_kind }
			_prompt=${_prompt# }
			if allowed_kind "$_kind"; then
				run_step_isolated "$_kind" "$_prompt"
			else
				echo "ignored unknown step: $_line"
				echo "STEP SKIP $_kind" >> "$LOGROOT/step-results.log"
			fi
			;;
		*)
			echo "ignored line: $_line"
			;;
		esac
	done < "$TESTS"

	[ -n "${P0:-}" ] && kill "$P0" 2>/dev/null
	[ -n "${P2:-}" ] && kill "$P2" 2>/dev/null
	wait 2>/dev/null || true

	audio_restore
	write_report
	echo "DONE $REV $(stamp)" > "$LOGROOT/DONE"
	rm -f "$LOGROOT/RUNNING"
	sync
	echo "--- $(stamp): DIAG DONE $REV ---"
	screen "DIAG DONE
$REV
Saving results"
	sync
	finish_safe
}

finish_safe() {
	_finish=$(helper_path zcd-ram-finish.bin)
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		echo "ram finish host-test"
		if [ -n "$_finish" ]; then
			"$_finish" --host-test || echo "ram finish host-test failed"
		else
			echo "ram finish helper missing"
		fi
		echo "SAFE TO REMOVE only after RAM detach"
		return 0
	fi
	if [ -z "$_finish" ]; then
		echo "ram finish helper missing"
		screen "DIAG DONE
$REV
POWER OFF THE RADIO
DO NOT REMOVE THE SD CARD"
		return 0
	fi
	mkdir -p /ram/finish
	if ! mount -t tmpfs -o size=4M,mode=0755 tmpfs /ram/finish; then
		echo "ram finish tmpfs failed"
		screen "DIAG DONE
$REV
POWER OFF THE RADIO
DO NOT REMOVE THE SD CARD"
		return 0
	fi
	cp "$_finish" /ram/finish/zcd-ram-finish
	chmod 755 /ram/finish/zcd-ram-finish
	sync
	echo "ram finish exec from tmpfs"
	exec /ram/finish/zcd-ram-finish
}

case "$1" in
start)
	diag_probe
	;;
stop)
	;;
*)
	echo "usage: $0 {start|stop}"
	;;
esac

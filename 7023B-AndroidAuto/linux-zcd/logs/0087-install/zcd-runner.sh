#!/bin/sh
# ZCD7106 0087 interactive diagnostic runner.
# Loaded from the FAT boot partition by the p2 launcher.
# Does not send UART bytes. Does not write MCU or SPI.
# Does not replay 0084 tones. MCU 0x83/0x84 stay unsent.
# FM START uses the approved 106.7 path. Other stations stay unverified.
# Previous logs under /var/log are left in place.

REV=ZCD7106-20261222-0087
BOOTMNT=/mnt/zcd-boot

if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
	LOGROOT=${ZCD_LOGROOT:-/tmp/zcd-host-log}
	BOOTMNT=${ZCD_BOOTMNT:-/tmp/zcd-host-boot}
else
	LOGROOT=/var/log/$REV
fi

stamp() {
	echo "$(cut -d. -f1 /proc/uptime 2>/dev/null)s $(date 2>/dev/null)"
}

screen() {
	if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
		printf '%s\n' "$*" >> "$LOGROOT/screen.log"
		return 0
	fi
	printf '\033[2J\033[H' > /dev/tty0 2>/dev/null || true
	printf '%s\n' "$*" > /dev/tty0 2>/dev/null || true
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

helper_path() {
	_name=$1
	if [ -x "$BOOTMNT/$_name" ]; then
		echo "$BOOTMNT/$_name"
	elif [ -x "/usr/bin/$_name" ]; then
		echo "/usr/bin/$_name"
	fi
}

start_menu() {
	mkdir -p "$LOGROOT"
	echo "STARTED $REV $(stamp)" > "$LOGROOT/STARTED"
	echo "RUNNING $REV $(stamp)" > "$LOGROOT/RUNNING"
	sync
	screen "ZCD7106 DIAG $REV
Interactive menu
Touch a test"
	mount_boot
	echo "cmdline: $(cat /proc/cmdline 2>/dev/null)"
	echo "build $(head -n 1 /etc/zcd-diag 2>/dev/null)"
	echo "preserved 0086 logs under /var/log"
	_menu=$(helper_path zcd-menu.sh)
	if [ -z "$_menu" ]; then
		echo "zcd-menu missing"
		screen "DIAG LAUNCHER FAIL
menu missing
$REV"
		return 1
	fi
	export ZCD_BOOTMNT="$BOOTMNT"
	export ZCD_LOGROOT="$LOGROOT"
	export ZCD_MENU_REV="$REV"
	/bin/sh "$_menu"
}

case "$1" in
start)
	start_menu
	;;
stop)
	;;
*)
	echo "usage: $0 {start|stop}"
	;;
esac

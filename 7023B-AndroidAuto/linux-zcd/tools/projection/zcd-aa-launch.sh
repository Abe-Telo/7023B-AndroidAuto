#!/bin/sh
# Optional on-demand Android Auto launcher. Does not open USB or command VBUS.
# Front USB-A VBUS is unmeasured. Do not plug or command that port.
set -eu
ROOT_A=/var/log/zcd-aa
ROOT_B=/mnt/zcd-boot/zcd-aa
OWN=/tmp/zcd-aa-owner
LOG=/tmp/zcd-aa-launch.log
PIDF=/tmp/zcd-aa.pid

stop_aa() {
	if [ -s "$PIDF" ]; then
		pid=$(cat "$PIDF" 2>/dev/null || true)
		case $pid in
		''|*[!0-9]*) ;;
		*) kill "$pid" 2>/dev/null || true ;;
		esac
		rm -f "$PIDF"
	fi
	rm -f "$OWN"
	echo "AA stop restored radio ownership"
}

if [ "${1:-}" = stop ]; then
	stop_aa
	exit 0
fi

if [ -e /tmp/zcd-ui-rev ]; then
	echo "AA blocker: reverse camera owns the framebuffer"
	exit 2
fi

comp=
for d in "$ROOT_A" "$ROOT_B"; do
	if [ -x "$d/lehu" ]; then
		comp=$d
		break
	fi
done
if [ -z "$comp" ]; then
	echo "AA blocker: LEHU component is not stored on this card"
	echo "AA blocker: initramfs cannot hold the 6.4 MiB binary or its libraries"
	exit 2
fi

# USB negotiation would command the front USB-A host. VBUS is unmeasured.
echo "AA blocker: front USB-A VBUS unmeasured; port stays unplugged and uncommanded"
echo "AA component=$comp launch refused"
exit 2

#!/bin/sh
# Optional on-demand Android Auto launcher.
# Separate LEHU component. Does not open USB or command VBUS.
# Front USB-A VBUS is unmeasured. Do not plug or command that port.
set -eu
ROOT_A=/var/log/zcd-aa
ROOT_B=/mnt/zcd-boot/zcd-aa
OWN=/tmp/zcd-aa-owner
LOG=/tmp/zcd-aa-launch.log
PIDF=/tmp/zcd-aa.pid
NEED_LIBS="ld-linux.so.3 libc.so.6 libm.so.6 libgcc_s.so.1 libssl.so.3 libcrypto.so.3 libasound.so.2 libopus.so.0 libavcodec.so.62 libavutil.so.60 libatomic.so.1 libudev.so.1 libdrm.so.2"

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

if [ -e "$OWN" ]; then
	echo "AA blocker: another projection session owns the component"
	exit 2
fi

missing=0
for name in $NEED_LIBS; do
	if [ ! -f "$comp/lib/$name" ]; then
		echo "AA blocker: missing library $name"
		missing=1
	fi
done
if [ ! -d "$comp/alsa" ]; then
	echo "AA blocker: missing ALSA configuration"
	missing=1
fi
if [ "$missing" = 1 ]; then
	exit 2
fi

if [ -f "$comp/SHA256SUMS" ]; then
	if ! (cd "$comp" && sha256sum -c --quiet SHA256SUMS); then
		echo "AA blocker: component hash check failed"
		exit 2
	fi
fi

avail=$(awk '/MemAvailable:/ { print $2 }' /proc/meminfo 2>/dev/null || echo 0)
if [ "$avail" -gt 0 ] && [ "$avail" -lt 24000 ]; then
	echo "AA blocker: available RAM ${avail} kB is below the staged runtime budget"
	exit 2
fi

loader=$comp/lib/ld-linux.so.3
if [ -x "$loader" ]; then
	if ! "$loader" --inhibit-cache --library-path "$comp/lib" --list "$comp/lehu" > /tmp/zcd-aa-loader.log 2>/tmp/zcd-aa-loader.err; then
		# Host review may lack ARM execution. Library files were already checked.
		if grep -q "not found" /tmp/zcd-aa-loader.log 2>/dev/null; then
			echo "AA blocker: staged runtime library resolution failed"
			cat /tmp/zcd-aa-loader.log
			exit 2
		fi
	elif grep -q "not found" /tmp/zcd-aa-loader.log; then
		echo "AA blocker: staged runtime library resolution failed"
		cat /tmp/zcd-aa-loader.log
		exit 2
	else
		echo "AA runtime libraries resolved"
	fi
fi

echo $$ > "$OWN"
echo "AA component=$comp prepared"
echo "AA ownership claimed"

# USB negotiation would command the front USB-A host. VBUS is unmeasured.
echo "AA blocker: front USB-A VBUS unmeasured; port stays unplugged and uncommanded"
echo "AA USB negotiation pending hardware prerequisites"
rm -f "$OWN"
exit 2

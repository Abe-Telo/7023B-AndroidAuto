#!/bin/sh
# Optional on-demand Android Auto launcher.
# Discovers the saved p2 LEHU runtime. Does not open USB or command VBUS.
# Front USB-A VBUS is unmeasured. Do not plug or command that port.
set -eu
P2DEV=/dev/mmcblk0p2
P2MNT=/mnt/zcd-p2
DEPLOY=08efc416b4682689f0130b1aa0018bb49dca3b14c5c92bcfb6370cfc3b0eeb60.0
ROOT_P2=$P2MNT/ostree/deploy/buildroot/deploy/$DEPLOY
OWN=/tmp/zcd-aa-owner
PIDF=/tmp/zcd-aa.pid
MOUNTED=0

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
	if [ -d "$P2MNT" ]; then
		umount "$P2MNT" 2>/dev/null || true
	fi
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

if [ -e "$OWN" ]; then
	echo "AA blocker: another projection session owns the component"
	exit 2
fi

if [ ! -x "$ROOT_P2/usr/bin/lehu" ]; then
	mkdir -p "$P2MNT"
	if mount -o ro,noload "$P2DEV" "$P2MNT" 2>/dev/null; then
		MOUNTED=1
	fi
fi

if [ -x "$ROOT_P2/usr/bin/lehu" ]; then
	echo "AA runtime found on saved p2 deployment"
	if [ -f /etc/zcd-aa/lehu-p2.sha256 ] && command -v sha256sum >/dev/null; then
		if (cd "$ROOT_P2" && sha256sum -c --quiet /etc/zcd-aa/lehu-p2.sha256); then
			echo "AA runtime manifest matched"
		else
			echo "AA blocker: saved p2 runtime differs from the reviewed manifest"
			[ "$MOUNTED" = 1 ] && umount "$P2MNT" 2>/dev/null || true
			exit 2
		fi
	fi
	if [ -x /bin/busybox ] && [ -f /etc/zcd-aa/p2-runtime.sh ] && [ -d /tmp ]; then
		mkdir -p /tmp/zcd-aa-session
		if /bin/busybox sh /etc/zcd-aa/p2-runtime.sh check >/tmp/zcd-aa-check.log 2>&1; then
			echo "AA runtime check passed"
		else
			echo "AA runtime check did not complete on this host"
			cat /tmp/zcd-aa-check.log 2>/dev/null || true
		fi
		rm -rf /tmp/zcd-aa-session
	fi
else
	echo "AA blocker: saved p2 LEHU runtime is not mounted"
fi

avail=$(awk '/MemAvailable:/ { print $2 }' /proc/meminfo 2>/dev/null || echo 0)
if [ "$avail" -gt 0 ] && [ "$avail" -lt 24000 ]; then
	echo "AA blocker: available RAM ${avail} kB is below the staged runtime budget"
	[ "$MOUNTED" = 1 ] && umount "$P2MNT" 2>/dev/null || true
	exit 2
fi

# USB negotiation would command the front USB-A host. VBUS is unmeasured.
echo "AA blocker: front USB-A VBUS unmeasured; port stays unplugged and uncommanded"
echo "AA USB negotiation pending hardware prerequisites"
echo "AA projection remains disabled until allow-wired and device checks pass"
[ "$MOUNTED" = 1 ] && umount "$P2MNT" 2>/dev/null || true
exit 2

#!/bin/sh
# Foreground, explicitly requested session. No autostart or stored passwords.
# Caller stages verified, root-owned files in RAM. No removable media is executed.
set -eu
umask 077
PATH=/bin:/usr/bin:/sbin:/usr/sbin
export PATH
base=/run/zcd-wifi
bb=/bin/busybox
fail() { echo "WIFI_BLOCKED $1" >&2; exit 2; }
case "${1:-}" in check|connect|developer) ;; *) fail mode;; esac
[ -s /lib/firmware/rtw88/rtw8822b_fw.bin ] || fail firmware
[ -x /usr/sbin/wpa_supplicant ] || fail supplicant
[ -s "$base/network.conf" ] || fail private_profile
[ "$("$bb" stat -c '%u:%a' "$base/network.conf")" = 0:600 ] || fail profile_mode
[ -d /sys/class/net/wlan0 ] || fail interface
dev=$("$bb" readlink -f /sys/class/net/wlan0/device) || fail sysfs
[ "$(cat "$dev/../idVendor")" = 2357 ] && [ "$(cat "$dev/../idProduct")" = 012d ] || fail wrong_adapter
[ "$1" != check ] || { echo WIFI_PREREQS_OK; exit 0; }
if [ "$1" = developer ]; then
 [ -x /usr/sbin/dropbear ] && [ -s "$base/host" ] && [ -s /home/diag/.ssh/authorized_keys ] || fail ssh_files
 [ "$("$bb" stat -c '%u:%a' "$base/host")" = 0:600 ] || fail host_mode
 [ "$("$bb" id -u diag)" = 1001 ] || fail user
fi
mkdir "$base/active" || fail already_active
cleanup() {
 trap - EXIT HUP INT TERM
 for p in ${ssh:-} ${dhcp:-} ${wpa:-}; do kill "$p" 2>/dev/null || true; done
 "$bb" ip addr flush dev wlan0 || true
 "$bb" ip link set wlan0 down || true
 "$bb" rmdir "$base/active"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
"$bb" ip link set wlan0 up
/usr/sbin/wpa_supplicant -Dnl80211 -iwlan0 -c "$base/network.conf" -qq >/dev/null 2>&1 &
wpa=$!
i=0
while [ "$(cat /sys/class/net/wlan0/carrier 2>/dev/null || echo 0)" != 1 ]; do
 kill -0 "$wpa" && [ "$i" -lt 25 ] || fail association
 sleep 1; i=$((i+1))
done
"$bb" udhcpc -n -f -i wlan0 -t 4 -T 3 -s /usr/diag/wifi-lease.sh >/dev/null 2>&1 &
dhcp=$!
address() { "$bb" ip -4 addr show dev wlan0 | awk '/inet /{split($2,a,"/");print a[1];exit}'; }
i=0
while [ -z "$(address)" ]; do
 kill -0 "$dhcp" && [ "$i" -lt 18 ] || fail dhcp
 sleep 1; i=$((i+1))
done
addr=$(address)
echo "WIFI_IP $addr"
if [ "$1" = developer ]; then
 /usr/sbin/dropbear -F -E -s -w -j -k -G diag -I 120 -M 600 -l wlan0 -p "$addr:2222" \
   -r "$base/host" -P "$base/pid" -c '/bin/busybox ip -4 addr show dev wlan0' &
 ssh=$!
fi
while kill -0 "$wpa" && kill -0 "$dhcp" && [ "$(cat /sys/class/net/wlan0/carrier)" = 1 ] && [ "$(address)" = "$addr" ]; do
 [ -z "${ssh:-}" ] || kill -0 "$ssh" || fail ssh_exit
 sleep 2
done

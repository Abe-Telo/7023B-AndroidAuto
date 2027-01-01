#!/bin/sh
# Local subnet only. Never install a default route or change DNS.
set -eu
[ "$interface" = wlan0 ] || exit 1
case "$1" in
 deconfig) /bin/busybox ip addr flush dev wlan0 ;;
 bound|renew)
  case "$ip$subnet" in *[!0-9.]*) exit 1;; esac
  /bin/busybox ifconfig wlan0 "$ip" netmask "$subnet" up ;;
esac

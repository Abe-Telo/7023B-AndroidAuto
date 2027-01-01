#!/bin/sh
# Production supervisor. Do not log commands, scan results, or credentials.
umask 077
export PATH=/bin:/sbin:/usr/bin:/usr/sbin
B=/bin/busybox
R=/tmp/zcd-net
P=/var/log/.highlander-network
L=/ram/wifi-stage.log
KITREL=boot/zcd-wifi-0108.tar.gz
mkdir -p "$R" || exit 1
state() { [ "$1" = "$laststate" ] && return 0; laststate=$1; echo "$1" >"$R/status.new" && mv "$R/status.new" "$R/status"; }
persist() { grep -q ' /var/log ext4 ' /proc/mounts && mkdir -p "$P" && chmod 700 "$P"; }
device() {
 for v in /sys/bus/usb/devices/*/idVendor; do
  [ -f "$v" ] || continue
  [ "$(cat "$v")" = 2357 ] && [ "$(cat "${v%/*}/idProduct")" = 012d ] && return 0
 done
 return 1
}
matched() {
 d=$(readlink -f /sys/class/net/wlan0/device) || return 1
 [ -n "$d" ] && [ "$(cat "$d/../idVendor")" = 2357 ] && [ "$(cat "$d/../idProduct")" = 012d ]
}
# Fixed labels only. Never copy stderr, command arguments or network data.
notes=0
mounted=0
stage_error="Wi-Fi package missing or invalid"
mem_kb() { awk '/MemAvailable:/{print $2; exit}' /proc/meminfo 2>/dev/null; }
tmp_kb() { df -k /tmp 2>/dev/null | awk 'NR==2{print $4; exit}'; }
stage_note() {
 [ "$notes" -lt 96 ] || return 0
 notes=$((notes+1))
 up=unknown
 [ -r /proc/uptime ] && read -r up rest </proc/uptime
 mem=$(mem_kb); tmp=$(tmp_kb)
 line="up=$up step=$1 mem_kb=${mem:-unknown} tmp_kb=${tmp:-unknown}"
 echo "$line" >>"$R/stage.log"
 [ -d /ram ] && echo "$line" >>"$L"
 if persist; then
  mkdir -p /var/log/zcd-ui && echo "$line" >>/var/log/zcd-ui/wifi-stage.log
 fi
}
stage_fail() { stage_error="Wi-Fi: $1"; stage_note "$1"; return 1; }
drop_kit_copy() { rm -f "$R/kit.gz"; }
release_p2() {
 [ "$mounted" = 1 ] || return 0
 umount "$m" && { mounted=0; return 0; }
 umount "$m" && { mounted=0; return 0; }
 stage_note unmount
 return 1
}
mount_p2() {
 m=/mnt/zcd-wifi
 # AA may release its mount between checksum and extraction. Own both reads.
 mkdir -p "$m" || return 1
 if awk -v mp="$m" '$2==mp{found=1} END{exit !found}' /proc/mounts 2>/dev/null; then
  stage_note occupied
  return 1
 fi
 # Never drop noload, even on retry.
 # Convert BusyBox errors to fixed labels only. Do not retain stderr.
 if ! reason=$(mount -t ext4 -o ro,noload,nosuid,nodev,noexec /dev/mmcblk0p2 "$m" 2>&1); then
  case "$reason" in
   *"Device or resource busy"*) stage_note mount-busy;;
   *"No such file"*|*"No such device"*) stage_note mount-device;;
   *"Invalid argument"*) stage_note mount-invalid;;
   *"Input/output error"*) stage_note mount-io;;
   *"Cannot allocate memory"*) stage_note mount-memory;;
   *"Operation not permitted"*|*"Permission denied"*) stage_note mount-denied;;
   *) stage_note mount-other;;
  esac
  unset reason
  return 1
 fi
 unset reason
 mounted=1
 kitroot=$m
 stage_note mounted
 return 0
}
# Busy is live only while Android Auto still owns its session directory.
# A leftover /tmp/zcd-aa-busy file after a crash is not a lock.
aa_busy() {
 [ -e /tmp/zcd-aa-busy ] || return 1
 if [ -d /tmp/zcd-aa-session ]; then
  return 0
 fi
 rm -f /tmp/zcd-aa-busy
 stage_note aa-stale
 return 1
}
stage() {
 release_p2 || { stage_fail unmount; return 1; }
 [ -f "$R/ready" ] && return 0
 touch "$R/staging" || { stage_fail marker; return 1; }
 rc=0
 if aa_busy; then
  stage_fail aa-busy || rc=1
 else
  stage_load || rc=$?
 fi
 rm -f "$R/staging"
 return "$rc"
}
stage_load() {
 drop_kit_copy
 stage_note start
 avail=$(mem_kb)
 if [ -n "$avail" ] && [ "$avail" -lt 6000 ]; then
  stage_fail memory
  return 1
 fi
 kitroot=
 if ! mount_p2; then
  stage_fail mount
  return 1
 fi
 kit="$kitroot/$KITREL"
 copy_error=
 if [ ! -f "$kit" ] || [ -L "$kit" ]; then
  copy_error=archive
 else
  sz=$(stat -c %s "$kit" 2>/dev/null) || sz=
  case "$sz" in
   ''|*[!0-9]*) ;;
   *) [ "$sz" -lt 2000000 ] || copy_error=archive ;;
  esac
 fi
 if [ -n "$copy_error" ]; then
  release_p2
  stage_fail "$copy_error"
  return 1
 fi
 [ -s /etc/wifi-kit.sha256 ] || { release_p2; stage_fail manifest; return 1; }
 want=$(awk '{print $1; exit}' /etc/wifi-kit.sha256 | tr -d '\r')
 got=$("$B" sha256sum "$kit") || { release_p2; stage_fail read; return 1; }
 got=${got%% *}
 if [ -z "$want" ] || [ "$want" != "$got" ]; then
  release_p2
  stage_fail checksum
  return 1
 fi
 stage_note verified
 if ! (set -o pipefail; "$B" gzip -dc "$kit" | "$B" tar -xf - -C /); then
  release_p2
  stage_fail unpack
  return 1
 fi
 release_p2 || { stage_fail unmount; return 1; }
 [ -s /lib/zcd-net/order ] && [ -s /lib/firmware/rtw88/rtw8822b_fw.bin ] &&
  [ -x /usr/sbin/wpa_supplicant ] || { stage_fail contents; return 1; }
 fw=$("$B" sha256sum /lib/firmware/rtw88/rtw8822b_fw.bin | awk '{print $1}')
 [ "$fw" = a72da690597bfa99d8eb6fc2ab090d18d8ad92ac2befd35db1c9e3662d8d8418 ] ||
  { stage_fail firmware; return 1; }
 touch "$R/ready" || { stage_fail ready; return 1; }
 stage_note staged
 return 0
}
modules() {
 [ -s /lib/firmware/rtw88/rtw8822b_fw.bin ] || { stage_note firmware-missing; return 1; }
 while read -r m; do
  [ -n "$m" ] || continue
  n=$(echo "${m%.ko}" | tr - _)
  if [ ! -d "/sys/module/$n" ]; then
   insmod "/lib/zcd-net/$m" || { stage_note "module-$n"; return 1; }
  fi
 done </lib/zcd-net/order
}
cli() { wpa_cli -p "$R/ctrl" -i wlan0 "$@"; }
stop_ssh() {
 if [ -n "$ss" ]; then
  "$B" kill -TERM -- "-$ss" 2>/dev/null || kill "$ss" 2>/dev/null
  wait "$ss" 2>/dev/null
 fi
 ss=
 rm -f "$R/ssh" "$R/fingerprint"
}
stop_link() {
 stop_ssh
 if [ -n "$dh" ]; then kill "$dh"; wait "$dh"; dh=; fi
 if [ -n "$wp" ]; then
  kill "$wp"; wait "$wp"; wp=
  "$B" ip addr flush dev wlan0
  "$B" ip link set wlan0 down
 fi
 rm -f "$R/list" "$R/ctrl/wlan0" "$R/config" "$R/target"
}
cleanup() {
 trap - EXIT TERM INT
 rm -f "$R/staging"
 release_p2
 stop_link
 rm -f "$R/request" "$R/queue" "$R/new" "$R/pid"
 state "Wi-Fi off"
}
address() { "$B" ip -4 addr show dev wlan0 | awk '/inet /{split($2,a,"/");print a[1];exit}'; }
start_ssh() {
 [ -n "$addr" ] && [ -n "$dh" ] && matched || return 1
 [ "$("$B" id -u diag)" = 1001 ] || return 1
 [ -s /home/diag/.ssh/authorized_keys ] || return 1
 mkdir -p /var/run
 if [ ! -s "$R/host" ]; then
  dropbearkey -t ed25519 -f "$R/host" || return 1
 fi
 dropbearkey -y -f "$R/host" | awk '/SHA256:/{print $NF}' >"$R/fingerprint"
 [ -s "$R/fingerprint" ] || return 1
 "$B" setsid dropbear -F -E -w -s -j -k -G diag -l wlan0 -p "$addr:2222" -P "$R/sspid" -r "$R/host" -I 120 -M 600 -c /usr/diag/net-status.sh &
 ss=$!; ssh_addr=$addr
 until_time=$((tick+600))
}
# Persist only an SSID encoded as hex and a derived PSK. Never save a passphrase.
profile() {
 ssid=$1
 [ "${#ssid}" -ge 1 ] && [ "${#ssid}" -le 32 ] || return 1
 key=$(wpa_passphrase "$ssid" | sed -n 's/^[[:space:]]*psk=//p')
 case "$key" in ''|*[!a-f0-9]*) return 1;; esac
 [ "${#key}" = 64 ] || return 1
 hex=$(printf '%s' "$ssid" | "$B" xxd -p -c 32)
 [ -n "$hex" ] || return 1
 printf 'network={\n ssid=%s\n key_mgmt=WPA-PSK\n proto=RSN\n pairwise=CCMP\n psk=%s\n}\n' "$hex" "$key"
}
config() {
 echo "ctrl_interface=$R/ctrl"
 echo 'country=US'
 if [ -s "$R/target" ]; then cat "$R/target"
 elif [ -f "$P/auto" ] && [ -s "$P/network" ]; then
  # Do not parse arbitrary config directives from removable media.
  awk '/^ ssid=[0-9a-f]+$/{s=$1} /^ psk=[0-9a-f]+$/{p=$1}
   END{if(length(s)>=6 && length(s)<=69 && length(s)%2==1 && length(p)==68)
    printf "network={\n %s\n key_mgmt=WPA-PSK\n proto=RSN\n pairwise=CCMP\n %s\n}\n",s,p}' "$P/network"
 fi
}
networks() {
 cli scan_results | awk -F '\t' 'NF==5 && $4~/WPA2-PSK/ && $4~/CCMP/ && $5~/^[ -~]+$/ && $5!~/\\/ && length($5)<=32 && !seen[$5]++ {print $5;if(++n==32) exit}' >"$R/list.new"
 mv "$R/list.new" "$R/list"
}
if [ "${1:-}" = helpers ]; then return 0; fi
[ "$1" = run ] || exit 2
exec >/dev/null 2>&1
trap cleanup EXIT
trap 'exit 0' TERM INT
echo $$ >"$R/pid"
rm -f "$R/ssh" "$R/list" "$R/queue" "$R/request" "$R/staging"
drop_kit_copy
on=0; tick=0; retry=0; scan=0; connected=0
if persist && [ -f "$P/auto" ]; then on=1; fi
state "Wi-Fi off"
stage_note boot
while :; do
 tick=$((tick+1))
 if mv "$R/request" "$R/queue" 2>/dev/null; then
  {
   IFS= read -r cmd
   case "$cmd" in
    scan) if [ "$on" = 0 ] && [ -s "$P/network" ] && persist; then touch "$P/auto"; fi; on=1; retry=0; scan=1;;
    off) on=0; stop_link; rm -f "$P/auto"; state "Wi-Fi off";;
    forget) on=0; stop_link; rm -f "$P/auto" "$P/network"; state "Network forgotten";;
    join)
     IFS= read -r name
     if [ -n "$wp" ] && profile "$name" >"$R/pending"; then
      stop_link; mv "$R/pending" "$R/target"; retry=0; on=1; state "Connecting"
     else state "Join failed - scan again"; fi
     unset name key;;
    ssh) if [ -n "$ss" ]; then stop_ssh; else start_ssh || state "Connect before SSH"; fi;;
   esac
  } <"$R/queue"
  rm -f "$R/queue"
 fi
 if [ "$on" = 1 ] && [ "$tick" -ge "$retry" ]; then
  if ! device; then
   [ -z "$wp" ] || stop_link
   state "Insert Archer T3U"; sleep 1; continue
  fi
  if [ -z "$wp" ]; then
   retry=$((tick+8))
   state "Loading wireless driver"
   if ! stage; then
    if [ "$stage_error" = "Wi-Fi: aa-busy" ]; then
     state "Waiting for Android Auto check"
     retry=$((tick+2))
    else
     state "$stage_error"
    fi
    sleep 1; continue
   fi
   if ! modules; then stage_note module-failed; state "Driver load failed"; sleep 1; continue; fi
   if ! matched; then stage_note waiting-bind; state "Waiting for wlan0"; sleep 1; continue; fi
   stage_note bound
   mkdir -p "$R/ctrl"
   config >"$R/config"
   "$B" ip link set wlan0 up
   wpa_supplicant -Dnl80211 -iwlan0 -c "$R/config" -qq &
   wp=$!; retry=0; scan=1; connected=0; started=$tick
   state "Starting Wi-Fi"; sleep 1; continue
  fi
  if ! kill -0 "$wp" || ! matched; then stop_link; state "Link lost - retrying"; retry=$((tick+4)); continue; fi
  if [ "$scan" = 1 ]; then cli scan; scan=0; refresh=$((tick+4)); state "Scanning"; fi
  if [ "$tick" = "$refresh" ]; then networks; state "Choose a WPA2 network"; fi
  if cli status | grep -qx wpa_state=COMPLETED; then
   if [ -z "$dh" ] || ! kill -0 "$dh"; then
    "$B" udhcpc -f -i wlan0 -s /usr/diag/wifi-lease.sh -t 3 -T 3 -A 10 &
    dh=$!
   fi
   addr=$(address)
   if [ -n "$addr" ]; then
    if [ "$connected" = 0 ] && [ -s "$R/target" ]; then
     if persist && cp "$R/target" "$P/network.tmp" && chmod 600 "$P/network.tmp" && mv "$P/network.tmp" "$P/network" && touch "$P/auto"; then sync; fi
    fi
    connected=1
    if [ -f "$P/auto" ] && { [ ! -s "$R/target" ] || cmp -s "$R/target" "$P/network"; }; then state "Connected - auto reconnect"; else state "Connected - session only"; fi
    if [ -n "$ss" ]; then
     if ! kill -0 "$ss" || [ "$tick" -ge "$until_time" ] || [ "$addr" != "$ssh_addr" ]; then stop_ssh
     else touch "$R/ssh"; fi
    fi
   else stop_ssh; state "Waiting for DHCP"; fi
  else
   if [ -n "$dh" ]; then stop_ssh; kill "$dh"; wait "$dh"; dh=; addr=; "$B" ip addr flush dev wlan0; fi
   if [ "$((tick-started))" -gt 25 ] && grep -q 'network={' "$R/config"; then state "Retrying - check password"; fi
  fi
 fi
 sleep 1
done

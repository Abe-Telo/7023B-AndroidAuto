#!/bin/sh
# Production supervisor. Do not log commands, scan results, or credentials.
umask 077
export PATH=/bin:/sbin:/usr/bin:/usr/sbin
B=/bin/busybox
R=/tmp/zcd-net
P=/var/log/.highlander-network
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
stage_note() {
 [ "$notes" -lt 96 ] || return 0
 notes=$((notes+1))
 up=unknown
 if [ -r /proc/uptime ]; then read -r up rest </proc/uptime; fi
 echo "up=$up step=$1" >>"$R/stage.log"
}
stage_fail() { stage_error="Wi-Fi: $1"; stage_note "$1"; return 1; }
stage() {
 [ -f "$R/ready" ] && return 0
 m=/mnt/zcd-wifi
 stage_note start
 mkdir -p "$m" || { stage_fail mkdir; return 1; }
 if [ "$mounted" = 1 ]; then
  umount "$m" || { stage_fail unmount; return 1; }
  mounted=0
 fi
 mount -t ext4 -o ro,noload,nosuid,nodev,noexec /dev/mmcblk0p2 "$m" || { stage_fail mount; return 1; }
 mounted=1
 stage_note mounted
 # Bound the RAM copy independently of stat support and reported file size.
 copy_error=
 kit="$m/boot/zcd-wifi-0108.tar.gz"
 if [ ! -f "$kit" ] || [ -L "$kit" ]; then
  copy_error=archive
 elif ! "$B" dd if="$kit" of="$R/kit.gz" bs=10000 count=200; then
  copy_error=copy
 fi
 umount "$m" || { stage_fail unmount; return 1; }
 mounted=0
 [ -z "$copy_error" ] || { stage_fail "$copy_error"; return 1; }
 [ -s /etc/wifi-kit.sha256 ] || { stage_fail manifest; return 1; }
 (cd "$R" && "$B" sha256sum -c /etc/wifi-kit.sha256) || { stage_fail checksum; return 1; }
 stage_note verified
 "$B" gzip -dc "$R/kit.gz" | "$B" tar -xf - -C / || { stage_fail unpack; return 1; }
 rm -f "$R/kit.gz"
 [ -s /lib/zcd-net/order ] && [ -s /lib/firmware/rtw88/rtw8822b_fw.bin ] &&
  [ -x /usr/sbin/wpa_supplicant ] || { stage_fail contents; return 1; }
 touch "$R/ready" || { stage_fail ready; return 1; }
 stage_note staged
 return 0
}
modules() {
 while read -r m; do
  [ -n "$m" ] || continue
  n=$(echo "${m%.ko}" | tr - _)
  [ -d "/sys/module/$n" ] || insmod "/lib/zcd-net/$m" || return 1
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
 [ "$mounted" != 1 ] || umount "$m"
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
rm -f "$R/ssh" "$R/list" "$R/queue" "$R/request"
on=0; tick=0; retry=0; scan=0; connected=0
if persist && [ -f "$P/auto" ]; then on=1; fi
state "Wi-Fi off"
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
   if ! stage; then state "$stage_error"; sleep 1; continue; fi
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

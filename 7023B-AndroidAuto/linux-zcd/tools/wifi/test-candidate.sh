#!/bin/bash
# Isolated Docker, ARM binfmt. The card and radio are never mounted.
set -euo pipefail
[[ -f /.dockerenv && $(ls /sys/class/net) == lo ]] || exit 2
pkg=$(realpath "$1")
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
(cd "$pkg"; sha256sum -c <(grep -v '  kit/' SHA256SUMS))
grep -q '  kit/usr/sbin/wpa_supplicant$' "$pkg/SHA256SUMS"
mkdir "$t/root";cd "$t/root"
gzip -dc "$pkg/zcd-0103.cpio.gz"|cpio -id --quiet
test "$(cat etc/zcd-0103)" = ZCD7106-20261231-0108
touch dev/null
mkdir -p tmp/zcd-net
echo invalid >tmp/zcd-net/kit.gz
if chroot . /bin/sh -c 'cd /tmp/zcd-net; /bin/busybox sha256sum -c /etc/wifi-kit.sha256' >/dev/null 2>&1;then exit 1;fi
cp "$pkg/zcd-wifi-0108.tar.gz" tmp/zcd-net/kit.gz
chroot . /bin/sh -ec 'cd /tmp/zcd-net; /bin/busybox sha256sum -c /etc/wifi-kit.sha256; /bin/busybox gzip -dc kit.gz | /bin/busybox tar -xf - -C /'
test -x usr/sbin/wpa_supplicant
test "$(stat -c '%u:%a' home/diag/.ssh/authorized_keys)" = 1001:600
test -s lib/firmware/rtw88/rtw8822b_fw.bin
while read -r m;do test -s "lib/zcd-net/$m";done <lib/zcd-net/order
chroot . /usr/sbin/wpa_supplicant -h 2>&1 |grep nl80211
cat >tmp/profile-test <<'TEST'
set -- helpers
. /usr/diag/wifi-worker.sh
set -e
mkdir -p "$P"
cli() {
 printf 'bssid / frequency / signal level / flags / ssid\n'
 for i in 1 2;do printf '01\t2412\t-30\t[WPA2-PSK-CCMP][ESS]\tLab Wifi\n';done
 printf '01\t2412\t-40\t[ESS]\tNoSecurity\n'
}
networks
[ "$(cat "$R/list")" = "Lab Wifi" ]
if printf 'short\n'|profile Bad >/dev/null; then exit 1; fi
printf 'Lab Wifi\nExample!903\n' >"$R/queue"
{ IFS= read -r name; profile "$name" >"$P/network"; } <"$R/queue"
rm "$R/queue"
! grep -q Example "$P/network"
test "$(stat -c '%a' "$P/network")" = 600
touch "$P/auto"
config >"$R/config"
grep -q '^ ssid=4c61622057696669$' "$R/config"
grep -q '^ psk=' "$R/config"
rm "$P/auto"
config >"$R/nosave"
if grep -q psk "$R/nosave";then exit 1;fi
TEST
chroot . /bin/sh /tmp/profile-test
python3 - <<'PY'
from pathlib import Path
from hashlib import pbkdf2_hmac
k=pbkdf2_hmac('sha1',b'Example!903',b'Lab Wifi',4096,32).hex()
assert ' psk='+k in Path('tmp/zcd-net/config').read_text()
PY
echo WIFI_PROFILE_AND_RECONNECT_OK
# Never use a real client identity or a hardware interface in this test.
ssh-keygen -t ed25519 -q -N '' -f "$t/key"
ssh-keygen -t ed25519 -q -N '' -f "$t/wrong"
sed 's/^/no-pty,no-port-forwarding,no-agent-forwarding,no-X11-forwarding /' "$t/key.pub" >home/diag/.ssh/authorized_keys
sed 's/\bwlan0\b/lo/g' usr/diag/wifi-worker.sh >tmp/loop
sed -i 's/dev wlan0/dev lo/g' usr/diag/net-status.sh
mkdir -p proc
echo 'MemAvailable: 16000 kB' >proc/meminfo
echo '5 5' >proc/uptime
chroot . /bin/sh -c 'set -- helpers; . /tmp/loop; addr=127.0.0.1; dh=1; matched(){ return 0; }; start_ssh || exit 1; sleep 8; stop_ssh' >"$t/sshlog" 2>&1 &
job=$!
sleep 2
chroot . /usr/sbin/dropbearkey -y -f /tmp/zcd-net/host |awk '/^ssh-ed25519/{print "[127.0.0.1]:2222",$1,$2}' >"$t/known"
probe(){
 timeout 4 ssh -F /dev/null -T -o UserKnownHostsFile="$t/known" -o StrictHostKeyChecking=yes -o IdentitiesOnly=yes -o BatchMode=yes -i "$t/$1" -p 2222 "$2@127.0.0.1" echo unexpected
}
probe key diag >"$t/result"
grep -q '^Highlander 0108' "$t/result"
grep -q 'MemAvailable:' "$t/result"
! grep -q unexpected "$t/result"
for args in 'key root' 'wrong diag';do
 if probe $args >"$t/reject" 2>&1;then exit 1;fi
 grep -q 'Permission denied' "$t/reject"
done
wait "$job"
if probe key diag >"$t/after" 2>&1; then exit 1;fi
grep -q 'Connection refused' "$t/after"
echo WIFI_SSH_AUTH_STOP_OK

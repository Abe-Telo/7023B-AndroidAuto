#!/bin/bash
# Input paths must be local copies. No block device or network operations.
set -euo pipefail
tools=$(cd "$(dirname "$0")/.." && pwd)
base=${1:?0107R3 output}
assets=${2:?wifi-0108-local}
out=${3:?new output directory}
: "${ARM_CC:?set ARM_CC}" "${STRIP:?set STRIP}"
echo "76efc7ed1c6e5d65bfed94de605fbc360202a0e4764fa8033fcb922a70973aa5  $base/zcd-0103.cpio.gz" | sha256sum -c -
echo "b2d849493c6b917a16129ca91b9cad0d13288c6239681e2083531395f02e13f1  $base/f1c-boot-0103.scr" |sha256sum -c -
test -f "$assets/authorized_keys"
mkdir "$out"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
root=$tmp/ram
kit=$tmp/kit
mkdir -p "$root" "$kit"/{lib/zcd-net,usr/sbin,home/diag/.ssh}
(cd "$root"; gzip -dc "$base/zcd-0103.cpio.gz"|cpio -id --quiet)
(cd "$assets/modules";sha256sum -c SHA256SUMS)
cp "$assets/modules/"{*.ko,order} "$kit/lib/zcd-net/"
cp -r "$assets/wifi-runtime/lib/." "$kit/lib/"
cp "$assets/wifi-runtime/usr/sbin/"{wpa_supplicant,wpa_cli,wpa_passphrase,dropbear} "$kit/usr/sbin/"
ln -s dropbear "$kit/usr/sbin/dropbearkey"
echo "a72da690597bfa99d8eb6fc2ab090d18d8ad92ac2befd35db1c9e3662d8d8418  $kit/lib/firmware/rtw88/rtw8822b_fw.bin"|sha256sum -c -
awk 'NR!=1 || $1!="ssh-ed25519" || $2!~/^[a-zA-Z0-9+\/=]+$/ {exit 1} {print "no-pty,no-port-forwarding,no-agent-forwarding,no-X11-forwarding",$1,$2}' "$assets/authorized_keys" >"$kit/home/diag/.ssh/authorized_keys"
test -s "$kit/home/diag/.ssh/authorized_keys"
chmod 700 "$kit/home/diag/.ssh"
chmod 600 "$kit/home/diag/.ssh/authorized_keys"
chmod 755 "$kit/usr/sbin/"*
chown -R 1001:1001 "$kit/home/diag"
tar --format=ustar --sort=name --mtime=@0 --numeric-owner -C "$kit" -czf "$out/zcd-wifi-0108.tar.gz" lib usr home
echo "$(sha256sum "$out/zcd-wifi-0108.tar.gz"|cut -d' ' -f1)  kit.gz" >"$root/etc/wifi-kit.sha256"
printf 'root:x:0:0:root:/root:/bin/sh\ndiag:x:1001:1001:Diagnostics:/home/diag:/bin/sh\n' >"$root/etc/passwd"
printf 'root:x:0:\ndiag:x:1001:\n' >"$root/etc/group"
echo /bin/sh >"$root/etc/shells"
# Independent /etc copies unpack first. 0108 hard links left the /etc names
# with size 0 until the late usr/share data arrived.
test -s "$root/usr/share/zcd/splash.zsp"
test -s "$root/usr/share/zcd/highlander.zrgb"
cp "$root/usr/share/zcd/splash.zsp" "$root/etc/toyota-fallback.zsp"
cp "$root/usr/share/zcd/highlander.zrgb" "$root/etc/highlander-fallback.zrgb"
rm -f "$root/usr/share/zcd/splash.zsp" "$root/usr/share/zcd/highlander.zrgb"
ln -s ../../../etc/toyota-fallback.zsp "$root/usr/share/zcd/splash.zsp"
ln -s ../../../etc/highlander-fallback.zrgb "$root/usr/share/zcd/highlander.zrgb"
echo ZCD7106-20270101-0109 >"$root/etc/zcd-0103"
cp "$root/etc/zcd-0103" "$out/zcd-0103.flag"
cp -r "$tools" "$tmp/tools"
cd "$tmp/tools"
export ZCD_HIGHLANDER_ART=$base/highlander.zrgb
make -C ui clean
make -C ui arm ARM_CC="$ARM_CC"
make -C ram arm ARM_CC="$ARM_CC"
"$ARM_CC" -std=c99 -Wall -Wextra -Werror -O2 -static -o diag/zcd-panel-svc.arm diag/zcd-panel-svc.c
dest=$root/usr/diag
sed 's/\r$//' diag/zcd-menu.sh >"$root/usr/bin/zcd-menu.sh"
sh -n "$root/usr/bin/zcd-menu.sh"
cp ram/zcd-ram-init.arm "$root/init"
cp ui/zcd-highlander.arm "$dest/zcd-highlander"
cp diag/zcd-panel-svc.arm "$dest/zcd-panel-svc"
"$STRIP" "$root/init" "$dest/zcd-highlander"
sed 's/\r$//' projection/p2-runtime.sh >"$root/etc/zcd-aa/p2-runtime.sh"
sh -n "$root/etc/zcd-aa/p2-runtime.sh"
tr -d '\r' < projection/lehu-p2.sha256 > "$tmp/lehu-p2.sha256"
cmp "$tmp/lehu-p2.sha256" "$root/etc/zcd-aa/lehu-p2.sha256"
test ! -e "$root/etc/zcd-aa/allow-wired"
cp wifi/worker.sh "$dest/wifi-worker.sh"
cp wifi/{wifi-lease,net-status}.sh ui/zcd-ui.sh diag/{zcd-0103,zcd-0103-collect,zcd-gain-recover,zcd-audio-func}.sh "$dest/"
for f in "$dest"/*.sh; do sed -i 's/\r$//' "$f";chmod 755 "$f";sh -n "$f";done
grep -q 'prepare_fm_only_0109' "$dest/zcd-audio-func.sh"
grep -q 'fat-snap)' "$dest/zcd-audio-func.sh"
cd "$root"
python3 - <<'PY'
import hashlib,pathlib
p=pathlib.Path('etc/zcd-0103-hashes')
paths=dict(init='init',menu='usr/bin/zcd-menu.sh',guide='usr/diag/zcd-0103.sh',collect='usr/diag/zcd-0103-collect.sh',panel='usr/diag/zcd-panel-svc',ui='usr/diag/zcd-highlander',uish='usr/diag/zcd-ui.sh',recover='usr/diag/zcd-gain-recover.sh',audio='usr/diag/zcd-audio-func.sh',wifi='usr/diag/wifi-worker.sh',lease='usr/diag/wifi-lease.sh',netstat='usr/diag/net-status.sh',kitsha='etc/wifi-kit.sha256',splashfb='etc/toyota-fallback.zsp',artfb='etc/highlander-fallback.zrgb',splash='usr/share/zcd/splash.zsp',highlander='usr/share/zcd/highlander.zrgb')
h=dict(x.split() for x in p.read_text().splitlines())
assert set(['init','menu','guide','collect','panel','ui','uish','recover'])<=h.keys()
for k,v in paths.items(): h[k]=hashlib.sha256(pathlib.Path(v).read_bytes()).hexdigest()
p.write_text(''.join(k+' '+v+'\n' for k,v in h.items()))
PY
cp etc/zcd-0103-hashes "$out/"
{
	echo .
	echo ./etc
	echo ./etc/highlander-fallback.zrgb
	echo ./etc/toyota-fallback.zsp
	find . | LC_ALL=C sort | grep -v -e '^\.$' -e '^./etc$' -e '^./etc/highlander-fallback.zrgb$' -e '^./etc/toyota-fallback.zsp$'
} | cpio -o -H newc --quiet >"$tmp/image"
gzip -9n <"$tmp/image" >"$out/zcd-0103.cpio.gz"
test "$(stat -c%s "$tmp/image")" -lt 20971520
test "$(stat -c%s "$out/zcd-0103.cpio.gz")" -lt 6291456
cp "$base"/f1c-boot-0103.{cmd,scr} "$out/"
cd "$out"
sha256sum zcd-* f1c-* >SHA256SUMS
kitdir=$(mktemp -d)
tar -xzf zcd-wifi-0108.tar.gz -C "$kitdir"
(
	cd "$kitdir"
	sha256sum usr/sbin/wpa_supplicant usr/sbin/wpa_cli usr/sbin/wpa_passphrase \
		usr/sbin/dropbear lib/firmware/rtw88/rtw8822b_fw.bin
) | sed 's|  |  kit/|' >>SHA256SUMS
rm -rf "$kitdir"
wc -c *.gz
sha256sum -c <(grep -v '  kit/' SHA256SUMS)
grep -q '  kit/usr/sbin/wpa_supplicant$' SHA256SUMS

#!/bin/bash
# Isolated extra 0109 checks. Fixtures only. No radio, card or UART.
set -euo pipefail
[[ -f /.dockerenv && $(ls /sys/class/net) == lo ]] || exit 2
pkg=$(realpath "$1")
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
(cd "$root"; gzip -dc "$pkg/zcd-0103.cpio.gz"|cpio -id --quiet)
test "$(cat "$root/etc/zcd-0103")" = ZCD7106-20270101-0109
test -s "$root/etc/toyota-fallback.zsp"
test -s "$root/etc/highlander-fallback.zrgb"
test -L "$root/usr/share/zcd/splash.zsp"
test -L "$root/usr/share/zcd/highlander.zrgb"
test "$(readlink "$root/usr/share/zcd/splash.zsp")" = ../../../etc/toyota-fallback.zsp
test "$(readlink "$root/usr/share/zcd/highlander.zrgb")" = ../../../etc/highlander-fallback.zrgb
test "$(stat -c %h "$root/etc/highlander-fallback.zrgb")" = 1
test "$(stat -c %h "$root/etc/toyota-fallback.zsp")" = 1
cmp "$root/usr/share/zcd/splash.zsp" "$root/etc/toyota-fallback.zsp"
cmp "$root/usr/share/zcd/highlander.zrgb" "$root/etc/highlander-fallback.zrgb"
test ! -e "$root/etc/zcd-aa/allow-wired"
echo PACKAGE_EARLY_ART_OK

python3 - <<PY
import subprocess
from pathlib import Path
p=Path("$pkg")/"zcd-0103.cpio.gz"
raw=subprocess.check_output(["gzip","-dc",str(p)])
off=0
order=[]
while off+110<=len(raw):
    if raw[off:off+6]!=b"070701":
        break
    namesize=int(raw[off+94:off+102],16)
    filesize=int(raw[off+54:off+62],16)
    nlink=int(raw[off+38:off+46],16)
    name=raw[off+110:off+110+namesize-1].decode()
    order.append((name,filesize,nlink))
    off=(off+110+namesize+3)&~3
    off=(off+filesize+3)&~3
    if name=="TRAILER!!!":
        break
names=[n for n,_,_ in order]
art=next(x for x in order if x[0] in ("./etc/highlander-fallback.zrgb","etc/highlander-fallback.zrgb"))
splash=next(x for x in order if x[0] in ("./etc/toyota-fallback.zsp","etc/toyota-fallback.zsp"))
assert art[1]>1000000 and art[2]==1, art
assert splash[1]>1000 and splash[2]==1, splash
assert names.index(art[0]) < 8, names[:8]
assert names.index(splash[0]) < 8, names[:8]
print("ART_PACK_ORDER_OK", names[:6])
PY

# Missing archive: stage() must fail closed.
mkdir -p "$root/tmp/zcd-net" "$root/mnt/zcd-wifi"
if chroot "$root" /bin/sh -c 'set -- helpers; . /usr/diag/wifi-worker.sh; stage'; then
  echo missing archive unexpectedly staged; exit 1
fi
echo MISSING_WIFI_ARCHIVE_OK
grep -q 'Waiting for Android Auto check' "$root/usr/diag/wifi-worker.sh"
grep -q 'zcd-aa-verified' "$root/etc/zcd-aa/p2-runtime.sh"
python3 - <<PY
from pathlib import Path
ui=Path("$root")/"usr/diag/zcd-highlander"
data=ui.read_bytes()
assert b"Waiting for Wi-Fi staging" in data
print("AA_WIFI_WAIT_PACKAGED_OK")
PY
grep -q 'phone_skipped' "$root/etc/zcd-aa/p2-runtime.sh"
grep -q 'prepare_fm_only_0109' "$root/usr/diag/zcd-audio-func.sh"
grep -q 'fat-snap)' "$root/usr/diag/zcd-audio-func.sh"
python3 - <<PY
import hashlib
from pathlib import Path
root=Path("$root")
manifest=dict(l.split() for l in (root/"etc/zcd-0103-hashes").read_text().splitlines())
helper=(root/"usr/diag/zcd-audio-func.sh").read_bytes()
assert manifest["audio"]==hashlib.sha256(helper).hexdigest()
print("FAT_HELPER_HASH_OK")
PY
echo AA_CACHE_AND_WIFI_WAIT_PACKAGED_OK
echo TEST_0109_EXTRA_OK

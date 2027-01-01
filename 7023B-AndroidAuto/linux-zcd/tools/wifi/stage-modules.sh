#!/bin/bash
set -euo pipefail
mods=$1
host=$2
out=$3
mkdir "$out"
for m in aes_generic ecb ctr cmac ccm ghash-generic gcm rtw88_8822bu; do
 "$host/sbin/modprobe" --show-depends -d "$mods" -S 6.18.42 "$m"
done | awk '$1=="insmod" && !seen[$2]++ {print $2}' >"$out/paths"
while read -r file; do
 name=$(basename "$file")
 "${CROSS_COMPILE:-$host/bin/arm-linux-}strip" --strip-debug -o "$out/$name" "$file"
 echo "$name" >> "$out/order"
done <"$out/paths"
rm "$out/paths"
cd "$out"
"$host/sbin/modinfo" -F firmware ./rtw88_8822b.ko | grep -Fx rtw88/rtw8822b_fw.bin
"$host/sbin/modinfo" -F alias ./rtw88_8822bu.ko | grep -i '^usb:v2357p012d'
sha256sum *.ko order > SHA256SUMS
sha256sum -c SHA256SUMS

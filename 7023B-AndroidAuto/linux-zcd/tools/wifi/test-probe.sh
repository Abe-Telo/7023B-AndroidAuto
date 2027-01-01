#!/bin/bash
set -eu
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
cat >"$d/check.c" <<'EOF'
#include <string.h>
#include <stdio.h>
#include <assert.h>
#include "wifi_probe.h"
int main(int argc,char **argv) {
 struct wifi_probe w=wifi_read(argv[1]);
 printf("%s\n",wifi_status(&w));
 return !(argc==3 && argv[2][0]=='0'+w.present+w.bound+w.net && !w.ip[0]);
}
EOF
"${CC:-gcc}" -Wall -Werror -static -I"$(dirname "$0")/../ui" "$d/check.c" -o "$d/check"
r=$d/devices
mkdir -p "$r/1-1"
echo 2357 > "$r/1-1/idVendor"
echo 012e > "$r/1-1/idProduct"
"$d/check" "$r" 0
echo 012d > "$r/1-1/idProduct"
"$d/check" "$r" 1
mkdir -p "$r/1-1:1.0/driver"
"$d/check" "$r" 2
mkdir -p "$r/1-1:1.0/net/wlanfake"
"$d/check" "$r" 3
mv "$r/1-1" "$d/unplugged"
"$d/check" "$r" 0
echo PROBE_OK

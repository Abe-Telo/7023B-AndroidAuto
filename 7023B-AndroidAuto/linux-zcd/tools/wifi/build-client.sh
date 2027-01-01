#!/bin/bash
# Rebuild WPA2 client from local source archives, in a clean Linux container.
# DIR must be absolute and contain the two verified tarballs. This script
# writes only to a temporary build directory and the specified runtime.
set -euo pipefail
src=${1:?local archives}
dest=${2:?runtime root}
host=${3:?Buildroot host}
here=$(cd "$(dirname "$0")" && pwd)
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
(cd "$src";sha256sum -c "$here/sources.sha256")
mkdir -p "$dest"/{usr/sbin,lib/firmware/rtw88,licenses}
cd "$d"
tar xzf "$src/libnl-3.12.0.tar.gz"
tar xzf "$src/wpa_supplicant-2.11.tar.gz"
tar xf "$src/regdb.tar.xz"
cd libnl-3.12.0
export CC=$host/bin/arm-linux-gcc AR=$host/bin/arm-linux-ar RANLIB=$host/bin/arm-linux-ranlib
./configure --build=x86_64-pc-linux-gnu --host=arm-linux PKG_CONFIG="$host/bin/pkg-config" --enable-static --disable-shared --disable-cli --disable-pthreads --prefix=/nl
make -j4 lib/libnl-3.la lib/libnl-genl-3.la
cd "$d/wpa_supplicant-2.11/wpa_supplicant"
patch -p1 < "$here/stdin.patch"
cat >.config <<EOF
CONFIG_DRIVER_NL80211=y
CONFIG_LIBNL32=y
LIBNL_INC=$d/libnl-3.12.0/include
CONFIG_TLS=internal
CONFIG_NO_CONFIG_WRITE=y
CONFIG_NO_STDOUT_DEBUG=y
CONFIG_NO_WPS=y
CONFIG_NO_TKIP=y
CONFIG_NO_WEP=y
CONFIG_BACKEND=file
CONFIG_OS=unix
CONFIG_ELOOP=eloop
CONFIG_INTERNAL_LIBTOMMATH=y
CONFIG_CTRL_IFACE=y
EOF
export CFLAGS="-Os -ffunction-sections -fdata-sections" LDFLAGS="-Wl,--gc-sections -L$d/libnl-3.12.0/lib/.libs" LIBS="-lnl-genl-3 -lnl-3"
make -j4 CC="$CC" wpa_supplicant wpa_cli wpa_passphrase
for b in wpa_supplicant wpa_cli wpa_passphrase; do "$host/bin/arm-linux-strip" -o "$dest/usr/sbin/$b" "$b";done
cp "$src/rtw8822b_fw.bin" "$dest/lib/firmware/rtw88/"
cp "$d/wireless-regdb-2026.05.30"/regulatory.db* "$dest/lib/firmware/"
cp "$src/LICENCE.rtlwifi_firmware.txt" "$d/libnl-3.12.0/COPYING" "$dest/licenses/"
cp ../README "$dest/licenses/wpa-README"
cp "$d/wireless-regdb-2026.05.30/LICENSE" "$dest/licenses/regdb"

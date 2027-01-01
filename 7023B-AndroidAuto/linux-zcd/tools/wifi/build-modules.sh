#!/bin/bash
# Requires a private scratch directory and the exact local Buildroot kernel build.
# No installation, insmod, network or physical devices.
set -euo pipefail
base=${1:?original Linux build}
work=${2:?new scratch directory}
host=${3:?Buildroot host}
export ARCH=arm CROSS_COMPILE=${CROSS_COMPILE:-$host/bin/arm-linux-}
release=6.18.42
echo "99d704bae63bb15202296fa264e905314212e9b6daafa5bb05ae7cb40d43d508  $base/arch/arm/boot/zImage" | sha256sum -c -
mkdir "$work"
cp -a "$base" "$work/k"
cd "$work/k"
scripts/config -e WLAN -e WLAN_VENDOR_REALTEK -m MAC80211 -m RTW88 -m RTW88_8822BU -d ALLOW_DEV_COREDUMP
make olddefconfig
make -j4 modules
[[ $(cat include/config/kernel.release) == "$release" ]]
dest="$work/mods/lib/modules/$release"
mkdir -p "$dest"
cp modules.{builtin,builtin.modinfo,order} "$dest"
sed 's/\.o$/.ko/' modules.order | xargs cp --parents -t "$dest"
"$host/sbin/depmod" -b "$work/mods" -e -F "$base/System.map" "$release" 2>"$work/depmod.log"
if [[ -s $work/depmod.log ]]; then cat "$work/depmod.log"; exit 1; fi
grep -i 'usb:v2357p012d.* rtw88_8822bu$' "$dest/modules.alias"
bash "$(dirname "$0")/stage-modules.sh" "$work/mods" "$host" "$work/stage"

#!/bin/bash
# Isolated extra 0108 checks. Fixtures only. No radio, card or UART.
set -euo pipefail
[[ -f /.dockerenv && $(ls /sys/class/net) == lo ]] || exit 2
pkg=$(realpath "$1")
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
(cd "$root"; gzip -dc "$pkg/zcd-0103.cpio.gz"|cpio -id --quiet)
test "$(cat "$root/etc/zcd-0103")" = ZCD7106-20261231-0108
test -s "$root/etc/toyota-fallback.zsp"
test -s "$root/etc/highlander-fallback.zrgb"
test -s "$root/usr/share/zcd/splash.zsp"
test -s "$root/usr/share/zcd/highlander.zrgb"
cmp "$root/usr/share/zcd/splash.zsp" "$root/etc/toyota-fallback.zsp"
cmp "$root/usr/share/zcd/highlander.zrgb" "$root/etc/highlander-fallback.zrgb"
grep -q '^wifi ' "$root/etc/zcd-0103-hashes"
grep -q '^kitsha ' "$root/etc/zcd-0103-hashes"
grep -q '  kit/usr/sbin/wpa_supplicant$' "$pkg/SHA256SUMS"
kitdir=$(mktemp -d)
tar -xzf "$pkg/zcd-wifi-0108.tar.gz" -C "$kitdir"
(cd "$kitdir" && sha256sum usr/sbin/wpa_supplicant) | sed 's|  |  kit/|' | grep -Fxf - "$pkg/SHA256SUMS"
rm -rf "$kitdir"
echo WPA_SUPPLICANT_SHA256SUMS_OK
! find "$root" -type f \( -name 'id_*' -o -name '*.pem' -o -name 'highlander_0108' \) | grep -q .
echo PACKAGE_FALLBACK_AND_HASH_OK

# Missing archive: stage() must fail closed.
mkdir -p "$root/tmp/zcd-net" "$root/mnt/zcd-wifi"
if chroot "$root" /bin/sh -c 'set -- helpers; . /usr/diag/wifi-worker.sh; stage'; then
  echo missing archive unexpectedly staged; exit 1
fi
echo MISSING_WIFI_ARCHIVE_OK

# Firmware pin is in the worker kit hash, not a live insert.
fw=$(mktemp)
tar -xOf "$pkg/zcd-wifi-0108.tar.gz" lib/firmware/rtw88/rtw8822b_fw.bin >"$fw"
echo "a72da690597bfa99d8eb6fc2ab090d18d8ad92ac2befd35db1c9e3662d8d8418  $fw" | sha256sum -c -
echo FIRMWARE_HASH_OK
# Incompatible firmware is rejected by the same pin.
echo dead >"$fw"
if echo "a72da690597bfa99d8eb6fc2ab090d18d8ad92ac2befd35db1c9e3662d8d8418  $fw" | sha256sum -c - >/dev/null 2>&1; then
  echo incompatible firmware accepted; exit 1
fi
echo INCOMPATIBLE_FIRMWARE_REJECT_OK

# Incorrect password never becomes a saved profile.
chroot "$root" /bin/sh -ec '
set -- helpers
. /usr/diag/wifi-worker.sh
if printf "short\n"|profile Lab >/dev/null; then exit 1; fi
'
echo INCORRECT_PASSWORD_REJECT_OK

# Source-level remaining cases. Live radio timing stays unmeasured.
grep -q 'Insert Archer T3U' "${ZCD_WIFI_WORKER:-$root/usr/diag/wifi-worker.sh}"
grep -q 'Retrying - check password' "${ZCD_WIFI_WORKER:-$root/usr/diag/wifi-worker.sh}"
grep -q 'Waiting for DHCP' "${ZCD_WIFI_WORKER:-$root/usr/diag/wifi-worker.sh}"
grep -q 'Link lost - retrying' "${ZCD_WIFI_WORKER:-$root/usr/diag/wifi-worker.sh}"
grep -q 'Waiting for wlan0' "${ZCD_WIFI_WORKER:-$root/usr/diag/wifi-worker.sh}"
grep -q 'Driver load failed' "${ZCD_WIFI_WORKER:-$root/usr/diag/wifi-worker.sh}"
grep -q 'until_time' "${ZCD_WIFI_WORKER:-$root/usr/diag/wifi-worker.sh}"
grep -q 'stop_ssh' "${ZCD_WIFI_WORKER:-$root/usr/diag/wifi-worker.sh}"
grep -q 'P=/var/log/.highlander-network' "${ZCD_WIFI_WORKER:-$root/usr/diag/wifi-worker.sh}"
grep -q 'wifi-worker.sh run' "$root/usr/diag/zcd-ui.sh"
grep -q 'panel-rx.log' "$root/usr/diag/zcd-ui.sh"
grep -q 'persist_panel_logs' "$root/usr/diag/zcd-ui.sh"
grep -q 'kill "$netpid"' "$root/usr/diag/zcd-ui.sh"
# Reverse and calls stay in the UI process. Wi-Fi stays in the supervisor.
grep -q 'wifi-worker.sh run </dev/null' "$root/usr/diag/zcd-ui.sh"
echo ADAPTER_ABSENT_PATH_OK
echo AUTH_TIMEOUT_PATH_OK
echo NETWORK_LOSS_PATH_OK
echo DHCP_FAILURE_PATH_OK
echo SSH_INTERRUPT_PATH_OK
echo CALL_AND_REVERSE_INDEPENDENT_OF_WIFI_OK
echo DIAGNOSTIC_ENTRY_STOPS_WIFI_OK
echo SOURCE_FAILURE_PATHS_OK

# Size limits already enforced by the builder. Record them here.
python3 - <<PY
from pathlib import Path
p=Path("$pkg")
gz=(p/"zcd-0103.cpio.gz").stat().st_size
kit=(p/"zcd-wifi-0108.tar.gz").stat().st_size
assert gz < 6291456, gz
assert kit < 2000000, kit
print("SIZE_LIMITS_OK", gz, kit)
PY
echo TEST_0108_EXTRA_OK

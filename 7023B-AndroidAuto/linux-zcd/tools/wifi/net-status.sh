#!/bin/sh
# Forced, read-only diagnostic. No caller-supplied commands or private logs.
echo "Highlander 0108"
echo "Network"
 /bin/busybox ip -4 addr show dev wlan0
/bin/grep -E '^(MemAvailable|MemFree|CmaFree):' /proc/meminfo
/bin/cat /proc/uptime

#!/bin/sh
# Host timeout test for the diagnostic runner. Does not write the SD card.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
WORK=${ZCD_TIMEOUT_WORK:-$ROOT/output/host-diag-timeout}
rm -rf "$WORK"
mkdir -p "$WORK/boot" "$WORK/log"
cp "$ROOT/output/diag-fat/zcd-runner.sh" "$WORK/boot/zcd-runner.sh"
# A hanging usb helper must time out. Later independent steps still run.
cat > "$WORK/boot/zcd-tests.conf" <<'EOF'
countdown 5
step usb Hang USB helper
step wait Independent wait after hang
step report Write diagnostic report
EOF
cat > "$WORK/boot/usb-observe" <<'EOF'
#!/bin/sh
echo "usb observe hanging"
sleep 30
EOF
chmod 755 "$WORK/boot/zcd-runner.sh" "$WORK/boot/usb-observe"

START=$(date +%s)
ZCD_HOST_TEST=1 ZCD_FAST=1 ZCD_BOOTMNT="$WORK/boot" ZCD_LOGROOT="$WORK/log" \
	/bin/sh "$WORK/boot/zcd-runner.sh" start
END=$(date +%s)
ELAPSED=$((END - START))

test -f "$WORK/log/STARTED"
test -f "$WORK/log/DONE"
test -f "$WORK/log/diag-report.txt"
grep -q 'timeout 10s' "$WORK/log/board-probe.log"
grep -q 'STEP FAIL usb' "$WORK/log/step-results.log"
grep -q 'STEP OK wait' "$WORK/log/step-results.log"
grep -q 'STEP OK report' "$WORK/log/step-results.log"
grep -q 'DIAG DONE ZCD7106-20261222-0081R1' "$WORK/log/diag-report.txt"
# Startup, the usb step, and the report each call usb-observe. Each call is
# limited to 10 s. An unbounded hang would take several 30 s sleeps.
if [ "$ELAPSED" -lt 20 ]; then
	echo "FAIL timeout too short elapsed=${ELAPSED}"
	exit 1
fi
if [ "$ELAPSED" -gt 90 ]; then
	echo "FAIL timeout too long elapsed=${ELAPSED}"
	exit 1
fi
echo "PASS diagnostic_timeout elapsed=${ELAPSED}"

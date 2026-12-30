#!/bin/sh
set -eu
Z_TMP=$(mktemp -d)
trap "rm -rf $Z_TMP" EXIT
LOGROOT=$Z_TMP Z_I0=0 Z_M0=0 Z_ALO=39 Z_AHI=40
z_live(){ return 0; }
sed -n "/^panel_timeline()/,/^}/p; /^panel_sort()/,/^}/p; /^panel_signals()/,/^}/p; /^panel_range()/,/^}/p" "$(dirname "$0")/zcd-0103.sh" > "$Z_TMP/fns"
. "$Z_TMP/fns"
: > "$Z_TMP/ptouch"
echo "OBS adc_window start=156809 t=157819 time=x samples=48 min=32 max=32 last=32" > "$Z_TMP/input-events.log.prev"
cat > "$Z_TMP/input-events.log" <<EOF
OBS adc_window start=1568200 t=1569000 time=x samples=48 min=32 max=32 last=32
OBS adc_window start=1569000 t=1570000 time=x samples=48 min=39 max=40 last=39
OBS touch t=157819
OBS touch t=1571000
EOF
panel_timeline 1568750 1572840 > "$Z_TMP/pline"
test "$(wc -l < "$Z_TMP/pline")" -eq 3
grep -q "^1569000 PARTIAL " "$Z_TMP/pline"
test "$(panel_range "")" = "39 40"
test -z "$(panel_signals < "$Z_TMP/pline")"
echo PANEL_TIMING_R1_OK

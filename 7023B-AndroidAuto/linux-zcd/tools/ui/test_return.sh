#!/bin/sh
# Run from tools/ui in a disposable host build directory.
set -eu
make
python3 test_0106_ui.py
python3 test_0107_ui.py
python3 test_0107r3.py
cc -std=c99 -O2 -Wall -Wextra -Werror test_zcd_panel.c -o test-zcd-panel
./test-zcd-panel
make -C ../diag zcd-panel-svc
../diag/zcd-panel-svc --host-test
python3 test_0107_panel.py
python3 ../diag/replay_panel_extra.py ../diag/zcd-panel-svc
spi=""
if [ -n "${ZCD_SPI:-}" ] && [ -f "$ZCD_SPI" ]; then
	spi=$ZCD_SPI
elif [ -f ../../../backups/spi-original.bin ]; then
	spi=../../../backups/spi-original.bin
else
	dir=$(pwd)
	while [ "$dir" != / ] && [ -n "$dir" ]; do
		if [ -f "$dir/backups/spi-original.bin" ]; then
			spi=$dir/backups/spi-original.bin
			break
		fi
		parent=$(dirname "$dir")
		[ "$parent" = "$dir" ] && break
		dir=$parent
	done
fi
test -n "$spi"
python3 ../audio/audit_panel_extra.py "$spi"
cc -std=c99 -O2 -Wall -Wextra -Werror test_return.c zcd_draw.c -lm -o test-return
./test-return
cc -std=c99 -O2 -Wall -Wextra -Werror test_display_return.c zcd_draw.c -lm -o test-display-return
display_dir=$(mktemp -d)
(cd "$display_dir" && "$OLDPWD/test-display-return")
if [ -f /work/f1c200s-linux-zcd/output/0107r3-return/p3/zcd-ui/prefs.conf ]; then
	real_dir=$(mktemp -d)
	(cd "$real_dir" && "$OLDPWD/test-display-return" /work/f1c200s-linux-zcd/output/0107r3-return/p3/zcd-ui/prefs.conf)
fi
for f in zcd-ui.sh ../diag/zcd-0103.sh ../diag/zcd-fgain.sh ../diag/zcd-gain-recover.sh ../diag/zcd-menu.sh ../diag/zcd-audio-func.sh; do sh -n "$f"; done
tr -d '\r' <highlander-touch.cal | grep -qx 'invert_x 1'
grep -q 'tools/ui/highlander-touch.cal' ../build-0103-initramfs.sh
# Exercise the actual launch loop, replacing hardware programs with counters.
python3 - <<'PY'
from pathlib import Path
import subprocess
launch = Path('zcd-ui.sh').read_text()
loop = launch[launch.index('\nstart_prod_helpers || {'):]
loop = loop.replace('/bin/sh /usr/diag/wifi-worker.sh run </dev/null >/dev/null 2>&1 &', 'true &')
loop = loop.replace('/usr/diag/zcd-highlander >>"$LOGROOT/ui.log" 2>&1', 'exit_ui')
loop = loop.replace('2>/dev/null', '')
assert '/usr/' not in loop and '/dev/' not in loop
for status,count,entry in [(0,1,2),(20,2,2),(1,1,2),(0,1,4),(20,2,4),(1,1,4)]:
    setup = f"""
start_prod_helpers() {{ echo START; }}
exit_ui() {{ return {entry}; }}
run_diag() {{ echo DIAG; last=$code; code=0; return "$last"; }}
persist_panel_logs() {{ :; }}
restore_pe11() {{ :; }}
"""
    r = subprocess.run(['sh'], input=f'code={status}\n'+setup+loop, text=True,
                       capture_output=True, timeout=3)
    assert r.stdout.split() == ['START','DIAG']*count and r.returncode == int(status==1), r
print('RETURN_LAUNCH_OK')
PY
cc -std=c99 -O2 -Wall -Wextra -Werror test_features.c zcd_draw.c -lm -o test-features
dir=$(mktemp -d)
bin="$PWD/test-features"
(cd "$dir" && "$bin")

cc -std=c99 -O2 -Wall -Wextra -Werror test_return_r1.c zcd_draw.c -lm -o test-r1-return
cc -std=c99 -O2 -Wall -Wextra -Werror test_r1_screens.c zcd_draw.c -lm -o test-r1-screens
bin="$PWD/test-r1-return"
screens="$PWD/test-r1-screens"
(cd "$dir" && "$bin" && "$screens")
art=""
for cand in "${ZCD_HIGHLANDER_ART:-}" highlander.zrgb /usr/share/zcd/highlander.zrgb \
	/work/f1c200s-linux-zcd/output/0107r3/highlander.zrgb \
	/work/f1c200s-linux-zcd/output/0107r2/highlander.zrgb \
	/work/f1c200s-linux-zcd/output/0107r1/highlander.zrgb; do
	[ -n "$cand" ] && [ -f "$cand" ] && art=$cand && break
done
if [ -n "$art" ]; then
	prefs="$dir/returned-prefs.conf"
	cat > "$prefs" <<'EOF'
volume=32
call_vol=27
mute=0
source=AUX
freq=10670
brightness=100
daynight=0
lights_cal=0
lights_auto=0
EOF
	ZCD_UI_PREFS="$prefs" ./zcd-highlander --host --ppm "$dir/home-art.ppm" --page home --art "$art"
	test -s "$dir/home-art.ppm"
	echo HIGHLANDER_HOME_ART_OK
fi

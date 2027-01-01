#!/bin/sh
# Production Highlander launcher. Starts the MCU service once, then the UI.
# The MCU service remains the exclusive UART owner.
# Diagnostic recovery runs if the UI cannot start or the user opens Diagnostics.

REV=${ZCD_MENU_REV:-ZCD7106-20270101-0109}
if grep -q 'ZCD_LIVE_PACKAGE=1' /etc/zcd-live.conf 2>/dev/null; then
	export ZCD_LIVE_PACKAGE=1
fi
export ZCD_MENU_REV="$REV"
LOGROOT=${ZCD_LOGROOT:-/ram/$REV}
mkdir -p "$LOGROOT" /tmp/zcd-ui /var/log/zcd-ui 2>/dev/null || true
export ZCD_LOGROOT="$LOGROOT"
export ZCD_UI_PREFS=${ZCD_UI_PREFS:-/var/log/zcd-ui/prefs.conf}
export ZCD_UI_MAP=${ZCD_UI_MAP:-/var/log/zcd-ui/panel.map}
export ZCD_HIGHLANDER_ART=${ZCD_HIGHLANDER_ART:-/etc/highlander-fallback.zrgb}
if [ ! -r "$ZCD_HIGHLANDER_ART" ] && [ -r /usr/share/zcd/highlander.zrgb ]; then
	export ZCD_HIGHLANDER_ART=/usr/share/zcd/highlander.zrgb
fi
if [ ! -r "$ZCD_HIGHLANDER_ART" ] && [ -r /etc/highlander-fallback.zrgb ]; then
	export ZCD_HIGHLANDER_ART=/etc/highlander-fallback.zrgb
fi
{
	for p in /etc/highlander-fallback.zrgb /usr/share/zcd/highlander.zrgb \
		/etc/toyota-fallback.zsp /usr/share/zcd/splash.zsp; do
		if [ -r "$p" ]; then
			echo "UI asset present path=$p bytes=$(wc -c <"$p" 2>/dev/null || echo 0)"
		else
			echo "UI asset missing path=$p"
		fi
	done
	echo "UI art selected path=$ZCD_HIGHLANDER_ART"
} >>"$LOGROOT/ui.log" 2>/dev/null || true
if [ "${ZCD_LIVE_PACKAGE:-0}" = 1 ]; then
	export ZCD_PE11_EXECUTE=1
	# Keep the Linux text cursor out of framebuffer screens.
	if [ -c /dev/tty0 ]; then
		printf "\033[?25l" >/dev/tty0 2>/dev/null || true
	fi
fi

restore_pe11() {
	[ -f /tmp/zcd-ui-pe11 ] || return 0
	set -- $(cat /tmp/zcd-ui-pe11)
	if [ -x /usr/diag/zcd-reg ] && [ -n "${1:-}" ] && [ -n "${2:-}" ]; then
		if ZCD_PE11_EXECUTE=1 /usr/diag/zcd-reg pe11 restore "$1" "$2" >/dev/null 2>&1; then
			rm -f /tmp/zcd-ui-pe11
		fi
		return 0
	fi
	rm -f /tmp/zcd-ui-pe11
}

stop_pidfile() {
	_spf=$1
	[ -f "$_spf" ] || return 0
	_spid=$(cat "$_spf" 2>/dev/null || true)
	[ -n "$_spid" ] || { rm -f "$_spf"; return 0; }
	kill "$_spid" 2>/dev/null || true
	_si=0
	while kill -0 "$_spid" 2>/dev/null && [ "$_si" -lt 60 ]; do
		usleep 50000
		_si=$((_si + 1))
	done
	kill -0 "$_spid" 2>/dev/null && kill -9 "$_spid" 2>/dev/null
	rm -f "$_spf"
}

start_mcu() {
	if [ -f "$LOGROOT/mcu-svc.pid" ] && kill -0 "$(cat "$LOGROOT/mcu-svc.pid")" 2>/dev/null; then
		return 0
	fi
	if [ -x /usr/diag/zcd-mcu-svc ] && [ "${ZCD_LIVE_PACKAGE:-0}" = 1 ]; then
		ZCD_MCU_TX=1 ZCD_MCU_TX_PROFILE=0103 ZCD_MCU_REDACT=1 \
			ZCD_MCU_DISPLAY=/tmp/zcd-ui/meta \
			/usr/diag/zcd-mcu-svc --tx-enable --device /dev/ttyS2 --baud 460800 \
			--dir "$LOGROOT" --seconds 0 >>"$LOGROOT/ui-mcu.log" 2>&1 &
		echo $! > "$LOGROOT/mcu-svc.pid"
	fi
}

start_touch() {
	if [ -f /tmp/zcd-ui-touch.pid ] && kill -0 "$(cat /tmp/zcd-ui-touch.pid)" 2>/dev/null; then
		return 0
	fi
	if [ -x /usr/diag/zcd-touch-choice ]; then
		rm -f /tmp/zcd-ui-tap /tmp/zcd-ui-tap.q /tmp/zcd-ui-claimed
		/usr/diag/zcd-touch-choice --stream /tmp/zcd-ui-tap >>"$LOGROOT/ui-touch.log" 2>&1 &
		echo $! > /tmp/zcd-ui-touch.pid
	fi
}

pref_volume() {
	_pv=20
	if [ -f "$ZCD_UI_PREFS" ]; then
		_pv=$(awk -F= '/^volume=/{print $2; exit}' "$ZCD_UI_PREFS")
	fi
	case "$_pv" in
	[0-9]|[1-3][0-9]) ;;
	*) _pv=20 ;;
	esac
	echo "$_pv"
}

start_knob() {
	if [ -f /tmp/zcd-ui-knob.pid ] && kill -0 "$(cat /tmp/zcd-ui-knob.pid)" 2>/dev/null; then
		return 0
	fi
	if [ -x /usr/diag/zcd-input-watch ] && [ "${ZCD_LIVE_PACKAGE:-0}" = 1 ]; then
		/usr/diag/zcd-input-watch --persist --vol-start "$(pref_volume)" --vol-max 39 \
			--vol-file /tmp/zcd-ui-vol --invert-knob >>"$LOGROOT/ui-knob.log" 2>&1 &
		echo $! > /tmp/zcd-ui-knob.pid
	fi
}

start_panel() {
	if [ -f /tmp/zcd-ui-panel.pid ] && kill -0 "$(cat /tmp/zcd-ui-panel.pid)" 2>/dev/null; then
		return 0
	fi
	if [ -x /usr/diag/zcd-panel-svc ] && [ "${ZCD_LIVE_PACKAGE:-0}" = 1 ]; then
		/usr/diag/zcd-panel-svc --persist --dir "$LOGROOT" >>"$LOGROOT/ui-panel.log" 2>&1 &
		echo $! > /tmp/zcd-ui-panel.pid
	fi
}

persist_panel_logs() {
	mkdir -p /var/log/zcd-ui 2>/dev/null || true
	[ -f "$LOGROOT/ui.log" ] && cp "$LOGROOT/ui.log" /var/log/zcd-ui/ui.log 2>/dev/null || true
	[ -f "$LOGROOT/panel-rx.log" ] && cp "$LOGROOT/panel-rx.log" /var/log/zcd-ui/panel-rx.log 2>/dev/null || true
	[ -f "$LOGROOT/panel-samples.log" ] && cp "$LOGROOT/panel-samples.log" /var/log/zcd-ui/panel-samples.log 2>/dev/null || true
	[ -f /tmp/zcd-ui-panel ] && cp /tmp/zcd-ui-panel /var/log/zcd-ui/panel-actions.log 2>/dev/null || true
	[ -f /ram/wifi-stage.log ] && cp /ram/wifi-stage.log /var/log/zcd-ui/wifi-stage.log 2>/dev/null || true
	[ -f /tmp/zcd-net/stage.log ] && cp /tmp/zcd-net/stage.log /var/log/zcd-ui/wifi-stage.log 2>/dev/null || true
}

stop_ui_helpers() {
	persist_panel_logs
	stop_pidfile /tmp/zcd-ui-touch.pid
	stop_pidfile /tmp/zcd-ui-knob.pid
	stop_pidfile /tmp/zcd-ui-panel.pid
	rm -f /tmp/zcd-ui-learning /tmp/zcd-ui-panel /tmp/zcd-ui-lights
}

stop_mcu() {
	stop_pidfile "$LOGROOT/mcu-svc.pid"
	rm -f /tmp/zcd-ui/meta /tmp/zcd-ui/meta.tmp
}

recover_leftover_gain() {
	_rf=
	for p in /usr/diag/zcd-gain-recover.sh "${0%/*}/zcd-gain-recover.sh"; do
		[ -x "$p" ] || [ -f "$p" ] && { _rf=$p; break; }
	done
	[ -n "$_rf" ] || {
		echo "leftover diagnostic gain recover helper missing" >>"$LOGROOT/ui.log"
		return 1
	}
	/bin/sh "$_rf" || {
		echo "leftover diagnostic gain restore failed" >>"$LOGROOT/ui.log"
		return 1
	}
}

start_prod_helpers() {
	recover_leftover_gain || return 1
	start_mcu
	start_touch
	start_knob
	start_panel
}

run_diag() {
	_diag_rc=1
	restore_pe11
	stop_ui_helpers
	stop_mcu
	if [ -x /usr/bin/zcd-menu.sh ]; then
		if [ -x /usr/diag/zcd-highlander ] && [ ! -f /etc/zcd-ui-diag ]; then
			ZCD_UI_ENTRY="${ZCD_UI_ENTRY:-}" ZCD_UI_RETURN=1 /bin/sh /usr/bin/zcd-menu.sh
			_diag_rc=$?
		else
			/bin/sh /usr/bin/zcd-menu.sh
			_diag_rc=$?
		fi
	fi
	stop_ui_helpers
	stop_mcu
	return "$_diag_rc"
}

if [ "${ZCD_UI_MODE:-prod}" = diag ] || [ -f /etc/zcd-ui-diag ]; then
	run_diag
	exit $?
fi

if [ ! -x /usr/diag/zcd-highlander ]; then
	echo "UI missing; diagnostic recovery" >>"$LOGROOT/ui.log"
	run_diag
	exit $?
fi

start_prod_helpers || {
	echo "production helpers blocked until leftover gain is restored" >>"$LOGROOT/ui.log"
	run_diag
	exit $?
}
while true; do
	/bin/sh /usr/diag/wifi-worker.sh run </dev/null >/dev/null 2>&1 &
	netpid=$!
	/usr/diag/zcd-highlander >>"$LOGROOT/ui.log" 2>&1
	rc=$?
	kill "$netpid" 2>/dev/null
	wait "$netpid" 2>/dev/null
	if [ "$rc" = 2 ] || [ "$rc" = 4 ]; then
		ZCD_UI_ENTRY="$rc" run_diag
		# Only an explicit Home requests a restart. FINISH returns to RAM init.
		_diag_rc=$?
		[ "$_diag_rc" = 20 ] || exit "$_diag_rc"
		start_prod_helpers || {
			echo "production helpers blocked until leftover gain is restored" >>"$LOGROOT/ui.log"
			exit 1
		}
		continue
	fi
	if [ "$rc" = 3 ]; then
		echo "UI save and shutdown" >>"$LOGROOT/ui.log"
		persist_panel_logs
		restore_pe11
		exit 0
	fi
	if [ "$rc" != 0 ]; then
		echo "UI exit $rc; diagnostic recovery" >>"$LOGROOT/ui.log"
		run_diag
	fi
	restore_pe11
	persist_panel_logs
	break
done

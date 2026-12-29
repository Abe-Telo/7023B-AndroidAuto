/* Persistent MCU UART service for ZCD7106.
 * Default receive path: /dev/ttyS2 at 460800.
 * Validates factory 55 AA frames, dispatches receive commands, and logs.
 * Transmit stays disabled unless --tx-enable and ZCD_MCU_TX=1.
 * Default allowed transmit commands are factory mute 0x83 and unmute 0x84.
 * ZCD_MCU_TX_PROFILE=0103 also allows verified ordinary Bluetooth runtime
 * commands. Firmware update, steering reset and guessed commands stay closed.
 * The running service owns the UART exclusively. Command files are the
 * only menu path. There is no startup transmit, retry loop, or update mode.
 */
#define _DEFAULT_SOURCE
#include "zcd_mcu_frame.h"
#include "../ui/zcd_panel_table.h"

#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/stat.h>
#include <termios.h>
#include <time.h>
#include <unistd.h>

#ifndef TIOCEXCL
#define TIOCEXCL 0x540C
#endif

static FILE *g_log;
static FILE *g_raw;
static int g_frames;
static int g_good;
static int g_clock;
static int g_keys;
static int g_routes;
static int g_source = -1, g_mode = -1, g_app_state = -1;
static int g_unknown;

static int profile_0103(void);
static int redact_rx(uint8_t command);
static int map_app_state(int source, int mode, int previous);

/* 0103 state. Legacy profiles never touch these. */
static int g_0103;
static const char *g_dir = ".";
static long g_log_max = 768 * 1024;
static long g_raw_max = 384 * 1024;
static int g_log_seg;
static int g_raw_seg;
static long long g_rx14_ms = -1;
static long long g_rx15_ms = -1;
static long long g_link_ms = -1;
static int g_rx14_seq;
static int g_bad;
static int g_last_tx = -1;
static long long g_last_tx_ms = -1;
static int g_event_seq;
static int g_events_written;
static int g_key = -1, g_flags = -1, g_map = -1;
static int g_word33 = -1, g_word34 = -1;
static int g_rec16, g_rec17;
static long long g_clock_ms = -1;
static int g_clk_year, g_clk_mon, g_clk_day, g_clk_hour, g_clk_min, g_clk_sec;
static long long g_repeat_ms[256];
static unsigned g_counts[256];
static char g_display[5][64];
static long long g_bt_first_ms = -1;
static int g_bt_first = -1;
static int g_call_trail = -1;
static int g_state_dirty;
static long long g_state_ms;
static int g_authorized = -1;
#define CALL_FRESH_MS 4000
#define BT_FRESH_MS 5000
#define LINK_FRESH_MS 5000
static long long g_call_ms = -1;
static long long g_bt_ms = -1;
static int g_bt_gen;
static int g_call_bound;
static int g_call_hold;
static uint8_t g_call_num[256];
static int g_call_len;
static int g_hb_ok, g_hb_bad;
static int g_bt_confirm;
static FILE *g_sens;
static int g_sens_seg;
static int g_sens_on;
static int g_scrubbed;

/* One app_root 0x1249C evaluation. -2 means unresolved, not a named mode. */
static int map_app_state(int source, int mode, int previous)
{
	if (source <= 2)
		return 0;
	if (source == 3)
		return 2;
	if (source == 5)
		return 3;
	if (source != 4)
		return previous;
	if (mode == 3 || mode == 6)
		return 5;
	if (mode == 4)
		return 6;
	if (mode == 2) {
		if (previous > 4)
			return previous;
		return -2;
	}
	return 2;
}
static volatile sig_atomic_t g_stop;

static void on_stop(int sig)
{
	(void)sig;
	g_stop = 1;
}

static void logmsg(const char *fmt, ...)
{
	va_list ap;

	va_start(ap, fmt);
	if (g_log) {
		vfprintf(g_log, fmt, ap);
		fputc('\n', g_log);
		fflush(g_log);
	}
	va_end(ap);
	if (g_0103 && g_log)
		return;
	va_start(ap, fmt);
	vprintf(fmt, ap);
	fputc('\n', stdout);
	fflush(stdout);
	va_end(ap);
}

static long long mono_ms(void)
{
	struct timespec ts;

	clock_gettime(CLOCK_MONOTONIC, &ts);
	return (long long)ts.tv_sec * 1000 + ts.tv_nsec / 1000000;
}

static void stamp(char *buf, size_t size);

/* Keep one previous segment in RAM. Older segments go to the mounted SD
 * when the menu named one, otherwise they are dropped and counted. */
static void rotate_file(FILE **fp, const char *name, int *seg, const char *mode)
{
	char path[300], prev[300], spill[400];
	const char *dir = getenv("ZCD_MCU_SPILL");

	fclose(*fp);
	snprintf(path, sizeof(path), "%s/%s", g_dir, name);
	snprintf(prev, sizeof(prev), "%s/%s.prev", g_dir, name);
	(*seg)++;
	if (dir && dir[0]) {
		FILE *in = fopen(path, "rb");
		FILE *out;
		char buf[4096];
		size_t n;
		int ok = 0;

		snprintf(spill, sizeof(spill), "%s/%s.%03d", dir, name, *seg);
		if (strchr(name, '/')) {
			char sub[300];

			snprintf(sub, sizeof(sub), "%s/private", dir);
			mkdir(sub, 0700);
		}
		out = in ? fopen(spill, "wb") : NULL;
		if (out) {
			ok = 1;
			while ((n = fread(buf, 1, sizeof(buf), in)) > 0)
				if (fwrite(buf, 1, n, out) != n)
					ok = 0;
			if (fflush(out) || fsync(fileno(out)))
				ok = 0;
			if (fclose(out))
				ok = 0;
		}
		if (in)
			fclose(in);
		if (ok) {
			unlink(path);
			*fp = fopen(path, mode);
			return;
		}
		unlink(spill);
	}
	rename(path, prev);
	*fp = fopen(path, mode);
}

static void bound_logs(void)
{
	if (!g_0103)
		return;
	if (g_log && ftell(g_log) > g_log_max) {
		rotate_file(&g_log, "mcu-svc.log", &g_log_seg, "a");
		logmsg("MCU LOG rotated segment=%d", g_log_seg);
	}
	if (g_raw && ftell(g_raw) > g_raw_max) {
		rotate_file(&g_raw, "private/mcu-svc-rx.bin", &g_raw_seg, "ab");
		logmsg("MCU RAW rotated segment=%d", g_raw_seg);
	}
	if (g_sens && ftell(g_sens) > g_raw_max) {
		rotate_file(&g_sens, "private/mcu-svc-sensitive.bin", &g_sens_seg, "ab");
		logmsg("MCU SENSITIVE rotated segment=%d", g_sens_seg);
	}
}

/* Bytes of a sensitive payload that carry only structure. */
static int sensitive_keep(uint8_t cmd)
{
	switch (cmd) {
	case 0x15: return 1;
	case 0x16: case 0x17: return 4;
	case 0x18: case 0x19: case 0x1A: case 0x1E: case 0x1F:
	case 0x30: case 0x31: case 0x32: return 0;
	default: return -1;
	}
}

static void raw_write(const void *data, size_t n)
{
	if (n && fwrite(data, 1, n, g_raw) != n) {
		perror("MCU raw capture");
		exit(1);
	}
}

static void raw_blank(size_t n)
{
	static const uint8_t zero[256];

	while (n) {
		size_t k = n > sizeof(zero) ? sizeof(zero) : n;

		raw_write(zero, k);
		n -= k;
	}
}

/* The default capture keeps every frame position and length. Sensitive
 * payload bytes and unparsed bytes are replaced with zeros. */
static void raw_frame(const uint8_t *wire, const struct zcd_mcu_frame *frame)
{
	uint8_t out[ZCD_MCU_MAX_FRAME];
	int keep = sensitive_keep(frame->command);
	int end = frame->length;

	if (keep < 0) {
		raw_write(wire, frame->frame_len);
		return;
	}
	memcpy(out, wire, frame->frame_len);
	if (frame->command == 0x15) {
		if (end >= 2 && frame->payload[0] + 2 == end && frame->payload[end - 1] <= 1)
			end--;
		else
			keep = 0;
	} else if (frame->command == 0x16 || frame->command == 0x17) {
		if (end < 4 || frame->payload[3] + 4 != end)
			keep = 0;
	}
	if (end > keep)
		memset(out + 4 + keep, 0, (size_t)(end - keep));
	out[frame->frame_len - 1] = zcd_mcu_checksum(out + 2, (size_t)frame->length + 2);
	g_scrubbed++;
	raw_write(out, frame->frame_len);
}

/* Unredacted capture exists only while the menu holds explicit permission. */
static void sensitive_write(const uint8_t *data, size_t n)
{
	char path[300], word[16] = "";
	FILE *fp;
	int want;

	snprintf(path, sizeof(path), "%s/mcu-sensitive", g_dir);
	fp = fopen(path, "r");
	if (fp) {
		if (fscanf(fp, "%15s", word) != 1)
			word[0] = 0;
		fclose(fp);
	}
	want = !strcmp(word, "allow");
	if (want != g_sens_on) {
		g_sens_on = want;
		g_state_dirty = 1;
		logmsg("MCU SENSITIVE capture %s", want ? "allowed" : "off");
		if (!want && g_sens) {
			fclose(g_sens);
			g_sens = NULL;
		}
	}
	if (!want)
		return;
	if (!g_sens) {
		snprintf(path, sizeof(path), "%s/private/mcu-svc-sensitive.bin", g_dir);
		g_sens = fopen(path, "ab");
		if (!g_sens)
			return;
	}
	if (fwrite(data, 1, n, g_sens) != n || fflush(g_sens)) {
		perror("MCU sensitive capture");
		exit(1);
	}
}

static void event_0103(const char *fmt, ...)
{
	char path[300], when[32];
	FILE *fp;
	va_list ap;

	snprintf(path, sizeof(path), "%s/mcu-events.log", g_dir);
	if (++g_events_written > 1500) {
		static int seg;

		fp = fopen(path, "a");
		if (fp) {
			rotate_file(&fp, "mcu-events.log", &seg, "a");
			if (fp)
				fclose(fp);
		}
		g_events_written = 1;
	}
	fp = fopen(path, "a");
	if (!fp)
		return;
	stamp(when, sizeof(when));
	fprintf(fp, "EV %d t=%lld time=%s ", ++g_event_seq, mono_ms(), when);
	va_start(ap, fmt);
	vfprintf(fp, fmt, ap);
	va_end(ap);
	fputc('\n', fp);
	fclose(fp);
}

static void display_text(int slot, const struct zcd_mcu_frame *frame)
{
	int i, n = 0, start = 0;

	/* The phone name starts with its length. */
	if (slot == 0 && frame->length > 1 && frame->payload[0] == frame->length - 1)
		start = 1;
	for (i = start; i < frame->length && n < 48; i++) {
		uint8_t c = frame->payload[i];

		if (c >= 0x20 && c < 0x7f)
			g_display[slot][n++] = (char)c;
	}
	g_display[slot][n] = 0;
}

static void write_state(void)
{
	char path[300], tmp[300];
	FILE *fp;
	long long now = mono_ms();
	int i;

	if (!g_0103 || !g_state_dirty || now - g_state_ms < 100)
		return;
	g_state_dirty = 0;
	g_state_ms = now;
	snprintf(path, sizeof(path), "%s/mcu-state", g_dir);
	snprintf(tmp, sizeof(tmp), "%s/mcu-state.tmp", g_dir);
	fp = fopen(tmp, "w");
	if (!fp)
		return;
	fprintf(fp, "frames=%d\nbad=%d\nunknown=%d\nbt=%d\ncall=%d\napp=%d\nrx14_seq=%d\n"
		"rx14_ms=%lld\nrx15_ms=%lld\nlink_ms=%lld\nkey=%d\nflags=%d\nmap=%d\n"
		"w33=%d\nw34=%d\nrec16=%d\nrec17=%d\nevents=%d\nlast_tx=%d\n",
		g_frames, g_bad, g_unknown, g_source, g_mode, g_app_state, g_rx14_seq,
		g_rx14_ms, g_rx15_ms, g_link_ms, g_key, g_flags, g_map,
		g_word33, g_word34, g_rec16, g_rec17, g_event_seq, g_last_tx);
	/* The menu compares these deadlines with its clock, so both sides
	 * apply the same freshness rules. */
	fprintf(fp, "call_until=%lld\nbt_until=%lld\nlink_until=%lld\nbt_gen=%d\n"
		"hb_ok=%d\nhb_bad=%d\nsensitive=%d\nscrubbed=%d\n",
		g_call_ms < 0 ? -1 : g_call_ms + CALL_FRESH_MS,
		g_bt_ms < 0 ? -1 : g_bt_ms + BT_FRESH_MS,
		g_link_ms < 0 ? -1 : g_link_ms + LINK_FRESH_MS,
		g_bt_gen, g_hb_ok, g_hb_bad, g_sens_on, g_scrubbed);
	fprintf(fp, "bt_first_ms=%lld\nbt_first=%d\ncall_trail=%d\ncall_num_len=%d\n",
		g_bt_first_ms, g_bt_first, g_call_trail, (int)strlen(g_display[4]));
	if (g_clk_year)
		fprintf(fp, "clk_year=%d\nclk_mon=%d\nclk_day=%d\nclk_hour=%d\nclk_min=%d\nclk_sec=%d\n",
			g_clk_year, g_clk_mon, g_clk_day, g_clk_hour, g_clk_min, g_clk_sec);
	for (i = 0; i < 256; i++)
		if (g_counts[i])
			fprintf(fp, "n%02x=%u\n", i, g_counts[i]);
	if (fclose(fp) == 0)
		rename(tmp, path);
}

/* Display-only metadata. Lives outside the saved result directory. */
static void write_display(void)
{
	const char *path = getenv("ZCD_MCU_DISPLAY");
	char tmp[300];
	FILE *fp;

	if (!path || !path[0])
		return;
	snprintf(tmp, sizeof(tmp), "%s.tmp", path);
	fp = fopen(tmp, "w");
	if (!fp)
		return;
	fprintf(fp, "19=%s\n30=%s\n31=%s\n32=%s\n15=%s\n", g_display[0], g_display[1],
		g_display[2], g_display[3], g_display[4]);
	if (fclose(fp) == 0)
		rename(tmp, path);
}

static int call_live(long long now)
{
	return g_source == 4 && g_call_ms >= 0 && now - g_call_ms <= CALL_FRESH_MS;
}

static void call_drop(void)
{
	g_call_ms = -1;
	g_call_bound = 0;
	g_call_len = 0;
	memset(g_call_num, 0, sizeof(g_call_num));
}

static void state_drop(void)
{
	call_drop();
	g_bt_ms = -1;
	g_bt_gen++;
}

/* V7.33 0x16C4: count, counted text, trailer. All 329 saved 0100 and 0102
 * reports have length count + 2, printable text and trailer 0 or 1. */
static int heartbeat_ok(const struct zcd_mcu_frame *frame)
{
	const uint8_t *p = frame->payload;
	int i, n;

	if (frame->length < 3)
		return 0;
	n = p[0];
	if (n < 1 || frame->length != n + 2 || p[n + 1] > 1)
		return 0;
	for (i = 1; i <= n; i++)
		if (p[i] < 0x20 || p[i] > 0x7e)
			return 0;
	return 1;
}

/* A heartbeat can only continue a call phase that is still fresh and that
 * was paired with this same number inside the RX 0x14 burst. */
static void heartbeat(const struct zcd_mcu_frame *frame, long long now)
{
	const uint8_t *p = frame->payload;

	if (!heartbeat_ok(frame)) {
		g_hb_bad++;
		return;
	}
	g_hb_ok++;
	g_rx15_ms = now;
	g_call_trail = p[p[0] + 1];
	{
		int n = p[0] < 32 ? p[0] : 32;

		if ((int)strlen(g_display[4]) != n || memcmp(g_display[4], p + 1, (size_t)n)) {
			memcpy(g_display[4], p + 1, (size_t)n);
			g_display[4][n] = 0;
			write_display();
		}
	}
	if (!call_live(now) || g_call_hold)
		return;
	if (!g_call_bound) {
		if (now - g_rx14_ms > CALL_FRESH_MS)
			return;
		g_call_len = p[0];
		memcpy(g_call_num, p + 1, (size_t)g_call_len);
		g_call_bound = 1;
	} else if (p[0] != g_call_len || memcmp(g_call_num, p + 1, (size_t)g_call_len)) {
		call_drop();
		return;
	}
	g_call_ms = now;
}

/* Media reports arrive about twice a second while music plays, long after
 * the RX 0x14 burst. They are Bluetooth evidence. Clock and key are not. */
static void bt_media(long long now)
{
	if (g_rx14_ms >= 0 && (g_source == 3 || g_source == 5))
		g_bt_ms = now;
}

/* Every received frame, timestamped, while the steering-angle test holds
 * mcu-trace. Sensitive payloads stay redacted. Unknown payloads that look
 * like text are redacted too. */
static void trace_0104(const struct zcd_mcu_frame *frame, long long now)
{
	static FILE *fp;
	static long long checked = -1000;
	static int on, full;
	char path[300];
	uint8_t cmd = frame->command;
	int i, text = 0;

	if (now - checked >= 50) {
		checked = now;
		snprintf(path, sizeof(path), "%s/mcu-trace", g_dir);
		on = access(path, F_OK) == 0;
		if (fp) {
			struct stat a, b;

			snprintf(path, sizeof(path), "%s/angle-mcu.log", g_dir);
			if (!on || stat(path, &a) || fstat(fileno(fp), &b) || a.st_ino != b.st_ino) {
				fclose(fp);
				fp = NULL;
				full = 0;
			}
		}
	}
	if (!on || full)
		return;
	if (!fp) {
		snprintf(path, sizeof(path), "%s/angle-mcu.log", g_dir);
		fp = fopen(path, "a");
		if (!fp)
			return;
	}
	if (ftell(fp) > 768 * 1024) {
		fprintf(fp, "T %lld full\n", now);
		fflush(fp);
		full = 1;
		return;
	}
	fprintf(fp, "T %lld %02x %u ", now, cmd, frame->length);
	if (!zcd_mcu_known_rx(cmd) && frame->length >= 6) {
		int printable = 0;

		for (i = 0; i < frame->length; i++)
			printable += frame->payload[i] >= 0x20 && frame->payload[i] < 0x7f;
		text = printable * 4 >= frame->length * 3;
	}
	if (redact_rx(cmd) || sensitive_keep(cmd) >= 0 || text) {
		fputs("redacted", fp);
	} else if (!frame->length) {
		fputc('-', fp);
	} else {
		for (i = 0; i < frame->length && i < 96; i++)
			fprintf(fp, "%02x", frame->payload[i]);
	}
	fputc('\n', fp);
	fflush(fp);
}

static void dispatch_0103(const struct zcd_mcu_frame *frame)
{
	char when[32], hex[3 * 64 + 1], status[128];
	long long now = mono_ms();
	uint8_t cmd = frame->command;
	const uint8_t *p = frame->payload;
	int i, n = 0, quiet = 0;

	g_frames++;
	g_good++;
	g_counts[cmd]++;
	g_link_ms = now;
	g_state_dirty = 1;
	trace_0104(frame, now);
	hex[0] = 0;
	if (redact_rx(cmd) || sensitive_keep(cmd) >= 0) {
		snprintf(hex, sizeof(hex), "redacted");
	} else {
		for (i = 0; i < frame->length && i < 64; i++)
			n += snprintf(hex + n, sizeof(hex) - (size_t)n, "%s%02X", i ? " " : "", p[i]);
	}
	switch (cmd) {
	case 0x10:
	case 0x11: {
		/* Factory lookup candidates only. No key injection or TX.
		 * Payload byte 0 is table type, not a press flag.
		 * 0x10 is press and 0x11 is release. Duration is press-to-release,
		 * tracked separately for each payload type and index. */
		static long long press_ms[ZCD_PANEL_TYPE_N][ZCD_PANEL_INDEX_N];
		if (frame->length == 6 && p[0] < ZCD_PANEL_TYPE_N && p[5] < ZCD_PANEL_INDEX_N) {
			long long *down = &press_ms[p[0]][p[5]];
			long long held = -1;

			if (cmd == 0x10) {
				*down = now;
			} else if (*down) {
				held = now - *down;
				*down = 0;
			}
			/* Keep the 0103 parser fields: data= type byte and payload byte 5. */
			event_0103("cmd=0x%02x len=%u data=%s candidate=0x%04x hold_ms=%lld",
				   cmd, frame->length, hex, zcd_factory_host(p[0], p[5]), held);
		} else {
			event_0103("cmd=0x%02x len=%u data=%s", cmd, frame->length, hex);
		}
		break;
	}
	case 0x12:
		g_clock++;
		if (zcd_mcu_decode_clock(frame, &g_clk_year, &g_clk_mon, &g_clk_day,
					 &g_clk_hour, &g_clk_min, &g_clk_sec))
			g_state_dirty = 1;
		if (g_clock_ms >= 0 && now - g_clock_ms < 10000)
			quiet = 1;
		else
			g_clock_ms = now;
		break;
	case 0x13:
		if (frame->length >= 5) {
			int map = (p[3] << 8) | p[4];

			if (p[0] || p[0] != g_key || p[1] != g_flags || map != g_map) {
				event_0103("cmd=0x13 key=0x%02x flags=0x%02x map=0x%04x", p[0], p[1], map);
				if (p[0])
					g_keys++;
			} else {
				quiet = 1;
			}
			g_key = p[0];
			g_flags = p[1];
			g_map = map;
		}
		break;
	case 0x14:
		if (frame->length == 2) {
			int changed = p[0] != g_source || p[1] != g_mode;

			if (changed)
				event_0103("cmd=0x14 bt=%u call=%u", p[0], p[1]);
			else
				quiet = 1;
			if (changed || !call_live(now))
				call_drop();
			if (changed)
				g_bt_gen++;
			g_call_hold = 0;
			g_routes++;
			g_app_state = map_app_state(p[0], p[1], g_app_state);
			g_source = p[0];
			g_mode = p[1];
			g_rx14_ms = now;
			g_rx14_seq++;
			if (p[0] == 4)
				g_call_ms = now;
			else if (g_display[4][0]) {
				g_display[4][0] = 0;
				g_call_trail = -1;
				write_display();
			}
			if (g_bt_first_ms < 0 && p[0] >= 3 && p[0] <= 5) {
				g_bt_first_ms = now;
				g_bt_first = p[0];
			}
			g_bt_ms = p[0] == 3 || p[0] == 5 ? now : -1;
		} else {
			state_drop();
			g_source = g_mode = -2;
			g_rx14_ms = -1;
			event_0103("cmd=0x14 malformed len=%u", frame->length);
		}
		break;
	case 0x15:
		heartbeat(frame, now);
		quiet = 1;
		break;
	case 0x16:
	case 0x17:
		if (cmd == 0x16)
			g_rec16++;
		else
			g_rec17++;
		if (frame->length >= 3)
			event_0103("cmd=0x%02x type=%u index=%u len=%u", cmd, p[0],
				   (p[1] << 8) | p[2], frame->length);
		break;
	case 0x19:
		display_text(0, frame);
		write_display();
		event_0103("cmd=0x19 len=%u", frame->length);
		break;
	case 0x30:
	case 0x31:
	case 0x32:
		if (frame->length > 0)
			bt_media(now);
		display_text(cmd - 0x2f, frame);
		write_display();
		event_0103("cmd=0x%02x len=%u", cmd, frame->length);
		break;
	case 0x33:
	case 0x34:
		if (frame->length == 2)
			bt_media(now);
		if (frame->length >= 2) {
			int w = (p[0] << 8) | p[1];
			int *slot = cmd == 0x33 ? &g_word33 : &g_word34;

			if (w == *slot)
				quiet = 1;
			else if (cmd == 0x33)
				event_0103("cmd=0x33 word=0x%04x", w);
			*slot = w;
		}
		break;
	default:
		event_0103("cmd=0x%02x len=%u data=%s", cmd, frame->length, hex);
		break;
	}
	if (quiet) {
		if (cmd != 0x12 && now - g_repeat_ms[cmd] < 10000)
			return;
		if (cmd == 0x12)
			return;
	}
	g_repeat_ms[cmd] = now;
	stamp(when, sizeof(when));
	if (!zcd_mcu_format_status(frame, status, sizeof(status)))
		status[0] = 0;
	if (g_last_tx >= 0 && now - g_last_tx_ms < 5000)
		logmsg("MCU RX time=%s cmd=0x%02x name=%s len=%u %s | %s | after_tx=0x%02x dt_ms=%lld",
		       when, cmd, zcd_mcu_rx_name(cmd), frame->length, hex, status,
		       g_last_tx, now - g_last_tx_ms);
	else
		logmsg("MCU RX time=%s cmd=0x%02x name=%s len=%u %s | %s",
		       when, cmd, zcd_mcu_rx_name(cmd), frame->length, hex, status);
	if (!zcd_mcu_known_rx(cmd)) {
		g_unknown++;
		logmsg("MCU UNKNOWN cmd=0x%02x len=%u count=%d", cmd, frame->length, g_unknown);
	}
}

static speed_t baud_speed(int baud)
{
	if (baud == 460800)
		return B460800;
	return B115200;
}

static int open_uart(const char *path, int baud, int writable)
{
	struct termios tio;
	int flags = writable ? O_RDWR : O_RDONLY;
	int fd = open(path, flags | O_NOCTTY | O_NONBLOCK);
	speed_t speed = baud_speed(baud);

	if (fd < 0)
		return -1;
	if (ioctl(fd, TIOCEXCL) != 0) {
		close(fd);
		return -1;
	}
	if (tcgetattr(fd, &tio) != 0) {
		close(fd);
		return -1;
	}
	cfmakeraw(&tio);
	cfsetispeed(&tio, speed);
	cfsetospeed(&tio, speed);
	tio.c_cflag |= (CLOCAL | CREAD);
	tio.c_cflag &= ~PARENB;
	tio.c_cflag &= ~CSTOPB;
	tio.c_cflag &= ~CSIZE;
	tio.c_cflag |= CS8;
	if (tcsetattr(fd, TCSANOW, &tio) != 0 ||
	    tcgetattr(fd, &tio) != 0 || cfgetispeed(&tio) != speed ||
	    cfgetospeed(&tio) != speed ||
	    (tio.c_cflag & (CSIZE | PARENB | CSTOPB | CREAD)) != (CS8 | CREAD)) {
		close(fd);
		return -1;
	}
	return fd;
}

static void stamp(char *buf, size_t size)
{
	time_t now = time(NULL);
	struct tm *tm = localtime(&now);

	if (!tm || !strftime(buf, size, "%Y-%m-%d %H:%M:%S", tm))
		snprintf(buf, size, "unknown");
}

static void dispatch_frame(const struct zcd_mcu_frame *frame)
{
	char status[128];
	char when[32];
	int year, month, day, hour, minute, second;
	int i;

	if (g_0103) {
		dispatch_0103(frame);
		return;
	}
	g_frames++;
	g_good++;
	stamp(when, sizeof(when));
	printf("MCU RX time=%s cmd=0x%02x name=%s len=%u frame_len=%zu",
	       when, frame->command, zcd_mcu_rx_name(frame->command),
	       frame->length, frame->frame_len);
	if (redact_rx(frame->command)) {
		if (frame->length > 0)
			printf(" redacted first=0x%02x last=0x%02x",
			       frame->payload[0], frame->payload[frame->length - 1]);
		else
			printf(" redacted");
	} else {
		for (i = 0; i < frame->length; i++)
			printf(" %02X", frame->payload[i]);
	}
	printf("\n");
	if (g_log) {
		fprintf(g_log, "MCU RX time=%s cmd=0x%02x name=%s len=%u frame_len=%zu",
			when, frame->command, zcd_mcu_rx_name(frame->command),
			frame->length, frame->frame_len);
		if (redact_rx(frame->command)) {
			if (frame->length > 0)
				fprintf(g_log, " redacted first=0x%02x last=0x%02x",
					frame->payload[0], frame->payload[frame->length - 1]);
			else
				fprintf(g_log, " redacted");
		} else {
			for (i = 0; i < frame->length; i++)
				fprintf(g_log, " %02X", frame->payload[i]);
		}
		fputc('\n', g_log);
	}
	if (zcd_mcu_format_status(frame, status, sizeof(status)))
		logmsg("%s", status);
	if (!zcd_mcu_known_rx(frame->command)) {
		g_unknown++;
		logmsg("MCU UNKNOWN cmd=0x%02x len=%u count=%d",
		       frame->command, frame->length, g_unknown);
	}
	if (zcd_mcu_decode_clock(frame, &year, &month, &day, &hour, &minute,
				 &second)) {
		g_clock++;
		g_clk_year = year;
		g_clk_mon = month;
		g_clk_day = day;
		g_clk_hour = hour;
		g_clk_min = minute;
		g_clk_sec = second;
		g_state_dirty = 1;
		logmsg("MCU CLOCK %04d-%02d-%02d %02d:%02d:%02d reserved=%u",
		       year, month, day, hour, minute, second,
		       frame->payload[4]);
	} else if (frame->command == 0x13 && frame->length >= 1) {
		if (frame->payload[0]) {
			g_keys++;
			logmsg("MCU KEY code=0x%02x", frame->payload[0]);
		} else {
			logmsg("MCU STATUS zero_key=1 key_press=0");
		}
	} else if (frame->command == 0x14 && frame->length >= 2) {
		/* V7.33 0x1608 calls these BT and call state. Keep legacy log fields.
		 * No implied connection, mute state or automatic response. */
		int source = frame->payload[0], mode = frame->payload[1];
		const char *change = g_source < 0 ? "initial" :
			source != g_source ? (mode != g_mode ? "both" : "source") :
			mode != g_mode ? "mode" : "repeat";

		g_routes++;
		g_app_state = map_app_state(source, mode, g_app_state);
		if (g_app_state == -2)
			logmsg("MCU SOURCE source=%d mode=%d change=%s app_state=unresolved",
			       source, mode, change);
		else
			logmsg("MCU SOURCE source=%d mode=%d change=%s app_state=%d",
			       source, mode, change, g_app_state);
		g_source = source;
		g_mode = mode;
	} else if (frame->command == 0x15 || frame->command == 0x19) {
		logmsg("MCU BT status_ioctl=%d len=%u source=%d mode=%d",
		       frame->command == 0x15 ? 10 : 11, frame->length,
		       g_source, g_mode);
	}
	if (g_log)
		fflush(g_log);
}

static int consume(uint8_t *buf, size_t *used)
{
	size_t off = 0;

	while (off < *used) {
		struct zcd_mcu_frame frame;
		int checksum_ok = 0;
		size_t found = zcd_mcu_find(buf, *used, off, &frame, &checksum_ok);

		if (found >= *used)
			break;
		if (g_0103)
			raw_blank(found - off);
		if (checksum_ok) {
			if (g_0103)
				raw_frame(buf + found, &frame);
			dispatch_frame(&frame);
		} else {
			g_bad++;
			g_state_dirty = 1;
			if (g_0103) {
				raw_blank(1);
				if (frame.command == 0x14) {
					state_drop();
					g_source = g_mode = -2;
					g_rx14_ms = -1;
				}
			}
			logmsg("MCU RX bad checksum cmd=0x%02x", frame.command);
		}
		off = found + (checksum_ok ? frame.frame_len : 1);
	}
	/* Only an incomplete frame can need more bytes. Bound noise retention
	 * so a subsequent read never forces a partial frame to be discarded. */
	if (*used - off >= ZCD_MCU_MAX_FRAME) {
		size_t keep = *used - (ZCD_MCU_MAX_FRAME - 1);

		if (g_0103)
			raw_blank(keep - off);
		off = keep;
	}
	if (g_0103 && fflush(g_raw)) {
		perror("MCU raw capture");
		exit(1);
	}
	if (off > 0 && off < *used)
		memmove(buf, buf + off, *used - off);
	if (off > 0)
		*used = (*used > off) ? (*used - off) : 0;
	return 0;
}

static int parse_file(const char *path)
{
	FILE *fp = fopen(path, "rb");
	uint8_t buf[4096];
	size_t used = 0;
	size_t n;

	if (!fp) {
		fprintf(stderr, "missing %s\n", path);
		return 1;
	}
	while ((n = fread(buf + used, 1, sizeof(buf) - used, fp)) > 0) {
		used += n;
		consume(buf, &used);
	}
	if (ferror(fp)) {
		perror(path);
		fclose(fp);
		return 1;
	}
	fclose(fp);
	if (used > 0)
		logmsg("MCU FILE leftover bytes=%zu", used);
	logmsg("MCU FILE %s frames=%d checksum_ok=%d clock=%d keys=%d source_reports=%d unknown=%d",
	       path, g_frames, g_good, g_clock, g_keys, g_routes, g_unknown);
	return (g_good > 0 && used == 0) ? 0 : 1;
}

static int tx_allowed(int tx_enable)
{
	const char *env = getenv("ZCD_MCU_TX");

	return tx_enable && env && strcmp(env, "1") == 0;
}

static int profile_0103(void)
{
	const char *env = getenv("ZCD_MCU_TX_PROFILE");

	return env && strcmp(env, "0103") == 0;
}

static int allowed_tx(int command)
{
	if (profile_0103())
		return command >= 0 && command == g_authorized;
	return command == 0x83 || command == 0x84;
}

static int payload_ok(int command, const uint8_t *payload, uint8_t length)
{
	if (!payload && length != 0)
		return 0;
	if (command == 0x8C) {
		if (length != 1)
			return 0;
		return (payload[0] >= '0' && payload[0] <= '9') ||
		       payload[0] == '*' || payload[0] == '#';
	}
	return length == 1 && payload && payload[0] == 0;
}

/* RX 0x14 repeats for about six seconds after each change. During a call
 * RX 0x15 keeps arriving about three times a second on 0100 and 0102. */
static int call_fresh(void)
{
	return call_live(mono_ms());
}

/* UART liveness and Bluetooth confidence are separate. A paused phone can
 * stay silent, so a stale connected or unseen state needs a one-shot
 * confirmation from the user for that request. */
static int bt_connected(void)
{
	long long now = mono_ms();

	if (g_link_ms < 0 || now - g_link_ms > LINK_FRESH_MS)
		return 0;
	if (g_source != 3 && g_source != 5 && g_source != -1)
		return 0;
	if (g_bt_ms >= 0 && now - g_bt_ms <= BT_FRESH_MS)
		return 1;
	return g_bt_confirm;
}

static const char *stage_refusal(const char *stage, int cmd, const char *consent)
{
	int audio = !strcmp(stage, "audio") || !strcmp(stage, "bt") ||
		    !strcmp(stage, "phone") || !strcmp(stage, "fm") ||
		    !strcmp(stage, "camera");

	if (cmd == 0x83)
		return audio || !strcmp(stage, "cleanup") ? NULL : "stage";
	if (cmd == 0x84)
		return audio ? NULL : "stage";
	switch (cmd) {
	case 0x88:
	case 0x8A:
	case 0x8B:
		if (strcmp(stage, "bt"))
			return "stage";
		return bt_connected() ? NULL : "bt_state";
	case 0x86:
	case 0x87:
		if (strcmp(stage, "phone"))
			return "stage";
		if (strcmp(consent, "call"))
			return "consent";
		return call_fresh() && g_mode == 2 ? NULL : "call_state";
	case 0x85:
		if (strcmp(stage, "phone"))
			return "stage";
		if (strcmp(consent, "call"))
			return "consent";
		return call_fresh() && (g_mode == 3 || g_mode == 4 || g_mode == 6) ?
		       NULL : "call_state";
	case 0x93:
		if (strcmp(stage, "phone"))
			return "stage";
		if (strcmp(consent, "call"))
			return "consent";
		return call_fresh() && g_mode == 4 ? NULL : "call_state";
	case 0x8C:
		if (strcmp(stage, "phone"))
			return "stage";
		if (strcmp(consent, "keypad"))
			return "consent";
		return call_fresh() && g_mode == 4 ? NULL : "call_state";
	case 0x90:
		if (strcmp(stage, "phone"))
			return "stage";
		if (strcmp(consent, "phonebook"))
			return "consent";
		return bt_connected() ? NULL : "bt_state";
	case 0x91:
		if (strcmp(stage, "phone"))
			return "stage";
		if (strcmp(consent, "history"))
			return "consent";
		return bt_connected() ? NULL : "bt_state";
	default:
		return "closed";
	}
}

static int expected_frame(uint8_t command, const uint8_t *frame, size_t n)
{
	static const uint8_t mute[] = { 0x55, 0xAA, 0x01, 0x83, 0x00, 0x7C };
	static const uint8_t unmute[] = { 0x55, 0xAA, 0x01, 0x84, 0x00, 0x7B };
	uint8_t rebuilt[ZCD_MCU_MAX_FRAME];
	size_t built;

	if (command == 0x83)
		return n == sizeof(mute) && memcmp(frame, mute, n) == 0;
	if (command == 0x84)
		return n == sizeof(unmute) && memcmp(frame, unmute, n) == 0;
	if (n < 5 || frame[0] != 0x55 || frame[1] != 0xAA || frame[3] != command)
		return 0;
	built = zcd_mcu_build(command, frame + 4, frame[2], rebuilt, sizeof(rebuilt));
	return built == n && memcmp(frame, rebuilt, n) == 0;
}

static int redact_rx(uint8_t command)
{
	if (command == 0x15 || command == 0x19)
		return 1;
	if (!profile_0103() && !(getenv("ZCD_MCU_REDACT") &&
				 strcmp(getenv("ZCD_MCU_REDACT"), "1") == 0))
		return 0;
	return command == 0x16 || command == 0x17 || command == 0x1E ||
	       command == 0x1F || command == 0x30 || command == 0x31 ||
	       command == 0x32;
}

static void hex_frame(const uint8_t *frame, size_t n, char *out, size_t max)
{
	size_t i;
	size_t used = 0;

	out[0] = '\0';
	for (i = 0; i < n && used + 4 < max; i++) {
		int wrote = snprintf(out + used, max - used, "%s%02X",
				     i ? " " : "", frame[i]);
		if (wrote < 0)
			break;
		used += (size_t)wrote;
	}
}

static int send_frame(int fd, uint8_t command, const uint8_t *payload,
		      uint8_t length)
{
	uint8_t frame[ZCD_MCU_MAX_FRAME];
	char when[32];
	char hex[160];
	size_t n;
	ssize_t wrote;

	stamp(when, sizeof(when));
	if (!allowed_tx(command) || !payload_ok(command, payload, length)) {
		if (profile_0103())
			logmsg("MCU TX refused time=%s cmd=0x%02x; command or payload is outside the 0103 ordinary runtime set",
			       when, command);
		else
			logmsg("MCU TX refused time=%s cmd=0x%02x; only 0x83 and 0x84 payload 0 are allowed",
			       when, command);
		return 1;
	}
	n = zcd_mcu_build(command, payload, length, frame, sizeof(frame));
	if (n == 0 || !expected_frame(command, frame, n)) {
		logmsg("MCU TX refused time=%s cmd=0x%02x; serialized frame does not match the factory writer",
		       when, command);
		return 1;
	}
	hex_frame(frame, n, hex, sizeof(hex));
	logmsg("MCU TX attempt time=%s cmd=0x%02x name=%s frame=%s",
	       when, command, zcd_mcu_tx_name(command), hex);
	wrote = write(fd, frame, n);
	stamp(when, sizeof(when));
	if (wrote != (ssize_t)n) {
		logmsg("MCU TX write failed time=%s cmd=0x%02x requested=%zu written=%zd complete=0",
		       when, command, n, wrote);
		return 1;
	}
	if (fsync(fd) != 0 && errno != EINVAL && errno != EROFS && errno != EBADF)
		logmsg("MCU TX fsync time=%s cmd=0x%02x errno=%d", when, command, errno);
	logmsg("MCU TX write complete time=%s cmd=0x%02x requested=%zu written=%zd complete=1 frame=%s",
	       when, command, n, wrote, hex);
	logmsg("MCU TX listen incoming responses time=%s cmd=0x%02x", when, command);
	g_last_tx = command;
	g_last_tx_ms = mono_ms();
	g_state_dirty = 1;
	return 0;
}

static int write_result(const char *dir, const char *status, int command)
{
	char path[256];
	FILE *fp;

	snprintf(path, sizeof(path), "%s/mcu-tx.result", dir);
	fp = fopen(path, "w");
	if (!fp)
		return 1;
	fprintf(fp, "%s 0x%02x\n", status, command);
	fclose(fp);
	return 0;
}

/* 0103 request: "<seq> <cmd> <stage> <nonce> <consent> [payload]".
 * mcu-stage holds "<stage> <nonce>" only while that stage is active.
 * mcu-consent holds "<seq> <consent>" for one consented request. */
static void poll_tx_0103(int fd, const char *dir, int tx_on)
{
	char path[300], tmp[300], line[160], when[32];
	char stage[24], nonce[40], consent[24], arg[8] = "";
	char live_stage[24] = "", live_nonce[40] = "", granted[24] = "";
	const char *why = NULL;
	unsigned seq = 0, cseq = 0, bseq = 0;
	int bgen = -1;
	int cmd = -1, fields;
	uint8_t payload = 0;
	FILE *fp;

	snprintf(path, sizeof(path), "%s/mcu-tx.cmd", dir);
	fp = fopen(path, "r");
	if (!fp)
		return;
	if (!fgets(line, sizeof(line), fp))
		line[0] = 0;
	fclose(fp);
	unlink(path);
	stamp(when, sizeof(when));
	fields = sscanf(line, "%u %x %23s %39s %23s %7s", &seq, &cmd, stage, nonce, consent, arg);
	if (fields < 5) {
		why = "format";
	} else if (!tx_on) {
		why = "gated";
	} else {
		snprintf(path, sizeof(path), "%s/mcu-stage", dir);
		fp = fopen(path, "r");
		if (fp) {
			if (fscanf(fp, "%23s %39s", live_stage, live_nonce) != 2)
				live_stage[0] = 0;
			fclose(fp);
		}
		snprintf(path, sizeof(path), "%s/mcu-consent", dir);
		fp = fopen(path, "r");
		if (fp) {
			if (fscanf(fp, "%u %23s", &cseq, granted) != 2)
				granted[0] = 0;
			fclose(fp);
			unlink(path);
		}
		snprintf(path, sizeof(path), "%s/mcu-btconfirm", dir);
		fp = fopen(path, "r");
		if (fp) {
			if (fscanf(fp, "%u %d", &bseq, &bgen) == 2)
				g_bt_confirm = bseq == seq && bgen == g_bt_gen;
			fclose(fp);
			unlink(path);
		}
		if (strcmp(live_stage, stage) || strcmp(live_nonce, nonce))
			why = "inactive";
		else if (strcmp(consent, "none") && (cseq != seq || strcmp(granted, consent)))
			why = "consent";
		else if (cmd == 0x8C ? strlen(arg) != 1 : arg[0] != 0)
			why = "payload";
		else
			why = stage_refusal(stage, cmd, consent);
		if (cmd == 0x8C)
			payload = (uint8_t)arg[0];
	}
	if (!why) {
		g_authorized = cmd;
		if (send_frame(fd, (uint8_t)cmd, &payload, 1) != 0)
			why = "write";
		g_authorized = -1;
		/* After a phase-changing request only a new RX 0x14 can vouch
		 * for the call phase. */
		if (!why && (cmd == 0x85 || cmd == 0x86 || cmd == 0x87)) {
			call_drop();
			g_call_hold = 1;
			g_state_dirty = 1;
		}
	}
	g_bt_confirm = 0;
	if (why)
		logmsg("MCU TX refused time=%s seq=%u cmd=0x%02x reason=%s", when, seq, cmd & 0xff, why);
	snprintf(path, sizeof(path), "%s/mcu-tx.result", dir);
	snprintf(tmp, sizeof(tmp), "%s/mcu-tx.result.tmp", dir);
	fp = fopen(tmp, "w");
	if (!fp)
		return;
	fprintf(fp, "%s %u 0x%02x %s\n", why ? "FAIL" : "OK", seq, cmd & 0xff, why ? why : "sent");
	if (fclose(fp) == 0)
		rename(tmp, path);
}

static int poll_tx_cmd(int fd, const char *dir, int tx_on)
{
	char path[256];
	char line[64];
	FILE *fp;
	int command;
	uint8_t payload[32];
	uint8_t length = 1;
	char when[32];
	char *rest;

	snprintf(path, sizeof(path), "%s/mcu-tx.cmd", dir);
	fp = fopen(path, "r");
	if (!fp)
		return 0;
	if (!fgets(line, sizeof(line), fp)) {
		fclose(fp);
		unlink(path);
		return 0;
	}
	fclose(fp);
	unlink(path);
	command = (int)strtol(line, &rest, 0);
	payload[0] = 0;
	while (rest && (*rest == ' ' || *rest == '\t'))
		rest++;
	if (rest && *rest && *rest != '\n' && *rest != '\r') {
		if (command == 0x8C) {
			payload[0] = (uint8_t)*rest;
			length = 1;
		} else if (command == 0x8D) {
			length = 0;
			while (*rest && *rest != '\n' && *rest != '\r' && length < sizeof(payload))
				payload[length++] = (uint8_t)*rest++;
		}
	}
	stamp(when, sizeof(when));
	if (!tx_on) {
		logmsg("MCU TX refused time=%s cmd=0x%02x; transmit stays gated",
		       when, command);
		write_result(dir, "FAIL", command);
		return 1;
	}
	if (!allowed_tx(command)) {
		if (profile_0103())
			logmsg("MCU TX refused time=%s cmd=0x%02x; command is not in the 0103 ordinary runtime set",
			       when, command);
		else
			logmsg("MCU TX refused time=%s cmd=0x%02x; command is not in the authorized mute/unmute set",
			       when, command);
		write_result(dir, "FAIL", command);
		return 1;
	}
	if (send_frame(fd, (uint8_t)command, payload, length) != 0) {
		write_result(dir, "FAIL", command);
		return 1;
	}
	write_result(dir, "OK", command);
	return 0;
}

int main(int argc, char **argv)
{
	const char *dev = "/dev/ttyS2";
	const char *dir = ".";
	const char *file = NULL;
	int baud = 460800;
	int seconds = 0;
	int host = 0;
	int tx_enable = 0;
	int tx_cmd = -1;
	int mock_uart = 0;
	int i;
	int fd = -1;
	uint8_t buf[1024];
	size_t used = 0;
	time_t start;

	for (i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--host-test") == 0) {
			host = 1;
		} else if (strcmp(argv[i], "--device") == 0 && i + 1 < argc) {
			dev = argv[++i];
		} else if (strcmp(argv[i], "--baud") == 0 && i + 1 < argc) {
			baud = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--dir") == 0 && i + 1 < argc) {
			dir = argv[++i];
		} else if (strcmp(argv[i], "--file") == 0 && i + 1 < argc) {
			file = argv[++i];
		} else if (strcmp(argv[i], "--seconds") == 0 && i + 1 < argc) {
			seconds = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--tx-enable") == 0) {
			tx_enable = 1;
		} else if (strcmp(argv[i], "--tx-cmd") == 0 && i + 1 < argc) {
			tx_cmd = (int)strtol(argv[++i], NULL, 0);
#ifndef __arm__
		} else if (strcmp(argv[i], "--mock-uart") == 0) {
			mock_uart = 1;
#endif
		} else {
			fprintf(stderr, "unsupported argument %s\n", argv[i]);
			return 1;
		}
	}
	if (baud != 460800 && baud != 115200) {
		fprintf(stderr, "MCU service accepts 460800 or 115200\n");
		return 1;
	}

	/* Offline replay is stdout-only, even when the input is the raw log. */
	if (file)
		return parse_file(file);
	g_0103 = profile_0103();
	g_dir = dir;
	{
		char path[256];

		snprintf(path, sizeof(path), "%s/mcu-svc.log", dir);
		g_log = fopen(path, "a");
		if (g_0103) {
			snprintf(path, sizeof(path), "%s/private", dir);
			mkdir(path, 0700);
			snprintf(path, sizeof(path), "%s/private/mcu-svc-rx.bin", dir);
			if (getenv("ZCD_MCU_LOG_MAX"))
				g_log_max = atol(getenv("ZCD_MCU_LOG_MAX"));
			if (getenv("ZCD_MCU_RAW_MAX"))
				g_raw_max = atol(getenv("ZCD_MCU_RAW_MAX"));
			g_state_dirty = 1;
			write_state();
		} else {
			snprintf(path, sizeof(path), "%s/mcu-svc-rx.bin", dir);
		}
		g_raw = fopen(path, "ab");
		if (!g_log || !g_raw) {
			fprintf(stderr, "MCU capture files unavailable in %s\n", dir);
			return 1;
		}
	}

	logmsg("MCU SERVICE start device=%s baud=%d tx=%s",
	       dev, baud, tx_allowed(tx_enable) ? "enabled" : "disabled");
	logmsg("MCU SERVICE firmware-update mode stays closed");

	if (host) {
		uint8_t sample[13] = {
			0x55, 0xAA, 0x08, 0x12, 0x07, 0xE4, 0x01, 0x04,
			0x00, 0x00, 0x32, 0x32, 0x92
		};
		size_t n = sizeof(sample);

		consume(sample, &n);
		logmsg("MCU SERVICE host-test frames=%d clock=%d", g_frames, g_clock);
		if (g_log)
			fclose(g_log);
		if (g_raw)
			fclose(g_raw);
		return (g_clock == 1) ? 0 : 1;
	}
	if (tx_cmd >= 0 && !tx_allowed(tx_enable)) {
		logmsg("MCU TX refused; transmit stays gated");
		if (g_log)
			fclose(g_log);
		if (g_raw)
			fclose(g_raw);
		return 3;
	}
	if (tx_cmd >= 0 && !allowed_tx(tx_cmd)) {
		if (profile_0103())
			logmsg("MCU TX refused; command 0x%02x is not in the 0103 ordinary runtime set",
			       tx_cmd);
		else
			logmsg("MCU TX refused; command 0x%02x is not in the authorized mute/unmute set",
			       tx_cmd);
		if (g_log)
			fclose(g_log);
		if (g_raw)
			fclose(g_raw);
		return 3;
	}

	if (mock_uart) {
		char path[256];

		snprintf(path, sizeof(path), "%s/mcu-mock-tx.bin", dir);
		fd = open(path, O_WRONLY | O_CREAT | O_APPEND, 0644);
		logmsg("MCU SERVICE mock UART; no hardware device opened");
	} else {
		fd = open_uart(dev, baud, tx_allowed(tx_enable));
	}
	if (fd < 0) {
		logmsg("MCU SERVICE open failed %s", mock_uart ? "mock" : dev);
		if (g_log)
			fclose(g_log);
		if (g_raw)
			fclose(g_raw);
		return 1;
	}
	signal(SIGTERM, on_stop);
	signal(SIGINT, on_stop);
	logmsg("MCU SERVICE exclusive UART owner; no startup transmit");
	if (tx_cmd >= 0) {
		uint8_t payload0 = 0;

		if (send_frame(fd, (uint8_t)tx_cmd, &payload0, 1) != 0) {
			close(fd);
			return 1;
		}
	}
	if (profile_0103())
		logmsg("MCU SERVICE 0103 persistent UART owner; command files are the only menu path");

	start = time(NULL);
	while (!g_stop && (seconds <= 0 || (time(NULL) - start) < seconds)) {
		uint8_t tmp[128];
		ssize_t n;

		if (g_0103) {
			bound_logs();
			if (!g_log || !g_raw) {
				close(fd);
				return 1;
			}
			write_state();
			poll_tx_0103(fd, dir, tx_allowed(tx_enable));
		} else {
			poll_tx_cmd(fd, dir, tx_allowed(tx_enable));
		}
		if (mock_uart) {
			char path[256];
			FILE *rx;

			snprintf(path, sizeof(path), "%s/mcu-mock-rx.bin", dir);
			rx = fopen(path, "rb");
			n = 0;
			if (rx) {
				n = (ssize_t)fread(tmp, 1, sizeof(tmp), rx);
				fclose(rx);
				unlink(path);
			}
		} else {
			n = read(fd, tmp, sizeof(tmp));
		}

		if (n > 0) {
			/* The menu stops us with SIGTERM. Persist each read before
			 * reporting it so even short sessions have raw evidence. */
			if (g_0103)
				sensitive_write(tmp, (size_t)n);
			else if (fwrite(tmp, 1, (size_t)n, g_raw) != (size_t)n ||
			    fflush(g_raw) != 0) {
				perror("MCU raw capture");
				close(fd);
				return 1;
			}
			if (used + (size_t)n > sizeof(buf))
				consume(buf, &used);
			if (used + (size_t)n > sizeof(buf)) {
				logmsg("MCU SERVICE receive buffer overflow");
				close(fd);
				return 1;
			}
			memcpy(buf + used, tmp, (size_t)n);
			used += (size_t)n;
			consume(buf, &used);
		} else if (n < 0 && errno != EAGAIN && errno != EINTR) {
			perror("MCU read");
			close(fd);
			return 1;
		} else {
			usleep(20000);
		}
	}
	for (;;) {
		uint8_t tmp[128];
		ssize_t n;

		if (mock_uart)
			break;
		n = read(fd, tmp, sizeof(tmp));
		if (n <= 0)
			break;
		if (g_0103)
			sensitive_write(tmp, (size_t)n);
		else if (fwrite(tmp, 1, (size_t)n, g_raw) != (size_t)n ||
		    fflush(g_raw) != 0) {
			perror("MCU raw capture");
			close(fd);
			return 1;
		}
		if (used + (size_t)n > sizeof(buf))
			consume(buf, &used);
		if (used + (size_t)n > sizeof(buf))
			break;
		memcpy(buf + used, tmp, (size_t)n);
		used += (size_t)n;
		consume(buf, &used);
	}
	close(fd);
	if (g_0103) {
		raw_blank(used);
		fflush(g_raw);
		if (g_sens)
			fclose(g_sens);
	}
	g_state_ms = 0;
	write_state();
	logmsg("MCU SERVICE stop frames=%d checksum_ok=%d clock=%d keys=%d unknown=%d",
	       g_frames, g_good, g_clock, g_keys, g_unknown);
	if (g_log)
		fclose(g_log);
	if (g_raw)
		fclose(g_raw);
	return 0;
}

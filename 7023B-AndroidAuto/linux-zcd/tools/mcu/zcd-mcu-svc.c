/* Persistent MCU UART service for ZCD7106.
 * Default receive path: /dev/ttyS2 at 460800.
 * Validates factory 55 AA frames, dispatches receive commands, and logs.
 * Transmit stays disabled unless --tx-enable and ZCD_MCU_TX=1.
 * Does not enter firmware-update mode. Does not write SPI or MCU flash.
 */
#define _DEFAULT_SOURCE
#include "zcd_mcu_frame.h"

#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <termios.h>
#include <time.h>
#include <unistd.h>

static FILE *g_log;
static FILE *g_raw;
static int g_frames;
static int g_good;
static int g_clock;
static int g_keys;
static int g_routes;
static int g_source = -1, g_mode = -1, g_app_state = -1;
static int g_unknown;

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
	va_start(ap, fmt);
	vprintf(fmt, ap);
	fputc('\n', stdout);
	fflush(stdout);
	va_end(ap);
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

	g_frames++;
	g_good++;
	stamp(when, sizeof(when));
	printf("MCU RX time=%s cmd=0x%02x name=%s len=%u frame_len=%zu",
	       when, frame->command, zcd_mcu_rx_name(frame->command),
	       frame->length, frame->frame_len);
	if (frame->command == 0x15 || frame->command == 0x19) {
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
		if (frame->command == 0x15 || frame->command == 0x19) {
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
		if (checksum_ok)
			dispatch_frame(&frame);
		else
			logmsg("MCU RX bad checksum cmd=0x%02x", frame.command);
		off = found + (checksum_ok ? frame.frame_len : 1);
	}
	/* Only an incomplete frame can need more bytes. Bound noise retention
	 * so a subsequent read never forces a partial frame to be discarded. */
	if (*used - off >= ZCD_MCU_MAX_FRAME)
		off = *used - (ZCD_MCU_MAX_FRAME - 1);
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

static int send_frame(int fd, uint8_t command, const uint8_t *payload,
		      uint8_t length)
{
	uint8_t frame[ZCD_MCU_MAX_FRAME];
	size_t n = zcd_mcu_build(command, payload, length, frame, sizeof(frame));

	if (n == 0)
		return 1;
	if (write(fd, frame, n) != (ssize_t)n)
		return 1;
	logmsg("MCU TX cmd=0x%02x name=%s bytes=%zu", command,
	       zcd_mcu_tx_name(command), n);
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
	{
		char path[256];

		snprintf(path, sizeof(path), "%s/mcu-svc.log", dir);
		g_log = fopen(path, "a");
		snprintf(path, sizeof(path), "%s/mcu-svc-rx.bin", dir);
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

	fd = open_uart(dev, baud, tx_allowed(tx_enable));
	if (fd < 0) {
		logmsg("MCU SERVICE open failed %s", dev);
		if (g_log)
			fclose(g_log);
		if (g_raw)
			fclose(g_raw);
		return 1;
	}
	signal(SIGTERM, on_stop);
	signal(SIGINT, on_stop);
	if (tx_cmd >= 0) {
		uint8_t payload0 = 0;

		if (tx_cmd != 0x83 && tx_cmd != 0x84 && tx_cmd != 0x0F) {
			logmsg("MCU TX refused; command 0x%02x is not in the recovered gated set",
			       tx_cmd);
			close(fd);
			return 3;
		}
		if (send_frame(fd, (uint8_t)tx_cmd, &payload0, 1) != 0) {
			close(fd);
			return 1;
		}
	}

	start = time(NULL);
	while (!g_stop && (seconds <= 0 || (time(NULL) - start) < seconds)) {
		uint8_t tmp[128];
		ssize_t n = read(fd, tmp, sizeof(tmp));

		if (n > 0) {
			/* The menu stops us with SIGTERM. Persist each read before
			 * reporting it so even short sessions have raw evidence. */
			if (fwrite(tmp, 1, (size_t)n, g_raw) != (size_t)n ||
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
		ssize_t n = read(fd, tmp, sizeof(tmp));

		if (n <= 0)
			break;
		if (fwrite(tmp, 1, (size_t)n, g_raw) != (size_t)n ||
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
	logmsg("MCU SERVICE stop frames=%d checksum_ok=%d clock=%d keys=%d unknown=%d",
	       g_frames, g_good, g_clock, g_keys, g_unknown);
	if (g_log)
		fclose(g_log);
	if (g_raw)
		fclose(g_raw);
	return 0;
}

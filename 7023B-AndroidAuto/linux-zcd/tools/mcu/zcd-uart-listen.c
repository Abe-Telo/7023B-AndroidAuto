/* Listen-only UART classifier for ZCD7106.
 * Opens a capture file, or a serial device read-only.
 * Never writes UART bytes. Never sends MCU or Bluetooth commands.
 */
#define _DEFAULT_SOURCE
#include "zcd_mcu_frame.h"

#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <termios.h>
#include <time.h>
#include <unistd.h>
#ifdef __linux__
#include <linux/serial.h>
#endif

struct icount_snap {
	int ok;
	int rx;
	int tx;
	int frame;
	int overrun;
	int parity;
	int brk;
	int buf_overrun;
};

static int count_pair(const uint8_t *data, size_t n, uint8_t a, uint8_t b)
{
	int count = 0;
	size_t i;

	for (i = 0; i + 1 < n; i++) {
		if (data[i] == a && data[i + 1] == b)
			count++;
	}
	return count;
}

static int classify(const uint8_t *data, size_t n, const char *label)
{
	size_t off = 0;
	int frames = 0;
	int good = 0;

	printf("source %s\n", label);
	printf("bytes %zu\n", n);
	printf("55AA %d\n", count_pair(data, n, 0x55, 0xAA));
	printf("AA55 %d\n", count_pair(data, n, 0xAA, 0x55));
	printf("E366 %d\n", count_pair(data, n, 0xE3, 0x66));
	printf("E324 %d\n", count_pair(data, n, 0xE3, 0x24));
	while (off < n) {
		struct zcd_mcu_frame frame;
		int checksum_ok = 0;
		size_t found = zcd_mcu_find(data, n, off, &frame, &checksum_ok);

		if (found >= n)
			break;
		frames++;
		if (checksum_ok)
			good++;
		/* Skip a validated frame. Nested 55 AA inside a payload is not a new frame.
		 * Invalid candidates still advance one byte so recovery can continue. */
		off = found + (checksum_ok ? frame.frame_len : 1);
	}
	printf("factory_frames %d\n", frames);
	printf("factory_checksum_ok %d\n", good);
	printf("listen-only: no bytes transmitted\n");
	return 0;
}

static int classify_file(const char *path)
{
	FILE *fp;
	uint8_t *data;
	long size;
	size_t nread;

	fp = fopen(path, "rb");
	if (!fp) {
		fprintf(stderr, "missing %s\n", path);
		return 1;
	}
	if (fseek(fp, 0, SEEK_END) != 0) {
		fclose(fp);
		return 1;
	}
	size = ftell(fp);
	if (size < 0) {
		fclose(fp);
		return 1;
	}
	rewind(fp);
	data = malloc((size_t)size + 1);
	if (!data) {
		fclose(fp);
		return 1;
	}
	nread = fread(data, 1, (size_t)size, fp);
	fclose(fp);
	classify(data, nread, path);
	free(data);
	return 0;
}

static void stamp_line(FILE *fp, const char *label, size_t n)
{
	struct timespec ts;

	if (clock_gettime(CLOCK_MONOTONIC, &ts) != 0) {
		ts.tv_sec = 0;
		ts.tv_nsec = 0;
	}
	if (fp)
		fprintf(fp, "%ld.%03ld %s bytes=%zu clock=monotonic\n",
			(long)ts.tv_sec, ts.tv_nsec / 1000000L, label, n);
	printf("%ld.%03ld %s bytes=%zu clock=monotonic\n",
	       (long)ts.tv_sec, ts.tv_nsec / 1000000L, label, n);
}

static int read_icount(int fd, struct icount_snap *out)
{
	memset(out, 0, sizeof(*out));
#ifdef __linux__
	{
		struct serial_icounter_struct ic;

		if (ioctl(fd, TIOCGICOUNT, &ic) == 0) {
			out->ok = 1;
			out->rx = ic.rx;
			out->tx = ic.tx;
			out->frame = ic.frame;
			out->overrun = ic.overrun;
			out->parity = ic.parity;
			out->brk = ic.brk;
			out->buf_overrun = ic.buf_overrun;
			return 0;
		}
	}
#endif
	return -1;
}

static void report_icount(const char *when, const struct icount_snap *ic)
{
	if (!ic->ok) {
		printf("icount %s unread errno=%d\n", when, errno);
		return;
	}
	printf("icount %s rx=%d tx=%d frame=%d overrun=%d parity=%d brk=%d buf_overrun=%d\n",
	       when, ic->rx, ic->tx, ic->frame, ic->overrun, ic->parity, ic->brk,
	       ic->buf_overrun);
}

static void report_icount_delta(const struct icount_snap *before,
				const struct icount_snap *after)
{
	if (!before->ok || !after->ok) {
		printf("icount delta unread\n");
		return;
	}
	printf("icount delta rx=%d tx=%d frame=%d overrun=%d parity=%d brk=%d buf_overrun=%d\n",
	       after->rx - before->rx, after->tx - before->tx,
	       after->frame - before->frame, after->overrun - before->overrun,
	       after->parity - before->parity, after->brk - before->brk,
	       after->buf_overrun - before->buf_overrun);
}

static speed_t baud_speed(int baud)
{
	if (baud == 460800)
		return B460800;
	return B115200;
}

static int verify_termios(int fd, int baud)
{
	struct termios tio;
	speed_t want = baud_speed(baud);
	speed_t ispeed;
	speed_t ospeed;

	if (tcgetattr(fd, &tio) != 0) {
		fprintf(stderr, "termios readback failed errno=%d\n", errno);
		return 1;
	}
	ispeed = cfgetispeed(&tio);
	ospeed = cfgetospeed(&tio);
	printf("termios readback baud_want=%d ispeed=%d ospeed=%d cflag=0x%x\n",
	       baud, (int)ispeed, (int)ospeed, (unsigned)tio.c_cflag);
	if (ispeed != want || ospeed != want) {
		fprintf(stderr, "termios baud mismatch want=%d ispeed=%d ospeed=%d\n",
			baud, (int)ispeed, (int)ospeed);
		return 1;
	}
	if ((tio.c_cflag & CSIZE) != CS8) {
		fprintf(stderr, "termios CSIZE is not CS8\n");
		return 1;
	}
	if (tio.c_cflag & PARENB) {
		fprintf(stderr, "termios parity enabled; expected 8N1\n");
		return 1;
	}
	if (tio.c_cflag & CSTOPB) {
		fprintf(stderr, "termios two stop bits; expected 8N1\n");
		return 1;
	}
	printf("termios verified 8N1 baud=%d\n", baud);
	return 0;
}

static int listen_device(const char *path, int baud, int seconds,
			 const char *raw_path, const char *stamp_path,
			 const char *label)
{
	int fd;
	struct termios tio;
	uint8_t buf[4096];
	uint8_t *data = NULL;
	size_t used = 0;
	speed_t speed;
	struct timespec t0;
	struct timespec now;
	FILE *raw = NULL;
	FILE *stamp = NULL;
	struct icount_snap before;
	struct icount_snap after;

	if (baud != 115200 && baud != 460800) {
		fprintf(stderr, "listen-only helper accepts 115200 or 460800\n");
		return 1;
	}
	speed = baud_speed(baud);
	fd = open(path, O_RDONLY | O_NOCTTY | O_NONBLOCK);
	if (fd < 0) {
		fprintf(stderr, "open read-only failed %s errno=%d\n", path, errno);
		return 1;
	}
	if (tcgetattr(fd, &tio) != 0) {
		fprintf(stderr, "tcgetattr failed %s errno=%d\n", path, errno);
		close(fd);
		return 1;
	}
	cfmakeraw(&tio);
	cfsetispeed(&tio, speed);
	cfsetospeed(&tio, speed);
	tio.c_cflag |= CLOCAL | CREAD;
	tio.c_cflag &= ~(CRTSCTS | PARENB | CSTOPB | CSIZE);
	tio.c_cflag |= CS8;
	if (tcsetattr(fd, TCSANOW, &tio) != 0) {
		fprintf(stderr, "tcsetattr failed %s errno=%d\n", path, errno);
		close(fd);
		return 1;
	}
	if (verify_termios(fd, baud) != 0) {
		close(fd);
		return 1;
	}
	if (raw_path)
		raw = fopen(raw_path, "wb");
	if (stamp_path)
		stamp = fopen(stamp_path, "w");
	if (read_icount(fd, &before) != 0)
		before.ok = 0;
	report_icount("before", &before);
	stamp_line(stamp, label ? label : path, 0);
	if (clock_gettime(CLOCK_MONOTONIC, &t0) != 0) {
		close(fd);
		return 1;
	}
	for (;;) {
		ssize_t n;

		if (clock_gettime(CLOCK_MONOTONIC, &now) != 0)
			break;
		if (now.tv_sec - t0.tv_sec >= seconds)
			break;
		n = read(fd, buf, sizeof(buf));
		if (n > 0) {
			uint8_t *next = realloc(data, used + (size_t)n);
			if (!next) {
				free(data);
				if (raw)
					fclose(raw);
				if (stamp)
					fclose(stamp);
				close(fd);
				return 1;
			}
			data = next;
			memcpy(data + used, buf, (size_t)n);
			used += (size_t)n;
			if (raw)
				fwrite(buf, 1, (size_t)n, raw);
			stamp_line(stamp, label ? label : path, (size_t)n);
		}
		usleep(20000);
	}
	if (read_icount(fd, &after) != 0)
		after.ok = 0;
	report_icount("after", &after);
	report_icount_delta(&before, &after);
	close(fd);
	if (raw)
		fclose(raw);
	if (stamp)
		fclose(stamp);
	if (!data) {
		data = malloc(1);
		if (!data)
			return 1;
	}
	classify(data, used, path);
	free(data);
	return 0;
}

static int listen_compare(const char *dir, const char *prefix, int seconds)
{
	const char *ports[2] = { "/dev/ttyS1", "/dev/ttyS2" };
	const char *port_names[2] = { "ttyS1", "ttyS2" };
	int bauds[2] = { 115200, 460800 };
	int p;
	int b;
	int rc = 0;

	for (p = 0; p < 2; p++) {
		for (b = 0; b < 2; b++) {
			char raw[256];
			char stamp[256];
			char label[64];

			snprintf(raw, sizeof(raw), "%s/%s-%s-%d.bin",
				 dir, prefix, port_names[p], bauds[b]);
			snprintf(stamp, sizeof(stamp), "%s/%s-%s-%d.stamp",
				 dir, prefix, port_names[p], bauds[b]);
			snprintf(label, sizeof(label), "%s-%s-%d",
				 prefix, port_names[p], bauds[b]);
			printf("COMPARE listen %s baud=%d raw=%s\n",
			       ports[p], bauds[b], raw);
			if (listen_device(ports[p], bauds[b], seconds, raw, stamp,
					  label) != 0)
				rc = 1;
		}
	}
	return rc;
}

static void usage(const char *argv0)
{
	fprintf(stderr,
		"usage: %s --file capture.bin | --listen /dev/ttyS1|/dev/ttyS2 [--baud 115200|460800] [--seconds N] [--raw file] [--stamp file] [--label name] | --compare --dir DIR --prefix NAME [--seconds N]\n",
		argv0);
}

int main(int argc, char **argv)
{
	int i;
	const char *file = NULL;
	const char *dev = NULL;
	int listen_both = 0;
	int compare = 0;
	int seconds = 10;
	int rc = 0;
	const char *raw_path = NULL;
	const char *stamp_path = NULL;
	const char *label = NULL;
	const char *dir = NULL;
	const char *prefix = NULL;
	int baud = 115200;
	int saw_op = 0;

	for (i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--file") == 0 && i + 1 < argc) {
			file = argv[++i];
			saw_op = 1;
		} else if (strcmp(argv[i], "--listen") == 0 && i + 1 < argc) {
			dev = argv[++i];
			saw_op = 1;
		} else if (strcmp(argv[i], "--listen-both") == 0) {
			listen_both = 1;
			saw_op = 1;
		} else if (strcmp(argv[i], "--compare") == 0) {
			compare = 1;
			saw_op = 1;
		} else if (strcmp(argv[i], "--seconds") == 0 && i + 1 < argc) {
			seconds = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--baud") == 0 && i + 1 < argc) {
			baud = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--raw") == 0 && i + 1 < argc) {
			raw_path = argv[++i];
		} else if (strcmp(argv[i], "--stamp") == 0 && i + 1 < argc) {
			stamp_path = argv[++i];
		} else if (strcmp(argv[i], "--label") == 0 && i + 1 < argc) {
			label = argv[++i];
		} else if (strcmp(argv[i], "--dir") == 0 && i + 1 < argc) {
			dir = argv[++i];
		} else if (strcmp(argv[i], "--prefix") == 0 && i + 1 < argc) {
			prefix = argv[++i];
		} else if (strcmp(argv[i], "--transmit") == 0 ||
			   strcmp(argv[i], "--execute") == 0) {
			fprintf(stderr, "refusing transmit: listen-only helper\n");
			return 1;
		} else if (strcmp(argv[i], "--help") == 0) {
			usage(argv[0]);
			return 0;
		} else {
			fprintf(stderr, "unsupported argument %s\n", argv[i]);
			usage(argv[0]);
			return 1;
		}
	}
	if (seconds <= 0)
		seconds = 10;
	if (baud != 115200 && baud != 460800) {
		fprintf(stderr, "listen-only helper accepts 115200 or 460800\n");
		return 1;
	}
	if (file)
		return classify_file(file);
	if (compare) {
		if (!dir || !prefix) {
			fprintf(stderr, "--compare requires --dir and --prefix\n");
			return 1;
		}
		return listen_compare(dir, prefix, seconds);
	}
	if (listen_both) {
		if (listen_device("/dev/ttyS1", baud, seconds, raw_path, stamp_path,
				  label ? label : "ttyS1") != 0)
			rc = 1;
		if (listen_device("/dev/ttyS2", baud, seconds, raw_path, stamp_path,
				  label ? label : "ttyS2") != 0)
			rc = 1;
		return rc;
	}
	if (dev)
		return listen_device(dev, baud, seconds, raw_path, stamp_path, label);
	if (!saw_op)
		usage(argv[0]);
	else
		usage(argv[0]);
	return 1;
}

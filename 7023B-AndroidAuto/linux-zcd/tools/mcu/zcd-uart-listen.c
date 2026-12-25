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
#include <sys/time.h>
#include <termios.h>
#include <unistd.h>
#ifdef __linux__
#include <linux/serial.h>
#endif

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
		off = found + 1;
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
	struct timeval tv;

	gettimeofday(&tv, NULL);
	if (fp)
		fprintf(fp, "%ld.%03ld %s bytes=%zu\n",
			(long)tv.tv_sec, (long)(tv.tv_usec / 1000), label, n);
	printf("%ld.%03ld %s bytes=%zu\n",
	       (long)tv.tv_sec, (long)(tv.tv_usec / 1000), label, n);
}

static void report_icount(int fd, const char *when)
{
#ifdef __linux__
	struct serial_icounter_struct ic;

	if (ioctl(fd, TIOCGICOUNT, &ic) == 0) {
		printf("icount %s rx=%d tx=%d frame=%d overrun=%d parity=%d brk=%d buf_overrun=%d\n",
		       when, ic.rx, ic.tx, ic.frame, ic.overrun, ic.parity, ic.brk,
		       ic.buf_overrun);
		return;
	}
#endif
	printf("icount %s unread errno=%d\n", when, errno);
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
	speed_t speed = B115200;
	int elapsed = 0;
	FILE *raw = NULL;
	FILE *stamp = NULL;

	if (baud == 460800)
		speed = B460800;
	else if (baud != 115200) {
		fprintf(stderr, "listen-only helper accepts 115200 or 460800\n");
		return 1;
	}
	fd = open(path, O_RDONLY | O_NOCTTY | O_NONBLOCK);
	if (fd < 0) {
		fprintf(stderr, "open read-only failed %s errno=%d\n", path, errno);
		return 1;
	}
	if (tcgetattr(fd, &tio) == 0) {
		cfmakeraw(&tio);
		cfsetispeed(&tio, speed);
		cfsetospeed(&tio, speed);
		tio.c_cflag |= CLOCAL | CREAD;
		tio.c_cflag &= ~CRTSCTS;
		tcsetattr(fd, TCSANOW, &tio);
	}
	if (raw_path)
		raw = fopen(raw_path, "wb");
	if (stamp_path)
		stamp = fopen(stamp_path, "w");
	report_icount(fd, "before");
	stamp_line(stamp, label ? label : path, 0);
	while (elapsed < seconds * 10) {
		ssize_t n = read(fd, buf, sizeof(buf));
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
		usleep(100000);
		elapsed++;
	}
	report_icount(fd, "after");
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

int main(int argc, char **argv)
{
	int i;
	const char *file = NULL;
	const char *dev = NULL;
	int listen_both = 0;
	int seconds = 3;
	int rc = 0;
	const char *raw_path = NULL;
	const char *stamp_path = NULL;
	const char *label = NULL;
	int baud = 115200;

	for (i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--file") == 0 && i + 1 < argc)
			file = argv[++i];
		else if (strcmp(argv[i], "--listen") == 0 && i + 1 < argc)
			dev = argv[++i];
		else if (strcmp(argv[i], "--listen-both") == 0)
			listen_both = 1;
		else if (strcmp(argv[i], "--seconds") == 0 && i + 1 < argc)
			seconds = atoi(argv[++i]);
		else if (strcmp(argv[i], "--baud") == 0 && i + 1 < argc)
			baud = atoi(argv[++i]);
		else if (strcmp(argv[i], "--raw") == 0 && i + 1 < argc)
			raw_path = argv[++i];
		else if (strcmp(argv[i], "--stamp") == 0 && i + 1 < argc)
			stamp_path = argv[++i];
		else if (strcmp(argv[i], "--label") == 0 && i + 1 < argc)
			label = argv[++i];
		else if (strcmp(argv[i], "--transmit") == 0 || strcmp(argv[i], "--execute") == 0) {
			fprintf(stderr, "refusing transmit: listen-only helper\n");
			return 1;
		}
	}
	if (seconds <= 0)
		seconds = 3;
	if (file)
		return classify_file(file);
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
	fprintf(stderr, "usage: %s --file capture.bin | --listen /dev/ttyS1|/dev/ttyS2 [--baud 115200|460800] [--seconds N] [--raw file] [--stamp file] [--label name] | --listen-both [--seconds N]\n", argv[0]);
	return 1;
}

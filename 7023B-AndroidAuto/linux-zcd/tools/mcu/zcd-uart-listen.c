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
#include <termios.h>
#include <unistd.h>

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

static int listen_device(const char *path, int baud, int seconds)
{
	int fd;
	struct termios tio;
	uint8_t buf[4096];
	uint8_t *data = NULL;
	size_t used = 0;
	speed_t speed = B115200;
	int elapsed = 0;

	if (baud != 115200) {
		fprintf(stderr, "listen-only helper accepts 115200 only until another rate is verified\n");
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
	while (elapsed < seconds * 10) {
		ssize_t n = read(fd, buf, sizeof(buf));
		if (n > 0) {
			uint8_t *next = realloc(data, used + (size_t)n);
			if (!next) {
				free(data);
				close(fd);
				return 1;
			}
			data = next;
			memcpy(data + used, buf, (size_t)n);
			used += (size_t)n;
		}
		usleep(100000);
		elapsed++;
	}
	close(fd);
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

	for (i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--file") == 0 && i + 1 < argc)
			file = argv[++i];
		else if (strcmp(argv[i], "--listen") == 0 && i + 1 < argc)
			dev = argv[++i];
		else if (strcmp(argv[i], "--listen-both") == 0)
			listen_both = 1;
		else if (strcmp(argv[i], "--seconds") == 0 && i + 1 < argc)
			seconds = atoi(argv[++i]);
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
		if (listen_device("/dev/ttyS1", 115200, seconds) != 0)
			rc = 1;
		if (listen_device("/dev/ttyS2", 115200, seconds) != 0)
			rc = 1;
		return rc;
	}
	if (dev)
		return listen_device(dev, 115200, seconds);
	fprintf(stderr, "usage: %s --file capture.bin | --listen /dev/ttyS1|/dev/ttyS2 [--seconds N] | --listen-both [--seconds N]\n", argv[0]);
	return 1;
}

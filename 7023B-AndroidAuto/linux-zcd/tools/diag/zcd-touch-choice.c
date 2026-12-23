/* Read one resistive tap and print a 1-based row.
 * Default is 10 main-menu rows.
 * sun4i-ts reports ABS_X/ABS_Y in 0..4095, not 0..479.
 * 0075 captured ABS_Y 853 and 1429. Those values must not collapse
 * onto the last row.
 * Does not transmit UART bytes.
 */
#define _DEFAULT_SOURCE
#include <fcntl.h>
#include <linux/input.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <unistd.h>

#define FALLBACK_ABS_MAX 4095

static int map_row(int y, int min, int max, int rows)
{
	int span;
	int row;

	if (max <= min)
		max = min + FALLBACK_ABS_MAX;
	if (y < min)
		y = min;
	if (y > max)
		y = max;
	span = max - min + 1;
	row = (y - min) * rows / span;
	if (row < 0)
		row = 0;
	if (row > rows - 1)
		row = rows - 1;
	return row + 1;
}

static void load_abs_y(int fd, int *min, int *max)
{
	struct input_absinfo info;

	*min = 0;
	*max = FALLBACK_ABS_MAX;
	if (ioctl(fd, EVIOCGABS(ABS_Y), &info) == 0 && info.maximum > info.minimum) {
		*min = info.minimum;
		*max = info.maximum;
	}
}

int main(int argc, char **argv)
{
	int fd;
	struct input_event ev;
	int y = -1;
	int down = 0;
	int waited = 0;
	int rows = 10;
	int i;
	int min = 0;
	int max = FALLBACK_ABS_MAX;
	int map_y = -1;

	for (i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--rows") == 0 && i + 1 < argc)
			rows = atoi(argv[++i]);
		else if (strcmp(argv[i], "--map-y") == 0 && i + 1 < argc)
			map_y = atoi(argv[++i]);
		else if (strcmp(argv[i], "--min") == 0 && i + 1 < argc)
			min = atoi(argv[++i]);
		else if (strcmp(argv[i], "--max") == 0 && i + 1 < argc)
			max = atoi(argv[++i]);
	}
	if (rows < 1)
		rows = 1;
	if (rows > 12)
		rows = 12;

	if (map_y >= 0) {
		printf("%d\n", map_row(map_y, min, max, rows));
		return 0;
	}

	fd = open("/dev/input/event1", O_RDONLY | O_NONBLOCK);
	if (fd < 0)
		return 1;
	load_abs_y(fd, &min, &max);
	while (waited < 1500) {
		while (read(fd, &ev, sizeof(ev)) == (ssize_t)sizeof(ev)) {
			if (ev.type == EV_ABS && ev.code == ABS_Y)
				y = ev.value;
			if (ev.type == EV_KEY && ev.code == BTN_TOUCH) {
				if (ev.value) {
					down = 1;
				} else if (down && y >= 0) {
					int row = map_row(y, min, max, rows);

					fprintf(stderr, "touch y=%d min=%d max=%d row=%d\n",
						y, min, max, row);
					printf("%d\n", row);
					close(fd);
					return 0;
				}
			}
		}
		usleep(20000);
		waited++;
	}
	close(fd);
	return 1;
}

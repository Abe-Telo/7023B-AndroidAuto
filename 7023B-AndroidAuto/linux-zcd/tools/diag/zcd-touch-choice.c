/* Read one resistive tap and print a 1-based row.
 * Default is 10 main-menu rows on an 800x480 panel.
 * Does not transmit UART bytes.
 */
#define _DEFAULT_SOURCE
#include <fcntl.h>
#include <linux/input.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

int main(int argc, char **argv)
{
	int fd;
	struct input_event ev;
	int y = -1;
	int down = 0;
	int waited = 0;
	int rows = 10;
	int i;

	for (i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--rows") == 0 && i + 1 < argc)
			rows = atoi(argv[++i]);
	}
	if (rows < 1)
		rows = 1;
	if (rows > 12)
		rows = 12;

	fd = open("/dev/input/event1", O_RDONLY | O_NONBLOCK);
	if (fd < 0)
		return 1;
	while (waited < 1500) {
		while (read(fd, &ev, sizeof(ev)) == (ssize_t)sizeof(ev)) {
			if (ev.type == EV_ABS && ev.code == ABS_Y)
				y = ev.value;
			if (ev.type == EV_KEY && ev.code == BTN_TOUCH) {
				if (ev.value) {
					down = 1;
				} else if (down && y >= 0) {
					int row = y * rows / 480;
					if (row < 0)
						row = 0;
					if (row > rows - 1)
						row = rows - 1;
					printf("%d\n", row + 1);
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

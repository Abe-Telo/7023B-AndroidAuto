/* Read one resistive tap and print menu row 1-8.
 * Does not transmit UART bytes.
 */
#define _DEFAULT_SOURCE
#include <fcntl.h>
#include <linux/input.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

int main(void)
{
	int fd;
	struct input_event ev;
	int y = -1;
	int down = 0;
	int waited = 0;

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
					int row = y * 8 / 480;
					if (row < 0)
						row = 0;
					if (row > 7)
						row = 7;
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

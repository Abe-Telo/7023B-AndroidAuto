/* Watch Linux input events for the ZCD7106 volume knob and keys.
 * Listen-only. Does not transmit UART bytes. Does not write SPI or MCU.
 */
#define _DEFAULT_SOURCE
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/input.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static int open_events(int *fds, char names[][64], int max)
{
	DIR *dir = opendir("/dev/input");
	struct dirent *ent;
	int n = 0;

	if (!dir)
		return 0;
	while ((ent = readdir(dir)) != NULL && n < max) {
		char path[64];
		int fd;

		if (strncmp(ent->d_name, "event", 5) != 0)
			continue;
		if (strlen(ent->d_name) > 16)
			continue;
		memcpy(path, "/dev/input/", 11);
		memcpy(path + 11, ent->d_name, strlen(ent->d_name) + 1);
		fd = open(path, O_RDONLY | O_NONBLOCK);
		if (fd < 0)
			continue;
		fds[n] = fd;
		memcpy(names[n], ent->d_name, strlen(ent->d_name) + 1);
		n++;
	}
	closedir(dir);
	return n;
}

int main(int argc, char **argv)
{
	int fds[16];
	char names[16][64];
	int n;
	int i;
	int seconds = 2;
	int loops;
	int got = 0;

	if (argc > 1 && strcmp(argv[1], "--host-test") == 0) {
		printf("input-watch host-test REL_WHEEL=0 keys=0\n");
		return 0;
	}
	if (argc > 2 && strcmp(argv[1], "--seconds") == 0)
		seconds = atoi(argv[2]);
	if (seconds < 1)
		seconds = 1;
	if (seconds > 8)
		seconds = 8;

	n = open_events(fds, names, 16);
	printf("input-watch devices=%d seconds=%d\n", n, seconds);
	if (n == 0) {
		printf("input-watch no /dev/input/event nodes\n");
		return 0;
	}
	for (loops = 0; loops < seconds * 20; loops++) {
		for (i = 0; i < n; i++) {
			struct input_event ev;

			while (read(fds[i], &ev, sizeof(ev)) == (ssize_t)sizeof(ev)) {
				if (ev.type == EV_REL && ev.code == REL_WHEEL) {
					printf("KNOB %s REL_WHEEL value=%d\n", names[i], ev.value);
					got++;
				} else if (ev.type == EV_KEY && ev.value != 2) {
					printf("KEY %s code=%u value=%d\n", names[i], ev.code, ev.value);
					got++;
				}
			}
		}
		usleep(50000);
	}
	printf("input-watch events=%d\n", got);
	for (i = 0; i < n; i++)
		close(fds[i]);
	return 0;
}

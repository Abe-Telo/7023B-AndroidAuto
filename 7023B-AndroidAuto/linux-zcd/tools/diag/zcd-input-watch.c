/* Watch Linux input events for the ZCD7106 volume knob, touchscreen, and keys.
 * Optional real-time UI volume tracking. Listen-only.
 * Does not transmit UART bytes. Does not write SPI or MCU.
 * Touch events, knob events, and panel-key events are reported separately.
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

static int clamp_vol(int vol, int vmax)
{
	if (vol < 0)
		return 0;
	if (vol > vmax)
		return vmax;
	return vol;
}

static void write_state(const char *path, int value)
{
	char tmp[512];
	FILE *fp;

	if (!path || !path[0] ||
	    snprintf(tmp, sizeof(tmp), "%s.tmp", path) >= (int)sizeof(tmp))
		return;
	fp = fopen(tmp, "w");
	if (!fp)
		return;
	int written = fprintf(fp, "%d\n", value);
	if (fflush(fp) || fclose(fp) || written < 0 || rename(tmp, path))
		unlink(tmp);
}

static int is_touch_code(unsigned code)
{
	return code == BTN_TOUCH || code == BTN_TOOL_FINGER || code == BTN_TOOL_PEN;
}

int main(int argc, char **argv)
{
	int fds[16];
	char names[16][64];
	int n;
	int i;
	int seconds = 2;
	int loops;
	int knob = 0;
	int knob_cw = 0;
	int knob_ccw = 0;
	int touch = 0;
	int panel = 0;
	int vol = -1;
	int vmax = 30;
	int track = 0;
	const char *volfile = NULL;
	const char *mutefile = NULL;
	int argi;
	int host = 0;
	int invert = 0;
	int muted = 0;

	for (argi = 1; argi < argc; argi++) {
		if (strcmp(argv[argi], "--host-test") == 0) {
			host = 1;
		} else if (strcmp(argv[argi], "--seconds") == 0 && argi + 1 < argc) {
			seconds = atoi(argv[++argi]);
		} else if (strcmp(argv[argi], "--vol-start") == 0 && argi + 1 < argc) {
			vol = atoi(argv[++argi]);
			track = 1;
		} else if (strcmp(argv[argi], "--vol-max") == 0 && argi + 1 < argc) {
			vmax = atoi(argv[++argi]);
		} else if (strcmp(argv[argi], "--vol-file") == 0 && argi + 1 < argc) {
			volfile = argv[++argi];
			track = 1;
		} else if (strcmp(argv[argi], "--invert-knob") == 0) {
			invert = 1;
		} else if (strcmp(argv[argi], "--muted") == 0) {
			muted = 1;
		} else if (strcmp(argv[argi], "--mute-file") == 0 && argi + 1 < argc) {
			mutefile = argv[++argi];
		} else {
			fprintf(stderr, "unsupported argument %s\n", argv[argi]);
			return 1;
		}
	}
	if (host) {
		printf("input-watch host-test REL_WHEEL=0 keys=0\n");
		if (track) {
			vol = clamp_vol(vol < 0 ? 20 : vol, vmax);
			write_state(volfile, vol);
			printf("CONTROLS UI VOLUME start %d %s invert=%d\n", vol,
			       muted ? "muted" : "unmuted", invert);
			if (invert) {
				printf("KNOB host-test REL_WHEEL value=1 dir=ccw vol=%d\n",
				       clamp_vol(vol - 1, vmax));
				printf("KNOB host-test REL_WHEEL value=-1 dir=cw vol=%d\n",
				       vol);
			} else {
				printf("KNOB host-test REL_WHEEL value=1 dir=cw vol=%d\n",
				       clamp_vol(vol + 1, vmax));
				printf("KNOB host-test REL_WHEEL value=-1 dir=ccw vol=%d\n",
				       vol);
			}
			printf("TOUCH host-test code=%u value=1\n", BTN_TOUCH);
			printf("PANEL host-test none\n");
			printf("CONTROLS SUMMARY knob_cw=1 knob_ccw=1 touch=1 panel=0\n");
		}
		return 0;
	}
	if (seconds < 1)
		seconds = 1;
	if (seconds > 40)
		seconds = 40;
	if (vmax < 1)
		vmax = 30;
	if (track) {
		if (vol < 0)
			vol = 20;
		vol = clamp_vol(vol, vmax);
		write_state(volfile, vol);
		write_state(mutefile, muted);
		printf("CONTROLS UI VOLUME start %d %s invert=%d\n", vol,
		       muted ? "muted" : "unmuted", invert);
		fflush(stdout);
	}

	n = open_events(fds, names, 16);
	printf("input-watch devices=%d seconds=%d\n", n, seconds);
	fflush(stdout);
	if (n == 0) {
		printf("input-watch no /dev/input/event nodes\n");
		printf("CONTROLS SUMMARY knob_cw=0 knob_ccw=0 touch=0 panel=0\n");
		return 0;
	}
	for (loops = 0; loops < seconds * 20; loops++) {
		for (i = 0; i < n; i++) {
			struct input_event ev;

			while (read(fds[i], &ev, sizeof(ev)) == (ssize_t)sizeof(ev)) {
				if (ev.type == EV_REL && ev.code == REL_WHEEL) {
					int step = invert ? -ev.value : ev.value;
					const char *dir = step > 0 ? "cw" :
						(step < 0 ? "ccw" : "hold");

					if (step > 0)
						knob_cw++;
					else if (step < 0)
						knob_ccw++;
					knob++;
					if (track) {
						vol = clamp_vol(vol + step, vmax);
						write_state(volfile, vol);
						printf("KNOB %s REL_WHEEL value=%d dir=%s vol=%d\n",
						       names[i], ev.value, dir, vol);
					} else {
						printf("KNOB %s REL_WHEEL value=%d dir=%s\n",
						       names[i], ev.value, dir);
					}
					fflush(stdout);
				} else if (ev.type == EV_ABS) {
					touch++;
					printf("TOUCH %s abs code=%u value=%d\n",
					       names[i], ev.code, ev.value);
					fflush(stdout);
				} else if (ev.type == EV_KEY && ev.value != 2) {
					if (is_touch_code(ev.code)) {
						touch++;
						printf("TOUCH %s code=%u value=%d\n",
						       names[i], ev.code, ev.value);
					} else {
						panel++;
						printf("PANEL %s code=%u value=%d\n",
						       names[i], ev.code, ev.value);
						if (ev.value == 1 && ev.code == KEY_MUTE && mutefile) {
							FILE *state = fopen(mutefile, "r");
							int current = state ? fgetc(state) : EOF;
							if (state)
								fclose(state);
							muted = current != '1';
							write_state(mutefile, muted);
							printf("PANEL mute toggle status=%s\n",
							       muted ? "MUTED" : "UNMUTED");
						}
					}
					fflush(stdout);
				}
			}
		}
		usleep(50000);
	}
	printf("input-watch knob=%d touch=%d panel=%d\n", knob, touch, panel);
	printf("CONTROLS SUMMARY knob_cw=%d knob_ccw=%d touch=%d panel=%d\n",
	       knob_cw, knob_ccw, touch, panel);
	if (track)
		printf("CONTROLS UI VOLUME end %d %s\n", vol,
		       muted ? "muted" : "unmuted");
	for (i = 0; i < n; i++)
		close(fds[i]);
	return 0;
}

/* Read one resistive tap and print a 1-based row.
 * sun4i-ts reports ABS_X and ABS_Y from the driver, normally 0..4095.
 * 0087 treated raw Y as 0..479, so saved 0075 Y 853 and 1429 became FINISH.
 * Panel size is 800x480. Orientation stays the driver orientation until a
 * four-corner capture exists. 0075 did not record named corner taps.
 * Does not transmit UART bytes.
 */
#define _DEFAULT_SOURCE
#include <fcntl.h>
#include <sys/file.h>
#include <linux/input.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <unistd.h>

#define FALLBACK_ABS_MAX 4095
#define PANEL_W 800
#define PANEL_H 480

struct axis {
	int min;
	int max;
};

struct cal {
	int swap;
	int invert_x;
	int invert_y;
	int width;
	int height;
};

static int clamp_int(int v, int lo, int hi)
{
	if (v < lo)
		return lo;
	if (v > hi)
		return hi;
	return v;
}

static int map_span(int value, int min, int max, int span)
{
	int range;

	if (max <= min)
		max = min + FALLBACK_ABS_MAX;
	value = clamp_int(value, min, max);
	range = max - min + 1;
	return (value - min) * span / range;
}

static int map_row(int y, int min, int max, int rows)
{
	int row = map_span(y, min, max, rows);

	if (row > rows - 1)
		row = rows - 1;
	return row + 1;
}

static void load_abs(int fd, int code, struct axis *axis)
{
	struct input_absinfo info;

	axis->min = 0;
	axis->max = FALLBACK_ABS_MAX;
	if (ioctl(fd, EVIOCGABS(code), &info) == 0 && info.maximum > info.minimum) {
		axis->min = info.minimum;
		axis->max = info.maximum;
	}
}

static void load_cal(struct cal *cal)
{
	FILE *fp;
	char line[128];
	char key[32];
	int value;

	cal->swap = 0;
	cal->invert_x = 0;
	cal->invert_y = 0;
	cal->width = PANEL_W;
	cal->height = PANEL_H;
	fp = fopen("/tmp/zcd-touch.cal", "r");
	if (!fp)
		fp = fopen("/var/log/zcd-ui/zcd-touch.cal", "r");
	if (!fp)
		fp = fopen("/etc/zcd-touch.cal", "r");
	if (!fp) {
		cal->invert_x = 1;
		return;
	}
	while (fgets(line, sizeof(line), fp)) {
		if (sscanf(line, "%31s %d", key, &value) != 2)
			continue;
		if (strcmp(key, "swap") == 0)
			cal->swap = value;
		else if (strcmp(key, "invert_x") == 0)
			cal->invert_x = value;
		else if (strcmp(key, "invert_y") == 0)
			cal->invert_y = value;
		else if (strcmp(key, "width") == 0 && value > 0)
			cal->width = value;
		else if (strcmp(key, "height") == 0 && value > 0)
			cal->height = value;
	}
	fclose(fp);
	if (cal->width != PANEL_W || cal->height != PANEL_H ||
	    (cal->invert_x != 0 && cal->invert_x != 1) ||
	    (cal->invert_y != 0 && cal->invert_y != 1) ||
	    (cal->swap != 0 && cal->swap != 1)) {
		cal->swap = 0;
		cal->invert_x = 1;
		cal->invert_y = 0;
		cal->width = PANEL_W;
		cal->height = PANEL_H;
	}
}

static void apply_cal(int raw_x, int raw_y, struct axis *ax, struct axis *ay,
		      struct cal *cal, int *sx, int *sy)
{
	int x = raw_x;
	int y = raw_y;
	struct axis *mx = ax;
	struct axis *my = ay;
	int px;
	int py;

	if (cal->swap) {
		int tmp = x;

		x = y;
		y = tmp;
		mx = ay;
		my = ax;
	}
	px = map_span(x, mx->min, mx->max, cal->width);
	py = map_span(y, my->min, my->max, cal->height);
	if (px > cal->width - 1)
		px = cal->width - 1;
	if (py > cal->height - 1)
		py = cal->height - 1;
	if (cal->invert_x)
		px = cal->width - 1 - px;
	if (cal->invert_y)
		py = cal->height - 1 - py;
	*sx = px;
	*sy = py;
}

int main(int argc, char **argv)
{
	int fd;
	struct input_event ev;
	int x = -1;
	int y = -1;
	int down = 0;
	int waited = 0;
	int rows = 12;
	int raw_only = 0;
	int xy_only = 0;
	int wait_ms = 30000;
	int calibrate = 0;
	int corners[8] = { 0 };
	int i;
	int map_y = -1;
	int map_x = -1;
	int coords = 0;
	const char *host_replay = NULL;
	const char *stream = NULL;
	int latest = 0;
	struct axis ax = { 0, FALLBACK_ABS_MAX };
	struct axis ay = { 0, FALLBACK_ABS_MAX };
	struct cal cal;

	load_cal(&cal);
	for (i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--rows") == 0 && i + 1 < argc)
			rows = atoi(argv[++i]);
		else if (strcmp(argv[i], "--map-y") == 0 && i + 1 < argc)
			map_y = atoi(argv[++i]);
		else if (strcmp(argv[i], "--map-x") == 0 && i + 1 < argc)
			map_x = atoi(argv[++i]);
		else if (strcmp(argv[i], "--min") == 0 && i + 1 < argc)
			ay.min = ax.min = atoi(argv[++i]);
		else if (strcmp(argv[i], "--max") == 0 && i + 1 < argc)
			ay.max = ax.max = atoi(argv[++i]);
		else if (strcmp(argv[i], "--coords") == 0)
			coords = 1;
		else if (strcmp(argv[i], "--raw") == 0)
			raw_only = 1;
		else if (strcmp(argv[i], "--xy") == 0)
			xy_only = 1;
		else if (strcmp(argv[i], "--host-replay") == 0 && i + 1 < argc)
			host_replay = argv[++i];
		else if (strcmp(argv[i], "--latest") == 0)
			latest = 1;
		else if (strcmp(argv[i], "--stream") == 0 && i + 1 < argc)
			stream = argv[++i];
		else if (strcmp(argv[i], "--wait-ms") == 0 && i + 1 < argc)
			wait_ms = atoi(argv[++i]);
		else if (strcmp(argv[i], "--calibrate") == 0 && i + 8 < argc) {
			int n;

			calibrate = 1;
			for (n = 0; n < 8; n++)
				corners[n] = atoi(argv[++i]);
		}
		else if (strcmp(argv[i], "--swap") == 0)
			cal.swap = 1;
		else if (strcmp(argv[i], "--invert-y") == 0)
			cal.invert_y = 1;
	}
	if (rows < 1)
		rows = 1;
	if (rows > 12)
		rows = 12;

	if (calibrate) {
		int dx = abs(corners[2] - corners[0]) + abs(corners[6] - corners[4]);
		int dy = abs(corners[3] - corners[1]) + abs(corners[7] - corners[5]);
		int left;
		int right;
		int top;
		int bottom;
		FILE *fp;

		cal.swap = dy > dx;
		if (cal.swap) {
			left = (corners[1] + corners[5]) / 2;
			right = (corners[3] + corners[7]) / 2;
			top = (corners[0] + corners[2]) / 2;
			bottom = (corners[4] + corners[6]) / 2;
		} else {
			left = (corners[0] + corners[4]) / 2;
			right = (corners[2] + corners[6]) / 2;
			top = (corners[1] + corners[3]) / 2;
			bottom = (corners[5] + corners[7]) / 2;
		}
		cal.invert_x = left > right;
		cal.invert_y = top > bottom;
		fp = fopen("/etc/zcd-touch.cal", "w");
		if (!fp)
			fp = fopen("/tmp/zcd-touch.cal", "w");
		if (fp) {
			fprintf(fp, "width 800\nheight 480\nswap %d\ninvert_x %d\ninvert_y %d\n",
				cal.swap, cal.invert_x, cal.invert_y);
			fclose(fp);
		}
		printf("swap=%d invert_x=%d invert_y=%d\n", cal.swap, cal.invert_x, cal.invert_y);
		return 0;
	}

	if (map_y >= 0) {
		int sx;
		int sy;

		apply_cal(ax.min, map_y, &ax, &ay, &cal, &sx, &sy);
		printf("%d\n", map_row(sy, 0, cal.height - 1, rows));
		return 0;
	}
	if (map_x >= 0) {
		int sx;
		int sy;

		apply_cal(map_x, ay.min, &ax, &ay, &cal, &sx, &sy);
		printf("%d\n", sx);
		return 0;
	}

	if (host_replay) {
		FILE *fp = fopen(host_replay, "r");
		char line[128];
		int armed = 0;
		int emitted = 0;

		if (!fp)
			return 1;
		xy_only = 1;
		while (fgets(line, sizeof(line), fp)) {
			int rx = 0;
			int ry = 0;

			if (strncmp(line, "already_down", 12) == 0) {
				down = 1;
				armed = 0;
			} else if (strncmp(line, "idle", 4) == 0) {
				if (!down)
					armed = 1;
			} else if (sscanf(line, "down %d %d", &rx, &ry) == 2) {
				x = rx;
				y = ry;
				if (armed)
					down = 1;
			} else if (strncmp(line, "up", 2) == 0) {
				if (down && armed && y >= 0) {
					int sx = 0;
					int sy = 0;

					if (x < 0)
						x = ax.min;
					apply_cal(x, y, &ax, &ay, &cal, &sx, &sy);
					printf("%d %d\n", sx, sy);
					emitted++;
					fclose(fp);
					return 0;
				}
				down = 0;
			}
		}
		fclose(fp);
		return emitted ? 0 : 1;
	}

	fd = open("/dev/input/event1", O_RDONLY | O_NONBLOCK);
	if (fd < 0)
		return 1;
	load_abs(fd, ABS_X, &ax);
	load_abs(fd, ABS_Y, &ay);
	if (stream) {
		/* Bounded queue. Idle requirement is 40 ms so chatter is discarded
		 * without the old 200 ms delay. */
		char qpath[300];
		int idle = 0, seq = 0, held = 0;

		snprintf(qpath, sizeof(qpath), "%s.q", stream);
		int lock = open("/tmp/zcd-ui-tap.lock", O_CREAT | O_RDWR | O_CLOEXEC, 0600);
		if (lock < 0) return 1;
		for (;;) {
			load_cal(&cal);
			while (read(fd, &ev, sizeof(ev)) == (ssize_t)sizeof(ev)) {
				if (ev.type == EV_ABS && ev.code == ABS_X)
					x = ev.value;
				if (ev.type == EV_ABS && ev.code == ABS_Y)
					y = ev.value;
				if (ev.type != EV_KEY || ev.code != BTN_TOUCH)
					continue;
				held = ev.value != 0;
				if (ev.value) {
					down = idle >= 2;
					if (down && y >= 0 && !latest) {
						int sx = 0, sy = 0;
						int rawx = x < 0 ? ax.min : x;
						FILE *lf = fopen("/tmp/zcd-ui-touch.live", "w");

						apply_cal(rawx, y, &ax, &ay, &cal, &sx, &sy);
						if (lf) {
							fprintf(lf, "down %d %d\n", sx, sy);
							fclose(lf);
						}
					}
				} else if (down && y >= 0) {
					int sx = 0, sy = 0;
					int rawx = x < 0 ? ax.min : x;
					FILE *fp;
					char lines[8][64];
					int n = 0, i;
					char line[64];

					apply_cal(rawx, y, &ax, &ay, &cal, &sx, &sy);
					/* Diagnostics read a three-field latest event by sequence. */
					if (latest) {
						fp = fopen(qpath, "w");
						if (!fp) return 1;
						int ok = fprintf(fp, "%d %d %d\n", ++seq, sx, sy) > 0;
						if (fclose(fp) || !ok || rename(qpath, stream)) return 1;
						down = idle = 0;
						continue;
					}
					if (flock(lock, LOCK_EX)) return 1;
					fp = fopen(qpath, "r");
					if (fp) {
						while (n < 8 && fgets(line, sizeof line, fp)) {
							snprintf(lines[n], sizeof lines[n], "%s", line);
							n++;
						}
						fclose(fp);
					}
					if (n == 8) {
						for (i = 1; i < 8; i++)
							snprintf(lines[i - 1], sizeof lines[i - 1], "%s", lines[i]);
						n = 7;
					}
					fp = fopen(qpath, "w");
					if (fp) {
						for (i = 0; i < n; i++)
							fputs(lines[i], fp);
						fprintf(fp, "%d %d %d %d %d\n", ++seq, sx, sy, rawx, y);
						fclose(fp);
					}
					if (flock(lock, LOCK_UN)) return 1;
					{
						FILE *lf = fopen("/tmp/zcd-ui-touch.live", "w");
						if (lf) {
							fprintf(lf, "up %d %d\n", sx, sy);
							fclose(lf);
						}
					}
					down = 0;
					idle = 0;
				} else {
					down = 0;
					idle = 0;
				}
			}
			if (held && down && y >= 0 && !latest) {
				int sx = 0, sy = 0;
				int rawx = x < 0 ? ax.min : x;
				FILE *lf;

				apply_cal(rawx, y, &ax, &ay, &cal, &sx, &sy);
				lf = fopen("/tmp/zcd-ui-touch.live", "w");
				if (lf) {
					fprintf(lf, "move %d %d\n", sx, sy);
					fclose(lf);
				}
			}
			if (!held && idle < 2)
				idle++;
			usleep(20000);
		}
	}
	fprintf(stderr, "touch abs x=%d..%d y=%d..%d panel=%dx%d swap=%d invert_x=%d invert_y=%d\n",
		ax.min, ax.max, ay.min, ay.max, cal.width, cal.height,
		cal.swap, cal.invert_x, cal.invert_y);
	/* One intentional press-and-release is one action.
	 * Discard a finger that is already down, queued chatter, and a
	 * second selection until the panel has been idle. 0089 AUDIO
	 * restarted because a release at y=30..66 landed in the START band. */
	{
		int idle = 0;
		int armed = 0;
		int saw_down = 0;
		int wait_limit = wait_ms / 20;

		if (wait_limit < 1)
			wait_limit = 1;

		while (read(fd, &ev, sizeof(ev)) == (ssize_t)sizeof(ev)) {
			if (ev.type == EV_KEY && ev.code == BTN_TOUCH && ev.value)
				saw_down = 1;
		}
		if (saw_down)
			down = 1;
		while (waited < wait_limit) {
			while (read(fd, &ev, sizeof(ev)) == (ssize_t)sizeof(ev)) {
				if (ev.type == EV_ABS && ev.code == ABS_X)
					x = ev.value;
				if (ev.type == EV_ABS && ev.code == ABS_Y)
					y = ev.value;
				if (ev.type == EV_KEY && ev.code == BTN_TOUCH) {
					if (ev.value) {
						if (armed) {
							down = 1;
							idle = 0;
						}
					} else if (down && armed && y >= 0) {
						int sx = 0;
						int sy = 0;
						int row;

						if (x < 0)
							x = ax.min;
						apply_cal(x, y, &ax, &ay, &cal, &sx, &sy);
						row = map_row(sy, 0, cal.height - 1, rows);
						fprintf(stderr,
							"touch raw_x=%d raw_y=%d x=%d y=%d xmin=%d xmax=%d ymin=%d ymax=%d row=%d\n",
							x, y, sx, sy, ax.min, ax.max, ay.min, ay.max, row);
						if (raw_only)
							printf("raw_x=%d raw_y=%d\n", x, y);
						else if (xy_only)
							printf("%d %d\n", sx, sy);
						else if (coords)
							printf("raw_x=%d raw_y=%d x=%d y=%d row=%d\n",
							       x, y, sx, sy, row);
						else
							printf("%d\n", row);
						close(fd);
						return 0;
					} else {
						down = 0;
						idle = 0;
					}
				}
			}
			if (!down) {
				idle++;
				if (idle >= 10)
					armed = 1;
			} else if (!armed) {
				idle = 0;
			}
			usleep(20000);
			waited++;
		}
	}
	close(fd);
	return 1;
}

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
#include <signal.h>
#include <stdint.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <time.h>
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

static volatile sig_atomic_t g_quit;

static void on_quit(int sig)
{
	(void)sig;
	g_quit = 1;
}

static long long now_ms(void)
{
	struct timespec ts;

	clock_gettime(CLOCK_MONOTONIC, &ts);
	return (long long)ts.tv_sec * 1000 + ts.tv_nsec / 1000000;
}

static const volatile uint32_t *map_ro(off_t base)
{
	int fd = open("/dev/mem", O_RDONLY | O_SYNC);
	void *p;

	if (fd < 0)
		return NULL;
	p = mmap(NULL, 4096, PROT_READ, MAP_SHARED, fd, base);
	close(fd);
	return p == MAP_FAILED ? NULL : (const volatile uint32_t *)p;
}

/* Factory app_root 0xbab8 classifies LRADC data0 and uses the result to
 * change display brightness. */
static int factory_lights(int adc)
{
	return adc <= 35 || (adc >= 46 && adc <= 57);
}

/* 0103 background observer. Read-only. Runs until SIGTERM. */
static int observe(const char *path)
{
	int fds[16], n, i, seq = 0, lines = 0, adc = -1;
	int low = 63, high = 0, samples = 0, reported = -1;
	long long window = 0, report = 0;
	char panel_flag[300] = "";
	char names[16][64], prev[300];
	const volatile uint32_t *pio = map_ro(0x01C20000);
	const volatile uint32_t *lradc = NULL;
	/* PE0-PE12 except UART2 PE7/PE8; PF4/PF5 knob. SD and touch pins are masked. */
	static const unsigned gpio[2] = { 0x8A0, 0x8C4 };
	static const uint32_t mask[2] = { 0x1E7F, 0x30 };
	static const char *gname[2] = { "PE", "PF" };
	uint32_t last[2] = { 0, 0 };
	int touch_pos[2] = { -1, -1 };
	int touch_edges[16] = { 0 };
	FILE *fp = fopen(path, "a");

	if (!fp)
		return 1;
	snprintf(panel_flag, sizeof(panel_flag), "%s.panel", path);
	signal(SIGTERM, on_quit);
	signal(SIGINT, on_quit);
	if (access("/sys/bus/platform/devices/1c23400.lradc/driver", F_OK) == 0)
		lradc = map_ro(0x01C23000);
	n = open_events(fds, names, 16);
	fprintf(fp, "OBS start devices=%d pio=%d lradc=%d\n", n, pio != NULL, lradc != NULL);
	for (i = 0; i < n; i++) {
		char dev[64] = "?";

		ioctl(fds[i], EVIOCGNAME(sizeof(dev) - 1), dev);
		fprintf(fp, "OBS device %s %s\n", names[i], dev);
	}
	if (pio) {
		for (i = 0; i < 2; i++)
			last[i] = pio[gpio[i] / 4] & mask[i];
		fprintf(fp, "OBS gpio PE=0x%08x PF=0x%08x\n", last[0], last[1]);
	}
	if (lradc) {
		adc = (int)(lradc[0x40C / 4] & 0x3f);
		fprintf(fp, "OBS adc ctrl=0x%08x data0=%d factory_lights=%d\n", lradc[0x400 / 4], adc,
			factory_lights(adc));
	}
	fflush(fp);
	while (!g_quit) {
		long long t = now_ms();
		time_t wall = time(NULL);
		char when[32] = "unknown";
		struct tm *tm = localtime(&wall);

		if (tm)
			strftime(when, sizeof(when), "%H:%M:%S", tm);
		if (lradc) {
			int v = (int)(lradc[0x40C / 4] & 0x3f);

			/* Keep sub-threshold excursions separate from scored EV records. */
			if (!samples)
				window = t;
			if (v < low)
				low = v;
			if (v > high)
				high = v;
			samples++;
			if (t - window >= 1000) {
				if (low != high || v != reported || t - report >= 10000 || access(panel_flag, F_OK) == 0) {
					fprintf(fp, "OBS adc_window start=%lld t=%lld time=%s samples=%d min=%d max=%d last=%d\n",
						window, t, when, samples, low, high, v);
					reported = v;
					report = t;
					lines++;
				}
				low = 63;
				high = samples = 0;
			}
			if (v > adc + 2 || v < adc - 2) {
				fprintf(fp, "EV %d t=%lld time=%s ADC data0=%d prev=%d factory_lights=%d\n",
					++seq, t, when, v, adc, factory_lights(v));
				lines++;
				adc = v;
			}
		}
		if (pio) {
			for (i = 0; i < 2; i++) {
				uint32_t v = pio[gpio[i] / 4] & mask[i];

				if (v != last[i]) {
					fprintf(fp, "EV %d t=%lld time=%s GPIO %s=0x%08x changed=0x%08x\n",
						++seq, t, when, gname[i], v, v ^ last[i]);
					lines++;
					last[i] = v;
				}
			}
		}
		for (i = 0; i < n; i++) {
			struct input_event ev;
			int *touch_edge = &touch_edges[i];

			while (read(fds[i], &ev, sizeof(ev)) == (ssize_t)sizeof(ev)) {
				const char *kind;

				/* Raw touch positions, for a factory touch-strip key. */
				if (ev.type == EV_ABS && (ev.code == ABS_X || ev.code == ABS_Y)) {
					touch_pos[ev.code == ABS_Y] = ev.value;
					continue;
				}
				if (ev.type == EV_KEY && ev.code == BTN_TOUCH && ev.value <= 1) {
					*touch_edge = ev.value ? 1 : -1;
					continue;
				}
				if (ev.type == EV_SYN && ev.code == SYN_REPORT && *touch_edge) {
					if (access(panel_flag, F_OK) == 0) {
						fprintf(fp, "OBS touch t=%lld time=%s %s dev=%s raw_x=%d raw_y=%d\n", t, when,
							*touch_edge > 0 ? "down" : "up", names[i], touch_pos[0], touch_pos[1]);
						lines++;
					}
					*touch_edge = 0;
					continue;
				}

				if (ev.type == EV_REL)
					kind = "KNOB";
				else if (ev.type == EV_KEY && ev.value != 2 && !is_touch_code(ev.code))
					kind = "KEY";
				else
					continue;
				fprintf(fp, "EV %d t=%lld time=%s %s dev=%s code=%u value=%d adc=%d\n",
					++seq, t, when, kind, names[i], ev.code, ev.value, adc);
				lines++;
			}
		}
		fflush(fp);
		if (lines > 1500) {
			const char *spill = getenv("ZCD_MCU_SPILL");

			fclose(fp);
			snprintf(prev, sizeof(prev), "%s.prev", path);
			if (spill && spill[0]) {
				char dst[300], buf[2048];
				FILE *in = fopen(path, "r"), *out;
				size_t got;

				snprintf(dst, sizeof(dst), "%s/input-events.log.%d", spill, seq);
				out = in ? fopen(dst, "w") : NULL;
				if (out) {
					while ((got = fread(buf, 1, sizeof(buf), in)) > 0)
						fwrite(buf, 1, got, out);
					fflush(out);
					fsync(fileno(out));
					fclose(out);
				}
				if (in)
					fclose(in);
			}
			rename(path, prev);
			fp = fopen(path, "a");
			if (!fp)
				return 1;
			lines = 0;
		}
		usleep(20000);
	}
	fprintf(fp, "OBS stop events=%d\n", seq);
	fclose(fp);
	return 0;
}

#include "zcd_angle.h"
#include "zcd_camsteer.h"

int main(int argc, char **argv)
{
	if (argc == 3 && strcmp(argv[1], "--factory-lights") == 0) {
		printf("%d\n", factory_lights(atoi(argv[2])));
		return 0;
	}
	if (argc == 3 && strcmp(argv[1], "--observe") == 0)
		return observe(argv[2]);
	if (argc == 4 && strcmp(argv[1], "--angle-record") == 0)
		return angle_record(argv[2], argv[3]);
	if (argc == 3 && strcmp(argv[1], "--angle-report") == 0)
		return angle_report(argv[2]);
	if (argc == 4 && strcmp(argv[1], "--camsteer-report") == 0)
		return camsteer_report(argv[2], argv[3]);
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
	int persist = 0;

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
		} else if (strcmp(argv[argi], "--persist") == 0) {
			persist = 1;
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
	if (!persist) {
		if (seconds < 1)
			seconds = 1;
		if (seconds > 40)
			seconds = 40;
	}
	signal(SIGTERM, on_quit);
	signal(SIGINT, on_quit);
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
	printf("input-watch devices=%d seconds=%d persist=%d\n", n, seconds, persist);
	fflush(stdout);
	if (n == 0 && !persist) {
		printf("input-watch no /dev/input/event nodes\n");
		printf("CONTROLS SUMMARY knob_cw=0 knob_ccw=0 touch=0 panel=0\n");
		return 0;
	}
	for (loops = 0; persist ? !g_quit : loops < seconds * 20; loops++) {
		if (persist && track && volfile) {
			FILE *state = fopen(volfile, "r");
			int filevol;

			if (state) {
				if (fscanf(state, "%d", &filevol) == 1)
					vol = clamp_vol(filevol, vmax);
				fclose(state);
			}
		}
		if (persist && n == 0 && (loops % 20) == 0)
			n = open_events(fds, names, 16);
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

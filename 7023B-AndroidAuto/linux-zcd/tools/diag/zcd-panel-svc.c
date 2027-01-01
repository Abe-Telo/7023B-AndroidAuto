/* Persistent front-panel and headlight observer.
 * Reads MCU event logs, Linux input, and read-only LRADC.
 * Does not open UART, I2C, SPI or the SD card. Does not transmit.
 * Host mode never maps hardware registers or input devices.
 */
#define _DEFAULT_SOURCE
#include "../ui/zcd_panel.h"

#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/input.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

static volatile int g_quit;

static void on_quit(int sig)
{
	(void)sig;
	g_quit = 1;
}

static long long mono_ms(void)
{
	struct timespec ts;

	clock_gettime(CLOCK_MONOTONIC, &ts);
	return (long long)ts.tv_sec * 1000 + ts.tv_nsec / 1000000;
}

static const volatile uint32_t *map_ro(unsigned base)
{
	int fd = open("/dev/mem", O_RDONLY | O_SYNC);
	void *p;

	if (fd < 0)
		return NULL;
	p = mmap(NULL, 4096, PROT_READ, MAP_SHARED, fd, base);
	close(fd);
	return p == MAP_FAILED ? NULL : (const volatile uint32_t *)p;
}

static int parse_hex_bytes(const char *s, unsigned char *out, int max)
{
	int n = 0;

	while (*s && n < max) {
		unsigned v;
		while (*s == ' ')
			s++;
		if (!*s)
			break;
		if (sscanf(s, "%2x", &v) != 1)
			break;
		out[n++] = (unsigned char)v;
		s += 2;
	}
	return n;
}

static int parse_mcu_line(const char *line, unsigned char *cmd, unsigned char *payload, int *len)
{
	const char *c = strstr(line, "cmd=0x");
	const char *d = strstr(line, "data=");
	unsigned v;

	if (!c || !d)
		return 0;
	if (sscanf(c, "cmd=0x%x", &v) != 1)
		return 0;
	if (v == 0x10 || v == 0x11) {
		unsigned declared;
		if (sscanf(c, "cmd=0x%*x len=%u", &declared) != 1 || declared != 6)
			return 0;
	}
	*cmd = (unsigned char)v;
	*len = parse_hex_bytes(d + 5, payload, 6);
	return *len > 0;
}

/* Separate evidence channel. Linux media keys already use type IDs 2..4.
 * Never feed these additional factory candidates into the action queue. */
static unsigned extra_candidate(unsigned cmd, unsigned kind, unsigned raw)
{
	static const unsigned table[16] = {
		0x215, 0x224, 0x216, 0x20d, 0x26d, 0x20c, 0x218, 0x217,
		0x223, 0, 0x20d, 0x20c, 0x224, 0x237, 0x228, 0x202
	};

	if (kind == 2 && (cmd == 16 || cmd == 17))
		return table[raw & 15];
	return kind == 5 && cmd == 16 ? 0x22a : 0;
}

static const char *extra_name(unsigned kind, unsigned candidate)
{
	if (kind == 4)
		return "IR_UNASSIGNED";
	if (candidate == 0x215)
		return "PREVIOUS";
	if (candidate == 0x216)
		return "NEXT";
	if (candidate == 0x224)
		return "MUTE";
	if (candidate == 0x22a)
		return "POWER_CANDIDATE";
	if (candidate == 0x20c)
		return "VOL_UP";
	if (candidate == 0x20d)
		return "VOL_DOWN";
	return candidate ? "UNASSIGNED" : "NONE";
}

static void write_text(const char *path, const char *text)
{
	char tmp[160];
	FILE *fp;

	snprintf(tmp, sizeof tmp, "%s.tmp", path);
	fp = fopen(tmp, "w");
	if (!fp)
		return;
	fputs(text, fp);
	fclose(fp);
	rename(tmp, path);
}

static int host_forbidden(void)
{
	return access("/dev/ttyS2", F_OK) == 0 && getenv("ZCD_PANEL_HOST");
}

static int run_host_test(void)
{
	struct zcd_panel_event ev, fired;
	struct zcd_panel_hold hold;
	struct zcd_light_state lights;
	unsigned char payload[6] = { 0, 0, 0, 0, 0, 4 };
	int i, on = 0;

	if (host_forbidden())
		return 1;
	memset(&hold, 0, sizeof hold);
	zcd_light_init(&lights);
	if (!zcd_decode_panel(0x10, payload, 6, 100, &ev) || ev.host != 0x216)
		return 1;
	(void)zcd_hold_feed(&hold, &ev, 100, &fired);
	payload[5] = 4;
	if (!zcd_decode_panel(0x11, payload, 6, 220, &ev))
		return 1;
	if (!zcd_hold_feed(&hold, &ev, 220, &fired) || fired.edge != ZCD_EDGE_SHORT)
		return 1;
	if (zcd_factory_lights(32) != 1 || zcd_factory_lights(39) != 0)
		return 1;
	payload[5] = 0x14;
	if (!zcd_decode_panel(0x10, payload, 6, 100, &ev) || ev.host != 0x216)
		return 1;
	payload[0] = 1;
	payload[5] = 5;
	if (zcd_decode_panel(0x10, payload, 6, 100, &ev))
		return 1;
	payload[5] = 8;
	if (!zcd_decode_panel(0x10, payload, 6, 100, &ev) || ev.host != 0x20d || ev.type != 1)
		return 1;
	if (zcd_decode_panel(0x10, payload, 5, 100, &ev))
		return 1;
	for (i = 0; i < 8; i++)
		on = zcd_light_feed(&lights, 32);
	if (on != 1)
		return 1;
	for (i = 0; i < 3; i++)
		on = zcd_light_feed(&lights, 39);
	if (on != 1)
		return 1;
	if (extra_candidate(16, 2, 0xf0) != 0x215 || extra_candidate(16, 2, 0xf2) != 0x216 ||
	    extra_candidate(17, 2, 0xc0) != 0x215 || extra_candidate(16, 5, 0) != 0x22a ||
	    extra_candidate(17, 5, 0) || extra_candidate(16, 2, 9) || extra_candidate(16, 4, 0))
		return 1;
	if (strcmp(extra_name(2, 0x215), "PREVIOUS") || strcmp(extra_name(2, 0x216), "NEXT"))
		return 1;
	puts("panel-svc host-test ok");
	return 0;
}

int main(int argc, char **argv)
{
	const char *logdir = getenv("ZCD_LOGROOT");
	const char *event_path = "/tmp/zcd-ui-panel";
	const char *light_path = "/tmp/zcd-ui-lights";
	char mcu_path[192], line[256], status[192];
	FILE *mcu = NULL;
	long mcu_off = 0;
	int persist = 0, host = 0, i;
	int fds[8], nfds = 0;
	const volatile uint32_t *lradc = NULL;
	const volatile uint32_t *pio = NULL;
	struct zcd_panel_hold hold;
	struct zcd_light_state lights;
	int last_linux = 0, last_gpio = -1, idle_adc = -1;
	unsigned seq = 0;
	long long pressed[8][KEY_MAX+1]={{0}};
	int old_adc=-1,old_gpio=-1,observed=0;
	char evidence[220], trace[220];
	int previous_role = -2;

	for (i = 1; i < argc; i++) {
		if (!strcmp(argv[i], "--persist"))
			persist = 1;
		else if (!strcmp(argv[i], "--host-test") || !strcmp(argv[i], "--host"))
			host = 1;
		else if (!strcmp(argv[i], "--dir") && i + 1 < argc)
			logdir = argv[++i];
	}
	if (host)
		return run_host_test();
	if (!logdir)
		logdir = "/ram/ZCD7106-20261231-0108";
	signal(SIGTERM, on_quit);
	signal(SIGINT, on_quit);
	memset(&hold, 0, sizeof hold);
	zcd_light_init(&lights);
	snprintf(mcu_path, sizeof mcu_path, "%s/mcu-events.log", logdir);
	snprintf(trace, sizeof trace, "%s/panel-rx.log", logdir);
	snprintf(evidence, sizeof evidence, "%s/panel-samples.log", logdir);
	if (access("/sys/bus/platform/devices/1c23400.lradc/driver", F_OK) == 0)
		lradc = map_ro(0x01C23000);
	pio = map_ro(0x01C20000);
	{
		DIR *dir = opendir("/dev/input");
		struct dirent *ent;

		if (dir) {
			while ((ent = readdir(dir)) != NULL && nfds < 8) {
				char path[280];
				int fd;

				if (strncmp(ent->d_name, "event", 5))
					continue;
				if (strlen(ent->d_name) > 16)
					continue;
				snprintf(path, sizeof path, "/dev/input/%s", ent->d_name);
				fd = open(path, O_RDONLY | O_NONBLOCK);
				if (fd >= 0)
					fds[nfds++] = fd;
			}
			closedir(dir);
		}
	}
	do {
		long long now = mono_ms();
		struct zcd_panel_event ev, fired;
		int adc = -1;

		if (pio) last_gpio=(int)pio[0x8A0 / 4];
		if (lradc) {
			adc=(int)(lradc[0x40C / 4]&63);
			if (idle_adc<0) idle_adc=adc;
			zcd_light_feed(&lights,adc);
		}
		last_linux=0;
		for (i=0;i<nfds;i++) {
			struct input_event ie;
			while (read(fds[i],&ie,sizeof ie)==sizeof ie) {
				/* Ignore touch, encoder rotation, auto-repeat and non-key events. */
				if (ie.type!=EV_KEY || !ie.code || ie.code>KEY_MAX ||
				    (ie.code>=BTN_MISC && ie.code<=BTN_GEAR_UP) || ie.value==2) continue;
				switch (ie.code) {
				case KEY_NEXTSONG: case KEY_PREVIOUSSONG: case KEY_NEXT: case KEY_PREVIOUS:
				case KEY_MUTE: case KEY_PLAYPAUSE: case KEY_POWER: case KEY_HOME:
				case KEY_MODE: case KEY_MENU: case KEY_SELECT: case KEY_OK:
				case KEY_FORWARD: case KEY_BACK: case KEY_REWIND: case KEY_FASTFORWARD:
					break;
				default: continue;
				}
				last_linux=ie.code;
				long long *start=&pressed[i][ie.code];
				if (ie.value==1) { if (!*start) *start=now; continue; }
				if (ie.value!=0 || !*start) continue;
				long long held=now-*start;
				*start=0;
				if (held<20 || held>10000) continue;
				FILE *fp=fopen(event_path,"a");
				if (fp) {
					fprintf(fp,"%u %lld key %u %u %x %s held=%lld linux=%d gpio=%d adc=%d idle=%d\n",
						++seq,now,2+(ie.code>>8),ie.code&255,ie.code,
						held>=ZCD_PANEL_HOLD_MS?"hold":"short",held,ie.code,last_gpio,adc,idle_adc);
					fclose(fp);
				}
			}
		}
		/* Only keep bounded raw evidence during explicit learning. */
		if (observed<2048 && (adc!=old_adc || last_gpio!=old_gpio || last_linux) &&
		    !access("/tmp/zcd-ui-learning",F_OK)) {
			FILE *fp=fopen(evidence,"a");
			if (fp) {
				fprintf(fp,"%lld adc=%d pe=%x key=%d\n",now,adc,last_gpio,last_linux);
				fclose(fp);
				observed++;
			}
			old_adc=adc;old_gpio=last_gpio;
		}
		{
			int role = 0;
			FILE *flag = access("/tmp/zcd-ui-learning", F_OK) ? NULL :
				fopen("/tmp/zcd-ui-learning", "r");

			if (flag) {
				if (fscanf(flag, "%d", &role) != 1)
					role = -1;
				fclose(flag);
			}
			if (previous_role != role) {
				FILE *f = fopen(trace, "a");
				if (f) {
					if (!fseek(f, 0, SEEK_END) && ftell(f) < 32768)
						fprintf(f, "at=%lld learn=%d mcu_log=%d\n",
							now, role, !access(mcu_path, R_OK));
					fclose(f);
				}
				previous_role = role;
			}
		}
		struct stat current,opened;
		if (mcu && !stat(mcu_path,&current) && !fstat(fileno(mcu),&opened) &&
		    (current.st_ino!=opened.st_ino || current.st_size<mcu_off)) {
			fclose(mcu);mcu=NULL;mcu_off=0;
			memset(&hold,0,sizeof hold);
		}
		if (!mcu) mcu=fopen(mcu_path,"r");
		if (mcu) {
			if (fseek(mcu, mcu_off, SEEK_SET) == 0) {
				while (fgets(line, sizeof line, mcu)) {
					unsigned char cmd, payload[6];
					int len = 0;

					mcu_off = ftell(mcu);
					long long received=0;
					if (sscanf(line,"EV %*d t=%lld",&received)!=1 ||
					    received>now+20 || now-received>500) continue;
					if (!parse_mcu_line(line, &cmd, payload, &len))
						continue;
					if ((cmd == 16 || cmd == 17) && len == 6) {
						FILE *f = fopen(trace, "a");
						if (f) {
							unsigned kind = payload[0], raw = payload[5];
							unsigned candidate = kind < 2 ?
								zcd_factory_host(kind, raw) :
								extra_candidate(cmd, kind, raw);
							int role = previous_role < 0 ? 0 : previous_role;

							if (!fseek(f, 0, SEEK_END) && ftell(f) < 32768) {
								if (kind == 4)
									fprintf(f,
										"at=%lld learn=%d rx=%02X type=%u raw=%02X addr=%02X%02X candidate=%03X name=%s\n",
										received, role, cmd, kind, raw,
										payload[1], payload[2], candidate,
										extra_name(kind, candidate));
								else
									fprintf(f,
										"at=%lld learn=%d rx=%02X type=%u raw=%02X candidate=%03X name=%s\n",
										received, role, cmd, kind, raw, candidate,
										extra_name(kind, candidate));
							}
							fclose(f);
						}
					}
					if (cmd == 0x1c) {
						/* Unclassified factory numeric fields. Keep the raw payload. */
						unsigned char raw[16];
						char hex[2 * sizeof raw + 1];
						int rawn = parse_hex_bytes(strstr(line, "data=") + 5, raw, sizeof raw);
						FILE *fp = fopen(event_path, "a");

						for (int b = 0; b < rawn; b++)
							snprintf(hex + 2 * b, 3, "%02X", raw[b]);
						hex[2 * rawn] = 0;
						if (fp) {
							fprintf(fp, "%u %lld 1c 0 0 0 observed linux=%d gpio=%d adc=%d raw=%s\n",
								++seq, now, last_linux, last_gpio, adc, hex);
							fclose(fp);
						}
						continue;
					}
					if (!zcd_decode_panel(cmd, payload, len, received, &ev))
						continue;
					{
						FILE *fp = fopen(event_path, "a");
						if (fp) {
							fprintf(fp,
								"%u %lld %02x %u %u %03x %s linux=%d gpio=%d adc=%d idle=%d\n",
								++seq, now, ev.cmd, ev.type, ev.index, ev.host,
								ev.edge == ZCD_EDGE_DOWN ? "down" : "up",
								last_linux, last_gpio, adc, idle_adc);
							fclose(fp);
						}
					}
					if (zcd_hold_feed(&hold, &ev, received, &fired)) {
						FILE *fp = fopen(event_path, "a");
						if (fp) {
							fprintf(fp, "%u %lld act %u %u %03x %s held=%lld\n",
								++seq, now, fired.type, fired.index, fired.host,
								fired.edge == ZCD_EDGE_HOLD ? "hold" : "short",
								fired.held_ms);
							fclose(fp);
						}
					}
				}
			}
		}
		if (zcd_hold_feed(&hold, NULL, now, &fired)) {
			FILE *fp = fopen(event_path, "a");
			if (fp) {
				fprintf(fp, "%u %lld act %u %u %03x hold held=%lld\n",
					++seq, now, fired.type, fired.index, fired.host, fired.held_ms);
				fclose(fp);
			}
		}
		snprintf(status, sizeof status,
			 "adc=%d raw=%d stable=%d available=%d mcu=%d idle=%d at=%lld\n",
			 lights.adc, lights.raw, lights.stable, lights.available,
			 mcu != NULL, idle_adc, now);
		write_text(light_path, status);
		if (!persist)
			break;
		usleep(20000);
	} while (!g_quit);
	if (mcu)
		fclose(mcu);
	for (i = 0; i < nfds; i++)
		close(fds[i]);
	return 0;
}

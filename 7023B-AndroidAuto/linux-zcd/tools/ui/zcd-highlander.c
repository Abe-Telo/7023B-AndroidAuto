/* 0107 Highlander production interface for the 800x480 ZCD7106 panel.
 * Native framebuffer UI. The MCU service remains the exclusive UART owner.
 * Host and fixture modes never open UART, I2C, SPI or the SD card.
 * Fixture screenshots are labeled and are not live hardware state.
 */
#define _GNU_SOURCE
#define _DEFAULT_SOURCE
#include "../projection/aa-session.h"
#include "zcd_draw.h"
#include "zcd_panel.h"
#include "zcd_touchq.h"

#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <sys/file.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>
#include <math.h>

#define BUILD_ID "ZCD7106-20270101-0109"
#define FOOT_Y 416
#define HEAD_H 48
#define MAX_HIT 48
#define PREF_MAX 2048
#define FAT_NCODES 10
#define FAT_RATE 48000
#define FAT_FRAMES 384000
#define FAT_LISTEN_MS 8000
#define FAT_SETTLE_US 300000

enum page {
	PG_HOME, PG_PHONE, PG_AA, PG_MEDIA, PG_SETTINGS,
	PG_FM, PG_BT, PG_USB, PG_SD, PG_AUX, PG_AV,
	PG_SOUND, PG_EQ, PG_BAL, PG_CONN, PG_DISPLAY, PG_CLOCK,
	PG_CAM, PG_VEH, PG_CALLS, PG_DIAG, PG_SYS,
	PG_CONTACTS, PG_RECENTS, PG_INCOMING, PG_ACTIVE,
	PG_TOUCHCAL, PG_PANEL, PG_CONTROLS, PG_MAP, PG_LEARN,
	PG_DAYNIGHT, PG_HEADCAL, PG_PANELDIAG, PG_POWER, PG_FATEST, PG_WIFI, PG_PASS
};

struct hit {
	int x0, y0, x1, y1;
	char id[24];
};

struct prefs {
	int volume, call_vol, mute, bass, treble, balance, fade;
	int loudness, eq, brightness, night, hour24, show_date;
	int accent, home_layout, toyota_logo, guidelines;
	int freq, presets[4];
	int clock_manual, man_year, man_month, man_day, man_hour, man_minute, man_second;
	int day_bri, night_bri, daynight, knob_mode, mode_short;
	int lights_cal, lights_auto, touch_sound;
	char source[16];
};

struct hw {
	int live;
	int fixture;
	int bt, call, call_mode, bt_gen;
	long long bt_until;
	int year, month, day, hour, minute, second;
	int have_clock, clock_kind;
	int freq, rssi, stereo, have_fm;
	int usb, sdcard;
	int muted;
	int bt_dur, bt_pos;
	char title[64], artist[64], album[64], caller[64], number[32];
	char bt_name[32];
};

static struct zcd_canvas g_cv;
static struct hit g_hits[MAX_HIT];
static int g_nhit;
static enum page g_page = PG_HOME;
static enum page g_hist[16];
static int g_nhist;
static struct prefs g_pref;
static struct hw g_hw;
static char g_digits[20];
static int g_keypad;
#include "wifi_probe.h"
static struct wifi_probe wifi;
static int g_host;
static char g_dtmf;
static time_t g_call_started;
static const char *g_ppm;
static const char *g_art;
static int g_art_ok;
static char g_art_src[80];
static int g_art_logged;
static long long g_man_origin;
static int g_press_x = -1, g_press_y = -1, g_pressing;
static char g_press_id[24];
static long long g_press_ms;
static int g_dragged;
static int g_touch_holdout;
static int g_finger_down;
static struct aa_session g_aa;
static long long g_aa_timeout;
static const char *g_aa_note = "Not checked";
static long long g_aa_verified, g_aa_started;
static int g_aa_expired, aa_auto, aa_attempted, aa_queued, aa_wifi_wait;
static long long aa_request;
static unsigned aa_available(void)
{
    FILE *mem=fopen("/proc/meminfo","r");
    char line[128];
    unsigned available=0;
    if (mem) {
        while (fgets(line,sizeof line,mem))
            if (sscanf(line,"MemAvailable: %u",&available)==1) break;
        fclose(mem);
    }
    return available;
}
static int aa_can_warm(long long elapsed,unsigned kb,int busy)
{
    return elapsed>=5000 && !busy && kb>=24000;
}
/* Markers are scheduling hints. A leftover file after a crash is not a lock. */
static int marker_pid_alive(const char *path)
{
	FILE *f=fopen(path,"r");
	int pid=0;
	if (!f) return 0;
	if (fscanf(f,"%d",&pid)!=1) { fclose(f); return 0; }
	fclose(f);
	return pid>1 && kill((pid_t)pid,0)==0;
}
static int wifi_staging_busy(void)
{
	if (access("/tmp/zcd-net/staging",F_OK)) return 0;
	if (marker_pid_alive("/tmp/zcd-net/pid")) return 1;
	unlink("/tmp/zcd-net/staging");
	return 0;
}
static int aa_busy_live(void)
{
	if (access("/tmp/zcd-aa-busy",F_OK)) return 0;
	if (!access("/tmp/zcd-aa-session",F_OK)) return 1;
	unlink("/tmp/zcd-aa-busy");
	return 0;
}
static int aa_wifi_staging(void)
{
	return wifi_staging_busy();
}
static void aa_clear_wifi_wait(void)
{
	if (!aa_wifi_wait)
		return;
	aa_wifi_wait = 0;
	if (!g_aa.pid)
		g_aa_note = "Cancelled";
}
static void aa_mark(long long now,const char *stage,long long start)
{
    struct stat st;
    if (!stat("/tmp/zcd-aa-times",&st) && st.st_size>=32768) return;
    FILE *f=fopen("/tmp/zcd-aa-times","a");
    if (!f) return;
    fprintf(f,"uptime_ms=%lld stage=%s elapsed_ms=%lld available_kb=%u\n",
            now,stage,start ? now-start : 0,aa_available());
    fclose(f);
}
static char g_aa_health[88]="Not sampled";
static char g_aa_devices[72]="Not sampled", g_aa_progress[64];

static void aa_set_progress(long long now, long long started)
{
    FILE *f=fopen("/tmp/zcd-aa-times","r");
    char line[160], last[48]="mounted";
    const char *label="Checking runtime";
    if (f) {
        while (fgets(line,sizeof line,f)) {
            char *p=strstr(line,"stage=");
            if (!p) continue;
            p+=6;
            snprintf(last,sizeof last,"%s",p);
            last[strcspn(last,"\r\n")]=0;
        }
        fclose(f);
    }
    if (!strcmp(last,"mounted")) label="Mounting runtime";
    else if (!strcmp(last,"cached")) label="Using saved verification";
    else if (!strcmp(last,"verified")) label="Linking libraries";
    else if (!strcmp(last,"linked")) label="Checking LEHU config";
    else if (!strcmp(last,"configured")) label="Finishing check";
    snprintf(g_aa_progress,sizeof g_aa_progress,"%s %lld s",label,(now-started)/1000);
}

static void aa_devices(void)
{
    unsigned available=aa_available();
    snprintf(g_aa_health,sizeof g_aa_health,"DRM %s / touch %s / %u MiB free",
        access("/dev/dri/card0",F_OK)?"-":"yes",access("/dev/input/event1",F_OK)?"-":"yes",
        available/1024);
    DIR *d=opendir("/sys/bus/usb/devices");
    struct dirent *de;
    int roots=0, peripherals=0, accessory=0;
    if (!d) { strcpy(g_aa_devices,"USB bus unavailable"); return; }
    while ((de=readdir(d))) {
        unsigned vid,pid;
        char path[320];
        if (!strncmp(de->d_name,"usb",3)) { roots++; continue; }
        if (!strchr(de->d_name,'-') || strchr(de->d_name,':')) continue;
        snprintf(path,sizeof path,"/sys/bus/usb/devices/%s/idVendor",de->d_name);
        FILE *f=fopen(path,"r");
        if (!f) continue;
        int ok=fscanf(f,"%x",&vid)==1;
        fclose(f);
        if (!ok) continue;
        snprintf(path,sizeof path,"/sys/bus/usb/devices/%s/idProduct",de->d_name);
        f=fopen(path,"r");
        if (!f) continue;
        ok=fscanf(f,"%x",&pid)==1;
        fclose(f);
        if (!ok) continue;
        if (vid==0x18d1 && (pid==0x2d00 || pid==0x2d01 || pid==0x2d04 || pid==0x2d05)) accessory=1;
        peripherals++;
    }
    closedir(d);
    snprintf(g_aa_devices,sizeof g_aa_devices,"Hosts %d / devices %d / AOA %s",roots,peripherals,accessory?"yes":"no");
}
static int g_fat_code;
static int g_fat_owned;
static int g_fat_prepared;
static int g_fat_listen;
static int g_fat_vol, g_fat_mute, g_fat_eq, g_fat_bass, g_fat_treble, g_fat_loud;
static char g_fat_source[16];
static char g_fat_note[96];
static char g_fat_pending[24];
static long long g_fat_start_ms;
static int g_gain_fault;
static int g_gain_vol, g_gain_mute;
static char g_gain_source[16];
static long long g_gain_retry_ms;
static pid_t g_fat_pid;
static pid_t g_touch_pid;
static unsigned g_fat_seq;
static struct fat_attempt {
	unsigned id;
	int code, strong, dvol, hpvol, mixer, aux_vol;
	char route[16];
	int started, playing, completed, interrupted, failed, skipped, classified;
	int accepted, drain_ok, exit_status, xruns, elapsed_ms;
} g_fat_att;
static char g_prev_source[16];
#ifdef ZCD_BUILTIN_ART
#include "home_art.inc"
#endif
static const char *g_logdir = "/ram/" BUILD_ID;
static const char *g_prefpath = "/var/log/zcd-ui/prefs.conf";
static const char *g_volfile = "/tmp/zcd-ui-vol";
static int g_fm_open;
static int g_in_call;
static int g_call_route;
static enum page g_pre_call = PG_HOME;
static char g_pre_source[16];
static int g_pre_vol;
static int g_pre_mute;
static int g_pre_media;
static int g_knob_seen;
static int g_knob_have;
static char g_bt_ask[4];
static int g_pe11_claimed;
static unsigned g_pe11_mux = 7, g_pe11_pull;
static int g_pe11_level = -1;
static int g_pe11_raw = -1;
static int g_pe11_seq;
static int g_pe11_applied = -1;
static int g_reverse;
static enum page g_pre_rev = PG_HOME;
static pid_t g_cam_pid;
static unsigned COL_BG, COL_PANEL, COL_BTN, COL_LINE, COL_TEXT, COL_MUTED, COL_ACCENT, COL_OK, COL_BAD;

static const char *EQ_NAME[] = { "User", "Classic", "Rock", "Pop" };
static int g_hw_err;
static int preset_pick, saved_source, backlight_ok;
static int g_cal_step;
static int g_cal_raw[8];
static int g_tap_raw_x, g_tap_raw_y;
static unsigned g_mcu_seq = 1;
static char g_mcu_last[48];
static struct zcd_panel_map g_maps[ZCD_PANEL_MAP_N];
static int g_nmap;
static struct zcd_light_state g_lights;
static struct zcd_cal g_cal;
static int g_learn_role, g_learn_n, g_learn_index, g_learn_ok;
static int g_candidate_type;
static long long g_learn_start, g_last_learn;
static int g_learn_type, g_learn_linux, g_learn_gpio, g_learn_adc, g_learn_idle;
static int g_learn_dur, g_learn_repeats;
static unsigned g_learn_host;
static long g_panel_off;
static int g_sel = 6, g_panel_seq, g_head_on, g_mcu_seen;
static const char *g_mappath = "/var/log/zcd-ui/panel.map";
static char g_learn_note[160];

static int mcu_send(const char *stage, const char *cmd, const char *consent);
static int clock_valid(int year, int month, int day, int hour, int minute, int second);
static int apply_speakers(void);
static int apply_volume(void);
static int apply_tone(void);
static int apply_loudness(const char *source);
static int camera_session(const char *dir);
static int action(const char *id, int x);
static int set_backlight(const char *root, int percent);
static int media_present(int usb);
static int stop_playback(void);
static int remount_media(int which);
static int gain_fault_blocks_unmute(void);
static void gain_fault_hold(void);
static void gain_fault_begin(void);
static int change_playback_volume(int *slot, int vol);
static int fat_try_gain_recover(void);
static const int eq_levels[4][2] = { {0, 0}, {3, 1}, {4, 6}, {0, 4} };

static unsigned accent_rgb(void)
{
	if (g_pref.accent == 1)
		return zcd_rgb(255, 191, 85, g_cv.bpp);
	if (g_pref.accent == 2)
		return zcd_rgb(102, 246, 174, g_cv.bpp);
	return zcd_rgb(53, 236, 245, g_cv.bpp);
}

static int weekday(int y, int m, int d)
{
	static const int t[] = { 0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4 };

	if (m < 1 || m > 12 || d < 1)
		return 1;
	if (m < 3)
		y--;
	return (y + y / 4 - y / 100 + y / 400 + t[m - 1] + d) % 7;
}

static int effective_night(void)
{
	if (g_pref.daynight) return g_pref.daynight == 2;
	if (g_lights.available &&
	    g_lights.stable != ZCD_LIGHT_INVALID)
		return g_lights.stable == ZCD_LIGHT_ON;
	return g_pref.night;
}

static int active_brightness(void)
{
	return effective_night() ? g_pref.night_bri : g_pref.day_bri;
}

static void colors(void)
{
	int night = effective_night();
	int dim = night ? 180 : 255;
	int bri = active_brightness();

	if (bri < 40)
		bri = 40;
	if (bri > 100)
		bri = 100;
	COL_BG = zcd_rgb(5 * bri / 100, 7 * bri / 100, 9 * bri / 100, g_cv.bpp);
	COL_PANEL = zcd_rgb(14 * dim / 255, 16 * dim / 255, 18 * dim / 255, g_cv.bpp);
	COL_BTN = zcd_rgb(22, 26, 32, g_cv.bpp);
	COL_LINE = zcd_rgb(82, 91, 100, g_cv.bpp);
	COL_TEXT = zcd_rgb(255, 255, 255, g_cv.bpp);
	COL_MUTED = zcd_rgb(198, 210, 223, g_cv.bpp);
	COL_ACCENT = accent_rgb();
	COL_OK = zcd_rgb(8, 121, 78, g_cv.bpp);
	COL_BAD = zcd_rgb(173, 44, 64, g_cv.bpp);
}

static void add_hit(int x0, int y0, int x1, int y1, const char *id)
{
	if (g_nhit >= MAX_HIT)
		return;
	g_hits[g_nhit].x0 = x0;
	g_hits[g_nhit].y0 = y0;
	g_hits[g_nhit].x1 = x1;
	g_hits[g_nhit].y1 = y1;
	snprintf(g_hits[g_nhit].id, sizeof g_hits[g_nhit].id, "%s", id);
	g_nhit++;
}

static void go(enum page p)
{
	if (g_nhist < 16)
		g_hist[g_nhist++] = g_page;
	g_page = p;
}

static void back(void)
{
	aa_clear_wifi_wait();
	g_page = g_nhist ? g_hist[--g_nhist] : PG_HOME;
}

static void home(void)
{
	aa_clear_wifi_wait();
	g_page = PG_HOME;
	g_nhist = 0;
}

static int read_kv(const char *path, const char *key, char *out, int n)
{
	FILE *fp = fopen(path, "r");
	char line[160];
	size_t k = strlen(key);

	out[0] = 0;
	if (!fp)
		return 0;
	while (fgets(line, sizeof line, fp)) {
		if (!strncmp(line, key, k) && line[k] == '=') {
			snprintf(out, (size_t)n, "%s", line + k + 1);
			out[strcspn(out, "\r\n")] = 0;
			fclose(fp);
			return 1;
		}
	}
	fclose(fp);
	return 0;
}

static int kv_int(const char *path, const char *key, int fallback)
{
	char v[32];

	return read_kv(path, key, v, sizeof v) ? atoi(v) : fallback;
}

static long long kv_ll(const char *path, const char *key, long long fallback)
{
	char v[32];

	return read_kv(path, key, v, sizeof v) ? atoll(v) : fallback;
}

static long long mono_ms(void)
{
	struct timespec ts;

	clock_gettime(CLOCK_MONOTONIC, &ts);
	return (long long)ts.tv_sec * 1000 + ts.tv_nsec / 1000000;
}

static void pref_defaults(void)
{
	memset(&g_pref, 0, sizeof g_pref);
	g_pref.volume = 20;
	g_pref.call_vol = 15;
	g_pref.balance = 15;
	g_pref.fade = 15;
	g_pref.brightness = 90;
	g_pref.day_bri = 100;
	g_pref.night_bri = 80;
	g_pref.daynight = 0;
	g_pref.lights_auto = 1;
	g_pref.touch_sound = 0;
	g_pref.hour24 = 0;
	g_pref.show_date = 1;
	g_pref.toyota_logo = 1;
	g_pref.freq = 10670;
	g_pref.presets[0] = 8810;
	g_pref.presets[1] = 9450;
	g_pref.presets[2] = 10110;
	g_pref.presets[3] = 10670;
	g_pref.clock_manual = 0;
	g_pref.man_year = 2026;
	g_pref.man_month = 12;
	g_pref.man_day = 28;
	g_pref.man_hour = 12;
	g_pref.man_minute = 0;
	g_pref.man_second = 0;
	snprintf(g_pref.source, sizeof g_pref.source, "FM Radio");
}

static void pref_load(void)
{
	FILE *fp = fopen(g_prefpath, "r");
	char line[80];

	pref_defaults();
	if (!fp)
		return;
	while (fgets(line, sizeof line, fp)) {
		char *eq = strchr(line, '=');
		if (!eq)
			continue;
		*eq = 0;
		eq[1 + strcspn(eq + 1, "\r\n")] = 0;
		if (!strcmp(line, "volume"))
			g_pref.volume = atoi(eq + 1);
		else if (!strcmp(line, "call_vol"))
			g_pref.call_vol = atoi(eq + 1);
		else if (!strcmp(line, "mute"))
			g_pref.mute = atoi(eq + 1);
		else if (!strcmp(line, "bass"))
			g_pref.bass = atoi(eq + 1);
		else if (!strcmp(line, "treble"))
			g_pref.treble = atoi(eq + 1);
		else if (!strcmp(line, "balance"))
			g_pref.balance = atoi(eq + 1);
		else if (!strcmp(line, "fade"))
			g_pref.fade = atoi(eq + 1);
		else if (!strcmp(line, "loudness"))
			g_pref.loudness = atoi(eq + 1);
		else if (!strcmp(line, "eq"))
			g_pref.eq = atoi(eq + 1);
		else if (!strcmp(line, "brightness"))
			g_pref.brightness = atoi(eq + 1);
		else if (!strcmp(line, "night"))
			g_pref.night = atoi(eq + 1);
		else if (!strcmp(line, "day_bri"))
			g_pref.day_bri = atoi(eq + 1);
		else if (!strcmp(line, "night_bri"))
			g_pref.night_bri = atoi(eq + 1);
		else if (!strcmp(line, "daynight"))
			g_pref.daynight = atoi(eq + 1);
		else if (!strcmp(line, "knob_mode"))
			g_pref.knob_mode = atoi(eq + 1);
		else if (!strcmp(line, "mode_short"))
			g_pref.mode_short = atoi(eq + 1);
		else if (!strcmp(line, "lights_cal"))
			g_pref.lights_cal = atoi(eq + 1);
		else if (!strcmp(line, "lights_auto"))
			g_pref.lights_auto = atoi(eq + 1);
		else if (!strcmp(line, "touch_sound"))
			g_pref.touch_sound = atoi(eq + 1);
		else if (!strcmp(line, "hour24"))
			g_pref.hour24 = atoi(eq + 1);
		else if (!strcmp(line, "show_date"))
			g_pref.show_date = atoi(eq + 1);
		else if (!strcmp(line, "accent"))
			g_pref.accent = atoi(eq + 1);
		else if (!strcmp(line, "freq"))
			g_pref.freq = atoi(eq + 1);
		else if (!strcmp(line, "source") &&
			 (!strcmp(eq + 1, "Bluetooth") || !strcmp(eq + 1, "FM Radio") ||
			  !strcmp(eq + 1, "AUX") || !strcmp(eq + 1, "USB") ||
			  !strcmp(eq + 1, "SD Card"))) {
			snprintf(g_pref.source, sizeof g_pref.source, "%s", eq + 1);
			saved_source = 1;
		} else if (!strcmp(line, "logo") || !strcmp(line, "toyota_logo"))
			g_pref.toyota_logo = !!atoi(eq + 1);
		else if (!strcmp(line, "p0"))
			g_pref.presets[0] = atoi(eq + 1);
		else if (!strcmp(line, "p1"))
			g_pref.presets[1] = atoi(eq + 1);
		else if (!strcmp(line, "p2"))
			g_pref.presets[2] = atoi(eq + 1);
		else if (!strcmp(line, "p3"))
			g_pref.presets[3] = atoi(eq + 1);
		else if (!strcmp(line, "clock_manual"))
			g_pref.clock_manual = atoi(eq + 1);
		else if (!strcmp(line, "man_year"))
			g_pref.man_year = atoi(eq + 1);
		else if (!strcmp(line, "man_month"))
			g_pref.man_month = atoi(eq + 1);
		else if (!strcmp(line, "man_day"))
			g_pref.man_day = atoi(eq + 1);
		else if (!strcmp(line, "man_hour"))
			g_pref.man_hour = atoi(eq + 1);
		else if (!strcmp(line, "man_minute"))
			g_pref.man_minute = atoi(eq + 1);
		else if (!strcmp(line, "man_second"))
			g_pref.man_second = atoi(eq + 1);
	}
	fclose(fp);
	if (g_pref.volume < 0)
		g_pref.volume = 0;
	if (g_pref.volume > 39)
		g_pref.volume = 39;
	/* R3 could persist a nearly black screen. Preserve unrelated settings. */
	if (g_pref.day_bri < 70 || g_pref.night_bri < 70 ||
	    g_pref.daynight < 0 || g_pref.daynight > 2) {
		g_pref.daynight = 0;
		g_pref.day_bri = 100;
		g_pref.night_bri = 80;
		fprintf(stderr, "UI recovered unsafe brightness: automatic 100/80\n");
	}
	if (g_pref.day_bri > 80) g_pref.day_bri = 100;
	else if (g_pref.day_bri > 70) g_pref.day_bri = 80;
	if (g_pref.night_bri > 80) g_pref.night_bri = 100;
	else if (g_pref.night_bri > 70) g_pref.night_bri = 80;
	g_pref.brightness = active_brightness();
	/* Automatic mode on older builds could be blocked by an unset calibration flag. */
	g_pref.lights_auto = g_pref.daynight == 0;
	if (g_pref.man_second < 0 || g_pref.man_second > 59)
		g_pref.man_second = 0;
	if (g_pref.touch_sound < 0 || g_pref.touch_sound > 3)
		g_pref.touch_sound = 0;
	g_man_origin = mono_ms();
}

static int pref_flush(void)
{
	char tmp[160], dir[128];
	FILE *fp;
	char *slash;

	snprintf(dir, sizeof dir, "%s", g_prefpath);
	slash = strrchr(dir, '/');
	if (slash) {
		*slash = 0;
		mkdir(dir, 0755);
	}
	snprintf(tmp, sizeof tmp, "%s.tmp", g_prefpath);
	fp = fopen(tmp, "w");
	if (!fp)
		return -1;
	fprintf(fp, "volume=%d\ncall_vol=%d\nmute=%d\nbass=%d\ntreble=%d\n"
		"balance=%d\nfade=%d\nloudness=%d\neq=%d\nbrightness=%d\n"
		"night=%d\nhour24=%d\nshow_date=%d\naccent=%d\nfreq=%d\nsource=%s\n"
		"p0=%d\np1=%d\np2=%d\np3=%d\nclock_manual=%d\n"
		"man_year=%d\nman_month=%d\nman_day=%d\nman_hour=%d\nman_minute=%d\nman_second=%d\n"
		"logo=%d\nday_bri=%d\nnight_bri=%d\ndaynight=%d\nknob_mode=%d\n"
		"mode_short=%d\nlights_cal=%d\nlights_auto=%d\ntouch_sound=%d\n",
		g_pref.volume, g_pref.call_vol, g_pref.mute, g_pref.bass, g_pref.treble,
		g_pref.balance, g_pref.fade, g_pref.loudness, g_pref.eq, g_pref.brightness,
		g_pref.night, g_pref.hour24, g_pref.show_date, g_pref.accent, g_pref.freq,
		g_pref.source, g_pref.presets[0], g_pref.presets[1], g_pref.presets[2],
		g_pref.presets[3], g_pref.clock_manual, g_pref.man_year, g_pref.man_month,
		g_pref.man_day, g_pref.man_hour, g_pref.man_minute, g_pref.man_second, g_pref.toyota_logo,
		g_pref.day_bri, g_pref.night_bri, g_pref.daynight, g_pref.knob_mode,
		g_pref.mode_short, g_pref.lights_cal, g_pref.lights_auto,
		g_pref.touch_sound);
	int failed = ferror(fp) || fflush(fp) || fsync(fileno(fp));
	if (fclose(fp) || failed || rename(tmp, g_prefpath)) {
		unlink(tmp);
		return -1;
	}
	return 0;
}

/* Keep disk sync off the input path. The host test harness exits after one action. */
static long long save_due;
static void pref_save(void)
{
	if (g_host)
		(void)pref_flush();
	else
		save_due = mono_ms() + 600;
}

static int days_in_month(int year, int month)
{
	static const int d[] = { 0, 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 };
	int n;

	if (month < 1 || month > 12)
		return 0;
	n = d[month];
	if (month == 2 && ((year % 4 == 0 && year % 100 != 0) || year % 400 == 0))
		n = 29;
	return n;
}

static int clock_valid(int year, int month, int day, int hour, int minute, int second)
{
	/* 0105R2 MCU 0x12 frames decoded as 2020-01-07, matching 0106 TUE, JAN 7. */
	if (year < 2024 || year > 2030)
		return 0;
	if (month < 1 || month > 12 || day < 1 || day > days_in_month(year, month))
		return 0;
	if (hour < 0 || hour > 23 || minute < 0 || minute > 59 || second < 0 || second > 59)
		return 0;
	return 1;
}

static void add_seconds(int *year, int *month, int *day, int *hour, int *minute, int *second, int add)
{
	int dim;

	*second += add;
	while (*second >= 60) {
		*second -= 60;
		(*minute)++;
	}
	while (*minute >= 60) {
		*minute -= 60;
		(*hour)++;
	}
	while (*hour >= 24) {
		*hour -= 24;
		(*day)++;
	}
	dim = days_in_month(*year, *month);
	while (*day > dim) {
		*day -= dim;
		(*month)++;
		if (*month > 12) {
			*month = 1;
			(*year)++;
		}
		dim = days_in_month(*year, *month);
	}
}

static void man_now(int *year, int *month, int *day, int *hour, int *minute, int *second)
{
	long long elapsed;

	*year = g_pref.man_year;
	*month = g_pref.man_month;
	*day = g_pref.man_day;
	*hour = g_pref.man_hour;
	*minute = g_pref.man_minute;
	*second = g_pref.man_second;
	if (!g_man_origin)
		g_man_origin = mono_ms();
	elapsed = (mono_ms() - g_man_origin) / 1000;
	if (elapsed > 0)
		add_seconds(year, month, day, hour, minute, second, (int)elapsed);
}

static void man_stamp(void)
{
	int year, month, day, hour, minute, second;

	man_now(&year, &month, &day, &hour, &minute, &second);
	g_pref.man_year = year;
	g_pref.man_month = month;
	g_pref.man_day = day;
	g_pref.man_hour = hour;
	g_pref.man_minute = minute;
	g_pref.man_second = second;
	g_man_origin = mono_ms();
}

#include "local_clock.h"

static void hw_fixture(const char *name)
{
	memset(&g_hw, 0, sizeof g_hw);
	g_hw.fixture = 1;
	snprintf(g_hw.bt_name, sizeof g_hw.bt_name, "CAR-KIT");
	g_hw.freq = 10670;
	g_hw.have_fm = 1;
	g_hw.stereo = 1;
	g_hw.rssi = 0;
	g_hw.year = 2026;
	g_hw.month = 12;
	g_hw.day = 28;
	g_hw.hour = 20;
	g_hw.minute = 40;
	g_hw.have_clock = 1;
	if (!strcmp(name, "incoming") || !strcmp(name, "active") || !strcmp(name, "bt") ||
	    !strcmp(name, "phone")) {
		g_hw.bt = 3;
	}
	if (!strcmp(name, "incoming")) {
		g_hw.call = 1;
		g_hw.call_mode = 2;
		g_hw.number[0] = 0;
		snprintf(g_hw.caller, sizeof g_hw.caller, "Incoming call");
	}
	if (!strcmp(name, "active")) {
		g_hw.call = 1;
		g_hw.call_mode = 4;
		g_call_started = time(NULL);
		g_hw.number[0] = 0;
		snprintf(g_hw.caller, sizeof g_hw.caller, "Active call");
	}
	if (!strcmp(name, "bt")) {
		snprintf(g_hw.title, sizeof g_hw.title, "Night Drive");
		snprintf(g_hw.artist, sizeof g_hw.artist, "Highlander Fixture");
		snprintf(g_hw.album, sizeof g_hw.album, "Offline Session");
		g_hw.bt_dur = 210;
		g_hw.bt_pos = 42;
	}
	if (!strcmp(name, "nightlights")) {
		g_pref.daynight = 2;
		g_pref.night = 1;
		g_pref.lights_cal = 1;
		g_lights.stable = ZCD_LIGHT_ON;
		g_lights.available = 1;
		g_head_on = 1;
	}
}

static void hw_refresh(void)
{
	char path[160], meta[160], v[64];
	time_t now;
	struct tm *tm;

	if (g_hw.fixture)
		return;
	memset(&g_hw, 0, sizeof g_hw);
	snprintf(g_hw.bt_name, sizeof g_hw.bt_name, "CAR-KIT");
	g_hw.freq = g_pref.freq;
	snprintf(path, sizeof path, "%s/mcu-state", g_logdir);
	/* Unredacted caller and track text must stay outside the save tree. */
	snprintf(meta, sizeof meta, "%s/meta", g_host ? g_logdir : "/tmp/zcd-ui");
	g_hw.bt = kv_int(path, "bt", -1);
	g_hw.bt_gen = kv_int(path, "bt_gen", 0);
	g_hw.bt_until = kv_ll(path, "bt_until", -1);
	g_hw.call_mode = kv_int(path, "call", -1);
	g_hw.call = g_hw.call_mode == 2 || g_hw.call_mode == 3 || g_hw.call_mode == 4 ||
		    g_hw.call_mode == 6;
	if (g_pref.clock_manual) {
		int year, month, day, hour, minute, second;

		man_now(&year, &month, &day, &hour, &minute, &second);
		if (clock_valid(year, month, day, hour, minute, second)) {
			g_hw.have_clock = 1;
			g_hw.clock_kind = 3;
			g_hw.year = year;
			g_hw.month = month;
			g_hw.day = day;
			g_hw.hour = hour;
			g_hw.minute = minute;
			g_hw.second = second;
		}
	} else if (clock_valid(kv_int(path, "clk_year", 0), kv_int(path, "clk_mon", 0),
			kv_int(path, "clk_day", 0), kv_int(path, "clk_hour", 0),
			kv_int(path, "clk_min", 0), kv_int(path, "clk_sec", 0))) {
		g_hw.have_clock = 1;
		g_hw.clock_kind = 1;
		g_hw.year = kv_int(path, "clk_year", 0);
		g_hw.month = kv_int(path, "clk_mon", 0);
		g_hw.day = kv_int(path, "clk_day", 0);
		g_hw.hour = kv_int(path, "clk_hour", 0);
		g_hw.minute = kv_int(path, "clk_min", 0);
		g_hw.second = kv_int(path, "clk_sec", 0);
	} else {
		now = time(NULL);
		tm = localtime(&now);
		if (tm && clock_valid(tm->tm_year + 1900, tm->tm_mon + 1, tm->tm_mday,
				      tm->tm_hour, tm->tm_min, tm->tm_sec)) {
			g_hw.have_clock = 1;
			g_hw.clock_kind = 4;
			g_hw.year = tm->tm_year + 1900;
			g_hw.month = tm->tm_mon + 1;
			g_hw.day = tm->tm_mday;
			g_hw.hour = tm->tm_hour;
			g_hw.minute = tm->tm_min;
			g_hw.second = tm->tm_sec;
		} else {
			g_hw.have_clock = 0;
			g_hw.clock_kind = 0;
			g_hw.year = 2026;
			g_hw.month = 12;
			g_hw.day = 28;
			g_hw.hour = 0;
			g_hw.minute = 0;
			g_hw.second = 0;
		}
	}
	refresh_time();
	if (g_hw.have_clock && !g_host) {
		FILE *clk;

		mkdir("/tmp/zcd-ui", 0755);
		clk = fopen("/tmp/zcd-ui/clock", "w");
		if (clk) {
			fprintf(clk, "%04d-%02d-%02dT%02d:%02d:%02d\n",
				g_hw.year, g_hw.month, g_hw.day,
				g_hw.hour, g_hw.minute, g_hw.second);
			fclose(clk);
		}
		clk = fopen("/tmp/zcd-ui/clock.mono", "w");
		if (clk) {
			fprintf(clk, "%lld\n", mono_ms());
			fclose(clk);
		}
	}
	read_kv(meta, "30", g_hw.title, sizeof g_hw.title);
	read_kv(meta, "31", g_hw.artist, sizeof g_hw.artist);
	read_kv(meta, "32", g_hw.album, sizeof g_hw.album);
	read_kv(meta, "15", g_hw.number, sizeof g_hw.number);
	read_kv(meta, "19", g_hw.caller, sizeof g_hw.caller);
	g_hw.bt_dur = kv_int(path, "w33", -1);
	g_hw.bt_pos = kv_int(path, "w34", -1);
	g_hw.usb = media_present(1);
	g_hw.sdcard = media_present(0);
	(void)v;
}

static int live_ok(void)
{
	const char *live = getenv("ZCD_LIVE_PACKAGE");

	return !g_host && live && !strcmp(live, "1") && !g_hw.fixture;
}

static int run_helper(const char *cmd)
{
	int rc;

	if (!live_ok())
		return 0;
	rc = system(cmd);
	if (rc != 0)
		g_hw_err = 1;
	return rc;
}

#include "media_files.h"

static int helper_line(const char *cmd, char *buf, size_t n)
{
	FILE *fp;
	size_t got;

	if (!live_ok() || !buf || n < 2)
		return -1;
	fp = popen(cmd, "r");
	if (!fp)
		return -1;
	if (!fgets(buf, (int)n, fp)) {
		pclose(fp);
		return -1;
	}
	got = strlen(buf);
	if (got && buf[got - 1] == '\n')
		buf[got - 1] = 0;
	pclose(fp);
	return 0;
}

static int pe11_parse(const char *s, unsigned *mux, unsigned *pull, int *level)
{
	unsigned m = 99, p = 99, lv = 99;

	if (!s || sscanf(s, "PE11 mux=%u pull=%u level=%u", &m, &p, &lv) != 3)
		return -1;
	if (mux)
		*mux = m;
	if (pull)
		*pull = p;
	if (level)
		*level = (int)lv;
	return 0;
}

static int pe11_read(void)
{
	char line[160];
	const char *mock;

	if (g_host || g_hw.fixture) {
		mock = getenv("ZCD_PE11_LEVEL");
		g_pe11_level = mock ? atoi(mock) : 1;
		return 0;
	}
	if (!live_ok())
		return -1;
	if (helper_line("/usr/diag/zcd-reg pe11 read", line, sizeof line))
		return -1;
	return pe11_parse(line, NULL, NULL, &g_pe11_level);
}

static void cam_stop(void)
{
	int st;

	if (g_cam_pid <= 0)
		return;
	kill(g_cam_pid, SIGTERM);
	waitpid(g_cam_pid, &st, 0);
	g_cam_pid = 0;
}

static int camera_session(const char *dir)
{
	char path[256];
	FILE *fp;
	int failed;

	if (mkdir(dir, 0700) && errno != EEXIST)
		return -1;
	if (snprintf(path, sizeof path, "%s/show", dir) >= (int)sizeof path)
		return -1;
	fp = fopen(path, "w");
	if (!fp)
		return -1;
	failed = fputs("1\n", fp) < 0;
	return fclose(fp) || failed ? -1 : 0;
}

static void cam_start_reverse(void)
{
	pid_t pid;
	static long long retry;

	if (!live_ok() || g_cam_pid > 0 || mono_ms() < retry)
		return;
	retry = mono_ms() + 1500;
	if (camera_session("/tmp/zcd-ui-rev"))
		return;
	pid = fork();
	if (pid == 0) {
		setenv("ZCD_CAMERA_SESSION", "/tmp/zcd-ui-rev", 1);
		setenv("ZCD_CAMERA_SECONDS", "600", 1);
		setenv("ZCD_CAMERA_FULLSCREEN", "1", 1);
		setenv("ZCD_CAMERA_CANCEL", "1", 1);
		execl("/bin/sh", "sh", "/usr/diag/zcd-camera-preview.sh", (char *)NULL);
		_exit(127);
	}
	if (pid > 0)
		g_cam_pid = pid;
}

static void pe11_restore(void)
{
	char cmd[160];

	cam_stop();
	if (!g_pe11_claimed)
		return;
	snprintf(cmd, sizeof cmd,
		 "ZCD_PE11_EXECUTE=1 /usr/diag/zcd-reg pe11 restore %u %u >/dev/null",
		 g_pe11_mux, g_pe11_pull);
	if (run_helper(cmd))
		return;
	unlink("/tmp/zcd-ui-pe11");
	g_pe11_claimed = 0;
}

static int pe11_claim(void)
{
	FILE *fp;
	char line[160];
	unsigned mux = 7, pull = 0;

	if (!live_ok() || g_pe11_claimed)
		return 0;
	if (helper_line("/usr/diag/zcd-reg pe11 read", line, sizeof line))
		return -1;
	if (pe11_parse(line, &mux, &pull, &g_pe11_level))
		return -1;
	if (mux != 0 && mux != 7)
		return -1;
	g_pe11_mux = mux;
	g_pe11_pull = pull;
	fp = fopen("/tmp/zcd-ui-pe11", "w");
	if (fp) {
		fprintf(fp, "%u %u\n", mux, pull);
		fclose(fp);
	}
	if (run_helper("ZCD_PE11_EXECUTE=1 /usr/diag/zcd-reg pe11 input >/dev/null"))
		return -1;
	if (helper_line("/usr/diag/zcd-reg pe11 read", line, sizeof line) ||
	    pe11_parse(line, &mux, &pull, &g_pe11_level) || mux != 0) {
		snprintf(line, sizeof line,
			 "ZCD_PE11_EXECUTE=1 /usr/diag/zcd-reg pe11 restore %u %u >/dev/null",
			 g_pe11_mux, g_pe11_pull);
		run_helper(line);
		return -1;
	}
	g_pe11_claimed = 1;
	return 0;
}

static void reverse_enter(void)
{
	if (g_reverse)
		return;
	(void)stop_playback();
	g_pre_rev = g_page;
	g_reverse = 1;
	g_page = PG_CAM;
	cam_start_reverse();
}

static void reverse_leave(void)
{
	if (!g_reverse)
		return;
	cam_stop();
	g_reverse = 0;
	g_page = g_pre_rev;
}

static void pe11_poll(void)
{
	int level;

	if (g_host || g_hw.fixture) {
		if (pe11_read())
			return;
	} else if (!live_ok() || !g_pe11_claimed || pe11_read()) {
		return;
	}
	level = g_pe11_level;
	if (level != 0 && level != 1)
		return;
	if (level == g_pe11_raw)
		g_pe11_seq++;
	else {
		g_pe11_raw = level;
		g_pe11_seq = 1;
	}
	if (g_pe11_seq < 3 || level == g_pe11_applied)
		return;
	g_pe11_applied = level;
	fprintf(stderr, "PE11 at=%lld claimed=%d mux=%u pull=%u level=%d seq=%d\n",
		mono_ms(), g_pe11_claimed, g_pe11_mux, g_pe11_pull, level, g_pe11_seq);
	if (level == 0)
		reverse_enter();
	else
		reverse_leave();
}

static int aux_cmd(const char *args)
{
#ifdef TEST_AUX
	if (g_host)
		return test_aux(args);
#endif
	char cmd[256];

	snprintf(cmd, sizeof cmd,
		 "ZCD_AUX_EXECUTE=1 /usr/diag/zcd-aux.bin %s --execute >/dev/null", args);
	return run_helper(cmd);
}

static int apply_tone(void)
{
	char args[80];

	if (g_pref.eq > 0 || (!g_pref.bass && !g_pref.treble)) {
		snprintf(args, sizeof args, "plan-eq --preset %d", g_pref.eq);
		return aux_cmd(args);
	}
	snprintf(args, sizeof args, "plan-bass --step %d", g_pref.bass);
	if (aux_cmd(args))
		return -1;
	snprintf(args, sizeof args, "plan-treble --step %d", g_pref.treble);
	return aux_cmd(args);
}

static int apply_loudness(const char *source)
{
	char args[80];
	int base = !strcmp(source, "Bluetooth") ? 0x50 :
		   !strcmp(source, "AUX") ? 0x41 :
		   file_source(source) ? 0x49 : 0x42;

	snprintf(args, sizeof args, "plan-mod --src 0x%02X --loudness %d",
		 base, g_pref.loudness ? 1 : 0);
	return aux_cmd(args);
}

static int apply_speakers(void)
{
	char args[80];

	snprintf(args, sizeof args, "plan-speakers --bal %d --fad %d",
		 g_pref.balance, g_pref.fade);
	return aux_cmd(args);
}

static int apply_volume(void)
{
	char args[64];
	int on_call = g_in_call || g_page == PG_INCOMING || g_page == PG_ACTIVE;
	int vol = (g_pref.mute || (g_gain_fault && g_page != PG_ACTIVE)) ?
		  0 : (on_call ? g_pref.call_vol : g_pref.volume);

	snprintf(args, sizeof args, "plan-vol-only --vol %d", vol);
	return aux_cmd(args);
}

static int sound_delta(const struct prefs *old)
{
	if ((old->bass != g_pref.bass || old->treble != g_pref.treble || old->eq != g_pref.eq) &&
	    apply_tone())
		return -1;
	if (old->loudness != g_pref.loudness && apply_loudness(g_pref.source))
		return -1;
	if ((old->balance != g_pref.balance || old->fade != g_pref.fade) &&
	    !g_pref.mute && apply_speakers())
		return -1;
	return 0;
}

static int set_backlight(const char *root, int percent)
{
	char path[512], name[256] = {0};
	DIR *dir;
	struct dirent *entry;
	FILE *fp;
	int max = 0, valid, failed;

	if (percent < 70 || percent > 100)
		return 0;
	dir = opendir(root);
	if (!dir)
		return 0;
	while ((entry = readdir(dir))) {
		if (entry->d_name[0] == '.')
			continue;
		if (*name) {
			closedir(dir);
			return 0;
		}
		snprintf(name, sizeof name, "%s", entry->d_name);
	}
	closedir(dir);
	if (!*name)
		return 0;
	snprintf(path, sizeof path, "%s/%s/max_brightness", root, name);
	fp = fopen(path, "r");
	if (!fp)
		return 0;
	valid = fscanf(fp, "%d", &max) == 1 && max > 0 && max <= 1000000;
	fclose(fp);
	if (!valid)
		return 0;
	snprintf(path, sizeof path, "%s/%s/brightness", root, name);
	fp = fopen(path, "w");
	if (!fp)
		return 0;
	int target = (max * percent + 99) / 100;
	failed = fprintf(fp, "%d\n", target) < 0;
	if (fclose(fp) || failed) return 0;
	int requested = -1, actual = -1;
	fp = fopen(path, "r");
	if (fp) { if (fscanf(fp,"%d",&requested)!=1) requested=-1; fclose(fp); }
	snprintf(path,sizeof path,"%s/%s/actual_brightness",root,name);
	fp = fopen(path, "r");
	if (fp) { if (fscanf(fp,"%d",&actual)!=1) actual=-1; fclose(fp); }
	fprintf(stderr, "UI backlight level=%d max=%d target=%d requested=%d actual=%d\n",
	        percent,max,target,requested,actual);
	if ((actual == 0 || (requested >= 0 && requested != target)) && target != max)
		return set_backlight(root,100);
	return requested == target && actual != 0;
}

static void write_knob_file(int vol)
{
	FILE *fp = fopen(g_volfile, "w");

	if (fp) {
		fprintf(fp, "%d\n", vol);
		fclose(fp);
	}
	g_knob_seen = vol;
	g_knob_have = 1;
}

static int fm_cmd(const char *mode)
{
	char cmd[256];

	snprintf(cmd, sizeof cmd,
		 "ZCD_FM_EXECUTE=1 ZCD_FM_TUNER_CONSENT=1 /usr/diag/zcd-fm-tuner %s --freq %d --execute >/tmp/zcd-fm-status",
		 mode, g_pref.freq);
	return run_helper(cmd);
}

static int fm_open_tuner(void)
{
	g_fm_open = fm_cmd("open") == 0;
	return g_fm_open ? 0 : -1;
}

static void fm_ensure_open(void)
{
	if (!g_fm_open)
		fm_open_tuner();
}

static void fm_adopt_status(void)
{
	FILE *fp = fopen("/tmp/zcd-fm-status", "r");
	char line[128];
	int freq = 0, f;

	if (!fp)
		return;
	while (fgets(line, sizeof line, fp)) {
		if (sscanf(line, "tuner seek found freq=%d", &f) == 1 ||
		    sscanf(line, "tuner tuned freq=%d", &f) == 1 ||
		    sscanf(line, "tuner station freq=%d", &f) == 1)
			freq = f;
	}
	fclose(fp);
	if (freq >= 8750 && freq <= 10800)
		g_pref.freq = freq;
}

static void fm_tune(void)
{
	fm_ensure_open();
	fm_cmd("tune");
	if (live_ok())
		fm_adopt_status();
}

static int fm_mixer_route(void)
{
	if (run_helper("/usr/bin/tinymix -D 0 set \"Headphone Source Playback Route\" 1 1 >/dev/null"))
		return -1;
	if (run_helper("/usr/bin/tinymix -D 0 set \"Left Mixer FM In Playback Switch\" 1 >/dev/null"))
		return -1;
	if (run_helper("/usr/bin/tinymix -D 0 set \"Right Mixer FM In Playback Switch\" 1 >/dev/null"))
		return -1;
	if (run_helper("/usr/bin/tinymix -D 0 set \"FM In Playback Volume\" 4 >/dev/null"))
		return -1;
	if (run_helper("/usr/bin/tinymix -D 0 set \"Headphone Playback Volume\" 20 >/dev/null"))
		return -1;
	if (run_helper("/usr/bin/tinymix -D 0 set \"Headphone Playback Switch\" 1 1 >/dev/null"))
		return -1;
	return 0;
}

/* The service result confirms a local UART write only. Never unmute on setup failure. */
static int route(const char *src, int vol)
{
	char args[64];
	int bt = !strcmp(src, "Bluetooth"), fm = !strcmp(src, "FM Radio");
	const char *stage = bt ? "bt" : fm ? "fm" : "audio";
	int media = file_source(src);

	if (!bt && !fm && !media && strcmp(src, "AUX"))
		return -1;
	if (gain_fault_blocks_unmute()) {
		char hold_args[64];

		g_pref.mute = 1;
		fprintf(stderr, "CMD gain-fault hold mute source=%s pref_mute=%d\n",
			src, g_pref.mute);
		if (live_ok() && g_logdir) {
			char gain[256];

			snprintf(gain, sizeof gain, "%s/audio.gain", g_logdir);
			if (!access(gain, F_OK) &&
			    run_helper("/bin/sh /usr/diag/zcd-gain-recover.sh >/dev/null"))
				goto fail;
		}
		gain_fault_hold();
		snprintf(hold_args, sizeof hold_args, "plan-vol-only --vol %d", 0);
		if (aux_cmd(hold_args))
			goto fail;
		g_hw_err = 0;
		if (strcmp(g_prev_source, src)) {
			fprintf(stderr, "UI source %s -> %s\n",
				g_prev_source[0] ? g_prev_source : "none", src);
			snprintf(g_prev_source, sizeof g_prev_source, "%s", src);
		}
		return 0;
	}
	if (!media && mounted_media && stop_files())
		goto fail;
	fprintf(stderr, "CMD route-mute source=%s\n", src);
	if (mcu_send(stage, "83", "none") || aux_cmd("plan-mute"))
		goto fail;
	/* Source changes and call routes never inherit leftover diagnostic gain. */
	if (live_ok() && g_logdir) {
		char gain[256];
		snprintf(gain, sizeof gain, "%s/audio.gain", g_logdir);
		if (!access(gain, F_OK) && run_helper("/bin/sh /usr/diag/zcd-gain-recover.sh >/dev/null"))
			goto fail;
	}
	if (media && dac_mixer())
		goto fail;
	if (fm && (fm_open_tuner() || fm_mixer_route()))
		goto fail;
	snprintf(args, sizeof args, "%s --vol %d",
		 bt ? "plan-bt-factory" : fm ? "plan-fm-factory" :
		 media ? "plan-media-factory" : "plan-aux", vol);
	if (aux_cmd(args) || apply_tone() || apply_loudness(src) || apply_speakers())
		goto fail;
	snprintf(args, sizeof args, "plan-vol-only --vol %d", vol);
	if (aux_cmd(args))
		goto fail;
	if (!g_pref.mute) {
		fprintf(stderr, "CMD route-unmute source=%s\n", src);
		if (mcu_send(stage, "84", "none"))
			goto fail;
	}
	g_hw_err = 0;
	if (strcmp(g_prev_source, src)) {
		fprintf(stderr, "UI source %s -> %s\n", g_prev_source[0] ? g_prev_source : "none", src);
		snprintf(g_prev_source, sizeof g_prev_source, "%s", src);
	}
	return 0;
fail:
	g_hw_err = 1;
	fprintf(stderr, "UI audio route failed source=%s\n", src);
	(void)aux_cmd("plan-mute");
	return -1;
}

static int select_source(const char *src)
{
	if (route(src, g_pref.mute ? 0 : g_pref.volume))
		return -1;
	if (strcmp(src, g_pref.source))
		snprintf(g_pref.source, sizeof g_pref.source, "%s", src);
	return 0;
}

/* Ordinary volume changes while gain-fault locked keep software mute set. */
static int change_playback_volume(int *slot, int vol)
{
	int old = *slot;
	int on_tel = g_in_call || g_page == PG_INCOMING || g_page == PG_ACTIVE;
	const char *src = on_tel ? "Bluetooth" : g_pref.source;
	int old_mute = g_pref.mute;

	*slot = vol;
	if (gain_fault_blocks_unmute()) {
		g_pref.mute = 1;
		if (apply_volume()) {
			*slot = old;
			return -1;
		}
		g_hw_err = 0;
		write_knob_file(on_tel ? g_pref.volume : vol);
		return 0;
	}
	g_pref.mute = 0;
	if (old_mute ? route(src, vol) : apply_volume()) {
		*slot = old;
		g_pref.mute = old_mute;
		(void)apply_volume();
		g_hw_err = 1;
		return -1;
	}
	g_hw_err = 0;
	write_knob_file(vol);
	return 0;
}

static void restore_source(void)
{
	(void)select_source(g_pref.source);
}

static void fat_snapshot_pre_call(void)
{
	if (g_fat_owned) {
		snprintf(g_pre_source, sizeof g_pre_source, "%s",
			 g_fat_source[0] ? g_fat_source : g_pref.source);
		g_pre_vol = g_fat_vol;
		g_pre_mute = g_fat_mute;
	} else {
		snprintf(g_pre_source, sizeof g_pre_source, "%s", g_pref.source);
		g_pre_vol = g_pref.volume;
		g_pre_mute = g_pref.mute;
	}
	g_pre_media = mounted_media;
}

static void open_call_route(void)
{
	if (!g_in_call)
		fat_snapshot_pre_call();
	fprintf(stderr, "CMD call-route Bluetooth vol=%d pre_mute=%d pre_source=%s\n",
		g_pref.call_vol, g_pre_mute, g_pre_source);
	g_pref.mute = 0;
	g_call_route = !route("Bluetooth", g_pref.call_vol);
	if (!g_call_route)
		g_pref.mute = g_pre_mute;
}

static void restore_after_call(void)
{
	if (!g_call_route && !g_in_call)
		return;
	g_pref.volume = g_pre_vol;
	g_pref.mute = g_pre_mute;
	snprintf(g_pref.source, sizeof g_pref.source, "%s",
		 g_pre_source[0] ? g_pre_source : "FM Radio");
	if (g_pref.mute || g_gain_fault) {
		if (g_gain_fault)
			g_pref.mute = 1;
		mcu_send("audio", "83", "none");
		aux_cmd("plan-mute");
		if (g_gain_fault)
			fprintf(stderr, "CMD gain-fault hold mute after-call source=%s pref_mute=%d\n",
				g_pref.source, g_pref.mute);
	} else {
		restore_source();
	}
	if (g_pre_media)
		(void)remount_media(g_pre_media);
	g_pre_media = 0;
	g_call_route = 0;
	write_knob_file(g_pref.volume);
}

static void apply_mute(int mute)
{
	g_pref.mute = mute;
	if (mute) {
		mcu_send("audio", "83", "none");
		aux_cmd("plan-mute");
	} else if (gain_fault_blocks_unmute()) {
		g_pref.mute = 1;
		gain_fault_hold();
		fprintf(stderr, "CMD gain-fault hold mute unmute-request source=%s\n",
			g_pref.source);
	} else if (select_source(g_pref.source)) {
		g_pref.mute = 1;
	}
	pref_save();
}

static const char *page_name(enum page p)
{
	switch (p) {
	case PG_HOME: return "home";
	case PG_PHONE: return "phone";
	case PG_AA: return "aa";
	case PG_MEDIA: return "media";
	case PG_SETTINGS: return "settings";
	case PG_FM: return "fm";
	case PG_BT: return "bt";
	case PG_CAM: return "camera";
	case PG_INCOMING: return "incoming";
	case PG_ACTIVE: return "active";
	case PG_USB: return "usb";
	case PG_SD: return "sd";
	case PG_AUX: return "aux";
	case PG_AV: return "av";
	case PG_SOUND: return "sound";
	case PG_EQ: return "eq";
	case PG_BAL: return "bal";
	case PG_WIFI: return "wifi";
	case PG_PASS: return "password";
	case PG_CONN: return "conn";
	case PG_DISPLAY: return "display";
	case PG_CLOCK: return "clock";
	case PG_VEH: return "veh";
	case PG_CALLS: return "calls";
	case PG_DIAG: return "diag";
	case PG_SYS: return "sys";
	case PG_CONTACTS: return "contacts";
	case PG_RECENTS: return "recents";
	case PG_TOUCHCAL: return "touchcal";
	case PG_PANEL: return "panel";
	case PG_CONTROLS: return "controls";
	case PG_MAP: return "map";
	case PG_LEARN: return "learn";
	case PG_DAYNIGHT: return "daynight";
	case PG_HEADCAL: return "headcal";
	case PG_PANELDIAG: return "paneldiag";
	case PG_POWER: return "power";
	case PG_FATEST: return "fatest";
	default: return "unknown";
	}
}

/* Retain bounded, non-identifying state even if FINISH never runs.
 * Leave manual saves alone. A previous segment survives rotation. */
static int checkpoint_state(const char *path, long long now)
{
	char prev[256];
	struct stat st;
	if (snprintf(prev, sizeof prev, "%s.prev", path) >= (int)sizeof prev)
		return -1;
	if (!stat(path, &st) && st.st_size >= 32768 && rename(path, prev))
		return -1;
	FILE *fp = fopen(path, "a");
	if (!fp) return -1;
	int rc = fprintf(fp, "at=%lld page=%s reverse=%d pe11=%d claimed=%d vol=%d mute=%d "
			 "selected=%s error=%d bt=%d call=%d adc=%d stable=%d sensor=%d "
			 "cal=%d auto=%d night=%d brightness=%d provider=%d maps=%d art=%d t3u=%d driver=%d netdev=%d ipv4=%d\n",
			 now, page_name(g_page), g_reverse, g_pe11_level, g_pe11_claimed,
			 g_pref.volume, g_pref.mute, g_pref.source, g_hw_err, g_hw.bt,
			 !!g_hw.call, g_lights.adc, g_lights.stable, g_lights.available,
			 g_pref.lights_cal, g_pref.lights_auto, effective_night(),
			 active_brightness(), backlight_ok, g_nmap, g_art_ok,
             wifi.present, wifi.bound, wifi.net, !!wifi.ip[0]);
	int bad = rc < 0 || fflush(fp) || fsync(fileno(fp));
	return fclose(fp) || bad ? -1 : 0;
}

static void rotate_keep(const char *path, long limit)
{
	char prev[256];
	struct stat st;

	if (snprintf(prev, sizeof prev, "%s.prev", path) >= (int)sizeof prev)
		return;
	if (!stat(path, &st) && st.st_size >= limit)
		rename(path, prev);
}

#define LOG_CAP 196608

static void cap_ram_log(const char *path)
{
	FILE *fp;
	struct stat st;
	char *tail;
	size_t keep, got;
	long start;

	if (stat(path, &st) || st.st_size <= LOG_CAP)
		return;
	keep = LOG_CAP;
	start = (long)st.st_size - (long)keep;
	tail = malloc(keep);
	if (!tail)
		return;
	fp = fopen(path, "r");
	if (!fp || fseek(fp, start, SEEK_SET)) {
		if (fp)
			fclose(fp);
		free(tail);
		return;
	}
	got = fread(tail, 1, keep, fp);
	fclose(fp);
	fp = fopen(path, "r+");
	if (fp) {
		if (!ftruncate(fileno(fp), 0))
			fwrite(tail, 1, got, fp);
		fclose(fp);
	}
	free(tail);
}

static void persist_copy(const char *src, const char *dst)
{
	FILE *in, *out, *old;
	char buf[1024], tmp[280], prev[280];
	struct stat st, dst_st;
	size_t n, total = 0;
	long start = 0;
	int same = 1;

	cap_ram_log(src);
	in = fopen(src, "r");
	if (!in)
		return;
	if (fstat(fileno(in), &st)) {
		fclose(in);
		return;
	}
	if (st.st_size > LOG_CAP)
		start = (long)st.st_size - LOG_CAP;
	if (fseek(in, start, SEEK_SET)) {
		fclose(in);
		return;
	}
	if (!stat(dst, &dst_st) && dst_st.st_size == st.st_size - start) {
		old = fopen(dst, "r");
		if (old) {
			char other[1024];
			size_t a, b;
			while ((a = fread(buf, 1, sizeof buf, in)) > 0) {
				b = fread(other, 1, sizeof other, old);
				if (a != b || memcmp(buf, other, a)) {
					same = 0;
					break;
				}
			}
			if (same && fread(other, 1, 1, old) == 0) {
				fclose(old);
				fclose(in);
				return;
			}
			fclose(old);
			if (fseek(in, start, SEEK_SET)) {
				fclose(in);
				return;
			}
		}
	}
	if (snprintf(tmp, sizeof tmp, "%s.tmp", dst) >= (int)sizeof tmp ||
	    snprintf(prev, sizeof prev, "%s.prev", dst) >= (int)sizeof prev) {
		fclose(in);
		return;
	}
	out = fopen(tmp, "w");
	if (!out) {
		fclose(in);
		return;
	}
	while ((n = fread(buf, 1, sizeof buf, in)) > 0) {
		if (total + n > LOG_CAP)
			n = LOG_CAP - total;
		if (!n)
			break;
		fwrite(buf, 1, n, out);
		total += n;
	}
	fflush(out);
	fsync(fileno(out));
	fclose(out);
	fclose(in);
	if (!stat(dst, &dst_st) && dst_st.st_size >= LOG_CAP)
		rename(dst, prev);
	if (rename(tmp, dst))
		unlink(tmp);
}

static void persist_ui_logs(void)
{
	char src[160];

	mkdir("/var/log/zcd-ui", 0755);
	snprintf(src, sizeof src, "%s/ui.log", g_logdir);
	persist_copy(src, "/var/log/zcd-ui/ui.log");
	snprintf(src, sizeof src, "%s/panel-rx.log", g_logdir);
	persist_copy(src, "/var/log/zcd-ui/panel-rx.log");
	snprintf(src, sizeof src, "%s/panel-samples.log", g_logdir);
	persist_copy(src, "/var/log/zcd-ui/panel-samples.log");
	persist_copy("/tmp/zcd-ui-panel", "/var/log/zcd-ui/panel-actions.log");
	persist_copy("/tmp/zcd-net/stage.log","/var/log/zcd-ui/wifi-stage.log");
	persist_copy("/tmp/zcd-aa-times","/var/log/zcd-ui/aa-times.log");
	persist_copy("/ram/wifi-stage.log","/var/log/zcd-ui/wifi-stage.log");
	persist_copy("/tmp/zcd-net/stage.log","/var/log/zcd-ui/wifi-stage.log");
}

static void begin_boot_logs(void)
{
	FILE *fp, *id;
	char boot[80];

	if (g_host)
		return;
	mkdir("/var/log/zcd-ui", 0755);
	boot[0] = 0;
	id = fopen("/proc/sys/kernel/random/boot_id", "r");
	if (id) {
		if (!fgets(boot, sizeof boot, id))
			boot[0] = 0;
		fclose(id);
		boot[strcspn(boot, "\r\n")] = 0;
	}
	if (!boot[0])
		snprintf(boot, sizeof boot, "uptime-%lld", mono_ms());
	{
		char saved[80];
		FILE *mark = fopen("/var/log/zcd-ui/boot.id", "r");

		saved[0] = 0;
		if (mark) {
			if (!fgets(saved, sizeof saved, mark))
				saved[0] = 0;
			fclose(mark);
			saved[strcspn(saved, "\r\n")] = 0;
		}
		/* Returning from Diagnostics restarts the UI in the same boot. */
		if (strcmp(saved, boot)) {
			if (!access("/var/log/zcd-ui/ui.log", F_OK))
				rename("/var/log/zcd-ui/ui.log", "/var/log/zcd-ui/ui.prev-boot");
			if (!access("/var/log/zcd-ui/checkpoint.log", F_OK))
				rename("/var/log/zcd-ui/checkpoint.log",
				       "/var/log/zcd-ui/checkpoint.prev-boot");
			if (!access("/var/log/zcd-ui/panel-rx.log", F_OK))
				rename("/var/log/zcd-ui/panel-rx.log",
				       "/var/log/zcd-ui/panel-rx.prev-boot");
			if (!access("/var/log/zcd-ui/panel-samples.log", F_OK))
				rename("/var/log/zcd-ui/panel-samples.log",
				       "/var/log/zcd-ui/panel-samples.prev-boot");
			if (!access("/var/log/zcd-ui/panel-actions.log", F_OK))
				rename("/var/log/zcd-ui/panel-actions.log",
				       "/var/log/zcd-ui/panel-actions.prev-boot");
			mark = fopen("/var/log/zcd-ui/boot.id", "w");
			if (mark) {
				fprintf(mark, "%s\n", boot);
				fclose(mark);
			}
		}
	}
	rotate_keep("/var/log/zcd-ui/boots.log", 32768);
	fp = fopen("/var/log/zcd-ui/boots.log", "a");
	if (fp) {
		fprintf(fp, "boot=%s rev=%s\n", boot, BUILD_ID);
		fclose(fp);
	}
}

static void sync_call_page(void)
{
	if (g_hw.fixture)
		return;
	if (g_hw.call) {
		if (!g_in_call) {
			g_pre_call = (g_page == PG_INCOMING || g_page == PG_ACTIVE) ? PG_HOME : g_page;
			/* Speaker cleanup may already have opened the call route. */
			if (!g_call_route)
				fat_snapshot_pre_call();
			g_in_call = 1;
			write_knob_file(g_pref.call_vol);
		}
		if (g_hw.call_mode == 2) {
			g_page = PG_INCOMING;
		} else {
			g_page = PG_ACTIVE;
			if (!g_call_started)
				g_call_started = time(NULL);
			if (!g_call_route)
				open_call_route();
		}
	} else if (g_in_call) {
		restore_after_call();
		g_page = g_pre_call;
		g_in_call = 0;
		g_call_started = 0;
		g_keypad = 0;
	}
}

static void consume_knob(void)
{
	FILE *vf = fopen(g_volfile, "r");
	int knob;

	if (!vf)
		return;
	if (fscanf(vf, "%d", &knob) == 1 && knob >= 0 && knob <= 39) {
		if (!g_knob_have) {
			g_knob_seen = knob;
			g_knob_have = 1;
		} else if (knob != g_knob_seen) {
			int delta = knob - g_knob_seen;

			g_knob_seen = knob;
			if (!g_reverse && !g_in_call && g_pref.knob_mode && g_sel != 6 &&
			    g_page != PG_INCOMING && g_page != PG_ACTIVE) {
				struct prefs old_sel = g_pref;
				if (g_sel == 0 && !g_pref.eq)
					g_pref.bass += delta > 0 ? 1 : -1;
				else if (g_sel == 1 && !g_pref.eq)
					g_pref.treble += delta > 0 ? 1 : -1;
				else if (g_sel == 2)
					g_pref.balance += delta > 0 ? 1 : -1;
				else if (g_sel == 3)
					g_pref.fade += delta > 0 ? 1 : -1;
				else if (g_sel == 4) {
					char eq[8];
					snprintf(eq, sizeof eq, "eq:%u", ((unsigned)g_pref.eq + (delta > 0 ? 1 : 3)) % 4);
					action(eq, 0);
				}
				else if (g_sel == 5)
					action("loud", 0);
				else if (g_sel == 7)
					action("bri", 0);
				if (g_pref.bass < -7)
					g_pref.bass = -7;
				if (g_pref.bass > 7)
					g_pref.bass = 7;
				if (g_pref.treble < -7)
					g_pref.treble = -7;
				if (g_pref.treble > 7)
					g_pref.treble = 7;
				if (g_pref.balance < 0)
					g_pref.balance = 0;
				if (g_pref.balance > 30)
					g_pref.balance = 30;
				if (g_pref.fade < 0)
					g_pref.fade = 0;
				if (g_pref.fade > 30)
					g_pref.fade = 30;
				if (g_sel < 4 && sound_delta(&old_sel)) {
					g_pref = old_sel;
					g_hw_err = 1;
				} else {
					pref_save();
				}
				write_knob_file(g_pref.volume);
				fclose(vf);
				return;
			}
			int *slot = (g_in_call || g_page == PG_INCOMING || g_page == PG_ACTIVE) ?
				    &g_pref.call_vol : &g_pref.volume;

			if (change_playback_volume(slot, knob)) {
				write_knob_file(*slot);
				(void)apply_volume();
			} else
				pref_save();
		}
	}
	fclose(vf);
}

static int bt_fresh(void)
{
	if (g_hw.bt != 3 && g_hw.bt != 5)
		return 0;
	return g_hw.bt_until >= 0 && mono_ms() <= g_hw.bt_until;
}

static int mcu_wait(unsigned seq, unsigned expect)
{
	char path[160], line[80];
	FILE *fp;
	int waited = 0;
	unsigned got = 0;
	char status[16], why[24];
	int cmd = 0;

	snprintf(path, sizeof path, "%s/mcu-tx.result", g_logdir);
	while (waited < 40) {
		fp = fopen(path, "r");
		if (fp) {
			if (fgets(line, sizeof line, fp) &&
			    sscanf(line, "%15s %u 0x%x %23s", status, &got, &cmd, why) >= 3 &&
			    got == seq && (unsigned)cmd == expect) {
				fclose(fp);
				snprintf(g_mcu_last, sizeof g_mcu_last, "%s %u 0x%02x %s",
					 status, seq, cmd & 0xff, why);
				fprintf(stderr, "MCU result %s\n", g_mcu_last);
				return !strcmp(status, "OK") ? 0 : -1;
			}
			fclose(fp);
		}
		usleep(20000);
		waited++;
	}
	snprintf(g_mcu_last, sizeof g_mcu_last, "TIMEOUT %u", seq);
	fprintf(stderr, "MCU timeout seq=%u\n", seq);
	return -1;
}

static int mcu_send_ex(const char *stage, const char *cmd, const char *consent, int btconfirm)
{
	char path[160], tmp[168], result[160];
	FILE *fp;
	unsigned seq = g_mcu_seq;
	int waited = 0;
	int rc;

	if (!live_ok())
		return 0;
	snprintf(path, sizeof path, "%s/mcu-tx.cmd", g_logdir);
	while (access(path, F_OK) == 0 && waited < 40) {
		usleep(20000);
		waited++;
	}
	if (access(path, F_OK) == 0) {
		fprintf(stderr, "MCU busy; command not queued\n");
		return -1;
	}
	snprintf(result, sizeof result, "%s/mcu-tx.result", g_logdir);
	unlink(result);
	snprintf(path, sizeof path, "%s/mcu-stage", g_logdir);
	fp = fopen(path, "w");
	if (fp) {
		fprintf(fp, "%s prodnonce\n", stage);
		fclose(fp);
	}
	if (consent && strcmp(consent, "none")) {
		snprintf(path, sizeof path, "%s/mcu-consent", g_logdir);
		fp = fopen(path, "w");
		if (fp) {
			fprintf(fp, "%u %s\n", seq, consent);
			fclose(fp);
		}
	}
	if (btconfirm) {
		snprintf(path, sizeof path, "%s/mcu-btconfirm", g_logdir);
		fp = fopen(path, "w");
		if (fp) {
			fprintf(fp, "%u %d\n", seq, g_hw.bt_gen);
			fclose(fp);
		}
	}
	snprintf(path, sizeof path, "%s/mcu-tx.cmd", g_logdir);
	snprintf(tmp, sizeof tmp, "%s.tmp", path);
	fp = fopen(tmp, "w");
	if (!fp)
		return -1;
	if (g_dtmf)
		fprintf(fp, "%u %s %s prodnonce %s %c\n", seq, cmd, stage,
			consent ? consent : "none", g_dtmf);
	else
		fprintf(fp, "%u %s %s prodnonce %s\n", seq, cmd, stage, consent ? consent : "none");
	g_dtmf = 0;
	if (fclose(fp) || rename(tmp, path))
		return -1;
	fprintf(stderr, "MCU send seq=%u cmd=%s stage=%s software-queued\n", seq, cmd, stage);
	rc = mcu_wait(seq, (unsigned)strtoul(cmd, NULL, 16));
	g_mcu_seq++;
	return rc;
}

static int mcu_send(const char *stage, const char *cmd, const char *consent)
{
	return mcu_send_ex(stage, cmd, consent, 0);
}

static void bt_request(const char *cmd)
{
	if (g_hw.bt != 3 && g_hw.bt != 5)
		return;
	if (bt_fresh()) {
		mcu_send("bt", cmd, "none");
		g_bt_ask[0] = 0;
		return;
	}
	snprintf(g_bt_ask, sizeof g_bt_ask, "%s", cmd);
}

static void button(int x0, int y0, int x1, int y1, const char *id, const char *label,
		   const char *icon, int on)
{
	unsigned border = on ? COL_ACCENT : COL_LINE;
	unsigned text = on ? COL_ACCENT : COL_TEXT;
	int tw, ix;

	zcd_round(&g_cv, x0, y0, x1, y1, 12, COL_BTN, border);
	if (icon) {
		zcd_icon(&g_cv, x0 + 18, y0 + (y1 - y0 - 28) / 2, 28, icon, COL_ACCENT);
		zcd_text(&g_cv, x0 + 58, y0 + (y1 - y0 - 16) / 2, label, 2, text);
	} else {
		tw = zcd_text_w(label, 2);
		ix = x0 + ((x1 - x0) - tw) / 2;
		zcd_text(&g_cv, ix, y0 + (y1 - y0 - 16) / 2, label, 2, text);
	}
	add_hit(x0, y0, x1, y1, id);
}

static void header(const char *title)
{
	zcd_fill(&g_cv, 0, 0, 800, HEAD_H, COL_PANEL);
	zcd_hline(&g_cv, 0, 799, HEAD_H - 1, COL_LINE);
	zcd_icon(&g_cv, 12, 10, 28, "Back", COL_TEXT);
	zcd_text(&g_cv, 46, 16, "Back", 2, COL_TEXT);
	add_hit(0, 0, 140, HEAD_H, "back");
	zcd_text(&g_cv, 140, 16, title, 2, COL_TEXT);
	if (g_hw.fixture)
		zcd_text(&g_cv, 500, 18, "OFFLINE FIXTURE", 1, COL_ACCENT);
	else if (g_hw.bt == 3 || g_hw.bt == 5)
		zcd_text(&g_cv, 520, 18, "BT LINK", 1, COL_ACCENT);
	else
		zcd_text(&g_cv, 500, 18, "BT --", 1, COL_MUTED);
	zcd_icon(&g_cv, 680, 10, 28, "Home", COL_TEXT);
	zcd_text(&g_cv, 714, 16, "Home", 2, COL_TEXT);
	add_hit(650, 0, 800, HEAD_H, "home");
}

static void footer(void)
{
	int vol = (g_in_call || g_page == PG_INCOMING || g_page == PG_ACTIVE) ? g_pref.call_vol : g_pref.volume;
	int shown = g_pref.mute ? 0 : vol;
	int fill;
	char num[8];

	zcd_fill(&g_cv, 0, FOOT_Y, 800, 480, COL_PANEL);
	zcd_hline(&g_cv, 0, 799, FOOT_Y, COL_LINE);
	zcd_icon(&g_cv, 16, FOOT_Y + 16, 32, g_pref.mute || !vol ? "Mute" : "Sound",
		 g_pref.mute ? COL_ACCENT : COL_TEXT);
	add_hit(8, FOOT_Y, 64, 480, "mute");
	zcd_round(&g_cv, 80, FOOT_Y + 26, 340, FOOT_Y + 38, 6, COL_LINE, COL_LINE);
	fill = 80 + (shown * 260) / 39;
	zcd_round(&g_cv, 80, FOOT_Y + 26, fill < 92 ? 92 : fill, FOOT_Y + 38, 6, COL_ACCENT, COL_ACCENT);
	zcd_circle(&g_cv, fill, FOOT_Y + 32, 8, COL_ACCENT, 1);
	add_hit(80, FOOT_Y, 340, 480, "volbar");
	snprintf(num, sizeof num, "%d", shown);
	zcd_text(&g_cv, 352, FOOT_Y + 24, num, 2, COL_TEXT);
	if (g_page == PG_INCOMING || g_page == PG_ACTIVE) {
		zcd_text(&g_cv, 430, FOOT_Y + 24, "Call volume", 2, COL_ACCENT);
	} else {
		zcd_icon(&g_cv, 430, FOOT_Y + 16, 28, g_pref.source, COL_TEXT);
		zcd_text(&g_cv, 466, FOOT_Y + 24, g_pref.source, 2, COL_TEXT);
		add_hit(420, FOOT_Y, 640, 480, "source");
		zcd_text(&g_cv, 650, FOOT_Y + 24, g_hw.bt == 3 || g_hw.bt == 5 ? "BT on" : "BT off",
			 2, COL_ACCENT);
	}
}

static void art_fail_log(const char *why)
{
	FILE *fp;

	if (g_art_logged)
		return;
	g_art_logged = 1;
	fprintf(stderr, "UI art fail %s src=%s\n", why, g_art ? g_art : "");
	fp = fopen("/var/log/zcd-ui/art.log", "a");
	if (fp) {
		fprintf(fp, "art fail %s src=%s\n", why, g_art ? g_art : "");
		fclose(fp);
	}
}

static void draw_lamps(void)
{
	int i, rad, y, x;
	unsigned halo = zcd_rgb(120, 168, 196, g_cv.bpp);
	unsigned glow = zcd_rgb(255, 232, 168, g_cv.bpp);
	unsigned core = zcd_rgb(255, 255, 236, g_cv.bpp);
	unsigned beam_far = zcd_rgb(86, 118, 140, g_cv.bpp);
	unsigned beam_near = zcd_rgb(210, 230, 236, g_cv.bpp);

	if (!g_head_on)
		return;
	/* Top view: the front of the Highlander is at the top of the hood.
	 * Measured lamp highlights sit on the front corners, not in the empty
	 * space above and left of the body. */
	for (i = 0; i < 2; i++) {
		int cx = i ? 282 : 132;
		int cy = i ? 67 : 63;

		for (y = cy - 10; y < cy; y++) {
			int dist = cy - y;
			int half = 4 + dist / 3;
			unsigned col = dist > 6 ? beam_far : beam_near;

			if (y < 28)
				continue;
			for (x = cx - half; x <= cx + half; x++) {
				if (x < 116 || x > 300)
					continue;
				zcd_put(&g_cv, x, y, col);
			}
		}
		for (rad = 10; rad >= 6; rad -= 2)
			zcd_circle(&g_cv, cx, cy, rad, halo, 1);
		zcd_circle(&g_cv, cx, cy, 5, glow, 1);
		zcd_circle(&g_cv, cx, cy, 2, core, 1);
	}
	zcd_text(&g_cv, 8, 368, "HEADLIGHTS", 1, COL_ACCENT);
}

static void blit_builtin(void)
{
#ifdef ZCD_BUILTIN_ART
	int x, y;

	for (y = 0; y < 360; y++) {
		for (x = 0; x < 296; x++) {
			const unsigned char *rgb = home_art + 3 * (y * 296 + x);

			zcd_put(&g_cv, 20 + x, 8 + y, zcd_rgb(rgb[0], rgb[1], rgb[2], g_cv.bpp));
		}
	}
	g_art_ok = 2;
	snprintf(g_art_src, sizeof g_art_src, "builtin");
#endif
}

static void draw_home(void)
{
	char clock[16], date[24];
	int hour = g_hw.hour;
	const char *ampm = "AM";
	int i;
	static const char *ids[] = { "Phone", "Android Auto", "Media", "Settings" };

	zcd_fill(&g_cv, 0, 0, 336, FOOT_Y, COL_PANEL);
	g_art_ok = 0;
	g_art_src[0] = 0;
	{
		const char *cands[4];
		int n = 0, i, loaded = 0;
		if (g_art && *g_art)
			cands[n++] = g_art;
		cands[n++] = "/etc/highlander-fallback.zrgb";
		cands[n++] = "/usr/share/zcd/highlander.zrgb";
		for (i = 0; i < n && !loaded; i++) {
			if (!zcd_load_rgb(&g_cv, cands[i], 20, 8, 296, 360)) {
				g_art_ok = 1;
				snprintf(g_art_src, sizeof g_art_src, "file");
				if (!g_art_logged) {
					g_art_logged = 1;
					fprintf(stderr, "UI art ok src=file path=%s\n", cands[i]);
				}
				loaded = 1;
			}
		}
		if (!loaded) {
			art_fail_log(g_art ? zcd_load_rgb_why() : "no-path");
			blit_builtin();
			if (g_art_ok == 2 && g_art_logged < 2) {
				g_art_logged = 2;
				fprintf(stderr, "UI art ok src=builtin after %s\n",
					g_art ? zcd_load_rgb_why() : "no-path");
			}
		}
	}
	draw_lamps();
	zcd_text_center(&g_cv, 0, 336, 384, "2007 HIGHLANDER", 2, COL_TEXT);
	if (g_hw.fixture)
		zcd_text(&g_cv, 8, 4, "OFFLINE FIXTURE", 1, COL_ACCENT);
	if (!g_hw.have_clock && !g_hw.fixture) {
		snprintf(clock, sizeof clock, "--:--");
	} else if (!g_pref.hour24) {
		ampm = hour >= 12 ? "PM" : "AM";
		hour = hour % 12;
		if (!hour)
			hour = 12;
		snprintf(clock, sizeof clock, "%d:%02d %s", hour, g_hw.minute, ampm);
	} else {
		snprintf(clock, sizeof clock, "%02d:%02d", g_hw.hour, g_hw.minute);
	}
	zcd_text_center(&g_cv, 336, 800, 18, clock, 5, COL_TEXT);
	add_hit(336, 0, 800, 104, "Clock");
	if (g_pref.show_date && (g_hw.have_clock || g_hw.fixture)) {
		static const char *wd[] = { "SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT" };
		static const char *mo[] = { "JAN", "FEB", "MAR", "APR", "MAY", "JUN",
					    "JUL", "AUG", "SEP", "OCT", "NOV", "DEC" };
		int wday = weekday(g_hw.year, g_hw.month, g_hw.day);
		snprintf(date, sizeof date, "%s, %s %d", wd[wday],
			 (g_hw.month >= 1 && g_hw.month <= 12) ? mo[g_hw.month - 1] : "---",
			 g_hw.day);
		zcd_text_center(&g_cv, 336, 800, 68, date, 2, COL_MUTED);
	}
	for (i = 0; i < 4; i++)
		button(344, 108 + i * 72, 788, 176 + i * 72, ids[i], ids[i], ids[i], 0);
}

static void draw_tiles(const char **names, int n)
{
	int i, col, row, rows, top, gap, bh;

	rows = (n + 2) / 3;
	top = 60;
	gap = 8;
	bh = (FOOT_Y - top - gap * (rows - 1) - 8) / rows;
	if (bh > 140)
		bh = 140;
	for (i = 0; i < n; i++) {
		int y0;

		col = i % 3;
		row = i / 3;
		y0 = top + row * (bh + gap);
		button(24 + col * 256, y0, 264 + col * 256, y0 + bh,
		       names[i], names[i], names[i], 0);
	}
}

static void draw_list_item(int y, const char *k, const char *v, const char *id)
{
	int scale = zcd_text_w(v, 2) > 280 ? 1 : 2;
	int vx = 760 - zcd_text_w(v, scale);

	zcd_round(&g_cv, 24, y, 776, y + 44, 10, COL_BTN, COL_LINE);
	zcd_text(&g_cv, 40, y + 14, k, 2, COL_TEXT);
	if (vx < 280)
		vx = 280;
	zcd_text(&g_cv, vx, y + (scale == 1 ? 18 : 14), v, scale, COL_ACCENT);
	if (id)
		add_hit(8, y - 4, 792, y + 48, id);
}

static void draw_phone(void)
{
	int r, c;
	const char *keys = "123456789*0#";
	char status[64];

	header("Phone");
	zcd_text(&g_cv, 24, 64, g_digits[0] ? g_digits : "Number", 2, COL_MUTED);
	button(200, 56, 300, 96, "erase", "DEL", NULL, 0);
	for (r = 0; r < 4; r++) {
		for (c = 0; c < 3; c++) {
			char lab[2] = { keys[r * 3 + c], 0 };
			char id[8];
			snprintf(id, sizeof id, "key:%c", lab[0]);
			button(24 + c * 92, 108 + r * 70, 108 + c * 92, 168 + r * 70, id, lab, NULL, 0);
		}
	}
	snprintf(status, sizeof status, "%s %s", g_hw.bt_name,
		 (g_hw.bt == 3 || g_hw.bt == 5) ? "Connected" : "Disconnected");
	zcd_text_center(&g_cv, 320, 776, 64, status, 2, COL_ACCENT);
	button(320, 108, 776, 168, "dial",
	       (g_hw.bt == 3 || g_hw.bt == 5) ? "Call unavailable" : "Connect phone", NULL,
	       (g_hw.bt == 3 || g_hw.bt == 5));
	button(320, 180, 540, 236, "Contacts", "Contacts", NULL, 0);
	button(556, 180, 776, 236, "Recents", "Recents", NULL, 0);
	button(320, 248, 776, 304, "Calls", "Call settings", NULL, 0);
	zcd_text(&g_cv, 320, 320, "Outgoing dialing is not independently verified.", 1, COL_MUTED);
}

static void draw_call(int active)
{
	header("Phone");
	zcd_circle(&g_cv, 200, 160, 44, COL_ACCENT, 0);
	zcd_text_center(&g_cv, 40, 360, 220, g_hw.caller[0] ? g_hw.caller :
			(active ? "Active call" : "Incoming call"), 2, COL_TEXT);
	zcd_text_center(&g_cv, 40, 360, 248, g_hw.number[0] ? g_hw.number : "Number unavailable",
			2, COL_MUTED);
	if (active && g_call_started) {
		char dur[16];
		int sec = (int)(time(NULL) - g_call_started);
		if (g_hw.fixture)
			sec = 12;
		snprintf(dur, sizeof dur, "%d:%02d", sec / 60, sec % 60);
		zcd_text_center(&g_cv, 40, 360, 276, dur, 2, COL_ACCENT);
	} else {
		zcd_text_center(&g_cv, 40, 360, 276, active ? "Car speakers" : "Incoming call", 2, COL_ACCENT);
	}
	if (!active) {
		zcd_round(&g_cv, 400, 120, 580, 190, 12, COL_OK, COL_OK);
		zcd_text_center(&g_cv, 400, 580, 146, "Answer", 2, COL_TEXT);
		add_hit(400, 120, 580, 190, "answer");
		zcd_round(&g_cv, 600, 120, 776, 190, 12, COL_BAD, COL_BAD);
		zcd_text_center(&g_cv, 600, 776, 146, "Decline", 2, COL_TEXT);
		add_hit(600, 120, 776, 190, "reject");
	} else if (g_keypad) {
		int r, c;
		const char *keys = "123456789*0#";
		for (r = 0; r < 4; r++)
			for (c = 0; c < 3; c++) {
				char lab[2] = { keys[r * 3 + c], 0 };
				char id[8];
				snprintf(id, sizeof id, "dtmf:%c", lab[0]);
				button(400 + c * 120, 70 + r * 70, 510 + c * 120, 130 + r * 70,
				       id, lab, NULL, 0);
			}
		button(400, 350, 580, 400, "keypad", "Close", NULL, 0);
		button(600, 350, 776, 400, "hang", "End", NULL, 0);
	} else {
		button(400, 100, 776, 156, "keypad", "Keypad", NULL, 0);
		button(400, 168, 776, 224, "transfer", "Transfer to phone", NULL, 0);
		zcd_round(&g_cv, 400, 236, 776, 300, 12, COL_BAD, COL_BAD);
		zcd_text_center(&g_cv, 400, 776, 258, "End call", 2, COL_TEXT);
		add_hit(400, 236, 776, 300, "hang");
		zcd_text(&g_cv, 400, 316, "Mic mute is not a verified host control.", 1, COL_MUTED);
	}
}

static void draw_fm(void)
{
	char freq[24], st[64];
	int i;

	header("FM Radio");
	snprintf(freq, sizeof freq, "%d.%d MHz", g_pref.freq / 100, (g_pref.freq / 10) % 10);
	zcd_text_center(&g_cv, 0, 800, 80, freq, 5, COL_TEXT);
	if (g_hw.fixture)
		snprintf(st, sizeof st, "Offline fixture, stereo baseline 106.7");
	else if (g_hw.have_fm)
		snprintf(st, sizeof st, "RSSI %d %s", g_hw.rssi, g_hw.stereo ? "Stereo" : "Mono");
	else
		snprintf(st, sizeof st, "Tuner status unread");
	zcd_text_center(&g_cv, 0, 800, 140, st, 2, COL_MUTED);
	button(40, 190, 260, 250, "fmdn", "- 0.1", NULL, 0);
	button(290, 190, 510, 250, "fmsave", preset_pick ? "Cancel" : "Save preset", NULL, 0);
	button(540, 190, 760, 250, "fmup", "+ 0.1", NULL, 0);
	button(40, 262, 260, 318, "fmseekdn", "Seek -", NULL, 0);
	button(290, 262, 510, 318, "fmscan", "Scan", NULL, 0);
	button(540, 262, 760, 318, "fmseekup", "Seek +", NULL, 0);
	for (i = 0; i < 4; i++) {
		char lab[16], id[12];
		snprintf(lab, sizeof lab, "%d.%d", g_pref.presets[i] / 100, (g_pref.presets[i] / 10) % 10);
		if (preset_pick)
			snprintf(lab, sizeof lab, "Save %d", i + 1);
		snprintf(id, sizeof id, "pre:%d", i);
		button(40 + i * 190, 334, 210 + i * 190, 394, id, lab, NULL, g_pref.freq == g_pref.presets[i]);
	}
}

static void fmt_bt_time(char *out, int n, int sec)
{
	if (sec < 0)
		snprintf(out, (size_t)n, "--:--");
	else
		snprintf(out, (size_t)n, "%d:%02d", sec / 60, sec % 60);
}

static void draw_bt(void)
{
	char elapsed[12], total[12], line[48];
	int dur = g_hw.bt_dur, pos = g_hw.bt_pos;
	int fill = 40;

	header("Bluetooth");
	zcd_round(&g_cv, 24, 60, 196, 232, 12, COL_BTN, COL_LINE);
	zcd_icon(&g_cv, 78, 104, 64, "Bluetooth", COL_ACCENT);
	zcd_text_center(&g_cv, 24, 196, 180, "No album art", 1, COL_MUTED);
	zcd_text_center(&g_cv, 24, 196, 198, "from this link", 1, COL_MUTED);
	zcd_text(&g_cv, 216, 68, (g_hw.bt == 3 || g_hw.bt == 5) ? "Connected" : "Disconnected",
		 2, COL_ACCENT);
	zcd_text(&g_cv, 216, 100, g_hw.title[0] ? g_hw.title : "Title unavailable", 2, COL_TEXT);
	zcd_text(&g_cv, 216, 128, g_hw.artist[0] ? g_hw.artist : "Artist unavailable", 2, COL_MUTED);
	zcd_text(&g_cv, 216, 156, g_hw.album[0] ? g_hw.album : "Album unavailable", 2, COL_MUTED);
	fmt_bt_time(elapsed, sizeof elapsed, pos);
	fmt_bt_time(total, sizeof total, dur);
	snprintf(line, sizeof line, "%s / %s", elapsed, total);
	zcd_text(&g_cv, 216, 188, line, 2, COL_TEXT);
	zcd_round(&g_cv, 216, 216, 760, 228, 6, COL_LINE, COL_LINE);
	if (dur > 0 && pos >= 0) {
		if (pos > dur)
			pos = dur;
		fill = 216 + (pos * 544) / dur;
		if (fill < 228)
			fill = 228;
		zcd_round(&g_cv, 216, 216, fill, 228, 6, COL_ACCENT, COL_ACCENT);
	}
	if (g_bt_ask[0]) {
		zcd_text(&g_cv, 40, 288, !strcmp(g_bt_ask,"88") ? "Play/Pause on connected phone?" :
			 !strcmp(g_bt_ask,"8A") ? "Next on connected phone?" : "Previous on connected phone?", 2, COL_ACCENT);
		button(40, 326, 384, 404, "btconfirm", "Confirm", NULL, 1);
		button(416, 326, 760, 404, "btcancel", "Cancel", NULL, 0);
		return;
	}
	button(40, 290, 260, 358, "btprev", "Prev", NULL, 0);
	button(290, 290, 510, 358, "btplay", "Play/Pause", NULL, 0);
	button(540, 290, 760, 358, "btnext", "Next", NULL, 0);
	button(40, 366, 260, 408, "btreconnect", "Reconnect", NULL, 0);
}

static void draw_media_src(const char *title, int present, const char *note)
{
	header(title);
	draw_list_item(80, "Device", present ? "Detected" : "Not detected", NULL);
	draw_list_item(136, "Playback", "Linux cabin audio unresolved", NULL);
	draw_list_item(192, "Library", "Diagnostic boot storage protected", NULL);
	zcd_text(&g_cv, 40, 260, note, 2, COL_MUTED);
}

static void draw_files(void)
{
	int match = mounted_media == (g_page == PG_USB ? 1 : 2);
	char label[42];

	header(g_page == PG_USB ? "USB" : "External SD");
	draw_list_item(64, "Format", "48 kHz stereo PCM WAV, 16 bit", NULL);
	draw_list_item(122, "Status", mounted_media && !match ? "Other device selected" : file_status, NULL);
	if (match && file_count) {
		snprintf(label, sizeof label, "%d/%d %.26s", selected_file + 1, file_count,
			 file_names[selected_file]);
		zcd_text(&g_cv, 30, 202, label, 2, COL_TEXT);
		if (!wav_pid) {
			button(26, 246, 240, 304, "fileprev", "Previous", NULL, 0);
			button(270, 246, 530, 304, "fileplay", "Play", NULL, 1);
			button(560, 246, 772, 304, "filenext", "Next", NULL, 0);
		}
	}
	if (!wav_pid)
		button(26, 326, 380, 395, "filescan", "Scan /Music", NULL, 0);
	if (mounted_media)
		button(400, 326, 772, 395, "fileeject", "Stop and eject", NULL, 0);
	zcd_text(&g_cv, 24, 400, "Linux speaker audio remains physically unconfirmed.", 1, COL_MUTED);
}

static void draw_sound(void)
{
	char v[16];

	header("Sound");
	snprintf(v, sizeof v, "%d", g_pref.volume);
	draw_list_item(60, "Volume 0-39", v, "volup");
	snprintf(v, sizeof v, "%d", g_pref.bass);
	draw_list_item(108, "Bass", v, "bass");
	snprintf(v, sizeof v, "%d", g_pref.treble);
	draw_list_item(156, "Treble", v, "treble");
	button(24, 208, 260, 260, "balpage", "Balance/Fade", NULL, 0);
	button(276, 208, 512, 260, "eqpage", "Equalizer", NULL, 0);
	button(528, 208, 776, 260, "loud", g_pref.loudness ? "Loudness On" : "Loudness Off", NULL, g_pref.loudness);
	button(24, 276, 400, 328, "mute", g_pref.mute ? "Unmute" : "Mute", NULL, g_pref.mute);
	button(416, 276, 776, 328, "neutral", "Reset to neutral", NULL, 0);
	button(24, 336, 400, 384, "fatest", "Factory Audio Test", NULL, 0);
	button(416, 336, 776, 384, "touchsnd",
	       g_pref.touch_sound == 0 ? "Touch sound Off" :
	       g_pref.touch_sound == 1 ? "Touch sound Low" :
	       g_pref.touch_sound == 2 ? "Touch sound Mid" : "Touch sound High",
	       NULL, g_pref.touch_sound);
	zcd_text(&g_cv, 24, 392, g_hw_err ? "Hardware apply failed. Settings were not confirmed." :
		 "AuxDevice volume 0-39. DAC gain stays separate.", 1, g_hw_err ? COL_BAD : COL_MUTED);
}

static void draw_eq(void)
{
	int i;

	header("Equalizer");
	for (i = 0; i < 4; i++) {
		char id[8];
		snprintf(id, sizeof id, "eq:%d", i);
		button(40, 70 + i * 70, 760, 128 + i * 70, id, EQ_NAME[i], NULL,
		       g_pref.eq == i && (i || (!g_pref.bass && !g_pref.treble)));
	}
}

static void draw_bal(void)
{
	char v[48];

	header("Balance and fade");
	zcd_round(&g_cv, 80, 80, 360, 340, 16, COL_PANEL, COL_LINE);
	zcd_text_center(&g_cv, 80, 360, 96, "FRONT", 2, COL_MUTED);
	zcd_text(&g_cv, 110, 150, "FL 0x80", 2, COL_ACCENT);
	zcd_text(&g_cv, 250, 150, "FR 0xA0", 2, COL_ACCENT);
	zcd_text(&g_cv, 110, 250, "RL 0xC0", 2, COL_ACCENT);
	zcd_text(&g_cv, 250, 250, "RR 0xE0", 2, COL_ACCENT);
	zcd_text_center(&g_cv, 80, 360, 310, "REAR", 2, COL_MUTED);
	snprintf(v, sizeof v, "Balance %d", g_pref.balance);
	button(400, 100, 760, 160, "bal-", v, NULL, 0);
	button(400, 176, 760, 236, "bal+", "Balance +", NULL, 0);
	snprintf(v, sizeof v, "Fade %d", g_pref.fade);
	button(400, 252, 760, 312, "fade-", v, NULL, 0);
	button(400, 328, 760, 388, "fade+", "Fade +", NULL, 0);
}

static void draw_settings_page(void)
{
	static const char *names[] = {
		"Sound", "Connections", "Display", "Clock", "Camera", "Vehicle",
		"Calls", "Diagnostics", "System", "Controls"
	};
	header("Settings");
	draw_tiles(names, 10);
}

static int write_pcm_wav(const char *path, int peak, int click)
{
	FILE *fp;
	unsigned char hdr[44];
	int rate = 48000, frames = click ? 1920 : 96000, i;
	unsigned data = (unsigned)frames * 4;

	fp = fopen(path, "wb");
	if (!fp)
		return -1;
	memset(hdr, 0, sizeof hdr);
	memcpy(hdr, "RIFF", 4);
	hdr[4] = (unsigned char)(36 + data);
	hdr[5] = (unsigned char)((36 + data) >> 8);
	hdr[6] = (unsigned char)((36 + data) >> 16);
	hdr[7] = (unsigned char)((36 + data) >> 24);
	memcpy(hdr + 8, "WAVEfmt ", 8);
	hdr[16] = 16;
	hdr[20] = 1;
	hdr[22] = 2;
	hdr[24] = (unsigned char)rate;
	hdr[25] = (unsigned char)(rate >> 8);
	hdr[26] = (unsigned char)(rate >> 16);
	hdr[27] = (unsigned char)(rate >> 24);
	hdr[28] = (unsigned char)(rate * 4);
	hdr[29] = (unsigned char)((rate * 4) >> 8);
	hdr[30] = (unsigned char)((rate * 4) >> 16);
	hdr[31] = (unsigned char)((rate * 4) >> 24);
	hdr[32] = 4;
	hdr[34] = 16;
	memcpy(hdr + 36, "data", 4);
	hdr[40] = (unsigned char)data;
	hdr[41] = (unsigned char)(data >> 8);
	hdr[42] = (unsigned char)(data >> 16);
	hdr[43] = (unsigned char)(data >> 24);
	if (fwrite(hdr, 1, 44, fp) != 44) {
		fclose(fp);
		return -1;
	}
	for (i = 0; i < frames; i++) {
		short sample = 0;
		unsigned char out[4];

		if (click) {
			double t = i / (double)rate;
			double ramp = i < 48 ? i / 48.0 : (frames - 1 - i) < 48 ? (frames - 1 - i) / 48.0 : 1.0;
			sample = (short)(peak * ramp * sin(6.283185307179586 * 880.0 * t));
		} else {
			static const int burst[][2] = { {100, 450}, {550, 900}, {1000, 1900} };
			int b, ms = i / 48;

			for (b = 0; b < 3; b++) {
				if (ms >= burst[b][0] && ms < burst[b][1]) {
					int start = burst[b][0] * 48;
					int size = (burst[b][1] - burst[b][0]) * 48;
					int k = i - start;
					double t = k / (double)rate;
					double ramp = k / 960.0;
					double tail = (size - 1 - k) / 960.0;
					double fade;

					if (tail < ramp)
						ramp = tail;
					if (ramp > 1)
						ramp = 1;
					fade = 0.5 - 0.5 * cos(3.141592653589793 * ramp);
					sample = (short)(peak * fade *
							 sin(6.283185307179586 * (550.0 * t + 525.0 * t * k / size)));
					break;
				}
			}
		}
		out[0] = (unsigned char)sample;
		out[1] = (unsigned char)((unsigned short)sample >> 8);
		out[2] = out[0];
		out[3] = out[1];
		if (fwrite(out, 1, 4, fp) != 4) {
			fclose(fp);
			return -1;
		}
	}
	return fclose(fp) ? -1 : 0;
}

static const char *fat_code_name(int code)
{
	static const char *names[] = { "A", "B", "C", "D", "E", "F", "G", "H", "I", "J" };

	if (code < 0 || code >= FAT_NCODES)
		return "A";
	return names[code];
}

static const char *fat_code_label(int code)
{
	static const char *labels[] = {
		"A factory media",
		"B stereo mixer",
		"C digital DVOL 40",
		"D priority DVOL 24",
		"E analog HPVOL 22",
		"F analog HPVOL 32",
		"G factory AUX",
		"H FM alone",
		"I FM + digital silence",
		"J FM + Linux tone"
	};

	if (code < 0 || code >= FAT_NCODES)
		return labels[0];
	return labels[code];
}

static void fat_profile_gain(int code, int *dvol, int *hpvol, const char **route)
{
	*dvol = 43;
	*hpvol = 20;
	*route = "dac";
	if (code == 1)
		*route = "mixer";
	else if (code == 2)
		*dvol = 40;
	else if (code == 3)
		*dvol = 24;
	else if (code == 4)
		*hpvol = 22;
	else if (code == 5)
		*hpvol = 32;
	else if (code == 6)
		*route = "aux";
	else if (code == 7)
		*route = "fm";
	else if (code == 8)
		*route = "fm-silence";
	else if (code == 9)
		*route = "fm-dac";
}

static int fat_elevated(int code)
{
	return code >= 2 && code <= 5;
}

static int fat_pcm_mode(int code)
{
	if (code == 7)
		return 0;
	if (code == 8)
		return 1;
	return 2;
}

static int fat_expected_frames(int code)
{
	return fat_pcm_mode(code) ? FAT_FRAMES : 0;
}

static int fat_strong_allowed(int code)
{
	return !fat_elevated(code) && fat_pcm_mode(code) == 2;
}

static const char *fat_strong_reason(int code)
{
	if (fat_elevated(code))
		return "PLAY STRONG unavailable: this profile already raises gain.";
	if (fat_pcm_mode(code) != 2)
		return "PLAY STRONG unavailable: this profile has no Linux tone.";
	return "PLAY STRONG uses a louder waveform at this profile gain.";
}

static const char *fat_phase_name(void)
{
	long long elapsed;
	int mode;

	if (!g_fat_att.started)
		return "READY";
	if (g_fat_att.interrupted)
		return "INTERRUPTED";
	if (g_fat_att.failed)
		return "FAILED";
	if (!g_fat_att.playing && g_fat_att.completed)
		return "COMPLETE";
	if (!g_fat_att.playing)
		return "READY";
	elapsed = g_fat_start_ms ? mono_ms() - g_fat_start_ms : 0;
	mode = fat_pcm_mode(g_fat_att.code);
	if (mode == 0)
		return elapsed < FAT_LISTEN_MS ? "LISTEN FM" : "COMPLETE";
	if (elapsed < 1000)
		return "SILENCE";
	if (elapsed < 4000)
		return mode == 1 ? "DIGITAL SILENCE" : "TONE 1";
	if (elapsed < 5000)
		return "SILENCE";
	if (elapsed < 7000)
		return mode == 1 ? "DIGITAL SILENCE" : "TONE 2";
	if (elapsed < 8000)
		return "FINAL SILENCE";
	return "COMPLETE";
}

static int write_fat_wav(const char *path, int peak, int silence_only)
{
	FILE *fp;
	unsigned char hdr[44];
	int rate = FAT_RATE, frames = FAT_FRAMES, i;
	unsigned data = (unsigned)frames * 4;

	fp = fopen(path, "wb");
	if (!fp)
		return -1;
	memset(hdr, 0, sizeof hdr);
	memcpy(hdr, "RIFF", 4);
	hdr[4] = (unsigned char)(36 + data);
	hdr[5] = (unsigned char)((36 + data) >> 8);
	hdr[6] = (unsigned char)((36 + data) >> 16);
	hdr[7] = (unsigned char)((36 + data) >> 24);
	memcpy(hdr + 8, "WAVEfmt ", 8);
	hdr[16] = 16;
	hdr[20] = 1;
	hdr[22] = 2;
	hdr[24] = (unsigned char)rate;
	hdr[25] = (unsigned char)(rate >> 8);
	hdr[26] = (unsigned char)(rate >> 16);
	hdr[27] = (unsigned char)(rate >> 24);
	hdr[28] = (unsigned char)(rate * 4);
	hdr[29] = (unsigned char)((rate * 4) >> 8);
	hdr[30] = (unsigned char)((rate * 4) >> 16);
	hdr[31] = (unsigned char)((rate * 4) >> 24);
	hdr[32] = 4;
	hdr[34] = 16;
	memcpy(hdr + 36, "data", 4);
	hdr[40] = (unsigned char)data;
	hdr[41] = (unsigned char)(data >> 8);
	hdr[42] = (unsigned char)(data >> 16);
	hdr[43] = (unsigned char)(data >> 24);
	if (fwrite(hdr, 1, 44, fp) != 44) {
		fclose(fp);
		return -1;
	}
	for (i = 0; i < frames; i++) {
		short sample = 0;
		unsigned char out[4];
		int ms = i / 48;

		if (!silence_only) {
			double freq = 0;
			int start = 0, size = 0;

			if (ms >= 1000 && ms < 4000) {
				freq = 440.0;
				start = 1000 * 48;
				size = 3000 * 48;
			} else if (ms >= 5000 && ms < 7000) {
				freq = 880.0;
				start = 5000 * 48;
				size = 2000 * 48;
			}
			if (freq > 0) {
				int k = i - start;
				double t = k / (double)rate;
				double ramp = k / 960.0;
				double tail = (size - 1 - k) / 960.0;
				double fade;

				if (tail < ramp)
					ramp = tail;
				if (ramp > 1)
					ramp = 1;
				fade = 0.5 - 0.5 * cos(3.141592653589793 * ramp);
				sample = (short)(peak * fade * sin(6.283185307179586 * freq * t));
			}
		}
		out[0] = (unsigned char)sample;
		out[1] = (unsigned char)((unsigned short)sample >> 8);
		out[2] = out[0];
		out[3] = out[1];
		if (fwrite(out, 1, 4, fp) != 4) {
			fclose(fp);
			return -1;
		}
	}
	return fclose(fp) ? -1 : 0;
}

static void fat_snap(const char *tag);

static void fat_read_playlog(void)
{
	FILE *fp = fopen("/tmp/zcd-ui/fat-play.log", "r");
	char line[200];

	if (!fp)
		return;
	while (fgets(line, sizeof line, fp)) {
		unsigned req = 0, acc = 0;

		if (sscanf(line, "ZCD_PLAY requested=%u accepted=%u", &req, &acc) == 2)
			g_fat_att.accepted = (int)acc;
		if (strstr(line, "xruns=")) {
			const char *xr = strstr(line, "xruns=");

			if (xr)
				g_fat_att.xruns = atoi(xr + 6);
		}
		if (strstr(line, "drain=OK"))
			g_fat_att.drain_ok = 1;
		if (strstr(line, "drain=FAIL") || strstr(line, "drain=fail"))
			g_fat_att.drain_ok = 0;
	}
	fclose(fp);
}

static void fat_finish_attempt(int status, int interrupted)
{
	g_fat_att.playing = 0;
	g_fat_att.exit_status = status;
	fat_read_playlog();
	if (g_fat_start_ms)
		g_fat_att.elapsed_ms = (int)(mono_ms() - g_fat_start_ms);
	if (interrupted) {
		g_fat_att.interrupted = 1;
		g_fat_att.completed = 0;
		g_fat_listen = 0;
		return;
	}
	if (g_fat_listen) {
		g_fat_att.completed = 1;
		g_fat_att.failed = 0;
		g_fat_att.drain_ok = 1;
		g_fat_listen = 0;
		fat_snap("after-listen");
		return;
	}
	if (status == 0 && g_fat_att.drain_ok && g_fat_att.accepted > 0) {
		g_fat_att.completed = 1;
		g_fat_att.failed = 0;
	} else {
		g_fat_att.failed = 1;
		g_fat_att.completed = 0;
	}
	fat_snap("after-pcm");
}

static void fat_apply_pending(void);

static void fat_reap_player(int interrupt)
{
	int st = 0;

	if (g_fat_listen && g_fat_att.playing) {
		if (interrupt) {
			fat_finish_attempt(1, 1);
			return;
		}
		if (!live_ok() || (g_fat_start_ms && mono_ms() - g_fat_start_ms >= FAT_LISTEN_MS)) {
			fat_finish_attempt(0, 0);
			fat_apply_pending();
		}
		return;
	}
	if (g_fat_pid <= 0) {
		if (interrupt && g_fat_att.playing)
			fat_finish_attempt(1, 1);
		return;
	}
	if (interrupt) {
		kill(g_fat_pid, SIGTERM);
		waitpid(g_fat_pid, &st, 0);
		g_fat_pid = 0;
		fat_finish_attempt(WIFEXITED(st) ? WEXITSTATUS(st) : 1, 1);
		return;
	}
	if (waitpid(g_fat_pid, &st, WNOHANG) > 0) {
		g_fat_pid = 0;
		fat_finish_attempt(WIFEXITED(st) ? WEXITSTATUS(st) : 1, 0);
		fat_apply_pending();
	}
}

static void fat_stop_player(void)
{
	fat_reap_player(1);
}

static void touch_reap(void)
{
	int st;

	if (g_touch_pid > 0 && waitpid(g_touch_pid, &st, WNOHANG) > 0)
		g_touch_pid = 0;
}

static int fat_apply_profile(int code)
{
	char cmd[220];

	if (!live_ok())
		return 0;
	snprintf(cmd, sizeof cmd,
		 "ZCD_FAT_SPEAKER=1 ZCD_AUDIO_TESTID=fat_speaker ZCD_LOGROOT=%s "
		 "/bin/sh /usr/diag/zcd-audio-func.sh fat-apply %s >/dev/null",
		 g_logdir, fat_code_name(code));
	return run_helper(cmd);
}

static int fat_inject(const char *name)
{
	const char *inj = getenv("ZCD_FAT_INJECT");

	return inj && !strcmp(inj, name);
}

static int fat_restore_gain(void)
{
	char cmd[220];

	fprintf(stderr, "CMD fat-restore plan-mute\n");
	if (fat_inject("gain"))
		return 1;
	if (!live_ok())
		return 0;
	snprintf(cmd, sizeof cmd,
		 "ZCD_FAT_SPEAKER=1 ZCD_AUDIO_TESTID=fat_speaker ZCD_LOGROOT=%s "
		 "/bin/sh /usr/diag/zcd-audio-func.sh fat-restore >/dev/null",
		 g_logdir);
	return run_helper(cmd);
}

static int gain_fault_blocks_unmute(void)
{
	if (!g_gain_fault)
		return 0;
	/* Active telephone audio stays available while ordinary playback is locked. */
	if (g_in_call && g_hw.call && g_hw.call_mode != 2)
		return 0;
	return 1;
}

static void gain_fault_hold(void)
{
	(void)mcu_send("audio", "83", "none");
	(void)aux_cmd("plan-mute");
}

static void gain_fault_begin(void)
{
	g_gain_fault = 1;
	g_gain_vol = g_pref.volume;
	g_gain_mute = g_pref.mute;
	snprintf(g_gain_source, sizeof g_gain_source, "%s", g_pref.source);
	g_pref.mute = 1;
	gain_fault_hold();
	g_hw_err = 1;
	pref_save();
	fprintf(stderr, "UI gain-fault lock source=%s vol=%d mute=%d\n",
		g_gain_source, g_gain_vol, g_gain_mute);
}

static int fat_try_gain_recover(void)
{
	if (!g_gain_fault)
		return 0;
	if (fat_restore_gain()) {
		gain_fault_hold();
		g_pref.mute = 1;
		g_hw_err = 1;
		return 1;
	}
	g_gain_fault = 0;
	g_pref.volume = g_gain_vol;
	g_pref.mute = g_gain_mute;
	snprintf(g_pref.source, sizeof g_pref.source, "%s",
		 g_gain_source[0] ? g_gain_source : g_pref.source);
	fprintf(stderr, "UI gain-fault recovered source=%s vol=%d mute=%d\n",
		g_pref.source, g_pref.volume, g_pref.mute);
	if (g_hw.call && g_hw.call_mode != 2) {
		g_call_route = 0;
		open_call_route();
	} else if (g_pref.mute) {
		gain_fault_hold();
		g_hw_err = 0;
	} else if (select_source(g_pref.source)) {
		g_pref.mute = 1;
		g_hw_err = 1;
		return 1;
	} else {
		g_hw_err = 0;
	}
	pref_save();
	return 0;
}

static void fat_record(const char *result);

static void fat_preserve_open_attempt(void)
{
	if (!g_fat_att.started || g_fat_att.classified || g_fat_att.playing)
		return;
	if (g_fat_att.interrupted)
		fat_record("interrupted");
	else if (g_fat_att.failed)
		fat_record("failed");
	else if (g_fat_att.completed)
		fat_record("unanswered");
}

static void fat_restore(void)
{
	int rc = 0;
	int gain_ok;

	if (g_fat_att.playing)
		fat_stop_player();
	else
		fat_reap_player(0);
	fat_preserve_open_attempt();
	if (!g_fat_owned)
		return;
	gain_ok = !fat_restore_gain();
	if (!gain_ok)
		rc = 1;
	g_pref.volume = g_fat_vol;
	g_pref.mute = g_fat_mute;
	g_pref.eq = g_fat_eq;
	g_pref.bass = g_fat_bass;
	g_pref.treble = g_fat_treble;
	g_pref.loudness = g_fat_loud;
	snprintf(g_pref.source, sizeof g_pref.source, "%s", g_fat_source);
	if (!gain_ok) {
		gain_fault_begin();
		fprintf(stderr, "UI factory audio gain restore failed; ordinary playback stays muted source=%s mute=%d\n",
			g_pref.source, g_pref.mute);
	} else if (g_gain_fault) {
		gain_fault_hold();
		g_pref.mute = 1;
	} else if (g_in_call || g_hw.call) {
		fprintf(stderr, "CMD fat-restore before-call source=%s vol=%d mute=%d\n",
			g_pref.source, g_pref.volume, g_pref.mute);
		if (g_hw.call && g_hw.call_mode != 2) {
			g_call_route = 0;
			open_call_route();
		}
	} else if (g_pref.mute) {
		if (mcu_send("audio", "83", "none") || aux_cmd("plan-mute"))
			rc = 1;
	} else if (select_source(g_pref.source)) {
		rc = 1;
	}
	g_fat_owned = 0;
	g_fat_prepared = 0;
	g_fat_listen = 0;
	g_fat_pending[0] = 0;
	if (rc)
		g_hw_err = 1;
	fprintf(stderr, "UI factory audio restore source=%s vol=%d mute=%d failed=%d\n",
		g_pref.source, g_pref.volume, g_pref.mute, rc);
}

static void fat_record(const char *result)
{
	FILE *fp;

	if (!g_fat_att.started || g_fat_att.classified)
		return;
	if (g_fat_att.playing)
		return;
	mkdir("/var/log/zcd-ui", 0755);
	fp = fopen("/var/log/zcd-ui/factory-audio.log", "a");
	if (fp) {
		fprintf(fp,
			"attempt=%u code=%s strength=%s route=%s dvol=%d mixer=%d hpvol=%d aux_vol=%d "
			"accepted=%d drain=%s xruns=%d elapsed_ms=%d exit=%d interrupted=%d failed=%d skipped=%d "
			"result=%s cabin=unconfirmed\n",
			g_fat_att.id, fat_code_name(g_fat_att.code),
			g_fat_att.strong ? "strong" : "normal", g_fat_att.route,
			g_fat_att.dvol, g_fat_att.mixer, g_fat_att.hpvol, g_fat_att.aux_vol,
			g_fat_att.accepted, g_fat_att.drain_ok ? "OK" : "FAIL",
			g_fat_att.xruns, g_fat_att.elapsed_ms,
			g_fat_att.exit_status, g_fat_att.interrupted, g_fat_att.failed,
			g_fat_att.skipped, result);
		fclose(fp);
	}
	g_fat_att.classified = 1;
}

static void fat_fail_restore(void)
{
	g_fat_att.failed = 1;
	g_fat_att.completed = 0;
	g_fat_att.playing = 0;
	if (!g_fat_att.classified)
		fat_record("failed");
	fat_restore();
}

static int fat_can_classify(void)
{
	return g_fat_att.started && g_fat_att.completed && !g_fat_att.interrupted &&
	       !g_fat_att.failed && !g_fat_att.skipped && !g_fat_att.classified &&
	       !g_fat_att.playing;
}

static void fat_snap(const char *tag)
{
	char cmd[240];

	if (!live_ok())
		return;
	snprintf(cmd, sizeof cmd,
		 "ZCD_FAT_SPEAKER=1 ZCD_AUDIO_TESTID=fat_speaker ZCD_LOGROOT=%s "
		 "/bin/sh /usr/diag/zcd-audio-func.sh fat-snap %s >/dev/null",
		 g_logdir, tag);
	(void)run_helper(cmd);
}

static void fat_apply_pending(void)
{
	if (!g_fat_pending[0] || !fat_can_classify())
		return;
	fat_record(g_fat_pending);
	g_fat_pending[0] = 0;
}

static int fat_prepare_route(int code)
{
	if (g_fat_prepared && g_fat_att.code == code)
		return 0;
	if (live_ok()) {
		if (!access("/usr/diag/zcd-gain-recover.sh", X_OK))
			(void)run_helper("/bin/sh /usr/diag/zcd-gain-recover.sh >/dev/null");
		g_pref.mute = 0;
		if (code >= 7)
			fm_ensure_open();
		if (fat_apply_profile(code))
			return -1;
		if (g_gain_fault) {
			gain_fault_hold();
			return -1;
		}
		fat_snap("after-prepare");
		if (mcu_send("audio", "84", "none"))
			return -1;
		usleep(FAT_SETTLE_US);
		fat_snap("after-unmute");
	}
	g_fat_prepared = 1;
	fprintf(stderr, "UI factory audio prepared code=%s route once unmute=0x84\n",
		fat_code_name(code));
	return 0;
}

static int fat_play(int strong)
{
	const char *path = strong ? "/tmp/zcd-ui/speaker-strong.wav" : "/tmp/zcd-ui/speaker-normal.wav";
	const char *route = "dac";
	pid_t pid;
	int dvol = 43, hpvol = 20;
	int reuse = g_fat_prepared && g_fat_owned && g_fat_att.code == g_fat_code;
	int mode;

	if (g_reverse || g_in_call)
		return -1;
	if (g_gain_fault && fat_try_gain_recover())
		return -1;
	if (strong && !fat_strong_allowed(g_fat_code)) {
		snprintf(g_fat_note, sizeof g_fat_note, "%s", fat_strong_reason(g_fat_code));
		fprintf(stderr, "UI factory audio refused strong signal code=%s reason=%s\n",
			fat_code_name(g_fat_code), g_fat_note);
		return -2;
	}
	g_fat_note[0] = 0;
	if (g_fat_att.playing)
		fat_stop_player();
	if (g_fat_att.started && !g_fat_att.classified) {
		if (g_fat_att.interrupted)
			fat_record("interrupted");
		else if (g_fat_att.failed)
			fat_record("failed");
		else if (g_fat_att.completed)
			fat_record("unanswered");
	}
	if (!g_fat_owned) {
		g_fat_vol = g_pref.volume;
		g_fat_mute = g_pref.mute;
		g_fat_eq = g_pref.eq;
		g_fat_bass = g_pref.bass;
		g_fat_treble = g_pref.treble;
		g_fat_loud = g_pref.loudness;
		snprintf(g_fat_source, sizeof g_fat_source, "%s", g_pref.source);
		g_fat_owned = 1;
	}
	(void)stop_playback();
	mkdir("/tmp/zcd-ui", 0755);
	mode = fat_pcm_mode(g_fat_code);
	if (mode && write_fat_wav(path, strong ? 16384 : 4000, mode == 1)) {
		fat_fail_restore();
		return -1;
	}
	fat_profile_gain(g_fat_code, &dvol, &hpvol, &route);
	memset(&g_fat_att, 0, sizeof g_fat_att);
	g_fat_att.id = ++g_fat_seq;
	g_fat_att.code = g_fat_code;
	g_fat_att.strong = strong;
	g_fat_att.dvol = dvol;
	g_fat_att.hpvol = hpvol;
	g_fat_att.mixer = 63 - dvol;
	g_fat_att.aux_vol = 20;
	snprintf(g_fat_att.route, sizeof g_fat_att.route, "%s", route);
	g_fat_att.started = 1;
	g_fat_pending[0] = 0;
	if (!reuse && fat_prepare_route(g_fat_code)) {
		fat_fail_restore();
		return -1;
	}
	if (reuse)
		fprintf(stderr, "UI factory audio replay keeps route code=%s\n",
			fat_code_name(g_fat_code));
	g_fat_start_ms = live_ok() ? mono_ms() : 0;
	if (!live_ok()) {
		if (fat_inject("fork") || fat_inject("exec") || fat_inject("abnormal")) {
			g_fat_att.exit_status = fat_inject("exec") ? 127 : 1;
			fat_fail_restore();
			return -1;
		}
		g_fat_att.accepted = fat_expected_frames(g_fat_code);
		g_fat_att.drain_ok = 1;
		g_fat_att.exit_status = 0;
		g_fat_att.completed = 1;
		g_fat_att.elapsed_ms = mode ? 8000 : FAT_LISTEN_MS;
		fprintf(stderr, "UI factory audio host play attempt=%u code=%s strength=%s dvol=%d hpvol=%d route=%s frames=%d\n",
			g_fat_att.id, fat_code_name(g_fat_code), strong ? "strong" : "normal",
			dvol, hpvol, route, g_fat_att.accepted);
		return 0;
	}
	if (!mode) {
		g_fat_listen = 1;
		g_fat_att.playing = 1;
		fat_snap("fm-listen");
		fprintf(stderr, "UI factory audio play attempt=%u code=%s strength=normal dvol=%d hpvol=%d route=%s listen=1\n",
			g_fat_att.id, fat_code_name(g_fat_code), dvol, hpvol, route);
		return 0;
	}
	unlink("/tmp/zcd-ui/fat-play.log");
	fat_snap("before-pcm");
	pid = fork();
	if (pid < 0) {
		fat_fail_restore();
		return -1;
	}
	if (!pid) {
		int fd = open("/tmp/zcd-ui/fat-play.log", O_WRONLY | O_CREAT | O_TRUNC, 0644);

		if (fd >= 0) {
			dup2(fd, 1);
			dup2(fd, 2);
			close(fd);
		}
		execl("/usr/diag/zcd-play", "zcd-play", path, (char *)NULL);
		_exit(127);
	}
	g_fat_pid = pid;
	g_fat_att.playing = 1;
	fprintf(stderr, "UI factory audio play attempt=%u code=%s strength=%s dvol=%d hpvol=%d route=%s\n",
		g_fat_att.id, fat_code_name(g_fat_code), strong ? "strong" : "normal",
		dvol, hpvol, route);
	return 0;
}

static void touch_feedback(void)
{
	static int cached = -1;
	const char *path = "/tmp/zcd-ui/touch.wav";
	int peak;
	pid_t pid;

	touch_reap();
	if (g_pref.touch_sound <= 0 || g_reverse || g_in_call || g_fat_owned)
		return;
	/* Linux mix with Bluetooth or FM is unverified. Do not steal the source. */
	if (strcmp(g_pref.source, "USB") && strcmp(g_pref.source, "SD Card"))
		return;
	if (g_pref.mute)
		return;
	peak = g_pref.touch_sound == 1 ? 1200 : g_pref.touch_sound == 2 ? 2400 : 4000;
	if (cached != g_pref.touch_sound) {
		if (write_pcm_wav(path, peak, 1))
			return;
		cached = g_pref.touch_sound;
	}
	if (!live_ok())
		return;
	if (g_touch_pid > 0)
		return;
	pid = fork();
	if (pid == 0) {
		execl("/usr/diag/zcd-play", "zcd-play", path, (char *)NULL);
		_exit(127);
	}
	if (pid > 0)
		g_touch_pid = pid;
}

static void draw_fatest(void)
{
	char line[96];
	int dvol = 43, hpvol = 20;
	const char *route = "dac";
	const char *status;

	fat_profile_gain(g_fat_code, &dvol, &hpvol, &route);
	header("Factory Audio Test");
	button(16, 52, 150, 108, "fatprev", "PREVIOUS", NULL, 0);
	button(158, 52, 292, 108, "fatnextp", "NEXT", NULL, 0);
	zcd_text(&g_cv, 304, 58, fat_code_label(g_fat_code), 2, COL_TEXT);
	snprintf(line, sizeof line, "DVOL %d mixer %d HPVOL %d  %s",
		 dvol, 63 - dvol, hpvol, fat_phase_name());
	zcd_text(&g_cv, 304, 84, line, 1, COL_MUTED);
	button(16, 114, 268, 170, "fatplayn", "PLAY", NULL, 0);
	button(276, 114, 528, 170, "fatreplay", "REPLAY", NULL, 0);
	button(536, 114, 784, 170, "fatstop", "STOP", NULL, 0);
	button(16, 176, 784, 216, "fatplays",
	       fat_strong_allowed(g_fat_code) ? "PLAY STRONG" : "PLAY STRONG UNAVAILABLE",
	       NULL, 0);
	button(16, 222, 392, 266, "fatclear", "HEARD CLEARLY", NULL, 0);
	button(408, 222, 784, 266, "fatfaint", "FAINT SOUND", NULL, 0);
	button(16, 272, 392, 316, "fatclick", "CLICK OR POP ONLY", NULL, 0);
	button(408, 272, 784, 316, "fatbuzz", "BUZZ OR INTERFERENCE", NULL, 0);
	button(16, 322, 392, 366, "fatsilent", "SILENT", NULL, 0);
	button(408, 322, 784, 366, "fatuncert", "UNCERTAIN", NULL, 0);
	if (g_fat_note[0])
		status = g_fat_note;
	else if (g_fat_att.playing)
		status = "Same route, gain and unmute stay on. Answer after playback.";
	else if (g_fat_att.interrupted)
		status = "Interrupted. This is not silence.";
	else if (g_fat_att.failed)
		status = "Playback failed. This is not silence.";
	else if (g_fat_att.started && !g_fat_att.classified)
		status = "Unanswered is not confirmed silence.";
	else
		status = fat_strong_reason(g_fat_code);
	zcd_text(&g_cv, 16, 372, status, 1, COL_MUTED);
	zcd_text(&g_cv, 16, 392, "Linux cabin audio remains unconfirmed.", 1, COL_MUTED);
}

#include "network.h"

static void render(void)
{
	static const char *media[] = { "FM Radio", "Bluetooth", "USB", "SD Card", "AUX", "AV In" };

	g_nhit = 0;
	colors();
	/* Home already fills its panels. Skip a blank full-screen flash on redraw. */
	if (g_page != PG_HOME)
		zcd_fill(&g_cv, 0, 0, 800, 480, COL_BG);
	else
		zcd_fill(&g_cv, 336, 0, 800, FOOT_Y, COL_BG);
	if (g_hw.fixture && (g_page == PG_INCOMING || g_page == PG_ACTIVE)) {
		/* Fixture call screens stay on the requested page. */
	}
	switch (g_page) {
	case PG_HOME:
		draw_home();
		break;
	case PG_PHONE:
		draw_phone();
		break;
	case PG_INCOMING:
		draw_call(0);
		break;
	case PG_ACTIVE:
		draw_call(1);
		break;
	case PG_AA:
		header("Android Auto");
		draw_list_item(64, "Android Auto", "Wired 800x480 / H.264", NULL);
		draw_list_item(112, "Runtime", (g_aa.checking && g_aa.pid) || aa_wifi_wait ? g_aa_progress : g_aa_note, NULL);
		draw_list_item(160, "USB", g_aa_devices, NULL);
		draw_list_item(208, "Projection", access("/etc/zcd-aa/allow-wired",F_OK) ?
		               "Off - checks only" : "Wired mode", NULL);
		draw_list_item(256, "Devices", g_aa_health, NULL);
		button(24,320,400,376,"aalaunch",g_aa.ready ? "Start wired" : (g_aa.pid || aa_wifi_wait) ? "Checking..." :
		       access("/etc/zcd-aa/allow-wired",F_OK) ? "Check runtime" : "Start wired",NULL,0);
		button(416,320,776,376,"aastop",(g_aa.pid || aa_wifi_wait) ? "Cancel" : "Back to Home",NULL,0);
		zcd_text(&g_cv,24,388,"Front port power unverified. Device count includes adapters. AOA is not projection.",1,COL_MUTED);
		break;
	case PG_MEDIA:
		header("Media");
		draw_tiles(media, 6);
		break;
	case PG_SETTINGS:
		draw_settings_page();
		break;
	case PG_FM:
		draw_fm();
		break;
	case PG_BT:
		draw_bt();
		break;
	case PG_USB:
	case PG_SD:
		draw_files();
		break;
	case PG_AUX:
		header("AUX");
		draw_list_item(80, "Line input", !strcmp(g_pref.source, "AUX") && !g_hw_err ?
			       "Factory source 0x41 selected" : "Physical AUX input unverified", "auxon");
		draw_list_item(136, "Playback", "Linux cabin audio unresolved", NULL);
		break;
	case PG_AV:
		draw_media_src("AV In", 0, "AV input remains unavailable until a verified handler exists.");
		break;
	case PG_SOUND:
		draw_sound();
		break;
	case PG_FATEST:
		draw_fatest();
		break;
	case PG_EQ:
		draw_eq();
		break;
	case PG_BAL:
		draw_bal();
		break;
	case PG_WIFI: draw_wifi(); break;
	case PG_PASS: draw_pass(); break;
	case PG_CONN:
		header("Connections");
		draw_list_item(72, "Name", g_hw.bt_name, NULL);
		draw_list_item(128, "Status", (g_hw.bt == 3 || g_hw.bt == 5) ? "Connected" : "Disconnected", NULL);
		draw_list_item(184, "Reconnect", "Observed from MCU state", NULL);
		draw_list_item(240, "Pairing", "Managed on the phone", NULL);
		button(24,296,776,348,"network","Wi-Fi networks and SSH",NULL,0);
		draw_list_item(352, "Archer T3U", wifi_status(&wifi), NULL);
		break;
	case PG_DISPLAY:
		header("Display");
		{
			char level[64];
			snprintf(level,sizeof level,"%s   %d%%",g_pref.daynight==0?"Auto":
			         g_pref.daynight==2?"Night":"Day",active_brightness());
			draw_list_item(92, "Brightness / Day & Night", level, "daynight");
		}
		draw_list_item(152, "Accent", g_pref.accent == 1 ? "Amber" : g_pref.accent == 2 ? "Mint" : "Cyan", "accent");
		draw_list_item(200, "Toyota startup logo", g_pref.toyota_logo ? "On" : "Off", "logo");
		draw_list_item(248, "Touch calibration", "Four corners; invert_x recovery", "touchcal");
		button(24,310,776,382,"brightreset","Restore Auto  100% day / 80% night",NULL,0);
		break;
	case PG_CLOCK:
		header("Clock");
		{
			char now[24];
			int hour = g_hw.hour;
			const char *ampm = "AM";

			if (!g_hw.have_clock && !g_hw.fixture)
				snprintf(now, sizeof now, "--:--:--");
			else if (!g_pref.hour24) {
				ampm = hour >= 12 ? "PM" : "AM";
				hour %= 12;
				if (!hour)
					hour = 12;
				snprintf(now, sizeof now, "%d:%02d:%02d %s", hour, g_hw.minute,
					 g_hw.second, ampm);
			} else {
				snprintf(now, sizeof now, "%02d:%02d:%02d", g_hw.hour, g_hw.minute,
					 g_hw.second);
			}
			zcd_text_center(&g_cv, 0, 800, 50, now, 2, COL_TEXT);
			if (g_hw.have_clock || g_hw.fixture) {
				static const char *wd[] = { "SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT" };
				static const char *mo[] = { "JAN", "FEB", "MAR", "APR", "MAY", "JUN",
							    "JUL", "AUG", "SEP", "OCT", "NOV", "DEC" };
				char full[32];
				int wday = weekday(g_hw.year, g_hw.month, g_hw.day);

				snprintf(full, sizeof full, "%s, %s %d, %d", wd[wday],
					 (g_hw.month >= 1 && g_hw.month <= 12) ? mo[g_hw.month - 1] : "---",
					 g_hw.day, g_hw.year);
				zcd_text_center(&g_cv, 0, 800, 68, full, 2, COL_ACCENT);
			}
		}
		draw_list_item(96, "Time source",
			       g_hw.clock_kind == 2 ? "Phone" :
			       g_hw.clock_kind == 3 ? "Manual" :
			       g_hw.clock_kind == 1 ? "MCU" :
			       g_hw.clock_kind == 4 ? "System" : "Unset", NULL);
		draw_list_item(140, "24-hour clock", g_pref.hour24 ? "On" : "Off", "hour24");
		draw_list_item(184, "Show date", g_pref.show_date ? "On" : "Off", "showdate");
		draw_list_item(228, "Manual clock", g_pref.clock_manual ? "On" : "Off", "manclock");
		button(24, 276, 168, 324, "hour+", "Hour +", NULL, 0);
		button(180, 276, 324, 324, "min+", "Min +", NULL, 0);
		button(336, 276, 480, 324, "day+", "Day +", NULL, 0);
		button(492, 276, 636, 324, "mon+", "Month +", NULL, 0);
		button(648, 276, 776, 324, "year+", "Year +", NULL, 0);
		button(24, 332, 168, 380, "hour-", "Hour -", NULL, 0);
		button(180, 332, 324, 380, "min-", "Min -", NULL, 0);
		button(336, 332, 480, 380, "day-", "Day -", NULL, 0);
		button(492, 332, 636, 380, "mon-", "Month -", NULL, 0);
		button(648, 332, 776, 380, "year-", "Year -", NULL, 0);
		break;
	case PG_CAM:
		header("Camera");
		draw_list_item(72, "Live preview", "Uses 0105R2 camera renderer", "camprev");
		draw_list_item(128, "Reverse detection",
			       g_reverse ? "Reverse: PE11 low" : "PE11 low in Reverse", NULL);
		draw_list_item(184, "Parking guidelines", "Embedded in camera video", NULL);
		draw_list_item(240, "Camera diagnostics", "HOME Settings Diagnostics", NULL);
		break;
	case PG_VEH:
		header("Vehicle");
		draw_list_item(72, "Profile", "2007 Toyota Highlander", NULL);
		draw_list_item(128, "Headlights",
			       !g_lights.available || g_lights.stable < 0 ? "Waiting for sensor" :
			       g_head_on ? "ON" : "OFF", NULL);
		draw_list_item(184, "Reverse", "PE11 low in Reverse", NULL);
		draw_list_item(240, "Steering", "No angle source", NULL);
		draw_list_item(296, "Illustration", "Neutral; no decorative live arrows", NULL);
		break;
	case PG_CALLS:
		header("Phone");
		draw_list_item(72, "Call volume", "Uses factory 0-39 range", NULL);
		draw_list_item(128, "Caller identification", "MCU 0x15/0x19 when present", NULL);
		draw_list_item(184, "Music restoration", "Previous source restored after call", NULL);
		draw_list_item(240, "Microphone", "Factory Bluetooth route; no host mic mute", NULL);
		break;
	case PG_DIAG:
		header("Diagnostics");
		draw_list_item(72, "Remaining checks", "Review and finish", "startdiag");
		draw_list_item(128, "Linux Audio", "Factory Gain Comparison", "startgain");
		draw_list_item(184, "Hardware ownership", "Transferred on entry", NULL);
		draw_list_item(220, "Front Panel and Headlights", "Learn, calibrate, live status", "paneldiag");
		button(24, 276, 776, 328, "startdiag", "Open diagnostics", NULL, 1);
		button(24, 340, 776, 392, "home", "RETURN TO HOME", NULL, 0);
		break;
	case PG_SYS:
		header("System");
		draw_list_item(56, "Build", BUILD_ID, NULL);
		draw_list_item(100, "Hardware", "7023B ZCD7106 V129.49", NULL);
		draw_list_item(144, "MCU UART", "Service owns ttyS2 460800", NULL);
		draw_list_item(188, "Recovery", "Diagnostic boot if UI fails", NULL);
		button(24, 244, 400, 296, "savelogs", "Save logs", NULL, 0);
		button(416, 244, 776, 296, "safeshut", "Save and shut down", NULL, 0);
		button(24, 312, 400, 364, "resetpref", "Reset preferences", NULL, 0);
		button(416, 312, 776, 364, "home", "RETURN TO HOME", NULL, 0);
		break;
	case PG_TOUCHCAL:
		header("Touch calibration");
		zcd_text(&g_cv, 24, 64, g_cal_step == 0 ? "Tap top-left" :
			 g_cal_step == 1 ? "Tap top-right" :
			 g_cal_step == 2 ? "Tap bottom-left" : "Tap bottom-right", 2, COL_TEXT);
		button(24, 120, 200, 200, "caltl", "TL", NULL, g_cal_step == 0);
		button(600, 120, 776, 200, "caltr", "TR", NULL, g_cal_step == 1);
		button(24, 280, 200, 360, "calbl", "BL", NULL, g_cal_step == 2);
		button(600, 280, 776, 360, "calbr", "BR", NULL, g_cal_step == 3);
		button(240, 200, 560, 260, "calreset", "Restore invert_x 1", NULL, 0);
		break;
	case PG_PANEL:
		header("Panel capture");
		draw_list_item(64, "Mode", "Observe-only. No invented events.", NULL);
		draw_list_item(112, "NEXT / PREV", "Three short, double, 1s and 3s holds", NULL);
		draw_list_item(160, "Knob push", "Do not assume mute code 0x0B", NULL);
		draw_list_item(208, "MODE/HOME/POWER", "Short presses only until logs saved", NULL);
		draw_list_item(256, "Production map", "Conservative until physically confirmed", NULL);
		break;
	case PG_CONTROLS:
		header("Controls");
		draw_list_item(56, "Button Mapping", "NEXT PREVIOUS knob MODE remote", "map");
		draw_list_item(104, "Knob mode", g_pref.knob_mode ? "Factory SEL cycle" : "Highlander", "knobmode");
		draw_list_item(152, "MODE short press", g_pref.mode_short ? "Cycle sources" : "Home", "modeshort");
		draw_list_item(200, "Knob push", "Mute until a learned mapping exists", NULL);
		draw_list_item(248, "Knob hold", "Sound settings; reassign in mapping", NULL);
		draw_list_item(296, "Restore defaults", "Clears learned mappings", "mapreset");
		break;
	case PG_MAP:
		header("Button Mapping");
		button(24, 52, 392, 94, "learn:1", "NEXT short", NULL, 0);
		button(408, 52, 776, 94, "learn:9", "NEXT hold", NULL, 0);
		button(24, 96, 392, 138, "learn:2", "PREVIOUS short", NULL, 0);
		button(408, 96, 776, 138, "learn:10", "PREVIOUS hold", NULL, 0);
		draw_list_item(140, "Knob push", "Not defaulted to index 0x0B", "learn:3");
		draw_list_item(184, "Knob hold", "Learn after three stable holds", "learn:4");
		draw_list_item(228, "MODE/HOME/POWER", "One physical button", "learn:5");
		draw_list_item(272, "External remote", "Optional accessory; separate test", "learn:6");
		button(24, 324, 250, 372, "mapreset", "Restore defaults", NULL, 0);
		button(266, 324, 500, 372, "mapclear", "Clear learned", NULL, 0);
		button(516, 324, 776, 372, "maptest", "Test last mapping", NULL, 0);
		zcd_text(&g_cv, 24, 388, "PREVIOUS 0x03/0x13 = 0x215. NEXT 0x04/0x14 = 0x216.", 1, COL_MUTED);
		zcd_text(&g_cv, 24, 408, "Learn knob push, MODE/HOME/POWER, and unresolved holds.", 1, COL_MUTED);
		break;
	case PG_LEARN:
		header("Button learning");
		zcd_text(&g_cv, 24, 64, zcd_role_name(g_learn_role), 2, COL_TEXT);
		zcd_text(&g_cv, 24, 96, zcd_role_is_hold(g_learn_role) ?
			"Hold 1 second, release. Do this 3 times." : "Tap 3 times. Release between taps.", 2, COL_MUTED);
		{
			char nbuf[48];
			snprintf(nbuf, sizeof nbuf, "Captured %d / 3", g_learn_n);
			zcd_text(&g_cv, 24, 128, nbuf, 2, COL_ACCENT);
		}
		zcd_text(&g_cv, 24, 164, g_learn_note[0] ? g_learn_note : "Waiting for a stable unique event", 1, COL_MUTED);
		zcd_text(&g_cv, 24, 196, "MCU, factory action, Linux, GPIO, ADC and duration are saved.", 1, COL_MUTED);
		button(24, 240, 380, 292, "learnok", "Save mapping", NULL, g_learn_ok);
		button(400, 240, 776, 292, "maptest", "Test production action", NULL, 0);
		break;
	case PG_DAYNIGHT:
		header("Automatic Day/Night");
		draw_list_item(90,"Mode",g_pref.daynight==0?"Automatic":
		               g_pref.daynight==2?"Always Night":"Always Day","dnmode");
		for (int i=0;i<2;i++) {
			int y=142+60*i, v=i?g_pref.night_bri:g_pref.day_bri;
			zcd_text(&g_cv,32,y+16,i?"Night":"Day",2,COL_TEXT);
			button(210,y,388,y+54,i?"n70":"d70","70%",NULL,v==70);
			button(400,y,578,y+54,i?"n80":"d80","80%",NULL,v==80);
			button(590,y,776,y+54,i?"n100":"d100","100%",NULL,v==100);
		}
		draw_list_item(264,"Headlight calibration",
		               !g_lights.available?"Optional":
		               g_lights.stable==ZCD_LIGHT_ON?"Lights ON":
		               g_lights.stable==ZCD_LIGHT_OFF?"Lights OFF":"Settling","headcal");
		button(24,322,776,390,"brightreset","Restore Auto  100% day / 80% night",NULL,0);
		break;
	case PG_HEADCAL:
		header("Headlight calibration");
		zcd_text(&g_cv, 24, 60, zcd_cal_prompt(g_cal.stage), 2, COL_TEXT);
		zcd_text(&g_cv, 24, 96, g_cal.note, 1, COL_MUTED);
		{
			char sbuf[80];
			snprintf(sbuf, sizeof sbuf, "ADC %d  lights %s", g_lights.adc,
				 g_lights.stable == ZCD_LIGHT_ON ? "ON" :
				 g_lights.stable == ZCD_LIGHT_OFF ? "OFF" : "unknown");
			zcd_text(&g_cv, 24, 124, sbuf, 2, COL_ACCENT);
		}
		button(24, 168, 380, 220, "calnext", "Next stage", NULL, 1);
		button(400, 168, 776, 220, "calobs", "Start over", NULL, 0);
		button(24, 236, 776, 288, "calauto", "Enable automatic day/night", NULL, g_cal.ok);
		zcd_text(&g_cv, 24, 308, "Rejects knob or button false headlight ON.", 1, COL_MUTED);
		break;
	case PG_PANELDIAG:
		header("Front Panel and Headlights");
		draw_list_item(52, "MCU panel", g_mcu_seen ? "Events seen" : "No 0x10/0x11 in saved logs", NULL);
		draw_list_item(96, "Learned maps", g_nmap ? "Present" : "None; factory candidates only", NULL);
		draw_list_item(140, "Headlight ADC",
			       g_lights.available ? "Factory classifier with debounce" : "Unavailable", NULL);
		draw_list_item(184, "Calibration", g_pref.lights_cal ? "Accepted" : "Not confirmed", "headcal");
		draw_list_item(228, "Button Mapping", "Three-press guided learning", "map");
		button(24, 284, 250, 332, "startdiag", "Remaining checks", NULL, 0);
		button(266, 284, 500, 332, "home", "RETURN TO HOME", NULL, 0);
		button(516, 284, 776, 332, "back", "BACK", NULL, 0);
		zcd_text(&g_cv, 24, 348, "STOP BACK SKIP FINISH stay in the diagnostic runner.", 1, COL_MUTED);
		break;
	case PG_POWER:
		header("Power");
		zcd_text(&g_cv, 24, 72, "Standby menu. Identification never shuts down.", 2, COL_TEXT);
		button(24, 140, 776, 196, "safeshut", "Save and shut down", NULL, 0);
		button(24, 216, 776, 272, "home", "Cancel", NULL, 0);
		break;
	case PG_CONTACTS:
		header("Contacts");
		draw_list_item(80, "Contacts", "Unavailable until MCU 0x90 returns data", NULL);
		break;
	case PG_RECENTS:
		header("Recents");
		draw_list_item(80, "Recent calls", "Unavailable until MCU 0x91 returns data", NULL);
		break;
	}
	footer();
	if (g_pressing && g_press_id[0]) {
		int i;

		for (i = 0; i < g_nhit; i++) {
			if (!strcmp(g_hits[i].id, g_press_id)) {
				zcd_round(&g_cv, g_hits[i].x0, g_hits[i].y0, g_hits[i].x1, g_hits[i].y1,
					  8, COL_BTN, COL_ACCENT);
				break;
			}
		}
	}
	zcd_present(&g_cv);
}

static const char *hit_at(int x, int y)
{
	int i;

	for (i = g_nhit - 1; i >= 0; i--)
		if (zcd_hit(x, y, g_hits[i].x0, g_hits[i].y0, g_hits[i].x1, g_hits[i].y1))
			return g_hits[i].id;
	/* Saved 0107R2 misses sat just below Back and Home. Ordinary hits win first. */
	for (i = 0; i < g_nhit; i++) {
		if (!strcmp(g_hits[i].id, "back") && x < 168 && y < 88)
			return "back";
		if (!strcmp(g_hits[i].id, "home") && x >= 632 && y < 88)
			return "home";
	}
	return "";
}

static enum page page_from_name(const char *n)
{
	if (!strcmp(n, "home"))
		return PG_HOME;
	if (!strcmp(n, "phone"))
		return PG_PHONE;
	if (!strcmp(n, "aa"))
		return PG_AA;
	if (!strcmp(n, "media"))
		return PG_MEDIA;
	if (!strcmp(n, "settings"))
		return PG_SETTINGS;
	if (!strcmp(n, "fm"))
		return PG_FM;
	if (!strcmp(n, "bt"))
		return PG_BT;
	if (!strcmp(n, "usb"))
		return PG_USB;
	if (!strcmp(n, "sd"))
		return PG_SD;
	if (!strcmp(n, "aux"))
		return PG_AUX;
	if (!strcmp(n, "av"))
		return PG_AV;
	if (!strcmp(n, "sound"))
		return PG_SOUND;
	if (!strcmp(n, "eq"))
		return PG_EQ;
	if (!strcmp(n, "balance"))
		return PG_BAL;
	if (!strcmp(n,"wifi")) return PG_WIFI;
	if (!strcmp(n,"password")) return PG_PASS;
	if (!strcmp(n, "conn"))
		return PG_CONN;
	if (!strcmp(n, "display"))
		return PG_DISPLAY;
	if (!strcmp(n, "clock"))
		return PG_CLOCK;
	if (!strcmp(n, "camera"))
		return PG_CAM;
	if (!strcmp(n, "vehicle"))
		return PG_VEH;
	if (!strcmp(n, "calls"))
		return PG_CALLS;
	if (!strcmp(n, "diag"))
		return PG_DIAG;
	if (!strcmp(n, "system"))
		return PG_SYS;
	if (!strcmp(n, "incoming"))
		return PG_INCOMING;
	if (!strcmp(n, "active"))
		return PG_ACTIVE;
	if (!strcmp(n, "contacts"))
		return PG_CONTACTS;
	if (!strcmp(n, "recents"))
		return PG_RECENTS;
	if (!strcmp(n, "touchcal"))
		return PG_TOUCHCAL;
	if (!strcmp(n, "panel"))
		return PG_PANEL;
	if (!strcmp(n, "controls"))
		return PG_CONTROLS;
	if (!strcmp(n, "map") || !strcmp(n, "mapping"))
		return PG_MAP;
	if (!strcmp(n, "learn"))
		return PG_LEARN;
	if (!strcmp(n, "daynight"))
		return PG_DAYNIGHT;
	if (!strcmp(n, "headcal"))
		return PG_HEADCAL;
	if (!strcmp(n, "paneldiag"))
		return PG_PANELDIAG;
	if (!strcmp(n, "power"))
		return PG_POWER;
	if (!strcmp(n, "fatest"))
		return PG_FATEST;
	if (!strcmp(n, "nightlights"))
		return PG_HOME;
	return PG_HOME;
}

static void cycle_source(void)
{
	static const char *src[] = { "FM Radio", "Bluetooth", "USB", "SD Card", "AUX" };
	int i, cur = 0;

	for (i = 0; i < 5; i++)
		if (!strcmp(g_pref.source, src[i]))
			cur = i;
	(void)select_source(src[(cur + 1) % 5]);
}

/* Press selects a setting. Only rotation changes its value. */
static void apply_sel(void)
{
	enum page target = g_sel >= 7 ? PG_DISPLAY :
		g_sel == 4 ? PG_EQ : (g_sel == 2 || g_sel == 3) ? PG_BAL : PG_SOUND;
	if (g_page != target) go(target);
}

static void apply_panel_role(int role, int hold)
{
	if (g_page == PG_LEARN)
		return;
	/* A learned NEXT or PREVIOUS hold reuses the existing direction action. */
	if ((role == ZCD_ROLE_NEXT && !hold) || (role == ZCD_ROLE_NEXT_HOLD && hold)) {
		if (!strcmp(g_pref.source, "FM Radio"))
			action("fmseekup", 0);
		else if (!strcmp(g_pref.source, "USB") || !strcmp(g_pref.source, "SD Card"))
			action("filenext", 0);
		else
			action("btnext", 0);
	} else if ((role == ZCD_ROLE_PREV && !hold) || (role == ZCD_ROLE_PREV_HOLD && hold)) {
		if (!strcmp(g_pref.source, "FM Radio"))
			action("fmseekdn", 0);
		else if (!strcmp(g_pref.source, "USB") || !strcmp(g_pref.source, "SD Card"))
			action("fileprev", 0);
		else
			action("btprev", 0);
	} else if (role == ZCD_ROLE_VOL_UP && !hold) {
		action("volup", 0);
	} else if (role == ZCD_ROLE_VOL_DOWN && !hold) {
		if (g_pref.volume > 0) {
			g_pref.volume--;
			if (apply_volume())
				g_pref.volume++;
			else
				pref_save();
		}
	} else if (role == ZCD_ROLE_KNOB_PUSH && !hold) {
		if (g_pref.knob_mode) {
			g_sel = zcd_sel_next(g_sel, g_pref.eq);
			if (g_sel > 7) g_sel = g_pref.eq ? 2 : 0;
			apply_sel();
		} else {
			action("mute", 0);
		}
	} else if ((role == ZCD_ROLE_KNOB_PUSH || role == ZCD_ROLE_KNOB_HOLD) && hold) {
		go(PG_SOUND);
	} else if (role == ZCD_ROLE_MODE && !hold) {
		if (g_pref.mode_short)
			cycle_source();
		else
			home();
	} else if (role == ZCD_ROLE_MODE && hold) {
		if (g_page != PG_LEARN && g_page != PG_PANEL && g_page != PG_PANELDIAG)
			go(PG_POWER);
	}
}

static int panel_role(unsigned type,unsigned index,unsigned host,int hold)
{
	int mapped = 0;
	for (int i=0;i<g_nmap;i++) {
		struct zcd_panel_map *m=&g_maps[i];
		if (m->type!=type || m->index!=index || !m->stable || m->host!=host) continue;
		mapped = 1;
		if (zcd_role_pair(m->role)!=ZCD_ROLE_NONE && zcd_role_is_hold(m->role)!=!!hold) continue;
		return m->role;
	}
	if (mapped || hold) return ZCD_ROLE_NONE;
	/* Only short, matched profile-zero track keys. Never guess a physical
	 * knob or power action from a raw ADC value or a mute code. */
	if (type < 2 && index < 32 && zcd_factory_host(type,index)==host) {
		if (host == 0x215) return ZCD_ROLE_PREV;
		if (host == 0x216) return ZCD_ROLE_NEXT;
	}
	return zcd_map_role(NULL,0,type,index,host);
}

static int role_has_saved_mapping(int role)
{
	int i;

	if (!role)
		return 0;
	for (i = 0; i < g_nmap; i++) {
		struct zcd_panel_map *m = &g_maps[i];

		if (!m->stable)
			continue;
		if (m->role == role || zcd_role_pair(m->role) == role)
			return 1;
	}
	return 0;
}

static void learn_log(const char *why)
{
	FILE *fp;
	const char *path = getenv("ZCD_UI_LEARNLOG");

	if (!path || !path[0])
		path = "/var/log/zcd-ui/learn.log";
	fp = fopen(path, "a");
	if (!fp)
		return;
	fprintf(fp, "learn fail role=%d %s linux=%d gpio=%d adc=%d\n",
		g_learn_role, why, g_learn_linux, g_learn_gpio, g_learn_adc);
	fclose(fp);
}

static void learn_capture(unsigned char index, unsigned host, long long held)
{
	if (g_page != PG_LEARN || !g_learn_role)
		return;
	if (!host && !g_learn_linux) {
		snprintf(g_learn_note,sizeof g_learn_note,"Need a Linux media key or MCU event.");
		learn_log("adc-gpio-only");
		return;
	}
	if (held<20 || held>10000 || (held>=ZCD_PANEL_HOLD_MS)!=zcd_role_is_hold(g_learn_role)) {
		g_learn_n=g_learn_ok=0;
		snprintf(g_learn_note,sizeof g_learn_note,"Wrong press length. Try again.");
		learn_log("wrong-press-length");
		return;
	}
	if (g_learn_n && (g_learn_index!=index || g_candidate_type!=g_learn_type || host!=g_learn_host)) {
		snprintf(g_learn_note, sizeof g_learn_note, "Index changed; restart the three presses");
		g_learn_n = 0;
		g_learn_ok = 0;
		learn_log("index-changed");
		return;
	}
	g_candidate_type=g_learn_type;
	g_learn_index = index;
	g_learn_host = host;
	g_learn_dur = (int)held;
	g_learn_n++;
	snprintf(g_learn_note, sizeof g_learn_note,
		 "cmd=10 type=%u index=%02X host=%03X linux=%d gpio=%d adc=%d held=%lld",
		 g_learn_type, index, host, g_learn_linux, g_learn_gpio, g_learn_adc, held);
	if (g_learn_n<3) return;
	g_learn_n=3;
	g_learn_ok=0;
	for (int i=0;i<g_nmap;i++) {
		struct zcd_panel_map *m=&g_maps[i];
		if (m->role==g_learn_role) {
			snprintf(g_learn_note,sizeof g_learn_note,"Already saved. Clear mappings to start over.");
			learn_log("already-saved");
			return;
		}
		if (m->type!=g_candidate_type || m->index!=index) continue;
		if (zcd_role_pair(m->role)==g_learn_role) continue;
		snprintf(g_learn_note,sizeof g_learn_note,"Button already used. Pick another.");
		learn_log("button-used");
		return;
	}
	g_learn_ok=1;
	snprintf(g_learn_note,sizeof g_learn_note,"3 matches. Tap Save mapping. type=%u index=%02X host=%03X",
		 g_candidate_type, index, host);
}

static int consume_panel(void)
{
	FILE *fp = fopen("/tmp/zcd-ui-panel", "r");
	char line[192];
	int dirty = 0;
	if (!fp)
		return dirty;
	if (g_panel_off > 0)
		fseek(fp, g_panel_off, SEEK_SET);
	while (fgets(line, sizeof line, fp)) {
		unsigned seq = 0, type = 0, index = 0, host = 0;
		long long ms = 0, held = -1;
		char cmd[16], edge[16];
		int linux_code = 0, gpio = -1, adc = -1, idle = -1;

		g_panel_off = ftell(fp);
		int key=sscanf(line,"%u %lld key %u %u %x %15s held=%lld linux=%d gpio=%d adc=%d idle=%d",
			&seq,&ms,&type,&index,&host,edge,&held,&linux_code,&gpio,&adc,&idle)==11;
		if (key || sscanf(line,"%u %lld act %u %u %x %15s held=%lld",
			   &seq,&ms,&type,&index,&host,edge,&held)==7) {
			if ((int)seq<=g_panel_seq || type>4 || index>255 || !host ||
			    ms>mono_ms() || mono_ms()-ms>500 || held<20) {
				if (g_page==PG_LEARN && (int)seq>g_panel_seq)
					learn_log("stale-or-invalid-key-act");
				continue;
			}
			g_panel_seq=(int)seq;
			if (!key) g_mcu_seen=1;
			if (g_page==PG_LEARN) {
				if (ms-held<g_learn_start || ms-g_last_learn<120) continue;
				g_last_learn=ms;
				g_learn_type=type;
				if (key) {
					g_learn_linux=linux_code;g_learn_gpio=gpio;
					g_learn_adc=adc;g_learn_idle=idle;
				}
				learn_capture(index,host,held);
			} else if (g_page!=PG_HEADCAL && g_page!=PG_PANELDIAG) {
				int hold=!strcmp(edge,"hold");
				apply_panel_role(panel_role(type,index,host,hold),hold);
			}
			dirty=1;
			continue;
		}
		if (sscanf(line, "%u %lld %15s %u %u %x %15s linux=%d gpio=%d adc=%d idle=%d",
			   &seq, &ms, cmd, &type, &index, &host, edge,
			   &linux_code, &gpio, &adc, &idle) >= 6) {
			if ((int)seq <= g_panel_seq)
				continue;
			if (ms > mono_ms() || mono_ms() - ms > 500) {
				learn_log("stale-mcu-edge");
				continue;
			}
			g_panel_seq = (int)seq;
			/* 0x1C is unclassified evidence and never feeds button learning. */
			if (strcmp(cmd, "10") && strcmp(cmd, "11"))
				continue;
			g_mcu_seen = 1;

			g_learn_linux = linux_code;
			g_learn_gpio = gpio;
			g_learn_adc = adc;
			g_learn_idle = idle;
			if (!strcmp(edge, "repeat"))
				g_learn_repeats++;
		}
	}
	fclose(fp);
	return dirty;
}

static int consume_lights(void)
{
	FILE *fp = fopen("/tmp/zcd-ui-lights", "r");
	int adc = -1, raw = -1, stable = -1, available = 0;
	int old = g_lights.stable;
	int old_head = g_head_on;
	int old_adc = g_lights.adc;

	long long stamp=0,now=mono_ms();
	int valid=fp && fscanf(fp,"adc=%d raw=%d stable=%d available=%d mcu=%*d idle=%*d at=%lld",
		&adc,&raw,&stable,&available,&stamp)==5 && available && stamp<=now && now-stamp<=500;
	if (!valid) {
		if (fp) fclose(fp);
		g_head_on=0;
		g_lights.available=0;
		g_lights.adc=g_lights.stable=-1;
		g_cal.matched=0;
		return old!=-1 || old_head;
	}
	{
		g_lights.adc = adc;
		g_lights.raw = raw;
		g_lights.stable = stable;
		g_lights.available = available;
		if (g_page == PG_HEADCAL)
			zcd_cal_observe(&g_cal, adc, stable);
	}
	fclose(fp);
	g_head_on = g_lights.stable == ZCD_LIGHT_ON;
	return old != g_lights.stable || old_head != g_head_on ||
		(g_page == PG_HEADCAL && old_adc != adc);
}

static int action(const char *id, int x)
{
	struct prefs before = g_pref;
	if (!id || !id[0])
		return 0;
	if (strcmp(id, "btconfirm") && strcmp(id, "btcancel"))
		g_bt_ask[0] = 0;
	if (strcmp(id, "fmsave") && strncmp(id, "pre:", 4))
		preset_pick = 0;
	if (!strncmp(id,"net",3) || (g_page==PG_PASS && !strncmp(id,"key",3)))
		net_action(id);
	else if (!strcmp(id, "filescan") && !wav_pid)
		scan_media(g_page == PG_USB);
	else if (!strcmp(id, "fileeject")) {
		if (stop_files())
			file_status = "Busy - do not remove";
		else
			file_status = "Unmounted";
	} else if (!strcmp(id, "fileplay") && !wav_pid && file_count &&
		   mounted_media == (g_page == PG_USB ? 1 : 2)) {
		if (select_source(g_page == PG_USB ? "USB" : "SD Card") || start_file())
			file_status = "Start failed";
	} else if (!strcmp(id, "filenext") && file_count)
		selected_file = (selected_file + 1) % file_count;
	else if (!strcmp(id, "fileprev") && file_count)
		selected_file = (selected_file + file_count - 1) % file_count;
	else if (!strcmp(id, "auxon")) {
		if (!select_source("AUX"))
			go(PG_AUX);
	} else if (!strcmp(id, "home"))
		home();
	else if (!strcmp(id, "back"))
		back();
	else if (!strcmp(id, "Phone"))
		go(PG_PHONE);
	else if (!strcmp(id, "Android Auto"))
		go(PG_AA);
	else if (!strcmp(id, "Media") || !strcmp(id, "source"))
		go(PG_MEDIA);
	else if (!strcmp(id, "Settings"))
		go(PG_SETTINGS);
	else if (!strcmp(id, "FM Radio")) {
		if (!select_source("FM Radio"))
			go(PG_FM);
	} else if (!strcmp(id, "Bluetooth")) {
		if (!select_source("Bluetooth"))
			go(PG_BT);
	} else if (!strcmp(id, "USB"))
		go(PG_USB);
	else if (!strcmp(id, "SD Card"))
		go(PG_SD);
	else if (!strcmp(id, "AUX")) {
		if (!select_source("AUX"))
			go(PG_AUX);
	}
	else if (!strcmp(id, "AV In"))
		go(PG_AV);
	else if (!strcmp(id, "Sound"))
		go(PG_SOUND);
	else if (!strcmp(id, "Connections"))
		go(PG_CONN);
	else if (!strcmp(id, "Display"))
		go(PG_DISPLAY);
	else if (!strcmp(id, "Clock"))
		go(PG_CLOCK);
	else if (!strcmp(id, "Camera"))
		go(PG_CAM);
	else if (!strcmp(id, "Vehicle"))
		go(PG_VEH);
	else if (!strcmp(id, "Calls"))
		go(PG_CALLS);
	else if (!strcmp(id, "Diagnostics"))
		go(PG_DIAG);
	else if (!strcmp(id, "System"))
		go(PG_SYS);
	else if (!strcmp(id, "Controls"))
		go(PG_CONTROLS);
	else if (!strcmp(id, "Contacts"))
		go(PG_CONTACTS);
	else if (!strcmp(id, "Recents"))
		go(PG_RECENTS);
	else if (!strcmp(id, "eqpage"))
		go(PG_EQ);
	else if (!strcmp(id, "balpage"))
		go(PG_BAL);
	else if (!strcmp(id, "mute"))
		apply_mute(!g_pref.mute);
	else if (!strcmp(id, "volbar") || !strcmp(id, "volup")) {
		int *slot = (g_in_call || g_page == PG_INCOMING || g_page == PG_ACTIVE) ?
			    &g_pref.call_vol : &g_pref.volume;
		int old = *slot;
		int vol = old;

		if (!strcmp(id, "volbar")) {
			vol = (x - 80) * 39 / 260;
			if (vol < 0)
				vol = 0;
			if (vol > 39)
				vol = 39;
		} else {
			vol = (old + 1) % 40;
		}
		(void)change_playback_volume(slot, vol);
	} else if (!strncmp(id, "key:", 4) && strlen(g_digits) < 15) {
		size_t n = strlen(g_digits);
		g_digits[n] = id[4];
		g_digits[n + 1] = 0;
	} else if (!strcmp(id, "erase") && g_digits[0])
		g_digits[strlen(g_digits) - 1] = 0;
	else if (!strcmp(id, "fmup") && g_pref.freq < 10800) {
		g_pref.freq += 10;
		fm_tune();
	} else if (!strcmp(id, "fmdn") && g_pref.freq > 8750) {
		g_pref.freq -= 10;
		fm_tune();
	} else if (!strcmp(id, "fmsave")) {
		preset_pick = !preset_pick;
	} else if (!strncmp(id, "pre:", 4)) {
		int slot = atoi(id + 4);
		if (slot < 0 || slot > 3)
			return 0;
		if (preset_pick) {
			g_pref.presets[slot] = g_pref.freq;
			preset_pick = 0;
		} else {
			g_pref.freq = g_pref.presets[slot];
			fm_tune();
		}
	} else if (!strcmp(id, "fmseekup")) {
		fm_ensure_open();
		fm_cmd("seek-up");
		if (live_ok())
			fm_adopt_status();
	} else if (!strcmp(id, "fmseekdn")) {
		fm_ensure_open();
		fm_cmd("seek-down");
		if (live_ok())
			fm_adopt_status();
	} else if (!strcmp(id, "fmscan")) {
		fm_ensure_open();
		fm_cmd("scan");
		if (live_ok())
			fm_adopt_status();
	} else if (!strcmp(id, "btplay"))
		bt_request("88");
	else if (!strcmp(id, "btnext"))
		bt_request("8A");
	else if (!strcmp(id, "btprev"))
		bt_request("8B");
	else if (!strcmp(id, "btreconnect"))
		fprintf(stderr, "UI bluetooth reconnect observe bt=%d\n", g_hw.bt);
	else if (!strcmp(id, "btconfirm") && g_bt_ask[0]) {
		mcu_send_ex("bt", g_bt_ask, "none", 1);
		g_bt_ask[0] = 0;
	} else if (!strcmp(id, "btcancel"))
		g_bt_ask[0] = 0;
	else if (!strcmp(id, "answer")) {
		open_call_route();
		mcu_send("phone", "87", "call");
		g_call_started = time(NULL);
		g_page = PG_ACTIVE;
	} else if (!strcmp(id, "reject")) {
		mcu_send("phone", "86", "call");
		restore_after_call();
		g_page = g_in_call ? g_pre_call : PG_HOME;
		g_in_call = 0;
		g_call_started = 0;
	} else if (!strcmp(id, "hang")) {
		mcu_send("phone", "85", "call");
		restore_after_call();
		g_page = g_in_call ? g_pre_call : PG_HOME;
		g_in_call = 0;
		g_call_started = 0;
	} else if (!strcmp(id, "transfer"))
		mcu_send("phone", "93", "call");
	else if (!strcmp(id, "keypad"))
		g_keypad = !g_keypad;
	else if (!strncmp(id, "dtmf:", 5)) {
		g_dtmf = id[5];
		mcu_send("phone", "8C", "keypad");
	}
	else if (!strcmp(id, "bass")) {
		g_pref.eq = 0;
		g_pref.bass = g_pref.bass >= 7 ? -7 : g_pref.bass + 1;
	} else if (!strcmp(id, "treble")) {
		g_pref.eq = 0;
		g_pref.treble = g_pref.treble >= 7 ? -7 : g_pref.treble + 1;
	} else if (!strcmp(id, "loud")) {
		g_pref.loudness = !g_pref.loudness;
	} else if (!strcmp(id, "fatest")) {
		go(PG_FATEST);
	} else if (!strcmp(id, "touchsnd")) {
		g_pref.touch_sound = (g_pref.touch_sound + 1) % 4;
	} else if (!strcmp(id, "fatprev") || !strcmp(id, "fatnextp")) {
		fat_reap_player(0);
		if (g_fat_att.playing)
			fat_stop_player();
		if (g_fat_att.started && !g_fat_att.classified) {
			if (g_fat_att.interrupted)
				fat_record("interrupted");
			else if (g_fat_att.failed)
				fat_record("failed");
			else if (g_fat_att.completed)
				fat_record("unanswered");
		}
		if (g_fat_owned)
			fat_restore();
		if (!strcmp(id, "fatprev"))
			g_fat_code = g_fat_code <= 0 ? FAT_NCODES - 1 : g_fat_code - 1;
		else
			g_fat_code = (g_fat_code + 1) % FAT_NCODES;
		g_fat_note[0] = 0;
	} else if (!strcmp(id, "fatplayn") || !strcmp(id, "fatreplay")) {
		if (fat_play(0) == -1)
			g_hw_err = 1;
	} else if (!strcmp(id, "fatplays")) {
		if (fat_play(1) == -1)
			g_hw_err = 1;
	} else if (!strcmp(id, "fatclear") || !strcmp(id, "fatfaint") ||
		   !strcmp(id, "fatclick") || !strcmp(id, "fatbuzz") ||
		   !strcmp(id, "fatsilent") || !strcmp(id, "fatuncert") ||
		   !strcmp(id, "fatheard")) {
		const char *result = "uncertain";

		if (!strcmp(id, "fatclear") || !strcmp(id, "fatheard"))
			result = "heard-clearly";
		else if (!strcmp(id, "fatfaint"))
			result = "faint";
		else if (!strcmp(id, "fatclick"))
			result = "click-only";
		else if (!strcmp(id, "fatbuzz"))
			result = "buzz";
		else if (!strcmp(id, "fatsilent"))
			result = "silent";
		fat_reap_player(0);
		if (g_fat_att.playing) {
			snprintf(g_fat_pending, sizeof g_fat_pending, "%s", result);
			fprintf(stderr, "UI factory audio result pending until play completes result=%s\n",
				result);
		} else if (fat_can_classify()) {
			fat_record(result);
		}
	} else if (!strcmp(id, "fatstop")) {
		if (g_fat_att.playing) {
			fat_stop_player();
			g_fat_att.interrupted = 1;
			g_fat_att.completed = 0;
		}
		if (g_fat_att.started && !g_fat_att.classified)
			fat_record(g_fat_att.interrupted ? "interrupted" :
				   g_fat_att.failed ? "failed" : "stopped");
		fat_restore();
	} else if (!strcmp(id, "aalaunch")) {
		if (g_reverse || g_in_call || g_hw.call || g_fat_owned || g_cam_pid>0)
			return 0;
		if (g_aa.pid || aa_wifi_wait) {
			if (g_aa.checking==2 && !g_aa.cancelling && !aa_queued) {
				aa_queued=1;
				aa_request=mono_ms();
				aa_mark(aa_request,"start_requested",g_aa_started);
			}
			return 0;
		}
		aa_auto=aa_queued=0;
		aa_attempted=1;
		if (!live_ok()) {
			g_aa_note = "Offline preview";
		} else if (access("/etc/zcd-aa/allow-wired", F_OK)) {
			long long at=mono_ms();
			/* Check-only UI reports history. Wired launch still validates independently. */
			if (g_aa_verified)
				g_aa_note="Passed this session";
			else if (aa_wifi_staging()) {
				aa_wifi_wait=1;
				g_aa_started=at;
				g_aa_timeout=at+90000;
				g_aa_expired=0;
				g_aa_note="Waiting for Wi-Fi staging";
				strcpy(g_aa_progress,"Waiting for Wi-Fi staging");
				aa_mark(at,"wait_wifi",0);
			} else if (aa_start(&g_aa,g_reverse,g_in_call,1))
				g_aa_note="Check unavailable";
			else {
				g_aa_started=at;
				aa_mark(at,"manual_check",0);
				g_aa_timeout=at+90000;
				g_aa_expired=0;
				strcpy(g_aa_progress,"Mounting runtime");
			}
		} else if (aa_wifi_staging()) {
			aa_wifi_wait=1;
			g_aa_started=mono_ms();
			g_aa_timeout=g_aa_started+90000;
			g_aa_expired=0;
			g_aa_note="Waiting for Wi-Fi staging";
			strcpy(g_aa_progress,"Waiting for Wi-Fi staging");
			aa_mark(g_aa_started,"wait_wifi",0);
		} else if (g_fat_owned || g_cam_pid > 0 || g_hw.call ||
			   aa_begin(&g_aa, g_reverse, g_in_call)) {
			g_aa_note = "Unavailable - check devices";
		} else {
			aa_request=mono_ms();
			aa_mark(aa_request,"cold_start",0);
			g_aa_timeout = aa_request + 60000;
			g_pressing = g_dragged = 0;
			g_press_id[0] = 0;
			g_aa_note = "Starting";
		}
		fprintf(stderr, "UI android auto launch requested reverse=%d note=%s\n",
			g_reverse, g_aa_note);
	} else if (!strcmp(id, "aastop")) {
		if (g_aa.pid)
			(void)aa_tick(&g_aa, mono_ms(), 0, 0, 1);
		aa_wifi_wait = 0;
		home();
		fprintf(stderr, "UI android auto stop requested\n");
	} else if (!strcmp(id, "neutral")) {
		g_pref.bass = g_pref.treble = 0;
		g_pref.balance = g_pref.fade = 15;
		g_pref.loudness = 0;
		g_pref.eq = 0;
	} else if (!strncmp(id, "eq:", 3)) {
		int i = atoi(id + 3);
		if (i < 0 || i >= 4)
			return 0;
		g_pref.eq = i;
		g_pref.bass = eq_levels[i][0];
		g_pref.treble = eq_levels[i][1];
	} else if (!strcmp(id, "bal-") && g_pref.balance > 0) {
		g_pref.balance--;
	} else if (!strcmp(id, "bal+") && g_pref.balance < 30) {
		g_pref.balance++;
	} else if (!strcmp(id, "fade-") && g_pref.fade > 0) {
		g_pref.fade--;
	} else if (!strcmp(id, "fade+") && g_pref.fade < 30) {
		g_pref.fade++;
	}
	else if (!strcmp(id, "night")) {
		g_pref.night = !g_pref.night;
	} else if (!strcmp(id, "accent")) {
		g_pref.accent = (g_pref.accent + 1) % 3;
	} else if (!strcmp(id, "hour24")) {
		g_pref.hour24 = !g_pref.hour24;
	} else if (!strcmp(id, "showdate")) {
		g_pref.show_date = !g_pref.show_date;
	} else if (!strcmp(id, "logo")) {
		g_pref.toyota_logo = !g_pref.toyota_logo;
	} else if (!strcmp(id, "bri")) {
		int *level = effective_night() ? &g_pref.night_bri : &g_pref.day_bri;
		*level = *level < 80 ? 80 : 100;
		g_pref.brightness = *level;
	} else if (!strcmp(id, "resetpref")) {
		pref_defaults();
	} else if (!strcmp(id, "startdiag") || !strcmp(id, "startgain")) {
		if (stop_files())
			return 0;
		pe11_restore();
		return !strcmp(id,"startgain") ? 4 : 2;
	} else if (!strcmp(id, "camprev")) {
		if (!g_reverse && !camera_session("/tmp/zcd-ui-rev")) {
			setenv("ZCD_CAMERA_SESSION", "/tmp/zcd-ui-rev", 1);
			run_helper("/bin/sh /usr/diag/zcd-camera-preview.sh >/dev/null");
		}
	} else if (!strcmp(id, "touchcal")) {
		g_cal_step = 0;
		go(PG_TOUCHCAL);
	} else if (!strcmp(id, "panel")) {
		go(PG_PANEL);
	} else if (!strcmp(id, "map")) {
		go(PG_MAP);
	} else if (!strcmp(id, "daynight")) {
		go(PG_DAYNIGHT);
	} else if (!strcmp(id, "paneldiag")) {
		go(PG_PANELDIAG);
	} else if (!strcmp(id, "headcal")) {
		zcd_cal_init(&g_cal);
		go(PG_HEADCAL);
	} else if (!strcmp(id, "knobmode")) {
		g_pref.knob_mode = !g_pref.knob_mode;
		g_sel = 6;
	} else if (!strcmp(id, "modeshort")) {
		g_pref.mode_short = !g_pref.mode_short;
	} else if (!strcmp(id, "dnmode")) {
		g_pref.daynight = (g_pref.daynight + 1) % 3;
		g_pref.lights_auto = g_pref.daynight == 0;
	} else if (!strcmp(id,"brightreset")) {
		g_pref.daynight=0;
		g_pref.lights_auto=1;
		g_pref.day_bri=100;
		g_pref.night_bri=80;
		g_pref.brightness=active_brightness();
	} else if (g_page==PG_DAYNIGHT && (id[0]=='d' || id[0]=='n') &&
	           (!strcmp(id+1,"70") || !strcmp(id+1,"80") || !strcmp(id+1,"100"))) {
		if (id[0]=='d') g_pref.day_bri=atoi(id+1);
		else g_pref.night_bri=atoi(id+1);
		g_pref.brightness=active_brightness();
	} else if (!strcmp(id, "lauto")) {
		g_pref.daynight = g_pref.daynight == 0 ? 1 : 0;
		g_pref.lights_auto = g_pref.daynight == 0;
	} else if (!strncmp(id, "learn:", 6)) {
		g_learn_role = atoi(id + 6);
		g_learn_start=mono_ms();
		g_learn_repeats=0;
		g_last_learn=0;
		g_learn_n = 0;
		g_learn_ok = 0;
		g_learn_note[0] = 0;
		go(PG_LEARN);
	} else if (!strcmp(id, "learnok") && g_learn_ok && g_nmap < ZCD_PANEL_MAP_N) {
		struct zcd_panel_map *m = &g_maps[g_nmap++];

		memset(m, 0, sizeof *m);
		m->role = g_learn_role;
		m->cmd = g_candidate_type>=2?0:0x10;
		m->type = (unsigned char)g_candidate_type;
		m->index = (unsigned char)g_learn_index;
		m->host = g_learn_host ? g_learn_host : zcd_factory_host(m->type, m->index);
		m->linux_code = g_learn_linux;
		m->gpio = g_learn_gpio;
		m->adc = g_learn_adc;
		m->idle_adc = g_learn_idle;
		m->duration_ms = g_learn_dur;
		m->repeats = g_learn_repeats;
		m->stable = 1;
		if (zcd_map_save(g_mappath,g_maps,g_nmap)) {
			g_nmap--;
			snprintf(g_learn_note,sizeof g_learn_note,"Save failed. Tap Save to retry.");
			learn_log("save-failed");
		} else {
			g_learn_ok=0;
			go(PG_MAP);
		}
	} else if (!strcmp(id, "mapreset") || !strcmp(id, "mapclear")) {
		memset(g_maps, 0, sizeof g_maps);
		g_nmap = 0;
		unlink(g_mappath);
	} else if (!strcmp(id, "maptest")) {
		if (!role_has_saved_mapping(g_learn_role)) {
			fprintf(stderr, "UI maptest refused no learned mapping role=%d\n",
				g_learn_role);
			snprintf(g_learn_note, sizeof g_learn_note,
				 "Save a mapping before testing.");
		} else {
			fprintf(stderr, "UI maptest role=%d mapped=1\n", g_learn_role);
			apply_panel_role(g_learn_role, zcd_role_is_hold(g_learn_role));
		}
	} else if (!strcmp(id, "calobs")) {
		zcd_cal_init(&g_cal);
	} else if (!strcmp(id, "calnext")) {
		int rc = g_lights.available ? zcd_cal_advance(&g_cal) : 0;

		if (rc > 0)
			g_pref.lights_cal = 1;
	} else if (!strcmp(id, "calauto") && g_cal.ok) {
		g_pref.lights_cal = 1;
		g_pref.lights_auto = 1;
		g_pref.daynight = 0;
	} else if (!strcmp(id, "calreset")) {
		FILE *fp = fopen("/var/log/zcd-ui/zcd-touch.cal", "w");
		if (fp) {
			fprintf(fp, "width 800\nheight 480\nswap 0\ninvert_x 1\ninvert_y 0\n");
			fclose(fp);
		}
		fp = fopen("/tmp/zcd-touch.cal", "w");
		if (fp) {
			fprintf(fp, "width 800\nheight 480\nswap 0\ninvert_x 1\ninvert_y 0\n");
			fclose(fp);
		}
	} else if (g_page == PG_TOUCHCAL) {
		FILE *fp;
		int dx, dy, left, right, top, bottom, swap, invert_x, invert_y;

		g_cal_raw[g_cal_step * 2] = g_tap_raw_x ? g_tap_raw_x : x;
		g_cal_raw[g_cal_step * 2 + 1] = g_tap_raw_y;
		g_cal_step++;
		if (g_cal_step >= 4) {
			dx = abs(g_cal_raw[2] - g_cal_raw[0]) + abs(g_cal_raw[6] - g_cal_raw[4]);
			dy = abs(g_cal_raw[3] - g_cal_raw[1]) + abs(g_cal_raw[7] - g_cal_raw[5]);
			swap = dy > dx;
			if (swap) {
				left = (g_cal_raw[1] + g_cal_raw[5]) / 2;
				right = (g_cal_raw[3] + g_cal_raw[7]) / 2;
				top = (g_cal_raw[0] + g_cal_raw[2]) / 2;
				bottom = (g_cal_raw[4] + g_cal_raw[6]) / 2;
			} else {
				left = (g_cal_raw[0] + g_cal_raw[4]) / 2;
				right = (g_cal_raw[2] + g_cal_raw[6]) / 2;
				top = (g_cal_raw[1] + g_cal_raw[3]) / 2;
				bottom = (g_cal_raw[5] + g_cal_raw[7]) / 2;
			}
			invert_x = left > right;
			invert_y = top > bottom;
			fp = fopen("/var/log/zcd-ui/zcd-touch.cal", "w");
			if (fp) {
				fprintf(fp, "width 800\nheight 480\nswap %d\ninvert_x %d\ninvert_y %d\n",
					swap, invert_x, invert_y);
				fclose(fp);
			}
			fp = fopen("/tmp/zcd-touch.cal", "w");
			if (fp) {
				fprintf(fp, "width 800\nheight 480\nswap %d\ninvert_x %d\ninvert_y %d\n",
					swap, invert_x, invert_y);
				fclose(fp);
			}
			g_cal_step = 0;
			back();
		}
	} else if (!strcmp(id, "manclock")) {
		if (!g_pref.clock_manual && g_hw.have_clock) {
			g_pref.man_year = g_hw.year;
			g_pref.man_month = g_hw.month;
			g_pref.man_day = g_hw.day;
			g_pref.man_hour = g_hw.hour;
			g_pref.man_minute = g_hw.minute;
			g_pref.man_second = g_hw.second;
			g_man_origin = mono_ms();
		} else if (g_pref.clock_manual) {
			man_stamp();
		}
		g_pref.clock_manual = !g_pref.clock_manual;
	} else if (!strcmp(id, "hour+") || !strcmp(id, "hour-") ||
		   !strcmp(id, "min+") || !strcmp(id, "min-") ||
		   !strcmp(id, "day+") || !strcmp(id, "day-") ||
		   !strcmp(id, "mon+") || !strcmp(id, "mon-") ||
		   !strcmp(id, "year+") || !strcmp(id, "year-")) {
		int dim;

		man_stamp();
		g_pref.clock_manual = 1;
		if (!strcmp(id, "hour+"))
			g_pref.man_hour = (g_pref.man_hour + 1) % 24;
		else if (!strcmp(id, "hour-"))
			g_pref.man_hour = (g_pref.man_hour + 23) % 24;
		else if (!strcmp(id, "min+"))
			g_pref.man_minute = (g_pref.man_minute + 1) % 60;
		else if (!strcmp(id, "min-"))
			g_pref.man_minute = (g_pref.man_minute + 59) % 60;
		else if (!strcmp(id, "day+")) {
			dim = days_in_month(g_pref.man_year, g_pref.man_month);
			g_pref.man_day = g_pref.man_day >= dim ? 1 : g_pref.man_day + 1;
		} else if (!strcmp(id, "day-")) {
			dim = days_in_month(g_pref.man_year, g_pref.man_month);
			g_pref.man_day = g_pref.man_day <= 1 ? dim : g_pref.man_day - 1;
		} else if (!strcmp(id, "mon+"))
			g_pref.man_month = g_pref.man_month >= 12 ? 1 : g_pref.man_month + 1;
		else if (!strcmp(id, "mon-"))
			g_pref.man_month = g_pref.man_month <= 1 ? 12 : g_pref.man_month - 1;
		else if (!strcmp(id, "year+"))
			g_pref.man_year = g_pref.man_year >= 2030 ? 2024 : g_pref.man_year + 1;
		else
			g_pref.man_year = g_pref.man_year <= 2024 ? 2030 : g_pref.man_year - 1;
		dim = days_in_month(g_pref.man_year, g_pref.man_month);
		if (g_pref.man_day > dim)
			g_pref.man_day = dim;
		g_pref.man_second = 0;
		g_man_origin = mono_ms();
	} else if (!strcmp(id, "savelogs")) {
		persist_ui_logs();
		run_helper("mkdir -p /var/log/zcd-ui; cp /ram/" BUILD_ID "/ui.log /var/log/zcd-ui/manual-ui.log 2>/dev/null");
	} else if (!strcmp(id, "safeshut")) {
		fat_restore();
		if (save_due)
			(void)pref_flush();
		persist_ui_logs();
		(void)stop_files();
		pe11_restore();
		return 3;
	}
	else if (!strcmp(id, "dial")) {
		/* Outgoing dialing stays unavailable. */
	}
	if (memcmp(&before, &g_pref, sizeof before)) {
		if (sound_delta(&before)) {
			struct prefs failed = g_pref;
			g_pref = before;
			(void)sound_delta(&failed);
			g_hw_err = 1;
		} else {
			pref_save();
		}
	}
	if (g_fat_owned && g_page != PG_FATEST)
		fat_restore();
	return 0;
}

static int read_tap_locked(int *x, int *y)
{
	FILE *fp, *out;
	char line[80], rest[512];
	int nkeep = 0;

	fp = fopen("/tmp/zcd-ui-tap.q", "r");
	if (fp) {
		if (!fgets(line, sizeof line, fp)) {
			fclose(fp);
			unlink("/tmp/zcd-ui-tap.q");
			return 0;
		}
		rest[0] = 0;
		while (fgets(rest + nkeep, (int)sizeof rest - nkeep, fp))
			nkeep = (int)strlen(rest);
		fclose(fp);
		out = fopen("/tmp/zcd-ui-tap.q", "w");
		if (out) {
			fputs(rest, out);
			fclose(out);
		}
		{
			int seq = 0, sx = 0, sy = 0, rx = 0, ry = 0, n;

			n = sscanf(line, "%d %d %d %d %d", &seq, &sx, &sy, &rx, &ry);
			if (n >= 3 && sx >= 0 && sx < 800 && sy >= 0 && sy < 480) {
				*x = sx;
				*y = sy;
				g_tap_raw_x = n >= 5 ? rx : sx;
				g_tap_raw_y = n >= 5 ? ry : sy;
				return 1;
			}
		}
		return 0;
	}
	/* Claim before reading so a newer release cannot be unlinked. */
	if (rename("/tmp/zcd-ui-tap", "/tmp/zcd-ui-claimed"))
		return 0;
	fp = fopen("/tmp/zcd-ui-claimed", "r");
	unlink("/tmp/zcd-ui-claimed");

	if (!fp)
		return 0;
	{
		int a = 0, b = 0, c = 0, n;

		n = fscanf(fp, "%d %d %d", &a, &b, &c);
		if (n == 3) {
			*x = b;
			*y = c;
		} else if (n == 2) {
			*x = a;
			*y = b;
		} else {
			fclose(fp);
			return 0;
		}
	}
	fclose(fp);
	return *x >= 0 && *x < 800 && *y >= 0 && *y < 480;
}

/* A separate inode stays locked across queue truncation and unlink. */
static int tap_queue(int *x, int *y)
{
	static int lock = -1;
	int result = 0;
	if (lock < 0)
		lock = open("/tmp/zcd-ui-tap.lock", O_CREAT | O_RDWR | O_CLOEXEC, 0600);
	if (lock < 0 || flock(lock, LOCK_EX)) return 0;
	if (x && y)
		result = read_tap_locked(x,y);
	else {
		unlink("/tmp/zcd-ui-tap");
		unlink("/tmp/zcd-ui-tap.q");
	}
	(void)flock(lock, LOCK_UN);
	return result;
}


static void drain_live_touch(long long now, int *dirty)
{
	char phase[16];
	int lx = 0, ly = 0;
	int nclaim = 0;

	zcd_touch_drop_legacy();
	while (nclaim++ < 16 && zcd_touch_claim(phase, sizeof phase, &lx, &ly)) {
		if (!strcmp(phase, "down") || !strcmp(phase, "move"))
			g_finger_down = 1;
		else if (!strcmp(phase, "up"))
			g_finger_down = 0;
		if (g_reverse || g_touch_holdout) {
			if (!strcmp(phase, "up")) {
				/* Drop the completed tap from this held gesture. */
				tap_queue(NULL, NULL);
				g_touch_holdout = g_reverse ? 1 : 0;
				g_pressing = 0;
				g_dragged = 0;
			} else {
				g_touch_holdout = 1;
			}
			continue;
		}
		if (!strcmp(phase, "down") || !strcmp(phase, "move")) {
			const char *id = hit_at(lx, ly);
			int dx = lx - g_press_x, dy = ly - g_press_y;

			if (!g_pressing) {
				g_pressing = 1;
				g_press_x = lx;
				g_press_y = ly;
				g_press_ms = now;
				g_dragged = 0;
				snprintf(g_press_id, sizeof g_press_id, "%s", id);
				if (dirty)
					*dirty = 1;
			} else if (dx * dx + dy * dy > 24 * 24) {
				g_dragged = 1;
			}
			if (g_dragged && !strcmp(g_press_id, "volbar")) {
				action("volbar", lx);
				if (dirty)
					*dirty = 1;
			}
		} else if (!strcmp(phase, "up")) {
			if (g_pressing) {
				g_pressing = 0;
				if (dirty)
					*dirty = 1;
			}
		}
	}
}

/* UART freshness and seconds change even when the screen is identical. */
static int visual_change(struct hw old, struct hw now)
{
	old.bt_gen = now.bt_gen;
	old.bt_until = now.bt_until;
	if (g_page != PG_CLOCK)
		old.second = now.second;
	return memcmp(&old, &now, sizeof old) != 0;
}

int main(int argc, char **argv)
{
	const char *page = "home";
	const char *fixture = NULL;
	const char *hit = NULL;
	const char *hits[8];
	int nhit = 0;
	int hx = -1, hy = -1;
	int i, rc;
	int tick = 0;
	const char *replay_call = NULL;
	const char *replay_knob = NULL;
	const char *replay_pe11 = NULL;
	int replay_revtouch = 0;
	int replay_holdout = 0;
	int replay_speaker = 0;
	int replay_speaker_call = 0;
	int replay_speaker_fail = 0;
	int replay_gain_fault = 0;

	pref_defaults();
	g_art = getenv("ZCD_HIGHLANDER_ART");
	if (!g_art || !*g_art) g_art = "/etc/highlander-fallback.zrgb";
	if (getenv("ZCD_LOGROOT"))
		g_logdir = getenv("ZCD_LOGROOT");
	if (getenv("ZCD_UI_PREFS"))
		g_prefpath = getenv("ZCD_UI_PREFS");
	if (getenv("ZCD_UI_MAP"))
		g_mappath = getenv("ZCD_UI_MAP");
	for (i = 1; i < argc; i++) {
		if (!strcmp(argv[i], "--host"))
			g_host = 1;
		else if (!strcmp(argv[i], "--ppm") && i + 1 < argc)
			g_ppm = argv[++i];
		else if (!strcmp(argv[i], "--page") && i + 1 < argc)
			page = argv[++i];
		else if (!strcmp(argv[i], "--fixture") && i + 1 < argc)
			fixture = argv[++i];
		else if (!strcmp(argv[i], "--hit") && i + 2 < argc) {
			hx = atoi(argv[++i]);
			hy = atoi(argv[++i]);
		} else if (!strcmp(argv[i], "--art") && i + 1 < argc)
			g_art = argv[++i];
		else if (!strcmp(argv[i], "--action") && i + 1 < argc) {
			hit = argv[++i];
			if (nhit < 8)
				hits[nhit++] = hit;
		}
		else if (!strcmp(argv[i], "--tick"))
			tick = 1;
		else if (!strcmp(argv[i], "--replay-call") && i + 1 < argc)
			replay_call = argv[++i];
		else if (!strcmp(argv[i], "--replay-knob") && i + 1 < argc)
			replay_knob = argv[++i];
		else if (!strcmp(argv[i], "--replay-pe11") && i + 1 < argc)
			replay_pe11 = argv[++i];
		else if (!strcmp(argv[i], "--replay-reverse-touch"))
			replay_revtouch = 1;
		else if (!strcmp(argv[i], "--replay-holdout-touch"))
			replay_holdout = 1;
		else if (!strcmp(argv[i], "--replay-speaker"))
			replay_speaker = 1;
		else if (!strcmp(argv[i], "--replay-speaker-call"))
			replay_speaker_call = 1;
		else if (!strcmp(argv[i], "--replay-speaker-fail"))
			replay_speaker_fail = 1;
		else if (!strcmp(argv[i], "--replay-gain-fault"))
			replay_gain_fault = 1;
		else if (!strcmp(argv[i], "--dump-fat-wav") && i + 1 < argc) {
			g_host = 1;
			mkdir("/tmp/zcd-ui", 0755);
			return write_fat_wav(argv[++i], 4000, 0) ? 1 : 0;
		} else if (!strcmp(argv[i], "--dump-fat-silence") && i + 1 < argc) {
			g_host = 1;
			mkdir("/tmp/zcd-ui", 0755);
			return write_fat_wav(argv[++i], 4000, 1) ? 1 : 0;
		}
	}
	if (getenv("ZCD_UI_VOLFILE"))
		g_volfile = getenv("ZCD_UI_VOLFILE");
	if (g_host || g_ppm) {
		if (zcd_open_mem(&g_cv))
			return 1;
	} else if (zcd_open_fb(&g_cv)) {
		fprintf(stderr, "UI FAIL framebuffer\n");
		return 1;
	}
	pref_load();
	begin_boot_logs();
	g_nmap = zcd_map_load(g_mappath, g_maps, ZCD_PANEL_MAP_N);
	zcd_light_init(&g_lights);
	zcd_cal_init(&g_cal);
	if (fixture)
		hw_fixture(fixture);
	else
		hw_refresh();
	g_page = page_from_name(page);
	if (replay_call) {
		char path[160];
		const char *p = replay_call;

		snprintf(path, sizeof path, "%s/mcu-state", g_logdir);
		mkdir(g_logdir, 0755);
		while (*p) {
			FILE *fp;
			int mode = atoi(p);

			fp = fopen(path, "w");
			if (fp) {
				fprintf(fp, "bt=3\ncall=%d\n", mode);
				fclose(fp);
			}
			hw_refresh();
			sync_call_page();
			printf("%s\n", page_name(g_page));
			while (*p && *p != ',')
				p++;
			if (*p == ',')
				p++;
		}
		zcd_close(&g_cv);
		return 0;
	}
	if (replay_pe11) {
		const char *p = replay_pe11;
		char level[4];

		g_host = 1;
		while (*p) {
			int n = 0;

			while (*p && *p != ',' && n < 3)
				level[n++] = *p++;
			level[n] = 0;
			setenv("ZCD_PE11_LEVEL", level, 1);
			pe11_poll();
			printf("%s reverse=%d\n", page_name(g_page), g_reverse);
			if (*p == ',')
				p++;
		}
		zcd_close(&g_cv);
		return 0;
	}
	if (replay_knob) {
		const char *p = replay_knob;

		while (*p) {
			FILE *fp = fopen(g_volfile, "w");
			int knob = atoi(p);

			if (fp) {
				fprintf(fp, "%d\n", knob);
				fclose(fp);
			}
			consume_knob();
			printf("vol=%d\n", g_pref.volume);
			while (*p && *p != ',')
				p++;
			if (*p == ',')
				p++;
		}
		zcd_close(&g_cv);
		return 0;
	}
	if (tick) {
		consume_knob();
		sync_call_page();
		printf("%s vol=%d mute=%d\n", page_name(g_page), g_pref.volume, g_pref.mute);
		zcd_close(&g_cv);
		return 0;
	}
	if (replay_revtouch) {
		int dirty = 0;

		g_host = 1;
		pref_defaults();
		g_page = PG_HOME;
		render();
		g_pref.volume = 10;
		g_pref.mute = 1;
		g_pre_rev = g_page;
		g_page = PG_CAM;
		g_reverse = 1;
		(void)zcd_touch_publish_at(ZCD_TOUCHQ_DIR, "down", 150, 447);
		drain_live_touch(9000, &dirty);
		(void)zcd_touch_publish_at(ZCD_TOUCHQ_DIR, "move", 510, 447);
		drain_live_touch(9080, &dirty);
		{
			FILE *tap = fopen("/tmp/zcd-ui-tap.q", "w");
			int tx = 0, ty = 0;

			if (tap) {
				fprintf(tap, "1 510 447 510 447\n");
				fclose(tap);
			}
			(void)zcd_touch_publish_at(ZCD_TOUCHQ_DIR, "up", 510, 447);
			drain_live_touch(9160, &dirty);
			if (g_reverse || g_touch_holdout)
				tap_queue(NULL, NULL);
			else if (tap_queue(&tx, &ty)) {
				const char *id = hit_at(tx, ty);

				if (*id)
					action(id, tx);
			}
		}
		printf("reverse=%d volume=%d mute=%d dirty=%d\n",
		       g_reverse, g_pref.volume, g_pref.mute, dirty);
		zcd_close(&g_cv);
		return (g_pref.volume == 10 && g_pref.mute == 1) ? 0 : 1;
	}
	if (replay_holdout) {
		int dirty = 0;
		int tx = 0, ty = 0;
		FILE *tap;

		g_host = 1;
		pref_defaults();
		g_page = PG_HOME;
		render();
		g_pref.volume = 10;
		g_pref.mute = 1;
		(void)zcd_touch_publish_at(ZCD_TOUCHQ_DIR, "down", 150, 447);
		drain_live_touch(9000, &dirty);
		if (g_pressing || g_finger_down)
			g_touch_holdout = 1;
		g_pressing = 0;
		g_dragged = 0;
		g_pre_rev = g_page;
		g_page = PG_CAM;
		g_reverse = 1;
		(void)zcd_touch_publish_at(ZCD_TOUCHQ_DIR, "move", 510, 447);
		drain_live_touch(9080, &dirty);
		g_reverse = 0;
		g_page = PG_HOME;
		render();
		tap = fopen("/tmp/zcd-ui-tap.q", "w");
		if (tap) {
			fprintf(tap, "1 510 447 510 447\n");
			fclose(tap);
		}
		(void)zcd_touch_publish_at(ZCD_TOUCHQ_DIR, "up", 510, 447);
		drain_live_touch(9160, &dirty);
		if (g_reverse || g_touch_holdout)
			tap_queue(NULL, NULL);
		else if (tap_queue(&tx, &ty)) {
			const char *id = hit_at(tx, ty);

			if (*id)
				action(id, tx);
		}
		printf("holdout-reverse volume=%d mute=%d holdout=%d\n",
		       g_pref.volume, g_pref.mute, g_touch_holdout);
		if (g_pref.volume != 10 || g_pref.mute != 1) {
			zcd_close(&g_cv);
			return 1;
		}
		g_pref.volume = 10;
		g_pref.mute = 1;
		g_page = PG_HOME;
		g_touch_holdout = 0;
		g_finger_down = 0;
		render();
		(void)zcd_touch_publish_at(ZCD_TOUCHQ_DIR, "down", 150, 447);
		drain_live_touch(9200, &dirty);
		if (g_pressing || g_finger_down)
			g_touch_holdout = 1;
		g_pressing = 0;
		g_page = PG_INCOMING;
		tap = fopen("/tmp/zcd-ui-tap.q", "w");
		if (tap) {
			fprintf(tap, "1 400 240 400 240\n");
			fclose(tap);
		}
		(void)zcd_touch_publish_at(ZCD_TOUCHQ_DIR, "up", 510, 447);
		drain_live_touch(9280, &dirty);
		if (g_touch_holdout)
			tap_queue(NULL, NULL);
		else if (tap_queue(&tx, &ty)) {
			const char *id = hit_at(tx, ty);

			if (*id)
				action(id, tx);
		}
		printf("holdout-call volume=%d mute=%d holdout=%d page=%s\n",
		       g_pref.volume, g_pref.mute, g_touch_holdout, page_name(g_page));
		zcd_close(&g_cv);
		return (g_pref.volume == 10 && g_pref.mute == 1) ? 0 : 1;
	}
	if (replay_speaker) {
		FILE *fp;
		char log[8192];
		size_t n;

		g_host = 1;
		g_prefpath = "./pref-speaker";
		mkdir("/var/log/zcd-ui", 0755);
		unlink("/var/log/zcd-ui/factory-audio.log");
		pref_defaults();
		snprintf(g_pref.source, sizeof g_pref.source, "Bluetooth");
		g_pref.volume = 28;
		g_page = PG_SOUND;
		action("fatest", 0);
		action("fatplayn", 0);
		action("back", 0);
		printf("after Back page=%s test_owned=%d source=%s vol=%d\n",
		       page_name(g_page), g_fat_owned, g_pref.source, g_pref.volume);
		action("fatest", 0);
		action("fatplayn", 0);
		action("fatclear", 0);
		action("fatreplay", 0);
		printf("replay keeps prepared=%d owned=%d code=%s\n",
		       g_fat_prepared, g_fat_owned, fat_code_name(g_fat_code));
		action("fatnextp", 0);
		g_fat_code = 0;
		action("fatplays", 0);
		g_fat_att.playing = 1;
		g_fat_att.completed = 0;
		action("fatclick", 0);
		g_fat_att.playing = 0;
		g_fat_att.completed = 1;
		fat_apply_pending();
		action("fatstop", 0);
		action("fatplayn", 0);
		g_fat_att.playing = 1;
		g_fat_att.completed = 0;
		action("fatstop", 0);
		action("fatest", 0);
		g_fat_code = 2;
		if (fat_play(1) == 0)
			printf("strong elevated accepted\n");
		else
			printf("strong elevated refused\n");
		printf("strong note=%s\n", g_fat_note);
		g_page = PG_FATEST;
		action("fatplayn", 0);
		g_in_call = 1;
		fat_restore();
		printf("after call restore owned=%d source=%s in_call=%d\n",
		       g_fat_owned, g_pref.source, g_in_call);
		g_in_call = 0;
		action("fatest", 0);
		action("fatplayn", 0);
		g_reverse = 1;
		if (g_reverse && g_fat_owned)
			fat_restore();
		printf("after reverse restore owned=%d source=%s reverse=%d\n",
		       g_fat_owned, g_pref.source, g_reverse);
		g_reverse = 0;
		fp = fopen("/var/log/zcd-ui/factory-audio.log", "r");
		n = fp ? fread(log, 1, sizeof log - 1, fp) : 0;
		if (fp)
			fclose(fp);
		log[n] = 0;
		printf("%s", log);
		action("fatest", 0);
		{
			DIR *dir = opendir("/tmp/zcd-ui");
			struct dirent *ent;

			if (dir) {
				while ((ent = readdir(dir))) {
					char path[288];

					if (!strcmp(ent->d_name, ".") || !strcmp(ent->d_name, ".."))
						continue;
					if (strlen(ent->d_name) > 255)
						continue;
					snprintf(path, sizeof path, "/tmp/zcd-ui/%s", ent->d_name);
					unlink(path);
				}
				closedir(dir);
				rmdir("/tmp/zcd-ui");
			} else {
				unlink("/tmp/zcd-ui");
			}
		}
		{
			FILE *blk = fopen("/tmp/zcd-ui", "w");

			if (blk)
				fclose(blk);
		}
		action("fatplayn", 0);
		printf("after wavfail page=%s test_owned=%d source=%s vol=%d\n",
		       page_name(g_page), g_fat_owned, g_pref.source, g_pref.volume);
		unlink("/tmp/zcd-ui");
		zcd_close(&g_cv);
		return 0;
	}
	if (replay_speaker_call) {
		int code, mode;

		g_host = 1;
		g_hw.fixture = 0;
		pref_defaults();
		snprintf(g_pref.source, sizeof g_pref.source, "Bluetooth");
		g_pref.volume = 28;
		g_pref.mute = 1;
		for (code = 0; code < FAT_NCODES; code++) {
			for (mode = 2; mode >= 1; mode--) {
				g_in_call = 0;
				g_call_route = 0;
				g_hw.call = 0;
				g_hw.call_mode = 0;
				g_fat_owned = 0;
				g_page = PG_SOUND;
				g_fat_code = code;
				action("fatest", 0);
				action("fatplayn", 0);
				g_hw.call = 1;
				g_hw.call_mode = mode;
				if ((g_hw.call || g_in_call) && g_fat_owned)
					fat_restore();
				if (!g_reverse)
					sync_call_page();
				printf("call-order code=%s mode=%s owned=%d in_call=%d route=%d page=%s pre_mute=%d pre_source=%s mute=%d source=%s\n",
				       fat_code_name(code), mode == 2 ? "incoming" : "active",
				       g_fat_owned, g_in_call, g_call_route, page_name(g_page),
				       g_pre_mute, g_pre_source, g_pref.mute, g_pref.source);
				g_hw.call = 0;
				g_hw.call_mode = 0;
				sync_call_page();
				printf("after-call code=%s mode=%s mute=%d source=%s vol=%d in_call=%d\n",
				       fat_code_name(code), mode == 2 ? "incoming" : "active",
				       g_pref.mute, g_pref.source, g_pref.volume, g_in_call);
				g_pref.mute = 1;
			}
		}
		zcd_close(&g_cv);
		return 0;
	}
	if (replay_speaker_fail) {
		const char *cases[] = { "fork", "exec", "abnormal", "gain" };
		int i;

		g_host = 1;
		pref_defaults();
		snprintf(g_pref.source, sizeof g_pref.source, "Bluetooth");
		g_pref.volume = 28;
		g_pref.mute = 1;
		for (i = 0; i < 4; i++) {
			g_fat_owned = 0;
			g_page = PG_SOUND;
			setenv("ZCD_FAT_INJECT", cases[i], 1);
			action("fatest", 0);
			action("fatplayn", 0);
			if (!strcmp(cases[i], "gain"))
				fat_restore();
			printf("fail-inject %s owned=%d source=%s vol=%d mute=%d failed=%d\n",
			       cases[i], g_fat_owned, g_pref.source, g_pref.volume, g_pref.mute,
			       g_fat_att.failed);
		}
		unsetenv("ZCD_FAT_INJECT");
		zcd_close(&g_cv);
		return 0;
	}
	if (replay_gain_fault) {
		int mute0;
		const char *cases[] = {
			"incoming", "active", "reverse", "stop", "back", "source", "unmute"
		};
		int ci;

		g_host = 1;
		g_hw.fixture = 0;
		for (mute0 = 0; mute0 <= 1; mute0++) {
			for (ci = 0; ci < 7; ci++) {
				pref_defaults();
				snprintf(g_pref.source, sizeof g_pref.source, "Bluetooth");
				g_pref.volume = 28;
				g_pref.mute = mute0;
				g_fat_owned = 0;
				g_gain_fault = 0;
				g_in_call = 0;
				g_call_route = 0;
				g_hw.call = 0;
				g_hw.call_mode = 0;
				g_reverse = 0;
				g_hw_err = 0;
				g_page = PG_SOUND;
				g_fat_code = 3;
				unsetenv("ZCD_FAT_INJECT");
				action("fatest", 0);
				action("fatplayn", 0);
				setenv("ZCD_FAT_INJECT", "gain", 1);
				if (!strcmp(cases[ci], "incoming") || !strcmp(cases[ci], "active")) {
					g_hw.call = 1;
					g_hw.call_mode = !strcmp(cases[ci], "incoming") ? 2 : 3;
					fat_restore();
					sync_call_page();
				} else if (!strcmp(cases[ci], "reverse")) {
					g_reverse = 1;
					fat_restore();
				} else if (!strcmp(cases[ci], "stop")) {
					action("fatstop", 0);
				} else if (!strcmp(cases[ci], "back")) {
					action("back", 0);
				} else if (!strcmp(cases[ci], "unmute")) {
					fat_restore();
					apply_mute(0);
				} else {
					fat_restore();
					(void)select_source("FM Radio");
				}
				printf("gain-fault mute0=%d case=%s fault=%d pref_mute=%d pref_vol=%d pref_source=%s error=%d route=%d saved_mute=%d saved_vol=%d saved_source=%s\n",
				       mute0, cases[ci], g_gain_fault, g_pref.mute, g_pref.volume,
				       g_pref.source, g_hw_err, g_call_route, g_gain_mute, g_gain_vol,
				       g_gain_source);
				if (!strcmp(cases[ci], "incoming") || !strcmp(cases[ci], "active")) {
					g_hw.call = 0;
					g_hw.call_mode = 0;
					sync_call_page();
					printf("gain-fault-after-call mute0=%d case=%s fault=%d pref_mute=%d pref_vol=%d pref_source=%s\n",
					       mute0, cases[ci], g_gain_fault, g_pref.mute,
					       g_pref.volume, g_pref.source);
				}
				unsetenv("ZCD_FAT_INJECT");
				if (fat_try_gain_recover())
					printf("gain-recover-failed mute0=%d case=%s\n", mute0, cases[ci]);
				printf("gain-recover mute0=%d case=%s fault=%d pref_mute=%d pref_vol=%d pref_source=%s error=%d\n",
				       mute0, cases[ci], g_gain_fault, g_pref.mute, g_pref.volume,
				       g_pref.source, g_hw_err);
				g_reverse = 0;
			}
		}
		{
			FILE *pf;
			char prefs[4096];
			size_t pn;

			pref_defaults();
			g_prefpath = "./pref-gain-fault-volbar";
			unlink(g_prefpath);
			snprintf(g_pref.source, sizeof g_pref.source, "Bluetooth");
			g_pref.volume = 16;
			g_pref.mute = 1;
			g_fat_owned = 0;
			g_gain_fault = 0;
			g_in_call = 0;
			g_call_route = 0;
			g_hw.call = 0;
			g_hw.call_mode = 0;
			g_reverse = 0;
			g_page = PG_HOME;
			g_fat_code = 3;
			g_knob_have = 0;
			action("fatest", 0);
			action("fatplayn", 0);
			setenv("ZCD_FAT_INJECT", "gain", 1);
			fat_restore();
			action("volbar", 200);
			(void)pref_flush();
			pf = fopen(g_prefpath, "r");
			pn = pf ? fread(prefs, 1, sizeof prefs - 1, pf) : 0;
			if (pf)
				fclose(pf);
			prefs[pn] = 0;
			printf("gain-fault-volbar fault=%d pref_mute=%d pref_vol=%d saved_mute=%d\n",
			       g_gain_fault, g_pref.mute, g_pref.volume,
			       strstr(prefs, "mute=1\n") ? 1 : 0);
			pref_defaults();
			snprintf(g_pref.source, sizeof g_pref.source, "Bluetooth");
			g_pref.volume = 16;
			g_pref.mute = 1;
			g_fat_owned = 0;
			g_gain_fault = 0;
			g_knob_have = 0;
			g_page = PG_HOME;
			action("fatest", 0);
			action("fatplayn", 0);
			setenv("ZCD_FAT_INJECT", "gain", 1);
			fat_restore();
			{
				FILE *vf = fopen(g_volfile, "w");

				if (vf) {
					fprintf(vf, "22\n");
					fclose(vf);
				}
				g_knob_seen = 16;
				g_knob_have = 1;
				consume_knob();
			}
			(void)pref_flush();
			pf = fopen(g_prefpath, "r");
			pn = pf ? fread(prefs, 1, sizeof prefs - 1, pf) : 0;
			if (pf)
				fclose(pf);
			prefs[pn] = 0;
			printf("gain-fault-knob fault=%d pref_mute=%d pref_vol=%d saved_mute=%d\n",
			       g_gain_fault, g_pref.mute, g_pref.volume,
			       strstr(prefs, "mute=1\n") ? 1 : 0);
			unsetenv("ZCD_FAT_INJECT");
			unlink(g_prefpath);
		}
		pref_defaults();
		snprintf(g_pref.source, sizeof g_pref.source, "Bluetooth");
		g_pref.volume = 28;
		g_pref.mute = 0;
		g_fat_owned = 0;
		g_gain_fault = 0;
		g_in_call = 0;
		g_call_route = 0;
		g_hw.call = 0;
		g_reverse = 0;
		g_page = PG_SOUND;
		g_fat_code = 3;
		action("fatest", 0);
		action("fatplayn", 0);
		setenv("ZCD_FAT_INJECT", "gain", 1);
		g_hw.call = 1;
		g_hw.call_mode = 3;
		fat_restore();
		sync_call_page();
		printf("codex-repro mute=%d error=%d route=%d source=%s vol=%d owned=%d fault=%d\n",
		       g_pref.mute, g_hw_err, g_call_route, g_pref.source, g_pref.volume,
		       g_fat_owned, g_gain_fault);
		unsetenv("ZCD_FAT_INJECT");
		zcd_close(&g_cv);
		return 0;
	}
	if (nhit) {
		for (i = 0; i < nhit; i++)
			action(hits[i], 0);
	}
	if (getenv("ZCD_UI_PERSIST_TEST"))
		persist_ui_logs();
	render();
	if (hx >= 0) {
		printf("%s\n", hit_at(hx, hy));
		zcd_close(&g_cv);
		return 0;
	}
	if (g_ppm) {
		rc = zcd_write_ppm(&g_cv, g_ppm);
		zcd_close(&g_cv);
		return rc ? 1 : 0;
	}
	if (g_host) {
		zcd_close(&g_cv);
		return 0;
	}
	fprintf(stderr, "PE11 claim rc=%d\n", pe11_claim());
	if (live_ok())
		backlight_ok = set_backlight("/sys/class/backlight", active_brightness());
	int applied_bri = active_brightness();
	int resume = saved_source, aa_exit=0;
	long long aa_boot=mono_ms(), aa_next=aa_boot+5000;
	if (live_ok()) { unlink("/tmp/zcd-aa-times"); aa_mark(aa_boot,"ui_ready",0); }
	long long resume_until = mono_ms() + 30000;
	long long refresh = 0;
	long long checkpoint = 0;
	long long persist = 0;
	time_t tick_time = time(NULL);
	for (;;) {
		int x, y, st, dirty = 0;
		long long now = mono_ms();
		enum page previous = g_page;
		int was_reverse = g_reverse;
		struct prefs before = g_pref;
		if (now >= refresh) {
			struct hw old = g_hw;
			refresh = now + 80;
			hw_refresh();
			dirty = visual_change(old, g_hw) | poll_file();
			if ((g_hw.call || g_in_call) && g_fat_owned)
				fat_restore();
			if (!g_reverse)
				sync_call_page();
			pe11_poll();
			if (g_cam_pid > 0 && waitpid(g_cam_pid, &st, WNOHANG) > 0)
				g_cam_pid = 0;
			if (g_reverse && g_cam_pid <= 0)
				cam_start_reverse();
		}
		if (now >= resume_until || g_in_call || g_hw.call || g_page != PG_HOME)
			resume = 0;
		if (resume && !g_reverse && !was_reverse && !g_in_call && !g_hw.call &&
		    g_page == PG_HOME && access("/tmp/zcd-ui-tap.q", F_OK) &&
		    (!strcmp(g_pref.source, "Bluetooth") ? (g_hw.bt == 3 || g_hw.bt == 5) : 1)) {
			resume = 0;
			restore_source();
			dirty = 1;
		}
		if (was_reverse != g_reverse) {
			FILE *rev;

			fprintf(stderr, "UI reverse=%d at=%lld\n", g_reverse, now);
			rotate_keep("/var/log/zcd-ui/reverse.log", 32768);
			rev = fopen("/var/log/zcd-ui/reverse.log", "a");
			if (rev) {
				fprintf(rev, "UI reverse=%d at=%lld\n", g_reverse, now);
				fclose(rev);
			}
			checkpoint_state("/var/log/zcd-ui/checkpoint.log", now);
			if (g_pressing || g_finger_down)
				g_touch_holdout = 1;
			g_pressing = 0;
			g_dragged = 0;
			g_press_id[0] = 0;
			if (g_reverse) {
				fat_restore();
			}
		}
		if (!aa_exit && now>=aa_next && live_ok() && !aa_attempted && !g_aa.pid) {
			aa_next=now+2000;
			unsigned kb=aa_available();
			int busy=g_reverse || g_in_call || g_hw.call || g_cam_pid>0 || g_fat_owned ||
			         g_finger_down || g_pressing || g_page!=PG_HOME ||
			         wifi_staging_busy() || aa_busy_live();
			if (aa_can_warm(now-aa_boot,kb,busy)) {
				aa_attempted=1;
				int mode=access("/etc/zcd-aa/allow-wired",F_OK) ? 1 : 2;
				if (!aa_start(&g_aa,0,0,mode)) {
					aa_auto=1;
					g_aa_started=now;
					g_aa_timeout=now+90000;
					g_aa_expired=0;
					strcpy(g_aa_progress,"Mounting runtime");
					aa_mark(now,"background_start",aa_boot);
				} else aa_mark(now,"background_unavailable",aa_boot);
			} else if (now-aa_boot>90000) {
				aa_attempted=1;
				aa_mark(now,"background_skipped",aa_boot);
			}
		}
		static long long aa_poll;
		if (aa_wifi_wait && !g_aa.pid) {
			if (g_page!=PG_AA || g_reverse || g_in_call || g_hw.call) {
				aa_wifi_wait=0;
				g_aa_note="Cancelled";
				dirty=1;
			} else if (g_aa_timeout && now>=g_aa_timeout) {
				aa_wifi_wait=0;
				g_aa_note="Timed out";
				dirty=1;
			} else if (!aa_wifi_staging()) {
				aa_wifi_wait=0;
				if (access("/etc/zcd-aa/allow-wired", F_OK)) {
					if (aa_start(&g_aa,g_reverse,g_in_call,1))
						g_aa_note="Check unavailable";
					else {
						g_aa_started=now;
						aa_mark(now,"manual_check",0);
						g_aa_timeout=now+90000;
						g_aa_expired=0;
						strcpy(g_aa_progress,"Mounting runtime");
						g_aa_note="Checking runtime";
					}
				} else if (g_fat_owned || g_cam_pid > 0 || g_hw.call ||
					   aa_begin(&g_aa, g_reverse, g_in_call)) {
					g_aa_note="Unavailable - check devices";
				} else {
					aa_request=now;
					aa_mark(aa_request,"cold_start",0);
					g_aa_timeout=now+60000;
					g_aa_note="Starting";
				}
				dirty=1;
			}
		}
		if (g_page==PG_AA && now>=aa_poll && !g_reverse && !g_in_call) {
			aa_poll=now+1000;
			char previous_devices[sizeof g_aa_devices];
			strcpy(previous_devices,g_aa_devices);
			aa_devices();
			if (strcmp(previous_devices,g_aa_devices))
				aa_mark(now,g_aa_devices,0);
			if (g_aa.ready) strcpy(g_aa_progress,"Prepared");
			else if (g_aa.pid && g_aa.checking)
				aa_set_progress(now,g_aa_started);
			dirty=1;
		}
		if (g_aa.pid && g_aa.checking) {
			if (g_aa_timeout && now>=g_aa_timeout) g_aa_expired=1;
			int ready=g_aa.ready;
			if (aa_auto && g_page==PG_AA) aa_auto=0;
			enum aa_result ar=aa_tick(&g_aa,now,g_reverse,g_hw.call || g_in_call,
			                         (!aa_auto && g_page!=PG_AA) || g_aa_expired || g_fat_owned || g_cam_pid>0);
			if (ar==AA_BUSY && g_aa.ready && !g_aa.cancelling) {
				if (!ready) {
					g_aa_timeout=0;
					aa_mark(now,"ready",g_aa_started);
					strcpy(g_aa_progress,"Prepared");
					dirty=1;
				}
				if (aa_queued && g_page==PG_AA) {
					aa_queued=0;
					if (aa_available()>=24000 && !aa_promote(&g_aa,g_reverse,g_hw.call || g_in_call)) {
						aa_mark(now,"warm_start",aa_request);
						g_aa_timeout=now+60000;
						g_pressing=g_dragged=0;
						g_press_id[0]=0;
						g_aa_note="Starting";
					} else {
						aa_mark(now,"start_blocked",aa_request);
						(void)aa_tick(&g_aa,now,0,0,1);
					}
				}
			}
			if (ar!=AA_BUSY) {
				int was_auto=aa_auto;
				if (ar==AA_EXITED) g_aa_verified=now;
				aa_auto=aa_queued=0;
				aa_mark(now,ar==AA_EXITED?"check_passed":ar==AA_CANCELLED?"cancelled":"failed",g_aa_started);
				if (ar==AA_EXITED) {
					aa_mark(now,was_auto?"background_verify":"manual_verify",g_aa_started);
					if (access("/etc/zcd-aa/allow-wired",F_OK)) {
						aa_mark(now,"phone_negotiation_skipped",0);
						aa_mark(now,"video_init_skipped",0);
						aa_mark(now,"first_frame_skipped",0);
					}
				}
				g_aa_note=ar==AA_EXITED?"LEHU check passed":
					ar==AA_CANCELLED?(g_aa_expired?"Timed out":"Cancelled"):
					g_aa.status==-1?"Cleanup failed":
					WIFEXITED(g_aa.status) && WEXITSTATUS(g_aa.status)==126?"Mount failed":"Runtime check failed";
				fprintf(stderr,"AA check ms=%lld result=%s status=%d %s %s usbfs=%d\n",
				        now-g_aa_started,g_aa_note,g_aa.status,g_aa_devices,
				        g_aa_health,!access("/dev/bus/usb",F_OK));
				dirty=1;
			}
		} else if (g_aa.pid) {
			/* The connection deadline must not terminate an established session. */
			if (g_aa_timeout && !access("/tmp/zcd-aa-connected",F_OK)) {
				aa_mark(now,"connected_marker",aa_request);
				g_aa_timeout=0;
			}
			enum aa_result ar = aa_tick(&g_aa, now, g_reverse, g_hw.call,
						    g_aa_timeout && now >= g_aa_timeout);

			g_touch_holdout = 1;
			drain_live_touch(now, &dirty);
			tap_queue(NULL, NULL);
			consume_knob();
			if (ar == AA_BUSY) {
				usleep(15000);
				continue;
			}
			g_pressing = g_dragged = 0;
			g_touch_holdout = g_finger_down;
			g_aa_note = ar == AA_ERROR ? "Launch failed - see logs" : "Stopped";
			if (g_reverse) {
				g_pre_rev = PG_HOME;
				cam_start_reverse();
			} else {
				home();
				sync_call_page();
			}
			dirty = 1;
		}
		if (aa_exit) {
			if (g_aa.pid) { usleep(15000); continue; }
			persist_ui_logs();
			fat_restore();
			if (save_due) (void)pref_flush();
			pe11_restore();
			zcd_close(&g_cv);
			return aa_exit;
		}
		fat_reap_player(0);
		touch_reap();
		if (g_page == PG_FATEST && g_fat_att.playing) {
			static long long fat_draw_due;

			if (now >= fat_draw_due) {
				fat_draw_due = now + 200;
				dirty = 1;
			}
		}
		if (g_gain_fault) {
			long long now_gain = mono_ms();

			if (!g_gain_retry_ms || now_gain - g_gain_retry_ms >= 1000) {
				g_gain_retry_ms = now_gain;
				(void)fat_try_gain_recover();
			}
		}
		if (g_fat_owned && g_fat_att.failed && !g_fat_att.playing)
			fat_restore();
		if ((g_hw.call || g_in_call) && g_fat_owned)
			fat_restore();
		if (!g_reverse)
			sync_call_page();
		if (g_fat_owned && g_page != PG_FATEST)
			fat_restore();
		if (g_reverse && g_fat_owned)
			fat_restore();
		if (g_reverse || was_reverse || previous != g_page) {
			tap_queue(NULL,NULL);
			g_bt_ask[0] = 0;
			if (g_pressing || g_finger_down)
				g_touch_holdout = 1;
			g_pressing = 0;
			g_dragged = 0;
			dirty = 1;
		}
		drain_live_touch(now, &dirty);
		if (g_reverse || g_touch_holdout)
			tap_queue(NULL, NULL);
		if (g_reverse) {
			consume_knob();
			(void)consume_lights();
		}
		if (!(g_reverse || was_reverse || previous != g_page || g_touch_holdout)) {
			consume_knob();
			static int learning;
			if (learning!=(g_page==PG_LEARN)) {
				learning=g_page==PG_LEARN;
				if (learning) {
					FILE *flag=fopen("/tmp/zcd-ui-learning","w");
					if (flag) {
						fprintf(flag, "%d\n", g_learn_role);
						fclose(flag);
					}
				} else unlink("/tmp/zcd-ui-learning");
			}
			dirty |= consume_panel();
			dirty |= consume_lights();
			if (g_bt_ask[0] && g_hw.bt != 3 && g_hw.bt != 5) {
				g_bt_ask[0] = 0;
				dirty = 1;
			} else if (tap_queue(&x, &y)) {
				const char *id = hit_at(x, y);
				resume = 0;
				if (g_page == PG_TOUCHCAL && strcmp(id, "back") &&
				    strcmp(id, "home") && strcmp(id, "calreset"))
					id = "caltap";
				/* Never record dialed digits or phone-screen coordinates. */
				static unsigned samples;
				if (samples++ < 256 && g_page != PG_PASS && g_page != PG_WIFI && g_page != PG_PHONE && g_page != PG_ACTIVE &&
				    g_page != PG_INCOMING && g_page != PG_CONTACTS && g_page != PG_RECENTS)
					fprintf(stderr, "UI at=%lld page=%s tap=%d,%d hit=%s\n",
						now, page_name(g_page), x, y, *id ? id : "miss");
				if (g_dragged && !strcmp(g_press_id, "volbar"))
					id = "";
				else if (g_dragged && abs(x - g_press_x) + abs(y - g_press_y) > 24)
					id = "";
				g_pressing = 0;
				g_dragged = 0;
				if (g_press_ms && now - g_press_ms >= 800 && !g_dragged &&
				    g_page != PG_PASS && g_page != PG_WIFI && g_page != PG_PHONE && g_page != PG_ACTIVE &&
				    g_page != PG_INCOMING && g_page != PG_CONTACTS &&
				    g_page != PG_RECENTS)
					fprintf(stderr, "UI at=%lld page=%s longpress=%s\n",
						now, page_name(g_page), *id ? id : "miss");
				if (*id) {
					int act;

					touch_feedback();
					act = action(id, x);
					if ((act==2 || act==3 || act==4) && g_aa.pid) {
						aa_exit=act;
						(void)aa_tick(&g_aa,now,0,0,1);
						dirty=1;
						continue;
					}
					if (act == 2 || act == 4) {
						persist_ui_logs();
						fat_restore();
						if (save_due)
							(void)pref_flush();
						pe11_restore();
						zcd_close(&g_cv);
						return act;
					}
					if (act == 3) {
						persist_ui_logs();
						fat_restore();
						persist_ui_logs();
						zcd_close(&g_cv);
						return 3;
					}
					dirty = 1;
				}
			}
		}
		if (g_page == PG_ACTIVE && time(NULL) != tick_time) {
			tick_time = time(NULL);
			dirty = 1;
		}
		if (g_page == PG_FATEST && g_fat_att.playing)
			dirty = 1;
		/* Camera preview owns /dev/fb0 while PE11 stays low. */
		if (!g_reverse && (dirty || memcmp(&before, &g_pref, sizeof before)))
			render();
		if (save_due && mono_ms() >= save_due) {
			if (pref_flush())
				fprintf(stderr, "UI preference save failed\n");
			save_due = 0;
		}
		if (live_ok() && backlight_ok && applied_bri != active_brightness()) {
			applied_bri = active_brightness();
			backlight_ok = set_backlight("/sys/class/backlight", applied_bri);
		}
		static long long wifi_due;
		if (live_ok() && !g_reverse && now >= wifi_due) {
			wifi_due = now + 2000;
			struct wifi_probe w = wifi_read("/sys/bus/usb/devices");
			if (w.present != wifi.present || w.bound != wifi.bound ||
			    w.net != wifi.net || strcmp(w.ip,wifi.ip)) {
				wifi = w;
				fprintf(stderr,"UI t3u present=%d driver=%d netdev=%d ipv4=%d\n",
					w.present,w.bound,w.net,!!w.ip[0]);
				checkpoint = 0;
				if (g_page == PG_CONN) render();
			}
			if (g_page == PG_WIFI && !g_pressing) render();
		}
		if (g_page != PG_PASS && secret[0]) wipe_pass();
		if (g_page != PG_WIFI) netnote[0]=0;
		if (live_ok() && now >= checkpoint) {
			checkpoint = now + 30000;
			if (checkpoint_state("/var/log/zcd-ui/checkpoint.log", now))
				fprintf(stderr, "UI checkpoint failed\n");
			if (g_pref.clock_manual) {
				man_stamp();
				pref_save();
			}
		}
		if (live_ok() && now >= persist) {
			persist = now + 15000;
			persist_ui_logs();
		}
		usleep(15000);
	}
}

/* 0105 FM station selection and scanning.
 * Derived from this radio's fm.drv and the desktop radio receiver.
 * Factory area 3 uses 87.5 to 108.0 MHz in 100 kHz steps.
 * The verified 106.7 path stays in the separate zcd-fm binary.
 * Tuner analog gain stays at the verified diagnostic value 3.
 * Execution needs --execute, ZCD_FM_EXECUTE=1 and ZCD_FM_TUNER_CONSENT=1.
 */
#define ZCD_FM_TUNER
#define main zcd_fm_legacy_main
int main(int argc, char **argv);
#include "zcd-fm.c"
#undef main
#include <signal.h>
#include <time.h>

#define BAND_MIN 8750
#define BAND_MAX 10800
#define DESKTOP_STEP 10
#define MAX_STATIONS 50
#define GAIN 3

static volatile sig_atomic_t g_quit;
static int g_model;

static void on_quit(int sig)
{
	(void)sig;
	g_quit = 1;
}

static unsigned channel(unsigned f)
{
	return (f - 6000) / 5;
}

static int in_band(unsigned f)
{
	return f >= BAND_MIN && f <= BAND_MAX && f % 5 == 0;
}

/* Offline model: two synthetic stations answer the factory seek. */
static void model_seek(unsigned start, unsigned stop)
{
	static const unsigned stations[] = { 9550, 10670 };
	unsigned i, at = stop;

	g_dry[0x04] = 0x58;
	for (i = 0; i < 2; i++) {
		if (stations[i] >= start && stations[i] <= stop) {
			at = stations[i];
			g_dry[0x04] = 0x50;
			break;
		}
	}
	g_dry[0x07] = channel(at) & 0xff;
	g_dry[0x0a] = (g_dry[0x0a] & ~3u) | (channel(at) >> 8);
	g_dry[0x00] &= ~2u;
	g_dry[0x02] = 40;
	g_dry[0x03] = 90;
}

/* fm.drv 0x764. Stop bits 9:8 go to register 0x0a bits 5:4. */
static int factory_range(unsigned start, unsigned stop, unsigned step)
{
	unsigned a = channel(start), b = channel(stop);

	if (!in_band(start) || !in_band(stop) || start > stop || step > 2)
		return 1;
	return fm_write(0x08, a & 0xff) || fm_write(0x09, b & 0xff) ||
	       fm_write(0x0a, ((0x30 & (b >> 4)) | (0x0c & (a >> 6)) | (step << 6)) & 0xff);
}

static int current_freq(unsigned *f)
{
	unsigned hi, lo;

	if (fm_read(0x0a, &hi) || fm_read(0x07, &lo))
		return 1;
	*f = 6000 + (((hi & 3) << 8) | lo) * 5;
	return 0;
}

/* fm.drv 0x14b0 -> 0x13d0. */
static int factory_station(unsigned f)
{
	unsigned v, imr = 0, now;

	if (!in_band(f))
		return 1;
	if ((g_cid1 & 3) == 2 && f == 10710)
		imr = 0x40;
	if (!g_saved_ready) {
		g_saved16 = 0x02;
		g_saved17 = 0x54;
		if (fm_read(0x46, &g_saved46))
			return 1;
	}
	if (fm_rmw(0x49, 0x0f, 0x0a) || helper_510() || fm_rmw(0x01, 0x40, imr) ||
	    factory_range(f, f, 1) || fm_write(0x16, g_saved16) || fm_write(0x17, g_saved17) ||
	    fm_write(0x46, g_saved46) || fm_rmw(0x00, 0x01, 0x01) || write_channel(channel(f)) ||
	    fm_rmw(0x00, 0x02, 0x02) || fm_write(0x4f, 0x80) || fm_read(0x4f, &v) ||
	    fm_write(0x4f, v >> 1) || fm_rmw(0x49, 0x0f, 0x00) || factory_mute(0) ||
	    set_volume(GAIN) || factory_mute(0))
		return 1;
	/* Desktop 0x13ec waits 30 ticks before unmuting. */
	if (g_execute)
		usleep(300000);
	else {
		g_dry[0x00] &= ~2u;
		if (g_model)
			g_dry[0x04] = 0x50;
	}
	if (current_freq(&now))
		return 1;
	printf("tuner tuned freq=%u readback=%u\n", f, now);
	return now != f;
}

/* fm.drv 0xbdc with the default threshold index 1 (table entry 0x1d08). */
static int seek_setup(void)
{
	const unsigned entry = 0x1d08;

	return fm_rmw(0x49, 0x0f, 0x0a) || fm_rmw(0x1b, 0x08, 0x08) || fm_rmw(0x27, 0x30, 0x30) ||
	       fm_rmw(0x1d, 0x40, 0x00) || fm_write(0x2f, 0x00) || fm_write(0x37, 0x00) ||
	       fm_rmw(0x38, 0x3f, 0x03) || fm_rmw(0x39, 0xc0, 0x00) || fm_rmw(0x3a, 0xc0, 0x40) ||
	       fm_rmw(0x01, 0x3f, 5 + (entry >> 8)) || fm_rmw(0x39, 0x3f, entry & 0xff);
}

static time_t seconds(void)
{
	struct timespec ts;

	clock_gettime(CLOCK_MONOTONIC, &ts);
	return ts.tv_sec;
}

static void poll_wait(unsigned arg)
{
	if (g_execute)
		usleep((arg < 10 ? 1 : arg / 10 + 1) * 10000);
}

/* fm.drv 0xcc0, called from the per-channel check 0x14e4. */
static int channel_valid(unsigned f, int *valid)
{
	unsigned sys, st, snr, n;
	int left = 100;

	*valid = 0;
	if (factory_range(f, f, 0) || fm_rmw(0x00, 0x03, 0x02))
		return 1;
	if (g_model)
		model_seek(f, f);
	else if (!g_execute) {
		g_dry[0x04] = 0x08;
		g_dry[0x00] &= ~2u;
	}
	g_quiet = 1;
	do {
		if (fm_read(0x00, &sys))
			return 1;
		poll_wait(5);
		left--;
	} while ((sys & 2) && left && !g_quit);
	if (fm_read(0x04, &st))
		return 1;
	g_quiet = 0;
	if (st & 0x08)
		return 0;
	if (fm_read(0x02, &snr))
		return 1;
	poll_wait(10);
	if (snr > 25) {
		*valid = 1;
		return 0;
	}
	n = 0;
	g_quiet = 1;
	for (left = 0; left < 10; left++) {
		poll_wait(2);
		if (fm_read(0x04, &st))
			return 1;
		n += !(st & 1);
		if (n >= 3) {
			*valid = 1;
			break;
		}
	}
	g_quiet = 0;
	return 0;
}

/* fm.drv 0x12fc -> 0x10fc on the default auto-search path. */
static int search_from(unsigned start, unsigned *found)
{
	unsigned sys, st, f;
	int left = 1000;
	time_t began = seconds();

	*found = 0;
	if (factory_mute(1) || seek_setup())
		return 1;
	if ((g_cid1 & 3) == 1) {
		for (f = start; !g_quit; f += 5) {
			int valid;

			if (channel_valid(f, &valid))
				return 1;
			if (valid) {
				*found = f;
				return 0;
			}
			if (f >= BAND_MAX)
				break;
		}
		return 0;
	}
	if (factory_range(start, BAND_MAX, 0) || fm_rmw(0x00, 0x03, 0x02))
		return 1;
	if (g_model) {
		model_seek(start, BAND_MAX);
	} else if (!g_execute) {
		g_dry[0x04] = 0x08;
		g_dry[0x07] = channel(BAND_MAX) & 0xff;
		g_dry[0x0a] = (g_dry[0x0a] & ~3u) | (channel(BAND_MAX) >> 8);
	}
	g_quiet = 1;
	while (!g_quit) {
		if (fm_read(0x00, &sys))
			return 1;
		poll_wait(60);
		left--;
		if (fm_read(0x04, &st) || current_freq(&f))
			return 1;
		if (!(st & 0x08)) {
			if (f >= start && in_band(f))
				*found = f;
			break;
		}
		if (f >= BAND_MAX || !left)
			break;
		/* Factory limit is 1000 polls; bound the wait on this radio. */
		if (g_execute && seconds() - began > 30) {
			g_quiet = 0;
			printf("tuner search time limit at freq=%u\n", f);
			break;
		}
	}
	g_quiet = 0;
	return 0;
}

/* Desktop 0xefc auto search, started at the bottom of the band by 0x18c8. */
static int auto_scan(void)
{
	unsigned list[MAX_STATIONS], n = 0, cur = BAND_MIN, f, rssi, snr;
	time_t t0 = seconds();

	if (factory_mute(1))
		return 1;
	while (n < MAX_STATIONS && cur + DESKTOP_STEP <= BAND_MAX && !g_quit) {
		if (g_execute && seconds() - t0 > 120) {
			printf("tuner scan time limit at freq=%u\n", cur);
			break;
		}
		if (search_from(cur + DESKTOP_STEP, &f))
			return 1;
		if (!f)
			break;
		if (fm_read(0x03, &rssi) || fm_read(0x02, &snr))
			return 1;
		list[n++] = f;
		printf("tuner station freq=%u rssi=%u snr=%u\n", f, rssi, snr);
		fflush(stdout);
		cur = f;
	}
	printf("tuner scan done stations=%u\n", n);
	if (g_quit)
		return 1;
	return factory_station(n ? list[0] : BAND_MIN);
}

/* Desktop seek with the per-channel check, wrapping once around the band. */
static int seek_next(unsigned from, int dir)
{
	unsigned f = from, i, count = (BAND_MAX - BAND_MIN) / DESKTOP_STEP + 1;
	time_t t0 = seconds();

	for (i = 0; i < count && !g_quit; i++) {
		int valid;

		if (g_execute && seconds() - t0 > 60) {
			printf("tuner seek time limit at freq=%u\n", f);
			break;
		}

		if (dir > 0)
			f = f + DESKTOP_STEP > BAND_MAX ? BAND_MIN : f + DESKTOP_STEP;
		else
			f = f < BAND_MIN + DESKTOP_STEP ? BAND_MAX : f - DESKTOP_STEP;
		/* Log the first repeated write sequence in full. */
		g_brief = i > 0;
		if (factory_mute(1) || seek_setup() || channel_valid(f, &valid)) {
			g_brief = 0;
			return 1;
		}
		g_brief = 0;
		if (valid) {
			printf("tuner seek found freq=%u\n", f);
			return factory_station(f);
		}
	}
	if (g_quit)
		return 1;
	printf("tuner seek found none\n");
	return factory_station(from);
}

static int report(void)
{
	unsigned rssi, snr, st, f;

	if (fm_read(0x03, &rssi) || fm_read(0x02, &snr) || fm_read(0x04, &st) || current_freq(&f))
		return 1;
	printf("tuner status freq=%u rssi=%u snr=%u fsm=%u stereo=%u\n",
	       f, rssi, snr, (st >> 4) & 7, (st & 1) ? 0 : 1);
	return 0;
}

static int open_gate(const char *name)
{
	const char *v = getenv(name);

	return v && !strcmp(v, "1");
}

int main(int argc, char **argv)
{
	const char *mode = argc > 1 ? argv[1] : "";
	unsigned f = 0;
	int i, rc = 0, need_rx = 1;

	for (i = 2; i < argc; i++) {
		if (!strcmp(argv[i], "--execute"))
			g_execute = 1;
		else if (!strcmp(argv[i], "--freq") && i + 1 < argc)
			f = (unsigned)strtoul(argv[++i], NULL, 10);
#ifdef ZCD_FM_MODEL
		else if (!strcmp(argv[i], "--model"))
			g_model = 1;
#endif
		else
			return 2;
	}
	if (strcmp(mode, "open") && strcmp(mode, "tune") && strcmp(mode, "seek-up") &&
	    strcmp(mode, "seek-down") && strcmp(mode, "scan") && strcmp(mode, "status")) {
		fprintf(stderr, "usage: zcd-fm-tuner open|tune|seek-up|seek-down|scan|status [--freq N] [--execute]\n");
		return 2;
	}
	if (strcmp(mode, "scan") && strcmp(mode, "status") && !in_band(f)) {
		fprintf(stderr, "refusing frequency %u outside 87.5-108.0 MHz\n", f);
		return 2;
	}
	if (g_execute && (!open_gate("ZCD_FM_EXECUTE") || !open_gate("ZCD_FM_TUNER_CONSENT"))) {
		fprintf(stderr, "refusing tuner writes without consent\n");
		return 3;
	}
	if (g_execute && g_model)
		return 2;
#ifdef __arm__
	/* Planning without the bus is a development aid only. */
	if (!g_execute) {
		fprintf(stderr, "tuner needs --execute on the radio\n");
		return 3;
	}
#endif
	signal(SIGTERM, on_quit);
	signal(SIGINT, on_quit);
	if (open_bus())
		return 1;
	printf("zcd-fm-tuner mode=%s execute=%d gain=%d\n", mode, g_execute, GAIN);
	if (!strcmp(mode, "open")) {
		rc = factory_init_common(1) || factory_open(GAIN) || factory_station(f);
		need_rx = 0;
	}
	if (!rc && need_rx) {
		unsigned sys = 0;

		rc = identify();
		if (!rc && g_execute)
			rc = fm_read(0x00, &sys) || (sys & 0x30) != 0x10;
		if (rc)
			fprintf(stderr, "tuner is not receiving\n");
	}
	if (!rc) {
		if (!strcmp(mode, "tune"))
			rc = factory_station(f);
		else if (!strcmp(mode, "seek-up"))
			rc = seek_next(f, 1);
		else if (!strcmp(mode, "seek-down"))
			rc = seek_next(f, -1);
		else if (!strcmp(mode, "scan"))
			rc = auto_scan();
		else if (!strcmp(mode, "status"))
			rc = report();
	}
	close_bus();
	return rc || g_quit ? 1 : 0;
}

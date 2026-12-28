#define _DEFAULT_SOURCE
/* QN8035 helper for ZCD7106.
 * Default is dry-run: print the factory plan and exit.
 * I2C writes happen only with --execute and ZCD_FM_EXECUTE=1.
 * Phase 1 uses the standard approved init: reset, clock, 0x54/0x2D/0x43.
 * Phase 2 uses the complete approved factory init and station-set path
 * documented from this radio's fm.drv. Seek helpers are not used.
 * MCU 0x83/0x84 are not sent.
 */
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#ifdef __linux__
#include <linux/i2c-dev.h>
#include <sys/ioctl.h>
#endif

#define ZCD_FM_SLAVE 0x10
#define ZCD_FM_STATION_10K 10670
#define ZCD_FM_RSSI_MIN 40

static int g_execute;
#ifdef ZCD_FM_TUNER
static int g_quiet;
static int g_brief;
#endif
static int g_fd = -1;
static unsigned g_dry[256];
static int g_dry_ready;
static unsigned g_cid1;
static int g_identified;
static unsigned g_saved16 = 0x02;
static unsigned g_saved17 = 0x54;
static unsigned g_saved46;
static int g_saved_ready;

static void dry_init(void)
{
	if (g_dry_ready)
		return;
	g_dry[0x00] = 0x21;
	g_dry[0x01] = 0x00;
	g_dry[0x05] = 0x42;
	g_dry[0x06] = 0x84;
	g_dry[0x07] = 0x30;
	g_dry[0x0a] = 0x7a;
	g_dry[0x14] = 0x47;
	g_dry[0x15] = 0x01;
	g_dry[0x16] = 0x08;
	g_dry[0x17] = 0x5c;
	g_dry[0x46] = 0x00;
	g_dry[0x47] = 0x00;
	g_dry[0x4f] = 0x80;
	g_dry_ready = 1;
}

static int allowed_write(unsigned reg)
{
#ifdef ZCD_FM_TUNER
	/* Factory seek setup at fm.drv 0xbdc. */
	switch (reg) {
	case 0x27:
	case 0x2f:
	case 0x37:
	case 0x38:
	case 0x39:
	case 0x3a:
		return 1;
	}
#endif
	switch (reg) {
	case 0x00:
	case 0x01:
	case 0x07:
	case 0x08:
	case 0x09:
	case 0x0a:
	case 0x14:
	case 0x15:
	case 0x16:
	case 0x17:
	case 0x19:
	case 0x1b:
	case 0x1d:
	case 0x2c:
	case 0x2d:
	case 0x34:
	case 0x35:
	case 0x36:
	case 0x3e:
	case 0x40:
	case 0x41:
	case 0x42:
	case 0x43:
	case 0x45:
	case 0x46:
	case 0x47:
	case 0x49:
	case 0x4a:
	case 0x4c:
	case 0x4f:
	case 0x54:
		return 1;
	default:
		return 0;
	}
}

static int wait_calibration(void);
static int identify(void);
static int require_identity(void);

static void print_write(unsigned reg, unsigned val)
{
#ifdef ZCD_FM_TUNER
	if (g_brief)
		return;
#endif
	printf("fm write slave=0x%02x reg=0x%02x val=0x%02x\n",
	       ZCD_FM_SLAVE, reg & 0xff, val & 0xff);
}

static void factory_delay(unsigned arg)
{
	unsigned ticks;

	if (arg < 10)
		ticks = 1;
	else
		ticks = (arg / 10) + 1;
	printf("fm delay arg=%u ticks=%u\n", arg, ticks);
	if (g_execute)
		usleep(ticks * 10000);
}

static int open_bus(void)
{
#ifdef __linux__
	if (!g_execute)
		return 0;
	g_fd = open("/dev/i2c-0", O_RDWR);
	if (g_fd < 0) {
		perror("open /dev/i2c-0");
		return 1;
	}
	if (ioctl(g_fd, I2C_SLAVE, ZCD_FM_SLAVE) < 0) {
		perror("I2C_SLAVE 0x10");
		close(g_fd);
		g_fd = -1;
		return 1;
	}
	return 0;
#else
	fprintf(stderr, "I2C apply is Linux-only\n");
	return 1;
#endif
}

static void close_bus(void)
{
	if (g_fd >= 0) {
		close(g_fd);
		g_fd = -1;
	}
}

static int fm_write(unsigned reg, unsigned val)
{
	if (!allowed_write(reg)) {
		fprintf(stderr, "refusing unapproved tuner write 0x%02x\n",
			reg);
		return 1;
	}
	print_write(reg, val);
	if (!g_execute) {
		dry_init();
		g_dry[reg & 0xff] = val & 0xff;
		return 0;
	}
#ifdef __linux__
	{
		unsigned char buf[2];

		buf[0] = (unsigned char)reg;
		buf[1] = (unsigned char)val;
		if (write(g_fd, buf, 2) != 2) {
			fprintf(stderr, "nack fm write 0x%02x: %s\n", reg,
				strerror(errno));
			return 1;
		}
#ifdef ZCD_FM_TUNER
		if (g_brief)
			return 0;
#endif
		printf("ack fm write 0x%02x=0x%02x\n", reg & 0xff, val & 0xff);
	}
	return 0;
#else
	return 1;
#endif
}

static int fm_read(unsigned reg, unsigned *val)
{
#ifdef ZCD_FM_TUNER
	if (g_execute && (g_quiet || g_brief)) {
		unsigned char addr = (unsigned char)reg, data = 0;

		if (write(g_fd, &addr, 1) != 1 || read(g_fd, &data, 1) != 1) {
			fprintf(stderr, "nack fm read 0x%02x\n", reg);
			return 1;
		}
		*val = data;
		return 0;
	}
#endif
	printf("fm read slave=0x%02x reg=0x%02x\n", ZCD_FM_SLAVE, reg & 0xff);
	if (!g_execute) {
		dry_init();
		*val = g_dry[reg & 0xff];
		printf("fm read 0x%02x=0x%02x\n", reg & 0xff, *val);
		return 0;
	}
#ifdef __linux__
	{
		unsigned char addr = (unsigned char)reg;
		unsigned char data = 0;

		if (write(g_fd, &addr, 1) != 1) {
			fprintf(stderr, "nack fm read addr 0x%02x: %s\n", reg,
				strerror(errno));
			return 1;
		}
		if (read(g_fd, &data, 1) != 1) {
			fprintf(stderr, "nack fm read data 0x%02x: %s\n", reg,
				strerror(errno));
			return 1;
		}
		*val = data;
		printf("fm read 0x%02x=0x%02x\n", reg & 0xff, *val);
	}
	return 0;
#else
	(void)val;
	return 1;
#endif
}

static int fm_rmw(unsigned reg, unsigned mask, unsigned val)
{
	unsigned cur = 0;
	unsigned next;

	if (fm_read(reg, &cur) != 0)
		return 1;
	next = (cur & ~mask) | (val & mask);
#ifdef ZCD_FM_TUNER
	if (g_brief)
		return fm_write(reg, next);
#endif
	printf("fm rmw reg=0x%02x mask=0x%02x val=0x%02x cur=0x%02x next=0x%02x\n",
	       reg & 0xff, mask & 0xff, val & 0xff, cur & 0xff, next & 0xff);
	return fm_write(reg, next);
}

static int identify(void)
{
	unsigned cid1 = 0;
	unsigned cid2 = 0;
	unsigned sys = 0;
	unsigned ch = 0;
	unsigned step = 0;
	unsigned vol = 0;
	unsigned xtal0 = 0;
	unsigned xtal1 = 0;
	unsigned xtal2 = 0;

	if (fm_read(0x05, &cid1) != 0)
		return 1;
	if (fm_read(0x06, &cid2) != 0)
		return 1;
	if (fm_read(0x00, &sys) != 0)
		return 1;
	if (fm_read(0x07, &ch) != 0)
		return 1;
	if (fm_read(0x0a, &step) != 0)
		return 1;
	if (fm_read(0x14, &vol) != 0)
		return 1;
	if (fm_read(0x15, &xtal0) != 0)
		return 1;
	if (fm_read(0x16, &xtal1) != 0)
		return 1;
	if (fm_read(0x17, &xtal2) != 0)
		return 1;
	g_cid1 = cid1;
	g_identified = 1;
	printf("fm identify cid1=0x%02x cid2=0x%02x sys=0x%02x ch=0x%02x step=0x%02x vol=0x%02x xtal=0x%02x,0x%02x,0x%02x variant=%u\n",
	       cid1, cid2, sys, ch, step, vol, xtal0, xtal1, xtal2,
	       cid1 & 0x03);
	if (cid2 != 0x84) {
		fprintf(stderr, "tuner CID2 0x%02x is not the QN8035 value 0x84\n",
			cid2);
		return 1;
	}
	return 0;
}

static int require_identity(void)
{
	if (g_identified)
		return 0;
	return identify();
}

static int save_init_regs(void)
{
	if (fm_read(0x16, &g_saved16) != 0)
		return 1;
	if (fm_read(0x17, &g_saved17) != 0)
		return 1;
	if (fm_read(0x46, &g_saved46) != 0)
		return 1;
	g_saved_ready = 1;
	printf("fm saved init 0x16=0x%02x 0x17=0x%02x 0x46=0x%02x\n",
	       g_saved16, g_saved17, g_saved46);
	return 0;
}

static int factory_init_common(int complete)
{
	unsigned cid1 = 0;
	unsigned xtal0 = 0;
	unsigned xtal1 = 0;
	unsigned xtal2 = 0;
	unsigned cca = 0;

	if (identify() != 0)
		return 1;
	printf("fm factory init start complete=%d\n", complete);
	if (fm_write(0x00, 0x81) != 0)
		return 1;
	factory_delay(10);
	if (fm_read(0x05, &cid1) != 0)
		return 1;
	g_cid1 = cid1;
	printf("fm factory init cid1=0x%02x variant=%u\n", cid1, cid1 & 0x03);
	if (fm_rmw(0x01, 0x80, 0x00) != 0)
		return 1;
	if (fm_write(0x15, 0xdc) != 0)
		return 1;
	if (fm_write(0x16, 0x02) != 0)
		return 1;
	if (fm_write(0x17, 0x54) != 0)
		return 1;
	factory_delay(10);
	if (fm_write(0x54, 0x47) != 0)
		return 1;
	if (complete) {
		if (fm_write(0x19, 0x40) != 0)
			return 1;
	} else {
		printf("fm phase1 skips complete-factory write 0x19=0x40\n");
	}
	if (fm_write(0x2d, 0xd6) != 0)
		return 1;
	if (fm_write(0x43, 0x10) != 0)
		return 1;
	if (complete && (cid1 & 0x03) == 2) {
		if (fm_rmw(0x47, 0x0c, 0x08) != 0)
			return 1;
	} else if ((cid1 & 0x03) == 2) {
		printf("fm phase1 skips complete-factory rmw 0x47 mask 0x0c val 0x08\n");
	}
	if (save_init_regs() != 0)
		return 1;
	if (wait_calibration() != 0)
		return 1;
	if (!complete) {
		if (fm_write(0x00, 0x21) != 0)
			return 1;
	}
	if (fm_read(0x01, &cca) != 0)
		return 1;
	if (fm_read(0x15, &xtal0) != 0)
		return 1;
	if (fm_read(0x16, &xtal1) != 0)
		return 1;
	if (fm_read(0x17, &xtal2) != 0)
		return 1;
	printf("fm factory clock readback 0x01=0x%02x 0x15=0x%02x 0x16=0x%02x 0x17=0x%02x 0x46=0x%02x\n",
	       cca, xtal0, xtal1, xtal2, g_saved46);
	printf("fm factory init done xtal_div=732 pll_dlt=2688 ref=24MHz complete=%d\n",
	       complete);
	return 0;
}

static int wait_calibration(void)
{
	unsigned status = 0;
	unsigned fsm;
	int n;

	for (n = 0; n < 20; n++) {
		if (fm_read(0x04, &status) != 0)
			return 1;
		fsm = (status >> 4) & 0x07;
		printf("fm calibration status1=0x%02x fsm=%u\n", status, fsm);
		if (!g_execute)
			return 0;
		if (fsm != 1 && fsm != 2 && fsm != 4)
			return 0;
		usleep(20000);
	}
	printf("fm calibration still busy status1=0x%02x\n", status);
	return 0;
}

static int write_channel(unsigned ch)
{
	unsigned ch_hi = 0;

	if (fm_write(0x07, ch & 0xff) != 0)
		return 1;
	if (fm_read(0x0a, &ch_hi) != 0)
		return 1;
	ch_hi = (ch_hi & ~0x03) | ((ch >> 8) & 0x03);
	return fm_write(0x0a, ch_hi);
}

static int tune_restore(int complete)
{
	unsigned ch = (unsigned)((ZCD_FM_STATION_10K - 6000) / 5);

	if (require_identity() != 0)
		return 1;
	if (!g_saved_ready) {
		g_saved16 = 0x02;
		g_saved17 = 0x54;
		if (fm_read(0x46, &g_saved46) != 0)
			return 1;
	}
	if (fm_write(0x16, g_saved16) != 0)
		return 1;
	if (fm_write(0x17, g_saved17) != 0)
		return 1;
	if (complete) {
		if (fm_write(0x46, g_saved46) != 0)
			return 1;
	} else {
		printf("fm phase1 skips complete-factory restore 0x46=0x%02x\n",
		       g_saved46);
	}
	if (fm_rmw(0x00, 0x01, 0x01) != 0)
		return 1;
	if (write_channel(ch) != 0)
		return 1;
	printf("fm tune station=WLTW freq_mhz=106.7 channel=%u complete=%d\n",
	       ch, complete);
	return 0;
}

static int scan_range(unsigned start_freq, unsigned stop_freq, unsigned step)
{
	unsigned start = (start_freq - 6000) / 5;
	unsigned stop = (stop_freq - 6000) / 5;
	unsigned packed;

	if (fm_write(0x08, start & 0xff) != 0)
		return 1;
	packed = 0x0c & (start >> 6);
	if (fm_write(0x09, stop & 0xff) != 0)
		return 1;
	packed = (0x30 & (stop << 4)) | packed | (step << 6);
	printf("fm scan range start=%u stop=%u step=%u 0x08=0x%02x 0x09=0x%02x 0x0a=0x%02x\n",
	       start, stop, step, start & 0xff, stop & 0xff, packed & 0xff);
	return fm_write(0x0a, packed & 0xff);
}

static int helper_510(void)
{
	if (fm_rmw(0x1b, 0x08, 0x00) != 0)
		return 1;
	if (fm_rmw(0x2c, 0x3f, 0x12) != 0)
		return 1;
	if (fm_rmw(0x1d, 0x40, 0x00) != 0)
		return 1;
	if (fm_rmw(0x41, 0x0f, 0x0a) != 0)
		return 1;
	if (fm_write(0x45, 0x50) != 0)
		return 1;
	if (fm_rmw(0x40, 0x70, 0x70) != 0)
		return 1;
	if (fm_rmw(0x19, 0x80, 0x80) != 0)
		return 1;
	if (fm_rmw(0x3e, 0x80, 0x80) != 0)
		return 1;
	if (fm_rmw(0x41, 0xe0, 0xc0) != 0)
		return 1;
	if ((g_cid1 & 0x03) == 1) {
		if (fm_rmw(0x42, 0x10, 0x10) != 0)
			return 1;
	} else {
		printf("fm helper 0x510 skips 0x42 rmw because cid1 variant=%u\n",
		       g_cid1 & 0x03);
	}
	if (fm_rmw(0x34, 0x7f, 0x0a) != 0)
		return 1;
	if (fm_rmw(0x35, 0x7f, 0x33) != 0)
		return 1;
	return fm_rmw(0x36, 0x7f, 0x0a);
}

static int factory_mute(int mute)
{
	unsigned variant = g_cid1 & 0x03;

	if (variant == 1) {
		return fm_rmw(0x4c, 0x0b, mute ? 0x0b : 0x00);
	}
	return fm_rmw(0x4a, 0x20, mute ? 0x20 : 0x00);
}

static int station_set(void)
{
	unsigned imr = 0;
	unsigned reg4f = 0;
	unsigned freq = ZCD_FM_STATION_10K;

	if (fm_rmw(0x49, 0x0f, 0x0a) != 0)
		return 1;
	if (helper_510() != 0)
		return 1;
	if (freq == 8430 || freq == 7290 || freq == 6910)
		imr = 0x40;
	if ((g_cid1 & 0x03) == 2 && (freq == 10710 || freq == 7860))
		imr = 0x40;
	if (fm_rmw(0x01, 0x40, imr) != 0)
		return 1;
	if (scan_range(freq, freq, 1) != 0)
		return 1;
	if (tune_restore(1) != 0)
		return 1;
	if (fm_rmw(0x00, 0x02, 0x02) != 0)
		return 1;
	if (fm_write(0x4f, 0x80) != 0)
		return 1;
	if (fm_read(0x4f, &reg4f) != 0)
		return 1;
	if (fm_write(0x4f, reg4f >> 1) != 0)
		return 1;
	if (fm_rmw(0x49, 0x0f, 0x00) != 0)
		return 1;
	return factory_mute(0);
}

static int set_volume(unsigned analog)
{
	if (require_identity() != 0)
		return 1;
	if (analog != 3 && analog != 7) {
		fprintf(stderr, "0086 tuner analog gain must be 3 or 7\n");
		return 2;
	}
	if (fm_rmw(0x14, 0x80, 0x00) != 0)
		return 1;
	if (fm_rmw(0x14, 0x07, analog) != 0)
		return 1;
	if (fm_rmw(0x14, 0x38, 0x00) != 0)
		return 1;
	printf("fm volume analog=%u digital=0\n", analog);
	return 0;
}

static int enter_rx(unsigned analog)
{
	if (require_identity() != 0)
		return 1;
	if (fm_write(0x00, 0x11) != 0)
		return 1;
	if (set_volume(analog) != 0)
		return 1;
	printf("fm rx SYSTEM1=0x11 analog=%u\n", analog);
	if (g_execute)
		usleep(300000);
	return 0;
}

static int factory_open(unsigned analog)
{
	if (fm_write(0x00, 0x11) != 0)
		return 1;
	if (set_volume(analog) != 0)
		return 1;
	return factory_mute(0);
}

static int read_status(void)
{
	unsigned rssi = 0;
	unsigned snr = 0;
	unsigned status = 0;
	unsigned sys = 0;
	unsigned ch = 0;
	unsigned step = 0;
	unsigned fsm;
	unsigned stereo;
	unsigned receiving;

	if (fm_read(0x03, &rssi) != 0)
		return 1;
	if (fm_read(0x02, &snr) != 0)
		return 1;
	if (fm_read(0x04, &status) != 0)
		return 1;
	if (fm_read(0x00, &sys) != 0)
		return 1;
	if (fm_read(0x07, &ch) != 0)
		return 1;
	if (fm_read(0x0a, &step) != 0)
		return 1;
	fsm = (status >> 4) & 0x07;
	stereo = (status & 0x01) ? 0 : 1;
	receiving = (fsm == 5) ? 1 : 0;
	printf("fm status rssi=%u rssi_dbuv=%d snr=%u status1=0x%02x fsm=%u receiving=%u stereo=%u agc_settled=%u agc_error=%u sys=0x%02x ch=0x%02x step=0x%02x\n",
	       rssi, (int)rssi - 43, snr, status, fsm, receiving, stereo,
	       (status & 0x04) ? 1 : 0, (status & 0x02) ? 1 : 0, sys, ch, step);
	if (!g_execute) {
		printf("fm reception host-test\n");
		return 0;
	}
	if (receiving && rssi >= ZCD_FM_RSSI_MIN) {
		printf("fm reception established rssi=%u stereo=%u\n", rssi,
		       stereo);
		return 0;
	}
	printf("fm reception not established rssi=%u fsm=%u\n", rssi, fsm);
	printf("cabin silence is not a confirmed amplifier failure\n");
	return 0;
}

static int factory_close(void)
{
	if (require_identity() != 0)
		return 1;
	factory_delay(100);
	if (fm_rmw(0x4c, 0x08, 0x00) != 0)
		return 1;
	if (fm_rmw(0x00, 0x30, 0x20) != 0)
		return 1;
	if (factory_mute(1) != 0)
		return 1;
	if (fm_rmw(0x14, 0x80, 0x80) != 0)
		return 1;
	return fm_write(0x00, 0x21);
}

static int phase2(unsigned analog)
{
	printf("fm phase2 complete factory init and station-set\n");
	if (factory_init_common(1) != 0)
		return 1;
	if (factory_open(analog) != 0)
		return 1;
	if (station_set() != 0)
		return 1;
	if (g_execute)
		usleep(300000);
	return read_status();
}

static void usage(void)
{
	fprintf(stderr,
		"usage: zcd-fm [plan|identify|init|tune|rx|phase2|status|standby|gain] [--freq 10670] [--gain 3|7] [--execute]\n");
}

int main(int argc, char **argv)
{
	const char *mode = "plan";
	int freq = ZCD_FM_STATION_10K;
	unsigned analog = 3;
	int i;
	int rc = 0;

	for (i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--execute") == 0)
			g_execute = 1;
		else if (strcmp(argv[i], "--freq") == 0 && i + 1 < argc)
			freq = atoi(argv[++i]);
		else if (strcmp(argv[i], "--gain") == 0 && i + 1 < argc)
			analog = (unsigned)atoi(argv[++i]);
		else
			mode = argv[i];
	}

	printf("zcd-fm slave=0x10 mode=%s execute=%d gain=%u\n", mode,
	       g_execute, analog);
	printf("approved factory runtime operations only; seek helpers are not used; MCU 0x83/0x84 are not sent\n");
	if (freq != ZCD_FM_STATION_10K) {
		fprintf(stderr, "0086 tunes only 106.7 MHz, got %d\n", freq);
		return 2;
	}
	if (g_execute) {
		const char *gate = getenv("ZCD_FM_EXECUTE");

		if (!gate || strcmp(gate, "1") != 0) {
			fprintf(stderr,
				"refusing I2C write: set ZCD_FM_EXECUTE=1 after named approval\n");
			return 3;
		}
	}
	if (open_bus() != 0)
		return 1;

	if (strcmp(mode, "plan") == 0) {
		rc |= identify();
		rc |= factory_init_common(0);
		rc |= tune_restore(0);
		rc |= enter_rx(3);
		rc |= read_status();
		rc |= factory_close();
		printf("fm plan phase2 follows if phase1 reception fails\n");
		rc |= phase2(3);
		rc |= factory_close();
		printf("dry-run: no I2C bytes sent\n");
	} else if (strcmp(mode, "identify") == 0) {
		rc = identify();
	} else if (strcmp(mode, "init") == 0) {
		rc = factory_init_common(0);
	} else if (strcmp(mode, "tune") == 0) {
		rc = tune_restore(0);
	} else if (strcmp(mode, "rx") == 0) {
		rc = enter_rx(analog);
	} else if (strcmp(mode, "gain") == 0) {
		rc = set_volume(analog);
	} else if (strcmp(mode, "phase2") == 0) {
		rc = phase2(analog);
	} else if (strcmp(mode, "status") == 0) {
		rc = read_status();
	} else if (strcmp(mode, "standby") == 0) {
		rc = factory_close();
	} else {
		usage();
		rc = 2;
	}
	close_bus();
	return rc ? 1 : 0;
}

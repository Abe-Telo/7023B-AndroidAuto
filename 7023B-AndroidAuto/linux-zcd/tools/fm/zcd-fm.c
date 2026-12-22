#define _DEFAULT_SOURCE
/* QN8035 helper for ZCD7106.
 * Default is dry-run: print the volatile operating-register plan and exit.
 * I2C writes happen only with --execute and ZCD_FM_EXECUTE=1.
 * Writes are limited to SYSTEM1 0x00, CH 0x07, CH_STEP 0x0A bits 1:0,
 * and VOL_CTL 0x14. Crystal, CCA, and manufacturing registers are read
 * only or left unchanged. MCU 0x83/0x84 are not sent.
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
static int g_fd = -1;
static unsigned g_dry[256];
static int g_dry_ready;

static void dry_init(void)
{
	if (g_dry_ready)
		return;
	/* 0082 live snapshot, used only when no I2C read happens. */
	g_dry[0x00] = 0x21;
	g_dry[0x06] = 0x84;
	g_dry[0x07] = 0x30;
	g_dry[0x0a] = 0x7a;
	g_dry[0x14] = 0x47;
	g_dry_ready = 1;
}

static int allowed_write(unsigned reg)
{
	return reg == 0x00 || reg == 0x07 || reg == 0x0a || reg == 0x14;
}

static void print_write(unsigned reg, unsigned val)
{
	printf("fm write slave=0x%02x reg=0x%02x val=0x%02x\n",
	       ZCD_FM_SLAVE, reg & 0xff, val & 0xff);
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
		fprintf(stderr, "refusing non-operating tuner write 0x%02x\n",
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
		printf("ack fm write 0x%02x=0x%02x\n", reg & 0xff, val & 0xff);
	}
	return 0;
#else
	return 1;
#endif
}

static int fm_read(unsigned reg, unsigned *val)
{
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
	printf("fm identify cid1=0x%02x cid2=0x%02x sys=0x%02x ch=0x%02x step=0x%02x vol=0x%02x xtal=0x%02x,0x%02x,0x%02x\n",
	       cid1, cid2, sys, ch, step, vol, xtal0, xtal1, xtal2);
	printf("fm crystal registers are read only; they are not rewritten\n");
	if (g_execute && cid2 != 0x84) {
		fprintf(stderr, "tuner CID2 0x%02x is not the QN8035 value 0x84\n",
			cid2);
		return 1;
	}
	return 0;
}

static int tune_station(int freq_10k)
{
	unsigned ch;
	unsigned ch_hi = 0;

	if (freq_10k != ZCD_FM_STATION_10K) {
		fprintf(stderr, "0085 tunes only 106.7 MHz, got %d\n", freq_10k);
		return 2;
	}
	/* Datasheet manual tune: channel = (MHz - 60) / 0.05.
	 * 106.7 MHz -> channel 934 = 0x3A6. Write 0x07=0xA6 and
	 * 0x0A bits 1:0 = 0x03. Crystal registers are not rewritten.
	 */
	ch = (unsigned)((freq_10k - 6000) / 5);
	if (fm_write(0x07, ch & 0xff) != 0)
		return 1;
	if (fm_read(0x0a, &ch_hi) != 0)
		return 1;
	ch_hi = (ch_hi & ~0x03) | ((ch >> 8) & 0x03);
	if (fm_write(0x0a, ch_hi) != 0)
		return 1;
	printf("fm tune station=WLTW freq_mhz=106.7 channel=%u 0x07=0x%02x 0x0a=0x%02x\n",
	       ch, ch & 0xff, ch_hi);
	return 0;
}

static int enter_rx(void)
{
	/* Datasheet receive: CHSC=0, CCA_CH_DIS=1, RXREQ=1, STNBY=0.
	 * SYSTEM1 0x11. Then low tuner volume on 0x14: mute off,
	 * analog gain 3 (-18 dB), digital gain 0.
	 */
	if (fm_write(0x00, 0x11) != 0)
		return 1;
	if (fm_rmw(0x14, 0x80, 0x00) != 0)
		return 1;
	if (fm_rmw(0x14, 0x07, 0x03) != 0)
		return 1;
	if (fm_rmw(0x14, 0x38, 0x00) != 0)
		return 1;
	printf("fm rx SYSTEM1=0x11 volume analog=-18dB digital=0dB\n");
	if (g_execute)
		usleep(300000);
	return 0;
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

static int standby(void)
{
	if (fm_rmw(0x14, 0x80, 0x80) != 0)
		return 1;
	return fm_write(0x00, 0x21);
}

static void usage(void)
{
	fprintf(stderr,
		"usage: zcd-fm [plan|identify|tune|rx|status|standby] [--freq 10670] [--execute]\n");
}

int main(int argc, char **argv)
{
	const char *mode = "plan";
	int freq = ZCD_FM_STATION_10K;
	int i;
	int rc = 0;

	for (i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--execute") == 0)
			g_execute = 1;
		else if (strcmp(argv[i], "--freq") == 0 && i + 1 < argc)
			freq = atoi(argv[++i]);
		else
			mode = argv[i];
	}

	printf("zcd-fm slave=0x10 mode=%s execute=%d\n", mode, g_execute);
	printf("volatile operating registers only; MCU 0x83/0x84 are not sent\n");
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
		rc |= tune_station(freq);
		rc |= enter_rx();
		rc |= read_status();
		rc |= standby();
		printf("dry-run: no I2C bytes sent\n");
	} else if (strcmp(mode, "identify") == 0) {
		rc = identify();
	} else if (strcmp(mode, "tune") == 0) {
		rc = tune_station(freq);
	} else if (strcmp(mode, "rx") == 0) {
		rc = enter_rx();
	} else if (strcmp(mode, "status") == 0) {
		rc = read_status();
	} else if (strcmp(mode, "standby") == 0) {
		rc = standby();
	} else {
		usage();
		rc = 2;
	}
	close_bus();
	return rc ? 1 : 0;
}

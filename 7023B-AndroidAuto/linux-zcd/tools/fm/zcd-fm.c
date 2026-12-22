#define _DEFAULT_SOURCE
/* QN8035 helper for ZCD7106.
 * Default is dry-run: print the factory user-register plan and exit.
 * I2C writes happen only with --execute and ZCD_FM_EXECUTE=1.
 * 0086 writes the verified factory init registers approved so far:
 * reset 0x00=0x81, clock source RMW 0x01 bit 7 = 0, clock
 * 0x15=0xDC 0x16=0x02 0x17=0x54, then approved manufacturing
 * writes 0x54=0x47, 0x2D=0xD6, 0x43=0x10, then tune and receive.
 * Remaining factory writes stay identified and unsent until Abe
 * approves those exact bytes. MCU 0x83/0x84 are not sent.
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
	/* 0085 live snapshot, used only when no I2C read happens. */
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
	g_dry_ready = 1;
}

static int allowed_write(unsigned reg)
{
	return reg == 0x00 || reg == 0x01 || reg == 0x07 || reg == 0x0a ||
	       reg == 0x14 || reg == 0x15 || reg == 0x16 || reg == 0x17 ||
	       reg == 0x2d || reg == 0x43 || reg == 0x54;
}

static int wait_calibration(void);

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
	if (g_execute && cid2 != 0x84) {
		fprintf(stderr, "tuner CID2 0x%02x is not the QN8035 value 0x84\n",
			cid2);
		return 1;
	}
	return 0;
}

static int factory_init(void)
{
	unsigned cid1 = 0;
	unsigned xtal0 = 0;
	unsigned xtal1 = 0;
	unsigned xtal2 = 0;
	unsigned cca = 0;
	unsigned reg46 = 0;

	/* Factory fm.drv init 0x8d4.
	 * Datasheet 5.13: software reset, clock type, XTAL_DIV, PLL_DLT.
	 * After reset the chip enters standby and runs its calibration FSM.
	 * Factory delay argument 10 is two 10 ms ticks.
	 * Approved manufacturing writes: 0x54=0x47, 0x2D=0xD6, 0x43=0x10.
	 * 0x19=0x40 and the CID1==2 0x47 RMW stay unsent.
	 */
	printf("fm factory init start approved registers\n");
	printf("fm manufacturing write 0x19=0x40 identified and not sent\n");
	printf("fm remaining factory writes identified and not sent: 0x46 restore 0x47 rmw 0x4a 0x4c 0x4f 0x49 0x1b 0x1d 0x2c 0x34 0x35 0x36 0x3e 0x40 0x41 0x42 0x45\n");
	if (fm_write(0x00, 0x81) != 0)
		return 1;
	if (g_execute)
		usleep(20000);
	if (fm_read(0x05, &cid1) != 0)
		return 1;
	printf("fm factory init cid1=0x%02x variant=%u\n", cid1, cid1 & 0x03);
	if ((cid1 & 0x03) == 2)
		printf("fm manufacturing rmw 0x47 mask 0x0c val 0x08 identified and not sent\n");
	/* Factory RMW 0x01 mask 0x80 val 0: XTAL_INJ sine-wave clock. */
	if (fm_rmw(0x01, 0x80, 0x00) != 0)
		return 1;
	if (fm_write(0x15, 0xdc) != 0)
		return 1;
	if (fm_write(0x16, 0x02) != 0)
		return 1;
	if (fm_write(0x17, 0x54) != 0)
		return 1;
	if (g_execute)
		usleep(20000);
	if (fm_write(0x54, 0x47) != 0)
		return 1;
	if (fm_write(0x2d, 0xd6) != 0)
		return 1;
	if (fm_write(0x43, 0x10) != 0)
		return 1;
	if (wait_calibration() != 0)
		return 1;
	/* Leave reset. Datasheet: after reset the chip is in standby.
	 * 0x21 is STNBY | CCA_CH_DIS, the 0085 live snapshot. Do not
	 * leave SYSTEM1 at 0x81, or a later RMW would rewrite SWRST.
	 */
	if (fm_write(0x00, 0x21) != 0)
		return 1;
	if (fm_read(0x01, &cca) != 0)
		return 1;
	if (fm_read(0x15, &xtal0) != 0)
		return 1;
	if (fm_read(0x16, &xtal1) != 0)
		return 1;
	if (fm_read(0x17, &xtal2) != 0)
		return 1;
	if (fm_read(0x46, &reg46) != 0)
		return 1;
	printf("fm factory clock readback 0x01=0x%02x 0x15=0x%02x 0x16=0x%02x 0x17=0x%02x 0x46=0x%02x\n",
	       cca, xtal0, xtal1, xtal2, reg46);
	printf("fm factory init done xtal_div=732 pll_dlt=2688 ref=24MHz\n");
	printf("fm approved manufacturing writes 0x54=0x47 0x2d=0xd6 0x43=0x10\n");
	return 0;
}

static int factory_complete_blocked(void)
{
	unsigned cid1 = 0;
	unsigned reg46 = 0;
	unsigned reg47 = 0;

	printf("fm complete factory init blocked pending remaining exact approvals\n");
	if (fm_read(0x05, &cid1) != 0)
		return 1;
	if (fm_read(0x46, &reg46) != 0)
		return 1;
	if (fm_read(0x47, &reg47) != 0)
		return 1;
	printf("fm complete factory live cid1=0x%02x variant=%u 0x46=0x%02x 0x47=0x%02x\n",
	       cid1, cid1 & 0x03, reg46, reg47);
	printf("fm remaining exact approvals: 0x19=0x40");
	if ((cid1 & 0x03) == 2)
		printf("; rmw 0x47 mask 0x0c val 0x08");
	printf("; tune restore 0x46; open unmute 0x4a; station-set 0x510/0x49/0x4f/CHSC\n");
	printf("fm complete factory writes were not sent\n");
	return 0;
}

static int wait_calibration(void)
{
	unsigned status = 0;
	unsigned fsm;
	int n;

	/* Factory init does not write RECAL. After reset the chip enters
	 * standby and the FSM runs calibration. Datasheet STATUS1 FSM:
	 * 0 STBY, 1 RESET, 2 CALI, 3 IDLE, 4 CALIPLL, 5 RECEIVING.
	 */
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

static int tune_station(int freq_10k)
{
	unsigned ch;
	unsigned ch_hi = 0;

	if (freq_10k != ZCD_FM_STATION_10K) {
		fprintf(stderr, "0086 tunes only 106.7 MHz, got %d\n", freq_10k);
		return 2;
	}
	/* Factory tune 0x664 for WLTW 106.7 takes the restore path:
	 * rewrite saved 0x16 and 0x17, then manufacturing 0x46.
	 * 0x46 is identified and not written. Special frequencies
	 * 8540 and 8570 rewrite PLL and 0x46; this test does not use them.
	 * Then RMW 0x00 mask 0x01 val 0x01 and write the channel.
	 * Datasheet channel = (MHz - 60) / 0.05. 106.7 MHz -> 934 = 0x3A6.
	 */
	printf("fm manufacturing restore 0x46 identified and not sent\n");
	if (fm_write(0x16, 0x02) != 0)
		return 1;
	if (fm_write(0x17, 0x54) != 0)
		return 1;
	if (fm_rmw(0x00, 0x01, 0x01) != 0)
		return 1;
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
		"usage: zcd-fm [plan|identify|init|init-complete|tune|rx|status|standby] [--freq 10670] [--execute]\n");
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
	printf("approved factory init including 0x54=0x47 0x2d=0xd6 0x43=0x10; remaining factory writes are not sent; MCU 0x83/0x84 are not sent\n");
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
		rc |= factory_init();
		rc |= tune_station(freq);
		rc |= enter_rx();
		rc |= read_status();
		rc |= standby();
		printf("dry-run: no I2C bytes sent\n");
	} else if (strcmp(mode, "identify") == 0) {
		rc = identify();
	} else if (strcmp(mode, "init") == 0) {
		rc = factory_init();
	} else if (strcmp(mode, "init-complete") == 0) {
		rc = factory_complete_blocked();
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

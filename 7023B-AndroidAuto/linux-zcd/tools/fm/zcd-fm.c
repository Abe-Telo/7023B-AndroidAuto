#define _DEFAULT_SOURCE
/* QN8035 helper for ZCD7106.
 * Default is dry-run: print the factory-derived register writes and exit.
 * I2C writes happen only with --execute and ZCD_FM_EXECUTE=1.
 * Factory fm.drv uses TWI0 slave 0x10. A write sends register then value.
 * A read writes the register, then reads one byte.
 * MCU 0x83/0x84 are not sent. Volume stays at the diagnostic tuner level 8,
 * not the factory open level 47.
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
#define ZCD_FM_VOL 8

static int g_execute;
static int g_fd = -1;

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
	print_write(reg, val);
	if (!g_execute)
		return 0;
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
		*val = 0;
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
	if (!g_execute)
		cur = 0;
	next = (cur & ~mask) | (val & mask);
	printf("fm rmw reg=0x%02x mask=0x%02x val=0x%02x cur=0x%02x next=0x%02x\n",
	       reg & 0xff, mask & 0xff, val & 0xff, cur & 0xff, next & 0xff);
	return fm_write(reg, next);
}

static int factory_init(void)
{
	unsigned cid = 0;
	unsigned xtal16 = 0;
	unsigned xtal17 = 0;
	unsigned reg46 = 0;

	/* Factory fm.drv init 0x8d4. */
	if (fm_write(0x00, 0x81) != 0)
		return 1;
	usleep(10000);
	if (fm_read(0x05, &cid) != 0)
		return 1;
	if (fm_rmw(0x01, 0x80, 0x00) != 0)
		return 1;
	if (fm_write(0x15, 0xdc) != 0)
		return 1;
	if (fm_write(0x16, 0x02) != 0)
		return 1;
	if (fm_write(0x17, 0x54) != 0)
		return 1;
	usleep(10000);
	if (fm_write(0x54, 0x47) != 0)
		return 1;
	if (fm_write(0x19, 0x40) != 0)
		return 1;
	if (fm_write(0x2d, 0xd6) != 0)
		return 1;
	if (fm_write(0x43, 0x10) != 0)
		return 1;
	if (fm_read(0x16, &xtal16) != 0)
		return 1;
	if (fm_read(0x17, &xtal17) != 0)
		return 1;
	if (fm_read(0x46, &reg46) != 0)
		return 1;
	printf("fm init cid1=0x%02x xtal16=0x%02x xtal17=0x%02x reg46=0x%02x\n",
	       cid, xtal16, xtal17, reg46);
	return 0;
}

static int factory_tune(int freq_10k)
{
	unsigned xtal16 = 0;
	unsigned xtal17 = 0;
	unsigned reg46 = 0;
	unsigned ch;
	unsigned ch_hi = 0;

	if (freq_10k < 8750 || freq_10k > 10800) {
		fprintf(stderr, "freq out of factory band %d\n", freq_10k);
		return 2;
	}
	/* Factory fm.drv tune 0x664 normal path. Emulation matched
	 * channel = (freq_10k - 6000) / 5 and F = 60 + 0.05 * channel.
	 */
	if (fm_read(0x16, &xtal16) != 0)
		return 1;
	if (fm_read(0x17, &xtal17) != 0)
		return 1;
	if (fm_read(0x46, &reg46) != 0)
		return 1;
	if (!g_execute) {
		xtal16 = 0x02;
		xtal17 = 0x54;
		reg46 = 0x34;
	}
	if (fm_write(0x16, xtal16) != 0)
		return 1;
	if (fm_write(0x17, xtal17) != 0)
		return 1;
	if (fm_write(0x46, reg46) != 0)
		return 1;
	if (fm_rmw(0x00, 0x01, 0x01) != 0)
		return 1;
	ch = (unsigned)((freq_10k - 6000) / 5);
	if (fm_write(0x07, ch & 0xff) != 0)
		return 1;
	if (fm_read(0x0a, &ch_hi) != 0)
		return 1;
	if (!g_execute)
		ch_hi = 0x7a;
	ch_hi = (ch_hi & ~0x03) | ((ch >> 8) & 0x03);
	if (fm_write(0x0a, ch_hi) != 0)
		return 1;
	printf("fm tune freq_10k=%d channel=%u 0x07=0x%02x 0x0a=0x%02x\n",
	       freq_10k, ch, ch & 0xff, ch_hi);
	return 0;
}

static int factory_volume(int vol)
{
	unsigned analog;
	unsigned digital;
	unsigned next;

	if (vol < 0)
		vol = 0;
	if (vol > 0x2f)
		vol = 0x2f;
	/* Factory fm.drv volume ioctl 7 at 0x9b0. */
	if (vol == 0) {
		if (fm_rmw(0x14, 0x80, 0x80) != 0)
			return 1;
	} else if (fm_rmw(0x14, 0x80, 0x00) != 0) {
		return 1;
	}
	analog = (unsigned)vol / 6;
	digital = 5u - ((unsigned)vol % 6);
	if (fm_rmw(0x14, 0x07, analog) != 0)
		return 1;
	next = digital << 3;
	if (fm_rmw(0x14, 0x38, next) != 0)
		return 1;
	printf("fm volume %d analog=%u digital=%u\n", vol, analog, digital);
	return 0;
}

static int factory_rx(void)
{
	/* Factory fm.drv open 0xa58: SYSTEM1 0x11, then volume, then 0x5f0(0). */
	if (fm_write(0x00, 0x11) != 0)
		return 1;
	if (factory_volume(ZCD_FM_VOL) != 0)
		return 1;
	/* Factory 0x5f0(0) clears bit 0x20 of register 0x4a. */
	return fm_rmw(0x4a, 0x20, 0x00);
}

static int factory_standby(void)
{
	/* Factory close 0xb58: 0x5f0(0), then SYSTEM1 0x21. */
	if (fm_rmw(0x4a, 0x20, 0x00) != 0)
		return 1;
	if (factory_volume(0) != 0)
		return 1;
	return fm_write(0x00, 0x21);
}

static int read_rssi(void)
{
	unsigned rssi = 0;
	unsigned snr = 0;
	unsigned status = 0;

	if (fm_read(0x03, &rssi) != 0)
		return 1;
	if (fm_read(0x02, &snr) != 0)
		return 1;
	if (fm_read(0x04, &status) != 0)
		return 1;
	printf("fm rssi=0x%02x snr=0x%02x status1=0x%02x\n", rssi, snr, status);
	return 0;
}

static void usage(void)
{
	fprintf(stderr,
		"usage: zcd-fm [plan|init|tune --freq N|rx|rssi|standby] [--execute]\n");
}

int main(int argc, char **argv)
{
	const char *mode = "plan";
	int freq = 10110;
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
	printf("factory writes only; MCU 0x83/0x84 are not sent\n");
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
		rc |= factory_init();
		rc |= factory_tune(freq);
		rc |= factory_rx();
		rc |= read_rssi();
		rc |= factory_standby();
		printf("dry-run: no I2C bytes sent\n");
	} else if (strcmp(mode, "init") == 0) {
		rc = factory_init();
	} else if (strcmp(mode, "tune") == 0) {
		rc = factory_tune(freq);
	} else if (strcmp(mode, "rx") == 0) {
		rc = factory_rx();
	} else if (strcmp(mode, "rssi") == 0) {
		rc = read_rssi();
	} else if (strcmp(mode, "standby") == 0) {
		rc = factory_standby();
	} else {
		usage();
		rc = 2;
	}
	close_bus();
	return rc ? 1 : 0;
}

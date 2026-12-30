/* Read or write one 32-bit codec register on ZCD7106.
 * Only the three audio.drv analog registers used by 0084/0086 are allowed.
 * Does not transmit UART bytes. Does not write SPI or MCU.
 */
#define _DEFAULT_SOURCE
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

static int allowed(unsigned long addr)
{
	return addr == 0x01C23C00ul || addr == 0x01C23C20ul || addr == 0x01C23C24ul;
}

/* PE11 carries the factory reverse input. Factory desktop 0x2c30 selects
 * input and pull-up. This helper can change only those two PE11 fields and
 * never selects an output. */
#define PE11_CFG 0x894
#define PE11_DAT 0x8A0
#define PE11_PULL 0x8AC
#define PE11_CFG_MASK 0x0000F000u
#define PE11_PULL_MASK 0x00C00000u

static int pe11_set(volatile uint32_t *pio, unsigned mux, unsigned pull)
{
	uint32_t cfg = pio[PE11_CFG / 4], pl = pio[PE11_PULL / 4];
	unsigned now = (cfg & PE11_CFG_MASK) >> 12;

	if ((mux != 0 && mux != 7) || pull > 2 || (now != 0 && now != 7)) {
		fprintf(stderr, "refusing PE11 mux=%u->%u pull=%u\n", now, mux, pull);
		return 3;
	}
	pio[PE11_PULL / 4] = (pl & ~PE11_PULL_MASK) | ((uint32_t)pull << 22);
	pio[PE11_CFG / 4] = (cfg & ~PE11_CFG_MASK) | ((uint32_t)mux << 12);
	if (pio[PE11_CFG / 4] != ((cfg & ~PE11_CFG_MASK) | ((uint32_t)mux << 12)) ||
	    pio[PE11_PULL / 4] != ((pl & ~PE11_PULL_MASK) | ((uint32_t)pull << 22)))
		return 1;
	printf("PE11 mux=%u pull=%u level=%u cfg=0x%08X\n",
	       (pio[PE11_CFG / 4] & PE11_CFG_MASK) >> 12,
	       (pio[PE11_PULL / 4] & PE11_PULL_MASK) >> 22,
	       (pio[PE11_DAT / 4] >> 11) & 1, pio[PE11_CFG / 4]);
	return 0;
}

static int pe11_print(volatile uint32_t *pio)
{
	printf("PE11 mux=%u pull=%u level=%u cfg=0x%08X\n",
	       (pio[PE11_CFG / 4] & PE11_CFG_MASK) >> 12,
	       (pio[PE11_PULL / 4] & PE11_PULL_MASK) >> 22,
	       (pio[PE11_DAT / 4] >> 11) & 1, pio[PE11_CFG / 4]);
	return 0;
}

static int pe11(int argc, char **argv)
{
	volatile uint32_t *pio;
	unsigned mux = 0, pull = 1;
	int rc;
	int rdonly = 0;

	if (argc == 3 && !strcmp(argv[2], "read")) {
		rdonly = 1;
	} else if (argc == 5 && !strcmp(argv[2], "restore")) {
		mux = (unsigned)strtoul(argv[3], NULL, 10);
		pull = (unsigned)strtoul(argv[4], NULL, 10);
	} else if (argc != 3 || strcmp(argv[2], "input")) {
		fprintf(stderr, "usage: zcd-reg pe11 read | pe11 input | pe11 restore MUX PULL\n");
		return 2;
	}
#ifdef ZCD_REG_HOST
	if (getenv("ZCD_PE11_MOCK")) {
		static uint32_t host[1024];
		const char *lv = getenv("ZCD_PE11_LEVEL");

		host[PE11_CFG / 4] = (uint32_t)strtoul(getenv("ZCD_PE11_MOCK"), NULL, 0);
		host[PE11_PULL / 4] = 0x00000005;
		host[PE11_DAT / 4] = (lv && lv[0] == '1') ? (1u << 11) : 0;
		if (rdonly)
			return pe11_print(host);
		rc = pe11_set(host, mux, pull);
		printf("host pe_pull=0x%08X\n", host[PE11_PULL / 4]);
		return rc;
	}
#endif
	{
		const char *gate = getenv("ZCD_PE11_EXECUTE");
		int fd;
		void *map;
		int prot = rdonly ? PROT_READ : (PROT_READ | PROT_WRITE);
		int flags = rdonly ? O_RDONLY : O_RDWR;

		if (!rdonly && (!gate || strcmp(gate, "1"))) {
			fprintf(stderr, "refusing PE11 change without consent\n");
			return 3;
		}
		fd = open("/dev/mem", flags | O_SYNC);
		if (fd < 0)
			return 1;
		map = mmap(NULL, 4096, prot, MAP_SHARED, fd, 0x01C20000);
		close(fd);
		if (map == MAP_FAILED)
			return 1;
		pio = map;
		rc = rdonly ? pe11_print(pio) : pe11_set(pio, mux, pull);
		munmap(map, 4096);
	}
	return rc;
}

int main(int argc, char **argv)
{
	unsigned long addr;
	unsigned long value = 0;
	int do_write = 0;
	int fd;
	void *map;
	volatile uint32_t *reg;
	unsigned long page = 4096;
	unsigned long base;
	unsigned long off;

	if (argc < 3) {
		fprintf(stderr, "usage: zcd-reg read ADDR | zcd-reg write ADDR VALUE\n");
		return 2;
	}
	if (strcmp(argv[1], "pe11") == 0)
		return pe11(argc, argv);
	if (strcmp(argv[1], "write") == 0) {
		if (argc < 4)
			return 2;
		do_write = 1;
		value = strtoul(argv[3], NULL, 0);
	} else if (strcmp(argv[1], "read") != 0) {
		return 2;
	}
	addr = strtoul(argv[2], NULL, 0);
	if (!allowed(addr)) {
		fprintf(stderr, "refusing register 0x%08lx\n", addr);
		return 3;
	}
	fd = open("/dev/mem", O_RDWR | O_SYNC);
	if (fd < 0) {
		perror("open /dev/mem");
		return 1;
	}
	base = addr & ~(page - 1);
	off = addr - base;
	map = mmap(NULL, page, PROT_READ | PROT_WRITE, MAP_SHARED, fd, (off_t)base);
	if (map == MAP_FAILED) {
		perror("mmap");
		close(fd);
		return 1;
	}
	reg = (volatile uint32_t *)((char *)map + off);
	if (do_write)
		*reg = (uint32_t)value;
	printf("0x%08X\n", *reg);
	munmap(map, page);
	close(fd);
	return 0;
}

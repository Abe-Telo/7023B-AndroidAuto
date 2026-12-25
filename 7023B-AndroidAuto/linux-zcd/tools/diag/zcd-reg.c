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

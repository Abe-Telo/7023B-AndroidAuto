/* Read-only UART map for ZCD7106.
 * Uses device-tree aliases, MMIO addresses, clocks, pinmux, and
 * /proc/tty/driver/serial. Does not open a UART for transmit.
 * Does not write UART registers. DLAB is left unchanged.
 */
#define _DEFAULT_SOURCE
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

static int g_host;
static const char *g_dts;
static const char *g_dmesg;
static unsigned g_pe_cfg0 = 0x37707755u;
static unsigned g_pe_cfg1 = 0x00047663u;
static int g_have_gpio;

static void print_nibble_mux(const char *pin, unsigned cfg, int shift, unsigned expect, const char *fn)
{
	unsigned mux = (cfg >> shift) & 0xfu;

	printf("pinmux %s mux=%u expect=%u %s %s\n", pin, mux, expect, fn,
	       mux == expect ? "MATCH" : "DIFF");
}

static int read_file(const char *path, char *buf, size_t n)
{
	int fd;
	ssize_t got;

	fd = open(path, O_RDONLY);
	if (fd < 0)
		return -1;
	got = read(fd, buf, n - 1);
	close(fd);
	if (got < 0)
		return -1;
	buf[got] = 0;
	while (got > 0 && (buf[got - 1] == '\n' || buf[got - 1] == '\0')) {
		buf[got - 1] = 0;
		got--;
	}
	return 0;
}

static void report_alias(const char *name, const char *fallback)
{
	char path[128];
	char val[128];

	snprintf(path, sizeof(path), "/proc/device-tree/aliases/%s", name);
	if (!g_host && read_file(path, val, sizeof(val)) == 0)
		printf("alias %s=%s\n", name, val);
	else
		printf("alias %s=%s\n", name, fallback);
}

static void report_serial_proc(void)
{
	FILE *fp;
	char line[256];
	int found = 0;

	fp = fopen("/proc/tty/driver/serial", "r");
	if (!fp) {
		printf("serial_driver_stats missing\n");
		printf("rx_error_counters unread\n");
		return;
	}
	while (fgets(line, sizeof(line), fp)) {
		if (strstr(line, "uart:") || line[0] == '0' || line[0] == '1' ||
		    line[0] == '2') {
			printf("serial_stats %s", line);
			found = 1;
		}
	}
	fclose(fp);
	if (!found)
		printf("rx_error_counters unread\n");
}

static void report_dmesg_map(void)
{
	FILE *fp;
	char line[256];
	int tty_s1 = 0;
	int tty_s2 = 0;
	int tty_s0 = 0;

	if (g_dmesg)
		fp = fopen(g_dmesg, "r");
	else
		fp = popen("dmesg", "r");
	if (!fp) {
		printf("dmesg_map unread\n");
		return;
	}
	while (fgets(line, sizeof(line), fp)) {
		if (strstr(line, "1c25000.serial: ttyS1")) {
			printf("dmesg UART0 ttyS1 MMIO 0x01C25000\n");
			tty_s1 = 1;
		}
		if (strstr(line, "1c25800.serial: ttyS2")) {
			printf("dmesg UART2 ttyS2 MMIO 0x01C25800\n");
			tty_s2 = 1;
		}
		if (strstr(line, "1c25400.serial: ttyS0")) {
			printf("dmesg UART1 ttyS0 MMIO 0x01C25400\n");
			tty_s0 = 1;
		}
		if (strstr(line, "base_baud = 6250000"))
			printf("dmesg base_baud 6250000 uartclk 100000000 parent APB\n");
	}
	if (g_dmesg)
		fclose(fp);
	else
		pclose(fp);
	if (!tty_s0)
		printf("ttyS0 UART1 not registered\n");
	if (!tty_s1)
		printf("ttyS1 UART0 dmesg line missing\n");
	if (!tty_s2)
		printf("ttyS2 UART2 dmesg line missing\n");
}

static void report_clock_and_div(void)
{
	printf("clock UART0 CLK_BUS_UART0 id=38 parent=apb gate=0x068 bit20\n");
	printf("clock UART1 CLK_BUS_UART1 id=39 parent=apb gate=0x068 bit21\n");
	printf("clock UART2 CLK_BUS_UART2 id=40 parent=apb gate=0x068 bit22\n");
	printf("kernel base_baud 6250000 implies uartclk 100000000\n");
	printf("expected 115200 divisor 54 from uartclk/(16*baud)\n");
	printf("live DLL/DLH unread: reading them would require a DLAB write\n");
}

static void read_live_gpio(void)
{
	int fd;
	void *map;
	volatile uint32_t *pe;

	if (g_host)
		return;
	fd = open("/dev/mem", O_RDONLY | O_SYNC);
	if (fd < 0)
		return;
	map = mmap(NULL, 4096, PROT_READ, MAP_SHARED, fd, 0x01C20000);
	close(fd);
	if (map == MAP_FAILED)
		return;
	pe = (volatile uint32_t *)((unsigned char *)map + 0x890);
	g_pe_cfg0 = pe[0];
	g_pe_cfg1 = pe[1];
	g_have_gpio = 1;
	munmap(map, 4096);
}

static void report_pinmux(void)
{
	printf("gpio PE_CFG0=0x%08x PE_CFG1=0x%08x source=%s\n",
	       g_pe_cfg0, g_pe_cfg1, g_have_gpio ? "live-or-saved" : "saved-0081");
	print_nibble_mux("PE0", g_pe_cfg0, 0, 5, "UART0");
	print_nibble_mux("PE1", g_pe_cfg0, 4, 5, "UART0");
	print_nibble_mux("PE7", g_pe_cfg0, 28, 3, "UART2");
	print_nibble_mux("PE8", g_pe_cfg1, 0, 3, "UART2");
}

static int host_from_dts(void)
{
	FILE *fp;
	char line[256];
	int serial0 = 0, serial1 = 0, serial2 = 0;
	int uart0 = 0, uart1_disabled = 0, uart2 = 0;
	int clk0 = 0, clk2 = 0;

	fp = fopen(g_dts, "r");
	if (!fp) {
		fprintf(stderr, "missing dts %s\n", g_dts);
		return 1;
	}
	while (fgets(line, sizeof(line), fp)) {
		if (strstr(line, "serial0 = \"/soc/serial@1c25400\""))
			serial0 = 1;
		if (strstr(line, "serial1 = \"/soc/serial@1c25000\""))
			serial1 = 1;
		if (strstr(line, "serial2 = \"/soc/serial@1c25800\""))
			serial2 = 1;
		if (strstr(line, "serial@1c25000"))
			uart0 = 1;
		if (strstr(line, "serial@1c25800"))
			uart2 = 1;
		if (strstr(line, "clocks = <0x02 0x26>"))
			clk0 = 1;
		if (strstr(line, "clocks = <0x02 0x28>"))
			clk2 = 1;
	}
	fclose(fp);
	fp = fopen(g_dts, "r");
	if (fp) {
		int in_uart1 = 0;
		while (fgets(line, sizeof(line), fp)) {
			if (strstr(line, "serial@1c25400"))
				in_uart1 = 1;
			else if (in_uart1 && strstr(line, "status = \"disabled\""))
				uart1_disabled = 1;
			else if (in_uart1 && strstr(line, "serial@"))
				in_uart1 = 0;
		}
		fclose(fp);
	}
	printf("dts serial0 UART1 %s\n", serial0 ? "OK" : "MISSING");
	printf("dts serial1 UART0 %s\n", serial1 ? "OK" : "MISSING");
	printf("dts serial2 UART2 %s\n", serial2 ? "OK" : "MISSING");
	printf("dts UART0 node %s\n", uart0 ? "OK" : "MISSING");
	printf("dts UART1 disabled %s\n", uart1_disabled ? "OK" : "MISSING");
	printf("dts UART2 node %s\n", uart2 ? "OK" : "MISSING");
	printf("dts UART0 clock id 0x26 %s\n", clk0 ? "OK" : "MISSING");
	printf("dts UART2 clock id 0x28 %s\n", clk2 ? "OK" : "MISSING");
	return (serial0 && serial1 && serial2 && uart0 && uart1_disabled &&
		uart2 && clk0 && clk2) ? 0 : 1;
}

int main(int argc, char **argv)
{
	int i;
	int rc = 0;

	for (i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--host-test") == 0)
			g_host = 1;
		else if (strcmp(argv[i], "--dts") == 0 && i + 1 < argc)
			g_dts = argv[++i];
		else if (strcmp(argv[i], "--dmesg") == 0 && i + 1 < argc)
			g_dmesg = argv[++i];
		else if (strcmp(argv[i], "--pe-cfg0") == 0 && i + 1 < argc) {
			g_pe_cfg0 = (unsigned)strtoul(argv[++i], NULL, 0);
			g_have_gpio = 1;
		} else if (strcmp(argv[i], "--pe-cfg1") == 0 && i + 1 < argc) {
			g_pe_cfg1 = (unsigned)strtoul(argv[++i], NULL, 0);
			g_have_gpio = 1;
		} else if (strcmp(argv[i], "--transmit") == 0) {
			fprintf(stderr, "refusing transmit: UART map is read-only\n");
			return 1;
		}
	}

	printf("zcd-uart-map read-only\n");
	report_alias("serial0", "/soc/serial@1c25400");
	report_alias("serial1", "/soc/serial@1c25000");
	report_alias("serial2", "/soc/serial@1c25800");
	printf("map ttyS0 UART1 MMIO 0x01C25400 status disabled on this radio\n");
	printf("map ttyS1 UART0 MMIO 0x01C25000 PE0/PE1 irq 1\n");
	printf("map ttyS2 UART2 MMIO 0x01C25800 PE7/PE8 irq 3\n");
	report_clock_and_div();
	read_live_gpio();
	report_pinmux();
	if (g_host && g_dts)
		rc |= host_from_dts();
	if (g_dmesg || !g_host)
		report_dmesg_map();
	if (!g_host)
		report_serial_proc();
	else
		printf("host-test skips live /proc/tty/driver/serial\n");
	printf("listen-only: no UART bytes transmitted\n");
	return rc;
}

/* Read-only PCM and codec snapshot for the 0097 diagnostic.
 * Reads ALSA status and the three already verified codec registers.
 * Does not write codec, mixer, AuxDevice, UART, MCU, SPI or GPIO state.
 * Does not raise gain.
 */
#define _DEFAULT_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>

static const unsigned long k_dpc = 0x01C23C00ul;
static const unsigned long k_om = 0x01C23C20ul;
static const unsigned long k_adc = 0x01C23C24ul;

struct pcm_obs {
	char state[32];
	long hw;
	long owner;
	int have_hw;
	int have_owner;
	int closed;
	int xrun;
};

static long now_ms(void)
{
	struct timespec ts;

	if (clock_gettime(CLOCK_MONOTONIC, &ts) != 0)
		return 0;
	return (long)ts.tv_sec * 1000L + ts.tv_nsec / 1000000L;
}

static int read_reg(unsigned long addr, uint32_t *out)
{
	static int fd = -1;
	static void *map;
	unsigned long page = 4096;
	unsigned long base = addr & ~(page - 1);
	unsigned long off = addr - base;
	volatile uint32_t *reg;

	if (addr != k_dpc && addr != k_om && addr != k_adc)
		return -1;
	if (fd < 0) {
		fd = open("/dev/mem", O_RDWR | O_SYNC);
		if (fd < 0)
			return -1;
		map = mmap(NULL, page, PROT_READ, MAP_SHARED, fd, (off_t)base);
		if (map == MAP_FAILED) {
			map = NULL;
			return -1;
		}
	}
	reg = (volatile uint32_t *)((char *)map + off);
	*out = *reg;
	return 0;
}

static void parse_status(const char *path, struct pcm_obs *obs)
{
	FILE *fp;
	char line[128];

	memset(obs, 0, sizeof(*obs));
	snprintf(obs->state, sizeof(obs->state), "UNREADABLE");
	obs->hw = -1;
	obs->owner = -1;
	fp = fopen(path, "r");
	if (!fp)
		return;
	while (fgets(line, sizeof(line), fp)) {
		if (strncmp(line, "closed", 6) == 0) {
			obs->closed = 1;
			snprintf(obs->state, sizeof(obs->state), "closed");
			break;
		}
		if (strncmp(line, "state:", 6) == 0) {
			char *p = line + 6;
			while (*p == ' ' || *p == '\t')
				p++;
			{
				size_t n = 0;
				while (p[n] && p[n] != '\r' && p[n] != '\n' &&
				       n + 1 < sizeof(obs->state)) {
					obs->state[n] = p[n];
					n++;
				}
				obs->state[n] = 0;
			}
			if (strcmp(obs->state, "XRUN") == 0)
				obs->xrun = 1;
		} else if (strncmp(line, "hw_ptr", 6) == 0) {
			char *colon = strchr(line, ':');
			if (colon) {
				obs->hw = strtol(colon + 1, NULL, 10);
				obs->have_hw = 1;
			}
		} else if (strncmp(line, "owner_pid", 9) == 0) {
			char *colon = strchr(line, ':');
			if (colon) {
				obs->owner = strtol(colon + 1, NULL, 10);
				obs->have_owner = 1;
			}
		}
	}
	fclose(fp);
}

static void usage(void)
{
	fprintf(stderr,
		"usage: zcd-pcm-snap --status PATH --pid N [--watch-ms N] [--host-regs DPC OM ADC]\n");
}

int main(int argc, char **argv)
{
	const char *status = NULL;
	long pid = -1;
	long watch_ms = 0;
	int host_regs = 0;
	uint32_t host_dpc = 0, host_om = 0, host_adc = 0;
	struct pcm_obs first, cur;
	long start, first_run_ms = -1, last_advance_ms = -1;
	long max_hw = -1, first_hw = -1, samples = 0, running_samples = 0;
	int captured = 0, advanced = 0, stalled = 0, closed_after = 0;
	uint32_t dpc = 0, om = 0, adc = 0;
	int regs_ok = 0;
	int i;

	for (i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--status") == 0 && i + 1 < argc)
			status = argv[++i];
		else if (strcmp(argv[i], "--pid") == 0 && i + 1 < argc)
			pid = strtol(argv[++i], NULL, 10);
		else if (strcmp(argv[i], "--watch-ms") == 0 && i + 1 < argc)
			watch_ms = strtol(argv[++i], NULL, 10);
		else if (strcmp(argv[i], "--host-regs") == 0 && i + 3 < argc) {
			host_regs = 1;
			host_dpc = (uint32_t)strtoul(argv[++i], NULL, 0);
			host_om = (uint32_t)strtoul(argv[++i], NULL, 0);
			host_adc = (uint32_t)strtoul(argv[++i], NULL, 0);
		} else {
			usage();
			return 2;
		}
	}
	if (!status || pid < 0) {
		usage();
		return 2;
	}

	start = now_ms();
	parse_status(status, &first);
	printf("PCM SNAP start_ms=%ld state=%s hw_ptr=%ld owner=%ld\n",
	       start, first.state, first.have_hw ? first.hw : -1,
	       first.have_owner ? first.owner : -1);

	do {
		parse_status(status, &cur);
		samples++;
		if (strcmp(cur.state, "RUNNING") == 0 &&
		    (!cur.have_owner || cur.owner == pid)) {
			running_samples++;
			if (cur.have_hw) {
				if (first_hw < 0)
					first_hw = cur.hw;
				if (cur.hw > max_hw) {
					if (max_hw >= 0)
						advanced = 1;
					max_hw = cur.hw;
					last_advance_ms = now_ms();
				}
			}
			if (!captured) {
				first_run_ms = now_ms();
				if (host_regs) {
					dpc = host_dpc;
					om = host_om;
					adc = host_adc;
					regs_ok = 1;
				} else if (read_reg(k_dpc, &dpc) == 0 &&
					   read_reg(k_om, &om) == 0 &&
					   read_reg(k_adc, &adc) == 0) {
					regs_ok = 1;
				}
				captured = 1;
				printf("FIRST RUNNING ms=%ld hw_ptr=%ld owner=%ld DAC_DPC=%s OM_DACA=%s ADC_MIXER=%s\n",
				       first_run_ms,
				       cur.have_hw ? cur.hw : -1,
				       cur.have_owner ? cur.owner : -1,
				       regs_ok ? "read" : "unread",
				       regs_ok ? "read" : "unread",
				       regs_ok ? "read" : "unread");
				if (regs_ok)
					printf("REGISTER first-running DAC_DPC=0x%08X OM_DACA=0x%08X ADC_MIXER=0x%08X\n",
					       dpc, om, adc);
				else
					printf("REGISTER first-running unread\n");
			}
		}
		if (cur.closed || strcmp(cur.state, "closed") == 0)
			closed_after = captured;
		if (watch_ms <= 0)
			break;
		if (captured && (cur.closed || strcmp(cur.state, "closed") == 0))
			break;
		if (now_ms() - start >= watch_ms)
			break;
		usleep(5000);
	} while (1);

	if (captured && !advanced && running_samples > 1)
		stalled = 1;

	printf("PCM WATCH samples=%ld running=%ld first_hw=%ld max_hw=%ld advanced=%d stalled=%d xrun=%d closed_after=%d first_run_ms=%ld last_advance_ms=%ld elapsed_ms=%ld\n",
	       samples, running_samples, first_hw, max_hw, advanced, stalled,
	       cur.xrun, closed_after, first_run_ms, last_advance_ms,
	       now_ms() - start);
	if (max_hw >= 0)
		printf("PCM CONFIRMED frames_at_least=%ld rate_assumed=48000 duration_ms_at_least=%ld\n",
		       max_hw, (max_hw * 1000L) / 48000L);
	else
		printf("PCM CONFIRMED frames_at_least=0 duration_unconfirmed=1\n");
	printf("GAIN experiment=disabled registers_written=0\n");
	return captured ? 0 : 1;
}

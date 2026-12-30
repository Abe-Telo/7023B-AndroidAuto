/* Host only. Runs the target player against the real tinyalsa 2.0.0 PCM code
 * and a model of the ARM ALSA kernel interface. No device is opened.
 *
 * Like sound/core/pcm_native.c on ARM, the status mapping is refused, so
 * tinyalsa uses SYNC_PTR. SYNC_PTR without SNDRV_PCM_SYNC_PTR_APPL writes
 * the caller's appl_ptr back into the kernel.
 *
 * test-play-kernel player WAV     runs the target player
 * test-play-kernel legacy WAV     repeats the 0104 pcm_writei loop
 */
#define _DEFAULT_SOURCE
#include <assert.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>
#include <sound/asound.h>
#include <tinyalsa/asoundlib.h>
#include "pcm_io.h"
#include "snd_card_plugin.h"

#define PERIOD 1024ul
#define BUFFER 4096ul

static struct {
	int fd, state, mode;
	unsigned long appl, hw, start, writes, played, prepares, drains, mmap_refused;
	unsigned long rewinds, errors, drain_reads;
	unsigned int ring[BUFFER];
	FILE *out;
} k;

enum { MODE_OK, MODE_XRUN, MODE_SHORT, MODE_NOPREPARE, MODE_STOP };

static int fail(int err)
{
	errno = err;
	return -1;
}

static void consume(unsigned long n)
{
	while (n--) {
		unsigned int frame;
		if (k.hw == k.appl) {
			k.errors++;
			return;
		}
		frame = k.ring[k.hw % BUFFER];
		fwrite(&frame, sizeof(frame), 1, k.out);
		k.hw++;
		k.played++;
	}
}

static void apply_appl(unsigned long v)
{
	if (v < k.appl)
		k.rewinds++;
	k.appl = v;
}

static int kernel_write(struct snd_xferi *x)
{
	const unsigned char *src = x->buf;
	unsigned long left = x->frames, done = 0;

	k.writes++;
	if (k.mode == MODE_STOP && k.writes == 8)
		raise(SIGTERM);
	if (k.mode == MODE_XRUN && k.state == SNDRV_PCM_STATE_RUNNING && k.played > 20000)
		k.state = SNDRV_PCM_STATE_XRUN;
	if (k.state == SNDRV_PCM_STATE_XRUN)
		return fail(EPIPE);
	if (k.state != SNDRV_PCM_STATE_PREPARED && k.state != SNDRV_PCM_STATE_RUNNING)
		return fail(EBADFD);
	if (k.mode == MODE_SHORT && left > 300)
		left = 300;
	if (k.appl < k.hw) {
		/* A stale pointer update left appl_ptr behind the hardware. */
		k.state = SNDRV_PCM_STATE_XRUN;
		return fail(EPIPE);
	}
	while (left) {
		unsigned long avail = BUFFER - (k.appl - k.hw), n, i;
		if (!avail) {
			if (k.state != SNDRV_PCM_STATE_RUNNING)
				return fail(EIO);
			consume(PERIOD);
			continue;
		}
		n = left < avail ? left : avail;
		for (i = 0; i < n; i++)
			memcpy(&k.ring[(k.appl + i) % BUFFER], src + (done + i) * 4, 4);
		k.appl += n;
		done += n;
		left -= n;
		if (k.state == SNDRV_PCM_STATE_PREPARED && k.appl - k.hw >= k.start)
			k.state = SNDRV_PCM_STATE_RUNNING;
	}
	x->result = done;
	return 0;
}

static int kernel_status(struct snd_pcm_status *s)
{
	if (k.state == SNDRV_PCM_STATE_DRAINING) {
		if (k.appl - k.hw > PERIOD) {
			consume(PERIOD);
			k.drain_reads++;
		} else {
			consume(k.appl - k.hw);
			k.state = SNDRV_PCM_STATE_SETUP;
		}
	}
	memset(s, 0, sizeof(*s));
	s->state = k.state;
	s->appl_ptr = k.appl;
	s->hw_ptr = k.hw;
	s->delay = (k.state == SNDRV_PCM_STATE_RUNNING || k.state == SNDRV_PCM_STATE_DRAINING) ?
		(long)(k.appl - k.hw) : 0;
	return 0;
}

static int kernel_ioctl(int fd, unsigned long cmd, void *arg)
{
	assert(fd == k.fd);
	cmd = (unsigned int)cmd;
	if (cmd == (unsigned int)SNDRV_PCM_IOCTL_INFO) {
		memset(arg, 0, sizeof(struct snd_pcm_info));
		return 0;
	}
	if (cmd == (unsigned int)SNDRV_PCM_IOCTL_HW_PARAMS) {
		struct snd_pcm_hw_params *p = arg;
		struct snd_interval *i = &p->intervals[SNDRV_PCM_HW_PARAM_PERIOD_SIZE -
						       SNDRV_PCM_HW_PARAM_FIRST_INTERVAL];
		assert(i->min == PERIOD);
		i->max = PERIOD;
		i->integer = 1;
		k.state = SNDRV_PCM_STATE_SETUP;
		return 0;
	}
	if (cmd == (unsigned int)SNDRV_PCM_IOCTL_SW_PARAMS) {
		k.start = ((struct snd_pcm_sw_params *)arg)->start_threshold;
		return 0;
	}
	if (cmd == (unsigned int)SNDRV_PCM_IOCTL_PREPARE) {
		if (k.mode == MODE_NOPREPARE)
			return fail(EIO);
		k.prepares++;
		k.state = SNDRV_PCM_STATE_PREPARED;
		k.appl = k.hw = 0;
		return 0;
	}
	if (cmd == (unsigned int)SNDRV_PCM_IOCTL_SYNC_PTR) {
		struct snd_pcm_sync_ptr *s = arg;
		struct snd_pcm_mmap_control *c = &s->c.control;
		struct snd_pcm_mmap_status *st = &s->s.status;
		if (!(s->flags & SNDRV_PCM_SYNC_PTR_APPL))
			apply_appl(c->appl_ptr);
		else
			c->appl_ptr = k.appl;
		c->avail_min = PERIOD;
		st->state = k.state;
		st->hw_ptr = k.hw;
		return 0;
	}
	if (cmd == (unsigned int)SNDRV_PCM_IOCTL_WRITEI_FRAMES)
		return kernel_write(arg);
	if (cmd == (unsigned int)SNDRV_PCM_IOCTL_STATUS)
		return kernel_status(arg);
	if (cmd == (unsigned int)SNDRV_PCM_IOCTL_DRAIN) {
		assert(fcntl(k.fd, F_GETFL) & O_NONBLOCK);
		k.drains++;
		if (k.state != SNDRV_PCM_STATE_RUNNING)
			return fail(EPIPE);
		k.state = SNDRV_PCM_STATE_DRAINING;
		return fail(EAGAIN);
	}
	fprintf(stderr, "unexpected ioctl 0x%lx\n", cmd);
	abort();
}

void snd_utils_close_dev_node(struct snd_node *node) { (void)node; }

static int ops_open(unsigned int card, unsigned int dev, unsigned int flags,
		    void **data, struct snd_node *node)
{
	char path[] = "/tmp/zcd-fake-pcm-XXXXXX";
	assert(card == 0 && dev == 0 && (flags & PCM_NORESTART) && !node);
	k.fd = mkstemp(path);
	assert(k.fd >= 0);
	unlink(path);
	*data = &k;
	k.state = SNDRV_PCM_STATE_OPEN;
	return k.fd;
}
static void ops_close(void *data) { (void)data; close(k.fd); }
static int ops_ioctl(void *data, unsigned int cmd, ...)
{
	va_list ap;
	void *arg;
	(void)data;
	va_start(ap, cmd);
	arg = va_arg(ap, void *);
	va_end(ap);
	return kernel_ioctl(k.fd, cmd, arg);
}
static void *ops_mmap(void *data, void *addr, size_t len, int prot, int fl, off_t off)
{
	(void)data; (void)addr; (void)len; (void)prot; (void)fl; (void)off;
	k.mmap_refused++;
	errno = ENXIO;
	return MAP_FAILED;
}
static int ops_munmap(void *data, void *addr, size_t len)
{
	(void)data; (void)addr; (void)len;
	return 0;
}
static int ops_poll(void *data, struct pollfd *pfd, nfds_t n, int t)
{
	(void)data; (void)pfd; (void)n; (void)t;
	abort();
}
const struct pcm_ops hw_ops = { ops_open, ops_close, ops_ioctl, ops_mmap, ops_munmap, ops_poll };

#undef _DEFAULT_SOURCE
#define main target_main
#define ioctl(fd, cmd, arg) kernel_ioctl(fd, cmd, (arg) + 0)
#define usleep(us) ((void)(us))
#include "zcd-play.c"
#undef main

static int legacy(const char *path)
{
	struct wav_info wav;
	unsigned char *bytes;
	struct play_stats st = {0};
	struct pcm_config cfg = {
		.channels = 2, .rate = 48000, .period_size = PERIOD, .period_count = 4,
		.format = PCM_FORMAT_S16_LE, .start_threshold = BUFFER,
		.stop_threshold = BUFFER, .avail_min = PERIOD,
	};
	struct pcm *pcm;
	unsigned int i;
	int rc;

	FILE *fp = NULL;
	assert(read_wav(path, &wav, &fp) == 0);
	bytes = malloc(wav.data_bytes);
	assert(bytes && fread(bytes, 1, wav.data_bytes, fp) == wav.data_bytes);
	fclose(fp);
	pcm = pcm_open(0, 0, PCM_OUT | PCM_NORESTART, &cfg);
	assert(pcm_is_ready(pcm));
	for (i = 0; i < wav.frames; i += PERIOD) {
		unsigned int n = wav.frames - i < PERIOD ? wav.frames - i : PERIOD;
		assert(pcm_writei(pcm, bytes + i * 4, n) == (int)n);
		st.writes++;
		st.accepted += n;
	}
	rc = real_drain(pcm, st.accepted, &st);
	print_stats(&wav, &st, PERIOD, 4, BUFFER, 48000, BUFFER, BUFFER);
	pcm_close(pcm);
	free(bytes);
	return rc ? 4 : 0;
}

int main(int argc, char **argv)
{
	const char *m = getenv("ZCD_FAKE_MODE");
	int rc;

	assert(argc == 3);
	k.mode = !m ? MODE_OK : !strcmp(m, "xrun") ? MODE_XRUN : !strcmp(m, "short") ? MODE_SHORT :
		!strcmp(m, "noprepare") ? MODE_NOPREPARE : !strcmp(m, "stop") ? MODE_STOP : MODE_OK;
	k.out = fopen(getenv("ZCD_FAKE_OUT"), "wb");
	assert(k.out);
	rc = !strcmp(argv[1], "legacy") ? legacy(argv[2]) : target_main(2, argv + 1);
	fclose(k.out);
	printf("FAKE played=%lu writes=%lu prepares=%lu drains=%lu mmap_refused=%lu rewinds=%lu "
	       "drain_reads=%lu errors=%lu state=%d\n", k.played, k.writes, k.prepares, k.drains,
	       k.mmap_refused, k.rewinds, k.drain_reads, k.errors, k.state);
	return rc;
}

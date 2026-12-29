/* 0104 diagnostic WAV player.
 * Counts every accepted PCM frame, refuses silent XRUN recovery,
 * and reports drain success or timeout. Repeated playback keeps one
 * PCM stream and feeds the next period before the buffer can underrun.
 * Does not raise gain. Does not transmit MCU, I2C, GPIO, PE2 or A5.
 */
#ifndef _DEFAULT_SOURCE
#define _DEFAULT_SOURCE
#endif
#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

#ifndef ZCD_PLAY_HOST
#include <signal.h>
#include <fcntl.h>
#include <sys/ioctl.h>
#include <sound/asound.h>
#include <tinyalsa/asoundlib.h>
#endif

#define EXPECT_RATE 48000u
#define EXPECT_CHANNELS 2u
#define EXPECT_BITS 16u
#define PERIOD_SIZE 1024u
#define PERIOD_COUNT 4u
#define DRAIN_MS 3000

struct wav_info {
	unsigned int channels;
	unsigned int rate;
	unsigned int bits;
	unsigned int frames;
	unsigned int data_bytes;
	long data_off;
};

struct play_stats {
	unsigned int requested;
	unsigned int accepted;
	unsigned int discarded;
	unsigned int retried;
	unsigned int writes;
	unsigned int partials;
	unsigned int zero_writes;
	unsigned int xruns;
	unsigned int prepares;
	unsigned int restarts;
	unsigned int regressions;
	long first_delay;
	long last_delay;
	int drain_ok;
	int timeout;
	int stop;
};

#ifndef ZCD_PLAY_HOST
static volatile int g_stop;

static void on_stop(int sig)
{
	(void)sig;
	g_stop = 1;
}
#endif

static unsigned int le16(const unsigned char *p)
{
	return (unsigned int)p[0] | ((unsigned int)p[1] << 8);
}

static unsigned int le32(const unsigned char *p)
{
	return (unsigned int)p[0] | ((unsigned int)p[1] << 8) |
	       ((unsigned int)p[2] << 16) | ((unsigned int)p[3] << 24);
}

static int read_wav(const char *path, struct wav_info *info, FILE **input)
{
	FILE *fp;
	unsigned char hdr[12];
	unsigned char chunk[8];
	int have_fmt = 0;
	int have_data = 0;

	memset(info, 0, sizeof(*info));
	*input = NULL;
	fp = fopen(path, "rb");
	if (!fp)
		return -1;
	if (fread(hdr, 1, 12, fp) != 12 || memcmp(hdr, "RIFF", 4) ||
	    memcmp(hdr + 8, "WAVE", 4)) {
		fclose(fp);
		return -1;
	}
	while (fread(chunk, 1, 8, fp) == 8) {
		unsigned int size = le32(chunk + 4);
		if (size > 0x7fffffffU) {
			fclose(fp);
			return -1;
		}
		if (!memcmp(chunk, "fmt ", 4)) {
			unsigned char fmt[16];
			if (size < 16 || fread(fmt, 1, 16, fp) != 16) {
				fclose(fp);
				return -1;
			}
			if (have_fmt || le16(fmt) != 1 || le16(fmt + 12) != 4) {
				fclose(fp);
				return -1;
			}
			info->channels = le16(fmt + 2);
			info->rate = le32(fmt + 4);
			info->bits = le16(fmt + 14);
			if (size > 16 && fseek(fp, (long)(size - 16), SEEK_CUR) != 0) {
				fclose(fp);
				return -1;
			}
			have_fmt = 1;
		} else if (!memcmp(chunk, "data", 4)) {
			info->data_bytes = size;
			info->data_off = ftell(fp);
			if (have_data || info->data_off < 0 || size > 0x7fffffffU ||
			    fseek(fp, 0, SEEK_END) ||
			    ftell(fp) < (long long)info->data_off + size ||
			    fseek(fp, info->data_off, SEEK_SET)) {
				fclose(fp);
				return -1;
			}
			have_data = 1;
			break;
		} else if (fseek(fp, (long)size, SEEK_CUR) != 0) {
			fclose(fp);
			return -1;
		}
		if (size & 1)
			fseek(fp, 1, SEEK_CUR);
	}
	if (!have_fmt || !have_data || info->channels != EXPECT_CHANNELS ||
	    info->bits != EXPECT_BITS || info->rate != EXPECT_RATE ||
	    !info->data_bytes || info->data_bytes % 4) {
		fclose(fp);
		return -1;
	}
	info->frames = info->data_bytes / 4;
	*input = fp;
	return 0;
}

/* Bound resident memory to one period even for long files. */
static int period_read(FILE *fp, const struct wav_info *wav, unsigned idx,
		       unsigned count, unsigned char *buf)
{
	long offset = wav->data_off + (long)idx * 4;

	if (count > PERIOD_SIZE || idx >= wav->frames || count > wav->frames - idx)
		return -1;
	if (ftell(fp) != offset && fseek(fp, offset, SEEK_SET))
		return -1;
	return fread(buf, 4, count, fp) == count ? 0 : -1;
}

static int wav_ok(const struct wav_info *info)
{
	return info->channels == EXPECT_CHANNELS && info->rate == EXPECT_RATE &&
	       info->bits == EXPECT_BITS && info->frames > 0;
}

#ifdef ZCD_PLAY_HOST
struct mock_pcm {
	const char *mode;
	unsigned int accepted;
	unsigned int hw;
	int prepared;
	int started;
	int closed;
};

static int mock_write(struct mock_pcm *pcm, unsigned int frames, struct play_stats *st)
{
	st->writes++;
	if (!strcmp(pcm->mode, "neg"))
		return -EIO;
	if (!strcmp(pcm->mode, "zero")) {
		st->zero_writes++;
		return 0;
	}
	if (!strcmp(pcm->mode, "xrun")) {
		st->xruns++;
		return -EPIPE;
	}
	if (!strcmp(pcm->mode, "early") && pcm->accepted >= 100) {
		st->discarded += frames;
		return -EIO;
	}
	if (!strcmp(pcm->mode, "partial") && frames > 256) {
		st->partials++;
		pcm->accepted += 256;
		return 256;
	}
	if (!strcmp(pcm->mode, "short") && frames > 128) {
		st->partials++;
		pcm->accepted += 128;
		return 128;
	}
	pcm->accepted += frames;
	return (int)frames;
}

static int mock_drain(struct mock_pcm *pcm, struct play_stats *st)
{
	if (!strcmp(pcm->mode, "drain-timeout") || !strcmp(pcm->mode, "stall")) {
		st->timeout = 1;
		st->last_delay = (long)pcm->accepted;
		return -1;
	}
	if (!strcmp(pcm->mode, "regress")) {
		st->regressions++;
		st->last_delay = 0;
		return -1;
	}
	pcm->hw = pcm->accepted;
	st->first_delay = (long)pcm->accepted;
	st->last_delay = 0;
	st->drain_ok = 1;
	return 0;
}
#else
/* This is a hardware PCM. On ARM TinyALSA 2.0.0 pcm_writei() calls
 * pcm_state() before every transfer. Its SYNC_PTR(0) can push a stale
 * appl_ptr into the kernel. Keep TinyALSA for negotiation and close,
 * prepare once and use only WRITEI_FRAMES and read-only STATUS here. */
static int real_prepare(struct pcm *pcm, struct play_stats *st)
{
	int fd = pcm_get_poll_fd(pcm);
	if (fd < 0 || ioctl(fd, SNDRV_PCM_IOCTL_PREPARE, 0) < 0) {
		perror("ZCD_PLAY prepare");
		return -1;
	}
	st->prepares++;
	return 0;
}

static int real_write_all(struct pcm *pcm, const unsigned char *data,
			  unsigned int frames, unsigned int frame_bytes,
			  struct play_stats *st)
{
	unsigned int done = 0;
	int fd = pcm_get_poll_fd(pcm);

	while (done < frames) {
		struct snd_xferi x = {0};
		int n;
		if (g_stop) {
			st->stop = 1;
			st->discarded += frames - done;
			return -1;
		}
		x.buf = (void *)(data + done * frame_bytes);
		x.frames = frames - done;
		n = ioctl(fd, SNDRV_PCM_IOCTL_WRITEI_FRAMES, &x);
		st->writes++;
		if (n < 0 && errno == EINTR && !g_stop) {
			st->retried++;
			continue;
		}
		if (n < 0 && g_stop) {
			st->stop = 1;
			st->discarded += frames - done;
			return -1;
		}
		if (n >= 0) {
			if (x.result > (snd_pcm_sframes_t)x.frames) {
				fprintf(stderr, "ZCD_PLAY invalid_write_count=%ld\n", (long)x.result);
				return -1;
			}
			n = (int)x.result;
			if (n < 0)
				errno = -n;
		}
		if (n < 0) {
			if (n == -EPIPE || n == -ESTRPIPE || errno == EPIPE || errno == ESTRPIPE) {
				st->xruns++;
				fprintf(stderr, "ZCD_PLAY xrun rc=%d errno=%d accepted=%u norestart=1\n",
					n, errno, st->accepted);
			} else {
				fprintf(stderr, "ZCD_PLAY write_error rc=%d errno=%d accepted=%u\n",
					n, errno, st->accepted);
			}
			return -1;
		}
		if (n == 0) {
			st->zero_writes++;
			fprintf(stderr, "ZCD_PLAY zero_write accepted=%u\n", st->accepted);
			return -1;
		}
		if ((unsigned int)n < frames - done)
			st->partials++;
		done += (unsigned int)n;
		st->accepted += (unsigned int)n;
		if (st->accepted - (unsigned int)n < PERIOD_SIZE * PERIOD_COUNT &&
		    st->accepted >= PERIOD_SIZE * PERIOD_COUNT) {
			struct snd_pcm_status s = {0};
			if (ioctl(fd, SNDRV_PCM_IOCTL_STATUS, &s) < 0) {
				perror("ZCD_PLAY start_status");
				return -1;
			}
			printf("ZCD_PLAY threshold state=%d appl=%lu hw=%lu accepted=%u\n",
			       s.state, (unsigned long)s.appl_ptr, (unsigned long)s.hw_ptr, st->accepted);
			if (s.state == SNDRV_PCM_STATE_XRUN)
				st->xruns++;
			if (s.appl_ptr != st->accepted || s.state != SNDRV_PCM_STATE_RUNNING)
				return -1;
		}
	}
	return 0;
}

/* Fresh diagnostic tone only. Hardware pointer wrap is not expected.
 * The matching 6.18 kernel starts a nonblocking drain and returns EAGAIN.
 * Waiting for delay 0 while RUNNING can hit stop_threshold and XRUN.
 * Success requires a requested drain, a witnessed DRAINING interval,
 * terminal pointers and no XRUN. Kernel drain init can convert XRUN
 * straight to SETUP, so SETUP without DRAINING is not success.
 */
static int real_drain(struct pcm *pcm, unsigned int accepted, struct play_stats *st)
{
	struct timespec start, now;
	int fd = pcm_get_poll_fd(pcm);
	int flags = fd < 0 ? -1 : fcntl(fd, F_GETFL);
	int requested = 0, draining = 0;
	snd_pcm_uframes_t last_hw = 0;

	if (flags < 0 || fcntl(fd, F_SETFL, flags | O_NONBLOCK) < 0 ||
	    clock_gettime(CLOCK_MONOTONIC, &start) < 0)
		return -1;
	for (;;) {
		struct snd_pcm_status status;

		memset(&status, 0, sizeof(status));
		if (g_stop) {
			st->stop = 1;
			return -1;
		}
		if (clock_gettime(CLOCK_MONOTONIC, &now) < 0)
			return -1;
		if ((now.tv_sec - start.tv_sec) * 1000L +
		    (now.tv_nsec - start.tv_nsec) / 1000000L >= DRAIN_MS) {
			st->timeout = 1;
			fprintf(stderr, "ZCD_PLAY drain_timeout requested=%d draining=%d\n",
				requested, draining);
			return -1;
		}
		if (ioctl(fd, SNDRV_PCM_IOCTL_STATUS, &status) < 0) {
			perror("ZCD_PLAY status");
			return -1;
		}
		if (!requested)
			st->first_delay = status.delay;
		st->last_delay = status.delay;
		if (status.delay < 0) {
			fprintf(stderr, "ZCD_PLAY delay_error delay=%ld\n",
				(long)status.delay);
			return -1;
		}
		if (status.state == SNDRV_PCM_STATE_XRUN)
			st->xruns++;
		if (requested && status.hw_ptr < last_hw)
			st->regressions++;
		if (st->xruns || st->regressions || status.appl_ptr != accepted) {
			fprintf(stderr, "ZCD_PLAY pointer_error state=%d appl=%lu hw=%lu accepted=%u\n",
				status.state, (unsigned long)status.appl_ptr, (unsigned long)status.hw_ptr, accepted);
			break;
		}
		last_hw = status.hw_ptr;
		if (!requested) {
			if (status.state != SNDRV_PCM_STATE_RUNNING)
				break;
			if (status.delay <= 0 && status.hw_ptr < accepted)
				break;
			/* The matching kernel initiates drain even when returning EAGAIN. */
			if (ioctl(fd, SNDRV_PCM_IOCTL_DRAIN, 0) < 0 && errno != EAGAIN) {
				if (errno == EPIPE)
					st->xruns++;
				perror("ZCD_PLAY drain");
				return -1;
			}
			requested = 1;
			continue;
		}
		if (status.state == SNDRV_PCM_STATE_DRAINING) {
			draining = 1;
			usleep(1000);
			continue;
		}
		if (status.state == SNDRV_PCM_STATE_RUNNING) {
			usleep(1000);
			continue;
		}
		if (status.state == SNDRV_PCM_STATE_SETUP && draining &&
		    status.hw_ptr >= accepted && status.delay == 0) {
			st->drain_ok = 1;
			printf("ZCD_PLAY drain_setup hw=%lu appl=%lu draining=%d\n",
			       (unsigned long)status.hw_ptr,
			       (unsigned long)status.appl_ptr, draining);
			return 0;
		}
		break;
	}
	fprintf(stderr, "ZCD_PLAY drain_unconfirmed requested=%d draining=%d last_verified_hw=%lu\n",
		requested, draining, (unsigned long)last_hw);
	return -1;
}
#endif

static void print_stats(const struct wav_info *wav, const struct play_stats *st,
			unsigned int period, unsigned int periods, unsigned int buffer,
			unsigned int rate, unsigned int start_th, unsigned int stop_th)
{
	printf("ZCD_PLAY pid=%d wav_frames=%u rate=%u channels=%u bits=%u\n",
	       (int)getpid(), wav->frames, wav->rate, wav->channels, wav->bits);
	printf("ZCD_PLAY negotiated period=%u periods=%u buffer=%u rate=%u start_threshold=%u stop_threshold=%u\n",
	       period, periods, buffer, rate, start_th, stop_th);
	printf("ZCD_PLAY requested=%u accepted=%u discarded=%u retried=%u\n",
	       st->requested, st->accepted, st->discarded, st->retried);
	printf("ZCD_PLAY writes=%u partials=%u zero_writes=%u xruns=%u prepares=%u restarts=%u regressions=%u\n",
	       st->writes, st->partials, st->zero_writes, st->xruns, st->prepares,
	       st->restarts, st->regressions);
	printf("ZCD_PLAY delay_first=%ld delay_last=%ld drain=%s timeout=%d stop=%d\n",
	       st->first_delay, st->last_delay, st->drain_ok ? "OK" : "FAIL",
	       st->timeout, st->stop);
}

int main(int argc, char **argv)
{
	struct wav_info wav;
	struct play_stats st;
	unsigned char pcm_bytes[PERIOD_SIZE * 4];
	FILE *input = NULL;
	const char *path;
	const char *mock = NULL;
	unsigned int repeat = 1;

	memset(&st, 0, sizeof(st));
	st.first_delay = -1;
	st.last_delay = -1;
	if (argc < 2) {
		fprintf(stderr, "usage: zcd-play file.wav [--mock mode]\n");
		return 2;
	}
	path = argv[1];
	if (argc >= 4 && !strcmp(argv[2], "--mock"))
		mock = argv[3];
	if (read_wav(path, &wav, &input) != 0 || !wav_ok(&wav)) {
		fprintf(stderr, "ZCD_PLAY bad_wav\n");
		if (input)
			fclose(input);
		return 2;
	}
	st.requested = wav.frames;
	{
		/* Sustained 0103 playback repeats the same tone on one PCM stream. */
		const char *rep = getenv("ZCD_PLAY_REPEAT");
		int r = rep ? atoi(rep) : 1;

		if (r > 1 && r <= 15)
			repeat = (unsigned int)r;
		if (wav.frames > 0xffffffffU / repeat) {
			fclose(input);
			return 2;
		}
		st.requested = wav.frames * repeat;
	}

#ifdef ZCD_PLAY_HOST
	{
		struct mock_pcm mp;
		unsigned int left = st.requested;
		memset(&mp, 0, sizeof(mp));
		mp.mode = mock ? mock : "ok";
		mp.prepared = 1;
		st.prepares = 1;
		printf("ZCD_PLAY stream period=%u repeat=%u\n", PERIOD_SIZE, repeat);
		while (left) {
			unsigned int chunk = left > PERIOD_SIZE ? PERIOD_SIZE : left;
			unsigned idx = st.accepted % wav.frames;
			if (chunk > wav.frames - idx)
				chunk = wav.frames - idx;
			if (period_read(input, &wav, idx, chunk, pcm_bytes)) {
				fclose(input);
				return 2;
			}
			int n = mock_write(&mp, chunk, &st);
			if (n <= 0) {
				print_stats(&wav, &st, PERIOD_SIZE, PERIOD_COUNT,
					    PERIOD_SIZE * PERIOD_COUNT, EXPECT_RATE,
					    PERIOD_SIZE * PERIOD_COUNT, PERIOD_SIZE * PERIOD_COUNT);
				printf("ZCD_PLAY result=FAIL\n");
				if (input)
					fclose(input);
				return 5;
			}
			left -= (unsigned int)n;
			st.accepted += (unsigned int)n;
		}
		if (mock_drain(&mp, &st) != 0 || st.accepted != st.requested) {
			print_stats(&wav, &st, PERIOD_SIZE, PERIOD_COUNT,
				    PERIOD_SIZE * PERIOD_COUNT, EXPECT_RATE,
				    PERIOD_SIZE * PERIOD_COUNT, PERIOD_SIZE * PERIOD_COUNT);
			printf("ZCD_PLAY result=FAIL\n");
			if (input)
				fclose(input);
			return 6;
		}
		print_stats(&wav, &st, PERIOD_SIZE, PERIOD_COUNT,
			    PERIOD_SIZE * PERIOD_COUNT, EXPECT_RATE,
			    PERIOD_SIZE * PERIOD_COUNT, PERIOD_SIZE * PERIOD_COUNT);
		printf("ZCD_PLAY result=OK\n");
		if (input)
			fclose(input);
		return 0;
	}
#else
	{
		struct pcm_config cfg;
		struct pcm *pcm;
		const struct pcm_config *got;
		unsigned int frame_bytes = wav.channels * (wav.bits / 8);
		int failed = 0;

		(void)mock;
		signal(SIGINT, on_stop);
		signal(SIGTERM, on_stop);
		memset(&cfg, 0, sizeof(cfg));
		cfg.channels = wav.channels;
		cfg.rate = wav.rate;
		cfg.period_size = PERIOD_SIZE;
		cfg.period_count = PERIOD_COUNT;
		cfg.format = PCM_FORMAT_S16_LE;
		cfg.start_threshold = PERIOD_SIZE * PERIOD_COUNT;
		cfg.stop_threshold = PERIOD_SIZE * PERIOD_COUNT;
		cfg.avail_min = PERIOD_SIZE;
		pcm = pcm_open(0, 0, PCM_OUT | PCM_NORESTART, &cfg);
		if (!pcm || !pcm_is_ready(pcm)) {
			fprintf(stderr, "ZCD_PLAY open_failed %s\n",
				pcm ? pcm_get_error(pcm) : "null");
			if (pcm)
				pcm_close(pcm);
			if (input)
				fclose(input);
			return 3;
		}
		got = pcm_get_config(pcm);
		if (real_prepare(pcm, &st) < 0) {
			pcm_close(pcm);
			if (input)
				fclose(input);
			return 3;
		}
		printf("ZCD_PLAY open norestart=1 prebuffer_frames=%u\n",
		       PERIOD_SIZE * PERIOD_COUNT);
		printf("ZCD_PLAY stream period=%u repeat=%u\n", PERIOD_SIZE, repeat);
		{
			const char *end = getenv("ZCD_PLAY_END");
			unsigned int produced = 0;

			while (produced < st.requested) {
				unsigned int idx;
				unsigned int chunk;

				if (g_stop) {
					st.stop = 1;
					st.discarded += st.requested - produced;
					failed = 1;
					break;
				}
				if (produced >= wav.frames && end && end[0] &&
				    access(end, F_OK) == 0) {
					st.requested = st.accepted;
					printf("ZCD_PLAY repeat_end passes=%u\n",
					       produced / wav.frames);
					break;
				}
				idx = produced % wav.frames;
				chunk = PERIOD_SIZE;
				if (chunk > wav.frames - idx)
					chunk = wav.frames - idx;
				if (chunk > st.requested - produced)
					chunk = st.requested - produced;
				if (period_read(input, &wav, idx, chunk, pcm_bytes) ||
				    real_write_all(pcm, pcm_bytes,
						   chunk, frame_bytes, &st) != 0) {
					failed = 1;
					break;
				}
				produced = st.accepted;
			}
		}
		if (failed ||
		    st.accepted != st.requested ||
		    real_drain(pcm, st.accepted, &st) != 0) {
			print_stats(&wav, &st, got ? got->period_size : 0,
				    got ? got->period_count : 0,
				    pcm_get_buffer_size(pcm), pcm_get_rate(pcm),
				    got ? got->start_threshold : 0,
				    got ? got->stop_threshold : 0);
			printf("ZCD_PLAY result=FAIL\n");
			pcm_close(pcm);
			if (input)
				fclose(input);
			return st.stop ? 7 : (st.xruns ? 5 : (st.timeout ? 6 : 4));
		}
		print_stats(&wav, &st, got ? got->period_size : 0,
			    got ? got->period_count : 0,
			    pcm_get_buffer_size(pcm), pcm_get_rate(pcm),
			    got ? got->start_threshold : 0,
			    got ? got->stop_threshold : 0);
		printf("ZCD_PLAY result=OK\n");
		pcm_close(pcm);
		if (input)
			fclose(input);
		return 0;
	}
#endif
}

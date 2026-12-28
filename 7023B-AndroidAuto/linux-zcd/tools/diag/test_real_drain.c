/* Host only. Compile with tinyalsa headers, -ffunction-sections -Wl,--gc-sections.
 * Exercise the target drain implementation with no PCM device or library. */
#define _DEFAULT_SOURCE
#include <assert.h>
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <sys/ioctl.h>
#include <sound/asound.h>
#include <time.h>
#include <unistd.h>
#include <tinyalsa/asoundlib.h>

static int scenario, reads, drains, ticks;
static int fake_time(clockid_t id, struct timespec *ts)
{
	assert(id == CLOCK_MONOTONIC);
	ts->tv_sec = scenario == 6 ? ticks++ : 0;
	ts->tv_nsec = 0;
	return 0;
}

static int fake_ioctl(int fd, unsigned long cmd, void *arg)
{
	struct snd_pcm_status *s = arg;
	assert(fd == 42);
	if (cmd == SNDRV_PCM_IOCTL_DRAIN) {
		assert(++drains == 1 && reads >= 1);
		errno = scenario == 7 ? EPIPE : EAGAIN;
		return -1;
	}
	assert(cmd == SNDRV_PCM_IOCTL_STATUS);
	reads++;
	s->appl_ptr = scenario == 8 ? 1024 : 48000;
	s->hw_ptr = reads == 1 ? 45000 : 47000;
	s->delay = 48000 - (long)s->hw_ptr;
	s->state = reads == 1 ? SNDRV_PCM_STATE_RUNNING : SNDRV_PCM_STATE_DRAINING;
	if (scenario == 1 || (scenario == 2 && reads == 2))
		s->state = SNDRV_PCM_STATE_XRUN;
	if (reads == 3 || (scenario == 3 && reads == 2)) {
		s->state = SNDRV_PCM_STATE_SETUP;
		s->delay = 0;
		s->hw_ptr = (scenario == 3 || scenario == 4) ? 47999 : 48128;
	}
	if (scenario == 5 && reads == 2)
		s->hw_ptr = 10;
	if (scenario == 9 && reads == 1) {
		s->delay = 0;
		s->hw_ptr = 45000;
	}
	if (scenario == 11) {
		if (reads == 1) {
			s->state = SNDRV_PCM_STATE_RUNNING;
			s->hw_ptr = 45000;
			s->delay = 3000;
		} else if (reads == 2) {
			s->state = SNDRV_PCM_STATE_RUNNING;
			s->hw_ptr = 46000;
			s->delay = 2000;
		} else if (reads == 3) {
			s->state = SNDRV_PCM_STATE_DRAINING;
			s->hw_ptr = 47000;
			s->delay = 1000;
		} else {
			s->state = SNDRV_PCM_STATE_SETUP;
			s->hw_ptr = 48128;
			s->delay = 0;
		}
	}
	if (scenario == 12) {
		if (reads == 1) {
			s->state = SNDRV_PCM_STATE_RUNNING;
			s->hw_ptr = 45000;
			s->delay = 3000;
		} else {
			/* XRUN conversion or a missed DRAINING sample. */
			s->state = SNDRV_PCM_STATE_SETUP;
			s->hw_ptr = 48128;
			s->delay = 0;
		}
	}
	if (scenario == 13) {
		if (reads == 1) {
			s->state = SNDRV_PCM_STATE_RUNNING;
			s->hw_ptr = 48000;
			s->delay = 0;
		} else if (reads == 2) {
			s->state = SNDRV_PCM_STATE_DRAINING;
			s->hw_ptr = 48000;
			s->delay = 0;
		} else {
			s->state = SNDRV_PCM_STATE_SETUP;
			s->hw_ptr = 48128;
			s->delay = 0;
		}
	}
	return 0;
}

#undef _DEFAULT_SOURCE
#define main unused_target_main
#define pcm_get_poll_fd(p) ((void)(p), 42)
#define fcntl(fd, op, ...) ((op) == F_GETFL ? O_RDWR : 0)
#define ioctl fake_ioctl
#define clock_gettime fake_time
#define usleep(us) ((void)(us))
#include "zcd-play.c"
#undef main

int main(void)
{
	for (scenario = 0; scenario <= 13; ++scenario) {
		struct play_stats st = {0};
		int expect_ok = scenario == 0 || scenario == 11 ||
				scenario == 13;
		ticks = reads = drains = 0;
		g_stop = scenario == 10;
		int rc = real_drain(NULL, 48000, &st);
		if ((rc == 0) != expect_ok || st.drain_ok != expect_ok) {
			fprintf(stderr, "scenario %d rc=%d drain_ok=%d xruns=%u timeout=%d\n",
				scenario, rc, st.drain_ok, st.xruns, st.timeout);
			assert((rc == 0) == expect_ok);
		}
		assert(st.drain_ok == expect_ok);
		assert(st.xruns == (scenario == 1 || scenario == 2 || scenario == 7));
		assert(st.timeout == (scenario == 6));
		assert(st.regressions == (scenario == 5));
		assert(st.stop == (scenario == 10));
	}
	puts("14 target drain fixtures passed");
	return 0;
}

/* Host only. Compile against TinyALSA 2.0.0 source, no PCM device.
 * Use real pcm_writei with the ARM mmap fallback, then exercise the
 * target player's replacement on the same simulated ALSA kernel. */
#define _DEFAULT_SOURCE
#include <assert.h>
#include <fcntl.h>
#include "pcm.c"

static unsigned appl, hw, rewinds, calls, starts, preps, drain_ticks;
static int state, fault;
static unsigned char samples[96000 * 4];

static int device(unsigned int cmd, void *arg)
{
    switch (cmd) {
    case SNDRV_PCM_IOCTL_SYNC_PTR: {
        struct snd_pcm_sync_ptr *p = arg;
        if (p->flags & SNDRV_PCM_SYNC_PTR_APPL)
            p->c.control.appl_ptr = appl;
        else {
            if (p->c.control.appl_ptr < appl)
                rewinds++;
            appl = p->c.control.appl_ptr;
        }
        p->s.status.state = state;
        p->s.status.hw_ptr = hw;
        return 0;
    }
    case SNDRV_PCM_IOCTL_PREPARE:
        assert(state == SNDRV_PCM_STATE_SETUP);
        preps++;
        state = SNDRV_PCM_STATE_PREPARED;
        return 0;
    case SNDRV_PCM_IOCTL_WRITEI_FRAMES: {
        struct snd_xferi *x = arg;
        unsigned n = x->frames;
        calls++;
        if (fault == 1 && calls == 1) { errno = EINTR; return -1; }
        if (fault == 1 && calls == 2) n /= 2;
        if (fault == 2) { errno = EPIPE; return -1; }
        if (fault == 3) n = 0;
        if (fault == 4) { x->result = -EPIPE; return 0; }
        if (fault == 5) { x->result = n + 1; return 0; }
        if (!rewinds) assert(x->buf == samples + 4 * (appl % 96000));
        appl += n;
        x->result = n;
        if (appl >= 4096 && state == SNDRV_PCM_STATE_PREPARED) {
            starts++;
            state = SNDRV_PCM_STATE_RUNNING;
        }
        /* Blocking writes wait for buffer space once started. */
        if (state == SNDRV_PCM_STATE_RUNNING) hw = appl - 4096;
        return 0;
    }
    case SNDRV_PCM_IOCTL_STATUS: {
        struct snd_pcm_status *s = arg;
        if (state == SNDRV_PCM_STATE_DRAINING && drain_ticks++) {
            hw = appl;
            state = SNDRV_PCM_STATE_SETUP;
        }
        s->state = state;
        s->appl_ptr = fault == 6 ? 0 : appl;
        s->hw_ptr = hw;
        s->delay = state == SNDRV_PCM_STATE_PREPARED ? 0 : appl - hw;
        return 0;
    }
    case SNDRV_PCM_IOCTL_DRAIN:
        assert(state == SNDRV_PCM_STATE_RUNNING);
        state = SNDRV_PCM_STATE_DRAINING;
        errno = EAGAIN;
        return -1;
    default: abort();
    }
}

static int library_ioctl(void *data, unsigned int cmd, ...)
{
    va_list va;
    void *arg = NULL;
    (void)data;
    va_start(va, cmd);
    if (cmd == SNDRV_PCM_IOCTL_SYNC_PTR) arg = va_arg(va, struct snd_pcm_sync_ptr *);
    else if (cmd == SNDRV_PCM_IOCTL_WRITEI_FRAMES) arg = va_arg(va, struct snd_xferi *);
    va_end(va);
    return device(cmd, arg);
}

static void *no_mmap(void *p, void *addr, size_t n, int prot, int flags, off_t off)
{
    (void)p; (void)addr; (void)n; (void)prot; (void)flags; (void)off;
    errno = ENXIO;
    return MAP_FAILED;
}

static const struct pcm_ops ops = {.ioctl = library_ioctl, .mmap = no_mmap};
#define main target_main
#define ioctl(fd, cmd, arg) (assert((fd) == 42), device(cmd, arg))
#define fcntl(fd, cmd, ...) ((void)(fd), 0)
#include "zcd-play.c"
#undef main

static void run(int legacy, unsigned repeats, int error)
{
    struct pcm p = {.ops = &ops, .flags = PCM_OUT | PCM_NORESTART, .fd = 42};
    struct play_stats st = {0};
    unsigned i, off, accepted = 0;
    int rc = 0;
    state = SNDRV_PCM_STATE_SETUP;
    appl = hw = rewinds = starts = preps = calls = drain_ticks = 0;
    fault = error;
    assert(!pcm_hw_mmap_status(&p) && p.sync_ptr);
    if (!legacy) assert(real_prepare(&p, &st) == 0);
    for (i = 0; i < repeats && rc == 0; i++) {
        for (off = 0; off < 96000; off += 1024) {
            unsigned n = off + 1024 <= 96000 ? 1024 : 96000 - off;
            if (legacy) {
                assert(pcm_writei(&p, samples + off * 4, n) == (int)n);
                accepted += n;
            } else {
                rc = real_write_all(&p, samples + off * 4, n, 4, &st);
                if (rc) break;
                accepted = st.accepted;
            }
        }
    }
    assert(preps == 1);
    if (error >= 2) {
        assert(rc < 0 && !st.drain_ok);
        if (error == 2 || error == 4) assert(st.xruns == 1);
    } else {
        assert(accepted == 96000 * repeats);
        printf("%s writes=%u accepted=%u appl=%u hw=%u rewinds=%u starts=%u\n",
               legacy ? "0104" : "fixed", calls, accepted, appl, hw, rewinds, starts);
        if (legacy) {
            assert(rewinds == 94 * repeats - 1 && !starts && appl == 768 && !hw);
            assert(real_drain(&p, accepted, &st) < 0);
        } else {
            assert(!rewinds && starts == 1 && appl == accepted);
            if (error) assert(st.partials == 1 && st.retried == 1);
            assert(real_drain(&p, accepted, &st) == 0 && st.drain_ok);
        }
    }
    free(p.sync_ptr);
}

int main(void)
{
    unsigned repeats[] = {1,3,6,8};
    for (unsigned i = 0; i < 4; i++) {
        run(1, repeats[i], 0);
        run(0, repeats[i], 0);
    }
    for (int e = 1; e <= 6; e++) run(0, 1, e);
    puts("ARM_SYNC_PTR_REPLAY_OK");
    return 0;
}

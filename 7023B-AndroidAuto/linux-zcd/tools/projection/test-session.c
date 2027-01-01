#define _GNU_SOURCE
#include <sched.h>
#include <sys/mount.h>
#include <stdio.h>
#include <assert.h>
#ifdef ZCD_AA_FIXTURE
#include <signal.h>
#include <unistd.h>
static int behavior;
static void aa_fixture(void)
{
    if (!behavior) _exit(0);
    if (behavior==1) _exit(17);
    if (behavior==2) signal(SIGTERM,SIG_IGN);
    for (;;) pause();
}
#endif
#include "aa-session.h"
int main(void)
{
    struct aa_session s={0};
    assert(aa_tick(&s,0,0,0,0)==AA_IDLE);
    assert(aa_begin(&s,1,0)<0 && aa_begin(&s,0,1)<0);
#ifdef ZCD_AA_FIXTURE
    for (int check=0;check<2;check++)
    for (behavior=0;behavior<5;behavior++) {
        assert(!aa_start(&s,0,0,check));
        assert(s.checking==check);
        assert(aa_begin(&s,0,0)<0);
        usleep(30000);
        enum aa_result r=AA_BUSY;
        for (int i=0;i<100 && r==AA_BUSY;i++) {
            r=aa_tick(&s,i*10,behavior==2,behavior==3,behavior==4);
            usleep(10000);
        }
        assert(!s.pid);
        assert(r==(behavior==0?AA_EXITED:behavior==1?AA_ERROR:AA_CANCELLED));
        if(behavior==2) assert(WIFSIGNALED(s.status) && WTERMSIG(s.status)==SIGKILL);
    }
    puts("AA_LIFECYCLE_OK exit failure duplicate reverse call stop forced-cleanup");
#else
    /* Only run inside the test chroot with no release permit. */
    assert(aa_begin(&s,0,0)<0);
    puts("AA_ARM_GUARD_OK");
#endif
}

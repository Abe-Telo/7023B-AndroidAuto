/* Optional component controller. No persistent process IDs or shell command input.
 * UI owns this state and polls it even while LEHU owns the display. */
#ifndef ZCD_AA_SESSION_H
#define ZCD_AA_SESSION_H
#include <errno.h>

#include <sys/mount.h>
#include <sys/stat.h>
#include <stdlib.h>
#include <signal.h>
#include <unistd.h>
#include <sys/wait.h>
#include <sys/prctl.h>
#include <fcntl.h>

enum aa_result { AA_IDLE, AA_BUSY, AA_EXITED, AA_CANCELLED, AA_ERROR };
struct aa_session {
    pid_t pid;
    long long deadline;
    int cancelling, status, checking, ready;
};

/* Reserve both names with exclusive mkdir. Never detach an existing mount.
 * No lazy unmount: PID 1 must still detect a busy p2 at safe removal. */
static int aa_cleanup(void)
{
#ifndef ZCD_AA_FIXTURE
    int bad=0;
    const char *dirs[]={"/mnt/zcd-p2","/tmp/zcd-aa-session"};
    for (int i=0;i<2;i++) {
        if (umount(dirs[i]) && errno!=EINVAL) bad=1;
        if (rmdir(dirs[i])) bad=1;
    }
    unlink("/tmp/zcd-aa-busy");
    return bad;
#else
    return 0;
#endif
}

/* Only call after suppressing UI drawing/taps. Use mono_ms() throughout. */
static int aa_start(struct aa_session *s, int reverse, int call, int checking)
{
    if (s->pid || reverse || call) return -1;
#ifndef ZCD_AA_FIXTURE
    if (access("/etc/zcd-aa/p2-runtime.sh", R_OK)) return -1;
    if (checking==2 && access("/etc/zcd-aa/allow-wired", F_OK)) return -1;
    if (!checking && (access("/etc/zcd-aa/allow-wired", F_OK) ||
        access("/dev/dri/card0", F_OK) || access("/dev/input/event1", F_OK))) return -1;
    if (mkdir("/mnt/zcd-p2",0700)) return -1;
    if (mkdir("/tmp/zcd-aa-session",0700)) {
        rmdir("/mnt/zcd-p2");
        return -1;
    }
    unlink("/tmp/zcd-aa-connected");
    unlink("/tmp/zcd-aa-disconnected");
    {
        int busy=open("/tmp/zcd-aa-busy",O_CREAT|O_WRONLY|O_TRUNC,0600);
        if (busy>=0) close(busy);
    }
#endif
    pid_t owner = getpid();
    pid_t pid = fork();
    if (pid < 0) { (void)aa_cleanup(); return -1; }
    if (!pid) {
        if (setpgid(0,0) || prctl(PR_SET_PDEATHSIG, SIGKILL) || getppid()!=owner)
            _exit(125);
#ifdef ZCD_AA_FIXTURE
        aa_fixture();
#else
        int fd = open("/dev/null", O_RDWR);
        if (fd < 0 || dup2(fd,0)<0 || dup2(fd,1)<0 || dup2(fd,2)<0) _exit(125);
        if (fd>2) close(fd);
        /* The saved kernel has CONFIG_NAMESPACES disabled. */
        if (checking) {
            /* warn_unused_result: (void)nice() still fails -Werror on this gcc. */
            if (nice(10) == -1 && errno != 0) { /* keep going; priority is best-effort */ }
        }
        if (mount("tmpfs","/tmp/zcd-aa-session","tmpfs",MS_NODEV|MS_NOSUID,"size=1M,mode=0700") ||
            mount("/dev/mmcblk0p2", "/mnt/zcd-p2", "ext4",
                  MS_NOSUID|MS_NODEV|MS_RDONLY, "noload")) _exit(126);
        if (setenv("ZCD_AA_TIMING","1",1)) _exit(125);
        if (checking!=1 && setenv("ZCD_AA_OWNER","ui",1)) _exit(125);
        execl("/bin/busybox", "busybox", "sh", "/etc/zcd-aa/p2-runtime.sh", checking==2 ? "prepare" : checking ? "check" : "run", (char *)0);
#endif
        _exit(127);
    }
    (void)setpgid(pid,pid);
    *s = (struct aa_session){.pid=pid,.checking=checking};
    return 0;
}

static int aa_begin(struct aa_session *s, int reverse, int call)
{
    return aa_start(s,reverse,call,0);
}

/* A stopped worker owns the same verified read-only mount. Resume only
 * with a fresh UI request. Never restore a session from a saved PID. */
static inline int aa_promote(struct aa_session *s,int reverse,int call)
{
    if (!s->pid || s->checking!=2 || !s->ready || s->cancelling || reverse || call)
        return -1;
#ifndef ZCD_AA_FIXTURE
    if (access("/etc/zcd-aa/allow-wired",F_OK) || access("/dev/dri/card0",F_OK)
        || access("/dev/input/event1",F_OK)) return -1;
    int fd=open("/tmp/zcd-aa-session/run/start",O_CREAT|O_EXCL|O_WRONLY,0600);
    if (fd<0) return -1;
    close(fd);
#endif
    if (kill(s->pid,SIGCONT)) return -1;
    s->ready=0;
    s->checking=0;
    return 0;
}

/* Every tick, including reverse and call transitions. Never block the UI. */
static enum aa_result aa_tick(struct aa_session *s, long long now, int reverse,
                              int call, int stop)
{
    pid_t pid=s->pid;
    if (!pid) return AA_IDLE;
    int status=0;
    pid_t w=waitpid(pid,&status,WNOHANG|WUNTRACED);
    if (w>0 && WIFSTOPPED(status)) {
        if (s->checking==2 && WSTOPSIG(status)==SIGSTOP && !s->ready)
            s->ready=1;
        else stop=1;
        w=0;
    }
    if (w<0 && errno==EINTR) return AA_BUSY;
    if (w!=0) {
        s->pid=0;
        s->status=status;
        if (w<0) { (void)aa_cleanup(); return AA_ERROR; }
        /* Clear surviving helpers in this session's process group. */
        (void)kill(-pid,SIGKILL);
        if (aa_cleanup()) { s->status=-1; return AA_ERROR; }
        if (s->cancelling) return AA_CANCELLED;
        return WIFEXITED(status) && !WEXITSTATUS(status) ? AA_EXITED : AA_ERROR;
    }
    if (!s->cancelling && (reverse || call || stop ||
                           (!s->checking && !access("/tmp/zcd-aa-disconnected",F_OK)))) {
        s->cancelling=1;
        s->deadline=now+250;
        (void)kill(-pid,s->ready ? SIGKILL : SIGTERM);
    }
    if (s->cancelling && now>=s->deadline) (void)kill(-pid,SIGKILL);
    return AA_BUSY;
}
#endif

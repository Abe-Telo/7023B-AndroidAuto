/* Run inside a disposable test root. The fixture never mounts or opens USB. */
#define _GNU_SOURCE
#define ZCD_AA_FIXTURE
#include <fcntl.h>
#include <stdio.h>
#include <sys/stat.h>
#include <unistd.h>
#include <assert.h>
#undef _DEFAULT_SOURCE
static void aa_fixture(void) { for (;;) pause(); }
#define main embedded_ui_main
#include "zcd-highlander.c"
#undef main
int main(void)
{
    assert(!aa_can_warm(4999,26000,0));
    assert(!aa_can_warm(5000,23999,0));
    assert(!aa_can_warm(5000,26000,1));
    assert(aa_can_warm(5000,24000,0));
    assert(!zcd_open_mem(&g_cv));
    setenv("ZCD_LIVE_PACKAGE","1",1);
    assert(access("/etc/zcd-aa/allow-wired",F_OK));
    assert(live_ok());
    const char *leave[]={"back","home","aastop"};
    for (int i=0;i<3;i++) {
        home();
        action("Android Auto",0);
        assert(g_page==PG_AA);
        action("aalaunch",0);
        pid_t pid=g_aa.pid;
        assert(pid>0 && g_aa.checking);
        action("aalaunch",0);
        assert(g_aa.pid==pid);
        render();
        assert(!strcmp(hit_at(220,342),"aalaunch"));
        assert(!strcmp(hit_at(620,342),"aastop"));
        action(leave[i],0);
        assert(g_page==PG_HOME);
        for (int n=0;n<100 && g_aa.pid;n++) {
            aa_tick(&g_aa,mono_ms(),0,0,g_page!=PG_AA);
            usleep(10000);
        }
        assert(!g_aa.pid);
    }
    g_aa_verified=mono_ms()-220000;
    action("Android Auto",0);
    action("aalaunch",0);
    assert(!g_aa.pid);
    assert(!strcmp(g_aa_note,"Passed this session"));
    g_aa_verified=0;
    mkdir("/tmp/zcd-net",0700);
    {
        FILE *pf=fopen("/tmp/zcd-net/pid","w");
        assert(pf);
        fprintf(pf,"%d\n",(int)getpid());
        fclose(pf);
        int fd=open("/tmp/zcd-net/staging",O_CREAT|O_WRONLY|O_TRUNC,0600);
        assert(fd>=0);
        close(fd);
    }
    home();
    action("Android Auto",0);
    action("aalaunch",0);
    assert(!g_aa.pid && aa_wifi_wait);
    assert(!strcmp(g_aa_note,"Waiting for Wi-Fi staging"));
    action("aastop",0);
    assert(g_page==PG_HOME && !aa_wifi_wait && !g_aa.pid);
    action("Android Auto",0);
    action("aalaunch",0);
    assert(!g_aa.pid && aa_wifi_wait);
    unlink("/tmp/zcd-net/staging");
    /* Drive the production poll that resumes after Waiting for Wi-Fi staging. */
    for (int n=0;n<50 && !g_aa.pid;n++) {
        long long now=mono_ms();
        if (aa_wifi_wait && !g_aa.pid) {
            if (g_page!=PG_AA || g_reverse || g_in_call || g_hw.call) {
                aa_wifi_wait=0;
                g_aa_note="Cancelled";
            } else if (g_aa_timeout && now>=g_aa_timeout) {
                aa_wifi_wait=0;
                g_aa_note="Timed out";
            } else if (!aa_wifi_staging()) {
                aa_wifi_wait=0;
                assert(access("/etc/zcd-aa/allow-wired", F_OK));
                assert(!aa_start(&g_aa,g_reverse,g_in_call,1));
                g_aa_started=now;
                g_aa_timeout=now+90000;
                g_aa_expired=0;
                strcpy(g_aa_progress,"Mounting runtime");
                g_aa_note="Checking runtime";
            }
        }
        usleep(10000);
    }
    assert(g_aa.pid>0 && g_aa.checking);
    assert(!aa_wifi_wait);
    assert(!strcmp(g_aa_note,"Checking runtime"));
    (void)aa_tick(&g_aa,mono_ms(),0,0,1);
    for (int n=0;n<100 && g_aa.pid;n++) {
        aa_tick(&g_aa,mono_ms(),0,0,1);
        usleep(10000);
    }
    assert(!g_aa.pid);
    zcd_close(&g_cv);
    puts("AA_UI_RESPONSIVE_OK duplicate back home cancel cache wait-wifi");
    return 0;
}

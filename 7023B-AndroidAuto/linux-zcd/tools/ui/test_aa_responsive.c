/* Run inside a disposable test root. The fixture never mounts or opens USB. */
#define _GNU_SOURCE
#define ZCD_AA_FIXTURE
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
    zcd_close(&g_cv);
    puts("AA_UI_RESPONSIVE_OK duplicate back home cancel cache");
    return 0;
}

/* Run in a disposable working directory. Only fixture files are written.
 * Optional argv[1] is a copied prefs.conf. Default is the 0107R3 return stub. */
#define main test_radio_main
#include "zcd-highlander.c"
#undef main
#include <assert.h>
int main(int argc, char **argv)
{
 g_host=1;
 g_prefpath="prefs.conf";
 if (argc > 1) {
  FILE *in=fopen(argv[1],"r"); assert(in);
  FILE *out=fopen(g_prefpath,"w"); assert(out);
  char buf[256];
  size_t n;
  while ((n=fread(buf,1,sizeof buf,in))>0) assert(fwrite(buf,1,n,out)==n);
  fclose(in); fclose(out);
 } else {
  FILE *fp=fopen(g_prefpath,"w");assert(fp);
  fputs("volume=14\nsource=Bluetooth\nlogo=0\nday_bri=40\nnight_bri=80\ndaynight=1\nlights_auto=0\n",fp);
  fclose(fp);
 }
 pref_load();
 assert(g_pref.lights_auto && !g_pref.daynight && !g_pref.toyota_logo);
 assert(g_pref.volume==14 && !strcmp(g_pref.source,"Bluetooth"));
 assert(g_pref.day_bri==100 && g_pref.night_bri==80);
 if (argc > 1) {
  assert(g_pref.call_vol==36 && g_pref.freq==10790 && g_pref.lights_cal==0);
  assert(g_pref.clock_manual && g_pref.man_year==2026 && g_pref.man_month==2);
  assert(!pref_flush());
  pref_defaults();
  pref_load();
  assert(g_pref.day_bri==100 && g_pref.night_bri==80 && !g_pref.daynight);
  assert(g_pref.volume==14 && !strcmp(g_pref.source,"Bluetooth") && !g_pref.toyota_logo);
  assert(g_pref.call_vol==36 && g_pref.freq==10790 && g_pref.lights_cal==0);
 }
 g_lights.available=1;
 g_lights.stable=ZCD_LIGHT_OFF;
 assert(active_brightness()==100);
 action("bri",0);assert(active_brightness()==100);
 g_lights.stable=ZCD_LIGHT_ON;assert(active_brightness()==80);
 assert(!zcd_open_mem(&g_cv));
 g_page=PG_DISPLAY;render();assert(!strcmp(hit_at(50,76),"back"));
 assert(!strcmp(hit_at(50,110),"daynight"));
 action("daynight",0);render();assert(!strcmp(hit_at(50,76),"back"));
 assert(!strcmp(hit_at(240,225),"n70"));
 action("n70",0);assert(active_brightness()==70);
 action("dnmode",0);action("d70",0);assert(active_brightness()==70);
 action("brightreset",0);assert(active_brightness()==80 && g_pref.day_bri==100 && !g_pref.daynight);
 assert(!mkdir("lamp",0700));assert(!mkdir("lamp/pwm",0700));
 FILE *fp=fopen("lamp/pwm/max_brightness","w");assert(fp);fputs("8\n",fp);fclose(fp);
 assert(!set_backlight("lamp",40));
 int levels[]={70,80,100};
 for(int i=0;i<3;i++){
  assert(set_backlight("lamp",levels[i]));
  fp=fopen("lamp/pwm/brightness","r");assert(fp);
  int level;assert(fscanf(fp,"%d",&level)==1 && level==i+6);fclose(fp);
 }
 assert(!pref_flush());
 pref_defaults();
 pref_load();
 assert(g_pref.day_bri==100 && g_pref.night_bri==80 && !g_pref.daynight && g_pref.lights_auto);
 assert(g_pref.volume==14 && !strcmp(g_pref.source,"Bluetooth") && !g_pref.toyota_logo);
 zcd_close(&g_cv);
 puts(argc>1 ? "REAL_PREFS_REPLAY_OK" : "DISPLAY_RETURN_OK");
 return 0;
}

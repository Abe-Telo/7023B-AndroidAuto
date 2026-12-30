/* Run only in an isolated temporary directory. No device access. */
#define main radio_main
#include "zcd-highlander.c"
#undef main
#include <assert.h>

int main(void)
{
	g_host = 1;
	g_prefpath = "./prefs.conf";
	g_volfile = "./level";
	pref_defaults();
	g_hw_err = 1;
	assert(fm_open_tuner() == 0 && g_fm_open);
	g_pref.daynight = 0;
	g_pref.day_bri = 90;
	g_pref.night_bri = 60;
	g_pref.brightness = 100;
	g_lights.available = 1;
	g_lights.stable = ZCD_LIGHT_ON;
	assert(effective_night());
	g_lights.stable = ZCD_LIGHT_OFF;
	assert(!effective_night());
	action("bri",0);
	assert(active_brightness()==100);
	g_lights.stable = ZCD_LIGHT_ON;
	g_pref.lights_cal = 1;
	g_pref.daynight = 1;
	action("lauto",0);
	assert(effective_night() && active_brightness()==60);
	g_lights.stable = ZCD_LIGHT_OFF;
	assert(!effective_night() && active_brightness()==100);
	g_pref.night = 1;
	g_pref.daynight = 1;
	assert(!effective_night());
	for (int i=PG_HOME; i<=PG_POWER; ++i) {
		assert(strcmp(page_name(i),"unknown"));
		for(int j=0;j<i;j++) assert(strcmp(page_name(i),page_name(j)));
	}
	strcpy(g_hw.number,"PRIVATE");
	strcpy(g_hw.title,"PRIVATE");
	g_page = PG_AUX;
	assert(!checkpoint_state("state.log",1));
	g_page = PG_HEADCAL;
	assert(!checkpoint_state("state.log",2));
	FILE *f = fopen("state.log","r");
	char buf[512];
	assert(f && fgets(buf,sizeof buf,f) && strstr(buf,"page=aux ") && !strstr(buf,"PRIVATE"));
	assert(fgets(buf,sizeof buf,f) && strstr(buf,"page=headcal ") && !strstr(buf,"PRIVATE"));
	fclose(f);
	assert(!truncate("state.log",32768));
	assert(!checkpoint_state("state.log",3));
	assert(!access("state.log.prev",F_OK));
	assert(panel_role(0,0x14,0x216,0)==ZCD_ROLE_NEXT);
	assert(panel_role(1,0x13,0x215,0)==ZCD_ROLE_PREV);
	assert(panel_role(0,0x14,0x216,1)==ZCD_ROLE_NONE);
	assert(panel_role(0,0x14,0x215,0)==ZCD_ROLE_NONE);
	assert(panel_role(2,0x14,0x216,0)==ZCD_ROLE_NONE);
	assert(panel_role(0,0x0b,0x224,0)==ZCD_ROLE_NONE);
	g_page=PG_HOME;
	g_pref.knob_mode=1;
	g_sel=6;
	int vol=g_pref.volume;
	apply_panel_role(ZCD_ROLE_KNOB_PUSH,0);
	assert(g_sel==7 && g_pref.volume==vol);
	apply_panel_role(ZCD_ROLE_KNOB_PUSH,0);
	assert(g_sel==0 && g_pref.bass==0);
	write_knob_file(vol);
	f=fopen(g_volfile,"w");
	assert(f);
	fprintf(f,"%d\n",vol+1);
	fclose(f);
	consume_knob();
	assert(g_pref.bass==1 && g_pref.volume==vol);
	g_reverse=1;
	g_page=PG_CAM;
	f=fopen(g_volfile,"w");
	assert(f);
	fprintf(f,"%d\n",vol+2);
	fclose(f);
	consume_knob();
	assert(g_pref.volume==vol+2 && g_pref.bass==1 && g_page==PG_CAM);
	puts("RETURN_R1_OK");
	return 0;
}

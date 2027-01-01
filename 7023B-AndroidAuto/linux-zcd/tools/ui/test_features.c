#define TEST_AUX
static int test_aux(const char *);
#define main radio_main
#include "zcd-highlander.c"
#undef main
#include <assert.h>
static char last[128];
static int fail;
static int test_aux(const char *args)
{
	snprintf(last, sizeof last, "%s", args);
	if (fail) {
		fail = 0;
		return -1;
	}
	return 0;
}
int main(void)
{
	g_host = 1;
	g_prefpath = "./prefs.conf";
	g_volfile = "./level";
	pref_defaults();
	action("eq:2", 0);
	assert(g_pref.eq == 2 && g_pref.bass == 4 && g_pref.treble == 6);
	assert(!strcmp(last, "plan-eq --preset 2"));
	fail = 1;
	action("eq:1", 0);
	assert(g_pref.eq == 2 && !strcmp(last, "plan-eq --preset 2"));
	action("bass", 0);
	assert(!g_pref.eq && strstr(last, "plan-treble"));
	action("loud", 0);
	assert(strstr(last, "plan-mod"));
	g_pref.mute = 0;
	action("bal-", 0);
	action("fade+", 0);
	assert(strstr(last, "--bal 14 --fad 16"));
	{
		int old = g_pref.volume;
		fail = 1;
		action("volup", 0);
		assert(g_pref.volume == old);
		assert(strstr(last, "plan-vol-only"));
	}
	g_pref.freq = 9870;
	action("fmsave", 0);
	action("pre:2", 0);
	action("logo", 0);
	assert(!pref_flush());
	pref_defaults();
	pref_load();
	assert(g_pref.presets[2] == 9870 && !g_pref.toyota_logo);
	assert(!accept_time("1735689600 900 100", 100));
	assert(!accept_time("1735689600 0 100", 11000));
	assert(accept_time("1735689600 -300 100", 100));
	struct hw h = {0};
	display_time(&h, 1100);
	assert(h.clock_kind == 2 && h.year == 2024 && h.month == 12 && h.day == 31 &&
	       h.hour == 19 && h.second == 1);
	assert(!camera_session("preview"));
	FILE *fp = fopen("preview/show", "r");
	assert(fp && fgetc(fp) == '1');
	fclose(fp);
	assert(!mkdir("light", 0700) && !mkdir("light/lcd", 0700));
	fp = fopen("light/lcd/max_brightness", "w");
	assert(fp && fputs("255", fp) >= 0 && !fclose(fp));
	assert(!set_backlight("light", 40) && !set_backlight("light", 50));
	assert(set_backlight("light", 60));
	fp = fopen("light/lcd/brightness", "r");
	int v;
	assert(fp && fscanf(fp, "%d", &v) == 1 && v == 153);
	fclose(fp);
	fp = fopen("light/lcd/max_brightness", "w");
	assert(fp && fputs("8", fp) >= 0 && !fclose(fp));
	assert(!set_backlight("light", 40) && !set_backlight("light", 50));
	assert(set_backlight("light", 60));
	fp = fopen("light/lcd/brightness", "r");
	assert(fp && fscanf(fp, "%d", &v) == 1 && v == 5);
	fclose(fp);
	fp = fopen("prefs.conf", "w");
	assert(fp && fputs("day_bri=40\nnight_bri=50\nbrightness=40\ndaynight=1\n", fp) >= 0 &&
	       !fclose(fp));
	pref_load();
	assert(g_pref.day_bri == 60 && g_pref.night_bri == 60 && g_pref.brightness == 60);
	g_pref.daynight = 1;
	g_pref.day_bri = 100;
	action("bri", 0);
	assert(g_pref.day_bri == 60 && active_brightness() == 60);
	g_pref.day_bri = 100;
	action("daybri", 0);
	assert(g_pref.day_bri == 60);
	g_pref.night_bri = 100;
	action("nightbri", 0);
	assert(g_pref.night_bri == 60);
	pref_defaults();
	assert(g_pref.night_bri == 60);
	fp = fopen("song.WAV", "w");
	assert(fp && !ftruncate(fileno(fp), 44) && !fclose(fp));
	assert(!symlink("song.WAV", "link.wav"));
	scan_files(".");
	assert(file_count == 1 && !strcmp(file_names[0], "song.WAV"));
	g_mappath="./missing/panel.map";
	action("learn:3",0);
	g_learn_type=2;
	learn_capture(113,113,90);
	learn_capture(113,113,100);
	learn_capture(113,113,110);
	assert(g_learn_ok);
	action("learnok",0);
	assert(g_nmap==0 && g_learn_ok);
	g_mappath="./panel-verified.map";
	action("learnok",0);
	assert(g_nmap==1 && panel_role(2,113,113,0)==ZCD_ROLE_KNOB_PUSH);
	action("learn:4",0);
	learn_capture(113,113,70);
	assert(!g_learn_n);
	for(int i=0;i<3;i++) learn_capture(113,113,950);
	action("learnok",0);
	assert(g_nmap==2 && panel_role(2,113,113,1)==ZCD_ROLE_KNOB_HOLD);
	assert(panel_role(2,113,113,0)==ZCD_ROLE_KNOB_PUSH);
	assert(action("startgain",0)==4);
	{
		FILE *fp;
		g_page=PG_LEARN;
		g_learn_role=ZCD_ROLE_NEXT;
		g_learn_n=g_learn_ok=0;
		g_learn_linux=0;
		learn_capture(4,0,90);
		assert(!g_learn_n && !g_learn_ok);
		fp=fopen("/tmp/zcd-ui-panel","w");
		assert(fp);
		fprintf(fp,"9 1 10 0 4 216 down linux=0 gpio=-1 adc=39 idle=39\n");
		fclose(fp);
		g_panel_off=0;
		g_panel_seq=0;
		consume_panel();
		assert(!g_learn_n);
		fp=fopen("/tmp/zcd-ui-panel","w");
		assert(fp);
		fprintf(fp,"11 1 11 0 4 216 up linux=0 gpio=-1 adc=39 idle=39\n");
		fclose(fp);
		g_panel_off=0;
		consume_panel();
		assert(!g_learn_n);
		fp=fopen("/tmp/zcd-ui-panel","w");
		assert(fp);
		fprintf(fp,"12 1 key 2 113 71 short held=90 linux=113 gpio=-1 adc=39 idle=39\n");
		fclose(fp);
		g_panel_off=0;
		consume_panel();
		assert(!g_learn_n);
		fp=fopen("/tmp/zcd-ui-panel","w");
		assert(fp);
		fprintf(fp,"13 1 act 2 113 71 short held=90\n");
		fclose(fp);
		g_panel_off=0;
		consume_panel();
		assert(!g_learn_n);
		fp=fopen("/tmp/zcd-ui-panel","w");
		assert(fp);
		fprintf(fp,"10 %lld key 2 113 71 short held=90 linux=113 gpio=-1 adc=39 idle=39\n",
			mono_ms());
		fclose(fp);
		g_panel_off=0;
		g_learn_start=0;
		g_last_learn=0;
		consume_panel();
		assert(g_learn_n==1);
	}
	action("mapclear",0);
	action("learn:1",0);
	g_learn_type=0;
	for(int i=0;i<3;i++) learn_capture(0x14,0x216,90);
	assert(g_learn_ok && strstr(g_learn_note,"index=14"));
	action("learnok",0);
	action("learn:9",0);
	learn_capture(0x14,0x216,90);
	assert(!g_learn_n);
	for(int i=0;i<3;i++) learn_capture(0x14,0x216,900);
	action("learnok",0);
	assert(g_nmap==2 && panel_role(0,0x14,0x216,0)==ZCD_ROLE_NEXT);
	assert(panel_role(0,0x14,0x216,1)==ZCD_ROLE_NEXT_HOLD);
	action("learn:10",0);
	for(int i=0;i<3;i++) learn_capture(0x13,0x215,900);
	action("learnok",0);
	assert(g_nmap==3 && panel_role(0,0x13,0x215,1)==ZCD_ROLE_PREV_HOLD);
	assert(panel_role(0,0x13,0x215,0)==ZCD_ROLE_NONE);
	action("learn:5",0);
	for(int i=0;i<3;i++) learn_capture(0x14,0x216,90);
	assert(!g_learn_ok);
	{
		FILE *f=fopen("/tmp/zcd-ui-panel","w");
		assert(f);
		fprintf(f,"20 %lld 1c 0 0 0 observed linux=0 gpio=7 adc=9 raw=0102\n",mono_ms());
		fclose(f);
		g_panel_off=0;g_panel_seq=0;g_mcu_seen=0;g_learn_adc=39;
		consume_panel();
		assert(!g_mcu_seen && g_learn_adc==39 && !g_learn_repeats);
	}
	assert(!clock_valid(2020, 1, 8, 18, 17, 18));
	assert(clock_valid(2026, 1, 30, 14, 2, 0));
	g_pref.clock_manual = 1;
	g_pref.man_year = 2026;
	g_pref.man_month = 1;
	g_pref.man_day = 30;
	g_pref.man_hour = 14;
	g_pref.man_minute = 2;
	g_pref.man_second = 0;
	g_man_origin = mono_ms() - 3500;
	{
		int year, month, day, hour, minute, second;

		man_now(&year, &month, &day, &hour, &minute, &second);
		assert(year == 2026 && month == 1 && day == 30 && hour == 14 && minute == 2);
		assert(second >= 3 && second <= 5);
	}
	g_logdir = ".";
	{
		FILE *fp = fopen("mcu-state", "w");

		assert(fp);
		fprintf(fp, "clk_year=2026\nclk_mon=6\nclk_day=1\nclk_hour=8\n"
			"clk_min=0\nclk_sec=0\nbt=-1\ncall=-1\nw33=210\nw34=42\n");
		fclose(fp);
	}
	g_hw.fixture = 0;
	hw_refresh();
	assert(g_hw.clock_kind == 3 && g_hw.year == 2026 && g_hw.month == 1);
	assert(g_hw.bt_dur == 210 && g_hw.bt_pos == 42);
	phone_stamp = 100;
	phone_wall = 1735689600LL - 300 * 60;
	display_time(&g_hw, 1100);
	assert(g_hw.clock_kind == 3);
	g_pref.clock_manual = 0;
	puts("FEATURES_OK");
}

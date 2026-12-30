/* Host tests for panel decode, lights, learning persistence. No hardware I/O. */
#include "zcd_panel.h"

#include <assert.h>
#include <stdio.h>
#include <string.h>

int main(void)
{
	struct zcd_panel_event ev, fired;
	struct zcd_panel_hold hold;
	struct zcd_light_state lights;
	struct zcd_cal cal;
	struct zcd_panel_map maps[ZCD_PANEL_MAP_N] = { 0 };
	unsigned char p[6] = { 0, 0, 0, 0, 0, 4 };
	int i, n, shorts = 0;

	p[5] = 0x13;
	assert(zcd_decode_panel(0x10,p,6,100,&ev) && ev.host==0x215);
	p[5] = 0x14;
	assert(zcd_decode_panel(0x11,p,6,200,&ev) && ev.host==0x216);
	assert(zcd_map_role(maps,0,0,0x14,0x216)==ZCD_ROLE_NEXT);
	assert(zcd_map_role(maps,0,0,0x13,0x215)==ZCD_ROLE_PREV);
	p[0]=1;
	assert(zcd_decode_panel(0x11,p,6,200,&ev) && ev.host==0x216 && ev.type==1);
	assert(zcd_map_role(maps,0,1,0x14,0x216)==ZCD_ROLE_NEXT);
	assert(zcd_map_role(maps,0,1,0x13,0x215)==ZCD_ROLE_PREV);
	p[5]=32;
	assert(!zcd_decode_panel(0x10,p,6,200,&ev));
	p[0]=0; p[5]=4;
	assert(zcd_factory_map[0] == 0x223 && zcd_factory_map[3] == 0x215);
	assert(zcd_factory_map[4] == 0x216 && zcd_factory_map[7] == 0x20c);
	assert(zcd_factory_map[8] == 0x20d && zcd_factory_map[11] == 0x224);
	assert(zcd_factory_map[5] == 0 && zcd_factory_map[14] == 0);
	for (i = 0; i < ZCD_PANEL_INDEX_N; i++) {
		assert(zcd_factory_host(1, (unsigned char)i) == zcd_factory_map[i]);
		if (i >= 16 && i != 0x13 && i != 0x14)
			assert(zcd_map_role(maps, 0, 0, (unsigned char)i, zcd_factory_map[i]) == ZCD_ROLE_NONE);
	}
	assert(zcd_factory_map[0x1f] == 0x22a && zcd_factory_host(2, 4) == 0);
	assert(zcd_factory_lights(0) == 1 && zcd_factory_lights(35) == 1);
	assert(zcd_factory_lights(36) == 0 && zcd_factory_lights(45) == 0);
	assert(zcd_factory_lights(46) == 1 && zcd_factory_lights(57) == 1);
	assert(zcd_factory_lights(58) == 0 && zcd_factory_lights(63) == 0);
	assert(zcd_factory_lights(32) == 1 && zcd_factory_lights(39) == 0);
	assert(zcd_factory_lights(-1) == ZCD_LIGHT_INVALID);
	assert(zcd_factory_lights(64) == ZCD_LIGHT_INVALID);

	assert(zcd_decode_panel(0x10, p, 6, 10, &ev) && ev.edge == ZCD_EDGE_DOWN && ev.host == 0x216);
	assert(!zcd_decode_panel(0x10, p, 5, 10, &ev));
	assert(!zcd_decode_panel(0x12, p, 6, 10, &ev));
	p[0] = 2;
	assert(!zcd_decode_panel(0x10, p, 6, 10, &ev));
	p[0] = 1;
	p[5] = 3;
	assert(zcd_decode_panel(0x10, p, 6, 10, &ev) && ev.host == 0x215 && ev.type == 1);
	p[5] = 5;
	assert(!zcd_decode_panel(0x11, p, 6, 20, &ev));
	p[5] = 8;
	assert(zcd_decode_panel(0x11, p, 6, 20, &ev) && ev.host == 0x20d && ev.type == 1);
	p[0] = 0;
	p[5] = 3;
	assert(zcd_decode_panel(0x11, p, 6, 20, &ev) && ev.host == 0x215 && ev.type == 0);

	memset(&hold, 0, sizeof hold);
	p[0] = 0;
	p[5] = 4;
	assert(zcd_decode_panel(0x10, p, 6, 100, &ev));
	assert(!zcd_hold_feed(&hold, &ev, 100, &fired));
	assert(zcd_decode_panel(0x11, p, 6, 200, &ev));
	assert(zcd_hold_feed(&hold, &ev, 200, &fired) && fired.edge == ZCD_EDGE_SHORT);
	assert(zcd_decode_panel(0x10, p, 6, 300, &ev));
	assert(!zcd_hold_feed(&hold, &ev, 300, &fired));
	assert(zcd_hold_feed(&hold, NULL, 1200, &fired) && fired.edge == ZCD_EDGE_HOLD);
	assert(zcd_decode_panel(0x11, p, 6, 1300, &ev));
	assert(!zcd_hold_feed(&hold, &ev, 1300, &fired));

	memset(&hold, 0, sizeof hold);
	for (i = 0; i < 3; i++) {
		long long t = 2000 + i * 200;
		assert(zcd_decode_panel(0x10, p, 6, t, &ev));
		assert(!zcd_hold_feed(&hold, &ev, t, &fired));
		assert(zcd_decode_panel(0x11, p, 6, t + 80, &ev));
		assert(zcd_hold_feed(&hold, &ev, t + 80, &fired) && fired.edge == ZCD_EDGE_SHORT);
		shorts++;
	}
	assert(shorts == 3);

	memset(&hold, 0, sizeof hold);
	p[5] = 4;
	assert(zcd_decode_panel(0x10, p, 6, 4000, &ev));
	assert(!zcd_hold_feed(&hold, &ev, 4000, &fired));
	p[5] = 3;
	assert(zcd_decode_panel(0x10, p, 6, 4010, &ev));
	assert(!zcd_hold_feed(&hold, &ev, 4010, &fired));
	assert(hold.index == 4);
	p[5] = 4;
	assert(zcd_decode_panel(0x11, p, 6, 4100, &ev));
	assert(zcd_hold_feed(&hold, &ev, 4100, &fired) && fired.edge == ZCD_EDGE_SHORT);

	zcd_light_init(&lights);
	for (i = 0; i < 7; i++)
		assert(zcd_light_feed(&lights, 32) == ZCD_LIGHT_INVALID);
	assert(zcd_light_feed(&lights, 32) == ZCD_LIGHT_ON);
	assert(zcd_light_feed(&lights, 33) == ZCD_LIGHT_ON);
	assert(zcd_light_feed(&lights, 39) == ZCD_LIGHT_ON);
	assert(zcd_light_feed(&lights, 32) == ZCD_LIGHT_ON);
	for (i = 0; i < 7; i++)
		assert(zcd_light_feed(&lights, 39) == ZCD_LIGHT_ON);
	assert(zcd_light_feed(&lights, 39) == ZCD_LIGHT_OFF);
	assert(zcd_light_feed(&lights, 80) == ZCD_LIGHT_OFF);
	assert(!lights.available);

	/* A single OFF value used to pass the entire wizard. */
	zcd_cal_init(&cal);
	for (i=0;i<8;i++) {
		if (i==4) zcd_cal_observe(&cal,39,0);
		assert(zcd_cal_advance(&cal)==0 && !cal.ok);
	}
	assert(cal.stage==1);
	zcd_cal_init(&cal);
	cal.stage=7;
	zcd_cal_observe(&cal,39,0);
	assert(!zcd_cal_advance(&cal) && !cal.ok);
	zcd_cal_init(&cal);
	for (i = 0; i < 8; i++) {
		int stage = cal.stage;
		int adc = (stage == 1 || stage == 2) ? 32 : 39;
		int lights_now = zcd_factory_lights(adc);

		if (stage == 7) {
			zcd_cal_observe(&cal, 32, ZCD_LIGHT_ON);
			zcd_cal_observe(&cal, 39, ZCD_LIGHT_OFF);
		} else {
			zcd_cal_observe(&cal, adc, lights_now);
		}
		n = zcd_cal_advance(&cal);
		if (stage < 7)
			assert(n == 0);
		else
			assert(n == 1 && cal.ok);
	}
	zcd_cal_init(&cal);
	cal.stage = 5;
	zcd_cal_observe(&cal, 32, ZCD_LIGHT_ON);
	assert(zcd_cal_advance(&cal) == -1 && cal.knob_false);

	memset(maps, 0, sizeof maps);
	maps[0].role = ZCD_ROLE_NEXT;
	maps[0].cmd = 0x10;
	maps[0].type = 0;
	maps[0].index = 4;
	maps[0].host = 0x216;
	maps[0].linux_code = 0;
	maps[0].gpio = 0x1000;
	maps[0].adc = 39;
	maps[0].idle_adc = 39;
	maps[0].duration_ms = 120;
	maps[0].stable = 1;
	assert(zcd_map_unique(maps, 1, -1, 3, 0x215));
	assert(!zcd_map_unique(maps, 1, -1, 4, 0x216));
	assert(!zcd_map_save("panel.map", maps, 1));
	n = zcd_map_load("panel.map", maps, ZCD_PANEL_MAP_N);
	assert(n == 1 && maps[0].role == ZCD_ROLE_NEXT && maps[0].index == 4);
	assert(maps[0].gpio == 0x1000 && maps[0].duration_ms == 120);
	assert(zcd_map_role(maps, n, 0, 4, 0x216) == ZCD_ROLE_NEXT);
	assert(zcd_map_role(maps, 0, 0, 11, 0x224) == ZCD_ROLE_NONE);
	assert(zcd_map_role(maps, 0, 1, 3, 0x215) == ZCD_ROLE_PREV);
	assert(zcd_map_role(maps, 0, 2, 4, 0x216) == ZCD_ROLE_NONE);
	assert(zcd_sel_next(0, 1) == 2);
	assert(zcd_sel_next(10, 0) == 0);
	puts("PANEL_TESTS_OK");
	return 0;
}

/* Native offline regression. Compile with zcd_draw.c in a temporary directory. */
#define main radio_main
#include "zcd-highlander.c"
#undef main
#undef _DEFAULT_SOURCE
#define main touch_main
#include "../diag/zcd-touch-choice.c"
#undef main
#include <assert.h>

static void check_frame(int bits)
{
	struct zcd_canvas cv = {0};
	cv.bpp = bits;
	cv.w = 800;
	cv.h = 480;
	cv.stride = 800 * bits / 8 + 8;
	cv.mapped = 1;
	size_t len = cv.stride * cv.h;
	cv.front = calloc(1, len);
	cv.px = calloc(1, len);
	assert(cv.front && cv.px);
	zcd_fill(&cv, 0, 0, 800, 480, 0xffffff);
	assert(cv.front[0] == 0 && cv.px[0] == 255);
	zcd_present(&cv);
	assert(!memcmp(cv.front, cv.px, len));
	free(cv.front);
	free(cv.px);
}

int main(void)
{
	struct axis axis = {0,4095};
	struct cal cal = {0,1,0,800,480};
	int x,y;
	g_host = 1;
	pref_defaults();
	assert(zcd_open_mem(&g_cv) == 0);
	hw_fixture("bt");
	g_hw.bt_until = -1;
	g_page = PG_HOME;
	render();
	apply_cal(1185,1178,&axis,&axis,&cal,&x,&y);
	assert(!strcmp(hit_at(x,y),"Phone"));
	assert(!*hit_at(799-x,y));
	g_page = PG_BT;
	action("btnext",0);
	render();
	assert(!strcmp(g_bt_ask,"8A"));
	apply_cal(3325,3380,&axis,&axis,&cal,&x,&y);
	assert(!strcmp(hit_at(x,y),"btconfirm"));
	assert(!strcmp(hit_at(799-x,y),"btcancel"));
	action(hit_at(x,y),x);
	assert(!*g_bt_ask);
	action("btprev",0);
	render();
	action(hit_at(600,365),600);
	assert(!*g_bt_ask);
	struct hw old = g_hw;
	g_hw.second++;
	g_hw.bt_until++;
	assert(!visual_change(old,g_hw));
	g_hw.minute++;
	assert(visual_change(old,g_hw));
	check_frame(16);
	check_frame(32);
	zcd_close(&g_cv);
	puts("RETURN_UI_OK");
	return 0;
}

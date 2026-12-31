/* Disposable Linux host container only. No real drivers. */
#define main radio_main
#include "zcd-highlander.c"
#undef main
#include <assert.h>
int main(int argc, char **argv)
{
	int hits=0, bad=0;
	g_host=1;
	g_prefpath="./screen.prefs";
	g_volfile="./screen.volume";
	g_mappath="./screen.map";
	g_art=argc>1?argv[1]:NULL;
	assert(!zcd_open_mem(&g_cv));
	pref_defaults();
	zcd_light_init(&g_lights);
	zcd_cal_init(&g_cal);
	for (int page=PG_HOME;page<=PG_FATEST;++page) {
		g_page=(enum page)page;
		render();
		if (page==PG_HOME && g_art) assert(g_art_ok);
		for(int i=0;i<g_nhit;i++) {
			struct hit h=g_hits[i];
			int x=(h.x0+h.x1)/2,y=(h.y0+h.y1)/2;
			if (x>=800 || y>=480 || x<0 || y<0 || strcmp(hit_at(x,y),h.id)) {
				printf("MISS %s %s -> %s at %d %d\n",page_name(g_page),h.id,hit_at(x,y),x,y);
				bad++;
			}
			hits++;
		}
	}
	printf("PAGES=%d CENTERS=%d MISSES=%d\n",PG_FATEST+1,hits,bad);
	zcd_close(&g_cv);
	return bad!=0;
}

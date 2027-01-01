/* Offline ZRGB lookup. No framebuffer, SD card or radio. */
#define _DEFAULT_SOURCE
#include "zcd_draw.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static int write_zrgb(const char *path)
{
	FILE *fp = fopen(path, "wb");
	unsigned char hdr[16] = {'Z','R','G','B', 2,0, 2,0};
	unsigned char pix[12];
	int i;

	if (!fp)
		return -1;
	for (i = 0; i < 12; i++)
		pix[i] = (unsigned char)(40 + i);
	if (fwrite(hdr, 1, 16, fp) != 16 || fwrite(pix, 1, 12, fp) != 12) {
		fclose(fp);
		return -1;
	}
	return fclose(fp);
}

int main(void)
{
	struct zcd_canvas cv;
	char dir[] = "/tmp/zcd-art-XXXXXX";
	char good[128], miss[128];

	if (!mkdtemp(dir))
		return 1;
	snprintf(good, sizeof good, "%s/highlander-fallback.zrgb", dir);
	snprintf(miss, sizeof miss, "%s/missing.zrgb", dir);
	if (write_zrgb(good))
		return 1;
	if (zcd_open_mem(&cv))
		return 1;
	if (zcd_load_rgb(&cv, miss, 20, 8, 296, 360) == 0)
		return 1;
	if (!strstr(zcd_load_rgb_why(), "errno=2"))
		return 1;
	if (zcd_load_rgb(&cv, good, 20, 8, 296, 360))
		return 1;
	zcd_close(&cv);
	unlink(good);
	rmdir(dir);
	puts("ART_LOOKUP_OK");
	return 0;
}

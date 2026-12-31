/* Atomic touch publish and claim. Writers never truncate a live file.
 * Each event is written to a temporary name and renamed into the queue.
 * The consumer claims by rename, so a later publish cannot erase an unread event.
 */
#ifndef ZCD_TOUCHQ_H
#define ZCD_TOUCHQ_H

#include <dirent.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#ifndef ZCD_TOUCHQ_DIR
#define ZCD_TOUCHQ_DIR "/tmp/zcd-ui-touchq"
#endif

static unsigned zcd_touchq_seq;

static int zcd_touchq_dir(const char *dir)
{
	return mkdir(dir, 0755) == 0 || access(dir, F_OK) == 0 ? 0 : -1;
}

static void zcd_touchq_seed(const char *dir)
{
	DIR *dp;
	struct dirent *de;
	unsigned best = 0;

	if (zcd_touchq_seq)
		return;
	dp = opendir(dir);
	if (!dp)
		return;
	while ((de = readdir(dp))) {
		unsigned n;

		if (de->d_name[0] < '0' || de->d_name[0] > '9')
			continue;
		n = (unsigned)strtoul(de->d_name, NULL, 10);
		if (n > best)
			best = n;
	}
	closedir(dp);
	zcd_touchq_seq = best;
}

static void zcd_touchq_cap(const char *dir)
{
	DIR *dp = opendir(dir);
	struct dirent *de;
	char oldest[64];
	int n = 0;

	oldest[0] = 0;
	if (!dp)
		return;
	while ((de = readdir(dp))) {
		if (de->d_name[0] < '0' || de->d_name[0] > '9')
			continue;
		if (strchr(de->d_name, '.'))
			continue;
		n++;
		if (strlen(de->d_name) >= sizeof oldest)
			continue;
		if (!oldest[0] || strcmp(de->d_name, oldest) < 0) {
			memcpy(oldest, de->d_name, strlen(de->d_name) + 1);
		}
	}
	closedir(dp);
	if (n > 32 && oldest[0]) {
		char path[160];
		snprintf(path, sizeof path, "%s/%s", dir, oldest);
		unlink(path);
	}
}

static int zcd_touch_publish_at(const char *dir, const char *phase, int x, int y)
{
	char tmp[160], dst[160];
	FILE *fp;
	unsigned seq;

	if (!dir || !phase || zcd_touchq_dir(dir))
		return -1;
	zcd_touchq_seed(dir);
	seq = ++zcd_touchq_seq;
	if (!seq)
		seq = ++zcd_touchq_seq;
	snprintf(tmp, sizeof tmp, "%s/%08u.tmp", dir, seq);
	snprintf(dst, sizeof dst, "%s/%08u", dir, seq);
	fp = fopen(tmp, "w");
	if (!fp)
		return -1;
	if (fprintf(fp, "%s %d %d\n", phase, x, y) < 0 || fclose(fp)) {
		unlink(tmp);
		return -1;
	}
	if (rename(tmp, dst)) {
		unlink(tmp);
		return -1;
	}
	zcd_touchq_cap(dir);
	return 0;
}

#if !defined(ZCD_TOUCHQ_PUBLISH) || defined(ZCD_TOUCHQ_TEST)
static int zcd_touch_claim_at(const char *dir, char *phase, size_t n, int *x, int *y)
{
	DIR *dp;
	struct dirent *de;
	char best[64], src[160], claim[180], line[64];
	FILE *fp;
	int sx = 0, sy = 0;

	best[0] = 0;
	if (!dir || !phase || n < 2)
		return 0;
	dp = opendir(dir);
	if (!dp)
		return 0;
	while ((de = readdir(dp))) {
		if (de->d_name[0] < '0' || de->d_name[0] > '9')
			continue;
		if (strchr(de->d_name, '.'))
			continue;
		if (strlen(de->d_name) >= sizeof best)
			continue;
		if (!best[0] || strcmp(de->d_name, best) < 0)
			memcpy(best, de->d_name, strlen(de->d_name) + 1);
	}
	closedir(dp);
	if (!best[0])
		return 0;
	snprintf(src, sizeof src, "%s/%s", dir, best);
	snprintf(claim, sizeof claim, "%s/%s.claim", dir, best);
	if (rename(src, claim))
		return 0;
	fp = fopen(claim, "r");
	if (!fp) {
		unlink(claim);
		return 0;
	}
	if (!fgets(line, sizeof line, fp) ||
	    sscanf(line, "%15s %d %d", phase, &sx, &sy) != 3) {
		fclose(fp);
		unlink(claim);
		return 0;
	}
	fclose(fp);
	unlink(claim);
	phase[n - 1] = 0;
	if (x)
		*x = sx;
	if (y)
		*y = sy;
	return 1;
}
#endif

#if !defined(ZCD_TOUCHQ_PUBLISH) || defined(ZCD_TOUCHQ_TEST)
static int zcd_touch_claim(char *phase, size_t n, int *x, int *y)
{
	return zcd_touch_claim_at(ZCD_TOUCHQ_DIR, phase, n, x, y);
}

static void zcd_touch_drop_legacy(void)
{
	unlink("/tmp/zcd-ui-touch.live");
}
#endif

#endif

/* A later publisher include must still see this after the UI included the header. */
#if (defined(ZCD_TOUCHQ_PUBLISH) || defined(ZCD_TOUCHQ_TEST)) && !defined(ZCD_TOUCHQ_PUBLISH_FN)
#define ZCD_TOUCHQ_PUBLISH_FN
static int zcd_touch_publish(const char *phase, int x, int y)
{
	return zcd_touch_publish_at(ZCD_TOUCHQ_DIR, phase, x, y);
}
#endif

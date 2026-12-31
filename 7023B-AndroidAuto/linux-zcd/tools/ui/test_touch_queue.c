/* Host test of the real publish/claim queue. No hardware I/O. */
#define _DEFAULT_SOURCE
#define ZCD_TOUCHQ_PUBLISH
#define ZCD_TOUCHQ_TEST
#include "zcd_touchq.h"

#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static char g_dir[128];
static volatile int g_done;
static int g_claimed;
static int g_saw_up;
static int g_fail;

static void *writer(void *arg)
{
	int i;

	(void)arg;
	if (zcd_touch_publish_at(g_dir, "down", 150, 447))
		g_fail = 1;
	for (i = 0; i < 40; i++) {
		if (zcd_touch_publish_at(g_dir, "move", 150 + i * 8, 447))
			g_fail = 1;
		usleep(500);
	}
	if (zcd_touch_publish_at(g_dir, "up", 510, 447))
		g_fail = 1;
	g_done = 1;
	return NULL;
}

static void *reader(void *arg)
{
	char phase[16];
	int x, y, idle = 0;

	(void)arg;
	while (!g_done || idle < 20) {
		if (zcd_touch_claim_at(g_dir, phase, sizeof phase, &x, &y)) {
			g_claimed++;
			if (!strcmp(phase, "up") && x == 510 && y == 447)
				g_saw_up = 1;
			idle = 0;
		} else {
			usleep(400);
			if (g_done)
				idle++;
		}
	}
	return NULL;
}

int main(void)
{
	pthread_t tw, tr;
	char tmpl[] = "/tmp/zcd-touchq-test-XXXXXX";

	if (!mkdtemp(tmpl))
		return 1;
	snprintf(g_dir, sizeof g_dir, "%s", tmpl);
	if (pthread_create(&tw, NULL, writer, NULL) ||
	    pthread_create(&tr, NULL, reader, NULL))
		return 1;
	pthread_join(tw, NULL);
	pthread_join(tr, NULL);
	if (g_fail || !g_saw_up || g_claimed < 2) {
		fprintf(stderr, "TOUCH_QUEUE_FAIL claimed=%d up=%d fail=%d\n",
			g_claimed, g_saw_up, g_fail);
		return 1;
	}
	printf("TOUCH_QUEUE_OK claimed=%d\n", g_claimed);
	return 0;
}

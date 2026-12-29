/* Host only. Exercise init's splash fallback without entering diagnostic main. */
#define main diagnostic_main
#include "zcd-ram-init.c"
#undef main

int main(int argc, char **argv)
{
	int rc;

	if (argc != 5 && argc != 6)
		return 2;
	g_0103 = argc == 6;
	if (g_0103) {
		set_fail("mount test", EIO);
		return splash_stage(argv[2]);
	}
	rc = splash_draw(argv[1], argv[2], argv[3], atoi(argv[4]));
	printf("result=%d splash=%d %s\n", rc, g_splash, g_splash_line);
	return 0;
}

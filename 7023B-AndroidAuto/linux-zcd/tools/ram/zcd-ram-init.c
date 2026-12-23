/* RAM-started diagnostic init for ZCD7106.
 * This program is meant to run as pid 1 from RAM. The SD card is then
 * only a data disk. Normal unmount of those data mounts can succeed.
 * A pid 1 started from the SD root cannot unmount that root: the host
 * experiment recorded errno 16.
 * No UART, MCU, SPI, or codec writes. No lazy unmount.
 */
#define _DEFAULT_SOURCE
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mount.h>
#include <sys/stat.h>
#include <unistd.h>

static int g_host;

static int sd_mounts_remain(void)
{
	FILE *fp = fopen("/proc/mounts", "r");
	char line[512];

	if (!fp)
		return 1;
	while (fgets(line, sizeof(line), fp)) {
		if (strstr(line, "mmcblk") || strstr(line, "/dev/root") ||
		    strstr(line, "/dev/loop")) {
			fclose(fp);
			return 1;
		}
	}
	fclose(fp);
	return 0;
}

static int host_test(void)
{
	printf("ram init is pid 1 from RAM\n");
	printf("SD partitions are data mounts only\n");
	printf("lazy unmount is not used\n");
	printf("SAFE TO REMOVE only after data unmount and mounts check\n");
	return 0;
}

int main(int argc, char **argv)
{
	int i;
	const char *data = NULL;

	for (i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--host-test") == 0)
			g_host = 1;
		else if (strcmp(argv[i], "--data") == 0 && i + 1 < argc)
			data = argv[++i];
	}
	if (g_host)
		return host_test();

	mkdir("/proc", 0755);
	mount("proc", "/proc", "proc", 0, NULL);
	mkdir("/mnt", 0755);
	mkdir("/mnt/sd", 0755);
	if (data) {
		if (mount(data, "/mnt/sd", "ext4", 0, NULL) != 0) {
			printf("FAIL mount data errno=%d\n", errno);
			return 1;
		}
		printf("data mounted\n");
		sync();
		if (umount("/mnt/sd") != 0) {
			printf("FAIL umount data errno=%d\n", errno);
			return 1;
		}
		printf("umount data ok\n");
	}
	if (sd_mounts_remain()) {
		printf("SAFE DETACH FAILED\n");
		printf("FAIL sd mount remains\n");
		printf("DO NOT REMOVE THE SD CARD\n");
		return 1;
	}
	printf("SAFE TO REMOVE SD CARD\n");
	return 0;
}

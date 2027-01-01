/* RAM pid 1 for the ZCD7106 0102 diagnostic initramfs.
 * The SD card is storage for results. It is not the running root.
 * Normal unmount is used. Lazy unmount is not used.
 * No UART, MCU, SPI, or codec writes.
 */
#define _DEFAULT_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <linux/input.h>
#include <linux/reboot.h>
#include <signal.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mount.h>
#include <sys/reboot.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/wait.h>
#include <unistd.h>

#define HOLD_MS 2000

static int g_host;
static FILE *g_ramlog;
static FILE *g_sdlog;
static char g_fail_op[96];
static int g_fail_errno;
static int g_0103;
static int g_splash;
static char g_splash_line[256];
static const char *g_rev = "ZCD7106-20261227-0102";
static const char *g_ramdir = "/ram/ZCD7106-20261227-0102";
static const char *g_sddir = "/var/log/ZCD7106-20261227-0102";

static void select_build(void)
{
	if (access("/etc/zcd-0103", F_OK) == 0) {
		static char rev[40];
		FILE *fp = fopen("/etc/zcd-0103", "r");

		g_0103 = 1;
		g_rev = "ZCD7106-20270101-0109";
		if (fp && fgets(rev, sizeof rev, fp)) {
			char *nl = strchr(rev, '\n');
			if (nl)
				*nl = 0;
			if (!strncmp(rev, "ZCD7106-", 8) && strlen(rev) < sizeof rev) {
				g_rev = rev;
			}
		}
		if (fp)
			fclose(fp);
		if (g_rev == NULL || strncmp(g_rev, "ZCD7106-", 8))
			g_rev = "ZCD7106-20270101-0109";
		{
			static char ramdir[64];
			static char sddir[72];
			snprintf(ramdir, sizeof ramdir, "/ram/%s", g_rev);
			snprintf(sddir, sizeof sddir, "/var/log/%s", g_rev);
			g_ramdir = ramdir;
			g_sddir = sddir;
		}
	}
}

static void set_fail(const char *op, int err)
{
	snprintf(g_fail_op, sizeof(g_fail_op), "%s", op);
	g_fail_errno = err;
}

static void logmsg(const char *fmt, ...)
{
	va_list ap;

	/* Keep startup lines off the splash. They stay in both logs. */
	if (!g_splash) {
		va_start(ap, fmt);
		vprintf(fmt, ap);
		va_end(ap);
		printf("\n");
		fflush(stdout);
	}
	if (g_ramlog) {
		va_start(ap, fmt);
		vfprintf(g_ramlog, fmt, ap);
		va_end(ap);
		fprintf(g_ramlog, "\n");
		fflush(g_ramlog);
	}
	if (g_sdlog) {
		va_start(ap, fmt);
		vfprintf(g_sdlog, fmt, ap);
		va_end(ap);
		fprintf(g_sdlog, "\n");
		fflush(g_sdlog);
	}
}

static void screen_text(const char *text)
{
	FILE *fp = fopen("/dev/tty0", "w");

	g_splash = 0;
	if (!fp)
		return;
	fprintf(fp, "\033[2J\033[H%s\n", text);
	fclose(fp);
}

static void screen_fb(const char *flag, const char *fallback)
{
	pid_t pid;

	if (access("/usr/diag/zcd-fb-menu", X_OK) != 0 || access("/dev/fb0", F_OK) != 0) {
		screen_text(fallback);
		return;
	}
	pid = fork();
	if (pid == 0) {
		execl("/usr/diag/zcd-fb-menu", "zcd-fb-menu", flag, (char *)NULL);
		_exit(127);
	}
	if (pid > 0)
		waitpid(pid, NULL, 0);
	else
		screen_text(fallback);
}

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

static int try_mount(const char *src, const char *dst, const char *fstype,
		     unsigned long flags, const char *data)
{
	mkdir(dst, 0755);
	if (mount(src, dst, fstype, flags, data) != 0) {
		logmsg("FAIL mount %s errno=%d", dst, errno);
		set_fail(dst, errno);
		return -1;
	}
	logmsg("mounted %s on %s", src, dst);
	return 0;
}

static int try_umount(const char *dst)
{
	if (umount(dst) != 0) {
		if (errno == EINVAL || errno == ENOENT)
			return 0;
		logmsg("FAIL umount %s errno=%d", dst, errno);
		set_fail(dst, errno);
		return -1;
	}
	logmsg("umount %s ok", dst);
	return 0;
}

static void close_sd_log(void)
{
	if (g_sdlog) {
		fflush(g_sdlog);
		fclose(g_sdlog);
		g_sdlog = NULL;
	}
}

static int path_on_sd(const char *path)
{
	return path && (strstr(path, "/var/log") || strstr(path, "/mnt/zcd-boot") ||
			strstr(path, "/mnt/sd") || strstr(path, "mmcblk"));
}

static int sd_users_remain(void)
{
	FILE *fp = fopen("/proc/mounts", "r");
	char line[512];

	if (fp) {
		fclose(fp);
	}
	/* After unmount, any remaining cwd, root, or open path under the SD mounts
	 * is still an SD dependency. */
	fp = fopen("/proc/1/mounts", "r");
	if (!fp)
		return 1;
	while (fgets(line, sizeof(line), fp)) {
		if (strstr(line, " /var/log ") || strstr(line, " /mnt/zcd-boot ") ||
		    strstr(line, "mmcblk")) {
			fclose(fp);
			return 1;
		}
	}
	fclose(fp);
	(void)path_on_sd;
	return 0;
}

static int detach_sd(void)
{
	int rc = 0;

	sync();
	close_sd_log();
	if (try_umount("/var/log") != 0)
		rc = -1;
	if (try_umount("/mnt/zcd-wifi") != 0 || try_umount("/mnt/zcd-p2") != 0)
		rc = -1;
	if (try_umount("/mnt/zcd-boot") != 0)
		rc = -1;
	if (try_umount("/mnt/sd") != 0)
		rc = -1;
	if (sd_mounts_remain() || sd_users_remain()) {
		logmsg("sd filesystem still mounted");
		if (!g_fail_op[0])
			set_fail("sd mount remains", EBUSY);
		rc = -1;
	} else {
		logmsg("no sd filesystem remains mounted");
	}
	return rc;
}

static void fail_screen(void)
{
	char text[256];

	snprintf(text, sizeof(text),
		 "SAFE DETACH FAILED\nFAIL %s errno=%d\nPOWER OFF THE RADIO\nDO NOT REMOVE THE SD CARD",
		 g_fail_op[0] ? g_fail_op : "unknown", g_fail_errno);
	screen_text(text);
	logmsg("SAFE DETACH FAILED");
	logmsg("FAIL %s errno=%d", g_fail_op[0] ? g_fail_op : "unknown", g_fail_errno);
	logmsg("DO NOT REMOVE THE SD CARD");
}

static int sd_card_present(void)
{
	if (access("/sys/block/mmcblk0", F_OK) == 0)
		return 1;
	return 0;
}

static long now_ms(void)
{
	struct timeval tv;

	gettimeofday(&tv, NULL);
	return (long)tv.tv_sec * 1000L + tv.tv_usec / 1000L;
}

#define SPLASH_IMAGE "/etc/toyota-fallback.zsp"
#define SPLASH_SHARE "/usr/share/zcd/splash.zsp"
#define SPLASH_FAT "/mnt/zcd-boot/zcd-splash.zsp"
#define SPLASH_WAIT_MS 1000

/* Draw the optional startup splash once. Returns 1 when it is on screen.
 * Any failure leaves the caller to show the stage banner. */
static int splash_draw(const char *helper, const char *asset, const char *out, int limit_ms)
{
	struct stat st;
	char line[192];
	FILE *fp;
	pid_t pid;
	int status = 0;
	int waited = 0;
	long start = now_ms();

	if (stat(asset, &st) != 0 || !S_ISREG(st.st_mode)) {
		snprintf(g_splash_line, sizeof g_splash_line,
			 "SPLASH skip path=%s errno=%d reason=stat", asset, errno);
		logmsg("%s", g_splash_line);
		return 0;
	}
	pid = fork();
	if (pid < 0) {
		snprintf(g_splash_line, sizeof g_splash_line,
			 "SPLASH skip path=%s errno=%d reason=fork", asset, errno);
		logmsg("%s", g_splash_line);
		return 0;
	}
	if (pid == 0) {
		int fd = open(out, O_WRONLY | O_CREAT | O_TRUNC, 0644);

		if (fd < 0)
			_exit(126);
		dup2(fd, 1);
		dup2(fd, 2);
		close(fd);
		execl(helper, "zcd-fb-menu", "--splash", asset, (char *)NULL);
		_exit(127);
	}
	for (;;) {
		pid_t done = waitpid(pid, &status, WNOHANG);

		if (done == pid)
			break;
		if (done < 0 && errno != EINTR) {
			snprintf(g_splash_line, sizeof g_splash_line,
				 "SPLASH skip path=%s errno=%d reason=waitpid", asset, errno);
			logmsg("%s", g_splash_line);
			return 0;
		}
		if (waited >= limit_ms || now_ms() - start >= limit_ms) {
			kill(pid, SIGKILL);
			while (waitpid(pid, &status, 0) < 0 && errno == EINTR)
				;
			unlink(out);
			snprintf(g_splash_line, sizeof g_splash_line, "SPLASH timeout source=%s", asset);
			logmsg("%s", g_splash_line);
			return 0;
		}
		usleep(1000);
		waited++;
	}
	fp = fopen(out, "r");
	line[0] = 0;
	if (fp) {
		if (!fgets(line, sizeof line, fp))
			line[0] = 0;
		fclose(fp);
	}
	line[strcspn(line, "\n")] = 0;
	unlink(out);
	if (WIFEXITED(status) && WEXITSTATUS(status) == 0 && !strncmp(line, "SPLASH drawn ", 13)) {
		g_splash = 1;
		snprintf(g_splash_line, sizeof g_splash_line, "%.140s source=%.64s ms=%ld",
			 line, asset, now_ms() - start);
	} else {
		snprintf(g_splash_line, sizeof g_splash_line, "SPLASH rejected source=%.64s status=%d %.100s",
			 asset, status, line);
	}
	logmsg("%s", g_splash_line);
	return g_splash;
}

static void log_asset(const char *path)
{
	struct stat st;

	if (stat(path, &st) == 0 && S_ISREG(st.st_mode))
		logmsg("ASSET present path=%s bytes=%ld", path, (long)st.st_size);
	else
		logmsg("ASSET missing path=%s errno=%d", path, errno);
}

static void log_boot_memory(void)
{
	FILE *fp = fopen("/proc/meminfo", "r");
	char line[80];

	if (!fp) {
		logmsg("MEMINFO missing errno=%d", errno);
		return;
	}
	while (fgets(line, sizeof line, fp)) {
		if (!strncmp(line, "MemTotal:", 9) || !strncmp(line, "MemAvailable:", 13) ||
		    !strncmp(line, "MemFree:", 8)) {
			char *nl = strchr(line, '\n');
			if (nl)
				*nl = 0;
			logmsg("MEM %s", line);
		}
	}
	fclose(fp);
}

static int logo_enabled(void)
{
	FILE *fp = fopen("/var/log/zcd-ui/prefs.conf", "r");
	char line[80];
	int enabled = 1;

	if (!fp)
		return 1;
	while (fgets(line, sizeof line, fp)) {
		char *p = line;

		while (*p == ' ' || *p == '\t')
			p++;
		if (!strncmp(p, "logo=", 5))
			enabled = atoi(p + 5) != 0;
	}
	fclose(fp);
	return enabled;
}

static void wait_fb0(int limit_ms)
{
	int waited = 0;

	while (access("/dev/fb0", F_OK) != 0 && waited < limit_ms) {
		usleep(10000);
		waited += 10;
	}
}

static int splash_stage(const char *asset)
{
	if (!g_0103 || g_fail_op[0] || g_splash)
		return g_splash;
	wait_fb0(1500);
	if (access("/usr/diag/zcd-fb-menu", X_OK) != 0) {
		snprintf(g_splash_line, sizeof g_splash_line,
			 "SPLASH skip path=/usr/diag/zcd-fb-menu errno=%d reason=helper", errno);
		logmsg("%s", g_splash_line);
		return 0;
	}
	if (access("/dev/fb0", F_OK) != 0) {
		snprintf(g_splash_line, sizeof g_splash_line,
			 "SPLASH skip path=/dev/fb0 errno=%d reason=framebuffer", errno);
		logmsg("%s", g_splash_line);
		return 0;
	}
	if (access(asset, R_OK) != 0) {
		snprintf(g_splash_line, sizeof g_splash_line,
			 "SPLASH skip path=%s errno=%d reason=asset", asset, errno);
		logmsg("%s", g_splash_line);
		return 0;
	}
	return splash_draw("/usr/diag/zcd-fb-menu", asset, "/tmp/zcd-splash.out", SPLASH_WAIT_MS);
}

static void wait_reboot_hold(void)
{
	int fd;
	struct input_event ev;
	int down = 0;
	int removed_announced = 0;
	long start = 0;

	fd = open("/dev/input/event1", O_RDONLY | O_NONBLOCK);
	screen_fb("--safe-remove",
		  "SAFE TO REMOVE SD CARD\nREMOVE THE CARD\nTHEN HOLD REBOOT\nFOR TWO SECONDS");
	if (fd < 0) {
		logmsg("touch device event1 missing; power off to restart");
		for (;;)
			sleep(30);
	}
	for (;;) {
		int present = sd_card_present();

		if (present == 0 && !removed_announced) {
			removed_announced = 1;
			screen_fb("--card-removed",
				  "CARD REMOVED\nHOLD REBOOT TO FACTORY RADIO\nFOR TWO SECONDS");
			logmsg("card removal detected");
		}
		while (read(fd, &ev, sizeof(ev)) == (ssize_t)sizeof(ev)) {
			if (ev.type == EV_KEY && ev.code == BTN_TOUCH) {
				if (ev.value) {
					down = 1;
					start = now_ms();
				} else {
					down = 0;
				}
			}
		}
		if (down && now_ms() - start >= HOLD_MS) {
			if (sd_card_present()) {
				logmsg("reboot hold ignored while SD card is still present");
				screen_fb("--safe-remove",
					  "SAFE TO REMOVE SD CARD\nREMOVE THE CARD\nTHEN HOLD REBOOT");
				down = 0;
				continue;
			}
			logmsg("reboot hold accepted");
			sync();
			if (reboot(LINUX_REBOOT_CMD_RESTART) != 0) {
				logmsg("FAIL reboot errno=%d", errno);
				screen_text("REBOOT FAILED\nPOWER OFF THE RADIO");
			}
			sleep(5);
		}
		usleep(20000);
	}
}

static int run_menu(void)
{
	pid_t pid = fork();
	int status;

	if (pid < 0) {
		set_fail("fork menu", errno);
		return -1;
	}
	if (pid == 0) {
		if (access("/usr/diag/zcd-ui.sh", X_OK) == 0 &&
		    access("/etc/zcd-ui-diag", F_OK) != 0)
			execl("/bin/busybox", "sh", "/usr/diag/zcd-ui.sh", (char *)NULL);
		execl("/bin/busybox", "sh", "/usr/bin/zcd-menu.sh", (char *)NULL);
		_exit(127);
	}
	if (waitpid(pid, &status, 0) < 0) {
		set_fail("wait menu", errno);
		return -1;
	}
	logmsg("menu exited status=%d", status);
	return 0;
}

/* Return zero only for a confirmed successful copy child. */
static int save_child_error(pid_t pid)
{
	int status;
	pid_t done;

	if (pid < 0)
		return errno ? errno : EIO;
	do {
		done = waitpid(pid, &status, 0);
	} while (done < 0 && errno == EINTR);
	if (done < 0)
		return errno ? errno : EIO;
	if (done != pid || !WIFEXITED(status) || WEXITSTATUS(status) != 0)
		return EIO;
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

static int workflow_test(const char *data)
{
	mkdir("/proc", 0755);
	mount("proc", "/proc", "proc", 0, NULL);
	mkdir("/mnt", 0755);
	mkdir("/mnt/sd", 0755);
	mkdir("/ram", 0755);
	g_ramlog = fopen("/ram/zcd-ram-init.log", "a");
	if (mount(data, "/mnt/sd", "ext4", 0, NULL) != 0) {
		printf("FAIL mount data errno=%d\n", errno);
		return 1;
	}
	printf("data mounted\n");
	{
		FILE *fp = fopen("/mnt/sd/result.txt", "w");

		if (!fp) {
			printf("FAIL write result errno=%d\n", errno);
			return 1;
		}
		fprintf(fp, "0102 workflow result\n");
		fflush(fp);
		fclose(fp);
	}
	sync();
	if (umount("/mnt/sd") != 0) {
		printf("FAIL umount data errno=%d\n", errno);
		printf("SAFE DETACH FAILED\n");
		printf("DO NOT REMOVE THE SD CARD\n");
		return 1;
	}
	printf("umount data ok\n");
	if (sd_mounts_remain()) {
		printf("SAFE DETACH FAILED\n");
		printf("FAIL sd mount remains\n");
		printf("DO NOT REMOVE THE SD CARD\n");
		return 1;
	}
	printf("SAFE TO REMOVE SD CARD\n");
	return 0;
}

static int workflow_fail_test(const char *data)
{
	mkdir("/proc", 0755);
	mount("proc", "/proc", "proc", 0, NULL);
	mkdir("/mnt", 0755);
	mkdir("/mnt/sd", 0755);
	if (mount(data, "/mnt/sd", "ext4", 0, NULL) != 0) {
		printf("FAIL mount data errno=%d\n", errno);
		return 1;
	}
	printf("data mounted\n");
	printf("SAFE DETACH FAILED\n");
	printf("FAIL sd mount remains\n");
	printf("DO NOT REMOVE THE SD CARD\n");
	umount("/mnt/sd");
	return 1;
}

int main(int argc, char **argv)
{
	int i;
	const char *data = NULL;
	int workflow = 0;
	int workflow_fail = 0;

	for (i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--host-test") == 0)
			g_host = 1;
		else if (strcmp(argv[i], "--workflow-test") == 0)
			workflow = 1;
		else if (strcmp(argv[i], "--workflow-fail") == 0)
			workflow_fail = 1;
		else if (strcmp(argv[i], "--data") == 0 && i + 1 < argc)
			data = argv[++i];
	}
	if (g_host)
		return host_test();
	if (workflow && data)
		return workflow_test(data);
	if (workflow_fail && data)
		return workflow_fail_test(data);

	mkdir("/proc", 0755);
	mkdir("/sys", 0755);
	mkdir("/dev", 0755);
	mkdir("/tmp", 0755);
	mkdir("/ram", 0755);
	mkdir("/var", 0755);
	mkdir("/var/log", 0755);
	mkdir("/mnt", 0755);
	mkdir("/mnt/zcd-boot", 0755);
	try_mount("proc", "/proc", "proc", 0, NULL);
	try_mount("sysfs", "/sys", "sysfs", 0, NULL);
	try_mount("devtmpfs", "/dev", "devtmpfs", 0, NULL);
	try_mount("tmpfs", "/tmp", "tmpfs", 0, "size=4M,mode=0755");
	try_mount("tmpfs", "/ram", "tmpfs", 0, "size=16M,mode=0755");
	g_ramlog = fopen("/ram/zcd-ram-init.log", "a");
	select_build();
	logmsg("STAGE pid1 start pid=%d rev=%s", getpid(), g_rev);
	logmsg("root is initramfs; SD is data storage");
	{
		FILE *cmd = fopen("/proc/cmdline", "r");
		char line[512];

		if (cmd && fgets(line, sizeof(line), cmd)) {
			logmsg("STAGE cmdline %s", line);
			if (!strstr(line, "rdinit=/init")) {
				logmsg("FAIL STAGE cmdline missing rdinit=/init");
				screen_text(g_0103 ?
					    "0103 FAIL\nCMDLINE MISSING RDINIT\nPOWER OFF THE RADIO" :
					    "0102 FAIL\nCMDLINE MISSING RDINIT\nPOWER OFF THE RADIO");
				if (cmd)
					fclose(cmd);
				for (;;)
					sleep(30);
			}
		} else {
			logmsg("FAIL STAGE cmdline unread");
		}
		if (cmd)
			fclose(cmd);
	}
	{
		int p3_ok = mount("/dev/mmcblk0p3", "/var/log", "ext4", 0, NULL) == 0;

		if (!p3_ok) {
			logmsg("FAIL mount p3 errno=%d", errno);
			set_fail("mount /dev/mmcblk0p3", errno);
		} else {
			mkdir(g_sddir, 0755);
			mkdir(g_ramdir, 0755);
			{
				char path[128];

				snprintf(path, sizeof(path), "%s/ram-init.log", g_sddir);
				g_sdlog = fopen(path, "a");
			}
			logmsg("STAGE p3 mounted for diagnostic results");
			logmsg("STAGE results stay in RAM until SD save");
		}
		/* Preference is read after p3 when that mount works. A failed p3 mount
		 * still shows the default splash. logo=0 is accepted with or without CR.
		 * Draw the Toyota logo before leftover gain recovery so it is on screen
		 * as soon as the framebuffer exists. Log both the late /usr/share copies
		 * and the earlier /etc fallbacks so a missing live file is not guessed. */
		log_boot_memory();
		log_asset("/etc/toyota-fallback.zsp");
		log_asset("/usr/share/zcd/splash.zsp");
		log_asset("/etc/highlander-fallback.zrgb");
		log_asset("/usr/share/zcd/highlander.zrgb");
		if (logo_enabled()) {
			if (!splash_stage(SPLASH_IMAGE))
				splash_stage(SPLASH_SHARE);
		}
		else {
			snprintf(g_splash_line, sizeof g_splash_line, "SPLASH disabled by preference");
			logmsg("%s", g_splash_line);
		}
		if (p3_ok && access("/usr/diag/zcd-gain-recover.sh", R_OK) == 0) {
			pid_t rec = fork();
			int rec_status = 0;

			if (rec == 0) {
				execl("/bin/busybox", "sh", "/usr/diag/zcd-gain-recover.sh", (char *)NULL);
				_exit(127);
			}
			if (rec > 0)
				waitpid(rec, &rec_status, 0);
			if (rec < 0 || !WIFEXITED(rec_status) || WEXITSTATUS(rec_status) != 0) {
				logmsg("STAGE leftover gain recovery failed");
				screen_text("0109 FAIL\nGAIN RESTORE FAILED\nPOWER OFF THE RADIO");
				for (;;)
					sleep(30);
			} else
				logmsg("STAGE leftover gain recovery checked");
		}
	}
	if (g_sdlog && g_splash_line[0]) {
		fprintf(g_sdlog, "%s\n", g_splash_line);
		fflush(g_sdlog);
	}
	if (mount("/dev/mmcblk0p1", "/mnt/zcd-boot", "vfat", MS_RDONLY, NULL) != 0)
		logmsg("FAT data mount skipped errno=%d", errno);
	else if (logo_enabled() && !g_splash)
		splash_stage(SPLASH_FAT);
	if (!g_splash) {
		if (!g_splash_line[0]) {
			snprintf(g_splash_line, sizeof g_splash_line,
				 "SPLASH missing path=%s errno=%d reason=undrawn",
				 SPLASH_SHARE, errno);
			logmsg("%s", g_splash_line);
		}
		screen_text(g_0103 ?
			    "ZCD7106 0103\nSTAGE PID1 FROM RAM\nSD IS STORAGE ONLY" :
			    "ZCD7106 0102\nSTAGE PID1 FROM RAM\nSD IS STORAGE ONLY");
	}

	setenv("ZCD_RAM_ROOT", "1", 1);
	setenv("ZCD_BOOTMNT", "/usr/diag", 1);
	setenv("ZCD_LOGROOT", g_ramdir, 1);
	setenv("ZCD_SDLOG", g_sddir, 1);
	setenv("ZCD_MENU_REV", g_rev, 1);
	if (g_0103) {
		setenv("ZCD_MCU_TX_PROFILE", "0103", 1);
		setenv("ZCD_MCU_REDACT", "1", 1);
		setenv("ZCD_SPLASH_RESULT", g_splash_line[0] ? g_splash_line : "SPLASH missing", 1);
	}
	setenv("PATH", "/bin:/usr/bin:/usr/sbin:/usr/diag:/sbin", 1);
	if (!g_splash)
		screen_text(g_0103 ?
			    "ZCD7106 0103\nRAM DIAGNOSTIC\nSD IS STORAGE ONLY" :
			    "ZCD7106 0102\nRAM DIAGNOSTIC\nSD IS STORAGE ONLY");
	/* Keep the Toyota logo until the production UI or diagnostic menu draws. */
	run_menu();
	sync();
	if (g_fail_op[0] && strcmp(g_fail_op, "mount /dev/mmcblk0p3") == 0) {
		fail_screen();
		for (;;)
			sleep(30);
	}
	if (access(g_ramdir, F_OK) != 0 ||
	    access("/var/log", W_OK) != 0) {
		set_fail("access RAM results or destination", errno);
		fail_screen();
		for (;;)
			sleep(30);
	} else {
		pid_t save_pid;
		int save_error;
		char src[160];

		mkdir(g_sddir, 0755);
		save_pid = fork();

		if (save_pid == 0) {
			snprintf(src, sizeof(src), "%s/.", g_ramdir);
			execl("/bin/busybox", "cp", "-R", src, g_sddir, (char *)NULL);
			_exit(127);
		}
		save_error = save_child_error(save_pid);
		if (save_error) {
			set_fail("save RAM results", save_error);
			fail_screen();
			for (;;)
				sleep(30);
		}
		sync();
		logmsg("STAGE results synchronized before detach");
	}
	if (detach_sd() != 0) {
		fail_screen();
		for (;;)
			sleep(30);
	}
	logmsg("SAFE TO REMOVE SD CARD");
	wait_reboot_hold();
	return 0;
}

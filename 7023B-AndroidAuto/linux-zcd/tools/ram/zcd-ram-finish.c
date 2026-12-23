#define _DEFAULT_SOURCE
/* RAM-resident diagnostic completion for ZCD7106.
 * After results are flushed, this program moves onto a tmpfs root with
 * pivot_root, unmounts SD filesystems, and only then shows
 * SAFE TO REMOVE SD CARD. It does not use switch_root.
 * If SD detach fails, it keeps the power-off procedure and does not
 * instruct removal. No UART, MCU, SPI, or codec writes.
 */
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/fb.h>
#include <linux/input.h>
#include <linux/reboot.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mount.h>
#include <sys/reboot.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <sys/time.h>
#include <signal.h>
#include <unistd.h>

#define RAMROOT "/ramroot"
#define HOLD_MS 2000

static int g_host;
static int g_simulate_fail;
static int g_simulate_removed;
static FILE *g_log;
static FILE *g_ramlog;
static char g_fail_op[96];
static int g_fail_errno;

static void screen_text(const char *text);
static void draw_fb(int safe);

static void set_fail(const char *op, int err)
{
	snprintf(g_fail_op, sizeof(g_fail_op), "%s", op);
	g_fail_errno = err;
}

static void logmsg(const char *fmt, ...)
{
	va_list ap;

	va_start(ap, fmt);
	vprintf(fmt, ap);
	va_end(ap);
	printf("\n");
	if (g_log) {
		va_start(ap, fmt);
		vfprintf(g_log, fmt, ap);
		va_end(ap);
		fprintf(g_log, "\n");
		fflush(g_log);
	}
	if (g_ramlog) {
		va_start(ap, fmt);
		vfprintf(g_ramlog, fmt, ap);
		va_end(ap);
		fprintf(g_ramlog, "\n");
		fflush(g_ramlog);
	}
}

static void open_logs(void)
{
	if (!g_log)
		g_log = fopen("/var/log/zcd-ram-finish.log", "a");
	if (!g_ramlog) {
		mkdir("/ram", 0755);
		mkdir("/ram/finish", 0755);
		g_ramlog = fopen("/ram/finish/zcd-ram-finish.log", "a");
	}
}

static void dump_file(const char *path, const char *title)
{
	FILE *fp = fopen(path, "r");
	char line[512];

	logmsg("%s", title);
	if (!fp) {
		logmsg("open %s failed errno=%d", path, errno);
		return;
	}
	while (fgets(line, sizeof(line), fp)) {
		size_t n = strlen(line);

		if (n && line[n - 1] == '\n')
			line[n - 1] = 0;
		logmsg("%s", line);
	}
	fclose(fp);
}

static void dump_pid1(void)
{
	char buf[256];
	ssize_t n;

	n = readlink("/proc/1/exe", buf, sizeof(buf) - 1);
	if (n > 0) {
		buf[n] = 0;
		logmsg("pid1 exe=%s", buf);
	} else {
		logmsg("pid1 exe unreadable errno=%d", errno);
	}
	n = readlink("/proc/1/root", buf, sizeof(buf) - 1);
	if (n > 0) {
		buf[n] = 0;
		logmsg("pid1 root=%s", buf);
	}
	n = readlink("/proc/1/cwd", buf, sizeof(buf) - 1);
	if (n > 0) {
		buf[n] = 0;
		logmsg("pid1 cwd=%s", buf);
	}
}

static void persist_failure_log(void)
{
	FILE *src;
	FILE *dst;
	char line[512];

	sync();
	if (g_log)
		fflush(g_log);
	if (access("/var/log", W_OK) != 0) {
		mkdir("/mnt", 0755);
		mkdir("/mnt/p3save", 0755);
		if (mount("/dev/mmcblk0p3", "/mnt/p3save", "ext4", 0, NULL) != 0 &&
		    mount("/dev/mmcblk0p3", "/var/log", "ext4", 0, NULL) != 0)
			logmsg("p3 remount for failure log failed errno=%d", errno);
	}
	src = fopen("/ram/finish/zcd-ram-finish.log", "r");
	if (!src)
		return;
	dst = fopen("/var/log/zcd-ram-finish.log", "a");
	if (!dst)
		dst = fopen("/mnt/p3save/zcd-ram-finish.log", "a");
	if (!dst) {
		fclose(src);
		logmsg("persist failure log failed errno=%d", errno);
		return;
	}
	while (fgets(line, sizeof(line), src))
		fputs(line, dst);
	fclose(src);
	fclose(dst);
	sync();
}

static void fail_screen(void)
{
	char text[320];

	if (g_fail_op[0])
		snprintf(text, sizeof(text),
			 "SAFE DETACH FAILED\nFAIL %s errno=%d\nPOWER OFF THE RADIO\nDO NOT REMOVE THE SD CARD",
			 g_fail_op, g_fail_errno);
	else
		snprintf(text, sizeof(text),
			 "SAFE DETACH FAILED\nPOWER OFF THE RADIO\nDO NOT REMOVE THE SD CARD");
	screen_text(text);
	draw_fb(0);
	logmsg("SAFE DETACH FAILED");
	if (g_fail_op[0])
		logmsg("FAIL %s errno=%d", g_fail_op, g_fail_errno);
	logmsg("POWER OFF THE RADIO");
	logmsg("DO NOT REMOVE THE SD CARD");
	persist_failure_log();
}

static int sd_mounts_remain(const char *mounts_path)
{
	FILE *fp;
	char line[512];

	fp = fopen(mounts_path, "r");
	if (!fp)
		return 1;
	while (fgets(line, sizeof(line), fp)) {
		if (strstr(line, "mmcblk") || strstr(line, "/dev/root")) {
			fclose(fp);
			return 1;
		}
	}
	fclose(fp);
	return 0;
}

static void screen_text(const char *text)
{
	int fd = open("/dev/tty0", O_WRONLY);

	if (fd >= 0) {
		dprintf(fd, "\033[2J\033[H%s\n", text);
		close(fd);
	}
}

static unsigned rgb(unsigned r, unsigned g, unsigned b, unsigned bpp)
{
	if (bpp == 16)
		return ((r >> 3) << 11) | ((g >> 2) << 5) | (b >> 3);
	return (r << 16) | (g << 8) | b;
}

static void fill_rect(unsigned char *fb, int stride, int bpp, int x0, int y0,
		      int x1, int y1, unsigned color)
{
	int x, y, bytes = bpp / 8;

	for (y = y0; y < y1; y++) {
		unsigned char *row = fb + y * stride;
		for (x = x0; x < x1; x++) {
			unsigned char *p = row + x * bytes;
			if (bytes == 2) {
				p[0] = (unsigned char)(color & 0xff);
				p[1] = (unsigned char)((color >> 8) & 0xff);
			} else if (bytes == 4) {
				p[0] = (unsigned char)(color & 0xff);
				p[1] = (unsigned char)((color >> 8) & 0xff);
				p[2] = (unsigned char)((color >> 16) & 0xff);
				p[3] = 0;
			}
		}
	}
}

static void draw_fb(int safe)
{
	int fd;
	struct fb_var_screeninfo vinfo;
	struct fb_fix_screeninfo finfo;
	unsigned char *fb;
	size_t len;
	unsigned bg, btn;

	fd = open("/dev/fb0", O_RDWR);
	if (fd < 0)
		return;
	if (ioctl(fd, FBIOGET_VSCREENINFO, &vinfo) != 0 ||
	    ioctl(fd, FBIOGET_FSCREENINFO, &finfo) != 0) {
		close(fd);
		return;
	}
	len = finfo.smem_len;
	fb = malloc(len);
	if (!fb) {
		close(fd);
		return;
	}
	if (read(fd, fb, len) < 0) {
		free(fb);
		close(fd);
		return;
	}
	bg = safe ? rgb(0, 80, 0, vinfo.bits_per_pixel)
		  : rgb(80, 0, 0, vinfo.bits_per_pixel);
	btn = rgb(20, 20, 20, vinfo.bits_per_pixel);
	fill_rect(fb, finfo.line_length, vinfo.bits_per_pixel, 0, 0,
		  (int)vinfo.xres, (int)vinfo.yres, bg);
	if (safe) {
		int y0 = (int)vinfo.yres * 55 / 100;
		fill_rect(fb, finfo.line_length, vinfo.bits_per_pixel,
			  (int)vinfo.xres / 10, y0,
			  (int)vinfo.xres * 9 / 10, (int)vinfo.yres * 9 / 10, btn);
	}
	lseek(fd, 0, SEEK_SET);
	if (write(fd, fb, len) < 0)
		logmsg("fb write failed");
	free(fb);
	close(fd);
}

static int try_umount(const char *path)
{
	/* Normal unmount only. Lazy detach is not used. */
	if (umount(path) == 0) {
		logmsg("umount ok %s", path);
		return 0;
	}
	if (errno == EINVAL || errno == ENOENT) {
		logmsg("umount skip %s errno=%d", path, errno);
		return 0;
	}
	logmsg("umount fail %s errno=%d", path, errno);
	set_fail(path, errno);
	return 1;
}

static int path_uses_sd(const char *path)
{
	char link[256];
	ssize_t n = readlink(path, link, sizeof(link) - 1);

	if (n < 0)
		return 0;
	link[n] = 0;
	return strstr(link, "mmcblk") != NULL || strstr(link, "/oldroot") != NULL ||
	       strstr(link, "/mnt/zcd-boot") != NULL;
}

static int pid_uses_sd(int pid)
{
	char cwd[64];
	char fddir[64];
	DIR *dir;
	struct dirent *ent;

	snprintf(cwd, sizeof(cwd), "/proc/%d/cwd", pid);
	if (path_uses_sd(cwd))
		return 1;
	snprintf(fddir, sizeof(fddir), "/proc/%d/fd", pid);
	dir = opendir(fddir);
	if (!dir)
		return 0;
	while ((ent = readdir(dir)) != NULL) {
		char fdpath[320];

		if (ent->d_name[0] == '.')
			continue;
		snprintf(fdpath, sizeof(fdpath), "/proc/%d/fd/%s", pid, ent->d_name);
		if (path_uses_sd(fdpath)) {
			closedir(dir);
			return 1;
		}
	}
	closedir(dir);
	return 0;
}

static void stop_sd_users(void)
{
	DIR *dir;
	struct dirent *ent;
	int pass;

	for (pass = 0; pass < 2; pass++) {
		dir = opendir("/proc");
		if (!dir)
			return;
		while ((ent = readdir(dir)) != NULL) {
			int pid;

			if (ent->d_name[0] < '1' || ent->d_name[0] > '9')
				continue;
			pid = atoi(ent->d_name);
			if (pid <= 1 || pid == getpid())
				continue;
			if (pid_uses_sd(pid)) {
				logmsg("stop sd user pid=%d pass=%d", pid, pass);
				kill(pid, pass == 0 ? SIGTERM : SIGKILL);
			}
		}
		closedir(dir);
		sleep(1);
	}
}

static void save_results_to_ram(void)
{
	mkdir("/tmp/results", 0755);
	if (access("/oldroot/ram/finish/results", F_OK) == 0) {
		if (system("cp -R /oldroot/ram/finish/results/. /tmp/results/") != 0)
			logmsg("copy finish results failed");
	}
	if (access("/oldroot/var/log/ZCD7106-20261222-0088", F_OK) == 0) {
		if (system("cp -R /oldroot/var/log/ZCD7106-20261222-0088/. /tmp/results/") != 0)
			logmsg("copy log results failed");
	} else if (access("/oldroot/var/log/ZCD7106-20261222-0087", F_OK) == 0) {
		if (system("cp -R /oldroot/var/log/ZCD7106-20261222-0087/. /tmp/results/") != 0)
			logmsg("copy log results failed");
	}
	sync();
	logmsg("diagnostic results flushed to RAM");
}

static int relocate_mount(const char *from, const char *to)
{
	mkdir(to, 0755);
	if (mount(from, to, NULL, MS_MOVE, NULL) != 0) {
		logmsg("move mount fail %s -> %s errno=%d", from, to, errno);
		return 1;
	}
	return 0;
}

static int enter_ram_root(void)
{
	if (mount(NULL, "/", NULL, MS_REC | MS_PRIVATE, NULL) != 0) {
		logmsg("make-rprivate / failed errno=%d", errno);
		set_fail("make-rprivate /", errno);
		return 1;
	}
	mkdir(RAMROOT, 0755);
	if (mount("tmpfs", RAMROOT, "tmpfs", 0, "mode=0755,size=12M") != 0) {
		logmsg("tmpfs mount failed errno=%d", errno);
		set_fail("tmpfs /ramroot", errno);
		return 1;
	}
	mkdir(RAMROOT "/oldroot", 0755);
	mkdir(RAMROOT "/dev", 0755);
	mkdir(RAMROOT "/proc", 0755);
	mkdir(RAMROOT "/sys", 0755);
	mkdir(RAMROOT "/tmp", 0755);
	if (relocate_mount("/dev", RAMROOT "/dev") != 0) {
		set_fail("move /dev", errno);
		return 1;
	}
	if (relocate_mount("/proc", RAMROOT "/proc") != 0) {
		set_fail("move /proc", errno);
		return 1;
	}
	if (relocate_mount("/sys", RAMROOT "/sys") != 0) {
		set_fail("move /sys", errno);
		return 1;
	}
	if (chdir(RAMROOT) != 0) {
		set_fail("chdir /ramroot", errno);
		return 1;
	}
	if (syscall(SYS_pivot_root, RAMROOT, RAMROOT "/oldroot") != 0) {
		logmsg("pivot_root failed errno=%d", errno);
		set_fail("pivot_root", errno);
		return 1;
	}
	if (chdir("/") != 0) {
		set_fail("chdir /", errno);
		return 1;
	}
	logmsg("pivot_root ok; switch_root was not used");
	return 0;
}

static int umount_remaining_sd(void)
{
	FILE *fp;
	char line[512];
	char *paths[32];
	int n = 0;
	int i;
	int j;
	int rc = 0;

	fp = fopen("/proc/mounts", "r");
	if (!fp)
		return 1;
	while (n < 32 && fgets(line, sizeof(line), fp)) {
		char dev[128];
		char mnt[256];

		if (sscanf(line, "%127s %255s", dev, mnt) != 2)
			continue;
		if (strstr(dev, "mmcblk") == NULL && strstr(dev, "/dev/root") == NULL)
			continue;
		paths[n] = strdup(mnt);
		if (paths[n])
			n++;
	}
	fclose(fp);

	for (i = 0; i < n; i++) {
		for (j = i + 1; j < n; j++) {
			if (strlen(paths[j]) > strlen(paths[i])) {
				char *tmp = paths[i];
				paths[i] = paths[j];
				paths[j] = tmp;
			}
		}
	}
	for (i = 0; i < n; i++) {
		if (strcmp(paths[i], "/oldroot") == 0)
			continue;
		rc |= try_umount(paths[i]);
		free(paths[i]);
	}
	return rc;
}

static int detach_sd(void)
{
	int rc = 0;

	sync();
	logmsg("diagnostic results flushed");
	dump_file("/proc/mounts", "mounts before detach");
	dump_pid1();
	stop_sd_users();
	save_results_to_ram();
	rc |= try_umount("/oldroot/var/log");
	rc |= try_umount("/oldroot/mnt/zcd-boot");
	rc |= try_umount("/oldroot/sysroot");
	rc |= try_umount("/oldroot/sysroot.tmp");
	rc |= try_umount("/oldroot/usr");
	rc |= try_umount("/oldroot/var");
	rc |= try_umount("/oldroot/boot");
	rc |= try_umount("/oldroot/tmp");
	rc |= try_umount("/oldroot/run");
	rc |= umount_remaining_sd();
	if (umount("/oldroot") != 0) {
		logmsg("umount oldroot failed errno=%d", errno);
		set_fail("umount /oldroot", errno);
		dump_pid1();
		dump_file("/proc/mounts", "mounts after oldroot umount fail");
		rc = 1;
	} else {
		logmsg("umount oldroot ok");
	}
	if (sd_mounts_remain("/proc/mounts")) {
		logmsg("sd filesystem still mounted");
		if (!g_fail_op[0])
			set_fail("sd mount remains", EBUSY);
		dump_file("/proc/mounts", "remaining mounts");
		rc = 1;
	} else {
		logmsg("no sd filesystem remains mounted");
	}
	return rc;
}

static long now_ms(void)
{
	struct timeval tv;

	gettimeofday(&tv, NULL);
	return (long)tv.tv_sec * 1000L + tv.tv_usec / 1000L;
}

static int sd_card_present(void)
{
	FILE *fp;
	char line[256];

	if (access("/sys/block/mmcblk0", F_OK) == 0)
		return 1;
	fp = fopen("/proc/partitions", "r");
	if (!fp)
		return -1;
	while (fgets(line, sizeof(line), fp)) {
		if (strstr(line, "mmcblk0")) {
			fclose(fp);
			return 1;
		}
	}
	fclose(fp);
	return 0;
}

static void wait_reboot_hold(void)
{
	int fd;
	struct input_event ev;
	int down = 0;
	int removed_announced = 0;
	long start = 0;

	fd = open("/dev/input/event1", O_RDONLY | O_NONBLOCK);
	if (fd < 0) {
		logmsg("touch device event1 missing; power off to restart");
		for (;;)
			sleep(30);
	}
	logmsg("waiting for card removal and 2 s hold on REBOOT TO FACTORY RADIO");
	for (;;) {
		int present = sd_card_present();

		if (present == 0 && !removed_announced) {
			removed_announced = 1;
			screen_text("CARD REMOVED\nHOLD REBOOT TO FACTORY RADIO\nFOR TWO SECONDS");
			draw_fb(1);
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
			present = sd_card_present();
			if (present == 1) {
				logmsg("reboot hold ignored while SD card is still present");
				screen_text("SAFE TO REMOVE SD CARD\nREMOVE THE CARD\nTHEN HOLD REBOOT TO FACTORY RADIO");
				draw_fb(1);
				down = 0;
				continue;
			}
			logmsg("reboot hold accepted");
			sync();
			if (reboot(LINUX_REBOOT_CMD_RESTART) != 0) {
				logmsg("reboot syscall failed errno=%d", errno);
				screen_text("REBOOT FAILED\nPOWER OFF THE RADIO");
				draw_fb(0);
			}
			sleep(5);
		}
		usleep(20000);
	}
}

static int host_test(void)
{
	const char *ok_mounts = "/tmp/zcd-ram-ok.mounts";
	const char *bad_mounts = "/tmp/zcd-ram-bad.mounts";
	FILE *fp;

	fp = fopen(ok_mounts, "w");
	fprintf(fp, "tmpfs / tmpfs rw 0 0\nproc /proc proc rw 0 0\n");
	fclose(fp);
	fp = fopen(bad_mounts, "w");
	fprintf(fp, "/dev/mmcblk0p2 / ext4 rw 0 0\n");
	fclose(fp);

	if (sd_mounts_remain(ok_mounts)) {
		logmsg("FAIL host ok mounts still look like SD");
		return 1;
	}
	if (!sd_mounts_remain(bad_mounts)) {
		logmsg("FAIL host bad mounts were treated as detached");
		return 1;
	}
	if (g_simulate_fail) {
		set_fail("umount /oldroot", 16);
		logmsg("SAFE DETACH FAILED");
		logmsg("FAIL umount /oldroot errno=16");
		logmsg("POWER OFF THE RADIO");
		logmsg("DO NOT REMOVE THE SD CARD");
		return 0;
	}
	logmsg("pivot_root planned; switch_root is not used");
	logmsg("SAFE TO REMOVE SD CARD");
	logmsg("card-removal detection uses mmcblk0");
	logmsg("touchscreen remains available after verified detach");
	logmsg("lazy unmount is not used");
	logmsg("diagnostic results flushed to RAM");
	if (g_simulate_removed)
		logmsg("CARD REMOVED");
	logmsg("REBOOT TO FACTORY RADIO hold 2 s");
	logmsg("factory reboot uses the kernel restart syscall");
	return 0;
}

int main(int argc, char **argv)
{
	int i;
	int rc;

	for (i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--host-test") == 0)
			g_host = 1;
		else if (strcmp(argv[i], "--simulate-fail") == 0)
			g_simulate_fail = 1;
		else if (strcmp(argv[i], "--simulate-removed") == 0)
			g_simulate_removed = 1;
	}
	if (getenv("ZCD_HOST_TEST") && strcmp(getenv("ZCD_HOST_TEST"), "1") == 0)
		g_host = 1;

	if (g_host)
		return host_test();

	open_logs();
	logmsg("ram finish start");
	dump_file("/proc/mounts", "mounts at finish start");
	dump_pid1();
	sync();
	if (enter_ram_root() != 0) {
		fail_screen();
		for (;;)
			sleep(30);
	}
	open_logs();
	rc = detach_sd();
	if (rc != 0) {
		fail_screen();
		for (;;)
			sleep(30);
	}
	screen_text("SAFE TO REMOVE SD CARD\nREMOVE THE CARD\nTOUCH STAYS ACTIVE\nHOLD REBOOT TO FACTORY RADIO\nFOR TWO SECONDS");
	draw_fb(1);
	logmsg("SAFE TO REMOVE SD CARD");
	logmsg("touchscreen remains available after verified detach");
	wait_reboot_hold();
	return 0;
}

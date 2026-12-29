/* Removable FAT media only. No boot partitions, shell arguments or recursive scans.
 * USB and a separate SD card are discovered from present block devices.
 * Exact USB and SD device nodes are discovered, not assumed.
 * The boot card is never mounted for music. */
#include <strings.h>
#include <sys/mount.h>
#include <sys/prctl.h>
#define MEDIA_DIR "/tmp/zcd-ui/media"
#define PLAY_LOG "/tmp/zcd-ui/play.log"
static pid_t wav_pid;
static int mounted_media, file_count, selected_file, player_running;
static char file_names[64][128];
static char media_dev[32];
static const char *file_status = "Tap Scan to read Music folder";
static void scan_media(int usb);

static int file_source(const char *src)
{
	return !strcmp(src, "USB") || !strcmp(src, "SD Card");
}

static int boot_media_name(const char *name)
{
	return !strncmp(name, "mmcblk0", 7);
}

static int media_present(int usb)
{
	DIR *dp = opendir("/sys/block");
	struct dirent *de;
	int found = 0;

	if (!dp)
		return 0;
	while ((de = readdir(dp))) {
		if (usb) {
			if (de->d_name[0] == 's' && de->d_name[1] == 'd' &&
			    de->d_name[2] >= 'a' && de->d_name[2] <= 'z' && !de->d_name[3])
				found = 1;
		} else if (!strncmp(de->d_name, "mmcblk", 6) && !boot_media_name(de->d_name) &&
			   de->d_name[6] >= '1' && de->d_name[6] <= '9' &&
			   !strchr(de->d_name, 'p')) {
			found = 1;
		}
		if (found)
			break;
	}
	closedir(dp);
	return found;
}

static int find_fat_part(int usb, char *dev, size_t n)
{
	DIR *dp = opendir("/sys/block");
	struct dirent *de;
	char part[16], sys[48];

	dev[0] = 0;
	if (!dp)
		return -1;
	while ((de = readdir(dp))) {
		int match = 0;
		size_t namelen = strlen(de->d_name);

		if (namelen < 3 || namelen > 8)
			continue;
		if (usb)
			match = de->d_name[0] == 's' && de->d_name[1] == 'd' &&
				de->d_name[2] >= 'a' && de->d_name[2] <= 'z' && !de->d_name[3];
		else
			match = !strncmp(de->d_name, "mmcblk", 6) && !boot_media_name(de->d_name) &&
				de->d_name[6] >= '1' && de->d_name[6] <= '9' &&
				!strchr(de->d_name, 'p');
		if (!match)
			continue;
		snprintf(part, sizeof part, usb ? "%s1" : "%sp1", de->d_name);
		snprintf(sys, sizeof sys, "/sys/block/%s/%s", de->d_name, part);
		if (access(sys, F_OK) != 0)
			snprintf(part, sizeof part, "%s", de->d_name);
		if (snprintf(dev, n, "/dev/%s", part) < 0 || strlen(dev) + 1 > n) {
			dev[0] = 0;
			closedir(dp);
			return -1;
		}
		closedir(dp);
		return 0;
	}
	closedir(dp);
	return -1;
}

static int scan_files(const char *dir)
{
	DIR *dp = opendir(dir);
	struct dirent *de;

	file_count = selected_file = 0;
	if (!dp)
		return -1;
	while (file_count < 64 && (de = readdir(dp))) {
		size_t n = strlen(de->d_name);
		struct stat st;

		if (n < 5 || n >= sizeof file_names[0] || de->d_name[0] == '.' ||
		    strcasecmp(de->d_name + n - 4, ".wav") ||
		    fstatat(dirfd(dp), de->d_name, &st, AT_SYMLINK_NOFOLLOW) ||
		    !S_ISREG(st.st_mode) || st.st_size < 44)
			continue;
		memcpy(file_names[file_count++], de->d_name, n + 1);
	}
	closedir(dp);
	return file_count;
}

static int stop_playback(void)
{
	if (wav_pid > 0) {
		kill(wav_pid, SIGTERM);
		for (int i = 0; i < 50; i++) {
			pid_t result = waitpid(wav_pid, NULL, WNOHANG);
			if (result == wav_pid || (result < 0 && errno == ECHILD)) {
				wav_pid = 0;
				break;
			}
			usleep(10000);
		}
		if (wav_pid)
			return -1;
	}
	player_running = 0;
	return 0;
}

static int stop_files(void)
{
	if (stop_playback())
		return -1;
	if (mounted_media && umount(MEDIA_DIR))
		return -1;
	mounted_media = file_count = selected_file = 0;
	media_dev[0] = 0;
	file_status = "Tap Scan to read Music folder";
	return 0;
}

static int remount_media(int which)
{
	if (which != 1 && which != 2)
		return 0;
	if (mounted_media == which)
		return 0;
	scan_media(which == 1);
	return mounted_media == which ? 0 : -1;
}

static void scan_media(int usb)
{
	if (!live_ok() || stop_files())
		return;
	if (find_fat_part(usb, media_dev, sizeof media_dev)) {
		file_status = usb ? "USB FAT partition unavailable" : "No separate SD device";
		return;
	}
	mkdir("/tmp/zcd-ui", 0700);
	mkdir(MEDIA_DIR, 0700);
	if (mount(media_dev, MEDIA_DIR, "vfat", MS_RDONLY | MS_NODEV | MS_NOEXEC | MS_NOSUID, "")) {
		file_status = "FAT partition unavailable";
		media_dev[0] = 0;
		return;
	}
	mounted_media = usb ? 1 : 2;
	file_status = scan_files(MEDIA_DIR "/Music") > 0 ? "Select a WAV" : "No WAV files in Music";
}

static int dac_mixer(void)
{
	/* Hold the verified diagnostic DAC and headphone levels. Do not raise gain. */
	return run_helper("/usr/bin/tinymix -D 0 set 'Headphone Source Playback Route' 0 0 >/dev/null") ||
		run_helper("/usr/bin/tinymix -D 0 set 'DAC Playback Volume' 20 >/dev/null") ||
		run_helper("/usr/bin/tinymix -D 0 set 'Headphone Playback Volume' 20 >/dev/null") ||
		run_helper("/usr/bin/tinymix -D 0 set 'Headphone Playback Switch' 1 1 >/dev/null");
}

static int player_log_running(void)
{
	FILE *fp = fopen(PLAY_LOG, "r");
	char line[160];
	int running = 0;

	if (!fp)
		return 0;
	while (fgets(line, sizeof line, fp)) {
		if (strstr(line, "ZCD_PLAY threshold state=3"))
			running = 1;
	}
	fclose(fp);
	return running;
}

static int start_file(void)
{
	char path[200];
	pid_t owner, pid;

	if (!live_ok() || wav_pid || selected_file >= file_count || !mounted_media)
		return -1;
	snprintf(path, sizeof path, MEDIA_DIR "/Music/%s", file_names[selected_file]);
	mkdir("/tmp/zcd-ui", 0700);
	unlink(PLAY_LOG);
	owner = getpid();
	pid = fork();
	if (pid < 0)
		return -1;
	if (!pid) {
		int fd = open(PLAY_LOG, O_WRONLY | O_CREAT | O_TRUNC, 0600);

		if (fd >= 0) {
			dup2(fd, STDOUT_FILENO);
			dup2(fd, STDERR_FILENO);
			if (fd > STDERR_FILENO)
				close(fd);
		}
		if (prctl(PR_SET_PDEATHSIG, SIGTERM) || getppid() != owner)
			_exit(1);
		execl("/usr/diag/zcd-play", "zcd-play", path, (char *)NULL);
		_exit(127);
	}
	wav_pid = pid;
	player_running = 0;
	file_status = "Player starting; waiting for RUNNING";
	for (int i = 0; i < 50; i++) {
		int status;

		if (player_log_running()) {
			player_running = 1;
			file_status = "PCM RUNNING; Linux speaker audio unconfirmed";
			return 0;
		}
		if (waitpid(wav_pid, &status, WNOHANG) == wav_pid) {
			wav_pid = 0;
			file_status = "Player failed or unsupported WAV";
			return -1;
		}
		usleep(20000);
	}
	file_status = "Player started; RUNNING unconfirmed";
	return 0;
}

static int poll_file(void)
{
	int status;

	if (wav_pid > 0 && !player_running && player_log_running()) {
		player_running = 1;
		file_status = "PCM RUNNING; Linux speaker audio unconfirmed";
		return 1;
	}
	if (wav_pid <= 0 || waitpid(wav_pid, &status, WNOHANG) != wav_pid)
		return 0;
	wav_pid = 0;
	player_running = 0;
	file_status = WIFEXITED(status) && !WEXITSTATUS(status) ?
		"PCM complete; cabin sound unconfirmed" : "Player failed or unsupported WAV";
	return 1;
}

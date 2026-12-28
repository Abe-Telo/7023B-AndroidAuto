/* Userspace AuxDevice helper for ZCD7106.
 * Default is dry-run: print the factory-derived bytes and exit.
 * I2C writes happen only with --execute and ZCD_AUX_EXECUTE=1.
 * Approved 0082 bytes are the factory AuxDevice.drv protocol.
 */
#define _DEFAULT_SOURCE
#include "zcd_aux_proto.h"

#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#ifdef __linux__
#include <linux/i2c-dev.h>
#include <sys/ioctl.h>
#endif

static void print_seq(const char *name, const uint8_t *seq, int n)
{
	int i;

	printf("zcd-aux %s slave=0x%02x write=0x%02x count=%d\n",
	       name, ZCD_AUX_SLAVE, ZCD_AUX_WRITE_ADDR, n);
	for (i = 0; i < n; i++)
		printf("  i2c 0x%02x cmd 0x%02x\n", ZCD_AUX_SLAVE, seq[i]);
}

static int apply_seq(const uint8_t *seq, int n)
{
#ifdef __linux__
	int fd;
	int i;
#ifndef __arm__
	/* Offline stand-in only. The radio build always writes the I2C bus. */
	const char *mock = getenv("ZCD_AUX_MOCK_LOG");

	if (mock && mock[0]) {
		FILE *fp = fopen(mock, "a");

		if (!fp) {
			perror(mock);
			return 1;
		}
		for (i = 0; i < n; i++) {
			printf("ack i2c 0x%02x cmd 0x%02x\n", ZCD_AUX_SLAVE, seq[i]);
			fprintf(fp, "mock ack i2c 0x%02x cmd 0x%02x\n",
				ZCD_AUX_SLAVE, seq[i]);
		}
		fclose(fp);
		return 0;
	}
#endif
	fd = open("/dev/i2c-0", O_RDWR);

	if (fd < 0) {
		perror("open /dev/i2c-0");
		return 1;
	}
	if (ioctl(fd, I2C_SLAVE, ZCD_AUX_SLAVE) < 0) {
		perror("I2C_SLAVE 0x44");
		close(fd);
		return 1;
	}
	for (i = 0; i < n; i++) {
		if (write(fd, &seq[i], 1) != 1) {
			fprintf(stderr, "nack i2c 0x%02x cmd 0x%02x: %s\n",
				ZCD_AUX_SLAVE, seq[i], strerror(errno));
			close(fd);
			return 1;
		}
		printf("ack i2c 0x%02x cmd 0x%02x\n", ZCD_AUX_SLAVE, seq[i]);
		/* Factory AuxDevice.drv writes one command byte per I2C transaction. */
		usleep(1000);
	}
	close(fd);
	return 0;
#else
	(void)seq;
	(void)n;
	fprintf(stderr, "I2C apply is Linux-only\n");
	return 1;
#endif
}

int main(int argc, char **argv)
{
	uint8_t seq[ZCD_AUX_MAX_CMDS];
	int n = 0;
	int execute = 0;
	int ui_vol = ZCD_AUX_FACTORY_VOL;
	int bal = ZCD_AUX_FACTORY_BAL;
	int fad = ZCD_AUX_FACTORY_FAD;
	int loudness_on = 0;
	int step = 0;
	int preset = -1;
	uint8_t src = ZCD_AUX_FACTORY_SRC;
	const char *mode = "plan-factory";
	int i;

	for (i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--execute") == 0)
			execute = 1;
		else if (strcmp(argv[i], "--vol") == 0 && i + 1 < argc)
			ui_vol = atoi(argv[++i]);
		else if (strcmp(argv[i], "--bal") == 0 && i + 1 < argc)
			bal = atoi(argv[++i]);
		else if (strcmp(argv[i], "--fad") == 0 && i + 1 < argc)
			fad = atoi(argv[++i]);
		else if (strcmp(argv[i], "--loudness") == 0 && i + 1 < argc)
			loudness_on = atoi(argv[++i]);
		else if (strcmp(argv[i], "--step") == 0 && i + 1 < argc)
			step = atoi(argv[++i]);
		else if (strcmp(argv[i], "--preset") == 0 && i + 1 < argc)
			preset = atoi(argv[++i]);
		else if (strcmp(argv[i], "--src") == 0 && i + 1 < argc)
			src = (uint8_t)strtol(argv[++i], NULL, 0);
		else
			mode = argv[i];
	}

	if (strcmp(mode, "plan-factory") == 0)
		n = zcd_aux_factory_init(ZCD_AUX_FACTORY_SRC, ZCD_AUX_FACTORY_VOL,
					 seq, ZCD_AUX_MAX_CMDS);
	else if (strcmp(mode, "plan-low") == 0)
		n = zcd_aux_low_test(seq, ZCD_AUX_MAX_CMDS);
	else if (strcmp(mode, "plan-mute") == 0)
		n = zcd_aux_mute(seq, ZCD_AUX_MAX_CMDS);
	else if (strcmp(mode, "plan-vol") == 0)
		n = zcd_aux_factory_init(ZCD_AUX_FACTORY_SRC, ui_vol, seq,
					 ZCD_AUX_MAX_CMDS);
	else if (strcmp(mode, "plan-vol-only") == 0)
		n = zcd_aux_vol_only(ui_vol, seq, ZCD_AUX_MAX_CMDS);
	else if (strcmp(mode, "plan-fm") == 0)
		n = zcd_aux_factory_init(0x42, ui_vol, seq, ZCD_AUX_MAX_CMDS);
	else if (strcmp(mode, "plan-aux") == 0)
		n = zcd_aux_factory_init(0x41, ui_vol, seq, ZCD_AUX_MAX_CMDS);
	else if (strcmp(mode, "plan-bt") == 0)
		n = zcd_aux_factory_init(0x50, ui_vol, seq, ZCD_AUX_MAX_CMDS);
	else if (strcmp(mode, "plan-bt-raw") == 0)
		n = zcd_aux_bt_raw(ui_vol, seq, ZCD_AUX_MAX_CMDS);
	else if (strcmp(mode, "plan-bt-factory") == 0)
		n = zcd_aux_bt_factory(ui_vol, seq, ZCD_AUX_MAX_CMDS);
	else if (strcmp(mode, "plan-media-factory") == 0)
		n = zcd_aux_media_factory(ui_vol, seq, ZCD_AUX_MAX_CMDS);
	else if (strcmp(mode, "plan-fm-factory") == 0)
		n = zcd_aux_fm_factory(ui_vol, seq, ZCD_AUX_MAX_CMDS);
	else if (strcmp(mode, "plan-mod") == 0) {
		if (!zcd_aux_base_source(src)) {
			fprintf(stderr, "plan-mod needs an unmodified factory source, got 0x%02x\n", src);
			return 2;
		}
		n = zcd_aux_mod_only(src, loudness_on, seq, ZCD_AUX_MAX_CMDS);
	} else if (strcmp(mode, "plan-speakers") == 0)
		n = zcd_aux_speakers_only(bal, fad, seq, ZCD_AUX_MAX_CMDS);
	else if (strcmp(mode, "plan-bass") == 0 || strcmp(mode, "plan-treble") == 0) {
		if (step < -7 || step > 7) {
			fprintf(stderr, "%s step must be -7..7\n", mode);
			return 2;
		}
		n = mode[5] == 'b' ? zcd_aux_bass_only(step, seq, ZCD_AUX_MAX_CMDS) :
			zcd_aux_treble_only(step, seq, ZCD_AUX_MAX_CMDS);
	} else if (strcmp(mode, "plan-eq") == 0) {
		n = zcd_aux_eq_only(preset, seq, ZCD_AUX_MAX_CMDS);
		if (!n) {
			fprintf(stderr, "plan-eq preset must be 0..3\n");
			return 2;
		}
	} else {
		fprintf(stderr,
			"usage: zcd-aux [plan-factory|plan-low|plan-mute|plan-vol|plan-vol-only|plan-fm|plan-fm-factory|plan-aux|plan-bt|plan-bt-raw|plan-bt-factory|plan-media-factory|plan-mod|plan-speakers|plan-bass|plan-treble|plan-eq --vol N] [--execute]\n");
		return 2;
	}

	print_seq(mode, seq, n);
	if (!execute) {
		printf("dry-run: no I2C bytes sent\n");
		return 0;
	}
	if (!getenv("ZCD_AUX_EXECUTE") || strcmp(getenv("ZCD_AUX_EXECUTE"), "1") != 0) {
		fprintf(stderr, "refusing I2C write: set ZCD_AUX_EXECUTE=1 after named approval\n");
		return 3;
	}
	return apply_seq(seq, n);
}

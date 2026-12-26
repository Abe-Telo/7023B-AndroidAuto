/* Listen-only classifier for saved UART captures.
 * Does not open a serial port and does not transmit bytes.
 */
#include "zcd_mcu_frame.h"

#include <stdio.h>
#include <stdlib.h>

static int classify_file(const char *path)
{
	FILE *fp;
	uint8_t *data;
	long size;
	size_t nread;
	size_t off = 0;
	int frames = 0;
	int good = 0;
	int aa55 = 0;
	int e366 = 0;
	int e324 = 0;
	size_t i;

	fp = fopen(path, "rb");
	if (!fp) {
		fprintf(stderr, "missing %s\n", path);
		return 1;
	}
	if (fseek(fp, 0, SEEK_END) != 0) {
		fclose(fp);
		return 1;
	}
	size = ftell(fp);
	if (size < 0) {
		fclose(fp);
		return 1;
	}
	rewind(fp);
	data = malloc((size_t)size + 1);
	if (!data) {
		fclose(fp);
		return 1;
	}
	nread = fread(data, 1, (size_t)size, fp);
	fclose(fp);

	for (i = 0; i + 1 < nread; i++) {
		if (data[i] == 0xAA && data[i + 1] == 0x55)
			aa55++;
		if (data[i] == 0xE3 && data[i + 1] == 0x66)
			e366++;
		if (data[i] == 0xE3 && data[i + 1] == 0x24)
			e324++;
	}

	printf("file %s\n", path);
	printf("bytes %zu\n", nread);
	while (off < nread) {
		struct zcd_mcu_frame frame;
		int checksum_ok = 0;
		size_t found = zcd_mcu_find(data, nread, off, &frame, &checksum_ok);

		if (found >= nread)
			break;
		frames++;
		if (checksum_ok) {
			char status[128];

			good++;
			printf("  @%zu ok=1 cmd=%02x %s len=%u\n", found,
			       frame.command, zcd_mcu_rx_name(frame.command),
			       frame.length);
			if (zcd_mcu_format_status(&frame, status, sizeof(status)))
				printf("    %s\n", status);
		} else {
			printf("  @%zu ok=0 cmd=%02x len=%u\n", found,
			       frame.command, frame.length);
		}
		/* Do not interpret embedded headers inside a validated payload. */
		off = found + (checksum_ok ? frame.frame_len : 1);
	}
	printf("55AA candidates %d checksum_ok %d\n", frames, good);
	printf("AA55 count %d\n", aa55);
	printf("e366 count %d\n", e366);
	printf("e324 count %d\n", e324);
	free(data);
	return 0;
}

int main(int argc, char **argv)
{
	int i;
	int rc = 0;

	if (argc < 2) {
		fprintf(stderr, "usage: zcd-mcu-parse FILE...\n");
		return 1;
	}
	for (i = 1; i < argc; i++) {
		if (classify_file(argv[i]) != 0)
			rc = 1;
	}
	return rc;
}

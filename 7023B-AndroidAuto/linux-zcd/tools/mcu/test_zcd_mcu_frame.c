#include "zcd_mcu_frame.h"

#include <stdio.h>
#include <string.h>

static int failures;

static void expect(int cond, const char *name)
{
	if (!cond) {
		fprintf(stderr, "FAIL %s\n", name);
		failures++;
	} else {
		printf("PASS %s\n", name);
	}
}

int main(void)
{
	/* Host 0x83 payload 0: 55 AA 01 83 00 7C
	 * sum(01+83+00)=0x84, two's complement 0x7C.
	 */
	uint8_t vol0[] = { 0x55, 0xAA, 0x01, 0x83, 0x00, 0x7C };
	uint8_t bad[] = { 0x55, 0xAA, 0x01, 0x83, 0x00, 0x00 };
	uint8_t noise[] = { 0xE3, 0x66, 0x86, 0x55, 0xAA, 0x01, 0x83, 0x00, 0x7C };
	uint8_t key[] = { 0x55, 0xAA, 0x02, 0x13, 0x01, 0x00, 0x00 };
	struct zcd_mcu_frame frame;
	int ok = 0;
	size_t off;
	uint8_t sum_bytes[] = { 0x01, 0x83, 0x00 };

	expect(zcd_mcu_checksum(sum_bytes, 3) == 0x7C, "checksum_83");
	expect(zcd_mcu_checksum_ok(vol0, sizeof(vol0)), "vol0_ok");
	expect(!zcd_mcu_checksum_ok(bad, sizeof(bad)), "bad_checksum");
	expect(zcd_mcu_parse(vol0, sizeof(vol0), &frame), "parse_vol0");
	expect(frame.command == 0x83 && frame.length == 1 && frame.payload[0] == 0,
	       "parse_vol0_fields");
	expect(strcmp(zcd_mcu_tx_name(0x83), "tx_83_volume_zero") == 0, "name_83");
	expect(strcmp(zcd_mcu_rx_name(0x13), "rx_13_key") == 0, "name_13");
	expect(strcmp(zcd_mcu_rx_name(0x12), "rx_12_version") == 0, "name_12");

	/* Build a valid key frame checksum for the synthetic test only. */
	key[6] = zcd_mcu_checksum(key + 2, 4);
	expect(zcd_mcu_parse(key, sizeof(key), &frame), "parse_key");
	expect(frame.command == 0x13 && frame.payload[0] == 0x01, "parse_key_fields");

	off = zcd_mcu_find(noise, sizeof(noise), 0, &frame, &ok);
	expect(off == 3 && ok && frame.command == 0x83, "find_after_noise");
	off = zcd_mcu_find(noise, 3, 0, &frame, &ok);
	expect(off == 3, "find_none");

	expect(zcd_mcu_is_aoap_id(0x18D1, 0x2D00), "aoap_2d00");
	expect(zcd_mcu_is_aoap_id(0x18D1, 0x2D01), "aoap_2d01");
	expect(!zcd_mcu_is_aoap_id(0x1D6B, 0x0002), "not_aoap_root_hub");
	expect(!zcd_mcu_is_aoap_id(0x18D1, 0x4EE0), "not_aoap_other_google");

	if (failures) {
		fprintf(stderr, "%d failures\n", failures);
		return 1;
	}
	printf("all tests passed\n");
	return 0;
}

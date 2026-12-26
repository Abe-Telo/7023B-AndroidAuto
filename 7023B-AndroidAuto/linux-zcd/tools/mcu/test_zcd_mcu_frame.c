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
	expect(strcmp(zcd_mcu_tx_name(0x82), "tx_82_host_request") == 0, "name_82");
	expect(strcmp(zcd_mcu_tx_name(0x83), "tx_83_volume_zero") == 0, "name_83");
	expect(strcmp(zcd_mcu_tx_name(0x98), "tx_98_host_request") == 0, "name_98");
	expect(strcmp(zcd_mcu_tx_name(0x99), "tx_99_host_request") == 0, "name_99");
	expect(strcmp(zcd_mcu_tx_name(0x9A), "tx_9a_host_request") == 0, "name_9a");
	expect(strcmp(zcd_mcu_rx_name(0x13), "rx_13_key") == 0, "name_13");
	expect(strcmp(zcd_mcu_rx_name(0x12), "rx_12_clock") == 0, "name_12");
	expect(strcmp(zcd_mcu_tx_name(0x0F), "tx_0f_startup_ack") == 0, "name_0f");
	{
		uint8_t built[8];
		uint8_t payload0 = 0;
		uint8_t clock_payload[8] = { 0x07, 0xE4, 0x01, 0x04, 0x00, 0x00, 0x32, 0x32 };
		uint8_t clock_frame[16];
		size_t n;
		int year = 0, month = 0, day = 0, hour = 0, minute = 0, second = 0;

		n = zcd_mcu_build(0x83, &payload0, 1, built, sizeof(built));
		expect(n == 6 && built[0] == 0x55 && built[5] == 0x7C, "build_83");
		n = zcd_mcu_build(0x84, &payload0, 1, built, sizeof(built));
		expect(n == 6 && built[5] == 0x7B, "build_84");
		n = zcd_mcu_build(0x0F, &payload0, 1, built, sizeof(built));
		expect(n == 6 && built[3] == 0x0F && built[5] == 0xF0, "build_0f");
		n = zcd_mcu_build(0x12, clock_payload, 8, clock_frame, sizeof(clock_frame));
		expect(n == 13 && zcd_mcu_parse(clock_frame, n, &frame), "build_12");
		expect(zcd_mcu_decode_clock(&frame, &year, &month, &day, &hour,
					    &minute, &second),
		       "decode_12");
		expect(year == 2020 && month == 1 && day == 4 && hour == 0 &&
			       minute == 50 && second == 50,
		       "decode_12_fields");
	}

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

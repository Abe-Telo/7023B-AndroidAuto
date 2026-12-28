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
	expect(strcmp(zcd_mcu_tx_name(0x0F), "tx_0f_clock_path_request") == 0, "name_0f");
	{
		unsigned i, named = 0;
		for (i = 0; i < 256; i++)
			named += strcmp(zcd_mcu_tx_name(i), "tx_unknown") != 0;
		expect(named == 38, "host_inventory_count");
		expect(strcmp(zcd_mcu_tx_name(0x9C), "tx_9c_steer") == 0, "name_9c");
		expect(strcmp(zcd_mcu_tx_name(0x9E), "tx_9e_steer") == 0, "name_9e");
		expect(strcmp(zcd_mcu_tx_name(0xB9), "tx_b9_eq_gain") == 0, "eq_label");
	}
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

	{
		char status[128];
		uint8_t ver[8];
		uint8_t keyst[10];
		uint8_t bt[8];
		uint8_t short13[6];
		uint8_t bad13[10];
		uint8_t payload_ver[2] = { 0x12, 0x34 };
		uint8_t payload_key[5] = { 0x00, 0xA5, 0x00, 0x12, 0x34 };
		uint8_t payload_bt[2] = { 0x04, 0x02 };
		uint8_t payload_short[1] = { 0x01 };
		size_t n;

		n = zcd_mcu_build(0x1B, payload_ver, 2, ver, sizeof(ver));
		expect(n == 7 && zcd_mcu_parse(ver, n, &frame), "parse_1b");
		expect(zcd_mcu_format_status(&frame, status, sizeof(status)) &&
			       strcmp(status, "MCU VERSION mcu_ver_raw=0x1234 display=V18.52") == 0,
		       "format_1b");
		/* Synthetic prefixes. None of the six saved boots contains RX 1B. */
		frame.payload[0] = 0x81;
		frame.payload[1] = 0x31;
		expect(zcd_mcu_format_status(&frame, status, sizeof(status)) &&
		       strstr(status, "display=V129.49"), "version_decimal");
		frame.payload[0] = 4;
		frame.payload[1] = 9;
		expect(zcd_mcu_format_status(&frame, status, sizeof(status)) &&
		       strstr(status, "display=V04.09"), "version_padding");
		frame.length = 1;
		expect(!zcd_mcu_format_status(&frame, status, sizeof(status)), "version_short");
		n = zcd_mcu_build(0x13, payload_key, 5, keyst, sizeof(keyst));
		expect(n == 10 && zcd_mcu_parse(keyst, n, &frame), "parse_13");
		expect(zcd_mcu_format_status(&frame, status, sizeof(status)) &&
			       strstr(status, "key_event=0") &&
			       strstr(status, "flags=0xa5") &&
			       strstr(status, "paired_key_map=0x1234"),
		       "format_13");
		expect(frame.payload[0] == 0, "zero_key_not_press");
		n = zcd_mcu_build(0x14, payload_bt, 2, bt, sizeof(bt));
		expect(n == 7 && zcd_mcu_parse(bt, n, &frame), "parse_14");
		expect(zcd_mcu_format_status(&frame, status, sizeof(status)) &&
			       strcmp(status, "MCU BT bt_state=4 call_state=2") == 0,
		       "format_14");
		n = zcd_mcu_build(0x13, payload_short, 1, short13, sizeof(short13));
		expect(zcd_mcu_parse(short13, n, &frame), "parse_short_13");
		expect(zcd_mcu_format_status(&frame, status, sizeof(status)) &&
			       strstr(status, "key_raw=0x01") &&
			       strstr(status, "paired_key_map") == NULL,
		       "short_13_no_overread");
		memcpy(bad13, keyst, sizeof(keyst));
		bad13[9] ^= 0xFF;
		expect(!zcd_mcu_parse(bad13, sizeof(bad13), &frame), "bad_13_checksum");
		expect(!zcd_mcu_format_status(NULL, status, sizeof(status)), "format_null");
		expect(zcd_mcu_known_rx(0x12) && !zcd_mcu_known_rx(0x35), "known_rx");
		{
			static const uint8_t cmds[] = {0x30, 0x31, 0x32, 0x33, 0x34, 0x40, 0x41, 0x42, 0x50};
			static const uint8_t sizes[] = {1, 1, 1, 2, 2, 8, 8, 91, 3};
			static const char *const values[] = {
				"metadata_bytes=1", "metadata_bytes=1", "metadata_bytes=1",
				"word=0xc902", "word=0xc902", "words=51458,768,0,1",
				"kadc_max=51458,768,0,1", "prefix=201 triples=30",
				"word=0xc902 bit0=1"
			};
			struct zcd_mcu_frame sample;
			size_t i;

			memset(&sample, 0, sizeof(sample));
			sample.payload[0] = 201;
			sample.payload[1] = 2;
			sample.payload[2] = 3;
			sample.payload[7] = 1;
			for (i = 0; i < sizeof(cmds); ++i) {
				sample.command = cmds[i];
				sample.length = (uint8_t)(sizes[i] - 1);
				expect(!zcd_mcu_format_status(&sample, status, sizeof(status)),
				       "short_v733");
				sample.length = sizes[i];
				expect(zcd_mcu_known_rx(sample.command) &&
					       zcd_mcu_format_status(&sample, status, sizeof(status)) &&
					       strstr(status, values[i]),
				       zcd_mcu_rx_name(sample.command));
			}
			sample.command = 0x33;
			sample.length = 2;
			sample.payload[0] = 5;
			sample.payload[1] = 15;
			expect(zcd_mcu_format_status(&sample, status, sizeof(status)) &&
			       strstr(status, "candidate_duration_s=315"), "media_duration");
			sample.command = 0x34;
			sample.payload[1] = 59;
			expect(zcd_mcu_format_status(&sample, status, sizeof(status)) &&
			       strstr(status, "candidate_position_s=359"), "media_position");
			sample.payload[1] = 60;
			expect(zcd_mcu_format_status(&sample, status, sizeof(status)) &&
			       !strstr(status, "candidate_"), "media_invalid_seconds");
		}
		frame.command = 0x14;
		frame.length = 1;
		frame.payload[0] = 9;
		expect(!zcd_mcu_format_status(&frame, status, sizeof(status)), "short_14");
		frame.command = 0x1B;
		frame.length = 1;
		expect(!zcd_mcu_format_status(&frame, status, sizeof(status)), "short_1b");
	}

	if (failures) {
		fprintf(stderr, "%d failures\n", failures);
		return 1;
	}
	printf("all tests passed\n");
	return 0;
}

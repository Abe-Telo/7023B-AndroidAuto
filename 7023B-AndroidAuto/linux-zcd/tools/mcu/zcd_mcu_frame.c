#include "zcd_mcu_frame.h"
#include <stdio.h>

static unsigned be16(const uint8_t *p)
{
	return ((unsigned)p[0] << 8) | p[1];
}

int zcd_mcu_format_status(const struct zcd_mcu_frame *frame, char *buf, size_t size)
{
	const uint8_t *p;
	int n = 0;

	if (!buf || !size)
		return 0;
	buf[0] = 0;
	if (!frame)
		return 0;
	p = frame->payload;
	if (frame->command == 0x1b) {
		if (frame->length < 2)
			return 0;
		/* app_root 0x90018 formats KEY_IC ioctl 19 high/low bytes in decimal. */
		n = snprintf(buf, size, "MCU VERSION mcu_ver_raw=0x%02x%02x display=V%02u.%02u",
			     (unsigned)p[0], (unsigned)p[1], (unsigned)p[0], (unsigned)p[1]);
	} else if (frame->command == 0x13) {
		if (frame->length < 1)
			return 0;
		n = snprintf(buf, size, "MCU STATUS key_event=%u key_raw=0x%02x",
			     (unsigned)(p[0] != 0), p[0]);
		if (n < 0 || (size_t)n >= size) {
			buf[0] = 0;
			return 0;
		}
		if (frame->length >= 2) {
			int m = snprintf(buf + n, size - (size_t)n, " flags=0x%02x", p[1]);

			if (m < 0 || (size_t)(n + m) >= size) {
				buf[0] = 0;
				return 0;
			}
			n += m;
		}
		if (frame->length >= 5) {
			int m = snprintf(buf + n, size - (size_t)n,
					 " paired_key_map=0x%02x%02x", p[3], p[4]);

			if (m < 0 || (size_t)(n + m) >= size) {
				buf[0] = 0;
				return 0;
			}
			n += m;
		}
	} else if (frame->command == 0x14) {
		if (frame->length < 2)
			return 0;
		n = snprintf(buf, size, "MCU BT bt_state=%u call_state=%u", p[0], p[1]);
	} else if (frame->command >= 0x30 && frame->command <= 0x32) {
		/* V7.33 uses p[0] for a copy, but captured text starts at p[0].
		 * Report the actual wire length without exposing media metadata. */
		if (!frame->length)
			return 0;
		n = snprintf(buf, size, "MCU DATA metadata_bytes=%u", (unsigned)frame->length);
	} else if (frame->command == 0x33 || frame->command == 0x34) {
		if (frame->length < 2)
			return 0;
		if (frame->length == 2 && p[1] < 60)
			n = snprintf(buf, size, "MCU DATA word=0x%04x candidate_%s_s=%u",
				     be16(p), frame->command == 0x33 ? "duration" : "position",
				     p[0] * 60u + p[1]);
		else
			n = snprintf(buf, size, "MCU DATA word=0x%04x", be16(p));
	} else if (frame->command == 0x40 || frame->command == 0x41) {
		if (frame->length < 8)
			return 0;
		n = snprintf(buf, size, "MCU DATA %s=%u,%u,%u,%u",
			     frame->command == 0x41 ? "kadc_max" : "words",
			     be16(p), be16(p + 2), be16(p + 4), be16(p + 6));
	} else if (frame->command == 0x42) {
		if (frame->length < 1 + 30 * 3)
			return 0;
		n = snprintf(buf, size, "MCU DATA prefix=%u triples=30", p[0]);
	} else if (frame->command == 0x50) {
		if (frame->length < 3)
			return 0;
		n = snprintf(buf, size, "MCU DATA word=0x%04x bit0=%u", be16(p), p[2] & 1u);
	} else {
		return 0;
	}
	if (n < 0 || (size_t)n >= size) {
		buf[0] = 0;
		return 0;
	}
	return 1;
}

int zcd_mcu_known_rx(uint8_t command)
{
	return (command >= 0x0F && command <= 0x1F) ||
	       (command >= 0x30 && command <= 0x34) ||
	       (command >= 0x40 && command <= 0x42) || command == 0x50;
}

uint8_t zcd_mcu_checksum(const uint8_t *from_length, size_t n)
{
	unsigned int sum = 0;
	size_t i;

	for (i = 0; i < n; i++)
		sum += from_length[i];
	return (uint8_t)((~sum + 1) & 0xFF);
}

int zcd_mcu_checksum_ok(const uint8_t *frame, size_t len)
{
	uint8_t length;
	size_t expect;

	if (frame == NULL || len < 5)
		return 0;
	if (frame[0] != ZCD_MCU_HDR0 || frame[1] != ZCD_MCU_HDR1)
		return 0;
	length = frame[2];
	expect = (size_t)length + 5;
	if (len != expect)
		return 0;
	return zcd_mcu_checksum(frame + 2, (size_t)length + 2) == frame[len - 1];
}

int zcd_mcu_parse(const uint8_t *frame, size_t len, struct zcd_mcu_frame *out)
{
	size_t i;

	if (out == NULL || !zcd_mcu_checksum_ok(frame, len))
		return 0;
	out->length = frame[2];
	out->command = frame[3];
	for (i = 0; i < out->length; i++)
		out->payload[i] = frame[4 + i];
	out->checksum = frame[len - 1];
	out->frame_len = len;
	return 1;
}

size_t zcd_mcu_find(const uint8_t *data, size_t len, size_t start,
		    struct zcd_mcu_frame *out, int *checksum_ok)
{
	size_t i;

	if (data == NULL || start >= len)
		return len;
	for (i = start; i + 4 < len; i++) {
		uint8_t length;
		size_t end;

		if (data[i] != ZCD_MCU_HDR0 || data[i + 1] != ZCD_MCU_HDR1)
			continue;
		length = data[i + 2];
		end = i + (size_t)length + 5;
		if (end > len)
			continue;
		if (checksum_ok)
			*checksum_ok = zcd_mcu_checksum_ok(data + i, end - i);
		if (out && checksum_ok && *checksum_ok)
			zcd_mcu_parse(data + i, end - i, out);
		else if (out && (!checksum_ok || !*checksum_ok)) {
			out->length = length;
			out->command = data[i + 3];
			out->checksum = data[end - 1];
			out->frame_len = end - i;
		}
		return i;
	}
	return len;
}

const char *zcd_mcu_rx_name(uint8_t command)
{
	switch (command) {
	case 0x0F:
		return "rx_0f_keyed_check";
	case 0x10:
		return "rx_10_copy7";
	case 0x11:
		return "rx_11_copy7";
	case 0x12:
		return "rx_12_clock";
	case 0x13:
		return "rx_13_key";
	case 0x14:
		return "rx_14_source_mode";
	case 0x15:
		return "rx_15_bt_status30";
	case 0x16:
		return "rx_16_counted";
	case 0x17:
		return "rx_17_counted";
	case 0x18:
		return "rx_18_ignore";
	case 0x19:
		return "rx_19_bt_status30b";
	case 0x1A:
		return "rx_1a_ignore";
	case 0x1B:
		return "rx_1b_copy7";
	case 0x1C:
		return "rx_1c_copy12";
	case 0x1D:
		return "rx_1d_copy6";
	case 0x1E:
		return "rx_1e_copy20";
	case 0x1F:
		return "rx_1f_bt_mac";
	case 0x30:
		return "rx_30_metadata";
	case 0x31:
		return "rx_31_metadata";
	case 0x32:
		return "rx_32_metadata";
	case 0x33:
		return "rx_33_word";
	case 0x34:
		return "rx_34_word";
	case 0x40:
		return "rx_40_words";
	case 0x41:
		return "rx_41_kadc_max";
	case 0x42:
		return "rx_42_triples";
	case 0x50:
		return "rx_50_word_flag";
	default:
		return "rx_unknown";
	}
}

const char *zcd_mcu_tx_name(uint8_t command)
{
	switch (command) {
	case 0x0F:
		return "tx_0f_clock_path_request";
	case 0x80:
		return "tx_80_calendar_time";
	case 0x81:
		return "tx_81_v733";
	case 0x82:
		return "tx_82_host_request";
	case 0x83:
		return "tx_83_volume_zero";
	case 0x84:
		return "tx_84_volume_nonzero";
	case 0x85:
		return "tx_85_bt";
	case 0x86:
		return "tx_86_bt";
	case 0x87:
		return "tx_87_bt";
	case 0x88:
		return "tx_88_bt";
	case 0x8A:
		return "tx_8a_bt";
	case 0x8B:
		return "tx_8b_bt";
	case 0x8C:
		return "tx_8c_bt";
	case 0x8D:
		return "tx_8d_bt";
	case 0x8F:
		return "tx_8f_bt";
	case 0x90:
		return "tx_90_bt";
	case 0x91:
		return "tx_91_bt";
	case 0x92:
		return "tx_92_bt";
	case 0x93:
		return "tx_93_bt";
	case 0x94:
		return "tx_94_mode3";
	case 0x95:
		return "tx_95_bt";
	case 0x96:
		return "tx_96_line_in_entry";
	case 0x97:
		return "tx_97_line_in_exit";
	case 0x98:
		return "tx_98_host_request";
	case 0x99:
		return "tx_99_host_request";
	case 0x9A:
		return "tx_9a_host_request";
	case 0x9B:
		return "tx_9b";
	case 0x9C:
		return "tx_9c_steer";
	case 0x9D:
		return "tx_9d_key_ic";
	case 0x9E:
		return "tx_9e_steer";
	case 0x9F:
		return "tx_9f";
	case 0xA8:
		return "tx_a8_mirror_ui";
	case 0xA4:
		return "tx_a4_version_conditional";
	case 0xA9:
		return "tx_a9_kadc_reply";
	case 0xAA:
		return "tx_aa_table";
	case 0xB9:
		return "tx_b9_eq_gain";
	case 0xD0:
		return "tx_d0_shared_status";
	case 0xD2:
		return "tx_d2_two_bytes";
	default:
		return "tx_unknown";
	}
}

int zcd_mcu_is_aoap_id(uint16_t vid, uint16_t pid)
{
	if (vid != 0x18D1)
		return 0;
	return pid == 0x2D00 || pid == 0x2D01 || pid == 0x2D02 ||
	       pid == 0x2D03 || pid == 0x2D04 || pid == 0x2D05;
}

size_t zcd_mcu_build(uint8_t command, const uint8_t *payload, uint8_t length,
		     uint8_t *out, size_t max)
{
	size_t frame_len = (size_t)length + 5;
	size_t i;

	if (out == NULL || max < frame_len)
		return 0;
	if (length > 0 && payload == NULL)
		return 0;
	out[0] = ZCD_MCU_HDR0;
	out[1] = ZCD_MCU_HDR1;
	out[2] = length;
	out[3] = command;
	for (i = 0; i < length; i++)
		out[4 + i] = payload[i];
	out[frame_len - 1] = zcd_mcu_checksum(out + 2, (size_t)length + 2);
	return frame_len;
}

int zcd_mcu_decode_clock(const struct zcd_mcu_frame *frame, int *year,
			 int *month, int *day, int *hour, int *minute,
			 int *second)
{
	if (frame == NULL || frame->command != 0x12 || frame->length != 8)
		return 0;
	if (year)
		*year = ((int)frame->payload[0] << 8) | frame->payload[1];
	if (month)
		*month = frame->payload[2];
	if (day)
		*day = frame->payload[3];
	if (hour)
		*hour = frame->payload[5];
	if (minute)
		*minute = frame->payload[6];
	if (second)
		*second = frame->payload[7];
	return 1;
}

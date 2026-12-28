#include "zcd_aux_proto.h"

#include <stdio.h>
#include <string.h>

static int fail(const char *msg)
{
	fprintf(stderr, "FAIL %s\n", msg);
	return 1;
}

int main(void)
{
	uint8_t sp[4];
	uint8_t seq[ZCD_AUX_MAX_CMDS];
	int n;

	if (zcd_aux_vol_byte(0) != 0x3f)
		return fail("vol 0");
	if (zcd_aux_vol_byte(20) != 0x13)
		return fail("vol 20");
	if (zcd_aux_vol_byte(5) != 0x31)
		return fail("vol 5");
	if (zcd_aux_vol_byte(30) != 0x09)
		return fail("vol 30");
	if (zcd_aux_vol_byte(39) != 0x00)
		return fail("vol 39");
	if (zcd_aux_vol_byte(99) != 0x00)
		return fail("vol clamp");
	if (zcd_aux_bass_byte(0) != 0x67)
		return fail("bass 0");
	if (zcd_aux_treble_byte(0) != 0x77)
		return fail("treble 0");
	zcd_aux_speaker_bytes(15, 15, sp);
	if (sp[0] != 0x80 || sp[1] != 0xc0 || sp[2] != 0xa0 || sp[3] != 0xe0)
		return fail("speakers center");
	/* Replay the factory stack byte updates at 0xD64..0xDAC. */
	{
		int b, f, i;
		const uint8_t prefix[4] = {0x80, 0xc0, 0xa0, 0xe0};

		for (b = 0; b <= 30; ++b) {
			for (f = 0; f <= 30; ++f) {
				int raw[4] = {0};
				int index = b < 15 ? 2 : 0;

				raw[index] = raw[index + 1] = b < 15 ? 15 - b : b - 15;
				index = f < 15 ? 0 : 1;
				raw[index] += f < 15 ? 15 - f : f - 15;
				raw[index + 2] += f < 15 ? 15 - f : f - 15;
				zcd_aux_speaker_bytes(b, f, sp);
				for (i = 0; i < 4; ++i) {
					int code = raw[i] < 15 ? raw[i] << 1 : 31;

					if (sp[i] != (prefix[i] | code))
						return fail("factory speaker attenuation");
				}
			}
		}
	}
	if (zcd_aux_switch_byte(1, 0x00) != 0x40)
		return fail("switch loudness on");
	if (zcd_aux_switch_byte(0, 0x00) != 0x44)
		return fail("switch loudness off");
	if (zcd_aux_switch_byte(0, 0x49) != 0x4d)
		return fail("saved flag 0 media modifier");
	n = zcd_aux_mod_only(0x49, 0, seq, ZCD_AUX_MAX_CMDS);
	if (n != 1 || seq[0] != 0x4d)
		return fail("plan-mod saved flag 0");
	n = zcd_aux_speakers_only(0, 15, seq, ZCD_AUX_MAX_CMDS);
	if (n != 4)
		return fail("plan-speakers length");
	zcd_aux_speaker_bytes(0, 15, sp);
	if (seq[0] != sp[0] || seq[1] != sp[1] || seq[2] != sp[2] || seq[3] != sp[3])
		return fail("plan-speakers bal 0");
	if (ZCD_AUX_FACTORY_SRC != 0x49)
		return fail("factory src");

	n = zcd_aux_factory_init(ZCD_AUX_FACTORY_SRC, ZCD_AUX_FACTORY_VOL, seq,
				 ZCD_AUX_MAX_CMDS);
	if (n != 11)
		return fail("factory init length");
	if (seq[0] != 0x49 || seq[1] != 0x49)
		return fail("factory src writes");
	if (seq[2] != 0x80 || seq[3] != 0xc0 || seq[4] != 0xa0 || seq[5] != 0xe0)
		return fail("factory speakers");
	if (seq[6] != 0x67 || seq[7] != 0x77 || seq[8] != 0x13)
		return fail("factory tone/vol");
	if (seq[9] != 0x67 || seq[10] != 0x77)
		return fail("factory tone again");

	n = zcd_aux_factory_init(0x41, 30, seq, ZCD_AUX_MAX_CMDS);
	if (n != 11 || seq[0] != 0x41 || seq[1] != 0x41 || seq[8] != 0x09)
		return fail("aux source 0x41");
	n = zcd_aux_factory_init(0x50, 30, seq, ZCD_AUX_MAX_CMDS);
	if (n != 11 || seq[0] != 0x50 || seq[1] != 0x50 || seq[8] != 0x09)
		return fail("bt source 0x50");
	n = zcd_aux_factory_init(0x42, 30, seq, ZCD_AUX_MAX_CMDS);
	if (n != 11 || seq[0] != 0x42 || seq[1] != 0x42 || seq[8] != 0x09)
		return fail("fm source 0x42");

	n = zcd_aux_vol_only(20, seq, ZCD_AUX_MAX_CMDS);
	if (n != 1 || seq[0] != 0x13)
		return fail("vol only 20");
	n = zcd_aux_vol_only(30, seq, ZCD_AUX_MAX_CMDS);
	if (n != 1 || seq[0] != 0x09)
		return fail("vol only 30");

	n = zcd_aux_low_test(seq, ZCD_AUX_MAX_CMDS);
	if (n != 16)
		return fail("low test length");
	if (seq[0] != 0x3f || seq[5] != 0x49 || seq[13] != 0x31)
		return fail("low test bytes");

	n = zcd_aux_bt_raw(20, seq, ZCD_AUX_MAX_CMDS);
	if (n != 11 || seq[0] != 0x50 || seq[8] != 0x13)
		return fail("bt raw");
	n = zcd_aux_bt_factory(20, seq, ZCD_AUX_MAX_CMDS);
	if (n != 12 || seq[0] != 0x50 || seq[1] != 0x50)
		return fail("bt factory length");
	if (seq[2] != 0x80 || seq[3] != 0xc0 || seq[4] != 0xa0 || seq[5] != 0xe0)
		return fail("bt factory speakers");
	if (seq[8] != 0x13 || seq[11] != 0x54)
		return fail("bt factory modifier");
	if (zcd_aux_switch_byte(0, 0x50) != 0x54)
		return fail("saved flag 0 bluetooth modifier");
	n = zcd_aux_media_factory(20, seq, ZCD_AUX_MAX_CMDS);
	if (n != 12 || seq[0] != 0x49 || seq[1] != 0x49)
		return fail("media factory length");
	if (seq[8] != 0x13 || seq[11] != 0x4d)
		return fail("media factory modifier");
	n = zcd_aux_fm_factory(20, seq, ZCD_AUX_MAX_CMDS);
	if (n != 12 || seq[0] != 0x42 || seq[11] != 0x46)
		return fail("fm factory modifier");
	if (zcd_aux_switch_byte(0, 0x49) != 0x4d)
		return fail("saved flag 0 media modifier");
	n = zcd_aux_vol_only(20, seq, ZCD_AUX_MAX_CMDS);
	if (n != 1 || seq[0] != 0x13)
		return fail("vol only cannot restore speakers");
	n = zcd_aux_mute(seq, ZCD_AUX_MAX_CMDS);
	if (n != 5 || seq[1] != 0x9f || seq[4] != 0xff)
		return fail("mute leaves speakers max");

	printf("all aux proto tests passed\n");
	return 0;
}

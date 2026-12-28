#include "zcd_aux_proto.h"

/* Packed AuxDevice.drv data: UI volume 0..39 -> chip attenuation. */
static const uint8_t zcd_aux_vol_tab[40] = {
	0x3f, 0x3c, 0x39, 0x36, 0x33, 0x31, 0x2f, 0x2d, 0x2b, 0x29,
	0x27, 0x25, 0x23, 0x20, 0x1f, 0x1d, 0x1b, 0x19, 0x17, 0x15,
	0x13, 0x12, 0x11, 0x10, 0x0f, 0x0e, 0x0d, 0x0c, 0x0b, 0x0a,
	0x09, 0x08, 0x07, 0x06, 0x05, 0x04, 0x03, 0x02, 0x01, 0x00
};

/* AuxDevice.drv file table at 0x1e50. Index is step+7 for -7..7. */
static const uint8_t zcd_aux_tone_tab[16] = {
	0x00, 0x01, 0x02, 0x03, 0x04, 0x05, 0x06, 0x07,
	0x0e, 0x0d, 0x0c, 0x0b, 0x0a, 0x09, 0x08, 0x00
};

/* AuxDevice.drv EQ table at 0x1e48, applied by ioctl 6 at 0xB84.
 * Pairs are bass and treble for User, Classic, Rock and Pop. */
static const uint8_t zcd_aux_eq_tab[ZCD_AUX_EQ_COUNT][2] = {
	{ 0, 0 }, { 3, 1 }, { 4, 6 }, { 0, 4 }
};

uint8_t zcd_aux_clamp_vol(int ui)
{
	if (ui < 0)
		return 0;
	if (ui > ZCD_AUX_UI_VOL_MAX)
		return ZCD_AUX_UI_VOL_MAX;
	return (uint8_t)ui;
}

uint8_t zcd_aux_vol_byte(int ui)
{
	return zcd_aux_vol_tab[zcd_aux_clamp_vol(ui)];
}

static int clamp_tone(int step)
{
	if (step < -7)
		return -7;
	if (step > 7)
		return 7;
	return step;
}

uint8_t zcd_aux_bass_byte(int step)
{
	return (uint8_t)(0x60 | zcd_aux_tone_tab[clamp_tone(step) + 7]);
}

uint8_t zcd_aux_treble_byte(int step)
{
	return (uint8_t)(0x70 | zcd_aux_tone_tab[clamp_tone(step) + 7]);
}

/* Factory group path 0xD4C -> 0xBC8. Each step below 15 counts twice.
 * At 15 or above the group routine selects maximum attenuation. */
static uint8_t speaker_attenuation(int steps)
{
	return steps >= 15 ? 0x1f : (uint8_t)(steps * 2);
}

void zcd_aux_speaker_bytes(int bal, int fad, uint8_t out[4])
{
	int first, second, even, odd;

	if (bal < 0)
		bal = 0;
	if (bal > 30)
		bal = 30;
	if (fad < 0)
		fad = 0;
	if (fad > 30)
		fad = 30;

	first = bal > 15 ? bal - 15 : 0;
	second = bal < 15 ? 15 - bal : 0;
	even = fad < 15 ? 15 - fad : 0;
	odd = fad > 15 ? fad - 15 : 0;
	out[0] = (uint8_t)(0x80 | speaker_attenuation(first + even));
	out[1] = (uint8_t)(0xc0 | speaker_attenuation(first + odd));
	out[2] = (uint8_t)(0xa0 | speaker_attenuation(second + even));
	out[3] = (uint8_t)(0xe0 | speaker_attenuation(second + odd));
}

int zcd_aux_base_source(uint8_t src)
{
	/* Desktop 0x8408 accepts only these and caches the base byte. */
	return src == 0x41 || src == 0x42 || src == 0x43 || src == 0x49 || src == 0x50;
}

uint8_t zcd_aux_switch_byte(int loudness_on, uint8_t src)
{
	/* Bit 2 is the loudness bit, so a modified byte is reduced to its base. */
	uint8_t base = (uint8_t)(src & ~0x04);

	if (loudness_on)
		return (uint8_t)(base | 0x40);
	return (uint8_t)(base | 0x44);
}

static int put(uint8_t *out, int max, int n, uint8_t b)
{
	if (n < max)
		out[n] = b;
	return n + 1;
}

int zcd_aux_factory_init(uint8_t src, int ui_vol, uint8_t *out, int max)
{
	uint8_t sp[4];
	int bass = zcd_aux_eq_tab[0][0];
	int treble = zcd_aux_eq_tab[0][1];
	int n = 0;

	/* 0xf20: state+2 is 0 at first open, so write the source twice. */
	n = put(out, max, n, src);
	n = put(out, max, n, src);
	zcd_aux_speaker_bytes(ZCD_AUX_FACTORY_BAL, ZCD_AUX_FACTORY_FAD, sp);
	n = put(out, max, n, sp[0]);
	n = put(out, max, n, sp[1]);
	n = put(out, max, n, sp[2]);
	n = put(out, max, n, sp[3]);
	n = put(out, max, n, zcd_aux_bass_byte(bass));
	n = put(out, max, n, zcd_aux_treble_byte(treble));
	n = put(out, max, n, zcd_aux_vol_byte(ui_vol));
	n = put(out, max, n, zcd_aux_bass_byte(bass));
	n = put(out, max, n, zcd_aux_treble_byte(treble));
	return n;
}

int zcd_aux_vol_only(int ui_vol, uint8_t *out, int max)
{
	return put(out, max, 0, zcd_aux_vol_byte(ui_vol));
}

int zcd_aux_mod_only(uint8_t src, int loudness_on, uint8_t *out, int max)
{
	return put(out, max, 0, zcd_aux_switch_byte(loudness_on, src));
}

int zcd_aux_bass_only(int step, uint8_t *out, int max)
{
	return put(out, max, 0, zcd_aux_bass_byte(step));
}

int zcd_aux_treble_only(int step, uint8_t *out, int max)
{
	return put(out, max, 0, zcd_aux_treble_byte(step));
}

int zcd_aux_eq_only(int preset, uint8_t *out, int max)
{
	int n;

	if (preset < 0 || preset >= ZCD_AUX_EQ_COUNT)
		return 0;
	n = put(out, max, 0, zcd_aux_bass_byte(zcd_aux_eq_tab[preset][0]));
	return put(out, max, n, zcd_aux_treble_byte(zcd_aux_eq_tab[preset][1]));
}

int zcd_aux_speakers_only(int bal, int fad, uint8_t *out, int max)
{
	uint8_t sp[4];
	int n = 0;

	zcd_aux_speaker_bytes(bal, fad, sp);
	n = put(out, max, n, sp[0]);
	n = put(out, max, n, sp[1]);
	n = put(out, max, n, sp[2]);
	n = put(out, max, n, sp[3]);
	return n;
}

int zcd_aux_mute(uint8_t *out, int max)
{
	int n = 0;

	n = put(out, max, n, 0x3f);
	n = put(out, max, n, 0x9f);
	n = put(out, max, n, 0xbf);
	n = put(out, max, n, 0xdf);
	n = put(out, max, n, 0xff);
	return n;
}

int zcd_aux_low_test(uint8_t *out, int max)
{
	uint8_t mute[8];
	uint8_t init[ZCD_AUX_MAX_CMDS];
	int nm = zcd_aux_mute(mute, 8);
	int ni = zcd_aux_factory_init(ZCD_AUX_FACTORY_SRC, ZCD_AUX_TEST_VOL, init,
				     ZCD_AUX_MAX_CMDS);
	int n = 0;
	int i;

	for (i = 0; i < nm; i++)
		n = put(out, max, n, mute[i]);
	for (i = 0; i < ni; i++)
		n = put(out, max, n, init[i]);
	return n;
}

int zcd_aux_bt_raw(int ui_vol, uint8_t *out, int max)
{
	return zcd_aux_factory_init(ZCD_AUX_BT_SRC, ui_vol, out, max);
}

int zcd_aux_bt_factory(int ui_vol, uint8_t *out, int max)
{
	int n = zcd_aux_bt_raw(ui_vol, out, max);

	/* Desktop 0x8408 always follows ioctl 4 with record-10 byte 4 ioctl 9.
	 * Both saved copies store flag 0, so the Bluetooth byte is 0x50|0x44. */
	return put(out, max, n, zcd_aux_switch_byte(0, ZCD_AUX_BT_SRC));
}

int zcd_aux_media_factory(int ui_vol, uint8_t *out, int max)
{
	int n = zcd_aux_factory_init(ZCD_AUX_FACTORY_SRC, ui_vol, out, max);

	/* A65A0C selects 0x49. D8408 then D8484 ioctl 9. Saved flag 0
	 * writes 0x49|0x44 = 0x4D. A94610 is the optional boot-logo path. */
	return put(out, max, n, zcd_aux_switch_byte(0, ZCD_AUX_FACTORY_SRC));
}

int zcd_aux_fm_factory(int ui_vol, uint8_t *out, int max)
{
	int n = zcd_aux_factory_init(0x42, ui_vol, out, max);

	return put(out, max, n, zcd_aux_switch_byte(0, 0x42));
}

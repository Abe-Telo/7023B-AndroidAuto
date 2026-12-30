/* Factory KEY_IC panel table for this radio (key_para.panel_key=0).
 * KEY_IC RX 0x10/0x11: payload types 0 and 1 both use the table chosen by
 * panel_key at 0xE0A04868. Profile 0 is 32 words at 0xE0A03BC0.
 * 0xE0A03940 belongs to panel_key profile 1 and is not used on this radio.
 */
#ifndef ZCD_PANEL_TABLE_H
#define ZCD_PANEL_TABLE_H

#define ZCD_PANEL_INDEX_N 32
#define ZCD_PANEL_TYPE_N 2

static const unsigned zcd_factory_map[ZCD_PANEL_INDEX_N] __attribute__((unused)) = {
	0x223, 0x22f, 0x212, 0x215, 0x216, 0, 0, 0x20c,
	0x20d, 0x229, 0x217, 0x224, 0x223, 0x22b, 0, 0,
	0, 0x22f, 0x202, 0x215, 0x216, 0x206, 0x207, 0x229,
	0x225, 0x223, 0x218, 0x211, 0x211, 0, 0, 0x22a
};

static unsigned zcd_factory_host(unsigned char type, unsigned char index) __attribute__((unused));
static unsigned zcd_factory_host(unsigned char type, unsigned char index)
{
	if (type >= ZCD_PANEL_TYPE_N || index >= ZCD_PANEL_INDEX_N)
		return 0;
	return zcd_factory_map[index];
}

#endif

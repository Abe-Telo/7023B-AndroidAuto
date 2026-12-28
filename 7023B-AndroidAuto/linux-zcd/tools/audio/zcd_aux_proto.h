/* Factory AuxDevice protocol for ZCD7106.
 * TWI0 7-bit slave 0x44, write address byte 0x88, one command byte.
 * Command encoding matches the PT2313/TDA7313 map recovered from
 * AuxDevice.drv. The chip mark is unread. This library encodes bytes.
 * It does not open I2C unless the caller asks the apply helper to do so.
 */
#ifndef ZCD_AUX_PROTO_H
#define ZCD_AUX_PROTO_H

#include <stddef.h>
#include <stdint.h>

#define ZCD_AUX_SLAVE 0x44
#define ZCD_AUX_WRITE_ADDR 0x88
#define ZCD_AUX_UI_VOL_MAX 0x27
#define ZCD_AUX_FACTORY_VOL 20
#define ZCD_AUX_FACTORY_SRC 0x49
#define ZCD_AUX_FACTORY_BAL 15
#define ZCD_AUX_FACTORY_FAD 15
#define ZCD_AUX_TEST_VOL 5
#define ZCD_AUX_MAX_CMDS 16
#define ZCD_AUX_BT_SRC 0x50
#define ZCD_AUX_BT_FACTORY_MOD 0x54
#define ZCD_AUX_EQ_COUNT 4

uint8_t zcd_aux_clamp_vol(int ui);
uint8_t zcd_aux_vol_byte(int ui);
uint8_t zcd_aux_bass_byte(int step);
uint8_t zcd_aux_treble_byte(int step);
void zcd_aux_speaker_bytes(int bal, int fad, uint8_t out[4]);
/* True for the five unmodified factory source bytes. */
int zcd_aux_base_source(uint8_t src);
uint8_t zcd_aux_switch_byte(int loudness_on, uint8_t src);

/* Factory ioctl 7 bass, ioctl 8 treble and ioctl 6 EQ preset. */
int zcd_aux_bass_only(int step, uint8_t *out, int max);
int zcd_aux_treble_only(int step, uint8_t *out, int max);
int zcd_aux_eq_only(int preset, uint8_t *out, int max);

/* Factory open/init from AuxDevice.drv 0xf20 with packed defaults. */
int zcd_aux_factory_init(uint8_t src, int ui_vol, uint8_t *out, int max);

/* Factory ioctl 5 volume byte only. Does not rewrite source or tone. */
int zcd_aux_vol_only(int ui_vol, uint8_t *out, int max);

/* Mute: volume 0x3F and all speakers 0x1F. */
int zcd_aux_mute(uint8_t *out, int max);

/* Factory ioctl 9 modifier. Saved flag 0 selects loudness off: src|0x44. */
int zcd_aux_mod_only(uint8_t src, int loudness_on, uint8_t *out, int max);

/* Factory speaker group from balance and fade. Does not rewrite source. */
int zcd_aux_speakers_only(int bal, int fad, uint8_t *out, int max);

/* Controlled low-volume cabin test: mute, factory init at UI volume 5. */
int zcd_aux_low_test(uint8_t *out, int max);

/* Factory Bluetooth restore: first-open source 0x50, then ioctl 9 with
 * saved flag 0, which writes 0x54. Does not send MCU bytes. */
int zcd_aux_bt_factory(int ui_vol, uint8_t *out, int max);

/* Same restore with raw source 0x50 and no modifier. One-variable stage. */
int zcd_aux_bt_raw(int ui_vol, uint8_t *out, int max);

/* Factory media: first-open source 0x49, then ioctl 9 with saved flag 0,
 * which writes 0x4D. Music handler A65A0C then A65A1C. Does not send MCU. */
int zcd_aux_media_factory(int ui_vol, uint8_t *out, int max);

/* Factory FM restore: source 0x42 then ioctl 9 saved-flag-0 modifier. */
int zcd_aux_fm_factory(int ui_vol, uint8_t *out, int max);

#endif

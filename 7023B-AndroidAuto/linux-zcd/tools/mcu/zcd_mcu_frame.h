/* Listen-only factory MCU frame helpers for ZCD7106.
 * Frame: 55 AA | length | command | payload | checksum
 * length is the payload length.
 * checksum is the two's complement of the sum of bytes from length
 * through the payload. Header 55 AA is not in that sum.
 * This library does not open a UART and does not transmit bytes.
 */
#ifndef ZCD_MCU_FRAME_H
#define ZCD_MCU_FRAME_H

#include <stddef.h>
#include <stdint.h>

#define ZCD_MCU_HDR0 0x55
#define ZCD_MCU_HDR1 0xAA
#define ZCD_MCU_MAX_PAYLOAD 255
#define ZCD_MCU_MAX_FRAME (ZCD_MCU_MAX_PAYLOAD + 5)

struct zcd_mcu_frame {
	uint8_t length;
	uint8_t command;
	uint8_t payload[ZCD_MCU_MAX_PAYLOAD];
	uint8_t checksum;
	size_t frame_len;
};

uint8_t zcd_mcu_checksum(const uint8_t *from_length, size_t n);
int zcd_mcu_checksum_ok(const uint8_t *frame, size_t len);
int zcd_mcu_parse(const uint8_t *frame, size_t len, struct zcd_mcu_frame *out);
size_t zcd_mcu_find(const uint8_t *data, size_t len, size_t start,
		    struct zcd_mcu_frame *out, int *checksum_ok);
const char *zcd_mcu_rx_name(uint8_t command);
/* For checksum-validated input only. No device access or reply generation. */
int zcd_mcu_format_status(const struct zcd_mcu_frame *frame, char *buf, size_t size);
int zcd_mcu_known_rx(uint8_t command);
const char *zcd_mcu_tx_name(uint8_t command);
int zcd_mcu_is_aoap_id(uint16_t vid, uint16_t pid);
size_t zcd_mcu_build(uint8_t command, const uint8_t *payload, uint8_t length,
		     uint8_t *out, size_t max);
int zcd_mcu_decode_clock(const struct zcd_mcu_frame *frame, int *year,
			 int *month, int *day, int *hour, int *minute,
			 int *second);

#endif

# Host or target build for the AuxDevice 0x44 helper.
# Default zcd-aux run is dry-run and does not open I2C.

CC ?= gcc
CFLAGS ?= -std=c99 -Wall -Wextra -Werror -O2

.PHONY: all test arm clean

all: zcd-aux test_zcd_aux_proto

zcd-aux: zcd-aux.c zcd_aux_proto.c zcd_aux_proto.h
	$(CC) $(CFLAGS) -o $@ zcd-aux.c zcd_aux_proto.c

test_zcd_aux_proto: test_zcd_aux_proto.c zcd_aux_proto.c zcd_aux_proto.h
	$(CC) $(CFLAGS) -o $@ test_zcd_aux_proto.c zcd_aux_proto.c

test: test_zcd_aux_proto
	./test_zcd_aux_proto
	python3 test_factory_audio.py
	python3 test_standby.py
	/usr/bin/python3 test_display_gpio.py
	@if [ -f /work/wt-drm29-da59/7023B-AndroidAuto/firmware/original/spi-original.bin ]; then \
		/usr/bin/python3 -B audit_uart_variants.py /work/wt-drm29-da59/7023B-AndroidAuto/firmware/original/spi-original.bin /src/output/mcu-re/uart_com/uart_com.drv; \
		/usr/bin/python3 -B audit_factory_startup.py /work/wt-drm29-da59/7023B-AndroidAuto/firmware/original/spi-original.bin /src/output/mcu-re/uart_com/uart_com.drv /work/wt-drm29-da59/7023B-AndroidAuto/firmware/extracted/apps/app_root.axf.sec0.dec; \
		/usr/bin/python3 -B audit_v733_extended.py /work/wt-drm29-da59/7023B-AndroidAuto/firmware/original/spi-original.bin; \
		/usr/bin/python3 -B audit_d0_consumers.py /work/wt-drm29-da59/7023B-AndroidAuto/firmware/original/spi-original.bin /work/wt-drm29-da59/7023B-AndroidAuto/firmware/extracted; \
	elif [ -f /original/spi-original.bin ]; then \
		/usr/bin/python3 -B audit_uart_variants.py /original/spi-original.bin /src/output/mcu-re/uart_com/uart_com.drv; \
		/usr/bin/python3 -B audit_factory_startup.py /original/spi-original.bin /src/output/mcu-re/uart_com/uart_com.drv /extracted/apps/app_root.axf.sec0.dec; \
		/usr/bin/python3 -B audit_v733_extended.py /original/spi-original.bin; \
		/usr/bin/python3 -B audit_d0_consumers.py /original/spi-original.bin /extracted; \
	else \
		echo "SKIP firmware audits; SPI backup is not mounted"; \
	fi

arm: zcd-aux.c zcd_aux_proto.c zcd_aux_proto.h
	$(ARM_CC) $(CFLAGS) -o zcd-aux.arm zcd-aux.c zcd_aux_proto.c

clean:
	rm -f zcd-aux test_zcd_aux_proto zcd-aux.arm

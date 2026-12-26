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

arm: zcd-aux.c zcd_aux_proto.c zcd_aux_proto.h
	$(ARM_CC) $(CFLAGS) -o zcd-aux.arm zcd-aux.c zcd_aux_proto.c

clean:
	rm -f zcd-aux test_zcd_aux_proto zcd-aux.arm

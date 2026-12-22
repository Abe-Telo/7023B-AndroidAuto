# Host or target build for the RAM-resident diagnostic finish helper.
# Does not write the SD card.

CC ?= gcc
CFLAGS ?= -std=c99 -Wall -Wextra -Werror -O2

.PHONY: all arm test clean

all: zcd-ram-finish

zcd-ram-finish: zcd-ram-finish.c
	$(CC) $(CFLAGS) -o $@ zcd-ram-finish.c

arm: zcd-ram-finish.c
	$(ARM_CC) $(CFLAGS) -static -o zcd-ram-finish.arm zcd-ram-finish.c

test: zcd-ram-finish
	./zcd-ram-finish --host-test
	./zcd-ram-finish --host-test --simulate-fail | grep -q 'DO NOT REMOVE THE SD CARD'

clean:
	rm -f zcd-ram-finish zcd-ram-finish.arm

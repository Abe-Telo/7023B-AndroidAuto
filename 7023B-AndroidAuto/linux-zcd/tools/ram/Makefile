# Host or target build for the RAM-resident diagnostic finish helper.
# Does not write the SD card.

CC ?= gcc
CFLAGS ?= -std=c99 -Wall -Wextra -Werror -O2

.PHONY: all arm test test-save-child clean

all: zcd-ram-finish zcd-ram-init

zcd-ram-finish: zcd-ram-finish.c
	$(CC) $(CFLAGS) -o $@ zcd-ram-finish.c

zcd-ram-init: zcd-ram-init.c
	$(CC) $(CFLAGS) -o $@ zcd-ram-init.c

arm: zcd-ram-finish.c zcd-ram-init.c
	$(ARM_CC) $(CFLAGS) -static -o zcd-ram-finish.arm zcd-ram-finish.c
	$(ARM_CC) $(CFLAGS) -static -o zcd-ram-init.arm zcd-ram-init.c

test: zcd-ram-finish zcd-ram-init
	./zcd-ram-finish --host-test
	./zcd-ram-finish --host-test --simulate-fail | grep -q 'DO NOT REMOVE THE SD CARD'
	./zcd-ram-finish --host-test --simulate-fail | grep -q 'FAIL umount /oldroot errno=16'
	./zcd-ram-init --host-test | grep -q 'ram init is pid 1 from RAM'

test-save-child: test_save_child.c zcd-ram-init.c
	$(CC) $(CFLAGS) -o test_save_child test_save_child.c
	./test_save_child

clean:
	rm -f zcd-ram-finish zcd-ram-finish.arm zcd-ram-init zcd-ram-init.arm test_save_child

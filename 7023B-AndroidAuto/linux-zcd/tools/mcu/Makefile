# Host or target build for the listen-only MCU parser.
# Does not transmit UART bytes.

CC ?= gcc
CFLAGS ?= -std=c99 -Wall -Wextra -Werror -O2

.PHONY: all test test-replay test-history arm clean

all: zcd-mcu-parse test_zcd_mcu_frame zcd-uart-listen zcd-mcu-svc

zcd-mcu-parse: zcd-mcu-parse.c zcd_mcu_frame.c zcd_mcu_frame.h
	$(CC) $(CFLAGS) -o $@ zcd-mcu-parse.c zcd_mcu_frame.c

zcd-uart-listen: zcd-uart-listen.c zcd_mcu_frame.c zcd_mcu_frame.h
	$(CC) $(CFLAGS) -o $@ zcd-uart-listen.c zcd_mcu_frame.c

zcd-mcu-svc: zcd-mcu-svc.c zcd_mcu_frame.c zcd_mcu_frame.h ../ui/zcd_panel_table.h
	$(CC) $(CFLAGS) -o $@ zcd-mcu-svc.c zcd_mcu_frame.c

test_zcd_mcu_frame: test_zcd_mcu_frame.c zcd_mcu_frame.c zcd_mcu_frame.h
	$(CC) $(CFLAGS) -o $@ test_zcd_mcu_frame.c zcd_mcu_frame.c

test: test_zcd_mcu_frame
	./test_zcd_mcu_frame

test-replay: zcd-mcu-svc
	python3 test_replay.py

test-history:
	python3 -m unittest test_rx_history.py

arm: zcd-mcu-parse.c zcd-uart-listen.c zcd-mcu-svc.c zcd_mcu_frame.c zcd_mcu_frame.h
	$(ARM_CC) $(CFLAGS) -static -o zcd-mcu-parse.arm zcd-mcu-parse.c zcd_mcu_frame.c
	$(ARM_CC) $(CFLAGS) -static -o zcd-uart-listen.arm zcd-uart-listen.c zcd_mcu_frame.c
	$(ARM_CC) $(CFLAGS) -static -o zcd-mcu-svc.arm zcd-mcu-svc.c zcd_mcu_frame.c

clean:
	rm -f zcd-mcu-parse test_zcd_mcu_frame zcd-mcu-parse.arm zcd-uart-listen zcd-uart-listen.arm \
		zcd-mcu-svc zcd-mcu-svc.arm

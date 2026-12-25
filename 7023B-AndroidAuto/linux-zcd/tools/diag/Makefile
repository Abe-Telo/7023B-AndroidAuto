# Host or target build for diagnostic menu helpers.
# Does not transmit UART bytes.

CC ?= gcc
CFLAGS ?= -std=c99 -Wall -Wextra -Werror -O2

.PHONY: all arm clean

all: zcd-touch-choice zcd-uart-map zcd-fb-menu zcd-reg

zcd-touch-choice: zcd-touch-choice.c
	$(CC) $(CFLAGS) -o $@ zcd-touch-choice.c

zcd-uart-map: zcd-uart-map.c
	$(CC) $(CFLAGS) -o $@ zcd-uart-map.c

zcd-fb-menu: zcd-fb-menu.c
	$(CC) $(CFLAGS) -o $@ zcd-fb-menu.c

zcd-reg: zcd-reg.c
	$(CC) $(CFLAGS) -o $@ zcd-reg.c

arm: zcd-touch-choice.c zcd-uart-map.c zcd-fb-menu.c zcd-reg.c
	$(ARM_CC) $(CFLAGS) -static -o zcd-touch-choice.arm zcd-touch-choice.c
	$(ARM_CC) $(CFLAGS) -static -o zcd-uart-map.arm zcd-uart-map.c
	$(ARM_CC) $(CFLAGS) -static -o zcd-fb-menu.arm zcd-fb-menu.c
	$(ARM_CC) $(CFLAGS) -static -o zcd-reg.arm zcd-reg.c

clean:
	rm -f zcd-touch-choice zcd-touch-choice.arm zcd-uart-map zcd-uart-map.arm \
		zcd-fb-menu zcd-fb-menu.arm zcd-reg zcd-reg.arm

# Host or target build for the diagnostic menu touch helper.
# Does not transmit UART bytes.

CC ?= gcc
CFLAGS ?= -std=c99 -Wall -Wextra -Werror -O2

.PHONY: all arm clean

all: zcd-touch-choice

zcd-touch-choice: zcd-touch-choice.c
	$(CC) $(CFLAGS) -o $@ zcd-touch-choice.c

arm: zcd-touch-choice.c
	$(ARM_CC) $(CFLAGS) -static -o zcd-touch-choice.arm zcd-touch-choice.c

clean:
	rm -f zcd-touch-choice zcd-touch-choice.arm

# Host or target build for the QN8035 helper.
# Default zcd-fm run is dry-run and does not open I2C.

CC ?= gcc
CFLAGS ?= -std=c99 -Wall -Wextra -Werror -O2

.PHONY: all arm clean

all: zcd-fm

zcd-fm: zcd-fm.c
	$(CC) $(CFLAGS) -o $@ zcd-fm.c

arm: zcd-fm.c
	$(ARM_CC) $(CFLAGS) -o zcd-fm.arm zcd-fm.c

clean:
	rm -f zcd-fm zcd-fm.arm

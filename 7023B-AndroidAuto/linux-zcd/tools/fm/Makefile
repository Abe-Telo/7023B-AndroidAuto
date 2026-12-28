# Host or target build for the QN8035 helper.
# Default zcd-fm run is dry-run and does not open I2C.

CC ?= gcc
CFLAGS ?= -std=c99 -Wall -Wextra -Werror -O2

.PHONY: all arm tuner-arm clean

all: zcd-fm

zcd-fm-tuner: zcd-fm-tuner.c zcd-fm.c
	$(CC) $(CFLAGS) -DZCD_FM_MODEL -o $@ zcd-fm-tuner.c

tuner-arm: zcd-fm-tuner.c zcd-fm.c
	$(ARM_CC) $(CFLAGS) -o zcd-fm-tuner.arm zcd-fm-tuner.c

zcd-fm: zcd-fm.c
	$(CC) $(CFLAGS) -o $@ zcd-fm.c

arm: zcd-fm.c
	$(ARM_CC) $(CFLAGS) -o zcd-fm.arm zcd-fm.c

clean:
	rm -f zcd-fm zcd-fm.arm zcd-fm-tuner zcd-fm-tuner.arm

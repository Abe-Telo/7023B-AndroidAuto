# Host or ARM build for the Highlander production interface.
# Does not transmit UART bytes.

CC ?= gcc
CFLAGS ?= -std=c99 -Wall -Wextra -Werror -O2

.PHONY: all arm font clean

all: font zcd-highlander

font: zcd_font.h

zcd_font.h: make_font.py
	python3 make_font.py

zcd-highlander: zcd-highlander.c zcd_draw.c zcd_draw.h local_clock.h media_files.h zcd_font.h zcd_panel.h zcd_panel_table.h
	$(CC) $(CFLAGS) -o $@ zcd-highlander.c zcd_draw.c -lm

arm: font zcd-highlander.c zcd_draw.c local_clock.h media_files.h zcd_panel.h
	$(ARM_CC) $(CFLAGS) -static -o zcd-highlander.arm zcd-highlander.c zcd_draw.c -lm

clean:
	rm -f zcd-highlander zcd-highlander.arm zcd_font.h

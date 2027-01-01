# Host or ARM build for the Highlander production interface.
# Does not transmit UART bytes.

CC ?= gcc
CFLAGS ?= -std=c99 -Wall -Wextra -Werror -O2

.PHONY: all arm font clean

all: font zcd-highlander

font: zcd_font.h

zcd_font.h: make_font.py
	python3 make_font.py

# Embed whenever a packaged ZRGB is present. Do not depend on an unset env var.
define embed_art
	art="$${ZCD_HIGHLANDER_ART:-}"; \
	if [ -z "$$art" ]; then \
		for c in highlander.zrgb "$$PWD/highlander.zrgb" \
			/work/f1c200s-linux-zcd/output/0107r3/highlander.zrgb \
			/work/f1c200s-linux-zcd/output/0107r2/highlander.zrgb \
			/usr/share/zcd/highlander.zrgb; do \
			[ -f "$$c" ] && art="$$c" && break; \
		done; \
	fi; \
	if [ -n "$$art" ] && [ -f "$$art" ]; then \
		python3 embed_home.py "$$art" > home_art.inc; \
		flag=-DZCD_BUILTIN_ART; \
	else \
		flag=; \
	fi
endef

zcd-highlander: zcd-highlander.c zcd_draw.c zcd_draw.h local_clock.h wifi_probe.h network.h media_files.h zcd_font.h zcd_panel.h zcd_panel_table.h zcd_touchq.h ../projection/aa-session.h
	@set -e; flag=; $(embed_art); \
	$(CC) $(CFLAGS) $$flag -o $@ zcd-highlander.c zcd_draw.c -lm
	rm -f home_art.inc

arm: font zcd-highlander.c zcd_draw.c local_clock.h wifi_probe.h network.h media_files.h zcd_panel.h zcd_touchq.h ../projection/aa-session.h
	@set -e; flag=; $(embed_art); \
	$(ARM_CC) $(CFLAGS) $$flag -static -o zcd-highlander.arm zcd-highlander.c zcd_draw.c -lm
	rm -f home_art.inc

clean:
	rm -f zcd-highlander zcd-highlander.arm zcd_font.h home_art.inc

# Host or target build for diagnostic menu helpers.
# Does not transmit UART bytes.

CC ?= gcc
CFLAGS ?= -std=c99 -Wall -Wextra -Werror -O2

.DEFAULT_GOAL := all
.PHONY: all arm clean test-drain test-arm-sync

# Point TINYALSA_SRC at an unpacked TinyALSA 2.0.0 tree.
test-arm-sync: test_arm_sync_ptr.c zcd-play.c
	test -f "$(TINYALSA_SRC)/src/pcm.c"
	$(CC) -std=gnu99 -O2 -ffunction-sections -Wl,--gc-sections -Itinyalsa-compat -I$(TINYALSA_SRC)/src -I$(TINYALSA_SRC)/include -o $@ test_arm_sync_ptr.c
	./test-arm-sync

TINYALSA_INC ?= ../../output/host/arm-buildroot-linux-gnueabi/sysroot/usr/include
TINYALSA_LIB ?= ../../output/target/lib

all: zcd-touch-choice zcd-uart-map zcd-fb-menu zcd-reg zcd-input-watch zcd-cam-preview zcd-pcm-snap zcd-play zcd-panel-svc

zcd-touch-choice: zcd-touch-choice.c ../ui/zcd_touchq.h
	$(CC) $(CFLAGS) -DZCD_TOUCHQ_PUBLISH -o $@ zcd-touch-choice.c

zcd-uart-map: zcd-uart-map.c
	$(CC) $(CFLAGS) -o $@ zcd-uart-map.c

zcd-fb-menu: zcd-fb-menu.c
	$(CC) $(CFLAGS) -o $@ zcd-fb-menu.c

zcd-reg: zcd-reg.c
	$(CC) $(CFLAGS) -DZCD_REG_HOST -o $@ zcd-reg.c

zcd-input-watch: zcd-input-watch.c zcd_angle.h zcd_camsteer.h
	$(CC) $(CFLAGS) -o $@ zcd-input-watch.c

zcd-cam-preview: zcd-cam-preview.c
	$(CC) $(CFLAGS) -o $@ zcd-cam-preview.c

zcd-pcm-snap: zcd-pcm-snap.c
	$(CC) $(CFLAGS) -o $@ zcd-pcm-snap.c

zcd-play: zcd-play.c
	$(CC) $(CFLAGS) -DZCD_PLAY_HOST -o $@ zcd-play.c

zcd-panel-svc: zcd-panel-svc.c ../ui/zcd_panel.h
	$(CC) $(CFLAGS) -o $@ zcd-panel-svc.c

test-drain: test_real_drain.c zcd-play.c
	$(CC) $(CFLAGS) -ffunction-sections -Wl,--gc-sections -I/usr/include -I. -Itinyalsa-compat -I$(TINYALSA_INC) -o $@ test_real_drain.c
	./test-drain

arm: zcd-touch-choice.c zcd-uart-map.c zcd-fb-menu.c zcd-reg.c zcd-input-watch.c zcd-cam-preview.c zcd-pcm-snap.c zcd-play.c zcd-panel-svc.c
	$(ARM_CC) $(CFLAGS) -DZCD_TOUCHQ_PUBLISH -static -o zcd-touch-choice.arm zcd-touch-choice.c
	$(ARM_CC) $(CFLAGS) -static -o zcd-uart-map.arm zcd-uart-map.c
	$(ARM_CC) $(CFLAGS) -static -o zcd-fb-menu.arm zcd-fb-menu.c
	$(ARM_CC) $(CFLAGS) -static -o zcd-reg.arm zcd-reg.c
	$(ARM_CC) $(CFLAGS) -static -o zcd-input-watch.arm zcd-input-watch.c
	$(ARM_CC) $(CFLAGS) -static -o zcd-cam-preview.arm zcd-cam-preview.c
	$(ARM_CC) $(CFLAGS) -static -o zcd-pcm-snap.arm zcd-pcm-snap.c
	$(ARM_CC) $(CFLAGS) -I. -Itinyalsa-compat -I$(TINYALSA_INC) -o zcd-play.arm zcd-play.c -L$(TINYALSA_LIB) -ltinyalsa
	$(ARM_CC) $(CFLAGS) -static -o zcd-panel-svc.arm zcd-panel-svc.c

clean:
	rm -f zcd-touch-choice zcd-touch-choice.arm zcd-uart-map zcd-uart-map.arm \
		zcd-fb-menu zcd-fb-menu.arm zcd-reg zcd-reg.arm \
		zcd-input-watch zcd-input-watch.arm \
		zcd-cam-preview zcd-cam-preview.arm \
		zcd-pcm-snap zcd-pcm-snap.arm zcd-play zcd-play.arm zcd-panel-svc zcd-panel-svc.arm \
		test-drain test-arm-sync

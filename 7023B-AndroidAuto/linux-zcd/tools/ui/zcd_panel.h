/* Front-panel decode, mapping, short/long press, and factory headlight classifier.
 * Host and fixture modes never open UART, I2C, SPI or the SD card.
 * Factory action codes such as 0x223 are host actions, not UART commands.
 */
#ifndef ZCD_PANEL_DECODE_H
#define ZCD_PANEL_DECODE_H

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "zcd_panel_table.h"

#define ZCD_PANEL_HOLD_MS 800
#define ZCD_PANEL_MAP_N 8
#define ZCD_LIGHT_STABLE 8
#define ZCD_LIGHT_INVALID -1
#define ZCD_LIGHT_OFF 0
#define ZCD_LIGHT_ON 1
#define ZCD_CAL_STAGES 8

enum zcd_panel_role {
	ZCD_ROLE_NONE = 0,
	ZCD_ROLE_NEXT,
	ZCD_ROLE_PREV,
	ZCD_ROLE_KNOB_PUSH,
	ZCD_ROLE_KNOB_HOLD,
	ZCD_ROLE_MODE,
	ZCD_ROLE_REMOTE,
	ZCD_ROLE_VOL_UP,
	ZCD_ROLE_VOL_DOWN,
	ZCD_ROLE_NEXT_HOLD,
	ZCD_ROLE_PREV_HOLD
};

enum zcd_panel_edge {
	ZCD_EDGE_NONE = 0,
	ZCD_EDGE_DOWN,
	ZCD_EDGE_UP,
	ZCD_EDGE_REPEAT,
	ZCD_EDGE_SHORT,
	ZCD_EDGE_HOLD
};

struct zcd_panel_event {
	unsigned char cmd;
	unsigned char type;
	unsigned char index;
	unsigned host;
	int edge;
	long long ms;
	long long held_ms;
};

struct zcd_panel_hold {
	int down;
	int hold_fired;
	unsigned char type;
	long long down_ms;
	unsigned char index;
	unsigned host;
};

struct zcd_panel_map {
	int role;
	unsigned char cmd;
	unsigned char type;
	unsigned char index;
	unsigned host;
	int linux_code;
	int gpio;
	int adc;
	int idle_adc;
	int duration_ms;
	int repeats;
	int stable;
};

struct zcd_light_state {
	int adc;
	int raw;
	int stable;
	int available;
	int samples;
	int pending;
	int pending_n;
};

struct zcd_cal {
	int stage;
	int idle_lo, idle_hi;
	int on_lo, on_hi;
	int off_lo, off_hi;
	int matched, saw_on;
	int knob_false;
	int button_false;
	int ok;
	char note[96];
};

static const char *zcd_role_name(int role) __attribute__((unused));
static const char *zcd_role_name(int role)
{
	switch (role) {
	case ZCD_ROLE_NEXT: return "NEXT";
	case ZCD_ROLE_PREV: return "PREVIOUS";
	case ZCD_ROLE_KNOB_PUSH: return "Knob push";
	case ZCD_ROLE_KNOB_HOLD: return "Knob hold";
	case ZCD_ROLE_MODE: return "MODE/HOME/POWER";
	case ZCD_ROLE_REMOTE: return "External remote";
	case ZCD_ROLE_VOL_UP: return "Volume up";
	case ZCD_ROLE_VOL_DOWN: return "Volume down";
	case ZCD_ROLE_NEXT_HOLD: return "NEXT hold";
	case ZCD_ROLE_PREV_HOLD: return "PREVIOUS hold";
	default: return "None";
	}
}

static int zcd_factory_lights(int adc) __attribute__((unused));
static int zcd_factory_lights(int adc)
{
	if (adc < 0 || adc > 63)
		return ZCD_LIGHT_INVALID;
	return adc <= 35 || (adc >= 46 && adc <= 57);
}

static int zcd_role_is_hold(int role) __attribute__((unused));
static int zcd_role_is_hold(int role)
{
	return role == ZCD_ROLE_KNOB_HOLD || role == ZCD_ROLE_NEXT_HOLD || role == ZCD_ROLE_PREV_HOLD;
}

/* The short role paired with a hold role, or the hold role paired with a short role. */
static int zcd_role_pair(int role) __attribute__((unused));
static int zcd_role_pair(int role)
{
	switch (role) {
	case ZCD_ROLE_KNOB_PUSH: return ZCD_ROLE_KNOB_HOLD;
	case ZCD_ROLE_KNOB_HOLD: return ZCD_ROLE_KNOB_PUSH;
	case ZCD_ROLE_NEXT: return ZCD_ROLE_NEXT_HOLD;
	case ZCD_ROLE_NEXT_HOLD: return ZCD_ROLE_NEXT;
	case ZCD_ROLE_PREV: return ZCD_ROLE_PREV_HOLD;
	case ZCD_ROLE_PREV_HOLD: return ZCD_ROLE_PREV;
	default: return ZCD_ROLE_NONE;
	}
}

static int zcd_decode_panel(unsigned char cmd, const unsigned char *payload, int len,
			    long long ms, struct zcd_panel_event *out)
	__attribute__((unused));
static int zcd_decode_panel(unsigned char cmd, const unsigned char *payload, int len,
			    long long ms, struct zcd_panel_event *out)
{
	memset(out, 0, sizeof *out);
	out->ms = ms;
	out->held_ms = -1;
	if (cmd != 0x10 && cmd != 0x11)
		return 0;
	if (!payload || len != 6)
		return 0;
	out->cmd = cmd;
	out->type = payload[0];
	out->index = payload[5];
	if (payload[0] >= ZCD_PANEL_TYPE_N || payload[5] >= ZCD_PANEL_INDEX_N)
		return 0;
	out->host = zcd_factory_host(payload[0], payload[5]);
	if (!out->host)
		return 0;
	out->edge = cmd == 0x10 ? ZCD_EDGE_DOWN : ZCD_EDGE_UP;
	return 1;
}

static int zcd_hold_feed(struct zcd_panel_hold *h, const struct zcd_panel_event *ev,
			 long long now, struct zcd_panel_event *fired)
	__attribute__((unused));
static int zcd_hold_feed(struct zcd_panel_hold *h, const struct zcd_panel_event *ev,
			 long long now, struct zcd_panel_event *fired)
{
	memset(fired, 0, sizeof *fired);
	if (ev && ev->edge == ZCD_EDGE_DOWN) {
		if (h->down)
			return 0;
		h->down = 1;
		h->hold_fired = 0;
		h->down_ms = ev->ms;
		h->index = ev->index;
		h->type = ev->type;
		h->host = ev->host;
		return 0;
	}
	if (!ev && h->down && !h->hold_fired && now - h->down_ms >= ZCD_PANEL_HOLD_MS) {
		h->hold_fired = 1;
		fired->cmd = 0x10;
		fired->index = h->index;
		fired->type = h->type;
		fired->host = h->host;
		fired->edge = ZCD_EDGE_HOLD;
		fired->ms = now;
		fired->held_ms = now - h->down_ms;
		return 1;
	}
	if (ev && ev->edge == ZCD_EDGE_UP && h->down && h->type == ev->type && h->index == ev->index) {
		long long held = ev->ms - h->down_ms;
		int was_hold = h->hold_fired || held >= ZCD_PANEL_HOLD_MS;

		h->down = 0;
		fired->cmd = 0x11;
		fired->index = ev->index;
		fired->type = ev->type;
		fired->host = ev->host;
		fired->ms = ev->ms;
		fired->held_ms = held;
		if (was_hold) {
			if (!h->hold_fired) {
				h->hold_fired = 1;
				fired->edge = ZCD_EDGE_HOLD;
				return 1;
			}
			return 0;
		}
		fired->edge = ZCD_EDGE_SHORT;
		return 1;
	}
	return 0;
}

static void zcd_light_init(struct zcd_light_state *s) __attribute__((unused));
static void zcd_light_init(struct zcd_light_state *s)
{
	memset(s, 0, sizeof *s);
	s->adc = -1;
	s->raw = ZCD_LIGHT_INVALID;
	s->stable = ZCD_LIGHT_INVALID;
	s->pending = ZCD_LIGHT_INVALID;
}

static int zcd_light_feed(struct zcd_light_state *s, int adc) __attribute__((unused));
static int zcd_light_feed(struct zcd_light_state *s, int adc)
{
	int cls = zcd_factory_lights(adc);

	s->adc = adc;
	s->samples++;
	if (cls == ZCD_LIGHT_INVALID) {
		s->available = 0;
		s->raw = ZCD_LIGHT_INVALID;
		s->pending = ZCD_LIGHT_INVALID;
		s->pending_n = 0;
		return s->stable;
	}
	s->available = 1;
	s->raw = cls;
	if (cls == s->pending)
		s->pending_n++;
	else {
		s->pending = cls;
		s->pending_n = 1;
	}
	if (s->pending_n >= ZCD_LIGHT_STABLE)
		s->stable = s->pending;
	return s->stable;
}

static void zcd_cal_init(struct zcd_cal *c) __attribute__((unused));
static void zcd_cal_init(struct zcd_cal *c)
{
	memset(c, 0, sizeof *c);
	c->idle_lo = c->on_lo = c->off_lo = 63;
	c->idle_hi = c->on_hi = c->off_hi = 0;
	snprintf(c->note, sizeof c->note, "Idle OFF baseline");
}

static const char *zcd_cal_prompt(int stage) __attribute__((unused));
static const char *zcd_cal_prompt(int stage)
{
	static const char *p[] = {
		"1/8 Idle: headlights OFF, no controls",
		"2/8 Turn headlights ON",
		"3/8 Confirm headlights stay ON",
		"4/8 Turn headlights OFF",
		"5/8 Confirm headlights stay OFF",
		"6/8 Rotate knob; lights stay OFF",
		"7/8 Press panel buttons; lights OFF",
		"8/8 Repeat ON then OFF"
	};

	if (stage < 0 || stage >= ZCD_CAL_STAGES)
		return "Calibration complete";
	return p[stage];
}

static void zcd_cal_observe(struct zcd_cal *c, int adc, int lights) __attribute__((unused));
static void zcd_cal_observe(struct zcd_cal *c, int adc, int lights)
{
	int *lo, *hi;

	if (c->stage>=ZCD_CAL_STAGES) return;
	if (adc < 0 || adc > 63 || lights != zcd_factory_lights(adc)) {
		c->matched=0;
		return;
	}
	if (c->stage==7 && lights==ZCD_LIGHT_ON) c->saw_on=1;
	int want=c->stage==1 || c->stage==2;
	c->matched=(lights==want && (c->stage!=7 || c->saw_on));
	/* Ignore transition samples, but latch interference during control checks. */
	if (!c->matched && c->stage!=5 && c->stage!=6 && c->stage!=7) return;
	if (c->stage == 0) {
		lo = &c->idle_lo;
		hi = &c->idle_hi;
	} else if (c->stage == 1 || c->stage == 2 ||
		   (c->stage == 7 && lights == ZCD_LIGHT_ON)) {
		lo = &c->on_lo;
		hi = &c->on_hi;
	} else {
		lo = &c->off_lo;
		hi = &c->off_hi;
	}
	if (adc < *lo)
		*lo = adc;
	if (adc > *hi)
		*hi = adc;
	if ((c->stage == 5 || c->stage == 6) && lights == ZCD_LIGHT_ON) {
		if (c->stage == 5)
			c->knob_false = 1;
		else
			c->button_false = 1;
	}
}

static int zcd_cal_advance(struct zcd_cal *c) __attribute__((unused));
static int zcd_cal_advance(struct zcd_cal *c)
{
	if (c->stage>=ZCD_CAL_STAGES) return c->ok ? 1 : -1;
	if (!c->matched && !c->knob_false && !c->button_false) {
		snprintf(c->note,sizeof c->note,"Waiting for stable %s",c->stage==7 && !c->saw_on ? "ON then OFF" :
			(c->stage==1 || c->stage==2) ? "ON" : "OFF");
		return 0;
	}
	if (c->stage == 0 && c->idle_hi - c->idle_lo > 8) {
		snprintf(c->note, sizeof c->note, "Idle baseline unstable");
		return 0;
	}
	if (c->stage == 2 && zcd_factory_lights((c->on_lo + c->on_hi) / 2) != ZCD_LIGHT_ON) {
		snprintf(c->note, sizeof c->note, "ON samples did not classify ON");
		return 0;
	}
	if (c->stage == 4 && zcd_factory_lights((c->off_lo + c->off_hi) / 2) != ZCD_LIGHT_OFF) {
		snprintf(c->note, sizeof c->note, "OFF samples did not classify OFF");
		return 0;
	}
	if (c->stage == 5 && c->knob_false) {
		snprintf(c->note, sizeof c->note, "Knob reproduced headlight ON");
		c->ok = 0;
		return -1;
	}
	if (c->stage == 6 && c->button_false) {
		snprintf(c->note, sizeof c->note, "Button reproduced headlight ON");
		c->ok = 0;
		return -1;
	}
	c->matched=0;
	c->stage++;
	if (c->stage >= ZCD_CAL_STAGES) {
		if (c->on_lo <= c->off_hi && c->off_lo <= c->on_hi) {
			snprintf(c->note, sizeof c->note, "ON and OFF ranges overlap");
			c->ok = 0;
			return -1;
		}
		c->ok = 1;
		snprintf(c->note, sizeof c->note, "Calibration accepted");
		return 1;
	}
	snprintf(c->note, sizeof c->note, "%s", zcd_cal_prompt(c->stage));
	return 0;
}

static int zcd_map_unique(const struct zcd_panel_map *maps, int n, int skip,
			  unsigned char index, unsigned host) __attribute__((unused));
static int zcd_map_unique(const struct zcd_panel_map *maps, int n, int skip,
			  unsigned char index, unsigned host)
{
	int i;

	for (i = 0; i < n; i++) {
		if (i == skip || !maps[i].stable)
			continue;
		if (maps[i].index == index || (host && maps[i].host == host))
			return 0;
	}
	return 1;
}

static int zcd_map_save(const char *path, const struct zcd_panel_map *maps, int n) __attribute__((unused));
static int zcd_map_save(const char *path, const struct zcd_panel_map *maps, int n)
{
	char tmp[512];
	if (snprintf(tmp,sizeof tmp,"%s.tmp",path)>=(int)sizeof tmp) return -1;
	FILE *fp = fopen(tmp, "w");
	int i;

	if (!fp)
		return -1;
	for (i = 0; i < n; i++) {
		if (!maps[i].stable)
			continue;
		fprintf(fp, "role=%d cmd=%u type=%u index=%u host=%u linux=%d gpio=%d "
			"adc=%d idle=%d dur=%d repeats=%d\n",
			maps[i].role, maps[i].cmd, maps[i].type, maps[i].index, maps[i].host,
			maps[i].linux_code, maps[i].gpio, maps[i].adc, maps[i].idle_adc,
			maps[i].duration_ms, maps[i].repeats);
	}
	int bad=ferror(fp);
	if (fclose(fp) || bad || rename(tmp,path)) { remove(tmp); return -1; }
	return 0;
}

static int zcd_map_load(const char *path, struct zcd_panel_map *maps, int n) __attribute__((unused));
static int zcd_map_load(const char *path, struct zcd_panel_map *maps, int n)
{
	FILE *fp = fopen(path, "r");
	char line[192];
	int count = 0;

	memset(maps, 0, (size_t)n * sizeof maps[0]);
	if (!fp)
		return 0;
	while (count < n && fgets(line, sizeof line, fp)) {
		struct zcd_panel_map m;

		memset(&m, 0, sizeof m);
		if (sscanf(line, "role=%d cmd=%hhu type=%hhu index=%hhu host=%u linux=%d gpio=%d "
			   "adc=%d idle=%d dur=%d repeats=%d",
			   &m.role, &m.cmd, &m.type, &m.index, &m.host, &m.linux_code,
			   &m.gpio, &m.adc, &m.idle_adc, &m.duration_ms, &m.repeats) == 11) {
			m.stable = 1;
			maps[count++] = m;
		}
	}
	fclose(fp);
	return count;
}

static int zcd_map_role(const struct zcd_panel_map *maps, int n, unsigned char type,
			unsigned char index, unsigned host) __attribute__((unused));
static int zcd_map_role(const struct zcd_panel_map *maps, int n, unsigned char type,
			unsigned char index, unsigned host)
{
	int i;

	for (i = 0; i < n; i++) {
		if (!maps[i].stable)
			continue;
		if (maps[i].type == type && maps[i].index == index)
			return maps[i].role;
		if (index < 16 && maps[i].index < 16 && host && maps[i].host == host && maps[i].type == type)
			return maps[i].role;
	}
	/* Factory profile-zero track keys for payload types 0 and 1.
	 * PREVIOUS 0x03/0x13 = 0x215. NEXT 0x04/0x14 = 0x216.
	 * Knob push is never defaulted to 0x0B. */
	if (type > 1)
		return ZCD_ROLE_NONE;
	if ((index == 0x03 || index == 0x13) && host == 0x215)
		return ZCD_ROLE_PREV;
	if ((index == 0x04 || index == 0x14) && host == 0x216)
		return ZCD_ROLE_NEXT;
	if (index == 0x07 && host == 0x20c)
		return ZCD_ROLE_VOL_UP;
	if (index == 0x08 && host == 0x20d)
		return ZCD_ROLE_VOL_DOWN;
	return ZCD_ROLE_NONE;
}

static int zcd_sel_skip(int sel, int eq) __attribute__((unused));
static int zcd_sel_skip(int sel, int eq)
{
	return eq && (sel == 0 || sel == 1);
}

static int zcd_sel_next(int sel, int eq) __attribute__((unused));
static int zcd_sel_next(int sel, int eq)
{
	int i;

	for (i = 0; i < 11; i++) {
		sel = (sel + 1) % 11;
		if (!zcd_sel_skip(sel, eq))
			return sel;
	}
	return sel;
}

#endif

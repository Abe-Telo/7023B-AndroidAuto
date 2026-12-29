/* Graphical diagnostic menu for the 800x480 ZCD7106 panel.
 * Draws large side-by-side buttons on /dev/fb0 and maps a tap to the
 * button rectangle under the finger. Does not transmit UART bytes.
 * Does not write SPI, MCU, amplifier, or codec registers.
 */
#define _DEFAULT_SOURCE
#include <fcntl.h>
#include <linux/fb.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>

#define PANEL_W 800
#define PANEL_H 480
#define GAP 10
#define TITLE_H 44
#define COLS 4
#define ROWS 3

struct rect {
	int x0;
	int y0;
	int x1;
	int y1;
	const char *id;
	const char *label;
};

struct canvas {
	unsigned char *px;
	int w;
	int h;
	int stride;
	int bpp;
	int fd;
	int mapped;
	unsigned long smem_len;
	int layout_ok;
};

/* 5x7 glyphs for digits, capitals, space, and a few marks. */
static const unsigned char FONT[][7] = {
	{0x00,0x00,0x00,0x00,0x00,0x00,0x00}, /* space */
	{0x0E,0x11,0x13,0x15,0x19,0x11,0x0E}, /* 0 */
	{0x04,0x0C,0x04,0x04,0x04,0x04,0x0E}, /* 1 */
	{0x0E,0x11,0x01,0x06,0x08,0x10,0x1F}, /* 2 */
	{0x1F,0x02,0x04,0x02,0x01,0x11,0x0E}, /* 3 */
	{0x02,0x06,0x0A,0x12,0x1F,0x02,0x02}, /* 4 */
	{0x1F,0x10,0x1E,0x01,0x01,0x11,0x0E}, /* 5 */
	{0x06,0x08,0x10,0x1E,0x11,0x11,0x0E}, /* 6 */
	{0x1F,0x01,0x02,0x04,0x08,0x08,0x08}, /* 7 */
	{0x0E,0x11,0x11,0x0E,0x11,0x11,0x0E}, /* 8 */
	{0x0E,0x11,0x11,0x0F,0x01,0x02,0x0C}, /* 9 */
	{0x0E,0x11,0x11,0x1F,0x11,0x11,0x11}, /* A */
	{0x1E,0x11,0x11,0x1E,0x11,0x11,0x1E}, /* B */
	{0x0E,0x11,0x10,0x10,0x10,0x11,0x0E}, /* C */
	{0x1E,0x11,0x11,0x11,0x11,0x11,0x1E}, /* D */
	{0x1F,0x10,0x10,0x1E,0x10,0x10,0x1F}, /* E */
	{0x1F,0x10,0x10,0x1E,0x10,0x10,0x10}, /* F */
	{0x0E,0x11,0x10,0x17,0x11,0x11,0x0F}, /* G */
	{0x11,0x11,0x11,0x1F,0x11,0x11,0x11}, /* H */
	{0x0E,0x04,0x04,0x04,0x04,0x04,0x0E}, /* I */
	{0x01,0x01,0x01,0x01,0x11,0x11,0x0E}, /* J */
	{0x11,0x12,0x14,0x18,0x14,0x12,0x11}, /* K */
	{0x10,0x10,0x10,0x10,0x10,0x10,0x1F}, /* L */
	{0x11,0x1B,0x15,0x15,0x11,0x11,0x11}, /* M */
	{0x11,0x19,0x15,0x13,0x11,0x11,0x11}, /* N */
	{0x0E,0x11,0x11,0x11,0x11,0x11,0x0E}, /* O */
	{0x1E,0x11,0x11,0x1E,0x10,0x10,0x10}, /* P */
	{0x0E,0x11,0x11,0x11,0x15,0x12,0x0D}, /* Q */
	{0x1E,0x11,0x11,0x1E,0x14,0x12,0x11}, /* R */
	{0x0F,0x10,0x10,0x0E,0x01,0x01,0x1E}, /* S */
	{0x1F,0x04,0x04,0x04,0x04,0x04,0x04}, /* T */
	{0x11,0x11,0x11,0x11,0x11,0x11,0x0E}, /* U */
	{0x11,0x11,0x11,0x11,0x11,0x0A,0x04}, /* V */
	{0x11,0x11,0x11,0x15,0x15,0x1B,0x11}, /* W */
	{0x11,0x11,0x0A,0x04,0x0A,0x11,0x11}, /* X */
	{0x11,0x11,0x0A,0x04,0x04,0x04,0x04}, /* Y */
	{0x1F,0x01,0x02,0x04,0x08,0x10,0x1F}, /* Z */
	{0x00,0x00,0x00,0x1F,0x00,0x00,0x00}, /* - */
	{0x00,0x00,0x00,0x00,0x00,0x0C,0x0C}, /* . */
	{0x00,0x0C,0x0C,0x00,0x0C,0x0C,0x00}, /* : */
	{0x01,0x02,0x04,0x08,0x10,0x00,0x00}, /* / */
	{0x0E,0x11,0x01,0x02,0x04,0x00,0x04}, /* ? */
	{0x00,0x00,0x1F,0x00,0x1F,0x00,0x00}, /* = */
	{0x00,0x00,0x00,0x00,0x00,0x00,0x1F}, /* _ */
	{0x0C,0x12,0x14,0x08,0x15,0x12,0x0D}, /* & */
};

static int glyph_index(char c)
{
	if (c >= 'a' && c <= 'z')
		c = (char)(c - 'a' + 'A');
	if (c == ' ')
		return 0;
	if (c >= '0' && c <= '9')
		return 1 + (c - '0');
	if (c >= 'A' && c <= 'Z')
		return 11 + (c - 'A');
	if (c == '-')
		return 37;
	if (c == '.')
		return 38;
	if (c == ':')
		return 39;
	if (c == '/')
		return 40;
	if (c == '?')
		return 41;
	if (c == '=')
		return 42;
	if (c == '_')
		return 43;
	if (c == '&')
		return 44;
	return 41;
}

static unsigned rgb(unsigned r, unsigned g, unsigned b, int bpp)
{
	if (bpp == 16)
		return ((r >> 3) << 11) | ((g >> 2) << 5) | (b >> 3);
	return (r << 16) | (g << 8) | b;
}

static void put_pixel(struct canvas *cv, int x, int y, unsigned color)
{
	unsigned char *p;
	int bytes;

	if (x < 0 || y < 0 || x >= cv->w || y >= cv->h)
		return;
	bytes = cv->bpp / 8;
	p = cv->px + y * cv->stride + x * bytes;
	if (bytes == 2) {
		p[0] = (unsigned char)(color & 0xff);
		p[1] = (unsigned char)((color >> 8) & 0xff);
	} else {
		p[0] = (unsigned char)(color & 0xff);
		p[1] = (unsigned char)((color >> 8) & 0xff);
		p[2] = (unsigned char)((color >> 16) & 0xff);
		p[3] = 0;
	}
}

static void fill_rect(struct canvas *cv, int x0, int y0, int x1, int y1, unsigned color)
{
	int x, y;

	if (x0 < 0)
		x0 = 0;
	if (y0 < 0)
		y0 = 0;
	if (x1 > cv->w)
		x1 = cv->w;
	if (y1 > cv->h)
		y1 = cv->h;
	for (y = y0; y < y1; y++)
		for (x = x0; x < x1; x++)
			put_pixel(cv, x, y, color);
}

static void draw_char(struct canvas *cv, int x, int y, char c, int scale, unsigned color)
{
	const unsigned char *g = FONT[glyph_index(c)];
	int row, col, dx, dy;

	for (row = 0; row < 7; row++) {
		for (col = 0; col < 5; col++) {
			if (g[row] & (1 << (4 - col))) {
				for (dy = 0; dy < scale; dy++)
					for (dx = 0; dx < scale; dx++)
						put_pixel(cv, x + col * scale + dx,
							  y + row * scale + dy, color);
			}
		}
	}
}

static void draw_text(struct canvas *cv, int x, int y, const char *text, int scale, unsigned color)
{
	int i;

	for (i = 0; text[i]; i++) {
		draw_char(cv, x, y, text[i], scale, color);
		x += 6 * scale;
	}
}

static int text_width(const char *text, int scale)
{
	return (int)strlen(text) * 6 * scale;
}

static void draw_centered(struct canvas *cv, struct rect *r, const char *text, int scale, unsigned color)
{
	int tw = text_width(text, scale);
	int th = 7 * scale;
	int x = r->x0 + ((r->x1 - r->x0) - tw) / 2;
	int y = r->y0 + ((r->y1 - r->y0) - th) / 2;

	draw_text(cv, x, y, text, scale, color);
}

static void menu_buttons(struct rect *out)
{
	static const char *ids[] = {
		"fm", "audio", "bt", "mcu",
		"controls", "touch", "camera", "usb",
		"sd", "runall", "finish", ""
	};
	static const char *labels[] = {
		"FM", "AUDIO", "BLUETOOTH", "MCU",
		"CONTROLS", "TOUCH", "CAMERA", "USB",
		"SD", "RUN ALL", "FINISH", ""
	};
	int bw = (PANEL_W - GAP * (COLS + 1)) / COLS;
	int bh = (PANEL_H - TITLE_H - GAP * (ROWS + 1)) / ROWS;
	int i;

	for (i = 0; i < COLS * ROWS; i++) {
		int col = i % COLS;
		int row = i / COLS;

		out[i].x0 = GAP + col * (bw + GAP);
		out[i].y0 = TITLE_H + GAP + row * (bh + GAP);
		out[i].x1 = out[i].x0 + bw;
		out[i].y1 = out[i].y0 + bh;
		out[i].id = ids[i];
		out[i].label = labels[i];
	}
}

static void action_buttons(struct rect *out)
{
	static const char *ids[] = { "start", "stop", "repeat", "back", "home", "" };
	static const char *labels[] = { "START", "STOP", "REPEAT", "BACK", "HOME", "" };
	int cols = 3;
	int rows = 2;
	int bw = (PANEL_W - GAP * (cols + 1)) / cols;
	int bh = (PANEL_H - TITLE_H - GAP * (rows + 1)) / rows;
	int i;

	for (i = 0; i < cols * rows; i++) {
		int col = i % cols;
		int row = i / cols;

		out[i].x0 = GAP + col * (bw + GAP);
		out[i].y0 = TITLE_H + GAP + row * (bh + GAP);
		out[i].x1 = out[i].x0 + bw;
		out[i].y1 = out[i].y0 + bh;
		out[i].id = ids[i];
		out[i].label = labels[i];
	}
}

static void stop_button(struct rect *out)
{
	out->x0 = 80;
	out->y0 = 360;
	out->x1 = 720;
	out->y1 = 460;
	out->id = "stop";
	out->label = "STOP";
}

static void confirm_buttons(struct rect *out)
{
	out[0].x0 = GAP;
	out[0].y0 = 160;
	out[0].x1 = PANEL_W / 2 - GAP / 2;
	out[0].y1 = 400;
	out[0].id = "confirm";
	out[0].label = "CONFIRM";
	out[1].x0 = PANEL_W / 2 + GAP / 2;
	out[1].y0 = 160;
	out[1].x1 = PANEL_W - GAP;
	out[1].y1 = 400;
	out[1].id = "cancel";
	out[1].label = "CANCEL";
}

static void continue_button(struct rect *out)
{
	out->x0 = 80;
	out->y0 = 360;
	out->x1 = 720;
	out->y1 = 460;
	out->id = "continue";
	out->label = "CONTINUE";
}

static void result_buttons(struct rect *out)
{
	out[0].x0 = GAP;
	out[0].y0 = 360;
	out[0].x1 = PANEL_W / 2 - GAP / 2;
	out[0].y1 = 460;
	out[0].id = "repeat";
	out[0].label = "REPEAT";
	out[1].x0 = PANEL_W / 2 + GAP / 2;
	out[1].y0 = 360;
	out[1].x1 = PANEL_W - GAP;
	out[1].y1 = 460;
	out[1].id = "home";
	out[1].label = "HOME";
}

static unsigned status_color(struct canvas *cv, const char *status)
{
	if (status && strcmp(status, "PASS") == 0)
		return rgb(36, 140, 72, cv->bpp);
	if (status && strcmp(status, "FAIL") == 0)
		return rgb(168, 40, 40, cv->bpp);
	if (status && strcmp(status, "UNKNOWN") == 0)
		return rgb(176, 124, 24, cv->bpp);
	return rgb(80, 88, 100, cv->bpp);
}

static const char *hit_rects(struct rect *rects, int n, int x, int y)
{
	int i;

	for (i = 0; i < n; i++) {
		if (!rects[i].id[0])
			continue;
		if (x >= rects[i].x0 && x < rects[i].x1 &&
		    y >= rects[i].y0 && y < rects[i].y1)
			return rects[i].id;
	}
	return "";
}

static void paint_buttons(struct canvas *cv, struct rect *rects, int n, unsigned fill, unsigned text)
{
	int i;

	for (i = 0; i < n; i++) {
		int scale = 3;

		if (!rects[i].id[0])
			continue;
		fill_rect(cv, rects[i].x0, rects[i].y0, rects[i].x1, rects[i].y1, fill);
		if (text_width(rects[i].label, 4) < (rects[i].x1 - rects[i].x0 - 16))
			scale = 4;
		if (text_width(rects[i].label, scale) >= (rects[i].x1 - rects[i].x0 - 8))
			scale = 2;
		draw_centered(cv, &rects[i], rects[i].label, scale, text);
	}
}

static void paint_title(struct canvas *cv, const char *title)
{
	unsigned bg = rgb(12, 28, 48, cv->bpp);
	unsigned fg = rgb(240, 240, 240, cv->bpp);

	fill_rect(cv, 0, 0, cv->w, cv->h, bg);
	draw_text(cv, 16, 12, title, 3, fg);
}

static int open_fb(struct canvas *cv)
{
	struct fb_var_screeninfo vinfo;
	struct fb_fix_screeninfo finfo;

	memset(cv, 0, sizeof(*cv));
	cv->fd = open("/dev/fb0", O_RDWR);
	if (cv->fd < 0)
		return -1;
	if (ioctl(cv->fd, FBIOGET_VSCREENINFO, &vinfo) != 0 ||
	    ioctl(cv->fd, FBIOGET_FSCREENINFO, &finfo) != 0) {
		close(cv->fd);
		return -1;
	}
	cv->w = (int)vinfo.xres;
	cv->h = (int)vinfo.yres;
	cv->stride = (int)finfo.line_length;
	cv->bpp = (int)vinfo.bits_per_pixel;
	cv->smem_len = finfo.smem_len;
	cv->layout_ok = vinfo.xoffset == 0 && vinfo.yoffset == 0 &&
		((cv->bpp == 32 && vinfo.red.offset == 16 && vinfo.red.length == 8 &&
		  vinfo.green.offset == 8 && vinfo.green.length == 8 &&
		  vinfo.blue.offset == 0 && vinfo.blue.length == 8) ||
		 (cv->bpp == 16 && vinfo.red.offset == 11 && vinfo.red.length == 5 &&
		  vinfo.green.offset == 5 && vinfo.green.length == 6 &&
		  vinfo.blue.offset == 0 && vinfo.blue.length == 5));
	cv->px = mmap(NULL, finfo.smem_len, PROT_READ | PROT_WRITE, MAP_SHARED, cv->fd, 0);
	if (cv->px == MAP_FAILED) {
		close(cv->fd);
		return -1;
	}
	cv->mapped = 1;
	return 0;
}

static void close_fb(struct canvas *cv)
{
	if (cv->mapped)
		munmap(cv->px, (size_t)cv->stride * (size_t)cv->h);
	if (cv->fd >= 0)
		close(cv->fd);
}

static int open_mem(struct canvas *cv)
{
	memset(cv, 0, sizeof(*cv));
	cv->w = PANEL_W;
	cv->h = PANEL_H;
	cv->bpp = 32;
	cv->stride = PANEL_W * 4;
	cv->fd = -1;
	cv->smem_len = (unsigned long)cv->stride * (unsigned long)cv->h;
	cv->layout_ok = 1;
	cv->px = calloc((size_t)cv->stride, (size_t)cv->h);
	return cv->px ? 0 : -1;
}

static int write_ppm(struct canvas *cv, const char *path)
{
	FILE *fp = fopen(path, "wb");
	int x, y, bytes = cv->bpp / 8;

	if (!fp)
		return -1;
	fprintf(fp, "P6\n%d %d\n255\n", cv->w, cv->h);
	for (y = 0; y < cv->h; y++) {
		for (x = 0; x < cv->w; x++) {
			unsigned char *p = cv->px + y * cv->stride + x * bytes;
			unsigned char rgbv[3];

			if (bytes == 2) {
				unsigned v = (unsigned)p[0] | ((unsigned)p[1] << 8);
				rgbv[0] = (unsigned char)(((v >> 11) & 0x1f) << 3);
				rgbv[1] = (unsigned char)(((v >> 5) & 0x3f) << 2);
				rgbv[2] = (unsigned char)((v & 0x1f) << 3);
			} else {
				rgbv[0] = p[2];
				rgbv[1] = p[1];
				rgbv[2] = p[0];
			}
			fwrite(rgbv, 1, 3, fp);
		}
	}
	fclose(fp);
	return 0;
}

static void draw_menu(struct canvas *cv)
{
	struct rect buttons[12];
	unsigned fill = rgb(28, 92, 156, cv->bpp);
	unsigned text = rgb(255, 255, 255, cv->bpp);

	menu_buttons(buttons);
	paint_title(cv, "ZCD7106 0100  TAP A BUTTON");
	paint_buttons(cv, buttons, 12, fill, text);
}

static int menu_0103_buttons(struct rect *out)
{
	const char *focus = getenv("ZCD_UI_RETURN");
	if (focus && !strcmp(focus,"1")) {
		static const char *ids[] = {"gain","angle","steer","keyoff","review","finish"};
		static const char *labels[] = {"LINUX TONE","STEERING ANGLE","OPTIONAL REMOTE",
			"KEY OFF","REVIEW","FINISH"};
		for (int i=0;i<6;i++) {
			out[i].x0=16+(i%2)*392;
			out[i].x1=out[i].x0+376;
			out[i].y0=52+(i/2)*140;
			out[i].y1=out[i].y0+124;
			out[i].id=ids[i];
			out[i].label=labels[i];
		}
		return 6;
	}
	static const char *ids[] = {
		"full", "audio", "bt", "phone",
		"fm", "panel", "angle", "camera",
		"vehicle", "usb", "mcu", "review",
		"keyoff", "finish", "steer", "speakers"
	};
	static const char *labels[] = {
		"START FULL TEST", "AUDIO", "BLUETOOTH", "TELEPHONE",
		"FM RADIO", "FRONT PANEL", "STEERING ANGLE", "CAMERA",
		"VEHICLE", "USB AND AA", "MCU MONITOR", "REVIEW",
		"KEY OFF", "FINISH", "REMOTE BUTTONS", "SPEAKERS AND EQ"
	};
	int bw = (PANEL_W - GAP * 5) / 4;
	int bh = 74;
	int i;

	for (i = 0; i < 16; i++) {
		out[i].x0 = GAP + (i % 4) * (bw + GAP);
		out[i].y0 = 46 + (i / 4) * (bh + 6);
		out[i].x1 = out[i].x0 + bw;
		out[i].y1 = out[i].y0 + bh;
		out[i].id = ids[i];
		out[i].label = labels[i];
	}
	/* 0105R2 adds one wide button below the unchanged sixteen. */
	out[16].x0 = GAP;
	out[16].x1 = PANEL_W - GAP;
	out[16].y0 = 366;
	out[16].y1 = 474;
	out[16].id = "camsteer";
	out[16].label = "CAMERA & STEERING";
	return 17;
}

static void disc(struct canvas *cv, int cx, int cy, int r, unsigned color)
{
	int x, y;

	for (y = -r; y <= r; y++)
		for (x = -r; x <= r; x++)
			if (x * x + y * y <= r * r)
				put_pixel(cv, cx + x, cy + y, color);
}

/* Rear-camera icon: housing, mount and lens. This is a menu symbol only. */
static void paint_camsteer(struct canvas *cv, const struct rect *b)
{
	unsigned white = rgb(255, 255, 255, cv->bpp);
	unsigned fill = rgb(20, 120, 110, cv->bpp);
	unsigned dark = rgb(12, 28, 48, cv->bpp);
	int x = b->x0 + 40, y = b->y0 + 12;
	int cx = x + 60, cy = y + 40;

	fill_rect(cv, b->x0, b->y0, b->x1, b->y1, fill);
	fill_rect(cv, x, y, x + 120, y + 72, white);
	fill_rect(cv, x + 28, y + 72, x + 92, y + 84, white);
	fill_rect(cv, x + 24, y - 6, x + 60, y, white);
	disc(cv, cx, cy, 28, dark);
	disc(cv, cx, cy, 17, rgb(90, 170, 230, cv->bpp));
	disc(cv, cx - 6, cy - 6, 5, white);
	disc(cv, x + 104, y + 12, 6, rgb(200, 40, 40, cv->bpp));
	draw_text(cv, x + 160, b->y0 + 40, b->label, 4, white);
}

/* One file-driven 0103 page. Line 1 is the title, line 2 the layout,
 * and the remaining lines are body text. */
static int page_0103_buttons(const char *layout, struct rect *out)
{
	static const char *run_ids[] = { "run", "skip", "back", "stop" };
	static const char *run_l[] = { "RUN", "SKIP", "BACK", "STOP" };
	static const char *consent_ids[] = { "run", "skip", "back", "stop" };
	static const char *consent_l[] = { "ALLOW ONCE", "SKIP", "BACK", "STOP" };
	static const char *watch_ids[] = { "done", "skip", "back", "stop" };
	static const char *watch_l[] = { "DONE", "SKIP", "BACK", "STOP" };
	static const char *heard_ids[] = { "heard", "notheard", "blip", "wrong", "partial",
					   "na", "repeat", "skip", "back", "stop" };
	static const char *heard_l[] = { "HEARD", "NOT HEARD", "BLIP ONLY", "WRONG SPEAKER", "PARTIAL",
					 "NOT AVAILABLE", "REPEAT", "SKIP", "BACK", "STOP" };
	static const char *ask_ids[] = { "pass", "fail", "partial", "na",
					 "repeat", "skip", "back", "stop" };
	static const char *ask_l[] = { "PASS", "FAILED", "PARTIAL", "NOT AVAILABLE",
				       "REPEAT", "SKIP", "BACK", "STOP" };
	static const char *after_ids[] = { "next", "repeat", "back", "stop" };
	static const char *after_l[] = { "NEXT", "REPEAT", "BACK", "STOP" };
	static const char *review_ids[] = { "next", "prev", "back" };
	static const char *review_l[] = { "NEXT PAGE", "PREV PAGE", "BACK" };
	static const char *info_ids[] = { "next" };
	static const char *info_l[] = { "CONTINUE" };
	static const char *stop_ids[] = { "stop" };
	static const char *stop_l[] = { "STOP" };
	static const char *stage_ids[] = { "done", "skip", "stop" };
	static const char *stage_l[] = { "DONE", "SKIP", "STOP" };
	static const char *yesno_ids[] = { "yes", "no", "partial", "unknown", "repeat", "skip", "stop" };
	static const char *yesno_l[] = { "YES", "NO", "PARTIAL", "UNKNOWN", "REPEAT", "SKIP", "STOP" };
	static const char *motion_ids[] = { "fixed", "moving", "partial", "unknown", "repeat", "skip", "stop" };
	static const char *motion_l[] = { "FIXED", "MOVING", "PARTIAL", "UNKNOWN", "REPEAT", "SKIP", "STOP" };
	static const char *where_ids[] = { "fl", "fr", "rl", "rr", "multi",
					   "notheard", "unknown", "repeat", "skip", "stop" };
	static const char *where_l[] = { "FRONT LEFT", "FRONT RIGHT", "REAR LEFT", "REAR RIGHT", "MULTIPLE",
					 "SILENT", "UNSURE", "REPEAT", "SKIP", "STOP" };
	static const char *side_ids[] = { "left", "right", "front", "rear", "all",
					  "notheard", "unknown", "repeat", "skip", "stop" };
	static const char *side_l[] = { "LEFT SIDE", "RIGHT SIDE", "FRONT PAIR", "REAR PAIR", "ALL OR MIXED",
					"SILENT", "UNSURE", "REPEAT", "SKIP", "STOP" };
	static const char *spk_ids[] = { "correct", "wrong", "multi", "notheard",
					 "repeat", "skip", "back", "stop" };
	static const char *spk_l[] = { "CORRECT", "WRONG SPEAKER", "MULTIPLE SPEAKERS", "NOT HEARD",
				       "REPEAT", "SKIP", "BACK", "STOP" };
	static const char *adjust_ids[] = { "down5", "down", "up", "up5", "reset",
					    "done", "repeat", "skip", "back", "stop" };
	static const char *adjust_l[] = { "DOWN 5", "DOWN 1", "UP 1", "UP 5", "RESET",
					  "DONE", "REPEAT", "SKIP", "BACK", "STOP" };
	static const char *call_ids[] = { "answer", "hangup", "transfer", "mute", "voldown",
					  "volup", "done", "repeat", "skip", "stop" };
	static const char *call_l[] = { "ANSWER", "END CALL", "SWITCH AUDIO", "MUTE", "VOL DOWN",
					"VOL UP", "DONE", "REPEAT", "SKIP", "STOP" };
	static const char *source_ids[] = { "voldown", "volup", "mute", "skip", "back", "stop" };
	static const char *source_l[] = { "VOL DOWN", "VOL UP", "MUTE", "SKIP", "BACK", "STOP" };
	static const char *resume_ids[] = { "resume", "restart", "back", "stop" };
	static const char *resume_l[] = { "RESUME", "START OVER", "BACK", "STOP" };
	static const char *scope_ids[] = { "new", "all", "back", "stop" };
	static const char *scope_l[] = { "NEW TESTS ONLY", "ALL TESTS", "BACK", "STOP" };
	static const char *tuner_ids[] = { "seekdn", "down", "up", "seekup", "mhz",
					   "done", "repeat", "skip", "back", "stop" };
	static const char *tuner_l[] = { "SEEK DOWN", "DOWN 0.1", "UP 0.1", "SEEK UP", "UP 1.0",
					 "DONE", "REPEAT", "SKIP", "BACK", "STOP" };
	static const char *preset_ids[] = { "prevst", "nextst", "done", "repeat", "skip", "stop" };
	static const char *preset_l[] = { "PREV STATION", "NEXT STATION", "DONE", "REPEAT", "SKIP", "STOP" };
	static const char *cs_ids[] = { "live", "auto", "pe11", "park", "reverse", "combined",
					"monitor", "results", "factory", "checklist", "remote", "back" };
	static const char *cs_l[] = { "LIVE CAMERA", "AUTO REVERSE", "REVERSE INPUT", "STEERING PARK",
				      "STEERING REVERSE", "COMBINED TEST", "SIGNAL MONITOR", "RESULTS AND REVIEW",
				      "FACTORY ENTRY", "CHECKLIST", "REMOTE BUTTONS", "BACK" };
	const char **ids = info_ids, **labels = info_l;
	int n = 1, cols = 1, i, rows, w, h = 62;

	if (!strcmp(layout, "camsteer")) {
		ids = cs_ids; labels = cs_l; n = 12; cols = 3; h = 76;
	}
	if (!strcmp(layout, "strip")) {
		w = (PANEL_W - GAP) / 3;
		for (i = 0; i < 3; i++) {
			out[i].x0 = GAP + i * w;
			out[i].x1 = out[i].x0 + w - GAP;
			out[i].y0 = 418;
			out[i].y1 = PANEL_H - 4;
			out[i].id = stage_ids[i];
			out[i].label = stage_l[i];
		}
		return 3;
	}
	if (!strcmp(layout, "stage")) {
		ids = stage_ids; labels = stage_l; n = cols = 3;
	} else if (!strcmp(layout, "yesno")) {
		ids = yesno_ids; labels = yesno_l; n = 7; cols = 4;
	} else if (!strcmp(layout, "motion")) {
		ids = motion_ids; labels = motion_l; n = 7; cols = 4;
	} else if (!strcmp(layout, "where")) {
		ids = where_ids; labels = where_l; n = 10; cols = 5;
	} else if (!strcmp(layout, "side")) {
		ids = side_ids; labels = side_l; n = 10; cols = 5;
	} else if (!strcmp(layout, "spk")) {
		ids = spk_ids; labels = spk_l; n = 8; cols = 4;
	} else if (!strcmp(layout, "adjust")) {
		ids = adjust_ids; labels = adjust_l; n = 10; cols = 5;
	} else if (!strcmp(layout, "call")) {
		ids = call_ids; labels = call_l; n = 10; cols = 5;
	} else if (!strcmp(layout, "source")) {
		ids = source_ids; labels = source_l; n = 6; cols = 3;
	} else if (!strcmp(layout, "scope")) {
		ids = scope_ids; labels = scope_l; n = cols = 4;
	} else if (!strcmp(layout, "tuner")) {
		ids = tuner_ids; labels = tuner_l; n = 10; cols = 5;
	} else if (!strcmp(layout, "preset")) {
		ids = preset_ids; labels = preset_l; n = 6; cols = 3;
	} else if (!strcmp(layout, "resume")) {
		ids = resume_ids; labels = resume_l; n = cols = 4;
	} else if (!strcmp(layout, "run")) {
		ids = run_ids; labels = run_l; n = cols = 4;
	} else if (!strcmp(layout, "consent")) {
		ids = consent_ids; labels = consent_l; n = cols = 4;
	} else if (!strcmp(layout, "watch")) {
		ids = watch_ids; labels = watch_l; n = cols = 4;
	} else if (!strcmp(layout, "tone")) {
		static const char *tone_ids[]={"heard","blip","notheard","skip","back","stop"};
		static const char *tone_labels[]={"STEADY BEEP","CLICK ONLY","SILENCE","UNSURE / SKIP","BACK","STOP"};
		ids=tone_ids; labels=tone_labels; n=6; cols=3;
	} else if (!strcmp(layout, "heard")) {
		ids = heard_ids; labels = heard_l; n = 10; cols = 5;
	} else if (!strcmp(layout, "ask")) {
		ids = ask_ids; labels = ask_l; n = 8; cols = 4;
	} else if (!strcmp(layout, "after")) {
		ids = after_ids; labels = after_l; n = cols = 4;
	} else if (!strcmp(layout, "review")) {
		ids = review_ids; labels = review_l; n = cols = 3;
	} else if (!strcmp(layout, "busy") || !strncmp(layout, "target:", 7)) {
		ids = stop_ids; labels = stop_l; n = cols = 1;
	} else if (!strcmp(layout, "none")) {
		return 0;
	}
	rows = (n + cols - 1) / cols;
	w = (PANEL_W - GAP) / cols;
	for (i = 0; i < n; i++) {
		out[i].x0 = GAP + (i % cols) * w;
		out[i].x1 = out[i].x0 + w - GAP;
		out[i].y0 = PANEL_H - (rows - i / cols) * (h + GAP);
		out[i].y1 = out[i].y0 + h;
		out[i].id = ids[i];
		out[i].label = labels[i];
	}
	return n;
}

static void chomp(char *s)
{
	s[strcspn(s, "\r\n")] = 0;
}

static void draw_page_0103(struct canvas *cv, const char *path)
{
	struct rect buttons[12];
	char title[128] = "0103", layout[32] = "none", line[512], row[80];
	FILE *fp = fopen(path, "r");
	int n, y = 50, bottom, cols = 64;

	if (fp) {
		if (!fgets(title, sizeof(title), fp))
			title[0] = 0;
		if (!fgets(layout, sizeof(layout), fp))
			strcpy(layout, "none");
	}
	chomp(title);
	chomp(layout);
	n = page_0103_buttons(layout, buttons);
	bottom = n ? buttons[0].y0 - 6 : PANEL_H - 6;
	if (!strcmp(layout, "strip")) {
		/* The camera owns rows 0-391. Only the control strip is painted. */
		fill_rect(cv, 0, 392, cv->w, cv->h, rgb(12, 28, 48, cv->bpp));
		title[64] = 0;
		draw_text(cv, 14, 398, title, 2, rgb(255, 220, 80, cv->bpp));
	} else {
		paint_title(cv, title);
	}
	while (fp && strcmp(layout, "strip") && fgets(line, sizeof(line), fp)) {
		char *p = line;
		unsigned color = rgb(240, 240, 240, cv->bpp);

		chomp(line);
		for (char *u = line; *u; u++)
			if (*u == '_')
				*u = '-';
		if (*p == '!') {
			color = rgb(255, 220, 80, cv->bpp);
			p++;
		} else if (*p == '>') {
			color = rgb(150, 230, 160, cv->bpp);
			p++;
		}
		while (*p && y + 14 <= bottom) {
			int len = (int)strlen(p), cut = len;

			if (len > cols) {
				cut = cols;
				while (cut > 20 && p[cut] != ' ')
					cut--;
				if (cut == 20)
					cut = cols;
			}
			memcpy(row, p, (size_t)cut);
			row[cut] = 0;
			draw_text(cv, 14, y, row, 2, color);
			y += 19;
			p += cut;
			while (*p == ' ')
				p++;
		}
	}
	if (fp)
		fclose(fp);
	{
		int tx, ty;

		if (sscanf(layout, "target:%d:%d", &tx, &ty) == 2)
			fill_rect(cv, tx - 25, ty - 25, tx + 25, ty + 25, rgb(255, 220, 80, cv->bpp));
	}
	for (int i = 0; i < n; i++) {
		unsigned fill = !strcmp(buttons[i].id, "stop") ? rgb(170, 40, 40, cv->bpp) :
				rgb(28, 92, 156, cv->bpp);

		const char *sp = strchr(buttons[i].label, ' ');
		unsigned white = rgb(255, 255, 255, cv->bpp);

		if (sp && text_width(buttons[i].label, 2) >= buttons[i].x1 - buttons[i].x0 - 8) {
			struct rect half = buttons[i];
			char first[32];
			int mid = (half.y0 + half.y1) / 2;

			fill_rect(cv, half.x0, half.y0, half.x1, half.y1, fill);
			snprintf(first, sizeof(first), "%.*s", (int)(sp - buttons[i].label), buttons[i].label);
			half.y1 = mid;
			draw_centered(cv, &half, first, 2, white);
			half.y0 = mid;
			half.y1 = buttons[i].y1;
			draw_centered(cv, &half, sp + 1, 2, white);
			continue;
		}
		paint_buttons(cv, &buttons[i], 1, fill, white);
	}
}

static void route_buttons(struct rect *out)
{
	static const char *ids[] = {
		"startfull", "individual", "repeat", "save",
		"stop", "disabled", "back", "",
		"", "", "", ""
	};
	static const char *labels[] = {
		"START FULL TEST", "INDIVIDUAL TEST", "REPEAT CURRENT", "SAVE RESULTS",
		"STOP", "DISABLED", "BACK", "",
		"", "", "", ""
	};
	int bw = (PANEL_W - GAP * (COLS + 1)) / COLS;
	int bh = (PANEL_H - TITLE_H - GAP * (ROWS + 1)) / ROWS;
	int i;

	for (i = 0; i < COLS * ROWS; i++) {
		int col = i % COLS;
		int row = i / COLS;

		out[i].x0 = GAP + col * (bw + GAP);
		out[i].y0 = TITLE_H + GAP + row * (bh + GAP);
		out[i].x1 = out[i].x0 + bw;
		out[i].y1 = out[i].y0 + bh;
		out[i].id = ids[i];
		out[i].label = labels[i];
	}
}

static void route_ask_buttons(struct rect *out)
{
	static const char *ids[] = { "start", "skip", "back" };
	static const char *labels[] = { "START", "SKIP", "BACK" };
	int i;

	for (i = 0; i < 3; i++) {
		out[i].x0 = GAP + i * ((PANEL_W - GAP) / 3);
		out[i].y0 = 180;
		out[i].x1 = out[i].x0 + ((PANEL_W - GAP) / 3) - GAP;
		out[i].y1 = 400;
		out[i].id = ids[i];
		out[i].label = labels[i];
	}
}

static void draw_routes(struct canvas *cv)
{
	struct rect buttons[12];
	unsigned fill = rgb(28, 92, 156, cv->bpp);
	unsigned text = rgb(255, 255, 255, cv->bpp);

	route_buttons(buttons);
	paint_title(cv, "AUDIO FULL DIAGNOSTIC");
	paint_buttons(cv, buttons, 12, fill, text);
}

static void test_buttons(struct rect *out)
{
	static const char *ids[] = {
		"dac", "mixer", "left", "right",
		"mod9", "bal0", "bal30", "fad0",
		"fad30", "save", "back", ""
	};
	static const char *labels[] = {
		"DAC 2S", "MIXER 2S", "LEFT 2S", "RIGHT 2S",
		"IOCTL9 0x4D", "BAL 0", "BAL 30", "FADE 0",
		"FADE 30", "SAVE RESULTS", "BACK", ""
	};
	int bw = (PANEL_W - GAP * (COLS + 1)) / COLS;
	int bh = (PANEL_H - TITLE_H - GAP * (ROWS + 1)) / ROWS;
	int i;

	for (i = 0; i < COLS * ROWS; i++) {
		int col = i % COLS;
		int row = i / COLS;

		out[i].x0 = GAP + col * (bw + GAP);
		out[i].y0 = TITLE_H + GAP + row * (bh + GAP);
		out[i].x1 = out[i].x0 + bw;
		out[i].y1 = out[i].y0 + bh;
		out[i].id = ids[i];
		out[i].label = labels[i];
	}
}

static void draw_tests(struct canvas *cv)
{
	struct rect buttons[12];
	unsigned fill = rgb(28, 92, 156, cv->bpp);
	unsigned text = rgb(255, 255, 255, cv->bpp);

	test_buttons(buttons);
	paint_title(cv, "INDIVIDUAL TEST  TAP ONE");
	paint_buttons(cv, buttons, 12, fill, text);
}

static void draw_route_ask(struct canvas *cv, const char *title)
{
	struct rect buttons[3];
	unsigned fill = rgb(28, 92, 156, cv->bpp);
	unsigned text = rgb(255, 255, 255, cv->bpp);

	route_ask_buttons(buttons);
	paint_title(cv, title && title[0] ? title : "ROUTE");
	draw_text(cv, 40, 80, "TWO SECOND TONE AT VOLUME 20", 3,
		  rgb(255, 220, 80, cv->bpp));
	draw_text(cv, 40, 120, "CAR SPEAKERS  NOT HEADPHONES", 3,
		  rgb(240, 240, 240, cv->bpp));
	paint_buttons(cv, buttons, 3, fill, text);
}

static void draw_actions(struct canvas *cv, const char *title)
{
	struct rect buttons[6];
	unsigned fill = rgb(28, 92, 156, cv->bpp);
	unsigned text = rgb(255, 255, 255, cv->bpp);

	action_buttons(buttons);
	paint_title(cv, title && title[0] ? title : "TEST");
	paint_buttons(cv, buttons, 6, fill, text);
}

static void draw_running(struct canvas *cv, const char *title, const char *line1, const char *line2)
{
	struct rect button;
	unsigned fill = rgb(168, 40, 40, cv->bpp);

	stop_button(&button);
	paint_title(cv, title && title[0] ? title : "RUNNING");
	draw_text(cv, 40, 80, "LIVE MEASUREMENT", 3, rgb(240, 240, 240, cv->bpp));
	if (line1)
		draw_text(cv, 40, 140, line1, 3, rgb(255, 220, 80, cv->bpp));
	if (line2)
		draw_text(cv, 40, 190, line2, 3, rgb(255, 220, 80, cv->bpp));
	draw_text(cv, 40, 260, "TAP STOP TO END THIS RUN", 3, rgb(240, 240, 240, cv->bpp));
	paint_buttons(cv, &button, 1, fill, rgb(255, 255, 255, cv->bpp));
}

static void heard_buttons(struct rect *out)
{
	static const char *ids[] = { "heard", "notheard", "repeat", "skip" };
	static const char *labels[] = { "HEARD", "NOT HEARD", "REPEAT", "SKIP" };
	int i;

	for (i = 0; i < 4; i++) {
		int col = i % 2;
		int row = i / 2;

		out[i].x0 = GAP + col * ((PANEL_W / 2));
		out[i].y0 = 140 + row * 145;
		out[i].x1 = out[i].x0 + (PANEL_W / 2) - GAP - GAP / 2;
		out[i].y1 = out[i].y0 + 130;
		out[i].id = ids[i];
		out[i].label = labels[i];
	}
	out[4].x0 = 80;
	out[4].y0 = 425;
	out[4].x1 = 720;
	out[4].y1 = 470;
	out[4].id = "stop";
	out[4].label = "STOP";
}

static void ready_buttons(struct rect *out)
{
	confirm_buttons(out);
	out[0].id = "ready";
	out[0].label = "READY";
	out[1].id = "skip";
	out[1].label = "SKIP";
}

static void btchoice_buttons(struct rect *out)
{
	confirm_buttons(out);
	out[0].id = "speaker";
	out[0].label = "SPEAKER TEST";
	out[1].id = "observe";
	out[1].label = "OBSERVE";
}

static void grid4_buttons(struct rect *out, const char **ids, const char **labels)
{
	int i;

	for (i = 0; i < 4; i++) {
		int col = i % 2;
		int row = i / 2;

		out[i].x0 = GAP + col * ((PANEL_W / 2));
		out[i].y0 = 90 + row * 110;
		out[i].x1 = out[i].x0 + (PANEL_W / 2) - GAP - GAP / 2;
		out[i].y1 = out[i].y0 + 96;
		out[i].id = ids[i];
		out[i].label = labels[i];
	}
}

static void connect_buttons(struct rect *out)
{
	static const char *ids[] = { "connected", "retry", "skip", "stop" };
	static const char *labels[] = { "CONNECTED", "RETRY", "SKIP", "STOP" };

	grid4_buttons(out, ids, labels);
}

static void playask_buttons(struct rect *out)
{
	static const char *ids[] = { "playing", "retry", "skip", "stop" };
	static const char *labels[] = { "PLAYING", "RETRY", "SKIP", "STOP" };

	grid4_buttons(out, ids, labels);
}

static void btheard_buttons(struct rect *out)
{
	static const char *ids[] = { "heard", "notheard", "repeat", "skip", "stop" };
	int i;

	heard_buttons(out);
	for (i = 0; i < 4; i++) {
		out[i].y0 = 80 + (i / 2) * 120;
		out[i].y1 = out[i].y0 + 108;
	}
	out[4].x0 = 80;
	out[4].y0 = 330;
	out[4].x1 = 720;
	out[4].y1 = 450;
	out[4].id = ids[4];
	out[4].label = "STOP";
}

static void volume_buttons(struct rect *out)
{
	confirm_buttons(out);
	out[0].id = "voldown";
	out[0].label = "VOL DOWN";
	out[1].id = "volup";
	out[1].label = "VOL UP";
}

static void draw_confirm(struct canvas *cv)
{
	struct rect buttons[2];
	unsigned fill = rgb(28, 92, 156, cv->bpp);
	unsigned text = rgb(255, 255, 255, cv->bpp);

	confirm_buttons(buttons);
	paint_title(cv, "CONFIRM FINISH");
	draw_text(cv, 40, 80, "A SINGLE TAP DOES NOT SHUT DOWN", 3,
		  rgb(240, 240, 240, cv->bpp));
	paint_buttons(cv, buttons, 2, fill, text);
}

static void draw_heard(struct canvas *cv, const char *step)
{
	struct rect buttons[5];
	unsigned fill = rgb(28, 92, 156, cv->bpp);
	unsigned text = rgb(255, 255, 255, cv->bpp);

	heard_buttons(buttons);
	paint_title(cv, "DID YOU HEAR THAT?");
	draw_text(cv, 40, 70, step && step[0] ? step : "AUDIO STEP", 3,
		  rgb(255, 220, 80, cv->bpp));
	draw_text(cv, 40, 110, "SKIP IS NOT A FAILED PATH", 2,
		  rgb(240, 240, 240, cv->bpp));
	paint_buttons(cv, buttons, 5, fill, text);
}

static void seen_buttons(struct rect *out)
{
	static const char *ids[] = { "seen", "notseen", "repeat", "skip" };
	static const char *labels[] = { "SEEN", "NOT SEEN", "REPEAT", "SKIP" };
	int i;

	for (i = 0; i < 4; i++) {
		int col = i % 2;
		int row = i / 2;

		out[i].x0 = GAP + col * ((PANEL_W / 2));
		out[i].y0 = 150 + row * 155;
		out[i].x1 = out[i].x0 + (PANEL_W / 2) - GAP - GAP / 2;
		out[i].y1 = out[i].y0 + 140;
		out[i].id = ids[i];
		out[i].label = labels[i];
	}
}

static void draw_seen(struct canvas *cv, const char *step)
{
	struct rect buttons[4];
	unsigned fill = rgb(28, 92, 156, cv->bpp);
	unsigned text = rgb(255, 255, 255, cv->bpp);

	seen_buttons(buttons);
	paint_title(cv, "DID YOU SEE THE PICTURE?");
	draw_text(cv, 40, 70, step && step[0] ? step : "CAMERA PREVIEW", 3,
		  rgb(255, 220, 80, cv->bpp));
	draw_text(cv, 40, 110, "SKIP IS NOT A FAILED PATH", 2,
		  rgb(240, 240, 240, cv->bpp));
	paint_buttons(cv, buttons, 4, fill, text);
}

static void draw_ready(struct canvas *cv, const char *step)
{
	struct rect buttons[2];
	unsigned fill = rgb(28, 92, 156, cv->bpp);
	unsigned text = rgb(255, 255, 255, cv->bpp);

	ready_buttons(buttons);
	paint_title(cv, "WAIT FOR AUDIO SOURCE");
	draw_text(cv, 40, 70, step && step[0] ? step : "AUDIO SOURCE", 3,
		  rgb(255, 220, 80, cv->bpp));
	draw_text(cv, 40, 110, "READY STARTS THE LISTEN WINDOW", 2,
		  rgb(240, 240, 240, cv->bpp));
	paint_buttons(cv, buttons, 2, fill, text);
}

static void draw_btchoice(struct canvas *cv)
{
	struct rect buttons[2];
	unsigned fill = rgb(28, 92, 156, cv->bpp);
	unsigned text = rgb(255, 255, 255, cv->bpp);

	btchoice_buttons(buttons);
	paint_title(cv, "BLUETOOTH");
	draw_text(cv, 40, 70, "SPEAKER TEST OR OBSERVE ONLY", 3,
		  rgb(255, 220, 80, cv->bpp));
	draw_text(cv, 40, 110, "OBSERVE DOES NOT RESTORE SPEAKERS", 2,
		  rgb(240, 240, 240, cv->bpp));
	paint_buttons(cv, buttons, 2, fill, text);
}

static void draw_connect(struct canvas *cv, const char *step)
{
	struct rect buttons[4];
	unsigned fill = rgb(28, 92, 156, cv->bpp);
	unsigned text = rgb(255, 255, 255, cv->bpp);

	connect_buttons(buttons);
	paint_title(cv, "CONNECT YOUR PHONE TO CAR-KIT");
	draw_text(cv, 40, 56, step && step[0] ? step : "USER TAP IS NOT MCU PROOF", 2,
		  rgb(255, 220, 80, cv->bpp));
	paint_buttons(cv, buttons, 4, fill, text);
}

static void draw_playask(struct canvas *cv, const char *step)
{
	struct rect buttons[4];
	unsigned fill = rgb(28, 92, 156, cv->bpp);
	unsigned text = rgb(255, 255, 255, cv->bpp);

	playask_buttons(buttons);
	paint_title(cv, "START MUSIC ON YOUR PHONE");
	draw_text(cv, 40, 56, step && step[0] ? step : "USER TAP IS NOT MCU PROOF", 2,
		  rgb(255, 220, 80, cv->bpp));
	paint_buttons(cv, buttons, 4, fill, text);
}

static void draw_btheard(struct canvas *cv, const char *step)
{
	struct rect buttons[5];
	unsigned fill = rgb(28, 92, 156, cv->bpp);
	unsigned text = rgb(255, 255, 255, cv->bpp);

	btheard_buttons(buttons);
	paint_title(cv, "DO YOU HEAR MUSIC THROUGH THE CAR SPEAKERS?");
	draw_text(cv, 40, 50, step && step[0] ? step : "BLUETOOTH SPEAKER TEST", 2,
		  rgb(255, 220, 80, cv->bpp));
	paint_buttons(cv, buttons, 5, fill, text);
}

static void draw_volume(struct canvas *cv, const char *step, const char *vol)
{
	struct rect buttons[2];
	unsigned fill = rgb(28, 92, 156, cv->bpp);
	unsigned text = rgb(255, 255, 255, cv->bpp);
	char line[64];

	volume_buttons(buttons);
	paint_title(cv, "AUDIO VOLUME");
	draw_text(cv, 40, 70, step && step[0] ? step : "AUDIO STEP", 3,
		  rgb(255, 220, 80, cv->bpp));
	snprintf(line, sizeof(line), "UI VOLUME %s  CEILING 30", vol && vol[0] ? vol : "0");
	draw_text(cv, 40, 110, line, 2, rgb(240, 240, 240, cv->bpp));
	paint_buttons(cv, buttons, 2, fill, text);
}

static void live_volume_buttons(struct rect *out)
{
	static const char *ids[] = { "mute", "unmute", "stop", "home" };
	static const char *labels[] = { "MUTE", "UNMUTE", "STOP", "HOME" };
	int i;

	for (i = 0; i < 4; i++) {
		int col = i % 2;
		int row = i / 2;

		out[i].x0 = GAP + col * ((PANEL_W / 2));
		out[i].y0 = 150 + row * 155;
		out[i].x1 = out[i].x0 + (PANEL_W / 2) - GAP - GAP / 2;
		out[i].y1 = out[i].y0 + 140;
		out[i].id = ids[i];
		out[i].label = labels[i];
	}
}

static void draw_volume_live(struct canvas *cv, const char *step, const char *vol)
{
	struct rect buttons[4];
	unsigned fill = rgb(28, 92, 156, cv->bpp);
	unsigned text = rgb(255, 255, 255, cv->bpp);
	char line[80];
	const char *mute = "UNMUTED";
	const char *level = vol && vol[0] ? vol : "0";

	if (step && strstr(step, "MUTED") && !strstr(step, "UNMUTED"))
		mute = "MUTED";
	live_volume_buttons(buttons);
	paint_title(cv, "VOLUME AND MUTE");
	draw_text(cv, 40, 70, step && step[0] ? step : "LIVE VOLUME", 3,
		  rgb(255, 220, 80, cv->bpp));
	snprintf(line, sizeof(line), "VOLUME %s   STATUS %s", level, mute);
	draw_text(cv, 40, 110, line, 2, rgb(240, 240, 240, cv->bpp));
	paint_buttons(cv, buttons, 4, fill, text);
}

static void draw_corner(struct canvas *cv, const char *corner)
{
	struct rect box;
	unsigned fill = rgb(196, 140, 24, cv->bpp);
	unsigned text = rgb(20, 20, 20, cv->bpp);
	int size = 140;

	paint_title(cv, "TOUCH CALIBRATION");
	draw_text(cv, 40, 200, "TAP THE MARKED CORNER", 3, rgb(240, 240, 240, cv->bpp));
	draw_text(cv, 40, 240, corner, 4, rgb(255, 220, 80, cv->bpp));
	if (strcmp(corner, "TOP LEFT") == 0) {
		box.x0 = 8; box.y0 = TITLE_H + 8; box.x1 = 8 + size; box.y1 = TITLE_H + 8 + size;
	} else if (strcmp(corner, "TOP RIGHT") == 0) {
		box.x0 = PANEL_W - 8 - size; box.y0 = TITLE_H + 8; box.x1 = PANEL_W - 8; box.y1 = TITLE_H + 8 + size;
	} else if (strcmp(corner, "BOTTOM LEFT") == 0) {
		box.x0 = 8; box.y0 = PANEL_H - 8 - size; box.x1 = 8 + size; box.y1 = PANEL_H - 8;
	} else {
		box.x0 = PANEL_W - 8 - size; box.y0 = PANEL_H - 8 - size; box.x1 = PANEL_W - 8; box.y1 = PANEL_H - 8;
	}
	box.id = "corner";
	box.label = "TAP";
	fill_rect(cv, box.x0, box.y0, box.x1, box.y1, fill);
	draw_centered(cv, &box, "TAP", 4, text);
}

static void draw_center(struct canvas *cv)
{
	struct rect box;
	unsigned fill = rgb(196, 140, 24, cv->bpp);

	paint_title(cv, "TOUCH CALIBRATION");
	draw_text(cv, 180, 80, "TAP THE CENTER MARK", 3, rgb(240, 240, 240, cv->bpp));
	box.x0 = 330; box.y0 = 170; box.x1 = 470; box.y1 = 310;
	box.id = "center";
	box.label = "CENTER";
	fill_rect(cv, box.x0, box.y0, box.x1, box.y1, fill);
	draw_centered(cv, &box, "CENTER", 3, rgb(20, 20, 20, cv->bpp));
}

static void draw_result(struct canvas *cv, const char *line1, const char *line2)
{
	struct rect button;
	unsigned fill = rgb(28, 92, 156, cv->bpp);

	continue_button(&button);
	paint_title(cv, "CALIBRATION RESULT");
	draw_text(cv, 40, 90, "READ THIS RESULT", 3, rgb(240, 240, 240, cv->bpp));
	if (line1)
		draw_text(cv, 40, 150, line1, 3, rgb(255, 220, 80, cv->bpp));
	if (line2)
		draw_text(cv, 40, 200, line2, 3, rgb(255, 220, 80, cv->bpp));
	draw_text(cv, 40, 270, "TAP CONTINUE WHEN READY", 3, rgb(240, 240, 240, cv->bpp));
	paint_buttons(cv, &button, 1, fill, rgb(255, 255, 255, cv->bpp));
}

static void draw_test_result(struct canvas *cv, const char *name, const char *diag,
			     const char *hardware, const char *line1, const char *line2)
{
	struct rect buttons[2];
	struct rect badge;
	unsigned fill = rgb(28, 92, 156, cv->bpp);

	result_buttons(buttons);
	paint_title(cv, name && name[0] ? name : "TEST RESULT");
	draw_text(cv, 40, 70, "DIAGNOSTIC", 3, rgb(240, 240, 240, cv->bpp));
	badge.x0 = 280; badge.y0 = 60; badge.x1 = 520; badge.y1 = 110;
	fill_rect(cv, badge.x0, badge.y0, badge.x1, badge.y1, status_color(cv, diag));
	draw_centered(cv, &badge, diag && diag[0] ? diag : "NOT TESTED", 3, rgb(255, 255, 255, cv->bpp));
	draw_text(cv, 40, 130, "HARDWARE", 3, rgb(240, 240, 240, cv->bpp));
	badge.y0 = 120; badge.y1 = 170;
	fill_rect(cv, badge.x0, badge.y0, badge.x1, badge.y1, status_color(cv, hardware));
	draw_centered(cv, &badge, hardware && hardware[0] ? hardware : "UNKNOWN", 3, rgb(255, 255, 255, cv->bpp));
	if (line1)
		draw_text(cv, 40, 200, line1, 3, rgb(255, 220, 80, cv->bpp));
	if (line2)
		draw_text(cv, 40, 240, line2, 3, rgb(255, 220, 80, cv->bpp));
	draw_text(cv, 40, 300, "CABIN OR GLASS STAYS UNKNOWN UNTIL SEEN", 2,
		  rgb(240, 240, 240, cv->bpp));
	paint_buttons(cv, buttons, 2, fill, rgb(255, 255, 255, cv->bpp));
}

static void draw_safe(struct canvas *cv, const char *title, const char *line)
{
	paint_title(cv, title && title[0] ? title : "SAFE TO REMOVE SD CARD");
	draw_text(cv, 40, 160, line && line[0] ? line : "REMOVE THE CARD", 3,
		  rgb(255, 220, 80, cv->bpp));
	draw_text(cv, 40, 220, "THEN HOLD THE SCREEN", 3, rgb(240, 240, 240, cv->bpp));
	draw_text(cv, 40, 270, "FOR TWO SECONDS", 3, rgb(240, 240, 240, cv->bpp));
	draw_text(cv, 40, 340, "TO REBOOT FACTORY RADIO", 3, rgb(240, 240, 240, cv->bpp));
}

static void draw_message(struct canvas *cv, const char *text)
{
	char line[64];
	int y = 70;
	int n = 0;

	paint_title(cv, access("/etc/zcd-0103", F_OK) == 0 ? "ZCD7106 0105R2" : "ZCD7106 0100");
	while (*text && y < PANEL_H - 20) {
		if (*text == '\n' || n == 40) {
			line[n] = 0;
			draw_text(cv, 24, y, line, 3, rgb(240, 240, 240, cv->bpp));
			y += 32;
			n = 0;
			if (*text == '\n')
				text++;
			continue;
		}
		line[n++] = *text++;
	}
	if (n) {
		line[n] = 0;
		draw_text(cv, 24, y, line, 3, rgb(240, 240, 240, cv->bpp));
	}
}

/* Startup splash written by tools/audio/extract_toyota_splash.py.
 * Header: "ZSP1", u16 width, u16 height, u32 payload length, u32 CRC-32.
 * Runs: a count byte below 0x80 is that many plus one RGB pixels; otherwise
 * the next RGB pixel repeats (count & 0x7f) + 2 times.
 */
#define SPLASH_HEAD 16
#define SPLASH_MAX (256 * 1024)

static unsigned long le32(const unsigned char *p)
{
	return (unsigned long)p[0] | ((unsigned long)p[1] << 8) |
	       ((unsigned long)p[2] << 16) | ((unsigned long)p[3] << 24);
}

static unsigned long splash_crc(const unsigned char *p, unsigned long n)
{
	unsigned long table[256];
	unsigned long crc = 0xffffffffUL;
	unsigned long c;
	int i, bit;

	for (i = 0; i < 256; i++) {
		c = (unsigned long)i;
		for (bit = 0; bit < 8; bit++)
			c = (c >> 1) ^ ((c & 1) ? 0xedb88320UL : 0);
		table[i] = c;
	}
	while (n--)
		crc = table[(crc ^ *p++) & 0xff] ^ (crc >> 8);
	return crc ^ 0xffffffffUL;
}

/* Decode runs. Pixels are written only when cv is given. */
static int splash_runs(struct canvas *cv, const unsigned char *p, unsigned long n)
{
	unsigned long at = 0;
	unsigned total = 0;

	while (at < n) {
		unsigned c = p[at++];
		unsigned count = (c & 0x80) ? (c & 0x7f) + 2 : c + 1;
		unsigned need = (c & 0x80) ? 3 : count * 3;
		unsigned i;

		if (need > n - at || count > PANEL_W * PANEL_H - total)
			return -1;
		if (cv) {
			const unsigned char *s = p + at;
			int x = (int)(total % PANEL_W);
			int y = (int)(total / PANEL_W);
			int bytes = cv->bpp / 8;
			unsigned color = rgb(s[0], s[1], s[2], cv->bpp);
			unsigned char *d = cv->px + y * cv->stride + x * bytes;

			for (i = 0; i < count; i++) {
				if (!(c & 0x80)) {
					color = rgb(s[0], s[1], s[2], cv->bpp);
					s += 3;
				}
				d[0] = (unsigned char)(color & 0xff);
				d[1] = (unsigned char)((color >> 8) & 0xff);
				if (bytes == 4) {
					d[2] = (unsigned char)((color >> 16) & 0xff);
					d[3] = 0;
				}
				d += bytes;
				if (++x == PANEL_W) {
					x = 0;
					d = cv->px + ++y * cv->stride;
				}
			}
		}
		total += count;
		at += need;
	}
	return total == PANEL_W * PANEL_H ? 0 : -1;
}

static int draw_splash(struct canvas *cv, const char *path)
{
	unsigned char *buf;
	unsigned long n, len, cap;
	struct stat st;
	FILE *fp;
	int rc = -1;

	if (cv->w != PANEL_W || cv->h != PANEL_H || !cv->layout_ok ||
	    cv->stride < PANEL_W * (cv->bpp / 8) ||
	    cv->smem_len < (unsigned long)cv->stride * PANEL_H) {
		fprintf(stderr, "SPLASH unsupported framebuffer %dx%d bpp=%d stride=%d\n",
			cv->w, cv->h, cv->bpp, cv->stride);
		return -1;
	}
	if (stat(path, &st) != 0 || !S_ISREG(st.st_mode) || !(fp = fopen(path, "rb"))) {
		fprintf(stderr, "SPLASH missing %s\n", path);
		return -1;
	}
	cap = st.st_size > SPLASH_HEAD + SPLASH_MAX ? SPLASH_HEAD + SPLASH_MAX + 1 :
	      (unsigned long)st.st_size + 1;
	buf = malloc(cap);
	if (!buf) {
		fclose(fp);
		return -1;
	}
	len = (unsigned long)fread(buf, 1, cap, fp);
	fclose(fp);
	if (len <= SPLASH_HEAD || len > SPLASH_HEAD + SPLASH_MAX || memcmp(buf, "ZSP1", 4) != 0 ||
	    (buf[4] | (buf[5] << 8)) != PANEL_W || (buf[6] | (buf[7] << 8)) != PANEL_H) {
		fprintf(stderr, "SPLASH bad header\n");
		goto out;
	}
	n = le32(buf + 8);
	if (n != len - SPLASH_HEAD || splash_crc(buf + SPLASH_HEAD, n) != le32(buf + 12) ||
	    splash_runs(NULL, buf + SPLASH_HEAD, n) != 0) {
		fprintf(stderr, "SPLASH bad payload\n");
		goto out;
	}
	splash_runs(cv, buf + SPLASH_HEAD, n);
	printf("SPLASH drawn %dx%d bpp=%d stride=%d smem=%lu payload=%lu\n",
	       cv->w, cv->h, cv->bpp, cv->stride, cv->smem_len, n);
	rc = 0;
out:
	free(buf);
	return rc;
}

static int present(struct canvas *cv, const char *ppm)
{
	if (ppm)
		return write_ppm(cv, ppm);
	return 0;
}

int main(int argc, char **argv)
{
	struct canvas cv;
	const char *ppm = NULL;
	const char *mode = NULL;
	const char *arg1 = "";
	const char *arg2 = "";
	const char *arg3 = "";
	const char *arg4 = "";
	const char *arg5 = "";
	int host = 0;
	int x = -1;
	int y = -1;
	int host16 = 0;
	int i;

	for (i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--ppm") == 0 && i + 1 < argc)
			ppm = argv[++i];
		else if (strcmp(argv[i], "--host") == 0)
			host = 1;
		else if (strcmp(argv[i], "--host16") == 0)
			host = host16 = 1;
		else if (strcmp(argv[i], "--splash") == 0 && i + 1 < argc) {
			mode = "splash";
			arg1 = argv[++i];
		} else if (strcmp(argv[i], "--menu") == 0)
			mode = "menu";
		else if (strcmp(argv[i], "--menu-0103") == 0) {
			mode = "menu-0103";
			if (i + 1 < argc)
				arg1 = argv[++i];
		} else if (strcmp(argv[i], "--page-0103") == 0 && i + 1 < argc) {
			mode = "page-0103";
			arg1 = argv[++i];
		} else if (strcmp(argv[i], "--hit-menu-0103") == 0 && i + 2 < argc) {
			mode = "hit-menu-0103";
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--hit-page-0103") == 0 && i + 3 < argc) {
			mode = "hit-page-0103";
			arg1 = argv[++i];
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		}
		else if (strcmp(argv[i], "--actions") == 0) {
			mode = "actions";
			if (i + 1 < argc)
				arg1 = argv[++i];
		} else if (strcmp(argv[i], "--routes") == 0)
			mode = "routes";
		else if (strcmp(argv[i], "--tests") == 0)
			mode = "tests";
		else if (strcmp(argv[i], "--route-ask") == 0) {
			mode = "route-ask";
			if (i + 1 < argc)
				arg1 = argv[++i];
		} else if (strcmp(argv[i], "--confirm") == 0)
			mode = "confirm";
		else if (strcmp(argv[i], "--heard") == 0) {
			mode = "heard";
			if (i + 1 < argc)
				arg1 = argv[++i];
		} else if (strcmp(argv[i], "--seen") == 0) {
			mode = "seen";
			if (i + 1 < argc)
				arg1 = argv[++i];
		} else if (strcmp(argv[i], "--ready") == 0) {
			mode = "ready";
			if (i + 1 < argc)
				arg1 = argv[++i];
		} else if (strcmp(argv[i], "--btchoice") == 0)
			mode = "btchoice";
		else if (strcmp(argv[i], "--connect") == 0) {
			mode = "connect";
			if (i + 1 < argc)
				arg1 = argv[++i];
		} else if (strcmp(argv[i], "--playask") == 0) {
			mode = "playask";
			if (i + 1 < argc)
				arg1 = argv[++i];
		} else if (strcmp(argv[i], "--btheard") == 0) {
			mode = "btheard";
			if (i + 1 < argc)
				arg1 = argv[++i];
		} else if (strcmp(argv[i], "--volume") == 0) {
			mode = "volume";
			if (i + 1 < argc)
				arg1 = argv[++i];
			if (i + 1 < argc)
				arg2 = argv[++i];
		} else if (strcmp(argv[i], "--volume-live") == 0) {
			mode = "volume-live";
			if (i + 1 < argc)
				arg1 = argv[++i];
			if (i + 1 < argc)
				arg2 = argv[++i];
		}
		else if (strcmp(argv[i], "--cal-corner") == 0) {
			mode = "corner";
			if (i + 1 < argc)
				arg1 = argv[++i];
		} else if (strcmp(argv[i], "--cal-center") == 0)
			mode = "center";
		else if (strcmp(argv[i], "--cal-result") == 0) {
			mode = "result";
			if (i + 1 < argc)
				arg1 = argv[++i];
			if (i + 1 < argc)
				arg2 = argv[++i];
		} else if (strcmp(argv[i], "--text") == 0) {
			mode = "text";
			if (i + 1 < argc)
				arg1 = argv[++i];
		} else if (strcmp(argv[i], "--test-result") == 0) {
			mode = "test-result";
			if (i + 1 < argc)
				arg1 = argv[++i];
			if (i + 1 < argc)
				arg2 = argv[++i];
			if (i + 1 < argc)
				arg3 = argv[++i];
			if (i + 1 < argc)
				arg4 = argv[++i];
			if (i + 1 < argc)
				arg5 = argv[++i];
		} else if (strcmp(argv[i], "--safe-remove") == 0)
			mode = "safe";
		else if (strcmp(argv[i], "--card-removed") == 0)
			mode = "removed";
		else if (strcmp(argv[i], "--running") == 0) {
			mode = "running";
			if (i + 1 < argc)
				arg1 = argv[++i];
			if (i + 1 < argc)
				arg2 = argv[++i];
			if (i + 1 < argc)
				arg3 = argv[++i];
		}
		else if (strcmp(argv[i], "--hit-menu") == 0 && i + 2 < argc) {
			mode = "hit-menu";
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--hit-actions") == 0 && i + 2 < argc) {
			mode = "hit-actions";
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--hit-routes") == 0 && i + 2 < argc) {
			mode = "hit-routes";
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--hit-tests") == 0 && i + 2 < argc) {
			mode = "hit-tests";
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--hit-route-ask") == 0 && i + 2 < argc) {
			mode = "hit-route-ask";
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--hit-confirm") == 0 && i + 2 < argc) {
			mode = "hit-confirm";
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--hit-heard") == 0 && i + 2 < argc) {
			mode = "hit-heard";
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--hit-seen") == 0 && i + 2 < argc) {
			mode = "hit-seen";
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--hit-ready") == 0 && i + 2 < argc) {
			mode = "hit-ready";
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--hit-btchoice") == 0 && i + 2 < argc) {
			mode = "hit-btchoice";
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--hit-connect") == 0 && i + 2 < argc) {
			mode = "hit-connect";
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--hit-playask") == 0 && i + 2 < argc) {
			mode = "hit-playask";
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--hit-btheard") == 0 && i + 2 < argc) {
			mode = "hit-btheard";
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--hit-volume-live") == 0 && i + 2 < argc) {
			mode = "hit-volume-live";
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--hit-volume") == 0 && i + 2 < argc) {
			mode = "hit-volume";
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--hit-continue") == 0 && i + 2 < argc) {
			mode = "hit-continue";
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--hit-result") == 0 && i + 2 < argc) {
			mode = "hit-result";
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		} else if (strcmp(argv[i], "--hit-stop") == 0 && i + 2 < argc) {
			mode = "hit-stop";
			x = atoi(argv[++i]);
			y = atoi(argv[++i]);
		}
	}

	if (mode && strncmp(mode, "hit-", 4) == 0) {
		struct rect buttons[17];

		if (strcmp(mode, "hit-menu") == 0) {
			menu_buttons(buttons);
			printf("%s\n", hit_rects(buttons, 12, x, y));
		} else if (strcmp(mode, "hit-menu-0103") == 0) {
			int count = menu_0103_buttons(buttons);
			printf("%s\n", hit_rects(buttons, count, x, y));
		} else if (strcmp(mode, "hit-page-0103") == 0) {
			int n = page_0103_buttons(arg1, buttons);

			printf("%s\n", hit_rects(buttons, n, x, y));
		} else if (strcmp(mode, "hit-actions") == 0) {
			action_buttons(buttons);
			printf("%s\n", hit_rects(buttons, 6, x, y));
		} else if (strcmp(mode, "hit-routes") == 0) {
			route_buttons(buttons);
			printf("%s\n", hit_rects(buttons, 12, x, y));
		} else if (strcmp(mode, "hit-tests") == 0) {
			test_buttons(buttons);
			printf("%s\n", hit_rects(buttons, 12, x, y));
		} else if (strcmp(mode, "hit-route-ask") == 0) {
			route_ask_buttons(buttons);
			printf("%s\n", hit_rects(buttons, 3, x, y));
		} else if (strcmp(mode, "hit-stop") == 0) {
			stop_button(buttons);
			printf("%s\n", hit_rects(buttons, 1, x, y));
		} else if (strcmp(mode, "hit-confirm") == 0) {
			confirm_buttons(buttons);
			printf("%s\n", hit_rects(buttons, 2, x, y));
		} else if (strcmp(mode, "hit-heard") == 0) {
			heard_buttons(buttons);
			printf("%s\n", hit_rects(buttons, 5, x, y));
		} else if (strcmp(mode, "hit-seen") == 0) {
			seen_buttons(buttons);
			printf("%s\n", hit_rects(buttons, 4, x, y));
		} else if (strcmp(mode, "hit-ready") == 0) {
			ready_buttons(buttons);
			printf("%s\n", hit_rects(buttons, 2, x, y));
		} else if (strcmp(mode, "hit-btchoice") == 0) {
			btchoice_buttons(buttons);
			printf("%s\n", hit_rects(buttons, 2, x, y));
		} else if (strcmp(mode, "hit-connect") == 0) {
			connect_buttons(buttons);
			printf("%s\n", hit_rects(buttons, 4, x, y));
		} else if (strcmp(mode, "hit-playask") == 0) {
			playask_buttons(buttons);
			printf("%s\n", hit_rects(buttons, 4, x, y));
		} else if (strcmp(mode, "hit-btheard") == 0) {
			btheard_buttons(buttons);
			printf("%s\n", hit_rects(buttons, 5, x, y));
		} else if (strcmp(mode, "hit-volume") == 0) {
			volume_buttons(buttons);
			printf("%s\n", hit_rects(buttons, 2, x, y));
		} else if (strcmp(mode, "hit-volume-live") == 0) {
			live_volume_buttons(buttons);
			printf("%s\n", hit_rects(buttons, 4, x, y));
		} else if (strcmp(mode, "hit-result") == 0) {
			result_buttons(buttons);
			printf("%s\n", hit_rects(buttons, 2, x, y));
		} else {
			continue_button(buttons);
			printf("%s\n", hit_rects(buttons, 1, x, y));
		}
		return 0;
	}

	if (!mode) {
		fprintf(stderr, "usage: zcd-fb-menu --menu|--actions|--confirm|--cal-corner|--cal-center|--cal-result|--text|--hit-*\n");
		return 1;
	}

	if (host || ppm) {
		if (open_mem(&cv) != 0)
			return 1;
		if (host16) {
			cv.bpp = 16;
			cv.stride = PANEL_W * 2;
		}
	} else if (open_fb(&cv) != 0) {
		return 1;
	}

	if (strcmp(mode, "splash") == 0) {
		if (draw_splash(&cv, arg1) != 0) {
			if (host || ppm)
				free(cv.px);
			else
				close_fb(&cv);
			return 2;
		}
	} else if (strcmp(mode, "menu") == 0)
		draw_menu(&cv);
	else if (strcmp(mode, "menu-0103") == 0) {
		struct rect buttons[17];

		int count = menu_0103_buttons(buttons);
		paint_title(&cv, arg1[0] ? arg1 : "ZCD7106 0105R2 HARDWARE TEST");
		paint_buttons(&cv, buttons, count==17 ? 16 : count, rgb(28, 92, 156, cv.bpp), rgb(255, 255, 255, cv.bpp));
		if (count==17) paint_camsteer(&cv, &buttons[16]);
	} else if (strcmp(mode, "page-0103") == 0)
		draw_page_0103(&cv, arg1);
	else if (strcmp(mode, "actions") == 0)
		draw_actions(&cv, arg1);
	else if (strcmp(mode, "routes") == 0)
		draw_routes(&cv);
	else if (strcmp(mode, "tests") == 0)
		draw_tests(&cv);
	else if (strcmp(mode, "route-ask") == 0)
		draw_route_ask(&cv, arg1);
	else if (strcmp(mode, "confirm") == 0)
		draw_confirm(&cv);
	else if (strcmp(mode, "heard") == 0)
		draw_heard(&cv, arg1);
	else if (strcmp(mode, "seen") == 0)
		draw_seen(&cv, arg1);
	else if (strcmp(mode, "ready") == 0)
		draw_ready(&cv, arg1);
	else if (strcmp(mode, "btchoice") == 0)
		draw_btchoice(&cv);
	else if (strcmp(mode, "connect") == 0)
		draw_connect(&cv, arg1);
	else if (strcmp(mode, "playask") == 0)
		draw_playask(&cv, arg1);
	else if (strcmp(mode, "btheard") == 0)
		draw_btheard(&cv, arg1);
	else if (strcmp(mode, "volume") == 0)
		draw_volume(&cv, arg1, arg2);
	else if (strcmp(mode, "volume-live") == 0)
		draw_volume_live(&cv, arg1, arg2);
	else if (strcmp(mode, "corner") == 0)
		draw_corner(&cv, arg1);
	else if (strcmp(mode, "center") == 0)
		draw_center(&cv);
	else if (strcmp(mode, "result") == 0)
		draw_result(&cv, arg1, arg2);
	else if (strcmp(mode, "test-result") == 0)
		draw_test_result(&cv, arg1, arg2, arg3, arg4, arg5);
	else if (strcmp(mode, "safe") == 0)
		draw_safe(&cv, "SAFE TO REMOVE SD CARD", "REMOVE THE CARD");
	else if (strcmp(mode, "removed") == 0)
		draw_safe(&cv, "CARD REMOVED", "HOLD TO REBOOT FACTORY");
	else if (strcmp(mode, "running") == 0)
		draw_running(&cv, arg1, arg2, arg3);
	else
		draw_message(&cv, arg1);

	present(&cv, ppm);
	if (host || ppm)
		free(cv.px);
	else
		close_fb(&cv);
	return 0;
}

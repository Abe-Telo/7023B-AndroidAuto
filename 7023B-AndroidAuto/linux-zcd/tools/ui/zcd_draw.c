#define _DEFAULT_SOURCE
#include "zcd_draw.h"
#include "zcd_font.h"

#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#ifdef __linux__
#include <linux/fb.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#endif

unsigned zcd_rgb(unsigned r, unsigned g, unsigned b, int bpp)
{
	if (bpp == 16)
		return ((r >> 3) << 11) | ((g >> 2) << 5) | (b >> 3);
	return (r << 16) | (g << 8) | b;
}

int zcd_open_mem(struct zcd_canvas *cv)
{
	memset(cv, 0, sizeof(*cv));
	cv->w = ZCD_PANEL_W;
	cv->h = ZCD_PANEL_H;
	cv->bpp = 32;
	cv->stride = cv->w * 4;
	cv->smem_len = (unsigned long)cv->stride * cv->h;
	cv->px = calloc(1, cv->smem_len);
	cv->fd = -1;
	return cv->px ? 0 : -1;
}

int zcd_open_fb(struct zcd_canvas *cv)
{
#ifdef __linux__
	struct fb_var_screeninfo v;
	struct fb_fix_screeninfo f;

	memset(cv, 0, sizeof(*cv));
	{
		/* Offline stand-in for /dev/fb0. Ignored by the live package. */
		const char *file = getenv("ZCD_UI_FBFILE");
		const char *live = getenv("ZCD_LIVE_PACKAGE");

		if (file && file[0] && !(live && !strcmp(live, "1"))) {
			if (zcd_open_mem(cv))
				return -1;
			cv->fd = open(file, O_RDWR | O_CREAT | O_TRUNC, 0600);
			if (cv->fd < 0 || ftruncate(cv->fd, (off_t)cv->smem_len))
				return -1;
			cv->front = mmap(NULL, cv->smem_len, PROT_READ | PROT_WRITE, MAP_SHARED, cv->fd, 0);
			if (cv->front == MAP_FAILED)
				return -1;
			cv->mapped = 1;
			return 0;
		}
	}
	cv->fd = open("/dev/fb0", O_RDWR);
	if (cv->fd < 0)
		return -1;
	if (ioctl(cv->fd, FBIOGET_VSCREENINFO, &v) || ioctl(cv->fd, FBIOGET_FSCREENINFO, &f)) {
		close(cv->fd);
		return -1;
	}
	cv->w = (int)v.xres;
	cv->h = (int)v.yres;
	cv->bpp = (int)v.bits_per_pixel;
	cv->stride = (int)f.line_length;
	cv->smem_len = f.smem_len;
	if (cv->w != ZCD_PANEL_W || cv->h != ZCD_PANEL_H || (cv->bpp != 16 && cv->bpp != 32)) {
		close(cv->fd);
		return -1;
	}
	if (v.xoffset || v.yoffset || cv->stride < cv->w * (cv->bpp / 8) ||
	    (unsigned)cv->stride > cv->smem_len / cv->h) {
		close(cv->fd);
		return -1;
	}
	cv->px = calloc(cv->h, cv->stride);
	if (!cv->px) {
		close(cv->fd);
		return -1;
	}
	cv->front = mmap(NULL, cv->smem_len, PROT_READ | PROT_WRITE, MAP_SHARED, cv->fd, 0);
	if (cv->front == MAP_FAILED) {
		free(cv->px);
		cv->px = NULL;
		close(cv->fd);
		return -1;
	}
	cv->mapped = 1;
	return 0;
#else
	(void)cv;
	return -1;
#endif
}

void zcd_present(struct zcd_canvas *cv)
{
	if (cv->mapped)
		memcpy(cv->front, cv->px, (size_t)cv->stride * cv->h);
}

void zcd_close(struct zcd_canvas *cv)
{
	if (!cv->px)
		return;
#ifdef __linux__
	if (cv->mapped)
		munmap(cv->front, cv->smem_len);
#endif
	free(cv->px);
	if (cv->fd >= 0)
		close(cv->fd);
	cv->px = NULL;
}

int zcd_write_ppm(struct zcd_canvas *cv, const char *path)
{
	FILE *fp = fopen(path, "wb");
	int x, y;

	if (!fp)
		return -1;
	fprintf(fp, "P6\n%d %d\n255\n", cv->w, cv->h);
	for (y = 0; y < cv->h; y++) {
		for (x = 0; x < cv->w; x++) {
			unsigned char *p = cv->px + y * cv->stride + x * (cv->bpp / 8);
			unsigned char rgb[3];

			if (cv->bpp == 16) {
				unsigned v = p[0] | (p[1] << 8);
				rgb[0] = (unsigned char)(((v >> 11) & 31) * 255 / 31);
				rgb[1] = (unsigned char)(((v >> 5) & 63) * 255 / 63);
				rgb[2] = (unsigned char)((v & 31) * 255 / 31);
			} else {
				rgb[0] = p[2];
				rgb[1] = p[1];
				rgb[2] = p[0];
			}
			fwrite(rgb, 1, 3, fp);
		}
	}
	return fclose(fp) == 0 ? 0 : -1;
}

void zcd_put(struct zcd_canvas *cv, int x, int y, unsigned color)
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

void zcd_fill(struct zcd_canvas *cv, int x0, int y0, int x1, int y1, unsigned color)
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
			zcd_put(cv, x, y, color);
}

void zcd_hline(struct zcd_canvas *cv, int x0, int x1, int y, unsigned color)
{
	int x;

	if (x0 > x1) {
		int t = x0;
		x0 = x1;
		x1 = t;
	}
	for (x = x0; x <= x1; x++)
		zcd_put(cv, x, y, color);
}

void zcd_vline(struct zcd_canvas *cv, int x, int y0, int y1, unsigned color)
{
	int y;

	if (y0 > y1) {
		int t = y0;
		y0 = y1;
		y1 = t;
	}
	for (y = y0; y <= y1; y++)
		zcd_put(cv, x, y, color);
}

void zcd_circle(struct zcd_canvas *cv, int cx, int cy, int rad, unsigned color, int fill)
{
	int x, y;

	for (y = -rad; y <= rad; y++) {
		for (x = -rad; x <= rad; x++) {
			int d = x * x + y * y;
			if (fill ? d <= rad * rad : d <= rad * rad && d >= (rad - 1) * (rad - 1))
				zcd_put(cv, cx + x, cy + y, color);
		}
	}
}

void zcd_round(struct zcd_canvas *cv, int x0, int y0, int x1, int y1, int rad,
	       unsigned fill, unsigned border)
{
	int x, y, w = x1 - x0, h = y1 - y0;

	if (rad * 2 > w)
		rad = w / 2;
	if (rad * 2 > h)
		rad = h / 2;
	for (y = y0; y < y1; y++) {
		for (x = x0; x < x1; x++) {
			int dx = 0, dy = 0, inside = 1, edge = 0;

			if (x < x0 + rad && y < y0 + rad) {
				dx = x0 + rad - x;
				dy = y0 + rad - y;
			} else if (x >= x1 - rad && y < y0 + rad) {
				dx = x - (x1 - rad - 1);
				dy = y0 + rad - y;
			} else if (x < x0 + rad && y >= y1 - rad) {
				dx = x0 + rad - x;
				dy = y - (y1 - rad - 1);
			} else if (x >= x1 - rad && y >= y1 - rad) {
				dx = x - (x1 - rad - 1);
				dy = y - (y1 - rad - 1);
			}
			if (dx || dy) {
				int d = dx * dx + dy * dy;
				inside = d <= rad * rad;
				edge = d >= (rad - 1) * (rad - 1);
			} else if (x == x0 || y == y0 || x == x1 - 1 || y == y1 - 1) {
				edge = 1;
			}
			if (inside)
				zcd_put(cv, x, y, edge ? border : fill);
		}
	}
}

int zcd_text_w(const char *s, int scale)
{
	return (int)strlen(s) * 8 * scale;
}

void zcd_text(struct zcd_canvas *cv, int x, int y, const char *s, int scale, unsigned color)
{
	int i, r, c, sx, sy;

	if (scale < 1)
		scale = 1;
	for (i = 0; s[i]; i++) {
		unsigned char ch = (unsigned char)s[i];
		const unsigned char *g;

		if (ch < 32 || ch > 127)
			ch = '?';
		g = ZCD_FONT8[ch - 32];
		for (r = 0; r < 8; r++) {
			for (c = 0; c < 8; c++) {
				if (g[r] & (1u << c)) {
					for (sy = 0; sy < scale; sy++)
						for (sx = 0; sx < scale; sx++)
							zcd_put(cv, x + i * 8 * scale + c * scale + sx,
								y + r * scale + sy, color);
				}
			}
		}
	}
}

void zcd_text_center(struct zcd_canvas *cv, int x0, int x1, int y, const char *s,
		     int scale, unsigned color)
{
	int w = zcd_text_w(s, scale);
	int x = x0 + ((x1 - x0) - w) / 2;

	zcd_text(cv, x, y, s, scale, color);
}

static void stroke_line(struct zcd_canvas *cv, int x0, int y0, int x1, int y1, unsigned color)
{
	int dx = abs(x1 - x0), sx = x0 < x1 ? 1 : -1;
	int dy = -abs(y1 - y0), sy = y0 < y1 ? 1 : -1;
	int err = dx + dy;

	for (;;) {
		int e2;

		zcd_put(cv, x0, y0, color);
		zcd_put(cv, x0 + 1, y0, color);
		if (x0 == x1 && y0 == y1)
			break;
		e2 = 2 * err;
		if (e2 >= dy) {
			err += dy;
			x0 += sx;
		}
		if (e2 <= dx) {
			err += dx;
			y0 += sy;
		}
	}
}

void zcd_icon(struct zcd_canvas *cv, int x, int y, int size, const char *name, unsigned color)
{
	int s = size;
	int m = s / 2;

	if (!strcmp(name, "Phone") || !strcmp(name, "Calls")) {
		stroke_line(cv, x + s / 5, y + s / 6, x + s / 3, y + s / 6, color);
		stroke_line(cv, x + s / 5, y + s / 6, x + s / 6, y + s / 2, color);
		stroke_line(cv, x + s / 6, y + s / 2, x + s / 2, y + 5 * s / 6, color);
		stroke_line(cv, x + s / 2, y + 5 * s / 6, x + 5 * s / 6, y + 2 * s / 3, color);
		stroke_line(cv, x + 5 * s / 6, y + 2 * s / 3, x + 5 * s / 6, y + s / 2, color);
	} else if (!strcmp(name, "Android Auto")) {
		stroke_line(cv, x + m, y + 2, x + 2, y + s - 3, color);
		stroke_line(cv, x + m, y + 2, x + s - 3, y + s - 3, color);
		stroke_line(cv, x + s / 3, y + 2 * s / 3, x + 2 * s / 3, y + 2 * s / 3, color);
	} else if (!strcmp(name, "Media") || !strcmp(name, "Bluetooth")) {
		if (!strcmp(name, "Bluetooth")) {
			stroke_line(cv, x + s / 3, y + 2, x + 2 * s / 3, y + m, color);
			stroke_line(cv, x + 2 * s / 3, y + m, x + s / 3, y + s - 3, color);
			stroke_line(cv, x + s / 3, y + 2, x + s / 3, y + s - 3, color);
			stroke_line(cv, x + s / 4, y + s / 3, x + 3 * s / 4, y + 2 * s / 3, color);
			stroke_line(cv, x + s / 4, y + 2 * s / 3, x + 3 * s / 4, y + s / 3, color);
		} else {
			zcd_circle(cv, x + s / 3, y + 2 * s / 3, s / 6, color, 0);
			zcd_circle(cv, x + 2 * s / 3, y + 2 * s / 3, s / 6, color, 0);
			zcd_vline(cv, x + s / 3 + s / 6, y + s / 4, y + 2 * s / 3, color);
			zcd_vline(cv, x + 2 * s / 3 + s / 6, y + s / 6, y + 2 * s / 3, color);
			stroke_line(cv, x + s / 3 + s / 6, y + s / 4, x + 2 * s / 3 + s / 6, y + s / 6, color);
		}
	} else if (!strcmp(name, "Settings") || !strcmp(name, "Sound")) {
		if (!strcmp(name, "Sound")) {
			zcd_fill(cv, x + 2, y + s / 3, x + s / 3, y + 2 * s / 3, color);
			stroke_line(cv, x + s / 3, y + s / 3, x + s / 2, y + s / 6, color);
			stroke_line(cv, x + s / 3, y + 2 * s / 3, x + s / 2, y + 5 * s / 6, color);
			zcd_vline(cv, x + s / 2, y + s / 6, y + 5 * s / 6, color);
			stroke_line(cv, x + 2 * s / 3, y + s / 3, x + 3 * s / 4, y + m, color);
			stroke_line(cv, x + 3 * s / 4, y + m, x + 2 * s / 3, y + 2 * s / 3, color);
		} else {
			zcd_hline(cv, x + 2, x + s - 3, y + s / 4, color);
			zcd_hline(cv, x + 2, x + s - 3, y + m, color);
			zcd_hline(cv, x + 2, x + s - 3, y + 3 * s / 4, color);
			zcd_circle(cv, x + s / 3, y + s / 4, 3, color, 1);
			zcd_circle(cv, x + 2 * s / 3, y + m, 3, color, 1);
			zcd_circle(cv, x + s / 2, y + 3 * s / 4, 3, color, 1);
		}
	} else if (!strcmp(name, "Home")) {
		stroke_line(cv, x + 2, y + m, x + m, y + 3, color);
		stroke_line(cv, x + m, y + 3, x + s - 3, y + m, color);
		zcd_fill(cv, x + s / 4, y + m, x + 3 * s / 4, y + s - 3, color);
	} else if (!strcmp(name, "Back")) {
		stroke_line(cv, x + s - 3, y + m, x + 3, y + m, color);
		stroke_line(cv, x + 3, y + m, x + m, y + s / 4, color);
		stroke_line(cv, x + 3, y + m, x + m, y + 3 * s / 4, color);
	} else if (!strcmp(name, "Mute")) {
		zcd_icon(cv, x, y, size, "Sound", color);
		stroke_line(cv, x + 2 * s / 3, y + s / 3, x + s - 3, y + 2 * s / 3, color);
		stroke_line(cv, x + s - 3, y + s / 3, x + 2 * s / 3, y + 2 * s / 3, color);
	} else if (!strcmp(name, "FM Radio")) {
		zcd_round(cv, x + 2, y + s / 3, x + s - 2, y + s - 2, 3, 0, color);
		zcd_circle(cv, x + s / 3, y + 2 * s / 3, s / 8, color, 0);
		stroke_line(cv, x + 2 * s / 3, y + s / 3, x + s - 4, y + 4, color);
	} else if (!strcmp(name, "USB")) {
		zcd_round(cv, x + s / 4, y + s / 3, x + 3 * s / 4, y + s - 2, 2, 0, color);
		zcd_fill(cv, x + s / 3, y + 3, x + 2 * s / 3, y + s / 3, color);
	} else if (!strcmp(name, "SD Card")) {
		zcd_round(cv, x + s / 4, y + 3, x + 3 * s / 4, y + s - 3, 2, 0, color);
		zcd_fill(cv, x + s / 3, y + 6, x + s / 3 + 3, y + s / 3, color);
		zcd_fill(cv, x + s / 2, y + 6, x + s / 2 + 3, y + s / 3, color);
	} else if (!strcmp(name, "AUX")) {
		zcd_round(cv, x + s / 3, y + s / 3, x + 2 * s / 3, y + 2 * s / 3, 2, 0, color);
		zcd_vline(cv, x + m, y + 2, y + s / 3, color);
		zcd_vline(cv, x + m, y + 2 * s / 3, y + s - 3, color);
	} else if (!strcmp(name, "AV In")) {
		zcd_round(cv, x + 2, y + s / 4, x + s - 2, y + 3 * s / 4, 2, 0, color);
		stroke_line(cv, x + s / 3, y + s / 3, x + 2 * s / 3, y + m, color);
		stroke_line(cv, x + 2 * s / 3, y + m, x + s / 3, y + 2 * s / 3, color);
	} else if (!strcmp(name, "Display")) {
		zcd_circle(cv, x + m, y + m, s / 4, color, 0);
		zcd_vline(cv, x + m, y + 2, y + s / 6, color);
		zcd_vline(cv, x + m, y + 5 * s / 6, y + s - 2, color);
	} else if (!strcmp(name, "Camera")) {
		zcd_round(cv, x + 2, y + s / 3, x + s - 2, y + s - 3, 3, 0, color);
		zcd_circle(cv, x + m, y + 2 * s / 3, s / 6, color, 0);
		zcd_fill(cv, x + s / 3, y + s / 5, x + 2 * s / 3, y + s / 3, color);
	} else if (!strcmp(name, "Vehicle")) {
		zcd_round(cv, x + 3, y + s / 3, x + s - 3, y + 2 * s / 3, 3, 0, color);
		zcd_circle(cv, x + s / 3, y + 3 * s / 4, 3, color, 1);
		zcd_circle(cv, x + 2 * s / 3, y + 3 * s / 4, 3, color, 1);
	} else if (!strcmp(name, "Clock")) {
		zcd_circle(cv, x + m, y + m, s / 2 - 2, color, 0);
		zcd_vline(cv, x + m, y + s / 4, y + m, color);
		zcd_hline(cv, x + m, x + 2 * s / 3, y + m, color);
	} else if (!strcmp(name, "Diagnostics")) {
		stroke_line(cv, x + 2, y + m, x + s / 4, y + m, color);
		stroke_line(cv, x + s / 4, y + m, x + s / 3, y + s / 4, color);
		stroke_line(cv, x + s / 3, y + s / 4, x + s / 2, y + 3 * s / 4, color);
		stroke_line(cv, x + s / 2, y + 3 * s / 4, x + 2 * s / 3, y + m, color);
		stroke_line(cv, x + 2 * s / 3, y + m, x + s - 2, y + m, color);
	} else if (!strcmp(name, "System") || !strcmp(name, "Connections")) {
		if (!strcmp(name, "Connections"))
			zcd_icon(cv, x, y, size, "Bluetooth", color);
		else {
			zcd_circle(cv, x + m, y + m, s / 2 - 2, color, 0);
			zcd_text(cv, x + m - 4, y + m - 4, "i", 1, color);
		}
	} else {
		zcd_round(cv, x + 2, y + 2, x + s - 2, y + s - 2, 3, 0, color);
	}
}

static char g_load_why[192];

const char *zcd_load_rgb_why(void)
{
	return g_load_why[0] ? g_load_why : "ok";
}

static void load_fail(const char *path, const char *why)
{
	snprintf(g_load_why, sizeof g_load_why, "%s path=%s errno=%d",
		 why, path ? path : "", errno);
}

int zcd_load_rgb(struct zcd_canvas *cv, const char *path, int dx, int dy, int dw, int dh)
{
	static char cache_path[256];
	static int cache_dw, cache_dh;
	static unsigned char *cache_rgb;
	FILE *fp;
	unsigned char hdr[16];
	unsigned char *src;
	int w, h, x, y;
	size_t nbytes;
	struct stat st;

	g_load_why[0] = 0;
	if (!path || !*path) {
		load_fail(path, "empty-path");
		return -1;
	}
	if (cache_rgb && cache_dw == dw && cache_dh == dh && !strcmp(cache_path, path)) {
		for (y = 0; y < dh; y++) {
			for (x = 0; x < dw; x++) {
				unsigned char *pix = cache_rgb + ((y * dw + x) * 3);

				zcd_put(cv, dx + x, dy + y, zcd_rgb(pix[0], pix[1], pix[2], cv->bpp));
			}
		}
		return 0;
	}
	if (stat(path, &st) != 0) {
		load_fail(path, "stat");
		return -1;
	}
	fp = fopen(path, "rb");
	if (!fp) {
		load_fail(path, "fopen");
		return -1;
	}
	if (fread(hdr, 1, 16, fp) != 16 || memcmp(hdr, "ZRGB", 4)) {
		fclose(fp);
		load_fail(path, "header");
		return -1;
	}
	w = hdr[4] | (hdr[5] << 8);
	h = hdr[6] | (hdr[7] << 8);
	if (w <= 0 || h <= 0 || w > 2048 || h > 2048) {
		fclose(fp);
		load_fail(path, "size");
		return -1;
	}
	/* Stream the source rows instead of allocating a full RGB image
	 * alongside the framebuffer and the scaled cache. */
	nbytes = (size_t)w * 3;
	src = malloc(nbytes);
	if (!src) {
		fclose(fp);
		load_fail(path, "malloc-row");
		return -1;
	}
	free(cache_rgb);
	cache_rgb = malloc((size_t)dw * dh * 3);
	int row = -1;
	for (y = 0; y < dh; y++) {
		int sy = y * h / dh;
		while (row < sy) {
			if (fread(src, 1, nbytes, fp) != nbytes) {
				free(cache_rgb);
				cache_rgb = NULL;
				free(src);
				fclose(fp);
				load_fail(path, "short-read");
				return -1;
			}
			row++;
		}
		for (x = 0; x < dw; x++) {
			unsigned char *pix = src + (x * w / dw) * 3;
			if (cache_rgb)
				memcpy(cache_rgb + (y * dw + x) * 3, pix, 3);
			zcd_put(cv, dx + x, dy + y, zcd_rgb(pix[0], pix[1], pix[2], cv->bpp));
		}
	}
	fclose(fp);
	free(src);
	snprintf(cache_path, sizeof cache_path, "%s", path);
	cache_dw = dw;
	cache_dh = dh;
	return 0;
}

int zcd_hit(int x, int y, int x0, int y0, int x1, int y1)
{
	return x >= x0 && x < x1 && y >= y0 && y < y1;
}

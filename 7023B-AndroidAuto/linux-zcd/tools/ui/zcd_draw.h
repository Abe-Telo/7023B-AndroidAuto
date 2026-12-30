/* Lightweight 800x480 drawing for the Highlander production interface.
 * No desktop toolkit. Host mode writes PPM. Radio mode uses /dev/fb0.
 */
#ifndef ZCD_DRAW_H
#define ZCD_DRAW_H

#define ZCD_PANEL_W 800
#define ZCD_PANEL_H 480

struct zcd_canvas {
	unsigned char *px;
	unsigned char *front;
	int w;
	int h;
	int stride;
	int bpp;
	int fd;
	int mapped;
	unsigned long smem_len;
};

unsigned zcd_rgb(unsigned r, unsigned g, unsigned b, int bpp);
int zcd_open_mem(struct zcd_canvas *cv);
int zcd_open_fb(struct zcd_canvas *cv);
void zcd_close(struct zcd_canvas *cv);
void zcd_present(struct zcd_canvas *cv);
int zcd_write_ppm(struct zcd_canvas *cv, const char *path);
void zcd_put(struct zcd_canvas *cv, int x, int y, unsigned color);
void zcd_fill(struct zcd_canvas *cv, int x0, int y0, int x1, int y1, unsigned color);
void zcd_round(struct zcd_canvas *cv, int x0, int y0, int x1, int y1, int rad,
	       unsigned fill, unsigned border);
void zcd_hline(struct zcd_canvas *cv, int x0, int x1, int y, unsigned color);
void zcd_vline(struct zcd_canvas *cv, int x, int y0, int y1, unsigned color);
void zcd_circle(struct zcd_canvas *cv, int cx, int cy, int rad, unsigned color, int fill);
int zcd_text_w(const char *s, int scale);
void zcd_text(struct zcd_canvas *cv, int x, int y, const char *s, int scale, unsigned color);
void zcd_text_center(struct zcd_canvas *cv, int x0, int x1, int y, const char *s,
		     int scale, unsigned color);
void zcd_icon(struct zcd_canvas *cv, int x, int y, int size, const char *name, unsigned color);
int zcd_load_rgb(struct zcd_canvas *cv, const char *path, int dx, int dy, int dw, int dh);
const char *zcd_load_rgb_why(void);
int zcd_hit(int x, int y, int x0, int y0, int x1, int y1);

#endif

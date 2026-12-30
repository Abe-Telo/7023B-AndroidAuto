/* Reverse-camera preview for the ZCD7106 RAM diagnostic.
 * Loads no firmware. Does not transmit UART bytes. Does not write SPI or MCU.
 * Captures TVD NV12 and converts luma and chroma to RGB on /dev/fb0.
 * Nothing is drawn over the camera image. --gray keeps the luma-only path.
 * VIDIOC_S_INPUT failure stops the preview. Timeout uses elapsed monotonic time.
 * Row addressing uses the negotiated bytesperline stride.
 * --session DIR keeps the capture open for the steering-angle test and
 * shows video only in the top area while the menu allows it.
 * Original frames are saved only with --snap-dir and --allow-snap.
 */
#define _DEFAULT_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <linux/fb.h>
#include <linux/videodev2.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <sys/select.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#define PANEL_W 800
#define PANEL_H 480
#define SESSION_H 392
#define SESSION_MAX_S 600
#define SNAP_MAX 12

struct buffer {
	void *start;
	size_t length;
};

struct frame {
	const unsigned char *y;
	const unsigned char *uv;
	unsigned stride;
	unsigned w;
	unsigned h;
};

struct view {
	unsigned char *fb;
	unsigned stride;
	int bpp;
	int x0, y0, w, h;
	unsigned xmap[PANEL_W];
	unsigned char row[2048];
	unsigned char uvrow[2048];
	union {
		uint32_t line[PANEL_W];
		uint16_t line16[PANEL_W];
	};
	int cr[PANEL_W], cg[PANEL_W], cb[PANEL_W];
};

struct stats {
	unsigned luma;
	unsigned chroma;
	unsigned marks;
	int mark_x;
	unsigned mark_top;
};

static volatile sig_atomic_t g_quit;
static int t_y[256], t_rv[256], t_gu[256], t_gv[256], t_bu[256];
static unsigned char clamp_tab[1024];
#define CLAMP(v) clamp_tab[(v) + 384]

static void on_quit(int sig)
{
	(void)sig;
	g_quit = 1;
}

static int xioctl(int fd, unsigned long req, void *arg)
{
	int rc;

	do {
		rc = ioctl(fd, req, arg);
	} while (rc == -1 && errno == EINTR);
	return rc;
}

static unsigned rgb32(unsigned y)
{
	return (y << 16) | (y << 8) | y;
}

static unsigned rgb16(unsigned y)
{
	unsigned v = y >> 3;

	return (v << 11) | ((y >> 2) << 5) | v;
}

static long long mono_ms(void)
{
	struct timespec ts;

	if (clock_gettime(CLOCK_MONOTONIC, &ts) != 0)
		return 0;
	return (long long)ts.tv_sec * 1000LL + ts.tv_nsec / 1000000L;
}

static unsigned luma_at(const unsigned char *src, unsigned stride,
			unsigned width, unsigned height, unsigned x, unsigned y)
{
	if (x >= width)
		x = width - 1;
	if (y >= height)
		y = height - 1;
	return src[y * stride + x];
}

/* BT.601 limited range, as reported by sun4i_tvd. */
static void color_init(void)
{
	int i;

	for (i = 0; i < 256; i++) {
		t_y[i] = 298 * (i - 16) + 128;
		t_rv[i] = 409 * (i - 128);
		t_gu[i] = -100 * (i - 128);
		t_gv[i] = -208 * (i - 128);
		t_bu[i] = 516 * (i - 128);
	}
	for (i = 0; i < 1024; i++) {
		int v = i - 384;

		clamp_tab[i] = (unsigned char)(v < 0 ? 0 : v > 255 ? 255 : v);
	}
}

static void yuv_rgb(unsigned y, unsigned u, unsigned v, unsigned *r, unsigned *g, unsigned *b)
{
	int c = t_y[y];

	*r = CLAMP((c + t_rv[v]) >> 8);
	*g = CLAMP((c + t_gu[u] + t_gv[v]) >> 8);
	*b = CLAMP((c + t_bu[u]) >> 8);
}

/* Locate the NV12 planes. A short buffer leaves uv NULL, which selects gray. */
static int frame_from(struct frame *f, const unsigned char *src, size_t len,
		      unsigned stride, unsigned w, unsigned h)
{
	size_t ysize = (size_t)stride * h;

	if (!w || !h || w > 2048 || stride < w || len < ysize)
		return -1;
	f->y = src;
	f->stride = stride;
	f->w = w;
	f->h = h;
	f->uv = (w >= 2 && h >= 2 && len >= ysize + (size_t)stride * (h / 2)) ? src + ysize : NULL;
	return 0;
}

static void view_init(struct view *v, unsigned char *fb, unsigned stride, int bpp,
		      int x0, int y0, int w, int h, unsigned srcw)
{
	int x;

	v->fb = fb;
	v->stride = stride;
	v->bpp = bpp;
	v->x0 = x0;
	v->y0 = y0;
	v->w = w;
	v->h = h;
	for (x = 0; x < w; x++)
		v->xmap[x] = (unsigned)x * srcw / (unsigned)w;
}

/* The framebuffer is most likely uncached. Finish each row in cached
 * memory and send it out in one copy. */
static void send_row(const struct view *v, int y)
{
	int bytes = v->bpp == 16 ? 2 : 4;

	memcpy(v->fb + (size_t)(v->y0 + y) * v->stride + (size_t)v->x0 * bytes,
	       v->line, (size_t)v->w * bytes);
}

static void blit_gray(struct view *v, const struct frame *f)
{
	int x, y;

	for (y = 0; y < v->h; y++) {
		unsigned sy = (unsigned)y * f->h / (unsigned)v->h;
		const unsigned char *src = f->y + (size_t)sy * f->stride;

		memcpy(v->row, src, f->w);
		if (v->bpp == 16) {
			uint16_t *out = v->line16;

			for (x = 0; x < v->w; x++)
				out[x] = (uint16_t)rgb16(v->row[v->xmap[x]]);
		} else {
			for (x = 0; x < v->w; x++)
				v->line[x] = rgb32(v->row[v->xmap[x]]);
		}
		send_row(v, y);
	}
}

/* One pair of pixels shares its chroma. The clamp tables are offset so
 * that each channel is a single indexed load. */
static void blit_color(struct view *v, const struct frame *f)
{
	int x, y;
	unsigned last = ~0u;
	unsigned uvw = f->w & ~1u;
	const unsigned char *clamp = clamp_tab + 384;

	for (y = 0; y < v->h; y++) {
		unsigned sy = (unsigned)y * f->h / (unsigned)v->h;
		unsigned cy = sy / 2;

		if (cy >= f->h / 2)
			cy = f->h / 2 - 1;
		memcpy(v->row, f->y + (size_t)sy * f->stride, f->w);
		if (cy != last) {
			memcpy(v->uvrow, f->uv + (size_t)cy * f->stride, uvw);
			last = cy;
			for (x = 0; x < v->w; x++) {
				unsigned cx = v->xmap[x] & ~1u;
				unsigned u, w;

				if (cx >= uvw)
					cx = uvw - 2;
				u = v->uvrow[cx];
				w = v->uvrow[cx + 1];
				v->cr[x] = t_rv[w];
				v->cg[x] = t_gu[u] + t_gv[w];
				v->cb[x] = t_bu[u];
			}
		}
		if (v->bpp == 16) {
			for (x = 0; x < v->w; x++) {
				int l = t_y[v->row[v->xmap[x]]];
				unsigned r = clamp[(l + v->cr[x]) >> 8];
				unsigned g = clamp[(l + v->cg[x]) >> 8];
				unsigned b = clamp[(l + v->cb[x]) >> 8];

				v->line16[x] = (uint16_t)(((r >> 3) << 11) | ((g >> 2) << 5) | (b >> 3));
			}
		} else {
			for (x = 0; x < v->w; x++) {
				int l = t_y[v->row[v->xmap[x]]];
				unsigned r = clamp[(l + v->cr[x]) >> 8];
				unsigned g = clamp[(l + v->cg[x]) >> 8];
				unsigned b = clamp[(l + v->cb[x]) >> 8];

				v->line[x] = (r << 16) | (g << 8) | b;
			}
		}
		send_row(v, y);
	}
}

/* 0104 per-pixel conversion, kept for the host equivalence check. */
static void blit_reference(struct view *v, const struct frame *f)
{
	int x, y;
	unsigned uvw = f->w & ~1u;

	for (y = 0; y < v->h; y++) {
		unsigned sy = (unsigned)y * f->h / (unsigned)v->h;
		unsigned cy = sy / 2;
		unsigned char *out = v->fb + (size_t)(v->y0 + y) * v->stride +
				     (size_t)v->x0 * (v->bpp == 16 ? 2 : 4);
		const unsigned char *yr = f->y + (size_t)sy * f->stride;
		const unsigned char *uv;

		if (cy >= f->h / 2)
			cy = f->h / 2 - 1;
		uv = f->uv + (size_t)cy * f->stride;
		for (x = 0; x < v->w; x++) {
			unsigned sx = v->xmap[x];
			unsigned cx = sx & ~1u;
			unsigned r, g, b;

			if (cx >= uvw)
				cx = uvw - 2;
			yuv_rgb(yr[sx], uv[cx], uv[cx + 1], &r, &g, &b);
			if (v->bpp == 16) {
				unsigned c = ((r >> 3) << 11) | ((g >> 2) << 5) | (b >> 3);

				out[0] = (unsigned char)(c & 0xff);
				out[1] = (unsigned char)(c >> 8);
				out += 2;
			} else {
				out[0] = (unsigned char)b;
				out[1] = (unsigned char)g;
				out[2] = (unsigned char)r;
				out[3] = 0;
				out += 4;
			}
		}
	}
}

/* Numeric summary of the unmodified frame. Strongly saturated red, yellow
 * and green pixels in the lower half are counted as possible embedded
 * guidelines. No pixels are kept. */
static void frame_stats(const struct frame *f, struct stats *s, struct view *v)
{
	unsigned x, y, n = 0, lsum = 0, csum = 0, xs = 0;

	memset(s, 0, sizeof(*s));
	s->mark_x = -1;
	for (y = 0; y < f->h; y += 4) {
		const unsigned char *yr = v->row;
		const unsigned char *cr = f->uv ? v->uvrow : NULL;

		/* Fetch whole rows from the capture buffer. */
		memcpy(v->row, f->y + (size_t)y * f->stride, f->w);
		if (cr)
			memcpy(v->uvrow, f->uv + (size_t)(y / 2) * f->stride, f->w);

		for (x = 0; x + 1 < f->w; x += 4) {
			unsigned l = yr[x];
			int u, v, sat;

			lsum += l;
			n++;
			if (!cr)
				continue;
			u = (int)cr[x] - 128;
			v = (int)cr[x + 1] - 128;
			sat = abs(u) + abs(v);
			csum += (unsigned)sat;
			if (sat < 70 || l < 60 || u > 10)
				continue;
			if (y < f->h / 2) {
				s->mark_top++;
				continue;
			}
			s->marks++;
			xs += x;
		}
	}
	if (n) {
		s->luma = lsum / n;
		s->chroma = csum / n;
	}
	if (s->marks)
		s->mark_x = (int)(xs / s->marks);
}

/* Frame comparison on a coarse luma grid held in memory. Only the
 * resulting numbers leave this process. */
#define GRID_W 80
#define GRID_H 48
#define GRID_N (GRID_W * GRID_H)

struct grid {
	unsigned char v[GRID_N];
};

static void grid_from(const struct frame *f, struct grid *g, struct view *v)
{
	unsigned gx, gy;

	for (gy = 0; gy < GRID_H; gy++) {
		unsigned sy = (2 * gy + 1) * f->h / (2 * GRID_H);

		memcpy(v->row, f->y + (size_t)sy * f->stride, f->w);
		for (gx = 0; gx < GRID_W; gx++) {
			unsigned x0 = gx * f->w / GRID_W, x1 = (gx + 1) * f->w / GRID_W, x, sum = 0;

			if (x1 <= x0)
				x1 = x0 + 1;
			for (x = x0; x < x1; x++)
				sum += v->row[x];
			g->v[gy * GRID_W + gx] = (unsigned char)(sum / (x1 - x0));
		}
	}
}

/* Mean absolute difference in tenths of a luma step. dx is the horizontal
 * centre of the changed cells from -100 at the left to 100 at the right. */
static int grid_diff(const struct grid *a, const struct grid *b, int *dx)
{
	long sum = 0, weight = 0, wsum = 0;
	int i;

	for (i = 0; i < GRID_N; i++) {
		int d = abs((int)a->v[i] - (int)b->v[i]);

		sum += d;
		if (d > 16) {
			weight += d;
			wsum += (long)d * (i % GRID_W);
		}
	}
	if (dx)
		*dx = weight ? (int)((2 * wsum / weight - (GRID_W - 1)) * 100 / (GRID_W - 1)) : 0;
	return (int)(sum * 10 / GRID_N);
}

struct motion {
	struct grid cur, prev, ref[3];
	int have;
	int mdiff, d[3], dx;
	char id[3][16];
};

/* slot 0 fixed reference, 1 first left hold, 2 first right hold. */
static void motion_take(struct motion *m, const struct frame *f, struct view *v)
{
	int i;

	grid_from(f, &m->cur, v);
	m->mdiff = m->have ? grid_diff(&m->cur, &m->prev, NULL) : -1;
	m->prev = m->cur;
	m->have = 1;
	for (i = 0; i < 3; i++)
		m->d[i] = m->id[i][0] ? grid_diff(&m->cur, &m->ref[i], i == 0 ? &m->dx : NULL) : -1;
}

static void motion_ref(struct motion *m, const char *word)
{
	int slot = word[0] == 'c' ? 0 : word[0] == 'l' ? 1 : word[0] == 'r' ? 2 : -1;
	const char *p;

	if (slot < 0 || !m->have || strlen(word) >= sizeof(m->id[0]) || !strcmp(word, m->id[slot]))
		return;
	for (p = word + 1; *p; p++)
		if (*p < '0' || *p > '9')
			return;
	if (slot == 0) {
		m->id[1][0] = m->id[2][0] = 0;
		m->d[1] = m->d[2] = -1;
		m->dx = 0;
	}
	m->ref[slot] = m->cur;
	strcpy(m->id[slot], word);
	m->d[slot] = 0;
}

static int host_self_test(void)
{
	unsigned char frame[8 * 4];
	unsigned char nv[8 * 6];
	unsigned char fb[8 * 4 * 4];
	unsigned stride = 8;
	unsigned width = 4;
	unsigned height = 4;
	unsigned x;
	unsigned y;
	unsigned r, g, b;
	struct frame f;
	struct stats s;
	static struct view v;

	memset(frame, 0, sizeof(frame));
	for (y = 0; y < height; y++) {
		for (x = 0; x < width; x++)
			frame[y * stride + x] = (unsigned char)(10 * y + x);
		/* Padding bytes must not be treated as luma. */
		frame[y * stride + 4] = 0xff;
		frame[y * stride + 5] = 0xff;
		frame[y * stride + 6] = 0xff;
		frame[y * stride + 7] = 0xff;
	}
	if (luma_at(frame, stride, width, height, 3, 2) != 23) {
		fprintf(stderr, "FAIL stride sample used padding or packed width\n");
		return 1;
	}
	if (luma_at(frame, width, width, height, 3, 2) == 23) {
		fprintf(stderr, "FAIL packed-width addressing matched padded stride\n");
		return 1;
	}
	printf("cam-preview host-test stride=%u width=%u sample=%u\n",
	       stride, width, luma_at(frame, stride, width, height, 3, 2));
	printf("cam-preview host-test timeout=elapsed-monotonic\n");
	printf("cam-preview host-test s_input_fail=stop\n");

	yuv_rgb(16, 128, 128, &r, &g, &b);
	if (r || g || b)
		return fprintf(stderr, "FAIL black\n"), 1;
	yuv_rgb(235, 128, 128, &r, &g, &b);
	if (r != 255 || g != 255 || b != 255)
		return fprintf(stderr, "FAIL white\n"), 1;
	/* Padded NV12: left half red, right half blue. */
	memset(nv, 0xee, sizeof(nv));
	for (y = 0; y < 4; y++)
		for (x = 0; x < 4; x++)
			nv[y * 8 + x] = x < 2 ? 81 : 41;
	for (y = 0; y < 2; y++) {
		unsigned char *c = nv + 32 + y * 8;

		c[0] = 90; c[1] = 240; c[2] = 240; c[3] = 110;
	}
	if (frame_from(&f, nv, sizeof(nv), 8, 4, 4) || !f.uv)
		return fprintf(stderr, "FAIL nv12 planes\n"), 1;
	memset(fb, 0, sizeof(fb));
	view_init(&v, fb, 32, 32, 0, 0, 8, 4, 4);
	blit_color(&v, &f);
	if (fb[2] < 240 || fb[1] > 15 || fb[0] > 15)
		return fprintf(stderr, "FAIL red %u %u %u\n", fb[2], fb[1], fb[0]), 1;
	if (fb[7 * 4] < 240 || fb[7 * 4 + 2] > 15)
		return fprintf(stderr, "FAIL blue\n"), 1;
	view_init(&v, fb, 16, 16, 0, 0, 8, 4, 4);
	blit_color(&v, &f);
	if (((fb[0] | (fb[1] << 8)) >> 11) < 30)
		return fprintf(stderr, "FAIL rgb565\n"), 1;
	if (frame_from(&f, nv, 32, 8, 4, 4) || f.uv)
		return fprintf(stderr, "FAIL short buffer fallback\n"), 1;
	view_init(&v, fb, 32, 32, 0, 0, 8, 4, 4);
	blit_gray(&v, &f);
	if (fb[0] != 81 || fb[1] != 81 || fb[2] != 81)
		return fprintf(stderr, "FAIL gray fallback\n"), 1;
	frame_from(&f, nv, sizeof(nv), 8, 4, 4);
	frame_stats(&f, &s, &v);
	if (s.mark_top != 1 || s.chroma == 0)
		return fprintf(stderr, "FAIL stats\n"), 1;
	/* Same pixels as the 0104 conversion on both framebuffer formats. */
	{
		static unsigned char big[63 * 10 * 3 / 2];
		static unsigned char fast[PANEL_W * 4 * 12], slow[PANEL_W * 4 * 12];
		unsigned seed = 1, i;
		int bpp;

		for (i = 0; i < sizeof(big); i++) {
			seed = seed * 1103515245u + 12345u;
			big[i] = (unsigned char)(seed >> 16);
		}
		if (frame_from(&f, big, sizeof(big), 63, 63, 10) || !f.uv)
			return fprintf(stderr, "FAIL equivalence frame\n"), 1;
		for (bpp = 16; bpp <= 32; bpp += 16) {
			memset(fast, 0x5a, sizeof(fast));
			memset(slow, 0x5a, sizeof(slow));
			view_init(&v, fast, PANEL_W * 4, bpp, 37, 1, 600, 9, 63);
			blit_color(&v, &f);
			view_init(&v, slow, PANEL_W * 4, bpp, 37, 1, 600, 9, 63);
			blit_reference(&v, &f);
			if (memcmp(fast, slow, sizeof(fast)))
				return fprintf(stderr, "FAIL renderer mismatch bpp=%d\n", bpp), 1;
		}
	}
	printf("cam-preview host-test renderer=row-batched matches=0104\n");
	{
		static unsigned char img[160 * 96];
		static struct motion m;

		memset(img, 80, sizeof(img));
		frame_from(&f, img, sizeof(img), 160, 160, 96);
		motion_take(&m, &f, &v);
		motion_ref(&m, "c1");
		motion_take(&m, &f, &v);
		if (m.mdiff || m.d[0] || m.d[1] != -1)
			return fprintf(stderr, "FAIL still frame\n"), 1;
		for (y = 0; y < 96; y++)
			memset(img + y * 160, 180, 16);
		motion_take(&m, &f, &v);
		if (m.d[0] != 100 || m.mdiff != 100 || m.dx > -80)
			return fprintf(stderr, "FAIL frame difference %d %d\n", m.d[0], m.dx), 1;
		motion_ref(&m, "l1");
		motion_take(&m, &f, &v);
		if (m.d[1] != 0 || m.mdiff != 0)
			return fprintf(stderr, "FAIL left reference\n"), 1;
		memset(img, 80, sizeof(img));
		motion_take(&m, &f, &v);
		if (m.d[0] != 0 || m.d[1] != 100)
			return fprintf(stderr, "FAIL return to reference\n"), 1;
	}
	printf("cam-preview host-test motion=numeric-frame-difference stored=memory-only\n");

	printf("cam-preview host-test color=bt601-nv12 gray=fallback\n");
	return 0;
}

/* --convert IN W H OUT renders one NV12 file to PPM for offline checks. */
static int convert_file(const char *in, unsigned w, unsigned h, const char *out)
{
	size_t len = (size_t)w * h * 3 / 2;
	unsigned char *src = malloc(len);
	unsigned char *fb = calloc(PANEL_W * 4, PANEL_H);
	FILE *fi = fopen(in, "rb"), *fo;
	struct frame f;
	static struct view v;
	int i;

	if (!src || !fb || !fi || fread(src, 1, len, fi) != len || frame_from(&f, src, len, w, w, h))
		return 1;
	fclose(fi);
	view_init(&v, fb, PANEL_W * 4, 32, 0, 0, PANEL_W, PANEL_H, w);
	blit_color(&v, &f);
	fo = fopen(out, "wb");
	if (!fo)
		return 1;
	fprintf(fo, "P6\n%d %d\n255\n", PANEL_W, PANEL_H);
	for (i = 0; i < PANEL_W * PANEL_H; i++) {
		unsigned char px[3] = { fb[i * 4 + 2], fb[i * 4 + 1], fb[i * 4] };

		fwrite(px, 1, 3, fo);
	}
	fclose(fo);
	free(src);
	free(fb);
	return 0;
}

static void read_word(const char *dir, const char *name, char *out, size_t n)
{
	char path[400];
	FILE *fp;

	out[0] = 0;
	snprintf(path, sizeof(path), "%s/%s", dir, name);
	fp = fopen(path, "r");
	if (!fp)
		return;
	if (fscanf(fp, "%31s", out) != 1 || n < 32)
		out[0] = 0;
	fclose(fp);
}

struct cam_state {
	int frames;
	int shown;
	int lock;	/* 1 locked, 0 unlocked, -1 unknown */
	unsigned status;
	int display;
	int color;
	int snaps;
	int blit_ms;
	int fps10;
	struct stats st;
	struct motion *m;
};

static void write_state(const char *dir, const struct cam_state *c, const char *phase)
{
	char path[400], tmp[400];
	FILE *fp;

	if (!dir)
		return;
	snprintf(path, sizeof(path), "%s/state", dir);
	snprintf(tmp, sizeof(tmp), "%s/state.tmp", dir);
	fp = fopen(tmp, "w");
	if (!fp)
		return;
	fprintf(fp, "t=%lld phase=%s frames=%d shown=%d lock=%d status=0x%x display=%d color=%d "
		"luma=%u chroma=%u marks=%u mark_x=%d mark_top=%u snaps=%d blit_ms=%d fps10=%d "
		"mdiff=%d cref=%s dref=%d dx=%d lref=%s dl=%d rref=%s dr=%d\n",
		mono_ms(), phase, c->frames, c->shown, c->lock, c->status, c->display, c->color,
		c->st.luma, c->st.chroma, c->st.marks, c->st.mark_x, c->st.mark_top, c->snaps, c->blit_ms,
		c->fps10, c->m->mdiff, c->m->id[0][0] ? c->m->id[0] : "none", c->m->d[0], c->m->dx,
		c->m->id[1][0] ? c->m->id[1] : "none", c->m->d[1],
		c->m->id[2][0] ? c->m->id[2] : "none", c->m->d[2]);
	if (fclose(fp) == 0)
		rename(tmp, path);
}

static void poll_lock(int vfd, int input, struct cam_state *c)
{
	struct v4l2_input in;

	memset(&in, 0, sizeof(in));
	in.index = (unsigned)input;
	if (xioctl(vfd, VIDIOC_ENUMINPUT, &in) != 0) {
		c->lock = -1;
		c->status = 0;
		return;
	}
	c->status = in.status;
	c->lock = (in.status & (V4L2_IN_ST_NO_SIGNAL | V4L2_IN_ST_NO_H_LOCK | V4L2_IN_ST_NO_V_LOCK)) ? 0 : 1;
}

static int save_snap(const char *dir, const char *tag, const struct frame *f)
{
	char path[400];
	FILE *fp;
	unsigned y;
	int fd, ok = 1;
	const char *p;

	for (p = tag; *p; p++)
		if (!((*p >= '0' && *p <= '9') || (*p >= 'a' && *p <= 'z') || *p == '_'))
			return -1;
	if (!f->uv)
		return -1;
	snprintf(path, sizeof(path), "%s/cam-%s-%ux%u.nv12", dir, tag, f->w, f->h);
	fd = open(path, O_WRONLY | O_CREAT | O_TRUNC, 0600);
	if (fd < 0)
		return -1;
	fp = fdopen(fd, "wb");
	if (!fp) {
		close(fd);
		return -1;
	}
	for (y = 0; y < f->h + f->h / 2; y++)
		if (fwrite(f->y + (size_t)y * f->stride, 1, f->w, fp) != f->w)
			ok = 0;
	if (fflush(fp) || fsync(fd))
		ok = 0;
	if (fclose(fp))
		ok = 0;
	if (!ok)
		unlink(path);
	return ok ? 0 : -1;
}

int main(int argc, char **argv)
{
	const char *dev = "/dev/video1";
	const char *session = NULL;
	int fullscreen = 0;
	const char *snapdir = NULL;
	int allow_snap = 0;
	int gray = 0;
	int input = 1;
	int seconds = 8;
	int host = 0;
	int i;
	int vfd = -1;
	int ffd = -1;
	struct v4l2_capability cap;
	struct v4l2_format fmt;
	struct v4l2_requestbuffers req;
	struct v4l2_buffer buf;
	struct buffer *bufs = NULL;
	unsigned nbuf = 0;
	struct fb_var_screeninfo vinfo;
	struct fb_fix_screeninfo finfo;
	unsigned char *fb = NULL;
	unsigned fb_len = 0;
	int width = 720;
	int height = 576;
	unsigned cam_stride = 720;
	long long t0, now, next_state = 0, stats_ms = 0;
	int blit_max = 0;
	struct cam_state c;
	static struct view v;
	struct sigaction sa;
	char last_snap[32] = "";
	static struct motion mo;
	long long fps_t = 0;
	int fps_n = 0;

	color_init();
	if (argc == 6 && strcmp(argv[1], "--convert") == 0)
		return convert_file(argv[2], (unsigned)atoi(argv[3]), (unsigned)atoi(argv[4]), argv[5]);
	for (i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--host-test") == 0)
			host = 1;
		else if (strcmp(argv[i], "--device") == 0 && i + 1 < argc)
			dev = argv[++i];
		else if (strcmp(argv[i], "--input") == 0 && i + 1 < argc)
			input = atoi(argv[++i]);
		else if (strcmp(argv[i], "--seconds") == 0 && i + 1 < argc)
			seconds = atoi(argv[++i]);
		else if (strcmp(argv[i], "--gray") == 0)
			gray = 1;
		else if (strcmp(argv[i], "--fullscreen") == 0)
			fullscreen = 1;
		else if (strcmp(argv[i], "--session") == 0 && i + 1 < argc)
			session = argv[++i];
		else if (strcmp(argv[i], "--snap-dir") == 0 && i + 1 < argc)
			snapdir = argv[++i];
		else if (strcmp(argv[i], "--allow-snap") == 0)
			allow_snap = 1;
		else {
			fprintf(stderr, "unsupported argument %s\n", argv[i]);
			return 1;
		}
	}
	if (snapdir && (!allow_snap || !session)) {
		fprintf(stderr, "snapshots need --allow-snap and --session\n");
		return 1;
	}
	if (seconds < 1)
		seconds = 1;
	if (seconds > (session ? SESSION_MAX_S : 20))
		seconds = session ? SESSION_MAX_S : 20;

	if (host)
		return host_self_test();

	memset(&c, 0, sizeof(c));
	c.lock = -1;
	c.st.mark_x = -1;
	c.m = &mo;
	mo.mdiff = mo.d[0] = mo.d[1] = mo.d[2] = -1;
	memset(&sa, 0, sizeof(sa));
	sa.sa_handler = on_quit;
	sigaction(SIGTERM, &sa, NULL);
	sigaction(SIGINT, &sa, NULL);

	vfd = open(dev, O_RDWR | O_NONBLOCK);
	if (vfd < 0) {
		fprintf(stderr, "open %s: %s\n", dev, strerror(errno));
		return 1;
	}
	if (xioctl(vfd, VIDIOC_QUERYCAP, &cap) != 0) {
		perror("VIDIOC_QUERYCAP");
		close(vfd);
		return 1;
	}
	printf("cam-preview driver=%s card=%s device=%s input=%d\n",
	       cap.driver, cap.card, dev, input);
	if (xioctl(vfd, VIDIOC_S_INPUT, &input) != 0) {
		fprintf(stderr, "VIDIOC_S_INPUT %d: %s\n", input, strerror(errno));
		close(vfd);
		return 1;
	}
	printf("cam-preview input now %d\n", input);

	memset(&fmt, 0, sizeof(fmt));
	fmt.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
	fmt.fmt.pix.width = 720;
	fmt.fmt.pix.height = 576;
	fmt.fmt.pix.pixelformat = V4L2_PIX_FMT_NV12;
	fmt.fmt.pix.field = V4L2_FIELD_NONE;
	if (xioctl(vfd, VIDIOC_S_FMT, &fmt) != 0) {
		perror("VIDIOC_S_FMT");
		close(vfd);
		return 1;
	}
	width = (int)fmt.fmt.pix.width;
	height = (int)fmt.fmt.pix.height;
	cam_stride = fmt.fmt.pix.bytesperline;
	if (cam_stride < (unsigned)width)
		cam_stride = (unsigned)width;
	printf("cam-preview format %dx%d stride=%u fourcc=%c%c%c%c\n",
	       width, height, cam_stride,
	       fmt.fmt.pix.pixelformat & 0xff,
	       (fmt.fmt.pix.pixelformat >> 8) & 0xff,
	       (fmt.fmt.pix.pixelformat >> 16) & 0xff,
	       (fmt.fmt.pix.pixelformat >> 24) & 0xff);
	if (width < 2 || height < 2 || width > 2048) {
		fprintf(stderr, "unsupported frame size\n");
		close(vfd);
		return 1;
	}
	c.color = !gray && fmt.fmt.pix.pixelformat == V4L2_PIX_FMT_NV12;
	printf("cam-preview render=%s overlay=none\n", c.color ? "color" : "gray");

	memset(&req, 0, sizeof(req));
	req.count = 3;
	req.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
	req.memory = V4L2_MEMORY_MMAP;
	if (xioctl(vfd, VIDIOC_REQBUFS, &req) != 0 || req.count < 1) {
		perror("VIDIOC_REQBUFS");
		close(vfd);
		return 1;
	}
	nbuf = req.count;
	bufs = calloc(nbuf, sizeof(*bufs));
	if (!bufs) {
		close(vfd);
		return 1;
	}
	for (i = 0; i < (int)nbuf; i++) {
		memset(&buf, 0, sizeof(buf));
		buf.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
		buf.memory = V4L2_MEMORY_MMAP;
		buf.index = (unsigned)i;
		if (xioctl(vfd, VIDIOC_QUERYBUF, &buf) != 0) {
			perror("VIDIOC_QUERYBUF");
			goto fail;
		}
		bufs[i].length = buf.length;
		bufs[i].start = mmap(NULL, buf.length, PROT_READ | PROT_WRITE,
				     MAP_SHARED, vfd, buf.m.offset);
		if (bufs[i].start == MAP_FAILED) {
			perror("mmap v4l2");
			goto fail;
		}
		if (xioctl(vfd, VIDIOC_QBUF, &buf) != 0) {
			perror("VIDIOC_QBUF");
			goto fail;
		}
	}

	{
		enum v4l2_buf_type type = V4L2_BUF_TYPE_VIDEO_CAPTURE;

		if (xioctl(vfd, VIDIOC_STREAMON, &type) != 0) {
			perror("VIDIOC_STREAMON");
			goto fail;
		}
	}

	ffd = open("/dev/fb0", O_RDWR);
	if (ffd < 0) {
		perror("open /dev/fb0");
		goto fail;
	}
	if (ioctl(ffd, FBIOGET_VSCREENINFO, &vinfo) != 0 ||
	    ioctl(ffd, FBIOGET_FSCREENINFO, &finfo) != 0) {
		perror("FBIOGET");
		goto fail;
	}
	fb_len = finfo.smem_len;
	if ((vinfo.bits_per_pixel != 16 && vinfo.bits_per_pixel != 32) ||
	    finfo.line_length < PANEL_W * (vinfo.bits_per_pixel / 8) ||
	    fb_len < finfo.line_length * PANEL_H) {
		fprintf(stderr, "unsupported framebuffer\n");
		goto fail;
	}
	fb = mmap(NULL, fb_len, PROT_READ | PROT_WRITE, MAP_SHARED, ffd, 0);
	if (fb == MAP_FAILED) {
		perror("mmap fb");
		fb = NULL;
		goto fail;
	}
	if (session && !fullscreen) {
		/* Same proportions as the full-screen preview, above the control strip. */
		int vw = PANEL_W * SESSION_H / PANEL_H;

		view_init(&v, fb, finfo.line_length, (int)vinfo.bits_per_pixel,
			  (PANEL_W - vw) / 2, 0, vw, SESSION_H, (unsigned)width);
	} else {
		view_init(&v, fb, finfo.line_length, (int)vinfo.bits_per_pixel,
			  0, 0, PANEL_W, PANEL_H, (unsigned)width);
	}

	t0 = mono_ms();
	fps_t = t0;
	poll_lock(vfd, input, &c);
	write_state(session, &c, "open");
	while (!g_quit) {
		fd_set fds;
		struct timeval tv;
		struct frame f;
		long long remain;
		int show = 1;

		now = mono_ms();
		if (now - t0 >= (long long)seconds * 1000LL)
			break;
		if (now >= next_state) {
			poll_lock(vfd, input, &c);
			if (now - fps_t >= 1000) {
				c.fps10 = (int)((c.frames - fps_n) * 10000LL / (now - fps_t));
				if (c.frames == fps_n)
					mo.mdiff = mo.d[0] = mo.d[1] = mo.d[2] = -1;
				fps_n = c.frames;
				fps_t = now;
			}
			if (c.lock == 0)
				mo.mdiff = mo.d[0] = mo.d[1] = mo.d[2] = -1;
			write_state(session, &c, "run");
			next_state = now + 200;
		}
		remain = (long long)seconds * 1000LL - (now - t0);
		FD_ZERO(&fds);
		FD_SET(vfd, &fds);
		tv.tv_sec = 0;
		tv.tv_usec = (remain > 200 ? 200 : remain) * 1000;
		if (select(vfd + 1, &fds, NULL, NULL, &tv) <= 0)
			continue;
		memset(&buf, 0, sizeof(buf));
		buf.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
		buf.memory = V4L2_MEMORY_MMAP;
		if (xioctl(vfd, VIDIOC_DQBUF, &buf) != 0)
			continue;
		if (buf.index >= nbuf)
			break;
		if (frame_from(&f, bufs[buf.index].start, bufs[buf.index].length,
			       cam_stride, (unsigned)width, (unsigned)height) != 0)
			break;
		if (!f.uv && c.color) {
			c.color = 0;
			printf("cam-preview render=gray reason=no-chroma-plane\n");
		}
		/* Inspect the incoming frame before anything is displayed. */
		if (c.frames % 3 == 0) {
			long long s0 = mono_ms();

			frame_stats(&f, &c.st, &v);
			if (session && c.lock != 0) {
				char ref[32];

				motion_take(&mo, &f, &v);
				read_word(session, "ref", ref, sizeof(ref));
				motion_ref(&mo, ref);
			}
			stats_ms += mono_ms() - s0;
		}
		if (session) {
			char word[32];

			read_word(session, "show", word, sizeof(word));
			show = word[0] == '1';
			if (show && !c.display) {
				int y;

				for (y = 0; y < (fullscreen ? PANEL_H : SESSION_H); y++)
					memset(fb + (size_t)y * finfo.line_length, 0, finfo.line_length);
			}
			c.display = show;
			if (snapdir) {
				read_word(session, "snap", word, sizeof(word));
				if (word[0] && strcmp(word, last_snap) && c.snaps < SNAP_MAX) {
					strcpy(last_snap, word);
					if (save_snap(snapdir, word, &f) == 0) {
						c.snaps++;
						printf("cam-preview snapshot=%s t=%lld\n", word, mono_ms());
					} else {
						printf("cam-preview snapshot=%s failed\n", word);
					}
				}
			}
		} else {
			c.display = 1;
		}
		if (show) {
			long long b0 = mono_ms();
			int spent;

			if (c.color)
				blit_color(&v, &f);
			else
				blit_gray(&v, &f);
			spent = (int)(mono_ms() - b0);
			c.blit_ms += spent;
			if (spent > blit_max)
				blit_max = spent;
			c.shown++;
		}
		c.frames++;
		if (xioctl(vfd, VIDIOC_QBUF, &buf) != 0)
			break;
	}

	now = mono_ms();
	poll_lock(vfd, input, &c);
	printf("cam-preview frames=%d elapsed_ms=%lld stride=%u\n",
	       c.frames, now - t0, cam_stride);
	printf("cam-preview lock=%d status=0x%x shown=%d luma=%u chroma=%u marks=%u mark_x=%d mark_top=%u snaps=%d\n",
	       c.lock, c.status, c.shown, c.st.luma, c.st.chroma, c.st.marks, c.st.mark_x,
	       c.st.mark_top, c.snaps);
	printf("cam-preview render_timing blit_total_ms=%d blit_max_ms=%d stats_total_ms=%lld bpp=%u\n",
	       c.blit_ms, blit_max, stats_ms, vinfo.bits_per_pixel);
	{
		enum v4l2_buf_type type = V4L2_BUF_TYPE_VIDEO_CAPTURE;

		xioctl(vfd, VIDIOC_STREAMOFF, &type);
	}
	c.display = 0;
	write_state(session, &c, "closed");
	if (fb)
		munmap(fb, fb_len);
	if (ffd >= 0)
		close(ffd);
	for (i = 0; i < (int)nbuf; i++) {
		if (bufs[i].start && bufs[i].start != MAP_FAILED)
			munmap(bufs[i].start, bufs[i].length);
	}
	free(bufs);
	close(vfd);
	if (g_quit)
		return 143;
	return c.frames > 0 ? 0 : 2;

fail:
	write_state(session, &c, "failed");
	if (fb)
		munmap(fb, fb_len);
	if (ffd >= 0)
		close(ffd);
	if (bufs) {
		for (i = 0; i < (int)nbuf; i++) {
			if (bufs[i].start && bufs[i].start != MAP_FAILED)
				munmap(bufs[i].start, bufs[i].length);
		}
		free(bufs);
	}
	if (vfd >= 0)
		close(vfd);
	return 1;
}

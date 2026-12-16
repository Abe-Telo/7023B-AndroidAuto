/*
 * DRM31 second stage. Polarity stays 0x10000000. Both data-enable
 * settings already failed on the glass, so bit 27 is left clear.
 * The DRAM gate and the framebuffer bit address stay as DRM29 proved
 * them. Before the display scans a frame, the framebuffer is flushed
 * with U-Boot's ARM926 flush_dcache_range: clean and invalidate each
 * 32-byte line, then drain the write buffer. Sectors 1929-1934 stay
 * the DRM30 log.
 */
typedef unsigned int u32;
typedef unsigned short u16;
typedef unsigned char u8;

struct boot_api {
	u32 magic;
	void (*mark_fn)(u32, u32, u32, u32, u32, u32, u32, const char *);
	int (*write_sector_fn)(u32, const u8 *);
	u32 (*crc32_fn)(const u8 *, u32);
	u32 entry;
	int (*read_sector_fn)(u32, u8 *);
};

#define BUILD_ID "DRM31-20261216A"
#define DRAMC 0x01c01000u
#define ENTRY_LBA 1580u
#define LRADC 0x01c23400u
#define DEBE 0x01e60000u
#define TCON 0x01c0c000u
#define CCM 0x01c20000u
#define PIO 0x01c20800u
#define TIMER 0x01c20c00u
#define FB 0x81000000u
#define REC0 1581u

static const u32 vtiming = 0x042A0021u;
static const u32 sta_dly = 0x800000A0u;
static const u32 dram_gate_reg = 0x01c20100u;
/* Clock phase only. Bit 27 stays clear: both polarities already failed. */
static const u32 io_pol = 0x10000000u;

static u32 rd(u32 a)
{
	return *(volatile u32 *)a;
}

static void wr(u32 a, u32 v)
{
	*(volatile u32 *)a = v;
}

/* U-Boot arch/arm/cpu/arm926ejs/cache.c flush_dcache_range.
   Suniv is ARM926EJ-S, and that core's line is 32 bytes. */
static void drain(void)
{
	u32 line = FB;
	u32 stop = FB + 768000u;
	while (line < stop) {
		asm volatile("mcr p15, 0, %0, c7, c14, 1" :: "r"(line) : "memory");
		line += 32u;
	}
	asm volatile("mcr p15, 0, %0, c7, c10, 4" :: "r"(0) : "memory");
}

static u32 sctlr(void)
{
	u32 v;
	asm volatile("mrc p15, 0, %0, c1, c0, 0" : "=r"(v));
	return v;
}

static void wait_ticks(u32 ticks)
{
	u32 first, now;
	wr(TIMER + 0x10u, 0);
	wr(TIMER + 0x14u, 0xffffffffu);
	wr(TIMER + 0x10u, (1u << 2) | (1u << 1));
	wr(TIMER + 0x10u, (1u << 2) | 1u);
	first = rd(TIMER + 0x18u);
	do
		now = rd(TIMER + 0x18u);
	while ((first - now) < ticks);
}

static void put_u32(u8 *r, u32 off, u32 v)
{
	r[off] = (u8)v;
	r[off + 1u] = (u8)(v >> 8);
	r[off + 2u] = (u8)(v >> 16);
	r[off + 3u] = (u8)(v >> 24);
}

static u32 cpu_id(void)
{
	u32 id;
	asm volatile("mrc p15, 0, %0, c0, c0, 0" : "=r"(id));
	return id;
}

static void putpx(u32 x, u32 y, u16 c)
{
	if (x < 800u && y < 480u)
		((volatile u16 *)FB)[y * 800u + x] = c;
}

static const unsigned char glyphs[] = {
	' ', 0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,
	'1', 0x0C,0x0E,0x0C,0x0C,0x0C,0x0C,0x3F,0x00,
	'2', 0x1E,0x33,0x30,0x1C,0x06,0x33,0x3F,0x00,
	'3', 0x1E,0x33,0x30,0x1C,0x30,0x33,0x1E,0x00,
	'A', 0x0C,0x1E,0x33,0x33,0x3F,0x33,0x33,0x00,
	'B', 0x3F,0x66,0x66,0x3E,0x66,0x66,0x3F,0x00,
	'E', 0x7F,0x46,0x16,0x1E,0x16,0x46,0x7F,0x00,
	'H', 0x33,0x33,0x33,0x3F,0x33,0x33,0x33,0x00,
	'I', 0x1E,0x0C,0x0C,0x0C,0x0C,0x0C,0x1E,0x00,
	'R', 0x3F,0x66,0x66,0x3E,0x36,0x66,0x67,0x00,
	'S', 0x1E,0x33,0x07,0x0E,0x38,0x33,0x1E,0x00,
	'T', 0x3F,0x2D,0x0C,0x0C,0x0C,0x0C,0x1E,0x00,
	'W', 0x63,0x63,0x63,0x6B,0x7F,0x77,0x63,0x00,
	'X', 0x63,0x63,0x36,0x1C,0x1C,0x36,0x63,0x00
};

static const unsigned char *glyph(char ch)
{
	u32 i;
	for (i = 0; i + 9u <= (u32)sizeof glyphs; i += 9u) {
		if (glyphs[i] == (unsigned char)ch)
			return &glyphs[i + 1u];
	}
	return &glyphs[1];
}

static void draw_big(u32 x0, u32 y0, char ch, u16 fg)
{
	const unsigned char *g;
	u32 r, c, sy, sx;
	g = glyph(ch);
	for (r = 0; r < 8u; r++) {
		unsigned char bits = g[r];
		for (c = 0; c < 8u; c++) {
			if (bits & 1u) {
				for (sy = 0; sy < 8u; sy++)
					for (sx = 0; sx < 8u; sx++)
						putpx(x0 + c * 8u + sx, y0 + r * 8u + sy, fg);
			}
			bits = (unsigned char)(bits >> 1);
		}
	}
}

static void draw_s(u32 x0, u32 y0, const char *s, u16 fg)
{
	u32 i, x = x0;
	for (i = 0; s[i] && x < 780u; i++, x += 64u)
		draw_big(x, y0, s[i], fg);
}

static void fill16(u16 c)
{
	u32 pix = ((u32)c << 16) | c;
	volatile u32 *p = (volatile u32 *)FB;
	u32 i;
	for (i = 0; i < 192000u; i++)
		p[i] = pix;
}

static void bars16(void)
{
	static const u16 col[5] = { 0xf800u, 0x07e0u, 0x001fu, 0xffffu, 0x0000u };
	u32 s, x, y;
	for (s = 0; s < 5u; s++) {
		u32 pix = ((u32)col[s] << 16) | col[s];
		for (y = 0; y < 480u; y++) {
			volatile u32 *row = (volatile u32 *)(FB + y * 1600u);
			for (x = s * 80u; x < (s + 1u) * 80u; x++)
				row[x] = pix;
		}
	}
}

static void commit(void)
{
	u32 n = 100000u;
	drain();
	wr(DEBE + 0x870u, (1u << 1) | 1u);
	while (n--) {
		if ((rd(DEBE + 0x870u) & 1u) == 0u)
			break;
	}
}

static u32 started;

static void layer(u32 stride, u32 fmt)
{
	wr(DEBE + 0x808u, (479u << 16) | 799u);
	wr(DEBE + 0x810u, (479u << 16) | 799u);
	wr(DEBE + 0x820u, 0);
	wr(DEBE + 0x840u, stride);
	wr(DEBE + 0x850u, FB << 3);
	wr(DEBE + 0x860u, FB >> 29);
	wr(DEBE + 0x890u, 3u << 10);
	wr(DEBE + 0x8a0u, fmt);
	wr(DEBE + 0x804u, 0);
	if (!started) {
		wr(DEBE + 0x800u, (1u << 8) | 1u);
		commit();
		wr(DEBE + 0x800u, (1u << 8) | (1u << 1) | 1u);
		commit();
		wr(TCON + 0x00u, 0x80000000u);
		started = 1u;
	} else
		commit();
}

static void timing(u32 pol)
{
	wr(TCON + 0x40u, *(volatile const u32 *)&sta_dly);
	wr(TCON + 0x44u, (0xfu << 28) | 8u);
	wr(TCON + 0x48u, (799u << 16) | 479u);
	wr(TCON + 0x4cu, (1054u << 16) | 214u);
	wr(TCON + 0x50u, *(volatile const u32 *)&vtiming);
	wr(TCON + 0x54u, 0);
	wr(TCON + 0x58u, 0);
	wr(TCON + 0x8cu, 0);
	wr(TCON + 0x88u, pol);
}

static void head(u8 *rec, u32 lba, u32 stage, u32 a, u32 b, u32 c, u32 d,
		const char *note)
{
	u32 i;
	for (i = 0; i < 512u; i++)
		rec[i] = 0;
	rec[0] = 'S'; rec[1] = 'I'; rec[2] = 'V'; rec[3] = 'D';
	rec[4] = 'I'; rec[5] = 'A'; rec[6] = 'G'; rec[7] = '1';
	for (i = 0; i < 16u && BUILD_ID[i]; i++)
		rec[8u + i] = (u8)BUILD_ID[i];
	put_u32(rec, 24u, 10u);
	put_u32(rec, 28u, lba);
	put_u32(rec, 32u, stage);
	put_u32(rec, 36u, 1u);
	put_u32(rec, 40u, a);
	put_u32(rec, 44u, b);
	put_u32(rec, 48u, c);
	put_u32(rec, 52u, d);
	for (i = 0; note[i] && i < 40u; i++)
		rec[80u + i] = (u8)note[i];
}

static void save(volatile struct boot_api *api, u32 n, u32 crc, u32 first,
		const char *note, u32 pol, u32 stride, u32 fmt,
		const u32 *ts, const u32 *fc)
{
	u8 rec[512];
	u32 i, nsample, flip;
	nsample = ts ? 6u : 0u;
	head(rec, REC0 + n, 91u, n + 1u, crc, first, nsample ? fc[5] : 0u, note);
	put_u32(rec, 76u, api->crc32_fn(rec, 76u));
	put_u32(rec, 160u, pol);
	put_u32(rec, 164u, stride);
	put_u32(rec, 168u, fmt);
	put_u32(rec, 172u, rd(DEBE + 0x800u));
	put_u32(rec, 176u, rd(DEBE + 0x870u));
	put_u32(rec, 180u, rd(TCON + 0x00u));
	put_u32(rec, 184u, nsample);
	flip = 0u;
	for (i = 0; i < nsample; i++) {
		put_u32(rec, 188u + i * 8u, ts[i]);
		put_u32(rec, 192u + i * 8u, fc[i]);
		if ((fc[i] >> 31) != (fc[0] >> 31))
			flip = 1u;
	}
	put_u32(rec, 236u, flip);
	/* CPU byte address, bit-address low, bit-address high, DRAM gate. */
	put_u32(rec, 240u, FB);
	put_u32(rec, 244u, rd(DEBE + 0x850u));
	put_u32(rec, 248u, rd(DEBE + 0x860u));
	put_u32(rec, 252u, rd(*(volatile const u32 *)&dram_gate_reg));
	put_u32(rec, 268u, rd(TCON + 0x88u));
	put_u32(rec, 272u, rd(TCON + 0x48u));
	put_u32(rec, 276u, rd(TCON + 0x50u));
	put_u32(rec, 280u, rd(TCON + 0x54u));
	put_u32(rec, 284u, 768000u / 32u);
	put_u32(rec, 288u, sctlr());
	api->write_sector_fn(REC0 + n, rec);
}

static void __attribute__((noinline, used)) open_dram_port(void)
{
	u32 a = *(volatile const u32 *)&dram_gate_reg;
	wr(a, rd(a) | (1u << 26));
}

static void burst(u32 *ts, u32 *fc)
{
	static const u32 gap[5] = {
		2400000u, 24000000u, 48000000u, 48000000u, 48000000u
	};
	u32 i;
	ts[0] = rd(TIMER + 0x18u);
	fc[0] = rd(TCON + 0xfcu);
	for (i = 0; i < 5u; i++) {
		wait_ticks(gap[i]);
		ts[i + 1u] = rd(TIMER + 0x18u);
		fc[i + 1u] = rd(TCON + 0xfcu);
	}
}

static void show(volatile struct boot_api *api, u32 n, const char *label,
		u16 ink, u32 pol, u32 stride, u32 fmt, u32 nbytes, int kind)
{
	u32 ts[6], fc[6];
	if (kind == 0) {
		fill16(0);
		draw_s(8u, 40u, label, ink);
	} else if (kind == 1)
		bars16();
	else if (kind == 5)
		fill16(0xf800u);
	else
		fill16(0xffffu);
	drain();
	if (!started)
		timing(pol);
	layer(stride, fmt);
	burst(ts, fc);
	save(api, n, api->crc32_fn((const u8 *)FB, nbytes),
		*(volatile u32 *)FB, label, pol, stride, fmt, ts, fc);
}

static u32 get_u32(const u8 *r, u32 off)
{
	return (u32)r[off] | ((u32)r[off + 1u] << 8) |
		((u32)r[off + 2u] << 16) | ((u32)r[off + 3u] << 24);
}

static void stamp(u8 *rec, u32 *slot, u32 kind, u32 value)
{
	if (*slot + 12u > 500u)
		return;
	put_u32(rec, *slot, rd(TIMER + 0x18u));
	put_u32(rec, *slot + 4u, kind);
	put_u32(rec, *slot + 8u, value);
	*slot += 12u;
}

static void compare(volatile struct boot_api *api)
{
	static const u32 expect[5] = {
		0xB12E0000u, 0x91370000u, 0x91370000u, 0x91370000u, 0xB04F0000u
	};
	u8 sec[512];
	u8 rec[512];
	u32 i, card, miss, exp;
	miss = 0u;
	head(rec, 1583u, 95u, 0u, 5u, 0u, 0u, "DRM25");
	for (i = 0; i < 5u; i++) {
		exp = *(volatile const u32 *)&expect[i];
		card = 0xffffffffu;
		if (api->read_sector_fn &&
		    api->read_sector_fn(1781u + i, sec) == 0)
			card = get_u32(sec, 52u);
		if (card != exp)
			miss++;
		put_u32(rec, 160u + i * 4u, card);
		put_u32(rec, 180u + i * 4u, exp);
	}
	put_u32(rec, 40u, miss);
	put_u32(rec, 48u, rd(TCON + 0x88u));
	put_u32(rec, 52u, rd(TCON + 0xfcu));
	put_u32(rec, 76u, api->crc32_fn(rec, 76u));
	put_u32(rec, 240u, FB);
	put_u32(rec, 244u, rd(DEBE + 0x850u));
	put_u32(rec, 248u, rd(DEBE + 0x860u));
	put_u32(rec, 252u, rd(*(volatile const u32 *)&dram_gate_reg));
	api->write_sector_fn(1583u, rec);
}

static void watch(volatile struct boot_api *api, u32 rounds)
{
	static const u32 step = 4800000u;
	static const u32 on = 0x02000141u;
	static const u32 offw = 0x02000148u;
	static const u32 poff[5] = { 0x10u, 0x34u, 0x58u, 0xa0u, 0xc4u };
	u8 rec[512];
	u32 base[5];
	u32 i, k, slot, pio_n, adc_n, adc, prev, cur, t0, f0;
	head(rec, 1584u, 96u, 0u, 0u, 0u, 0u, "INPUT");
	wr(LRADC + 0x00u, *(volatile const u32 *)&on);
	t0 = rd(TIMER + 0x18u);
	f0 = rd(TCON + 0xfcu);
	for (i = 0; i < 5u; i++) {
		base[i] = rd(PIO + poff[i]);
		put_u32(rec, 160u + i * 4u, base[i]);
	}
	prev = rd(LRADC + 0x0cu) & 0x3fu;
	/* 240-252 hold the address readback. Stamps start after that. */
	slot = 256u;
	pio_n = 0u;
	adc_n = 0u;
	for (k = 0; k < rounds; k++) {
		wait_ticks(*(volatile const u32 *)&step);
		for (i = 0; i < 5u; i++) {
			cur = rd(PIO + poff[i]);
			if (cur == base[i])
				continue;
			pio_n++;
			stamp(rec, &slot, i, cur);
			base[i] = cur;
		}
		adc = rd(LRADC + 0x0cu) & 0x3fu;
		if (adc != prev) {
			adc_n++;
			stamp(rec, &slot, 0x80u, adc);
			prev = adc;
		}
	}
	put_u32(rec, 40u, pio_n);
	put_u32(rec, 44u, adc_n);
	put_u32(rec, 48u, prev);
	put_u32(rec, 52u, rd(TCON + 0xfcu));
	put_u32(rec, 76u, api->crc32_fn(rec, 76u));
	put_u32(rec, 180u, rd(PIO + 0x90u));
	put_u32(rec, 184u, rd(CCM + 0x60u));
	put_u32(rec, 188u, rd(CCM + 0x64u));
	put_u32(rec, 192u, rd(CCM + 0x68u));
	put_u32(rec, 196u, rd(LRADC + 0x00u));
	put_u32(rec, 200u, t0);
	put_u32(rec, 204u, f0);
	put_u32(rec, 208u, rd(TIMER + 0x18u));
	put_u32(rec, 212u, rd(TCON + 0xfcu));
	put_u32(rec, 216u, rounds);
	put_u32(rec, 240u, FB);
	put_u32(rec, 244u, rd(DEBE + 0x850u));
	put_u32(rec, 248u, rd(DEBE + 0x860u));
	put_u32(rec, 252u, rd(*(volatile const u32 *)&dram_gate_reg));
	api->write_sector_fn(1584u, rec);
	wr(LRADC + 0x00u, *(volatile const u32 *)&offw);
}

static void __attribute__((noinline, used)) arrived(volatile struct boot_api *api)
{
	u8 rec[512];
	head(rec, ENTRY_LBA, 93u, cpu_id(), api->entry, 0u, 0u, "ENTRY");
	put_u32(rec, 76u, api->crc32_fn(rec, 76u));
	api->write_sector_fn(ENTRY_LBA, rec);
}

static void run_pictures(volatile struct boot_api *api)
{
	u32 pll = rd(CCM + 0x10u);
	u32 rounds = 250u;
	/* Clock phase only. Data enable stays active high. */
	u32 pol = *(volatile const u32 *)&io_pol;
	if (pll & (1u << 28)) {
		show(api, 0u, "1 RED", 0xffffu, pol, 800u << 4, 5u << 8, 768000u, 5);
		show(api, 1u, "2 BARS", 0xffffu, pol, 800u << 4, 5u << 8, 768000u, 1);
	} else {
		save(api, 0u, 0, 0, "LCD SKIP", pll, 0, 0, 0, 0);
		rounds = 300u;
	}
	compare(api);
	watch(api, rounds);
}

void __attribute__((section(".text.start"), used, noinline)) stage_main(void)
{
	volatile struct boot_api *api = (volatile struct boot_api *)0x5000;
	/* The jump lands at the first byte. BSS is not cleared. */
	started = 0u;
	if (api->magic != 0x31495241u) {
		for (;;)
			;
	}
	arrived(api);
	open_dram_port();
	run_pictures(api);
	for (;;)
		;
}

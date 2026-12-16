/* Called by this radio's boot0 after DRAM is up, in place of the SPI boot1 load.
 * Reads the original 8 MiB image from the SD extents below, requires SPI JEDEC
 * 1C 70 17, programs that image onto the internal SPI NOR, and reads it back.
 * Does not return. Does not talk to the MCU.
 */
typedef unsigned int u32;
typedef unsigned char u8;

#include "sha256.c"

#define MMC 0x01c0f000u
#define PIO_PF_CFG 0x01c208b4u
#define PIO_PF_PULL 0x01c208d0u
#define CCM_GATE 0x01c20060u
#define CCM_RESET 0x01c202c0u
#define CCM_SD0 0x01c20088u
#define PIO 0x01c20800u
#define TMR 0x01c20c00u
#define WDT 0x01c20ca0u

#define GCTRL 0x00u
#define CLKCR 0x04u
#define TIMEOUT 0x08u
#define WIDTH 0x0cu
#define BLKSZ 0x10u
#define BYTECNT 0x14u
#define CMD 0x18u
#define ARG 0x1cu
#define RESP0 0x20u
#define RINT 0x38u
#define STATUS 0x3cu
#define FIFO 0x200u
#define CMD_START 0x80000000u
#define CMD_INIT 0x00008000u
#define CMD_UPCLK 0x00200000u
#define CMD_WAIT 0x00002000u
#define CMD_RESP 0x00000040u
#define CMD_LONG 0x00000080u
#define CMD_CRC 0x00000100u
#define CMD_DATA 0x00000200u
#define CMD_WRITE 0x00000400u
#define CLK_EN 0x00010000u
#define GCTRL_RESET 0x00000007u
#define GCTRL_FIFO 0x00000002u
#define GCTRL_AHB 0x80000000u
#define RINT_CMD_DONE 0x00000004u
#define RINT_DATA_OVER 0x00000008u
#define RINT_ERR 0x0000bbc2u
#define STAT_FIFO_EMPTY 0x00000004u
#define STAT_FIFO_FULL 0x00000008u
#define STAT_BUSY 0x00000200u
#define R1_ERR 0xfff9e008u
#define R1_READY 0x00000100u
#define STATE_TRAN 4u
#define TMO 2000000u
#define LOG_LBA 2000u
#define IMAGE ((u8 *)0x81000000u)
#define IMAGE_BYTES 8388608u
#define IMAGE_SECTORS 16384u

#define SPI0 0x01c05000u
#define PIO_PC_CFG (PIO + 0x48u)
#define SPI_GCR 0x04u
#define SPI_TCR 0x08u
#define SPI_FCR 0x18u
#define SPI_STA 0x1cu
#define SPI_CCTL 0x24u
#define SPI_MBC 0x30u
#define SPI_MTC 0x34u
#define SPI_BCC 0x38u
#define SPI_TXD 0x200u
#define SPI_RXD 0x300u

#define ST_ENTER 1u
#define ST_IMAGE 2u
#define ST_HASH_OK 3u
#define ST_HASH_BAD 4u
#define ST_JEDEC_OK 5u
#define ST_JEDEC_BAD 6u
#define ST_XFER_BAD 7u
#define ST_PROTECT 8u
#define ST_WREN_BAD 9u
#define ST_ERASE 10u
#define ST_ERASE_FAIL 11u
#define ST_PROGRAM 12u
#define ST_PROG_FAIL 13u
#define ST_VERIFY 14u
#define ST_VERIFIED 15u
#define ST_VERIFY_FAIL 16u
#define ST_SD_FAIL 17u

#define JEDEC_EXPECT 0x0017701cu
#define TICKS_170S 4080000000u
#define TICKS_2S 48000000u
#define TICKS_100MS 2400000u

static u32 rca_save;
static u32 sec[128];
static u8 logb[512];
static u8 chunk[36];
static u8 scratch[32];
static u32 timer_ok;

static const u8 expect_sha[32] = {
	0x0du, 0x7cu, 0x0eu, 0xd9u, 0x46u, 0xa4u, 0x54u, 0x33u,
	0xd3u, 0x7eu, 0x6fu, 0xbcu, 0xc2u, 0x26u, 0x8eu, 0x76u,
	0xf0u, 0x7bu, 0xdau, 0x5fu, 0x58u, 0x59u, 0xcdu, 0x3fu,
	0x74u, 0x15u, 0xb1u, 0xdcu, 0x61u, 0x12u, 0x14u, 0x98u
};

/* Patched by the installer after the file is placed on the card. */
static volatile u8 extents[8 + 4 + 64 + 64] __attribute__((used)) = {
	'O', 'R', 'I', 'G', 'E', 'X', 'T', '1'
};

static u32 rd(u32 a) { return *(volatile u32 *)a; }
static void wr(u32 a, u32 v) { *(volatile u32 *)a = v; }
static void wr8(u32 a, u8 v) { *(volatile u8 *)a = v; }
static u8 rd8(u32 a) { return *(volatile u8 *)a; }
static void spin(u32 n) { volatile u32 i = n; while (i) i--; }

static u32 ld32(u32 off)
{
	return (u32)extents[off] | ((u32)extents[off + 1u] << 8) |
		((u32)extents[off + 2u] << 16) | ((u32)extents[off + 3u] << 24);
}

static void wdt_kick(void)
{
	wr(WDT, (0xa57u << 1) | 1u);
	wr(WDT + 0x04u, 0);
	wr(WDT + 0x10u, 0x16aau);
	wr(WDT + 0x18u, 0);
}

static void timer_start(void)
{
	u32 a, b;
	wr(TMR + 0x10u, 0);
	wr(TMR + 0x14u, 0xffffffffu);
	wr(TMR + 0x10u, (1u << 2) | (1u << 1));
	wr(TMR + 0x10u, (1u << 2) | 1u);
	a = rd(TMR + 0x18u);
	spin(1000u);
	b = rd(TMR + 0x18u);
	timer_ok = (a != b) ? 1u : 0u;
}

static u32 ticks_since(u32 start)
{
	u32 now = rd(TMR + 0x18u);
	if (start >= now)
		return start - now;
	return start + (0xffffffffu - now) + 1u;
}

static int wait_clear(u32 addr, u32 mask)
{
	u32 n = TMO;
	while (n--) {
		if ((rd(addr) & mask) == 0)
			return 0;
	}
	return -1;
}

static int wait_dat0(void)
{
	u32 n = TMO;
	while (n--) {
		if ((rd(MMC + STATUS) & STAT_BUSY) == 0)
			return 0;
	}
	return -1;
}

static int update_clk(void)
{
	wr(MMC + CMD, CMD_START | CMD_UPCLK | CMD_WAIT);
	if (wait_clear(MMC + CMD, CMD_START))
		return -1;
	wr(MMC + RINT, rd(MMC + RINT));
	return 0;
}

static void pinmux_mmc0(void)
{
	u32 cfg = rd(PIO_PF_CFG);
	u32 pull = rd(PIO_PF_PULL);
	u32 i;
	for (i = 0; i < 6u; i++) {
		cfg &= ~(0xfu << (i * 4));
		cfg |= 2u << (i * 4);
		pull &= ~(0x3u << (i * 2));
		pull |= 1u << (i * 2);
	}
	wr(PIO_PF_CFG, cfg);
	wr(PIO_PF_PULL, pull);
}

static int mmc_div(u32 div)
{
	u32 clk = rd(MMC + CLKCR) & ~CLK_EN & ~0xffu;
	wr(MMC + CLKCR, clk);
	if (update_clk())
		return -1;
	wr(MMC + CLKCR, clk | div | CLK_EN);
	return update_clk();
}

static int mmc_clock(u32 div)
{
	u32 clk;
	wr(CCM_GATE, rd(CCM_GATE) | (1u << 8));
	wr(CCM_RESET, rd(CCM_RESET) | (1u << 8));
	wr(CCM_SD0, 0x80000000u);
	wr(MMC + GCTRL, GCTRL_RESET);
	spin(100000u);
	if (wait_clear(MMC + GCTRL, GCTRL_RESET))
		return -1;
	wr(MMC + TIMEOUT, 0xffffffffu);
	wr(MMC + WIDTH, 0);
	wr(MMC + RINT, 0xffffffffu);
	clk = rd(MMC + CLKCR) & ~CLK_EN & ~0xffu;
	wr(MMC + CLKCR, clk);
	if (update_clk())
		return -1;
	wr(MMC + CLKCR, clk | div | CLK_EN);
	return update_clk();
}

static int xfer_out(const u32 *tx)
{
	u32 i, n;
	wr(MMC + GCTRL, rd(MMC + GCTRL) | GCTRL_AHB);
	for (i = 0; i < 128u; i++) {
		n = TMO;
		while ((rd(MMC + STATUS) & STAT_FIFO_FULL) && n)
			n--;
		if (!n)
			return -1;
		wr(MMC + FIFO, tx[i]);
	}
	return 0;
}

static int xfer_in(u32 *dest)
{
	u32 i, n;
	wr(MMC + GCTRL, rd(MMC + GCTRL) | GCTRL_AHB);
	for (i = 0; i < 128u; i++) {
		n = TMO;
		while ((rd(MMC + STATUS) & STAT_FIFO_EMPTY) && n)
			n--;
		if (!n)
			return -1;
		dest[i] = rd(MMC + FIFO);
	}
	return 0;
}

static int send(u32 idx, u32 arg, u32 extra, u32 *resp, const u32 *tx, u32 *dest)
{
	u32 cmd = CMD_START | idx | extra;
	u32 n = TMO;
	u32 st;
	if (idx == 0)
		cmd |= CMD_INIT;
	wr(MMC + GCTRL, rd(MMC + GCTRL) | GCTRL_FIFO);
	wr(MMC + RINT, 0xffffffffu);
	wr(MMC + ARG, arg);
	if (tx || dest) {
		wr(MMC + BLKSZ, 512u);
		wr(MMC + BYTECNT, 512u);
		cmd |= CMD_DATA | CMD_WAIT;
		if (tx)
			cmd |= CMD_WRITE;
		wr(MMC + CMD, cmd);
		if (tx) {
			if (xfer_out(tx))
				return -1;
		} else if (xfer_in(dest)) {
			return -1;
		}
	} else {
		wr(MMC + CMD, cmd);
	}
	while (n--) {
		st = rd(MMC + RINT);
		if (st & RINT_ERR)
			return -1;
		if (st & RINT_CMD_DONE)
			break;
	}
	if ((rd(MMC + RINT) & RINT_CMD_DONE) == 0)
		return -1;
	if (tx || dest) {
		n = TMO;
		while (n--) {
			st = rd(MMC + RINT);
			if (st & RINT_ERR)
				return -1;
			if (st & RINT_DATA_OVER)
				break;
		}
		if ((rd(MMC + RINT) & RINT_DATA_OVER) == 0)
			return -1;
	}
	if (resp)
		*resp = rd(MMC + RESP0);
	wr(MMC + RINT, 0xffffffffu);
	wr(MMC + GCTRL, rd(MMC + GCTRL) | GCTRL_FIFO);
	return 0;
}

static int cmd13_tran(void)
{
	u32 resp = 0, n;
	for (n = 0; n < 64u; n++) {
		if (send(13, rca_save << 16, CMD_RESP | CMD_CRC, &resp, 0, 0))
			return -1;
		if (resp & R1_ERR)
			return -2;
		if (((resp >> 9) & 0xfu) == STATE_TRAN && (resp & R1_READY))
			return 0;
		spin(20000u);
	}
	return -3;
}

static int card_up(u32 *rca)
{
	u32 resp = 0, ocr = 0, n;
	if (send(0, 0, 0, 0, 0, 0))
		return 1;
	spin(100000u);
	if (send(8, 0x1aau, CMD_RESP | CMD_CRC, &resp, 0, 0))
		return 2;
	if ((resp & 0xfffu) != 0x1aau)
		return 3;
	for (n = 0; n < 400u; n++) {
		if (send(55, 0, CMD_RESP | CMD_CRC, &resp, 0, 0))
			return 4;
		if (send(41, 0x40ff8000u, CMD_RESP, &ocr, 0, 0))
			return 5;
		if (ocr & 0x80000000u)
			break;
		spin(50000u);
	}
	if ((ocr & 0x80000000u) == 0 || (ocr & 0x40000000u) == 0)
		return 6;
	if (send(2, 0, CMD_RESP | CMD_LONG | CMD_CRC, &resp, 0, 0))
		return 7;
	if (send(3, 0, CMD_RESP | CMD_CRC, &resp, 0, 0))
		return 8;
	*rca = resp >> 16;
	if (send(7, (*rca) << 16, CMD_RESP | CMD_CRC, &resp, 0, 0))
		return 9;
	if (wait_dat0())
		return 11;
	if (send(16, 512u, CMD_RESP | CMD_CRC, &resp, 0, 0))
		return 10;
	return 0;
}

static void put_u32(u32 off, u32 v)
{
	logb[off] = (u8)v;
	logb[off + 1] = (u8)(v >> 8);
	logb[off + 2] = (u8)(v >> 16);
	logb[off + 3] = (u8)(v >> 24);
}

static int note(u32 stage, u32 err, u32 jedec, u32 sr, u32 pages, u32 bad,
	u32 first, const u8 *sha)
{
	u32 i;
	u32 resp = 0;
	static const char id[] = "SPIREC-20261216A";
	wdt_kick();
	for (i = 0; i < 512u; i++)
		logb[i] = 0;
	logb[0] = 'S'; logb[1] = 'P'; logb[2] = 'I'; logb[3] = 'R';
	logb[4] = 'E'; logb[5] = 'C'; logb[6] = '1'; logb[7] = 0;
	for (i = 0; id[i] && i < 16u; i++)
		logb[8u + i] = (u8)id[i];
	put_u32(24u, stage);
	put_u32(28u, err);
	put_u32(32u, jedec);
	put_u32(36u, sr);
	put_u32(40u, pages);
	put_u32(44u, bad);
	put_u32(48u, first);
	put_u32(52u, timer_ok);
	if (sha) {
		for (i = 0; i < 32u; i++)
			logb[56u + i] = sha[i];
	}
	for (i = 0; i < 128u; i++)
		sec[i] = ((u32 *)logb)[i];
	if (wait_dat0() || cmd13_tran())
		return -1;
	if (send(24, LOG_LBA, CMD_RESP | CMD_CRC, &resp, sec, 0) || (resp & R1_ERR))
		return -2;
	if (wait_dat0() || cmd13_tran())
		return -3;
	if (send(24, LOG_LBA + 1u, CMD_RESP | CMD_CRC, &resp, sec, 0) || (resp & R1_ERR))
		return -4;
	return 0;
}

static int read_lba(u32 lba, u32 *dest)
{
	u32 resp = 0;
	if (wait_dat0() || cmd13_tran())
		return -1;
	if (send(17, lba, CMD_RESP | CMD_CRC, &resp, 0, dest) || (resp & R1_ERR))
		return -2;
	return 0;
}

static void halt(u32 stage, u32 err, u32 jedec, u32 sr, u32 pages, u32 bad,
	u32 first, const u8 *sha)
{
	note(stage, err, jedec, sr, pages, bad, first, sha);
	for (;;)
		wdt_kick();
}

static int load_image(void)
{
	u32 count, e, n, got, expect;
	count = ld32(8u);
	if (extents[0] != 'O' || count == 0 || count > 16u)
		return 4;
	expect = 0;
	for (e = 0; e < count; e++)
		expect += ld32(12u + 64u + (e * 4u));
	if (expect != IMAGE_SECTORS)
		return 5;
	got = 0;
	for (e = 0; e < count; e++) {
		u32 lba = ld32(12u + (e * 4u));
		u32 len = ld32(12u + 64u + (e * 4u));
		for (n = 0; n < len; n++) {
			u32 b;
			u8 *out;
			if (read_lba(lba + n, sec))
				return 6;
			out = IMAGE + (got << 9);
			for (b = 0; b < 128u; b++) {
				u32 v = sec[b];
				out[b * 4u] = (u8)v;
				out[b * 4u + 1u] = (u8)(v >> 8);
				out[b * 4u + 2u] = (u8)(v >> 16);
				out[b * 4u + 3u] = (u8)(v >> 24);
			}
			got++;
			if ((got & 1023u) == 0u)
				wdt_kick();
		}
	}
	return (got == IMAGE_SECTORS) ? 0 : 7;
}

static int sha_image(u8 out[32])
{
	struct sha256 c;
	u32 off;
	sha_init(&c);
	for (off = 0; off < IMAGE_BYTES; off += 512u) {
		sha_update(&c, IMAGE + off, 512u);
		if ((off & 0x000fffffu) == 0u)
			wdt_kick();
	}
	sha_done(&c, out);
	return 0;
}

static int sha_equal(const u8 *a)
{
	u32 i;
	for (i = 0; i < 32u; i++) {
		if (a[i] != expect_sha[i])
			return 0;
	}
	return 1;
}

static int spi_on(void)
{
	u32 next, i, n, cfg;
	cfg = rd(PIO_PC_CFG);
	next = cfg;
	for (i = 0; i < 4u; i++) {
		next &= ~(0xfu << (i * 4));
		next |= 2u << (i * 4);
	}
	wr(CCM_RESET, rd(CCM_RESET) | (1u << 20));
	wr(CCM_GATE, rd(CCM_GATE) | (1u << 20));
	wr(PIO_PC_CFG, next);
	wr(SPI0 + SPI_GCR, 0x80000003u);
	n = TMO;
	while ((rd(SPI0 + SPI_GCR) & 0x80000000u) && n)
		n--;
	if (!n)
		return -1;
	wr(SPI0 + SPI_CCTL, 0x1003u);
	return 0;
}

/* One transaction, all bytes preloaded before the start bit. Total <= 36. */
static int spi_io(const u8 *tx, u32 txlen, u8 *rx, u32 rxlen)
{
	u32 total = txlen + rxlen;
	u32 n, i;
	if (total == 0 || total > 36u || txlen == 0)
		return -1;
	wr(SPI0 + SPI_FCR, 0x80008000u);
	spin(50u);
	wr(SPI0 + SPI_MBC, total);
	wr(SPI0 + SPI_MTC, txlen);
	wr(SPI0 + SPI_BCC, txlen);
	for (i = 0; i < txlen; i++)
		wr8(SPI0 + SPI_TXD, tx[i]);
	wr(SPI0 + SPI_TCR, rd(SPI0 + SPI_TCR) | 0x80000000u);
	n = TMO;
	while (((rd(SPI0 + SPI_STA) & 0x7fu) < total) && n)
		n--;
	if (!n)
		return -2;
	for (i = 0; i < txlen; i++)
		rd8(SPI0 + SPI_RXD);
	for (i = 0; i < rxlen; i++)
		rx[i] = rd8(SPI0 + SPI_RXD);
	return 0;
}

static int spi_read(u32 addr, u8 *dst, u32 len)
{
	u8 cmd[4];
	cmd[0] = 0x03u;
	cmd[1] = (u8)(addr >> 16);
	cmd[2] = (u8)(addr >> 8);
	cmd[3] = (u8)addr;
	return spi_io(cmd, 4u, dst, len);
}

static u32 jedec(void)
{
	u8 cmd = 0x9fu;
	u8 b[3];
	if (spi_io(&cmd, 1u, b, 3u))
		return 0;
	return (u32)b[0] | ((u32)b[1] << 8) | ((u32)b[2] << 16);
}

static int rdsr(u8 *sr)
{
	u8 cmd = 0x05u;
	return spi_io(&cmd, 1u, sr, 1u);
}

static int wren(void)
{
	u8 cmd = 0x06u;
	return spi_io(&cmd, 1u, (u8 *)0, 0);
}

static int wait_wip(u32 limit)
{
	u32 start = rd(TMR + 0x18u);
	u32 spins = 0;
	for (;;) {
		u8 sr = 0xffu;
		if (rdsr(&sr))
			return -1;
		if ((sr & 1u) == 0)
			return 0;
		wdt_kick();
		if (timer_ok) {
			if (ticks_since(start) >= limit)
				return -2;
		} else if (++spins > 20000000u) {
			return -3;
		}
	}
}

static int program_chunk(u32 addr)
{
	u32 i;
	u8 sr = 0;
	chunk[0] = 0x02u;
	chunk[1] = (u8)(addr >> 16);
	chunk[2] = (u8)(addr >> 8);
	chunk[3] = (u8)addr;
	for (i = 0; i < 32u; i++)
		chunk[4u + i] = IMAGE[addr + i];
	if (wren())
		return -1;
	if (rdsr(&sr) || (sr & 2u) == 0)
		return -2;
	if (spi_io(chunk, 36u, (u8 *)0, 0))
		return -3;
	if (wait_wip(TICKS_100MS))
		return -4;
	return 0;
}

static int erased_at(u32 addr)
{
	u32 i;
	if (spi_read(addr, scratch, 32u))
		return 0;
	for (i = 0; i < 32u; i++) {
		if (scratch[i] != 0xffu)
			return 0;
	}
	return 1;
}

void do_flash(void)
{
	u32 rca = 0;
	u32 up, id, off, bad, first, pages;
	u8 sr = 0;
	u8 digest[32];
	u8 cmd;

	wdt_kick();
	timer_start();
	pinmux_mmc0();
	if (mmc_clock(59u))
		halt(ST_SD_FAIL, 1u, 0, 0, 0, 0, 0, 0);
	up = (u32)card_up(&rca);
	if (up) {
		halt(ST_SD_FAIL, up, 0, 0, 0, 0, 0, 0);
	}
	rca_save = rca;
	if (note(ST_ENTER, 0, 0, 0, 0, 0, 0, 0))
		halt(ST_SD_FAIL, 20u, 0, 0, 0, 0, 0, 0);
	if (mmc_div(3u))
		halt(ST_SD_FAIL, 3u, 0, 0, 0, 0, 0, 0);
	up = (u32)load_image();
	if (up)
		halt(ST_SD_FAIL, up, 0, 0, 0, 0, 0, 0);
	note(ST_IMAGE, 0, 0, 0, 0, 0, 0, 0);
	sha_image(digest);
	if (!sha_equal(digest))
		halt(ST_HASH_BAD, 0, 0, 0, 0, 0, 0, digest);
	note(ST_HASH_OK, 0, 0, 0, 0, 0, 0, digest);

	if (spi_on())
		halt(ST_JEDEC_BAD, 1u, 0, 0, 0, 0, 0, digest);
	id = jedec();
	if (id != JEDEC_EXPECT)
		halt(ST_JEDEC_BAD, 0, id, 0, 0, 0, 0, digest);
	if (rdsr(&sr))
		halt(ST_JEDEC_BAD, 2u, id, 0, 0, 0, 0, digest);
	note(ST_JEDEC_OK, 0, id, sr, 0, 0, 0, digest);

	/* Prove the 36-byte preload used by page program before any erase.
	 * A read command plus 32 dummy bytes, all queued before the start bit,
	 * must return the same data as the short read.
	 */
	if (spi_read(0, scratch, 32u))
		halt(ST_XFER_BAD, 1u, id, sr, 0, 0, 0, digest);
	{
		u8 back[32];
		u8 rxall[36];
		u32 i, n, total;
		for (i = 0; i < 36u; i++)
			chunk[i] = 0;
		chunk[0] = 0x03u;
		total = 36u;
		wr(SPI0 + SPI_FCR, 0x80008000u);
		spin(50u);
		wr(SPI0 + SPI_MBC, total);
		wr(SPI0 + SPI_MTC, total);
		wr(SPI0 + SPI_BCC, total);
		for (i = 0; i < total; i++)
			wr8(SPI0 + SPI_TXD, chunk[i]);
		wr(SPI0 + SPI_TCR, rd(SPI0 + SPI_TCR) | 0x80000000u);
		n = TMO;
		while (((rd(SPI0 + SPI_STA) & 0x7fu) < total) && n)
			n--;
		if (!n)
			halt(ST_XFER_BAD, 2u, id, sr, 0, 0, 0, digest);
		for (i = 0; i < total; i++)
			rxall[i] = rd8(SPI0 + SPI_RXD);
		if (spi_read(0, back, 32u))
			halt(ST_XFER_BAD, 3u, id, sr, 0, 0, 0, digest);
		for (i = 0; i < 32u; i++) {
			if (rxall[4u + i] != back[i] || back[i] != scratch[i])
				halt(ST_XFER_BAD, 4u, id, sr, i, rxall[4u + i], back[i], digest);
		}
	}

	if (sr & 0x3cu) {
		if (wren())
			halt(ST_PROTECT, 1u, id, sr, 0, 0, 0, digest);
		cmd = 0x01u;
		chunk[0] = cmd;
		chunk[1] = 0;
		if (spi_io(chunk, 2u, (u8 *)0, 0))
			halt(ST_PROTECT, 2u, id, sr, 0, 0, 0, digest);
		if (wait_wip(TICKS_2S))
			halt(ST_PROTECT, 3u, id, sr, 0, 0, 0, digest);
		if (rdsr(&sr) || (sr & 0x3cu))
			halt(ST_PROTECT, 4u, id, sr, 0, 0, 0, digest);
	}

	if (wren())
		halt(ST_WREN_BAD, 1u, id, sr, 0, 0, 0, digest);
	if (rdsr(&sr) || (sr & 2u) == 0)
		halt(ST_WREN_BAD, 2u, id, sr, 0, 0, 0, digest);
	note(ST_ERASE, 0, id, sr, 0, 0, 0, digest);
	cmd = 0xc7u;
	if (spi_io(&cmd, 1u, (u8 *)0, 0))
		halt(ST_ERASE_FAIL, 1u, id, sr, 0, 0, 0, digest);
	if (wait_wip(TICKS_170S))
		halt(ST_ERASE_FAIL, 2u, id, sr, 0, 0, 0, digest);
	if (jedec() != JEDEC_EXPECT)
		halt(ST_JEDEC_BAD, 3u, jedec(), sr, 0, 0, 0, digest);
	if (!erased_at(0) || !erased_at(0x100000u) || !erased_at(0x3fff00u) ||
		!erased_at(0x7fffe0u))
		halt(ST_ERASE_FAIL, 3u, id, sr, 0, 0, 0, digest);

	pages = 0;
	for (off = 0; off < IMAGE_BYTES; off += 32u) {
		int pr = program_chunk(off);
		if (pr)
			halt(ST_PROG_FAIL, (u32)(-pr), id, sr, pages, 0, off, digest);
		pages++;
		if ((off & 0x0003ffffu) == 0u)
			note(ST_PROGRAM, 0, id, sr, pages, 0, off, digest);
	}
	note(ST_VERIFY, 0, id, sr, pages, 0, 0, digest);

	bad = 0;
	first = 0xffffffffu;
	{
		struct sha256 c;
		u8 got[32];
		sha_init(&c);
		for (off = 0; off < IMAGE_BYTES; off += 32u) {
			u32 i;
			if (spi_read(off, scratch, 32u))
				halt(ST_VERIFY_FAIL, 1u, id, sr, pages, bad, off, digest);
			for (i = 0; i < 32u; i++) {
				if (scratch[i] != IMAGE[off + i]) {
					if (bad == 0u)
						first = off + i;
					bad++;
				}
			}
			sha_update(&c, scratch, 32u);
			if ((off & 0x000fffffu) == 0u) {
				wdt_kick();
				note(ST_VERIFY, 0, id, sr, pages, bad, first, digest);
			}
		}
		sha_done(&c, got);
		if (bad == 0u && sha_equal(got))
			halt(ST_VERIFIED, 0, id, sr, pages, 0, 0xffffffffu, got);
		halt(ST_VERIFY_FAIL, bad, id, sr, pages, bad, first, got);
	}
}

/*
 * DRM24. Boot stays the working init. The pictures and the read-only
 * survey run from the second stage in DRAM. Records 1781-1786.
 * DRM22 owns 1777-1780. DRM23 is not the picture on this card.
 * No SPI writes. No USB. No codec, amplifier, MCU, or extra GPIO.
 */
typedef unsigned int u32;
typedef unsigned short u16;
typedef unsigned char u8;

#include "font.h"

#define BUILD_ID "DRM30-20261216A"
#define MARK_LO 1935u
#define MARK_HI 1935u
#define VIEW_LO 1936u
#define VIEW_HI 1935u
#define WB_LO 1929u
#define WB_HI 1935u
#define STAGE_LO 1920u
#define STAGE_HI 1927u
#define SCAN_BOUND 0x00ffffffu
static const u32 scan_bound = SCAN_BOUND;
static const u32 clk_cpu_word = 0x80001000u;
static const u32 clk_cpu_mux = 0x00020000u;
static const u32 clk_periph_word = 0x80041010u;
static const u32 clk_ahb_word = 0x000031c0u;
static const u32 clk_15c_word = 0x81000003u;
static const u32 timer_base = 0x01c20c00u;
static const u32 factory_pll5_word = 0x80100d11u;
static const u32 factory_stmg0_word = 0xa7cec942u;
static const u32 factory_stmg1_word = 0x00570008u;
static const u32 factory_drive_word = 0x00000fffu;
static const u32 tcon_clk_1x = 0x80000000u;
static const u32 video_pll_270 = 0x81002c03u;
static const u32 tcon_vtiming = (1066u << 16) | 33u;

#define MMC 0x01c0f000u
#define PIO 0x01c20800u
#define PIO_PB_CFG (PIO + 0x24u)
#define PIO_PF_CFG (PIO + 0xb4u)
#define PIO_PF_PULL (PIO + 0xd0u)
#define CCM 0x01c20000u
#define CCM_GATE (CCM + 0x60u)
#define CCM_RESET (CCM + 0x2c0u)
#define CCM_SD0 (CCM + 0x88u)
#define CCM_CPU (CCM + 0x00u)
#define CCM_PERIPH (CCM + 0x28u)
#define CCM_CPU_CFG (CCM + 0x50u)
#define CCM_AHB (CCM + 0x54u)
#define CCM_15C (CCM + 0x15cu)
#define DMA20 0x01c02020u
#define DRAMC 0x01c01000u
#define SDRAM 0x80000000u
#define TMR 0x01c20c00u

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
#define ST_PASS 1u
#define ST_FAIL 2u

#define FACTORY_CLK 168u
#define FACTORY_CAS 4u
#define FACTORY_PLL5 0x80100d11u
#define FACTORY_STMG0 0xa7cec942u
#define FACTORY_STMG1 0x00570008u
#define FACTORY_DRIVE 0x00000fffu

static u8 rec[512];
static u8 rx[512];
static u32 rca_save;
static u32 sd_errors;
static u32 allow_lba;
static u32 allow_n;
static u32 pc_cfg;
static u32 lcd_on;

static u32 rd(u32 a) { return *(volatile u32 *)a; }
static void wr(u32 a, u32 v) { *(volatile u32 *)a = v; }
static u8 rd8(u32 a) { return *(volatile u8 *)a; }
static void wr8(u32 a, u8 v) { *(volatile u8 *)a = v; }
static void spin(u32 n) { volatile u32 i = n; while (i) i--; }
static void hang(void) { for (;;) __asm__ volatile("b ."); }

static u32 crc32(const u8 *p, u32 n)
{
	u32 crc = 0xffffffffu, i, b, k;
	for (i = 0; i < n; i++) {
		crc ^= p[i];
		for (b = 0; b < 8; b++) {
			k = crc & 1u;
			crc >>= 1;
			if (k)
				crc ^= 0xedb88320u;
		}
	}
	return crc ^ 0xffffffffu;
}

static void put_u32(u32 off, u32 v)
{
	rec[off] = (u8)v;
	rec[off + 1] = (u8)(v >> 8);
	rec[off + 2] = (u8)(v >> 16);
	rec[off + 3] = (u8)(v >> 24);
}

static int banned(u32 lba)
{
	if (lba >= 1600u && lba <= 1694u)
		return 1;
	if (lba >= 1695u && lba <= 1699u)
		return 1;
	if (lba >= 1720u && lba <= 1780u)
		return 1;
	if (lba == 1799u)
		return 1;
	if (lba >= 1700u && lba <= 1710u)
		return 1;
	if (lba >= 1800u && lba <= 1810u)
		return 1;
	if (lba >= 1811u && lba <= 1899u)
		return 1;
	if (lba >= 1900u && lba <= 1954u)
		return (lba < STAGE_LO || lba > WB_HI);
	if (lba >= 1955u && lba <= 1994u)
		return 1;
	if (lba >= 1995u && lba <= 1999u)
		return 1;
	if (lba >= 2000u)
		return 1;
	return 0;
}

static int dump_window(u32 lba)
{
	if (lba >= 16819666u && lba < 16820640u)
		return 1;
	if (lba >= 16820640u && lba < 16837024u)
		return 1;
	return 0;
}

static int lba_ok(u32 lba)
{
	if (lba < allow_lba || lba >= allow_lba + allow_n)
		return 0;
	if (dump_window(lba))
		return 1;
	if (banned(lba))
		return 0;
	if (lba >= MARK_LO && lba <= MARK_HI)
		return 1;
	if (lba >= VIEW_LO && lba <= VIEW_HI)
		return 1;
	if (lba >= WB_LO && lba <= WB_HI)
		return 1;
	if (lba >= 1781u && lba <= 1785u)
		return 1;
	if (lba >= STAGE_LO && lba <= STAGE_HI)
		return 1;
	return 0;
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
	for (i = 0; i < 6; i++) {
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
	if (idx == 17u || idx == 24u) {
		if (!lba_ok(arg))
			hang();
	}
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

static int same(void)
{
	u32 i;
	for (i = 0; i < 512u; i++) {
		if (rec[i] != rx[i])
			return 0;
	}
	return 1;
}

static int write_lba(u32 lba, int verify)
{
	u32 resp = 0, i;
	/* Earlier results stay on the card. The radio only writes this boot's log. */
	if (lba < WB_LO || lba > WB_HI)
		return -1;
	if (wait_dat0() || cmd13_tran())
		return -1;
	if (send(24, lba, CMD_RESP | CMD_CRC, &resp, (const u32 *)rec, 0) || (resp & R1_ERR))
		return -2;
	if (wait_dat0() || cmd13_tran())
		return -3;
	if (!verify)
		return 0;
	for (i = 0; i < 512u; i++)
		rx[i] = 0;
	if (send(17, lba, CMD_RESP | CMD_CRC, &resp, 0, (u32 *)rx) || (resp & R1_ERR))
		return -4;
	return same() ? 0 : -5;
}

static int read_lba_to(u32 lba, u32 *dest)
{
	u32 resp = 0;
	if (wait_dat0() || cmd13_tran())
		return -1;
	allow_lba = lba;
	allow_n = 1u;
	if (send(17, lba, CMD_RESP | CMD_CRC, &resp, 0, dest) || (resp & R1_ERR))
		return -2;
	return 0;
}

static int write_sector(u32 lba, const u8 *src)
{
	u32 i;
	if (!((lba >= WB_LO && lba <= WB_HI) || lba == MARK_HI))
		return -1;
	for (i = 0; i < 512u; i++)
		rec[i] = src[i];
	allow_lba = lba;
	allow_n = 1u;
	return write_lba(lba, 1);
}

static int read_sector(u32 lba, u8 *dst)
{
	u32 buf[128];
	u32 i;
	if (lba < 1781u || lba > 1785u)
		return -1;
	if (read_lba_to(lba, buf))
		return -2;
	for (i = 0; i < 128u; i++) {
		dst[i * 4u] = (u8)buf[i];
		dst[i * 4u + 1u] = (u8)(buf[i] >> 8);
		dst[i * 4u + 2u] = (u8)(buf[i] >> 16);
		dst[i * 4u + 3u] = (u8)(buf[i] >> 24);
	}
	return 0;
}

struct boot_api {
	u32 magic;
	void (*mark_fn)(u32, u32, u32, u32, u32, u32, u32, const char *);
	int (*write_sector_fn)(u32, const u8 *);
	u32 (*crc32_fn)(const u8 *, u32);
	u32 entry;
	int (*read_sector_fn)(u32, u8 *);
};

static void fill(u32 stage, u32 st, u32 a, u32 b, u32 c, u32 d, const char *note)
{
	u32 i;
	for (i = 0; i < 512u; i++)
		rec[i] = 0;
	rec[0] = 'S'; rec[1] = 'I'; rec[2] = 'V'; rec[3] = 'D';
	rec[4] = 'I'; rec[5] = 'A'; rec[6] = 'G'; rec[7] = '1';
	for (i = 0; i < 16u && BUILD_ID[i]; i++)
		rec[8 + i] = (u8)BUILD_ID[i];
	put_u32(24, 10u);
	put_u32(28, allow_lba);
	put_u32(32, stage);
	put_u32(36, st);
	put_u32(40, a);
	put_u32(44, b);
	put_u32(48, c);
	put_u32(52, d);
	for (i = 0; note[i] && i < 80u; i++)
		rec[80 + i] = (u8)note[i];
	put_u32(76, crc32(rec, 76));
}

static void mark(u32 lba, u32 stage, u32 st, u32 a, u32 b, u32 c, u32 d, const char *note)
{
	/* Earlier images own 1869-1891. Skipping them is not a card error. */
	if (lba < MARK_LO || lba > MARK_HI)
		return;
	allow_lba = lba;
	allow_n = 1u;
	fill(stage, st, a, b, c, d, note);
	if (write_lba(lba, 1))
		sd_errors++;
}

struct dram_para {
	u32 size, clk, access_mode, cs_num, ddr8_remap, sdr_ddr;
	u32 bwidth, col_width, row_width, bank_size, cas;
};

static u32 sctlr_before, sctlr_written, sctlr_after, sctlr_polls;
static u32 pipe_dly[8];
static u32 pipe_poll[8];
static u8 pipe_ok[8];
static u32 con_bad;
static u32 con_typed;
static u32 con_clocks;
static u32 con_sd_ok;
static u32 con_timer_delta;
static u32 con_timer_pass;

static void note_pipe(u32 i, u32 dly, u32 polls, u32 ok)
{
	if (i < 8u) {
		pipe_dly[i] = dly;
		pipe_poll[i] = polls;
		pipe_ok[i] = (u8)ok;
	}
}

/* Factory boot0 0x2840 and U-Boot dram_initial: set SCTLR bit 0, then wait. */
static int dram_initial(void)
{
	u32 n = 0x00ffffffu;
	sctlr_polls = 0;
	sctlr_before = rd(DRAMC + 0x0cu);
	sctlr_written = sctlr_before | 1u;
	wr(DRAMC + 0x0cu, sctlr_written);
	while (n--) {
		sctlr_polls++;
		sctlr_after = rd(DRAMC + 0x0cu);
		if ((sctlr_after & 1u) == 0)
			return 1;
	}
	sctlr_after = rd(DRAMC + 0x0cu);
	return 0;
}

static void put_ext(u32 sctlr, u32 sconr, u32 stmg0, u32 stmg1, u32 pll,
	u32 gate, u32 reset, u32 ddlr_b, u32 ddlr_a, u32 bit, u32 polls,
	u32 sctlr_wr, u32 ddlr_wr)
{
	put_u32(128, sctlr);
	put_u32(132, sconr);
	put_u32(136, stmg0);
	put_u32(140, stmg1);
	put_u32(144, pll);
	put_u32(148, FACTORY_CLK);
	put_u32(152, gate);
	put_u32(156, reset);
	put_u32(160, ddlr_b);
	put_u32(164, ddlr_a);
	put_u32(168, bit);
	put_u32(172, polls);
	put_u32(176, *(volatile const u32 *)&scan_bound);
	put_u32(180, sctlr_wr);
	put_u32(184, ddlr_wr);
	put_u32(188, crc32(rec + 128, 60));
}

static void mark_ext(u32 lba, u32 stage, u32 st, u32 a, u32 b, u32 c, u32 d,
	const char *note, u32 sctlr, u32 sconr, u32 stmg0, u32 stmg1, u32 pll,
	u32 gate, u32 reset, u32 ddlr_b, u32 ddlr_a, u32 bit, u32 polls,
	u32 sctlr_wr, u32 ddlr_wr)
{
	if (lba < MARK_LO || lba > MARK_HI)
		return;
	allow_lba = lba;
	allow_n = 1u;
	fill(stage, st, a, b, c, d, note);
	put_ext(sctlr, sconr, stmg0, stmg1, pll, gate, reset, ddlr_b, ddlr_a,
		bit, polls, sctlr_wr, ddlr_wr);
	if (write_lba(lba, 1))
		sd_errors++;
}

static int dram_para_setup(struct dram_para *para)
{
	u32 val = para->ddr8_remap | (1u << 1) |
		((para->bank_size >> 2) << 3) |
		((para->cs_num >> 1) << 4) |
		((para->row_width - 1u) << 5) |
		((para->col_width - 1u) << 9) |
		((para->sdr_ddr ? (para->bwidth >> 4) : (para->bwidth >> 5)) << 13) |
		(para->access_mode << 15) | (para->sdr_ddr << 16);
	wr(DRAMC + 0x00u, val);
	wr(DRAMC + 0x0cu, rd(DRAMC + 0x0cu) | (1u << 19));
	return dram_initial();
}


static u32 factory_pll5(u32 clk)
{
	u32 nfield = (clk * 2u) / 24u - 1u;
	u32 val = 0x80000000u | (1u << 20) | (nfield << 8);
	if (clk > 96u)
		val |= 17u;
	return val;
}

static void mark_now(u32 lba, u32 stage, u32 st, u32 a, u32 b, u32 c, u32 d,
	const char *note, u32 ddlr_b, u32 ddlr_a, u32 bit, u32 polls,
	u32 sctlr_wr, u32 ddlr_wr)
{
	mark_ext(lba, stage, st, a, b, c, d, note,
		rd(DRAMC + 0x0cu), rd(DRAMC + 0x00u), rd(DRAMC + 0x04u),
		rd(DRAMC + 0x08u), rd(CCM + 0x20u), rd(CCM_GATE), rd(CCM_RESET),
		ddlr_b, ddlr_a, bit, polls, sctlr_wr, ddlr_wr);
}

static u32 bits(u32 v, u32 shift, u32 width)
{
	return (v >> shift) & ((1u << width) - 1u);
}

static u32 udiv(u32 n, u32 d)
{
	u32 q = 0, r = 0, i;
	if (d == 0u)
		return 0;
	for (i = 0; i < 32u; i++) {
		r = (r << 1) | (n >> 31);
		n <<= 1;
		q <<= 1;
		if (r >= d) {
			r -= d;
			q |= 1u;
		}
	}
	return q;
}

static u32 pll_cpu_hz(u32 reg)
{
	u32 n = bits(reg, 8, 5) + 1u;
	u32 k = bits(reg, 4, 2) + 1u;
	u32 m = bits(reg, 0, 2) + 1u;
	u32 p = bits(reg, 16, 2) + 1u;
	return udiv(udiv(24000000u, m), p) * n * k;
}

static u32 pll_periph_hz(u32 reg)
{
	return 24000000u * (bits(reg, 8, 5) + 1u) * (bits(reg, 4, 2) + 1u);
}

static u32 cpu_hz_of(u32 cfg, u32 pll)
{
	u32 src = bits(cfg, 16, 2);
	if (src == 0u)
		return 32768u;
	if (src == 1u)
		return 24000000u;
	return pll_cpu_hz(pll);
}

static u32 ahb_hz_of(u32 reg, u32 cpu, u32 periph)
{
	u32 src = bits(reg, 12, 2);
	u32 div = 1u << bits(reg, 4, 2);
	u32 parent = 32768u;
	u32 pre = 1u;
	if (src == 1u)
		parent = 24000000u;
	else if (src == 2u)
		parent = cpu;
	else if (src == 3u) {
		parent = periph;
		pre = bits(reg, 6, 2) + 1u;
	}
	return udiv(udiv(parent, pre), div);
}

static u32 apb_hz_of(u32 reg, u32 ahb)
{
	u32 v = bits(reg, 8, 2);
	u32 d = 2u;
	if (v == 2u)
		d = 4u;
	else if (v == 3u)
		d = 8u;
	return udiv(ahb, d);
}

static void mark_clk(u32 lba, u32 stage, u32 st, const char *note)
{
	u32 pll;
	/* A blocked log sector must not stop the boot. DRM07 hung here and never lit the lamp. */
	if (lba < MARK_LO || lba > MARK_HI)
		return;
	pll = rd(CCM_CPU);
	u32 cfg = rd(CCM_CPU_CFG);
	u32 per = rd(CCM_PERIPH);
	u32 bus = rd(CCM_AHB);
	u32 cpu = cpu_hz_of(cfg, pll);
	u32 peri = pll_periph_hz(per);
	u32 ahb = ahb_hz_of(bus, cpu, peri);
	u32 apb = apb_hz_of(bus, ahb);
	allow_lba = lba;
	allow_n = 1u;
	fill(stage, st, cpu, ahb, apb, peri, note);
	put_u32(128, pll);
	put_u32(132, cfg);
	put_u32(136, per);
	put_u32(140, bus);
	put_u32(144, rd(CCM_GATE));
	put_u32(148, rd(CCM_RESET));
	put_u32(152, rd(CCM_SD0));
	put_u32(156, rd(CCM_15C));
	put_u32(160, rd(DMA20));
	put_u32(164, cpu);
	put_u32(168, ahb);
	put_u32(172, apb);
	put_u32(176, peri);
	put_u32(180, (pll >> 28) & 1u);
	put_u32(184, (per >> 28) & 1u);
	put_u32(188, crc32(rec + 128, 60));
	write_lba(lba, 1);
}

static void delay_n(u32 n)
{
	volatile u32 i = 0;
	while (i < n)
		i++;
}

static int wait_lock(u32 reg)
{
	u32 n = 0x00ffffffu;
	while (n--) {
		if (rd(reg) & 0x10000000u)
			return 1;
	}
	return 0;
}

static int clock_215c(void)
{
	wr(CCM_CPU, *(volatile const u32 *)&clk_cpu_word);
	if (!wait_lock(CCM_CPU))
		return 1;
	wr(CCM_CPU_CFG, *(volatile const u32 *)&clk_cpu_mux);
	delay_n(10);
	wr(CCM_RESET, rd(CCM_RESET) | 0x40u);
	delay_n(100);
	wr(CCM_GATE, rd(CCM_GATE) | 6u);
	wr(DMA20, 7u);
	wr(CCM_15C, *(volatile const u32 *)&clk_15c_word);
	wr(CCM_PERIPH, *(volatile const u32 *)&clk_periph_word);
	if (!wait_lock(CCM_PERIPH))
		return 2;
	wr(CCM_AHB, *(volatile const u32 *)&clk_ahb_word);
	return 0;
}

static int scan_once(u32 *polls)
{
	u32 before, n, used = 0;
	before = rd(DRAMC + 0x24u);
	wr(DRAMC + 0x24u, before | 1u);
	n = *(volatile const u32 *)&scan_bound;
	while (n--) {
		used++;
		if ((rd(DRAMC + 0x24u) & 1u) == 0) {
			*polls = used;
			return 1;
		}
	}
	*polls = used;
	return 0;
}

static void set_pipe(u32 pipe)
{
	u32 ctl = rd(DRAMC + 0x0cu);
	ctl &= ~(7u << 6);
	ctl |= pipe << 6;
	wr(DRAMC + 0x0cu, ctl);
}

static u32 delay_ones(u32 bwidth)
{
	u32 dsize = (bwidth == 16u) ? 4u : 2u;
	u32 num = 0, i, j, dflag;
	for (i = 0; i < dsize; i++) {
		dflag = rd(DRAMC + 0x30u + (i * 4u));
		for (j = 0; j < 32u; j++) {
			if (dflag & 1u)
				num++;
			dflag >>= 1;
		}
	}
	return num;
}

static int read_pipe(struct dram_para *para)
{
	u32 best = 0, val = 0, i, score, dly, polls;
	if (para->sdr_ddr != 0u) {
		for (i = 0; i < 8u; i++) {
			if (rd(DRAMC + 0x24u) & 1u)
				return 0;
			set_pipe(i);
			if (!scan_once(&polls))
				return 0;
			score = 0;
			dly = (rd(DRAMC + 0x24u) >> 4) & 3u;
			if (dly == 0u)
				score = delay_ones(para->bwidth);
			if (val < score) {
				val = score;
				best = i;
			}
		}
		if (rd(DRAMC + 0x24u) & 1u)
			return 0;
		set_pipe(best);
		return scan_once(&polls);
	}
	{
		u32 scon = rd(DRAMC + 0x00u);
		scon &= ~((1u << 16) | (3u << 13));
		wr(DRAMC + 0x00u, scon);
	}
	for (i = 0; i < 8u; i++) {
		u32 k;
		set_pipe(i);
		for (k = 0; k < 32u; k++)
			*(volatile u32 *)(SDRAM + (k * 4u)) = k;
		for (k = 0; k < 32u; k++) {
			if (*(volatile u32 *)(SDRAM + (k * 4u)) != k)
				break;
		}
		if (k == 32u) {
			set_pipe(i);
			return 1;
		}
	}
	return 0;
}

static int measure_size(struct dram_para *para)
{
	u32 col = 10, row = 13, count = 0, i, addr1, addr2;
	para->col_width = col;
	para->row_width = row;
	if (!dram_para_setup(para))
		return 0;
	for (i = 0; i < 32u; i++) {
		*(volatile u8 *)(SDRAM + 0x200u + i) = 0x11u;
		*(volatile u8 *)(SDRAM + 0x600u + i) = 0x22u;
	}
	for (i = 0; i < 32u; i++) {
		if (*(volatile u8 *)(SDRAM + 0x200u + i) == 0x22u)
			count++;
	}
	col = (count == 32u) ? 9u : 10u;
	count = 0;
	para->col_width = col;
	if (!dram_para_setup(para))
		return 0;
	if (col == 10u) {
		addr1 = SDRAM + 0x400000u;
		addr2 = SDRAM + 0xc00000u;
	} else {
		addr1 = SDRAM + 0x200000u;
		addr2 = SDRAM + 0x600000u;
	}
	for (i = 0; i < 32u; i++) {
		*(volatile u8 *)(addr1 + i) = 0x33u;
		*(volatile u8 *)(addr2 + i) = 0x44u;
	}
	for (i = 0; i < 32u; i++) {
		if (*(volatile u8 *)(addr1 + i) == 0x44u)
			count++;
	}
	row = (count == 32u) ? 12u : 13u;
	para->col_width = col;
	para->row_width = row;
	para->size = (row != 13u) ? 16u : (col == 10u ? 64u : 32u);
	{
		u32 r = (rd(DRAMC + 0x00u) & 0x1e0u) >> 5;
		u32 refresh = 0;
		if (r == 0xcu)
			refresh = (para->clk * 499u) >> 6;
		else if (r == 0xbu)
			refresh = (para->clk * 499u) >> 5;
		wr(DRAMC + 0x10u, refresh);
	}
	para->access_mode = 0;
	return dram_para_setup(para);
}

static u32 simple_check(void)
{
	volatile u32 *p = (volatile u32 *)SDRAM;
	u32 i, bad = 0;
	for (i = 0; i < 0x40u; i++)
		p[i] = i;
	for (i = 0; i < 0x40u; i++) {
		if (p[i] != i)
			bad++;
	}
	for (i = 0; i < 0x10000u; i += 0x40u)
		p[i] = i;
	for (i = 0; i < 0x10000u; i += 0x40u) {
		if (p[i] != i)
			bad++;
	}
	return bad;
}

static void timer_test(void)
{
	u32 first, second, delta, tmr;
	tmr = *(volatile const u32 *)&timer_base;
	wr(tmr + 0x10u, 0);
	wr(tmr + 0x14u, 0xffffffffu);
	wr(tmr + 0x10u, (1u << 2) | (1u << 1));
	wr(tmr + 0x10u, (1u << 2) | 1u);
	first = rd(tmr + 0x18u);
	spin(200000u);
	second = rd(tmr + 0x18u);
	wr(tmr + 0x10u, 0);
	delta = (first >= second) ? (first - second) : 0xffffffffu;
	con_timer_delta = delta;
	con_timer_pass = (first != second) ? 1u : 0u;
	mark(1887u, 50u, (first != second) ? ST_PASS : ST_FAIL, first, second,
		delta, rd(tmr + 0x10u), "timer after clocks");
}

static int dram_marked(struct dram_para *para)
{
	u32 cfg, pll, before, after, polls, i, seen = 0, clears = 0;
	cfg = rd(PIO_PB_CFG);
	cfg &= ~(0xfu << 12);
	cfg |= 7u << 12;
	wr(PIO_PB_CFG, cfg);
	spin(200000u);
	wr(PIO + 0x2c0u, *(volatile const u32 *)&factory_drive_word);
	pll = factory_pll5(para->clk);
	if (pll != *(volatile const u32 *)&factory_pll5_word || (para->cas & 0xf8u) != 0) {
		mark(1872u, 15u, ST_FAIL, 0, 0, 0, 0, "sctlr not issued");
		mark_now(1873u, 12u, ST_FAIL, pll, *(volatile const u32 *)&factory_pll5_word, para->cas, 0,
			"pll formula", 0, 0, 0, 0, 0, 0);
		mark(1883u, 33u, ST_FAIL, 0, 0, 0xffffffffu, 0, "scan not started");
		mark(1884u, 40u, ST_FAIL, 0, 0, 0, 0, "readpipe not entered");
		mark(1885u, 41u, ST_FAIL, 0, 0, 0, 0, "size not entered");
		mark(1886u, 42u, ST_FAIL, 0, 0, 0, 0, "check not entered");
		return 0;
	}
	wr(CCM + 0x20u, pll);
	spin(200000u);
	wr(CCM_GATE, rd(CCM_GATE) | (1u << 14));
	wr(CCM_RESET, rd(CCM_RESET) & ~(1u << 14));
	spin(50000u);
	wr(CCM_RESET, rd(CCM_RESET) | (1u << 14));
	wr(PIO + 0x2c4u, rd(PIO + 0x2c4u) | (1u << 16));
	wr(DRAMC + 0x04u, *(volatile const u32 *)&factory_stmg0_word);
	wr(DRAMC + 0x08u, *(volatile const u32 *)&factory_stmg1_word);
	if (!dram_para_setup(para)) {
		mark(1872u, 15u, ST_FAIL, sctlr_before, sctlr_written, sctlr_after,
			sctlr_polls, "sctlr bit0 stuck");
		mark_now(1873u, 16u, ST_FAIL, rd(DRAMC + 0x00u), rd(DRAMC + 0x0cu),
			0, 0, "para setup timeout", rd(DRAMC + 0x24u), 0, 0, 0, 0, 0);
		mark(1883u, 33u, ST_FAIL, 0, 0, 0xffffffffu, 0, "scan not started");
		mark(1884u, 40u, ST_FAIL, 0, 0, 0, 0, "readpipe not entered");
		mark(1885u, 41u, ST_FAIL, 0, 0, 0, 0, "size not entered");
		mark(1886u, 42u, ST_FAIL, 0, 0, 0, 0, "check not entered");
		return 0;
	}
	mark(1872u, 15u, ST_PASS, sctlr_before, sctlr_written, sctlr_after,
		sctlr_polls, "sctlr bit0 cleared");
	before = rd(DRAMC + 0x24u);
	mark_now(1873u, 16u, (before & 1u) ? ST_FAIL : ST_PASS,
		rd(DRAMC + 0x00u), rd(DRAMC + 0x0cu), before, rd(DRAMC + 0x0cu) & 1u,
		(before & 1u) ? "controller busy" : "controller idle",
		before, 0, before & 1u, 0, 0, 0);
	if (before & 1u) {
		mark_now(1883u, 33u, ST_FAIL, 0, 1, 0xffffffffu, 0,
			"not idle, scan not started", before, 0, 2, 0, 0, 0);
		mark(1884u, 40u, ST_FAIL, 0, 0, 0, 0, "readpipe not entered");
		mark(1885u, 41u, ST_FAIL, 0, 0, 0, 0, "size not entered");
		mark(1886u, 42u, ST_FAIL, 0, 0, 0, 0, "check not entered");
		return 0;
	}
	set_pipe(0);
	before = rd(DRAMC + 0x24u);
	mark_now(1874u, 31u, ST_PASS, 0, before, rd(DRAMC + 0x0cu), before | 1u,
		"before trigger", before, 0, 0, 0, rd(DRAMC + 0x0cu), before | 1u);
	if (!scan_once(&polls)) {
		after = rd(DRAMC + 0x24u);
		mark_now(1875u, 32u, ST_FAIL, 0, after, 2, polls, "bit0 stuck",
			before, after, 2, polls, rd(DRAMC + 0x0cu), before | 1u);
		note_pipe(0, after, polls, 2u);
		mark_now(1883u, 33u, ST_FAIL, 0, 1, 0xffffffffu, polls,
			"first scan stuck", after, 0, 2, polls, 0, 0);
		mark(1884u, 40u, ST_FAIL, 0, 0, 0, 0, "readpipe not entered");
		mark(1885u, 41u, ST_FAIL, 0, 0, 0, 0, "size not entered");
		mark(1886u, 42u, ST_FAIL, 0, 0, 0, 0, "check not entered");
		return 0;
	}
	after = rd(DRAMC + 0x24u);
	clears = 1;
	if (after & 0x30u)
		seen++;
	mark_now(1875u, 32u, ST_PASS, 0, after, 1, polls, "bit0 clear",
		before, after, 1, polls, rd(DRAMC + 0x0cu), before | 1u);
	note_pipe(0, after, polls, 1u);
	for (i = 1; i < 8u; i++) {
		if (rd(DRAMC + 0x24u) & 1u) {
			mark_now(1875u + i, 32u, ST_FAIL, i, rd(DRAMC + 0x24u), 2, 0,
				"not idle", rd(DRAMC + 0x24u), 0, 2, 0, 0, 0);
			note_pipe(i, rd(DRAMC + 0x24u), 0, 2u);
			mark_now(1883u, 33u, ST_FAIL, clears, 1, 0xffffffffu, 0,
				"later scan not idle", rd(DRAMC + 0x24u), 0, 2, 0, 0, 0);
			mark(1884u, 40u, ST_FAIL, i, 0, 0, 0, "readpipe not entered");
			mark(1885u, 41u, ST_FAIL, 0, 0, 0, 0, "size not entered");
			mark(1886u, 42u, ST_FAIL, 0, 0, 0, 0, "check not entered");
			return 0;
		}
		set_pipe(i);
		before = rd(DRAMC + 0x24u);
		if (!scan_once(&polls)) {
			after = rd(DRAMC + 0x24u);
			mark_now(1875u + i, 32u, ST_FAIL, i, after, 2, polls, "bit0 stuck",
				before, after, 2, polls, rd(DRAMC + 0x0cu), before | 1u);
			note_pipe(i, after, polls, 2u);
			mark_now(1883u, 33u, ST_FAIL, clears, 1, 0xffffffffu, polls,
				"later scan stuck", after, 0, 2, polls, 0, 0);
			mark(1884u, 40u, ST_FAIL, i, 0, 0, 0, "readpipe not entered");
			mark(1885u, 41u, ST_FAIL, 0, 0, 0, 0, "size not entered");
			mark(1886u, 42u, ST_FAIL, 0, 0, 0, 0, "check not entered");
			return 0;
		}
		after = rd(DRAMC + 0x24u);
		clears++;
		if (after & 0x30u)
			seen++;
		mark_now(1875u + i, 32u, ST_PASS, i, after, 1, polls, "bit0 clear",
			before, after, 1, polls, rd(DRAMC + 0x0cu), before | 1u);
		note_pipe(i, after, polls, 1u);
	}
	para->sdr_ddr = (seen == 8u) ? 0u : 1u;
	con_typed = 1u;
	mark_now(1883u, 33u, ST_PASS, clears, 0, seen, para->sdr_ddr,
		(para->sdr_ddr == 0u) ? "type sdr" : "type ddr",
		rd(DRAMC + 0x24u), 0, 0, 0, 0, 0);
	wr(PIO + 0x2c4u, (rd(PIO + 0x2c4u) & ~(1u << 16)) |
		((para->sdr_ddr ? 1u : 0u) << 16));
	if (!read_pipe(para)) {
		mark_now(1884u, 40u, ST_FAIL, para->sdr_ddr, rd(DRAMC + 0x0cu),
			rd(DRAMC + 0x24u), 0, "readpipe stopped",
			rd(DRAMC + 0x24u), 0, 2, 0, 0, 0);
		mark(1885u, 41u, ST_FAIL, 0, 0, 0, 0, "size not entered");
		mark(1886u, 42u, ST_FAIL, 0, 0, 0, 0, "check not entered");
		return 0;
	}
	mark_now(1884u, 40u, ST_PASS, para->sdr_ddr, rd(DRAMC + 0x0cu),
		rd(DRAMC + 0x24u), 0, "readpipe done",
		rd(DRAMC + 0x24u), 0, 1, 0, 0, 0);
	if (!measure_size(para)) {
		mark(1885u, 41u, ST_FAIL, para->col_width, para->row_width,
			para->size, 0, "size stopped");
		mark(1886u, 42u, ST_FAIL, 0, 0, 0, 0, "check not entered");
		return 0;
	}
	mark(1885u, 41u, ST_PASS, para->size, para->col_width, para->row_width,
		para->sdr_ddr, "size result");
	{
		u32 bad = simple_check();
		con_bad = bad;
		mark(1886u, 42u, bad ? ST_FAIL : ST_PASS, bad, para->size, 0, 0,
			bad ? "memory mismatch" : "memory matched");
		return (bad == 0u && para->size == 64u) ? 1 : 0;
	}
}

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
#define READ_OPCODE 0x03u
#define JEDEC_OPCODE 0x9fu
#define JEDEC_EXPECT 0x0017701cu
#define TCON 0x01c0c000u
#define DEBE 0x01e60000u
#define PWM0 0x01c21000u

static int spi_on(void)
{
	u32 next, i, n;
	pc_cfg = rd(PIO_PC_CFG);
	next = pc_cfg;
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

static void spi_off(void)
{
	wr(SPI0 + SPI_GCR, 0);
	wr(CCM_GATE, rd(CCM_GATE) & ~(1u << 20));
	wr(CCM_RESET, rd(CCM_RESET) & ~(1u << 20));
	wr(PIO_PC_CFG, pc_cfg);
}

static int spi_bytes(u32 addr, u8 *dst, u32 len, u8 op, u32 skip)
{
	u32 n, i;
	wr(SPI0 + SPI_FCR, 0x80008000u);
	spin(50u);
	wr(SPI0 + SPI_MBC, skip + len);
	wr(SPI0 + SPI_MTC, skip);
	wr(SPI0 + SPI_BCC, skip);
	wr8(SPI0 + SPI_TXD, op);
	if (skip == 4u) {
		wr8(SPI0 + SPI_TXD, (u8)(addr >> 16));
		wr8(SPI0 + SPI_TXD, (u8)(addr >> 8));
		wr8(SPI0 + SPI_TXD, (u8)addr);
	}
	wr(SPI0 + SPI_TCR, rd(SPI0 + SPI_TCR) | 0x80000000u);
	n = TMO;
	while (((rd(SPI0 + SPI_STA) & 0x7fu) < skip + len) && n)
		n--;
	if (!n)
		return -2;
	for (i = 0; i < skip; i++)
		rd8(SPI0 + SPI_RXD);
	for (i = 0; i < len; i++)
		dst[i] = rd8(SPI0 + SPI_RXD);
	return 0;
}

static int spi_sector(u32 addr)
{
	u32 off = 0;
	while (off < 512u) {
		if (spi_bytes(addr + off, rec + off, 32u, READ_OPCODE, 4u))
			return -1;
		off += 32u;
	}
	return 0;
}

static u32 jedec(void)
{
	u8 b[3];
	if (spi_bytes(0, b, 3u, JEDEC_OPCODE, 1u))
		return 0;
	return b[0] | ((u32)b[1] << 8) | ((u32)b[2] << 16);
}

static int dump_span(u32 spi_addr, u32 lba, u32 nsec, u32 cursor, u32 pass)
{
	u32 i;
	for (i = 0; i < nsec; i++) {
		if (spi_sector(spi_addr)) {
			mark(cursor, 70u, 2u, pass, spi_addr, lba + i, 1u, "spi read timeout");
			return -1;
		}
		allow_lba = lba;
		allow_n = nsec;
		if (write_lba(lba + i, 0)) {
			mark(cursor, 70u, 2u, pass, spi_addr, lba + i, 2u, "sd write failed");
			return -2;
		}
		spi_addr += 512u;
		if ((i & 255u) == 255u)
			mark(cursor, 70u, 1u, pass, i + 1u, spi_addr, lba + i, "spi progress");
	}
	mark(cursor, 71u, 1u, pass, nsec, spi_addr, lba, "spi span stored");
	return 0;
}

static void spi_resume(void)
{
	u32 id;
	mark(1840u, 70u, 1u, 0, 0, 0, 0, "before spi");
	if (spi_on()) {
		mark(1841u, 70u, 2u, 0, 0, 0, 0, "spi reset timeout");
		spi_off();
		return;
	}
	id = jedec();
	mark(1841u, 70u, (id == JEDEC_EXPECT) ? 1u : 2u, id, JEDEC_EXPECT, 0, 0,
		"jedec 9f");
	if (id == JEDEC_EXPECT) {
		dump_span(0x00786400u, 16819666u, 974u, 1842u, 1u);
		dump_span(0, 16820640u, 16384u, 1844u, 2u);
	} else {
		mark(1842u, 71u, 2u, id, 0, 0, 0, "spi-a not started");
		mark(1844u, 71u, 2u, id, 0, 0, 0, "spi-b not started");
	}
	spi_off();
}

static void set_fn(u32 reg, u32 pin, u32 fn)
{
	u32 v = rd(reg);
	v &= ~(0xfu << (pin * 4u));
	v |= fn << (pin * 4u);
	wr(reg, v);
}

static u32 cur_fb = 0x81000000u;
static u32 live_fb = 0x81000000u;
#define FB cur_fb
#define FB_A 0x81000000u
#define FB_B 0x81200000u

static void tcon_arm(void)
{
	/* Module stays off until the timing is loaded. */
	wr(TCON + 0x00u, 0);
	/* Script sta_dly is 10. Interface field 0 is parallel RGB. */
	wr(TCON + 0x40u, 0x80000000u | (10u << 4));
	wr(TCON + 0x44u, (0xfu << 28) | 8u);
	wr(TCON + 0x48u, (799u << 16) | 479u);
	wr(TCON + 0x4cu, (1054u << 16) | 214u);
	wr(TCON + 0x50u, *(volatile const u32 *)&tcon_vtiming);
	wr(TCON + 0x54u, 0);
	wr(TCON + 0x58u, 0);
	wr(TCON + 0x88u, 1u << 28);
	/* 0 enables the RGB pins. 1 leaves them tri-stated. */
	wr(TCON + 0x8cu, 0);
}

static char line[96];
static u32 ln;
static u32 text_y;

static void lb_clear(void)
{
	ln = 0;
	line[0] = 0;
}

static void lb_ch(char c)
{
	if (ln < 90u)
		line[ln++] = c;
	line[ln] = 0;
}

static void lb_s(const char *s)
{
	while (*s)
		lb_ch(*s++);
}

static void lb_u(u32 v)
{
	char tmp[10];
	u32 i = 0;
	if (v == 0u) {
		lb_ch('0');
		return;
	}
	while (v && i < 10u) {
		tmp[i++] = (char)('0' + (v - udiv(v, 10u) * 10u));
		v = udiv(v, 10u);
	}
	while (i)
		lb_ch(tmp[--i]);
}

static void lb_hex(u32 v)
{
	static const char hex[] = "0123456789ABCDEF";
	u32 s;
	for (s = 28u; ; s -= 4u) {
		lb_ch(hex[(v >> s) & 15u]);
		if (s == 0u)
			break;
	}
}

static void putpx(u32 x, u32 y, u16 c);
static void draw_text(u32 x0, u32 y, const char *s, u16 fg);
static void fill_strip(int bars);
static void lcd_layer(void);
static void lamp_on(void);
static u32 cpu_id(void);
static u32 layer_up;

static void fill_rgb(u16 c)
{
	u32 pix = ((u32)c << 16) | c;
	volatile u32 *p = (volatile u32 *)FB;
	u32 i;
	for (i = 0; i < 192000u; i++)
		p[i] = pix;
}

static void box(u32 x0, u32 y0, u32 w, u32 h, u16 c)
{
	u32 y, x;
	for (y = 0; y < h; y++)
		for (x = 0; x < w; x++)
			putpx(x0 + x, y0 + y, c);
}

static void draw_big(u32 x0, u32 y0, char ch, u32 scale, u16 fg)
{
	const unsigned char *g;
	u32 r, c, sy, sx;
	unsigned chv = (unsigned char)ch;
	if (chv < 32u || chv > 126u)
		return;
	g = font8[chv - 32u];
	for (r = 0; r < 8u; r++) {
		unsigned char bits = g[r];
		for (c = 0; c < 8u; c++) {
			if (bits & 1u) {
				for (sy = 0; sy < scale; sy++)
					for (sx = 0; sx < scale; sx++)
						putpx(x0 + c * scale + sx, y0 + r * scale + sy, fg);
			}
			bits = (unsigned char)(bits >> 1);
		}
	}
}

static void draw_big_s(u32 x0, u32 y0, const char *s, u32 scale, u16 fg)
{
	u32 i, x = x0;
	u32 step = scale << 3;
	for (i = 0; s[i] && x < 780u; i++, x += step)
		draw_big(x, y0, s[i], scale, fg);
}

static void paint_white(void)
{
	fill_rgb(0xffffu);
	draw_big_s(8u, 40u, "WHITE", 8u, 0x0000u);
}

static void paint_bars(void)
{
	fill_strip(1);
	draw_big_s(8u, 200u, "2 BARS", 8u, 0xffffu);
}

static void paint_half(void)
{
	u32 y, x;
	for (y = 0; y < 240u; y++) {
		volatile u32 *row = (volatile u32 *)(FB + (y * 1600u));
		for (x = 0; x < 400u; x++)
			row[x] = 0xffffffffu;
	}
	for (y = 240u; y < 480u; y++) {
		volatile u32 *row = (volatile u32 *)(FB + (y * 1600u));
		for (x = 0; x < 400u; x++)
			row[x] = 0;
	}
	draw_big_s(8u, 40u, "3 HALF", 8u, 0x0000u);
}

static void paint_full(void)
{
	fill_rgb(0xffffu);
	draw_big_s(8u, 40u, "4 FULL", 8u, 0x0000u);
}

static void reload_layer(void)
{
	asm volatile("mcr p15, 0, %0, c7, c10, 4" :: "r"(0) : "memory");
	wr(DEBE + 0x870u, 1u);
}

static void wait_ticks(u32 ticks)
{
	u32 tmr, first, now;
	tmr = *(volatile const u32 *)&timer_base;
	wr(tmr + 0x10u, 0);
	wr(tmr + 0x14u, 0xffffffffu);
	wr(tmr + 0x10u, (1u << 2) | (1u << 1));
	wr(tmr + 0x10u, (1u << 2) | 1u);
	first = rd(tmr + 0x18u);
	do
		now = rd(tmr + 0x18u);
	while ((first - now) < ticks);
	wr(tmr + 0x10u, 0);
}

static const u32 three_sec = 72000000u;

static void debe_reload(void)
{
	wr(DEBE + 0x850u, FB << 3);
	wr(DEBE + 0x860u, FB >> 29);
	wr(DEBE + 0x800u, (1u << 8) | (1u << 1) | 1u);
	wr(DEBE + 0x870u, 1u);
}

static const u32 five_sec = 120000000u;

static u32 fb_crc(void)
{
	return crc32((const u8 *)cur_fb, 800u * 480u * 2u);
}

static void debe_kick(void)
{
	/* The blue flash happened when the engine was stopped and started. */
	wr(DEBE + 0x800u, 0);
	asm volatile("mcr p15, 0, %0, c7, c10, 4" :: "r"(0) : "memory");
	debe_reload();
}

static void reload_for(u32 ticks)
{
	u32 tmr, first, now;
	tmr = *(volatile const u32 *)&timer_base;
	wr(tmr + 0x10u, 0);
	wr(tmr + 0x14u, 0xffffffffu);
	wr(tmr + 0x10u, (1u << 2) | (1u << 1));
	wr(tmr + 0x10u, (1u << 2) | 1u);
	first = rd(tmr + 0x18u);
	do {
		wr(DEBE + 0x870u, 1u);
		now = rd(tmr + 0x18u);
	} while ((first - now) < ticks);
	wr(tmr + 0x10u, 0);
}

static void fill_split(void)
{
	u32 y, x;
	for (y = 0; y < 480u; y++) {
		volatile u32 *row = (volatile u32 *)(cur_fb + (y * 1600u));
		for (x = 0; x < 200u; x++)
			row[x] = 0;
		for (x = 200u; x < 400u; x++)
			row[x] = 0xffffffffu;
	}
}

static void dump_view(void)
{
	u32 sec, i, idx, col, row;
	u16 c;
	for (sec = 0; sec < 24u; sec++) {
		for (i = 0; i < 512u; i += 2u) {
			idx = sec * 256u + (i >> 1);
			c = 0;
			if (idx < 6000u) {
				row = udiv(idx, 100u);
				col = idx - row * 100u;
				c = ((volatile u16 *)cur_fb)[row * 8u * 800u + col * 8u];
			}
			rec[i] = (u8)c;
			rec[i + 1u] = (u8)(c >> 8);
		}
		allow_lba = VIEW_LO + sec;
		allow_n = 1u;
		if (write_lba(allow_lba, 1))
			sd_errors++;
	}
}

static void phase_mark(u32 n, const char *note)
{
	mark(MARK_LO + n - 1u, 91u, 1u, n, fb_crc(), *(volatile u32 *)cur_fb,
		rd(TCON + 0xfcu), note);
}

static void fill_half(u16 left, u16 right)
{
	u32 y, x, l, r;
	l = ((u32)left << 16) | left;
	r = ((u32)right << 16) | right;
	for (y = 0; y < 480u; y++) {
		volatile u32 *row = (volatile u32 *)(cur_fb + (y * 1600u));
		for (x = 0; x < 200u; x++)
			row[x] = l;
		for (x = 200u; x < 400u; x++)
			row[x] = r;
	}
}

static void fail_stage(u32 why, u32 b, u32 c, u32 d)
{
	mark(MARK_HI, 92u, 2u, why, b, c, d, "STAGE FAIL");
}

static void jump_stage(u32 pc_val)
{
	static const u32 spv = 0x800f0000u;
	u32 sp_val = *(volatile const u32 *)&spv;
	asm volatile("mov sp, %0\n\tbx %1" :: "r"(sp_val), "r"(pc_val) : "memory");
	hang();
}

static void load_stage(void)
{
	u32 hdr[128];
	u32 magic, len, expect, got, i, nsec, entry;
	u8 *dest;
	/* Same window as link-stage.ld. The address inside it comes from the pack. */
	static const u32 stage_origin = 0x80000000u;
	static const u32 stage_limit = 0x80008000u;
	volatile struct boot_api *api;
	if (read_lba_to(STAGE_LO, hdr)) {
		fail_stage(3u, 0, 0, 0);
		return;
	}
	magic = hdr[0];
	len = hdr[1];
	expect = hdr[2];
	entry = hdr[3];
	if (magic != 0x32534d44u || len == 0u || len > 32768u) {
		fail_stage(1u, magic, len, expect);
		return;
	}
	if (entry < *(volatile const u32 *)&stage_origin
		|| entry >= *(volatile const u32 *)&stage_limit) {
		fail_stage(5u, entry, len, expect);
		return;
	}
	dest = (u8 *)entry;
	nsec = (len + 511u) >> 9;
	for (i = 0; i < nsec; i++) {
		if (read_lba_to(STAGE_LO + 1u + i, (u32 *)(dest + (i * 512u)))) {
			fail_stage(3u, i, len, 0);
			return;
		}
	}
	got = crc32(dest, len);
	if (got != expect) {
		fail_stage(4u, got, expect, len);
		return;
	}
	api = (volatile struct boot_api *)0x5000;
	api->magic = 0x31495241u;
	api->mark_fn = mark;
	api->write_sector_fn = write_sector;
	api->crc32_fn = crc32;
	api->entry = entry;
	api->read_sector_fn = read_sector;
	allow_lba = 1934u;
	allow_n = 1u;
	fill(93u, 1u, len, expect, entry, 0, "LOADED");
	write_lba(1934u, 1);
	jump_stage(entry);
}

static void run_screens(void)
{
	/* Pictures run in DRAM. The lamp is already on. */
	load_stage();
}

static void putpx(u32 x, u32 y, u16 c)
{
	if (x < 800u && y < 480u)
		((volatile u16 *)FB)[y * 800u + x] = c;
}

static void draw_text(u32 x0, u32 y, const char *s, u16 fg)
{
	u32 i, r, c, x = x0;
	for (i = 0; s[i] && x < 792u; i++, x += 8u) {
		unsigned ch = (unsigned char)s[i];
		const unsigned char *g;
		if (ch < 32u || ch > 126u)
			continue;
		g = font8[ch - 32u];
		for (r = 0; r < 8u; r++) {
			unsigned char bits = g[r];
			for (c = 0; c < 8u; c++) {
				if (bits & 1u)
					putpx(x + c, y + r, fg);
				bits = (unsigned char)(bits >> 1);
			}
		}
	}
}

static void fill_strip(int bars)
{
	static const u16 col[5] = {
		0xf800u, 0x07e0u, 0x001fu, 0xffffu, 0x0000u
	};
	u32 i, band, y, x;
	volatile u32 *p = (volatile u32 *)FB;
	for (i = 0; i < 192000u; i++)
		p[i] = 0;
	if (!bars) {
		for (y = 0; y < 16u; y++) {
			volatile u32 *row = (volatile u32 *)(FB + (y * 1600u));
			for (x = 0; x < 400u; x++)
				row[x] = 0xf800f800u;
		}
		return;
	}
	for (band = 0; band < 5u; band++) {
		u32 pix = ((u32)col[band] << 16) | col[band];
		for (y = 0; y < 480u; y++) {
			volatile u32 *row = (volatile u32 *)(FB + ((y * 800u + band * 160u) * 2u));
			for (x = 0; x < 80u; x++)
				row[x] = pix;
		}
	}
}

static void say(const char *s)
{
	if (text_y < 448u)
		draw_text(8u, text_y, s, 0xffffu);
	text_y += 10u;
}

static void paint_banner(u32 gate)
{
	u32 y, x;
	const char *s = "CARD STATUS UNKNOWN";
	if (gate == 1u)
		s = "DO NOT REMOVE SD CARD OR POWER OFF";
	else if (gate == 2u)
		s = "SAFE TO POWER OFF AND REMOVE SD CARD";
	for (y = 456u; y < 480u; y++) {
		volatile u32 *row = (volatile u32 *)(FB + (y * 1600u));
		for (x = 0; x < 400u; x++)
			row[x] = 0;
	}
	draw_text(8u, 464u, s, 0xffffu);
}

static u32 cpu_id(void);

static void paint_log(struct dram_para *para, int dram_ok)
{
	u32 i;
	u32 pll = rd(CCM_CPU);
	u32 cfg = rd(CCM_CPU_CFG);
	u32 per = rd(CCM_PERIPH);
	u32 bus = rd(CCM_AHB);
	u32 cpu = cpu_hz_of(cfg, pll);
	u32 ahb = ahb_hz_of(bus, cpu, pll_periph_hz(per));
	u32 apb = apb_hz_of(bus, ahb);
	text_y = 22u;
	lb_clear();
	lb_s(BUILD_ID);
	say(line);
	lb_clear();
	lb_s("CPU id ");
	lb_hex(cpu_id());
	say(line);
	lb_clear();
	lb_s("CPU ");
	lb_u(udiv(cpu, 1000000u));
	lb_s(" MHz  AHB ");
	lb_u(udiv(ahb, 1000000u));
	lb_s("  APB ");
	lb_u(udiv(apb, 1000000u));
	say(line);
	lb_clear();
	lb_s("clock switch ");
	lb_s(con_clocks ? "FAIL" : "PASS");
	say(line);
	lb_clear();
	lb_s("SD rca ");
	lb_hex(rca_save);
	lb_s(con_sd_ok ? "  PASS" : "  FAIL");
	say(line);
	lb_clear();
	lb_s(lcd_on ? "video PLL locked" : "video PLL unlocked");
	say(line);
	lb_clear();
	lb_s("dram gate on");
	say(line);
	lb_clear();
	lb_s("picture hold");
	say(line);
	lb_clear();
	lb_s("pll 270  div 8  lines 533");
	say(line);
	lb_clear();
	lb_s("SCTLR ");
	lb_hex(sctlr_before);
	lb_s(" -> ");
	lb_hex(sctlr_written);
	lb_s(" -> ");
	lb_hex(sctlr_after);
	say(line);
	lb_clear();
	lb_s("SCTLR polls ");
	lb_u(sctlr_polls);
	lb_s(((sctlr_written & 1u) && (sctlr_after & 1u) == 0u) ? "  bit0 clear" : "  bit0 not clear");
	say(line);
	for (i = 0; i < 8u; i++) {
		lb_clear();
		lb_s("pipe ");
		lb_u(i);
		lb_s(" ");
		if (pipe_ok[i] == 0u)
			lb_s("not run");
		else {
			lb_hex(pipe_dly[i]);
			lb_s(" polls ");
			lb_u(pipe_poll[i]);
			lb_s(pipe_ok[i] == 1u ? "  clear" : "  stuck");
		}
		say(line);
	}
	lb_clear();
	lb_s(con_typed ? (para->sdr_ddr ? "type DDR" : "type SDR") : "type not reached");
	say(line);
	lb_clear();
	lb_s("RAM ");
	lb_u(para->size);
	lb_s(" MB  col ");
	lb_u(para->col_width);
	lb_s("  row ");
	lb_u(para->row_width);
	lb_s(dram_ok ? "  PASS" : "  FAIL");
	say(line);
	lb_clear();
	if (con_bad == 0xffffffffu)
		lb_s("memory check not run");
	else {
		lb_s("memory bad ");
		lb_u(con_bad);
		lb_s(con_bad ? "  FAIL" : "  PASS");
	}
	say(line);
	lb_clear();
	if (con_timer_pass) {
		lb_s("timer delta ");
		lb_hex(con_timer_delta);
		lb_s("  PASS");
	} else
		lb_s("timer not counted");
	say(line);
	lb_clear();
	lb_s("SPI not read this boot");
	say(line);
}

static void lamp_on(void);

static void lcd_prepare(void)
{
	u32 n, i, pll;
	lcd_on = 0;
	lamp_on();
	pll = *(volatile const u32 *)&video_pll_270;
	wr(CCM + 0x10u, pll);
	n = 0x00ffffffu;
	while (n-- && (rd(CCM + 0x10u) & (1u << 28)) == 0)
		;
	if ((rd(CCM + 0x10u) & (1u << 28)) == 0) {
		wr(CCM + 0x10u, 0);
		mark(1971u, 80u, 2u, rd(CCM + 0x10u), 0, 0, 0, "video pll unlocked");
		return;
	}
	wr(CCM + 0x64u, rd(CCM + 0x64u) | (1u << 4) | (1u << 12));
	wr(CCM + 0x2c4u, rd(CCM + 0x2c4u) | (1u << 4) | (1u << 12));
	wr(CCM + 0x104u, 0x80000000u);
	/* 1x video PLL. Divider 8 in the TCON then lands near 33.8 MHz. */
	wr(CCM + 0x118u, *(volatile const u32 *)&tcon_clk_1x);
	mark(1971u, 80u, 1u, rd(CCM + 0x10u), rd(CCM + 0x64u), rd(CCM + 0x104u),
		rd(CCM + 0x118u), "lcd clocks");
	/* Verified RGB565 pins only. PD0, PD12, PD20, PD21, and PE6 stay as they are. */
	for (i = 1; i <= 7u; i++)
		set_fn(PIO + 0x6cu, i, 2u);
	for (i = 0; i <= 3u; i++)
		set_fn(PIO + 0x70u, i, 2u);
	for (i = 5; i <= 7u; i++)
		set_fn(PIO + 0x70u, i, 2u);
	for (i = 0; i <= 3u; i++)
		set_fn(PIO + 0x74u, i, 2u);
	lamp_on();
	lcd_on = 1;
}

static void lamp_on(void)
{
	set_fn(PIO + 0x94u, 4u, 4u);
	wr(PWM0 + 0x04u, (199u << 16) | 190u);
	wr(PWM0 + 0x00u, (1u << 6) | (1u << 5) | (1u << 4));
}

static void lcd_layer(void)
{
	/* The commit that changed the blue and white glass. The engine
	 * is started once and this register is not cleared afterward. */
	wr(CCM + 0x100u, rd(CCM + 0x100u) | (1u << 26));
	tcon_arm();
	wr(DEBE + 0x808u, (479u << 16) | 799u);
	wr(DEBE + 0x810u, (479u << 16) | 799u);
	wr(DEBE + 0x820u, 0);
	wr(DEBE + 0x840u, 12800u);
	wr(DEBE + 0x850u, FB << 3);
	wr(DEBE + 0x860u, FB >> 29);
	wr(DEBE + 0x890u, 3u << 10);
	wr(DEBE + 0x8a0u, 5u << 8);
	wr(DEBE + 0x804u, 0);
	wr(DEBE + 0x800u, (1u << 8) | 1u);
	wr(DEBE + 0x870u, (1u << 1) | 1u);
	wr(DEBE + 0x800u, (1u << 8) | (1u << 1) | 1u);
	wr(DEBE + 0x870u, (1u << 1) | 1u);
	wr(TCON + 0x00u, 0x80000000u);
	lamp_on();
}

static void blank_log(void)
{
	u32 y, x;
	for (y = 16u; y < 456u; y++) {
		volatile u32 *row = (volatile u32 *)(FB + (y * 1600u));
		for (x = 0; x < 400u; x++)
			row[x] = 0;
	}
}

static u32 cpu_id(void)
{
	u32 id;
	asm volatile("mrc p15, 0, %0, c0, c0, 0" : "=r"(id));
	return id;
}

static u32 lcd_show(struct dram_para *para, int dram_ok)
{
	u32 pix, expect;
	if (!lcd_on) {
		mark(1973u, 82u, 2u, 0, 0, 0, 0, "lcd not started");
		return 0;
	}
	fill_strip(dram_ok);
	blank_log();
	paint_log(para, dram_ok);
	paint_banner(1u);
	expect = 0xf800f800u;
	pix = *(volatile u32 *)FB;
	/* ARM926 write buffer. The display engine must see the finished pixels. */
	asm volatile("mcr p15, 0, %0, c7, c10, 4" :: "r"(0) : "memory");
	lcd_layer();
	mark(1972u, 81u, (rd(CCM + 0x100u) & (1u << 26)) ? 1u : 2u,
		rd(CCM + 0x100u), rd(PIO + 0x6cu), rd(PIO + 0x70u), rd(PIO + 0x74u),
		"dram gate pins");
	mark(1973u, 82u, (rd(TCON + 0x00u) & 0x80000000u) ? 1u : 2u,
		rd(TCON + 0x00u), rd(TCON + 0x40u), rd(TCON + 0x44u), rd(TCON + 0x8cu),
		"tcon module");
	mark(1974u, 83u, (pix == expect) ? 1u : 2u, pix, rd(DEBE + 0x800u),
		rd(DEBE + 0x850u), rd(TCON + 0x88u),
		dram_ok ? "console up" : "console dram fail");
	mark(1975u, 84u, (rd(TCON + 0x50u) == tcon_vtiming) ? 1u : 2u,
		rd(TCON + 0x50u), rd(TCON + 0x4cu), rd(TCON + 0x48u), rd(TCON + 0x54u),
		"frame timing");
	return 1;
}

void diag_main(void)
{
	u32 rca = 0, clocks, bars = 0, i;
	int dram_ok = 0;
	struct dram_para para;
	sd_errors = 0;
	con_bad = 0xffffffffu;
	con_typed = 0;
	con_sd_ok = 0;
	con_clocks = 0;
	con_timer_pass = 0;
	con_timer_delta = 0;
	for (i = 0; i < 8u; i++)
		pipe_ok[i] = 0;
	para.size = 0;
	para.clk = FACTORY_CLK;
	para.access_mode = 1u;
	para.cs_num = 1u;
	para.ddr8_remap = 0;
	para.sdr_ddr = 1u;
	para.bwidth = 16u;
	para.col_width = 10u;
	para.row_width = 13u;
	para.bank_size = 4u;
	para.cas = FACTORY_CAS;
	pinmux_mmc0();
	if (mmc_clock(59u))
		hang();
	if (card_up(&rca))
		hang();
	rca_save = rca;
	if (mmc_div(3u))
		hang();
	mark_clk(1869u, 1u, ST_PASS, "before clocks");
	clocks = (u32)clock_215c();
	con_clocks = clocks;
	mark_clk(1870u, 2u, clocks ? ST_FAIL : ST_PASS,
		clocks ? "clock lock failed" : "clocks switched");
	wr(CCM_SD0, 0x80000000u);
	if (mmc_div(3u))
		mark(1871u, 3u, ST_FAIL, rca, clocks, rd(CCM_SD0), 0, "sd reload failed");
	else {
		con_sd_ok = 1u;
		mark(1871u, 3u, ST_PASS, rca, clocks, rd(CCM_SD0), rd(CCM_GATE),
			"sd after clocks");
	}
	if (clocks == 0u)
		lcd_prepare();
	else
		mark(1971u, 80u, 2u, clocks, 0, 0, 0, "lcd not started");
	if (clocks == 0u)
		dram_ok = dram_marked(&para);
	else {
		mark(1872u, 15u, ST_FAIL, 0, 0, 0, 0, "sctlr not issued");
		mark(1873u, 12u, ST_FAIL, clocks, 0, 0, 0, "dram not started");
		mark(1883u, 33u, ST_FAIL, 0, 0, 0xffffffffu, clocks, "clocks not switched");
		mark(1884u, 40u, ST_FAIL, 0, 0, 0, 0, "readpipe not entered");
		mark(1885u, 41u, ST_FAIL, 0, 0, 0, 0, "size not entered");
		mark(1886u, 42u, ST_FAIL, 0, 0, 0, 0, "check not entered");
	}
	/* Arm the panel after memory training. DRM25 armed it earlier and the FIFO underflowed. */
	if (clocks == 0u && lcd_on)
		tcon_arm();
	timer_test();
	run_screens();
	if (layer_up) {
		u32 tmr, first, second, line0, line1;
		tmr = *(volatile const u32 *)&timer_base;
		wr(tmr + 0x10u, 0);
		wr(tmr + 0x14u, 0xffffffffu);
		wr(tmr + 0x10u, (1u << 2) | (1u << 1));
		wr(tmr + 0x10u, (1u << 2) | 1u);
		first = rd(tmr + 0x18u);
		line0 = rd(TCON + 0xfcu);
		spin(200000u);
		second = rd(tmr + 0x18u);
		line1 = rd(TCON + 0xfcu);
		wr(tmr + 0x10u, 0);
		mark(1976u, 85u, 1u, line0, line1, first, second, "scan line");
	}
	(void)dram_ok;
	(void)bars;
	hang();
}

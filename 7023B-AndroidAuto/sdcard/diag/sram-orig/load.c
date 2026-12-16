/* Called by this radio's boot0 after DRAM is up, in place of the SPI load.
 * Reads the original 8 MiB backup from the SD extents below, copies its
 * boot1 to 0x80400000, and returns 0 so boot0 jumps there.
 * Returns non-zero on failure, which sends boot0 to FEL.
 */
typedef unsigned int u32;
typedef unsigned char u8;

#define MMC 0x01c0f000u
#define PIO_PF_CFG 0x01c208b4u
#define PIO_PF_PULL 0x01c208d0u
#define CCM_GATE 0x01c20060u
#define CCM_RESET 0x01c202c0u
#define CCM_SD0 0x01c20088u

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
#define IMAGE 0x81000000u
#define BOOT1 0x80400000u
#define BOOT1_OFF 0x6000u
#define BOOT1_LEN 0x11600u

struct map {
	char magic[8];
	u32 count;
	u32 lba[8];
	u32 len[8];
};

static volatile struct map extents __attribute__((used)) = {
	{'O', 'R', 'I', 'G', 'E', 'X', 'T', '1'},
	0,
	{0, 0, 0, 0, 0, 0, 0, 0},
	{0, 0, 0, 0, 0, 0, 0, 0}
};

static u32 rca_save;
static u32 sec[128];
static u8 logb[512];

static u32 rd(u32 a) { return *(volatile u32 *)a; }
static void wr(u32 a, u32 v) { *(volatile u32 *)a = v; }
static void spin(u32 n) { volatile u32 i = n; while (i) i--; }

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

static void note(u32 stage, u32 err)
{
	u32 i;
	u32 resp = 0;
	static const char id[] = "ORIG-20261216A";
	for (i = 0; i < 512u; i++)
		logb[i] = 0;
	logb[0] = 'S'; logb[1] = 'I'; logb[2] = 'V'; logb[3] = 'D';
	logb[4] = 'I'; logb[5] = 'A'; logb[6] = 'G'; logb[7] = '1';
	for (i = 0; id[i] && i < 16u; i++)
		logb[8u + i] = (u8)id[i];
	put_u32(24u, stage);
	put_u32(28u, err);
	put_u32(32u, extents.count);
	if (extents.count)
		put_u32(36u, extents.lba[0]);
	for (i = 0; i < 128u; i++)
		sec[i] = ((u32 *)logb)[i];
	if (wait_dat0() || cmd13_tran())
		return;
	send(24, LOG_LBA, CMD_RESP | CMD_CRC, &resp, sec, 0);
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

static int magic_ok(const u8 *p, const char *m)
{
	u32 i;
	for (i = 0; i < 8u; i++) {
		if (p[4u + i] != (u8)m[i])
			return 0;
	}
	return 1;
}

int do_load(void)
{
	u32 rca = 0;
	u32 n, e, got, expect;
	u8 *dest;
	u32 *src;
	u32 *dst;
	pinmux_mmc0();
	if (mmc_clock(59u))
		return 1;
	if (card_up(&rca))
		return 2;
	rca_save = rca;
	note(2u, 0);
	if (mmc_div(3u))
		return 3;
	if (extents.magic[0] != 'O' || extents.count == 0 || extents.count > 8)
		return 4;
	expect = 0;
	for (e = 0; e < extents.count; e++)
		expect += extents.len[e];
	if (expect != 16384u)
		return 5;
	dest = (u8 *)IMAGE;
	got = 0;
	for (e = 0; e < extents.count; e++) {
		for (n = 0; n < extents.len[e]; n++) {
			if (read_lba(extents.lba[e] + n, sec)) {
				note(0x12u, got);
				return 6;
			}
			{
				u32 b;
				u8 *out = dest + (got << 9);
				for (b = 0; b < 128u; b++) {
					u32 v = sec[b];
					out[b * 4u] = (u8)v;
					out[b * 4u + 1u] = (u8)(v >> 8);
					out[b * 4u + 2u] = (u8)(v >> 16);
					out[b * 4u + 3u] = (u8)(v >> 24);
				}
			}
			got++;
		}
	}
	if (!magic_ok((u8 *)IMAGE, "eGON.BT0")) {
		note(0x13u, 0);
		return 7;
	}
	if (!magic_ok((u8 *)(IMAGE + BOOT1_OFF), "eGON.BT1")) {
		note(0x14u, 0);
		return 8;
	}
	src = (u32 *)(IMAGE + BOOT1_OFF);
	dst = (u32 *)BOOT1;
	for (n = 0; n < (BOOT1_LEN / 4u); n++)
		dst[n] = src[n];
	note(5u, got);
	return 0;
}

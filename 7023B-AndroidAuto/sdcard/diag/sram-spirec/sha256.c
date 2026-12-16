typedef unsigned int u32;
typedef unsigned char u8;

struct sha256 {
	u32 s[8];
	u32 nbits_hi;
	u32 nbits_lo;
	u8 buf[64];
	u32 n;
};

static u32 rotr(u32 x, u32 n)
{
	return (x >> n) | (x << (32u - n));
}

static void sha_block(struct sha256 *c, const u8 *p)
{
	static const u32 k[64] = {
		0x428a2f98u, 0x71374491u, 0xb5c0fbcfu, 0xe9b5dba5u,
		0x3956c25bu, 0x59f111f1u, 0x923f82a4u, 0xab1c5ed5u,
		0xd807aa98u, 0x12835b01u, 0x243185beu, 0x550c7dc3u,
		0x72be5d74u, 0x80deb1feu, 0x9bdc06a7u, 0xc19bf174u,
		0xe49b69c1u, 0xefbe4786u, 0x0fc19dc6u, 0x240ca1ccu,
		0x2de92c6fu, 0x4a7484aau, 0x5cb0a9dcu, 0x76f988dau,
		0x983e5152u, 0xa831c66du, 0xb00327c8u, 0xbf597fc7u,
		0xc6e00bf3u, 0xd5a79147u, 0x06ca6351u, 0x14292967u,
		0x27b70a85u, 0x2e1b2138u, 0x4d2c6dfcu, 0x53380d13u,
		0x650a7354u, 0x766a0abbu, 0x81c2c92eu, 0x92722c85u,
		0xa2bfe8a1u, 0xa81a664bu, 0xc24b8b70u, 0xc76c51a3u,
		0xd192e819u, 0xd6990624u, 0xf40e3585u, 0x106aa070u,
		0x19a4c116u, 0x1e376c08u, 0x2748774cu, 0x34b0bcb5u,
		0x391c0cb3u, 0x4ed8aa4au, 0x5b9cca4fu, 0x682e6ff3u,
		0x748f82eeu, 0x78a5636fu, 0x84c87814u, 0x8cc70208u,
		0x90befffau, 0xa4506cebu, 0xbef9a3f7u, 0xc67178f2u
	};
	u32 w[64];
	u32 a, b, c0, d, e, f, g, h, i, t1, t2;
	for (i = 0; i < 16u; i++) {
		w[i] = ((u32)p[i * 4u] << 24) | ((u32)p[i * 4u + 1u] << 16) |
			((u32)p[i * 4u + 2u] << 8) | (u32)p[i * 4u + 3u];
	}
	for (i = 16u; i < 64u; i++) {
		u32 x = w[i - 15u];
		u32 y = w[i - 2u];
		u32 s0 = rotr(x, 7) ^ rotr(x, 18) ^ (x >> 3);
		u32 s1 = rotr(y, 17) ^ rotr(y, 19) ^ (y >> 10);
		w[i] = w[i - 16u] + s0 + w[i - 7u] + s1;
	}
	a = c->s[0]; b = c->s[1]; c0 = c->s[2]; d = c->s[3];
	e = c->s[4]; f = c->s[5]; g = c->s[6]; h = c->s[7];
	for (i = 0; i < 64u; i++) {
		u32 s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
		u32 ch = (e & f) ^ ((~e) & g);
		u32 s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
		u32 maj = (a & b) ^ (a & c0) ^ (b & c0);
		t1 = h + s1 + ch + k[i] + w[i];
		t2 = s0 + maj;
		h = g; g = f; f = e; e = d + t1;
		d = c0; c0 = b; b = a; a = t1 + t2;
	}
	c->s[0] += a; c->s[1] += b; c->s[2] += c0; c->s[3] += d;
	c->s[4] += e; c->s[5] += f; c->s[6] += g; c->s[7] += h;
}

static void sha_init(struct sha256 *c)
{
	u32 i;
	c->s[0] = 0x6a09e667u; c->s[1] = 0xbb67ae85u;
	c->s[2] = 0x3c6ef372u; c->s[3] = 0xa54ff53au;
	c->s[4] = 0x510e527fu; c->s[5] = 0x9b05688cu;
	c->s[6] = 0x1f83d9abu; c->s[7] = 0x5be0cd19u;
	c->nbits_hi = 0;
	c->nbits_lo = 0;
	c->n = 0;
	for (i = 0; i < 64u; i++)
		c->buf[i] = 0;
}

static void sha_add_bits(struct sha256 *c, u32 nbytes)
{
	u32 add = nbytes << 3;
	c->nbits_lo += add;
	if (c->nbits_lo < add)
		c->nbits_hi++;
	c->nbits_hi += nbytes >> 29;
}

static void sha_update(struct sha256 *c, const u8 *p, u32 len)
{
	u32 i = 0;
	sha_add_bits(c, len);
	while (i < len) {
		c->buf[c->n++] = p[i++];
		if (c->n == 64u) {
			sha_block(c, c->buf);
			c->n = 0;
		}
	}
}

static void sha_done(struct sha256 *c, u8 out[32])
{
	u32 i;
	u32 nbits_hi = c->nbits_hi;
	u32 nbits_lo = c->nbits_lo;
	c->buf[c->n++] = 0x80u;
	if (c->n > 56u) {
		while (c->n < 64u)
			c->buf[c->n++] = 0;
		sha_block(c, c->buf);
		c->n = 0;
	}
	while (c->n < 56u)
		c->buf[c->n++] = 0;
	for (i = 0; i < 4u; i++)
		c->buf[56u + i] = (u8)(nbits_hi >> (24u - 8u * i));
	for (i = 0; i < 4u; i++)
		c->buf[60u + i] = (u8)(nbits_lo >> (24u - 8u * i));
	sha_block(c, c->buf);
	for (i = 0; i < 8u; i++) {
		out[i * 4u] = (u8)(c->s[i] >> 24);
		out[i * 4u + 1u] = (u8)(c->s[i] >> 16);
		out[i * 4u + 2u] = (u8)(c->s[i] >> 8);
		out[i * 4u + 3u] = (u8)c->s[i];
	}
}

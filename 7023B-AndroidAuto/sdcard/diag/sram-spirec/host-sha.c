#include <stdio.h>
#include <stdlib.h>
#include "sha256.c"

static int expect_hex(const u8 *got, const char *hex)
{
	u32 i;
	for (i = 0; i < 32u; i++) {
		unsigned int b;
		if (sscanf(hex + (i * 2), "%2x", &b) != 1 || got[i] != (u8)b)
			return 0;
	}
	return 1;
}

static int hash_mem(const u8 *p, u32 n, const char *hex, const char *name)
{
	struct sha256 c;
	u8 out[32];
	u32 i;
	sha_init(&c);
	sha_update(&c, p, n);
	sha_done(&c, out);
	if (!expect_hex(out, hex)) {
		fprintf(stderr, "FAIL %s ", name);
		for (i = 0; i < 32u; i++)
			fprintf(stderr, "%02x", out[i]);
		fprintf(stderr, "\n");
		return 1;
	}
	printf("ok %s\n", name);
	return 0;
}

int main(int argc, char **argv)
{
	FILE *f;
	u8 *buf;
	long sz;
	int rc;
	const u8 abc[] = { 'a', 'b', 'c' };
	if (argc != 2) {
		fprintf(stderr, "usage: host-sha FILE\n");
		return 2;
	}
	rc = hash_mem((const u8 *)"", 0,
		"e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
		"empty");
	rc |= hash_mem(abc, 3,
		"ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
		"abc");
	f = fopen(argv[1], "rb");
	if (!f) {
		perror(argv[1]);
		return 2;
	}
	if (fseek(f, 0, SEEK_END) != 0) {
		perror("seek");
		return 2;
	}
	sz = ftell(f);
	if (sz != 8388608L) {
		fprintf(stderr, "size %ld\n", sz);
		return 2;
	}
	rewind(f);
	buf = (u8 *)malloc(8388608u);
	if (!buf || fread(buf, 1, 8388608u, f) != 8388608u) {
		fprintf(stderr, "read\n");
		return 2;
	}
	fclose(f);
	rc |= hash_mem(buf, 8388608u,
		"0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498",
		"original");
	free(buf);
	return rc ? 1 : 0;
}

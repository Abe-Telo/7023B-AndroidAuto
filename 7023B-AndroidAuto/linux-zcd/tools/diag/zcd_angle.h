/* Steering-angle and parking-guideline signal recorder and comparison.
 * Included by zcd-input-watch.c. Read-only: no register writes, no UART
 * transmit, no CAN transmit, and no interface is brought up.
 */
#include <linux/can.h>
#include <linux/can/raw.h>
#include <net/if.h>
#include <sys/socket.h>

#define ANG_LOG_MAX (768 * 1024)

static int ang_read(const char *path, char *buf, size_t n)
{
	FILE *fp = fopen(path, "r");
	size_t got;

	buf[0] = 0;
	if (!fp)
		return 0;
	got = fread(buf, 1, n - 1, fp);
	buf[got] = 0;
	fclose(fp);
	buf[strcspn(buf, "\r\n")] = 0;
	return buf[0] != 0;
}

struct ang_can {
	int fd;
	char name[IFNAMSIZ];
};

static int ang_can_open(struct ang_can *can, int max, FILE *fp)
{
	DIR *dir = opendir("/sys/class/net");
	struct dirent *ent;
	int n = 0, found = 0;

	if (dir) {
		while ((ent = readdir(dir)) != NULL && n < max) {
			char path[300], type[16], state[24];
			struct sockaddr_can addr;
			int fd;

			if (ent->d_name[0] == '.' || strlen(ent->d_name) >= IFNAMSIZ)
				continue;
			snprintf(path, sizeof(path), "/sys/class/net/%s/type", ent->d_name);
			if (!ang_read(path, type, sizeof(type)) || atoi(type) != 280)
				continue;
			found++;
			snprintf(path, sizeof(path), "/sys/class/net/%s/operstate", ent->d_name);
			ang_read(path, state, sizeof(state));
			fd = socket(PF_CAN, SOCK_RAW | SOCK_NONBLOCK, CAN_RAW);
			memset(&addr, 0, sizeof(addr));
			addr.can_family = AF_CAN;
			addr.can_ifindex = (int)if_nametoindex(ent->d_name);
			if (fd < 0 || !addr.can_ifindex ||
			    bind(fd, (struct sockaddr *)&addr, sizeof(addr)) < 0) {
				fprintf(fp, "I %lld can=%s state=%s listen=unavailable\n", now_ms(), ent->d_name, state);
				if (fd >= 0)
					close(fd);
				continue;
			}
			can[n].fd = fd;
			strcpy(can[n].name, ent->d_name);
			fprintf(fp, "I %lld can=%s state=%s listen=on\n", now_ms(), ent->d_name, state);
			n++;
		}
		closedir(dir);
	}
	fprintf(fp, "I %lld can_interfaces=%d can_listening=%d\n", now_ms(), found, n);
	return n;
}

#ifdef __arm__
/* The radio build reads only the real registers. */
#define ang_map(env, base) map_ro(base)
#else
/* Mock registers for offline checks: a file of 32-bit words. */
static const volatile uint32_t *ang_map(const char *env, off_t base)
{
	const char *mock = getenv(env);
	int fd;
	void *p;

	if (!mock)
		return map_ro(base);
	fd = open(mock, O_RDONLY);
	if (fd < 0)
		return NULL;
	p = mmap(NULL, 4096, PROT_READ, MAP_SHARED, fd, 0);
	close(fd);
	return p == MAP_FAILED ? NULL : (const volatile uint32_t *)p;
}
#endif

/* --angle-record LOGROOT CTRL */
static int angle_record(const char *root, const char *ctrl)
{
	char path[400], stage_path[400], cam_path[400];
	char stage[128], last_stage[128] = "", cam[640];
	int fds[16], n, i, ncan;
	char names[16][64];
	struct ang_can can[4];
	const volatile uint32_t *pio = ang_map("ZCD_ANGLE_PIO", 0x01C20000);
	const volatile uint32_t *lradc = NULL;
	uint32_t prev[6] = { 0 };
	int prev_adc = -1, first = 1;
	long long next = 0, start = now_ms();
	FILE *fp;

	snprintf(path, sizeof(path), "%s/angle-signals.log", root);
	snprintf(stage_path, sizeof(stage_path), "%s/stage", ctrl);
	snprintf(cam_path, sizeof(cam_path), "%s/state", ctrl);
	fp = fopen(path, "a");
	if (!fp)
		return 1;
	signal(SIGTERM, on_quit);
	signal(SIGINT, on_quit);
#ifdef __arm__
	if (access("/sys/bus/platform/devices/1c23400.lradc/driver", F_OK) == 0)
#else
	if (getenv("ZCD_ANGLE_ADC") || access("/sys/bus/platform/devices/1c23400.lradc/driver", F_OK) == 0)
#endif
		lradc = ang_map("ZCD_ANGLE_ADC", 0x01C23000);
	n = open_events(fds, names, 16);
	fprintf(fp, "I %lld start pio=%d lradc=%d inputs=%d writes=0\n", start, pio != NULL, lradc != NULL, n);
	for (i = 0; i < n; i++) {
		char dev[64] = "?";

		ioctl(fds[i], EVIOCGNAME(sizeof(dev) - 1), dev);
		fprintf(fp, "I %lld input=%s %s\n", start, names[i], dev);
	}
	ncan = ang_can_open(can, 4, fp);
	fflush(fp);
	while (!g_quit && now_ms() - start < 900000) {
		long long t = now_ms();
		uint32_t r[6] = { 0 };
		int adc = -1, changed;

		if (ang_read(stage_path, stage, sizeof(stage)) && strcmp(stage, last_stage)) {
			FILE *ack;

			fprintf(fp, "S %lld %s\n", t, stage);
			fflush(fp);
			strcpy(last_stage, stage);
			next = 0;
			snprintf(path, sizeof(path), "%s/ack", ctrl);
			ack = fopen(path, "w");
			if (ack) {
				fprintf(ack, "%d\n", atoi(stage));
				fclose(ack);
			}
		}
		if (pio) {
			r[0] = pio[0x890 / 4];	/* PE_CFG0 */
			r[1] = pio[0x894 / 4];	/* PE_CFG1 */
			r[2] = pio[0x8A0 / 4] & 0x1E7F;	/* PE_DAT without UART2 */
			r[3] = pio[0x8AC / 4];	/* PE_PULL0 */
			r[4] = pio[0x8C4 / 4] & 0x30;	/* PF_DAT knob pins */
			r[5] = pio[0x8A4 / 4];	/* PE_DRV0 */
		}
		if (lradc)
			adc = (int)(lradc[0x40C / 4] & 0x3f);
		changed = first || memcmp(r, prev, sizeof(r)) || adc > prev_adc + 2 || adc < prev_adc - 2;
		if (changed || t >= next) {
			if (pio)
				fprintf(fp, "G %lld pe11=%u mux=%u pull=%u pe=0x%08x pf=0x%08x cfg0=0x%08x cfg1=0x%08x pull0=0x%08x drv0=0x%08x adc=%d\n",
					t, (r[2] >> 11) & 1, (r[1] >> 12) & 0xf, (r[3] >> 22) & 3,
					r[2], r[4], r[0], r[1], r[3], r[5], adc);
			else
				fprintf(fp, "G %lld pe11=unread adc=%d\n", t, adc);
			memcpy(prev, r, sizeof(r));
			prev_adc = adc;
			first = 0;
		}
		if (t >= next) {
			if (ang_read(cam_path, cam, sizeof(cam)))
				fprintf(fp, "C %lld %s\n", t, cam);
			else
				fprintf(fp, "C %lld phase=absent\n", t);
			next = t + 250;
		}
		for (i = 0; i < n; i++) {
			struct input_event ev;

			while (read(fds[i], &ev, sizeof(ev)) == (ssize_t)sizeof(ev)) {
				if (ev.type == EV_SYN || ev.type == EV_MSC)
					continue;
				if (ev.type == EV_ABS || (ev.type == EV_KEY && is_touch_code(ev.code)))
					continue;
				fprintf(fp, "E %lld dev=%s type=%u code=%u value=%d\n", t, names[i], ev.type, ev.code, ev.value);
			}
		}
		for (i = 0; i < ncan; i++) {
			struct can_frame cf;
			int k = 0;

			while (k++ < 64 && read(can[i].fd, &cf, sizeof(cf)) == (ssize_t)sizeof(cf)) {
				int b;

				fprintf(fp, "N %lld %s %08x ", t, can[i].name, cf.can_id & CAN_EFF_MASK);
				for (b = 0; b < cf.can_dlc && b < 8; b++)
					fprintf(fp, "%02x", cf.data[b]);
				fputc('\n', fp);
			}
		}
		fflush(fp);
		if (ftell(fp) > ANG_LOG_MAX) {
			fprintf(fp, "I %lld full\n", t);
			break;
		}
		usleep(20000);
	}
	fprintf(fp, "I %lld stop\n", now_ms());
	fclose(fp);
	for (i = 0; i < n; i++)
		close(fds[i]);
	for (i = 0; i < ncan; i++)
		close(can[i].fd);
	return 0;
}

/* ---------- comparison ---------- */

#define ANG_STAGES 13
#define ANG_FIELDS 1024
#define ANG_MARKS 256

struct ang_cell {
	int n;
	double sum;
	int lo, hi;
	int last;
};

struct ang_field {
	char name[40];
	char src;
	int tol;
	struct ang_cell c[ANG_STAGES];
	int seen;
	int cur;
	int filled;
};

struct ang_mark {
	long long t;
	int stage;
	char phase[12];
	char gear[12];
	char wheel[12];
};

static struct ang_field *ang_f;
static int ang_nf;
static struct ang_mark ang_m[ANG_MARKS];
static int ang_nm;
static int ang_done[ANG_STAGES];

static int ang_hex(char c)
{
	if (c >= '0' && c <= '9')
		return c - '0';
	if (c >= 'a' && c <= 'f')
		return c - 'a' + 10;
	if (c >= 'A' && c <= 'F')
		return c - 'A' + 10;
	return -1;
}

static int ang_bytes(const char *s, unsigned char *out, int max)
{
	int n = 0;

	while (n < max && ang_hex(s[0]) >= 0 && ang_hex(s[1]) >= 0) {
		out[n++] = (unsigned char)(ang_hex(s[0]) * 16 + ang_hex(s[1]));
		s += 2;
	}
	return n;
}

/* Stage whose hold window contains t, or 0. */
static int ang_hold(long long t)
{
	int i;

	for (i = ang_nm - 1; i >= 0; i--)
		if (ang_m[i].t <= t)
			return !strcmp(ang_m[i].phase, "hold") ? ang_m[i].stage : 0;
	return 0;
}

static int ang_stage_at(long long t)
{
	int i;

	for (i = ang_nm - 1; i >= 0; i--)
		if (ang_m[i].t <= t)
			return ang_m[i].stage;
	return 0;
}

static int ang_h[ANG_FIELDS * 2];

static struct ang_field *ang_get(char src, const char *name, int tol)
{
	unsigned h = (unsigned char)src;
	const char *p;

	for (p = name; *p; p++)
		h = h * 31 + (unsigned char)*p;
	for (h %= ANG_FIELDS * 2; ang_h[h]; h = (h + 1) % (ANG_FIELDS * 2)) {
		struct ang_field *f = &ang_f[ang_h[h] - 1];

		if (f->src == src && !strcmp(f->name, name))
			return f;
	}
	if (ang_nf >= ANG_FIELDS)
		return NULL;
	ang_h[h] = ang_nf + 1;
	memset(&ang_f[ang_nf], 0, sizeof(ang_f[0]));
	snprintf(ang_f[ang_nf].name, sizeof(ang_f[0].name), "%s", name);
	ang_f[ang_nf].src = src;
	ang_f[ang_nf].tol = tol;
	return &ang_f[ang_nf++];
}

static void ang_add(struct ang_field *f, int s, int v)
{
	struct ang_cell *c = &f->c[s];

	if (!c->n || v < c->lo)
		c->lo = v;
	if (!c->n || v > c->hi)
		c->hi = v;
	c->n++;
	c->sum += v;
	c->last = v;
}

/* Index of the marker active at t. */
static int ang_idx(long long t)
{
	int i;

	for (i = ang_nm - 1; i >= 0; i--)
		if (ang_m[i].t <= t)
			return i;
	return -1;
}

/* Fill every hold window that ended before marker upto with the value held. */
static void ang_fill(struct ang_field *f, int upto)
{
	int i;

	for (i = f->filled; i < upto && i < ang_nm; i++) {
		int s = ang_m[i].stage;

		if (f->seen && s > 0 && !strcmp(ang_m[i].phase, "hold") && !f->c[s].n)
			ang_add(f, s, f->cur);
		f->filled = i + 1;
	}
}

static void ang_sample(char src, const char *name, int tol, long long t, int v, int carry)
{
	struct ang_field *f = ang_get(src, name, tol);
	int s;

	if (!f)
		return;
	if (carry) {
		int at = ang_idx(t);

		ang_fill(f, at < 0 ? 0 : at);
	}
	s = ang_hold(t);
	if (s > 0 && s < ANG_STAGES)
		ang_add(f, s, v);
	f->seen = 1;
	f->cur = v;
}

static double ang_mean(const struct ang_field *f, int s)
{
	return f->c[s].n ? f->c[s].sum / f->c[s].n : 0;
}

static double ang_abs(double v)
{
	return v < 0 ? -v : v;
}

static int ang_excluded(unsigned cmd)
{
	switch (cmd) {
	case 0x0f: case 0x12: case 0x14: case 0x15: case 0x16: case 0x17:
	case 0x18: case 0x19: case 0x1a: case 0x1b: case 0x1d: case 0x1e: case 0x1f:
	case 0x30: case 0x31: case 0x32: case 0x33: case 0x34:
		return 1;
	}
	return 0;
}

static int ang_known(unsigned cmd)
{
	return (cmd >= 0x0f && cmd <= 0x1f) || (cmd >= 0x30 && cmd <= 0x34) ||
	       (cmd >= 0x40 && cmd <= 0x42) || cmd == 0x50;
}

static void ang_payload(char src, const char *prefix, const unsigned char *b, int n, long long t)
{
	char name[40];
	int i;

	if (n > 32)
		n = 32;
	for (i = 0; i < n; i++) {
		snprintf(name, sizeof(name), "%s.b%d", prefix, i);
		ang_sample(src, name, 0, t, b[i], 1);
		if (i + 1 < n && i < 12) {
			snprintf(name, sizeof(name), "%s.be%d", prefix, i);
			ang_sample(src, name, 0, t, (b[i] << 8) | b[i + 1], 1);
			snprintf(name, sizeof(name), "%s.le%d", prefix, i);
			ang_sample(src, name, 0, t, b[i] | (b[i + 1] << 8), 1);
		}
	}
}

static long ang_kv(const char *line, const char *key, long dflt)
{
	char pat[32];
	const char *p;

	snprintf(pat, sizeof(pat), " %s=", key);
	p = strstr(line, pat);
	if (!p)
		return dflt;
	p += strlen(pat);
	if (*p != '-' && (*p < '0' || *p > '9'))
		return dflt;
	return (long)strtoul(p, NULL, 0);
}

/* 0 none, 1 left above right, -1 left below right, -2 incomplete. */
static int ang_cycle(const struct ang_field *f, int base)
{
	int i;
	double c0, l, c1, r, c2, tol = f->tol, spread = 0;

	for (i = 0; i < 5; i++) {
		const struct ang_cell *c = &f->c[base + i];

		if (!ang_done[base + i] || !c->n)
			return -2;
		if (c->hi - c->lo > spread)
			spread = c->hi - c->lo;
	}
	c0 = ang_mean(f, base);
	l = ang_mean(f, base + 1);
	c1 = ang_mean(f, base + 2);
	r = ang_mean(f, base + 3);
	c2 = ang_mean(f, base + 4);
	if (ang_abs(c0 - c1) > tol || ang_abs(c0 - c2) > tol || ang_abs(c1 - c2) > tol)
		return 0;
	if (ang_abs(l - c0) <= tol || ang_abs(r - c0) <= tol || ang_abs(l - r) <= tol)
		return 0;
	/* A field that wanders inside a hold window is noise. */
	if (spread > tol + 0.5 * (ang_abs(l - c0) < ang_abs(r - c0) ? ang_abs(l - c0) : ang_abs(r - c0)))
		return 0;
	return l > r ? 1 : -1;
}

static int ang_gear(const struct ang_field *f)
{
	int s, park = 0, rev = 0;
	double p = 0, q = 0;

	for (s = 1; s <= 5; s++)
		if (ang_done[s] && f->c[s].n) {
			if (!park)
				p = ang_mean(f, s);
			else if (ang_abs(ang_mean(f, s) - p) > f->tol)
				return 0;
			park++;
		}
	for (s = 7; s <= 11; s++)
		if (ang_done[s] && f->c[s].n) {
			if (!rev)
				q = ang_mean(f, s);
			else if (ang_abs(ang_mean(f, s) - q) > f->tol)
				return 0;
			rev++;
		}
	if (park < 2 || rev < 2 || ang_abs(p - q) <= f->tol)
		return 0;
	if (!ang_done[12] || !f->c[12].n || ang_abs(ang_mean(f, 12) - p) > f->tol)
		return 0;
	return 1;
}

static void ang_answer(const char *root, const char *key, char *out, size_t n)
{
	char path[400], line[160], k[40], v[24];
	long long t;
	FILE *fp;

	snprintf(out, n, "unanswered");
	snprintf(path, sizeof(path), "%s/angle-answers.log", root);
	fp = fopen(path, "r");
	if (!fp)
		return;
	while (fgets(line, sizeof(line), fp))
		if (sscanf(line, "A %lld %39s %23s", &t, k, v) == 3 && !strcmp(k, key))
			snprintf(out, n, "%s", v);
	fclose(fp);
}

static int is(const char *a, const char *b)
{
	return !strcmp(a, b);
}

static int angle_report(const char *root)
{
	char path[400], line[1024];
	FILE *fp, *out;
	long long t;
	int i, s, cmd_n[256] = { 0 }, cmd_chg[256] = { 0 }, cmd_len[256];
	unsigned char cmd_prev[256][96];
	unsigned cmd_mask[256] = { 0 };
	int frames = 0, redacted = 0, inputs = 0, canf = 0, can_if = -1, can_l = 0;
	int mux = -1, pull = -1, pe11_lo = 2, pe11_hi = -1;
	int cam_lock[ANG_STAGES] = { 0 }, cam_seen[ANG_STAGES] = { 0 }, cam_disp[ANG_STAGES] = { 0 };
	int cam_frames = 0, cam_color = -1, snaps = 0;
	int mcu_p = 0, mcu_r = 0, mcu_b = 0, veh_p = 0, veh_r = 0, veh_b = 0, gear_n = 0, cam_move = 0;
	int pe11_gear = 0, lock_gear = 0;
	char last_pre[40];
	int pre_n = 0;
	char a_vis[24], a_col[24], a_gl[24], a_mv[24], a_l[24], a_r[24], a_c[24], a_out[24], a_park[24], a_aud[24];

	ang_f = calloc(ANG_FIELDS, sizeof(*ang_f));
	if (!ang_f)
		return 1;
	for (i = 0; i < 256; i++)
		cmd_len[i] = -1;
	snprintf(path, sizeof(path), "%s/angle-signals.log", root);
	fp = fopen(path, "r");
	if (!fp)
		return 1;
	while (fgets(line, sizeof(line), fp)) {
		struct ang_mark m;
		int seq;

		if (line[0] == 'S' && ang_nm < ANG_MARKS &&
		    sscanf(line, "S %lld %d %d %11s %11s %11s", &m.t, &seq, &m.stage, m.phase, m.gear, m.wheel) == 6) {
			if (m.stage < 0 || m.stage >= ANG_STAGES)
				continue;
			ang_m[ang_nm++] = m;
			if (is(m.phase, "done"))
				ang_done[m.stage] = 1;
			if (is(m.phase, "skip"))
				ang_done[m.stage] = 0;
		}
	}
	rewind(fp);
	while (fgets(line, sizeof(line), fp)) {
		char name[40];

		if (sscanf(line + 1, "%lld", &t) != 1)
			continue;
		if (line[0] == 'I') {
			if (strstr(line, "can_interfaces=")) {
				can_if = (int)ang_kv(line, "can_interfaces", -1);
				can_l = (int)ang_kv(line, "can_listening", 0);
			}
		} else if (line[0] == 'G') {
			long pe = ang_kv(line, "pe", -1), pf = ang_kv(line, "pf", -1), adc = ang_kv(line, "adc", -1);

			if (strstr(line, " pe=0x")) {
				int v = (int)ang_kv(line, "pe11", 0);

				mux = (int)ang_kv(line, "mux", -1);
				pull = (int)ang_kv(line, "pull", -1);
				if (v < pe11_lo)
					pe11_lo = v;
				if (v > pe11_hi)
					pe11_hi = v;
				for (i = 0; i <= 12; i++) {
					if (i == 7 || i == 8)
						continue;
					snprintf(name, sizeof(name), "PE%d", i);
					ang_sample('G', name, 0, t, (int)((pe >> i) & 1), 0);
				}
				for (i = 4; i <= 5; i++) {
					snprintf(name, sizeof(name), "PF%d", i);
					ang_sample('G', name, 0, t, (int)((pf >> i) & 1), 0);
				}
			}
			if (adc >= 0)
				ang_sample('G', "LRADC", 3, t, (int)adc, 0);
		} else if (line[0] == 'C') {
			int lock = (int)ang_kv(line, "lock", -1);
			int fr = (int)ang_kv(line, "frames", -1);

			s = ang_stage_at(t);
			if (fr < 0)
				continue;
			cam_frames = fr;
			cam_color = (int)ang_kv(line, "color", -1);
			snaps = (int)ang_kv(line, "snaps", 0);
			if (ang_hold(t)) {
				cam_seen[s]++;
				cam_lock[s] += lock == 1;
				cam_disp[s] += ang_kv(line, "display", 0) == 1;
			}
			if (lock >= 0)
				ang_sample('C', "camera.lock", 0, t, lock, 0);
			if (lock == 1) {
				long mx = ang_kv(line, "mark_x", -1);

				ang_sample('C', "camera.marks", 20, t, (int)ang_kv(line, "marks", 0), 0);
				if (mx >= 0)
					ang_sample('C', "camera.mark_x", 12, t, (int)mx, 0);
			}
		} else if (line[0] == 'E') {
			char dev[24];
			unsigned type, code;
			int val;

			inputs++;
			if (sscanf(line, "E %lld dev=%23s type=%u code=%u value=%d", &t, dev, &type, &code, &val) == 5 && type == 1) {
				snprintf(name, sizeof(name), "%s.key%u", dev, code);
				ang_sample('G', name, 0, t, val, 1);
			}
		} else if (line[0] == 'N') {
			char dev[20], hex[40] = "";
			unsigned id;
			unsigned char b[8];

			canf++;
			if (sscanf(line, "N %lld %19s %x %39s", &t, dev, &id, hex) >= 3) {
				snprintf(name, sizeof(name), "%s:%x", dev, id);
				ang_payload('N', name, b, ang_bytes(hex, b, 8), t);
			}
		}
	}
	fclose(fp);

	snprintf(path, sizeof(path), "%s/angle-mcu.log", root);
	fp = fopen(path, "r");
	while (fp && fgets(line, sizeof(line), fp)) {
		unsigned cmd, len;
		char hex[256] = "", pre[16];
		unsigned char b[96];
		int n;

		if (sscanf(line, "T %lld %x %u %255s", &t, &cmd, &len, hex) != 4 || cmd > 255)
			continue;
		frames++;
		cmd_n[cmd]++;
		if (is(hex, "redacted")) {
			redacted++;
			continue;
		}
		n = ang_bytes(hex, b, 96);
		if (cmd_len[cmd] >= 0) {
			int diff = cmd_len[cmd] != n;

			for (i = 0; i < n && i < cmd_len[cmd]; i++)
				if (b[i] != cmd_prev[cmd][i]) {
					diff = 1;
					if (i < 32)
						cmd_mask[cmd] |= 1u << i;
				}
			cmd_chg[cmd] += diff;
		}
		memcpy(cmd_prev[cmd], b, (size_t)n);
		cmd_len[cmd] = n;
		if (ang_excluded(cmd))
			continue;
		snprintf(pre, sizeof(pre), "rx%02x", cmd);
		ang_payload('M', pre, b, n, t);
	}
	if (fp)
		fclose(fp);
	for (i = 0; i < ang_nf; i++)
		if (ang_f[i].src == 'M' || ang_f[i].src == 'N' || strstr(ang_f[i].name, ".key"))
			ang_fill(&ang_f[i], ang_nm);

	snprintf(path, sizeof(path), "%s/angle-report.txt", root);
	out = fopen(path, "w");
	if (!out)
		return 1;
	fprintf(out, "STEERING ANGLE AND PARKING GUIDELINES REPORT\n\nSTAGES\n");
	for (s = 1; s < ANG_STAGES; s++) {
		const char *g = "?", *w = "?";

		for (i = 0; i < ang_nm; i++)
			if (ang_m[i].stage == s) {
				g = ang_m[i].gear;
				w = ang_m[i].wheel;
				break;
			}
		fprintf(out, "  %2d gear=%s wheel=%s %s camera_samples=%d locked=%d displayed=%d\n",
			s, g, w, ang_done[s] ? "recorded" : "missing", cam_seen[s], cam_lock[s], cam_disp[s]);
	}
	fprintf(out, "\nMCU UART2 RECEIVE frames=%d redacted=%d\n", frames, redacted);
	for (i = 0; i < 256; i++)
		if (cmd_n[i])
			fprintf(out, "  0x%02x %s count=%d changes=%d changed_bytes=0x%08x%s\n", i,
				ang_known((unsigned)i) ? "known" : "UNKNOWN", cmd_n[i], cmd_chg[i], cmd_mask[i],
				ang_excluded((unsigned)i) ? " excluded=clock/bluetooth/phone/media" : "");
	fprintf(out, "\nPE11 mux=%d pull=%d data_min=%d data_max=%d\n", mux, pull, pe11_hi < 0 ? -1 : pe11_lo, pe11_hi);
	if (mux >= 0 && mux != 0)
		fprintf(out, "  PE11 is not configured as a GPIO input, so its data bit is not a usable reverse reading.\n");
	fprintf(out, "INPUT events=%d CAN interfaces=%d listening=%d frames=%d\n", inputs, can_if, can_l, canf);
	fprintf(out, "CAMERA frames=%d color=%d snapshots=%d\n", cam_frames, cam_color, snaps);

	fprintf(out, "\nSTEERING CANDIDATES\n");
	last_pre[0] = 0;
	for (i = 0; i < ang_nf; i++) {
		struct ang_field *f = &ang_f[i];
		int p = ang_cycle(f, 1), r = ang_cycle(f, 7);
		int hp = p == 1 || p == -1, hr = r == 1 || r == -1;

		if (!hp && !hr)
			continue;
		if (f->src == 'C') {
			if (!is(f->name, "camera.mark_x"))
				continue;
			cam_move = 1;
		} else if (f->src == 'M') {
			mcu_p += hp;
			mcu_r += hr;
			mcu_b += hp && hr && p == r;
		} else {
			veh_p += hp;
			veh_r += hr;
			veh_b += hp && hr && p == r;
		}
		/* Overlapping 16-bit views of one command are counted but listed briefly. */
		if (f->src == 'M' || f->src == 'N') {
			char pre[40];
			char *dot;

			snprintf(pre, sizeof(pre), "%s", f->name);
			dot = strchr(pre, '.');
			if (dot)
				*dot = 0;
			if (!is(pre, last_pre)) {
				snprintf(last_pre, sizeof(last_pre), "%s", pre);
				pre_n = 0;
			}
			if (++pre_n > 3)
				continue;
		}
		fprintf(out, "  %s park=%s reverse=%s%s", f->name, hp ? "yes" : p == -2 ? "incomplete" : "no",
			hr ? "yes" : r == -2 ? "incomplete" : "no",
			hp && hr ? (p == r ? " reproduced" : " conflicting") : " single-cycle");
		if (!strncmp(f->name, "rx1c", 4) || !strncmp(f->name, "rx13", 4))
			fprintf(out, " factory-use=keypad");
		fputc('\n', out);
		if (hp)
			fprintf(out, "    park C/L/C/R/C %.1f %.1f %.1f %.1f %.1f\n", ang_mean(f, 1), ang_mean(f, 2),
				ang_mean(f, 3), ang_mean(f, 4), ang_mean(f, 5));
		if (hr)
			fprintf(out, "    reverse C/L/C/R/C %.1f %.1f %.1f %.1f %.1f\n", ang_mean(f, 7), ang_mean(f, 8),
				ang_mean(f, 9), ang_mean(f, 10), ang_mean(f, 11));
	}
	if (!(mcu_p + mcu_r + veh_p + veh_r + cam_move))
		fprintf(out, "  none\n");

	fprintf(out, "\nREVERSE GEAR CANDIDATES\n");
	last_pre[0] = 0;
	for (i = 0; i < ang_nf; i++) {
		struct ang_field *f = &ang_f[i];

		if (!ang_gear(f) || (f->src == 'C' && !is(f->name, "camera.lock")))
			continue;
		if (f->src == 'M' || f->src == 'N') {
			char pre[40];
			char *dot;

			snprintf(pre, sizeof(pre), "%s", f->name);
			dot = strchr(pre, '.');
			if (dot)
				*dot = 0;
			if (is(pre, last_pre))
				continue;
			snprintf(last_pre, sizeof(last_pre), "%s", pre);
		}
		gear_n++;
		pe11_gear |= is(f->name, "PE11");
		lock_gear |= is(f->name, "camera.lock");
		fprintf(out, "  %s\n", f->name);
	}
	if (!gear_n)
		fprintf(out, "  none\n");

	ang_answer(root, "visible", a_vis, 24);
	ang_answer(root, "color", a_col, 24);
	ang_answer(root, "guides", a_gl, 24);
	ang_answer(root, "motion", a_mv, 24);
	ang_answer(root, "left", a_l, 24);
	ang_answer(root, "right", a_r, 24);
	ang_answer(root, "center", a_c, 24);
	ang_answer(root, "outside", a_out, 24);
	ang_answer(root, "parkoff", a_park, 24);
	ang_answer(root, "audio", a_aud, 24);
	fprintf(out, "\nUSER OBSERVATIONS\n  visible=%s color=%s guidelines=%s motion=%s left=%s right=%s center=%s outside_reverse=%s camera_off_in_park=%s audio_returned=%s\n",
		a_vis, a_col, a_gl, a_mv, a_l, a_r, a_c, a_out, a_park, a_aud);

	fprintf(out, "\nFINDINGS\n");
	{
		int embedded = is(a_gl, "yes") || is(a_gl, "partial");
		int follows = is(a_l, "yes") && is(a_r, "yes");
		int park_ok = ang_done[1] && ang_done[2] && ang_done[3] && ang_done[4] && ang_done[5];
		int rev_ok = ang_done[7] && ang_done[8] && ang_done[9] && ang_done[10] && ang_done[11];

		fprintf(out, "camera_embedded_guidelines: %s\n",
			embedded ? "yes, the user saw guidelines in unmodified camera video" :
			is(a_gl, "no") && is(a_vis, "yes") ? "no, the user saw camera video without guidelines" :
			"unverified");
		fprintf(out, "embedded_guideline_motion: %s\n",
			!embedded ? "not applicable" :
			follows ? "user confirmed the embedded guidelines follow steering left and right" :
			is(a_mv, "fixed") ? "user reported fixed guidelines" : "unverified");
		fprintf(out, "mcu_steering: %s\n",
			mcu_b ? "candidate field reproduced in park and reverse" :
			mcu_p || mcu_r ? "single-cycle candidate field; repeat to confirm" :
			!frames ? "unverified, no MCU frames were recorded" :
			park_ok || rev_ok ? "no candidate field observed" : "unverified, no complete cycle");
		fprintf(out, "vehicle_electronics_steering: %s\n",
			veh_b ? "candidate GPIO, LRADC, input or CAN field reproduced in park and reverse" :
			veh_p || veh_r ? "single-cycle GPIO, LRADC, input or CAN candidate; repeat to confirm" :
			embedded && follows ? "likely upstream of the head unit: the video itself follows steering, from the camera or an external decoder" :
			park_ok || rev_ok ? "no candidate observed on the available GPIO, LRADC, input and CAN sources" :
			"unverified, no complete cycle");
		fprintf(out, "linux_draws_guidelines: %s\n",
			embedded ? "not needed to show the guidelines already present in the video" :
			is(a_gl, "no") && is(a_vis, "yes") ? "yes, if guidelines are wanted, and only after a steering source is verified" :
			"unverified");
		fprintf(out, "automatic_reverse: %s\n",
			pe11_gear && mux == 0 ? "possible from PE11; confirm polarity on another cycle" :
			lock_gear ? "possible from camera signal lock; confirm on another cycle" :
			gear_n ? "possible from a reverse gear candidate; confirm on another cycle" :
			mux > 0 ? "unverified; PE11 was not in GPIO input mode" : "no reverse trigger observed");
		fprintf(out, "steering_outside_reverse: %s\n",
			mcu_p || veh_p ? "candidate field observed in park" :
			is(a_out, "yes") ? "user saw guidelines outside reverse; no signal field found" :
			park_ok ? "no candidate field observed in park" : "unverified, park cycle incomplete");
		fprintf(out, "\nUNVERIFIED\n");
		fprintf(out, "  Candidate fields are correlations only and carry no assigned steering-angle meaning.\n");
		fprintf(out, "  The camera model and any external decoder are unidentified.\n");
		fprintf(out, "  A camera that moves guidelines only while the vehicle rolls would look fixed in this stationary test.\n");
		fprintf(out, "  The factory host firmware has no recovered guideline renderer or steering-angle consumer.\n");
		if (can_if <= 0)
			fprintf(out, "  No Linux CAN interface was present, so vehicle CAN traffic was not observed.\n");
		if (mux != 0)
			fprintf(out, "  PE11 electrical polarity remains unverified.\n");
		if (!park_ok || !rev_ok)
			fprintf(out, "  At least one steering cycle was incomplete.\n");
	}
	fclose(out);
	free(ang_f);
	return 0;
}

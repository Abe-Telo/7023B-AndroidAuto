/* Repeated-direction comparison for the CAMERA & STEERING menu.
 * Included by zcd-input-watch.c after zcd_angle.h. Reads recorded logs only.
 *
 * Stages:  1 park baseline, 2-6 and 7-11 park cycles, 12 into reverse,
 *         13 reverse baseline, 14-18 and 19-23 reverse cycles, 24 back to park.
 * Each cycle is center, left, center, right, center.
 */
#define CS_STAGES 25
#define CS_FIELDS 1024
#define CS_MARKS 400

struct cs_field {
	char name[40];
	char src;
	int tol;
	struct ang_cell c[CS_STAGES];
	int seen, cur, filled, carry;
};

struct cs_cam {
	int samples, locked, shown, lost, reverse;
	double fps, dref, dx, dl, dr, mdiff;
	int nref, nl, nr, nm, nfps;
	double pe, pe_n;
	int refbad;
};

static struct cs_field *cs_f;
static int cs_nf, cs_h[CS_FIELDS * 2];
static struct ang_mark cs_m[CS_MARKS];
static int cs_nm;
static int cs_done[CS_STAGES], cs_skip[CS_STAGES];
static long long cs_at[CS_STAGES];
static struct cs_cam cs_v[CS_STAGES];
static const int cs_cyc[2][2] = { { 2, 7 }, { 14, 19 } };

static int cs_idx(long long t)
{
	int i;

	for (i = cs_nm - 1; i >= 0; i--)
		if (cs_m[i].t <= t)
			return i;
	return -1;
}

static int cs_hold(long long t)
{
	int i = cs_idx(t);

	return i >= 0 && is(cs_m[i].phase, "hold") ? cs_m[i].stage : 0;
}

static void cs_add(struct ang_cell *c, int v)
{
	if (!c->n || v < c->lo)
		c->lo = v;
	if (!c->n || v > c->hi)
		c->hi = v;
	c->n++;
	c->sum += v;
	c->last = v;
}

static void cs_fill(struct cs_field *f, int upto)
{
	int i;

	for (i = f->filled; i < upto && i < cs_nm; i++) {
		int s = cs_m[i].stage;

		if (f->seen && s > 0 && is(cs_m[i].phase, "hold") && !f->c[s].n)
			cs_add(&f->c[s], f->cur);
		f->filled = i + 1;
	}
}

static void cs_sample(char src, const char *name, int tol, long long t, int v, int carry)
{
	unsigned h = (unsigned char)src;
	const char *p;
	struct cs_field *f = NULL;
	int at = cs_idx(t);

	for (p = name; *p; p++)
		h = h * 31 + (unsigned char)*p;
	for (h %= CS_FIELDS * 2; cs_h[h]; h = (h + 1) % (CS_FIELDS * 2)) {
		struct cs_field *q = &cs_f[cs_h[h] - 1];

		if (q->src == src && !strcmp(q->name, name)) {
			f = q;
			break;
		}
	}
	if (!f) {
		if (cs_nf >= CS_FIELDS)
			return;
		cs_h[h] = cs_nf + 1;
		f = &cs_f[cs_nf++];
		snprintf(f->name, sizeof(f->name), "%s", name);
		f->src = src;
		f->tol = tol;
		f->carry = carry;
	}
	if (carry)
		cs_fill(f, at < 0 ? 0 : at);
	if (at >= 0 && cs_m[at].stage > 0 && is(cs_m[at].phase, "hold"))
		cs_add(&f->c[cs_m[at].stage], v);
	f->seen = 1;
	f->cur = v;
}

static void cs_payload(char src, const char *prefix, const unsigned char *b, int n, long long t)
{
	char name[40];
	int i;

	if (n > 32)
		n = 32;
	for (i = 0; i < n; i++) {
		snprintf(name, sizeof(name), "%s.b%d", prefix, i);
		cs_sample(src, name, 0, t, b[i], 1);
		if (i + 1 < n && i < 12) {
			snprintf(name, sizeof(name), "%s.be%d", prefix, i);
			cs_sample(src, name, 0, t, (b[i] << 8) | b[i + 1], 1);
			snprintf(name, sizeof(name), "%s.le%d", prefix, i);
			cs_sample(src, name, 0, t, b[i] | (b[i + 1] << 8), 1);
		}
	}
}

static double cs_mean(const struct cs_field *f, int s)
{
	return f->c[s].n ? f->c[s].sum / f->c[s].n : 0;
}

/* 0 none, 1 left above right, -1 left below right, -2 incomplete. */
static int cs_cycle(const struct cs_field *f, int base)
{
	double v[5], tol = f->tol, spread = 0, swing;
	int i;

	for (i = 0; i < 5; i++) {
		const struct ang_cell *c = &f->c[base + i];

		if (!cs_done[base + i] || !c->n)
			return -2;
		if (c->hi - c->lo > spread)
			spread = c->hi - c->lo;
		v[i] = cs_mean(f, base + i);
	}
	if (ang_abs(v[0] - v[2]) > tol || ang_abs(v[0] - v[4]) > tol || ang_abs(v[2] - v[4]) > tol)
		return 0;
	if (ang_abs(v[1] - v[0]) <= tol || ang_abs(v[3] - v[0]) <= tol || ang_abs(v[1] - v[3]) <= tol)
		return 0;
	swing = ang_abs(v[1] - v[0]) < ang_abs(v[3] - v[0]) ? ang_abs(v[1] - v[0]) : ang_abs(v[3] - v[0]);
	if (spread > tol + 0.5 * swing)
		return 0;
	return v[1] > v[3] ? 1 : -1;
}

/* A direction counts only when both cycles of one gear agree. */
static int cs_repeat(const struct cs_field *f, int gear)
{
	int a = cs_cycle(f, cs_cyc[gear][0]), b = cs_cycle(f, cs_cyc[gear][1]);

	if ((a == 1 || a == -1) && a == b)
		return a;
	if (a == -2 || b == -2)
		return -2;
	return 0;
}

static int cs_word(const char *line, const char *key, char *out, size_t n)
{
	char pat[24];
	const char *p;
	size_t len;

	snprintf(pat, sizeof(pat), " %s=", key);
	p = strstr(line, pat);
	out[0] = 0;
	if (!p)
		return 0;
	p += strlen(pat);
	len = strcspn(p, " \r\n");
	if (len >= n)
		return 0;
	memcpy(out, p, len);
	out[len] = 0;
	return 1;
}

static double cs_avg(double sum, int n)
{
	return n ? sum / n / 10.0 : -1;
}

static int cs_ok(int gear)
{
	int s, b = cs_cyc[gear][0];

	for (s = b; s < b + 10; s++)
		if (!cs_done[s])
			return 0;
	return 1;
}

/* Video check against the fixed baseline image. 1 repeated change,
 * 0 fixed, -1 not enough video. */
static int cs_video(int gear, int *dir)
{
	const struct cs_cam *base = &cs_v[cs_cyc[gear][0] - 1];
	double floor_v, peak_c = 0, d[2][5];
	int k, i;

	*dir = 0;
	if (!base->nref || !cs_ok(gear))
		return -1;
	floor_v = cs_avg(base->dref, base->nref);
	for (k = 0; k < 2; k++)
		for (i = 0; i < 5; i++) {
			const struct cs_cam *c = &cs_v[cs_cyc[gear][k] + i];

			if (!c->nref || c->refbad)
				return -1;
			d[k][i] = cs_avg(c->dref, c->nref);
			if (!(i & 1) && d[k][i] > peak_c)
				peak_c = d[k][i];
		}
	if (peak_c > floor_v)
		floor_v = peak_c;
	for (k = 0; k < 2; k++)
		for (i = 1; i < 5; i += 2)
			if (d[k][i] < floor_v * 2 + 1.0)
				return 0;
	{
		/* The second turn of each side must look like the first of that side. */
		const struct cs_cam *l = &cs_v[cs_cyc[gear][1] + 1], *r = &cs_v[cs_cyc[gear][1] + 3];
		double l1, r1;

		if (!l->nl || !l->nr || !r->nl || !r->nr)
			return -1;
		if (cs_avg(l->dl, l->nl) >= cs_avg(l->dr, l->nr) || cs_avg(r->dr, r->nr) >= cs_avg(r->dl, r->nl))
			return 0;
		l1 = cs_v[cs_cyc[gear][0] + 1].dx / cs_v[cs_cyc[gear][0] + 1].nref -
		     cs_v[cs_cyc[gear][0] + 3].dx / cs_v[cs_cyc[gear][0] + 3].nref;
		r1 = l->dx / l->nref - r->dx / r->nref;
		if (l1 > 10 && r1 > 10)
			*dir = -1;
		else if (l1 < -10 && r1 < -10)
			*dir = 1;
	}
	return 1;
}

static const char *cs_label(int v)
{
	return v == 1 ? "repeated/left-higher" : v == -1 ? "repeated/left-lower" : v == -2 ? "incomplete" : "none";
}

/* --camsteer-report ROOT NAME reads ROOT/camsteer-NAME and writes
 * report.txt and summary.txt there. */
static int camsteer_report(const char *root, const char *name)
{
	char dir[300], path[400], line[1024];
	FILE *fp, *out, *sum;
	long long t;
	int i, s, g, cmd_n[256] = { 0 };
	int frames = 0, redacted = 0, inputs = 0, canf = 0, mux = -1, pull = -1;
	int pe_lo = 2, pe_hi = -1, cam_frames = 0, any_lock = 0, losses = 0, was = 0, snaps = 0;
	int rep[2] = { 0 }, both = 0, conflict = 0, listed = 0;
	int vid[2], vdir[2];
	char want[2][3][16];
	double fps_sum = 0;
	int fps_n = 0;
	static const char *gname[2] = { "park", "reverse" };

	if (!is(name, "park") && !is(name, "reverse") && !is(name, "combined"))
		return 1;
	snprintf(dir, sizeof(dir), "%s/camsteer-%s", root, name);
	snprintf(path, sizeof(path), "%s/angle-signals.log", dir);
	fp = fopen(path, "r");
	if (!fp)
		return 1;
	cs_f = calloc(CS_FIELDS, sizeof(*cs_f));
	if (!cs_f)
		return 1;
	for (g = 0; g < 2; g++) {
		snprintf(want[g][0], 16, "c%d", cs_cyc[g][0] - 1);
		snprintf(want[g][1], 16, "l%d", cs_cyc[g][0] + 1);
		snprintf(want[g][2], 16, "r%d", cs_cyc[g][0] + 3);
	}
	while (fgets(line, sizeof(line), fp)) {
		struct ang_mark m;
		int seq;

		if (line[0] != 'S' || cs_nm >= CS_MARKS ||
		    sscanf(line, "S %lld %d %d %11s %11s %11s", &m.t, &seq, &m.stage, m.phase, m.gear, m.wheel) != 6 ||
		    m.stage < 0 || m.stage >= CS_STAGES)
			continue;
		cs_m[cs_nm++] = m;
		if (is(m.phase, "hold"))
			cs_at[m.stage] = m.t;
		if (is(m.phase, "done"))
			cs_done[m.stage] = 1;
		if (is(m.phase, "skip")) {
			cs_skip[m.stage] = 1;
			cs_done[m.stage] = 0;
		}
	}
	rewind(fp);
	while (fgets(line, sizeof(line), fp)) {
		char nm[40], w[20];

		if (sscanf(line + 1, "%lld", &t) != 1)
			continue;
		s = cs_hold(t);
		if (line[0] == 'G' && strstr(line, " pe=0x")) {
			long pe = ang_kv(line, "pe", 0), pf = ang_kv(line, "pf", 0), adc = ang_kv(line, "adc", -1);
			int v = (int)ang_kv(line, "pe11", 0);

			mux = (int)ang_kv(line, "mux", -1);
			pull = (int)ang_kv(line, "pull", -1);
			if (mux == 0) {
				if (v < pe_lo)
					pe_lo = v;
				if (v > pe_hi)
					pe_hi = v;
				if (s) {
					cs_v[s].pe += v;
					cs_v[s].pe_n++;
					cs_v[s].reverse += !v;
				}
			}
			for (i = 0; i <= 12; i++) {
				if (i == 7 || i == 8 || i == 11)
					continue;
				snprintf(nm, sizeof(nm), "PE%d", i);
				cs_sample('G', nm, 0, t, (int)((pe >> i) & 1), 0);
			}
			for (i = 4; i <= 5; i++) {
				snprintf(nm, sizeof(nm), "PF%d", i);
				cs_sample('G', nm, 0, t, (int)((pf >> i) & 1), 0);
			}
			if (adc >= 0)
				cs_sample('G', "LRADC", 3, t, (int)adc, 0);
		} else if (line[0] == 'C') {
			int fr = (int)ang_kv(line, "frames", -1), lock = (int)ang_kv(line, "lock", -1);
			long fps = ang_kv(line, "fps10", 0);
			struct cs_cam *c;
			long val;

			if (fr <= 0 || lock == 0) {
				if (was)
					losses++;
				if (s && was)
					cs_v[s].lost = 1;
				was = 0;
				if (fr > 0)
					cam_frames = fr;
				if (s)
					cs_v[s].samples++;
				continue;
			}
			was = 1;
			any_lock++;
			cam_frames = fr;
			snaps = (int)ang_kv(line, "snaps", 0);
			if (fps > 0) {
				fps_sum += fps;
				fps_n++;
			}
			if (!s)
				continue;
			c = &cs_v[s];
			c->samples++;
			c->locked++;
			c->shown += ang_kv(line, "display", 0) == 1;
			if (fps > 0) {
				c->fps += fps;
				c->nfps++;
			}
			val = ang_kv(line, "mdiff", -1);
			if (val >= 0) {
				c->mdiff += val;
				c->nm++;
			}
			g = s >= 12 && s < 24 ? 1 : 0;
			val = ang_kv(line, "dref", -1);
			if (cs_word(line, "cref", w, sizeof(w)) && is(w, want[g][0]) && val >= 0) {
				c->dref += val;
				c->dx += ang_kv(line, "dx", 0);
				c->nref++;
				val = ang_kv(line, "dl", -1);
				if (val >= 0 && cs_word(line, "lref", w, sizeof(w)) && is(w, want[g][1])) {
					c->dl += val;
					c->nl++;
				}
				val = ang_kv(line, "dr", -1);
				if (val >= 0 && cs_word(line, "rref", w, sizeof(w)) && is(w, want[g][2])) {
					c->dr += val;
					c->nr++;
				}
			}
		} else if (line[0] == 'E') {
			inputs++;
		} else if (line[0] == 'N') {
			char dev[20], hex[40] = "";
			unsigned id;
			unsigned char b[8];

			canf++;
			if (sscanf(line, "N %lld %19s %x %39s", &t, dev, &id, hex) >= 3) {
				snprintf(nm, sizeof(nm), "%s:%x", dev, id);
				cs_payload('N', nm, b, ang_bytes(hex, b, 8), t);
			}
		}
	}
	fclose(fp);
	for (s = 1; s < CS_STAGES; s++)
		if (cs_v[s].lost || (cs_v[s].samples && cs_v[s].locked < cs_v[s].samples))
			cs_v[s].refbad = 1;

	snprintf(path, sizeof(path), "%s/angle-mcu.log", dir);
	fp = fopen(path, "r");
	while (fp && fgets(line, sizeof(line), fp)) {
		unsigned cmd, len;
		char hex[256], pre[16];
		unsigned char b[96];

		if (sscanf(line, "T %lld %x %u %255s", &t, &cmd, &len, hex) != 4 || cmd > 255)
			continue;
		frames++;
		cmd_n[cmd]++;
		if (is(hex, "redacted")) {
			redacted++;
			continue;
		}
		/* Button and remote mapping reports are not steering evidence. */
		if (ang_excluded(cmd) || cmd == 0x10 || cmd == 0x11 || cmd == 0x13 || cmd == 0x1c)
			continue;
		snprintf(pre, sizeof(pre), "rx%02x", cmd);
		cs_payload('M', pre, b, ang_bytes(hex, b, 96), t);
	}
	if (fp)
		fclose(fp);
	for (i = 0; i < cs_nf; i++)
		if (cs_f[i].carry)
			cs_fill(&cs_f[i], cs_nm);
	for (g = 0; g < 2; g++)
		vid[g] = cs_video(g, &vdir[g]);

	snprintf(path, sizeof(path), "%s/report.txt", dir);
	out = fopen(path, "w");
	snprintf(path, sizeof(path), "%s/summary.txt", dir);
	sum = fopen(path, "w");
	if (!out || !sum)
		return 1;
	fprintf(out, "CAMERA AND STEERING REPORT %s\n\nPROMPTED WINDOWS\n", name);
	for (s = 1; s < CS_STAGES; s++) {
		const struct ang_mark *m = NULL;
		const struct cs_cam *c = &cs_v[s];

		for (i = 0; i < cs_nm; i++)
			if (cs_m[i].stage == s) {
				m = &cs_m[i];
				break;
			}
		if (!m)
			continue;
		fprintf(out, "  %2d t=%lld gear=%s prompt=%s %s pe11=%.2f locked=%d/%d shown=%d fps=%.1f "
			"frame_change=%.1f vs_fixed=%.1f change_x=%.0f vs_left=%.1f vs_right=%.1f\n",
			s, cs_at[s] ? cs_at[s] : m->t, m->gear, m->wheel,
			cs_done[s] ? "recorded" : cs_skip[s] ? "skipped" : "missing",
			c->pe_n ? c->pe / c->pe_n : -1.0, c->locked, c->samples, c->shown,
			cs_avg(c->fps, c->nfps), cs_avg(c->mdiff, c->nm), cs_avg(c->dref, c->nref),
			c->nref ? c->dx / c->nref : 0.0, cs_avg(c->dl, c->nl), cs_avg(c->dr, c->nr));
	}
	fprintf(out, "\nMEASURED SIGNALS\ncamera frames=%d locked_samples=%d video_losses=%d fps=%.1f saved_images=%d\n",
		cam_frames, any_lock, losses, cs_avg(fps_sum, fps_n), snaps);
	fprintf(out, "pe11 mux=%d pull=%d low=%d high=%d\n", mux, pull, pe_hi < 0 ? -1 : pe_lo, pe_hi);
	fprintf(out, "mcu_rx frames=%d redacted=%d inputs=%d can_frames=%d mcu_tx=0\n ", frames, redacted, inputs, canf);
	for (i = 0; i < 256; i++)
		if (cmd_n[i])
			fprintf(out, " 0x%02x=%d", i, cmd_n[i]);
	fputc('\n', out);

	fprintf(out, "\nREPEATED SIGNAL CANDIDATES\n");
	{
		char last[40] = "";
		int run = 0;

		for (i = 0; i < cs_nf; i++) {
			struct cs_field *f = &cs_f[i];
			int a = cs_repeat(f, 0), b = cs_repeat(f, 1);
			int ha = a == 1 || a == -1, hb = b == 1 || b == -1;
			char pre[40], *dot;

			if (!ha && !hb)
				continue;
			rep[0] += ha;
			rep[1] += hb;
			both += ha && hb && a == b;
			conflict += ha && hb && a != b;
			snprintf(pre, sizeof(pre), "%s", f->name);
			dot = strchr(pre, '.');
			if (dot)
				*dot = 0;
			if (!is(pre, last)) {
				snprintf(last, sizeof(last), "%s", pre);
				run = 0;
			}
			if (++run > 3 || ++listed > 24)
				continue;
			fprintf(out, "  %s park=%s reverse=%s\n", f->name, cs_label(a), cs_label(b));
			for (g = 0; g < 2; g++) {
				int k;

				if ((g ? hb : ha) == 0)
					continue;
				for (k = 0; k < 2; k++) {
					int q = cs_cyc[g][k];

					fprintf(out, "    %s%d %.1f %.1f %.1f %.1f %.1f\n", gname[g], k + 1, cs_mean(f, q),
						cs_mean(f, q + 1), cs_mean(f, q + 2), cs_mean(f, q + 3), cs_mean(f, q + 4));
				}
			}
		}
	}
	if (!listed)
		fprintf(out, "  none\n");

	fprintf(out, "\nDRIVER OBSERVATIONS\n");
	snprintf(path, sizeof(path), "%s/angle-answers.log", dir);
	fp = fopen(path, "r");
	while (fp && fgets(line, sizeof(line), fp))
		fprintf(out, "  %s", line);
	if (fp)
		fclose(fp);

	/* Reverse evidence comes from the PE11 pin level alone. */
	{
		int rev = 0, back = 0, park_low = 0;

		for (s = 13; s < 24; s++)
			rev |= cs_v[s].reverse > 0;
		for (s = 1; s < 12; s++)
			park_low |= cs_v[s].reverse > 0;
		back = cs_v[24].pe_n && cs_v[24].pe / cs_v[24].pe_n > 0.5;
		fprintf(sum, "VIDEO: %s\n", any_lock ? (losses ? "SEEN WITH LOSSES" : "SIGNAL PRESENT") : "NO VIDEO SIGNAL");
		fprintf(sum, ">FRAMES %d  FPS %.1f  LOSSES %d\n", cam_frames, any_lock ? cs_avg(fps_sum, fps_n) : 0.0, losses);
		fprintf(sum, "REVERSE INPUT: %s\n",
			mux != 0 ? "PE11 NOT IN INPUT MODE" :
			park_low ? "PE11 LOW IN PARK" :
			!is(name, "reverse") && !is(name, "combined") ? (pe_lo == 0 ? "PE11 WENT LOW" : "NO REVERSE EVENT") :
			!rev ? "NO REVERSE EVENT" : back ? "PE11 LOW IN REVERSE AND HIGH AGAIN IN PARK" : "PE11 LOW IN REVERSE");
		fprintf(sum, ">PE11 MUX=%d PULL=%d\n", mux, pull);
	}
	for (g = 0; g < 2; g++) {
		const char *up = g ? "REVERSE" : "PARK";

		if (is(name, "park") && g)
			continue;
		if (is(name, "reverse") && !g)
			continue;
		fprintf(sum, "%s SIGNAL: %s\n", up,
			rep[g] ? "REPEATED CANDIDATE FIELD" : cs_ok(g) ? "NO ANGLE DATA" : "INCOMPLETE");
		fprintf(sum, "%s VIDEO CHANGE: %s\n", up,
			vid[g] == 1 ? "REPEATED CHANGE WITH TURNS" : vid[g] == 0 ? "NO REPEATED CHANGE" : "NOT MEASURED");
		fprintf(sum, ">%s DIRECTION: %s\n", up,
			rep[g] ? "CANDIDATE FIELD DIRECTION REPEATED" :
			vdir[g] ? "VIDEO CHANGE SIDE REPEATED" : "UNKNOWN");
	}
	if (is(name, "combined"))
		fprintf(sum, "PARK AND REVERSE: %s\n",
			both ? "SAME CANDIDATE IN BOTH" : conflict ? "CONFLICTING" :
			rep[1] ? "CANDIDATE IN REVERSE ONLY" : rep[0] ? "CANDIDATE IN PARK ONLY" :
			"NO REPEATED SIGNAL IN EITHER");
	fprintf(sum, "DECODED STEERING ANGLE: NONE\n");
	fprintf(sum, ">MCU RX FRAMES %d\n", frames);
	fclose(sum);
	fprintf(out, "\nFINDINGS\n");
	snprintf(path, sizeof(path), "%s/summary.txt", dir);
	fp = fopen(path, "r");
	while (fp && fgets(line, sizeof(line), fp))
		fputs(line[0] == '>' ? line + 1 : line, out);
	if (fp)
		fclose(fp);
	fprintf(out, "\nVideo change is a numeric luma difference from the fixed baseline image.\n"
		"It is not a steering angle. Candidate fields are correlations only.\n"
		"PE11, button reports, the logo and prompt timing are not steering evidence.\n");
	fclose(out);
	free(cs_f);
	return 0;
}

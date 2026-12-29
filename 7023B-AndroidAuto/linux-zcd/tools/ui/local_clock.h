/* Calendar time for display only. No RTC, MCU or system clock writes.
 * Phone bridge: atomically replace /tmp/zcd-ui/phone-time with
 * "UTC_seconds offset_minutes_at_sample radio_monotonic_ms".
 * Priority: verified phone time, then a valid MCU calendar, then manual.
 * MCU year 2020 is rejected. No fabricated Android Auto timestamps. */
static long long phone_wall, phone_stamp = -1;

static int accept_time(const char *line, long long now)
{
	long long utc, ms;
	int zone;
	char extra;

	if (sscanf(line, "%lld %d %lld %c", &utc, &zone, &ms, &extra) != 3 ||
	    utc < 1704067200LL || utc > 2145916799LL || zone < -720 || zone > 840 ||
	    ms < 0 || ms <= phone_stamp || ms > now || now - ms > 10000)
		return 0;
	phone_wall = utc + zone * 60;
	phone_stamp = ms;
	return 1;
}

static void apply_wall(struct hw *h, long long wall, int kind)
{
	struct tm t;
	time_t ts = (time_t)wall;

	if (wall < 946684800LL || wall > 2147483647LL || !gmtime_r(&ts, &t)) {
		h->clock_kind = 0;
		h->have_clock = 0;
		return;
	}
	h->year = t.tm_year + 1900;
	h->month = t.tm_mon + 1;
	h->day = t.tm_mday;
	h->hour = t.tm_hour;
	h->minute = t.tm_min;
	h->second = t.tm_sec;
	h->clock_kind = kind;
	h->have_clock = 1;
}

static void display_time(struct hw *h, long long now)
{
	if (phone_stamp >= 0 && now >= phone_stamp) {
		apply_wall(h, phone_wall + (now - phone_stamp) / 1000, 2);
		return;
	}
	h->clock_kind = h->have_clock ? 1 : 0;
}

static void refresh_time(void)
{
	static long long next;
	long long now = mono_ms();

	if (!g_host && now >= next) {
		next = now + 1000;
		FILE *fp = fopen("/tmp/zcd-ui/phone-time", "r");
		if (fp) {
			char line[100];
			if (fgets(line, sizeof line, fp) && strchr(line, '\n'))
				accept_time(line, now);
			fclose(fp);
		}
	}
	display_time(&g_hw, now);
}

/* Who you are, and what the computer is made of. */
#include "realm.h"
#include <dirent.h>
#include <limits.h>
#include <sys/statvfs.h>
#include <sys/utsname.h>

static double file_num(const char *path, const char *key) { FILE *f = fopen(path, "r"); char l[256]; double v = 0; while (f && fgets(l, sizeof l, f)) if (!strncmp(l, key, strlen(key))) { v = atof(l + strlen(key)); break; } if (f) fclose(f); return v; }
static void hearts(int x, int y, float v, int n, float in) {
	int half = (int)(v * n * 2 + .5f);
	for (int i = 0; i < n; i++) { float a = ease(in * 2.5f - i * .12f); put(x + i * 2, y, half > i * 2 + 1 ? 0x2665 : half == i * 2 + 1 ? 0x2665 : 0x2661, dimmed(half > i * 2 + 1 ? 0xff4a5a : half == i * 2 + 1 ? 0x9a3844 : 0x6a4048, a)); }
}
SPELL(hero, 100, "hero", "Your character, and what this computer is made of") {
	const char *call = json_str(journal(), "calling", ""); char path[80]; snprintf(path, sizeof path, "heroes/%.40s", *call ? call : "ranger");
	Book *b = book(path); if (!b) b = book("heroes/ranger");
	char calling[24]; snprintf(calling, sizeof calling, "%.20s", call); if (*calling >= 'a' && *calling <= 'z') *calling -= 32;
	Art *me = pose(b, "portrait"); bool face = me && cols >= 74;
	int into, of, lvl = hero_level(&into, &of), x = face ? me->w + 6 : 2, w = MIN(cols - 1, x + 52);
	canvas(w, 15);
	/* what there is to tell */
	struct utsname u; uname(&u); struct statvfs v = { 0 }; statvfs(home_dir, &v); double up = 0, load = 0; FILE *f = fopen("/proc/uptime", "r"); if (f) { if (fscanf(f, "%lf", &up) != 1) up = 0; fclose(f); }
	f = fopen("/proc/loadavg", "r"); if (f) { if (fscanf(f, "%lf", &load) != 1) load = 0; fclose(f); }
	int cores = 0; f = fopen("/proc/cpuinfo", "r"); char l[256], cpu[80] = ""; while (f && fgets(l, sizeof l, f)) if (!strncmp(l, "model name", 10)) { cores++; char *c = strchr(l, ':'); if (c && !*cpu) { c[strcspn(c, "\n")] = 0; clean(cpu, sizeof cpu, c + 2); } } if (f) fclose(f);
	for (char *c; (c = strstr(cpu, "(R)")) || (c = strstr(cpu, "(TM)"));) memmove(c, strchr(c, ')') + 1, strlen(strchr(c, ')') + 1) + 1);
	if (strstr(cpu, " CPU")) *strstr(cpu, " CPU") = 0; 
	if (strstr(cpu, " with ")) *strstr(cpu, " with ") = 0;
	double mem = file_num("/proc/meminfo", "MemTotal:") * 1024, left = file_num("/proc/meminfo", "MemAvailable:") * 1024; int packs = 0; DIR *d = opendir("/var/lib/pacman/local"); while (d && readdir(d)) packs++; if (d) closedir(d);
	double disk = (double)v.f_blocks * v.f_frsize, room = (double)v.f_bavail * v.f_frsize; char pal[80]; companion(pal, sizeof pal);
	char quests[64]; int open = 0; for (Json *q = json_get(journal(), "quests") ? json_get(journal(), "quests")->kid : NULL; q; q = q->next) open += !json_num(q, "done", 0);
	snprintf(quests, sizeof quests, open == 1 ? "one quest" : "%d quests", open);
	char awake[48]; int m = up / 60; if (m >= 1440) snprintf(awake, sizeof awake, "%d d %d h", m / 1440, m % 1440 / 60); else snprintf(awake, sizeof awake, "%d h %d min", m / 60, m % 60);
	bool moves = motion() && H < rows; if (moves) stage_here();
	for (double t0 = now(), t = 0;; t = (now() - t0) / 1.1) {
		if (t > 1 || !moves || typed()) t = 1;
		wipe(); float a = ease(t * 1.6f), fill = ease(t * 1.3f - .2f);
		if (face) {           /* the portrait comes up out of the dark, from the feet */
			stamp(me, 2, 2, false, 1);
			for (int y = 0; y < me->h; y++) for (int i = 0; i < me->w; i++) { Cell *c = &cv[(y + 2) * W + i + 2]; float s = a * (me->h + 4) - (me->h - y); if (s < 0) c->ch = ' '; else if (s < 1.5f && c->ch != ' ') c->fg = mix(0xffffff, th.spell, s / 2); else c->fg = mix(th.bg, c->fg, MIN(1, .5f + s * .2f)); }
			for (int i = 0; i < me->w; i++) put(2 + i, me->h + 2, 0x2500, mix(th.bg, th.edge, a * (1 - fabsf(2.f * i / me->w - 1))));
		}
		int k = bold(x, 1, dimmed(th.accent, a), "%s", hero_name()); text(x + k + 2, 1, dimmed(th.dim, a), "Level %d %s%s%s", lvl, hero_rank(lvl), *calling ? ", " : "", calling);
		for (int i = 0; i < W - x - 1; i++) put(x + i, 2, 0x2500, mix(th.bg, th.edge, a * (1 - i / (float)(W - x))));
		int bar = MIN(28, W - x - 24);
		text(x, 3, dimmed(th.dim, a), "Health"); hearts(x + 9, 3, 1 - MIN(1, load / MAX(1, cores)), 10, t); text(x + 32, 3, dimmed(th.dim, .8f * a), "%d%% rested", (int)(100 - 100 * MIN(1, load / MAX(1, cores))));
		text(x, 4, dimmed(th.dim, a), "Mana"); gauge(x + 9, 4, bar, fill * left / MAX(1, mem), 0x4f8fe0, mix(th.bg, 0x4f8fe0, .16f)); text(x + 10 + bar, 4, dimmed(th.dim, .8f * a), "%s free", size_of(left));
		text(x, 5, dimmed(th.dim, a), "Level"); gauge(x + 9, 5, bar, fill * into / MAX(1, of), th.spell, mix(th.bg, th.spell, .16f)); text(x + 10 + bar, 5, dimmed(th.dim, .8f * a), "%d of %d", into, of);
		struct { const char *k; char v[96]; } R[8]; int r = 0; memset(R, 0, sizeof R);
		#define ROW(key, ...) (R[r].k = key, snprintf(R[r++].v, sizeof R[0].v, __VA_ARGS__))
		ROW("Realm", "%s", *world_name ? world_name : world_id); ROW("Heart", "%s, %d cores", *cpu ? cpu : u.machine, MAX(1, cores)); ROW("Soul", "%s %s", u.sysname, u.release);
		ROW("Bags", "%s free of %s", size_of(room), size_of(disk)); ROW("Tomes", "%d packages", MAX(0, packs - 3)); ROW("Awake", "%s", awake); ROW("Beside you", "%s", pal); ROW("Ahead", "%s, %d of 3 bounties done", quests, MIN(3, json_len(json_get(json_get(journal(), "bounty"), "paid"))));
		for (int i = 0; i < r; i++) { float q = ease(t * 2.2f - .5f - i * .1f); text(x, 7 + i - (i > 7), dimmed(th.accent2, q), "%s", R[i].k); char s[100]; clean(s, sizeof s, R[i].v); if (wide(s) > W - x - 13) s[MAX(0, W - x - 13)] = 0; text(x + 12, 7 + i, dimmed(th.text, q), "%s", s); }
		if (t >= 1) break;
		show(); rest(33);
	}
	if (moves) { show(); curtain(); } else print_canvas();
	return 0;
}

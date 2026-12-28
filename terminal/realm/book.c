/* The spellbook: every spell there is, on two pages. */
#include "realm.h"
#include <dirent.h>
#include <limits.h>
#include <sys/stat.h>

struct entry { char name[40], use[80], hint[120]; int order; };
static struct entry *all; static int n;
static void note(const char *name, const char *use, const char *hint, int order) { all = realloc(all, (n + 1) * sizeof *all); struct entry *e = &all[n++]; clean(e->name, sizeof e->name, name); clean(e->use, sizeof e->use, use); clean(e->hint, sizeof e->hint, hint); e->order = order; }
/* yours: any program in ~/.config/mosslight/terminal/spells, with a line "# hint: ..." near its top */
static int by_name(const void *a, const void *b) { return strcmp(((const struct entry *)a)->name, ((const struct entry *)b)->name); }
static void yours(void) {
	char d[PATH_MAX + 64], f[PATH_MAX + 400], l[256]; snprintf(d, sizeof d, "%s/.config/mosslight/terminal/spells", home_dir);
	DIR *dir = opendir(d); if (!dir) return;
	int from = n;
	for (struct dirent *e; (e = readdir(dir));) {
		struct stat st; snprintf(f, sizeof f, "%s/%s", d, e->d_name); if (e->d_name[0] == '.' || stat(f, &st) || !S_ISREG(st.st_mode) || !(st.st_mode & 0100)) continue;
		char hint[120] = "Your own", use[80]; snprintf(use, sizeof use, "%.70s", e->d_name); FILE *q = fopen(f, "r");
		for (int i = 0; q && i < 8 && fgets(l, sizeof l, q); i++) { char *h = strstr(l, "hint:"); if (h) { h += 5 + strspn(h + 5, " "); h[strcspn(h, "\n")] = 0; snprintf(hint, sizeof hint, "%.110s", h); } }
		if (q) fclose(q);
		note(e->d_name, use, hint, 900);
	}
	closedir(dir); if (n > from) qsort(all + from, n - from, sizeof *all, by_name);
}

SPELL(names, 0, "", "") { for (struct spell *s = spells; s; s = s->next) if (s->order) puts(s->name); return 0; }

static const char *GROUP[] = { "", "On the road", "By the fire", "Adventures", "At the desk", "", "", "", "", "Your own" };
static int page(int x, int y, int w, int from, int to, float lit, bool out) {
	int y0 = y, g = -1;
	for (int i = from; i < to; i++) {
		struct entry *e = &all[i];
		if (e->order / 100 != g) { if (g >= 0) y++; g = e->order / 100; if (out) { int k = bold(x, y, dimmed(th.accent, lit), "%s", GROUP[g % 10]); for (int j = k + 1; j < w; j++) put(x + j, y, 0x2500, mix(th.bg, th.edge, lit * .7f * (1 - j / (float)w))); } y++; }
		if (out) { int k = bold(x + 1, y, dimmed(th.accent2, lit), "%s", e->name); const char *u = e->use + strlen(e->name); if (!strncmp(e->use, e->name, strlen(e->name)) && *u) text(x + 1 + k, y, dimmed(th.edge, lit), "%s", u); }
		y += 1 + para(x + 3, out ? y + 1 : -1, w - 4, dimmed(th.text, .8f * lit), e->hint);
	}
	return y - y0;
}
SPELL(spells, 490, "spells", "This book") {
	for (struct spell *s = spells; s; s = s->next) if (s->order) note(s->name, s->use, s->hint, s->order);
	yours();
	bool two = cols >= 84; int w = MIN(cols - 1, two ? 104 : 62), pw = two ? (w - 9) / 2 : w - 6, split = n, tall;
	if (two) { int best = 1 << 30; for (int i = 1; i < n; i++) if (all[i].order / 100 != all[i - 1].order / 100) { int a = page(0, 0, pw, 0, i, 0, false), b = page(0, 0, pw, i, n, 0, false); if (MAX(a, b) < best) { best = MAX(a, b); split = i; } } tall = best; } else tall = page(0, 0, pw, 0, n, 0, false);
	canvas(w, tall + 5); int mid = w / 2; rgb paper = mix(th.bg, 0x6a4a28, .22f);
	bool moves = motion() && H < rows; if (moves) stage_here();
	for (float t = moves ? 0 : 1;; t += .09f) {
		if (t > 1 || (moves && typed())) t = 1;
		wipe(); float open = ease(t); int half = MAX(2, (int)(mid * open));   /* the covers swing open */
		for (int y = 1; y < H - 1; y++) for (int x = mid - half; x <= mid + half && x < w; x++) { float d = two ? abs(x - mid) / (float)mid : .5f; back(x, y, mix(th.bg, paper, .45f + .55f * MIN(1, d * 3))); }
		for (int x = mid - half + 1; x < MIN(w - 1, mid + half); x++) { put(x, 0, '_', dimmed(th.edge, .9f)); put(x, H - 1, 0x203e, dimmed(th.edge, .9f)); }
		for (int y = 1; y < H - 1; y++) { put(mid - half, y, y == 1 ? '/' : y == H - 2 ? '\\' : '|', th.edge); put(MIN(w - 1, mid + half), y, y == 1 ? '\\' : y == H - 2 ? '/' : '|', th.edge); if (two) put(mid, y, y & 1 ? ':' : '|', dimmed(th.edge, .7f)); }
		float ink = MAX(0, t * 2 - 1);
		if (ink > 0) { page(3, 2, pw, 0, two ? split : n, ink, true); if (two) page(mid + 4, 2, pw, split, n, ink, true); }
		if (t >= 1) break;
		show(); rest(28);
	}
	if (moves) { show(); curtain(); } else print_canvas();
	return 0;
}

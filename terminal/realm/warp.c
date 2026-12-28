/*
 * The atlas: every folder you were in, in ~/.local/share/mosslight/atlas (visits, last, first, path).
 * arrive   the prompt casts it when you enter a folder; new places are a discovery
 * warp     goes back to one of them; termrc does the actual going
 */
#define _GNU_SOURCE
#include "realm.h"
#include <limits.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

typedef struct { double visits; long last, first; char *path; double score; } Place;
static Place *at; static int n;
static void open_atlas(void) {
	char f[PATH_MAX + 40], l[PATH_MAX + 80]; data_file(f, sizeof f, "atlas"); FILE *q = fopen(f, "r"); if (!q) return;
	while (n < 3000 && fgets(l, sizeof l, q)) { double v; long a, b; int k = 0; if (sscanf(l, "%lf %ld %ld %n", &v, &a, &b, &k) < 3 || l[k] != '/') continue; l[strcspn(l, "\n")] = 0; if (!(n & 63)) at = realloc(at, (n + 64) * sizeof *at); at[n++] = (Place){ v, a, b, strdup(l + k), 0 }; }
	fclose(q);
}
static void keep(void) {
	char f[PATH_MAX + 40], g[PATH_MAX + 60]; data_file(f, sizeof f, "atlas"); snprintf(g, sizeof g, "%s.%d", f, getpid()); FILE *q = fopen(g, "w"); if (!q) return;
	double all = 0; for (int i = 0; i < n; i++) all += at[i].visits;
	for (int i = 0; i < n; i++) { double v = all > 5000 ? at[i].visits * .9 : at[i].visits; if (n > 2000 && v < 1.5 && time(NULL) - at[i].last > 90 * 86400L) continue; fprintf(q, "%.1f %ld %ld %s\n", v, at[i].last, at[i].first, at[i].path); }
	if (fclose(q) || rename(g, f)) unlink(g);
}
static const char *leaf(const char *p) { const char *s = strrchr(p, '/'); return s && s[1] ? s + 1 : p; }
/* worth telling about: yours, not too deep, not the insides of a tool */
static bool worthy(const char *p) {
	size_t h = strlen(home_dir); if (!h || strncmp(p, home_dir, h) || p[h] != '/') return false;
	int deep = 0; for (const char *c = p + h; *c; c++) if (*c == '/') { deep++; if (c[1] == '.') return false; }
	return deep <= 4 && !strstr(p, "/node_modules") && !strstr(p, "/__pycache__") && !strstr(p, "/build/");
}
SPELL(arrive, 0, "", "") {
	if (argc < 2 || argv[1][0] != '/' || strchr(argv[1], '\n')) return 1;
	open_atlas(); long t = time(NULL); for (int i = 0; i < n; i++) if (!strcmp(at[i].path, argv[1])) { at[i].visits++; at[i].last = t; keep(); return 0; }
	int today = 0; for (int i = 0; i < n; i++) today += at[i].first / 86400 == t / 86400 && worthy(at[i].path);
	if (!(n & 63)) at = realloc(at, (n + 64) * sizeof *at);
	bool first = !n; at[n++] = (Place){ 1, t, t, argv[1], 0 }; keep(); if (!tty || first || !worthy(argv[1]) || !setting("termTales", true)) return 0;
	char s[300]; clean(s, sizeof s, leaf(argv[1])); canvas(cols - 1, 1); int k = 1; k += text(k, 0, 0xffe07a, "✦ ") ; k += text(k, 0, th.dim, "Discovered: "); k += bold(k, 0, th.accent, "%s", s);
	bool pays = today < 10; if (pays) { text(k + 2, 0, th.spell, "+3 xp"); tell("reward", "3", "0", "", NULL); }
	print_canvas(); return 0;
}

static int by_score(const void *a, const void *b) { double x = ((const Place *)a)->score, y = ((const Place *)b)->score; return (y > x) - (y < x); }
static bool fits(const char *path, char **words, int w) {   /* all words in this order, the last one in the last folder */
	const char *p = path; for (int i = 0; i < w; i++) { if (i == w - 1 && p < leaf(path)) p = leaf(path); p = strcasestr(p, words[i]); if (!p) return false; p += strlen(words[i]); } return true;
}
static void portal(int cx, int cy, float r, double t, float lit) {
	for (int y = cy - r - 1; y <= cy + r + 1; y++) for (int x = cx - 2 * r - 2; x <= cx + 2 * r + 2; x++) {
		float dx = (x - cx) / 2.f, dy = y - cy, d = sqrtf(dx * dx + dy * dy) / r; if (d > 1.12f) continue;
		float a = atan2f(dy, dx), v = .5f + .5f * sinf(a * 3 + d * 7 - t * 2.2f), rim = expf(-powf((d - .95f) * 9, 2)); v = v * d * .75f + rim * (.8f + .2f * sinf(a * 5 + t * 3)); if (v < .12f) continue;
		put(x, y, " .:-=+*#%@"[MIN(9, (int)(v * 10))], mix(th.bg, mix(th.spell, 0xffffff, MAX(0, v - .75f)), MIN(1, v * 1.3f) * lit));
	}
}
SPELL(warp, 160, "warp [NAME]", "Back to a folder you were in: a part of its name, or choose from a list") {
	open_atlas(); long t = time(NULL); char cwd[PATH_MAX]; if (!getcwd(cwd, sizeof cwd)) *cwd = 0;
	int m = 0; for (int i = 0; i < n; i++) { struct stat st; if (!strcmp(at[i].path, cwd) || !fits(at[i].path, argv + 1, argc - 1) || stat(at[i].path, &st) || !S_ISDIR(st.st_mode)) continue; long s = t - at[i].last; at[i].score = at[i].visits * (s < 3600 ? 4 : s < 86400 ? 2 : s < 604800 ? 1 : .4); at[m++] = at[i]; }
	n = m; if (n) qsort(at, n, sizeof *at, by_score);
	if (argc > 1) { if (n) { puts(at[0].path); return 0; } char s[200]; clean(s, sizeof s, argv[argc - 1]); fprintf(stderr, "You have not been anywhere called \"%s\" yet.\n", s); return 1; }
	if (!n) { fprintf(stderr, "No waystones yet. Walk around a little first (cd).\n"); return 1; }
	int was; if (!use_terminal(&was)) return 1;
	stage_full(); char q[64] = ""; int sel = 0, first = 0; double t0 = now(), going = 0; const char *to = NULL;
	for (int k = K_SIZE;; k = key(going ? 20 : unfocused ? 200 : 60)) {
		double T = now() - t0; char *w[8]; int ws = 0; char copy[64]; snprintf(copy, sizeof copy, "%s", q); for (char *p = strtok(copy, " "); p && ws < 8; p = strtok(NULL, " ")) w[ws++] = p;
		int hit[3000], hs = 0; for (int i = 0; i < n; i++) if (fits(at[i].path, w, ws)) hit[hs++] = i;
		if (!going) {
			if (k == K_ESC || k == K_GONE) break;
			if (k == K_UP) sel--; else if (k == K_DOWN || k == '\t') sel++; else if (k == '\n' && hs) { to = at[hit[MAX(0, MIN(hs - 1, sel))]].path; going = now(); if (!motion()) break; }
			else if ((k == 127 || k == 8) && *q) { q[strlen(q) - 1] = 0; sel = 0; } else if (k >= 32 && k < 127 && strlen(q) < sizeof q - 1) { q[strlen(q) + 1] = 0; q[strlen(q)] = k; sel = 0; }
			if (k == '\n') continue;
		}
		sel = MAX(0, MIN(hs - 1, sel)); wipe(); bool side = W >= 76; int px = side ? 17 : W / 2, x = side ? 36 : 3, h = MAX(1, (H - 7) / 2); float g = going ? (now() - going) / .38 : 0; if (g >= 1) break;
		if (sel < first) first = sel;
		if (sel >= first + h) first = sel - h + 1;
		if (!going) {
			bold(x, 1, th.accent, "Waystones"); text(x + 11, 1, th.dim, "%d", hs); put(x, 3, 0x276f, th.spell); text(x + 2, 3, th.text, "%s", q); if (fmod(T, 1.1) < .6) put(x + 2 + strlen(q), 3, 0x258f, th.accent); if (!*q) text(x + 4, 3, mix(th.bg, th.dim, .6f), "type to search");
			for (int i = first; i < MIN(hs, first + h); i++) { Place *p = &at[hit[i]]; int y = 5 + (i - first) * 2; bool on = i == sel; char s[300], z[PATH_MAX]; clean(s, sizeof s, leaf(p->path)); size_t hl = strlen(home_dir); bool hm = !strncmp(p->path, home_dir, hl) && p->path[hl] == '/'; char tmp[PATH_MAX + 4]; snprintf(tmp, sizeof tmp, "%s%s", hm ? "~" : "", hm ? p->path + hl : p->path); clean(z, sizeof z, tmp);
				text(x, y, on ? th.spell : mix(th.bg, th.edge, .6f), "%s", on ? "◆" : "◇"); int e = x + 2; e += (on ? bold : text)(e, y, on ? th.accent : th.text, "%s", s); text(e + 2, y, mix(th.bg, th.dim, .6f), "%s", ago(p->last)); text(x + 2, y + 1, mix(th.bg, th.dim, on ? .9f : .5f), "%s", z); }
			if (!hs) text(x, 5, th.dim, "Nowhere by that name.");
			text(x, H - 1, mix(th.bg, th.dim, .7f), "↑↓ choose    Enter go    Esc stay");
			if (side) portal(px, H / 2, MIN(7, H / 2 - 2), T, MIN(1, T * 2));
		} else { float r = MIN(7, H / 2 - 2); portal(px + (W / 2 - px) * ease(g), H / 2, r + ease(g) * W * .4f, T * 2, 1 - g * .5f); }
		show();
	}
	curtain(); if (!to) return 130;
	if (was >= 0) dup2(was, 1);
	puts(to); return 0;
}

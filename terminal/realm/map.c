/* The folder you are in, as the map of a dungeon: every folder is a room. */
#include "realm.h"
#include <dirent.h>
#include <strings.h>
#include <errno.h>
#include <limits.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

typedef struct { char name[256]; int rooms, things; time_t at; bool locked, camp; } Room;
static int by_name(const void *a, const void *b) { return strcasecmp(((const Room *)a)->name, ((const Room *)b)->name); }
static bool is_dir(const char *p, struct dirent *e) { if (e->d_type != DT_UNKNOWN) return e->d_type == DT_DIR; char f[PATH_MAX + 300]; struct stat st; snprintf(f, sizeof f, "%s/%s", p, e->d_name); return !lstat(f, &st) && S_ISDIR(st.st_mode); }

SPELL(map, 120, "map [FOLDER]", "The folder as a dungeon: rooms, doors and where the treasure is") {
	const char *dir = argc > 1 ? argv[1] : "."; DIR *d = opendir(dir); if (!d) { fprintf(stderr, "%s: %s\n", dir, strerror(errno)); return 1; }
	Room *r = NULL; int n = 0, things = 0, hidden = 0;
	for (struct dirent *e; (e = readdir(d));) {
		if (e->d_name[0] == '.') { hidden += strcmp(e->d_name, ".") && strcmp(e->d_name, ".."); continue; }
		if (!is_dir(dir, e)) { things++; continue; }
		r = realloc(r, (n + 1) * sizeof *r); Room *q = &r[n++]; memset(q, 0, sizeof *q); snprintf(q->name, sizeof q->name, "%s", e->d_name);
		char p[PATH_MAX + 300]; snprintf(p, sizeof p, "%s/%s", dir, e->d_name); struct stat st; if (!stat(p, &st)) q->at = st.st_mtime;
		DIR *s = opendir(p); if (!s) { q->locked = true; continue; }
		for (struct dirent *f; (f = readdir(s));) { if (!strcmp(f->d_name, ".git")) q->camp = true; if (f->d_name[0] == '.') continue; if (is_dir(p, f)) q->rooms++; else q->things++; }
		closedir(s);
	}
	closedir(d); if (n) qsort(r, n, sizeof *r, by_name);
	int w = MIN(cols - 1, 130), rw = 20, step = rw + 3, across = MAX(1, (w - 4) / step), most = MAX(1, (MAX(rows, 16) - 8) / 5) * across, seen_ = MIN(n, tty ? MAX(across, most) : n), lines = (seen_ + across - 1) / across, best = -1;
	for (int i = 0; i < n; i++) if (r[i].things && (best < 0 || r[i].things > r[best].things)) best = i;
	canvas(w, 1 + lines * 5 + (n > seen_ || hidden)); char real[PATH_MAX], here[PATH_MAX]; if (!realpath(dir, real)) snprintf(real, sizeof real, "%s", dir); const char *base = strrchr(real, '/'); clean(here, sizeof here, base && base[1] ? base + 1 : real);
	bool moves = motion() && H < rows; if (moves) stage_here();
	for (double t0 = now(), t = moves ? 0 : 1;; t = (now() - t0) / (.35 + .08 * lines)) {
		if (t > 1 || (moves && typed())) t = 1;
		wipe(); int k = 1; put(k, 0, 0x25c6, 0xffe07a); k += 2; k += bold(k, 0, th.accent, "%s", here); text(k + 1, 0, th.dim, "%d room%s, %d thing%s on the floor", n, n == 1 ? "" : "s", things, things == 1 ? "" : "s");
		rgb way = mix(th.bg, th.edge, .8f); float reach = t * (seen_ + 2);
		for (int l = 0; l < lines && seen_; l++) if (reach > l * across) { int to = 3 + l * 5; for (int y = l ? to - 5 : 1; y <= to; y++) put(1, y, y == to ? l == lines - 1 ? 0x2570 : 0x251c : 0x2502, way); put(2, to, 0x2500, way); }   /* the stairs down the left side */
		for (int i = 0; i < seen_; i++) {
			float in = ease(reach - i); if (in <= 0) break;
			Room *q = &r[i]; int x = 3 + i % across * step, y = 1 + i / across * 5; bool now_ = time(NULL) - q->at < 86400, old = time(NULL) - q->at > 365 * 86400L; rgb c = q->locked ? th.danger : i == best ? 0xf3cf5c : old ? mix(th.bg, th.edge, .6f) : th.edge; c = dimmed(c, in);
			frame(x, y, rw, 5, c, NONE); put(x, y + 2, i % across ? 0x2524 : 0x2561, c); if (i % across != across - 1 && i + 1 < seen_ && reach > i + 1) { put(x + rw - 1, y + 2, 0x251c, c); for (int j = 0; j < step - rw; j++) put(x + rw + j, y + 2, 0x2500, way); }
			char s[300]; clean(s, sizeof s, q->name); bold(x + 2, y + 1, dimmed(q->locked ? th.dim : th.accent2, in), "%s", s); if (wide(s) > rw - 4) { put(x + rw - 3, y + 1, 0x2026, dimmed(th.accent2, in)); put(x + rw - 2, y + 1, ' ', 0); for (int j = x + rw; j < W; j++) put(j, y + 1, ' ', 0); put(x + rw - 1, y + 1, 0x2502, c); }
			int m = x + 2; rgb g = dimmed(th.dim, in * .85f); if (q->locked) text(m, y + 2, dimmed(th.danger, in), "locked"); else if (!q->rooms && !q->things) text(m, y + 2, g, "empty"); else { if (q->rooms) m += text(m, y + 2, g, "%d room%s", q->rooms, q->rooms == 1 ? "" : "s") + 1; if (q->things) text(m, y + 2, g, m > x + 2 && q->rooms * 1000 + q->things > 99999 ? "+" : "%d thing%s", q->things, q->things == 1 ? "" : "s"); for (int j = x + rw; j < W && !(i % across != across - 1); j++) put(j, y + 2, ' ', 0); put(x + rw - 1, y + 2, i % across != across - 1 && i + 1 < seen_ ? 0x251c : 0x2502, c); }
			m = x + 2; if (i == best) m += text(m, y + 3, dimmed(0xf3cf5c, in), "▣ hoard") + 1; if (q->camp) m += text(m, y + 3, dimmed(th.spell, in), "⚑ camp") + 1; if (now_ && m < x + 13) m += text(m, y + 3, dimmed(0xffffff, in), "✦ new"); else if (old && m == x + 2) text(m, y + 3, dimmed(th.dim, in * .6f), "cobwebs");
		}
		if (n > seen_) text(3, H - 1, th.dim, "... and %d more room%s further in", n - seen_, n - seen_ == 1 ? "" : "s"); else if (hidden) text(3, H - 1, mix(th.bg, th.dim, .7f), hidden == 1 ? "Something is hidden here." : "%d things are hidden here.", hidden);
		if (t >= 1) break;
		show(); rest(30);
	}
	if (moves) { show(); curtain(); } else print_canvas();
	return 0;
}

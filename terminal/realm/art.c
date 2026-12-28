#include "realm.h"
#include <dirent.h>
#include <limits.h>
#include <unistd.h>

struct theme th = { 0xedb54a, 0x8fb567, 0x8c6a38, 0xc6b48f, 0xf5e9cd, 0xe0604a, 0x000000, 0xb98cff };
char root_dir[PATH_MAX], home_dir[PATH_MAX], world_name[96] = "Somewhere", sky_time[12] = "auto";
static char world_dir[PATH_MAX], world_tags[160];
const rgb rarity[6] = { 0x9d9d9d, 0xf2ece0, 0x4fd35a, 0x4a9dff, 0xb668ff, 0xff9a2e };
const char *const rarity_name[6] = { "Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary" };

/* the colours of the style, as bin/mosslight-theme wrote them */
__attribute__((constructor)) static void begin(void) {
	ssize_t n = readlink("/proc/self/exe", root_dir, sizeof root_dir - 1); if (n > 0) root_dir[n] = 0;
	for (int i = 0; i < 2; i++) { char *s = strrchr(root_dir, '/'); if (s) *s = 0; }
	snprintf(home_dir, sizeof home_dir, "%s", getenv("HOME") ? getenv("HOME") : "");
	char p[PATH_MAX + 64], l[1200]; snprintf(p, sizeof p, "%s/.config/mosslight/term.env", home_dir);
	FILE *f = fopen(p, "r"); if (!f) return;
	while (fgets(l, sizeof l, f)) {
		char k[16], v[1024]; if (sscanf(l, "ML_%15[A-Z]=\"%1023[^\"]\"", k, v) != 2) continue;
		int r, g, b; bool c = sscanf(v, "%d;%d;%d", &r, &g, &b) == 3; rgb x = (r & 255) << 16 | (g & 255) << 8 | (b & 255);
		struct { const char *k; rgb *to; } t[] = { { "A", &th.accent }, { "B", &th.accent2 }, { "E", &th.edge }, { "D", &th.dim }, { "T", &th.text }, { "R", &th.danger }, { "BG", &th.bg }, { "SPELL", &th.spell } };
		for (int i = 0; c && i < LEN(t); i++) if (!strcmp(k, t[i].k)) *t[i].to = x;
		if (!strcmp(k, "PLACE")) snprintf(world_dir, sizeof world_dir, "%s", v);
		if (!strcmp(k, "TAGS")) snprintf(world_tags, sizeof world_tags, "%s", v);
		if (!strcmp(k, "NAME")) clean(world_name, sizeof world_name, v);
		if (!strcmp(k, "SKY")) snprintf(sky_time, sizeof sky_time, "%.11s", v);
	}
	fclose(f);
}

rgb ink(const char *w, rgb otherwise) {
	static const struct { char c; rgb v; } P[] = {
		{ 'r', 0xd8483c }, { 'o', 0xe8873a }, { 'y', 0xf3cf5c }, { 'g', 0x5fb35a }, { 'b', 0x4f8fe0 }, { 'v', 0xa06be0 }, { 'w', 0xf4efe2 }, { 'k', 0x3a3438 },
		{ 'n', 0x9a6b42 }, { 'm', 0x6b4a30 }, { 's', 0x9a9aa4 }, { 'z', 0x64646e }, { 'c', 0x69d2dc }, { 'p', 0xf08fb4 }, { 'e', 0x3d7a45 }, { 'l', 0xa8d878 }, { 'i', 0x5a5fb0 }, { 't', 0xd9b98a } };
	while (*w == ' ') w++;
	if (*w == '#') return strtoul(w + 1, NULL, 16) & 0xffffff;
	switch (*w) { case 'A': return th.accent; case 'B': return th.accent2; case 'E': return th.edge; case 'D': return th.dim; case 'T': return th.text; case 'R': return th.danger; case 'S': return th.spell; }
	for (int i = 0; i < LEN(P); i++) if (P[i].c == *w) return P[i].v;
	return otherwise;
}

/* ---- a file of drawings: "# key: value" lines, then "--- name" and its lines. What is right of a "¦" says which
 * colour each letter has. terminal/art/README.md explains it to those who draw. */
const char *head(Book *b, const char *key, const char *otherwise) {
	size_t n = strlen(key);
	for (const char *l = b ? b->head : NULL; l && *l; l = strchr(l, '\n') ? strchr(l, '\n') + 1 : NULL) {
		if (*l != '#') continue;
		const char *k = l + 1; while (*k == ' ') k++;
		if (strncmp(k, key, n) || k[n] != ':') continue;
		static char v[4][512]; static int at; char *o = v[at = (at + 1) % 4]; k += n + 1; while (*k == ' ') k++;
		snprintf(o, sizeof v[0], "%.*s", (int)strcspn(k, "\n"), k); return o;
	}
	return otherwise;
}
static uint32_t next_rune(const char **s) {
	const unsigned char *p = (const unsigned char *)*s; uint32_t c = *p++; int n = c >= 0xf0 ? 3 : c >= 0xe0 ? 2 : c >= 0xc0 ? 1 : 0;
	if (n) c &= 0x3f >> n;
	while (n-- && (*p & 0xc0) == 0x80) c = c << 6 | (*p++ & 63);
	*s = (const char *)p; return c;
}
bool world_is(const char *tags) {
	char have[sizeof world_tags + 2]; snprintf(have, sizeof have, " %s ", world_tags);
	while (*tags) { int n = strcspn(tags, " "); char one[48]; snprintf(one, sizeof one, " %.*s ", MIN(n, 40), tags); if (n && strstr(have, one)) return true; tags += n; while (*tags == ' ') tags++; }
	return false;
}
static Book *book_of(FILE *f);
Book *book(const char *path) {
	if (strstr(path, "..")) return NULL;
	char p[PATH_MAX + 128]; snprintf(p, sizeof p, "%s/.config/mosslight/terminal/art/%s.txt", home_dir, path);
	FILE *f = fopen(p, "r"); if (!f) { snprintf(p, sizeof p, "%s/terminal/art/%s.txt", root_dir, path); f = fopen(p, "r"); }
	return f ? book_of(f) : NULL;
}
Book *world_letters(void) {
	char p[PATH_MAX + 16]; snprintf(p, sizeof p, "%s/letters.txt", world_dir); FILE *f = *world_dir ? fopen(p, "r") : NULL;
	return f ? book_of(f) : book("things/anywhere");
}
static Book *book_of(FILE *f) {
	size_t cap = 1 << 18; char *s = calloc(1, cap); size_t n = fread(s, 1, cap - 1, f); fclose(f); s[n] = 0;
	Book *b = calloc(1, sizeof *b); b->head = s;
	char *body = !strncmp(s, "---", 3) ? s : strstr(s, "\n---"); if (!body) return b;
	if (body != s) *body++ = 0; else { body = strdup(s); *s = 0; }
	/* colours: "# 1: #ffcc66 glow" is what 1 stands for, "# paint: /=n *=y" what a letter has when nothing else is said */
	struct { uint32_t ch; rgb c; uint8_t kind; } paint[96]; int paints = 0;
	#define COLOUR(w, to, k) do { char q_[2] = { (w), 0 }; const char *v_ = (w) == '#' ? NULL : head(b, q_, NULL); to = v_ ? ink(v_, th.text) : ink(q_, th.text); k = v_ && strstr(v_, "glow"); } while (0)
	const char *q = head(b, "paint", "");
	while (*q && paints < LEN(paint)) { while (*q == ' ') q++; if (!*q) break; uint32_t c = next_rune(&q); if (*q++ != '=') break; paint[paints].ch = c; COLOUR(*q, paint[paints].c, paint[paints].kind); paints++; if (*q) q++; }
	rgb base = ink(head(b, "ink", "T"), th.text);
	for (char *l = body; l && *l;) {
		char *e = strchr(l, '\n'); if (e) *e = 0;
		if (strncmp(l, "---", 3)) { l = e ? e + 1 : NULL; continue; }
		b->art = realloc(b->art, (b->n + 1) * sizeof(Art)); Art *a = &b->art[b->n++]; memset(a, 0, sizeof *a);
		snprintf(a->name, sizeof a->name, "%s", l + 3 + strspn(l + 3, " ")); a->name[strcspn(a->name, " \r")] = 0;
		l = e ? e + 1 : NULL; char *first = l; int h = 0, w = 0;
		for (char *m = l; m && *m && strncmp(m, "---", 3); h++) { char *z = strchr(m, '\n'); int k = 0; const char *t = m; while (*t && *t != '\n') { uint32_t c = next_rune(&t); if (c == 0xa6) break; k++; } w = MAX(w, k); m = z ? z + 1 : NULL; }
		a->w = w; a->h = h; a->d = calloc(MAX(1, w * h), sizeof(Dot)); l = first;
		for (int y = 0; y < h; y++) {
			char *z = strchr(l, '\n'); if (z) *z = 0;
			const char *t = l, *mask = strstr(l, "¦"); if (mask) mask += 2; else mask = "";
			for (int x = 0; x < w; x++) {
				uint32_t c = ' '; if (*t && strncmp(t, "¦", 2)) c = next_rune(&t);
				char m = *mask ? *mask++ : ' '; Dot *d = &a->d[y * w + x]; d->ch = c; d->col = base;
				if (m != ' ') COLOUR(m, d->col, d->kind);
				else for (int i = 0; i < paints; i++) if (paint[i].ch == c) { d->col = paint[i].c; d->kind = paint[i].kind; break; }
			}
			l = z ? z + 1 : NULL;
		}
		while (a->h && ({ bool any = false; for (int x = 0; x < w; x++) any |= a->d[(a->h - 1) * w + x].ch != ' '; !any; })) a->h--;
	}
	return b;
}
Art *pose(Book *b, const char *name) { for (int i = 0; b && i < b->n; i++) if (!strcmp(b->art[i].name, name)) return &b->art[i]; return NULL; }
uint32_t turned(uint32_t c) {
	static const char *P[] = { "/\\", "()", "<>", "[]", "{}", "db", "`'", "qp" };
	for (int i = 0; i < LEN(P); i++) { if (c == (uint32_t)P[i][0]) return P[i][1]; if (c == (uint32_t)P[i][1]) return P[i][0]; }
	return c;
}
/* a space lets through what is behind it, "␣" does not */
void stamp(Art *a, int x, int y, bool flip, float light) {
	for (int j = 0; a && j < a->h; j++) for (int i = 0; i < a->w; i++) {
		Dot *d = &a->d[j * a->w + (flip ? a->w - 1 - i : i)]; if (d->ch == ' ') continue;
		put(x + i, y + j, d->ch == 0x2423 ? ' ' : flip ? turned(d->ch) : d->ch, d->kind || light >= 1 ? d->col : scale(d->col, light, light, light));
	}
}
static int by_name(const void *a, const void *b) { return strcmp(*(char *const *)a, *(char *const *)b); }
char **list_art(const char *folder, int *n) {
	char **l = NULL; *n = 0;
	for (int mine = 0; mine < 2; mine++) {
		char p[PATH_MAX + 128]; snprintf(p, sizeof p, mine ? "%s/.config/mosslight/terminal/art/%s" : "%s/terminal/art/%s", mine ? home_dir : root_dir, folder);
		DIR *d = opendir(p); if (!d) continue;
		for (struct dirent *e; (e = readdir(d));) {
			char *dot = strrchr(e->d_name, '.'); if (e->d_name[0] == '.' || !dot || strcmp(dot, ".txt")) continue;
			*dot = 0; bool have = false; for (int i = 0; i < *n; i++) have |= !strcmp(l[i], e->d_name);
			if (!have) { l = realloc(l, (*n + 1) * sizeof *l); l[(*n)++] = strdup(e->d_name); }
		}
		closedir(d);
	}
	if (*n) qsort(l, *n, sizeof *l, by_name);
	return l;
}

/* The quest log, from the terminal. */
#include "realm.h"

static int log_(void) {
	Json *l = json_get(journal(), "quests"); int n = json_len(l), left = 0, w = MIN(cols - 1, 76); canvas(w, 1); int h = 2;
	for (Json *q = l ? l->kid : NULL; q; q = q->next) { char s[600]; clean(s, sizeof s, json_str(q, "t", "")); h += para(0, -1, w - 12, 0, s); left += !json_num(q, "done", 0); }
	if (!n) h++;
	canvas(w, h + 2); int k = bold(2, 0, th.accent, "Quest log"); if (n) k += text(4 + k, 0, th.dim, "%d open, %d done", left, n - left) + 2;
	for (int x = k + 3; x < w; x++) put(x, 0, 0x2500, mix(th.bg, th.edge, 1 - x / (float)w));
	int y = 1, i = 0; if (!n) text(2, y++, th.text, "Nothing to do but wander.");
	for (Json *q = l ? l->kid : NULL; q; q = q->next) { bool d = json_num(q, "done", 0); char s[600]; clean(s, sizeof s, json_str(q, "t", "")); text(2, y, th.dim, "%2d", ++i); bold(5, y, d ? th.edge : 0xffd83a, "%s", d ? "✓" : "!"); y += para(8, y, w - 12, d ? th.edge : th.text, s); }
	y++; k = 2; const char *H_[][2] = { { "quest ", "words of a new one   " }, { "quest done ", "N   " }, { "quest drop ", "N" } };
	for (int j = 0; j < LEN(H_); j++) { k += text(k, y, th.accent2, "%s", H_[j][0]); k += text(k, y, th.dim, "%s", H_[j][1]); }
	print_canvas(); return 0;
}
/* big words with a light going over them */
static void fanfare(const char *big, const char *what, const char *small) {
	int w = MIN(cols - 1, 76); canvas(w, 4); bool moves = motion(); if (moves) stage_here();
	for (double t0 = now(), t = moves ? 0 : 1;; t = (now() - t0) / 1.1) {
		if (t > 1 || !moves || typed()) t = 1;
		wipe(); float a = ease(t * 2.5f); int bw = wide(big), x = (w - bw) / 2, reach = (int)(a * (w / 2 - 4)); centre(1, dimmed(th.accent, a), "%s", big);
		for (int i = 0; i < bw; i++) { Cell *c = &cv[W + MAX(0, x + i)]; c->bold = true; float d = fabsf(i - ((float)t * 1.5f - .2f) * bw) / 3; if (d < 1) c->fg = mix(0xffffff, c->fg, d); }
		for (int i = 0; i < reach; i++) for (int s = -1; s <= 1; s += 2) { rgb c = mix(th.bg, th.edge, a * (1 - i / (float)(w / 2))); put(w / 2 + s * i, 0, 0x2500, c); put(w / 2 + s * i, 3, 0x2500, c); }
		if (t < 1) for (int i = 0; i < 9; i++) { float r = t * (6 + i * 2.1f), g = i * 2.4f; put(w / 2 + cosf(g) * r * 2.4f, 1.5f + sinf(g) * r * .4f, i % 3 ? 0xb7 : '*', mix(0xffe9a0, th.bg, t)); }
		int n = wide(what) + 2 + wide(small), q = MAX(0, (w - n) / 2); q += text(q, 2, dimmed(th.text, a), "%s", what); text(q + 2, 2, dimmed(th.spell, a), "%s", small);
		if (t >= 1) break;
		show(); rest(33);
	}
	if (moves) { show(); curtain(); } else print_canvas();
}
static int asleep(void) { fprintf(stderr, "The quest log is kept by the desktop, and that does not answer.\n"); return 1; }
SPELL(quest, 110, "quest [WORDS]", "Your quests, or a new one. quest done 2 finishes one, quest drop 2 forgets it") {
	if (argc < 2) return log_();
	char a[600]; bool done = !strcmp(argv[1], "done");
	if (argc == 3 && (done || !strcmp(argv[1], "drop")) && atoi(argv[2]) > 0) {
		if (!ask(a, sizeof a, done ? "questDone" : "questDrop", argv[2], NULL)) return asleep();
		char s[600]; clean(s, sizeof s, a); if (!*s) { fprintf(stderr, "There is no quest number %d.\n", atoi(argv[2])); return 1; }
		if (!done) { printf("Forgotten: %s\n", s); return 0; }
		if (s[0] == '-') { printf("Open again: %s\n", s + 1); return 0; }
		char t[80]; snprintf(t, sizeof t, "%.*s", 60, s); fanfare("Q U E S T   C O M P L E T E", t, "+15 xp  +1 glint"); return 0;
	}
	char w[1000] = ""; size_t at = 0; for (int i = strcmp(argv[1], "add") || argc < 3 ? 1 : 2; i < argc && at < sizeof w - 1; i++) at += snprintf(w + at, sizeof w - at, "%s%s", at ? " " : "", argv[i]);
	if (!ask(a, sizeof a, "quest", w, NULL)) return asleep();
	char s[1000]; clean(s, sizeof s, w); canvas(MIN(cols - 1, 90), 1); int k = bold(1, 0, 0xffd83a, "!"); k += 2 + text(k + 2, 0, th.dim, "Quest accepted: "); text(k, 0, th.text, "%s", s); print_canvas(); return 0;
}

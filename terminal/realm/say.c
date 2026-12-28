/* Your companion says something: words, or whatever is piped in. */
#include "realm.h"
#include <limits.h>
#include <unistd.h>

static const char *THOUGHT[] = { "The third stone on the left hums, if you ask nicely.", "I looked behind the waterfall. There is always something.", "Never trust a chest with teeth.", "If the grass looks different there, dig there.", "One more floor, we said. Four floors ago.",
	"A door that is locked is only a question.", "Save some potions for the end. Then forget you have them.", "I heard a map being folded. It sounded like rain.", "You have walked in circles. They were good circles.", "Rest is a skill too. It needs no mana." };
/* one of the lines this companion has, or something anybody might say */
static const char *line_of(const char *id) {
	char f[PATH_MAX + 80]; snprintf(f, sizeof f, "%s/shell/companions/%s.json", root_dir, id); Json *l = json_get(json_read(f), "lines"); const char *own[64]; int n = 0;
	for (Json *k = l ? l->kid : NULL; k; k = k->next) for (Json *s = k->kid; s && n < 64; s = s->next) if (s->str) own[n++] = s->str;
	const char *s = n && rnd(2) ? own[rnd(n)] : THOUGHT[rnd(LEN(THOUGHT))]; static char o[400]; const char *p = strstr(s, "%n");
	if (p) { snprintf(o, sizeof o, "%.*s%s%s", (int)(p - s), s, hero_name(), p + 2); return o; }
	return s;
}
SPELL(say, 230, "say [TEXT]", "Your companion says it, or something of its own. Also: say -w owl TEXT, or a pipe into say") {
	char name[80], who[48]; snprintf(who, sizeof who, "%s", companion(name, sizeof name)); int i = 1; char words[4096] = "", s[8192];
	if (argc > 2 && !strcmp(argv[1], "-w")) { snprintf(who, sizeof who, "%.40s", argv[2]); i = 3; }
	size_t at = 0; for (; i < argc && at + 2 < sizeof words; i++) at += MIN(sizeof words - at - 1, (size_t)snprintf(words + at, sizeof words - at, "%s%s", at ? " " : "", argv[i]));
	bool pipe = !at && !isatty(0);
	if (pipe) { at = fread(words, 1, sizeof words - 1, stdin); words[at] = 0; while (at && words[at - 1] == '\n') words[--at] = 0; }
	if (!at) snprintf(words, sizeof words, "%s", pipe ? "..." : line_of(who));
	at = 0; for (char *l = words; l; ) { char *e = strchr(l, '\n'); if (e) *e = 0; char c[4096]; clean(c, sizeof c, l); at += MIN(sizeof s - at - 1, (size_t)snprintf(s + at, sizeof s - at, "%s%s", l == words ? "" : "\n", c)); if (at + 1 >= sizeof s) break; l = e ? e + 1 : NULL; }
	char f[80]; snprintf(f, sizeof f, "friends/%s", who); Book *b = book(f);
	if (!b) { if (strcmp(who, "fox") && i >= 3 && argc > 2 && !strcmp(argv[1], "-w")) { int n; char **l = list_art("friends", &n); fprintf(stderr, "Nobody called %s here. There are:", who); for (int k = 0; k < n; k++) fprintf(stderr, " %s", l[k]); fputs("\n", stderr); return 1; } b = book("friends/fox"); }
	Art *a = pose(b, rnd(3) ? "awake" : "happy"); if (!a) a = b && b->n ? &b->art[0] : NULL; if (!a) { puts(s); return 1; }
	int most = MAX(12, MIN(cols - 8, 64)), w = 0, n = 0; canvas(1, 1);
	for (int k = most; k >= 4; k--) { int r = para(0, -1, k, 0, s); if (!n) n = r; if (r > n) break; w = k; }   /* the narrowest that takes no more lines */
	canvas(MAX(w + 6, a->w + 6), n + 3 + a->h); frame(1, 0, w + 4, n + 2, th.edge, NONE);
	bool moves = motion() && H < rows && !pipe; int shown = moves ? 0 : 1 << 20, len = strlen(s);
	if (moves) stage_here();
	for (;; shown += MAX(2, len / 24)) {
		if (moves && typed()) shown = 1 << 20;
		char part[8192]; snprintf(part, sizeof part, "%.*s", MIN(shown, len), s); while (shown < len && *part && (part[strlen(part) - 1] & 0xc0) == 0x80) part[strlen(part) - 1] = 0;
		para(3, 1, w, th.text, part); put(8, n + 1, 0x252c, th.edge); put(8, n + 2, '\\', th.edge); stamp(a, 5, n + 3, false, 1);
		if (shown >= len) break;
		show(); rest(24);
	}
	if (moves) { show(); curtain(); } else print_canvas();
	return 0;
}

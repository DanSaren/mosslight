/* A chest a day. What is in it, the desktop decides (Tales.qml). */
#include "realm.h"
#include <time.h>

SPELL(chest, 210, "chest", "There is one every day. Open it") {
	Book *b = book("things/chest"); Art *shut = pose(b, "closed"), *ajar = pose(b, "ajar"), *open = pose(b, "open"); if (!shut || !ajar || !open) return 1;
	char a[2000]; if (!ask(a, sizeof a, "chest", NULL)) { fprintf(stderr, "The chest belongs to the desktop, and that does not answer.\n"); return 1; }
	Json *j = json_parse(a); bool full = json_num(j, "open", 0) != 0; int glints = json_num(j, "glints", 0), rare = MAX(0, MIN(3, (int)json_num(j, "rare", 0)));
	char name[80], about[200]; clean(name, sizeof name, json_str(j, "name", "")); clean(about, sizeof about, json_str(j, "about", ""));
	static const char *R[] = { "Common", "Uncommon", "Rare", "One of a kind" }; static const rgb C[] = { 0xf2ece0, 0x4fd35a, 0x4a9dff, 0xff9a2e };
	int w = MIN(cols - 1, 78), top = full ? 5 : 1, x = (w - shut->w) / 2; canvas(w, top + shut->h + (full ? 4 : 3)); bool moves = motion() && H < rows;
	if (!full) {
		stamp(shut, x, top, false, .75f); time_t t = time(NULL); struct tm m = *localtime(&t); int left = 24 * 60 - m.tm_hour * 60 - m.tm_min;
		centre(top + shut->h + 1, th.dim, "Empty until midnight: %d h %d min", left / 60, left % 60); print_canvas(); return 0;
	}
	if (moves) stage_here();
	struct { float x, y, vx, vy; } s[46]; for (int i = 0; i < LEN(s); i++) { float g = -1.57f + (rndf() - .5f) * 2.2f, v = 5 + 9 * rndf(); s[i].x = w / 2.f + (rndf() - .5f) * 16; s[i].y = top + 3; s[i].vx = cosf(g) * v * 2; s[i].vy = sinf(g) * v; }
	for (double t0 = now(), t = 0, last = 0;; t = now() - t0) {
		if (t > 3 || !moves || typed()) t = 3;
		wipe(); float dt = t - last; last = t; bool isajar = t > .75, isopen = t > 1.15; float glow = isopen ? 1 : isajar ? .5f : 0, item = ease((t - 1.3f) / .9f);
		/* light falls out of it */
		if (isajar) for (int y = 0; y < top + 4; y++) for (int i = 0; i < w; i++) {
			float dy = top + 4 - y, dx = (i - w / 2.f) * .5f, spread = isopen ? 5 + dy * .75f : 5, r = MAX(0, 1 - fabsf(dx) / spread) * MAX(0, 1 - dy / (isopen ? 10.f : 3.f)), ray = .7f + .3f * sinf(atan2f(dx, dy) * 14 + t * 1.2f);
			float v = glow * r * ray * .95f; if (v > .03f) back(i, y, mix(th.bg, mix(0xffc040, 0xfff3c0, r), MIN(.8f, v)));
		}
		int shake = !isajar && t > .25 ? (int)(sinf(t * 42) * 1.4f) : 0; stamp(isopen ? open : isajar ? ajar : shut, x + shake, top, false, 1);
		if (isopen && t < 3) for (int i = 0; i < LEN(s); i++) { s[i].x += s[i].vx * dt; s[i].y += s[i].vy * dt; s[i].vy += 11 * dt; float age = t - 1.15f; if (s[i].y < top + 4 && age < 1.8f) put(s[i].x, s[i].y, i % 4 ? 0xb7 : i % 8 ? '*' : 0x2726, mix(i % 3 ? 0xffe07a : *name ? C[rare] : 0xfff6d0, th.bg, age / 1.9f)); }
		if (item > 0) {   /* and up it comes */
			int y = (int)(top + 3 - item * (top + .5f)), cx = w / 2; rgb c = *name ? C[rare] : 0x6fe3d6; const char *I[] = { " .^. ", "< ◆ >", " 'v' " };
			for (int k = 0; k < 3; k++) if (y + k + 1 < top + 3) text(cx - 2, y + k + 1, k == 1 ? mix(c, 0xffffff, .5f + .4f * sinf(t * 5)) : c, "%s", I[k]);
			int y1 = top + shut->h; float in = ease((t - 1.9f) * 2);
			if (*name) { char n[200]; snprintf(n, sizeof n, "[%s]", name); int all = wide("You found ") + wide(n), q = (w - all) / 2; q += text(q, y1 + 1, dimmed(th.text, in), "You found "); bold(q, y1 + 1, dimmed(c, in), "%s", n); centre(y1 + 2, dimmed(th.dim, in), "%s. %s", R[rare], about); centre(y1 + 3, dimmed(th.accent, in), "and %d glint%s", glints, glints == 1 ? "" : "s"); }
			else { centre(y1 + 1, dimmed(th.text, in), "You found %d glint%s!", glints, glints == 1 ? "" : "s"); centre(y1 + 2, dimmed(th.dim, in), "They wink at you, one after the other."); }
		}
		if (t >= 3) break;
		show(); rest(33);
	}
	if (moves) { show(); curtain(); } else print_canvas();
	return 0;
}

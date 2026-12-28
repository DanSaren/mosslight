/* What a new terminal opens with: the place you are in, lit by its lamps. */
#include "realm.h"
#include <time.h>
#include <unistd.h>

/* the name of the place, spaced as on an old map */
static void title(int y, float lit) {
	char s[256]; int n = 0; for (const char *c = *world_name ? world_name : world_id; *c && n < 240; c++) { s[n++] = *c >= 'a' && *c <= 'z' ? *c - 32 : *c; if ((c[1] & 0xc0) != 0x80) s[n++] = ' '; }
	while (n && s[n - 1] == ' ') n--;
	s[n] = 0; int w = wide(s), x = (W - w) / 2, line = MIN(16, x - 6);
	if (x < 4) { centre(y, dimmed(th.accent, lit), "%s", *world_name ? world_name : world_id); return; }
	bold(x, y, dimmed(th.accent, lit), "%s", s);
	for (int i = 0; i < line; i++) { rgb c = mix(th.bg, th.edge, lit * (1 - i / (float)line)); put(x - 4 - i, y, 0x2500, c); put(x + w + 3 + i, y, 0x2500, c); }
	put(x - 3, y, 0x25c6, dimmed(th.accent2, lit)); put(x + w + 2, y, 0x25c6, dimmed(th.accent2, lit));
}
static void draw(World *o, double t, float lit) { wipe(); world_draw(o, t, lit); title(o->h, ease(lit * 2 - 1)); }

SPELL(greet, 0, "", "") {
	unsigned seed = argc > 1 ? (unsigned)atoi(argv[1]) : (unsigned)time(NULL) ^ getpid() * 7919u; double t0 = now();
	for (;;) {
		int w = MAX(20, MIN(cols - 1, 200)), h = MAX(7, MIN(12, rows * 2 / 5)); canvas(w, h + 1);
		World *o = world_make(world_id, w, h, 2, seed);
		if (!motion()) { draw(o, 1, 1); print_canvas(); return 0; }
		stage_here(); double last = 0; bool again = false;
		for (double t; (t = now() - t0) < 1.5;) { world_step(o, t - last); last = t; draw(o, t, t / 1.5); show(); rest(33); if (typed()) break; if ((again = anew())) break; }
		if (again) { world_free(o); continue; }
		draw(o, 1.5, 1); show(); curtain(); return 0;
	}
}

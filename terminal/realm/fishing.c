/* A quiet place to sit with a rod. What is caught goes into the journal. */
#include "realm.h"

typedef struct { char id[24], name[48], about[120]; int rare; float from, to; bool here; Art *art; } Fish;
static Fish fish[48]; static int n;
static Book *load(void) {
	Book *b = book("things/fish");
	for (int i = 0; b && i < b->n && n < LEN(fish); i++) {
		char k[48], where[160], l[512]; snprintf(k, sizeof k, "fish %s", b->art[i].name); const char *h = head(b, k, NULL); if (!h) continue;
		Fish *f = &fish[n]; memset(f, 0, sizeof *f); snprintf(l, sizeof l, "%s", h);
		if (sscanf(l, "%d | %47[^|] | %f-%f | %119[^|] | %159[^\n]", &f->rare, f->name, &f->from, &f->to, f->about, where) != 6) continue;
		for (char *s = f->name + strlen(f->name); s > f->name && s[-1] == ' ';) *--s = 0;
		for (char *s = f->about + strlen(f->about); s > f->about && s[-1] == ' ';) *--s = 0;
		f->rare = MAX(0, MIN(5, f->rare)); snprintf(f->id, sizeof f->id, "%.23s", b->art[i].name); f->here = strstr(where, "any") || strstr(where, world_id); f->art = &b->art[i]; n++;
	}
	return b;
}
static Fish *bite(void) {
	static const int W_[] = { 14, 46, 22, 9, 3, 1 }; int all = 0; for (int i = 0; i < n; i++) if (fish[i].here) all += W_[fish[i].rare] * 4 / (fish[i].rare == 1 ? 2 : 1);
	int r = rnd(MAX(1, all)); for (int i = 0; i < n; i++) if (fish[i].here && (r -= W_[fish[i].rare] * 4 / (fish[i].rare == 1 ? 2 : 1)) < 0) return &fish[i];
	return &fish[0];
}
static int album(void) {
	Json *c = json_get(journal(), "fish"); int have = 0; for (int i = 0; i < n; i++) have += json_get(c, fish[i].id) != NULL;
	int w = MIN(cols - 1, 100), across = MAX(1, w / 46), h = 0; for (int i = 0; i < n; i += across) { int t = 2; for (int j = i; j < MIN(n, i + across); j++) t = MAX(t, fish[j].art->h); h += t + 1; }
	canvas(w, h + 2); int k = bold(1, 0, th.accent, "What you have caught"); text(k + 3, 0, th.dim, "%d of %d", have, n);
	for (int i = 0, y = 2; i < n; i += across) { int t = 2; for (int j = i; j < MIN(n, i + across); j++) { Fish *f = &fish[j]; Json *q = json_get(c, f->id); int x = 1 + (j - i) * 46; t = MAX(t, f->art->h); stamp(f->art, x, y, false, 1); if (!q) for (int a = 0; a < f->art->h; a++) for (int b = 0; b < f->art->w; b++) if (x + b < W && cv[(y + a) * W + x + b].ch != ' ') put(x + b, y + a, ':', 0x3a4450);
			if (q) { bold(x + 19, y, rarity[f->rare], "%s", f->name); text(x + 19, y + 1, th.dim, "%d caught, best %.0f cm", (int)json_num(q, "n", 1), json_num(q, "best", 0)); } else { text(x + 19, y, 0x5a6470, "Something else"); text(x + 19, y + 1, 0x465058, f->here ? "It lives here" : "Not in this world"); } } y += t + 1; }
	print_canvas(); return 0;
}

SPELL(fishing, 310, "fishing", "A rod, a lake and no hurry. fishing book shows what you caught") {
	Book *b = load(); if (!b || !n) return 1;
	if (argc > 1) return album();
	if (!tty) return 1;
	Art *me = pose(b, "angler"); char name[80], f[80]; snprintf(f, sizeof f, "friends/%s", companion(name, sizeof name)); Book *pal = book(f); if (!pal) pal = book("friends/fox");
	enum { IDLE, THROW, WAIT, BITE, REEL, GOT } st = IDLE; double t0 = now(), last = 0, since = 0, when = 0; World *o = NULL; unsigned seed = rnd(1 << 30); Fish *on = NULL; float cm = 0, pull = .5f, speed = 0, spot = .5f, got = 0; int caught = 0; bool best = false; const char *word = "The water is still.";
	stage_full();
	for (int k = K_SIZE;; k = key(st == REEL || st == THROW ? 33 : unfocused ? 250 : 80)) {
		double t = now() - t0; float dt = MIN(.3, t - last); last = t;
		if (k == K_ESC || k == 'q' || k == K_GONE) break;
		if (k == K_SIZE || !o) { world_free(o); o = world_make(world_id, W, MAX(5, H * 11 / 20), 1, seed); }
		bool hit = k == ' ' || k == '\n'; double s = t - since;
		#define GO(x) (st = (x), since = t, s = 0)
		int shore = o->h, dock = W - (W >= 60 ? 27 : 14), bx = MAX(4, dock - 10 - (int)((seed + caught * 7) % MAX(1, dock / 3 + 1))), by = shore + MAX(1, (H - shore) / 3), rx = dock + 10, ry = H - 8;
		if (st == IDLE && hit) GO(THROW);
		else if (st == THROW && s > .7) { GO(WAIT); when = 2.5 + rndf() * 8; word = "Now we wait."; }
		else if (st == WAIT) { if (hit && s > .5) { GO(IDLE); word = "Nothing on it. Patience."; } else if (s > when) { on = bite(); cm = on->from + (on->to - on->from) * powf(rndf(), 1.7f); GO(BITE); word = "It bites!"; } }
		else if (st == BITE) { if (hit) { if (on->rare == 0) { GO(GOT); } else { GO(REEL); pull = .5f; speed = 0; got = .25f; word = "Keep it in the green: tap space"; } } else if (s > 1.15) { GO(IDLE); word = "Gone. It took the worm, too."; } }
		else if (st == REEL) {
			float wild = .5f + on->rare * .28f; if (hit) speed = MIN(1.1f, speed + .52f);
			speed -= 1.45f * dt; speed = MAX(-.9f, speed); pull += speed * dt; if (pull < 0) { pull = 0; speed = 0; } if (pull > 1) { pull = 1; speed = 0; }
			spot = .5f + .33f * sinf(t * wild) + .1f * sinf(t * wild * 2.7f); bool ok = fabsf(pull - spot) < .2f - on->rare * .012f; got += (ok ? .26f : -.2f) * dt; if (got >= 1) GO(GOT); else if (got <= 0) { GO(IDLE); word = "The line went slack. That was a big one, surely."; }
		} else if (st == GOT && hit && s > .5) { GO(IDLE); word = "Again?"; }
		if (st == GOT && s == 0) { caught++; char c[16]; snprintf(c, sizeof c, "%.0f", cm); best = cm > json_num(json_get(json_get(journal(), "fish"), on->id), "best", 0); tell("caught", on->id, c, (char[]){ '0' + on->rare, 0 }, NULL); }

		world_step(o, dt); o->guests = 0; world_draw(o, t, MIN(1, .15f + t));
		/* the lake: what is above, upside down and restless */
		for (int y = shore; y < H; y++) for (int x = 0; x < W; x++) {
			int d = y - shore, sy = shore - 2 - d * MAX(1, shore - 2) / MAX(1, H - shore); float a = sinf(x * .21f + t * 1.1f + sinf(d * 12.9f) * 9) + sinf(x * .083f - t * .7f + sinf(d * 78.2f) * 7); int sx = MAX(0, MIN(W - 1, x + (int)roundf(a * (.4f + d * .22f)))); if (sy < 0) sy = 0;
			Cell c = cv[sy * W + sx]; float deep = d / (float)MAX(1, H - shore), edge = MIN(1, (MIN(x, W - 1 - x) + 1) / 7.f); rgb wet = mix(c.bg, mix(o->low, 0x1c4660, .6f), .3f + .35f * deep); back(x, y, mix(th.bg, mix(wet, 0x040810, .25f + .35f * deep), edge));
			if (c.ch != ' ' && c.ch && d < shore - 2) put(x, y, turned(c.ch) == c.ch ? c.ch : turned(c.ch), mix(cv[y * W + x].bg, c.fg, .42f - .25f * deep)); else put(x, y, ' ', 0);
			if (a > 1.45f) put(x, y, a > 1.75f ? '~' : '-', mix(cv[y * W + x].bg, mix(o->low, 0xffffff, .6f), .5f * edge));
		}
		/* the pier */
		int py = H - 3; for (int x = dock; x < W; x++) { put(x, py, (x - dock) % 5 == 4 ? '|' : '=', 0x9a6b42); back(x, py, 0x2c1c10); put(x, py + 1, (x - dock) % 9 == 3 || (x - dock) % 9 == 4 ? '|' : cv[(py + 1) * W + x].ch, 0x5a3c24); put(x, py + 2, (x - dock) % 9 == 3 || (x - dock) % 9 == 4 ? '|' : cv[(py + 2) * W + x].ch, 0x3c2a1c); }
		stamp(me, dock + 1, py - me->h, true, 1); if (W >= 60) { Art *a = pose(pal, st == GOT && on->rare > 0 ? "happy" : st == WAIT && s > 7 ? "asleep" : "awake"); if (a) stamp(a, dock + 13, py - a->h, true, .95f); }
		rx = dock + 1; ry = py - me->h + 2;
		/* line and float */
		if (st >= THROW && st < GOT) {
			float q = st == THROW ? ease(s / .7) : 1; float fx = rx + (bx - rx) * q, fy = ry + (by - ry) * q - (st == THROW ? sinf(q * 3.14f) * 5 : 0); if (st == REEL) { fx += (rx - bx) * got * .8f + sinf(t * 9) * 1.5f; fy += (H - 5 - by) * got * .7f; }
			for (int i = 1; i < 60; i++) { float a = i / 60.f, x = rx + (fx - rx) * a, y = ry + (fy - ry) * a + (st == WAIT ? 1.6f : .5f) * sinf(a * 3.14f); int X = x, Y = y; if (X >= 0 && Y >= 0 && X < W && Y < H && X < dock + 1) put(X, Y, fabsf(fy - ry) > fabsf(fx - rx) * .5f ? '/' : st == REEL ? '-' : 0xb7, 0x9aa4ac); }
			int X = roundf(fx), Y = roundf(fy) + (st == WAIT && sinf(t * 1.7) > .8f); bool nib = st == WAIT && when > 5 && s > when * .55 && s < when * .55 + .35;
			if (st == BITE || st == REEL) { float r = fmodf(t * 5, 3); for (int i = -1; i <= 1; i += 2) { put(X + i * (1 + (int)r), Y, i < 0 ? '(' : ')', 0xe8f8ff); put(X + i * (2 + (int)r), Y - 1, '\'', 0xc8e8f8); } if (st == BITE) { bold(X, Y - 2, 0xffd83a, "!"); put(X, Y, 0xb7, 0xff5a4a); } else put(X, Y, '*', 0xffffff); }
			else { put(X, Y, nib ? 'o' : 0x25cf, 0xff5a4a); if (st == WAIT) { int r = (int)(t * 1.4) % 5; put(X - 1 - r, Y, '(', mix(cv[Y * W + MAX(0, X - 1)].bg, 0xffffff, .3f - r * .05f)); put(X + 1 + r, Y, ')', mix(cv[Y * W + MAX(0, X - 1)].bg, 0xffffff, .3f - r * .05f)); } }
		}
		if (st == REEL) {
			int w = MIN(40, W - 10), x = (W - w) / 2, y = 2; float half = .2f - on->rare * .012f; frame(x - 2, y - 1, w + 4, 4, th.edge, mix(th.bg, 0x102030, .7f));
			for (int i = 0; i < w; i++) { float v = i / (float)(w - 1); bool in = fabsf(v - spot) < half; put(x + i, y, 0x2586, in ? 0x3f9a4c : 0x2a3440); } put(x + (int)(pull * (w - 1)), y, 0x2588, fabsf(pull - spot) < half ? 0xffffff : 0xff6a5a); gauge(x, y + 1, w, got, 0xf3cf5c, 0x2a2a20);
		}
		if (st == GOT) {
			rgb c = rarity[on->rare]; char said[200]; snprintf(said, sizeof said, "\"%s\"", on->about); int w = MIN(W - 4, MAX(44, wide(on->name) + 14)), lines = para(0, -1, w - 6, 0, said), h = on->art->h + lines + 6, x = (W - w) / 2, y = MAX(0, (H - h) / 3); float a = ease(s * 3); w = MAX(8, (int)(w * a)); x = (W - w) / 2; frame(x, y, w, h, c, mix(th.bg, 0x101a2c, .85f));
			if (a > .95f) { stamp(on->art, x + (w - on->art->w) / 2, y + 1, false, 1); int q = y + on->art->h + 2; bold(x + (w - wide(on->name)) / 2, q, c, "%s", on->name); char l[80]; snprintf(l, sizeof l, "%s, %.0f cm%s", rarity_name[on->rare], cm, best && on->rare ? "  the biggest yet" : ""); text(x + (w - wide(l)) / 2, q + 1, th.dim, "%s", l); para(x + 3, q + 3, w - 6, 0xe8c25a, said); }
			if (on->rare > 2 && s < 2.5) for (int i = 0; i < 24; i++) { float g = i * 2.399f, r = s * (8 + i % 5 * 3); put(W / 2 + cosf(g) * r * 2, y + h / 2 + sinf(g) * r * .8f, i & 1 ? '*' : 0x2726, mix(c, th.bg, s / 2.5)); }
		} else centre(1 + (st == REEL ? 3 : 0), mix(th.bg, th.text, .85f), "%s", word);
		centre(H - 1, mix(th.bg, th.dim, .75f), "%s     q  go home%s", st == IDLE ? "space  cast the line" : st == BITE ? "space  NOW" : st == GOT ? "space  back it goes" : st == REEL ? "space  pull" : "space  reel in", "");
		show();
	}
	curtain(); if (caught) printf("You caught %d. The rest are still there: fishing book\n", caught);
	return 0;
}

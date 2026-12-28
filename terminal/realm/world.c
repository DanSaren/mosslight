/*
 * Places made of letters. A file in terminal/art/worlds says what stands there; where the small things stand is
 * different every time. Letters are lit: by the hour of the day, and by whatever in the drawing gives light.
 */
#include "realm.h"
#include <time.h>

int day_phase(void) {
	static const char *N[] = { "night", "dawn", "day", "dusk" }; for (int i = 0; i < 4; i++) if (!strcmp(sky_time, N[i])) return i;
	time_t t = time(NULL); int h = localtime(&t)->tm_hour;
	return h < 6 || h >= 20 ? 0 : h < 9 ? 1 : h < 17 ? 2 : 3;
}

/* what drifts by: letters, colours, how it moves, how many on a hundred by ten letters, and whether it glows */
static const struct air { const char *id, *ch; rgb a, b; float vx, vy, sway; int many; bool glow; } AIR[] = {
	{ "fly", "··•", 0xe8ff8a, 0xffe07a, .3f, 0, 1.1f, 9, true }, { "leaf", ",'~", 0x9ac45a, 0xd8943c, 1.8f, .55f, 1.6f, 9, false },
	{ "petal", "',`", 0xffb8d0, 0xfff0f4, 1.5f, .4f, 1.4f, 10, false }, { "seed", "*·'", 0xfff6dc, 0xf0dcff, 1.3f, .1f, 1.f, 10, false },
	{ "spore", "·.°", 0x7ff0d0, 0xb0a0ff, .2f, -.25f, .7f, 12, true }, { "ember", ".·'", 0xff9a3c, 0xffd06a, .4f, -.6f, .9f, 10, true },
	{ "bubble", "o°.", 0xa8e8ff, 0x7fc8e8, .1f, -.7f, .8f, 11, false }, { "sand", ".·-", 0xe8c890, 0xc8a870, 5.f, .15f, .3f, 12, false },
	{ "dust", "·.", 0xd8c8a0, 0xa89878, .3f, .08f, .6f, 9, false }, { "page", "≈=~", 0xf4e8cc, 0xd8c8a0, .8f, .15f, 1.8f, 4, false },
	{ "spray", "'.·", 0xe0f4ff, 0xa8d0e0, 2.2f, .2f, .8f, 9, false }, { "snow", "*.·", 0xffffff, 0xc8d8f4, .5f, .9f, .9f, 24, false } };
static const struct air *air_of(World *o) { for (int i = 0; i < LEN(AIR); i++) if (!strcmp(AIR[i].id, o->air)) return &AIR[i]; return NULL; }

static float hash(int x, int y) { uint32_t h = x * 374761393u + y * 668265263u; h = (h ^ h >> 13) * 1274126177u; return ((h ^ h >> 16) & 0xffff) / 65535.f; }
static float hills(float x, unsigned seed) { float v = 0, a = .5f; for (int o = 0; o < 4; o++, x *= 2.1f, a *= .5f) { int i = (int)floorf(x); float f = x - i; f = f * f * (3 - 2 * f); v += a * (hash(i, seed + o) * (1 - f) + hash(i + 1, seed + o) * f); } return v; }

Lamp *lamp(World *o, float x, float y, rgb c, float power) { if (o->lamps == LEN(o->lamp)) o->lamps--; o->lamp[o->lamps] = (Lamp){ x, y, power, rndf() * 6, c }; return &o->lamp[o->lamps++]; }
static void stand(World *o, Art *a, int x, int y, float far) {
	for (int j = 0; j < a->h; j++) for (int i = 0; i < a->w; i++) {
		int X = x + i, Y = y + j; if (X < 0 || Y < 0 || X >= o->w || Y >= o->h) continue;
		Dot d = a->d[j * a->w + i]; if (d.ch == ' ') continue;
		if (d.ch == 0x2423) d.ch = ' ';
		if (d.kind) { bool near = false; for (int k = 0; k < o->lamps; k++) near |= fabsf(o->lamp[k].x - X) < 4 && fabsf(o->lamp[k].y - Y) < 2; if (!near) lamp(o, X, Y, d.col, far < 1 ? .55f : .9f); }
		else if (far < 1) d.col = mix(o->low, d.col, far);
		o->base[Y * o->w + X] = d;
	}
}
static void two(const char *s, rgb *a, rgb *b) { *a = ink(s, 0); const char *q = strchr(s, ' '); *b = q ? ink(q, *a) : *a; }

int world_clearing;
World *world_make(const char *id, int w, int h, int ground, unsigned seed) {
	char f[80]; snprintf(f, sizeof f, "worlds/%s", id); Book *b = book(f); if (!b) b = book("worlds/forest");
	World *o = calloc(1, sizeof *o); o->b = b; o->w = w; o->h = h; o->ground = ground;
	o->base = calloc(w * h, sizeof(Dot)); o->behind = calloc(w * h, sizeof(rgb)); o->light = calloc(w * h * 3, sizeof(float)); rnd_seed(seed);
	/* the sky */
	const char *inside = head(b, "inside", NULL); int ph = day_phase();
	static const char *SKY[] = { "#070a1c #1d2850", "#262446 #96596a", "#17405e #4d86a0", "#1e1638 #9a4f3c" }, *N[] = { "night", "dawn", "day", "dusk" };
	static const float AMB[4][3] = { { .5f, .55f, .8f }, { .9f, .78f, .8f }, { 1.02f, 1, .97f }, { .92f, .72f, .66f } };
	if (inside) { two(inside, &o->top, &o->low); const char *a = head(b, "ambient", ".62 .6 .66"); sscanf(a, "%f %f %f", &o->amb[0], &o->amb[1], &o->amb[2]); o->night = true; }
	else { two(head(b, N[ph], SKY[ph]), &o->top, &o->low); memcpy(o->amb, AMB[ph], sizeof o->amb); o->night = ph == 0; }
	snprintf(o->air, sizeof o->air, "%s", head(b, ph == 0 || ph == 3 ? "air-night" : "air", head(b, "air", "dust")));
	int land = h - ground; rgb fa, fb; const char *far = head(b, "far", NULL); two(far ? far : "#203028 #18241e", &fa, &fb); float high = atof(head(b, "far-high", ".5"));
	if (!inside) { fa = scale(mix(fa, o->low, .35f), o->amb[0], o->amb[1], o->amb[2]); fb = scale(mix(fb, o->low, .12f), o->amb[0], o->amb[1], o->amb[2]); }
	static const uint32_t STEP[] = { ' ', 0x2581, 0x2582, 0x2583, 0x2584, 0x2585, 0x2586, 0x2587 };
	for (int x = 0; x < w; x++) {
		float r1 = hills(x * .045f, seed % 9999) * high * land * 1.25f, r2 = hills(x * .09f + 40, seed % 7777) * high * land * .8f;
		for (int y = 0; y < h; y++) {
			int i = y * w + x; rgb c = mix(o->top, o->low, powf(MIN(1, y / MAX(1.f, land - 1.f)), 1.3f)); Dot d = { ' ', c, 0 }; float up = land - y;
			if (far && y < land) for (int k = 0; k < 2; k++) {
				float r = k ? r2 : r1; rgb fc = k ? fb : fa;
				if (up <= r) { c = fc; d.ch = ' '; } else if (up - 1 < r) { int s = (int)((r - (up - 1)) * 8); if (s) d = (Dot){ STEP[s], fc, 2 }; }
			}
			if (y < land - 1 && d.ch == ' ' && up > r1 + 1 && up > r2 + 1) {
				if (o->night && !inside && hash(x, y + seed % 555) > .962f) d = (Dot){ hash(y, x) > .8f ? '+' : hash(y, x) > .5f ? 0xb7 : '.', mix(0xbfd0ff, 0xfff0c8, hash(x + 9, y)), 3 };
				else if (ph == 2 && !inside && strcmp(o->air, "sand") && hills(x * .07f + y * 3.1f, seed % 333) > .66f) d = (Dot){ "~-~="[x & 3], mix(o->low, 0xffffff, .45f), 2 };
			}
			if (y >= land) {
				const char *g = head(b, "ground", ".,'"), *q = head(b, "soil", "#5a8a4a #16241a"); rgb s, t; two(q, &s, &t);
				Book tmp = *b; (void)tmp; int n = strlen(g), at = (int)(hash(x, y * 7 + seed % 99) * n * 1.7f); d.ch = at < n ? (unsigned char)g[at] : ' ';
				d.col = scale(s, .75f + .5f * hash(y, x), .75f + .5f * hash(y, x), .75f + .5f * hash(y, x)); d.kind = 0; c = mix(t, th.bg, .15f + .6f * (y - land) / MAX(1, ground));
			}
			o->base[i] = d; o->behind[i] = c;
		}
	}
	if (!inside && o->night) {   /* the moon */
		int mx = w * (.62f + .25f * rndf()), my = 1 + rnd(2); static const char *M[3] = { ".-,", "( (", "'-`" };
		for (int j = 0; j < 3 && land > 7; j++) for (int i = 0; i < 3; i++) if (mx + i < w) o->base[(my + j) * w + mx + i] = (Dot){ M[j][i], 0xf6f0dc, 1 };
		lamp(o, mx + 1, my + 1, 0x8fa4e8, .7f);
	}
	/* what stands there: one landmark, and small things around it */
	Art *hang[16], *sky[16], *prop[24], *mark[16]; int hangs = 0, skies = 0, props = 0, marks = 0;
	for (int i = 0; i < b->n; i++) { Art *a = &b->art[i]; if (a->h > h - ground + 1) continue;
		if (!strncmp(a->name, "hang", 4)) { if (hangs < 16) hang[hangs++] = a; } else if (!strncmp(a->name, "sky", 3)) { if (skies < 16) sky[skies++] = a; } else if (!strncmp(a->name, "landmark", 8)) { if (marks < 16) mark[marks++] = a; } else if (props < 24) prop[props++] = a; }
	Art *m = marks ? mark[rnd(marks)] : NULL; int mx = 0;
	int c0 = w / 2 - world_clearing, c1 = w / 2 + world_clearing;
	if (m) { int room = MAX(0, w - m->w - 4); mx = MIN(room, 2 + (int)(room * (.12f + .5f * rndf()))); if (world_clearing) { if (c0 > m->w + 2) mx = 1 + rnd(c0 - m->w - 1); else m = NULL; } }
	o->mark_x = mx; o->mark_w = m ? m->w : 0;
	for (int x = 3 + rnd(12); skies && x < w - 4;) { Art *a = sky[rnd(skies)]; if (x + a->w < w) stand(o, a, x, rnd(MAX(1, land - a->h - 3)), .75f); x += a->w + 14 + rnd(24); }
	int last = -1;
	for (int x = 1 + rnd(5); props && x < w - 2;) {
		int k = rnd(props); if (k == last && props > 1) k = (k + 1) % props;
		Art *a = prop[k]; last = k;
		if (m && x + a->w > mx - 1 && x < mx + m->w + 1) { x = mx + m->w + 1 + rnd(3); m = m->w ? m : NULL; if (x + a->w >= w) break; }
		if (world_clearing && x + a->w > c0 && x < c1) { x = c1 + rnd(4); continue; }
		if (x + a->w < w) stand(o, a, x, land - a->h, 1);
		x += a->w + 1 + rnd(8);
	}
	if (m) stand(o, m, mx, land - m->h, 1);
	for (int x = 2 + rnd(8); hangs && x < w - 3;) { Art *a = hang[rnd(hangs)]; bool free = x + a->w < w; for (int j = 0; free && j <= a->h; j++) for (int i = -1; i <= a->w; i++) if (x + i >= 0 && x + i < w && j < h && o->base[j * w + x + i].kind < 2 && o->base[j * w + x + i].ch != ' ') free = false; if (free) stand(o, a, x, 0, 1); x += a->w + 4 + rnd(12); }
	const struct air *A = air_of(o); if (A) { o->motes = MIN(LEN(o->mote), (A->many * w * land + 500) / 1000); for (int i = 0; i < o->motes; i++) o->mote[i] = (Mote){ rndf() * w, rndf() * (land + .5f), .6f + .8f * rndf(), .6f + .8f * rndf(), rndf() * 9 }; }
	return o;
}

void world_free(World *o) { if (!o) return; free(o->base); free(o->behind); free(o->light); free(o); }
void world_step(World *o, float dt) {
	const struct air *a = air_of(o); if (!a) return;
	int land = o->h - o->ground;
	for (int i = 0; i < o->motes; i++) {
		Mote *m = &o->mote[i]; m->age += dt; m->x += (a->vx * m->vx + a->sway * sinf(m->age * .9f + i)) * dt; m->y += (a->vy * m->vy + (a->vy == 0 ? .35f * sinf(m->age * .6f + i * 2) : 0)) * dt;
		if (m->x < 0) m->x += o->w; else if (m->x >= o->w) m->x -= o->w;
		if (m->y < 0) m->y += land; else if (m->y >= land + .9f) m->y -= land + .9f;
	}
}

void world_draw(World *o, double t, float lit) {
	int w = o->w, h = o->h, land = h - o->ground; float day = ease(lit * 1.4f - .4f), burn = ease(lit * 1.8f), *L = o->light; const struct air *A = air_of(o);
	static Dot *now_; static int room; if (room < w * h) now_ = realloc(now_, (room = w * h) * sizeof *now_);
	Dot *base = memcpy(now_, o->base, w * h * sizeof(Dot));
	for (int k = 0; k < o->guests; k++) {        /* those who come and go: they are lit like the rest */
		Guest *g = &o->guest[k]; if (!g->art) continue;
		for (int j = 0; j < g->art->h; j++) for (int i = 0; i < g->art->w; i++) { int x = g->x + i, y = g->y + j; Dot d = g->art->d[j * g->art->w + (g->flip ? g->art->w - 1 - i : i)]; if (d.ch == ' ' || x < 0 || y < 0 || x >= w || y >= h) continue; d.ch = d.ch == 0x2423 ? ' ' : g->flip ? turned(d.ch) : d.ch; base[y * w + x] = d; }
	}
	for (int i = 0; i < w * h; i++) for (int k = 0; k < 3; k++) L[i * 3 + k] = o->amb[k] * (.06f + .94f * day);
	int n = o->lamps; Lamp all[LEN(o->lamp) + 12]; memcpy(all, o->lamp, n * sizeof(Lamp));
	if (A && A->glow) for (int i = 0; i < MIN(o->motes, 12); i++) all[n++] = (Lamp){ o->mote[i].x, o->mote[i].y, .22f * (.5f + .5f * sinf(o->mote[i].age * 1.7f)), 0, A->a };
	for (int k = 0; k < n; k++) {
		Lamp *q = &all[k]; float p = q->power * burn * (.93f + .05f * sinf(t * 3.1f + q->phase) + .03f * sinf(t * 7.3f + q->phase * 3)), r = 11 * sqrtf(q->power);
		float R = (q->col >> 16 & 255) / 255.f * p, G = (q->col >> 8 & 255) / 255.f * p, B = (q->col & 255) / 255.f * p;
		for (int y = MAX(0, (int)(q->y - r)); y < MIN(h, q->y + r + 1); y++) for (int x = MAX(0, (int)(q->x - 2 * r)); x < MIN(w, q->x + 2 * r + 1); x++) {
			float dx = (x - q->x) * .5f, dy = y - q->y, d = (dx * dx + dy * dy) / (r * r); if (d >= 1) continue;
			float f = (1 - d) * (1 - d) / (1 + 5 * d); L[(y * w + x) * 3] += R * f; L[(y * w + x) * 3 + 1] += G * f; L[(y * w + x) * 3 + 2] += B * f;
		}
	}
	for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) {
		int i = y * w + x; float *l = &L[i * 3], edge = MIN(1, (MIN(x, w - 1 - x) + 1) / 7.f), glow = 0, g[3]; Dot d = base[i];
		for (int k = 0; k < 3; k++) { g[k] = MAX(0, l[k] - o->amb[k] * (.06f + .94f * day)); glow = MAX(glow, g[k]); if (l[k] > 1) l[k] = 1 + .35f * (1 - expf(1 - l[k])); }
		/* the air around a lamp is a little coloured too */
		float far = .1f + .9f * day, haze = .3f * (1 - expf(-glow * .9f)); rgb air = glow > 0 ? scale(0xffffff, g[0] / glow, g[1] / glow, g[2] / glow) : 0;
		rgb b = mix(scale(o->behind[i], far, far, far), air, haze);
		rgb c = d.kind == 1 ? scale(d.col, .25f + .75f * burn, .25f + .75f * burn, .25f + .75f * burn) : d.kind == 2 ? mix(scale(d.col, far, far, far), air, haze) : d.kind == 3 ? scale(d.col, day, day, day) : scale(d.col, l[0], l[1], l[2]);
		if (d.kind == 3) { float z = .45f + .55f * sinf(t * (.6f + hash(x, y)) + x * 3 + y); c = mix(b, c, .3f + .7f * MAX(0, z)); }
		put(x, y, d.ch, mix(th.bg, c, edge)); back(x, y, mix(th.bg, b, edge));
	}
	if (A) for (int i = 0; i < o->motes; i++) {
		Mote *m = &o->mote[i]; int x = m->x, y = m->y; if (x < 0 || y < 0 || x >= w || y >= h || y > land) continue;
		if (cv[y * w + x].ch != ' ' && i % 3) continue;           /* most drift by behind things */
		float z = A->glow ? .5f + .5f * sinf(m->age * 1.7f) : 1; if (z < .12f) continue;
		const char *s = A->ch; int len = wide(s), k = i % len; uint32_t ch; while (k--) { s++; while ((*s & 0xc0) == 0x80) s++; }
		ch = (unsigned char)*s < 0x80 ? *s : (*s & 0xf0) == 0xe0 ? (s[0] & 15) << 12 | (s[1] & 63) << 6 | (s[2] & 63) : (s[0] & 31) << 6 | (s[1] & 63);
		float *l = &L[(y * w + x) * 3], edge = MIN(1, (MIN(x, w - 1 - x) + 1) / 7.f); rgb c = mix(A->a, A->b, (i * 37 % 100) / 100.f);
		c = A->glow ? mix(cv[y * w + x].bg, c, z * burn) : scale(c, MIN(1, l[0] + .15f * day), MIN(1, l[1] + .15f * day), MIN(1, l[2] + .15f * day)); put(x, y, ch, mix(th.bg, c, edge));
	}
}

/* a fire to sit by: heat that rises, cools and leans a little */
void fire_draw(Fire *f, int x, int y, double t) {
	const int w = LEN(f->heat[0]), h = LEN(f->heat);
	for (int n = 0; t - f->at > .11 && n < 30; n++) {
		if (!f->at || t - f->at > 4) f->at = t - 3; else f->at += .11;
		for (int i = 0; i < w; i++) { float d = abs(i - w / 2) / (w * .5f); f->heat[0][i] = MAX(0, 1.05f - d * d * 2.1f) * (.72f + .3f * rndf()); }
		float lean = .35f * sinf(f->at * .7f);
		for (int j = h - 1; j; j--) for (int i = 0; i < w; i++) {
			float s = i - lean * .5f + (rndf() - .5f) * .7f; int a = MAX(0, MIN(w - 1, (int)floorf(s))), c = MIN(w - 1, a + 1); float q = s - floorf(s), v = f->heat[j - 1][a] * (1 - q) + f->heat[j - 1][c] * q;
			f->heat[j][i] = MAX(0, f->heat[j][i] * .35f + v * .65f - .075f - .06f * rndf() - abs(i - w / 2) * .012f);
		}
	}
	static const char R[] = " .:'^*s$#&@";
	for (int j = 0; j < h; j++) for (int i = 0; i < w; i++) {
		float v = f->heat[j][i]; int k = MIN(10, (int)(v * 11.5f)); if (k < 1 + (j > 3)) continue;
		rgb c = v < .35f ? mix(0x6a1c10, 0xc8401c, v / .35f) : v < .7f ? mix(0xc8401c, 0xffa02e, (v - .35f) / .35f) : mix(0xffa02e, 0xfff0b0, (v - .7f) / .4f);
		put(x - w / 2 + i, y - j, R[k], c);
	}
}

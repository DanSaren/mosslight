// SPDX-License-Identifier: GPL-2.0-only
/*
 * Mosslight: more schools of magic for windows: storm, portal, leaves, stars.
 * How an effect works is explained in anim-effects.c.
 */
#define _GNU_SOURCE
#include <cairo.h>
#include <math.h>
#include "anim-private.h"
#include "buffer.h"
#include "common/macros.h"

static cairo_t *
canvas(int slot, int w, int h, bool centred)
{
	return anim_canvas(&anim_art.pic[slot], w, h, centred);
}

/* a piece that shows another picture of the set every now and then */
static struct wlr_scene_buffer *
flip(struct anim *a, struct wlr_scene_buffer **b, int slot)
{
	struct lab_data_buffer *art = anim_art.pic[slot];
	if (!*b) {
		*b = anim_art_piece(a, art);
	} else if (art && (*b)->buffer != &art->base) {
		wlr_scene_buffer_set_buffer(*b, &art->base);
	}
	return *b;
}

static float
hash(int i)
{
	float x = sinf(i * 12.9898f + 4.1414f) * 43758.547f;
	return x - floorf(x);
}

/* a four-pointed star around the origin */
static void
star(cairo_t *c, double r, double waist)
{
	for (int i = 0; i < 8; i++) {
		double a = i * M_PI / 4, q = i & 1 ? r * waist : r;
		cairo_line_to(c, sin(a) * q, -cos(a) * q);
	}
	cairo_close_path(c);
}

static void
star_motes(void)
{
	float *k = anim_art.color;
	for (int i = 0; i < MAX_MOTES; i++) {
		cairo_t *c = anim_canvas(&anim_art.mote[i], 28, 28, true);
		if (!c) {
			return;
		}
		cairo_rotate(c, i & 1 ? M_PI / 4 : 0);
		cairo_set_source_rgba(c, k[0], k[1], k[2], .5);
		star(c, 13, .34);
		cairo_fill(c);
		cairo_set_source_rgba(c, 1, 1, 1, 1);
		star(c, 10, .2);
		cairo_fill(c);
		anim_finish(c);
	}
}

/*
 * ---- storm ----
 * Clouds gather, lightning strikes the ground, and a crackling arc runs down from the clouds
 * with the window behind it. Closing, the arc climbs back up and the clouds have the last word.
 */

#define BOLTS 5 /* pic[0..4], upright */
#define ARCS 5  /* pic[5..9], lying */
#define CLOUDS 3 /* pic[10..12] */
#define PUFFS 15

/* lightning from (0, 0) to (0, len), by breaking a line in the middle again and again */
static void
bolt(cairo_t *c, double len, double wild, bool forks)
{
	enum { N = 65 };
	double x[N] = { 0 };
	for (int step = N - 1; step > 1; step /= 2) {
		for (int i = step / 2; i < N; i += step) {
			x[i] = (x[i - step / 2] + x[i + step / 2]) / 2 + (rnd() - .5) * wild;
		}
		wild *= .56;
	}
	float *k = anim_art.color, *q = anim_art.shade;
	double fork[4][3];
	for (int i = 0; i < 4; i++) {
		int at = 8 + rnd() * 40;
		fork[i][0] = at;
		fork[i][1] = (rnd() < .5 ? -1 : 1) * (20 + rnd() * 34);
		fork[i][2] = 34 + rnd() * 50;
	}
	cairo_set_line_join(c, CAIRO_LINE_JOIN_ROUND);
	cairo_set_line_cap(c, CAIRO_LINE_CAP_ROUND);
	for (int pass = 0; pass < 3; pass++) {
		if (pass == 0) {
			cairo_set_source_rgba(c, q[0], q[1], q[2], .34);
		} else if (pass == 1) {
			cairo_set_source_rgba(c, k[0], k[1], k[2], .6);
		} else {
			cairo_set_source_rgba(c, 1, 1, 1, 1);
		}
		static const double wide[3] = { 17, 7, 2.6 };
		cairo_set_line_width(c, wide[pass]);
		for (int i = 0; i < N; i++) {
			cairo_line_to(c, x[i], len * i / (N - 1));
		}
		cairo_stroke(c);
		cairo_set_line_width(c, wide[pass] * .55);
		for (int i = 0; forks && i < 4; i++) {
			int at = fork[i][0];
			double y = len * at / (N - 1), dx = fork[i][1], dy = fork[i][2];
			cairo_move_to(c, x[at], y);
			cairo_line_to(c, x[at] + dx * .55, y + dy * .3);
			cairo_line_to(c, x[at] + dx * .6, y + dy * .62);
			cairo_line_to(c, x[at] + dx, y + dy);
			cairo_stroke(c);
		}
	}
}

static void
storm_art(void)
{
	float *k = anim_art.color, *q = anim_art.shade;
	for (int i = 0; i < BOLTS; i++) {
		cairo_t *c = canvas(i, 170, 420, false);
		if (!c) {
			return;
		}
		cairo_translate(c, 85, 0);
		bolt(c, 420, 90, true);
		anim_finish(c);
	}
	for (int i = 0; i < ARCS; i++) {
		cairo_t *c = canvas(BOLTS + i, 640, 76, false);
		if (!c) {
			return;
		}
		cairo_translate(c, 0, 38);
		cairo_rotate(c, -M_PI / 2);
		bolt(c, 640, 44, false);
		anim_finish(c);
	}
	for (int i = 0; i < CLOUDS; i++) {
		cairo_t *c = canvas(BOLTS + ARCS + i, 200, 110, false);
		if (!c) {
			return;
		}
		for (int j = 0; j < 26; j++) {
			double u = rnd() * 2 - 1, r = 20 + rnd() * 20 * (1 - u * u);
			double x = 100 + u * 72, y = 66 - (1 - u * u) * 26 * rnd() + rnd() * 10;
			double lit = clamp01((78 - y) / 44) * .8 + rnd() * .15;
			cairo_pattern_t *p = cairo_pattern_create_radial(x - r * .2, y - r * .3, 0, x, y, r);
			cairo_pattern_add_color_stop_rgba(p, 0, lerp(.20, .56, lit), lerp(.22, .59, lit),
				lerp(.34, .74, lit), .62);
			cairo_pattern_add_color_stop_rgba(p, .6, lerp(.13, .34, lit), lerp(.14, .36, lit),
				lerp(.24, .50, lit), .42);
			cairo_pattern_add_color_stop_rgba(p, 1, .10, .11, .2, 0);
			cairo_set_source(c, p);
			cairo_paint(c);
			cairo_pattern_destroy(p);
		}
		anim_finish(c);
	}
	for (int i = 0; i < 2; i++) { /* two in four sparks are small bolts */
		cairo_t *c = anim_canvas(&anim_art.mote[i], 28, 28, true);
		if (!c) {
			return;
		}
		cairo_rotate(c, i ? -.7 : .5);
		cairo_set_line_join(c, CAIRO_LINE_JOIN_ROUND);
		cairo_set_line_cap(c, CAIRO_LINE_CAP_ROUND);
		for (int pass = 0; pass < 2; pass++) {
			cairo_set_line_width(c, pass ? 2 : 7);
			cairo_set_source_rgba(c, pass ? 1 : k[0], pass ? 1 : k[1], pass ? 1 : q[2], pass ? 1 : .4);
			cairo_move_to(c, 2, -11);
			cairo_line_to(c, -4, 1);
			cairo_line_to(c, 4, -1);
			cairo_line_to(c, -2, 11);
			cairo_stroke(c);
		}
		anim_finish(c);
	}
}

/* there: 0 a clear sky, 1 a bank of clouds along the top of the window */
static void
clouds(struct anim *a, float there)
{
	struct wlr_box *b = &a->body;
	int n = MIN(MAX(b->width / 62, 6), PUFFS);
	for (int i = 0; i < n; i++) {
		float u = (i + .5f) / n, own = hash(i), e = out_cubic(clamp01(there * 1.4f - own * .4f));
		float w = (190 + 90 * own) * lerp(.6f, 1, e), h = w * .52f;
		float x = b->x + u * b->width + (u - .5f) * 170 * (1 - e) + 6 * sinf(a->ms / 260 + i);
		float y = b->y - 4 + (own - .5f) * 26 - 24 * (1 - e);
		if (!a->edge[i]) {
			a->edge[i] = anim_art_piece(a, anim_art.pic[BOLTS + ARCS + i % CLOUDS]);
		}
		anim_place(a->edge[i], x - w / 2, y - h / 2, w, h, e);
	}
}

/* one stroke; t runs from 0 to 1 while it is there */
static void
strike(struct anim *a, int slot, float at, float t, float from, float to)
{
	struct wlr_box *b = &a->body;
	bool on = t > 0 && t < 1;
	float y = b->y + b->height * from, h = b->height * (to - from) * out_cubic(span(t, 0, .22f));
	float w = MIN(MAX(b->height * .32f, 110), 240), x = b->x + b->width * at;
	flip(a, &a->extra[slot], ((int)(a->ms / 70) + slot * 2) % BOLTS);
	anim_place(a->extra[slot], x - w / 2, y, w, h, on ? 1 - span(t, .55f, 1) : 0);
	/* the ground glows where it was hit */
	if (!a->extra[slot + 1]) {
		a->extra[slot + 1] = anim_art_piece(a, anim_art.hot);
	}
	float d = 170 * out_cubic(span(t, .15f, .6f));
	anim_place(a->extra[slot + 1], x - d, b->y + b->height * to - d * .32f, d * 2, d * .64f,
		on ? .9f * (1 - span(t, .5f, 1)) : 0);
}

static void
ground_sparks(struct anim *a, float at, float born)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < 18; i++) {
		anim_spark(a, b->x + b->width * at, b->y + b->height - 4, (rnd() - .5f) * 260,
			-(20 + rnd() * 110), born + rnd() * 50, 260 + rnd() * 260, 6 + rnd() * 10);
	}
}

static void
storm_begin_cast(struct anim *a)
{
	ground_sparks(a, .5f, 300);
}

static void
storm_cast(struct anim *a, float t)
{
	strike(a, 0, .5f, span(t, .60f, 1), 0, 1);
	clouds(a, span(t, 0, .6f));
}

/* the window from its top down to the line, and lightning along the line */
static void
arc(struct anim *a, float line, float light)
{
	struct wlr_box *b = &a->body;
	if (!a->ghost) {
		a->ghost = anim_piece(a, a->buffer);
	}
	anim_part(a, a->ghost, 0, 0, b->width, b->height * line);
	for (int i = 0; i < 2; i++) { /* two strokes that cross each other */
		int f = ((int)(a->ms / (45 + i * 17)) * 2 + i) % ARCS;
		flip(a, &a->extra[i], BOLTS + f);
		float h = MIN(MAX(b->width / 9.f, 60), 104);
		anim_place(a->extra[i], b->x - 16, b->y + b->height * line - h / 2, b->width + 32, h,
			light * (i ? .75f : 1));
	}
}

static void
arc_sparks(struct anim *a, bool up, float over)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < 20; i++) {
		float u = rnd();
		anim_spark(a, b->x + rnd() * b->width, b->y + b->height * (up ? 1 - u : u),
			(rnd() - .5f) * 90, (rnd() - .5f) * 90, u * over, 200 + rnd() * 260, 5 + rnd() * 10);
	}
}

static void
storm_begin_reveal(struct anim *a)
{
	arc_sparks(a, false, 300);
}

static void
storm_reveal(struct anim *a, float t)
{
	arc(a, in_out(span(t, 0, .85f)), 1 - span(t, .82f, .98f));
	anim_shadow(a, span(t, .7f, 1));
	clouds(a, 1 - span(t, .15f, .75f));
}

static void
storm_begin_leave(struct anim *a)
{
	arc_sparks(a, true, 280);
}

static void
storm_leave(struct anim *a, float t)
{
	arc(a, 1 - in_out(span(t, .08f, 1)), span(t, 0, .1f));
	anim_shadow(a, 1 - span(t, 0, .2f));
	clouds(a, span(t, .1f, .8f));
}

static void
storm_begin_after(struct anim *a)
{
	ground_sparks(a, .38f, 40);
}

static void
storm_after(struct anim *a, float t)
{
	strike(a, 0, .38f, span(t, 0, .5f), 0, 1);
	strike(a, 2, .66f, span(t, .2f, .72f), 0, .8f);
	clouds(a, 1 - span(t, .45f, 1));
}

/*
 * ---- portal ----
 * A whirling gate opens in the ground and the window rises out of it. Closing, it sinks back
 * and the gate snaps shut behind it.
 */

#define WHIRL 10 /* pic[0..9]: the gate, turning; the next ten: only its near half */
#define GATE_W 420
#define GATE_H 124
#define SHAFT 20 /* light that stands above it */

static void
portal_art(void)
{
	float *k = anim_art.color, *q = anim_art.shade;
	star_motes();
	for (int f = 0; f < WHIRL * 2; f++) {
		cairo_t *c = canvas(f, GATE_W, GATE_H, true);
		if (!c) {
			return;
		}
		if (f >= WHIRL) {
			cairo_rectangle(c, -GATE_W, 0, GATE_W * 2, GATE_H);
			cairo_clip(c);
		}
		cairo_scale(c, GATE_W / 220.0, GATE_H / 220.0);
		cairo_pattern_t *p = cairo_pattern_create_radial(0, 0, 0, 0, 0, 110);
		cairo_pattern_add_color_stop_rgba(p, 0, 1, 1, 1, 1);
		cairo_pattern_add_color_stop_rgba(p, .16, k[0], k[1], k[2], 1);
		cairo_pattern_add_color_stop_rgba(p, .5, q[0], q[1], q[2], 1);
		cairo_pattern_add_color_stop_rgba(p, .8, q[0] * .3, q[1] * .3, q[2] * .4, 1);
		cairo_pattern_add_color_stop_rgba(p, .88, k[0], k[1], k[2], .9);
		cairo_pattern_add_color_stop_rgba(p, .92, 1, 1, 1, .95);
		cairo_pattern_add_color_stop_rgba(p, 1, k[0], k[1], k[2], 0);
		cairo_set_source(c, p);
		cairo_paint(c);
		cairo_pattern_destroy(p);
		cairo_set_line_cap(c, CAIRO_LINE_CAP_ROUND);
		for (int arm = 0; arm < 5; arm++) { /* five arms: a fifth of a turn looks like a whole one */
			double turn = (arm + (f % WHIRL) / (double)WHIRL) * 2 * M_PI / 5;
			for (int pass = 0; pass < 2; pass++) {
				for (int i = 0; i < 22; i++) {
					double u = i / 22.0, v = (i + 1.4) / 22.0;
					double r = 8 + 82 * u, s = 8 + 82 * v;
					cairo_set_line_width(c, (pass ? 2 : 11) * (.4 + u));
					cairo_set_source_rgba(c, pass ? 1 : k[0], pass ? 1 : k[1], pass ? 1 : k[2],
						(pass ? .85 : .3) * (1 - u * .6));
					cairo_move_to(c, cos(turn - u * 3.4) * r, sin(turn - u * 3.4) * r);
					cairo_line_to(c, cos(turn - v * 3.4) * s, sin(turn - v * 3.4) * s);
					cairo_stroke(c);
				}
			}
		}
		anim_finish(c);
	}
	cairo_t *c = canvas(SHAFT, 128, 96, false);
	if (!c) {
		return;
	}
	for (int x = 0; x < 128; x++) {
		float side = sinf((x + .5f) / 128 * (float)M_PI), ray = .75f + .25f * sinf(x * .55f) * sinf(x * .21f + 1);
		cairo_pattern_t *p = cairo_pattern_create_linear(0, 0, 0, 96);
		cairo_pattern_add_color_stop_rgba(p, 0, k[0], k[1], k[2], 0);
		cairo_pattern_add_color_stop_rgba(p, .6, k[0], k[1], k[2], .22 * side * ray);
		cairo_pattern_add_color_stop_rgba(p, 1, lerp(k[0], 1, .5), lerp(k[1], 1, .5),
			lerp(k[2], 1, .5), .8 * side * ray);
		cairo_set_source(c, p);
		cairo_rectangle(c, x, 0, 1, 96);
		cairo_fill(c);
		cairo_pattern_destroy(p);
	}
	anim_finish(c);
}

/* open: how wide the gate stands. light: the shaft above it. up: how much of the window is out */
static void
gate(struct anim *a, float open, float light, float up)
{
	struct wlr_box *b = &a->body;
	float w = (b->width + 110) * open, h = MIN(MAX(b->width * .15f, 70), 150) * lerp(.35f, 1, open) * (open > 0);
	float x = b->x + b->width / 2.f - w / 2, y = b->y + b->height - h * .30f;
	int f = (int)(a->ms / 34) % WHIRL;
	/* back to front: the gate, its light, the window, the near half of the gate */
	flip(a, &a->extra[0], f);
	anim_place(a->extra[0], x, y - h * .20f, w, h, span(open, 0, .15f));
	if (!a->extra[1]) {
		a->extra[1] = anim_art_piece(a, anim_art.pic[SHAFT]);
	}
	float tall = MIN(b->height * .55f, 300) * light;
	anim_place(a->extra[1], x + w * .08f, y + h * .3f - tall, w * .84f, tall, light);
	if (up >= 0) {
		if (!a->ghost) {
			a->ghost = anim_piece(a, a->buffer);
		}
		float out = roundf(b->height * up);
		anim_part(a, a->ghost, 0, 0, b->width, out);
		if (a->ghost && out > 0) {
			wlr_scene_node_set_position(&a->ghost->node, b->x, b->y + b->height - (int)out);
		}
	}
	flip(a, &a->extra[2], WHIRL + f);
	anim_place(a->extra[2], x, y - h * .20f, w, h, up >= 0 ? span(open, 0, .15f) : 0);
}

static void
gate_sparks(struct anim *a, int n, float over, bool inward)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < n; i++) {
		float u = rnd(), x = b->x + u * b->width, y = b->y + b->height, up = 60 + rnd() * 190;
		float cx = b->x + b->width / 2.f;
		if (inward) {
			anim_spark(a, x, y - up, cx + (x - cx) * .3f, y, rnd() * over,
				240 + rnd() * 160, 6 + rnd() * 9)->inward = true;
		} else {
			anim_spark(a, x, y, (u - .5f) * 90, -up, rnd() * over, 380 + rnd() * 300, 6 + rnd() * 10);
		}
	}
}

static void
portal_begin_cast(struct anim *a)
{
	gate_sparks(a, 22, 200, false);
}

static void
portal_cast(struct anim *a, float t)
{
	gate(a, out_back(span(t, 0, .8f)), in_out(span(t, .25f, 1)), -1);
}

static void
portal_begin_reveal(struct anim *a)
{
	gate_sparks(a, 18, 160, false);
}

static void
portal_reveal(struct anim *a, float t)
{
	float shut = in_out(span(t, .72f, 1));
	gate(a, 1 - shut, 1 - span(t, .25f, .7f), out_cubic(span(t, 0, .78f)));
	anim_shadow(a, span(t, .8f, 1));
}

static void
portal_begin_leave(struct anim *a)
{
	gate_sparks(a, 20, 220, true);
}

static void
portal_leave(struct anim *a, float t)
{
	float d = span(t, .28f, 1);
	gate(a, out_back(span(t, 0, .34f)), span(t, .2f, .8f), 1 - d * d);
	anim_shadow(a, 1 - span(t, .1f, .3f));
}

static void
portal_begin_after(struct anim *a)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < 18; i++) { /* it snaps shut and spits */
		float ang = rnd() * 3.14159f, d = 50 + rnd() * 130;
		anim_spark(a, b->x + b->width / 2.f, b->y + b->height, cosf(ang) * d, -sinf(ang) * d,
			150 + rnd() * 40, 240 + rnd() * 240, 6 + rnd() * 10);
	}
}

static void
portal_after(struct anim *a, float t)
{
	float shut = span(t, .1f, .85f);
	gate(a, 1 - shut * shut, 1 - span(t, 0, .6f), -1);
}

/*
 * ---- leaves ----
 * A gust carries autumn past; where it has been, the window stands. The next gust takes it away.
 */

#define TINTS 4
#define TURNED 6 /* pictures per tint */
#define ROWS 60
#define SWARM 100

static void
leaf(cairo_t *c, int tint, double r)
{
	static const double tone[TINTS][2][3] = {
		{ { .98, .72, .20 }, { .80, .42, .08 } }, { { .93, .45, .13 }, { .62, .20, .05 } },
		{ { .72, .78, .28 }, { .36, .48, .12 } }, { { .85, .26, .15 }, { .48, .09, .07 } } };
	const double (*k)[3] = tone[tint];
	cairo_pattern_t *p = cairo_pattern_create_linear(-r * .5, -r, r * .5, r);
	cairo_pattern_add_color_stop_rgb(p, 0, k[0][0], k[0][1], k[0][2]);
	cairo_pattern_add_color_stop_rgb(p, 1, k[1][0], k[1][1], k[1][2]);
	cairo_move_to(c, 0, -r);
	cairo_curve_to(c, r * .85, -r * .45, r * .72, r * .4, 0, r * .72);
	cairo_curve_to(c, -r * .72, r * .4, -r * .85, -r * .45, 0, -r);
	cairo_set_source(c, p);
	cairo_fill_preserve(c);
	cairo_pattern_destroy(p);
	cairo_set_source_rgba(c, k[1][0] * .45, k[1][1] * .45, k[1][2] * .45, .55);
	cairo_set_line_width(c, r * .07);
	cairo_stroke(c);
	cairo_set_line_cap(c, CAIRO_LINE_CAP_ROUND);
	cairo_set_source_rgba(c, 1, .93, .7, .6);
	cairo_move_to(c, 0, -r * .75);
	cairo_line_to(c, 0, r);
	for (int i = 0; i < 3; i++) {
		double y = -r * .35 + i * r * .32;
		cairo_move_to(c, -r * .34, y - r * .2);
		cairo_line_to(c, 0, y);
		cairo_line_to(c, r * .34, y - r * .2);
	}
	cairo_stroke(c);
}

static void
leaves_art(void)
{
	for (int i = 0; i < TINTS * TURNED; i++) {
		cairo_t *c = canvas(i, 52, 52, true);
		if (!c) {
			return;
		}
		double turn = i % TURNED * 2 * M_PI / TURNED;
		cairo_rotate(c, turn);
		cairo_scale(c, .62 + .38 * fabs(cos(turn * 1.5 + i)), 1); /* it tumbles, too */
		leaf(c, i / TURNED, 23);
		anim_finish(c);
	}
	for (int i = 0; i < MAX_MOTES; i++) {
		cairo_t *c = anim_canvas(&anim_art.mote[i], 30, 30, true);
		if (!c) {
			return;
		}
		cairo_rotate(c, .5 + i * 1.7);
		leaf(c, i, 13);
		anim_finish(c);
	}
}

/* where the gust is at height v, in pixels from the left of the window */
static float
gust(struct anim *a, float t, float v)
{
	float lean = 110, reach = a->body.width + lean + 90;
	return -45 + t * reach - v * lean + 16 * sinf(v * 9 + a->ms / 90) + 9 * sinf(v * 23 - a->ms / 70);
}

/* leaves riding the gust; thick enough that nobody sees behind it. thin: 0 all of them, 1 none */
static void
swarm(struct anim *a, float t, float thin, float whirl)
{
	struct wlr_box *b = &a->body;
	int n = MIN(MAX(b->height / 7, 40), SWARM);
	for (int i = 0; i < n; i++) {
		float r1 = hash(i), r2 = hash(i + 200), r3 = hash(i + 400), v = (i + .5f) / n;
		int f = (int)(a->ms / (46 + r2 * 40) + i) % TURNED;
		flip(a, &a->edge[i], (i % TINTS) * TURNED + f);
		float ahead = (r1 - .42f) * (r3 < .3f ? 210 : 64), d = 36 + r2 * 26;
		float ang = a->ms / 105 + r1 * 6.283f;
		float x = b->x + gust(a, t, v) + ahead + cosf(ang) * (10 + 70 * whirl * r2);
		float y = b->y + v * b->height + sinf(ang) * (8 + 46 * whirl * r3);
		anim_place(a->edge[i], x - d / 2, y - d / 2, d, d, 1 - span(thin * 1.5f - r2 * .5f, 0, .5f));
	}
}

static void
rows(struct anim *a, float t, bool behind)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < ROWS; i++) {
		int y0 = b->height * i / ROWS, h = b->height * (i + 1) / ROWS - y0;
		if (!a->piece[i]) {
			a->piece[i] = anim_piece(a, a->buffer);
			if (!a->piece[i]) {
				return;
			}
		}
		float x = MIN(MAX(gust(a, t, (i + .5f) / ROWS), 0), b->width);
		if (behind) {
			anim_part(a, a->piece[i], 0, y0, x, h);
		} else {
			anim_part(a, a->piece[i], x, y0, b->width - x, h);
		}
	}
}

static void
stragglers(struct anim *a)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < 26; i++) { /* some are left behind and sink to the ground */
		float u = rnd();
		anim_spark(a, b->x + u * b->width, b->y + rnd() * b->height, 40 + rnd() * 90,
			40 + rnd() * 110, u * 330, 420 + rnd() * 420, 10 + rnd() * 9);
	}
}

static void
leaves_cast(struct anim *a, float t)
{
	float e = out_cubic(t);
	swarm(a, lerp(-.42f, 0, e), 1 - span(t, 0, .5f), 1 - e);
}

static void
leaves_reveal(struct anim *a, float t)
{
	float e = lerp(t, in_out(t), .6f);
	rows(a, e, true);
	anim_shadow(a, span(t, .75f, 1));
	swarm(a, e, span(t, .86f, 1), 0);
}

static void
leaves_leave(struct anim *a, float t)
{
	float e = lerp(t, in_out(t), .6f);
	rows(a, e, false);
	anim_shadow(a, 1 - span(t, 0, .2f));
	swarm(a, e, 1 - span(t, 0, .12f), 0);
}

static void
leaves_after(struct anim *a, float t)
{
	swarm(a, 1 + .3f * out_cubic(t), span(t, .1f, 1), out_cubic(t));
}

/*
 * ---- stars ----
 * Night falls over a patch of the desktop, stars come out and are joined into a constellation.
 * It draws together into one bright star, which opens like an eye with the window inside.
 */

#define SKY 0      /* pic: the patch of night */
#define FIGURE 1   /* pic[1..FIGURES]: more and more of the constellation */
#define FIGURES 9
#define FLARE 10
#define SKY_W 480
#define SKY_H 320
#define POINTS 10
#define LIDS 150 /* strips of the opening eye */
#define RIM 72

/* the great wizard of the northern sky: his staff, his hat and his robe */
static const float point[POINTS][2] = { { .24f, .84f }, { .29f, .50f }, { .34f, .18f }, { .46f, .44f },
	{ .56f, .14f }, { .66f, .40f }, { .56f, .47f }, { .74f, .80f }, { .44f, .82f }, { .52f, .62f } };
static const int join[FIGURES][2] = { { 0, 1 }, { 1, 2 }, { 1, 3 }, { 3, 4 }, { 4, 5 }, { 5, 6 },
	{ 6, 7 }, { 7, 8 }, { 8, 9 } };

static void
stars_art(void)
{
	float *k = anim_art.color, *q = anim_art.shade;
	star_motes();
	cairo_t *c = canvas(SKY, SKY_W / 2, SKY_H / 2, true);
	if (!c) {
		return;
	}
	cairo_scale(c, SKY_W / 4.0, SKY_H / 4.0);
	cairo_pattern_t *p = cairo_pattern_create_radial(0, 0, 0, 0, 0, 1);
	cairo_pattern_add_color_stop_rgba(p, 0, q[0] * .30, q[1] * .26, q[2] * .46, .86);
	cairo_pattern_add_color_stop_rgba(p, .55, .03, .04, .15, .74);
	cairo_pattern_add_color_stop_rgba(p, 1, .02, .02, .10, 0);
	cairo_set_source(c, p);
	cairo_paint(c);
	cairo_pattern_destroy(p);
	anim_finish(c);
	for (int f = 0; f < FIGURES; f++) {
		if (!(c = canvas(FIGURE + f, SKY_W, SKY_H, false))) {
			return;
		}
		cairo_set_line_cap(c, CAIRO_LINE_CAP_ROUND);
		for (int pass = 0; pass < 2; pass++) {
			cairo_set_line_width(c, pass ? 1.6 : 7);
			cairo_set_source_rgba(c, pass ? 1 : k[0], pass ? .97 : k[1], pass ? .88 : k[2], pass ? .9 : .24);
			for (int i = 0; i <= f; i++) {
				const float *u = point[join[i][0]], *v = point[join[i][1]];
				cairo_move_to(c, u[0] * SKY_W, u[1] * SKY_H);
				cairo_line_to(c, v[0] * SKY_W, v[1] * SKY_H);
			}
			cairo_stroke(c);
		}
		anim_finish(c);
	}
	if (!(c = canvas(FLARE, 200, 200, true))) {
		return;
	}
	p = cairo_pattern_create_radial(0, 0, 0, 0, 0, 70);
	cairo_pattern_add_color_stop_rgba(p, 0, 1, 1, 1, 1);
	cairo_pattern_add_color_stop_rgba(p, .3, k[0], k[1], k[2], .6);
	cairo_pattern_add_color_stop_rgba(p, 1, q[0], q[1], q[2], 0);
	cairo_set_source(c, p);
	cairo_paint(c);
	cairo_pattern_destroy(p);
	cairo_set_source_rgba(c, k[0], k[1], k[2], .45);
	star(c, 98, .16);
	cairo_fill(c);
	cairo_rotate(c, M_PI / 4);
	cairo_set_source_rgba(c, 1, 1, 1, .5);
	star(c, 52, .16);
	cairo_fill(c);
	cairo_rotate(c, -M_PI / 4);
	cairo_set_source_rgba(c, 1, 1, 1, 1);
	star(c, 88, .08);
	cairo_fill(c);
	anim_finish(c);
}

static void
flare(struct anim *a, float size, float opacity)
{
	if (!a->extra[2]) {
		a->extra[2] = anim_art_piece(a, anim_art.pic[FLARE]);
	}
	float d = size * (1 + .06f * sinf(a->ms / 40));
	anim_place(a->extra[2], a->body.x + (a->body.width - d) / 2, a->body.y + (a->body.height - d) / 2,
		d, d, opacity);
}

/* lines: how much of the figure is drawn. in: 1 everything has fallen into the middle */
static void
figure(struct anim *a, float sky, float lines, float in)
{
	struct wlr_box *b = &a->body;
	float cx = b->x + b->width / 2.f, cy = b->y + b->height / 2.f, z = 1 - in * .96f;
	float w = b->width * z, h = b->height * z;
	if (!a->extra[0]) {
		a->extra[0] = anim_art_piece(a, anim_art.pic[SKY]);
	}
	anim_place(a->extra[0], cx - w * .56f, cy - h * .56f, w * 1.12f, h * 1.12f, sky * (1 - in * in));
	int f = MIN((int)(lines * FIGURES), FIGURES) - 1;
	flip(a, &a->extra[1], FIGURE + MAX(f, 0));
	anim_place(a->extra[1], cx - w / 2, cy - h / 2, w, h, f < 0 ? 0 : sky * (1 - span(in, .6f, 1)));
	for (int i = 0; i < POINTS; i++) {
		if (!a->edge[i]) {
			a->edge[i] = anim_art_piece(a, anim_art.hot);
			a->edge[POINTS + i] = anim_art_piece(a, anim_art.mote[0]);
		}
		float on = span(sky * 1.8f - i * .08f, 0, .5f), d = 30 * out_back(on) * (1 + .22f * sinf(a->ms / 70 + i * 2));
		float x = cx + (point[i][0] - .5f) * w, y = cy + (point[i][1] - .5f) * h;
		on *= 1 - span(in, .8f, 1);
		anim_place(a->edge[i], x - d / 2, y - d / 2, d, d, on * .8f);
		anim_place(a->edge[POINTS + i], x - d / 2, y - d / 2, d, d, on);
	}
}

/* the window through a round opening */
static void
eye(struct anim *a, float open, float light)
{
	struct wlr_box *b = &a->body;
	float r = open * (hypotf(b->width, b->height) / 2 + 12), cy = b->height / 2.f, cx = b->width / 2.f;
	int n = MIN(LIDS, MAX(b->height / 3, 1));
	for (int i = 0; i < n; i++) {
		int y0 = b->height * i / n, h = b->height * (i + 1) / n - y0;
		if (!a->piece[i]) {
			a->piece[i] = anim_piece(a, a->buffer);
			if (!a->piece[i]) {
				return;
			}
		}
		float dy = y0 + h / 2.f - cy, q = r * r - dy * dy, half = q > 0 ? MIN(sqrtf(q), cx) : 0;
		anim_part(a, a->piece[i], cx - half, y0, half * 2, h);
	}
	for (int i = 0; i < RIM; i++) {
		if (!a->edge[i]) {
			a->edge[i] = i % 3 ? anim_art_piece(a, anim_art.glow)
				: anim_art_piece(a, anim_art.mote[i % MAX_MOTES]);
		}
		float ang = i * 6.28319f / RIM + open * .5f, x = cosf(ang) * r, y = sinf(ang) * r;
		float d = MIN(MAX(r * .13f, 26), 58) * (i % 3 ? 1 : .7f + .4f * hash(i));
		bool in = fabsf(x) < cx + 20 && fabsf(y) < cy + 20;
		anim_place(a->edge[i], b->x + cx + x - d / 2, b->y + cy + y - d / 2, d, d, in ? light : 0);
	}
}

static void
stars_begin_cast(struct anim *a)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < 22; i++) {
		anim_spark(a, b->x + rnd() * b->width, b->y + rnd() * b->height, 0, -4, rnd() * 240,
			260 + rnd() * 260, 3 + rnd() * 6);
	}
}

static void
stars_cast(struct anim *a, float t)
{
	float in = span(t, .72f, 1);
	figure(a, span(t, 0, .25f), span(t, .12f, .66f), in * in);
	flare(a, 240 * out_back(span(t, .78f, 1)), span(t, .76f, .9f));
}

static void
stars_begin_reveal(struct anim *a)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < 30; i++) { /* thrown out ahead of the rim */
		float ang = rnd() * 6.283f, u = rnd();
		anim_spark(a, b->x + b->width * (.5f + cosf(ang) * u * .5f), b->y + b->height * (.5f + sinf(ang) * u * .5f),
			cosf(ang) * 90, sinf(ang) * 90, u * 230, 240 + rnd() * 280, 5 + rnd() * 10);
	}
}

static void
stars_reveal(struct anim *a, float t)
{
	eye(a, lerp(t, in_out(t), .5f), 1 - span(t, .85f, 1));
	anim_shadow(a, span(t, .75f, 1));
	flare(a, 240 + 160 * t, 1 - span(t, 0, .32f));
}

static void
stars_leave(struct anim *a, float t)
{
	eye(a, 1 - lerp(t, in_out(t), .5f), span(t, 0, .12f));
	anim_shadow(a, 1 - span(t, 0, .2f));
	flare(a, 240, span(t, .7f, 1));
}

static void
stars_begin_after(struct anim *a)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < 22; i++) { /* falling stars */
		anim_spark(a, b->x + b->width * (.2f + rnd() * .6f), b->y + b->height * (.15f + rnd() * .6f),
			-(60 + rnd() * 90), 70 + rnd() * 110, 160 + rnd() * 160, 260 + rnd() * 260, 6 + rnd() * 9);
	}
}

static void
stars_after(struct anim *a, float t)
{
	float out = out_cubic(span(t, 0, .4f));
	figure(a, 1 - span(t, .55f, 1), 1 - span(t, .45f, .95f), 1 - out);
	flare(a, 240 * (1 - span(t, 0, .35f)), 1 - span(t, .1f, .35f));
}

const struct anim_effect effect_storm = { .name = "storm", .ms = { 460, 360, 320, 400 },
	.color = 0xffe98a, .shade = 0x4668ff, .drift = .1f, .make_art = storm_art,
	.begin = { storm_begin_cast, storm_begin_reveal, storm_begin_leave, storm_begin_after },
	.draw = { storm_cast, storm_reveal, storm_leave, storm_after } };

const struct anim_effect effect_portal = { .name = "portal", .ms = { 360, 460, 420, 240 },
	.color = 0x62f0cc, .shade = 0x0f7890, .drift = -.5f, .make_art = portal_art,
	.begin = { portal_begin_cast, portal_begin_reveal, portal_begin_leave, portal_begin_after },
	.draw = { portal_cast, portal_reveal, portal_leave, portal_after } };

const struct anim_effect effect_leaves = { .name = "leaves", .ms = { 320, 480, 460, 340 },
	.color = 0xffc25a, .shade = 0xb0521a, .drift = .9f, .make_art = leaves_art,
	.begin = { NULL, stragglers, stragglers, NULL },
	.draw = { leaves_cast, leaves_reveal, leaves_leave, leaves_after } };

const struct anim_effect effect_stars = { .name = "stars", .ms = { 560, 380, 320, 520 },
	.color = 0xffe9b4, .shade = 0x4a62e8, .drift = .3f, .make_art = stars_art,
	.begin = { stars_begin_cast, stars_begin_reveal, NULL, stars_begin_after },
	.draw = { stars_cast, stars_reveal, stars_leave, stars_after } };

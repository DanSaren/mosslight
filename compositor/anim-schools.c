// SPDX-License-Identifier: GPL-2.0-only
/*
 * Mosslight: five more schools of magic for windows: tide, grove, void, radiance, clockwork.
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

/* piece *b of the scene, made from this picture when it is first needed */
static struct wlr_scene_buffer *
art(struct anim *a, struct wlr_scene_buffer **b, int slot)
{
	struct lab_data_buffer *pic = anim_art.pic[slot];
	if (!*b) {
		*b = anim_art_piece(a, pic);
	} else if (pic && (*b)->buffer != &pic->base) {
		wlr_scene_buffer_set_buffer(*b, &pic->base);
	}
	return *b;
}

static struct wlr_scene_buffer *
glow(struct anim *a, struct wlr_scene_buffer **b, struct lab_data_buffer *pic)
{
	if (!*b) {
		*b = anim_art_piece(a, pic);
	}
	return *b;
}

/* piece i of the window */
static struct wlr_scene_buffer *
part(struct anim *a, int i)
{
	if (!a->piece[i]) {
		a->piece[i] = anim_piece(a, a->buffer);
	}
	return a->piece[i];
}

static float
hash(int i)
{
	float x = sinf(i * 12.9898f + 4.1414f) * 43758.547f;
	return x - floorf(x);
}

/*
 * ---- tide ----
 * Rings on the water where the window will stand; a wave rises out of them, and what it has
 * washed over is the window. Closing, the wave rolls down again and leaves a few last rings.
 */

#define SHEEN 0  /* the water that hangs from the crest */
#define FOAM 1   /* pic[1..4]: a piece of the crest, at four moments */
#define RING 5
#define COLS 60

static void
tide_art(void)
{
	float *k = anim_art.color, *q = anim_art.shade;
	cairo_t *c = canvas(SHEEN, 8, 64, false);
	if (!c) {
		return;
	}
	cairo_pattern_t *p = cairo_pattern_create_linear(0, 0, 0, 64);
	cairo_pattern_add_color_stop_rgba(p, 0, lerp(k[0], 1, .3), lerp(k[1], 1, .3), 1, .85);
	cairo_pattern_add_color_stop_rgba(p, .25, k[0], k[1], k[2], .5);
	cairo_pattern_add_color_stop_rgba(p, .6, q[0], q[1], q[2], .2);
	cairo_pattern_add_color_stop_rgba(p, 1, q[0], q[1], q[2], 0);
	cairo_set_source(c, p);
	cairo_paint(c);
	cairo_pattern_destroy(p);
	anim_finish(c);
	for (int f = 0; f < 4; f++) {
		if (!(c = canvas(FOAM + f, 64, 44, false))) {
			return;
		}
		for (int j = 0; j < 22; j++) {
			double u = rnd(), r = 3 + rnd() * 7 * (1 - fabs(u - .5));
			double x = 8 + u * 48, y = 22 + (rnd() - .5) * 14 * (1 - fabs(u - .5) * 1.4);
			p = cairo_pattern_create_radial(x - r * .3, y - r * .3, 0, x, y, r);
			cairo_pattern_add_color_stop_rgba(p, 0, 1, 1, 1, .95);
			cairo_pattern_add_color_stop_rgba(p, .7, lerp(k[0], 1, .7), lerp(k[1], 1, .7), 1, .6);
			cairo_pattern_add_color_stop_rgba(p, 1, k[0], k[1], k[2], 0);
			cairo_set_source(c, p);
			cairo_paint(c);
			cairo_pattern_destroy(p);
		}
		anim_finish(c);
	}
	if (!(c = canvas(RING, 256, 72, true))) {
		return;
	}
	cairo_scale(c, 1, 72 / 256.0);
	for (int pass = 0; pass < 2; pass++) {
		cairo_new_sub_path(c);
		cairo_arc(c, 0, 0, 112, 0, 2 * M_PI);
		cairo_set_line_width(c, pass ? 6 : 24);
		cairo_set_source_rgba(c, pass ? 1 : k[0], pass ? 1 : k[1], 1, pass ? .85 : .28);
		cairo_stroke(c);
	}
	anim_finish(c);
	for (int i = 0; i < MAX_MOTES; i++) { /* bubbles and drops */
		if (!(c = anim_canvas(&anim_art.mote[i], 28, 28, true))) {
			return;
		}
		double r = 8 + i;
		if (i & 1) {
			cairo_arc(c, 0, 0, r, 0, 2 * M_PI);
			cairo_set_source_rgba(c, k[0], k[1], k[2], .25);
			cairo_fill_preserve(c);
			cairo_set_line_width(c, 2);
			cairo_set_source_rgba(c, 1, 1, 1, .85);
			cairo_stroke(c);
		} else {
			cairo_move_to(c, 0, -r * 1.3);
			cairo_curve_to(c, r * .3, -r * .5, r * .8, 0, r * .75, r * .45);
			cairo_curve_to(c, r * .6, r * 1.2, -r * .6, r * 1.2, -r * .75, r * .45);
			cairo_curve_to(c, -r * .8, 0, -r * .3, -r * .5, 0, -r * 1.3);
			cairo_set_source_rgba(c, k[0], k[1], k[2], .9);
			cairo_fill(c);
		}
		anim_finish(c);
	}
}

/* rings that widen on the ground; t runs from 0 to 1 while they are there */
static void
ripples(struct anim *a, float t, float opacity)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < 3; i++) {
		float u = span(t, i * .2f, i * .2f + .6f), w = MIN(b->width * .8f, 620) * (.12f + .88f * out_cubic(u));
		anim_place(art(a, &a->extra[i], RING), b->x + (b->width - w) / 2, b->y + b->height - w * .13f, w, w * .26f,
			u > 0 && u < 1 ? opacity * (1 - u) : 0);
	}
}

/*
 * the wave at line (0 the top of the window, 1 its foot), wide: how much of the width it takes, from the
 * middle. window: show what it has passed, which is everything below it
 */
static void
wave(struct anim *a, float line, float wide, float strong, bool window)
{
	struct wlr_box *b = &a->body;
	int n = MIN(MAX(b->width / 16, 8), COLS);
	for (int i = 0; i < n; i++) {
		int x0 = b->width * i / n, w = b->width * (i + 1) / n - x0;
		float u = (i + .5f) / n, v = u * b->width / 100.f, edge = 1 - span(fabsf(u - .5f) * 2, wide - .25f, wide);
		float y = b->height * line + (7 * sinf(v * 1.3f + a->ms / 95) + 4 * sinf(v * 3.1f - a->ms / 60)) * edge;
		if (window) {
			float from = MIN(MAX(roundf(y), 0), b->height);
			anim_part(a, part(a, i), x0, from, w, b->height - from);
		}
		float foot = b->y + b->height, top = b->y + y, deep = MIN(46, foot - top + 4), d = MAX(w * 1.9f, 30);
		anim_place(art(a, &a->edge[i], SHEEN), b->x + x0, top, w, deep, deep > 1 ? edge * strong * .9f : 0);
		anim_place(art(a, &a->edge[COLS + i], FOAM + ((int)(a->ms / 70) + i * 3) % 4),
			b->x + x0 + w / 2.f - d / 2, top - d * .34f, d, d * .66f, edge * strong);
	}
}

static void
drops(struct anim *a, int n, float over, bool rising)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < n; i++) {
		float u = rnd();
		anim_spark(a, b->x + rnd() * b->width, b->y + b->height * (rising ? 1 - u : u),
			(rnd() - .5f) * 70, -(16 + rnd() * 50), u * over, 240 + rnd() * 280, 4 + rnd() * 8);
	}
}

static void
splash(struct anim *a)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < 12; i++) {
		anim_spark(a, b->x + b->width * (.5f + (rnd() - .5f) * .3f), b->y + b->height - 6, (rnd() - .5f) * 180,
			-(24 + rnd() * 90), rnd() * 120, 260 + rnd() * 240, 5 + rnd() * 8);
	}
}

static void
tide_begin_reveal(struct anim *a)
{
	drops(a, 14, 330, true);
}

static void
tide_begin_leave(struct anim *a)
{
	drops(a, 12, 300, false);
}

static void
tide_cast(struct anim *a, float t)
{
	ripples(a, t, .9f);
	wave(a, 1, in_out(span(t, .5f, 1)) * 1.25f, span(t, .5f, .8f), false);
}

static void
tide_reveal(struct anim *a, float t)
{
	wave(a, 1 - in_out(span(t, 0, .92f)), 1.25f, 1 - span(t, .82f, .96f), true);
	anim_shadow(a, span(t, .7f, 1));
}

static void
tide_leave(struct anim *a, float t)
{
	wave(a, in_out(span(t, .06f, 1)), 1.25f, span(t, 0, .12f), true);
	anim_shadow(a, 1 - span(t, 0, .2f));
}

static void
tide_after(struct anim *a, float t)
{
	ripples(a, t, .8f);
}

/*
 * ---- grove ----
 * A flowering vine shoots up from the ground; it parts in two, and between the halves stands the
 * window. Closing, they come together again, lose their petals and sink back into the earth.
 */

#define VINE 0    /* pic[0..1] */
#define FLOWER 2  /* pic[2..5] */
#define VINE_W 60
#define VINE_H 520
#define FLOWERS 8 /* on each vine */

static void
blossom(cairo_t *c, double r, int tint)
{
	static const double tone[4][3] = { { 1, .62, .78 }, { 1, .93, .97 }, { .98, .80, .40 }, { .80, .66, 1 } };
	const double *k = tone[tint & 3];
	for (int i = 0; i < 5; i++) {
		double ang = tint + i * 2 * M_PI / 5;
		cairo_arc(c, cos(ang) * r * .56, sin(ang) * r * .56, r * .48, 0, 2 * M_PI);
		cairo_set_source_rgb(c, k[0], k[1], k[2]);
		cairo_fill(c);
		cairo_arc(c, cos(ang) * r * .34, sin(ang) * r * .34, r * .2, 0, 2 * M_PI);
		cairo_set_source_rgba(c, k[0] * .85, k[1] * .5, k[2] * .6, .5);
		cairo_fill(c);
	}
	cairo_arc(c, 0, 0, r * .27, 0, 2 * M_PI);
	cairo_set_source_rgb(c, 1, .82, .30);
	cairo_fill(c);
}

/* how far the vine swings from its middle at height v */
static double
swing(double v, int side)
{
	return sin(v * 17 + side * 2.1) * 9 + sin(v * 7.3 + side) * 5;
}

static void
grove_art(void)
{
	for (int f = 0; f < 2; f++) {
		cairo_t *c = canvas(VINE + f, VINE_W, VINE_H, false);
		if (!c) {
			return;
		}
		cairo_translate(c, VINE_W / 2.0, 0);
		cairo_set_line_cap(c, CAIRO_LINE_CAP_ROUND);
		for (int pass = 0; pass < 3; pass++) { /* a glow, the stem, the light on it */
			static const double look[3][5] = { { 1, .75, .85, .16, 13 }, { .22, .42, .17, 1, 4.6 }, { .62, .82, .42, .8, 1.5 } };
			cairo_set_source_rgba(c, look[pass][0], look[pass][1], look[pass][2], look[pass][3]);
			cairo_set_line_width(c, look[pass][4]);
			for (int i = 0; i <= 130; i++) {
				cairo_line_to(c, swing(i / 130.0, f) - (pass == 2), 4 + i / 130.0 * (VINE_H - 4));
			}
			cairo_stroke(c);
		}
		for (int i = 0; i < 26; i++) { /* leaves, to the left and to the right */
			double v = (i + .5) / 26, l = 11 + rnd() * 6, lit = .7 + rnd() * .4;
			cairo_save(c);
			cairo_translate(c, swing(v, f), v * VINE_H);
			cairo_rotate(c, (i & 1 ? -.55 : M_PI + .55) + (rnd() - .5) * .5);
			cairo_move_to(c, 0, 0);
			cairo_curve_to(c, l * .3, -l * .5, l * .9, -l * .4, l * 1.25, 0);
			cairo_curve_to(c, l * .9, l * .35, l * .3, l * .4, 0, 0);
			cairo_set_source_rgb(c, .30 * lit, .58 * lit, .22 * lit);
			cairo_fill(c);
			cairo_set_line_width(c, .9);
			cairo_set_source_rgba(c, .85, 1, .65, .4);
			cairo_move_to(c, 1, 0);
			cairo_line_to(c, l * 1.1, 0);
			cairo_stroke(c);
			cairo_restore(c);
		}
		anim_finish(c);
	}
	for (int i = 0; i < 4; i++) {
		cairo_t *c = canvas(FLOWER + i, 40, 40, true);
		if (!c) {
			return;
		}
		blossom(c, 18, i);
		anim_finish(c);
	}
	for (int i = 0; i < MAX_MOTES; i++) { /* petals */
		cairo_t *c = anim_canvas(&anim_art.mote[i], 28, 28, true);
		if (!c) {
			return;
		}
		cairo_rotate(c, i * 1.3 + .4);
		cairo_move_to(c, 0, -10);
		cairo_curve_to(c, 8, -6, 7, 5, 0, 10);
		cairo_curve_to(c, -7, 5, -8, -6, 0, -10);
		cairo_pattern_t *p = cairo_pattern_create_linear(0, -10, 0, 10);
		cairo_pattern_add_color_stop_rgb(p, 0, 1, .88, .94);
		cairo_pattern_add_color_stop_rgb(p, 1, .96, .54, .70);
		cairo_set_source(c, p);
		cairo_fill(c);
		cairo_pattern_destroy(p);
		anim_finish(c);
	}
}

/* one vine at x (in the window), grown from the ground up to this share; bloom: how open its flowers are */
static void
vine(struct anim *a, int side, float x, float grown, float bloom, float opacity)
{
	struct wlr_box *b = &a->body;
	float tall = b->height + 34, h = tall * grown, wide = VINE_W * .92f, left = b->x + x - wide / 2;
	struct wlr_scene_buffer *v = art(a, &a->extra[side], VINE + side);
	if (v && grown > .01f) {
		/* it comes out of the ground tip first */
		wlr_scene_buffer_set_source_box(v, &(struct wlr_fbox){ 0, 0, VINE_W, MAX(VINE_H * grown, 1) });
	}
	anim_place(v, left, b->y + b->height + 6 - h, wide, h, grown > .01f ? opacity : 0);
	for (int i = 0; i < FLOWERS; i++) {
		float at = (i + .35f + .3f * hash(i + side * 20)) / FLOWERS;
		float open = out_back(span(bloom * 1.6f - at * .6f, 0, .5f)), d = (20 + 13 * hash(i + side * 9)) * open;
		bool out = at < grown && open > 0;
		anim_place(art(a, &a->edge[side * FLOWERS + i], FLOWER + (i + side) % 4),
			b->x + x + swing(at, side) * .92f - d / 2, b->y + b->height + 6 - h + at * tall - d / 2, d, d, out ? opacity : 0);
	}
}

/* the two halves with the window between them */
static void
parted(struct anim *a, float open, float opacity)
{
	float mid = a->body.width / 2.f, half = mid * open;
	if (!a->ghost) {
		a->ghost = anim_piece(a, a->buffer);
	}
	anim_part(a, a->ghost, mid - half, 0, half * 2, a->body.height);
	vine(a, 0, mid - half, 1, 1, opacity);
	vine(a, 1, mid + half, 1, 1, opacity);
}

static void
petals(struct anim *a, int n, float over, bool still)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < n; i++) {
		float u = still ? 0 : rnd(), side = i & 1 ? 1 : -1;
		anim_spark(a, b->x + b->width * (.5f + side * u * .5f), b->y + rnd() * b->height,
			side * (12 + rnd() * 56), 24 + rnd() * 80, (still ? rnd() : u) * over, 400 + rnd() * 380, 8 + rnd() * 7);
	}
}

static void
grove_begin_reveal(struct anim *a)
{
	petals(a, 16, 280, false);
}

static void
grove_begin_after(struct anim *a)
{
	petals(a, 24, 200, true);
}

static void
grove_cast(struct anim *a, float t)
{
	float g = in_out(span(t, 0, .8f)), mid = a->body.width / 2.f;
	vine(a, 0, mid, g, span(t, .3f, 1), 1);
	vine(a, 1, mid, g, span(t, .4f, 1), 1);
}

static void
grove_reveal(struct anim *a, float t)
{
	parted(a, in_out(span(t, 0, .88f)), 1 - span(t, .74f, .96f));
	anim_shadow(a, span(t, .7f, 1));
}

static void
grove_leave(struct anim *a, float t)
{
	parted(a, 1 - in_out(span(t, .08f, 1)), span(t, 0, .14f));
	anim_shadow(a, 1 - span(t, 0, .2f));
}

static void
grove_after(struct anim *a, float t)
{
	float g = 1 - in_out(span(t, .2f, 1)), mid = a->body.width / 2.f, bloom = 1 - span(t, 0, .4f);
	vine(a, 0, mid, g, bloom, 1);
	vine(a, 1, mid, g, bloom, 1);
}

/*
 * ---- void ----
 * A small hole opens in the world and light whirls into it. Its brink widens, and the window is on
 * the other side. Closing, the brink draws together again until nothing is left.
 */

#define DISC 0   /* pic[0..DISCS]: light that falls into it, turning */
#define DISCS 12
#define BANDS 150
#define ARMS 6
#define HALO 84 /* so many lights on each brink, in six trails */

static void
void_art(void)
{
	float *k = anim_art.color, *q = anim_art.shade;
	cairo_t *c;
	for (int f = 0; f < DISCS; f++) {
		if (!(c = canvas(DISC + f, 340, 340, true))) {
			return;
		}
		cairo_pattern_t *p = cairo_pattern_create_radial(0, 0, 0, 0, 0, 170);
		cairo_pattern_add_color_stop_rgba(p, 0, .018, .006, .04, 1);
		cairo_pattern_add_color_stop_rgba(p, .37, .018, .006, .04, 1);
		cairo_pattern_add_color_stop_rgba(p, .39, 1, .95, 1, .95);
		cairo_pattern_add_color_stop_rgba(p, .46, k[0], k[1], k[2], .70);
		cairo_pattern_add_color_stop_rgba(p, .72, q[0], q[1], q[2], .40);
		cairo_pattern_add_color_stop_rgba(p, 1, q[0], q[1], q[2], 0);
		cairo_set_source(c, p);
		cairo_paint(c);
		cairo_pattern_destroy(p);
		cairo_set_line_cap(c, CAIRO_LINE_CAP_ROUND);
		for (int arm = 0; arm < 6; arm++) { /* a sixth of a turn looks like a whole one */
			double turn = (arm + f / (double)DISCS) * M_PI / 3;
			for (int i = 0; i < 26; i++) {
				double u = i / 26.0, v = (i + 1.5) / 26.0, r = 66 + 92 * u, s = 66 + 92 * v;
				cairo_set_line_width(c, 7 * (1 - u) + 1.2);
				cairo_set_source_rgba(c, lerp(1, k[0], u), lerp(.92, k[1], u), 1, .75 * (1 - u));
				cairo_move_to(c, cos(turn + u * 1.9) * r, sin(turn + u * 1.9) * r);
				cairo_line_to(c, cos(turn + v * 1.9) * s, sin(turn + v * 1.9) * s);
				cairo_stroke(c);
			}
		}
		anim_finish(c);
	}
}

static float
reach(struct anim *a)
{
	return hypotf(a->body.width, a->body.height) / 2 + 14;
}

/* the window through a round opening with this radius, and trails of light that chase each other around it */
static void
brink(struct anim *a, float r, float light)
{
	struct wlr_box *b = &a->body;
	float cx = b->width / 2.f, cy = b->height / 2.f;
	int n = MIN(BANDS, MAX(b->height / 4, 1));
	for (int i = 0; i < n; i++) {
		int y0 = b->height * i / n, h = b->height * (i + 1) / n - y0;
		float dy = y0 + h / 2.f - cy, q = r * r - dy * dy, half = q > 0 ? MIN(sqrtf(q), cx) : 0;
		anim_part(a, part(a, i), cx - half, y0, half * 2, h);
	}
	for (int i = 0; i < HALO; i++) {
		int arm = i % ARMS, back = i / ARMS, len = HALO / ARMS;
		float fade = 1 - back / (float)len, ang = arm * 6.28319f / ARMS - a->ms / 190 + back * .075f;
		float x = cosf(ang) * (r + back * .7f), y = sinf(ang) * (r + back * .7f), d = MIN(MAX(r * .16f, 20), 54) * (.35f + .65f * fade);
		bool in = fabsf(x) < cx + 16 && fabsf(y) < cy + 16;
		anim_place(glow(a, &a->edge[i], back < 2 ? anim_art.hot : anim_art.glow), b->x + cx + x - d / 2,
			b->y + cy + y - d / 2, d, d, in ? light * fade : 0);
	}
}

static void
hole(struct anim *a, float size, float opacity)
{
	int f = DISCS - 1 - (int)(a->ms / 32) % DISCS;
	anim_place(art(a, &a->extra[0], DISC + f), a->body.x + (a->body.width - size) / 2,
		a->body.y + (a->body.height - size) / 2, size, size, opacity);
}

static void
falling_in(struct anim *a, int n, float over)
{
	struct wlr_box *b = &a->body;
	float cx = b->x + b->width / 2.f, cy = b->y + b->height / 2.f, r = reach(a) * .8f;
	for (int i = 0; i < n; i++) {
		float ang = rnd() * 6.283f, d = r * (.35f + rnd() * .75f);
		anim_spark(a, cx + cosf(ang) * d, cy + sinf(ang) * d, cx + cosf(ang + .8f) * 16, cy + sinf(ang + .8f) * 16,
			rnd() * over, 240 + rnd() * 220, 5 + rnd() * 10)->inward = true;
	}
}

static void
void_begin_cast(struct anim *a)
{
	falling_in(a, 26, 200);
}

static void
void_begin_after(struct anim *a)
{
	falling_in(a, 24, 200);
}

static void
void_cast(struct anim *a, float t)
{
	hole(a, 250 * MAX(out_back(span(t, 0, .6f)), 0), span(t, 0, .1f));
}

static void
void_reveal(struct anim *a, float t)
{
	hole(a, 250 + 120 * t, 1 - span(t, 0, .22f));
	brink(a, lerp(46, reach(a), in_out(span(t, 0, .92f))), span(t, 0, .1f) * (1 - span(t, .84f, .96f)));
	anim_shadow(a, span(t, .75f, 1));
}

static void
void_leave(struct anim *a, float t)
{
	brink(a, reach(a) * (1 - in_out(span(t, .04f, 1))) + 40 * t, span(t, .02f, .14f));
	hole(a, 250, span(t, .8f, 1));
	anim_shadow(a, 1 - span(t, 0, .2f));
}

static void
void_after(struct anim *a, float t)
{
	hole(a, 250 * (1 - in_out(span(t, .15f, .95f))), 1 - span(t, .88f, 1));
}

/*
 * ---- radiance ----
 * A star lights up, lets down a single ray and sweeps it across, like a lighthouse; where the ray
 * has been, the window stands. Closing, it sweeps back.
 */

#define RAY 0
#define SUN 1
#define POOL 2
#define LINES 70
#define LEAN 70 /* the foot of the ray trails behind its star */

static void
radiance_art(void)
{
	float *k = anim_art.color, *q = anim_art.shade;
	cairo_t *c = canvas(RAY, 72, 4, false);
	if (!c) {
		return;
	}
	cairo_pattern_t *p = cairo_pattern_create_linear(0, 0, 72, 0);
	cairo_pattern_add_color_stop_rgba(p, 0, q[0], q[1], q[2], 0);
	cairo_pattern_add_color_stop_rgba(p, .3, k[0], k[1], k[2], .22);
	cairo_pattern_add_color_stop_rgba(p, .44, k[0], k[1], k[2], .75);
	cairo_pattern_add_color_stop_rgba(p, .5, 1, 1, .95, 1);
	cairo_pattern_add_color_stop_rgba(p, .56, k[0], k[1], k[2], .75);
	cairo_pattern_add_color_stop_rgba(p, .7, k[0], k[1], k[2], .22);
	cairo_pattern_add_color_stop_rgba(p, 1, q[0], q[1], q[2], 0);
	cairo_set_source(c, p);
	cairo_paint(c);
	cairo_pattern_destroy(p);
	anim_finish(c);
	if (!(c = canvas(SUN, 220, 220, true))) {
		return;
	}
	p = cairo_pattern_create_radial(0, 0, 0, 0, 0, 110);
	cairo_pattern_add_color_stop_rgba(p, 0, 1, 1, .94, 1);
	cairo_pattern_add_color_stop_rgba(p, .14, k[0], k[1], k[2], .7);
	cairo_pattern_add_color_stop_rgba(p, .45, q[0], q[1], q[2], .2);
	cairo_pattern_add_color_stop_rgba(p, 1, q[0], q[1], q[2], 0);
	cairo_set_source(c, p);
	cairo_paint(c);
	cairo_pattern_destroy(p);
	for (int i = 0; i < 16; i++) {
		double r = i % 4 == 0 ? 108 : i & 1 ? 46 : 68, w = .05, ang = i * M_PI / 8;
		p = cairo_pattern_create_radial(0, 0, 6, 0, 0, r);
		cairo_pattern_add_color_stop_rgba(p, 0, 1, 1, .92, .95);
		cairo_pattern_add_color_stop_rgba(p, 1, k[0], k[1], k[2], 0);
		cairo_set_source(c, p);
		cairo_move_to(c, 0, 0);
		cairo_line_to(c, cos(ang - w) * r, sin(ang - w) * r);
		cairo_line_to(c, cos(ang + w) * r, sin(ang + w) * r);
		cairo_close_path(c);
		cairo_fill(c);
		cairo_pattern_destroy(p);
	}
	anim_finish(c);
	if (!(c = canvas(POOL, 160, 40, true))) {
		return;
	}
	cairo_scale(c, 80, 20);
	p = cairo_pattern_create_radial(0, 0, 0, 0, 0, 1);
	cairo_pattern_add_color_stop_rgba(p, 0, 1, 1, .9, .8);
	cairo_pattern_add_color_stop_rgba(p, .4, k[0], k[1], k[2], .35);
	cairo_pattern_add_color_stop_rgba(p, 1, q[0], q[1], q[2], 0);
	cairo_set_source(c, p);
	cairo_paint(c);
	cairo_pattern_destroy(p);
	anim_finish(c);
	for (int i = 0; i < MAX_MOTES; i++) {
		if (!(c = anim_canvas(&anim_art.mote[i], 28, 28, true))) {
			return;
		}
		cairo_rotate(c, i * .4);
		for (int j = 0; j < 8; j++) {
			double ang = j * M_PI / 4, r = j & 1 ? 2.8 : 11;
			cairo_line_to(c, sin(ang) * r, -cos(ang) * r);
		}
		cairo_close_path(c);
		cairo_set_source_rgba(c, 1, .97, .80, 1);
		cairo_fill(c);
		anim_finish(c);
	}
}

/*
 * at: where the ray is, 0 before the left side and 1 past the right one. down: how far it reaches from
 * its star. window: show what lies behind it
 */
static void
ray(struct anim *a, float at, float down, float star, float opacity, bool window)
{
	struct wlr_box *b = &a->body;
	int n = MIN(MAX(b->height / 6, 12), LINES);
	float head = lerp(-24, b->width + LEAN + 24, at);
	for (int i = 0; i < n; i++) {
		int y0 = b->height * i / n, h = b->height * (i + 1) / n - y0;
		float v = (i + .5f) / n, x = head - v * LEAN, wide = 40 + 20 * v;
		if (window) {
			anim_part(a, part(a, i), 0, y0, MIN(MAX(roundf(x), 0), b->width), h);
		}
		anim_place(art(a, &a->edge[i], RAY), b->x + x - wide / 2, b->y + y0, wide, h, v <= down ? opacity * (1 - .3f * v) : 0);
	}
	float d = 190 * star * (1 + .05f * sinf(a->ms / 60));
	anim_place(art(a, &a->extra[0], SUN), b->x + head - d / 2, b->y - 4 - d / 2, d, d, star > .02f ? 1 : 0);
	float w = 150 * span(down, .8f, 1);
	anim_place(art(a, &a->extra[1], POOL), b->x + head - LEAN - w / 2, b->y + b->height - w * .13f, w, w * .26f, opacity);
}

static void
glitter(struct anim *a, int n, float over, bool back)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < n; i++) {
		float u = rnd();
		anim_spark(a, b->x + (back ? 1 - u : u) * b->width, b->y + rnd() * b->height, (back ? 1 : -1) * rnd() * 30,
			-(8 + rnd() * 40), u * over, 280 + rnd() * 320, 4 + rnd() * 8);
	}
}

static void
radiance_begin_reveal(struct anim *a)
{
	glitter(a, 22, 380, false);
}

static void
radiance_begin_leave(struct anim *a)
{
	glitter(a, 20, 340, true);
}

static void
radiance_cast(struct anim *a, float t)
{
	ray(a, 0, in_out(span(t, .35f, 1)), out_back(span(t, 0, .5f)), 1, false);
}

static void
radiance_reveal(struct anim *a, float t)
{
	float gone = span(t, .86f, 1);
	ray(a, in_out(span(t, 0, .92f)), 1, 1 - gone, 1 - gone, true);
	anim_shadow(a, span(t, .75f, 1));
}

static void
radiance_leave(struct anim *a, float t)
{
	ray(a, 1 - in_out(span(t, .08f, 1)), 1, out_back(span(t, 0, .2f)), span(t, 0, .12f), true);
	anim_shadow(a, 1 - span(t, 0, .2f));
}

static void
radiance_after(struct anim *a, float t)
{
	ray(a, 0, 1 - in_out(span(t, 0, .55f)), 1 - in_out(span(t, .45f, 1)), 1, false);
}

/*
 * ---- clockwork ----
 * The great clock appears, winds itself up and strikes; its hand goes round once, tick by tick,
 * and uncovers the window. Closing, time runs backwards.
 */

#define DIALS 6  /* pic[0..5]: the dial, its teeth a little further each time */
#define HANDS 24 /* pic[6..29]: the hand, all around */
#define DIAL 380
#define TICKS 74
#define BEADS 34

static void
cog_path(cairo_t *c, double r, int teeth, double depth, double turn)
{
	for (int i = 0; i < teeth * 4; i++) {
		double ang = turn + (i + (i % 4 == 0 ? .25 : i % 4 == 1 ? -.25 : 0)) * 2 * M_PI / (teeth * 4);
		double q = i % 4 < 2 ? r : r - depth;
		cairo_line_to(c, cos(ang) * q, sin(ang) * q);
	}
	cairo_close_path(c);
}

static void
brass(cairo_t *c, double r)
{
	float *k = anim_art.color, *q = anim_art.shade;
	cairo_pattern_t *p = cairo_pattern_create_linear(-r * .6, -r, r * .6, r);
	cairo_pattern_add_color_stop_rgb(p, 0, lerp(k[0], 1, .45), lerp(k[1], 1, .45), lerp(k[2], 1, .45));
	cairo_pattern_add_color_stop_rgb(p, .45, k[0], k[1], k[2]);
	cairo_pattern_add_color_stop_rgb(p, 1, q[0], q[1], q[2]);
	cairo_set_source(c, p);
	cairo_pattern_destroy(p);
}

static void
clockwork_art(void)
{
	float *k = anim_art.color, *q = anim_art.shade;
	for (int f = 0; f < DIALS; f++) {
		cairo_t *c = canvas(f, DIAL, DIAL, true);
		if (!c) {
			return;
		}
		cairo_set_fill_rule(c, CAIRO_FILL_RULE_EVEN_ODD);
		cairo_pattern_t *p = cairo_pattern_create_radial(0, 0, 0, 0, 0, 160);
		cairo_pattern_add_color_stop_rgba(p, 0, 1, .95, .80, .55);
		cairo_pattern_add_color_stop_rgba(p, .8, k[0], k[1], k[2], .22);
		cairo_pattern_add_color_stop_rgba(p, 1, q[0], q[1], q[2], .30);
		cairo_set_source(c, p);
		cairo_arc(c, 0, 0, 160, 0, 2 * M_PI);
		cairo_fill(c);
		cairo_pattern_destroy(p);
		cog_path(c, 186, 30, 13, f * 2 * M_PI / 30 / DIALS);
		cairo_new_sub_path(c);
		cairo_arc(c, 0, 0, 152, 0, 2 * M_PI);
		brass(c, 186);
		cairo_fill_preserve(c);
		cairo_set_line_width(c, 1.6);
		cairo_set_source_rgba(c, .22, .10, .03, .8);
		cairo_stroke(c);
		/* a smaller wheel in the middle turns the other way, twice as fast */
		cog_path(c, 58, 12, 9, -f * 2 * M_PI / 12 / DIALS);
		cairo_new_sub_path(c);
		cairo_arc(c, 0, 0, 38, 0, 2 * M_PI);
		brass(c, 58);
		cairo_fill_preserve(c);
		cairo_set_source_rgba(c, .22, .10, .03, .7);
		cairo_stroke(c);
		for (int i = 0; i < 12; i++) {
			cairo_save(c);
			cairo_rotate(c, i * M_PI / 6);
			double l = i % 3 ? 16 : 27, w = i % 3 ? 4.5 : 8;
			cairo_rectangle(c, -w / 2, -144, w, l);
			cairo_set_source_rgba(c, 1, .96, .84, 1);
			cairo_fill_preserve(c);
			cairo_set_line_width(c, 1.4);
			cairo_set_source_rgba(c, .30, .14, .04, .9);
			cairo_stroke(c);
			cairo_restore(c);
		}
		anim_finish(c);
	}
	for (int f = 0; f < HANDS; f++) {
		cairo_t *c = canvas(DIALS + f, DIAL / 2, DIAL / 2, true);
		if (!c) {
			return;
		}
		cairo_scale(c, .5, .5);
		cairo_rotate(c, f * 2 * M_PI / HANDS);
		cairo_move_to(c, 0, -132);
		cairo_line_to(c, 11, -96);
		cairo_line_to(c, 5, -88);
		cairo_line_to(c, 7, 30);
		cairo_line_to(c, -7, 30);
		cairo_line_to(c, -5, -88);
		cairo_line_to(c, -11, -96);
		cairo_close_path(c);
		cairo_set_source_rgba(c, 1, .97, .86, 1);
		cairo_fill_preserve(c);
		cairo_set_line_width(c, 3);
		cairo_set_source_rgba(c, .34, .16, .05, 1);
		cairo_stroke(c);
		cairo_arc(c, 0, 0, 15, 0, 2 * M_PI);
		brass(c, 15);
		cairo_fill(c);
		anim_finish(c);
	}
	for (int i = 0; i < MAX_MOTES; i++) {
		cairo_t *c = anim_canvas(&anim_art.mote[i], 30, 30, true);
		if (!c) {
			return;
		}
		cairo_set_fill_rule(c, CAIRO_FILL_RULE_EVEN_ODD);
		cog_path(c, 13 - i % 2 * 2, 7 + i % 2 * 2, 4, i * .3);
		cairo_new_sub_path(c);
		cairo_arc(c, 0, 0, 4, 0, 2 * M_PI);
		brass(c, 13);
		cairo_fill(c);
		anim_finish(c);
	}
}

/* turns: how far the hand has gone round */
static void
dial(struct anim *a, float size, float turns, float opacity)
{
	float d = MIN(MAX(MIN(a->body.width, a->body.height) * .8f, 150), 430) * size;
	float x = a->body.x + (a->body.width - d) / 2, y = a->body.y + (a->body.height - d) / 2;
	turns -= floorf(turns);
	anim_place(art(a, &a->extra[0], (int)(a->ms / 40) % DIALS), x, y, d, d, opacity);
	anim_place(art(a, &a->extra[1], DIALS + (int)(turns * HANDS + .5f) % HANDS), x, y, d, d, opacity);
}

/* what the hand has passed: from the middle outwards between *from and *to, in one half of a row */
static void
swept(float turn, float dy, float wide, float *from, float *to)
{
	*from = 0;
	*to = wide;
	if (turn >= (float)M_PI) {
		return;
	}
	if (dy < 0) { /* the first quarter */
		*to = turn >= (float)M_PI_2 ? wide : MIN(wide, -dy * tanf(turn));
	} else {
		*from = turn <= (float)M_PI_2 ? wide : MIN(wide, dy * tanf((float)M_PI - turn));
	}
}

static void
sweep(struct anim *a, float turn, float light)
{
	struct wlr_box *b = &a->body;
	float cx = b->width / 2.f, cy = b->height / 2.f, full = 2 * (float)M_PI;
	int n = MIN(TICKS, MAX(b->height / 4, 1));
	turn = MIN(MAX(turn, 0), full);
	for (int i = 0; i < n; i++) {
		int y0 = b->height * i / n, h = b->height * (i + 1) / n - y0;
		float dy = y0 + h / 2.f - cy, from = 0, to = 0;
		swept(turn, dy, cx, &from, &to);
		anim_part(a, part(a, i * 2), cx + from, y0, turn > 0 ? to - from : 0, h);
		swept(turn - (float)M_PI, -dy, cx, &from, &to);
		anim_part(a, part(a, i * 2 + 1), cx - to, y0, turn > (float)M_PI ? to - from : 0, h);
	}
	/* the hand itself, as long as the window reaches in that direction */
	float sx = sinf(turn), sy = -cosf(turn);
	float len = MIN(fabsf(sx) > .001f ? cx / fabsf(sx) : 1e6f, fabsf(sy) > .001f ? cy / fabsf(sy) : 1e6f);
	for (int i = 0; i < BEADS; i++) {
		float r = len * (i + .3f) / BEADS, d = i % 6 == 3 ? 30 : MAX(len / BEADS * 2.4f, 26);
		struct lab_data_buffer *pic = i % 6 == 3 && anim_art.mote[i & 3] ? anim_art.mote[i & 3] : anim_art.hot;
		anim_place(glow(a, &a->edge[i], pic), b->x + cx + sx * r - d / 2, b->y + cy + sy * r - d / 2, d, d, light);
	}
}

/* a hand does not glide, it ticks */
static float
ticking(float t)
{
	float k = clamp01(t) * 12, whole = floorf(k);
	return MIN((whole + out_cubic(clamp01((k - whole) * 1.7f))) / 12, 1);
}

static void
cogs(struct anim *a, float over)
{
	struct wlr_box *b = &a->body;
	float cx = b->x + b->width / 2.f, cy = b->y + b->height / 2.f, r = MIN(b->width, b->height) * .3f;
	for (int i = 0; i < 24; i++) {
		float ang = i * .2618f + rnd() * .2f, d = 50 + rnd() * 110;
		anim_spark(a, cx + cosf(ang) * r, cy + sinf(ang) * r, cosf(ang) * d, sinf(ang) * d + 40,
			over + rnd() * 90, 300 + rnd() * 320, 9 + rnd() * 10);
	}
}

static void
clockwork_begin_reveal(struct anim *a)
{
	cogs(a, 0);
}

static void
clockwork_begin_after(struct anim *a)
{
	cogs(a, 260);
}

static void
clockwork_cast(struct anim *a, float t)
{
	dial(a, lerp(.3f, 1, out_back(span(t, 0, .45f))), in_out(span(t, .15f, .95f)) * 2, span(t, 0, .2f));
}

static void
clockwork_reveal(struct anim *a, float t)
{
	sweep(a, ticking(span(t, 0, .93f)) * 2 * (float)M_PI, 1 - span(t, .90f, .98f));
	anim_shadow(a, span(t, .75f, 1));
}

static void
clockwork_leave(struct anim *a, float t)
{
	sweep(a, (1 - ticking(span(t, .03f, 1))) * 2 * (float)M_PI, span(t, 0, .08f));
	anim_shadow(a, 1 - span(t, 0, .2f));
}

static void
clockwork_after(struct anim *a, float t)
{
	float out = in_out(span(t, .62f, 1));
	dial(a, lerp(1, .15f, out), -in_out(span(t, 0, .8f)) * 1.5f, span(t, 0, .12f) * (1 - span(t, .85f, 1)));
}

const struct anim_effect effect_tide = { .name = "tide", .ms = { 380, 460, 400, 380 },
	.color = 0x7fdcff, .shade = 0x1668b0, .drift = .7f, .make_art = tide_art,
	.begin = { splash, tide_begin_reveal, tide_begin_leave, splash },
	.draw = { tide_cast, tide_reveal, tide_leave, tide_after } };

const struct anim_effect effect_grove = { .name = "grove", .ms = { 420, 420, 360, 440 },
	.color = 0xffb0cc, .shade = 0x4a9a3c, .drift = .6f, .make_art = grove_art,
	.begin = { NULL, grove_begin_reveal, NULL, grove_begin_after },
	.draw = { grove_cast, grove_reveal, grove_leave, grove_after } };

const struct anim_effect effect_void = { .name = "void", .ms = { 380, 420, 380, 340 },
	.color = 0xc58cff, .shade = 0x4a16a0, .drift = 0, .make_art = void_art,
	.begin = { void_begin_cast, NULL, NULL, void_begin_after },
	.draw = { void_cast, void_reveal, void_leave, void_after } };

const struct anim_effect effect_radiance = { .name = "radiance", .ms = { 360, 480, 440, 340 },
	.color = 0xffe6a0, .shade = 0xe09a30, .drift = -.6f, .make_art = radiance_art,
	.begin = { NULL, radiance_begin_reveal, radiance_begin_leave, NULL },
	.draw = { radiance_cast, radiance_reveal, radiance_leave, radiance_after } };

const struct anim_effect effect_clockwork = { .name = "clockwork", .ms = { 540, 620, 520, 420 },
	.color = 0xf2bc62, .shade = 0x8a4a1c, .drift = .5f, .make_art = clockwork_art,
	.begin = { NULL, clockwork_begin_reveal, NULL, clockwork_begin_after },
	.draw = { clockwork_cast, clockwork_reveal, clockwork_leave, clockwork_after } };

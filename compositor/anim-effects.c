// SPDX-License-Identifier: GPL-2.0-only
/*
 * Mosslight: the looks a window can open and close with.
 *
 * Every look is a play in acts (see anim-private.h): the spell alone, then the window; the
 * window goes, then the spell alone. One rule keeps it tidy: a window is only ever shown
 * solid and at its real size, uncovered by an edge of light, fire or ice that travels over it.
 *
 * More of them are in anim-spells.c and anim-schools.c.
 *
 * To add one: write its acts and add an entry to the table at the bottom. Then describe it in
 * shell/core/schools.json and run compositor/build.sh.
 */
#define _GNU_SOURCE
#include <cairo.h>
#include <math.h>
#include "anim-private.h"
#include "buffer.h"
#include "common/macros.h"

cairo_t *
anim_canvas(struct lab_data_buffer **slot, int w, int h, bool centred)
{
	struct lab_data_buffer *b = buffer_create_cairo(w, h, 1);
	if (!b) {
		return NULL;
	}
	*slot = b;
	cairo_t *c = cairo_create(b->surface);
	if (centred) {
		cairo_translate(c, w / 2.0, h / 2.0);
	}
	return c;
}

void
anim_finish(cairo_t *c)
{
	cairo_surface_flush(cairo_get_target(c));
	cairo_destroy(c);
}

static cairo_t *
canvas(int slot, int w, int h, bool centred)
{
	return anim_canvas(&anim_art.pic[slot], w, h, centred);
}

#define finish anim_finish

/* the whole window, in place and solid */
static void
window(struct anim *a, float shadow)
{
	if (!a->ghost) {
		a->ghost = anim_piece(a, a->buffer);
	}
	anim_part(a, a->ghost, 0, 0, a->body.width, a->body.height);
	anim_shadow(a, shadow);
}

/* ---- gentle: grow in, shrink out ---- */

static void
gentle_reveal(struct anim *a, float t)
{
	anim_zoom(a, lerp(.90f, 1, out_cubic(t)), 8 * (1 - out_cubic(t)), out_cubic(clamp01(t * 1.7f)));
}

static void
gentle_leave(struct anim *a, float t)
{
	anim_zoom(a, lerp(1, .92f, out_cubic(t)), 0, 1 - out_cubic(t));
}

/*
 * ---- arcane ----
 * A circle of runes writes itself into the air, turns, and folds into a slit of light. The slit
 * parts like a curtain and the window stands behind it. Closing is the same, backwards.
 */

#define TURNS 14 /* pictures of the circle, each turned a little further */
#define CIRCLE 380

static void
polygon(cairo_t *c, double r, int n, double turn)
{
	for (int i = 0; i <= n; i++) {
		cairo_line_to(c, cos(turn + i * 2 * M_PI / n) * r, sin(turn + i * 2 * M_PI / n) * r);
	}
	cairo_close_path(c);
}

static void
rune(cairo_t *c, int m, double s)
{
	cairo_move_to(c, 0, -s);
	cairo_line_to(c, 0, s);
	cairo_move_to(c, 0, -s + (m % 3) * s * .45);
	cairo_line_to(c, s * .7, -s * .45 + (m % 3) * s * .45);
	cairo_line_to(c, m > 2 ? 0 : s * .7, m > 2 ? s * .1 : s * .55);
	if (m % 2) {
		cairo_move_to(c, 0, 0);
		cairo_line_to(c, -s * .7, s * .55);
	}
}

static void
arcane_art(void)
{
	float *k = anim_art.color, *q = anim_art.shade;
	for (int i = 0; i < MAX_MOTES; i++) { /* its sparks are small runes */
		cairo_t *c = anim_canvas(&anim_art.mote[i], 30, 30, true);
		if (!c) {
			return;
		}
		cairo_set_line_cap(c, CAIRO_LINE_CAP_ROUND);
		cairo_rotate(c, (i - 1.5) * .3);
		for (int pass = 0; pass < 2; pass++) {
			cairo_set_line_width(c, pass ? 2 : 7);
			cairo_set_source_rgba(c, pass ? 1 : k[0], pass ? .93 : k[1], 1, pass ? 1 : .38);
			rune(c, (i * 7 + 3) % 6, 9);
			cairo_stroke(c);
		}
		finish(c);
	}
	for (int f = 0; f < TURNS; f++) {
		cairo_t *c = canvas(f, CIRCLE, CIRCLE, true);
		if (!c) {
			return;
		}
		double turn = f * M_PI / 180 * 3.2;
		cairo_pattern_t *p = cairo_pattern_create_radial(0, 0, 0, 0, 0, CIRCLE / 2.0);
		cairo_pattern_add_color_stop_rgba(p, 0, 1, .95, 1, .55);
		cairo_pattern_add_color_stop_rgba(p, .22, k[0], k[1], k[2], .26);
		cairo_pattern_add_color_stop_rgba(p, .80, q[0], q[1], q[2], .20);
		cairo_pattern_add_color_stop_rgba(p, 1, q[0], q[1], q[2], 0);
		cairo_set_source(c, p);
		cairo_paint(c);
		cairo_pattern_destroy(p);
		cairo_scale(c, CIRCLE / 420.0, CIRCLE / 420.0);
		cairo_set_line_join(c, CAIRO_LINE_JOIN_ROUND);
		cairo_set_line_cap(c, CAIRO_LINE_CAP_ROUND);
		/* every line twice: a wide glow under a bright core */
		for (int pass = 0; pass < 2; pass++) {
			double wide = pass ? 0 : 7;
			if (pass) {
				cairo_set_source_rgba(c, lerp(k[0], 1, .65), lerp(k[1], 1, .65), 1, .97);
			} else {
				cairo_set_source_rgba(c, k[0], k[1], k[2], .32);
			}
			static const double ring[4][2] = { { 186, 3 }, { 148, 1.8 }, { 74, 1.8 }, { 30, 1.4 } };
			for (int i = 0; i < 4; i++) {
				cairo_set_line_width(c, ring[i][1] + wide);
				cairo_new_sub_path(c);
				cairo_arc(c, 0, 0, ring[i][0], 0, 2 * M_PI);
				cairo_stroke(c);
			}
			cairo_set_line_width(c, 1.7 + wide);
			polygon(c, 148, 3, -M_PI / 2 - turn);
			cairo_stroke(c);
			polygon(c, 148, 3, M_PI / 2 - turn);
			cairo_stroke(c);
			for (int i = 0; i < 16; i++) { /* the outer runes turn the other way */
				cairo_save(c);
				cairo_rotate(c, i * M_PI / 8 + turn);
				cairo_translate(c, 0, -167);
				cairo_set_line_width(c, 2.2 + wide * .5);
				rune(c, (i * 7 + 3) % 6, 10);
				cairo_stroke(c);
				cairo_restore(c);
			}
			for (int i = 0; i < 6; i++) { /* and six around the heart */
				cairo_save(c);
				cairo_rotate(c, i * M_PI / 3 - turn);
				cairo_translate(c, 0, -52);
				cairo_set_line_width(c, 1.8 + wide * .4);
				rune(c, (i * 5 + 1) % 6, 9);
				cairo_stroke(c);
				cairo_restore(c);
			}
		}
		finish(c);
	}
}

static float
circle_size(struct anim *a)
{
	return MIN(MAX(MIN(a->body.width, a->body.height) * .82f, 150), 440);
}

/* fold: 0 a full circle, 1 a slit as tall as the window */
static void
circle(struct anim *a, float size, float turned, float fold, float opacity)
{
	int f = MIN((int)(clamp01(turned) * TURNS), TURNS - 1);
	for (int i = 0; i < TURNS; i++) {
		if (i == f && !a->piece[i]) {
			a->piece[i] = anim_art_piece(a, anim_art.pic[i]);
		}
		if (i != f) {
			anim_place(a->piece[i], 0, 0, 0, 0, 0);
		}
	}
	float d = circle_size(a) * size, cx = a->body.x + a->body.width / 2.f;
	float cy = a->body.y + a->body.height / 2.f, e = in_out(fold);
	float w = lerp(d, 6, e), h = lerp(d, a->body.height * .9f, e * e);
	anim_place(a->piece[f], cx - w / 2, cy - h / 2, w, h, opacity * (1 - span(fold, .75f, 1)));
	if (!a->extra[0]) {
		a->extra[0] = anim_art_piece(a, anim_art.beam);
	}
	float bw = lerp(120, 44, e), bh = lerp(d * .7f, a->body.height + 40, e);
	anim_place(a->extra[0], cx - bw / 2, cy - bh / 2, bw, bh, opacity * span(fold, .15f, .8f));
}

static void
arcane_begin_cast(struct anim *a)
{
	float cx = a->body.x + a->body.width / 2.f, cy = a->body.y + a->body.height / 2.f;
	float r = circle_size(a) * .5f;
	for (int i = 0; i < 20; i++) { /* motes gather */
		float ang = rnd() * 6.283f, d = r * (1.1f + rnd() * .7f);
		anim_spark(a, cx + cosf(ang) * d, cy + sinf(ang) * d, cx + cosf(ang + .9f) * r * .3f,
			cy + sinf(ang + .9f) * r * .3f, rnd() * 160, 240 + rnd() * 140, 6 + rnd() * 9)->inward = true;
	}
}

static void
arcane_cast(struct anim *a, float t)
{
	float grow = out_back(span(t, 0, .5f));
	circle(a, lerp(.2f, 1, grow), t / .8f, span(t, .66f, 1), span(t, 0, .22f));
}

/* two columns of light with the window between them */
static void
curtain(struct anim *a, float open, float light, float shadow)
{
	float half = a->body.width / 2.f * open, cx = a->body.width / 2.f;
	if (!a->ghost) {
		a->ghost = anim_piece(a, a->buffer);
	}
	anim_part(a, a->ghost, cx - half, 0, half * 2, a->body.height);
	anim_shadow(a, shadow);
	for (int i = 0; i < 2; i++) {
		if (!a->extra[i]) {
			a->extra[i] = anim_art_piece(a, anim_art.beam);
		}
		float x = a->body.x + (i ? cx + half : cx - half);
		anim_place(a->extra[i], x - 33, a->body.y - 22, 66, a->body.height + 44, light);
	}
}

static void
arcane_begin_reveal(struct anim *a)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < MAX_SPARKS; i++) { /* thrown outwards as the light passes */
		int side = i & 1 ? 1 : -1;
		float u = rnd(), y = b->y + rnd() * b->height;
		anim_spark(a, b->x + b->width / 2.f + side * u * b->width / 2.f, y,
			side * (20 + rnd() * 50), (rnd() - .5f) * 50, u * 230, 200 + rnd() * 260, 5 + rnd() * 10);
	}
}

static void
arcane_reveal(struct anim *a, float t)
{
	curtain(a, in_out(span(t, 0, .82f)), 1 - span(t, .74f, 1), span(t, .7f, 1));
}

static void
arcane_leave(struct anim *a, float t)
{
	curtain(a, 1 - in_out(span(t, .12f, 1)), span(t, 0, .14f), 1 - span(t, 0, .2f));
}

static void
arcane_begin_after(struct anim *a)
{
	float cx = a->body.x + a->body.width / 2.f, cy = a->body.y + a->body.height / 2.f;
	for (int i = 0; i < 26; i++) {
		float ang = rnd() * 6.283f, d = 60 + rnd() * circle_size(a) * .5f;
		anim_spark(a, cx, cy, cosf(ang) * d, sinf(ang) * d, 230 + rnd() * 60, 260 + rnd() * 160, 6 + rnd() * 10);
	}
}

static void
arcane_after(struct anim *a, float t)
{
	float size = t < .55f ? 1 : lerp(1, .12f, in_out(span(t, .55f, .95f)));
	circle(a, size, 1 - t, 1 - span(t, 0, .38f), 1 - span(t, .8f, 1));
}

/*
 * ---- fire ----
 * Flames catch along the ground and climb; below them the window is left standing, fresh from
 * the forge. Closing, it burns away from the bottom up and embers drift off.
 */

#define STRIPS 104
#define FLAMES 72 /* pictures: 0..7, one flame at eight moments; 8, a bed of embers */

static void
fire_art(void)
{
	for (int f = 0; f < 8; f++) {
		cairo_t *c = canvas(f, 48, 72, false);
		if (!c) {
			return;
		}
		static const double tone[4][5] = { { .85, .18, .02, .55, 1 }, { 1, .42, .05, .8, .80 },
			{ 1, .72, .22, .9, .56 }, { 1, .96, .72, .95, .30 } };
		for (int i = 0; i < 4; i++) {
			double s = tone[i][4], a = f * M_PI / 4 + i * .5, w = 19 * s, h = 62 * s;
			double sway = sin(a) * 7 * s, tip = 70 - h * (1 + .08 * sin(a * 2));
			cairo_pattern_t *p = cairo_pattern_create_linear(0, tip, 0, 72);
			cairo_pattern_add_color_stop_rgba(p, 0, tone[i][0], tone[i][1], tone[i][2], 0);
			cairo_pattern_add_color_stop_rgba(p, .35, tone[i][0], tone[i][1], tone[i][2], tone[i][3]);
			cairo_pattern_add_color_stop_rgba(p, .8, tone[i][0], tone[i][1], tone[i][2], tone[i][3]);
			cairo_pattern_add_color_stop_rgba(p, 1, tone[i][0], tone[i][1], tone[i][2], 0);
			cairo_set_source(c, p);
			cairo_move_to(c, 24 - w, 60);
			cairo_curve_to(c, 24 - w, 60 - h * .45, 24 - w * .3 + sway, 60 - h * .5, 24 + sway * 1.5, tip);
			cairo_curve_to(c, 24 + w * .5 + sway, 60 - h * .45, 24 + w, 60 - h * .4, 24 + w, 60);
			cairo_curve_to(c, 24 + w * .8, 74, 24 - w * .8, 74, 24 - w, 60);
			cairo_fill(c);
			cairo_pattern_destroy(p);
		}
		finish(c);
	}
	cairo_t *c = canvas(8, 160, 60, true);
	if (c) {
		cairo_scale(c, 80, 30);
		cairo_pattern_t *p = cairo_pattern_create_radial(0, 0, 0, 0, 0, 1);
		cairo_pattern_add_color_stop_rgba(p, 0, 1, .82, .42, .85);
		cairo_pattern_add_color_stop_rgba(p, .4, 1, .42, .08, .5);
		cairo_pattern_add_color_stop_rgba(p, 1, .8, .12, 0, 0);
		cairo_set_source(c, p);
		cairo_paint(c);
		cairo_pattern_destroy(p);
		finish(c);
	}
}

static int
flames(struct anim *a)
{
	return MIN(MAX(a->body.width / 15, 8), FLAMES);
}

/* flame i with its foot at (x, y); flames flicker by themselves */
static void
flame(struct anim *a, int i, float x, float y, float height, float opacity)
{
	int f = ((int)(a->ms / 48) + i * 3) % 8;
	if (!a->edge[i]) {
		a->edge[i] = anim_art_piece(a, anim_art.pic[f]);
	} else if (anim_art.pic[f]) {
		wlr_scene_buffer_set_buffer(a->edge[i], &anim_art.pic[f]->base);
	}
	/* every flame has a size of its own; small ones fill the gaps between tall ones */
	float own = .55f + .75f * powf(.5f + .5f * sinf(i * 2.4f + i * i * .7f), 1.6f);
	float h = height * own * (.88f + .2f * sinf(a->ms / 63 + i * 1.9f)), w = MAX(h * .80f, 30);
	anim_place(a->edge[i], x - w / 2 + 4 * sinf(i * 3.1f), y - h * .84f, w, h, opacity);
}

static void
fire_begin(struct anim *a)
{
	float seed = rnd() * 20;
	for (int i = 0; i < STRIPS; i++) {
		a->rough[i] = clamp01(.5f + .27f * sinf(seed + i * .09f) + .13f * sinf(seed * 3 + i * .27f)
			+ .07f * sinf(seed * 7 + i * .8f) + .05f * (rnd() - .5f));
	}
	struct wlr_box *b = &a->body;
	for (int i = 0; i < 26; i++) { /* sparks leave the edge as it passes */
		float u = rnd();
		anim_spark(a, b->x + rnd() * b->width, b->y + b->height * (1 - u), (rnd() - .5f) * 70,
			-(30 + rnd() * 80), u * 300, 260 + rnd() * 380, 5 + rnd() * 11);
	}
}

static void
fire_begin_cast(struct anim *a)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < 14; i++) {
		float u = rnd() - .5f;
		anim_spark(a, b->x + b->width * (.5f + u), b->y + b->height, (rnd() - .5f) * 40,
			-(40 + rnd() * 70), fabsf(u) * 340, 300 + rnd() * 250, 5 + rnd() * 9);
	}
}

/* catch: how far the fire has spread along the ground, from the middle */
static void
fire_cast(struct anim *a, float t)
{
	struct wlr_box *b = &a->body;
	int n = flames(a);
	float c = in_out(span(t, 0, .75f)), w = b->width * c + 60;
	if (!a->extra[0]) {
		a->extra[0] = anim_art_piece(a, anim_art.pic[8]);
	}
	anim_place(a->extra[0], b->x + b->width / 2.f - w / 2, b->y + b->height - 30, w, 54, span(t, 0, .3f));
	for (int i = 0; i < n; i++) {
		float u = (i + .5f) / n, on = span(c * 1.25f - fabsf(u - .5f) * 2, 0, .25f);
		flame(a, i, b->x + u * b->width, b->y + b->height + 6, 78 * on, on);
	}
}

/* line: 0 at the foot of the window, 1 above its top. below: show what is under the line */
static void
fire_line(struct anim *a, float t, bool below, float fade)
{
	struct wlr_box *b = &a->body;
	int n = flames(a);
	for (int i = 0; i < STRIPS; i++) {
		int x0 = b->width * i / STRIPS, w = b->width * (i + 1) / STRIPS - x0;
		if (!a->piece[i]) {
			a->piece[i] = anim_piece(a, a->buffer);
			if (!a->piece[i]) {
				return;
			}
		}
		float y = b->height * (1 - clamp01(t * 1.3f - a->rough[i] * .3f));
		if (below) {
			anim_part(a, a->piece[i], x0, y, w, b->height - y);
		} else {
			anim_part(a, a->piece[i], x0, 0, w, y);
		}
	}
	for (int i = 0; i < n; i++) {
		float u = (i + .5f) / n, line = clamp01(t * 1.3f - a->rough[(int)(u * STRIPS)] * .3f);
		flame(a, i, b->x + u * b->width, b->y + b->height * (1 - line) + 13, 78 * fade,
			line >= 1 ? 0 : fade);
	}
}

static void
fire_reveal(struct anim *a, float t)
{
	fire_line(a, span(t, 0, .92f), true, 1 - span(t, .8f, 1));
	anim_shadow(a, span(t, .75f, 1));
}

static void
fire_leave(struct anim *a, float t)
{
	fire_line(a, span(t, .06f, 1), false, span(t, 0, .1f));
	anim_shadow(a, 1 - span(t, 0, .18f));
}

/*
 * ---- frost ----
 * Ice grows out of the air, tile by tile, into a solid block; it cracks, falls away, and the
 * window stands clear. Closing, rime creeps over the window and the whole of it shatters.
 */

#define PANE_W 480
#define PANE_H 320
#define GRID_X 8
#define GRID_Y 5
#define SHARDS (GRID_X * GRID_Y * 2)
#define SHARD_ART 8 /* pic[8...]: the shards of the block of ice */

/* corners of the shards, 0..1 across the window; the same cracks every time */
static float knot[GRID_Y + 1][GRID_X + 1][2];

static void
make_cracks(void)
{
	for (int y = 0; y <= GRID_Y; y++) {
		for (int x = 0; x <= GRID_X; x++) {
			bool rim_x = x == 0 || x == GRID_X, rim_y = y == 0 || y == GRID_Y;
			knot[y][x][0] = (x + (rim_x ? 0 : (rnd() - .5f) * .85f)) / GRID_X;
			knot[y][x][1] = (y + (rim_y ? 0 : (rnd() - .5f) * .85f)) / GRID_Y;
		}
	}
}

struct shard { float x[3], y[3], left, top, w, h, cx, cy; };

static struct shard
shard(int i)
{
	int gx = i / 2 % GRID_X, gy = i / 2 / GRID_X, half = i & 1;
	bool lean = (gx * 7 + gy * 3) & 1; /* which way this cell is cut */
	static const int corner[2][2][3][2] = {
		{ { { 0, 0 }, { 1, 0 }, { 0, 1 } }, { { 1, 0 }, { 1, 1 }, { 0, 1 } } },
		{ { { 0, 0 }, { 1, 0 }, { 1, 1 } }, { { 0, 0 }, { 1, 1 }, { 0, 1 } } } };
	struct shard s = { .left = 1, .top = 1 };
	float right = 0, bottom = 0;
	for (int k = 0; k < 3; k++) {
		const int *c = corner[lean][half][k];
		s.x[k] = knot[gy + c[1]][gx + c[0]][0];
		s.y[k] = knot[gy + c[1]][gx + c[0]][1];
		s.left = MIN(s.left, s.x[k]);
		s.top = MIN(s.top, s.y[k]);
		right = MAX(right, s.x[k]);
		bottom = MAX(bottom, s.y[k]);
		s.cx += s.x[k] / 3;
		s.cy += s.y[k] / 3;
	}
	s.w = right - s.left;
	s.h = bottom - s.top;
	return s;
}

/* cut shard i out of a picture that is w x h, with a bright broken edge */
static struct lab_data_buffer *
cut_shard(int i, cairo_surface_t *from, int w, int h, cairo_surface_t *over)
{
	struct shard s = shard(i);
	int sw = MAX(ceilf(s.w * w), 2), sh = MAX(ceilf(s.h * h), 2);
	struct lab_data_buffer *b = buffer_create_cairo(sw, sh, 1);
	if (!b) {
		return NULL;
	}
	cairo_t *c = cairo_create(b->surface);
	cairo_translate(c, -s.left * w, -s.top * h);
	for (int k = 0; k < 3; k++) {
		cairo_line_to(c, s.x[k] * w, s.y[k] * h);
	}
	cairo_close_path(c);
	cairo_set_source_surface(c, from, 0, 0);
	cairo_fill_preserve(c);
	if (over) {
		cairo_save(c);
		cairo_clip_preserve(c);
		cairo_scale(c, (double)w / PANE_W, (double)h / PANE_H);
		cairo_set_source_surface(c, over, 0, 0);
		cairo_paint(c);
		cairo_restore(c);
	}
	cairo_set_line_width(c, w / 300.0 + .8);
	cairo_set_source_rgba(c, .88, .97, 1, .6);
	cairo_stroke(c);
	finish(c);
	return b;
}

static void
ferns(cairo_t *c, int n, double strong)
{
	float *k = anim_art.color;
	cairo_set_line_cap(c, CAIRO_LINE_CAP_ROUND);
	for (int i = 0; i < n; i++) {
		int side = i % 4;
		double x = side == 0 ? 0 : side == 1 ? PANE_W : rnd() * PANE_W;
		double y = side == 2 ? 0 : side == 3 ? PANE_H : rnd() * PANE_H;
		double dir = atan2(PANE_H / 2.0 - y, PANE_W / 2.0 - x) + (rnd() - .5) * 1.1;
		double len = 24 + rnd() * rnd() * 150, ex = x + cos(dir) * len, ey = y + sin(dir) * len;
		cairo_pattern_t *p = cairo_pattern_create_linear(x, y, ex, ey);
		cairo_pattern_add_color_stop_rgba(p, 0, 1, 1, 1, strong);
		cairo_pattern_add_color_stop_rgba(p, 1, k[0], k[1], k[2], 0);
		cairo_set_source(c, p);
		cairo_set_line_width(c, 1 + rnd() * 2.2);
		cairo_move_to(c, x, y);
		cairo_line_to(c, ex, ey);
		for (int j = 1; j < 6; j++) { /* side needles */
			double q = j / 6.0, l = len * .24 * (1 - q), px = lerp(x, ex, q), py = lerp(y, ey, q);
			for (int s = -1; s < 2; s += 2) {
				cairo_move_to(c, px, py);
				cairo_line_to(c, px + cos(dir + s * 1.05) * l, py + sin(dir + s * 1.05) * l);
			}
		}
		cairo_stroke(c);
		cairo_pattern_destroy(p);
	}
}

static void
snowflake(cairo_t *c, double size)
{
	float *k = anim_art.color;
	bool small = size < .5;
	cairo_scale(c, size, size);
	cairo_set_line_cap(c, CAIRO_LINE_CAP_ROUND);
	for (int pass = 0; pass < 2; pass++) {
		cairo_set_line_width(c, small ? (pass ? 9 : 26) : pass ? 2.6 : 9);
		cairo_set_source_rgba(c, pass ? 1 : k[0], pass ? 1 : k[1], 1, pass ? .95 : .3);
		for (int i = 0; i < 6; i++) {
			cairo_save(c);
			cairo_rotate(c, i * M_PI / 3);
			cairo_move_to(c, 0, 0);
			cairo_line_to(c, 0, -72);
			for (int j = small ? 2 : 1; j < (small ? 3 : 4); j++) {
				for (int s = -1; s < 2; s += 2) {
					cairo_move_to(c, 0, -20.0 * j);
					cairo_line_to(c, s * (24 - 4.5 * j), -20.0 * j - (24 - 4.5 * j));
				}
			}
			cairo_stroke(c);
			cairo_restore(c);
		}
	}
	finish(c);
}

static void
frost_art(void)
{
	float *k = anim_art.color, *q = anim_art.shade;
	/* 0: rime to lay over a window */
	cairo_t *c = canvas(0, PANE_W, PANE_H, false);
	if (!c) {
		return;
	}
	cairo_set_source_rgba(c, k[0], k[1], k[2], .26);
	cairo_paint(c);
	ferns(c, 90, .75);
	finish(c);
	/* 1: a block of ice nothing can be seen through */
	c = canvas(1, PANE_W, PANE_H, false);
	if (!c) {
		return;
	}
	cairo_pattern_t *p = cairo_pattern_create_linear(0, 0, PANE_W * .6, PANE_H);
	cairo_pattern_add_color_stop_rgb(p, 0, .50, .74, .88);
	cairo_pattern_add_color_stop_rgb(p, .4, .17, .38, .58);
	cairo_pattern_add_color_stop_rgb(p, 1, q[0] * .22, q[1] * .30, q[2] * .42);
	cairo_set_source(c, p);
	cairo_paint(c);
	cairo_pattern_destroy(p);
	for (int i = 0; i < 46; i++) { /* facets */
		double x = rnd() * PANE_W, y = rnd() * PANE_H, r = 30 + rnd() * 80;
		cairo_set_source_rgba(c, 1, 1, 1, .02 + rnd() * .08);
		for (int j = 0; j < 4; j++) {
			cairo_line_to(c, x + (rnd() - .5) * 2 * r, y + (rnd() - .5) * 2 * r);
		}
		cairo_close_path(c);
		cairo_fill(c);
	}
	ferns(c, 120, .8);
	finish(c);
	make_cracks();
	for (int i = 0; i < SHARDS && anim_art.pic[1]; i++) {
		anim_art.pic[SHARD_ART + i] = cut_shard(i, anim_art.pic[1]->surface, PANE_W, PANE_H, NULL);
	}
	/* 2: a snowflake; small ones are its sparks */
	if ((c = canvas(2, 160, 160, true))) {
		snowflake(c, 1);
	}
	for (int i = 0; i < MAX_MOTES; i++) {
		if ((c = anim_canvas(&anim_art.mote[i], 30, 30, true))) {
			cairo_rotate(c, i * .26);
			snowflake(c, 13 / 72.0);
		}
	}
}

/* shard i, moved by (dx, dy), at this size and turned on its axis (spin 1 = facing us) */
static void
place_shard(struct anim *a, struct wlr_scene_buffer *b, int i, float dx, float dy,
		float size, float spin, float opacity)
{
	struct shard s = shard(i);
	float w = s.w * a->body.width * size * spin, h = s.h * a->body.height * size;
	float cx = (s.left + s.w / 2) * a->body.width, cy = (s.top + s.h / 2) * a->body.height;
	anim_place(b, a->body.x + cx - w / 2 + dx, a->body.y + cy - h / 2 + dy, w, h, opacity);
}

static void
ice_block(struct anim *a, struct wlr_scene_buffer **b, struct lab_data_buffer *art, float opacity)
{
	if (!*b) {
		*b = anim_art_piece(a, art);
	}
	anim_place(*b, a->body.x, a->body.y, a->body.width, a->body.height, opacity);
}

static void
frost_begin_cast(struct anim *a)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < 24; i++) { /* snow drifts in */
		anim_spark(a, b->x + rnd() * b->width, b->y + rnd() * b->height * .7f, (rnd() - .5f) * 60,
			30 + rnd() * 60, rnd() * 260, 300 + rnd() * 300, 5 + rnd() * 8);
	}
}

/* a snowflake opens; shards of ice grow around it and close into a block */
static void
frost_cast(struct anim *a, float t)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < SHARDS; i++) {
		struct shard s = shard(i);
		float far = MIN(hypotf(s.cx - .5f, s.cy - .5f) / .7f, 1), from = .16f + far * .44f;
		float q = span(t, from, from + .24f), e = out_cubic(q);
		if (!a->piece[i]) {
			a->piece[i] = anim_art_piece(a, anim_art.pic[SHARD_ART + i]);
		}
		place_shard(a, a->piece[i], i, (s.cx - .5f) * 90 * (1 - e), (s.cy - .5f) * 90 * (1 - e),
			lerp(.35f, 1.02f, e), lerp(.25f, 1, e), q);
	}
	ice_block(a, &a->extra[1], anim_art.pic[1], span(t, .84f, .98f));
	if (!a->extra[0]) {
		a->extra[0] = anim_art_piece(a, anim_art.pic[2]);
	}
	float d = lerp(20, 190, out_back(span(t, 0, .35f)));
	anim_place(a->extra[0], b->x + (b->width - d) / 2.f, b->y + (b->height - d) / 2.f, d, d,
		span(t, 0, .12f) * (1 - span(t, .35f, .6f)));
}

/* burst from the middle, tumble, fall */
static void
shatter(struct anim *a, struct wlr_scene_buffer **set, float t)
{
	for (int i = 0; i < SHARDS; i++) {
		struct shard s = shard(i);
		float r1 = fmodf(i * .618f, 1), r2 = fmodf(i * .371f + .2f, 1);
		float wait = hypotf(s.cx - .5f, s.cy - .5f) * .28f + r1 * .08f;
		float u = clamp01((t - wait) / (1 - .28f));
		float dx = (s.cx - .5f) * 240 * out_cubic(u) + (r2 - .5f) * 60 * u;
		float dy = (s.cy - .6f) * 110 * out_cubic(u) + 330 * u * u;
		float spin = fabsf(cosf(u * (2.2f + r1 * 5)));
		place_shard(a, set[i], i, dx, dy, 1 - .35f * u, MAX(spin, .12f), 1 - span(u, .5f, 1));
	}
}

static void
frost_begin_reveal(struct anim *a)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < MAX_SPARKS; i++) {
		anim_spark(a, b->x + rnd() * b->width, b->y + rnd() * b->height, (rnd() - .5f) * 140,
			20 + rnd() * 90, 40 + rnd() * 120, 280 + rnd() * 300, 5 + rnd() * 9);
	}
}

static void
frost_reveal(struct anim *a, float t)
{
	window(a, span(t, .6f, 1));
	if (t < .1f) { /* one breath as a solid block */
		ice_block(a, &a->extra[1], anim_art.pic[1], 1);
		return;
	}
	anim_place(a->extra[1], 0, 0, 0, 0, 0);
	for (int i = 0; i < SHARDS; i++) {
		if (!a->piece[i]) {
			a->piece[i] = anim_art_piece(a, anim_art.pic[SHARD_ART + i]);
		}
	}
	shatter(a, a->piece, span(t, .1f, 1));
}

static void
frost_leave(struct anim *a, float t)
{
	window(a, 1 - span(t, .6f, 1));
	ice_block(a, &a->extra[0], anim_art.pic[0], out_cubic(t));
}

static void
frost_begin_after(struct anim *a)
{
	frost_begin_reveal(a);
	cairo_surface_t *still = anim_still(a);
	if (!still || !anim_art.pic[0]) {
		return;
	}
	for (int i = 0; i < SHARDS; i++) { /* the frozen window itself breaks */
		struct lab_data_buffer *b = cut_shard(i, still, cairo_image_surface_get_width(still),
			cairo_image_surface_get_height(still), anim_art.pic[0]->surface);
		if (b) {
			a->piece[i] = anim_piece(a, &b->base);
			wlr_buffer_drop(&b->base); /* the scene keeps it from here on */
		}
	}
}

static void
frost_after(struct anim *a, float t)
{
	shatter(a, a->piece, t);
}

/* ---- scroll: two gold rods meet, and a parchment runs out between them ---- */

static void
scroll_art(void)
{
	int w = 256, h = 22;
	cairo_t *c = canvas(0, w, h, false);
	if (!c) {
		return;
	}
	cairo_pattern_t *p = cairo_pattern_create_linear(0, 3, 0, h - 3);
	cairo_pattern_add_color_stop_rgb(p, 0, .33, .21, .07);
	cairo_pattern_add_color_stop_rgb(p, .3, 1, .88, .55);
	cairo_pattern_add_color_stop_rgb(p, .55, .93, .71, .29);
	cairo_pattern_add_color_stop_rgb(p, 1, .28, .16, .04);
	cairo_set_source(c, p);
	cairo_rectangle(c, 0, 5, w, h - 10);
	cairo_rectangle(c, 1, 0, 5, h);
	cairo_rectangle(c, w - 6, 0, 5, h);
	cairo_fill(c);
	cairo_pattern_destroy(p);
	finish(c);
}

static void
rods(struct anim *a, float open, float width, float opacity)
{
	struct wlr_box *b = &a->body;
	float h = b->height * open, w = (b->width + 26) * width;
	for (int i = 0; i < 2; i++) {
		if (!a->extra[i]) {
			a->extra[i] = anim_art_piece(a, anim_art.pic[0]);
		}
		float y = b->y + b->height / 2.f + (i ? h / 2 : -h / 2) - 11 + (i ? 1 : -1) * 6 * (1 - open);
		anim_place(a->extra[i], b->x + b->width / 2.f - w / 2, y, w, 22, opacity);
	}
}

static void
parchment(struct anim *a, float open, float shadow, float rod)
{
	if (!a->ghost) {
		a->ghost = anim_piece(a, a->buffer);
	}
	float h = a->body.height * open;
	anim_part(a, a->ghost, 0, (a->body.height - h) / 2, a->body.width, h);
	anim_shadow(a, shadow);
	rods(a, open, 1, rod);
}

static void
scroll_cast(struct anim *a, float t)
{
	rods(a, 0, out_back(t), span(t, 0, .3f));
}

static void
scroll_reveal(struct anim *a, float t)
{
	parchment(a, in_out(span(t, 0, .85f)), span(t, .7f, 1), 1 - span(t, .85f, 1));
}

static void
scroll_leave(struct anim *a, float t)
{
	parchment(a, 1 - in_out(span(t, .1f, 1)), 1 - span(t, 0, .2f), span(t, 0, .12f));
}

static void
scroll_after(struct anim *a, float t)
{
	rods(a, 0, 1 - in_out(t), 1 - span(t, .6f, 1));
}

static const struct anim_effect arcane = { .name = "arcane", .ms = { 420, 340, 300, 430 },
		.color = 0xb98cff, .shade = 0x5a2fd0, .drift = -.15f, .make_art = arcane_art,
		.begin = { arcane_begin_cast, arcane_begin_reveal, NULL, arcane_begin_after },
		.draw = { arcane_cast, arcane_reveal, arcane_leave, arcane_after } };
static const struct anim_effect fire = { .name = "fire", .ms = { 300, 440, 460, 260 },
		.color = 0xffb54a, .shade = 0xe0560f, .drift = -1, .make_art = fire_art,
		.begin = { fire_begin_cast, fire_begin, fire_begin, NULL },
		.draw = { fire_cast, fire_reveal, fire_leave, NULL } };
static const struct anim_effect frost = { .name = "frost", .ms = { 460, 520, 250, 560 },
		.color = 0x9fe0ff, .shade = 0x3a8fe0, .drift = .8f, .make_art = frost_art,
		.begin = { frost_begin_cast, frost_begin_reveal, NULL, frost_begin_after },
		.draw = { frost_cast, frost_reveal, frost_leave, frost_after } };
static const struct anim_effect scroll = { .name = "scroll", .ms = { 170, 320, 280, 150 },
		.color = 0xedb54a, .shade = 0x8c5a18, .drift = .2f, .make_art = scroll_art,
		.draw = { scroll_cast, scroll_reveal, scroll_leave, scroll_after } };
static const struct anim_effect gentle = { .name = "gentle", .ms = { 0, 200, 170, 0 },
		.draw = { NULL, gentle_reveal, gentle_leave, NULL } };

/* the first one is used when nothing is configured */
const struct anim_effect *const anim_effects[] = { &arcane, &fire, &frost,
	&effect_storm, &effect_portal, &effect_leaves, &effect_stars, &effect_tide,
	&effect_grove, &effect_void, &effect_radiance, &effect_clockwork, &scroll, &gentle, NULL };

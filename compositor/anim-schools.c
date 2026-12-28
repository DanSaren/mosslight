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
 * The sea comes in, stands as high as the window will be, and drains away; what it leaves
 * behind is the window. Closing, the water rises over it, and when it has gone, so has the window.
 */

#define WATER 0  /* pic[0..3]: columns of deep water */
#define FOAM 4   /* pic[4..7]: a piece of the crest, at four moments */
#define COLS 60

static void
tide_art(void)
{
	float *k = anim_art.color, *q = anim_art.shade;
	for (int i = 0; i < 4; i++) {
		cairo_t *c = canvas(WATER + i, 48, 256, false);
		if (!c) {
			return;
		}
		cairo_pattern_t *p = cairo_pattern_create_linear(0, 0, 0, 256);
		cairo_pattern_add_color_stop_rgba(p, 0, lerp(k[0], 1, .25), lerp(k[1], 1, .25), 1, .95);
		cairo_pattern_add_color_stop_rgba(p, .10, k[0] * .75, k[1] * .85, k[2], .95);
		cairo_pattern_add_color_stop_rgba(p, .5, q[0], q[1], q[2], .95);
		cairo_pattern_add_color_stop_rgba(p, 1, q[0] * .35, q[1] * .45, q[2] * .65, .97);
		cairo_set_source(c, p);
		cairo_paint(c);
		cairo_pattern_destroy(p);
		cairo_set_line_cap(c, CAIRO_LINE_CAP_ROUND);
		for (int j = 0; j < 9; j++) { /* light that plays in it */
			double y = 14 + rnd() * rnd() * 220, x = rnd() * 40, w = 8 + rnd() * 26;
			cairo_set_source_rgba(c, 1, 1, 1, .05 + .14 * (1 - y / 256));
			cairo_set_line_width(c, 1.5 + rnd() * 2.5);
			cairo_move_to(c, x, y);
			cairo_curve_to(c, x + w * .3, y - 5, x + w * .6, y + 5, x + w, y);
			cairo_stroke(c);
		}
		anim_finish(c);
	}
	for (int f = 0; f < 4; f++) {
		cairo_t *c = canvas(FOAM + f, 64, 44, false);
		if (!c) {
			return;
		}
		for (int j = 0; j < 26; j++) {
			double u = rnd(), r = 3 + rnd() * 8 * (1 - fabs(u - .5));
			double x = 8 + u * 48, y = 22 + (rnd() - .5) * 18 * (1 - fabs(u - .5) * 1.4);
			cairo_pattern_t *p = cairo_pattern_create_radial(x - r * .3, y - r * .3, 0, x, y, r);
			cairo_pattern_add_color_stop_rgba(p, 0, 1, 1, 1, .95);
			cairo_pattern_add_color_stop_rgba(p, .7, lerp(k[0], 1, .7), lerp(k[1], 1, .7), 1, .7);
			cairo_pattern_add_color_stop_rgba(p, 1, k[0], k[1], k[2], 0);
			cairo_set_source(c, p);
			cairo_paint(c);
			cairo_pattern_destroy(p);
		}
		anim_finish(c);
	}
	for (int i = 0; i < MAX_MOTES; i++) { /* bubbles and drops */
		cairo_t *c = anim_canvas(&anim_art.mote[i], 28, 28, true);
		if (!c) {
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
			cairo_arc(c, -r * .35, -r * .35, 2, 0, 2 * M_PI);
			cairo_set_source_rgba(c, 1, 1, 1, 1);
			cairo_fill(c);
		} else {
			cairo_move_to(c, 0, -r * 1.3);
			cairo_curve_to(c, r * .3, -r * .5, r * .8, 0, r * .75, r * .45);
			cairo_curve_to(c, r * .6, r * 1.2, -r * .6, r * 1.2, -r * .75, r * .45);
			cairo_curve_to(c, -r * .8, 0, -r * .3, -r * .5, 0, -r * 1.3);
			cairo_set_source_rgba(c, k[0], k[1], k[2], .9);
			cairo_fill(c);
			cairo_arc(c, -r * .25, r * .3, r * .22, 0, 2 * M_PI);
			cairo_set_source_rgba(c, 1, 1, 1, .9);
			cairo_fill(c);
		}
		anim_finish(c);
	}
}

/* line: where the surface is, 0 at the top of the window and 1 at its foot. dry: show the window above it */
static void
water(struct anim *a, float line, bool dry)
{
	struct wlr_box *b = &a->body;
	int n = MIN(MAX(b->width / 16, 8), COLS);
	float rough = 1 - fabsf(line - .5f) * .8f, top = b->height * lerp(-.09f, 1.09f, line);
	for (int i = 0; i < n; i++) {
		int x0 = b->width * i / n, w = b->width * (i + 1) / n - x0;
		float u = (i + .5f) / n * b->width / 100.f;
		float y = top + rough * (10 * sinf(u * 1.3f + a->ms / 95) + 6 * sinf(u * 3.1f - a->ms / 60));
		y = MIN(MAX(roundf(y), 0), b->height);
		if (dry) {
			anim_part(a, part(a, i), x0, 0, w, y);
		}
		anim_place(art(a, &a->edge[i], WATER + (i * 5 + i / 3) % 4), b->x + x0, b->y + y, w, b->height - y,
			y < b->height ? 1 : 0);
		float d = MAX(w * 2.5f, 40);
		bool wet = y > 0 && y < b->height;
		anim_place(art(a, &a->edge[COLS + i], FOAM + ((int)(a->ms / 70) + i * 3) % 4),
			b->x + x0 + w / 2.f - d / 2, b->y + y - d * .32f, d, d * .66f, wet ? 1 : 0);
	}
}

static void
splash(struct anim *a, bool rising, float over)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < 26; i++) {
		float u = rnd();
		anim_spark(a, b->x + rnd() * b->width, b->y + b->height * (rising ? 1 - u : u),
			(rnd() - .5f) * 90, -(24 + rnd() * 76), u * over, 260 + rnd() * 320, 5 + rnd() * 10);
	}
}

static void
tide_begin_rise(struct anim *a)
{
	splash(a, true, 300);
}

static void
tide_begin_fall(struct anim *a)
{
	splash(a, false, 330);
}

static void
tide_cast(struct anim *a, float t)
{
	water(a, 1 - in_out(t), false);
}

static void
tide_reveal(struct anim *a, float t)
{
	water(a, in_out(span(t, .04f, .94f)), true);
	anim_shadow(a, span(t, .75f, 1));
}

static void
tide_leave(struct anim *a, float t)
{
	water(a, 1 - in_out(span(t, .02f, 1)), true);
	anim_shadow(a, 1 - span(t, 0, .2f));
}

static void
tide_after(struct anim *a, float t)
{
	water(a, t * t * (2 - t), false);
}

/*
 * ---- grove ----
 * A hedge in flower grows out of the ground where the window will be, and opens in the middle
 * like a gate. Closing, it grows shut, and then all of it scatters in petals.
 */

#define BUSHES 8
#define MAX_X 15
#define MAX_Y 10

static void
blossom(cairo_t *c, double x, double y, double r, int tint)
{
	static const double tone[4][3] = { { 1, .62, .78 }, { 1, .93, .97 }, { .98, .80, .40 }, { .80, .66, 1 } };
	const double *k = tone[tint & 3];
	double turn = rnd() * 6;
	for (int i = 0; i < 5; i++) {
		double ang = turn + i * 2 * M_PI / 5;
		cairo_arc(c, x + cos(ang) * r * .56, y + sin(ang) * r * .56, r * .48, 0, 2 * M_PI);
		cairo_set_source_rgb(c, k[0], k[1], k[2]);
		cairo_fill(c);
		cairo_arc(c, x + cos(ang) * r * .34, y + sin(ang) * r * .34, r * .22, 0, 2 * M_PI);
		cairo_set_source_rgba(c, k[0] * .85, k[1] * .5, k[2] * .6, .5);
		cairo_fill(c);
	}
	cairo_arc(c, x, y, r * .27, 0, 2 * M_PI);
	cairo_set_source_rgb(c, 1, .82, .30);
	cairo_fill(c);
}

static void
grove_art(void)
{
	for (int f = 0; f < BUSHES; f++) {
		cairo_t *c = canvas(f, 120, 120, true);
		if (!c) {
			return;
		}
		for (int i = 0; i < 64; i++) { /* leaves, dark ones first */
			double u = i / 64.0, ang = rnd() * 2 * M_PI, d = sqrt(rnd()) * 42 * (1.05 - u * .35);
			double lit = .30 + .62 * u + .18 * rnd() - .10 * sin(ang), l = 11 + rnd() * 7;
			cairo_save(c);
			cairo_translate(c, cos(ang) * d, sin(ang) * d - u * 4);
			cairo_rotate(c, ang + (rnd() - .5) * 1.4);
			cairo_move_to(c, -l * .7, 0);
			cairo_curve_to(c, -l * .2, -l * .62, l * .5, -l * .5, l, 0);
			cairo_curve_to(c, l * .5, l * .5, -l * .2, l * .62, -l * .7, 0);
			cairo_set_source_rgb(c, .08 + .30 * lit, .18 + .46 * lit, .08 + .16 * lit);
			cairo_fill(c);
			cairo_set_line_width(c, 1);
			cairo_set_source_rgba(c, .85, 1, .6, .22 * lit);
			cairo_move_to(c, -l * .6, 0);
			cairo_line_to(c, l * .9, 0);
			cairo_stroke(c);
			cairo_restore(c);
		}
		for (int i = 0; i < 1 + f % 3; i++) {
			blossom(c, (rnd() - .5) * 58, (rnd() - .5) * 54, 9 + rnd() * 5, f + i);
		}
		anim_finish(c);
	}
	for (int i = 0; i < MAX_MOTES; i++) {
		cairo_t *c = anim_canvas(&anim_art.mote[i], 28, 28, true);
		if (!c) {
			return;
		}
		if (i == 3) {
			blossom(c, 0, 0, 11, 0);
		} else { /* a petal */
			cairo_rotate(c, i * 1.3 + .4);
			cairo_move_to(c, 0, -11);
			cairo_curve_to(c, 9, -7, 8, 6, 0, 11);
			cairo_curve_to(c, -8, 6, -9, -7, 0, -11);
			cairo_pattern_t *p = cairo_pattern_create_linear(0, -11, 0, 11);
			cairo_pattern_add_color_stop_rgb(p, 0, 1, .86, .92);
			cairo_pattern_add_color_stop_rgb(p, 1, .96, .50, .68);
			cairo_set_source(c, p);
			cairo_fill(c);
			cairo_pattern_destroy(p);
		}
		anim_finish(c);
	}
}

struct hedge { int nx, ny; float cw, ch, size; };

static struct hedge
hedge_of(struct anim *a)
{
	struct hedge h = { .nx = MIN(MAX(a->body.width / 58, 5), MAX_X), .ny = MIN(MAX(a->body.height / 58, 4), MAX_Y) };
	h.cw = (float)a->body.width / h.nx;
	h.ch = (float)a->body.height / h.ny;
	h.size = MAX(h.cw, h.ch) * 2.05f;
	return h;
}

/* one bush, at this share of its size */
static void
bush(struct anim *a, struct hedge *h, int x, int y, float size)
{
	int i = y * h->nx + x;
	float own = hash(i), cx = (x + .5f + (own - .5f) * .3f) * h->cw, cy = (y + .5f + (hash(i + 99) - .5f) * .3f) * h->ch;
	float d = h->size * size * (.92f + .16f * own), sway = 3 * sinf(a->ms / 170 + i);
	anim_place(art(a, &a->edge[i], (x * 3 + y * 5) % BUSHES), a->body.x + cx + sway - d / 2,
		a->body.y + cy - d / 2, d, d, size > .03f ? 1 : 0);
}

/* the gate: half of the window, from the middle, that is free */
static void
gate(struct anim *a, float open)
{
	struct hedge h = hedge_of(a);
	float mid = a->body.width / 2.f, half = mid * open;
	if (!a->ghost) {
		a->ghost = anim_piece(a, a->buffer);
	}
	anim_part(a, a->ghost, mid - half, 0, half * 2, a->body.height);
	for (int y = 0; y < h.ny; y++) {
		for (int x = 0; x < h.nx; x++) {
			float far = fabsf((x + .5f) * h.cw - mid), own = hash(y * 31 + x * 7) * .5f;
			bush(a, &h, x, y, open <= 0 ? 1 : 1 - span(half, far - h.cw * .1f, far + h.cw * (.8f + own)));
		}
	}
}

static void
petals(struct anim *a, int n, float over, bool all)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < n; i++) {
		float u = rnd(), side = i & 1 ? 1 : -1;
		float x = all ? b->x + rnd() * b->width : b->x + b->width * (.5f + side * u * .5f);
		anim_spark(a, x, b->y + rnd() * b->height, all ? (rnd() - .5f) * 160 : side * (20 + rnd() * 60),
			30 + rnd() * 120, (all ? rnd() : u) * over, 420 + rnd() * 460, 9 + rnd() * 9);
	}
}

static void
grove_begin_reveal(struct anim *a)
{
	petals(a, 28, 260, false);
}

static void
grove_begin_after(struct anim *a)
{
	petals(a, MAX_SPARKS, 180, true);
}

static void
grove_cast(struct anim *a, float t)
{
	struct hedge h = hedge_of(a);
	for (int y = h.ny - 1; y >= 0; y--) {
		for (int x = 0; x < h.nx; x++) {
			float from = (h.ny - 1 - y) / (float)h.ny * .52f + hash(y * h.nx + x + 7) * .14f;
			bush(a, &h, x, y, MAX(out_back(span(t, from, from + .34f)), 0));
		}
	}
}

static void
grove_reveal(struct anim *a, float t)
{
	gate(a, in_out(span(t, .03f, .92f)));
	anim_shadow(a, span(t, .75f, 1));
}

static void
grove_leave(struct anim *a, float t)
{
	gate(a, 1 - in_out(span(t, 0, .97f)));
	anim_shadow(a, 1 - span(t, 0, .2f));
}

static void
grove_after(struct anim *a, float t)
{
	struct hedge h = hedge_of(a);
	for (int y = 0; y < h.ny; y++) {
		for (int x = 0; x < h.nx; x++) {
			float from = y / (float)h.ny * .45f + hash(y * h.nx + x + 3) * .15f;
			float s = 1 - span(t, from, from + .38f);
			bush(a, &h, x, y, s * s);
		}
	}
}

/*
 * ---- void ----
 * A hole opens in the world and grows until there is nothing left where the window will be. Then
 * the nothing falls back into the hole, and around it stands the window.
 */

#define DARK 0
#define DISC 1   /* pic[1..DISCS]: light that falls into it, turning */
#define DISCS 12
#define BANDS 74
#define HALO 84

static void
void_art(void)
{
	float *k = anim_art.color, *q = anim_art.shade;
	cairo_t *c = canvas(DARK, 16, 16, false);
	if (!c) {
		return;
	}
	cairo_set_source_rgba(c, .018, .006, .040, 1);
	cairo_paint(c);
	anim_finish(c);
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

/* a round darkness with this radius; around: the window is there wherever it is not */
static void
darkness(struct anim *a, float r, bool around, float light)
{
	struct wlr_box *b = &a->body;
	float cx = b->width / 2.f, cy = b->height / 2.f;
	int n = MIN(BANDS, MAX(b->height / 5, 1));
	for (int i = 0; i < n; i++) {
		int y0 = b->height * i / n, h = b->height * (i + 1) / n - y0;
		float dy = y0 + h / 2.f - cy, q = r * r - dy * dy;
		float half = q > 0 ? roundf(MIN(sqrtf(q), cx)) : 0, x0 = roundf(cx - half), x1 = roundf(cx + half);
		anim_place(art(a, &a->edge[i], DARK), b->x + x0, b->y + y0, x1 - x0, h, x1 - x0 >= 1 ? 1 : 0);
		if (around) {
			anim_part(a, part(a, i * 2), 0, y0, x0, h);
			anim_part(a, part(a, i * 2 + 1), x1, y0, b->width - x1, h);
		}
	}
	for (int i = 0; i < HALO; i++) { /* what is left of the light, at the brink */
		float ang = i * 6.28319f / HALO - a->ms / 420, x = cosf(ang) * r, y = sinf(ang) * r;
		float d = MIN(MAX(r * .17f, 22), 84) * (.75f + .5f * hash(i));
		bool in = fabsf(x) < cx + 14 && fabsf(y) < cy + 14;
		anim_place(glow(a, &a->edge[BANDS + i], i % 4 ? anim_art.glow : anim_art.hot), b->x + cx + x - d / 2,
			b->y + cy + y - d / 2, d, d, in ? light : 0);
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
	float e = span(t, .42f, 1), r = lerp(0, reach(a), e * e);
	darkness(a, r, false, span(e, .05f, .2f) * (1 - span(t, .9f, 1)));
	hole(a, MAX(260 * out_back(span(t, 0, .4f)), r / .185f * (r < 90)), 1 - span(r, 40, 110));
}

static void
void_reveal(struct anim *a, float t)
{
	float e = in_out(span(t, 0, .9f)), r = reach(a) * (1 - e);
	darkness(a, r, true, span(t, 0, .1f) * (1 - span(t, .84f, .92f)));
	anim_shadow(a, span(t, .1f, .5f));
}

static void
void_leave(struct anim *a, float t)
{
	float e = span(t, .04f, 1), r = reach(a) * e * e;
	darkness(a, r, true, span(t, .02f, .1f));
	anim_shadow(a, 1 - span(t, .4f, .8f));
}

static void
void_after(struct anim *a, float t)
{
	float e = in_out(span(t, 0, .62f)), r = reach(a) * (1 - e);
	darkness(a, r, false, 1 - span(t, .5f, .62f));
	hole(a, 260 * (1 - span(t, .66f, .98f)), span(r, 130, 60) * (1 - span(t, .9f, 1)));
}

/*
 * ---- radiance ----
 * Panes of light come down from above, one beside the other, and lift again like a curtain of
 * glass; the window stands where they stood.
 */

#define PANES 30
#define PANE 0 /* pic[0..2] */
#define SUN 3

static void
radiance_art(void)
{
	float *k = anim_art.color, *q = anim_art.shade;
	for (int i = 0; i < 3; i++) {
		cairo_t *c = canvas(PANE + i, 40, 256, false);
		if (!c) {
			return;
		}
		cairo_pattern_t *p = cairo_pattern_create_linear(0, 0, 0, 256);
		double lit = .82 + i * .09;
		cairo_pattern_add_color_stop_rgba(p, 0, k[0] * lit, k[1] * lit, k[2] * lit, .97);
		cairo_pattern_add_color_stop_rgba(p, .45, lerp(k[0], q[0], .55) * lit, lerp(k[1], q[1], .55) * lit,
			lerp(k[2], q[2], .55) * lit, .97);
		cairo_pattern_add_color_stop_rgba(p, 1, lerp(k[0], 1, .4), lerp(k[1], 1, .4), lerp(k[2], 1, .4), .97);
		cairo_set_source(c, p);
		cairo_paint(c);
		cairo_pattern_destroy(p);
		p = cairo_pattern_create_linear(0, 0, 40, 0); /* lead between the panes, a sheen on the glass */
		cairo_pattern_add_color_stop_rgba(p, 0, .35, .18, .03, .75);
		cairo_pattern_add_color_stop_rgba(p, .05, .35, .18, .03, .0);
		cairo_pattern_add_color_stop_rgba(p, .3, 1, 1, 1, .42);
		cairo_pattern_add_color_stop_rgba(p, .55, 1, 1, 1, 0);
		cairo_pattern_add_color_stop_rgba(p, .95, .35, .18, .03, .0);
		cairo_pattern_add_color_stop_rgba(p, 1, .35, .18, .03, .75);
		cairo_set_source(c, p);
		cairo_paint(c);
		cairo_pattern_destroy(p);
		anim_finish(c);
	}
	cairo_t *c = canvas(SUN, 300, 300, true);
	if (!c) {
		return;
	}
	cairo_pattern_t *p = cairo_pattern_create_radial(0, 0, 0, 0, 0, 150);
	cairo_pattern_add_color_stop_rgba(p, 0, 1, 1, .94, 1);
	cairo_pattern_add_color_stop_rgba(p, .22, k[0], k[1], k[2], .8);
	cairo_pattern_add_color_stop_rgba(p, .55, q[0], q[1], q[2], .28);
	cairo_pattern_add_color_stop_rgba(p, 1, q[0], q[1], q[2], 0);
	cairo_set_source(c, p);
	cairo_paint(c);
	cairo_pattern_destroy(p);
	for (int i = 0; i < 24; i++) {
		double r = i & 1 ? 146 : 104, w = i & 1 ? .035 : .06, ang = i * M_PI / 12;
		p = cairo_pattern_create_radial(0, 0, 20, 0, 0, r);
		cairo_pattern_add_color_stop_rgba(p, 0, 1, 1, .9, .85);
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
	for (int i = 0; i < MAX_MOTES; i++) {
		if (!(c = anim_canvas(&anim_art.mote[i], 28, 28, true))) {
			return;
		}
		cairo_rotate(c, i * .4);
		for (int j = 0; j < 8; j++) {
			double ang = j * M_PI / 4, r = j & 1 ? 3.4 : 12;
			cairo_line_to(c, sin(ang) * r, -cos(ang) * r);
		}
		cairo_close_path(c);
		cairo_set_source_rgba(c, 1, .97, .80, 1);
		cairo_fill(c);
		anim_finish(c);
	}
}

/*
 * from, to: every pane reaches from one to the other (0 the top of the window, 1 its foot), each in its
 * own time t. below: the window stands under it
 */
static void
panes(struct anim *a, float t, bool falls, bool below)
{
	struct wlr_box *b = &a->body;
	int n = MIN(MAX(b->width / 42, 7), PANES);
	for (int i = 0; i < n; i++) {
		int x0 = b->width * i / n, w = b->width * (i + 1) / n - x0;
		float u = (i + .5f) / n, late = fabsf(u - .5f) * .75f + hash(i) * .12f;
		float e = in_out(span(t, late, late + .5f)), y = roundf(b->height * (falls ? e : 1 - e));
		if (below) {
			anim_part(a, part(a, i), x0, y, w, b->height - y);
		}
		anim_place(art(a, &a->edge[i], PANE + (i * 2 + i / 2) % 3), b->x + x0, b->y, w, y, y >= 1 ? 1 : 0);
		float d = w * 2.2f;
		bool on = e > .01f && e < .99f;
		anim_place(glow(a, &a->edge[PANES + i], anim_art.hot), b->x + x0 + w / 2.f - d / 2, b->y + y - d / 2,
			d, d, on ? .95f : 0);
	}
}

static void
sun(struct anim *a, float size, float opacity)
{
	float d = size * (1 + .04f * sinf(a->ms / 70));
	anim_place(art(a, &a->extra[0], SUN), a->body.x + (a->body.width - d) / 2, a->body.y - d / 2, d, d, opacity);
}

static void
lights(struct anim *a, bool up, float over)
{
	struct wlr_box *b = &a->body;
	for (int i = 0; i < 26; i++) {
		float u = rnd(), x = rnd();
		anim_spark(a, b->x + x * b->width, b->y + b->height * (up ? 1 - u : u), (rnd() - .5f) * 40,
			up ? -(30 + rnd() * 80) : 20 + rnd() * 50, (u + fabsf(x - .5f)) * over, 300 + rnd() * 340, 5 + rnd() * 9);
	}
}

static void
radiance_begin_fall(struct anim *a)
{
	lights(a, false, 240);
}

static void
radiance_begin_rise(struct anim *a)
{
	lights(a, true, 260);
}

static void
radiance_cast(struct anim *a, float t)
{
	sun(a, 300 * out_back(span(t, 0, .4f)), span(t, 0, .15f) * (1 - span(t, .75f, 1)));
	panes(a, span(t, .1f, 1), true, false);
}

static void
radiance_reveal(struct anim *a, float t)
{
	panes(a, t, false, true);
	anim_shadow(a, span(t, .75f, 1));
}

static void
radiance_leave(struct anim *a, float t)
{
	panes(a, t, true, true);
	anim_shadow(a, 1 - span(t, 0, .2f));
}

static void
radiance_after(struct anim *a, float t)
{
	panes(a, span(t, 0, .85f), false, false);
	sun(a, 300 * (1 + .3f * t), span(t, .1f, .4f) * (1 - span(t, .6f, 1)));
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

const struct anim_effect effect_tide = { .name = "tide", .ms = { 380, 460, 420, 340 },
	.color = 0x7fdcff, .shade = 0x1668b0, .drift = .7f, .make_art = tide_art,
	.begin = { tide_begin_rise, tide_begin_fall, tide_begin_rise, NULL },
	.draw = { tide_cast, tide_reveal, tide_leave, tide_after } };

const struct anim_effect effect_grove = { .name = "grove", .ms = { 460, 440, 400, 460 },
	.color = 0xffb0cc, .shade = 0x4a9a3c, .drift = .6f, .make_art = grove_art,
	.begin = { NULL, grove_begin_reveal, NULL, grove_begin_after },
	.draw = { grove_cast, grove_reveal, grove_leave, grove_after } };

const struct anim_effect effect_void = { .name = "void", .ms = { 520, 440, 380, 480 },
	.color = 0xc58cff, .shade = 0x4a16a0, .drift = 0, .make_art = void_art,
	.begin = { void_begin_cast, NULL, NULL, void_begin_after },
	.draw = { void_cast, void_reveal, void_leave, void_after } };

const struct anim_effect effect_radiance = { .name = "radiance", .ms = { 480, 480, 440, 420 },
	.color = 0xffe6a0, .shade = 0xe09a30, .drift = -.6f, .make_art = radiance_art,
	.begin = { radiance_begin_fall, radiance_begin_rise, radiance_begin_fall, radiance_begin_rise },
	.draw = { radiance_cast, radiance_reveal, radiance_leave, radiance_after } };

const struct anim_effect effect_clockwork = { .name = "clockwork", .ms = { 540, 620, 520, 420 },
	.color = 0xf2bc62, .shade = 0x8a4a1c, .drift = .5f, .make_art = clockwork_art,
	.begin = { NULL, clockwork_begin_reveal, NULL, clockwork_begin_after },
	.draw = { clockwork_cast, clockwork_reveal, clockwork_leave, clockwork_after } };

// SPDX-License-Identifier: GPL-2.0-only
/*
 * Mosslight: window animations for labwc.
 *
 * wlroots' scene graph cannot scale or fade a whole window, so an animated
 * window is first painted once into a picture (a "ghost"). The ghost moves,
 * scales, burns away or unrolls while the real window is hidden, and the real
 * window returns when it is done. Clients are not redrawn meanwhile, which is
 * what keeps this smooth without a graphics card.
 *
 * This file is the engine. The looks themselves are in anim-effects.c.
 * "effects" in the config directory picks one:
 *     effect arcane|fire|frost|scroll|gentle|off   speed 100   sparks 1   trail 1
 */
#define _GNU_SOURCE
#include "anim.h"
#include "anim-private.h"
#include <drm_fourcc.h>
#include <linux/capability.h>
#include <malloc.h>
#include <math.h>
#include <sched.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/syscall.h>
#include <time.h>
#include <unistd.h>
#include <wlr/render/allocator.h>
#include <wlr/render/drm_format_set.h>
#include <wlr/render/wlr_renderer.h>
#include <wlr/render/wlr_texture.h>
#include <wlr/types/wlr_foreign_toplevel_management_v1.h>
#include <wlr/types/wlr_layer_shell_v1.h>
#include <wlr/types/wlr_output.h>
#include <wlr/types/wlr_output_layout.h>
#include <wlr/types/wlr_scene.h>
#include <wlr/util/transform.h>
#include "buffer.h"
#include "common/mem.h"
#include "common/scene-helpers.h"
#include "config/rcxml.h"
#include "labwc.h"
#include "output.h"
#include "ssd.h"
#include "view.h"
#include "workspaces.h"

#define MAX_GHOSTS 8

#define MAX_EFFECTS 16
static struct anim_pictures arts[MAX_EFFECTS]; /* in the order of anim_effects */
struct anim_pictures *anim_now = &arts[0];

static struct {
	bool ready;
	const struct anim_effect *effect; /* NULL: animations are off */
	bool wild; /* another one every time */
	const struct anim_effect *next; /* wild: the one after this, made ready in a quiet moment */
	struct wl_event_source *tidy;
	int speed;
	bool trail, sparks;
	struct wl_list all;
	struct wlr_scene_tree *tree;
	struct wl_event_source *watchdog;
	struct {
		struct workspace *from, *to;
		int64_t start;
		int dir, width;
		struct wlr_scene_buffer *seam;
	} slide;
} A = { .speed = 100, .trail = true, .sparks = true };

/* what follows a window that is being moved or resized by hand */
#define MAX_DUST 110
static struct {
	struct view *view;   /* held right now, or just let go */
	bool held;
	float level;         /* how strongly the aura shows */
	float fade;          /* and how quickly it changes, per second */
	int64_t last, dust_at;
	struct wlr_box box;
	struct wlr_scene_tree *tree;
	struct wlr_scene_buffer *aura[8];
	struct { struct wlr_scene_buffer *node; float x, y, dx, dy, size, life; int64_t born; } dust[MAX_DUST];
	int next, alive;
} hand;

static int64_t
now_ms(void)
{
	struct timespec t;
	clock_gettime(CLOCK_MONOTONIC, &t);
	return (int64_t)t.tv_sec * 1000 + t.tv_nsec / 1000000;
}

float
out_back(float t)
{
	float c = 1.25f;
	t -= 1;
	return 1 + (c + 1) * t * t * t + c * t * t;
}

float
rnd(void)
{
	return (float)rand() / (float)RAND_MAX;
}

static int
scaled_ms(int ms)
{
	return ms * 100 / (A.speed < 25 ? 25 : A.speed);
}

/* ---- a soft glow, and a white-hot one ---- */

static struct lab_data_buffer *
make_glow(int size, float white)
{
	struct lab_data_buffer *b = buffer_create_cairo(size, size, 1);
	if (!b) {
		return NULL;
	}
	cairo_t *c = cairo_create(b->surface);
	double r = size / 2.0;
	cairo_pattern_t *p = cairo_pattern_create_radial(r, r, 0, r, r, r);
	float *k = anim_art.color, *q = anim_art.shade;
	cairo_pattern_add_color_stop_rgba(p, 0, lerp(k[0], 1, white),
		lerp(k[1], 1, white), lerp(k[2], 1, white * .85f), 1);
	cairo_pattern_add_color_stop_rgba(p, .25, lerp(k[0], 1, white * .5f),
		lerp(k[1], 1, white * .45f), lerp(k[2], 1, white * .3f), .85);
	cairo_pattern_add_color_stop_rgba(p, .55, q[0], q[1], q[2], .28);
	cairo_pattern_add_color_stop_rgba(p, 1, q[0], q[1], q[2], 0);
	cairo_set_source(c, p);
	cairo_paint(c);
	cairo_pattern_destroy(p);
	cairo_destroy(c);
	cairo_surface_flush(b->surface);
	return b;
}

/* a column of light: bright core, soft sides, fading at both ends */
static struct lab_data_buffer *
make_beam(void)
{
	int w = 48, h = 128;
	struct lab_data_buffer *b = buffer_create_cairo(w, h, 1);
	if (!b) {
		return NULL;
	}
	cairo_t *c = cairo_create(b->surface);
	float *k = anim_art.color, *q = anim_art.shade;
	for (int x = 0; x < w; x++) {
		float d = fabsf(x + .5f - w / 2.f) / (w / 2.f), core = clamp01(1 - d * 5);
		float al = clamp01(core + powf(1 - d, 2.2f) * .62f);
		for (int y = 0; y < h; y++) {
			float end = clamp01(MIN(y + .5f, h - y - .5f) / 9.f);
			cairo_set_source_rgba(c, lerp(lerp(q[0], k[0], 1 - d), 1, core),
				lerp(lerp(q[1], k[1], 1 - d), 1, core),
				lerp(lerp(q[2], k[2], 1 - d), 1, core), al * end);
			cairo_rectangle(c, x, y, 1, 1);
			cairo_fill(c);
		}
	}
	cairo_destroy(c);
	cairo_surface_flush(b->surface);
	return b;
}

/* light around a window; cut into corners and sides, see place_aura() */
#define AURA 26
#define AURA_CUT 40
static struct lab_data_buffer *
make_aura(void)
{
	int n = 2 * AURA_CUT + 8;
	struct lab_data_buffer *b = buffer_create_cairo(n, n, 1);
	if (!b) {
		return NULL;
	}
	cairo_t *c = cairo_create(b->surface);
	cairo_set_operator(c, CAIRO_OPERATOR_SOURCE);
	float *k = anim_art.color, *q = anim_art.shade;
	for (int y = 0; y < n; y++) {
		for (int x = 0; x < n; x++) {
			float in = AURA + 5, dx = MAX(MAX(in - x - .5f, x + .5f - (n - in)), 0);
			float dy = MAX(MAX(in - y - .5f, y + .5f - (n - in)), 0);
			float d = clamp01(sqrtf(dx * dx + dy * dy) / (AURA + 5));
			float al = powf(1 - d, 1.9f) * .95f, hot = clamp01(1 - d * 3.2f);
			cairo_set_source_rgba(c, lerp(lerp(k[0], q[0], d), 1, hot * .7f),
				lerp(lerp(k[1], q[1], d), 1, hot * .7f),
				lerp(lerp(k[2], q[2], d), 1, hot * .7f), al);
			cairo_rectangle(c, x, y, 1, 1);
			cairo_fill(c);
		}
	}
	cairo_destroy(c);
	cairo_surface_flush(b->surface);
	return b;
}

static void
drop_art(void)
{
	struct lab_data_buffer **fixed[] = {
		&anim_art.glow, &anim_art.hot, &anim_art.beam, &anim_art.aura };
	for (int i = 0; i < 4 + MAX_MOTES + MAX_ART; i++) {
		struct lab_data_buffer **b = i < 4 ? fixed[i]
			: i < 4 + MAX_MOTES ? &anim_art.mote[i - 4] : &anim_art.pic[i - 4 - MAX_MOTES];
		if (*b) {
			wlr_buffer_drop(&(*b)->base);
			*b = NULL;
		}
	}
	anim_art.made = false;
}

static void
unpack(uint32_t c, float *to)
{
	to[0] = (c >> 16 & 255) / 255.f;
	to[1] = (c >> 8 & 255) / 255.f;
	to[2] = (c & 255) / 255.f;
}

/* take out the pictures of this effect, drawing them if this is the first time */
static void
use(const struct anim_effect *effect)
{
	int i = 0;
	while (effect && anim_effects[i] && anim_effects[i] != effect && i < MAX_EFFECTS - 1) {
		i++;
	}
	anim_now = &arts[i];
	anim_art.sparks = A.sparks;
	if (!effect || !effect->color || anim_art.made) {
		return;
	}
	anim_art.made = true;
	unpack(effect->color, anim_art.color);
	unpack(effect->shade, anim_art.shade);
	anim_art.glow = make_glow(24, .5f);
	anim_art.hot = make_glow(48, .8f);
	anim_art.beam = make_beam();
	anim_art.aura = make_aura();
	if (effect->make_art) {
		effect->make_art();
	}
}

static const struct anim_effect *
any_but(const struct anim_effect *not)
{
	const struct anim_effect *pool[MAX_EFFECTS];
	int n = 0;
	for (int i = 0; anim_effects[i] && n < MAX_EFFECTS; i++) {
		if (anim_effects[i]->color && anim_effects[i] != not) {
			pool[n++] = anim_effects[i];
		}
	}
	return pool[MIN((int)(rnd() * n), n - 1)];
}

/* wild magic: nobody knows which spell it will be */
static void
roll(void)
{
	if (!A.wild) {
		return;
	}
	A.effect = A.next ? A.next : any_but(A.effect);
	A.next = any_but(A.effect);
	use(A.effect);
	wl_event_source_timer_update(A.tidy, 700);
}

/* when nothing moves: draw the pictures of the next spell, and forget those that are not coming up */
static int
tidy(void *data)
{
	if (!wl_list_empty(&A.all)) {
		wl_event_source_timer_update(A.tidy, 700);
		return 0;
	}
	for (int i = 0; anim_effects[i] && i < MAX_EFFECTS; i++) {
		if (arts[i].made && anim_effects[i] != A.effect && anim_effects[i] != A.next) {
			anim_now = &arts[i];
			drop_art();
		}
	}
	if (A.wild && A.next) {
		use(A.next);
	}
	use(A.effect);
	malloc_trim(0);
	return 0;
}

/* a spark is a point of light or, more often, one of the effect's own shapes */
static struct wlr_buffer *
pick_mote(float *size)
{
	struct lab_data_buffer *m = anim_art.mote[(int)(rnd() * (MAX_MOTES - .01f))];
	if (!m || rnd() < .3f) {
		return &anim_art.glow->base;
	}
	*size = 9 + *size * 1.15f; /* shapes need some size to be recognised */
	return &m->base;
}

/* ---- painting a window into a picture ---- */

static void
grow(struct wlr_box *b, int x, int y, int w, int h)
{
	if (w <= 0 || h <= 0) {
		return;
	}
	if (b->width == 0) {
		*b = (struct wlr_box){ x, y, w, h };
		return;
	}
	int x2 = MAX(b->x + b->width, x + w), y2 = MAX(b->y + b->height, y + h);
	b->x = MIN(b->x, x);
	b->y = MIN(b->y, y);
	b->width = x2 - b->x;
	b->height = y2 - b->y;
}

static void
buffer_size(struct wlr_scene_buffer *sb, int *w, int *h)
{
	*w = sb->dst_width;
	*h = sb->dst_height;
	if (*w <= 0 || *h <= 0) {
		if (!wlr_fbox_empty(&sb->src_box)) {
			*w = sb->src_box.width;
			*h = sb->src_box.height;
		} else {
			*w = sb->buffer->width;
			*h = sb->buffer->height;
		}
	}
}

static void
measure(struct wlr_scene_node *n, int x, int y, struct wlr_box *b, bool force)
{
	if (!n->enabled && !force) {
		return;
	}
	if (n->type == WLR_SCENE_NODE_TREE) {
		struct wlr_scene_node *c;
		wl_list_for_each(c, &wlr_scene_tree_from_node(n)->children, link) {
			measure(c, x + c->x, y + c->y, b, force);
		}
	} else if (n->type == WLR_SCENE_NODE_BUFFER) {
		struct wlr_scene_buffer *sb = wlr_scene_buffer_from_node(n);
		if (sb->buffer) {
			int w, h;
			buffer_size(sb, &w, &h);
			grow(b, x, y, w, h);
		}
	} else {
		struct wlr_scene_rect *r = wlr_scene_rect_from_node(n);
		if (r->color[3] > 0) {
			grow(b, x, y, r->width, r->height);
		}
	}
}

struct painter {
	struct wlr_render_pass *pass;
	struct wl_array textures; /* struct wlr_texture *, freed after painting */
	double scale;
};

static int
px(double v, double scale)
{
	return (int)lround(v * scale);
}

static void
paint(struct painter *p, struct wlr_scene_node *n, int x, int y, bool force)
{
	if (!n->enabled && !force) {
		return;
	}
	if (n->type == WLR_SCENE_NODE_TREE) {
		struct wlr_scene_node *c;
		wl_list_for_each(c, &wlr_scene_tree_from_node(n)->children, link) {
			paint(p, c, x + c->x, y + c->y, force);
		}
		return;
	}
	int w, h;
	if (n->type == WLR_SCENE_NODE_RECT) {
		struct wlr_scene_rect *r = wlr_scene_rect_from_node(n);
		if (r->color[3] <= 0) {
			return;
		}
		wlr_render_pass_add_rect(p->pass, &(struct wlr_render_rect_options){
			.box = { px(x, p->scale), px(y, p->scale),
				px(x + r->width, p->scale) - px(x, p->scale),
				px(y + r->height, p->scale) - px(y, p->scale) },
			.color = { r->color[0], r->color[1], r->color[2], r->color[3] },
		});
		return;
	}
	struct wlr_scene_buffer *sb = wlr_scene_buffer_from_node(n);
	if (!sb->buffer) {
		return;
	}
	struct wlr_texture *tex = NULL;
	struct wlr_client_buffer *cb = wlr_client_buffer_get(sb->buffer);
	if (cb) {
		tex = cb->texture;
	} else {
		tex = wlr_texture_from_buffer(server.renderer, sb->buffer);
		if (tex) {
			struct wlr_texture **slot = wl_array_add(&p->textures, sizeof(*slot));
			if (!slot) {
				wlr_texture_destroy(tex);
				return;
			}
			*slot = tex;
		}
	}
	if (!tex) {
		return;
	}
	buffer_size(sb, &w, &h);
	float alpha = sb->opacity;
	wlr_render_pass_add_texture(p->pass, &(struct wlr_render_texture_options){
		.texture = tex,
		.src_box = sb->src_box,
		.dst_box = { px(x, p->scale), px(y, p->scale),
			px(x + w, p->scale) - px(x, p->scale),
			px(y + h, p->scale) - px(y, p->scale) },
		.alpha = &alpha,
		.transform = wlr_output_transform_invert(sb->transform),
		.filter_mode = sb->filter_mode,
	});
}

static struct wlr_buffer *
photograph(struct view *view, struct wlr_box *pic, double *scale)
{
	*pic = (struct wlr_box){ 0 };
	struct wlr_scene_node *root = &view->scene_tree->node, *c;
	/* the content tree is already switched off by the time a window closes */
	struct wlr_scene_node *content =
		view->content_tree ? &view->content_tree->node : NULL;
	wl_list_for_each(c, &wlr_scene_tree_from_node(root)->children, link) {
		measure(c, c->x, c->y, pic, c == content && !view->shaded);
	}
	if (pic->width < 8 || pic->height < 8
			|| pic->width > 8192 || pic->height > 8192) {
		return NULL;
	}
	if (*scale <= 0) {
		*scale = output_is_usable(view->output) ? view->output->wlr_output->scale : 1;
	}

	const struct wlr_drm_format_set *set = wlr_renderer_get_texture_formats(
		server.renderer, server.allocator->buffer_caps);
	const struct wlr_drm_format *format =
		set ? wlr_drm_format_set_get(set, DRM_FORMAT_ARGB8888) : NULL;
	if (!format) {
		return NULL;
	}
	int w = px(pic->width, *scale), h = px(pic->height, *scale);
	struct wlr_buffer *buffer =
		wlr_allocator_create_buffer(server.allocator, w, h, format);
	if (!buffer) {
		return NULL;
	}
	struct painter p = { .scale = *scale };
	p.pass = wlr_renderer_begin_buffer_pass(server.renderer, buffer, NULL);
	if (!p.pass) {
		wlr_buffer_drop(buffer);
		return NULL;
	}
	wl_array_init(&p.textures);
	wlr_render_pass_add_rect(p.pass, &(struct wlr_render_rect_options){
		.box = { 0, 0, w, h },
		.blend_mode = WLR_RENDER_BLEND_MODE_NONE,
	});
	wl_list_for_each(c, &wlr_scene_tree_from_node(root)->children, link) {
		paint(&p, c, c->x - pic->x, c->y - pic->y,
			c == content && !view->shaded);
	}
	bool ok = wlr_render_pass_submit(p.pass);
	struct wlr_texture **t;
	wl_array_for_each(t, &p.textures) {
		wlr_texture_destroy(*t);
	}
	wl_array_release(&p.textures);
	if (!ok) {
		wlr_buffer_drop(buffer);
		return NULL;
	}
	return buffer;
}

/* ---- life of an animation ---- */

static bool
no_input(struct wlr_scene_buffer *buffer, double *sx, double *sy)
{
	return false;
}

static struct wlr_scene_buffer *
piece_in(struct wlr_scene_tree *tree, struct wlr_buffer *buffer)
{
	struct wlr_scene_buffer *b = wlr_scene_buffer_create(tree, buffer);
	if (b) {
		b->point_accepts_input = no_input;
	}
	return b;
}

struct wlr_scene_buffer *
anim_piece(struct anim *a, struct wlr_buffer *buffer)
{
	return piece_in(a->tree, buffer);
}

struct wlr_scene_buffer *
anim_art_piece(struct anim *a, struct lab_data_buffer *art)
{
	return art ? piece_in(a->tree, &art->base) : NULL;
}

void
anim_place(struct wlr_scene_buffer *b, float x, float y, float w, float h, float opacity)
{
	if (!b) {
		return;
	}
	int x0 = lroundf(x), y0 = lroundf(y), x1 = lroundf(x + w), y1 = lroundf(y + h);
	bool on = opacity > .01f && x1 > x0 && y1 > y0;
	wlr_scene_node_set_enabled(&b->node, on);
	if (on) {
		wlr_scene_node_set_position(&b->node, x0, y0);
		wlr_scene_buffer_set_dest_size(b, x1 - x0, y1 - y0);
		wlr_scene_buffer_set_opacity(b, clamp01(opacity));
	}
}

static void
place_aura(struct wlr_scene_tree *tree, struct wlr_scene_buffer **aura,
		struct wlr_box b, float opacity)
{
	if (!anim_art.aura) {
		return;
	}
	const int c = AURA_CUT, n = 2 * c + 8, in = c - AURA;
	int xs[4] = { b.x - AURA, b.x + in, b.x + b.width - in, b.x + b.width + AURA };
	int ys[4] = { b.y - AURA, b.y + in, b.y + b.height - in, b.y + b.height + AURA };
	int us[4] = { 0, c, n - c, n };
	for (int i = 0, k = 0; i < 9; i++) {
		if (i == 4) {
			continue; /* the middle is behind the window */
		}
		int x = i % 3, y = i / 3;
		if (!aura[k]) {
			aura[k] = piece_in(tree, &anim_art.aura->base);
			if (!aura[k]) {
				return;
			}
			wlr_scene_buffer_set_source_box(aura[k], &(struct wlr_fbox){
				us[x], us[y], us[x + 1] - us[x], us[y + 1] - us[y] });
		}
		anim_place(aura[k], xs[x], ys[y], xs[x + 1] - xs[x], ys[y + 1] - ys[y], opacity);
		k++;
	}
}

static struct wlr_box
body_of(struct view *view, struct wlr_box g)
{
	struct border m = view->ssd && !view->fullscreen
		? ssd_get_margin(view->ssd) : (struct border){ 0 };
	return (struct wlr_box){ g.x - m.left, g.y - m.top,
		g.width + m.left + m.right, g.height + m.top + m.bottom };
}

static void
show_view(struct view *view, bool show)
{
	bool visible = view->mapped && !view->minimized;
	wlr_scene_node_set_enabled(&view->scene_tree->node, show && visible);
}

/* sweep the stage between two acts */
static void
clear_pieces(struct anim *a)
{
	wlr_scene_node_destroy(&a->tree->node);
	a->tree = lab_wlr_scene_tree_create(A.tree);
	wlr_scene_node_place_below(&a->tree->node, &a->front->node);
	a->ghost = a->old.ghost = NULL;
	memset(a->piece, 0, sizeof(a->piece));
	memset(a->edge, 0, sizeof(a->edge));
	memset(a->extra, 0, sizeof(a->extra));
	memset(a->shadow, 0, sizeof(a->shadow));
}

static void
end(struct anim *a, bool restore)
{
	struct view *view = a->view;
	if (getenv("MOSSLIGHT_FX_DEBUG")) {
		fprintf(stderr, "fx kind %d: %d frames in %d ms\n", a->kind,
			a->frames, (int)(now_ms() - a->start));
	}
	wl_list_remove(&a->link);
	wlr_scene_node_destroy(&a->tree->node);
	wlr_scene_node_destroy(&a->back->node);
	wlr_scene_node_destroy(&a->front->node);
	wlr_buffer_drop(a->buffer);
	if (a->still) {
		cairo_surface_destroy(a->still);
	}
	if (a->old.buffer) {
		wlr_buffer_drop(a->old.buffer);
	}
	bool hid = a->kind != CLOSE && a->kind != MINIMIZE;
	free(a);
	if (view && hid && restore) {
		show_view(view, true);
		cursor_update_focus();
	}
}

static struct anim *
find(struct view *view)
{
	struct anim *a;
	wl_list_for_each(a, &A.all, link) {
		if (a->view == view) {
			return a;
		}
	}
	return NULL;
}

struct spark *
anim_spark(struct anim *a, float x, float y, float dx, float dy,
		float born, float life, float size)
{
	static struct spark none;
	if (!anim_art.sparks || !anim_art.glow || a->nsparks >= MAX_SPARKS) {
		return &none;
	}
	struct spark *s = &a->spark[a->nsparks];
	s->node = piece_in(a->front, pick_mote(&size));
	if (!s->node) {
		return &none;
	}
	wlr_scene_node_set_enabled(&s->node->node, false);
	a->nsparks++;
	s->x = x;
	s->y = y;
	s->dx = dx;
	s->dy = dy;
	s->born = a->ms + scaled_ms(born);
	s->life = scaled_ms(life);
	s->size = size;
	return s;
}

static int
watchdog(void *data)
{
	/* outputs may stop painting (screen off); animations still have to end */
	if (anim_active()) {
		anim_tick();
	}
	if (anim_active()) {
		struct output *o;
		wl_list_for_each(o, &server.outputs, link) {
			if (output_is_usable(o)) {
				wlr_output_schedule_frame(o->wlr_output);
			}
		}
		wl_event_source_timer_update(A.watchdog, 60);
	}
	return 0;
}

static void
kick(void)
{
	struct output *o;
	wl_list_for_each(o, &server.outputs, link) {
		if (output_is_usable(o)) {
			wlr_output_schedule_frame(o->wlr_output);
		}
	}
	wl_event_source_timer_update(A.watchdog, 60);
}

static struct anim *
begin(struct view *view, enum anim_kind kind, int ms,
		struct wlr_box from, struct wlr_box to)
{
	if (wl_list_length(&A.all) >= MAX_GHOSTS) {
		return NULL;
	}
	struct wlr_box pic;
	double scale = 0;
	struct wlr_buffer *buffer = photograph(view, &pic, &scale);
	if (!buffer) {
		return NULL;
	}
	struct anim *a = znew(*a);
	a->kind = kind;
	a->effect = A.effect;
	a->view = view;
	a->start = a->act_start = now_ms();
	a->duration = scaled_ms(ms);
	a->from = from;
	a->to = to;
	a->pic = pic;
	a->scale = scale;
	a->buffer = buffer;
	a->body = body_of(view, kind == MINIMIZE ? from : to);
	a->back = lab_wlr_scene_tree_create(A.tree);
	a->tree = lab_wlr_scene_tree_create(A.tree);
	a->front = lab_wlr_scene_tree_create(A.tree);
	wl_list_insert(&A.all, &a->link);
	return a;
}

/* ---- drawing one frame ---- */

/* place a whole picture so that the window content it shows fills the box (x, y, w, h) */
static void
fit(struct wlr_scene_buffer *b, struct wlr_box *pic, struct wlr_box *ref,
		float x, float y, float w, float h, float opacity)
{
	float sx = w / MAX(ref->width, 1), sy = h / MAX(ref->height, 1);
	anim_place(b, x + pic->x * sx, y + pic->y * sy, pic->width * sx, pic->height * sy, opacity);
}

/* the same, but only the part between u and v (0 to 1, left to right) */
static void
fit_slice(struct wlr_scene_buffer *b, struct wlr_box *pic, struct wlr_box *ref,
		struct wlr_box *to, float u, float v)
{
	if (!b || !b->buffer) {
		return;
	}
	float sx = (float)to->width / MAX(ref->width, 1), sy = (float)to->height / MAX(ref->height, 1);
	float x = to->x + pic->x * sx, w = pic->width * sx;
	/* whole pixels of the window, so that the two halves meet exactly */
	float cut0 = to->x + to->width * u, cut1 = to->x + to->width * v;
	float x0 = u <= 0 ? x : cut0, x1 = v >= 1 ? x + w : cut1;
	if (x1 - x0 < 1) {
		wlr_scene_node_set_enabled(&b->node, false);
		return;
	}
	wlr_scene_buffer_set_source_box(b, &(struct wlr_fbox){
		(x0 - x) / w * b->buffer->width, 0, (x1 - x0) / w * b->buffer->width,
		b->buffer->height });
	anim_place(b, x0, to->y + pic->y * sy, x1 - x0, pic->height * sy, 1);
}

void
anim_zoom(struct anim *a, float z, float dy, float opacity)
{
	struct wlr_box *g = &a->to;
	if (!a->ghost) {
		a->ghost = anim_piece(a, a->buffer);
	}
	fit(a->ghost, &a->pic, g, g->x + g->width * (1 - z) / 2,
		g->y + g->height * (1 - z) / 2 + dy, g->width * z, g->height * z, opacity);
}

void
anim_part(struct anim *a, struct wlr_scene_buffer *b, float x, float y, float w, float h)
{
	if (!b) {
		return;
	}
	int x0 = MAX(lroundf(x), 0), y0 = MAX(lroundf(y), 0);
	int x1 = MIN(lroundf(x + w), a->body.width), y1 = MIN(lroundf(y + h), a->body.height);
	bool on = x1 > x0 && y1 > y0;
	wlr_scene_node_set_enabled(&b->node, on);
	if (!on) {
		return;
	}
	struct wlr_box *g = a->kind == MINIMIZE ? &a->from : &a->to;
	double ox = a->body.x - g->x - a->pic.x, oy = a->body.y - g->y - a->pic.y;
	wlr_scene_buffer_set_source_box(b, &(struct wlr_fbox){ (x0 + ox) * a->scale,
		(y0 + oy) * a->scale, (x1 - x0) * a->scale, (y1 - y0) * a->scale });
	anim_place(b, a->body.x + x0, a->body.y + y0, x1 - x0, y1 - y0, 1);
}

cairo_surface_t *
anim_still(struct anim *a)
{
	if (a->still) {
		return a->still;
	}
	struct wlr_box *g = a->kind == MINIMIZE ? &a->from : &a->to;
	int w = px(a->body.width, a->scale), h = px(a->body.height, a->scale);
	int x = px(a->body.x - g->x - a->pic.x, a->scale), y = px(a->body.y - g->y - a->pic.y, a->scale);
	w = MIN(w, a->buffer->width - x);
	h = MIN(h, a->buffer->height - y);
	struct wlr_texture *tex = w > 0 && h > 0
		? wlr_texture_from_buffer(server.renderer, a->buffer) : NULL;
	if (!tex) {
		return NULL;
	}
	cairo_surface_t *c = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, w, h);
	bool ok = wlr_texture_read_pixels(tex, &(struct wlr_texture_read_pixels_options){
		.data = cairo_image_surface_get_data(c), .format = DRM_FORMAT_ARGB8888,
		.stride = cairo_image_surface_get_stride(c), .src_box = { x, y, w, h } });
	wlr_texture_destroy(tex);
	if (!ok) {
		cairo_surface_destroy(c);
		return NULL;
	}
	cairo_surface_mark_dirty(c);
	return a->still = c;
}

void
anim_shadow(struct anim *a, float opacity)
{
	struct wlr_box *g = a->kind == MINIMIZE ? &a->from : &a->to, *b = &a->body;
	int l = b->x - g->x - a->pic.x, t = b->y - g->y - a->pic.y;
	int right = a->pic.width - l - b->width, bottom = a->pic.height - t - b->height;
	struct wlr_box part[4] = { { 0, 0, a->pic.width, t },
		{ 0, t + b->height, a->pic.width, bottom }, { 0, t, l, b->height },
		{ l + b->width, t, right, b->height } };
	for (int i = 0; i < 4; i++) {
		struct wlr_box *p = &part[i];
		if (p->width <= 0 || p->height <= 0) {
			continue;
		}
		if (!a->shadow[i]) {
			a->shadow[i] = anim_piece(a, a->buffer);
			if (!a->shadow[i]) {
				return;
			}
			wlr_scene_node_lower_to_bottom(&a->shadow[i]->node);
			wlr_scene_buffer_set_source_box(a->shadow[i], &(struct wlr_fbox){
				p->x * a->scale, p->y * a->scale,
				p->width * a->scale, p->height * a->scale });
		}
		anim_place(a->shadow[i], g->x + a->pic.x + p->x, g->y + a->pic.y + p->y,
			p->width, p->height, opacity);
	}
}

static void
draw_sparks(struct anim *a)
{
	for (int i = 0; i < a->nsparks; i++) {
		struct spark *s = &a->spark[i];
		float q = (a->ms - s->born) / s->life;
		if (q < 0 || q >= 1) {
			wlr_scene_node_set_enabled(&s->node->node, false);
			continue;
		}
		float e = out_cubic(q), z = MAX(s->size * (1 - .5f * q), 2);
		float x = s->inward ? lerp(s->x, s->dx, q * q) : s->x + s->dx * e + sinf(q * 7 + i) * 4;
		float y = s->inward ? lerp(s->y, s->dy, q * q) : s->y + s->dy * e;
		anim_place(s->node, x - z / 2, y - z / 2, z, z,
			clamp01(q * 8) * (1 - q * q));
	}
}

/* the window is poured into its button on the taskbar, or out of it: near side first */
#define ROWS 120
static void
draw_genie(struct anim *a, float t)
{
	bool back = a->kind == RESTORE;
	struct wlr_box *b = &a->body, *icon = back ? &a->from : &a->to;
	float p = back ? 1 - out_cubic(t) : t * t * (1.7f - .7f * t);
	bool below = icon->y > b->y + b->height / 2;
	float gx = icon->x + icon->width / 2.f, gy = icon->y + icon->height / 2.f;
	float edge[ROWS + 1], half[ROWS + 1], mid[ROWS + 1], in[ROWS + 1];
	for (int i = 0; i <= ROWS; i++) {
		float v = (float)i / ROWS, near = below ? v : 1 - v;
		float s = clamp01(p * 1.75f - (1 - near) * .75f), e = in_out(s);
		in[i] = s;
		edge[i] = lerp(b->y + b->height * v, gy, s * s * (1.6f - .6f * s));
		half[i] = lerp(b->width / 2.f, 9, powf(e, .8f));
		mid[i] = lerp(b->x + b->width / 2.f, gx, e);
	}
	for (int i = 0; i < ROWS; i++) {
		if (!a->piece[i]) {
			a->piece[i] = anim_piece(a, a->buffer);
			if (!a->piece[i]) {
				return;
			}
			anim_part(a, a->piece[i], 0, (float)b->height * i / ROWS, b->width,
				(float)b->height / ROWS);
		}
		float w = half[i] + half[i + 1], x = (mid[i] + mid[i + 1]) / 2 - w / 2;
		anim_place(a->piece[i], x, edge[i], w, edge[i + 1] - edge[i],
			MIN(in[i], in[i + 1]) > .985f ? 0 : 1);
	}
	anim_shadow(a, back ? span(t, .8f, 1) : 1 - span(t, 0, .15f));
}

static void
draw(struct anim *a, float t)
{
	struct wlr_box *f = &a->from, *g = &a->to;
	switch (a->kind) {
	case OPEN:
	case CLOSE:
		if (a->effect->draw[a->act]) {
			a->effect->draw[a->act](a, t);
		}
		break;
	case MINIMIZE:
	case RESTORE:
		draw_genie(a, t);
		break;
	case GEOMETRY: {
		float e = in_out(out_cubic(t) * .35f + t * .65f);
		struct wlr_box c = { lroundf(lerp(f->x, g->x, e)), lroundf(lerp(f->y, g->y, e)),
			lroundf(lerp(f->width, g->width, e)), lroundf(lerp(f->height, g->height, e)) };
		if (!a->ghost) {
			a->ghost = anim_piece(a, a->buffer);
			a->old.ghost = a->old.buffer ? anim_piece(a, a->old.buffer) : NULL;
		}
		if (a->old.ghost) {
			/* a beam passes over it: behind the beam the new look, before it the old */
			float at = in_out(span(t, .04f, .70f));
			fit_slice(a->ghost, &a->pic, g, &c, 0, at);
			fit_slice(a->old.ghost, &a->old.pic, f, &c, at, 1);
			if (!a->extra[0]) {
				a->extra[0] = anim_art_piece(a, anim_art.beam);
			}
			anim_place(a->extra[0], c.x + c.width * at - 45, c.y - 50, 90, c.height + 90,
				span(t, 0, .06f) * (1 - span(t, .62f, .72f)));
		} else {
			fit(a->ghost, &a->pic, g, c.x, c.y, c.width, c.height, 1);
		}
		if (a->effect->color) {
			struct wlr_box b = { c.x + a->body.x - g->x, c.y + a->body.y - g->y,
				c.width + a->body.width - g->width,
				c.height + a->body.height - g->height };
			place_aura(a->back, a->aura, b, span(t, 0, .15f) * (1 - span(t, .6f, 1)));
		}
		break;
	}
	}
	draw_sparks(a);
	a->frames++;
}

static void
frame_done(struct wlr_surface *surface, int sx, int sy, void *data)
{
	wlr_surface_send_frame_done(surface, data);
}

/* the curtain rises on the next act, if there is one */
static bool
next_act(struct anim *a)
{
	if (a->kind == OPEN && a->act == CAST) {
		/* the program went on painting meanwhile: this is how it looks now */
		struct wlr_box pic;
		double scale = 0;
		struct wlr_buffer *now = photograph(a->view, &pic, &scale);
		if (now) {
			wlr_buffer_drop(a->buffer);
			a->buffer = now;
			a->pic = pic;
			a->scale = scale;
			a->to = a->from = a->view->current;
			a->body = body_of(a->view, a->to);
		}
		a->act = REVEAL;
	} else if (a->kind == CLOSE && a->act == LEAVE) {
		a->act = AFTER;
	} else {
		return false;
	}
	if (!a->effect->ms[a->act]) {
		return false;
	}
	clear_pieces(a);
	a->act_start = now_ms();
	a->duration = scaled_ms(a->effect->ms[a->act]);
	if (a->effect->begin[a->act]) {
		a->effect->begin[a->act](a);
	}
	draw(a, 0);
	return true;
}

/* ---- a window in the hand: an aura under it, and dust falling off behind ---- */

static void
hand_dust(float x, float y, float dx, float dy, float life, float size)
{
	if (!anim_art.sparks || !anim_art.glow) {
		return;
	}
	int i = hand.next;
	hand.next = (hand.next + 1) % MAX_DUST;
	if (!hand.dust[i].node) {
		hand.dust[i].node = piece_in(hand.tree, &anim_art.glow->base);
		if (!hand.dust[i].node) {
			return;
		}
	}
	wlr_scene_buffer_set_buffer(hand.dust[i].node, pick_mote(&size));
	hand.dust[i].x = x;
	hand.dust[i].y = y;
	hand.dust[i].dx = dx;
	hand.dust[i].dy = dy + (A.effect ? A.effect->drift * 46 : 0);
	hand.dust[i].life = life;
	hand.dust[i].size = size;
	hand.dust[i].born = now_ms();
}

static void
hand_drop(void)
{
	if (hand.tree) {
		wlr_scene_node_destroy(&hand.tree->node);
	}
	memset(&hand, 0, sizeof(hand));
}

/* stay right under the window, wherever it is stacked */
static void
hand_follow(void)
{
	struct wlr_scene_node *v = &hand.view->scene_tree->node;
	if (hand.tree->node.parent != v->parent) {
		wlr_scene_node_reparent(&hand.tree->node, v->parent);
	}
	wlr_scene_node_place_below(&hand.tree->node, v);
}

static void
hand_tick(void)
{
	if (!hand.tree) {
		return;
	}
	int64_t now = now_ms();
	float dt = clamp01((now - hand.last) / 1000.f * hand.fade);
	hand.last = now;
	hand.level = clamp01(hand.level + (hand.held ? dt : -dt));
	if (hand.view) {
		bool hidden = !hand.view->scene_tree->node.enabled; /* another effect has it */
		hand.box = body_of(hand.view, hand.view->current);
		hand_follow();
		float breathe = .86f + .14f * sinf(now % 100000 / 210.f);
		place_aura(hand.tree, hand.aura, hand.box, hidden ? 0 : in_out(hand.level) * breathe);
		if (hand.held && now - hand.dust_at > 70) {
			hand.dust_at = now;
			hand_dust(hand.box.x + rnd() * hand.box.width, hand.box.y + hand.box.height,
				(rnd() - .5f) * 20, 14, 700, 5 + rnd() * 7);
		}
	}
	hand.alive = 0;
	for (int i = 0; i < MAX_DUST; i++) {
		if (!hand.dust[i].node) {
			continue;
		}
		float q = (now - hand.dust[i].born) / hand.dust[i].life;
		if (q >= 1) {
			wlr_scene_node_set_enabled(&hand.dust[i].node->node, false);
			continue;
		}
		hand.alive++;
		float e = out_cubic(q), z = MAX(hand.dust[i].size * (1 - .5f * q), 2);
		anim_place(hand.dust[i].node, hand.dust[i].x + hand.dust[i].dx * e
			+ sinf(q * 6 + i) * 5 - z / 2, hand.dust[i].y + hand.dust[i].dy * e - z / 2,
			z, z, 1 - q * q);
	}
	if (!hand.held && hand.level <= 0 && !hand.alive) {
		hand_drop();
	}
}

void
anim_grab(struct view *view, bool held)
{
	if (!A.ready || !A.effect || !A.effect->color || !A.trail) {
		return;
	}
	if (held) {
		if (hand.view != view) {
			hand_drop();
		}
		if (!hand.tree) {
			hand.tree = lab_wlr_scene_tree_create(view->scene_tree->node.parent);
			hand.last = now_ms();
		}
		hand.view = view;
		hand.held = true;
		hand.fade = 5.5f;
		hand.box = body_of(view, view->current);
		hand_follow();
		kick();
	} else if (hand.held && hand.view == view) {
		hand.held = false;
		/* set down: a puff along the lower edge */
		struct wlr_box b = body_of(view, view->current);
		for (int i = 0; i < 16; i++) {
			float u = (i + rnd()) / 16;
			hand_dust(b.x + u * b.width, b.y + b.height, (u - .5f) * 90, 8 + rnd() * 16,
				420 + rnd() * 260, 6 + rnd() * 9);
		}
		kick();
	}
}

void
anim_notice(struct view *view)
{
	if (!A.ready || !A.effect || !A.effect->color || !A.trail || hand.held
			|| !view->mapped || view->minimized || view->fullscreen
			|| view->maximized == VIEW_AXIS_BOTH || !output_is_usable(view->output)
			|| view->workspace != server.workspaces.current || find(view)) {
		return;
	}
	hand_drop();
	hand.tree = lab_wlr_scene_tree_create(view->scene_tree->node.parent);
	hand.last = now_ms();
	hand.view = view;
	hand.level = 1;
	hand.fade = 2.2f;
	hand.box = body_of(view, view->current);
	hand_follow();
	for (int i = 0; i < 14; i++) {
		bool side = i & 1;
		float u = rnd(), v = i & 2 ? 0 : 1;
		float x = side ? v : u, y = side ? u : v;
		hand_dust(hand.box.x + x * hand.box.width, hand.box.y + y * hand.box.height,
			(x - .5f) * 46, (y - .5f) * 46, 380 + rnd() * 260, 5 + rnd() * 9);
	}
	kick();
}

/* dust comes off the edges it is moving away from */
static void
hand_moved(void)
{
	struct wlr_box b = body_of(hand.view, hand.view->current), *o = &hand.box;
	float dx = b.x - o->x, dy = b.y - o->y, far = hypotf(dx, dy);
	if (b.width == o->width && b.height == o->height && far > 0) {
		int n = MIN((int)(far / 6 + rnd()), 10);
		for (int i = 0; i < n; i++) {
			bool side = rnd() * (fabsf(dx) + fabsf(dy)) < fabsf(dx);
			float x = side ? (dx > 0 ? b.x : b.x + b.width) : b.x + rnd() * b.width;
			float y = side ? b.y + rnd() * b.height : (dy > 0 ? b.y : b.y + b.height);
			hand_dust(x - dx * rnd(), y - dy * rnd(), (rnd() - .5f) * 40 + dx * .4f,
				(rnd() - .5f) * 40 + dy * .4f, 620 + rnd() * 700, 9 + rnd() * 17);
		}
	}
	hand.box = b;
}

static void
stop_slide(void)
{
	if (!A.slide.to) {
		return;
	}
	wlr_scene_node_set_position(&A.slide.from->tree->node, 0, 0);
	wlr_scene_node_set_position(&A.slide.to->tree->node, 0, 0);
	if (A.slide.from != server.workspaces.current) {
		wlr_scene_node_set_enabled(&A.slide.from->tree->node, false);
	}
	A.slide.to = A.slide.from = NULL;
	if (A.slide.seam) {
		wlr_scene_node_destroy(&A.slide.seam->node);
		A.slide.seam = NULL;
	}
	cursor_update_focus();
}

void
anim_tick(void)
{
	if (!A.ready) {
		return;
	}
	int64_t now = now_ms();
	struct anim *a, *next;
	wl_list_for_each_safe(a, next, &A.all, link) {
		float t = (float)(now - a->act_start) / MAX(a->duration, 1);
		a->ms = now - a->start;
		use(a->effect);
		if (a->kind == OPEN && a->view && a->view->surface && a->view->mapped) {
			/* hidden windows are not asked to paint; this one should get ready */
			struct timespec when;
			clock_gettime(CLOCK_MONOTONIC, &when);
			wlr_surface_for_each_surface(a->view->surface, frame_done, &when);
		}
		if (t < 1) {
			draw(a, clamp01(t));
		} else if (!next_act(a)) {
			end(a, true);
		}
	}
	use(A.effect);
	hand_tick();
	if (A.slide.to) {
		float t = (float)(now - A.slide.start) / scaled_ms(300);
		if (t >= 1) {
			stop_slide();
		} else {
			float e = out_cubic(clamp01(t));
			int d = A.slide.dir * A.slide.width;
			wlr_scene_node_set_position(&A.slide.from->tree->node,
				-(int)(d * e), 0);
			wlr_scene_node_set_position(&A.slide.to->tree->node,
				(int)(d * (1 - e)), 0);
			/* a curtain of light where the two workspaces meet */
			int h = 0, w = 0;
			struct output *o = output_nearest_to_cursor();
			if (output_is_usable(o) && anim_art.beam) {
				wlr_output_effective_resolution(o->wlr_output, &w, &h);
				if (!A.slide.seam) {
					A.slide.seam = piece_in(A.tree, &anim_art.beam->base);
				}
				float x = (A.slide.dir > 0 ? A.slide.width - 20 : -20) - d * e;
				anim_place(A.slide.seam, x - 45, -60, 90, h + 120, 1 - t * t);
			}
		}
	}
}

bool
anim_active(void)
{
	return A.ready && (!wl_list_empty(&A.all) || A.slide.to || hand.tree);
}

/*
 * ---- keeping time ----
 * A real screen asks for the next picture when it has shown the last one, 60 times a second or so. Those of virtual
 * machines ask at once, and then everything that moves would be painted as often as the processor can manage, which
 * makes a few windows feel like a hundred. For them we beat time here. Each beat takes at least twice as long as
 * painting does, so that a slow computer shows fewer pictures and still has time for its programs.
 */
#define SLOWEST 66000 /* microseconds: never fewer than 15 pictures a second */

static int64_t
now_us(void)
{
	struct timespec t;
	clock_gettime(CLOCK_MONOTONIC, &t);
	return t.tv_sec * 1000000LL + t.tv_nsec / 1000;
}

static int
retry(void *data)
{
	struct output *output = data;
	if (output_is_usable(output)) {
		wlr_output_schedule_frame(output->wlr_output);
	}
	return 0;
}

static void
paint_later(struct output *output, int64_t us)
{
	if (!output->retry_timer) {
		output->retry_timer = wl_event_loop_add_timer(
			server.wl_event_loop, retry, output);
	}
	if (output->retry_timer) {
		wl_event_source_timer_update(output->retry_timer, MAX(1, (us + 999) / 1000));
	}
}

static bool
beatless(struct output *output)
{
	if (!output->beatless) {
		/* MOSSLIGHT_BEAT=own|screen overrides */
		const char *say = getenv("MOSSLIGHT_BEAT");
		bool own = say && *say ? !strcmp(say, "own")
			: !strncmp(output->wlr_output->name, "Virtual-", 8);
		output->beatless = own ? 1 : -1;
	}
	return output->beatless > 0;
}

/* false: too early. It is painted later, together with everything that changes until then */
bool
anim_may_paint(struct output *output)
{
	int64_t now = now_us();
	if (now + 900 < output->due && output->due - now < 1000000) {
		paint_later(output, output->due - now);
		return false;
	}
	output->started = now;
	return true;
}

void
anim_painted(struct output *output)
{
	if (!beatless(output)) {
		output->due = 0;
		return;
	}
	int64_t now = now_us(), hz = output->wlr_output->refresh / 1000;
	int64_t beat = 1000000 / (hz >= 24 && hz < 60 ? hz : 60);
	output->cost += (now - output->started - output->cost) / 8;
	beat = MIN(MAX(beat, output->cost * 2), SLOWEST);
	/* from beat to beat, not from the end of the painting, or it would drift */
	output->due = output->due + beat > now ? output->due + beat : now + beat - (now - output->started);
}

void
anim_retry_frame(struct output *output)
{
	output->refused++;
	int wait = output->refused < 8 ? 3 : output->refused < 30 ? 12 : 60;
	if (output->refused == 40) {
		wlr_log(WLR_ERROR, "The screen %s has refused updates for a second; resetting it",
			output->wlr_output->name);
	}
	/* a full reset waits for the screen instead of being told that it is busy */
	output->insist = output->refused >= 40 && output->refused % 40 == 0;
	output->due = now_us() + wait * 1000;
	paint_later(output, wait * 1000);
}

void
anim_report_frames(struct output *output)
{
	int64_t now = now_ms();
	if (!output->reported) {
		output->reported = now;
	}
	if (now - output->reported < 300000) {
		return;
	}
	if (output->dropped * 20 > output->painted) {
		wlr_log(WLR_ERROR, "The screen %s refused %u of %u updates in five minutes",
			output->wlr_output->name, output->dropped, output->painted);
	}
	output->reported = now;
	output->painted = output->dropped = 0;
}

/* ---- events from the rest of labwc ---- */

static bool
wants(struct view *view)
{
	return A.ready && A.effect && output_is_usable(view->output)
		&& view->workspace == server.workspaces.current
		&& server.input_mode != LAB_INPUT_STATE_CYCLE
		&& !wlr_box_empty(&view->current) && !view_has_strut_partial(view);
}

static void
start_open(struct view *view)
{
	view->anim.opening = false;
	if (!wants(view) || view->fullscreen) {
		return;
	}
	roll();
	enum anim_act first = A.effect->ms[CAST] ? CAST : REVEAL;
	struct anim *a = begin(view, OPEN, A.effect->ms[first],
		view->current, view->current);
	if (!a) {
		return;
	}
	a->act = first;
	if (a->effect->begin[first]) {
		a->effect->begin[first](a);
	}
	show_view(view, false);
	draw(a, 0);
	kick();
}

void
anim_view_mapped(struct view *view)
{
	view->anim.opening = !view->minimized;
	/* xdg windows have no size yet; anim_view_moved() picks it up */
	if (view->anim.opening && !wlr_box_empty(&view->current)) {
		start_open(view);
	}
}

void
anim_view_unmapped(struct view *view)
{
	view->anim.opening = view->anim.resizing = false;
	if (!wants(view) || view->minimized || view->fullscreen) {
		return;
	}
	roll();
	struct anim *a = begin(view, CLOSE, A.effect->ms[LEAVE],
		view->current, view->current);
	if (!a) {
		return;
	}
	a->view = NULL;
	a->act = LEAVE;
	if (a->effect->begin[LEAVE]) {
		a->effect->begin[LEAVE](a);
	}
	draw(a, 0);
	kick();
}

void
anim_view_settle(struct view *view)
{
	if (!A.ready) {
		return;
	}
	struct anim *a = find(view);
	if (a) {
		end(a, true);
	}
}

void
anim_view_destroyed(struct view *view)
{
	if (!A.ready) {
		return;
	}
	struct anim *a = find(view);
	if (a) {
		end(a, false);
	}
	if (hand.view == view) {
		hand.view = NULL;
		hand.held = false;
		if (hand.tree) {
			place_aura(hand.tree, hand.aura, hand.box, 0);
		}
	}
	if (view->anim.look) {
		wlr_buffer_drop(view->anim.look);
		view->anim.look = NULL;
	}
}

void
anim_finish_all(void)
{
	if (!A.ready) {
		return;
	}
	struct anim *a, *next;
	wl_list_for_each_safe(a, next, &A.all, link) {
		end(a, true);
	}
	stop_slide();
	hand_drop();
}

static struct wlr_box
icon_box(struct view *view)
{
	if (!wlr_box_empty(&view->anim.icon)) {
		return view->anim.icon;
	}
	struct wlr_box o = { 0 };
	wlr_output_layout_get_box(server.output_layout,
		view->output->wlr_output, &o);
	return (struct wlr_box){ o.x + o.width / 2 - 60, o.y + o.height - 40, 120, 30 };
}

void
anim_view_minimize_begin(struct view *view, bool minimized)
{
	if (!minimized || !view->mapped || !wants(view) || view->fullscreen) {
		return;
	}
	anim_view_settle(view);
	struct anim *a = begin(view, MINIMIZE, 420, view->current,
		icon_box(view));
	if (a) {
		a->view = NULL; /* the window hides on its own */
		if (A.effect->color) {
			struct wlr_box *b = &a->body, *i = &a->to;
			for (int k = 0; k < 16; k++) { /* pulled along */
				anim_spark(a, b->x + rnd() * b->width, b->y + rnd() * b->height,
					i->x + i->width / 2.f, i->y + i->height / 2.f,
					rnd() * 170, 230 + rnd() * 60, 6 + rnd() * 8)->inward = true;
			}
			for (int k = 0; k < 12; k++) { /* and out again on arrival */
				anim_spark(a, i->x + i->width / 2.f, i->y + i->height / 2.f,
					(rnd() - .5f) * 130, -20 - rnd() * 60, 300 + rnd() * 30, 120, 7 + rnd() * 8);
			}
		}
		draw(a, 0);
		kick();
	}
}

void
anim_view_minimize_end(struct view *view, bool minimized)
{
	if (minimized || !view->mapped || !wants(view) || view->fullscreen) {
		return;
	}
	struct anim *a = begin(view, RESTORE, 420, icon_box(view),
		view->current);
	if (a) {
		if (A.effect->color) {
			struct wlr_box *b = &a->body, *i = &a->from;
			for (int k = 0; k < 22; k++) {
				anim_spark(a, i->x + i->width / 2.f, i->y + i->height / 2.f,
					(b->x + rnd() * b->width) - i->x, (b->y + rnd() * b->height) - i->y,
					rnd() * 90, 260 + rnd() * 160, 6 + rnd() * 9);
			}
		}
		show_view(view, false);
		draw(a, 0);
		kick();
	}
}

void
anim_view_geometry_begin(struct view *view)
{
	if (!view->mapped || view->minimized || !wants(view)
			|| (view->anim.resizing && now_ms() - view->anim.asked < 50)) {
		return;
	}
	struct wlr_box from = view->current;
	struct anim *a = find(view);
	if (a && a->kind == GEOMETRY) {
		/* turn around mid-flight from wherever it is now */
		float e = out_cubic(clamp01((float)(now_ms() - a->start) / a->duration));
		from = (struct wlr_box){
			lerp(a->from.x, a->to.x, e), lerp(a->from.y, a->to.y, e),
			lerp(a->from.width, a->to.width, e),
			lerp(a->from.height, a->to.height, e) };
	}
	view->anim.from = from;
	if (view->anim.look) {
		wlr_buffer_drop(view->anim.look);
		view->anim.look = NULL;
	}
	double scale = 0;
	view->anim.look = photograph(view, &view->anim.look_pic, &scale);
	if (a && a->kind == GEOMETRY && view->anim.look) {
		/* what is on screen is stretched; its proportions no longer match */
		wlr_buffer_drop(view->anim.look);
		view->anim.look = NULL;
	}
	view->anim.asked = now_ms();
	view->anim.resizing = true;
}

void
anim_view_moved(struct view *view)
{
	if (!A.ready) {
		return;
	}
	if (view->anim.opening && view->mapped && !wlr_box_empty(&view->current)) {
		start_open(view);
		return;
	}
	if (hand.view == view && hand.held) {
		hand_moved();
	}
	if (!view->anim.resizing) {
		return;
	}
	if (now_ms() - view->anim.asked > 600) {
		view->anim.resizing = false; /* the client took too long; just show it */
		return;
	}
	struct wlr_box from = view->anim.from, to = view->current;
	if (from.width == to.width && from.height == to.height) {
		return; /* the new size has not arrived yet */
	}
	view->anim.resizing = false;
	if (!wants(view)) {
		return;
	}
	anim_view_settle(view);
	struct anim *a = begin(view, GEOMETRY, 340, from, to);
	if (a) {
		a->old.buffer = view->anim.look;
		a->old.pic = view->anim.look_pic;
		view->anim.look = NULL;
		if (A.effect->color) {
			for (int k = 0; k < 26; k++) { /* thrown off the edges as it goes */
				float u = rnd(), v = rnd();
				bool side = k & 1;
				float x = side ? (k & 2 ? 0 : 1) : u, y = side ? v : (k & 2 ? 0 : 1);
				float at = rnd() * .55f, e = in_out(at);
				anim_spark(a, lerp(from.x, to.x, e) + x * lerp(from.width, to.width, e),
					lerp(from.y, to.y, e) + y * lerp(from.height, to.height, e),
					(x - .5f) * 70, (y - .5f) * 70 + A.effect->drift * 30,
					at * 340, 180 + rnd() * 120, 7 + rnd() * 10);
			}
		}
		show_view(view, false);
		draw(a, 0);
		kick();
	}
}

void
anim_workspace(struct workspace *from, struct workspace *to)
{
	if (!A.ready) {
		return;
	}
	anim_finish_all();
	if (!A.effect || wl_list_length(&server.outputs) != 1) {
		return;
	}
	struct output *o = output_nearest_to_cursor();
	if (!output_is_usable(o)) {
		return;
	}
	/* which way: by order in the list */
	int dir = -1;
	struct workspace *w;
	wl_list_for_each(w, &server.workspaces.all, link) {
		if (w == from) {
			dir = 1;
			break;
		}
		if (w == to) {
			break;
		}
	}
	int width, height;
	wlr_output_effective_resolution(o->wlr_output, &width, &height);
	A.slide.from = from;
	A.slide.to = to;
	A.slide.dir = dir;
	A.slide.width = width + 40;
	A.slide.start = now_ms();
	wlr_scene_node_set_enabled(&from->tree->node, true);
	wlr_scene_node_set_position(&to->tree->node, dir * A.slide.width, 0);
	kick();
}

/* a small picture of a window (also a minimised one) for the taskbar, as a PPM file */
bool
anim_save_picture(struct view *view, const char *path, int width, int height)
{
	if (!A.ready || !view->content_tree || wlr_box_empty(&view->current)) {
		return false;
	}
	struct wlr_box pic;
	double scale = MIN(1, MIN((double)width / view->current.width,
		(double)height / view->current.height));
	struct wlr_buffer *buffer = photograph(view, &pic, &scale);
	if (!buffer) {
		return false;
	}
	/* the content only: no shadow, no title bar */
	int x0 = MAX(px(-pic.x, scale), 0), y0 = MAX(px(-pic.y, scale), 0);
	int w = MIN(px(view->current.width, scale), buffer->width - x0);
	int h = MIN(px(view->current.height, scale), buffer->height - y0);
	bool ok = false;
	struct wlr_texture *tex = wlr_texture_from_buffer(server.renderer, buffer);
	uint8_t *data = w > 0 && h > 0 ? malloc((size_t)w * h * 4) : NULL;
	if (tex && data && wlr_texture_read_pixels(tex, &(struct wlr_texture_read_pixels_options){
			.data = data, .format = DRM_FORMAT_ARGB8888, .stride = w * 4,
			.src_box = { x0, y0, w, h } })) {
		char tmp[4200];
		snprintf(tmp, sizeof(tmp), "%s.new", path);
		FILE *f = fopen(tmp, "wb");
		if (f) {
			fprintf(f, "P6\n%d %d\n255\n", w, h);
			for (int i = 0; i < w * h; i++) {
				/* packed in place, so read all three first */
				uint8_t b = data[i * 4], g = data[i * 4 + 1], red = data[i * 4 + 2];
				data[i * 3] = red;
				data[i * 3 + 1] = g;
				data[i * 3 + 2] = b;
			}
			ok = fwrite(data, 3, (size_t)w * h, f) == (size_t)w * h;
			ok = !fclose(f) && ok && !rename(tmp, path);
		}
	}
	free(data);
	if (tex) {
		wlr_texture_destroy(tex);
	}
	wlr_buffer_drop(buffer);
	return ok;
}

void
anim_set_rectangle(struct view *view,
		struct wlr_foreign_toplevel_handle_v1_set_rectangle_event *ev)
{
	/* the panel tells us where this window's button is */
	struct wlr_layer_surface_v1 *layer =
		wlr_layer_surface_v1_try_from_wlr_surface(ev->surface);
	int x = 0, y = 0;
	if (!layer || !ev->surface->data || ev->width <= 0 || ev->height <= 0) {
		view->anim.icon = (struct wlr_box){ 0 };
		return;
	}
	struct wlr_scene_tree *tree = ev->surface->data;
	wlr_scene_node_coords(&tree->node, &x, &y);
	view->anim.icon = (struct wlr_box){
		x + ev->x, y + ev->y, ev->width, ev->height };
}

void
anim_reload(void)
{
	char path[4096], key[32], val[64];
	const char *dir = rc.config_dir, *home = getenv("HOME");
	if (dir) {
		snprintf(path, sizeof(path), "%s/effects", dir);
	} else {
		snprintf(path, sizeof(path), "%s/.config/labwc/effects", home ? home : "");
	}
	anim_finish_all();
	A.effect = anim_effects[0];
	A.speed = 100;
	A.wild = false;
	A.trail = A.sparks = true;
	FILE *f = fopen(path, "r");
	if (f) {
		while (fscanf(f, "%31s %63s", key, val) == 2) {
			if (!strcmp(key, "effect")) {
				A.effect = NULL;
				A.wild = !strcmp(val, "wild");
				for (int i = 0; anim_effects[i]; i++) {
					if (!strcmp(val, anim_effects[i]->name)) {
						A.effect = anim_effects[i];
					}
				}
			} else if (!strcmp(key, "speed")) {
				int v = atoi(val);
				A.speed = v < 25 ? 25 : v > 400 ? 400 : v;
			} else if (!strcmp(key, "sparks")) {
				A.sparks = atoi(val);
			} else if (!strcmp(key, "trail")) {
				A.trail = atoi(val);
			}
		}
		fclose(f);
	}
	for (int i = 0; i < MAX_EFFECTS; i++) {
		anim_now = &arts[i];
		drop_art();
	}
	A.next = NULL;
	roll();
	use(A.effect);
}

/*
 * Everything on the screen waits for this one thread, so it goes before the programs when the processor is crowded;
 * it needs little time, but needs it at once. The permission for that (cap_sys_nice, given by the installer) is
 * handed back straight away, and nothing that is started from here inherits either. Without it all works as before.
 */
static void
go_first(void)
{
	struct sched_param param = { .sched_priority = sched_get_priority_min(SCHED_RR) };
	const char *say = getenv("MOSSLIGHT_PRIORITY");
	bool ok = !(say && !strcmp(say, "normal"))
		&& !sched_setscheduler(0, SCHED_RR | SCHED_RESET_ON_FORK, &param);
	wlr_log(WLR_INFO, "painting %s other programs", ok ? "goes before" : "has the same priority as");

	struct __user_cap_header_struct who = { .version = _LINUX_CAPABILITY_VERSION_3 };
	struct __user_cap_data_struct none[2] = { 0 };
	syscall(SYS_capset, &who, none);
	/* a program with a permission is closed to its own user, such as for reading its state in /proc */
	prctl(PR_SET_DUMPABLE, 1);
}

void
anim_init(void)
{
	go_first();
	wl_list_init(&A.all);
	A.tree = lab_wlr_scene_tree_create(&server.scene->tree);
	wlr_scene_node_place_above(&A.tree->node, &server.workspace_tree->node);
	A.watchdog = wl_event_loop_add_timer(server.wl_event_loop, watchdog, NULL);
	A.tidy = wl_event_loop_add_timer(server.wl_event_loop, tidy, NULL);
	A.ready = A.watchdog != NULL && A.tidy != NULL;
	ctl_init();
	anim_reload();
}

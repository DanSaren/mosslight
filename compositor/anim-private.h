/* SPDX-License-Identifier: GPL-2.0-only */
/* Mosslight: what window effects are made of. To add an effect, see anim-effects.c */
#ifndef LABWC_ANIM_PRIVATE_H
#define LABWC_ANIM_PRIVATE_H
#include <cairo.h>
#include <stdbool.h>
#include <stdint.h>
#include <wayland-server-core.h>
#include <wlr/types/wlr_scene.h>
#include <wlr/util/box.h>

enum anim_kind { OPEN, CLOSE, MINIMIZE, RESTORE, GEOMETRY };

/*
 * An effect is a small play in acts, so that the spell and the window never get in each
 * other's way:
 *     opening:  CAST (the spell alone, no window)  then  REVEAL (the window arrives)
 *     closing:  LEAVE (the window goes)            then  AFTER  (the spell alone again)
 * Between acts all pieces are cleared away; sparks live on.
 */
enum anim_act { CAST, REVEAL, LEAVE, AFTER, ACTS };

#define MAX_PIECES 160 /* strips or shards an effect may cut a window into */
#define MAX_SPARKS 40
#define MAX_ART 128
#define MAX_MOTES 4

struct spark {
	struct wlr_scene_buffer *node;
	float x, y, dx, dy, size;
	float born, life; /* ms, from the start of the animation */
	bool inward;      /* flies to (dx, dy) instead of by that much */
};

struct anim {
	struct wl_list link;
	enum anim_kind kind;
	enum anim_act act;
	const struct anim_effect *effect;
	struct view *view; /* NULL once the window is gone */
	int64_t start, act_start;
	int duration;            /* of this act, in ms */
	float ms;                /* since the start */
	struct wlr_box from, to; /* window content, without borders */
	struct wlr_box pic;      /* picture relative to the content; includes the shadow */
	struct wlr_box body;     /* on screen: the window with its title bar, without shadow */
	struct wlr_scene_tree *tree, *back, *front; /* front: sparks, back: aura */
	struct wlr_buffer *buffer; /* the picture of the window */
	double scale;              /* picture pixels per layout pixel */
	cairo_surface_t *still;    /* the window once more, to cut up; see anim_still() */
	struct wlr_scene_buffer *ghost;
	struct wlr_scene_buffer *piece[MAX_PIECES], *edge[MAX_PIECES];
	float rough[MAX_PIECES];
	struct wlr_scene_buffer *extra[4], *shadow[4], *aura[8];
	struct { /* how the window looked before it changed size */
		struct wlr_buffer *buffer;
		struct wlr_box pic;
		struct wlr_scene_buffer *ghost;
	} old;
	struct spark spark[MAX_SPARKS];
	int nsparks, frames;
};

/* One entry per look. Times are in ms at normal speed; an act of 0 ms is left out. */
struct anim_effect {
	const char *name;
	int ms[ACTS];
	uint32_t color, shade; /* glow, and what it cools down to; 0: no sparks or aura */
	float drift;           /* where loose sparks go: up (-1) to down (1) */
	void (*make_art)(void); /* fill anim_art.pic[] */
	void (*begin[ACTS])(struct anim *a);          /* optional, once per act */
	void (*draw[ACTS])(struct anim *a, float t);  /* every frame, t from 0 to 1 */
};

extern const struct anim_effect *const anim_effects[]; /* ends with NULL */
/* those in anim-spells.c and anim-schools.c */
extern const struct anim_effect effect_storm, effect_portal, effect_leaves, effect_stars,
	effect_tide, effect_grove, effect_void, effect_radiance, effect_clockwork;

/* the pictures of one effect, drawn when it is first needed */
struct anim_pictures {
	bool made;
	float color[3], shade[3];
	bool sparks;
	struct lab_data_buffer *glow, *hot, *beam, *aura;
	struct lab_data_buffer *mote[MAX_MOTES]; /* optional: what its sparks look like */
	struct lab_data_buffer *pic[MAX_ART]; /* the effect's own */
};
/* always those of the effect that is being drawn */
extern struct anim_pictures *anim_now;
#define anim_art (*anim_now)

/* helpers */
/* a new picture to draw on, with the origin in its middle if asked; NULL if out of memory */
cairo_t *anim_canvas(struct lab_data_buffer **slot, int w, int h, bool centred);
void anim_finish(cairo_t *c);
struct wlr_scene_buffer *anim_piece(struct anim *a, struct wlr_buffer *buffer);
struct wlr_scene_buffer *anim_art_piece(struct anim *a, struct lab_data_buffer *art);
/* position, size and opacity in one go; hides what cannot be seen */
void anim_place(struct wlr_scene_buffer *b, float x, float y, float w, float h, float opacity);
/* show the part (x, y, w, h) of the window (in body coordinates) where it belongs */
void anim_part(struct anim *a, struct wlr_scene_buffer *b, float x, float y, float w, float h);
/* the window's own shadow, on its own */
void anim_shadow(struct anim *a, float opacity);
/* the window (its body) as a cairo picture, for cutting pieces of any shape; may be NULL */
cairo_surface_t *anim_still(struct anim *a);
/* the whole picture, scaled around the middle of the window */
void anim_zoom(struct anim *a, float zoom, float dy, float opacity);
struct spark *anim_spark(struct anim *a, float x, float y, float dx, float dy,
	float born, float life, float size);

static inline float clamp01(float x) { return x < 0 ? 0 : x > 1 ? 1 : x; }
static inline float lerp(float a, float b, float t) { return a + (b - a) * t; }
static inline float out_cubic(float t) { t = 1 - t; return 1 - t * t * t; }
static inline float in_out(float t) { return t * t * (3 - 2 * t); }
/* t as it passes from a to b, as 0 to 1 */
static inline float span(float t, float a, float b) { return clamp01((t - a) / (b - a)); }
float out_back(float t);
float rnd(void);
#endif

/* SPDX-License-Identifier: GPL-2.0-only */
/* Mosslight: window animations. See src/anim.c */
#ifndef LABWC_ANIM_H
#define LABWC_ANIM_H
#include <stdbool.h>
#include <wlr/util/box.h>

struct view;
struct workspace;
struct output;
struct wlr_foreign_toplevel_handle_v1_set_rectangle_event;

void anim_init(void);
void ctl_init(void); /* ctl.c */
void anim_reload(void);
/* advance everything; called right before an output is painted */
void anim_tick(void);
bool anim_active(void);
/* an output commit failed: paint again shortly instead of dropping the frame */
bool anim_may_paint(struct output *output);
void anim_painted(struct output *output);
void anim_retry_frame(struct output *output);
/* now and then, tell the log how many updates the screen refused */
void anim_report_frames(struct output *output);

void anim_view_mapped(struct view *view);
void anim_view_unmapped(struct view *view);
void anim_view_moved(struct view *view);
void anim_view_minimize_begin(struct view *view, bool minimized);
void anim_view_minimize_end(struct view *view, bool minimized);
/* the next size change of this view is a state change worth animating */
void anim_view_geometry_begin(struct view *view);
void anim_view_settle(struct view *view);
void anim_view_destroyed(struct view *view);
void anim_finish_all(void);
/* a window is picked up or let go, to be moved or resized by hand */
void anim_grab(struct view *view, bool held);
/* a window was called to the front from elsewhere: a short glow says "here" */
void anim_notice(struct view *view);
bool anim_save_picture(struct view *view, const char *path, int width, int height);
void anim_workspace(struct workspace *from, struct workspace *to);
void anim_set_rectangle(struct view *view,
	struct wlr_foreign_toplevel_handle_v1_set_rectangle_event *ev);
#endif

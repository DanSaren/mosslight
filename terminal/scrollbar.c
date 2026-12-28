/*
 * Mosslight: a scroll bar for foot.
 *
 * It replaces the little percentage label, using its surface and its colours: in foot.ini,
 * [colors-dark] scrollback-indicator=THUMB TRACK, and [scrollback] indicator-position=none
 * switches it off. It sits in the window's right margin, so it never covers any text; leave at
 * least 12 pixels there (pad=14x12). Full-screen programs have no history, so no bar either.
 */
#include "scrollbar.h"

#include <math.h>
#include <pixman.h>
#include <string.h>

#include "commands.h"
#include "grid.h"
#include "render.h"
#include "shm.h"
#include "terminal.h"
#include "util.h"
#include "wayland.h"

struct place {
    int x, y, width, height; /* the track */
    int thumb, at;           /* length, and offset from the top */
    int top, max;            /* rows above the view, and the most there can be */
};

static bool
measure(const struct terminal *term, struct place *p)
{
    if (term->grid != &term->normal ||
        term->conf->scrollback.indicator.position == SCROLLBACK_INDICATOR_POSITION_NONE)
        return false;

    const struct grid *grid = term->grid;
    const int start = grid_sb_start_ignore_uninitialized(grid, term->rows);
    p->top = grid_row_abs_to_sb_precalc_sb_start(grid, start, grid->view);
    p->max = grid_row_abs_to_sb_precalc_sb_start(grid, start, grid->offset);

    const float s = term->scale;
    p->width = roundf(10 * s);
    p->x = term->width - p->width - (int)roundf(2 * s);
    p->y = roundf(4 * s);
    p->height = term->height - 2 * p->y;
    if (p->height < 40 * s || p->x < 0)
        return false;

    const double all = p->max + term->rows;
    p->thumb = max((int)(p->height * (term->rows / all)), (int)roundf(30 * s));
    p->thumb = min(p->thumb, p->height);
    p->at = p->max > 0
        ? (int)round((double)(p->height - p->thumb) * p->top / p->max) : 0;
    return true;
}

static pixman_color_t
tone(uint32_t rgb, double light, double alpha)
{
    double c[3];
    for (int i = 0; i < 3; i++) {
        double v = ((rgb >> (16 - 8 * i)) & 0xff) / 255.;
        v = light > 1 ? v + (1 - v) * (light - 1) : v * light;
        c[i] = v * alpha;
    }
    return (pixman_color_t){c[0] * 0xffff, c[1] * 0xffff, c[2] * 0xffff, alpha * 0xffff};
}

/* a rounded bar, lit from the left like the rest of the desktop */
static void
bar(pixman_image_t *pix, int y, int width, int height, uint32_t rgb, double light, double alpha)
{
    for (int x = 0; x < width; x++) {
        const double u = (x + .5) / width, d = fabs(u - .5) * 2;
        const int inset = (int)((1 - sqrt(max(1 - d * d, 0.))) * width / 2);
        if (height <= 2 * inset)
            continue;
        const pixman_color_t c = tone(rgb, light * (1.28 - .62 * u), alpha);
        pixman_image_fill_rectangles(
            PIXMAN_OP_SRC, pix, &c, 1,
            &(pixman_rectangle16_t){x, y + inset, 1, height - 2 * inset});
    }
}

void
scrollbar_draw(struct terminal *term)
{
    struct wl_window *win = term->window;
    struct wayl_sub_surface *sub = &win->scrollback_indicator;
    struct place p = {0};

    if (!measure(term, &p)) {
        if (sub->surface.surf != NULL)
            wayl_win_subsurface_destroy(sub);
        return;
    }

    uint32_t thumb = term->colors.table[3], track = term->colors.table[8];
    if (term->conf->colors_dark.use_custom.scrollback_indicator) {
        thumb = term->conf->colors_dark.scrollback_indicator.fg;
        track = term->conf->colors_dark.scrollback_indicator.bg;
    }
    const int glow = term->bar.dragging ? 3 : term->bar.hover ? 2 : p.top < p.max ? 1 : 0;

    const int now[] = {p.x, p.y, p.width, p.height, p.thumb, p.at, p.max > 0, glow,
                       (int)thumb, (int)track, (int)(term->scale * 100)};
    _Static_assert(sizeof(now) == sizeof(term->bar.drawn), "see terminal.h");
    if (sub->surface.surf != NULL && memcmp(now, term->bar.drawn, sizeof(now)) == 0)
        return;

    if (sub->surface.surf == NULL && !wayl_win_subsurface_new(win, sub, false))
        return;

    const float scale = term->scale;
    const int width = roundf(scale * ceilf(p.width / scale));
    const int height = roundf(scale * ceilf(p.height / scale));
    struct buffer *buf = shm_get_buffer(
        term->render.chains.scrollback_indicator, width, height);
    if (buf == NULL)
        return;

    const pixman_color_t clear = {0};
    pixman_image_fill_rectangles(
        PIXMAN_OP_SRC, buf->pix[0], &clear, 1, &(pixman_rectangle16_t){0, 0, width, height});
    bar(buf->pix[0], 0, width, height, track, 1, glow >= 2 ? .75 : .45);
    if (p.max > 0)
        bar(buf->pix[0], p.at, width, p.thumb, thumb,
            glow == 3 ? 1.25 : glow == 2 ? 1.1 : glow == 1 ? 1 : .8, 1);

    wl_subsurface_set_position(sub->sub, roundf(p.x / scale), roundf(p.y / scale));
    wayl_surface_scale(win, &sub->surface, buf, scale);
    wl_surface_attach(sub->surface.surf, buf->wl_buf, 0, 0);
    wl_surface_damage_buffer(sub->surface.surf, 0, 0, buf->width, buf->height);
    wl_surface_set_opaque_region(sub->surface.surf, NULL);
    wl_surface_commit(sub->surface.surf);
    memcpy(term->bar.drawn, now, sizeof(now));
}

static bool
over(const struct terminal *term, const struct place *p, int x)
{
    /* a little easier to hit than it looks, all the way to the window's edge */
    return p->max > 0 && x >= p->x - (int)roundf(2 * term->scale);
}

static void
scroll_to(struct terminal *term, const struct place *p, int y)
{
    const int room = p->height - p->thumb;
    if (room <= 0)
        return;
    const double at = min(max((double)(y - p->y - term->bar.grab) / room, 0.), 1.);
    const int rows = (int)round(at * p->max) - p->top;
    if (rows < 0)
        cmd_scrollback_up(term, -rows);
    else if (rows > 0)
        cmd_scrollback_down(term, rows);
}

bool
scrollbar_press(struct terminal *term, int x, int y)
{
    struct place p;
    if (!measure(term, &p) || !over(term, &p, x))
        return false;

    /* on the thumb: hold it there; beside it: bring its middle to the pointer */
    const int in = y - p.y - p.at;
    term->bar.dragging = true;
    term->bar.grab = in >= 0 && in < p.thumb ? in : p.thumb / 2;
    scroll_to(term, &p, y);
    render_refresh(term);
    return true;
}

bool
scrollbar_motion(struct terminal *term, int x, int y)
{
    struct place p;
    const bool there = measure(term, &p);

    if (term->bar.dragging) {
        if (there)
            scroll_to(term, &p, y);
        return true;
    }
    const bool hover = there && over(term, &p, x);
    if (hover != term->bar.hover) {
        term->bar.hover = hover;
        render_refresh(term);
        term_xcursor_update(term);
    }
    return false;
}

bool
scrollbar_release(struct terminal *term)
{
    if (!term->bar.dragging)
        return false;
    term->bar.dragging = false;
    render_refresh(term);
    return true;
}

void
scrollbar_leave(struct terminal *term)
{
    if (term->bar.hover) {
        term->bar.hover = false;
        render_refresh(term);
    }
}

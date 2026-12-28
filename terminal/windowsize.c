/* Mosslight: a new terminal opens as large as the last one was. bin/mosslight-term reads what is written here. */
#include "windowsize.h"
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include "terminal.h"
#include "wayland.h"

void windowsize_remember(const struct terminal *term)
{
    static int width, height;
    const struct wl_window *win = term->window;
    const char *path = getenv("MOSSLIGHT_TERM_SIZE");
    if (path == NULL || win->is_resizing || win->is_maximized || win->is_fullscreen || win->is_tiled)
        return;
    const int w = roundf(term->width / term->scale), h = roundf(term->height / term->scale);
    if (w < 1 || h < 1 || (w == width && h == height))
        return;
    const bool opening = width == 0;      /* the size it was given, not one that somebody chose */
    width = w; height = h;
    FILE *f = opening ? NULL : fopen(path, "we");
    if (f != NULL) {
        fprintf(f, "%dx%d\n", w, h);
        fclose(f);
    }
}

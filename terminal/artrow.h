/*
 * Mosslight: rows that hold a drawing. What is written while auto-wrap is off (CSI ? 7 l) is never wrapped onto a next
 * line when the window changes size: it is cut off at the edge, and the part that was cut off comes back when there
 * is room again. Used by grid.c.
 */
#pragma once
#include <stdlib.h>
#include <string.h>
#include "terminal.h"
#include "xmalloc.h"

/* a row as it was before it was cut off at "shown" */
struct whole_row { int cols, shown; struct cell cells[]; };

static inline void whole_forget(struct row *row) { free(row->whole); row->whole = NULL; }

static inline struct whole_row *whole_copy(const struct whole_row *w)
{
    return w == NULL ? NULL : xmemdup(w, sizeof(*w) + w->cols * sizeof(w->cells[0]));
}

/* what to draw this row from: the whole of it, unless something else was written there since */
static inline const struct cell *whole_cells(const struct row *row, int cols, int *n)
{
    const struct whole_row *w = row->whole;
    *n = cols;
    if (w == NULL || w->shown > cols)
        return row->cells;
    for (int c = 0; c < cols; c++) {
        const struct cell *a = &row->cells[c], *b = &w->cells[c];
        if (c >= w->shown ? a->wc != 0 && a->wc != CELL_SPACER
                          : a->wc != b->wc || a->attrs.fg != b->attrs.fg || a->attrs.bg != b->attrs.bg)
            return row->cells;
    }
    *n = w->cols;
    return w->cells;
}

/* how many of these cells fit, without cutting a wide letter in two */
static inline int whole_fits(const struct cell *cells, int count, int cols)
{
    if (count <= cols)
        return count;
    while (cols > 1 && cells[cols].wc >= CELL_SPACER)
        cols--;
    return cols;
}

/* "to" now shows the first cells of a drawing that is "cols" wide */
static inline void whole_keep(struct row *to, const struct cell *cells, int cols, int shown)
{
    to->nowrap = true;
    whole_forget(to);
    if (shown >= cols)
        return;
    to->whole = xmalloc(sizeof(*to->whole) + cols * sizeof(cells[0]));
    to->whole->cols = cols; to->whole->shown = shown;
    memcpy(to->whole->cells, cells, cols * sizeof(cells[0]));
}

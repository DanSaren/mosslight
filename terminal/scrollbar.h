#pragma once
/* Mosslight: a scroll bar for foot, in the right-hand margin. See scrollbar.c */
#include <stdbool.h>
struct terminal;

void scrollbar_draw(struct terminal *term);
/* pointer events in window pixels; true if the bar took them */
bool scrollbar_press(struct terminal *term, int x, int y);
bool scrollbar_motion(struct terminal *term, int x, int y);
bool scrollbar_release(struct terminal *term);
void scrollbar_leave(struct terminal *term);

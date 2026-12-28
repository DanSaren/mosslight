#pragma once
struct terminal;
/* writes the size of a window that floats freely to the file $MOSSLIGHT_TERM_SIZE, for the next one to open with */
void windowsize_remember(const struct terminal *term);

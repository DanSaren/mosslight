/* Two doors to the desktop. */
#include "realm.h"
#include <limits.h>
static int door(const char *call, const char *path) {
	char p[PATH_MAX], a[200]; if (!realpath(path, p)) { char dir[PATH_MAX]; snprintf(dir, sizeof dir, "%s", path); char *s = strrchr(dir, '/'); const char *name = s ? s + 1 : path; if (s) *s = 0; char d[PATH_MAX]; if (!realpath(s ? *dir ? dir : "/" : ".", d)) { fprintf(stderr, "There is no folder %s.\n", dir); return 1; } snprintf(p, sizeof p, "%.4000s/%.80s", d, name); }
	if (!ask(a, sizeof a, call, p, NULL)) { fprintf(stderr, "The desktop does not answer.\n"); return 1; }
	return 0;
}
SPELL(scribe, 410, "scribe FILE", "Write in it, in the Scribe") { if (argc < 2) { fprintf(stderr, "Which file? For example: scribe notes.txt\n"); return 1; } return door("edit", argv[1]); }
SPELL(files, 400, "files [FOLDER]", "Open this folder in a window") { return door("files", argc > 1 ? argv[1] : "."); }

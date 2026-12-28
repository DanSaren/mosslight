/* The shell did not know a command: what might have been meant? */
#include "realm.h"
#include <unistd.h>
#include <dirent.h>

static int apart(const char *a, const char *b) {   /* how many slips of the finger; swapped letters are one */
	int n = strlen(a), m = strlen(b); if (n > 30 || m > 30 || abs(n - m) > 2) return 9;
	int d[32][32]; for (int i = 0; i <= n; i++) d[i][0] = i; for (int j = 0; j <= m; j++) d[0][j] = j;
	for (int i = 1; i <= n; i++) for (int j = 1; j <= m; j++) { int c = a[i - 1] != b[j - 1]; d[i][j] = MIN(MIN(d[i - 1][j] + 1, d[i][j - 1] + 1), d[i - 1][j - 1] + c); if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1]) d[i][j] = MIN(d[i][j], d[i - 2][j - 2] + 1); }
	return d[n][m];
}
static struct { char name[64]; int far; } best[4]; static int n;
static void weigh(const char *want, const char *have) {
	int f = apart(want, have) * 4; if (f > (strlen(want) < 4 ? 4 : 8) || !f) return;
	if (want[0] != have[0]) f += 2;
	if (strlen(want) != strlen(have)) f++;
	for (int i = 0; i < n; i++) if (!strcmp(best[i].name, have)) return;
	int i = n < LEN(best) ? n++ : LEN(best) - 1; if (i == LEN(best) - 1 && best[i].far && best[i].far <= f) return;
	while (i && best[i - 1].far > f) { best[i] = best[i - 1]; i--; }
	clean(best[i].name, sizeof best[i].name, have); best[i].far = f;
}
SPELL(guess, 0, "", "") {
	if (argc < 2) return 127;
	char s[200]; clean(s, sizeof s, argv[1]);
	for (struct spell *q = spells; q; q = q->next) if (q->order) weigh(argv[1], q->name);
	char *path = strdup(getenv("PATH") ? getenv("PATH") : ""); for (char *p = strtok(path, ":"); p; p = strtok(NULL, ":")) { DIR *d = opendir(p); if (!d) continue; for (struct dirent *e; (e = readdir(d));) if (e->d_name[0] != '.') weigh(argv[1], e->d_name); closedir(d); }
	tty = isatty(2); colour = colour && tty; dup2(2, 1); canvas(cols - 1, 1);
	int k = 1 + text(1, 0, th.danger, "✗ "); k += text(k, 0, th.text, "Nobody here knows \"%s\".", s);
	if (n) { k += text(k, 0, th.dim, " Did you mean "); for (int i = 0; i < n && i < 3 && (!i || best[i].far <= best[0].far + 2); i++) { if (i) k += text(k, 0, th.dim, " or "); k += bold(k, 0, th.accent2, "%s", best[i].name); } text(k, 0, th.dim, "?"); }
	else text(k, 0, th.dim, " Perhaps the library does: pacman -Ss %s", s);
	print_canvas(); return 127;
}

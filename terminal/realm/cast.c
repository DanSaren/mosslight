/*
 * cast COMMAND: runs it behind a casting bar. It remembers how long a command took, so from the second time on the
 * bar knows how far it is. What the command says is kept, and shown when it fails.
 */
#define _GNU_SOURCE
#include "realm.h"
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <poll.h>
#include <signal.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

static void log_name(char *o, size_t n) { const char *r = getenv("XDG_RUNTIME_DIR"); snprintf(o, n, "%s/mosslight-cast.log", r && *r ? r : home_dir); }
/* ~/.cache/mosslight/casts: a number for the command, and its seconds */
static double before(uint32_t id, double took) {
	char f[PATH_MAX + 40], g[PATH_MAX + 48]; snprintf(f, sizeof f, "%s/.cache/mosslight/casts", home_dir); snprintf(g, sizeof g, "%s.%d", f, getpid());
	double was = 0; FILE *in = fopen(f, "r"), *out = took > 0 ? fopen(g, "w") : NULL; if (out) fprintf(out, "%08x %.2f\n", id, took);
	unsigned k; double s; for (int i = 0; in && i < 400 && fscanf(in, "%x %lf", &k, &s) == 2; i++) { if (k == id) was = s; else if (out) fprintf(out, "%08x %.2f\n", k, s); }
	if (in) fclose(in);
	if (out) { fclose(out); rename(g, f); }
	return was;
}
static const char *span(double s) { static char o[2][24]; static int i; char *q = o[i ^= 1]; if (s < 60) snprintf(q, 24, "%.1f s", s); else if (s < 3600) snprintf(q, 24, "%d min %02d s", (int)s / 60, (int)s % 60); else snprintf(q, 24, "%d h %02d min", (int)s / 3600, (int)s % 3600 / 60); return q; }

SPELL(cast, 150, "cast COMMAND", "Run something long behind a casting bar. cast --last shows what it said") {
	char log[PATH_MAX]; log_name(log, sizeof log);
	if (argc < 2) { fprintf(stderr, "Cast what? For example: cast make\n"); return 1; }
	if (argc == 2 && !strcmp(argv[1], "--last")) { FILE *f = fopen(log, "r"); if (!f) { fprintf(stderr, "Nothing was cast yet.\n"); return 1; } char b[8192]; size_t n; while ((n = fread(b, 1, sizeof b, f))) fwrite(b, 1, n, stdout); fclose(f); return 0; }
	char *whole[] = { "bash", "-c", argv[1], NULL }, **run = argc == 2 && strpbrk(argv[1], " |&;<>$") ? whole : argv + 1;
	if (!tty || !isatty(0)) { execvp(run[0], run); fprintf(stderr, "%s: %s\n", run[0], strerror(errno)); return 127; }
	if (!strcmp(run[0], "sudo")) { fflush(stdout); pid_t p = fork(); if (!p) { execlp("sudo", "sudo", "-v", (char *)NULL); _exit(127); } int st; waitpid(p, &st, 0); if (!WIFEXITED(st) || WEXITSTATUS(st)) return 1; }   /* it asks for the password before we draw */
	char line[600] = "", all[700]; size_t at = 0; for (int i = 1; i < argc && at < sizeof line - 1; i++) at += snprintf(line + at, sizeof line - at, "%s%s", at ? " " : "", argv[i]);
	clean(all, sizeof all, line); uint32_t id = 2166136261u; char cwd[PATH_MAX]; if (!getcwd(cwd, sizeof cwd)) *cwd = 0; for (const char *c = cwd; *c; c++) id = (id ^ (unsigned char)*c) * 16777619u; for (const char *c = line; *c; c++) id = (id ^ (unsigned char)*c) * 16777619u;
	double guess = before(id, 0);
	/* the school of magic of this desktop, or any */
	char f[PATH_MAX + 40]; snprintf(f, sizeof f, "%s/shell/core/schools.json", root_dir); Json *l = json_read(f), *s = NULL; const char *want = json_str(settings(), "windowMagic", ""); int n = json_len(l), k = 0;
	for (Json *q = l->kid; q; q = q->next) if (!strcmp(json_str(q, "id", ""), want)) s = q;
	if (!s && n) { k = rnd(n); for (s = l->kid; k--;) s = s->next; }
	rgb c = ink(json_str(s, "color", "S"), th.spell); char verb[40]; clean(verb, sizeof verb, json_str(s, "verb", "Casting"));

	int p[2]; if (pipe2(p, O_CLOEXEC)) return 1;
	int keep = open(log, O_CREAT | O_WRONLY | O_TRUNC | O_CLOEXEC | O_NOFOLLOW, 0600); double t0 = now(); pid_t kid = fork();
	if (!kid) { int z = open("/dev/null", O_RDONLY); dup2(z, 0); dup2(p[1], 1); dup2(p[1], 2); execvp(run[0], run); fprintf(stderr, "%s: %s\n", run[0], strerror(errno)); _exit(127); }
	close(p[1]); fcntl(p[0], F_SETFL, O_NONBLOCK); int w = MIN(cols - 1, 84), bar = MIN(46, w - 32); canvas(w, 3); stage_here(); signal(SIGINT, SIG_IGN); signal(SIGQUIT, SIG_IGN);
	char last[400] = "", part[400]; size_t pn = 0; int st = 0; bool over = false; double t = 0, end = 0; float spot = 0; long lines = 0;
	for (;;) {
		struct pollfd q = { p[0], POLLIN, 0 }; if (q.fd < 0 || poll(&q, 1, motion() ? 45 : 300) != 0) { if (q.fd < 0) usleep(45000); }
		char b[16384]; ssize_t r; int turns = 0;
		while (p[0] >= 0 && turns++ < 64 && (r = read(p[0], b, sizeof b)) != -1) {
			if (!r) { close(p[0]); p[0] = -1; break; }
			if (keep >= 0 && write(keep, b, r) < 0) { close(keep); keep = -1; }
			for (ssize_t i = 0; i < r; i++) { if (b[i] == '\n' || b[i] == '\r') { part[pn] = 0; lines += b[i] == '\n'; if (pn) { char *e = part; while ((e = strchr(e, 27))) { size_t m = 1; if (e[1] == '[') { m = 2; while (e[m] && (e[m] < 0x40 || e[m] > 0x7e)) m++; if (e[m]) m++; } memmove(e, e + m, strlen(e + m) + 1); } clean(last, sizeof last, part); } pn = 0; } else if (pn < sizeof part - 1) part[pn++] = b[i]; }
		}
		if (!over && waitpid(kid, &st, WNOHANG) == kid) { over = true; end = now(); }
		t = (over ? end : now()) - t0; double since = over ? now() - end : 0; bool good = over && WIFEXITED(st) && !WEXITSTATUS(st);
		static double drawn; if (!over && now() - drawn < .04 && motion()) continue;
		drawn = now(); wipe(); float v = guess > .3 ? MIN(.98f, t / guess) : 0; if (over) v = good ? 1 : MAX(v, .3f); rgb use = over && !good ? th.danger : c;
		int x = 1 + bold(1, 0, use, "%s", over ? good ? "Cast" : "Fizzled" : verb); text(x + 1, 0, th.text, "%s", all);
		put(1, 1, '[', th.edge); put(bar + 2, 1, ']', th.edge);
		for (int i = 0; i < bar; i++) {
			float g; if (guess > .3 || over) g = i < v * bar ? .7f + .3f * sinf(i * .5f - t * 6) * !over : .13f; else { spot = fabsf(fmodf(t * .55f, 2) - 1) * (bar - 1); g = MAX(.13f, 1 - fabsf(i - spot) / 7); }
			rgb e = mix(th.bg, use, g); if (over && good) e = mix(e, 0xffffff, MAX(0, 1 - since * 4)); put(2 + i, 1, 0x2586, e);
		}
		int tip = 2 + (guess > .3 ? (int)(v * bar) : (int)spot); if (!over) put(MIN(bar + 1, tip), 1, "*+x+"[(int)(t * 9) & 3], mix(c, 0xffffff, .6f));
		char left[60] = ""; if (!over && guess > .3) snprintf(left, sizeof left, t > guess * 1.1 ? "  a little longer than last time" : "  %s to go", span(guess - MIN(t, guess))); text(bar + 4, 1, th.dim, "%s%s", span(t), left);
		if (!over || !good) text(3, 2, mix(th.bg, th.dim, .7f), "%s", last); else text(1, 2, mix(th.bg, th.dim, .7f), "%ld line%s kept: cast --last", lines, lines == 1 ? "" : "s");
		show(); if (over && (since > .28 || !motion())) break;
	}
	if (keep >= 0) close(keep);
	curtain(); bool good = WIFEXITED(st) && !WEXITSTATUS(st); if (good) { before(id, t); return 0; }
	/* it fizzled: the last things it said */
	FILE *o = fopen(log, "r"); char ring[14][512]; long m = 0; while (o && fgets(ring[m % 14], sizeof ring[0], o)) m++; if (o) fclose(o);
	canvas(cols - 1, (int)MIN(m, 14) + 1); for (long i = MAX(0, m - 14), y = 0; i < m; i++, y++) { char z[600], *e = ring[i % 14]; e[strcspn(e, "\n")] = 0; while ((e = strchr(e, 27))) { size_t q = 1; if (e[1] == '[') { q = 2; while (e[q] && (e[q] < 0x40 || e[q] > 0x7e)) q++; if (e[q]) q++; } memmove(e, e + q, strlen(e + q) + 1); } clean(z, sizeof z, ring[i % 14]); put(1, y, 0x2502, th.danger); text(3, y, th.text, "%s", z); }
	int code = WIFEXITED(st) ? WEXITSTATUS(st) : 128 + WTERMSIG(st); text(1, H - 1, th.dim, "It ended with %d. Everything it said: cast --last", code); print_canvas(); return code;
}

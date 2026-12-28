#include "realm.h"
#include <ctype.h>
#include <fcntl.h>
#include <limits.h>
#include <poll.h>
#include <signal.h>
#include <stdarg.h>
#include <sys/wait.h>
#include <unistd.h>

/* ---- just enough JSON to read our own files */
static const char *p;
static void gap(void) { while (isspace((unsigned char)*p)) p++; }
static char *word(void) {
	size_t n = 0, cap = 32; char *o = malloc(cap); p++;
	while (*p && *p != '"') {
		if (n + 5 > cap) o = realloc(o, cap *= 2);
		if (*p != '\\') { o[n++] = *p++; continue; }
		p++; char c = *p; if (!c) break; p++;
		if (c == 'u') {
			unsigned v = 0; for (int i = 0; i < 4 && isxdigit((unsigned char)*p); i++, p++) v = v * 16 + (isdigit((unsigned char)*p) ? *p - '0' : (tolower(*p) - 'a' + 10));
			if (v >= 0xd800 && v < 0xe000) v = 0xfffd;
			if (v < 0x80) o[n++] = v; else if (v < 0x800) { o[n++] = 0xc0 | v >> 6; o[n++] = 0x80 | (v & 63); } else { o[n++] = 0xe0 | v >> 12; o[n++] = 0x80 | (v >> 6 & 63); o[n++] = 0x80 | (v & 63); }
		} else o[n++] = c == 'n' ? '\n' : c == 't' ? '\t' : c == 'r' || c == 'b' || c == 'f' ? ' ' : c;
	}
	if (*p) p++;
	o[n] = 0; return o;
}
static Json *value(int deep) {
	gap(); Json *j = calloc(1, sizeof *j); j->type = *p;
	if (deep > 40) { p += strlen(p); return j; }
	if (*p == '{' || *p == '[') {
		char end = *p == '{' ? '}' : ']'; Json **to = &j->kid; p++;
		for (gap(); *p && *p != end; gap()) {
			char *k = NULL; if (end == '}') { if (*p != '"') { p += strlen(p); break; } k = word(); gap(); if (*p == ':') p++; }
			*to = value(deep + 1); (*to)->key = k; to = &(*to)->next; gap(); if (*p == ',') p++; else if (*p != end) { p += strlen(p); break; }
		}
		if (*p) p++;
	} else if (*p == '"') j->str = word();
	else if (*p == '-' || isdigit((unsigned char)*p)) { char *e; j->num = strtod(p, &e); p = e; j->type = '0'; }
	else { j->num = *p == 't'; while (isalpha((unsigned char)*p)) p++; if (*p && !strchr(",]} \n\r\t", *p)) p++; }
	return j;
}
Json *json_parse(const char *s) { p = s; return value(0); }
Json *json_read(const char *path) {
	FILE *f = fopen(path, "r"); if (!f) return calloc(1, sizeof(Json));
	size_t cap = 1 << 22; char *s = malloc(cap); size_t n = fread(s, 1, cap - 1, f); fclose(f); s[n] = 0; Json *j = json_parse(s); free(s); return j;
}
Json *json_get(Json *j, const char *key) { for (Json *k = j ? j->kid : NULL; k; k = k->next) if (k->key && !strcmp(k->key, key)) return k; return NULL; }
double json_num(Json *j, const char *key, double o) { Json *k = json_get(j, key); return k && (k->type == '0' || k->type == 't' || k->type == 'f') ? k->num : o; }
const char *json_str(Json *j, const char *key, const char *o) { Json *k = json_get(j, key); return k && k->str ? k->str : o; }
int json_len(Json *j) { int n = 0; for (Json *k = j ? j->kid : NULL; k; k = k->next) n++; return n; }

/* ---- what the desktop keeps */
void data_file(char *o, size_t n, const char *name) { snprintf(o, n, "%s/.local/share/mosslight/%s", home_dir, name); }
Json *journal(void) { static Json *j; if (!j) { char f[PATH_MAX]; data_file(f, sizeof f, "journal.json"); j = json_read(f); } return j; }
Json *settings(void) { static Json *j; if (!j) { char f[PATH_MAX]; snprintf(f, sizeof f, "%.3900s/.config/mosslight/settings.json", home_dir); j = json_read(f); } return j; }
bool setting(const char *key, bool o) { return json_num(settings(), key, o) != 0; }
bool motion(void) { static int m = -1; if (m < 0) m = tty && colour && isatty(0) && setting("termMotion", true) && setting("motion", true); return m; }
/* the same reckoning as in shell/core/Journal.qml */
int hero_level(int *into, int *of) {
	double xp = json_num(journal(), "xp", 0); int l = 1 + (int)sqrt(xp / 30);
	if (into) *into = xp - 30. * (l - 1) * (l - 1);
	if (of) *of = 30 * (2 * l - 1);
	return l;
}
const char *hero_rank(int l) { static const char *R[] = { "Wanderer", "Lamplighter", "Pathfinder", "Hedge Scholar", "Gatekeeper", "Stone-reader", "Warden", "Storm-walker", "Lorekeeper", "Keeper of the Light" }; return R[MIN(9, (l - 1) / 2)]; }
const char *hero_name(void) { static char n[64]; if (!*n) { const char *s = json_str(settings(), "heroName", ""); clean(n, sizeof n, *s ? s : getenv("USER") ? getenv("USER") : "Traveller"); } return n; }
const char *companion(char *name, size_t n) {
	Json *l = json_get(settings(), "companions"); const char *id = l && l->kid && l->kid->str ? l->kid->str : "fox";
	static char is[48]; snprintf(is, sizeof is, "%s", id); if (strpbrk(is, "/.")) strcpy(is, "fox");
	const char *called = json_str(json_get(settings(), "friendNames"), id, "");
	if (!*called && !strcmp(id, "fox")) called = json_str(settings(), "pipName", "Pip");
	if (!*called) { char f[PATH_MAX]; snprintf(f, sizeof f, "%.3900s/shell/companions/%s.json", root_dir, is); called = json_str(json_read(f), "name", "Friend"); }
	clean(name, n, called); return is;
}

/* ---- the way to the desktop: bin/mosslight-ipc, which talks to the running shell */
static void go(const char *call, va_list ap) {
	char exe[PATH_MAX + 32]; snprintf(exe, sizeof exe, "%s/bin/mosslight-ipc", root_dir);
	char *a[12] = { exe, (char *)call }; int n = 2; while (n < 11 && (a[n] = va_arg(ap, char *))) n++; a[n] = NULL;
	signal(SIGINT, SIG_DFL); signal(SIGTSTP, SIG_DFL); execv(exe, a); _exit(127);
}
void tell(const char *call, ...) {
	va_list ap; va_start(ap, call); pid_t c = fork();
	if (!c) { setsid(); if (fork()) _exit(0); int z = open("/dev/null", O_RDWR); dup2(z, 0); dup2(z, 1); dup2(z, 2); go(call, ap); }
	if (c > 0) waitpid(c, NULL, 0);
	va_end(ap);
}
bool ask(char *o, size_t n, const char *call, ...) {
	int f[2]; *o = 0; if (pipe(f)) return false;
	va_list ap; va_start(ap, call); pid_t c = fork();
	if (!c) { int z = open("/dev/null", O_RDWR); dup2(z, 0); dup2(f[1], 1); dup2(z, 2); close(f[0]); close(f[1]); go(call, ap); }
	va_end(ap); close(f[1]); size_t at = 0; double end = now() + 4;
	while (at + 1 < n && now() < end) { struct pollfd q = { f[0], POLLIN, 0 }; if (poll(&q, 1, 200) <= 0) continue; ssize_t r = read(f[0], o + at, n - 1 - at); if (r <= 0) break; at += r; }
	o[at] = 0; close(f[0]); if (now() >= end) kill(c, SIGTERM);
	int st = 1; waitpid(c, &st, 0); while (at && (o[at - 1] == '\n' || o[at - 1] == '\r')) o[--at] = 0;
	return WIFEXITED(st) && !WEXITSTATUS(st);
}

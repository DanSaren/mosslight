#define _GNU_SOURCE
#include "realm.h"
#include <errno.h>
#include <fcntl.h>
#include <locale.h>
#include <poll.h>
#include <signal.h>
#include <stdarg.h>
#include <sys/ioctl.h>
#include <termios.h>
#include <time.h>
#include <unistd.h>
#include <wchar.h>

int W, H, cols = 80, rows = 24;
bool tty, colour = true, resized, unfocused;
Cell *cv;
static Cell *seen;            /* what the terminal shows now */
static struct termios before;
static enum { OFF, FULL, HERE } stage;
static int cur_y;             /* in the lines of stage_here(): where the cursor is */
static char *out; static size_t len, cap;

/* ---- the sheet */
void wipe(void) { for (int i = 0; i < W * H; i++) cv[i] = (Cell){ ' ', 0, NONE, false }; }
void canvas(int w, int h) {
	W = MAX(1, w); H = MAX(1, h); free(cv); free(seen);
	cv = malloc(W * H * sizeof *cv); seen = malloc(W * H * sizeof *seen); wipe();
	for (int i = 0; i < W * H; i++) seen[i] = (Cell){ 1, 0, NONE, false };
}
static int width(uint32_t c) { int w = wcwidth(c); return w < 0 ? 0 : w; }
void put(int x, int y, uint32_t ch, rgb fg) {
	if (x < 0 || y < 0 || x >= W || y >= H) return;
	Cell *c = &cv[y * W + x]; int w = width(ch); if (!w) return;
	if (w == 2) { if (x + 1 >= W) return; c[1].ch = 0; c[1].bg = c->bg; }
	if (!c->ch && x) c[-1].ch = ' ';            /* half of a wide letter was here */
	if (w == 1 && x + 1 < W && !c[1].ch) c[1].ch = ' ';
	c->ch = ch; c->fg = fg; c->bold = false;
}
void back(int x, int y, rgb bg) { if (x >= 0 && y >= 0 && x < W && y < H) cv[y * W + x].bg = bg; }

static const char *rune(const char *s, uint32_t *c) {   /* one letter of UTF-8; anything odd becomes U+FFFD */
	unsigned char b = *s++; int n = b < 0x80 ? 0 : b >= 0xf0 && b < 0xf8 ? 3 : b >= 0xe0 ? 2 : b >= 0xc2 ? 1 : -1;
	if (n <= 0) { *c = n ? 0xfffd : b; return s; }
	uint32_t v = b & (0x3f >> n); const char *p = s;
	while (n--) { if ((*p & 0xc0) != 0x80) { *c = 0xfffd; return s; } v = v << 6 | (*p++ & 0x3f); }
	*c = v > 0x10ffff || (v >= 0xd800 && v < 0xe000) ? 0xfffd : v; return p;
}
int wide(const char *s) { int n = 0; uint32_t c; while (*s) { s = rune(s, &c); n += width(c); } return n; }
static int write_at(int x, int y, rgb fg, bool strong, const char *s) {
	int x0 = x; uint32_t c;
	while (*s) { s = rune(s, &c); int w = width(c); if (!w) continue; put(x, y, c, fg); if (strong && x >= 0 && x < W && y >= 0 && y < H) cv[y * W + x].bold = true; x += w; }
	return x - x0;
}
#define FORMAT char s[2048]; va_list ap; va_start(ap, fmt); vsnprintf(s, sizeof s, fmt, ap); va_end(ap)
int text(int x, int y, rgb fg, const char *fmt, ...) { FORMAT; return write_at(x, y, fg, false, s); }
int bold(int x, int y, rgb fg, const char *fmt, ...) { FORMAT; return write_at(x, y, fg, true, s); }
int centre(int y, rgb fg, const char *fmt, ...) { FORMAT; return write_at((W - wide(s)) / 2, y, fg, false, s); }
int para(int x, int y, int w, rgb fg, const char *s) {
	int line = 0, at = 0;
	while (*s) {
		while (*s == ' ') s++;
		const char *e = s; while (*e && *e != ' ' && *e != '\n') e++;
		char word[256]; snprintf(word, sizeof word, "%.*s", (int)(e - s), s);
		int n = wide(word); if (at && at + 1 + n > w) { line++; at = 0; }
		if (at) at++;
		if (y >= 0) write_at(x + at, y + line, fg, false, word);
		at += n; s = e; if (*s == '\n') { s++; line++; at = 0; }
	}
	return line + 1;
}
void frame(int x, int y, int w, int h, rgb line, rgb fill) {
	for (int j = 0; j < h; j++) for (int i = 0; i < w; i++) {
		bool t = !j, b = j == h - 1, l = !i, r = i == w - 1;
		if (!t && !b && !l && !r) back(x + i, y + j, fill);
		put(x + i, y + j, t && l ? 0x256d : t && r ? 0x256e : b && l ? 0x2570 : b && r ? 0x256f : t || b ? 0x2500 : l || r ? 0x2502 : ' ', line);
	}
}
void gauge(int x, int y, int w, float v, rgb full, rgb empty) {
	int n = v <= 0 ? 0 : MAX(1, (int)(MIN(1, v) * w + .5f));
	for (int i = 0; i < w; i++) put(x + i, y, 0x2586, i < n ? mix(full, 0xffffff, .25f * (1 - fabsf(2.f * i / w - .6f))) : empty);
}

/* ---- to the terminal */
/* A drawing is written with auto-wrap off. That also tells our foot (terminal/artrow.h) not to wrap it when the window
 * becomes narrower, which would leave nothing but loose letters: it cuts it off, and brings it back later. */
#define NOWRAP "\e[?7l"
#define WRAP "\e[?7h"
static void add(const char *s, size_t n) { if (len + n > cap) { cap = (len + n) * 2 + 4096; out = realloc(out, cap); } memcpy(out + len, s, n); len += n; }
static void adds(const char *s) { add(s, strlen(s)); }
static void addf(const char *fmt, ...) { char s[128]; va_list ap; va_start(ap, fmt); int n = vsnprintf(s, sizeof s, fmt, ap); va_end(ap); add(s, MIN(n, (int)sizeof s - 1)); }
static void flush(void) { size_t at = 0; while (at < len) { ssize_t n = write(1, out + at, len - at); if (n > 0) at += n; else if (n < 0 && errno == EINTR) continue; else if (n < 0 && errno == EAGAIN) poll(&(struct pollfd){ 1, POLLOUT, 0 }, 1, 100); else break; } len = 0; }
static void add_rune(uint32_t c) {
	char b[4]; int n = 0;
	if (c < 0x80) b[n++] = c; else if (c < 0x800) { b[n++] = 0xc0 | c >> 6; b[n++] = 0x80 | (c & 63); }
	else if (c < 0x10000) { b[n++] = 0xe0 | c >> 12; b[n++] = 0x80 | (c >> 6 & 63); b[n++] = 0x80 | (c & 63); }
	else { b[n++] = 0xf0 | c >> 18; b[n++] = 0x80 | (c >> 12 & 63); b[n++] = 0x80 | (c >> 6 & 63); b[n++] = 0x80 | (c & 63); }
	add(b, n);
}
static Cell pen; static bool dry = true;     /* dry: the pen's colours are not known */
static void dress(Cell *c) {
	if (!colour) return;
	if (dry || c->bold != pen.bold) { addf("\e[0%sm", c->bold ? ";1" : ""); pen = (Cell){ 0, NONE, NONE, c->bold }; dry = false; }
	if (c->fg != pen.fg && c->ch != ' ') { addf("\e[38;2;%d;%d;%dm", c->fg >> 16 & 255, c->fg >> 8 & 255, c->fg & 255); pen.fg = c->fg; }
	if (c->bg != pen.bg) { if (c->bg == NONE) adds("\e[49m"); else addf("\e[48;2;%d;%d;%dm", c->bg >> 16 & 255, c->bg >> 8 & 255, c->bg & 255); pen.bg = c->bg; }
}
static bool same(const Cell *a, const Cell *b) { return a->ch == b->ch && a->bg == b->bg && (a->ch == ' ' || (a->fg == b->fg && a->bold == b->bold)); }
void show(void) {
	if (stage == OFF) return;
	bool any = false; int px = -9, py = -9;
	for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
		Cell *c = &cv[y * W + x], *s = &seen[y * W + x];
		if (same(c, s) || !c->ch) { *s = *c; continue; }
		if (!any) { adds("\e[?2026h"); any = true; dry = true; }
		if (py != y || px != x) {
			if (stage == FULL) addf("\e[%d;%dH", y + 1, x + 1);
			else { if (y > cur_y) addf("\e[%dB", y - cur_y); else if (y < cur_y) addf("\e[%dA", cur_y - y); addf("\e[%dG", x + 1); cur_y = y; }
		}
		dress(c); add_rune(c->ch); *s = *c; px = x + (width(c->ch) == 2 ? 2 : 1); py = y;
	}
	if (any) { if (colour) adds("\e[0m"); adds("\e[?2026l"); dry = true; flush(); }
}
void print_canvas(void) {
	dry = true; if (tty) adds(NOWRAP);
	for (int y = 0; y < H; y++) {
		int e = W; while (e && cv[y * W + e - 1].ch == ' ' && (!colour || cv[y * W + e - 1].bg == NONE)) e--;
		for (int x = 0; x < e; x++) { Cell *c = &cv[y * W + x]; if (c->ch) { dress(c); add_rune(c->ch); } }
		if (colour && e) { adds("\e[0m"); dry = true; }
		adds("\n");
	}
	if (tty) adds(WRAP);
	flush();
}

/* ---- keys */
static void on_size(int s) { (void)s; resized = true; }
static void on_end(int s) {                 /* only what a signal may do */
	const char *b = stage == FULL ? "\e[?2026l\e[0m\e[?1004l\e[?7h\e[?25h\e[?1049l" : "\e[?2026l\r\e[0m" WRAP "\e[?25h\n";
	if (stage != OFF && write(1, b, strlen(b)) >= 0) tcsetattr(0, TCSANOW, &before);
	signal(s, SIG_DFL); raise(s);
}
static void measure(void) { struct winsize z; if (!ioctl(1, TIOCGWINSZ, &z) && z.ws_col) { cols = z.ws_col; rows = z.ws_row; } else { char *c = getenv("COLUMNS"); if (c && atoi(c) > 0) cols = atoi(c); } cols = MIN(cols, 500); rows = MIN(rows, 200); }
__attribute__((constructor)) static void begin(void) {
	if (!setlocale(LC_CTYPE, "") || wcwidth(0x2500) != 1) setlocale(LC_CTYPE, "C.UTF-8");
	tty = isatty(1); colour = (tty || getenv("REALM_COLOUR")) && !getenv("NO_COLOR") && strcmp(getenv("TERM") ? getenv("TERM") : "dumb", "dumb"); measure();
}
static void raw(bool full) {
	tcgetattr(0, &before); struct termios t = before; t.c_lflag &= ~(ICANON | ECHO); if (full) { t.c_lflag &= ~(ISIG | IEXTEN); t.c_iflag &= ~IXON; }
	t.c_cc[VMIN] = 0; t.c_cc[VTIME] = 0; tcsetattr(0, TCSANOW, &t);
	int s[] = { SIGINT, SIGTERM, SIGHUP, SIGQUIT }; for (int i = 0; i < LEN(s); i++) signal(s[i], on_end);
	signal(SIGTSTP, SIG_IGN);
}
void stage_full(void) {
	raw(true); struct sigaction a = { .sa_handler = on_size }; sigaction(SIGWINCH, &a, NULL); stage = FULL;
	adds("\e[?1049h\e[?25l\e[?7l\e[?1004h\e[2J"); flush(); canvas(cols, rows);
}
void stage_here(void) {
	signal(SIGWINCH, on_size); raw(false); stage = HERE; adds(NOWRAP "\e[?25l"); for (int i = 0; i < H; i++) adds("\n"); addf("\e[%dA\r", H); flush(); cur_y = 0;
	for (int i = 0; i < W * H; i++) seen[i] = (Cell){ ' ', 0, NONE, false };
}
void curtain(void) {
	if (stage == OFF) return;
	if (stage == FULL) adds("\e[0m\e[?1004l\e[?7h\e[?25h\e[?1049l");
	else { if (H > cur_y) addf("\e[%dB", H - cur_y); adds("\r\e[0m" WRAP "\e[?25h"); }
	flush(); stage = OFF; tcsetattr(0, TCSANOW, &before);
}
/* the window got its size a moment after we began: take the lines back, to begin again */
bool anew(void) { if (!resized) return false; resized = false; if (cur_y) addf("\e[%dA", cur_y); adds("\r\e[J" WRAP); flush(); stage = OFF; tcsetattr(0, TCSANOW, &before); measure(); return true; }
double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec / 1e9; }
static bool waiting(int ms) { struct pollfd p = { 0, POLLIN, 0 }; return poll(&p, 1, ms) > 0; }
bool typed(void) { return waiting(0); }
static unsigned char in[64]; static int in_n, in_at; static bool gone;
static int byte(int ms) {
	if (in_at < in_n) return in[in_at++];
	if (gone || !waiting(ms)) return -1;
	ssize_t n = read(0, in, sizeof in); if (n <= 0) { if (n == 0 || errno != EINTR) gone = true; return -1; }
	in_n = n; in_at = 1; return in[0];
}
int key(int ms) {
	double end = now() + ms / 1000.;
	for (;;) {
		if (resized) { resized = false; measure(); canvas(cols, rows); adds("\e[2J"); flush(); return K_SIZE; }
		int left = MAX(0, (int)((end - now()) * 1000 + .5)), c = byte(left);
		if (c < 0) { if (gone) return K_GONE; if (now() < end && !resized) continue; if (resized) continue; return K_NONE; }
		if (c == 27) {
			int d = byte(15); if (d < 0) return K_ESC;
			if (d != '[' && d != 'O') return K_ESC;
			do c = byte(15); while (c >= 0 && c < 0x40);
			if (c == 'I') { unfocused = false; continue; }
			if (c == 'O') { unfocused = true; continue; }
			if (c >= 'A' && c <= 'D') return (int[]){ K_UP, K_DOWN, K_RIGHT, K_LEFT }[c - 'A'];
			continue;
		}
		if (c == 3 || c == 4) return K_ESC;       /* Ctrl+C, Ctrl+D */
		if (c == '\r') return '\n';
		if (c >= 0x80) { char u[5] = { c }; int n = c >= 0xf0 ? 3 : c >= 0xe0 ? 2 : 1; for (int i = 1; i <= n; i++) { int d = byte(5); if (d < 0) break; u[i] = d; } uint32_t r; rune(u, &r); return r; }
		return c;
	}
}
void rest(int ms) { if (in_at < in_n) return; if (stage == OFF) { usleep(ms * 1000); return; } waiting(ms); if (waiting(0) && ms > 8) usleep(8000); }
void settle(void) { in_at = in_n = 0; while (!gone && waiting(0)) { ssize_t n = read(0, in, sizeof in); if (n <= 0) { gone = n == 0; break; } } in_n = in_at = 0; }

bool use_terminal(int *was) {
	*was = -1; if (tty) return true;
	int t = open("/dev/tty", O_WRONLY | O_CLOEXEC); if (t < 0) return false;
	*was = dup(1); dup2(t, 1); close(t); tty = true; colour = !getenv("NO_COLOR"); measure(); return true;
}

/* ---- colours */
static int clamp(float v) { return v < 0 ? 0 : v > 255 ? 255 : (int)(v + .5f); }
rgb mix(rgb a, rgb b, float t) {
	if (a == NONE) a = th.bg;
	if (b == NONE) b = th.bg;
	t = t < 0 ? 0 : t > 1 ? 1 : t; rgb o = 0;
	for (int s = 16; s >= 0; s -= 8) o |= (rgb)clamp((a >> s & 255) * (1 - t) + (b >> s & 255) * t) << s;
	return o;
}
rgb scale(rgb c, float r, float g, float b) { return (rgb)clamp((c >> 16 & 255) * r) << 16 | (rgb)clamp((c >> 8 & 255) * g) << 8 | (rgb)clamp((c & 255) * b); }
rgb dimmed(rgb c, float f) { return mix(th.bg, c, f); }

/* ---- chance */
static uint32_t seed_now;
void rnd_seed(unsigned s) { seed_now = s * 2654435761u + 0x9e3779b9u; if (!seed_now) seed_now = 1; for (int i = 0; i < 4; i++) rnd(2); }
unsigned rnd(unsigned n) { if (!seed_now) { struct timespec t; clock_gettime(CLOCK_REALTIME, &t); seed_now = (uint32_t)(t.tv_nsec ^ t.tv_sec * 7919 ^ getpid() * 104729) | 1; } seed_now ^= seed_now << 13; seed_now ^= seed_now >> 17; seed_now ^= seed_now << 5; return n ? (uint32_t)((uint64_t)seed_now * n >> 32) : 0; }
float rndf(void) { return rnd(1 << 24) / (float)(1 << 24); }
float ease(float t) { t = t < 0 ? 0 : t > 1 ? 1 : t; return t * t * (3 - 2 * t); }
void clean(char *o, size_t n, const char *s) {
	size_t at = 0; uint32_t c;
	while (*s && at + 5 < n) { const char *e = rune(s, &c); if (c < 32 || (c >= 127 && c < 160) || (c >= 0x202a && c <= 0x202e) || (c >= 0x2066 && c <= 0x2069)) o[at++] = '?'; else if (c == 0xfffd) at += sprintf(o + at, "\xef\xbf\xbd"); else { memcpy(o + at, s, e - s); at += e - s; } s = e; }
	o[at] = 0;
}
bool said_yes(int argc, char **argv, const char *flag) { for (int i = 1; i < argc; i++) if (!strcmp(argv[i], flag)) return true; return false; }
const char *size_of(double b) { static char s[4][24]; static int i; char *o = s[i = (i + 1) & 3]; const char *u[] = { "B", "KB", "MB", "GB", "TB" }; int k = 0; while (b >= 1000 && k < 4) { b /= 1024; k++; } snprintf(o, 24, b < 10 && k ? "%.1f %s" : "%.0f %s", b, u[k]); return o; }
const char *ago(double when) {
	static char o[40]; double s = MAX(0, time(NULL) - when); static const struct { double n; const char *w; } U[] = { { 31557600, "year" }, { 2629800, "month" }, { 86400, "day" }, { 3600, "hour" }, { 60, "minute" } };
	for (int i = 0; i < LEN(U); i++) if (s >= U[i].n) { int n = s / U[i].n; snprintf(o, sizeof o, "%d %s%s ago", n, U[i].w, n == 1 ? "" : "s"); return o; }
	return "just now";
}

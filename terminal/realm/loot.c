/* Files, as somebody who opens chests for a living would see them. */
#define _GNU_SOURCE
#include "realm.h"
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <pwd.h>
#include <strings.h>
#include <sys/stat.h>
#include <unistd.h>

/* how rare: by how much room it takes */
static int rare(double b) { return b < 1024 ? 0 : b < 128e3 ? 1 : b < 4e6 ? 2 : b < 64e6 ? 3 : b < 700e6 ? 4 : 5; }
static const struct kind { const char *ends, *sign, *what; } KIND[] = {
	{ ".png.jpg.jpeg.gif.webp.bmp.svg.ico.tif.tiff.", "◈", "painting" }, { ".mp3.flac.ogg.wav.opus.m4a.", "♪", "song" }, { ".mp4.mkv.webm.avi.mov.", "◉", "vision" },
	{ ".zip.gz.xz.zst.bz2.tar.7z.rar.tgz.", "▣", "sealed crate" }, { ".sh.py.js.c.h.rs.go.qml.cpp.lua.ts.java.pl.", "✦", "spell formula" }, { ".pdf.odt.docx.epub.", "▤", "tome" },
	{ ".txt.md.log.csv.", "≡", "scroll" }, { ".json.ini.conf.toml.yaml.yml.xml.cfg.", "⌘", "rune plate" }, { ".iso.img.vdi.qcow2.", "●", "sealed world" }, { ".so.o.a.bin.", "⚙", "cog" }, { ".ttf.otf.woff.woff2.", "A", "set of letters" } };
static struct kind kind(const char *name, mode_t m) {
	if (S_ISDIR(m)) return (struct kind){ "", "▸", "bag" };
	if (S_ISLNK(m)) return (struct kind){ "", "→", "signpost" };
	if (!S_ISREG(m)) return (struct kind){ "", "?", "curiosity" };
	const char *d = strrchr(name, '.'); char e[24]; if (d && d != name && strlen(d) < 20) { snprintf(e, sizeof e, "%s.", d); for (int i = 0; i < LEN(KIND); i++) if (strcasestr(KIND[i].ends, e)) return KIND[i]; }
	return m & 0111 ? (struct kind){ "", "†", "weapon" } : (struct kind){ "", "·", "thing" };
}
static void coins(char *o, size_t n, double b) { unsigned long long v = b / 100, g = v / 10000, s = v / 100 % 100, c = v % 100; if (g) snprintf(o, n, "%llug %llus %lluc", g, s, c); else if (s) snprintf(o, n, "%llus %lluc", s, c); else snprintf(o, n, "%lluc", MAX(b > 0, c)); }
static int inside(int at, const char *name) { int f = openat(at, name, O_RDONLY | O_DIRECTORY | O_CLOEXEC | O_NONBLOCK), n = 0; if (f < 0) return -1; DIR *d = fdopendir(f); if (!d) { close(f); return -1; } while (readdir(d)) n++; closedir(d); return MAX(0, n - 2); }

typedef struct { char *name; struct stat st; int in; } Item;
static int by_worth(const void *a, const void *b) { const Item *x = a, *y = b; bool p = S_ISDIR(x->st.st_mode), q = S_ISDIR(y->st.st_mode); if (p != q) return p - q; long long v = p ? y->in - x->in : (long long)y->st.st_size - x->st.st_size; return v ? v > 0 ? 1 : -1 : strverscmp(x->name, y->name); }
SPELL(loot, 130, "loot [FOLDER]", "What lies here, the heaviest first, in the colours of its rarity") {
	bool all = said_yes(argc, argv, "-a"); const char *dir = "."; for (int i = 1; i < argc; i++) if (argv[i][0] != '-' || !argv[i][1]) dir = argv[i];
	DIR *d = opendir(dir); if (!d) { fprintf(stderr, "%s: %s\n", dir, strerror(errno)); return 1; }
	Item *l = NULL; int n = 0, hidden = 0; double sum = 0; int best = -1;
	for (struct dirent *e; (e = readdir(d));) {
		if (!strcmp(e->d_name, ".") || !strcmp(e->d_name, "..")) continue;
		if (e->d_name[0] == '.' && !all) { hidden++; continue; }
		if (!(n & (n + 1))) l = realloc(l, (2 * n + 2) * sizeof *l);
		Item *it = &l[n]; if (fstatat(dirfd(d), e->d_name, &it->st, AT_SYMLINK_NOFOLLOW)) continue;
		it->name = strdup(e->d_name); it->in = S_ISDIR(it->st.st_mode) ? inside(dirfd(d), e->d_name) : 0; if (S_ISREG(it->st.st_mode)) { sum += it->st.st_size; best = MAX(best, rare(it->st.st_size)); } n++;
	}
	closedir(d); if (n) qsort(l, n, sizeof *l, by_worth);
	int w = MIN(cols - 1, 92), most = tty ? 400 : n, rows_ = MIN(n, most); canvas(w, rows_ + 3 + (n > most)); int nw = MAX(12, w - 44), y = 0;
	char real[PATH_MAX], here[PATH_MAX]; if (!realpath(dir, real)) snprintf(real, sizeof real, "%s", dir); size_t hl = strlen(home_dir); bool home = hl && !strncmp(real, home_dir, hl) && (real[hl] == '/' || !real[hl]); char show_[PATH_MAX + 2]; snprintf(show_, sizeof show_, "%s%s", home ? "~" : "", home ? real + hl : real); clean(here, sizeof here, show_);
	int k = bold(1, y, th.accent, n ? "You see" : "Nothing but dust"); text(k + 2, y, th.dim, "in %s", here); y++;
	for (int i = 0; i < rows_; i++, y++) {
		Item *it = &l[i]; bool dirr = S_ISDIR(it->st.st_mode); int r = rare(it->st.st_size); struct kind q = kind(it->name, it->st.st_mode); rgb c = dirr ? th.accent2 : S_ISREG(it->st.st_mode) ? rarity[r] : 0x69d2dc; char s[600]; clean(s, sizeof s, it->name);
		text(2, y, mix(th.bg, c, .8f), "%s", q.sign); int e = 4 + bold(4, y, c, "%s", s); if (e > nw + 4) { for (int x = nw + 3; x < W; x++) put(x, y, ' ', 0); put(nw + 3, y, 0x2026, c); e = nw + 4; }
		for (int x = e + 1; x < nw + 5; x++) if (!((x + y) & 1)) put(x, y, 0xb7, mix(th.bg, th.edge, .4f));
		if (dirr) text(nw + 6, y, th.dim, it->in < 0 ? "locked" : it->in == 1 ? "bag, 1 inside" : it->in ? "bag, %d inside" : "bag, empty", it->in);
		else { text(nw + 6, y, mix(th.bg, c, .8f), "%s", S_ISREG(it->st.st_mode) ? rarity_name[r] : q.what); if (S_ISREG(it->st.st_mode)) { const char *z = size_of(it->st.st_size); text(nw + 25 - wide(z), y, th.text, "%s", z); } }
		text(nw + 27, y, mix(th.bg, th.dim, .75f), "%s", ago(it->st.st_mtime));
	}
	if (n > most) text(2, y++, th.dim, "... and %d more", n - most);
	char gold[60]; coins(gold, sizeof gold, sum); k = 1; if (n) k += text(k, y + 1, th.dim, "%s in all", size_of(sum)) + 2; if (sum) k += text(k, y + 1, 0xf3cf5c, "worth %s", gold) + 2; if (hidden) text(k, y + 1, mix(th.bg, th.dim, .7f), "%d hidden: loot -a", hidden);
	bool moves = motion() && H < rows && n > 1; if (!moves) { print_canvas(); return 0; }
	/* one after the other, as they drop */
	Cell *full = malloc(W * H * sizeof *full); memcpy(full, cv, W * H * sizeof *full); stage_here();
	for (double t0 = now(), t = 0; t < 1; t = (now() - t0) / MIN(.7, .15 + n * .03)) { if (typed()) break; for (int j = 0; j < H; j++) { float v = ease(t * 2.2f - 1.2f * j / H); for (int x = 0; x < W; x++) { Cell c = full[j * W + x]; if (x > v * (W + 12)) c.ch = ' '; else c.fg = mix(0xffffff, c.fg, MIN(1, (v * (W + 12) - x) / 12)); cv[j * W + x] = c; } } show(); rest(25); }
	memcpy(cv, full, W * H * sizeof *full); show(); curtain(); return 0;
}

SPELL(inspect, 140, "inspect FILE", "What one thing is, as a card") {
	if (argc < 2) { fprintf(stderr, "Inspect what? For example: inspect notes.txt\n"); return 1; }
	int bad = 0;
	for (int i = 1; i < argc; i++) {
		struct stat st; if (lstat(argv[i], &st)) { fprintf(stderr, "%s: %s\n", argv[i], strerror(errno)); bad = 1; continue; }
		bool dir = S_ISDIR(st.st_mode); int in = dir ? inside(AT_FDCWD, argv[i]) : 0, r = dir ? (in < 1 ? 0 : in < 10 ? 1 : in < 50 ? 2 : in < 200 ? 3 : in < 1000 ? 4 : 5) : rare(st.st_size); char full[PATH_MAX], name[600], s[700]; snprintf(full, sizeof full, "%s", argv[i]); for (size_t n = strlen(full); n > 1 && full[n - 1] == '/';) full[--n] = 0;
		char *base = strrchr(full, '/'); clean(name, sizeof name, base && base[1] ? base + 1 : full); struct kind q = kind(name, st.st_mode);
		int w = MIN(cols - 3, MAX(46, wide(name) + 6)), y = 1; canvas(w + 2, 24); char L[12][300]; rgb C[12]; int n = 0;
		#define ADD(col, ...) (C[n] = (col), snprintf(L[n++], sizeof L[0], __VA_ARGS__))
		ADD(th.text, "%s %s", rarity_name[r], q.what); if (S_ISREG(st.st_mode)) ADD(0xffd83a, "Item level %d", st.st_size ? 1 + (int)(log2(st.st_size) * 2.4) : 0);
		if (dir) { if (in < 0) ADD(th.danger, "Locked: you may not look inside"); else ADD(th.text, "%d slot%s taken", in, in == 1 ? "" : "s"); }
		else if (S_ISREG(st.st_mode)) ADD(th.text, "Weighs %s", size_of(st.st_size));
		if (S_ISLNK(st.st_mode)) { ssize_t z = readlink(argv[i], full, sizeof full - 1); full[MAX(0, z)] = 0; clean(s, sizeof s, full); ADD(stat(argv[i], &(struct stat){ 0 }) ? th.danger : 0x69d2dc, "Points to %.200s", s); }
		if (S_ISREG(st.st_mode) && st.st_size && st.st_size < 32 << 20) { FILE *f = fopen(argv[i], "r"); char b[65536]; size_t z, lines = 0; bool text_ = true; while (f && text_ && (z = fread(b, 1, sizeof b, f))) for (size_t j = 0; j < z; j++) { if (!b[j]) { text_ = false; break; } lines += b[j] == '\n'; } if (f) fclose(f); if (f && text_) ADD(rarity[2], "+%zu line%s of wisdom", MAX((size_t)1, lines), lines > 1 ? "s" : ""); }
		if (S_ISREG(st.st_mode) && st.st_mode & 0111) ADD(rarity[2], "Use: runs when called");
		struct passwd *pw = getpwuid(st.st_uid); clean(s, sizeof s, pw ? pw->pw_name : "somebody"); ADD(st.st_uid == getuid() ? th.text : th.danger, st.st_uid == getuid() ? "Soulbound (yours)" : "Belongs to %.100s", s);
		bool rd = !access(argv[i], R_OK), wr = !access(argv[i], W_OK); ADD(rd ? th.text : th.danger, "You may %s it", rd && wr ? "read and change" : rd ? "read" : wr ? "only write" : "not touch"); 
		if (st.st_mode & S_IWOTH && !S_ISLNK(st.st_mode)) ADD(th.danger, "Cursed: everybody may change it");
		int top = 3; for (int j = 0; j < n; j++) top += MAX(1, para(0, -1, w - 4, 0, L[j])); canvas(w + 2, top + 3); frame(1, 0, w, H, mix(th.bg, rarity[r], .75f), mix(th.bg, 0x1a2038, .8f)); bold(3, y++, rarity[r], "%s", name);
		for (int j = 0; j < n; j++) y += para(3, y, w - 4, C[j], L[j]);
		text(3, y++, 0xe8c25a, "\"Last touched %s\"", ago(st.st_mtime)); char gold[60]; coins(gold, sizeof gold, st.st_size); if (!dir && st.st_size) text(3, y++, th.dim, "Sell price: %s", gold); H = MIN(H, y + 1); for (int x = 0; x < w; x++) put(1 + x, H - 1, !x ? 0x2570 : x == w - 1 ? 0x256f : 0x2500, mix(th.bg, rarity[r], .75f)), back(1 + x, H - 1, NONE);
		print_canvas();
	}
	return bad;
}

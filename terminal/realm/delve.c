/*
 * delve: three floors down and, with luck, back up. Rooms with doors and keys as in the old adventures, loot in the
 * colours of its rarity, and lords who say what they are about to do: do not stand where the floor glows.
 * Whoever plays takes a step, then everybody else does. Made anew every time; every door can be opened, which
 * tests/terminal.py proves by letting it play itself.
 */
#include "realm.h"
#include <limits.h>
#include <unistd.h>

enum { RW = 13, RH = 7, GW = 5, GH = 4, TW = 4, TH = 2, VW = RW * TW + 4, VH = RH * TH + 2 };
enum { N, E, S, WEST }; static const int DX[] = { 0, 1, 0, -1 }, DY[] = { -1, 0, 1, 0 };
enum door { NONE_, OPEN, LOCKED, GREAT, CRACKED };
enum what { FIGHT, START, TREASURE, TOME, SPRING, SHOP, BIGKEY, SMALLKEY, BOSS };
enum tile { FLOOR, ROCK, POST, HOLE, FLAME };
enum thing { NOTHING, HEART, SHARD, BOMB, POTION, STAR, KEY, GREATKEY, GEAR, BOOK, CHEST, OPENED, STAIRS, WELL, KEEPER, LIT };
enum foe { SLIME, BAT, BONES, IMP, KNIGHT, SPIDER, MIMIC, LORD };

typedef struct { int kind, rare, power, hearts, mana, luck; char name[64]; } Gear;             /* kind: 0 weapon, 1 cloak, 2 charm */
typedef struct { enum thing t; int x, y, price, fuse; Gear g; } Thing;
typedef struct { enum foe k; int x, y, size, hp, max, wait, ice, hurt, dir; bool guard; } Foe;
typedef struct { bool is, seen, clear, trap; enum what what; int door[4], tile[RH][RW], foes, things, depth; Foe foe[14]; Thing thing[24]; } Room;
typedef struct { int x, y; rgb c; float v; uint32_t ch; } Fx;
static struct {
	Room room[GH][GW]; int floor, gx, gy, x, y, dir, hp, max, mana, maxmana, keys, bombs, potions, shards, turn, kills, spells, hurt; bool great; Gear worn[3];
	int glow[RH][RW]; const char *says; Room *r; char call[24]; bool over, won, god;   /* glow: turns until the floor there bursts */
} g;
static char log_[2][160]; static rgb log_c[2]; static Fx fx[80]; static int fxs; static Book *art_; static float step_x, step_y; static double t0; static int bot = -1; static bool map_open, watch;
static const char *FLOOR_[] = { "The Mossy Cellar", "The Candle Vaults", "The Hollow Below" }, *LORD_[] = { "Mother Mosstooth", "The Candle King", "Old Hollow" }, *SPELL_[] = { "Firebolt", "Frost ring", "Blink" };
static const rgb STONE[] = { 0x4a6a4a, 0x7a5638, 0x5a5088 }, GROUND[] = { 0x1c2a20, 0x2c1e14, 0x1e1a30 }, SPELLC[] = { 0xff9a3c, 0x9fe0ff, 0xb98cff };

static void say(rgb c, const char *fmt, ...) { __builtin_va_list ap; memcpy(log_[1], log_[0], sizeof log_[0]); log_c[1] = log_c[0]; __builtin_va_start(ap, fmt); vsnprintf(log_[0], sizeof log_[0], fmt, ap); __builtin_va_end(ap); log_c[0] = c; }
static void spark(int x, int y, rgb c, uint32_t ch) { if (fxs < LEN(fx)) fx[fxs++] = (Fx){ x, y, c, 1, ch }; }
static bool inside(int x, int y) { return x >= 0 && y >= 0 && x < RW && y < RH; }
static int power(void) { return 1 + g.worn[0].power; }
static int hearts(void) { return g.max + 2 * (g.worn[0].hearts + g.worn[1].hearts + g.worn[2].hearts); }
static int manas(void) { return g.maxmana + g.worn[0].mana + g.worn[1].mana + g.worn[2].mana; }
static int luck(void) { return g.worn[0].luck + g.worn[1].luck + g.worn[2].luck; }

/* ================ the picture */
static int ox(void) { return MAX(0, (W - VW - (W >= 84 ? 26 : 0)) / 2); }
static int oy(void) { return 3 + MAX(0, (H - VH - 6) / 2); }
static void sprite(const char *name, int px, int py, float light, bool white, int tint) {
	char b[24]; Art *a = NULL; if ((int)((now() - t0) * 2.2) & 1) { snprintf(b, sizeof b, "%s2", name); a = pose(art_, b); } if (!a) a = pose(art_, name); if (!a) return;
	for (int j = 0; j < a->h; j++) for (int i = 0; i < a->w; i++) { Dot *d = &a->d[j * a->w + i]; if (d->ch == ' ') continue; rgb c = d->kind ? d->col : scale(d->col, light, light, light); if (tint) c = mix(c, tint, .6f); int X = px + i, Y = py + j; if (X < ox() || X >= ox() + VW || Y < oy() || Y >= oy() + VH) continue; put(X, Y, d->ch, white ? 0xffffff : c); }
}
static const char *THING_[] = { "", "heart", "shard", "bomb", "potion", "star", "key", "bigkey", "gear", "tome", "chest", "opened", "stairs", "spring", "keeper", "lit" }, *FOE_[] = { "slime", "bat", "bones", "imp", "knight", "spider", "mimic", "boss1" };
static float lightat(Room *r, float x, float y, float px, float py) {
	float d = (x - px) * (x - px) + (y - py) * (y - py), l = .3f + 1.05f / (1 + d * .09f);
	for (int j = 0; j < RH; j++) for (int i = 0; i < RW; i++) if (r->tile[j][i] == FLAME) { float q = (x - i) * (x - i) + (y - j) * (y - j); l += .6f / (1 + q * .35f) * (.94f + .06f * sinf((now() - t0) * 4 + i)); }
	return MIN(1.35f, l);
}
static void draw_room(Room *r, int dx, int dy, bool mine) {
	int X0 = ox(), Y0 = oy(), f = g.floor; float px = mine ? g.x - step_x : g.x, py = mine ? g.y - step_y : g.y; double t = now() - t0;
	#define AT(x, y) ((x) >= X0 && (x) < X0 + VW && (y) >= Y0 && (y) < Y0 + VH)
	for (int y = 0; y < VH; y++) for (int x = 0; x < VW; x++) {
		int sx = X0 + x + dx, sy = Y0 + y + dy; if (!AT(sx, sy)) continue;
		int tx = (x - 2 + 4) / TW - 1, ty = (y - 1 + 2) / TH - 1; bool wall = x < 2 || y < 1 || x >= VW - 2 || y >= VH - 1; float l = lightat(r, (x - 2) / 4.f - .4f, (y - 1) / 2.f - .3f, px, py); unsigned h = (x * 73856093u ^ y * 19349663u ^ (unsigned)(r - &g.room[0][0]) * 83492791u) >> 7;
		if (wall) {
			int side = y < 1 ? N : y >= VH - 1 ? S : x < 2 ? WEST : E, d = r->door[side]; bool gap = d != NONE_ && ((side == N || side == S) ? x >= 2 + 6 * TW && x < 2 + 7 * TW : y >= 1 + 3 * TH && y < 1 + 4 * TH);
			back(sx, sy, scale(STONE[f], .5f * l, .5f * l, .5f * l)); put(sx, sy, (h % 5) ? ((x + (y & 1) * 3) % 6 ? '_' : '|') : ' ', scale(STONE[f], .95f * l, .95f * l, .95f * l));
			if (gap) { bool shut = r->trap && !r->clear && r->seen; if (d == CRACKED) put(sx, sy, h & 1 ? '/' : '\\', scale(STONE[f], .4f, .4f, .4f)); else { back(sx, sy, d == LOCKED ? 0x4a3418 : d == GREAT ? 0x4a1420 : shut ? 0x2a2a30 : 0x050505); put(sx, sy, d == LOCKED ? (x + y) % 3 == 1 ? 0x25cf : '#' : d == GREAT ? (x & 1 ? '#' : 0x25c6) : shut ? 0x2551 : ' ', d == LOCKED ? 0xe8b84a : d == GREAT ? 0xff6a5a : 0x9a9aa4); } }
			continue;
		}
		rgb b = scale(GROUND[f], l * 1.25f, l * 1.25f, l * 1.25f); if ((tx + ty) & 1) b = mix(b, 0, .18f);
		if (r->tile[ty][tx] == HOLE) { back(sx, sy, 0x020204); put(sx, sy, y > 1 && r->tile[MAX(0, ty - 1)][tx] != HOLE && !((y - 1) % TH) ? '\'' : ' ', scale(STONE[f], .5f, .5f, .5f)); continue; }
		if (mine && g.glow[ty][tx]) { float p = .5f + .5f * sinf(t * 9); bool soon = g.glow[ty][tx] == 1; b = mix(b, soon ? 0xd83020 : 0x9a5a18, soon ? .45f + .3f * p : .3f); back(sx, sy, b); put(sx, sy, (x + y) & 1 ? '^' : ' ', soon ? 0xffb050 : 0xc88030); continue; }
		back(sx, sy, b); put(sx, sy, h % 11 == 0 ? '.' : h % 17 == 0 ? ',' : h % 29 == 0 ? '`' : ' ', scale(STONE[f], l * .8f, l * .8f, l * .8f));
	}
	#define PX(x) (X0 + 2 + dx + (int)roundf((x) * TW))
	#define PY(y) (Y0 + 1 + dy + (int)roundf((y) * TH))
	for (int j = 0; j < RH; j++) for (int i = 0; i < RW; i++) { int k = r->tile[j][i]; if (k == ROCK || k == POST || k == FLAME) sprite(k == ROCK ? "rock" : k == POST ? "post" : "brazier", PX(i), PY(j), lightat(r, i, j, px, py), false, 0); }
	for (int i = 0; i < r->things; i++) { Thing *q = &r->thing[i]; sprite(THING_[q->t], PX(q->x), PY(q->y), 1.1f * lightat(r, q->x, q->y, px, py), false, q->t == GEAR ? rarity[q->g.rare] : 0); if (q->price > 0 && q->t != CHEST && q->t != OPENED && AT(PX(q->x) + 1, PY(q->y) + 2)) text(PX(q->x), PY(q->y) + 2, 0x7fe8ff, "%d◆", q->price); }
	for (int i = 0; i < r->foes; i++) { Foe *q = &r->foe[i]; char b[12]; snprintf(b, sizeof b, "boss%d", f + 1); const char *n = q->k == LORD ? b : q->guard ? "guard" : FOE_[q->k];
		sprite(n, PX(q->x), PY(q->y), lightat(r, q->x, q->y, px, py), q->hurt > 0, q->ice ? 0x9fe0ff : 0); if (q->k != LORD && q->hp < q->max && PY(q->y) - 1 > Y0) gauge(PX(q->x), PY(q->y) - 1, 4, q->hp / (float)q->max, 0xff5a4a, 0x3a1a18); }
	if (mine) { int hx = PX(g.x - step_x), hy = PY(g.y - step_y); sprite("hero", hx, hy, 1.2f, g.hurt > 0, 0); }
}
static void hud(void) {
	int X = ox(), Y = oy() - 3, x = X; int h = hearts();
	for (int i = 0; i < h / 2; i++, x += 2) put(x, Y, g.hp > i * 2 ? 0x2665 : 0x2661, g.hp > i * 2 + 1 ? 0xff4a5a : g.hp > i * 2 ? 0xa84450 : 0x5a3a40);
	x += 1; for (int i = 0; i < manas(); i++, x++) put(x, Y, i < g.mana ? 0x2726 : 0xb7, i < g.mana ? 0x6fa8ff : 0x38405a);
	x += 2; x += text(x, Y, 0x7fe8ff, "◆") + text(x + 1, Y, th.text, "%d", g.shards) + 1; x += text(x, Y, 0xf3cf5c, "o-") + text(x + 2, Y, th.text, "%d", g.keys) + 1; x += text(x, Y, 0xb0b0b8, "●") + text(x + 1, Y, th.text, "%d", g.bombs) + 1; x += text(x, Y, 0xf08fb4, "!") + text(x + 1, Y, th.text, "%d", g.potions) + 1; if (g.great) bold(x, Y, 0xffd36a, "(@)=");
	Foe *b = NULL; for (int i = 0; i < g.r->foes; i++) if (g.r->foe[i].k == LORD) b = &g.r->foe[i];
	if (b) { bold(X, Y + 1, 0xff8a6a, "%s", LORD_[g.floor]); if (g.says) text(X + wide(LORD_[g.floor]) + 2, Y + 1, 0xffd36a, "is casting %s", g.says); gauge(X, Y + 2, VW, b->hp / (float)b->max, 0xd8403a, 0x3a1614); }
	else { bold(X, Y + 1, th.accent, "%s", FLOOR_[g.floor]); text(X + wide(FLOOR_[g.floor]) + 2, Y + 1, th.dim, "floor %d of 3", g.floor + 1); }
	int y = oy() + VH; for (int i = 0; i < 2; i++) { int e = X + text(X, y + i, i ? mix(th.bg, log_c[i], .45f) : log_c[i], "%s", log_[i]); for (int k = X + VW + 1; W >= 84 && k < e; k++) put(k, y + i, ' ', 0); }
	/* what can be cast */
	x = X; static const int COST[] = { 2, 3, 2 }; for (int i = 0; i < 3; i++) { bool has = g.spells >> i & 1, can = has && g.mana >= COST[i]; x += text(x, y + 2, can ? th.text : 0x5a5a64, "%d", i + 1); x += 1 + (can ? bold : text)(x + 1, y + 2, has ? can ? SPELLC[i] : mix(th.bg, SPELLC[i], .4f) : 0x4a4a54, "%s", has ? SPELL_[i] : "?"); x += 2; }
	text(x, y + 2, th.dim, "b bomb h drink%s", W >= 84 ? "" : " m map");
}
static void minimap(int X, int Y) {
	for (int j = 0; j < GH; j++) for (int i = 0; i < GW; i++) {
		Room *r = &g.room[j][i]; if (!r->is) continue;
		bool near = false; for (int d = 0; d < 4; d++) { int a = i + DX[d], b = j + DY[d]; if (a >= 0 && b >= 0 && a < GW && b < GH && g.room[b][a].is && g.room[b][a].seen && r->door[d] && r->door[d] != CRACKED) near = true; }
		if (!r->seen && !near) continue;
		bool me = r == g.r; rgb c = me ? 0xffffff : r->what == BOSS ? 0xff5a4a : !r->seen ? 0x4a4a54 : r->what == SPRING ? 0x7fe8ff : r->what == SHOP ? 0xf3cf5c : r->seen ? th.accent2 : 0x4a4a54; int x = X + i * 4, y = Y + j * 2;
		text(x, y, c, "%s", !r->seen ? r->what == BOSS ? "[!]" : "[?]" : me ? "[◆]" : r->what == BOSS ? "[!]" : r->what == SPRING ? "[~]" : r->what == SHOP ? "[$]" : "[ ]");
		if (r->seen) { if (r->door[E] && r->door[E] != CRACKED) put(x + 3, y, r->door[E] == OPEN ? '-' : '+', r->door[E] == OPEN ? 0x6a6a74 : 0xe8b84a); if (r->door[S] && r->door[S] != CRACKED) put(x + 1, y + 1, r->door[S] == OPEN ? '|' : '+', r->door[S] == OPEN ? 0x6a6a74 : 0xe8b84a); }
		if (i && r->seen && r->door[WEST] && r->door[WEST] != CRACKED) put(x - 1, y, r->door[WEST] == OPEN ? '-' : '+', r->door[WEST] == OPEN ? 0x6a6a74 : 0xe8b84a);
		if (j && r->seen && r->door[N] && r->door[N] != CRACKED) put(x + 1, y - 1, r->door[N] == OPEN ? '|' : '+', r->door[N] == OPEN ? 0x6a6a74 : 0xe8b84a);
	}
}
static void stats(char *o, size_t n, Gear *q) { *o = 0; size_t k = 0; if (q->power) k += snprintf(o + k, n - k, "+%d† ", q->power); if (q->hearts) k += snprintf(o + k, n - k, "+%d♥ ", q->hearts); if (q->mana) k += snprintf(o + k, n - k, "+%d✦ ", q->mana); if (q->luck) snprintf(o + k, n - k, "+%d luck", q->luck); }
static void side(void) {
	int X = ox() + VW + 4, Y = oy(); bold(X, Y - 1, th.accent, "Map"); minimap(X, Y + 1);
	static const char *K[] = { "Hand", "Back", "Charm" }; int y = Y + 9; for (int i = 0; i < 3; i++) { Gear *q = &g.worn[i]; if (!*q->name) { text(X, y, 0x5a5a64, "%s: nothing", K[i]); y += 1; continue; } y += para(X, y, 22, rarity[q->rare], q->name); char s[80]; stats(s, sizeof s, q); y += para(X + 1, y, 21, th.dim, s); }
}
static void scene(void) {
	wipe(); if (W < VW || H < VH + 6) { centre(H / 2, th.text, "The dungeon needs a window of"); centre(H / 2 + 1, th.text, "at least %d by %d letters. This is %d by %d.", VW, VH + 6, W, H); return; }
	draw_room(g.r, 0, 0, true);
	for (int i = 0; i < fxs; i++) { Fx *q = &fx[i]; int px = ox() + 2 + q->x * TW, py = oy() + 1 + q->y * TH; for (int b = 0; b < TH; b++) for (int a = 0; a < TW; a++) if (inside(q->x, q->y)) { if (q->ch) { if (((a + b) & 1) == 0) put(px + a, py + b, q->ch, mix(0x201008, q->c, q->v)); } else back(px + a, py + b, mix(cv[(py + b) * W + px + a].bg, q->c, q->v * .6f)); } }
	hud(); if (W >= 84) side(); else if (map_open) { frame(ox() + 16, oy() + 3, 26, 11, th.edge, 0x0a0a10); minimap(ox() + 19, oy() + 5); }
}
/* a few pictures while things move and flash */
static void play(int ms) {
	if (bot >= 0 && !watch) { fxs = 0; step_x = step_y = 0; g.hurt = 0; for (int i = 0; i < g.r->foes; i++) g.r->foe[i].hurt = 0; if (!rnd(40)) scene(); return; }
	float sx = step_x, sy = step_y; double a = now(); if (!motion()) ms = 1;
	for (;;) { float v = (now() - a) * 1000 / ms; if (v >= 1) break; step_x = sx * (1 - v); step_y = sy * (1 - v); for (int i = 0; i < fxs; i++) fx[i].v = 1 - v; scene(); show(); usleep(16000); }
	step_x = step_y = 0; fxs = 0; g.hurt = 0; for (int i = 0; i < g.r->foes; i++) g.r->foe[i].hurt = 0;
	scene(); show();
}

/* ================ how a floor is made */
static void put_thing(Room *r, enum thing t, int x, int y) {
	if (r->things >= LEN(r->thing)) return;
	for (int ring = 0; ring < RW; ring++) for (int j = -ring; j <= ring; j++) for (int i = -ring; i <= ring; i++) { if (MAX(abs(i), abs(j)) != ring) continue; int a = x + i, b = y + j; if (!inside(a, b) || r->tile[b][a] != FLOOR) continue; bool free = true; for (int k = 0; k < r->things; k++) free &= r->thing[k].x != a || r->thing[k].y != b; if (free) { memset(&r->thing[r->things], 0, sizeof(Thing)); r->thing[r->things].t = t; r->thing[r->things].x = a; r->thing[r->things++].y = b; return; } }
}
static Gear forge(int bonus) {
	static const char *K[3][7] = { { "Sword", "Axe", "Mace", "Spear", "Wand", "Dagger", "Hammer" }, { "Cloak", "Mantle", "Mail", "Robe", "Jerkin", "Cape", "Tabard" }, { "Ring", "Amulet", "Lantern", "Feather", "Whistle", "Coin", "Thimble" } };
	static const char *P[6][5] = { { "Bent", "Damp", "Borrowed", "Dull", "Itchy" }, { "Plain", "Honest", "Sturdy", "Old", "Oaken" }, { "Mossy", "Bright", "Quick", "Humming", "Silvered" }, { "Moonlit", "Stormcalled", "Gilded", "Whispering", "Frostbound" }, { "Emberforged", "Starfallen", "Runecarved", "Nightwoven", "Dragonkissed" }, { "Dawnbringer's", "The Last King's", "Worldroot", "Everlit", "Unforgotten" } };
	static const char *S[] = { "of the Fox", "of the Owl", "of the Bear", "of Long Roads", "of the Deep Stair", "of Good Tea", "of Second Chances", "of the Ninth Bell" };
	Gear q = { 0 }; int roll = rnd(100) + bonus * 9 + luck() * 6; q.rare = roll < 12 ? 0 : roll < 48 ? 1 : roll < 80 ? 2 : roll < 104 ? 3 : roll < 122 ? 4 : 5; q.kind = rnd(3);
	int pts = MAX(1, q.rare); if (q.kind == 0) { q.power = MAX(1, (pts + 1) / 2); pts -= q.power; } else if (q.kind == 1) { q.hearts = MAX(1, pts / 2); pts -= q.hearts; } else { q.mana = 1; pts--; }
	while (pts-- > 0) switch (rnd(4)) { case 0: q.hearts++; break; case 1: q.mana++; break; default: q.luck++; }
	if (q.rare > 1) snprintf(q.name, sizeof q.name, "%s %s %s", P[q.rare][rnd(5)], K[q.kind][rnd(7)], S[rnd(LEN(S))]); else snprintf(q.name, sizeof q.name, "%s %s", P[q.rare][rnd(5)], K[q.kind][rnd(7)]);
	return q;
}
static void add_foe(Room *r, enum foe k, int x, int y) {
	if (r->foes >= LEN(r->foe)) return;
	static const int HP[] = { 2, 1, 3, 2, 4, 2, 5 }; Foe *f = &r->foe[r->foes]; *f = (Foe){ .k = k, .x = x, .y = y, .size = k == LORD ? 2 : 1, .wait = rnd(2) }; f->hp = f->max = k == LORD ? 14 + g.floor * 9 : HP[k] + g.floor * (k != BAT); r->foes++;
}
static bool foe_free(Room *r, int x, int y, int size, Foe *not) {
	for (int j = 0; j < size; j++) for (int i = 0; i < size; i++) { int a = x + i, b = y + j; if (!inside(a, b) || (r->tile[b][a] != FLOOR)) return false; if (r == g.r && a == g.x && b == g.y) return false;
		for (int k = 0; k < r->things; k++) { int t = r->thing[k].t; if (r->thing[k].x == a && r->thing[k].y == b && (t == CHEST || t == OPENED || t == WELL || t == KEEPER || t == LIT)) return false; }
		for (int k = 0; k < r->foes; k++) { Foe *q = &r->foe[k]; if (q != not && a >= q->x && a < q->x + q->size && b >= q->y && b < q->y + q->size) return false; } }
	return true;
}
static bool open_way(Room *r) {   /* can everything be walked to? */
	bool been[RH][RW] = { 0 }; int q[RW * RH], a = 0, b = 0, free = 0; q[b++] = 3 * RW + 6; been[3][6] = true; if (r->tile[3][6] != FLOOR) return false;
	while (a < b) { int x = q[a] % RW, y = q[a++] / RW; for (int d = 0; d < 4; d++) { int i = x + DX[d], j = y + DY[d]; if (inside(i, j) && !been[j][i] && r->tile[j][i] == FLOOR) { been[j][i] = true; q[b++] = j * RW + i; } } }
	for (int j = 0; j < RH; j++) for (int i = 0; i < RW; i++) free += r->tile[j][i] == FLOOR;
	return free == b && been[0][6] && been[6][6] && been[3][0] && been[3][12];
}
static void furnish(Room *r) {
	for (int tries = 0; tries < 60; tries++) {
		memset(r->tile, 0, sizeof r->tile); if (r->what == START || r->what == SHOP || r->what == SPRING) { r->tile[1][1] = r->tile[1][11] = FLAME; if (r->what == START) r->tile[5][1] = r->tile[5][11] = FLAME; return; }
		int plan = r->what == BOSS ? 0 : rnd(6), k = ROCK;
		#define SYM(x, y, t) (r->tile[y][x] = r->tile[y][12 - (x)] = r->tile[6 - (y)][x] = r->tile[6 - (y)][12 - (x)] = (t))
		if (plan == 0) SYM(2, 1, FLAME); else if (plan == 1) { SYM(3, 1, POST); SYM(3, 2, POST); } else if (plan == 2) { SYM(4, 2, HOLE); SYM(3, 2, HOLE); SYM(4, 1, HOLE); } else if (plan == 3) { SYM(1, 1, FLAME); SYM(5, 1, ROCK); SYM(2, 2, ROCK); } else if (plan == 4) for (int i = 0; i < 9; i++) r->tile[rnd(7)][rnd(13)] = i < 6 ? k : HOLE; else { SYM(4, 2, POST); SYM(1, 1, ROCK); }
		if (open_way(r)) return;
	}
	memset(r->tile, 0, sizeof r->tile);
}
static void connect(int x, int y, int d, int how) { g.room[y][x].door[d] = how; g.room[y + DY[d]][x + DX[d]].door[d ^ 2] = how; }
static bool below(int x, int y, int fx, int fy, int parent[GH][GW]) { for (int i = 0; i < 40; i++) { if (x == fx && y == fy) return true; int p = parent[y][x]; if (p < 0) return false; x += DX[p]; y += DY[p]; } return false; }
static void make_floor(void) {
	again: memset(g.room, 0, sizeof g.room); int want = 8 + g.floor * 2, n = 1, lx[20], ly[20], parent[GH][GW]; memset(parent, -1, sizeof parent); lx[0] = 2; ly[0] = GH - 1; g.room[ly[0]][lx[0]].is = true;
	for (int tries = 0; n < want && tries < 900; tries++) { int i = rnd(3) ? n - 1 - (int)rnd(MIN(n, 3)) : (int)rnd(n), d = rnd(4), x = lx[i] + DX[d], y = ly[i] + DY[d]; if (x < 0 || y < 0 || x >= GW || y >= GH || g.room[y][x].is) continue; g.room[y][x].is = true; g.room[y][x].depth = g.room[ly[i]][lx[i]].depth + 1; parent[y][x] = d ^ 2; connect(lx[i], ly[i], d, OPEN); lx[n] = x; ly[n++] = y; }
	if (n < want) goto again;
	#define R(i) (&g.room[ly[i]][lx[i]])
	int kids[20] = { 0 }; for (int i = 1; i < n; i++) for (int j = 0; j < n; j++) if (lx[j] == lx[i] + DX[parent[ly[i]][lx[i]]] && ly[j] == ly[i] + DY[parent[ly[i]][lx[i]]]) kids[j]++;
	int boss = -1; for (int i = 1; i < n; i++) if (!kids[i] && (boss < 0 || R(i)->depth > R(boss)->depth)) boss = i;
	if (boss < 0 || R(boss)->depth < 3) goto again;
	R(0)->what = START; R(boss)->what = BOSS; connect(lx[boss], ly[boss], parent[ly[boss]][lx[boss]], GREAT);
	/* the great key: another dead end, as far off as there is */
	int big = -1; for (int i = 1; i < n; i++) if (i != boss && !kids[i] && (big < 0 || R(i)->depth > R(big)->depth)) big = i;
	if (big < 0) goto again;
	R(big)->what = BIGKEY;
	/* one locked door, whose key lies on this side of it */
	int lock = -1, key_ = -1; for (int tries = 0; tries < 60 && key_ < 0; tries++) { int l = 1 + rnd(n - 1); if (l == boss) continue; int c = 1 + rnd(n - 1); if (c == boss || c == big || below(lx[c], ly[c], lx[l], ly[l], parent)) continue; lock = l; key_ = c; }
	if (key_ < 0) goto again;
	R(key_)->what = SMALLKEY; connect(lx[lock], ly[lock], parent[ly[lock]][lx[lock]], LOCKED);
	enum what need[] = { TOME, SPRING, SHOP, TREASURE, TREASURE }; for (int k = 0; k < LEN(need); k++) for (int tries = 0; tries < 80; tries++) { int i = 1 + rnd(n - 1); if (R(i)->what != FIGHT || (k == 0 && below(lx[i], ly[i], lx[lock], ly[lock], parent) && tries < 60)) continue; R(i)->what = need[k]; break; }
	/* short cuts behind cracked walls */
	for (int k = 0, tries = 0; k < 2 && tries < 60; tries++) { int i = rnd(n), d = rnd(4), x = lx[i] + DX[d], y = ly[i] + DY[d]; if (x < 0 || y < 0 || x >= GW || y >= GH || !g.room[y][x].is || R(i)->door[d] || R(i)->what == BOSS || g.room[y][x].what == BOSS) continue; connect(lx[i], ly[i], d, CRACKED); k++; }
	for (int i = 0; i < n; i++) {
		Room *r = R(i); furnish(r); int f = g.floor;
		switch (r->what) {
		case START: case SPRING: case SHOP: r->clear = true; break;
		case BOSS: add_foe(r, LORD, 6, 1); r->trap = true; break;
		default: { int many = 2 + rnd(2) + f; static const enum foe WHO[3][6] = { { SLIME, SLIME, BAT, BAT, BONES, SPIDER }, { BONES, BAT, IMP, SPIDER, KNIGHT, SLIME }, { KNIGHT, IMP, BONES, BONES, SPIDER, IMP } }; for (int k = 0, tries = 0; k < many && tries < 200; tries++) { int x = 1 + rnd(11), y = 1 + rnd(5); if (abs(x - 6) + abs(y - 3) < 2 || x < 2 || x > 10 || !foe_free(r, x, y, 1, NULL)) continue; add_foe(r, WHO[f][rnd(6)], x, y); k++; } r->trap = r->what != FIGHT || !rnd(3); } }
		if (r->what == SPRING) put_thing(r, WELL, 6, 3);
		if (r->what == TREASURE && !rnd(5)) { r->trap = false; r->foes = 0; put_thing(r, CHEST, 6, 3); r->thing[r->things - 1].price = -1; }   /* it has teeth */
		if (r->what == SHOP) { put_thing(r, KEEPER, 6, 1); static const enum thing T[] = { POTION, BOMB, GEAR }; static const int C[] = { 6, 4, 14 }; for (int k = 0; k < 3; k++) { put_thing(r, T[k], 2 + k * 4, 4); Thing *q = &r->thing[r->things - 1]; q->price = C[k] + f * 2 - (!strcmp(g.call, "bard") ? 2 : 0); if (T[k] == GEAR) do q->g = forge(3 + f * 2); while (q->g.rare < 2); } }
	}
	g.gx = lx[0]; g.gy = ly[0]; g.r = R(0); g.r->seen = true; g.x = 6; g.y = 4; g.keys = 0; g.great = false; memset(g.glow, 0, sizeof g.glow); g.says = NULL;
}

/* ================ what happens */
static void wound(int n, const char *by) {
	if (n <= 0 || g.over) return;
	if (g.worn[1].hearts && !rnd(8)) { say(th.dim, "Your %s takes the blow.", "cloak"); return; }
	g.hurt = 1; if (!g.god) g.hp -= n; spark(g.x, g.y, 0xff3020, 0); say(0xff8a7a, "%s hurts you.", by); if (g.hp <= 0) { g.hp = 0; g.over = true; say(0xff6a5a, "The lights go out..."); }
}
static void drop(Foe *f) { int x = f->x, y = f->y, r = rnd(100) - luck() * 3; enum thing t = r < 18 ? HEART : r < 46 ? SHARD : r < 54 ? STAR : r < 61 ? BOMB : r < 65 ? POTION : NOTHING; if (f->k == MIMIC) t = GEAR; if (t) { put_thing(g.r, t, x, y); if (t == GEAR) g.r->thing[g.r->things - 1].g = forge(4 + g.floor * 2); } }
static void hit(Foe *f, int n, bool magic) {
	static const char *NAME[] = { "slime", "bat", "skeleton", "imp", "knight", "spider", "chest with teeth", "lord" };
	if (f->guard && !magic) { f->guard = false; say(0xb8c0d0, "Clang! The knight's shield."); spark(f->x, f->y, 0xffffff, '+'); return; }
	bool crit = rnd(100) < (unsigned)(6 + luck() * 4 + (!strcmp(g.call, "rogue") ? 12 : 0)); if (crit) n *= 2;
	f->hp -= n; f->hurt = 1; for (int j = 0; j < f->size; j++) for (int i = 0; i < f->size; i++) spark(f->x + i, f->y + j, crit ? 0xffe07a : 0xffffff, crit ? '*' : 0);
	if (f->hp > 0) { if (crit) say(0xffe07a, "A critical hit!"); return; }
	g.kills++; bool lord = f->k == LORD; Foe dead = *f; for (int j = 0; j < f->size; j++) for (int i = 0; i < f->size; i++) spark(f->x + i, f->y + j, 0xffb050, '*');
	if (!lord) say(th.text, "The %s is no more.", NAME[f->k]);
	*f = g.r->foe[--g.r->foes]; if (!lord) drop(&dead);
	if (lord) { g.r->foes = 0; memset(g.glow, 0, sizeof g.glow); g.says = NULL; say(0xffd36a, "%s falls!", LORD_[g.floor]); put_thing(g.r, CHEST, 6, 3); g.r->thing[g.r->things - 1].price = 5; put_thing(g.r, HEART, 5, 4); put_thing(g.r, HEART, 7, 4); put_thing(g.r, STAIRS, 6, 1); }
}
static void check_clear(void) {
	Room *r = g.r; if (r->clear || r->foes) return;
	r->clear = true; int x = 6, y = 3; if (r->tile[y][x] != FLOOR || (g.x == 6 && g.y == 3)) y = 4;
	if (r->what == BIGKEY) { put_thing(r, GREATKEY, x, y); say(0xffd36a, "Something heavy and golden falls from the ceiling."); } else if (r->what == SMALLKEY) { put_thing(r, KEY, x, y); say(0xf3cf5c, "A small key rings on the stones."); }
	else if (r->what == TREASURE && !r->things) { put_thing(r, CHEST, x, y); say(0xf3cf5c, "A chest appears!"); } else if (r->what == TOME) { put_thing(r, BOOK, x, y); say(0xc08bff, "A book opens in the middle of the room."); } else if (r->trap && r->what != BOSS) say(th.dim, "The doors open.");
}
static Foe *foe_at(int x, int y) { for (int i = 0; i < g.r->foes; i++) { Foe *f = &g.r->foe[i]; if (x >= f->x && x < f->x + f->size && y >= f->y && y < f->y + f->size) return f; } return NULL; }
static Thing *thing_at(int x, int y) { for (int i = 0; i < g.r->things; i++) if (g.r->thing[i].x == x && g.r->thing[i].y == y) return &g.r->thing[i]; return NULL; }
static void gone(Thing *t) { *t = g.r->thing[--g.r->things]; }
static int worth(Gear *q) { return q->power * 5 + q->hearts * 3 + q->mana * 2 + q->luck * 2 + q->rare; }
static void wear(Gear q) {
	Gear *old = &g.worn[q.kind]; char s[80]; stats(s, sizeof s, &q);
	if (*old->name && worth(old) >= worth(&q)) { int v = 2 + q.rare * 2; g.shards += v; say(rarity[q.rare], "[%s] is not better than yours: %d shards.", q.name, v); return; }
	*old = q; say(rarity[q.rare], "[%s] %s", q.name, s); g.hp = MIN(g.hp + 2 * q.hearts, hearts());
}
static bool take(Thing *t) {   /* true when it was more than a step */
	enum thing k = t->t; if (k == OPENED) return false;
	if (t->price > 0 && k != CHEST) { if (g.shards < t->price) { say(th.dim, "\"%d shards, friend.\"", t->price); return true; } g.shards -= t->price; t->price = 0; say(th.dim, "\"A pleasure.\""); }
	switch (k) {
	case HEART: if (g.hp >= hearts()) return false; g.hp = MIN(hearts(), g.hp + 2); say(0xff8a9a, "Warm. One heart back."); break;
	case SHARD: { int n = 1 + rnd(3) + g.floor; g.shards += n; say(0x7fe8ff, "%d shard%s.", n, n > 1 ? "s" : ""); break; }
	case BOMB: g.bombs++; say(th.text, "A bomb. Cracked walls do not like these (b)."); break; case POTION: g.potions++; say(0xf08fb4, "A potion (h drinks it)."); break; case STAR: g.mana = MIN(manas(), g.mana + 3); say(0x6fa8ff, "Mana!"); break;
	case KEY: g.keys++; say(0xf3cf5c, "You got a small key!"); break; case GREATKEY: g.great = true; say(0xffd36a, "You got the great key! It hums towards a red door."); break;
	case GEAR: { Gear q = t->g; gone(t); wear(q); return true; }
	case BOOK: { int left[3], n = 0; for (int i = 0; i < 3; i++) if (!(g.spells >> i & 1)) left[n++] = i; if (n) { int s = left[rnd(n)]; g.spells |= 1 << s; g.maxmana++; g.mana = manas(); say(SPELLC[s], "You learned %s! Key %d.", SPELL_[s], s + 1); } else { g.maxmana += 2; g.mana = manas(); say(0x6fa8ff, "Your mana deepens."); } break; }
	case CHEST: { int p = t->price; t->t = OPENED; t->price = 0; if (p < 0) { int x = t->x, y = t->y; gone(t); add_foe(g.r, MIMIC, x, y); g.r->clear = false; g.r->what = FIGHT; say(0xff8a6a, "The chest has teeth!"); return true; } spark(t->x, t->y, 0xffe07a, '*'); if (p == 5) { g.max += 2; g.hp = hearts(); say(0xff8a9a, "A new heart, and all of them full."); } Gear q = forge((p == 5 ? 5 : 2) + g.floor * 2); wear(q); return true; }
	case WELL: if (g.hp < hearts() || g.mana < manas()) { g.hp = hearts(); g.mana = manas(); say(0x7fe8ff, "The spring sings. Everything is whole again."); for (int i = -1; i < 2; i++) for (int j = -1; j < 2; j++) spark(t->x + i, t->y + j, 0x7fe8ff, '*'); } else say(0x7fe8ff, "Cold, and very clear."); return true;
	case KEEPER: { static const char *L[] = { "\"Mind the third step. There is no third step.\"", "\"Everything must go. Including me, come spring.\"", "\"No refunds below ground.\"", "\"If a chest smiles at you, do not smile back.\"" }; say(th.dim, "%s", L[rnd(4)]); return true; }
	case STAIRS: if (g.floor == 2) { g.won = g.over = true; return true; } g.floor++; g.hp = MIN(hearts(), g.hp + 2); make_floor(); say(th.accent, "You go deeper: %s.", FLOOR_[g.floor]); return true;
	default: return true;
	}
	gone(t); return false;
}
static void enter(int d) {
	Room *from = g.r; g.gx += DX[d]; g.gy += DY[d]; g.r = &g.room[g.gy][g.gx]; memset(g.glow, 0, sizeof g.glow);
	for (int i = 0; i < from->things; i++) if (from->thing[i].t == LIT) from->thing[i--] = from->thing[--from->things];
	if ((bot < 0 || watch) && motion() && W >= VW && H >= VH + 6) for (double a = now();;) { float v = ease((now() - a) / .26); wipe(); draw_room(from, -DX[d] * v * VW, -DY[d] * v * VH, false); draw_room(g.r, DX[d] * (1 - v) * VW, DY[d] * (1 - v) * VH, false); hud(); if (W >= 84) side(); show(); if (v >= 1) break; usleep(14000); }
	g.x = d == E ? 0 : d == WEST ? RW - 1 : 6; g.y = d == S ? 0 : d == N ? RH - 1 : 3; bool first = !g.r->seen; g.r->seen = true;
	if (!foe_free(g.r, g.x, g.y, 0, NULL)) {} Foe *f = foe_at(g.x, g.y); if (f) { f->x = 6; f->y = 3; }
	if (first) switch (g.r->what) { case BOSS: say(0xff6a5a, "%s has been expecting you.", LORD_[g.floor]); break; case SPRING: say(0x7fe8ff, "Water, singing to itself."); break; case SHOP: say(0xf3cf5c, "\"Welcome, welcome! Mind the dust.\""); break; default: if (g.r->trap && !g.r->clear) say(0xff8a6a, "The doors fall shut behind you!"); }
}
static bool walk(int d) {
	g.dir = d; int x = g.x + DX[d], y = g.y + DY[d];
	if (!inside(x, y)) {
		bool at = (d == N || d == S) ? g.x == 6 : g.y == 3; int k = g.r->door[d]; if (!at || !k) return false;
		if (g.r->trap && !g.r->clear) { say(th.dim, "Shut, until the room is quiet."); return false; }
		if (k == CRACKED) { say(th.dim, "The wall is cracked here. It sounds hollow."); return false; }
		if (k == LOCKED) { if (!g.keys) { say(0xe8b84a, "Locked. There must be a small key."); return false; } g.keys--; connect(g.gx, g.gy, d, OPEN); say(0xf3cf5c, "Click. The lock falls open."); return true; }
		if (k == GREAT) { if (!g.great) { say(0xff8a6a, "A red door with a great lock. Something breathes behind it."); return false; } connect(g.gx, g.gy, d, OPEN); say(0xffd36a, "The great key turns."); return true; }
		enter(d); return false;
	}
	Foe *f = foe_at(x, y); if (f) { hit(f, power(), false); return true; }
	int k = g.r->tile[y][x]; if (k == HOLE) { say(th.dim, "It is a long way down."); return false; }
	if (k != FLOOR) return false;
	Thing *t = thing_at(x, y); if (t) { enum thing q = t->t; if (q == CHEST || q == OPENED || q == WELL || q == KEEPER || q == LIT || t->price > 0 || q == STAIRS) { return take(t); } }
	g.x = x; g.y = y; step_x = DX[d]; step_y = DY[d]; if (t) take(t); return true;
}
static bool sword(void) {
	int x = g.x + DX[g.dir], y = g.y + DY[g.dir]; spark(x, y, 0xe8f0ff, "|-|-"[g.dir]); Foe *f = foe_at(x, y); if (f) hit(f, power(), false);
	if (g.hp >= hearts() && !f) for (int i = 1; i < RW; i++) {   /* with every heart full, it flies */
		x = g.x + DX[g.dir] * i; y = g.y + DY[g.dir] * i; if (!inside(x, y) || g.r->tile[y][x] == ROCK || g.r->tile[y][x] == POST) break;
		spark(x, y, 0xbfe8ff, g.dir & 1 ? 0x2500 : 0x2502); if ((f = foe_at(x, y))) { hit(f, MAX(1, power() / 2 + power() % 2), false); break; } }
	return true;
}
static bool spell(int s) {
	static const int COST[] = { 2, 3, 2 }; if (!(g.spells >> s & 1)) { say(th.dim, "You have not learned that yet."); return false; } if (g.mana < COST[s]) { say(0x6fa8ff, "Not enough mana."); return false; }
	if (s == 0) { for (int i = 1; i < RW; i++) { int x = g.x + DX[g.dir] * i, y = g.y + DY[g.dir] * i; if (!inside(x, y) || g.r->tile[y][x] == ROCK || g.r->tile[y][x] == POST) break; spark(x, y, i & 1 ? 0xff9a3c : 0xffd06a, '*'); Foe *f = foe_at(x, y); if (f) { hit(f, 2 + power(), true); break; } } say(SPELLC[0], "Firebolt!"); }
	else if (s == 1) { for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) if (inside(g.x + i, g.y + j)) spark(g.x + i, g.y + j, 0x9fe0ff, (i + j) & 1 ? '*' : '+'); say(SPELLC[1], "The air freezes."); for (int i = g.r->foes - 1; i >= 0; i--) { Foe *f = &g.r->foe[i]; if (abs(f->x - g.x) <= 2 && abs(f->y - g.y) <= 2) { f->ice = f->k == LORD ? 1 : 3; hit(f, 1, true); if (g.r->foes < i) break; } } }
	else { int bx = g.x, by = g.y; for (int i = 1; i <= 4; i++) { int x = g.x + DX[g.dir] * i, y = g.y + DY[g.dir] * i; if (!inside(x, y)) break; if (g.r->tile[y][x] == FLOOR && !foe_at(x, y) && !thing_at(x, y)) { bx = x; by = y; } } if (bx == g.x && by == g.y) return false; spark(g.x, g.y, SPELLC[2], '*'); g.x = bx; g.y = by; spark(bx, by, SPELLC[2], '*'); say(SPELLC[2], "Blink."); }
	g.mana -= COST[s]; return true;
}
static void burst(int cx, int cy) {
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { int x = cx + i, y = cy + j; if (!inside(x, y)) continue; spark(x, y, 0xffa040, '#'); if (g.r->tile[y][x] == ROCK) g.r->tile[y][x] = FLOOR; Foe *f = foe_at(x, y); if (f && !f->hurt) hit(f, 4 + g.floor, true); if (x == g.x && y == g.y) wound(1, "Your own bomb"); }
	for (int d = 0; d < 4; d++) { int x = d == E ? RW - 1 : d == WEST ? 0 : 6, y = d == S ? RH - 1 : d == N ? 0 : 3; if (g.r->door[d] == CRACKED && abs(x - cx) <= 1 && abs(y - cy) <= 1) { connect(g.gx, g.gy, d, OPEN); say(0xffd36a, "The wall gives way. A secret passage!"); } }
}
static void distances(int m[RH][RW], int x, int y) {
	memset(m, 9, RH * RW * sizeof(int)); int q[RW * RH], a = 0, b = 0; m[y][x] = 0; q[b++] = y * RW + x;
	while (a < b) { int i = q[a] % RW, j = q[a++] / RW; for (int d = 0; d < 4; d++) { int u = i + DX[d], v = j + DY[d]; if (inside(u, v) && m[v][u] > 9999 && g.r->tile[v][u] == FLOOR) { Thing *t = thing_at(u, v); if (t && (t->price > 0 || t->t == CHEST || t->t == OPENED || t->t == WELL || t->t == KEEPER)) continue; m[v][u] = m[j][i] + 1; q[b++] = v * RW + u; } } }
}
static bool step(Foe *f, int m[RH][RW], int how) {   /* how: 1 closer, 0 anywhere, -1 away */
	int best = -1, v = 1 << 30, s = rnd(4); for (int k = 0; k < 4; k++) { int d = (k + s) & 3, x = f->x + DX[d], y = f->y + DY[d]; if (!foe_free(g.r, x, y, f->size, f) || g.glow[y][x] == 1) continue; int w = how * m[y][x]; if (!how) w = rnd(100); if (w < v) { v = w; best = d; } }
	if (best < 0) return false;
	f->x += DX[best]; f->y += DY[best]; f->dir = best; return true;
}
static void mark(int x, int y, int turns) { if (inside(x, y) && g.r->tile[y][x] != ROCK && g.r->tile[y][x] != POST) g.glow[y][x] = g.glow[y][x] ? MIN(g.glow[y][x], turns) : turns; }
static bool touching(Foe *f) { for (int j = 0; j < f->size; j++) for (int i = 0; i < f->size; i++) if (abs(f->x + i - g.x) + abs(f->y + j - g.y) == 1) return true; return false; }
static void lord(Foe *f, int m[RH][RW]) {
	bool half = f->hp * 2 < f->max; g.says = NULL; bool busy = false; for (int j = 0; j < RH; j++) for (int i = 0; i < RW; i++) busy |= g.glow[j][i] > 0;
	if (touching(f) && !busy && !rnd(3)) { wound(1 + (g.floor > 1), LORD_[g.floor]); return; }
	if (++f->wait % (half ? 3 : 4) || busy) { if (rnd(2)) step(f, m, 1); return; }
	int kind = rnd(3);
	if (g.floor == 0) { if (kind == 0 && g.r->foes < 5) { g.says = "Little Ones"; for (int k = 0; k < 2; k++) for (int tries = 0; tries < 30; tries++) { int x = rnd(RW), y = rnd(RH); if (foe_free(g.r, x, y, 1, NULL) && abs(x - g.x) + abs(y - g.y) > 2) { add_foe(g.r, SLIME, x, y); spark(x, y, 0xa8d878, '*'); break; } } } else { g.says = "Falling Moss"; for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) mark(g.x + i, g.y + j, 2); if (half) for (int k = 0; k < 8; k++) mark(rnd(RW), rnd(RH), 2); } }
	else if (g.floor == 1) { if (kind < 2) { g.says = "Crossed Flames"; for (int i = 0; i < RW; i++) mark(i, g.y, 2); for (int j = 0; j < RH; j++) mark(g.x, j, 2); } else { g.says = "Rain of Wax"; for (int k = 0; k < 22 + 8 * half; k++) mark(rnd(RW), rnd(RH), 2); } }
	else { if (kind == 0) { g.says = "Half the World"; bool left = g.x < RW / 2; for (int j = 0; j < RH; j++) for (int i = 0; i < RW; i++) if ((i < RW / 2 + 1) == left || i == RW / 2) mark(i, j, 3); } else if (kind == 1) { g.says = "Every Second Stone"; int o = (g.x + g.y) & 1; for (int j = 0; j < RH; j++) for (int i = 0; i < RW; i++) if (((i + j) & 1) == o) mark(i, j, 2); } else if (g.r->foes < 4) { g.says = "Old Friends"; for (int k = 0; k < 2; k++) for (int tries = 0; tries < 30; tries++) { int x = rnd(RW), y = rnd(RH); if (foe_free(g.r, x, y, 1, NULL) && abs(x - g.x) + abs(y - g.y) > 2) { add_foe(g.r, BONES, x, y); spark(x, y, 0xf4efe2, '*'); break; } } } else { g.says = "Hollow Breath"; for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) mark(g.x + i, g.y + j, 3); } }
}
static void others(void) {
	g.turn++; if (g.turn % (!strcmp(g.call, "mage") ? 5 : 7) == 0) g.mana = MIN(manas(), g.mana + 1);
	for (int i = 0; i < g.r->things; i++) { Thing *t = &g.r->thing[i]; if (t->t == LIT && --t->fuse <= 0) { int x = t->x, y = t->y; gone(t); i--; burst(x, y); } }
	bool hot = false; for (int j = 0; j < RH; j++) for (int i = 0; i < RW; i++) if (g.glow[j][i] && !--g.glow[j][i]) { spark(i, j, 0xff7030, '^'); hot |= i == g.x && j == g.y; }
	if (hot) wound(1 + g.floor / 2, "The burning floor");
	int m[RH][RW]; distances(m, g.x, g.y); int n = g.r->foes; char by[40];
	for (int i = 0; i < MIN(n, g.r->foes) && !g.over; i++) {
		Foe *f = &g.r->foe[i]; if (f->ice) { f->ice--; continue; }
		int dmg = 1 + (g.floor == 2 && f->k != BAT && f->k != SLIME); f->wait++; bool near = touching(f);
		switch (f->k) {
		case SLIME: if (near && f->wait % 2) wound(1, "The slime"); else if (f->wait % 2) step(f, m, rnd(3) ? 1 : 0); break;
		case BAT: if (near && !rnd(2)) wound(1, "The bat"); else { step(f, m, rnd(2)); step(f, m, 0); } break;
		case BONES: if (near) { if (f->wait % 2) wound(dmg, "The skeleton"); } else if (f->wait % 3) step(f, m, 1); break;
		case SPIDER: if (near) { if (rnd(3)) wound(1, "The spider"); } else if (f->wait % 4 < 2) { step(f, m, 1); if (!touching(f)) step(f, m, 1); } break;
		case KNIGHT: f->guard = f->wait % 3 != 0; if (near) { if (!f->guard) wound(dmg, "The knight"); } else if (f->wait % 2) step(f, m, 1); break;
		case MIMIC: if (near) { if (rnd(3)) wound(dmg, "The chest"); } else step(f, m, 1); break;
		case IMP: { bool line = f->x == g.x || f->y == g.y; if (line && f->wait % 3 == 0) { int dx = (g.x > f->x) - (g.x < f->x), dy = (g.y > f->y) - (g.y < f->y); for (int k = 1; k < RW; k++) { int x = f->x + dx * k, y = f->y + dy * k; if (!inside(x, y) || g.r->tile[y][x] == ROCK || g.r->tile[y][x] == POST) break; mark(x, y, 2); } snprintf(by, sizeof by, "The imp draws a line in the air."); say(0xc08bff, "%s", by); } else if (near) step(f, m, -1); else if (f->wait % 2) step(f, m, line ? 0 : 1); break; }
		case LORD: lord(f, m); break;
		}
	}
	check_clear();
}

/* ================ somebody who plays by itself, for the tests */
static int bot_key(void) {
	static int stuck; if (++stuck > 40) { stuck = 0; return (int[]){ K_UP, K_DOWN, K_LEFT, K_RIGHT, ' ', 'b', '1', '2', '3', 'h' }[rnd(10)]; }
	if (g.hp <= 2 && g.potions) return 'h';
	if (!rnd(9)) return (int[]){ K_UP, K_DOWN, K_LEFT, K_RIGHT, ' ', 'b', '1', '2', '3', 'm' }[rnd(10)];
	static const int KEY_[] = { K_UP, K_RIGHT, K_DOWN, K_LEFT }; int m[RH][RW], tx = -1, ty = -1, best = 1 << 28; distances(m, g.x, g.y);
	#define AIM(X, Y) do { int v = 1 << 28; if (m[Y][X] < 9999) v = m[Y][X]; else for (int d_ = 0; d_ < 4; d_++) { int u_ = (X) + DX[d_], w_ = (Y) + DY[d_]; if (inside(u_, w_) && m[w_][u_] < 9999) v = MIN(v, m[w_][u_] + 1); } if (v < best) { best = v; tx = X; ty = Y; } } while (0)
	for (int i = 0; i < g.r->foes; i++) for (int a = 0; a < g.r->foe[i].size * g.r->foe[i].size; a++) AIM(g.r->foe[i].x + a % g.r->foe[i].size, g.r->foe[i].y + a / g.r->foe[i].size);
	if (tx < 0) for (int i = 0; i < g.r->things; i++) { Thing *t = &g.r->thing[i]; if (t->t == OPENED || t->t == KEEPER || t->t == LIT || t->price > g.shards || (t->t == HEART && g.hp >= hearts()) || (t->t == WELL && g.hp >= hearts()) || (t->t == STAIRS && g.r->things > 1 && rnd(4) && best < 9999)) continue; AIM(t->x, t->y); }
	if (tx < 0) {   /* the nearest room that is new, by doors that open */
		int from[GH][GW], q[20], a = 0, b = 0, goal = -1; memset(from, -1, sizeof from); from[g.gy][g.gx] = 9; q[b++] = g.gy * GW + g.gx;
		while (a < b && goal < 0) { int c = q[a++], x = c % GW, y = c / GW; bool left = false; for (int i = 0; i < g.room[y][x].things; i++) { int t = g.room[y][x].thing[i].t; left |= a > 1 && (t == KEY || t == GREATKEY || t == STAIRS || t == BOOK); }
			if (!g.room[y][x].seen || left) { goal = c; break; } for (int d = 0; d < 4; d++) { int k = g.room[y][x].door[d]; if (!k || k == CRACKED || (k == LOCKED && !g.keys) || (k == GREAT && !g.great)) continue; int u = x + DX[d], v = y + DY[d]; if (from[v][u] < 0) { from[v][u] = d; q[b++] = v * GW + u; } } }
		if (goal < 0) return KEY_[rnd(4)];
		int x = goal % GW, y = goal / GW, d = 0; while (x != g.gx || y != g.gy) { d = from[y][x]; x -= DX[d]; y -= DY[d]; }
		tx = d == E ? RW - 1 : d == WEST ? 0 : 6; ty = d == S ? RH - 1 : d == N ? 0 : 3; if (g.x == tx && g.y == ty) return KEY_[d];
	}
	int t[RH][RW]; distances(t, tx, ty); int pick = -1, v = 1 << 28; for (int d = 0; d < 4; d++) { int x = g.x + DX[d], y = g.y + DY[d]; if (inside(x, y) && t[y][x] < v) { v = t[y][x]; pick = d; } }
	return KEY_[pick < 0 ? (int)rnd(4) : pick];
}
static int next_key(int ms) { if (watch) { int k = key(150); return k == K_ESC || k == 'q' || k == K_GONE ? K_GONE : k ? k : bot_key(); } if (bot >= 0) return bot_key(); int k = key(ms), l; while (k && k < K_SIZE && (l = key(0)) && l < K_SIZE) k = l; return k; }   /* of keys pressed too fast, the last */

static void ending(void) {
	int glints = g.won ? 6 : g.floor * 2, xp = g.kills + g.floor * 15 + (g.won ? 40 : 0); char a[4][16]; snprintf(a[0], 16, "%d", g.floor + 1); snprintf(a[1], 16, "%d", g.won); snprintf(a[2], 16, "%d", xp); snprintf(a[3], 16, "%d", glints);
	if (bot < 0 && g.kills) tell("delved", a[0], a[1], a[2], a[3], NULL);
	if (bot >= 0) return;
	settle(); double s = now();
	for (int k = 0;; k = key(50)) {
		double t = now() - s; if (t > .8 && k && k != K_SIZE) break;
		scene(); int w = 48, h = 11, x = (W - w) / 2, y = MAX(0, (H - h) / 2); rgb c = g.won ? 0xffd36a : 0xff6a5a; for (int i = 0; i < W * H; i++) { cv[i].fg = mix(0, cv[i].fg, .3f); if (cv[i].bg != NONE) cv[i].bg = mix(0, cv[i].bg, .3f); }
		frame(x, y, w, h, c, 0x0c0a10); const char *big = g.won ? "D A Y L I G H T" : "Y O U   F E L L"; bold(x + (w - wide(big)) / 2, y + 2, c, "%s", big); const char *l = g.won ? "Old Hollow sleeps, and you walk out singing." : "You wake by the fire. Somebody carried you."; text(x + (w - wide(l)) / 2, y + 4, th.text, "%s", l);
		text(x + 6, y + 6, th.dim, "Floor %d    %d foes    %d shards", g.floor + 1, g.kills, g.shards); text(x + 6, y + 7, th.spell, "+%d xp", xp); if (glints) text(x + 16, y + 7, 0xffe07a, "+%d glints", glints); if (t > .8) text(x + 6, y + 9, mix(th.bg, th.dim, .7f), "any key");
		if (g.won) for (int i = 0; i < 30; i++) { float an = i * 2.399f, r = fmodf(t * 9 + i * 3, 26); put(W / 2 + cosf(an) * r * 2, H / 2 + sinf(an) * r * .7f, i & 1 ? '*' : 0x2726, mix(0xffe07a, 0, r / 26)); }
		show();
	}
}
SPELL(delve, 300, "delve", "Into the dungeon: three floors, keys, loot and a lord on each. delve watch lets it play itself") {
	art_ = book("things/delve"); if (!art_) return 1;
	int turns = 0; if (argc > 3 && !strcmp(argv[1], "--bot")) { bot = atoi(argv[2]); turns = atoi(argv[3]); rnd_seed(bot); canvas(100, 30); g.god = said_yes(argc, argv, "--god"); } else if (!tty) return 1;
	if (said_yes(argc, argv, "watch")) { watch = true; bot = 0; turns = 1 << 30; if (argc > 2) rnd_seed(atoi(argv[2])); }
	snprintf(g.call, sizeof g.call, "%.20s", json_str(journal(), "calling", "")); t0 = now(); g.max = 6; g.maxmana = 4; g.dir = E; g.bombs = g.potions = 1;
	if (!strcmp(g.call, "mage")) g.spells = 1; else if (!strcmp(g.call, "knight")) g.max = 8; else if (!strcmp(g.call, "ranger")) g.bombs = 4; else if (!strcmp(g.call, "druid")) g.potions = 3;
	g.hp = g.max; g.mana = g.maxmana; make_floor(); say(th.dim, "Arrows to walk, or into things. Space swings the sword."); if (bot < 0 || watch) stage_full();
	for (bool ask_ = false; !g.over;) {
		if (bot >= 0 && !turns--) break;
		scene(); if (ask_) { frame(W / 2 - 17, H / 2 - 2, 34, 5, th.accent, 0x0c0a10); text(W / 2 - 13, H / 2, th.text, "Leave the dungeon?  y / n"); } show(); int k = next_key(unfocused ? 300 : 110); if (!k) continue;
		if (k == K_GONE) break;
		if (ask_) { if (k == 'y') { curtain(); puts("The dungeon will still be there. It always is."); return 0; } ask_ = false; continue; }
		if (k == K_ESC || k == 'q') { if (bot < 0) ask_ = true; continue; }
		if (W < VW || H < VH + 6) continue;
		bool turn = false; int d = k == K_UP || k == 'w' || k == 'k' ? N : k == K_RIGHT || k == 'd' || k == 'l' ? E : k == K_DOWN || k == 's' || k == 'j' ? S : k == K_LEFT || k == 'a' ? WEST : -1;
		if (d >= 0) turn = walk(d); else if (k == ' ' || k == '\n') turn = sword(); else if (k >= '1' && k <= '3') turn = spell(k - '1'); else if (k == 'm') map_open = !map_open; else if (k == '.') turn = true;
		else if (k == 'b') { int x = g.x + DX[g.dir], y = g.y + DY[g.dir]; if (!g.bombs) say(th.dim, "No bombs left."); else { if (!inside(x, y) || g.r->tile[y][x] != FLOOR || thing_at(x, y) || foe_at(x, y)) { x = g.x; y = g.y; } if (!thing_at(x, y) && g.r->things < LEN(g.r->thing)) { g.bombs--; put_thing(g.r, LIT, x, y); g.r->thing[g.r->things - 1].fuse = 3; say(0xff9a3c, "Three... two..."); turn = true; } } }
		else if (k == 'h') { if (!g.potions) say(th.dim, "No potions left."); else { g.potions--; g.hp = MIN(hearts(), g.hp + 6); say(0xf08fb4, "It tastes of cherries and thunder."); turn = true; } }
		if (g.over) break;
		check_clear(); if (turn) others(); else check_clear(); play(fxs ? 170 : 75);
	}
	if (watch) { rest(1500); curtain(); return 0; }
	if (bot >= 0) { int seen_ = 0, all = 0; for (int j = 0; j < GH; j++) for (int i = 0; i < GW; i++) { all += g.room[j][i].is; seen_ += g.room[j][i].seen; } printf("%s floor %d, %d of %d rooms, %d foes, %d turns\n", g.won ? "won" : g.over ? "fell" : "stopped", g.floor + 1, seen_, all, g.kills, g.turn); return 0; }
	ending(); curtain(); return 0;
}

/*
 * Mosslight's terminal spells: hero, camp, chest, delve and the rest. One small program, "native/realm", that
 * starts in a millisecond and leaves nothing running.
 *
 * canvas.c  a sheet of coloured letters, shown whole or in the lines below the prompt; keys
 * art.c     drawings from terminal/art, and the colours of the style
 * tome.c    reads the journal and the settings, and tells the desktop what happened
 * world.c   places made of letters: sky, hills, things that stand there, light and weather
 * Every other file is one or more spells. A spell is a function behind the word SPELL; nothing else has to know.
 */
#pragma once
#include <math.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef uint32_t rgb;                 /* 0xRRGGBB */
#define NONE 0xff000000u              /* as background: whatever the terminal has */
#define MIN(a, b) ((a) < (b) ? (a) : (b))
#define MAX(a, b) ((a) > (b) ? (a) : (b))
#define LEN(a) ((int)(sizeof(a) / sizeof(*(a))))

/* ---- spells */
struct spell { const char *name, *use, *hint; int order; int (*run)(int argc, char **argv); struct spell *next; };
extern struct spell *spells;
void spell_add(struct spell *s);
/* order: its place in the spellbook, in groups of a hundred; 0 is for spells only the prompt casts */
#define SPELL(id, ord, usage, tip) \
	static int id##_run(int argc, char **argv); \
	__attribute__((constructor)) static void id##_add(void) { \
		static struct spell s = { #id, usage, tip, ord, id##_run, NULL }; spell_add(&s); } \
	static int id##_run(__attribute__((unused)) int argc, __attribute__((unused)) char **argv)

/* ---- canvas */
typedef struct { uint32_t ch; rgb fg, bg; bool bold; } Cell;
extern int W, H;                      /* of the canvas */
extern int cols, rows;                /* of the terminal */
extern bool tty, colour;
extern Cell *cv;
void canvas(int w, int h);            /* a clean sheet */
void wipe(void);
void put(int x, int y, uint32_t ch, rgb fg);
void back(int x, int y, rgb bg);
int text(int x, int y, rgb fg, const char *fmt, ...) __attribute__((format(printf, 4, 5)));
int bold(int x, int y, rgb fg, const char *fmt, ...) __attribute__((format(printf, 4, 5)));
int centre(int y, rgb fg, const char *fmt, ...) __attribute__((format(printf, 3, 4)));
int wide(const char *s);              /* how many columns it takes */
int para(int x, int y, int w, rgb fg, const char *s); /* wrapped; how many lines */
void frame(int x, int y, int w, int h, rgb line, rgb fill);
void gauge(int x, int y, int w, float v, rgb full, rgb empty); /* a bar, v from 0 to 1 */
void print_canvas(void);              /* once, as ordinary lines */
void stage_full(void);                /* the whole window, until curtain() */
void stage_here(void);                /* H lines below the cursor; they stay */
bool anew(void);                      /* stage_here(): has the window changed? then the lines are gone; begin again */
void show(void);
void curtain(void);
extern bool resized, unfocused;

enum { K_NONE = 0, K_ESC = 27, K_UP = 0x110000, K_DOWN, K_LEFT, K_RIGHT, K_SIZE, K_GONE };
int key(int ms);                      /* waits at most that long */
bool typed(void);                     /* is somebody typing? leaves the letters for the shell */
void rest(int ms);                    /* waits; a key cuts it short but is not taken */
bool use_terminal(int *was);          /* standard output is caught by the shell: draw on the terminal itself */
void settle(void);                    /* forgets keys that were pressed too early */
double now(void);

/* ---- colours */
rgb mix(rgb a, rgb b, float t);
rgb scale(rgb c, float r, float g, float b);
rgb dimmed(rgb c, float f);
extern struct theme { rgb accent, accent2, edge, dim, text, danger, bg, spell; } th;
extern char world_name[96], sky_time[12]; /* where we are; bin/mosslight-theme tells us in term.env */
bool world_is(const char *tags);      /* whether it is a place like that: "cave cold" is either */
extern const rgb rarity[6];           /* poor, common, uncommon, rare, epic, legendary */
extern const char *const rarity_name[6];

/* ---- drawings: see terminal/art/README.md */
typedef struct { uint32_t ch; rgb col; uint8_t kind; } Dot; /* kind: 0 lit by its surroundings, 1 gives light */
typedef struct { char name[32]; int w, h; Dot *d; } Art;
typedef struct { char *head; Art *art; int n; } Book;
Book *book(const char *path);         /* "things/fish"; NULL if there is none */
Book *world_letters(void);            /* what stands in this world, or in any place when it has no drawings */
const char *head(Book *b, const char *key, const char *otherwise);
Art *pose(Book *b, const char *name); /* NULL if there is none */
void stamp(Art *a, int x, int y, bool flip, float light);
uint32_t turned(uint32_t ch);          /* the letter that looks like it in a mirror */
rgb ink(const char *word, rgb otherwise); /* "#aabbcc", or a letter of the palette */
char **list_art(const char *folder, int *n);

/* ---- what the desktop knows */
typedef struct Json { char *key, *str; double num; char type; struct Json *kid, *next; } Json; /* type: { [ " n t f 0 */
Json *json_read(const char *path);
Json *json_parse(const char *s);
Json *json_get(Json *j, const char *key);
double json_num(Json *j, const char *key, double otherwise);
const char *json_str(Json *j, const char *key, const char *otherwise);
int json_len(Json *j);
Json *journal(void);
Json *settings(void);
bool setting(const char *key, bool otherwise);
int hero_level(int *into, int *of);   /* level, and how far into it */
const char *hero_rank(int level);
const char *hero_name(void);
const char *companion(char *name, size_t n); /* its id; name gets what it is called */
void tell(const char *call, ...);     /* tell the desktop; ends with NULL. Does not wait */
bool ask(char *out, size_t n, const char *call, ...); /* ask it something; ends with NULL */
extern char root_dir[], home_dir[];
void data_file(char *out, size_t n, const char *name);  /* in ~/.local/share/mosslight */

/* ---- worlds */
typedef struct { float x, y, power, phase; rgb col; } Lamp;
typedef struct { float x, y, vx, vy, age; } Mote;
typedef struct { Art *art; int x, y; bool flip; } Guest;
typedef struct {
	Book *b; int w, h, ground, lamps, motes, sky; float amb[3]; rgb top, low; bool night;
	Dot *base; rgb *behind; float *light; Lamp lamp[64]; Mote mote[90]; char air[16]; int mark_x, mark_w;
	Guest guest[8]; int guests;           /* who comes and goes: set these before each world_draw() */
} World;
World *world_make(int w, int h, int ground, unsigned seed);
void world_draw(World *o, double t, float lit); /* lit: 0 dark .. 1 as it is */
void world_step(World *o, float dt);
extern int world_clearing;            /* set before world_make(): so much room left and right of the middle */
void world_free(World *o);
Lamp *lamp(World *o, float x, float y, rgb c, float power);
int day_phase(void);                  /* 0 night, 1 dawn, 2 day, 3 dusk */
typedef struct { float heat[8][15]; double at; } Fire;
void fire_draw(Fire *f, int x, int y, double t); /* (x, y): the middle of its lowest row */

/* ---- small things */
const char *size_of(double bytes);
const char *ago(double when);         /* "3 days ago" */
unsigned rnd(unsigned n);             /* 0 .. n - 1 */
float rndf(void);
void rnd_seed(unsigned s);
float ease(float t);                  /* 0..1, slow at both ends */
bool motion(void);                    /* may things move? */
void clean(char *out, size_t n, const char *in); /* names of files may hold anything: nothing that could command the terminal */
bool said_yes(int argc, char **argv, const char *flag);

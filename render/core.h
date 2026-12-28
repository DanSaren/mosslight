// What scene.c draws with: a small distance-field ray marcher. All shapes are original.
#include "shapes.h"
// materials
enum { GROUND=1, ROCK, WALL, WOOD, ROOF, LEAF, BARK, METAL, CLOTH, GLOW, WATER, SNOW, GOLD, FLESH, STRIPE, SAND, CRYSTAL, LAVA, PLAIN, FUR };
typedef struct { float d; int m; v3 c; } hit;           // distance, material, tint
static inline void un(hit*h,float d,int m,v3 c){ if(d<h->d){h->d=d;h->m=m;h->c=c;} }
typedef struct { v3 p, c; float k; int flame; } lamp;     // flame: 0 = light only, 1 = fire, 2 = steady glow
typedef struct { v3 eye, at; float fov; v3 sun, sunc, amb, fog, zen, hor; float fogd, far, stars, moon, clouds, expo, shafts; int phase, indoors, water; lamp l[40]; int nl; } scene;
static scene S;
static void lampat(v3 p,v3 c,float k,int f){ if(S.nl<40) S.l[S.nl++]=(lamp){p,c,k,f}; }
#define HEX(h) V(powf(((h)>>16&255)/255.f,2.2f),powf(((h)>>8&255)/255.f,2.2f),powf(((h)&255)/255.f,2.2f))

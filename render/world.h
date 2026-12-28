// What a place is made of. A file in worlds/ describes one: its shapes (map), what stands close to the eye (front), and its
// light, sky and plants (look). worlds.c builds it in three dimensions, so that perspective and light are right, and then
// paints it with brushes, leaves, blades of grass and ink. Nothing has to be registered: WORLD(...) does that.
#pragma once
#include "shapes.h"
#define RGB(h) V(((h)>>16&255)/255.f,((h)>>8&255)/255.f,((h)&255)/255.f)
enum { DAWN, DAY, DUSK, NIGHT };

// ---- materials: how a surface is patterned, lit and painted
enum { NONE, GRASS, PATH, ROCK, BRICK, PLANK, TILES, LEAVES, NEEDLES, BARK, METAL, GOLD, CLOTH, GLOW, WINDOW, WATER, SNOW, SAND, CRYSTAL, LAVA, PLAIN, FLAG };
typedef struct { float d; int m; v3 c, q; } Hit;      // distance, material, colour, and the point as the thing itself sees it
static inline void un(Hit*o,float d,int m,v3 c,v3 q){ if(d<o->d) *o=(Hit){d,m,c,q}; }
// skip what is inside when the point is far from it: b is the distance to a simple shape around it all
#define AWAY(b,room) do{ float b_=(b); if(b_>(room)){ if(b_<o->d) o->d=b_; return; } }while(0)

// what a plant is: PUFF a giant dandelion's head, MOTES a cloud of small lights; len is how far the thing reaches
// ---- light, air and sky
typedef struct { v3 p,c; float reach,power; int kind,front; } Lamp;                   // kind: 0 only light, 1 fire, 2 steady; 1 and 2 breathe on the desktop
typedef struct { float x,y,w,h; int seed; float soft; } Cloud;            // in heights of the picture; y: its flat underside
typedef struct { int kind; float y,amp,freq; int seed; v3 light,dark,mist; float snow; } Ridge;
enum { PEAKS, HILLS, PINES, TREES, DUNES };                               // kinds of ridges, painted from the first to the last
typedef struct { int kind; v3 p; float size; v3 c; int seed; float len; int front; } Plant;
enum { FERN, REEDS, FLOWERS, VINE, KELP, FLAME, SMOKE, BIRD, TUFT, STARS, PUFF, MOTES };
typedef struct {
  v3 eye,at; float lift;                                                  // lift: how much higher everything in front stands
  float fov,far; int phase; float night;                       // night: how much lamps count, 0..1
  v3 sun,light,shade; float rim;
  v3 fog; float fogd,mist,misty;                                          // mist: how thick close to the ground, misty: how high
  v3 sky[4]; float sunx,suny,sunr; v3 disc,halo; int moon; float stars,aurora,wisps; v3 cloud[3];
  Cloud cl[24]; int clouds; Ridge ridge[10]; int ridges;
  float shafts; v3 shaftc;
  Lamp lamp[48]; int lamps; Plant plant[220]; int plants;
  float grass,lush; v3 bloom[4]; int blooms; float flowery;               // height of the grass, how much of it, and flowers in it
  float leaf,snow,ink,sat,contrast,vignette,glow;
} Look;
extern Look L;
extern _Thread_local int dry;                                             // worlds.c asks what else there is than water
static inline void water(Hit*o,v3 p,float y,v3 c){ if(!dry) un(o,p.y-y,WATER,c,p); }
void lamp(v3 p,v3 c,float reach,float power,int kind);
void front_lamp(v3 p,v3 c,float reach,float power,int kind);
void plant(int kind,v3 p,float size,v3 c,int seed,float len);
void front_plant(int kind,v3 p,float size,v3 c,int seed,float len);
void cloud(float x,float y,float w,float h,int seed,float soft);
void ridge(int kind,float y,float amp,float freq,int seed,v3 light,v3 dark,v3 mist,float snow);
v3 moonface(float x,float y,v3 c); float heap(Cloud*k,float x,float y,v3*c); // for what a world paints behind itself: a second moon, a cloud
void indoors(v3 dark,v3 light,v3 shade);                                  // no sky and no hours

float cells(v3 p,int*id);                                                 // nearest of scattered points: how far from the edge between two
typedef struct World { const char*id; int inside; void (*look)(void); void (*map)(v3,Hit*); void (*front)(v3,Hit*); int (*behind)(float x,float y,v3*c); struct World*next; } World;
void world_add(World*w);
// inside: a place without a sky is painted once instead of for four times of the day
#define WORLD(name,inside_,look_,map_,front_,behind_) __attribute__((constructor)) static void name##_add(void){ static World w={#name,inside_,look_,map_,front_,behind_,0}; world_add(&w); }

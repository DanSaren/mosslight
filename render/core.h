// Mosslight scene renderer: a small distance-field ray marcher. All scenes are original.
#include <math.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <zlib.h>
typedef struct { float x, y, z; } v3;
#define V(a,b,c) ((v3){(a),(b),(c)})
static inline v3 add(v3 a, v3 b){return V(a.x+b.x,a.y+b.y,a.z+b.z);} static inline v3 sub(v3 a, v3 b){return V(a.x-b.x,a.y-b.y,a.z-b.z);}
static inline v3 mul(v3 a, float k){return V(a.x*k,a.y*k,a.z*k);} static inline v3 had(v3 a, v3 b){return V(a.x*b.x,a.y*b.y,a.z*b.z);}
static inline float dot(v3 a, v3 b){return a.x*b.x+a.y*b.y+a.z*b.z;} static inline float len(v3 a){return sqrtf(dot(a,a));} static inline v3 nrm(v3 a){return mul(a,1/(len(a)+1e-9f));}
static inline v3 cross(v3 a, v3 b){return V(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x);} static inline v3 mix3(v3 a, v3 b, float t){return add(a,mul(sub(b,a),t));}
static inline float mn(float a,float b){return a<b?a:b;} static inline float mx(float a,float b){return a>b?a:b;} static inline float cl(float x,float a,float b){return mn(mx(x,a),b);} static inline float sat(float x){return cl(x,0,1);}
static inline float mixf(float a,float b,float t){return a+(b-a)*t;} static inline float sst(float a,float b,float x){float t=sat((x-a)/(b-a));return t*t*(3-2*t);} static inline float fr(float x){return x-floorf(x);}
static inline float h1(int n){uint32_t x=(uint32_t)n*747796405u+2891336453u;x=((x>>((x>>28)+4))^x)*277803737u;x=(x>>22)^x;return x*2.3283064e-10f;}
static inline float h2(int x,int y){return h1(x*73856093^y*19349663);} static inline float h3(int x,int y,int z){return h1(x*73856093^y*19349663^z*83492791);}
static float n2(float x,float y){int i=floorf(x),j=floorf(y);float u=x-i,v=y-j;u=u*u*(3-2*u);v=v*v*(3-2*v);return mixf(mixf(h2(i,j),h2(i+1,j),u),mixf(h2(i,j+1),h2(i+1,j+1),u),v);}
static float n3(v3 p){int i=floorf(p.x),j=floorf(p.y),k=floorf(p.z);float u=p.x-i,v=p.y-j,w=p.z-k;u=u*u*(3-2*u);v=v*v*(3-2*v);w=w*w*(3-2*w);
 return mixf(mixf(mixf(h3(i,j,k),h3(i+1,j,k),u),mixf(h3(i,j+1,k),h3(i+1,j+1,k),u),v),mixf(mixf(h3(i,j,k+1),h3(i+1,j,k+1),u),mixf(h3(i,j+1,k+1),h3(i+1,j+1,k+1),u),v),w);}
static float fbm2(float x,float y,int o){float s=0,a=.5f;while(o--){s+=a*n2(x,y);float t=x*1.6f+y*1.2f;y=y*1.6f-x*1.2f+3.7f;x=t;a*=.5f;}return s;}
static float fbm3(v3 p,int o){float s=0,a=.5f;while(o--){s+=a*n3(p);p=V(p.x*2.03f+1.7f,p.y*2.03f+9.2f,p.z*2.03f+3.1f);a*=.5f;}return s;}
static float ridge2(float x,float y,int o){float s=0,a=.5f,w=1;while(o--){float n=1-fabsf(2*n2(x,y)-1);n*=n*w;w=sat(n*2);s+=a*n;float t=x*1.6f+y*1.2f;y=y*1.6f-x*1.2f+5.1f;x=t;a*=.5f;}return s;}
// shapes
static inline float sph(v3 p,float r){return len(p)-r;} static inline float box(v3 p,float x,float y,float z){float a=fabsf(p.x)-x,b=fabsf(p.y)-y,c=fabsf(p.z)-z;return len(V(mx(a,0),mx(b,0),mx(c,0)))+mn(mx(a,mx(b,c)),0);}
static inline float cyl(v3 p,float r,float h){float d=hypotf(p.x,p.z)-r,e=fabsf(p.y)-h;return mn(mx(d,e),0)+hypotf(mx(d,0),mx(e,0));}
static inline float cone(v3 p,float r1,float r2,float h){float q=hypotf(p.x,p.z),t=sat((p.y+h)/(2*h));float d=(q-mixf(r1,r2,t))*(2*h/hypotf(2*h,r1-r2)),e=fabsf(p.y)-h;return mn(mx(d,e),0)+hypotf(mx(d,0),mx(e,0));}
static inline float cap(v3 p,v3 a,v3 b,float r1,float r2){v3 pa=sub(p,a),ba=sub(b,a);float t=sat(dot(pa,ba)/dot(ba,ba));return len(sub(pa,mul(ba,t)))-mixf(r1,r2,t);}
static inline float torus(v3 p,float R,float r){return hypotf(hypotf(p.x,p.z)-R,p.y)-r;} static inline float ellip(v3 p,float a,float b,float c){float k0=len(V(p.x/a,p.y/b,p.z/c)),k1=len(V(p.x/(a*a),p.y/(b*b),p.z/(c*c)));return k0*(k0-1)/(k1+1e-6f);}
static inline float smin(float a,float b,float k){float h=mx(k-fabsf(a-b),0)/k;return mn(a,b)-h*h*k*.25f;}
static inline v3 ry(v3 p,float a){float c=cosf(a),s=sinf(a);return V(c*p.x+s*p.z,p.y,c*p.z-s*p.x);} static inline v3 rz(v3 p,float a){float c=cosf(a),s=sinf(a);return V(c*p.x+s*p.y,c*p.y-s*p.x,p.z);} static inline v3 rx(v3 p,float a){float c=cosf(a),s=sinf(a);return V(p.x,c*p.y+s*p.z,c*p.z-s*p.y);}
// materials
enum { GROUND=1, ROCK, WALL, WOOD, ROOF, LEAF, BARK, METAL, CLOTH, GLOW, WATER, SNOW, GOLD, FLESH, STRIPE, SAND, CRYSTAL, LAVA, PLAIN, FUR };
typedef struct { float d; int m; v3 c; } hit;           // distance, material, tint
static inline void un(hit*h,float d,int m,v3 c){ if(d<h->d){h->d=d;h->m=m;h->c=c;} }
typedef struct { v3 p, c; float k; int flame; } lamp;     // flame: 0 = light only, 1 = fire, 2 = steady glow
typedef struct { v3 eye, at; float fov; v3 sun, sunc, amb, fog, zen, hor; float fogd, far, stars, moon, clouds, expo, shafts; int phase, indoors, water; lamp l[40]; int nl; } scene;
static scene S;
static void lampat(v3 p,v3 c,float k,int f){ if(S.nl<40) S.l[S.nl++]=(lamp){p,c,k,f}; }
#define HEX(h) V(powf(((h)>>16&255)/255.f,2.2f),powf(((h)>>8&255)/255.f,2.2f),powf(((h)&255)/255.f,2.2f))

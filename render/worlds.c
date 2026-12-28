// Paints the places of Mosslight. Every world is a file in worlds/; world.h says what they are made of.
//   native/worlds                        lists them
//   native/worlds ID W H FOLDER [PHASE]  writes PHASE.jpg, PHASE-front.png (what stands before the companions) and PHASE.json (its lights)
// How it goes: look() sets the light; shapes() walks a ray through every pixel and notes what it met; light() colours that in
// a few clear tones; paint() lays brush strokes over it from large to small, then ink, then leaves and grass from far to near.
#include "world.h"
#include "pictures.h"
Look L; _Thread_local int dry; static World *all,*w;
void world_add(World*x){ World**p=&all; while(*p&&strcmp((*p)->id,x->id)<0) p=&(*p)->next; x->next=*p; *p=x; }
void lamp(v3 p,v3 c,float reach,float power,int kind){ if(L.lamps<48) L.lamp[L.lamps++]=(Lamp){p,c,reach,power,kind,0}; }
void front_lamp(v3 p,v3 c,float reach,float power,int kind){ lamp(p,c,reach,power,kind); L.lamp[L.lamps-1].front=1; }
// where a lamp is seen from: what stands in front is lifted
static int front; static v3 toward(const Lamp*l){ v3 d=sub(l->p,L.eye); if(l->front&&!front) d.y+=L.lift; return d; }
static void grow(int kind,v3 p,float size,v3 c,int seed,float len,int front){ if(L.plants<220) L.plant[L.plants++]=(Plant){kind,p,size,c,seed,len,front}; }
void plant(int kind,v3 p,float size,v3 c,int seed,float len){ grow(kind,p,size,c,seed,len,0); }
void front_plant(int kind,v3 p,float size,v3 c,int seed,float len){ grow(kind,p,size,c,seed,len,1); }
void cloud(float x,float y,float ww,float h,int seed,float soft){ if(L.clouds<24) L.cl[L.clouds++]=(Cloud){x,y,ww,h,seed,soft}; }
void ridge(int kind,float y,float amp,float freq,int seed,v3 light,v3 dark,v3 mist,float snow){ if(L.ridges<10) L.ridge[L.ridges++]=(Ridge){kind,y,amp,freq,seed,light,dark,mist,snow}; }

// ---- the picture while it is made
static int Wd,Ht; static float SS=1;                               // SS: how much larger it is painted than it is saved
typedef struct { float t,ao; v3 n,a,p; int m,id; } Px;            // what a ray met; t<0: nothing, only sky
static Px*G; static v3*R,*C,*E; static float*A,*K;                 // lit colours, canvas, what shines, cover of the front, where sky is seen
static v3 fw,rt,up; static float focal,aspect,horizon; static void (*M)(v3,Hit*);
static inline float lum(v3 c){ return c.x*.3f+c.y*.59f+c.z*.11f; }
static inline v3 cl3(v3 c){ return V(sat(c.x),sat(c.y),sat(c.z)); }

// work on all rows with a few threads
static atomic_int row; static void (*rowf)(int);
static void*worker(void*q){ (void)q; int y; while((y=atomic_fetch_add(&row,1))<Ht) rowf(y); return 0; }
static void each_row(void(*f)(int)){ char*e=getenv("MOSS_THREADS"); int n=e?atoi(e):sysconf(_SC_NPROCESSORS_ONLN); n=n<1?1:n>32?32:n; pthread_t t[32]; rowf=f; atomic_store(&row,0); for(int i=0;i<n;i++) pthread_create(&t[i],0,worker,0); for(int i=0;i<n;i++) pthread_join(t[i],0); }

#include "worlds-sky.h"
#include "worlds-light.h"
#include "worlds-brush.h"

// ---- one picture
static void camera(void){ fw=nrm(sub(L.at,L.eye)); rt=nrm(cross(V(0,1,0),fw)); up=cross(fw,rt); focal=Ht*.5f/tanf(L.fov*.5f*3.14159f/180); aspect=(float)Wd/Ht; horizon=.5f+focal*fw.y/sqrtf(1-fw.y*fw.y)/Ht; }
static void hours(int ph){ L=(Look){0}; L.phase=ph; L.fov=46; L.far=120; L.leaf=1; L.ink=1; L.sat=1; L.contrast=1; L.vignette=.30f; L.glow=1; L.rim=.22f; L.lush=1; L.misty=2;
  if(ph==DAY){ L.sun=V(-.45f,.72f,-.52f); L.light=V(1.10f,1.05f,.93f); L.shade=V(.50f,.58f,.80f); L.fog=RGB(0xb4d8ee); L.fogd=.008f; L.sky[0]=RGB(0x2f7fd0); L.sky[1]=RGB(0x5fabe6); L.sky[2]=RGB(0xa2d6f2); L.sky[3]=RGB(0xe6f4ee); L.sunx=.40f; L.suny=.13f; L.sunr=0; L.halo=RGB(0xfff4cc); L.cloud[0]=RGB(0xffffff); L.cloud[1]=RGB(0xdcecf8); L.cloud[2]=RGB(0x9cc0e0); L.night=.12f; }
  if(ph==DAWN){ L.sun=V(.62f,.30f,.40f); L.light=V(1.12f,.90f,.76f); L.shade=V(.50f,.50f,.74f); L.fog=RGB(0xf0bfae); L.fogd=.013f; L.mist=.5f; L.sky[0]=RGB(0x5a7cc0); L.sky[1]=RGB(0x9aa6d8); L.sky[2]=RGB(0xf2bdb0); L.sky[3]=RGB(0xffe6b4); L.sunx=1.32f; L.suny=.40f; L.sunr=.030f; L.disc=RGB(0xfff6d8); L.halo=RGB(0xffd79a); L.cloud[0]=RGB(0xfff0dc); L.cloud[1]=RGB(0xf2bfc0); L.cloud[2]=RGB(0x9a92c4); L.night=.45f; L.shafts=.35f; }
  if(ph==DUSK){ L.sun=V(.60f,.26f,.46f); L.light=V(1.15f,.76f,.50f); L.shade=V(.40f,.34f,.60f); L.fog=RGB(0xd8806c); L.fogd=.011f; L.mist=.25f; L.sky[0]=RGB(0x2c2a66); L.sky[1]=RGB(0x74408c); L.sky[2]=RGB(0xe2706c); L.sky[3]=RGB(0xffc870); L.sunx=1.30f; L.suny=.42f; L.sunr=.045f; L.disc=RGB(0xfff0b8); L.halo=RGB(0xffa35a); L.stars=.35f; L.cloud[0]=RGB(0xffc890); L.cloud[1]=RGB(0xd8707c); L.cloud[2]=RGB(0x5a3a7c); L.night=.8f; L.shafts=.3f; }
  if(ph==NIGHT){ L.sun=V(-.35f,.55f,.45f); L.light=V(.50f,.64f,.98f); L.shade=V(.17f,.21f,.42f); L.fog=RGB(0x24376a); L.fogd=.012f; L.mist=.35f; L.sky[0]=RGB(0x0a1030); L.sky[1]=RGB(0x142454); L.sky[2]=RGB(0x27427e); L.sky[3]=RGB(0x4a6ea6); L.sunx=1.24f; L.suny=.18f; L.sunr=.060f; L.disc=RGB(0xf4f0dc); L.halo=RGB(0x7f9fe0); L.moon=1; L.stars=1; L.cloud[0]=RGB(0x8fa8dc); L.cloud[1]=RGB(0x4a62a0); L.cloud[2]=RGB(0x223468); L.night=1; } }
void indoors(v3 dark,v3 light,v3 shade){ L.sky[0]=L.sky[1]=L.sky[2]=L.sky[3]=L.fog=dark; L.light=light; L.shade=shade; L.sunr=0; L.stars=0; L.moon=0; L.halo=V(0,0,0); L.night=1; L.shafts=0; L.mist=0; L.sun=nrm(L.sun); }

static int lights(const char*path){ FILE*f=fopen(path,"w"); if(!f) return 1; fprintf(f,"{\"lamps\":["); int k=0;
  for(int i=0;i<L.lamps;i++){ Lamp*l=&L.lamp[i]; if(!l->kind) continue; v3 d=toward(l); float z=dot(d,fw); if(z<.5f) continue; float x=.5f+dot(d,rt)*focal/z/Wd,y=.5f-dot(d,up)*focal/z/Ht; if(x<-.05f||x>1.05f||y<-.05f||y>1.05f) continue; int X=cl(x*Wd,0,Wd-1),Y=cl(y*Ht,0,Ht-1); Px*g=&G[Y*Wd+X]; if(!l->front&&g->t>0&&g->t<z-1.6f) continue;   // something stands before it
    fprintf(f,"%s{\"x\":%.4f,\"y\":%.4f,\"s\":%.4f,\"kind\":%d,\"c\":[%.2f,%.2f,%.2f]}",k++?",":"",x,y,sat(l->reach*.16f*focal/z/Ht),l->kind,l->c.x,l->c.y,l->c.z); }
  fprintf(f,"]}\n"); return fclose(f); }
static int save(const char*path,int ow,int oh,int alpha){ float*o=calloc((size_t)ow*oh*4,4); float k=(float)Wd/ow; for(int y=0;y<oh;y++) for(int x=0;x<ow;x++){ float s[4]={0},n=0; int x0=x*k,x1=mn(Wd,ceilf((x+1)*k)),y0=y*k,y1=mn(Ht,ceilf((y+1)*k)); for(int j=y0;j<y1;j++) for(int i=x0;i<x1;i++){ float q=(mn(i+1,(x+1)*k)-mx(i,x*k))*(mn(j+1,(y+1)*k)-mx(j,y*k)); size_t e=(size_t)j*Wd+i; float a=alpha?A[e]:1; s[0]+=C[e].x*a*q; s[1]+=C[e].y*a*q; s[2]+=C[e].z*a*q; s[3]+=a*q; n+=q; } float*d=o+((size_t)y*ow+x)*4; for(int c=0;c<3;c++) d[c]=s[3]>0?sat(s[c]/s[3]):0; d[3]=s[3]/n; }
  int bad=alpha?png_save(path,o,ow,oh,1):jpg_save(path,o,ow,oh,91); free(o); return bad; }
static double now(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC,&t); return t.tv_sec+t.tv_nsec/1e9; }

int main(int c,char**v){
  if(c<5){ for(World*x=all;x;x=x->next) puts(x->id); return c>1?2:0; }
  for(World*x=all;x;x=x->next) if(!strcmp(x->id,v[1])) w=x;
  if(!w){ fprintf(stderr,"There is no world called %s in worlds/\n",v[1]); return 2; }
  int ow=atoi(v[2]),oh=atoi(v[3]); if(ow<64||oh<64||ow>4096||oh>4096) return 2; char*e=getenv("MOSS_SCALE"); if(e) SS=cl(atof(e),.5f,2);
  Wd=ow*SS; Ht=oh*SS; size_t n=(size_t)Wd*Ht; G=malloc(n*sizeof*G); R=malloc(n*sizeof*R); C=malloc(n*sizeof*C); E=malloc(n*sizeof*E); A=malloc(n*4); K=malloc(n*4); if(!G||!R||!C||!E||!A||!K) return 1;
  static const char*P[]={"dawn","day","dusk","night"}; double t0=now(); Px*keep[2]={0};
  for(int ph=0;ph<4;ph++){ if(w->inside?ph!=DAY:c>5&&strcmp(v[5],P[ph])) continue;
    hours(ph); w->look(); L.sun=nrm(L.sun); camera(); char p[700];
    for(front=0;front<(w->front||L.plants?2:1);front++){ M=front?w->front:w->map; if(front) L.eye.y-=L.lift;
      // the shapes are the same at every hour
      if(keep[front]) memcpy(G,keep[front],n*sizeof*G); else { if(M) each_row(shapes); else for(size_t i=0;i<n;i++) G[i]=(Px){.t=-1}; if(!w->inside&&c<6){ keep[front]=malloc(n*sizeof*G); memcpy(keep[front],G,n*sizeof*G); } }
      each_row(light); paint(ph*7+front);
      snprintf(p,700,front?"%s/%s-front.png":"%s/%s.jpg",v[4],P[ph]); if(save(p,ow,oh,front)){ fprintf(stderr,"%s cannot be written\n",p); return 1; }
      if(!front){ snprintf(p,700,"%s/%s.json",v[4],P[ph]); if(lights(p)) return 1; } }
    if(getenv("MOSS_LOUD")) fprintf(stderr,"%s %s %.1fs\n",w->id,P[ph],now()-t0); }
  return 0; }

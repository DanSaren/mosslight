#include "core.h"
#include "pictures.h"
typedef void (*mapf)(v3,hit*); typedef struct { const char*n; void(*set)(void); mapf bg,fg; int indoors; } world;
static world*w; static mapf M; static int Wd,Ht; static float *RGBA; static v3 fw,rt,upv; static int fgpass;
static hit at(v3 p){ hit h={1e9f,0,{0,0,0}}; M(p,&h); return h; }
static float dist(v3 p){ return at(p).d; }
static v3 normal(v3 p,float e){ float a=dist(V(p.x+e,p.y-e,p.z-e)),b=dist(V(p.x-e,p.y-e,p.z+e)),c=dist(V(p.x-e,p.y+e,p.z-e)),d=dist(V(p.x+e,p.y+e,p.z+e)); return nrm(V(a-b-c+d,-a-b+c+d,-a+b-c+d)); }
static float march(v3 o,v3 d,float t,float far,hit*h){ for(int i=0;i<260&&t<far;i++){ hit q=at(add(o,mul(d,t))); if(q.d<.0011f*t+.0004f&&q.m){ for(int k=0;k<5;k++){ t+=q.d; hit r=at(add(o,mul(d,t))); if(!r.m) break; q=r; } *h=q; return t; } t+=mx(q.d,.0012f*t+.001f); } return -1; }
static float shadow(v3 p,v3 l){ float r=1,t=.06f; for(int i=0;i<40&&t<30;i++){ float d=dist(add(p,mul(l,t))); if(d<.002f) return 0; r=mn(r,11*d/t); t+=cl(d,.07f,2.2f); } return sat(r); }
static float occ(v3 p,v3 n){ float s=0,k=1; for(int i=1;i<6;i++){ float h=.055f*i*i*.55f+.02f; s+=(h-dist(add(p,mul(n,h))))*k; k*=.72f; } return sat(1-1.5f*s); }
static v3 sky(v3 d){ if(S.indoors) return S.fog; float y=mx(d.y,0); v3 c=mix3(S.hor,S.zen,powf(sat(y*1.55f),.62f)); float s=mx(dot(d,S.sun),0); if(S.moon<.5f){ c=add(c,mul(S.sunc,.32f*powf(s,7)+.5f*powf(s,90)+7*sst(.9993f,.9997f,s))); }
 if(S.stars>0){ v3 q=mul(d,170); int i=floorf(q.x),j=floorf(q.y),k=floorf(q.z); if(h3(i,j,k)>.9965f){ v3 f=V(q.x-i-.5f,q.y-j-.5f,q.z-k-.5f); c=add(c,mul(V(.9f,.95f,1.1f),S.stars*sst(.42f,.0f,len(f))*(.3f+2.2f*h3(k,i,j)))); }
  v3 m=S.sun; float a=dot(d,m),R=S.moon; if(R>0){ float ang=acosf(cl(a,-1,1)); c=add(c,mul(V(.42f,.52f,.75f),.35f*expf(-ang*7))); if(ang<R){ v3 u=nrm(cross(m,V(0,1,0))),v=cross(u,m); float X=dot(d,u)/R,Y=dot(d,v)/R,Z=sqrtf(mx(0,1-X*X-Y*Y)); float cr=fbm3(V(X*2.6f+4,Y*2.6f,Z*2.6f),4); float lit=sat(.25f+Z*.6f+X*.35f); c=mul(V(1.35f,1.3f,1.12f),lit*(.55f+.75f*cr)); } } }
 if(S.clouds>0&&d.y>.015f){ float k=1/(d.y+.12f); float u=d.x*k*1.1f+2,v=d.z*k*1.1f; float f=fbm2(u*1.3f,v*1.3f,6),g=fbm2((u+S.sun.x*.12f)*1.3f,(v+S.sun.z*.12f)*1.3f,5); float a=sst(1-S.clouds-.18f,1-S.clouds+.28f,f+.05f)*sst(.015f,.16f,d.y); v3 lit=mix3(mul(S.hor,.95f),add(mul(S.sunc,S.phase==1?.75f:.55f),mul(S.zen,.7f)),sat(.5f+(f-g)*4.5f)); c=mix3(c,lit,a*.85f); }
 return c; }
static float bricks(float u,float v,float bw,float bh,float*id){ float r=floorf(v/bh); u+=bw*.5f*fmodf(fabsf(r),2)+h1((int)r+91)*.4f; float c=floorf(u/bw); *id=h2((int)c,(int)r); float x=fr(u/bw)*bw,y=fr(v/bh)*bh; (void)0; return mn(mn(x,bw-x),mn(y,bh-y)); }
static v3 bump(v3 p,v3 n,float f,float k){ float e=.35f/f; float a=fbm3(mul(p,f),3); v3 g=V(fbm3(mul(V(p.x+e,p.y,p.z),f),3)-a,fbm3(mul(V(p.x,p.y+e,p.z),f),3)-a,fbm3(mul(V(p.x,p.y,p.z+e),f),3)-a); return nrm(sub(n,mul(g,k))); }
static v3 shade(v3 ro,v3 rd,float far,float*depth,int*mat,int bounce);
static v3 surf(v3 p,v3 rd,float t,hit h,int bounce){
 v3 n=normal(p,mx(.0012f,.0009f*t)),a=h.c,N=n,em=V(0,0,0); float spec=.04f,gl=12; float big=fbm3(mul(p,.7f),4),fine=n3(mul(p,14));
 switch(h.m){
 case ROCK: a=mul(h.c,.45f+1.15f*fbm3(mul(p,2.6f),4)); a=mix3(a,HEX(0x5a6b3c),.75f*sst(.45f,.9f,n.y)*sst(.4f,.6f,big)); N=bump(p,n,4.2f,2.1f); spec=.05f; break;
 case WALL: { v3 q=p; float u; if(fabsf(n.y)>.7f){ u=q.x; q.y=q.z; } else { float r=hypotf(q.x,q.z); (void)r; u=fabsf(n.x)>fabsf(n.z)?q.z:q.x; } float id,e=bricks(u,q.y,.92f,.44f,&id); float mo=sst(.0f,.045f,e); a=mul(h.c,(.55f+.6f*id)*(.6f+.8f*fbm3(mul(p,3),4))); a=mix3(mul(a,.35f),a,mo); a=mul(a,1-.35f*sst(.5f,.75f,fbm3(V(p.x*1.6f,p.y*.35f,p.z*1.6f),3))); N=bump(p,n,5,1.3f); N=nrm(add(N,mul(n,-.0f))); if(e<.05f) N=nrm(add(N,V(0,(e-.05f)*6,0))); } break;
 case WOOD: { float g=fbm3(V(p.x*9,p.y*1.3f,p.z*9),4); a=mul(h.c,.45f+1.2f*g); N=bump(V(p.x*2,p.y*.4f,p.z*2),n,5,1); } break;
 case ROOF: { float r=atan2f(p.z,p.x)*3; (void)r; float id,e=bricks(p.x*1.02f+p.z*.7f,p.y*1.25f,.4f,.3f,&id); a=mul(h.c,(.55f+.9f*id)*(.5f+.6f*sst(0,.09f,e))); N=bump(p,n,7,1); spec=.08f; } break;
 case LEAF: a=mul(h.c,.35f+1.3f*fbm3(mul(p,5),3)); N=bump(p,n,8,2.2f); break;
 case BARK: a=mul(h.c,.5f+1.1f*fbm3(V(p.x*8,p.y*2,p.z*8),3)); N=bump(V(p.x,p.y*.35f,p.z),n,9,1.6f); break;
 case METAL: a=mul(h.c,.6f+.8f*big); spec=.6f; gl=34; N=bump(p,n,9,.5f); break;
 case GOLD: a=mul(h.c,.55f); spec=.9f; gl=46; break;
 case CLOTH: { float weave=.85f+.3f*fine; a=mul(h.c,weave); float yy=fr(p.y*.9f); (void)yy; } break;
 case GLOW: return h.c;
 case SNOW: a=mul(V(.82f,.88f,.96f),.8f+.35f*big); N=bump(p,n,3,.7f); spec=.1f; break;
 case STRIPE: { float s=fr(p.y*1.05f+.25f*(big-.5f)); v3 k=mix3(h.c,mix3(h.c,V(1,.82f,.62f),.72f),sst(.46f,.52f,s)*sst(1,.94f,s)); a=mul(k,.7f+.45f*fbm3(mul(p,3),3)); if(n.y>.62f) a=mul(HEX(0x6fa07a),.65f+.6f*fbm2(p.x*6,p.z*6,3)); N=bump(p,n,4,.8f); } break;
 case SAND: a=mul(h.c,.7f+.5f*big); N=bump(p,n,5,.7f); break;
 case CRYSTAL: { float f=powf(1-fabsf(dot(n,rd)),2); a=mul(h.c,.35f); em=mul(h.c,.45f+1.3f*f); spec=1; gl=60; } break;
 case LAVA: { float c=fbm2(p.x*1.1f,p.z*1.1f,5); float k=sst(.62f,.40f,c); return add(mul(V(.10f,.03f,.02f),1),mul(V(6,1.5f,.18f),k*k)); }
 case PLAIN: a=mul(h.c,.85f+.3f*fine); spec=.15f; gl=24; break;
 case FUR: { a=mul(h.c,.75f+.5f*fbm3(V(p.x*20,p.y*20,p.z*20),2)); N=bump(p,n,13,.9f); } break;
 case WATER: { N=nrm(V(.07f*(fbm2(p.x*1.1f,p.z*2.2f,2)-.37f),1,.09f*(fbm2(p.x*1.0f+9,p.z*2+4,2)-.37f))); v3 r=sub(rd,mul(N,2*dot(rd,N))); float f=.06f+.94f*powf(1-mx(-dot(rd,N),0),4); v3 c=bounce?sky(r):shade(add(p,mul(N,.02f)),r,60,0,0,1); v3 deep=add(mul(had(h.c,S.amb),.9f),mul(had(h.c,S.sunc),.25f)); v3 o=mix3(deep,c,f); for(int i=0;i<S.nl;i++){ v3 L=sub(S.l[i].p,p); float d=len(L); v3 H=nrm(sub(mul(L,1/d),rd)); o=add(o,mul(S.l[i].c,S.l[i].k*.35f*powf(mx(dot(N,H),0),70)/(1+.12f*d*d))); } return o; }
 }
 float ao=occ(p,n),df=mx(dot(N,S.sun),0),sh=df>0&&!S.indoors?shadow(add(p,mul(n,.014f+.0022f*t)),S.sun):0; v3 l=mul(S.sunc,df*sh); float up=.5f+.5f*N.y; l=add(l,mul(mix3(mul(S.hor,.35f),S.amb,up),ao)); l=add(l,mul(S.sunc,.10f*ao*mx(0,-dot(N,V(S.sun.x,0,S.sun.z))))); v3 o=had(a,l);
 v3 H=nrm(sub(S.sun,rd)); o=add(o,mul(S.sunc,spec*sh*powf(mx(dot(N,H),0),gl)*(gl*.08f+.6f))); if(spec>.3f) o=add(o,mul(had(sky(sub(rd,mul(N,2*dot(rd,N)))),a),.9f*ao));
 for(int i=0;i<S.nl;i++){ v3 L=sub(S.l[i].p,p); float d2=dot(L,L),d=sqrtf(d2); L=mul(L,1/d); float k=S.l[i].k*sat(1-d/26)/(1+.55f*d2); if(k<.004f) continue; float q=mx(dot(N,L)*.85f+.15f,0)*(.35f+.65f*ao); o=add(o,mul(had(a,S.l[i].c),k*q*1.7f)); v3 h2v=nrm(sub(L,rd)); o=add(o,mul(S.l[i].c,k*spec*powf(mx(dot(N,h2v),0),gl)*1.6f)); }
 return add(o,em); }
static v3 shade(v3 ro,v3 rd,float far,float*depth,int*mat,int bounce){ hit h={0}; float t=march(ro,rd,.05f,far,&h); if(depth)*depth=t; if(mat)*mat=t<0?0:h.m; v3 c; float T=t<0?far:t; if(t<0) c=fgpass?V(0,0,0):sky(rd); else { v3 p=add(ro,mul(rd,t)); c=surf(p,rd,t,h,bounce); float f=1-expf(-S.fogd*t*(1+.9f*expf(-mx(p.y,0)*.35f))); if(t>2) f=mn(f,.94f); float s=powf(mx(dot(rd,S.sun),0),6); v3 fc=add(S.fog,mul(S.sunc,.22f*s*(S.moon>.5f?.0f:1))); c=mix3(c,fc,sat(f)); }
 if(S.shafts>0&&!fgpass){ float a=rd.x/(rd.y+1.4f); float q=fbm2(a*9+3,1.5f,3); c=add(c,mul(V(.55f,1,.95f),S.shafts*sst(.42f,.75f,q)*sat(.25f+rd.y*1.6f)*sat(T/14))); }
 if(!fgpass) for(int i=0;i<S.nl;i++){ v3 L=sub(S.l[i].p,ro); float b=dot(L,rd); if(b<0||b>T+.6f) continue; float d2=dot(L,L)-b*b; c=add(c,mul(S.l[i].c,S.l[i].k*.0045f/(.03f+d2))); }
 return c; }
static v3 post(v3 c,float u,float v){ float e=S.phase==1?.50f:S.phase==3?.95f:.56f; if(S.indoors) e=.8f; c=mul(c,e*S.expo); c=V(c.x*(2.51f*c.x+.03f)/(c.x*(2.43f*c.x+.59f)+.14f),c.y*(2.51f*c.y+.03f)/(c.y*(2.43f*c.y+.59f)+.14f),c.z*(2.51f*c.z+.03f)/(c.z*(2.43f*c.z+.59f)+.14f)); float l=dot(c,V(.3f,.59f,.11f)); c=mix3(V(l,l,l),c,1.16f); { float q=mx(c.x,mx(c.y,c.z)); if(q>0) c=mul(c,mixf(1,.55f+.9f*q,.45f)); } float vg=1-.42f*powf(sat(hypotf(u*.62f,v*.75f)),2.6f); c=mul(c,vg); return V(powf(sat(c.x),.4545f),powf(sat(c.y),.4545f),powf(sat(c.z),.4545f)); }
static v3 rayd(float x,float y){ float u=(x/Wd*2-1)*Wd/Ht,v=1-y/Ht*2; return nrm(add(fw,add(mul(rt,u*S.fov*.62f),mul(upv,v*S.fov*.62f)))); }
static float*DP; static int*MT; static atomic_int row; static int pass;
static void px(int x,int y){ int i=y*Wd+x; float u=(x+.5f)/Wd*2-1,v=(y+.5f)/Ht*2-1; if(pass==0){ v3 c=post(shade(S.eye,rayd(x+.5f,y+.5f),S.far,&DP[i],&MT[i],0),u,v); RGBA[i*4]=c.x;RGBA[i*4+1]=c.y;RGBA[i*4+2]=c.z;RGBA[i*4+3]=!fgpass||DP[i]>0; return; }
 int e=0; for(int k=0;k<4&&!e;k++){ int a=x+(k==0)-(k==1),b=y+(k==2)-(k==3); if(a<0||b<0||a>=Wd||b>=Ht) continue; int j=b*Wd+a; if(MT[j]!=MT[i]||fabsf(DP[j]-DP[i])>.05f*fabsf(DP[i])+.02f) e=1; } if(!e) return;
 v3 s=V(0,0,0); float al=0; static const float o[4][2]={{.38f,.12f},{.88f,.38f},{.62f,.88f},{.12f,.62f}}; for(int k=0;k<4;k++){ float d; v3 c=post(shade(S.eye,rayd(x+o[k][0],y+o[k][1]),S.far,&d,0,0),u,v); if(!fgpass||d>0){ s=add(s,c); al+=1; } } if(al>0) s=mul(s,1/al); RGBA[i*4]=s.x;RGBA[i*4+1]=s.y;RGBA[i*4+2]=s.z;RGBA[i*4+3]=al/4; }
static void*work(void*q){ (void)q; int y; while((y=atomic_fetch_add(&row,1))<Ht) for(int x=0;x<Wd;x++) px(x,y); return 0; }
static void go(void){ char*e=getenv("MOSS_THREADS"); int n=e?atoi(e):sysconf(_SC_NPROCESSORS_ONLN); if(n>32)n=32; if(n<1)n=1; pthread_t t[32]; for(pass=0;pass<2;pass++){ atomic_store(&row,0); for(int i=0;i<n;i++) pthread_create(&t[i],0,work,0); for(int i=0;i<n;i++) pthread_join(t[i],0); } }
static int png(const char*path,int alpha){ return png_save(path,RGBA,Wd,Ht,alpha); }
#include "friends.h"
#include "sprites.h"
#include "icons.h"
// ---- reading our own PNGs back, one-time resizing, and the terminal banner
static float cub(float a,float b,float c,float d,float t){ return b+.5f*t*(c-a+t*(2*a-5*b+4*c-d+t*(3*(b-c)+d-a))); }
static int resize(const char*in,int w2,int h2,const char*out,int hard){ int a,b,c; uint8_t*s=pic_load(in,&a,&b,&c); if(!s||w2<16||h2<16||w2>8000||h2>8000) return 1; float k=mx((float)w2/a,(float)h2/b),ox=(a-w2/k)/2,oy=(b-h2/k)/2; Wd=w2;Ht=h2; RGBA=malloc((size_t)w2*h2*16); float*t=malloc((size_t)w2*b*c*4);
 for(int y=0;y<b;y++) for(int x=0;x<w2;x++){ float u=(x+.5f)/k+ox-.5f; int i=floorf(u); float f=u-i; int X[4]; for(int q=0;q<4;q++) X[q]=(int)cl(i-1+q,0,a-1); for(int q=0;q<c;q++){ uint8_t*l=s+(size_t)y*a*c+q; t[((size_t)y*w2+x)*c+q]=cub(l[X[0]*c],l[X[1]*c],l[X[2]*c],l[X[3]*c],f); } }
 for(int y=0;y<h2;y++){ float u=(y+.5f)/k+oy-.5f; int i=floorf(u); float f=u-i; int Y[4]; for(int q=0;q<4;q++) Y[q]=(int)cl(i-1+q,0,b-1); for(int x=0;x<w2;x++){ float*d=RGBA+((size_t)y*w2+x)*4; d[3]=1; for(int q=0;q<c;q++) d[q]=sat(cub(t[((size_t)Y[0]*w2+x)*c+q],t[((size_t)Y[1]*w2+x)*c+q],t[((size_t)Y[2]*w2+x)*c+q],t[((size_t)Y[3]*w2+x)*c+q],f)/255); } }
 // hard: for the pixel style, few colours, no soft edges and a dark outline
 if(hard&&c==4){ for(int i=0;i<w2*h2;i++){ float*q=RGBA+i*4,al=q[3]; if(al<.45f){ q[0]=q[1]=q[2]=q[3]=0; continue; } for(int m=0;m<3;m++) q[m]=floorf(sat(q[m]/al)*8+.5f)/8; q[3]=1; } for(int y=1;y<h2-1;y++) for(int x=1;x<w2-1;x++){ float*q=RGBA+((size_t)y*w2+x)*4; if(q[3]>0) continue; if(q[7]==1||q[-1]==1||RGBA[((size_t)(y-1)*w2+x)*4+3]==1||RGBA[((size_t)(y+1)*w2+x)*4+3]==1){ q[0]=.10f;q[1]=.07f;q[2]=.12f;q[3]=.999f; } } }
 return png(out,c==4); }
// a framed strip of the scene, as sixel graphics for the terminal
static int banner(const char*in,const char*fgp,int w2,int h2,int blocky){ int a,b,c,a2=0,b2=0,c2=0; uint8_t*s=pic_load(in,&a,&b,&c),*g=pic_load(fgp,&a2,&b2,&c2); if(!s||w2<64||w2>3000||h2<30||h2>600) return 1; if(g&&(a2!=a||b2!=b||c2!=4)){free(g);g=0;} h2-=h2%6; float k=(float)a/w2; int top=(int)(b*.50f-h2*k*.58f); if(top<0)top=0; static const uint8_t B[16]={0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5}; uint8_t*o=malloc((size_t)w2*h2); int R=6,Gn=7,Bn=6;
 for(int y=0;y<h2;y++) for(int x=0;x<w2;x++){ int X=blocky?x/5*5+2:x,Y=blocky?y/5*5+2:y; float q[3]={0,0,0}; int n=0; for(int j=0;j<2;j++) for(int i=0;i<2;i++){ int u=cl((X+.25f+.5f*i)*k,0,a-1),v=cl(top+(Y+.25f+.5f*j)*k,0,b-1); uint8_t*p=s+((size_t)v*a+u)*c; float al=g?g[((size_t)v*a+u)*4+3]/255.f:0; for(int m=0;m<3;m++) q[m]+=p[m]*(1-al)+(al>0?g[((size_t)v*a+u)*4+m]*al:0); n++; } for(int m=0;m<3;m++) q[m]=q[m]/n/255*1.12f;
  int d=mn(mn(x,w2-1-x),mn(y,h2-1-y)); if(d<6){ float l=d==0||d==5?.04f:(d==1||d==4?.45f:.95f)*(y<h2/2||x<8?1:.72f); q[0]=.86f*l;q[1]=.62f*l;q[2]=.26f*l; } else if(d<8) for(int m=0;m<3;m++) q[m]*=.35f; float t=(B[(y&3)*4+(x&3)]+.5f)/16-.5f; int r=cl(roundf(q[0]*(R-1)+t),0,R-1),gg=cl(roundf(q[1]*(Gn-1)+t),0,Gn-1),bb=cl(roundf(q[2]*(Bn-1)+t),0,Bn-1); o[(size_t)y*w2+x]=(r*Gn+gg)*Bn+bb; }
 int N=R*Gn*Bn; printf("\033Pq\"1;1;%d;%d",w2,h2); uint8_t used[512]={0}; for(size_t i=0;i<(size_t)w2*h2;i++) used[o[i]]=1; for(int i=0;i<N&&i<256;i++) if(used[i]) printf("#%d;2;%d;%d;%d",i,i/Bn/Gn*100/(R-1),i/Bn%Gn*100/(Gn-1),i%Bn*100/(Bn-1));
 for(int y=0;y<h2;y+=6){ memset(used,0,sizeof used); for(int j=0;j<6;j++) for(int x=0;x<w2;x++) used[o[(size_t)(y+j)*w2+x]]=1; for(int i=0;i<N&&i<256;i++) if(used[i]){ printf("#%d",i); int run=0,last=-1; for(int x=0;x<=w2;x++){ int m=-2; if(x<w2){ m=0; for(int j=0;j<6;j++) if(o[(size_t)(y+j)*w2+x]==i) m|=1<<j; } if(m==last){run++;continue;} if(last>=0){ if(run>3) printf("!%d%c",run,63+last); else while(run--) putchar(63+last); } last=m;run=1; } putchar('$'); } putchar('-'); } printf("\033\\"); return ferror(stdout); }
// ---- a world's picture made to fit a screen, in the look a style asks for ("scene" in its style.json). A look only has to
// know pictures, not worlds, so that every world works with every look.
static float*fitted(const char*in,int w2,int h2,int*ch){ int a,b,c; uint8_t*s=pic_load(in,&a,&b,&c); if(!s||w2<16||h2<16||w2>8000||h2>8000) return 0; *ch=c; float*o=calloc((size_t)w2*h2*4,4),*t=calloc((size_t)w2*b*4,4); float k=mx((float)w2/a,(float)h2/b),ox=(a-w2/k)/2,oy=(b-h2/k)/2,r=mx(1,1/k); if(!o||!t) return 0;
 // colours are weighed by how solid they are, so that nothing gets a dark rim; smaller pictures are averaged, larger ones interpolated
 for(int pass=0;pass<2;pass++){ int n=pass?h2:w2,m=pass?b:a,l=pass?w2:b; for(int i=0;i<n;i++){ float u=(i+.5f)/k+(pass?oy:ox); int j0=floorf(u-2*r),j1=ceilf(u+2*r); float W_[64],sum=0; int J[64],q=0; for(int j=j0;j<=j1&&q<64;j++){ float x=fabsf(j+.5f-u)/r,f=x<1?1-2.5f*x*x+1.5f*x*x*x:x<2?2-4*x+2.5f*x*x-.5f*x*x*x:0; if(f==0) continue; W_[q]=f; J[q++]=j<0?0:j>=m?m-1:j; sum+=f; }
   for(int y=0;y<l;y++){ float v[4]={0}; for(int e=0;e<q;e++){ float f=W_[e]/sum; if(pass){ float*d=t+((size_t)J[e]*w2+y)*4; for(int z=0;z<4;z++) v[z]+=d[z]*f; } else { uint8_t*d=s+((size_t)y*a+J[e])*c; float al=c==4?d[3]/255.f:1; for(int z=0;z<3;z++) v[z]+=d[z]/255.f*al*f; v[3]+=al*f; } } float*d=pass?o+((size_t)i*w2+y)*4:t+((size_t)y*w2+i)*4; for(int z=0;z<4;z++) d[z]=v[z]; } } }
 for(size_t i=0;i<(size_t)w2*h2;i++){ float*d=o+i*4,al=sat(d[3]); for(int z=0;z<3;z++) d[z]=al>0?sat(d[z]/al):0; d[3]=al; } free(t); free(s); return o; }
// wet paint: every point takes the calmest of the four corners around it
static void look_soft(float*o,int w,int h,int c){ (void)c; float*s=malloc((size_t)w*h*16); memcpy(s,o,(size_t)w*h*16); int r=mx(2,h/190); for(int y=0;y<h;y++) for(int x=0;x<w;x++){ size_t i=((size_t)y*w+x)*4; if(s[i+3]<=0) continue; float best=1e9f,m[3]={0}; for(int q=0;q<4;q++){ float a[3]={0},l2=0,l1=0,n=0; for(int v=0;v<=r;v+=mx(1,r/3)) for(int u=0;u<=r;u+=mx(1,r/3)){ int X=x+(q&1?u:-u),Y=y+(q&2?v:-v); if(X<0||Y<0||X>=w||Y>=h) continue; float*p=s+((size_t)Y*w+X)*4; if(p[3]<.5f) continue; float l=p[0]*.3f+p[1]*.59f+p[2]*.11f; for(int z=0;z<3;z++) a[z]+=p[z]; l1+=l; l2+=l*l; n++; } if(n<1) continue; float var=l2/n-l1*l1/n/n; if(var<best){ best=var; for(int z=0;z<3;z++) m[z]=a[z]/n; } } if(best<1e8f) for(int z=0;z<3;z++){ float k=m[z]; o[i+z]=sat(k*.90f+.085f); } } free(s); }
// large square dots, few colours, laid in a pattern as on old screens
static void look_pixel(float*o,int w,int h,int c){ static const int B[16]={0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5}; int k=mx(2,roundf(h/216.f)); for(int y=0;y<h;y+=k) for(int x=0;x<w;x+=k){ float m[4]={0},n=0; for(int v=y;v<y+k&&v<h;v++) for(int u=x;u<x+k&&u<w;u++){ float*p=o+((size_t)v*w+u)*4; for(int z=0;z<3;z++) m[z]+=p[z]*p[3]; m[3]+=p[3]; n++; } float al=m[3]/n>.45f?1:0; float t=((B[(y/k&3)*4+(x/k&3)]+.5f)/16-.5f)*.42f; float l=0; for(int z=0;z<3;z++){ m[z]=m[3]>0?m[z]/m[3]:0; l+=m[z]/3; } for(int z=0;z<3;z++){ float q=sat(l+(m[z]-l)*1.18f); m[z]=sat(roundf(q*9+t)/9); } for(int v=y;v<y+k&&v<h;v++) for(int u=x;u<x+k&&u<w;u++){ float*p=o+((size_t)v*w+u)*4; for(int z=0;z<3;z++) p[z]=al?m[z]:0; p[3]=c==4?al:1; } } }
static const struct { const char*n; void (*f)(float*,int,int,int); } LOOKS[]={{"rendered",0},{"painted",look_soft},{"pixel",look_pixel}};
static int fit(const char*in,int w,int h,const char*out,const char*look){ int c; float*o=fitted(in,w,h,&c); if(!o) return 1; for(size_t i=0;i<sizeof LOOKS/sizeof*LOOKS;i++) if(!strcmp(look,LOOKS[i].n)&&LOOKS[i].f) LOOKS[i].f(o,w,h,c); size_t n=strlen(out); return n>4&&!strcmp(out+n-4,".jpg")?jpg_save(out,o,w,h,94):png_save(out,o,w,h,c==4); }
int main(int c,char**v){
 if(c==6&&!strcmp(v[1],"resize")) return resize(v[2],atoi(v[3]),atoi(v[4]),v[5],0); if(c==6&&!strcmp(v[1],"pixels")) return resize(v[2],atoi(v[3]),atoi(v[4]),v[5],1); if(c==7&&!strcmp(v[1],"banner")) return banner(v[2],v[3],atoi(v[4]),atoi(v[5]),atoi(v[6]));
 if(c>3&&!strcmp(v[1],"icons")) return icons(v[2],atoi(v[3]),c>4?v[4]:0); if(c>2&&!strcmp(v[1],"ui")){ for(int i=3;i<c;i++) if(uiset(v[i])) fprintf(stderr,"scene: skipping %s\n",v[i]); return ui(v[2]); } if(c>6&&!strcmp(v[1],"friend")) return friendsheet(v[2],v[3],v[4],v[5],v[6],c>7?atoi(v[7]):100,c>8?atoi(v[8]):0,c>9?atoi(v[9]):0);
 if(c==7&&!strcmp(v[1],"fit")) return fit(v[2],atoi(v[3]),atoi(v[4]),v[5],v[6]);
 fprintf(stderr,"scene fit IN W H OUT LOOK | resize IN W H OUT | banner BACK FRONT W H BLOCKY | icons FOLDER SIZE [NAME] | ui FOLDER [KEY=COLOUR...] | friend ...\nPlaces are painted by worlds.c\n"); return 2; }

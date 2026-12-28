// What lies behind everything: the sky with its lights and clouds, and rows of mountains and trees too far away to build.
// Part of worlds.c. x runs from 0 to the shape of the picture (1.78), y from 0 above to 1 below.
v3 moonface(float x,float y,v3 c){ float z=sqrtf(mx(0,1-x*x-y*y)); float cr=0; for(int i=0;i<9;i++){ float a=h1(i*7+3)*6.28f,r=.75f*sqrtf(h1(i*5+1)),s=.10f+.20f*h1(i*3+2),d=hypotf(x-cosf(a)*r,y-sinf(a)*r)/s; cr=mx(cr,sst(1,.75f,d)*(.5f+.5f*h1(i))); } float edge=sst(0,.35f,z); return mul(c,(.80f+.20f*edge)*(1-.16f*cr)); }

// a heap of round clouds on a flat underside, lit from where the sun is; returns how much it covers
float heap(Cloud*k,float x,float y,v3*c){ float wob=.018f*(fbm2(x*22+k->seed,y*22,3)-.45f); float X=x+wob*.7f,Y=y+wob; if(fabsf(X-k->x)>k->w*.75f||Y>k->y+.02f||Y<k->y-k->h*1.4f) return 0;
  float best=-1,nx=0,ny=0,in=0; int n=9+(int)(k->w*26); if(n>34) n=34;
  for(int i=0;i<n;i++){ float f=(i+.5f)/n*2-1,pr=1-f*f; float r=k->h*(.20f+.34f*h1(k->seed*31+i))*(.45f+.6f*pr); float cx=k->x+f*k->w*.5f+(h1(k->seed*17+i)-.5f)*k->w*.08f,cy=k->y-k->h*pr*(.10f+.72f*h1(k->seed*13+i))-r*.35f; float dx=(X-cx)/r,dy=(Y-cy)/r,d=dx*dx+dy*dy; if(d>=1) continue; float z=sqrtf(1-d)*r+.3f*r*h1(i+k->seed*3); in=mx(in,sat((1-d)*7)); if(z>best){ best=z; nx=dx; ny=dy; } }
  if(best<0) return 0; float lx=L.sunx-k->x,ly=L.suny-k->y,l=hypotf(lx,ly)+1e-4f; float lit=(nx*lx+ny*ly)/l*.75f-ny*.35f+.10f; float under=sat((k->y-Y)/(k->h*.55f)); lit+=.45f*(under-.55f)+.10f*(fbm2(X*30,Y*30+k->seed,2)-.4f);
  v3 o=mix3(L.cloud[2],L.cloud[1],sst(-.30f,-.02f,lit)); o=mix3(o,L.cloud[0],sst(.16f,.42f,lit)); *c=mix3(L.sky[2],o,1-k->soft); float base=sst(k->y+.012f,k->y-k->h*.16f,Y); return in*base*(1-.55f*k->soft); }

static float crest(Ridge*r,float x){ float u=x*r->freq+r->seed*3.7f; if(r->kind==PEAKS) return r->amp*(.70f*ridge2(u,r->seed,3)*1.5f+.42f*ridge2(u*2.7f+5,r->seed+3,4)-.14f); if(r->kind==DUNES){ float q=fr(u*.5f+.15f*n2(u,3)); return r->amp*(.6f*n2(u*.4f,1)+.55f*(q<.72f?q/.72f:(1-q)/.28f)); } return r->amp*(.2f+.8f*fbm2(u,r->seed,3)); }
// one far row: is this point in it, and in what colour
static int far_row(Ridge*r,float x,float y,v3*c){ float top=r->y-crest(r,x),shade=0,deep=(y-top)/mx(r->amp,.04f);
  if(r->kind==PINES||r->kind==TREES){ float s=1/(r->freq*9),best=9; for(int k=-1;k<2;k++) for(int two=0;two<2;two++){ int i=floorf(x/s)+k; float cx=(i+.5f+(h2(i,r->seed+two)-.5f)*.8f)*s,h=s*(r->kind==PINES?1.3f+1.1f*h2(i*3+two,r->seed):1.1f+1.0f*h2(i*3+two,r->seed)),g=r->y-crest(r,cx)+s*.6f*two; float u=(x-cx)/s,v=(g-y)/h;
        if(r->kind==PINES){ if(v>1||v<0) continue; float wd=(1-v)*(.34f+.16f*fr(-v*5+h2(i,two)))+.02f; if(fabsf(u)<wd&&g-two*.001f<best+9){ best=mn(best,g); shade=u<-.05f?.85f:.15f; deep=1-v; top=y; } }
        else { float d=hypotf(u*1.15f,(v-.62f)*h/s*1.05f)+.16f*(n2(x*90/s*.02f,y*90/s*.02f)-.5f); if(d<.62f){ best=mn(best,g); shade=u*(L.sunx>cx?1:-1)-(v-.62f)*-1.2f>.12f?.9f:.2f; deep=1-v*.7f; top=y; } } } if(top<y&&best>8&&y<r->y-crest(r,x)) return 0; if(best>8&&y<top) return 0; }
  else if(y<top) return 0;
  if(r->kind==PEAKS){ float q=y-top,e=.006f,wob=(fbm2(x*r->freq*3,q*r->freq*7+r->seed,3)-.45f)*q*1.5f; float slope=(crest(r,x+wob+e)-crest(r,x+wob-e))/(2*e); int left=L.sunx<aspect*.5f; shade=sst(-.12f,.12f,(left?slope:-slope)+.5f*(ridge2(x*r->freq*4+q*r->freq*5*(left?1:-1),q*r->freq*2,3)-.42f)); }
  else if(r->kind==HILLS) shade=sst(.35f,.65f,fbm2(x*r->freq*2,(y-top)*r->freq*5+r->seed,3)+.25f*sst(.10f,0,y-top)); else if(r->kind==DUNES){ float u=x*r->freq+r->seed*3.7f,q=fr(u*.5f+.15f*n2(u,3)); shade=(q<.72f)==(L.sunx<aspect*.5f)?.95f:.05f; }
  v3 o=mix3(r->dark,r->light,shade); if(r->snow>0){ float q=(y-top)/r->amp; float line=r->snow*(.55f+.9f*(fbm2(x*r->freq*7,r->seed+y*9,3)-.2f)); if(q<line) o=mix3(mix3(r->dark,had(V(.80f,.88f,1),mix3(L.shade,V(1,1,1),.35f)),.65f),cl3(had(V(.97f,.98f,1),mix3(L.light,V(1,1,1),.25f))),shade); }
  *c=mix3(o,r->mist,sat(deep*(r->kind==PINES||r->kind==TREES?.75f:.62f))*.92f); return 1; }

// stars are put in when the sky is dry: a brush would smear them
static v3 starry(float x,float y,v3 c){ float g=sat(y/mx(horizon,.2f)); if(L.stars>0){ for(int two=0;two<2;two++){ float s=two?.075f:.022f; int i=floorf(x/s),j=floorf(y/s); float q=h3(i,j,two); if(q>(two?.80f:.55f)){ float cx=(i+.2f+.6f*h3(j,i,3+two))*s,cy=(j+.2f+.6f*h3(i,j,5+two))*s,dx=fabsf(x-cx),dy=fabsf(y-cy),r=(two?.0016f:.0007f)*(1+h3(i,j,9)),d=hypotf(dx,dy); float a=sst(r*1.5f,r*.6f,d); if(two) a=mx(a,.8f*sat(1-(dx+dy)/(r*7))*sst(r*.9f,0,mn(dx,dy))); c=mix3(c,V(1,.97f,.90f),a*L.stars*sat(1.25f-g)*(.45f+.55f*h3(i,j,11))); } } } return c; }

// the whole of it; id tells brush strokes where one thing ends
static v3 behind(float x,float y,int*id){ *id=1; v3 c; if(w->inside&&!w->behind) return L.fog;
  for(int i=L.ridges-1;i>=0;i--) if(far_row(&L.ridge[i],x,y,&c)){ *id=20+i; return c; }
  float g=sat(y/mx(horizon,.2f)); c=g<.38f?mix3(L.sky[0],L.sky[1],g/.38f):g<.74f?mix3(L.sky[1],L.sky[2],(g-.38f)/.36f):mix3(L.sky[2],L.sky[3],(g-.74f)/.26f);
  if(L.aurora>0){ for(int k=0;k<3;k++){ float b=.17f+.075f*k+.055f*sinf(x*3.1f+k*2)+.03f*sinf(x*7.7f+k); float up_=(b-y); float ray=.35f+.65f*n2(x*34+k*9,k); float a=sst(-.012f,.012f,up_)*expf(-mx(up_,0)*(8+3*k))*ray*L.aurora*sst(.0f,.35f,fbm2(x*1.7f+k*5,2,2)); c=mix3(c,mix3(RGB(0x5cf0b0),RGB(0x8a6cf0),sat(up_*6+.2f*k)),sat(a*.85f)); } }
  if(L.halo.x>0||L.sunr>0){ float d=hypotf(x-L.sunx,y-L.suny); c=add(c,mul(L.halo,(.30f*expf(-d*3.2f)+.28f*expf(-d*11))*(L.moon?.8f:1))); if(L.sunr>0&&d<L.sunr*1.03f){ v3 f=L.moon?moonface((x-L.sunx)/L.sunr,(y-L.suny)/L.sunr,L.disc):L.disc; c=mix3(c,f,sst(L.sunr*1.03f,L.sunr*.97f,d)); *id=2; } }
  if(L.wisps>0){ float f=fbm2(x*1.6f+7,y*13+x*1.5f,5); c=mix3(c,L.cloud[0],L.wisps*sst(.50f,.72f,f)*sat(1.15f-g)); }
  for(int i=0;i<L.clouds;i++){ v3 q; float a=heap(&L.cl[i],x,y,&q); if(a>0){ c=mix3(c,q,a); if(a>.5f) *id=4+i%14; } }
  v3 q=c; if(w->behind){ int k=w->behind(x,y,&q); if(k){ *id=40+k; return q; } }
  return c; }

// From rays to colours: what a ray meets, the pattern of that surface, and light in a few clear tones, as a painter would
// lay it in: a lit side, a shadow side that leans to blue, and lamps that make pools. Part of worlds.c.
static float bricks(float u,float v,float bw,float bh,float*id){ float r=floorf(v/bh); u+=bw*.5f*fmodf(fabsf(r),2)+h1((int)r+91)*.3f*bw; float c=floorf(u/bw); *id=h2((int)c,(int)r); float x=fr(u/bw)*bw,y=fr(v/bh)*bh; return mn(mn(x,bw-x),mn(y,bh-y)); }
// nearest of scattered points: gives stone its facets
float cells(v3 p,int*id){ int i=floorf(p.x),j=floorf(p.y),k=floorf(p.z); float a=9,b=9; for(int x=-1;x<2;x++) for(int y=-1;y<2;y++) for(int z=-1;z<2;z++){ int X=i+x,Y=j+y,Z=k+z; float dx=X+h3(X,Y,Z)-p.x,dy=Y+h3(Y,Z,X+7)-p.y,dz=Z+h3(Z,X,Y+13)-p.z,d=dx*dx+dy*dy+dz*dz; if(d<a){ b=a; a=d; *id=X*73^Y*179^Z*283; } else if(d<b) b=d; } return sqrtf(b)-sqrtf(a); }
static v3 facet(v3 n,int id,float k){ return nrm(add(n,mul(V(h1(id)-.5f,h1(id+5)-.5f,h1(id+11)-.5f),k))); }
static v3 tone(v3 c,float k){ return k>1?mix3(c,V(1,.97f,.85f),sat(k-1)):mul(c,k); }

static void surface(Px*g,v3 q,v3 c){ v3 n=g->n,p=g->p; int id=0; float wide=mx(.6f,g->t*.03f);
  float ax=fabsf(n.x),az=fabsf(n.z),u=ax>az?q.z:q.x;
  switch(g->m){
  case GRASS: { float f=fbm2(p.x*.35f,p.z*.35f,3)+.25f*(n2(p.x*2.3f,p.z*2.3f)-.5f); c=tone(c,f<.38f?.80f:f<.52f?.95f:1.10f); if(n.y<.62f){ g->m=ROCK; c=mix3(c,RGB(0x7a7568),.8f); float e=cells(mul(q,.9f),&id); g->n=facet(n,id,.8f); c=mul(c,.8f+.3f*h1(id)-.2f*sst(.07f,0,e)); } } break;
  case PATH: { float f=fbm2(p.x*1.1f,p.z*1.1f,3); c=tone(c,.84f+.42f*f); float e=cells(V(p.x*2.2f,0,p.z*2.2f),&id); if(h1(id)>.66f&&e>.14f) c=tone(c,1.12f); } break;
  case FLAG: { float e=cells(V(q.x*.85f,.5f,q.z*.85f),&id); c=mul(c,.78f+.34f*h1(id)); c=mul(c,mixf(.50f,1,sst(.02f,.09f,e))); g->n=facet(n,id,.18f); } break;
  case ROCK: { float e=cells(mul(q,.75f/wide),&id); g->n=facet(n,id,.95f); c=mul(c,.80f+.30f*h1(id+3)-.22f*sst(.05f,0,e)); int i2; cells(mul(q,2.1f/wide),&i2); g->n=facet(g->n,i2,.28f); c=mul(c,.94f+.12f*h1(i2)); } break;
  case BRICK: { float k,v=q.y,bw=.95f*mx(1,wide),bh=.46f*mx(1,wide); if(n.y>.7f){ u=q.x; v=q.z; } float e=bricks(u,v,bw,bh,&k); float seen=sst(.34f,.52f,fbm2(u*.35f+3,v*.45f,3)+.10f*k); c=mul(c,.86f+.26f*k*seen); c=mul(c,mixf(1,mixf(.62f,1,sst(.015f,.05f,e)),.35f+.65f*seen)); if(k>.86f) c=tone(c,1.08f); g->n=nrm(add(n,mul(V(0,1,0),.35f*(sst(bh-.02f,bh-.10f,fr(v/bh)*bh)<.5f)))); c=mul(c,.90f+.16f*fbm2(u*.5f,v*.18f+4,2)); } break;
  case PLANK: { float a=n.y>.6f?q.x:u,b=n.y>.6f?q.z:q.y,bw=.34f*mx(1,wide*.8f); int i=floorf(a/bw); float x=fr(a/bw); float gr=n2(a*16,b*1.1f+h1(i)*9); c=mul(c,(.80f+.32f*h1(i*7))*(.90f+.18f*gr)); c=mul(c,mixf(.45f,1,sst(.0f,.09f,mn(x,1-x)))); } break;
  case TILES: { float v=q.y/(.30f*mx(1,wide*.7f)),r=floorf(v),x=u/(.34f*mx(1,wide*.7f))+.5f*fmodf(fabsf(r),2); int i=floorf(x); float f=fr(v),e=fabsf(fr(x)-.5f)*2; float lip=f-.20f*(1-e*e)*-1-.18f; c=mul(c,.78f+.36f*h2(i,(int)r)); c=mul(c,mixf(.52f,1,sst(-.02f,.16f,lip))*mixf(.75f,1,sst(1,.80f,e))); g->n=nrm(add(n,V(0,.25f*(f-.5f),0))); } break;
  case BARK: { float a=atan2f(q.z,q.x),s=n2(a*5+n2(q.y*1.3f,a)*1.2f,q.y*.8f)-.5f; c=tone(c,.92f+.9f*s); g->n=nrm(add(n,mul(V(-sinf(a),0,cosf(a)),1.1f*s))); } break;
  case LEAVES: { float f=n3(mul(p,1.6f)); c=tone(c,.78f+.36f*f+.16f*n.y); } break;
  case NEEDLES: c=tone(c,.86f+.24f*n3(mul(p,2.4f))+.12f*n.y); break;
  case SAND: { float f=sinf(p.z*5.2f+3*n2(p.x*.5f,p.z*.4f)+p.x*.8f); c=tone(c,.95f+.07f*f+.10f*(fbm2(p.x*.3f,p.z*.3f,3)-.4f)); g->n=nrm(add(n,V(0,0,.10f*f))); } break;
  case CLOTH: c=mul(c,.92f+.12f*n2(q.x*9,q.y*9)); break;
  case METAL: case GOLD: c=mul(c,.86f+.26f*n3(mul(q,2.6f))); break;
  case SNOW: c=mul(c,.96f+.06f*fbm2(p.x*.5f,p.z*.5f,2)); break; }
  // snow lies on what looks up
  if(L.snow>0&&g->m!=PATH&&g->m!=GLOW&&g->m!=WINDOW&&g->m!=WATER&&g->m!=LAVA&&g->m!=CLOTH){ float s=n.y+.22f*(fbm3(mul(p,1.3f),3)-.45f); if(s>mixf(.95f,.42f,L.snow)){ c=RGB(0xf2f6ff); g->n=n; if(g->m!=NEEDLES&&g->m!=GRASS) g->m=SNOW; else if(g->m==GRASS) g->m=SNOW; } }
  g->a=c; }

static float dist(v3 p){ Hit h={1e9f}; M(p,&h); return h.d; }
static int meet(v3 o,v3 d,float t,float far,Px*g,int fine){ g->t=-1; for(int i=0;i<(fine?300:90)&&t<far;i++){ Hit h={1e9f}; v3 p=add(o,mul(d,t)); M(p,&h); if(h.d<.0009f*t+.0005f&&h.m){
      g->t=t; g->p=p; g->m=h.m; g->id=64+h.m*27+(int)(sat(h.c.x)*2.4f)*9+(int)(sat(h.c.y)*2.4f)*3+(int)(sat(h.c.z)*2.4f); float e=mx(.0015f,.0010f*t),a=dist(V(p.x+e,p.y-e,p.z-e)),b=dist(V(p.x-e,p.y-e,p.z+e)),c=dist(V(p.x-e,p.y+e,p.z-e)),k=dist(V(p.x+e,p.y+e,p.z+e)); g->n=nrm(V(a-b-c+k,-a-b+c+k,-a+b-c+k)); if(dot(g->n,d)>0) g->n=mul(g->n,-1);
      float s=0,w_=1; if(fine) for(int q=1;q<6;q++){ float r=.05f*q*q+.03f; s+=(r-dist(add(p,mul(g->n,r))))*w_; w_*=.62f; } g->ao=sat(1-.85f*s); surface(g,h.q,h.c); return 1; } t+=mx(h.d,.0008f*t+.0008f); } return 0; }
static v3 ray(float x,float y){ return nrm(add(fw,add(mul(rt,(x-Wd*.5f)/focal),mul(up,(Ht*.5f-y)/focal)))); }
static void shapes(int y){ for(int x=0;x<Wd;x++){ Px*g=&G[(size_t)y*Wd+x]; g->ao=1; if(!meet(L.eye,ray(x+.5f,y+.5f),.3f,L.far,g,1)) g->id=0; } }

static float shade_at(v3 p,v3 n){ if(!M) return 1; float r=1,t=.05f; p=add(p,mul(n,.03f)); for(int i=0;i<46&&t<34;i++){ float d=dist(add(p,mul(L.sun,t))); if(d<.003f) return 0; r=mn(r,16*d/t); t+=cl(d,.06f,1.8f); } return sat(r); }
static v3 lit(Px*g,v3 rd,int deep,v3*glow);
static v3 airy(v3 c,float t,v3 p,float x,float y){ (void)x;(void)y; if(front) return c; float f=1-expf(-powf(L.fogd*t,1.25f)); c=mix3(c,L.fog,sat(f)); if(L.mist>0){ float m=L.mist*expf(-mx(p.y,0)/L.misty)*sst(6,46,t)*(.6f+.8f*fbm2(p.x*.09f,p.z*.05f+p.y*.2f,3)); c=mix3(c,mix3(L.fog,V(1,1,1),L.phase==NIGHT?.12f:.25f),sat(m)); } return c; }
static v3 lit(Px*g,v3 rd,int deep,v3*glow){ v3 a=g->a,n=g->n,p=g->p; *glow=V(0,0,0);
  switch(g->m){
  case GLOW: *glow=a; return cl3(mul(a,1.05f));
  case WINDOW: { v3 cold=mix3(RGB(0x26344e),L.sky[2],.35f*sat(.5f+.5f*n.y+.4f*(1-L.night))); float k=sst(.10f,.45f,L.night); *glow=mul(a,k*.55f); return mix3(cold,mul(a,1.06f),k); }
  case LAVA: { float f=n.y<.5f?fbm2((p.x+p.z)*2.1f,p.y*.32f,4)-.06f:fbm2(p.x*.9f,p.z*.9f,5),k=sst(.60f,.36f,f); v3 c=k<.35f?mix3(RGB(0x3a1016),RGB(0xc2331a),k/.35f):k<.75f?mix3(RGB(0xc2331a),RGB(0xff8a24),(k-.35f)/.4f):mix3(RGB(0xff8a24),RGB(0xffe27a),(k-.75f)/.25f); *glow=mul(c,sst(.15f,.7f,k)*.9f); return c; }
  case WATER: { v3 N=nrm(V(.05f*(fbm2(p.x*1.3f,p.z*2.6f,3)-.45f),1,.10f*(fbm2(p.x*.9f+9,p.z*2.8f+4,3)-.45f))); v3 r=sub(rd,mul(N,2*dot(rd,N))); v3 c; Px h; v3 gl; if(!deep&&meet(add(p,V(0,.02f,0)),r,.05f,60,&h,0)){ c=lit(&h,r,1,&gl); c=airy(c,h.t,h.p,0,0); } else { float z=mx(dot(r,fw),.05f); int i; float X=aspect*.5f+dot(r,rt)*focal/z/Ht,Y=.5f-dot(r,up)*focal/z/Ht; c=behind(X,mn(Y,horizon-.005f),&i); }
      float f=.30f+.62f*powf(1-mx(-dot(rd,n),0),2.2f); v3 body=mul(a,.35f+.65f*lum(L.light)); c=mix3(body,c,f); dry=1; Hit q={1e9f}; M(p,&q); dry=0; float e=mx(q.d,0); float ring=e+.10f*(n2(p.x*3,p.z*3)-.5f); if(ring<.13f||(ring>.26f&&ring<.31f)) c=mix3(c,mul(V(1,1,1),.35f+.6f*lum(L.light)),.55f); float gl_=sst(.70f,.78f,n2(p.x*2.2f,p.z*7.5f)*.7f+.3f*n2(p.x*6,p.z*17)); c=add(c,mul(L.light,.16f*gl_));
      for(int i=0;i<L.lamps;i++){ Lamp*l=&L.lamp[i]; v3 d=sub(l->p,p); float D=len(d); v3 H=nrm(sub(mul(d,1/D),rd)); float s=powf(mx(dot(nrm(V(N.x*2,1,N.z*2)),H),0),90)*sat(1.4f-D/(l->reach*2.2f)); c=add(c,mul(l->c,s*.55f*l->power*mx(L.night,.1f))); } return c; } }
  float nl=dot(n,L.sun),sh=1; if(nl>-.05f&&!w->inside) sh=shade_at(p,g->n); if(front&&!w->inside) sh=mx(sh,.0f);
  int soft=g->m==LEAVES||g->m==GRASS||g->m==SNOW||g->m==SAND||g->m==NEEDLES; float k=soft?.45f*sst(-.10f,.10f,nl)+.55f*sst(.20f,.55f,nl):.60f*sst(.0f,.07f,nl)+.40f*sst(.42f,.50f,nl); k*=.12f+.88f*sst(.25f,.6f,sh); if(w->inside) k*=.55f;
  float ao=g->ao<.45f?.52f:g->ao<.75f?mixf(.52f,.86f,(g->ao-.45f)/.3f):mixf(.86f,1,(g->ao-.75f)/.25f);
  v3 s=mul(L.shade,.90f+.22f*n.y),o=had(a,mix3(s,L.light,k)); o=mul(o,mixf(ao,1,.35f*k));
  float rim=powf(1-sat(-dot(n,rd)),3); if(g->m!=GRASS&&g->m!=PATH&&g->m!=SAND&&g->m!=FLAG) o=add(o,mul(had(add(a,V(.12f,.12f,.12f)),mix3(L.sky[2],L.light,.5f)),L.rim*rim*(.35f+.65f*sat(nl+.5f))*g->ao));
  if(g->m==METAL||g->m==GOLD){ v3 H=nrm(sub(L.sun,rd)); float sp=sst(.90f,.95f,dot(n,H))*k; float up_=dot(sub(rd,mul(n,2*dot(rd,n))),V(0,1,0)); o=mul(o,.72f+.62f*sst(-.1f,.45f,up_)); o=add(o,mul(g->m==GOLD?V(1,.86f,.5f):V(.8f,.86f,.95f),.55f*sp)); }
  if(g->m==CRYSTAL){ float f=powf(1-sat(-dot(n,rd)),1.6f); o=add(mul(a,.42f+.35f*k),mul(mix3(a,V(1,1,1),.55f),.55f*f+.22f*sst(.5f,.6f,n.y))); *glow=mul(a,.26f+.2f*f); }
  // lamps make pools of light in three soft steps
  for(int i=0;i<L.lamps;i++){ Lamp*l=&L.lamp[i]; v3 d=sub(l->p,p); float D=len(d); if(D>l->reach) continue; d=mul(d,1/(D+1e-4f)); float f=1-D/l->reach; f*=f; f=.45f*sst(.02f,.16f,f)*sqrtf(f)+.75f*f+.18f*sst(.28f,.36f,f); float nd=sat(dot(n,d)*.75f+.30f); o=add(o,mul(had(add(a,V(.05f,.05f,.05f)),l->c),f*nd*l->power*L.night*(.45f+.55f*ao)*1.35f)); }
  return o; }
static void light(int y){ for(int x=0;x<Wd;x++){ size_t i=(size_t)y*Wd+x; Px*g=&G[i]; E[i]=V(0,0,0); K[i]=0; A[i]=1; float X=(x+.5f)/Ht,Y=(y+.5f)/Ht;
    if(g->t<0){ if(front){ R[i]=V(0,0,0); A[i]=0; continue; } R[i]=behind(X,Y,&g->id); K[i]=sat(lum(R[i])*1.1f); if(g->id==2) E[i]=mul(R[i],.55f); continue; }
    v3 gl,c=lit(g,ray(x+.5f,y+.5f),0,&gl); R[i]=airy(c,g->t,g->p,X,Y); E[i]=mul(gl,expf(-L.fogd*g->t*.6f)); } }

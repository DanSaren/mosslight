// Streams system stats as JSON lines; "--procs" adds the process list. A tiny stand-in for the Python version.
#include <ctype.h>
#include <dirent.h>
#include <fcntl.h>
#include <pwd.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/statvfs.h>
#include <time.h>
#include <unistd.h>
#define MC 257
typedef unsigned long long u64; typedef struct { int pid; u64 tk, st; } pr;
static double now(clockid_t c){ struct timespec t; clock_gettime(c,&t); return t.tv_sec+t.tv_nsec*1e-9; }
static int cpu(u64 s[][2]){ FILE*f=fopen("/proc/stat","r"); char l[512]; int n=0; if(!f) return 0; while(n<MC&&fgets(l,512,f)&&!strncmp(l,"cpu",3)){ u64 v[8]={0}; char*p=l; while(*p&&*p!=' ')p++; for(int i=0;i<8;i++) v[i]=strtoull(p,&p,10); s[n][0]=0; for(int i=0;i<8;i++) s[n][0]+=v[i]; s[n][1]=v[3]+v[4]; n++; } fclose(f); return n; }
static void net(u64*r,u64*t){ *r=*t=0; FILE*f=fopen("/proc/net/dev","r"); char l[512]; if(!f) return; while(fgets(l,512,f)){ char*c=strchr(l,':'); if(!c) continue; *c=0; char*n=l; while(*n==' ')n++; if(!strcmp(n,"lo")) continue; char*p=c+1; for(int i=0;i<16;i++){ u64 x=strtoull(p,&p,10); if(i==0)*r+=x; if(i==8)*t+=x; } } fclose(f); }
static const char*user(unsigned u){ static struct { unsigned u; char n[40]; } c[64]; static int k; for(int i=0;i<k;i++) if(c[i].u==u) return c[i].n; int i=k<64?k++:63; c[i].u=u; struct passwd*p=getpwuid(u); snprintf(c[i].n,40,"%s",p?p->pw_name:"?"); return c[i].n; }
int main(int argc,char**a){ int procs=argc>1&&!strcmp(a[1],"--procs"); static u64 c0[MC][2],c1[MC][2]; int hz=sysconf(_SC_CLK_TCK); long pg=sysconf(_SC_PAGESIZE); static char out[1<<16]; setvbuf(stdout,out,_IOFBF,sizeof out); u64 r0,t0,r1,t1; pr*o=0; int on=0; cpu(c0); net(&r0,&t0); double T=now(CLOCK_MONOTONIC); struct timespec w={0,300000000}; nanosleep(&w,0); w=(struct timespec){2,0};
 for(;;){ int n=cpu(c1); net(&r1,&t1); double N=now(CLOCK_MONOTONIC),dt=N-T; if(dt<.01)dt=.01; u64 m[4]={0}; FILE*f=fopen("/proc/meminfo","r"); char l[1024]; if(f){ while(fgets(l,256,f)){ static const char*K[4]={"MemTotal:","MemAvailable:","SwapTotal:","SwapFree:"}; for(int i=0;i<4;i++) if(!strncmp(l,K[i],strlen(K[i]))) m[i]=strtoull(l+strlen(K[i]),0,10)*1024; } fclose(f); } struct statvfs v={0}; statvfs("/",&v);
  printf("{\"cores\":["); double all=0; for(int i=0;i<n;i++){ u64 d=c1[i][0]-c0[i][0]; double p=d?100.0*(1-(double)(c1[i][1]-c0[i][1])/d):0; if(p<0)p=0; if(!i) all=p; else printf("%s%.1f",i>1?",":"",p); }
  printf("],\"cpu\":%.1f,\"memTotal\":%llu,\"memUsed\":%llu,\"swapTotal\":%llu,\"swapUsed\":%llu,\"diskTotal\":%llu,\"diskUsed\":%llu,\"rx\":%.0f,\"tx\":%.0f,\"uptime\":%.0f",all,m[0],m[0]-m[1],m[2],m[2]-m[3],(u64)v.f_blocks*v.f_frsize,(u64)(v.f_blocks-v.f_bfree)*v.f_frsize,(r1-r0)/dt,(t1-t0)/dt,now(CLOCK_BOOTTIME));
  if(procs){ printf(",\"procs\":["); DIR*d=opendir("/proc"); struct dirent*e; pr*q=0; int k=0,cap=0,first=1; while(d&&(e=readdir(d))){ if(!isdigit((unsigned char)*e->d_name)) continue; snprintf(l,64,"/proc/%.20s/stat",e->d_name); int fd=open(l,O_RDONLY|O_CLOEXEC); if(fd<0) continue; struct stat st; ssize_t z=read(fd,l,1023); int bad=fstat(fd,&st); close(fd); if(z<=0||bad) continue; l[z]=0; char*b=strchr(l,'('),*x=strrchr(l,')'); if(!b||!x||x<b) continue; *x=0; char*p=x+2,state=*p++; u64 F[24]={0}; for(int i=1;i<22;i++) F[i]=strtoull(p,&p,10); int pid=atoi(e->d_name); u64 tk=F[11]+F[12]; if(k==cap){ pr*g=realloc(q,(cap=cap?cap*2:256)*sizeof*q); if(!g) break; q=g; } q[k++]=(pr){pid,tk,F[19]}; if(!F[21]) continue; double c=0; for(int i=0;i<on;i++) if(o[i].pid==pid){ if(o[i].st==F[19]) c=100.0*(tk-o[i].tk)/hz/dt; break; }
    printf("%s{\"pid\":%d,\"name\":\"",first?"":",",pid); first=0; for(unsigned char*s=(unsigned char*)b+1;*s;s++) if(*s<32||*s=='"'||*s=='\\'||*s>126) putchar('?'); else putchar(*s); printf("\",\"user\":\"%s\",\"mine\":%s,\"state\":\"%c\",\"start\":%llu,\"mem\":%llu,\"cpu\":%.1f}",user(st.st_uid),st.st_uid==getuid()?"true":"false",state,F[19],F[21]*(u64)pg,c); } if(d) closedir(d); free(o); o=q; on=k; putchar(']'); }
  puts("}"); if(fflush(stdout)) return 0; memcpy(c0,c1,sizeof c0); r0=r1;t0=t1;T=N; nanosleep(&w,0); } }

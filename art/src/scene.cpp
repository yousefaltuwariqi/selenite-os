// Selenite scene renderer: gypsum dunes + selenite crystals, lit four ways.
// usage: scene <night|day|dusk|eclipse> <w> <h> <spp> <out.ppm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>
#include <algorithm>
using F=float;
struct V{F x,y,z;};
static V operator+(V a,V b){return{a.x+b.x,a.y+b.y,a.z+b.z};}
static V operator-(V a,V b){return{a.x-b.x,a.y-b.y,a.z-b.z};}
static V operator*(V a,F s){return{a.x*s,a.y*s,a.z*s};}
static V operator*(V a,V b){return{a.x*b.x,a.y*b.y,a.z*b.z};}
static F dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;}
static V cross(V a,V b){return{a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};}
static V norm(V a){return a*(1.f/std::sqrt(dot(a,a)));}
static V mix(V a,V b,F t){return a*(1-t)+b*t;}
static F mixf(F a,F b,F t){return a+(b-a)*t;}
static F clamp(F x,F a=0,F b=1){return x<a?a:x>b?b:x;}
static F sstep(F a,F b,F x){F t=clamp((x-a)/(b-a));return t*t*(3-2*t);}
static V expv(V a){return{std::exp(a.x),std::exp(a.y),std::exp(a.z)};}
// ---- noise
static unsigned hsh(int x,int y,int z){unsigned h=x*374761393u+y*668265263u+z*2147483647u;h=(h^(h>>13))*1274126177u;return h^(h>>16);}
static F rnd(int x,int y,int z=0){return (hsh(x,y,z)&0xffffff)/16777216.f;}
static F n2(F x,F y,int s=0){int ix=(int)std::floor(x),iy=(int)std::floor(y);F fx=x-ix,fy=y-iy;fx=fx*fx*fx*(fx*(fx*6-15)+10);fy=fy*fy*fy*(fy*(fy*6-15)+10);
 return mixf(mixf(rnd(ix,iy,s),rnd(ix+1,iy,s),fx),mixf(rnd(ix,iy+1,s),rnd(ix+1,iy+1,s),fx),fy);}
static F n3(F x,F y,F z){int iz=(int)std::floor(z);F fz=z-iz;fz=fz*fz*(3-2*fz);return mixf(n2(x,y,iz+77),n2(x,y,iz+78),fz);}
static F fbm(F x,F y,int o,int s=0){F a=.5,r=0;for(int i=0;i<o;i++){r+=a*n2(x,y,s+i*13);x=x*2.03f+17.1f;y=y*2.01f-9.7f;a*=.5f;}return r;}
// ---- variants
struct Look{V sunDir,sun,amb,skyTop,skyMid,skyHor,haze,glow;F stars,glowAmt,expo,hazeK;V glowSky;F glowSkyAmt;};
static Look L;
static void setLook(const std::string&n){
 if(n=="night") L={norm({-.80f,.25f,.30f}),V{.60f,.86f,1.0f}*.92f,V{.020f,.042f,.056f},V{.0035f,.0090f,.0150f},V{.0085f,.0270f,.0380f},V{.048f,.118f,.138f},V{.030f,.078f,.094f},V{.36f,1.0f,.68f},.80f,.86f,1.0f,.0075f,V{.35f,.62f,.62f},.07f};
 else if(n=="day") L={norm({-.84f,.27f,.10f}),V{1.0f,.90f,.76f}*1.32f,V{.155f,.265f,.375f},V{.070f,.235f,.400f},V{.225f,.470f,.620f},V{.66f,.79f,.82f},V{.50f,.66f,.72f},V{.50f,1.0f,.80f},0.f,.12f,.80f,.0055f,V{1.f,.93f,.8f},.08f};
 else if(n=="dusk") L={norm({-.86f,.135f,.34f}),V{1.0f,.52f,.27f}*1.55f,V{.060f,.118f,.165f},V{.0120f,.0420f,.0700f},V{.070f,.150f,.190f},V{.92f,.46f,.22f},V{.42f,.27f,.20f},V{.45f,1.0f,.72f},.18f,.50f,.90f,.0075f,V{1.f,.48f,.20f},.42f};
 else L={norm({-.80f,.25f,.30f}),V{1.0f,.24f,.075f}*.80f,V{.026f,.0095f,.0095f},V{.0040f,.0022f,.0036f},V{.0170f,.0052f,.0056f},V{.110f,.027f,.012f},V{.066f,.0170f,.0090f},V{1.0f,.33f,.07f},.80f,.95f,1.0f,.0075f,V{1.f,.27f,.08f},.09f};
}
// ---- dunes
static F profile(F t){t-=std::floor(t);const F c=.72f; if(t<c){F u=t/c;return u*u*(1.6f-.6f*u);} F u=(t-c)/(1-c);return 1-u*u*(3-2*u)*.0f-u*(1.0f)-0.f;}
static F height(F x,F z){
 F wx=(fbm(x*.021f,z*.021f,3,5)-.45f)*30, wz=(fbm(x*.018f+9,z*.018f,3,9)-.45f)*34;
 F u=(x*.36f+z*.93f+wx*.9f+wz)*.052f;
 F amp=.40f+1.0f*n2(x*.017f+3,z*.013f,21);
 F h=profile(u)*3.5f*amp;
 F u2=(x*.80f+z*.60f+wz*.8f)*.085f+4.3f;
 h+=profile(u2)*1.25f*n2(x*.05f,z*.05f,33);
 h+=(fbm(x*.03f,z*.03f,3,41)-.45f)*2.2f;
 // calm basin where the crystals stand and under the camera
 F d=std::sqrt((x-8.4f)*(x-8.4f)+(z-24)*(z-24)); h=mixf(1.15f+.16f*(9-std::min(d,9.f))*.18f,h,sstep(5.0f,17.f,d));
 F c=std::sqrt(x*x+z*z); h=mixf(std::min(h,1.3f),h,sstep(4,15,c));
 return h;
}
static F ripples(F x,F z){F w=fbm(x*.35f,z*.35f,2,60)*5;F a=.4f+.6f*n2(x*.16f,z*.16f,71);return std::sin(x*6.0f+z*3.1f+w*2.1f+std::sin(z*.9f+w)*1.1f)*a;}
static V dnormal(F x,F z,F t){F e=std::max(.012f,t*.0011f);F k=.026f*std::exp(-t*.034f);
 auto H=[&](F a,F b){return height(a,b)+(k>.0008f?ripples(a,b)*k:0.f);};
 return norm({H(x-e,z)-H(x+e,z),2*e,H(x,z-e)-H(x,z+e)});}
static F mtn(F a){return .012f+.052f*fbm(a*3.2f+4,1.3f,5,90)*sstep(-1.4f,.4f,-a+.3f)+.020f*fbm(a*7+1,7.7f,4,91);}
// ---- crystals: convex polyhedra
struct Pl{V n;F d;};
struct Cr{std::vector<Pl> p;V ax,u,v,c;F len,r;};
static std::vector<Cr> C;
static void addCr(V base,V ax,F rot,F len,F a,F b,F tip,F tilt){
 Cr c;c.ax=norm(ax);V up=std::fabs(c.ax.y)<.95f?V{0,1,0}:V{0,0,1};V u=norm(cross(up,c.ax)),v=cross(c.ax,u);
 V U=u*std::cos(rot)+v*std::sin(rot),W=cross(c.ax,U);c.u=U;c.v=W;c.c=base;c.len=len;c.r=std::max(a,b);
 auto add=[&](V n,V pt){n=norm(n);c.p.push_back({n,dot(n,pt)});};
 F cs=std::cos(.62f),sn=std::sin(.62f);
 for(int s:{-1,1}){ add(W*(F)s,base+W*(b*s)); for(int q:{-1,1}) add(U*(cs*q)+W*(sn*s),base+U*(a*q)); }
 V top=base+c.ax*len;
 add(c.ax*tip+U*1.f+W*tilt,top+U*(a*.12f)); add(c.ax*tip-U*.72f+W*(tilt*.5f),top-U*(a*.05f)); add(c.ax*1.4f+W*(.9f+tilt),top+W*(b*.25f)-c.ax*(len*.02f));
 add(c.ax*-1.f,base-c.ax*2.5f);
 C.push_back(c);
}
struct Hit{F t0,t1;V n0,n1;int id;F edge;};
static bool hitCr(const Cr&c,V o,V d,Hit&h){F t0=-1e9,t1=1e9,t0b=-1e9;V n0{0,1,0},n1{0,1,0};
 for(auto&p:c.p){F dn=dot(p.n,d),dd=p.d-dot(p.n,o);if(std::fabs(dn)<1e-7f){if(dd<0)return false;continue;}F t=dd/dn;if(dn<0){if(t>t0){t0b=t0;t0=t;n0=p.n;}else if(t>t0b)t0b=t;}else if(t<t1){t1=t;n1=p.n;}}
 if(t0>=t1||t1<=1e-4f)return false;h.t0=t0;h.t1=t1;h.n0=n0;h.n1=n1;h.edge=t0-t0b;return true;}
static bool nearest(V o,V d,F tmax,Hit&b,int skip=-1){bool ok=false;F best=tmax;for(int i=0;i<(int)C.size();i++){if(i==skip)continue;Hit h;if(hitCr(C[i],o,d,h)&&h.t0>1e-4f&&h.t0<best){best=h.t0;b=h;b.id=i;ok=true;}}return ok;}
// ---- sky
static V sky(V d,bool st){
 F y=clamp(d.y,-.02f,1);F t=std::pow(clamp(y),.52f);V c=t<.42f?mix(L.skyHor,L.skyMid,sstep(0,.42f,t)):mix(L.skyMid,L.skyTop,sstep(.42f,.95f,t));
 F s=std::max(0.f,dot(d,norm({L.sunDir.x*.85f,L.sunDir.y*.55f,L.sunDir.z+.25f})));c=c+L.glowSky*(L.glowSkyAmt*(std::pow(s,5)*.45f+std::pow(s,28)*.35f));
 F cl=fbm(d.x/(d.y+.16f)*1.1f+3,d.z/(d.y+.16f)*3.6f,5,120);F band=sstep(.50f,.80f,cl)*sstep(.015f,.10f,y)*sstep(.62f,.18f,y);c=mix(c,L.skyHor*1.02f,band*.30f);
 if(st&&L.stars>0&&d.y>0){
  F a=std::atan2(d.x,d.z),b=std::asin(d.y);
  F mw=std::exp(-std::pow((b-.42f-a*.62f)*3.4f,2.f));F dust=fbm(a*6,b*6,5,140);
  c=c+mix(L.skyHor,V{.5f,.55f,.55f},.5f)*(mw*std::pow(dust,2.2f)*.34f*L.stars);
  for(int l=0;l<3;l++){F sc=l==0?95.f:l==1?170.f:290.f;F X=a*std::cos(b)*sc,Y=b*sc;int ix=(int)std::floor(X),iy=(int)std::floor(Y);
   F r=rnd(ix,iy,200+l);F dens=(l==0?.0022f:l==1?.007f:.020f)*(1+mw*2.6f);if(r<dens){F sx=ix+.3f+.4f*rnd(ix,iy,210+l),sy=iy+.3f+.4f*rnd(ix,iy,220+l);F dd=(X-sx)*(X-sx)+(Y-sy)*(Y-sy);F br=std::pow(rnd(ix,iy,230+l),3.f)*1.3f+.12f;
    F w=l==0?.0055f:l==1?.013f:.030f;F g=std::exp(-dd/w)*br*L.stars*sstep(.02f,.22f,d.y);V tint=mix(V{.75f,.9f,1.f},V{1.f,.88f,.72f},rnd(ix,iy,240+l));c=c+tint*g;}}
 }
 F az=std::atan2(d.x,d.z);F m=mtn(az);if(d.y<m){F k=sstep(m,m-.0016f,d.y);V mc=mix(L.haze,L.skyMid,.42f)*.88f;c=mix(c,mix(mc,L.haze,sstep(m,0.f,d.y)*.75f),k);}
 return c;
}
// light reaching point p from the sun (heightfield soft shadow + coloured crystal shadow)
static V sunVis(V p,V l){F s=1,t=.05f;for(int i=0;i<64&&t<70;i++){V q=p+l*t;if(q.y>9.5f)break;F dh=q.y-height(q.x,q.z);s=std::min(s,.5f+.5f*dh/(.035f*t+.004f));if(s<=0)break;t+=std::max(.07f,std::fabs(dh)*.55f)+t*.012f;}
 s=clamp(s);s=s*s*(3-2*s);V r{s,s,s};
 for(auto&c:C){Hit h;if(hitCr(c,p,l,h)){F len=h.t1-std::max(0.f,h.t0);V a=mix(V{1,1,1},L.glow,.55f);F k=std::exp(-len*.55f);r=r*(a*(.25f+.6f*k));}}
 return r;}
static V spill(V p,V n){V s{0,0,0};for(auto&c:C){V q=c.c+c.ax*(c.len*.30f);V d=q-p;F r2=dot(d,d);V l=d*(1/std::sqrt(r2));s=s+L.glow*(clamp(dot(n,l)*.6f+.4f)*c.len*c.r*.62f/(r2+1.6f));}return s*L.glowAmt;}
static V dune(V p,F t,V rd){
 V n=dnormal(p.x,p.z,t);F nl=clamp(dot(n,L.sunDir)*.92f+.08f);V vis=nl>0?sunVis(p+n*.02f,L.sunDir):V{0,0,0};
 V alb{.90f,.905f,.90f};F g=fbm(p.x*1.3f,p.z*1.3f,3,300);alb=alb*(.93f+.12f*g);
 F ao=clamp(.62f+.38f*n.y)*clamp(.78f+.10f*(p.y-.3f));
 V c=alb*(L.sun*vis*nl+L.amb*(ao*(.72f+.28f*n.y)));
 F back=std::pow(clamp(dot(rd,L.sunDir)),6);c=c+L.sun*vis*(back*.10f);
 c=c+alb*spill(p,n);
 F contact=1;for(auto&k:C){V q=p-k.c;F r=std::sqrt(q.x*q.x+q.z*q.z);contact*=mixf(.62f,1,sstep(k.r*.5f,k.r*2.1f,r));}c=c*contact;
 if(t<34){int gx=(int)std::floor(p.x*46),gz=(int)std::floor(p.z*46);F r=rnd(gx,gz,310);if(r>.9945f){V f=norm(n+V{rnd(gx,gz,311)-.5f,rnd(gx,gz,312)-.5f,rnd(gx,gz,313)-.5f}*1.1f);F sp=std::pow(clamp(dot(f,norm(L.sunDir-rd))),26);c=c+(L.sun*vis+L.glow*L.glowAmt*.12f)*(sp*1.7f*sstep(34,8,t));}}
 F hz=1-std::exp(-t*L.hazeK-t*t*.00006f);return mix(c,L.haze,clamp(hz));}
static bool march(V o,V d,F&t,F tmax){t=.02f;F pt=t;if(o.y<height(o.x,o.z))return false;for(int i=0;i<420&&t<tmax;i++){V p=o+d*t;if(p.y>11&&d.y>=0)return false;F dh=p.y-height(p.x,p.z);if(dh<.0006f*t){F a=pt,b=t;for(int k=0;k<9;k++){F m=.5f*(a+b);V q=o+d*m;if(q.y<height(q.x,q.z))b=m;else a=m;}t=b;return true;}pt=t;t+=std::max(.006f+t*.0007f,dh*.42f);}return false;}
static V trace(V o,V d,int dep,int skip=-1);
static V env(V o,V d){F t;if(march(o,d,t,260))return dune(o+d*t,t,d);return sky(norm(d),false);}
static V crystal(const Hit&h,V o,V d,int dep){
 const Cr&c=C[h.id];V p=o+d*h.t0;V q=p-c.c;F cu=dot(q,c.u),cv=dot(q,c.v),ca=dot(q,c.ax);
 // satin fibres running along the crystal
 F fib=n2(cu*34+cv*21,ca*.35f,401)-.5f,fib2=n2(cu*95+cv*60,ca*.8f,402)-.5f;
 V n=norm(h.n0+c.u*(fib*.10f+fib2*.07f)+c.v*(fib*.07f));
 F co=clamp(-dot(n,d));F fr=.055f+.945f*std::pow(1-co,5.f);
 V r=d-n*(2*dot(n,d));V refl=dep<2?trace(p+h.n0*.004f,norm(r),dep+1,h.id):sky(norm(r),false);
 F eta=1/1.522f,k=1-eta*eta*(1-co*co);V td=norm(d*eta+n*(eta*co-std::sqrt(std::max(0.f,k))));
 V tr{1,1,1},acc{0,0,0};V ip=p-h.n0*.003f;V idr=td;V out{0,0,0};
 for(int b=0;b<4;b++){
  Hit e;if(!hitCr(c,ip,idr,e))break;F len=e.t1;const int N=9;F dt=len/N;
  for(int i=0;i<N;i++){V s=ip+idr*(dt*(i+.5f));V w=s-c.c;F a=dot(w,c.ax)/c.len,su=dot(w,c.u),sv=dot(w,c.v);
   F veil=n3(su*5.5f+sv*2,dot(w,c.ax)*.38f,sv*5+h.id*7.f);veil=sstep(.52f,.86f,veil);F fine=n2(su*26+sv*17,dot(w,c.ax)*.24f,410+h.id);
   F dens=.10f+1.15f*veil+.34f*fine*fine+.55f*sstep(.35f,-.05f,a);
   Hit lh;F ld=hitCr(c,s,L.sunDir,lh)?lh.t1:.0f;V lt=L.sun*std::exp(-ld*.55f);
   F gl=(.10f+.95f*std::exp(-std::max(0.f,a)*2.6f))*(.35f+.9f*veil+.5f*fine);
   V sc=lt*.62f+L.amb*1.25f+L.glow*(L.glowAmt*.92f*gl);
   F al=1-std::exp(-dens*dt);acc=acc+tr*sc*al;tr=tr*expv(V{-.10f,-.028f,-.045f}*dt)*(1-al);}
  V xp=ip+idr*e.t1;V xn=e.n1;F ci=clamp(dot(idr,xn));F e2=1.522f,kk=1-e2*e2*(1-ci*ci);
  if(kk>0){F f2=.055f+.945f*std::pow(1-std::sqrt(kk),5.f);V od=norm(idr*e2+xn*(std::sqrt(kk)-e2*ci));V bg=dep<2?trace(xp+xn*.004f,od,dep+1,h.id):env(xp+xn*.004f,od);out=out+tr*bg*(1-f2);tr=tr*f2;if(f2<.12f)break;}
  idr=norm(idr-xn*(2*dot(idr,xn)));ip=xp-xn*.003f;}
 V in=acc+out;V col=in*(1-fr)+refl*fr;
 V hv=norm(L.sunDir-d);F sp=std::pow(clamp(dot(n,hv)),90)*1.5f+std::pow(clamp(dot(n,hv)),14)*.13f;col=col+L.sun*sp;
 F ed=sstep(.085f,.0f,h.edge);col=col+(L.sun*.24f+L.glow*(L.glowAmt*.20f)+L.amb*.5f)*ed;
 F hz=1-std::exp(-h.t0*L.hazeK*.6f);return mix(col,L.haze,hz);}
static V trace(V o,V d,int dep,int skip){Hit h;F td;bool g=march(o,d,td,420);if(nearest(o,d,g?td:1e8f,h,skip))return crystal(h,o,d,dep);if(g)return dune(o+d*td,td,d);return sky(d,dep==0);}
static F tone(F x){x=std::max(0.f,x);F a=2.51f,b=.03f,c=2.43f,d=.59f,e=.14f;x*=.80f;return std::pow(clamp((x*(a*x+b))/(x*(c*x+d)+e)),1/2.2f);}
int main(int ac,char**av){
 setLook(av[1]);int W=atoi(av[2]),H=atoi(av[3]),S=atoi(av[4]);
 // the standing crystals: a tall pair, leaning companions, shards at the foot
 addCr({8.2f,.4f,24.0f},{-.10f,1,.05f},.35f,9.4f,.98f,.56f,.85f,.25f);
 addCr({9.9f,.4f,24.9f},{.20f,1,.10f},-.35f,7.3f,.80f,.50f,.95f,-.2f);
 addCr({6.9f,.5f,23.3f},{-.42f,1,-.08f},.75f,5.0f,.60f,.38f,.9f,.2f);
 addCr({11.5f,.5f,24.0f},{.62f,1,-.05f},.10f,4.3f,.52f,.34f,.8f,.1f);
 addCr({8.9f,.6f,22.7f},{.12f,1,-.30f},-.7f,3.3f,.46f,.30f,1.f,.3f);
 addCr({6.0f,.6f,22.6f},{-.85f,1,-.25f},.2f,2.3f,.33f,.22f,.9f,0);
 addCr({10.5f,.6f,22.2f},{.55f,1,-.42f},.9f,2.1f,.31f,.20f,.9f,.1f);
 addCr({3.1f,.7f,20.4f},{-.25f,1,.1f},.4f,1.25f,.20f,.13f,.9f,.1f);
 addCr({3.6f,.7f,20.7f},{.4f,1,.0f},-.2f,.85f,.15f,.10f,.9f,.1f);
 V o{0,4.15f,0};F pitch=.075f;V fw{0,std::sin(pitch),std::cos(pitch)},rt{1,0,0},up=cross(fw,rt);F foc=1.98f;
 std::vector<unsigned char> im((size_t)W*H*3);
 #pragma omp parallel for schedule(dynamic,4)
 for(int y=0;y<H;y++)for(int x=0;x<W;x++){V c{0,0,0};
  for(int s=0;s<S;s++){F jx=(s+.5f)/S,jy=std::fmod((s+.5f)*.618034f+.31f,1.f);if(S==1)jx=jy=.5f;
   F a=((x+jx)/W*2-1),b=-((y+jy)/H*2-1)*H/W;V d=norm(rt*a+up*b+fw*foc);V k=trace(o,d,0);k={std::min(k.x,6.f),std::min(k.y,6.f),std::min(k.z,6.f)};c=c+k;}
  c=c*(L.expo/S);F dz=(rnd(x,y,501)+rnd(x,y,502)-1)*1.25f;unsigned char*p=&im[((size_t)y*W+x)*3];
  p[0]=(unsigned char)clamp(tone(c.x)*255+dz+.5f,0,255);p[1]=(unsigned char)clamp(tone(c.y)*255+dz+.5f,0,255);p[2]=(unsigned char)clamp(tone(c.z)*255+dz+.5f,0,255);}
 FILE*f=fopen(av[5],"wb");fprintf(f,"P6\n%d %d\n255\n",W,H);fwrite(im.data(),1,im.size(),f);fclose(f);
}

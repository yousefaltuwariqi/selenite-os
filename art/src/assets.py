#!/usr/bin/env python3
"""Generates every Selenite image asset except the 4K scenes.
usage: assets.py <root-tree>      (writes into <root>/usr/share/...)"""
import sys, os, math, json, subprocess, shutil
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image, ImageFilter
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'..','out'); ROOT=sys.argv[1]
SH=os.path.join(ROOT,'usr/share'); ASSET=os.path.join(SH,'selenite')
def mk(p): os.makedirs(p,exist_ok=True); return p
def w(path,txt): mk(os.path.dirname(path)); open(path,'w').write(txt)
def png(svg,size,path):
    mk(os.path.dirname(path)); subprocess.run(['rsvg-convert','-w',str(size),'-h',str(size),'-o',path],input=svg.encode(),check=True)

# ---------------------------------------------------------------- the moon
TEX=np.asarray(Image.open(os.path.join(HERE,'moon_color.jpg')).convert('L'),dtype=np.float32)/255
def moon(size,phase,earth=.035,tint=(.95,1.0,.985),gain=1.08,ss=2):
    """phase 0..1: 0 new, .25 first quarter, .5 full. returns RGBA array"""
    n=size*ss; r=n/2*.985
    y,x=np.mgrid[0:n,0:n].astype(np.float32); x=(x-n/2+.5)/r; y=-(y-n/2+.5)/r
    d2=x*x+y*y; inside=d2<1; z=np.sqrt(np.clip(1-d2,0,1))
    lon=np.arctan2(x,z); lat=np.arcsin(np.clip(y,-1,1)); H,W=TEX.shape
    u=((lon/(2*math.pi)+.5)*W)%W; v=np.clip((.5-lat/math.pi)*H,0,H-1.01)
    x0=np.floor(u).astype(int); y0=np.floor(v).astype(int); fx=u-x0; fy=v-y0; x1=(x0+1)%W; y1=np.minimum(y0+1,H-1); x0%=W
    t=(TEX[y0,x0]*(1-fx)+TEX[y0,x1]*fx)*(1-fy)+(TEX[y1,x0]*(1-fx)+TEX[y1,x1]*fx)*fy
    t=np.clip(.16+.74*np.clip((t-.16)/.62,0,1.15)**.92,0,1.0)
    a=phase*2*math.pi; sx,sz=math.sin(a),-math.cos(a)
    mu0=x*sx+z*sz; lit=np.clip(mu0*4.2+.05,0,1)*np.clip(mu0+.42,0,1)**.35      # the moon is a very flat reflector
    lum=t*gain*lit
    al=np.clip(lit*1.6,0,1)*.99+earth*(1-np.clip(lit*1.6,0,1))
    edge=np.clip((1-np.sqrt(d2))*r/1.2,0,1); al=np.where(inside,al*edge,0)
    c=np.stack([np.where(lit>.01,lum/np.maximum(np.clip(lit*1.6,0,1),.02),.55)*k for k in tint],-1)
    rgba=np.concatenate([np.clip(c,0,1),al[...,None]],-1)
    im=Image.fromarray((rgba*255+.5).astype(np.uint8),'RGBA')
    pm=Image.fromarray((np.concatenate([np.clip(c,0,1)*al[...,None],al[...,None]],-1)*255+.5).astype(np.uint8),'RGBA').resize((size,size),Image.LANCZOS)
    q=np.asarray(pm).astype(np.float32); A=q[...,3:]/255; rgb=np.where(A>0,q[...,:3]/np.maximum(A,1e-3),0)
    return Image.fromarray(np.concatenate([np.clip(rgb,0,255),q[...,3:]],-1).astype(np.uint8),'RGBA')
def moons():
    d=mk(os.path.join(ASSET,'moon'))
    def one(i): moon(560,i/30).save(f'{d}/phase-{i:02d}.png',optimize=False)
    with ThreadPoolExecutor(6) as ex: list(ex.map(one,range(30)))
    moon(560,.5,tint=(1.0,.40,.20),gain=.95).save(f'{d}/eclipse.png')
    # boot splash: the moon fills as the machine starts
    p=mk(os.path.join(SH,'plymouth/themes/selenite'))
    def fr(i): moon(220,.012+.488*i/40,earth=.09).save(f'{p}/moon-{i:02d}.png')
    with ThreadPoolExecutor(6) as ex: list(ex.map(fr,range(41)))

def glow(size,rgb,k=2.4):
    y,x=np.mgrid[0:size,0:size].astype(np.float32); r=np.hypot(x-size/2+.5,y-size/2+.5)/(size/2)
    a=np.clip(1-r,0,1)**k; im=np.zeros((size,size,4),np.uint8); im[...,:3]=rgb
    im[...,3]=np.clip(a*255+np.random.default_rng(1).random((size,size))-.5,0,255); return Image.fromarray(im,'RGBA')

def scenes():
    d=mk(os.path.join(ASSET,'scenes'))
    for v in ('night','day','dusk','eclipse'): shutil.copy(f'{OUT}/{v}.jpg',d)
    glow(900,(170,232,214)).save(f'{d}/halo-night.png'); glow(900,(255,120,60)).save(f'{d}/halo-eclipse.png')
    def still(v,ph,tint,halo,ga,name,al=1.):
        b=Image.open(f'{OUT}/{v}.jpg').convert('RGBA'); s=int(b.height*.17); cx,cy=int(b.width*.285),int(b.height*.25)
        if halo:
            h=glow(s*5,halo); h.putalpha(h.getchannel('A').point(lambda a:int(a*ga))); b.alpha_composite(h,(max(0,cx-h.width//2),max(0,cy-h.height//2)),(max(0,h.width//2-cx),max(0,h.height//2-cy)))
        m=moon(s,ph,tint=tint); m.putalpha(m.getchannel('A').point(lambda a:int(a*al))); b.alpha_composite(m,(cx-s//2,cy-s//2))
        b=b.convert('RGB')
        for wn,res in name.items(): b.resize(res,Image.LANCZOS).save(mk(os.path.dirname(wn)) and wn,quality=92,subsampling=0)
    W=os.path.join(SH,'wallpapers')
    J=[('night',.42,(.93,1,.98),(170,232,214),.34,{f'{W}/Selenite/contents/images_dark/3840x2160.jpg':(3840,2160),f'{SH}/sddm/themes/selenite/background.jpg':(2560,1440),f'{W}/SeleniteNight/contents/images/3840x2160.jpg':(3840,2160)},1.),
       ('day',.36,(.97,1,1),None,0,{f'{W}/Selenite/contents/images/3840x2160.jpg':(3840,2160),f'{W}/SeleniteDay/contents/images/3840x2160.jpg':(3840,2160)},.62),
       ('dusk',.10,(1,.95,.88),(255,190,140),.22,{f'{W}/SeleniteDusk/contents/images/3840x2160.jpg':(3840,2160)},.95),
       ('eclipse',.5,(1.0,.42,.22),(255,110,50),.42,{f'{W}/SeleniteEclipse/contents/images/3840x2160.jpg':(3840,2160)},1.)]
    with ThreadPoolExecutor(4) as ex: list(ex.map(lambda j:still(j[0],j[1],j[2],j[3],j[4],j[5],j[6]),J))
    for i,n in (('Selenite','Selenite (day and night)'),('SeleniteNight','Selenite Night'),('SeleniteDay','Selenite Day'),('SeleniteDusk','Selenite Dusk'),('SeleniteEclipse','Selenite Eclipse')):
        w(f'{W}/{i}/metadata.json',json.dumps({"KPlugin":{"Id":i,"Name":n,"License":"CC-BY-SA-4.0","Authors":[{"Name":"Selenite OS"}]}},indent=1))

# ---------------------------------------------------------------- logo + icons
def logo(moonc=('#F4F8F6','#BFD3D2'),c1='#C9F7E1',c2='#7FDDB6',c3='#3FA583',bg=None):
    b=bg or ''
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><defs><linearGradient id="m" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{moonc[0]}"/><stop offset="1" stop-color="{moonc[1]}"/></linearGradient></defs>{b}
<mask id="k"><rect width="64" height="64" fill="#fff"/><circle cx="41.500" cy="25" r="20.500" fill="#000"/></mask><circle cx="29.500" cy="34" r="26.500" fill="url(#m)" mask="url(#k)"/>
<g transform="rotate(13 43 28)"><path fill="{c2}" d="M43 5 L35.500 15 V45 L43 50 Z"/><path fill="{c1}" d="M43 5 L51.500 17 V43.500 L43 50 Z"/><path fill="{c3}" d="M35.500 15 L43 20 V50 L35.500 45Z"/><path fill="#fff" fill-opacity=".55" d="M43 5 L51.500 17 L43 20 Z"/></g></svg>'''
def tile(inner,a='#22323A',b='#0F181D'):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><defs><linearGradient id="t" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient></defs><rect x="4" y="4" width="56" height="56" rx="14" fill="url(#t)"/><rect x="4.5" y="4.5" width="55" height="55" rx="13.5" fill="none" stroke="#fff" stroke-opacity=".12"/>{inner}</svg>'
def nest(svg,s=.62):
    body=svg[svg.index('>')+1:svg.rindex('</svg>')]; o=32*(1-s); return f'<g transform="translate({o} {o}) scale({s})">{body}</g>'
G={ # glyphs drawn on a 24px box
'documents':'M7 4h7l4 4v12H7z M9.5 11h6M9.5 14h6M9.5 17h4','download':'M12 5v9M8 11l4 4 4-4M6 19h12','music':'M9 17V6l9-2v11M9 17a2.2 2.2 0 1 1-4.4 0 2.2 2.2 0 0 1 4.4 0zM18 15a2.2 2.2 0 1 1-4.4 0 2.2 2.2 0 0 1 4.4 0z',
'pictures':'M4 6h16v12H4zM4 16l5-5 4 4 2.5-2.5L20 17M15.5 9.2h.01','videos':'M4 7h11v10H4zM15 11l5-3v8l-5-3','games':'M8 8h8a5 5 0 0 1 5 5v1.5a2.5 2.5 0 0 1-4.5 1.5L15 14.5H9L7.500 16A2.500 2.500 0 0 1 3 14.500V13a5 5 0 0 1 5-5zM8 10.500v3M6.500 12h3M16 11h.01M17.500 12.700h.01',
'home':'M4 12l8-7 8 7M6.500 10.500V19h11v-8.500M10.500 19v-4.500h3V19','desktop':'M4 6h16v10H4zM9 20h6M12 16v4','public':'M8.500 11a2.500 2.500 0 1 0 0-5 2.500 2.500 0 0 0 0 5zM4 18c0-3 2-4.500 4.500-4.500S13 15 13 18M15.500 11a2.200 2.200 0 1 0 0-4.400M16 13.600c2.500 0 4 1.500 4 4.400','templates':'M5 5h14v4H5zM5 12h6v7H5zM14 12h5v7h-5z','cloud':'M7 17h10a3.500 3.500 0 0 0 .5-7A5.500 5.500 0 0 0 7 9.500 3.800 3.800 0 0 0 7 17z','code':'M9 8l-4 4 4 4M15 8l4 4-4 4','remote':'M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16zM4 12h16M12 4c3 3 3 13 0 16M12 4c-3 3-3 13 0 16'}
def folder(g=None,open_=False):
    gl=f'<path d="{G[g]}" transform="translate(20 25.500)" fill="none" stroke="#134036" stroke-opacity=".78" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>' if g else ''
    front='M5 27a4 4 0 0 1 4-4H55a4 4 0 0 1 4 4V50a5 5 0 0 1-5 5H10a5 5 0 0 1-5-5Z' if not open_ else 'M10.500 30a4 4 0 0 1 3.900-3H60a3 3 0 0 1 2.900 3.700L58 51a5 5 0 0 1-4.800 4H9a4 4 0 0 1-3.900-4.900Z'
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><defs><linearGradient id="a" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#4FA98A"/><stop offset="1" stop-color="#2E7D66"/></linearGradient><linearGradient id="b" x1="0" y1="0" x2=".35" y2="1"><stop offset="0" stop-color="#E4FBF0"/><stop offset=".45" stop-color="#B4EFD3"/><stop offset="1" stop-color="#7FD6B1"/></linearGradient></defs>
<path fill="url(#a)" d="M5 15a5 5 0 0 1 5-5H23a5 5 0 0 1 3.700 1.600L30 15H54a5 5 0 0 1 5 5V46H5Z"/><rect x="9" y="18.500" width="46" height="12" rx="2" fill="#F7FBFA"/><path fill="url(#b)" d="{front}"/><path fill="#fff" fill-opacity=".6" d="M9 23H55a4 4 0 0 1 4 4v1a4 4 0 0 0-4-4H9a4 4 0 0 0-4 4v-1a4 4 0 0 1 4-4Z" opacity="{0 if open_ else 1}"/>{gl}</svg>'''
def trash(full):
    p='<path d="M24 16l6-7 7 4 6-3 2 7z" fill="#F7FBFA" stroke="#B9CBCB"/>' if full else ''
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#EAF4F2"/><stop offset="1" stop-color="#9DB7B7"/></linearGradient></defs>{p}<path fill="url(#g)" d="M14 20H50L46.500 53A5 5 0 0 1 41.500 57.500H22.500A5 5 0 0 1 17.500 53Z"/><rect x="11" y="15" width="42" height="7" rx="3.500" fill="#DCE9E8"/><path d="M25 29l1.500 20M32 29v20M39 29l-1.500 20" stroke="#5E7A7C" stroke-width="2.600" stroke-linecap="round"/></svg>'
ECL='<circle cx="32" cy="32" r="17.500" fill="none" stroke="#FF8A4C" stroke-width="3.500"/><circle cx="32" cy="32" r="22" fill="none" stroke="#FF8A4C" stroke-opacity=".28" stroke-width="4"/><circle cx="32" cy="32" r="15.500" fill="#0D0706"/><circle cx="43.500" cy="20" r="3.600" fill="#FFE3D0"/>'
def icons():
    I=mk(os.path.join(SH,'icons/Selenite')); P=f'{I}/scalable/places'; A=f'{I}/scalable/apps'
    names={None:['folder','inode-directory','folder-blue','folder-default'],'documents':['folder-documents','folder-document','folder-text'],'download':['folder-download','folder-downloads'],'music':['folder-music','folder-sound'],'pictures':['folder-pictures','folder-picture','folder-image','folder-images'],'videos':['folder-videos','folder-video'],'games':['folder-games','folder-steam'],'home':['user-home','folder-home','user-home-open'],'desktop':['user-desktop','folder-desktop'],'public':['folder-public','folder-publicshare'],'templates':['folder-templates'],'cloud':['folder-cloud','folder-onedrive'],'code':['folder-development','folder-git','folder-projects','folder-script'],'remote':['folder-network','folder-remote']}
    for g,ns in names.items():
        for n in ns: w(f'{P}/{n}.svg',folder(g))
    w(f'{P}/folder-open.svg',folder(None,True)); w(f'{P}/user-trash.svg',trash(False)); w(f'{P}/user-trash-full.svg',trash(True))
    L=logo(); w(f'{P}/start-here.svg',L); w(f'{P}/start-here-kde.svg',L); w(f'{P}/distributor-logo.svg',L)
    w(f'{A}/selenite.svg',L); w(f'{A}/selenite-hub.svg',tile(nest(L)))
    w(f'{A}/selenite-eclipse.svg',tile(ECL,'#3A2018','#150B08'))
    w(f'{A}/selenite-installer.svg',tile('<path d="M32 13v22M22.500 27l9.500 9.500 9.500-9.500" fill="none" stroke="#9FE8C5" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/><path d="M15 38v7a5 5 0 0 0 5 5h24a5 5 0 0 0 5-5v-7" fill="none" stroke="#E6EEEC" stroke-width="5" stroke-linecap="round"/>'))
    w(f'{A}/selenite-run.svg',tile('<rect x="14" y="17" width="36" height="30" rx="5" fill="#E6EEEC"/><path d="M14 22a5 5 0 0 1 5-5h26a5 5 0 0 1 5 5v2H14z" fill="#9FE8C5"/><path d="M28 29.500v12l10-6z" fill="#1F6B54"/>'))
    st='fill="none" stroke="#9FE8C5" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"'
    w(f'{A}/selenite-look.svg',tile('<circle cx="32" cy="32" r="15.500" fill="#E6EEEC"/><path d="M32 16.500a15.500 15.500 0 0 1 0 31z" fill="#3FA583"/>'))
    w(f'{A}/selenite-play.svg',tile('<path d="M22 21h20a12 12 0 0 1 12 12v4.500a6 6 0 0 1-10.800 3.600L39.500 37h-15l-3.700 4.100A6 6 0 0 1 10 37.500V33a12 12 0 0 1 12-12z" fill="#E6EEEC"/><path d="M22 25.500v8M18 29.500h8" stroke="#1F6B54" stroke-width="3.200" stroke-linecap="round"/><circle cx="39.500" cy="31.500" r="2.300" fill="#1F6B54"/><circle cx="44" cy="27.500" r="2.300" fill="#1F6B54"/>'))
    w(f'{A}/selenite-rewind.svg',tile(f'<path d="M20 25h16a10 10 0 0 1 0 20H24" {st}/><path d="M26.500 18.500L20 25l6.500 6.500" {st}/>'))
    w(f'{A}/selenite-about.svg',tile(f'<path d="M32 30v13" {st}/><circle cx="32" cy="21.500" r="3.200" fill="#9FE8C5"/>'))
    w(f'{A}/selenite-peek.svg','<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><rect x="30" y="12" width="4" height="40" rx="2" fill="#8FA2A6"/></svg>')
    for n in ('org.kde.dolphin','system-file-manager'): w(f'{A}/{n}.svg',folder())
    H=f'{SH}/icons/hicolor'
    for n in ('selenite','selenite-hub','selenite-eclipse','selenite-installer','selenite-run','selenite-look','selenite-play','selenite-rewind','selenite-about','selenite-peek'):
        s=open(f'{A}/{n}.svg').read(); w(f'{H}/scalable/apps/{n}.svg',s); png(s,256,f'{H}/256x256/apps/{n}.png'); png(s,48,f'{H}/48x48/apps/{n}.png')
    for t,inh,nm in (('Selenite','Papirus-Dark,breeze-dark,hicolor','Selenite'),('SeleniteDay','Papirus-Light,breeze,hicolor','Selenite Day')):
        d=f'{SH}/icons/{t}'
        if t!='Selenite': shutil.copytree(f'{I}/scalable',f'{d}/scalable',dirs_exist_ok=True); w(f'{d}/scalable/apps/selenite.svg',logo(('#35505A','#152329'),'#7FDDB6','#3FA583','#14805F'))
        w(f'{d}/index.theme',f'[Icon Theme]\nName={nm}\nComment=Selenite folders and app icons on top of Papirus\nInherits={inh}\nFollowsColorScheme=true\nExample=folder\nDirectories=scalable/places,scalable/apps\n\n[scalable/places]\nContext=Places\nSize=64\nMinSize=16\nMaxSize=512\nType=Scalable\n\n[scalable/apps]\nContext=Applications\nSize=64\nMinSize=16\nMaxSize=512\nType=Scalable\n')
    w(f'{ASSET}/logo.svg',L); png(L,512,f'{ASSET}/logo.png'); png(L,128,f'{SH}/plymouth/themes/selenite/logo.png')
    w(f'{ASSET}/wordmark.txt','Selenite')

if __name__=='__main__':
    np.random.seed(4)
    jobs=[moons,icons]+([scenes] if os.path.exists(f'{OUT}/eclipse.jpg') else [])
    with ThreadPoolExecutor(3) as ex:
        for f in [ex.submit(j) for j in jobs]: f.result()
    print('assets ok',[j.__name__ for j in jobs])

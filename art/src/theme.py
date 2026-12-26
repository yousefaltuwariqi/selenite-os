#!/usr/bin/env python3
"""Generates colour schemes, the Plasma style and the window decoration.
usage: theme.py <root-tree>"""
import sys, os, json
ROOT=sys.argv[1]; SH=os.path.join(ROOT,'usr/share')
def w(p,t): p=os.path.join(SH,p); os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'w').write(t)
def rgb(h): h=h.lstrip('#'); return ','.join(str(int(h[i:i+2],16)) for i in (0,2,4))
def mixc(a,b,t): a=a.lstrip('#');b=b.lstrip('#'); return '#'+''.join('%02X'%round(int(a[i:i+2],16)*(1-t)+int(b[i:i+2],16)*t) for i in (0,2,4))
# ------------------------------------------------------------- palettes
PAL={
 'SeleniteNight':dict(name='Selenite Night',win='#141D22',win2='#192328',view='#10181D',view2='#141D22',btn='#223038',head='#10181D',headi='#141D22',text='#E6EEEC',mute='#8FA2A6',acc='#9FE8C5',on='#0C1A15',link='#8FD6F0',vis='#C3B4E8',neg='#FF7B7B',neu='#F2B866',pos='#7FDDA0',tip='#1F2B32',comp='#0B1115'),
 'SeleniteDay':dict(name='Selenite Day',win='#E9EFEF',win2='#E0E8E8',view='#FBFDFD',view2='#F2F6F6',btn='#F7FAFA',head='#DDE6E6',headi='#E9EFEF',text='#142026',mute='#5A6C74',acc='#14805F',on='#FFFFFF',link='#0F6F9C',vis='#6A5494',neg='#C43B3B',neu='#A8650B',pos='#1D7F47',tip='#FBFDFD',comp='#1B262C'),
 'SeleniteEclipse':dict(name='Selenite Eclipse',win='#1C120F',win2='#241713',view='#150D0B',view2='#1C120F',btn='#33211B',head='#150D0B',headi='#1C120F',text='#F6E9E2',mute='#B59789',acc='#FF8A4C',on='#1D0B03',link='#FFC08A',vis='#E0A8B8',neg='#FF6B6B',neu='#FFC45E',pos='#B8D98A',tip='#30201A',comp='#0E0807')}
def scheme(id,p):
    def grp(n,bg,alt,fg=None,extra=''):
        fg=fg or p['text']
        return f"[Colors:{n}]\nBackgroundAlternate={rgb(alt)}\nBackgroundNormal={rgb(bg)}\nDecorationFocus={rgb(p['acc'])}\nDecorationHover={rgb(p['acc'])}\nForegroundActive={rgb(p['acc'])}\nForegroundInactive={rgb(p['mute'])}\nForegroundLink={rgb(p['link'])}\nForegroundNegative={rgb(p['neg'])}\nForegroundNeutral={rgb(p['neu'])}\nForegroundNormal={rgb(fg)}\nForegroundPositive={rgb(p['pos'])}\nForegroundVisited={rgb(p['vis'])}\n\n"
    s="[ColorEffects:Disabled]\nColor=56,56,56\nColorAmount=0\nColorEffect=0\nContrastAmount=0.65\nContrastEffect=1\nIntensityAmount=0.1\nIntensityEffect=2\n\n[ColorEffects:Inactive]\nChangeSelectionColor=true\nColor=112,111,110\nColorAmount=0.025\nColorEffect=2\nContrastAmount=0.1\nContrastEffect=2\nEnable=false\nIntensityAmount=0\nIntensityEffect=0\n\n"
    s+=grp('Window',p['win'],p['win2'])+grp('View',p['view'],p['view2'])+grp('Button',p['btn'],mixc(p['btn'],p['acc'],.22))+grp('Header',p['head'],p['win2'])
    s+=grp('Header][Inactive',p['headi'],p['head'])+grp('Tooltip',p['tip'],p['win'])
    s+=grp('Complementary',p['comp'],p['comp'],'#E6EEEC' if id!='SeleniteEclipse' else p['text'])
    on=p['on']
    s+=f"[Colors:Selection]\nBackgroundAlternate={rgb(mixc(p['acc'],p['win'],.35))}\nBackgroundNormal={rgb(p['acc'])}\nDecorationFocus={rgb(p['acc'])}\nDecorationHover={rgb(p['acc'])}\nForegroundActive={rgb(on)}\nForegroundInactive={rgb(mixc(on,p['acc'],.3))}\nForegroundLink={rgb(on)}\nForegroundNegative={rgb(on)}\nForegroundNeutral={rgb(on)}\nForegroundNormal={rgb(on)}\nForegroundPositive={rgb(on)}\nForegroundVisited={rgb(on)}\n\n"
    s+=f"[General]\nColorScheme={id}\nName={p['name']}\nshadeSortColumn=true\n\n[KDE]\ncontrast=4\n\n[WM]\nactiveBackground={rgb(p['head'])}\nactiveBlend={rgb(p['text'])}\nactiveForeground={rgb(p['text'])}\ninactiveBackground={rgb(p['headi'])}\ninactiveBlend={rgb(p['mute'])}\ninactiveForeground={rgb(p['mute'])}\n"
    w(f'color-schemes/{id}.colors',s)
for k,v in PAL.items(): scheme(k,v)
# ------------------------------------------------------------- svg helpers
CSS='<defs><style type="text/css" id="current-color-scheme">.ColorScheme-Text{color:#E6EEEC;}.ColorScheme-Background{color:#141D22;}.ColorScheme-Highlight{color:#9FE8C5;}.ColorScheme-ViewText{color:#E6EEEC;}.ColorScheme-ViewBackground{color:#10181D;}.ColorScheme-ButtonText{color:#E6EEEC;}.ColorScheme-NegativeText{color:#FF7B7B;}.ColorScheme-NeutralText{color:#F2B866;}</style>%s</defs>'
class Sheet:
    def __init__(s): s.b=[]; s.d=[]; s.y=10; s.mx=200
    def add(s,x): s.b.append(x)
    def rect(s,id,x,y,wd,h,inner=''):   # an invisible exact-size box fixes the element bounds
        s.add(f'<g id="{id}"><rect x="{x}" y="{y}" width="{wd}" height="{h}" fill="none" opacity="0"/>{inner}</g>'); s.mx=max(s.mx,x+wd+10)
    def hint(s,id,n,horiz): s.add(f'<rect id="{id}" x="{s.mx+4}" y="{s.y}" width="{n if horiz else 4}" height="{4 if horiz else n}" fill="#f0f" opacity="0.01"/>'); s.y+=max(8,n+4)
    def out(s): H=s.y+30; W=s.mx+80; return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'+CSS%''.join(s.d)+''.join(s.b)+'</svg>'
def ring(ox,oy,ix,iy,sx,sy,q,sw):
    """a 1px line around a rounded corner, as a closed shape"""
    e=max(q-1,0.01); a,b=ox+sx,oy+sy
    return f'M{ox} {iy}L{ox} {oy+sy*q}A{q} {q} 0 0 {sw} {ox+sx*q} {oy}L{ix} {oy}L{ix} {b}L{ox+sx*q} {b}A{e} {e} 0 0 {1-sw} {a} {oy+sy*q}L{a} {iy}Z'
def nine(sh,pre,cl,ct,cr,cb,L,fill,op,r=0,line=None,lop=.12,pill=None,Lh=None):
    """nine-patch: cl/ct/cr/cb border thickness, L centre size, r corner radius"""
    Lh=Lh or L; x,y=10,sh.y; p=pre+'-' if pre else ''; X=[x,x+cl+2,x+cl+L+4]; Y=[y,y+ct+2,y+ct+Lh+4]
    f=f'class="ColorScheme-{fill}" fill="currentColor" fill-opacity="{op}"' if fill else 'fill="none"'
    ln=f'class="ColorScheme-{line}" fill="currentColor" fill-opacity="{lop}"' if line else None
    def corner(id,cx,cy,W,H,a,b): # a: right side?, b: bottom side?
        x0,y0,x1,y1=cx,cy,cx+W,cy+H; q=min(r,W,H)
        ox=x1 if a else x0; ix=x0 if a else x1; oy=y1 if b else y0; iy=y0 if b else y1; sx=-1 if a else 1; sy=-1 if b else 1
        sw=1 if (a==b) else 0
        d=f'M{ix} {iy}L{ox} {iy}L{ox} {oy+sy*q}A{q} {q} 0 0 {sw} {ox+sx*q} {oy}L{ix} {oy}Z' if q else f'M{x0} {y0}H{x1}V{y1}H{x0}Z'
        g=f'<path d="{d}" {f}/>'
        if ln:
            g+=f'<path d="{ring(ox,oy,ix,iy,sx,sy,q,sw)}" {ln}/>'
        sh.rect(p+id,cx,cy,W,H,g+(pill(id,cx,cy,W,H) if pill else ''))
    def edge(id,cx,cy,W,H,l):
        g=f'<rect x="{cx}" y="{cy}" width="{W}" height="{H}" {f}/>'
        if ln and l: g+=f'<rect x="{l[0]}" y="{l[1]}" width="{l[2]}" height="{l[3]}" {ln}/>'
        sh.rect(p+id,cx,cy,W,H,g+(pill(id,cx,cy,W,H) if pill else ''))
    corner('topleft',X[0],Y[0],cl,ct,0,0); corner('topright',X[2],Y[0],cr,ct,1,0); corner('bottomleft',X[0],Y[2],cl,cb,0,1); corner('bottomright',X[2],Y[2],cr,cb,1,1)
    edge('top',X[1],Y[0],L,ct,(X[1],Y[0],L,1)); edge('bottom',X[1],Y[2],L,cb,(X[1],Y[2]+cb-1,L,1))
    edge('left',X[0],Y[1],cl,Lh,(X[0],Y[1],1,Lh)); edge('right',X[2],Y[1],cr,Lh,(X[2]+cr-1,Y[1],1,Lh)); edge('center',X[1],Y[1],L,Lh,None)
    sh.mx=max(sh.mx,X[2]+cr+10); sh.y=Y[2]+cb+12
def hints(sh,pre,l,t,r,b,kind='margin'):
    p=pre+'-' if pre else ''
    for n,v,hz in (('left',l,1),('top',t,0),('right',r,1),('bottom',b,0)): sh.hint(f'{p}hint-{n}-{kind}',v,hz)
def shadow(sh,S,inn,al):
    """soft drop shadow; `inn` px of each tile sit underneath the popup so rounded corners stay filled"""
    T=S+inn; x,y=10,sh.y; stops=''.join(f'<stop offset="{o:.3f}" stop-color="#000" stop-opacity="{al*(1-o)**2.300:.3f}"/>' for o in [i/10 for i in range(11)])
    sh.d.append(f'<radialGradient id="sc">{stops}</radialGradient>')
    k=0
    def grad(x1,y1,x2,y2):
        nonlocal k; k+=1; sh.d.append(f'<linearGradient id="se{k}" gradientUnits="userSpaceOnUse" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">{stops}</linearGradient>'); return f'url(#se{k})'
    def rad(cx,cy):
        nonlocal k; k+=1; sh.d.append(f'<radialGradient id="sr{k}" gradientUnits="userSpaceOnUse" cx="{cx}" cy="{cy}" r="{T}">{stops}</radialGradient>'); return f'url(#sr{k})'
    L=20; X=[x,x+T+2,x+T+L+4]; Y=[y,y+T+2,y+T+L+4]
    def b(id,x,y,w_,h_,g): sh.rect('shadow-'+id,x,y,w_,h_,f'<rect x="{x}" y="{y}" width="{w_}" height="{h_}" fill="{g}"/>')
    b('topleft',X[0],Y[0],T,T,rad(X[0]+T,Y[0]+T)); b('topright',X[2],Y[0],T,T,rad(X[2],Y[0]+T)); b('bottomleft',X[0],Y[2],T,T,rad(X[0]+T,Y[2])); b('bottomright',X[2],Y[2],T,T,rad(X[2],Y[2]))
    b('top',X[1],Y[0],L,T,grad(0,Y[0]+T,0,Y[0])); b('bottom',X[1],Y[2],L,T,grad(0,Y[2],0,Y[2]+T)); b('left',X[0],Y[1],T,L,grad(X[0]+T,0,X[0],0)); b('right',X[2],Y[1],T,L,grad(X[2],0,X[2]+T,0)); b('center',X[1],Y[1],L,L,'none')
    sh.mx=max(sh.mx,X[2]+T+10); sh.y=Y[2]+T+12
    hints(sh,'shadow',S,S,S,S); hints(sh,'shadow',inn,inn,inn,inn,'inset')
def popup(op,r=12):
    s=Sheet(); nine(s,'',r,r,r,r,24,'Background',op,r,'Text',.14); nine(s,'mask',r,r,r,r,24,'Text',1,r); hints(s,'',10,10,10,10); shadow(s,26,r,.42); s.add('<rect id="hint-stretch-borders" x="0" y="0" width="4" height="4" opacity="0.01"/>'); return s.out()
def panel(op):
    s=Sheet(); r=8; nine(s,'',r,r,r,r,24,'Background',op,r,'Text',.11); nine(s,'mask',r,r,r,r,24,'Text',1,r); hints(s,'',4,3,4,3); hints(s,'thick',4,3,4,3)
    s.add(f'<rect id="thick-center" x="0" y="{s.y}" width="8" height="8" class="ColorScheme-Background" fill="currentColor" fill-opacity="{op}"/>'); s.y+=14
    shadow(s,14,r,.28); s.add('<rect id="hint-stretch-borders" x="0" y="0" width="4" height="4" opacity="0.01"/>'); return s.out()
D='plasma/desktoptheme/Selenite'
w(f'{D}/metadata.json',json.dumps({"KPackageStructure":"Plasma/Theme","KPlugin":{"Id":"Selenite","Name":"Selenite","Description":"Panel, taskbar and popups for Selenite OS. Follows the colour scheme.","License":"LGPL-2.1-or-later","Category":"","EnabledByDefault":True,"Authors":[{"Name":"Selenite OS"}],"Version":"1.0"},"X-Plasma-API":"6.0"},indent=1))
w(f'{D}/plasmarc','[Wallpaper]\ndefaultWallpaperTheme=Selenite\ndefaultFileSuffix=.jpg\ndefaultWidth=3840\ndefaultHeight=2160\n\n[AdaptiveTransparency]\nenabled=true\n\n[ContrastEffect]\nenabled=true\ncontrast=0.25\nintensity=1.05\nsaturation=1.55\n')
for sub,po,pp in (('',.80,.90),('translucent/',.62,.82),('solid/',1,1),('opaque/',1,1)):
    w(f'{D}/{sub}dialogs/background.svg',popup(pp)); w(f'{D}/{sub}widgets/panel-background.svg',panel(po))
    if sub!='opaque/' or True: w(f'{D}/{sub}widgets/tooltip.svg',popup(min(1,pp+.05),8))
# taskbar buttons: soft tile plus a centred indicator pill made from wide corners
def tasks():
    s=Sheet()
    def st(pre,cw,tile,top,col,pop,fill='Text'):
        ht=4
        def pill(id,x,y,W,H):
            c=f'class="ColorScheme-{col}" fill="currentColor" fill-opacity="{pop}"'
            if not pop: return ''
            if id=='bottom': return f'<rect x="{x}" y="{y+H-4}" width="{W}" height="3" {c}/>'
            if id=='bottomleft': return f'<path d="M{x+W} {y+H-4}h-.2a1.500 1.500 0 0 0 0 3h.2z" {c}/>'
            if id=='bottomright': return f'<path d="M{x} {y+H-4}h.2a1.500 1.500 0 0 1 0 3h-.2z" {c}/>'
            return ''
        nine(s,pre,cw,8,cw,8,16,fill,tile,6,'Text' if top else None,top,pill); hints(s,pre,4,4,4,4)
        s.add(f'<rect id="{pre}-hint-stretch-borders" x="0" y="0" width="4" height="4" opacity="0.01"/>')
    st('normal',19,.0001,0,'Text',.45); st('minimized',21,.0001,0,'Text',.30); st('focus',13,.10,.07,'Highlight',1); st('hover',16,.09,.06,'Text',.0); st('attention',13,.30,.0,'NeutralText',1,'NeutralText'); st('progress',8,.30,0,'Highlight',0,'Highlight'); st('launcher',19,.0001,0,'Text',0)
    st('launcher-hover',16,.09,.06,'Text',0)
    s.add('<rect id="hint-stretch-borders" x="0" y="0" width="4" height="4" opacity="0.01"/>')
    for id,d in (('group-expander-bottom','M0 5L4 1L8 5'),('group-expander-top','M0 1L4 5L8 1'),('group-expander-left','M1 0L5 4L1 8'),('group-expander-right','M5 0L1 4L5 8')): s.add(f'<g id="{id}"><path transform="translate(0 {s.y})" d="{d}" class="ColorScheme-Text" fill="none" stroke="currentColor" stroke-opacity="0.01"/></g>'); s.y+=12
    return s.out()
w(f'{D}/widgets/tasks.svg',tasks())
# ------------------------------------------------------------- window decoration (Aurorae)
def deco(p):
    s=Sheet(); R=10; S=PAD; C=12; T=S+C; L=24
    def solid(pre,bg,line,lop,al):
        y=s.y; a=10; b=a+T+2; c=a+T+L+4; t=y; m=y+T+2; n=y+T+L+4; k=[0]
        lk=f'fill="{line}" fill-opacity="{lop}"'
        stops=''.join(f'<stop offset="{C/T+(1-C/T)*o:.3f}" stop-color="#000" stop-opacity="{al*(1-o)**2.4:.3f}"/>' for o in [i/12 for i in range(13)])
        def G(kind,*v):
            k[0]+=1; i=f'{pre}g{k[0]}'
            s.d.append(f'<radialGradient id="{i}" gradientUnits="userSpaceOnUse" cx="{v[0]}" cy="{v[1]}" r="{T}">{stops}</radialGradient>' if kind=='r' else f'<linearGradient id="{i}" gradientUnits="userSpaceOnUse" x1="{v[0]}" y1="{v[1]}" x2="{v[2]}" y2="{v[3]}">{stops}</linearGradient>'); return f'url(#{i})'
        def q(id,x_,y_,W,H,sh,g): s.rect(f'{pre}-{id}',x_,y_,W,H,(f'<rect x="{x_}" y="{y_}" width="{W}" height="{H}" fill="{sh}"/>' if al and sh else '')+g)
        def corner(id,x_,y_,rt,bt):
            ix=x_ if rt else x_+T; iy=y_ if bt else y_+T; dx=-1 if rt else 1; dy=-1 if bt else 1; ox=ix-dx*C; oy=iy-dy*C; sw=1 if rt==bt else 0; h=.5
            q(id,x_,y_,T,T,G('r',ix,iy) if al else None,f'<path d="M{ix} {iy}H{ox}V{oy+dy*R}A{R} {R} 0 0 {sw} {ox+dx*R} {oy}H{ix}Z" fill="{bg}"/><path d="{ring(ox,oy,ix,iy,dx,dy,R,sw)}" {lk}/>')
        corner('topleft',a,t,0,0); corner('topright',c,t,1,0); corner('bottomleft',a,n,0,1); corner('bottomright',c,n,1,1)
        f=f'fill="{bg}"'
        q('top',b,t,L,T,G('l',0,t+T,0,t) if al else None,f'<rect x="{b}" y="{t+S}" width="{L}" height="{C}" {f}/><rect x="{b}" y="{t+S}" width="{L}" height="1" {lk}/>')
        q('bottom',b,n,L,T,G('l',0,n,0,n+T) if al else None,f'<rect x="{b}" y="{n}" width="{L}" height="{C}" {f}/><rect x="{b}" y="{n+C-1}" width="{L}" height="1" {lk}/>')
        q('left',a,m,T,L,G('l',a+T,0,a,0) if al else None,f'<rect x="{a+S}" y="{m}" width="{C}" height="{L}" {f}/><rect x="{a+S}" y="{m}" width="1" height="{L}" {lk}/>')
        q('right',c,m,T,L,G('l',c,0,c+T,0) if al else None,f'<rect x="{c}" y="{m}" width="{C}" height="{L}" {f}/><rect x="{c+C-1}" y="{m}" width="1" height="{L}" {lk}/>')
        q('center',b,m,L,L,None,f'<rect x="{b}" y="{m}" width="{L}" height="{L}" {f}/>')
        s.y=n+T+12
    solid('decoration',p['head'],p['text'],.16,.50); solid('decoration-inactive',p['headi'],p['text'],.10,.30); solid('mask','#000','#000',0,0)
    for id,c in (('decoration-maximized-center',p['head']),('decoration-maximized-inactive-center',p['headi'])): s.rect(id,10,s.y,24,24,f'<rect x="10" y="{s.y}" width="24" height="24" fill="{c}"/>'); s.y+=30
    s.add('<rect id="hint-stretch-borders" x="0" y="0" width="4" height="4" opacity="0.01"/>')
    return s.out()
PAD=34
BW,BH=46,32
def button(kind,p):
    s=Sheet(); X=BW/2; 
    G={'close':'M-4.500 -4.500L4.500 4.500M4.500 -4.500L-4.500 4.500','maximize':'M-3 -4.500H3A1.500 1.500 0 0 1 4.500 -3V3A1.500 1.500 0 0 1 3 4.500H-3A1.500 1.500 0 0 1 -4.500 3V-3A1.500 1.500 0 0 1 -3 -4.500Z','restore':'M-3.300 -2.300H1.100A1.200 1.200 0 0 1 2.300 -1.100V3.300A1.200 1.200 0 0 1 1.100 4.500H-3.300A1.200 1.200 0 0 1 -4.500 3.300V-1.100A1.200 1.200 0 0 1 -3.300 -2.300ZM-2.300 -4.500H2.300A2.200 2.200 0 0 1 4.500 -2.300V2.300','minimize':'M-4.500 0.500H4.500','alldesktops':'M0 -4.500V4.500M-4.500 0H4.500','keepabove':'M-4.500 2.500L0 -2.500L4.500 2.500','keepbelow':'M-4.500 -2.500L0 2.500L4.500 -2.500','shade':'M-4.500 -4H4.500M-3 3L0 0L3 3','help':'M-2.500 -2A2.500 2.500 0 1 1 0 .8V1.600M0 4.200V4.500'}[kind]
    def st(pre,bg,bop,fg,fop):
        y=s.y; s.rect(f'{pre}-center',10,y,BW,BH,f'<rect x="10" y="{y}" width="{BW}" height="{BH}" fill="{bg}" fill-opacity="{bop}"/><path transform="translate({10+X} {y+BH/2})" d="{G}" fill="none" stroke="{fg}" stroke-opacity="{fop}" stroke-width="1.150" stroke-linecap="round" stroke-linejoin="round"/>'); s.y+=BH+6
    red='#E5484D'; t=p['text']; hv=(red,1,'#fff',1) if kind=='close' else (t,.12,t,1); pr=(red,.75,'#fff',.9) if kind=='close' else (t,.20,t,.8)
    st('active',t,0.001,t,.92); st('inactive',t,0.001,t,.45); st('hover',*hv); st('hover-inactive',*hv); st('pressed',*pr); st('pressed-inactive',*pr); st('deactivated',t,0.001,t,.22); st('deactivated-inactive',t,0.001,t,.16)
    return s.out()
for k,p in PAL.items():
    d=f'aurorae/themes/{k}'
    w(f'{d}/decoration.svg',deco(p))
    for b in ('close','maximize','restore','minimize','alldesktops','keepabove','keepbelow','shade','help'): w(f'{d}/{b}.svg',button(b,p))
    w(f'{d}/{k}rc',f"[General]\nActiveTextColor={rgb(p['text'])},255\nInactiveTextColor={rgb(p['mute'])},255\nTitleAlignment=Left\nTitleVerticalAlignment=Center\nAnimation=120\nUseTextShadow=false\nHaloActive=false\nShadow=true\nDecorationPosition=0\nLeftButtons=M\nRightButtons=IAX\n\n[Layout]\nBorderLeft=1\nBorderRight=1\nBorderBottom=1\nTitleEdgeTop=0\nTitleEdgeBottom=0\nTitleEdgeLeft=9\nTitleEdgeRight=0\nTitleEdgeTopMaximized=0\nTitleEdgeBottomMaximized=0\nTitleEdgeLeftMaximized=9\nTitleEdgeRightMaximized=0\nTitleBorderLeft=8\nTitleBorderRight=8\nTitleHeight={BH}\nButtonWidth={BW}\nButtonWidthMenu=18\nButtonWidthAppMenu=18\nButtonHeight={BH}\nButtonSpacing=0\nButtonMarginTop=0\nExplicitButtonSpacer=8\nPaddingLeft={PAD}\nPaddingRight={PAD}\nPaddingTop={PAD}\nPaddingBottom={PAD}\n")
    w(f'{d}/metadata.json',json.dumps({"KPackageStructure":"KWin/Aurorae","KPlugin":{"Id":k,"Name":p['name'],"License":"LGPL-2.1-or-later","Description":"Selenite caption bar","Authors":[{"Name":"Selenite OS"}],"Version":"1.0"}},indent=1))
print('theme ok')

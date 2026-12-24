# Eigene Figuren als Trickfilm: zwoelf Truppen, vier Diener, Mischungen, Beschwoerer.
# Ansehen: python3 truppen.py probe <bild.png> <Name> [Name...]   Einbauen: python3 truppen.py packen <Ordner stil/> [Name...]
import sys, os, json
os.chdir(os.path.dirname(os.path.abspath(__file__)))
from trickfilm import *
import neu as Q, mehr as M, diener as D, truppen2 as T2, figuren_alt as A
from neu import nase, augen, kraehe
import pointen
from truppen2 import mopskopf, ohren, krakenkopf, huhnkopf, ei, funken, F1 as FE1, F2 as FE2, P1, P2, CR, B1, B2, RT, RD, K1_, K2_, K3_, U1, U2, GE, GD, HO, HD
KEY=key
def ph(t,a,b): return min(1,max(0,(t-a)/(b-a)))       # Abschnitt a..b als 0..1
def huegel(t,a,b): return sin(pi*ph(t,a,b))
# ---------------------------------------------------------------- Truppen
def skelett(c,an,u,e):
    # Klappriger Fechter: stolziert, holt weit hinter dem Kopf aus. Faxe: der Kopf springt ab und landet verkehrt herum
    W_=e.get('wild',0); g=Gang(an,u,12,12,3.6,e=e); hip=14; bone=H('fff0b4'); bd=H('dcb862'); k=g.k; w=g.w; t=u if an=='gag' else 0
    def klinge():
        if e.get('ohne'): return
        a=(6+k,hip+10+g.y); q=.85+.35*sin(w-.5); h=(a[0]+13*cos(q-.5),a[1]+11*sin(q-.5)+2*abs(g.arm))
        if an=='idle': q=1.05+.10*sin(w-.7)
        if an=='hol': q=2.5+.05*sin(w*2); h=(a[0]-9,a[1]+13)
        if an=='atk': q=KEY(u,(0,-.1),(.112,-.75),(.35,-.62),(.6,1.15),(.8,.75),(1,.85)); h=(a[0]+KEY(u,(0,17),(.112,20),(.35,19),(.7,11),(1,13)),a[1]+KEY(u,(0,4),(.112,-6),(.35,-5),(.7,7),(1,4)))
        if an=='flug': q=1.9+.4*sin(w); h=(a[0]+9,a[1]+15)
        c.hose(a,h,16,-1,1.3,bone); L=1.35 if an=='atk' and u<.2 else 1
        if an=='atk' and u<.05: c.bogen((a[0]-1,a[1]+1),(33+18*W_,30+18*W_),2.9,-.3,17+15*W_,H('eaf2f8'),H('a7b9cc'))
        c.push(h[0],h[1],q,L*(1+.75*W_),1+1.1*W_); c.shape([(2,-2.1),(21,-3.1),(28,1.2),(21,3.4),(2,2.1)],H('eaf2f8'),None,H('a7b9cc'),(0,1.5)); c.shape([(0,-4.8),(2.8,-4.8),(2.8,4.8),(0,4.8)],H('ffb52e')); c.pop(); c.glove(h[0],h[1],4.2,q)
        if an=='atk' and .05<u<.3: c.bogen((a[0]-1,a[1]+1),(36+20*W_,33+20*W_),1.5,-.45,5+5*W_,WHITE,None,0)
    if an=='hol': klinge()
    sch=(-3,hip+12+g.y); hl=(-13+4*g.arm,hip+7+g.y+2*abs(g.arm))
    if an=='hol': hl=(17,hip+7+g.y)
    if an=='atk': hl=(KEY(u,(0,2),(.12,-17),(.5,-15),(1,-12)),hip+g.y+KEY(u,(0,12),(.12,14),(1,7)))
    if an=='flug': hl=(-15,hip+22+g.y+3*sin(w))
    if an=='gag': hl=(-13+KEY(t,(.1,0),(.3,9),(.6,9),(.75,0)),hip+7+KEY(t,(.1,0),(.3,16),(.6,14),(.75,0)))
    def schild(): c.hose(sch,hl,15,-1,1.3,bone); c.ell(hl[0]-1,hl[1],8,8.6,H('4f9be8'),0,None,H('2f6cb4')); c.ell(hl[0]-1,hl[1],2.4,2.6,H('ffd23c'),0,c.ink*.7)
    if an!='hol': schild()
    legs(c,g,hip,16,1.3,4.4,H('e0483a'),H('9c2820')); g.body(c,hip); c.line([(0,2),(0,14)],1.5,INK)
    for i,r in enumerate((5.6,6.4)): z=.5*sin(w*2-i*1.2); c.shape(cat([(-r,8+i*3.8+z),(0,6.8+i*3.8),(r,8+i*3.8-z),(r*.9,9.8+i*3.8-z),(0,8.9+i*3.8),(-r*.9,9.8+i*3.8+z)]),bone,c.ink*.75)
    c.shape(cat([(-7.4,5.4),(7.4,5.4),(8.4,-3.4),(2,-3.6),(0,-.6),(-2,-3.6),(-8.4,-3.4)],5),WHITE,None,H('d9cfe0'),(-1.2,1))
    for x,y in((-4.4,1.6),(4,2.2)): c.shape(cat([(x,y-2),(x-2,y+.5),(x-1,y+1.6),(x,y+.8),(x+1,y+1.6),(x+2,y+.5)],4),H('f0452e'),0)
    hop=5.5*max(0,sin(2*w-1.2)) if an=='move' else .8+.8*sin(w*2-.8) if an=='idle' else 0 if an=='hol' else KEY(u,(0,7),(.12,1),(.35,0),(.55,4),(.75,0)) if an=='atk' else KEY(u,(0,0),(.3,12),(.6,0),(.75,3),(1,0)) if an=='hit' else 6+2*sin(w) if an=='flug' else 0
    r=.14*sin(w-.6)-.12*k; sx=1
    if an=='gag':
        hop=30*huegel(t,.12,.46)+4*huegel(t,.46,.56); r=-4*pi*ph(t,.12,.46)+.22*sin(t*70)*(1-ph(t,.46,.6))*(t>.46); sx=1 if t<.3 or t>.86 else -1
        if t>.86: sx=1-.5*huegel(t,.86,.93)
    c.push(0,20+hop,r,1.13*sx,1.13); 
    if an=='gag' and .1<t<.46: c.push(1,4); [c.line([(12*cos(a+r),12*sin(a+r)) for a in np.linspace(q,q+.8,6)],.5) for q in(0,2.1,4.2)]; c.pop()
    c.shape(cat([(-9,5),(-7,12),(1,14.4),(9,11),(10.6,4),(8,-1.6),(7,-6),(-1,-6),(-3.6,-1.4),(-8,0)]),bone,None,bd,(-1.4,1.8)); c.anker(1,12.5)
    if an=='gag' and t>.46 and t<.84: g.eye='zu' if .60<t<.64 else 'auf'
    augen(c,2.8,5.4,4.1,4,2.9,g,(.25,0) if an!='hol' else (.45,.1)); auf=1.6+1.6*sin(g.w*2)
    if k: auf=3.4*max(k,0)+(.2 if an=='hol' else 0)
    if an in('flug','gag'): auf=4
    c.shape(cat([(-2.6,-4.4-auf),(-2,-1.8-auf*.4),(7.4,-1.8-auf*.4),(8,-4.4-auf),(6,-8-auf),(-1,-8-auf)],5),bone,None,bd,(-.8,1)); [c.line([(q,-2.6-auf*.6),(q,-5-auf)],.4) for q in(0,2.6,5.2)]; c.pop(); c.pop()
    if an!='hol': klinge()
    else: schild()
def schleim(c,an,u,e):
    # Wackelpudding: klatscht flach auf, schiesst lang hoch, die Zunge kommt immer zu spaet. Faxe: verschluckt sich und ruelpst einen Stern
    g=Gang(an,u,e=e); w=g.w; y=0; q=1; sh=0; G1=H('cdee2e'); G2=H('8cb414'); sw=2.4*sin(w-.8); hoch=0; o=0; zu=an=='hol'
    if an=='move':
        v=(2*u-.06)%1; luft=sin(pi*min(1,max(0,(v-.2)/.72)))**.8; y=17*luft; q=1+.42*np.exp(-((v-.27)/.11)**2)+.10*luft-.46*np.exp(-((v if v<.6 else v-1)/.10)**2)-.18*np.exp(-((v-.13)/.05)**2); sh=3*sin(w*2-1); sw=5*sin(2*w-1.9); hoch=5*sin(2*w-1.9)
    if an=='idle': q=1+.11*sin(w*2); sh=1.6*sin(w); sw=2.4*sin(w-.8)
    if an=='hol': q=1.02-(.5+.14*e.get('wild',0))*weit(u); sh=1.2*sin(u*30)
    if an=='atk': q=KEY(u,(0,1.6),(.12,1.45),(.3,1.2),(.5,1.5),(1,1.6)); o=2
    if an=='hit': q=g.sy; hoch=4
    if an=='flug': q=1.34+.06*sin(w); hoch=9; sw=-9+3*sin(w); y=2
    if an=='gag':
        t=u; q=KEY(t,(0,1),(.15,1.12),(.3,.8),(.42,.72),(.5,1.3),(.58,1.42),(.66,.86),(.76,1.1),(.86,.97),(1,1)); o=KEY(t,(.45,0),(.5,1),(.62,1),(.7,0)); zu=.24<t<.46; sh=KEY(t,(.2,0),(.3,2),(.36,-2),(.42,2),(.5,0))
    W=q**-.7 if an!='atk' else q**.45; z=lambda i:1.1*sin(w*2+i*1.3)
    c.push(0,y,0,W,q); s1=lambda p:[(a+sh*max(0,b)/20,b) for a,b in p]
    c.shape(cat(s1([(-19,1),(-21,9+z(0)),(-15,20),(-4,26),(7,26),(17,19),(22,9+z(2)),(20,1),(12,-1),(6,1.4),(-2,-1),(-9,1.4),(-15,-1)])),G1,None,G2,(-3,3.4)); c.shape(cat(s1([(-14,17),(-8,22.5),(-6,21),(-12,14)])),H('f6ffb4'),0)
    if o>.1 and an=='gag': c.ell(5,7,5+4*o,3+5*o,H('6b1420')); c.shape(el(6,4.4-2*o,3.6+2*o,1.8+o),H('ff7a8c'),0)
    elif an=='atk': c.grin(4,9,12,8,5)
    elif zu: c.line(q3((-4,8),(0,5.6),(4,8),6)+q3((4,8),(8,5.6),(13,8.6),6)[1:],.9)
    else: c.grin(4,9.4,10,6.5,2); c.shape(cat([(3,5.4),(9,5.6),(13+sw,-1-abs(sw)*.6+hoch),(9.6+sw*1.3,-4.6-abs(sw)*.5+hoch*1.7),(5+sw*.6,-1.6+hoch*.5)]),H('ff7a8c'),c.ink*.8,H('d04a64'),(-.8,.8)); c.line([(6.6,4),(8.6+sw*.8,-1.6+hoch*.6)],.35,H('d04a64'))
    if zu: c.line([(-5,20),(1,17.4),(-5,15)],1); c.line([(15,20),(9.5,17.4),(15,15)],1)
    else: augen(c,4.6+sh*.7,17.6,6.6,6.4,4.2,g,(.1,.1) if an!='atk' else (.0,.5),1.15)
    c.shape(cat(s1([(-7,24.6),(-6.5,31),(0,33),(6.5,31),(7,24.6),(0,23.2)])),H('3b3b50'),None,H('26263a'),(-1,1.2)); c.anker(*s1([(0,31)])[0]); c.pop()
    tt=(sh*1.6*W,y+32*q); la=3*sin(w-1.2)+(-1.6*sh); c.line(q3(tt,(tt[0]+1+la,tt[1]+5),(tt[0]+6+la*1.4,tt[1]+7)),.95,H('d8b070'))
    r=3.8+1.2*sin(u*40)+(3*u if an=='atk' else 0)+(2+4*e.get('wild',0))*(weit(u) if an=='hol' else 0); c.shape(star(tt[0]+6.4+la*1.4,tt[1]+7.4,r*1.5,r*.6,7,u*8),H('ffe04a'),c.ink*.8)
    if an=='gag' and .5<u<.9: v=ph(u,.5,.9); c.shape(star(20+14*v,16+20*v,7*sin(pi*v**.6)+1,3*sin(pi*v**.6)+.4,5,v*3),H('ffe04a'),c.ink*.8); [c.ell(18+9*v+i*4,12+16*v-i*5,2.4*(1-v),2.4*(1-v),H('dff06a'),0,c.ink*.6) for i in range(2) if v<.8]
def felsfaust(c,h,sch,L,s,st,sd,z=1,r=0):
    c.hose(sch,h,L,s,2.4); c.push(h[0],h[1],r,z,z); c.shape(cat([(-9.5,-6),(-10.5,4),(-3,10.5),(8,9),(11,0),(7.5,-8),(-2,-9)],5),st,None,sd,(-1.6,2.2)); [c.line([(q,-1.5),(q+.6,-5.5)],.45) for q in(-2.5,1.5,5.2)]; c.pop()
def golem(c,an,u,e):
    # Schwergewicht: schaukelt, bleibt oben haengen und plumpst. Schlag mit beiden Faeusten. Faxe: schnuppert an der Blume und niest
    g=Gang(an,u,7,7,3.2,e=e); w=g.w; st=H('f09a44'); sd=H('b8621e'); k=g.k; hip=9; bew=H('4fc04a'); wb=.15*sin(w-.35) if an=='move' else .025*sin(w) if an=='idle' else 0; t=u if an=='gag' else 0; ni=an=='gag' and .56<t<.72
    W_=e.get('wild',0)
    def faust(i):
        s=(-1,1)[i]; sch=(s*20,hip+22+g.y); h=(s*29,hip+4+g.y*.5); L=25; z=1; r=0
        if an=='move': a=sin(w+.5); h=(s*30+6*a,hip+4+5*max(0,s*a)+g.y*.4)
        if an=='idle': h=(s*29,hip+4+1.4*sin(w*2-.9))
        if an=='hol': h=(-7-9*weit(u)+s*(11+7*W_),hip+50+13*weit(u)+7*W_); L=44+8*W_; r=.5; z=1+.12*weit(u)+.6*W_
        if an=='atk':
            L=KEY(u,(0,44),(.4,42),(1,25)); h=(KEY(u,(0,31),(.112,29),(.4,27),(1,s*27))+s*(9 if u<.5 else 9-9*ph(u,.5,1)),KEY(u,(0,hip+20),(.112,4),(.24,6),(.36,4),(.6,hip+14),(1,hip+3))); z=KEY(u,(0,1.15),(.112,1.5),(.4,1.2),(.8,1))*(1+W_*KEY(u,(0,.6),(.3,.6),(.6,0)))
        if an=='flug': h=(s*30,hip+34+5*sin(w+i*2))
        if an=='gag' and i==1: v=huegel(t,.05,.56)**.6; h=(lerp(29,33,v),lerp(hip+4,hip+15,v)); 
        if ni: h=(s*(33),hip+1)
        if an=='atk' and u<.05: c.bogen((4+s*4,hip+16),(27+s*5+9*W_,44+14*W_),2.2,.08,17+13*W_,st,sd)
        felsfaust(c,h,sch,L,s,st,sd,z,r)
    faust(0); legs(c,g,hip,10,2.2,4.6,H('4f74d8'),H('2f4a9c'),7)
    sq=1 if an!='gag' else KEY(t,(.3,1),(.5,1.12),(.56,1.15),(.6,.82),(.7,.92),(.8,1.03),(1,1)); c.push(0,hip+g.y,g.lean+wb+(-.12*ph(t,.3,.55)*(t<.57)+.16*(ni)),g.sx/sq,g.sy*sq); c.shape(cat([(-20,3),(-25,17),(-19,33),(-4,39),(13,38),(24,28),(24,10),(15,-1),(-8,-2)],7),st,None,sd,(-3.6,4))
    mo=1.4*sin(w*2-1); c.shape(cat([(-21,27+mo),(-15,37),(0,42),(14,39),(22,30-mo),(14,32),(8,28.5+mo),(1,33.5),(-6,29-mo),(-13,32.5)]),bew,None,H('2f8a3a'),(-.8,1.4)); c.anker(-1,40)
    c.line([(-17,12),(-13,15),(-14.5,19)],.5); c.line([(17,4),(13,7)],.5)
    fx=5.5*sin(2*w-1.7)+4*sin(w-1) if an=='move' else 3*sin(w*2-1.2) if an=='idle' else 8+sin(w*2) if an=='hol' else KEY(u,(0,-13),(.15,-15),(.4,11),(.6,-6),(.8,3),(1,0)) if an=='atk' else KEY(u,(0,12),(.3,-10),(.6,6),(1,0)) if an=='hit' else 0
    bl=(-1.4+fx,49-abs(fx)*.35); s0=(-1,41)
    if an=='gag': v=ph(t,.1,.25)*(1-ph(t,.56,.6)); bl=(lerp(-1.4,13,v)+(-13*sin(ph(t,.56,.95)*9)*(1-ph(t,.56,.95)) if t>.56 else 0),lerp(49,23+1.5*sin(t*40),v)); c.line(q3(s0,(6+4*v,46+2*v),(bl[0]+5*v,bl[1]+6*v-3*(1-v)),9),.8,H('2f8a3a'))
    else: c.line(q3(s0,(-3+fx*.2,45),(bl[0],bl[1]-2),6),.8,H('2f8a3a'))
    def blume():
        for q in range(5): c.ell(bl[0]+3.6*cos(q*1.257+w),bl[1]+3.6*sin(q*1.257+w),2.3,2.3,H('ffb0d8'),0,c.ink*.6)
        c.ell(bl[0],bl[1],2,2,H('ffd83c'),0,c.ink*.6)
    if an!='gag': blume()
    if an=='hol': c.shape(cat([(-5,9),(5,10),(16,9),(15,4),(-4,4)],5),WHITE,c.ink*.8); [c.line([(q,9.4),(q,4.4)],.4) for q in(0,5,10)]
    elif ni: c.ell(6,6,8,7,H('6b1420'))
    else: c.grin(5,8.4,11,6+3*max(k,0),0); [c.shape([(q-2,8.4),(q+2,8.4),(q+1.7,5),(q-1.7,5)],WHITE,c.ink*.5) for q in(0,9.6)]
    br=0 if an!='hol' else 2.4
    if an=='gag' and .3<t<.74: g.eye='zu'
    augen(c,4,20.6,5.2,3.2,4.6,g,(.2,.05),1.2); nase(c,5,14,5*(1+.25*huegel(t,.2,.56)),4,H('ffb86a'),sd); c.shape(cat([(-6,27.6-br*.3),(4,28.6-br*1.6),(14,27.4-br*.3),(14,30-br*.3),(4,31.2-br*1.6),(-6,30.4-br*.3)],4),INK,0)
    if an=='gag': blume()
    c.pop(); faust(1)
    if ni: v=ph(t,.56,.74); [c.ell(28+(14+8*i)*v,hip+13+6*(i-1)*v-4*v*v,3.4-2*v+i*.4,3-1.8*v,CREAM,0,c.ink*.7) for i in range(3)]; c.tempo(26,hip+10,14,3,7,0)
def kraehen(c,an,u,e):
    # Kunstflugstaffel: kraeftiger Abschlag, dann Gleiten. Angriff im Sturzflug. Faxe: eine dreht einen Looping
    w=2*pi*u; g=Gang(an,u,e=e)
    W_=e.get('wild',0)
    for i,(x,y) in enumerate(((-21,37),(11,53),(17,20))+((-8,66),(-12,14))*W_):
        p=w*2+i*1.3; fl=p+.55*sin(p); s=[1,.92,1.08,.86,.9][i]; px,py,r=x+3*cos(w+i*2),y+4.5*sin(fl-1.3)+2*sin(w+i*2),.12*sin(w+i); a2=an; look=[(.4,0),(.5,-.4),(.1,.4)][i%3]
        if an=='hol': v=weit(u); px-=12*v; py+=(10+3*W_)*v; r=.8*v; fl=1.5+.25*sin(w*2+i); look=(.6,-.4)
        if an=='atk':
            v=max(0,u-i*.045); k=KEY(v,(0,.6),(.12,1.3),(.3,1.1),(.6,-.25),(1,0)); px+=(27+9*W_)*k; py-=(17+4*W_)*max(k,0) if y>16 else 0; r=-.75*max(k,0)+.5*huegel(v,.4,.9); fl=-1.1 if k>.5 else 6*v*pi
            if u<.24: c.push(px,py,r); c.shape(cat([(-6,5+2*W_),(-26-8*c._b[i],2.5+2*W_),(-44-14*W_-10*c._b[i+3],0),(-26,-2-2*W_),(-6,-4-2*W_)],6),H('3f6bff'),None,H('2440b4'),(0,1.4)); c.line([(-12,1),(-36,0)],.5); c.line([(-12,8),(-30,7)],.8); c.pop()
        if an=='hit': k=KEY(u,(0,1),(.4,.6),(1,0)); r=2.2*pi*(1-ease(u))*(1 if i%2 else -1)*.4; px+=(-9,4,8)[i]*k; py+=(4,9,-5)[i]*k; fl=u*20+i
        if an=='flug': fl=w*2+i*2; r=.5
        if an=='gag' and i==1:
            v=ease(ph(u,.12,.72)); a=2*pi*v; px+=0+17*sin(a); py+=-15+17-17*cos(a)*1-2 if 0<v<1 else 0; r=a; fl=.9 if .1<v<.9 else fl; look=(.2,.2)
            if .05<v<.95: c.line([(11+17*sin(q),53-15+15-17*cos(q)) for q in np.linspace(max(0,a-1.9),max(.02,a-.5),10)],.7)
        kraehe(c,px,py,fl,s,r,a2 if a2 in('atk','hit','die') else 'move',look,i); c.push(px,py,r,s,s); c.anker(3,13.8); c.pop()
def geist(c,an,u,e):
    # Schleicht auf Zehenspitzen, macht sich klein und dann riesig: BUH. Faxe: Guck-guck hinter den Haenden
    g=Gang(an,u,12,13,3.6,e=e); w=g.w; k=g.k; hip=13; Wd=H('e07ab4'); W1=H('ffbfe0'); t=u if an=='gag' else 0; y=9+g.y; o=max(k,0); wo=2.6; W_=e.get('wild',0)
    lean=.22+.10*sin(2*w-1) if an=='move' else .06*sin(w) if an in('idle','gag') else -.2-.4*weit(u) if an=='hol' else .62*o-.1 if an=='atk' else .0
    buh=KEY(t,(.5,0),(.55,1),(.78,.9),(.88,0)); zu_=KEY(t,(.06,0),(.16,1),(.5,1),(.54,0)); H0=41*(g.sy if an not in('atk',) else KEY(u,(0,1.28),(.112,1.2),(.35,1.12),(.6,.9),(.8,1.04),(1,1)))
    if an=='hol': H0=43-(12+4*W_)*weit(u)
    if an=='atk': H0*=1+.26*W_*KEY(u,(0,1),(.4,1),(.7,0))
    if an=='gag': H0=41*KEY(t,(0,1),(.16,.84),(.48,.76),(.55,1.24),(.78,1.14),(.9,.94),(1,1))
    if an=='flug': H0=50; lean=.15*sin(w)
    for i in(0,1):
        f=g.f[i]; a=((-4,4)[i],hip+g.y); b=(f[0]+(-1,1)[i],f[1]+3); c.hose(a,b,15,1,1.7,WHITE); [c.ell(lerp(a[0],b[0],q)+2.4*sin(pi*q),lerp(a[1],b[1],q),2.1,1,H('3f6bff'),0,0) for q in(.35,.65)]; c.shoe(b[0],f[1],f[2]*1.1,4.6,H('3f6bff'),H('2440b4'))
    br=1+.12*o+.12*buh; za=5+2*o
    bot=[(-15*br-8*lean+v*31*br-(4*sin(2*w-2.2-v) if an=='move' else 0),y+(0 if i%2 else za)+2.2*sin(w*2+i)-(3 if an=='hol' else 0)+(6*abs(v-.5) if an=='flug' else 0)) for i,v in enumerate(np.linspace(0,1,7))]
    L=[(-13*br-5*lean,y+14),(-11+2*lean,y+H0*.7),(-5+8*lean,y+H0)]; R=[(8+8*lean,y+H0),(14*br+5*lean,y+H0*.72),(16*br-2*lean,y+14)]
    ex=6+7*lean; ey=y+H0*.74
    def hand(i):
        s=1-2*i; zz=5*sin(w+i*pi); a=(13+3*lean-19*i,y+17); r=1.1 if not i else 2; z=4.8
        if an=='move': h=(27+6*s*sin(w*1+.4),y+19+3*sin(2*w+i*2)); r=-.9; h=(h[0]-(0 if not i else 5),h[1])   # Haende haengen vorn wie beim Schleichen
        elif an=='idle': h=(28-49*i,y+22+zz*.7)
        elif an=='hol': h=(ex-3+s*7,ey+1+.8*sin(w*2)); r=1.5
        elif an=='atk': h=(ex+KEY(u,(0,33),(.112,36),(.4,31),(.7,16),(1,20))*(1 if not i else .72+(-1.3*ph(u,.45,1))),y+KEY(u,(0,36),(.112,30),(.4,29),(1,23))+s*KEY(u,(0,10),(.4,11),(1,0))); z=KEY(u,(0,6.4),(.112,8.6),(.4,7.4),(1,4.8))*(1+W_*KEY(u,(0,.6),(.4,.6),(.7,0))); r=.2*s
        elif an=='flug': h=(4+s*25,y+44+4*sin(w+i*2)); r=1.5
        elif an=='gag': h=(lerp(28-49*i,ex-1+s*7,zu_)+s*buh*5,lerp(y+22+zz*.5,ey+1,zu_)+20*buh); r=1.4; z=4.8+2*buh
        else: h=(28-49*i,y+30)
        c.hose(a,h,17+(KEY(u,(0,14),(.45,12),(1,1)) if an=='atk' else 14 if an=='flug' else 10*buh),-s,1.6); c.glove(h[0],h[1],z,r,'offen')
    vorn=an=='hol' or zu_*(an=='gag')>.5
    if not vorn: hand(1)
    c.shape(cat(L+[(2+8.5*lean,y+H0+5)]+R+bot[::-1],7),W1,None,Wd,(-3,2.6)); c.shape([(-8,y+9),(-1,y+8),(0,y+15),(-7,y+16)],H('ffe04a'),c.ink*.6); c.push(1.5+8.2*lean,y+H0+2.5,-.5*lean); c.anker(0,0); c.pop(); [c.line([(-8.6+q,y+17.4),(-7.4+q,y+15)],.4) for q in(2,5)]
    s0=1+.35*(o if an=='atk' else buh); augen(c,ex,ey,5.6*s0,5.4*s0,3.9*s0,g,(.2,-.1) if an!='move' else (.45,.1*sin(w)),1.35); mo=max(o if an=='atk' else 0,buh)
    if an=='hol': c.line(q3((ex-4,ey-11),(ex+1,ey-8.5),(ex+6,ey-11)),.9)
    else:
        if an=='atk' and W_: mo*=1.55
        c.ell(ex+1,ey-13-1.5*mo,4.2+3.4*mo,3.6+5.6*mo,H('6b1420'),0,c.ink*.8)
        if an=='atk' and W_ and u<.55: [c.shape([(ex+1+q*3.2-1.5,ey-13+3.6*mo-abs(q)*.8),(ex+1+q*3.2+1.5,ey-13+3.6*mo-abs(q)*.8),(ex+1+q*3.2,ey-13+3.6*mo-5)],WHITE,c.ink*.6) for q in(-1.5,-.5,.5,1.5)]
        c.ell(ex+.8,ey-15-4*mo,2.8+1.4*mo,1.6+.8*mo,H('ff7a8c'),0,0)
    if vorn: hand(1)
    hand(0)
    if an=='atk' and u<.3: [c.line([(ex+(24+4*j)*cos(a),ey+4+(24+4*j)*sin(a)),(ex+(34+3*j)*cos(a),ey+4+(34+3*j)*sin(a))],.9) for j,a in enumerate((1.0,1.5,2.0,2.5))]
def flamme(c,x,y,r,rot,w,col=H('ff9a2e'),d=H('e0601a')):
    fl=lambda q:2.4*sin(w*2+q*1.9); c.push(x,y,rot,r,r); c.shape(cat([(-4,0),(-5.5,5),(-3,9),(-2,15+fl(4)),(1.5,10),(4,13+fl(5)),(5.5,5),(4,0),(0,-2)]),col,None,d,(-1,.8)); c.shape(cat([(-2,1),(-2,5),(0,8),(2.4,5),(2,1)]),H('fff59a'),0); c.pop()
def teufel(c,an,u,e):
    # Angeber: Brust raus, stolziert, wirft Feuer wie ein Werfer. Faxe: zwirbelt den Schnurrbart
    g=Gang(an,u,11,11,3.4,e=e); w=g.w; k=g.k; hip=12; F1=H('ffd21e'); F2=H('ec9410'); W_=e.get('wild',0); t=u if an=='gag' else 0; sz=5*sin(2*w-1.8) if an=='move' else 3*sin(w-.6)
    c.line(cat([(-6,hip+3+g.y),(-16,hip+1+g.y*.5),(-22,hip+10+sz),(-18+sz*.3,hip+15+sz)],8)[:24],1.1); c.push(-18+sz*.3,hip+16+sz,.12*sz); c.shape([(-5,-3),(4,0),(-2,7)],F1); c.pop()
    a0=(-5,hip+12+g.y); h0=(-15-6*g.arm,hip+6+g.y+2*abs(g.arm)); m0='faust'; r0=-1.2
    if an=='hol': h0=(16,hip+22+g.y); m0='offen'; r0=.5
    if an=='atk': h0=(KEY(u,(0,0),(.112,-19),(.5,-18),(1,-14)),hip+KEY(u,(0,14),(.112,16),(1,6)))
    if an in('idle',): h0=(-11,hip+3+g.y); 
    if an=='flug': h0=(-17,hip+26+3*sin(w)); m0='offen'; r0=2
    c.hose(a0,h0,16,-1,1.6); c.glove(h0[0],h0[1],4.3,r0,m0)
    def wurf():
        a=(9+2*k,hip+9+g.y); q=-.05+.25*g.arm; h=(a[0]+13*cos(q),a[1]+13*sin(q)); r=1; rot=0; L=16
        if an=='idle': h=(a[0]+12,a[1]+3+1.2*sin(w*2-.8))
        if an=='hol': h=(a[0]-12-10*weit(u),a[1]+17); r=.9+(.8+1.1*W_)*weit(u); L=30
        if an=='atk': h=(a[0]+KEY(u,(0,24),(.112,27),(.4,24),(.75,11),(1,13)),a[1]+KEY(u,(0,5),(.112,0),(.4,-2),(.7,4),(1,1))); r=KEY(u,(0,1.6),(.112,2.3),(.35,1.7),(.55,.4),(1,1))*(1+W_*KEY(u,(0,.7),(.4,.7),(.55,0))); rot=KEY(u,(0,-1.2),(.35,-1.5),(.6,0)); L=26
        if an=='flug': h=(a[0]+12,a[1]+18); L=20
        if an=='gag': v=KEY(t,(.05,0),(.18,1),(.85,1),(.97,0)); h=(lerp(a[0]+13,25+2.2*cos(t*60),v),lerp(a[1]+1,hip+26+2.2*sin(t*60),v)); L=18; r=1-.99*min(1,v*3)
        c.hose(a,h,L,-1,1.6)
        if an=='atk' and u<.05: c.bogen((a[0]-2,a[1]+2),(27+10*W_,24+12*W_),2.7,.1,16+13*W_,H('ff9a2e'),H('e0601a'))
        if r>.1 and not e.get('ohne'): flamme(c,h[0]+3*cos(rot),h[1]+3,r,rot,w)
        c.glove(h[0],h[1],4.4,.6,'offen' if an!='gag' else 'faust')
    if an=='hol': wurf()
    legs(c,g,hip,13,1.7,4.6,H('4fae5a'),H('2f7a3c')); g.body(c,hip); zug=(5 if an=='move' else 0)+(-9 if an=='hol' else KEY(u,(0,-14),(.112,-10),(.4,6),(.7,-3),(1,0)) if an=='atk' else 0); fl=lambda q:3.6*sin(w*2+q*1.9); fx=lambda q:-zug*q
    lo=1+(.25 if an=='atk' and u<.3 else -.12 if an=='hol' else .3 if an=='flug' else 0)
    c.shape(cat([(-12,1),(-15,11),(-14,22),(-15+fx(.5),31+fl(0)),(-7+fx(.3),30),(-5+fx(1),43*lo+fl(1)),(1+fx(.4),34),(5+fx(1.2),47*lo+fl(2)),(9+fx(.3),33),(14+fx(.7),38*lo+fl(3)),(14,24),(15,11),(12,1),(0,-3)],7),F1,None,F2,(-2.6,2)); c.anker(0,33)
    c.shape(cat([(-13.4,6),(0,4),(13.6,6),(12,0),(4,-3.4),(0,-1.6),(-4,-3.4),(-12,0)],5),H('4f9be8'),c.ink*.9,H('2f6cb4'),(-1,1)); [c.ell(x_,y_,1.1,1.1,WHITE,0,0) for x_,y_ in((-8,2.6),(-2,1),(4,2),(9.4,2.6))]
    for s in(-1,1): c.shape(cat([(1+s*8,28),(1+s*14,30),(1+s*16,40),(1+s*11,34),(1+s*6,32)]),CREAM,None,H('cdb98a'),(-.5,1))
    if an=='gag' and .2<t<.8: g.eye='halb'; c.lid=F1
    augen(c,3,23,5.2,5,3.7,g,(.28,0),1.25); br=.45 if an!='hol' else -.5; ho=1.5*sin(2*w-.6) if an=='move' else 3*huegel(t,.3,.8); [c.brow(3+s*5.6,31+ho*(s>0),3.4,br*s,1.) for s in(-1,1)]
    c.grin(3,11.6,6 if an!='hol' else 4,2.6+5*max(k,0),3); zz=2.6*sin(w*2-1.4) if an!='gag' else 1.8*sin(w); zw=huegel(t,.2,.85)**.5
    for s in(-1,1):
        z=zz+(5*zw*(1+.4*sin(t*60)) if s>0 else 0)+(KEY(u,(0,-7),(.2,-5),(.45,5),(.7,-2),(1,0)) if an=='atk' else 0); c.shape(cat([(3,15.4),(3+s*7,16.6),(3+s*14,14+z),(3+s*19,20+z),(3+s*15.6,20.4+z),(3+s*13,17+z),(3+s*7,11.4),(3,12.6)]),H('8a3f1c'),c.ink*.8)
    nase(c,3.6,16.6,3.8,3.2,H('ff8a5a'),H('d05a2a')); c.pop()
    if an!='hol': wurf()
def pilz(c,an,u,e):
    # Trippelt, der Hut wabbelt nach. Zieht sich den Hut ueber und schiesst hoch. Faxe: Hut rutscht ueber die Augen
    g=Gang(an,u,8,9,3.2,e=e); w=g.w; k=g.k; hip=8; P=H('f0402c'); Pd=H('ac2018'); t=u if an=='gag' else 0; W_=e.get('wild',0); ru=KEY(t,(.05,0),(.16,1),(.66,1),(.74,0)); wa=sin(t*55)*(.26<t<.6)
    th=.24*sin(w*2-1.5) if an=='move' else .06*sin(w*2-1) if an=='idle' else 0; hy=4.5*max(0,sin(2*w-2)) if an=='move' else 0; hs=1+(.10*sin(2*w-2.6) if an=='move' else .03*sin(2*w-1.4)); dx=0
    bl_=1.
    if an=='hol': hy=-8*weit(u); hs=1.0+.1*weit(u); bl_=1+(.14+.3*W_)*weit(u)
    if an=='atk': bl_=1+(.16+.3*W_)*KEY(u,(0,1),(.112,-.6),(.35,-.3),(.6,0))
    if an=='atk': hy=KEY(u,(0,15+9*W_),(.112,12+6*W_),(.35,8),(.5,-3),(.65,2),(1,0)); hs=KEY(u,(0,.7),(.112,.75),(.35,1.25),(.5,.82),(.7,1.08),(1,1)); th=KEY(u,(0,-.3),(.3,-.2),(.55,.16),(1,0))
    if an=='hit': hy=KEY(u,(0,-6),(.35,9),(.6,-1),(1,0)); th=.3*(1-u)
    if an=='flug': hy=8+sin(w); hs=.85; th=.2*sin(w)
    if an=='gag': hy=-9.5*ru+9*huegel(t,.68,.86)+.8*wa; th=.14*wa; dx=1.5*wa
    a=(-6,hip+9+g.y); h=(-14-5*g.arm,hip+7+g.y+2*abs(g.arm)); r1=-.8
    if an=='hol': h=(-19,hip+13); r1=1.2
    if an=='atk': h=(KEY(u,(0,16),(.112,22),(.4,18),(1,-13)),hip+KEY(u,(0,15),(.112,12),(1,7)))
    if an=='flug': h=(-17,hip+20+3*sin(w))
    if an=='gag': h=(lerp(-14,-19,ru),lerp(hip+7,hip+11+2*wa,ru)); r1=lerp(-.8,1.2,ru)
    hinten=an in('hol',) or an=='gag'
    if not hinten: c.hose(a,h,12 if an!='atk' else 24,-1,1.5); c.glove(h[0],h[1],4.4,r1)
    legs(c,g,hip,9,1.6,4.2,H('3fa89a'),H('256e68')); g.body(c,hip); c.shape(cat([(-8,0),(-9.4,8),(-7,17),(7,17),(10.4,8),(9,0),(0,-2)]),H('fff0cc'),None,H('e0b878'),(-1.8,1.6))
    if an!='hol' or 1: c.grin(3.4,4.4,5.6 if an!='hol' else 3,3.6+3.4*max(k,0) if an!='hol' else 1.4,0); [c.shape([(3.4+s*1.5-1.4,4.4),(3.4+s*1.5+1.4,4.4),(3.4+s*1.5+1.2,1.6),(3.4+s*1.5-1.2,1.6)],WHITE,c.ink*.45) for s in(-1,1)]
    augen(c,3,11.4,4.2,3.9+.8*max(k,0),3+.6*max(k,0),g,(.3,-.2) if an!='atk' else (.1,.3),1.2); nase(c,4.4,7.4,3.2,2.6,H('ff9aa0'),H('d8606c'))
    c.push(-2+dx,17.6+hy,th+.08,bl_/hs**.5,hs*bl_); rand=lambda x:-3-4.5*sin(2*w-2.6)*(abs(x)/24)**2*(an=='move')+(-6*(abs(x)/24)**2 if an in('atk','flug') and hy>4 else 0)
    c.shape(cat([(-23,rand(-23)),(-21,8+rand(-21)*.3),(-11,18),(2,21),(15,17),(24,7+rand(24)*.3),(24,rand(24)),(11,-3),(-9,-3)]),P,None,Pd,(-3,2.8)); [c.ell(a_,b_,r,r*.8,WHITE,0,c.ink*.55) for a_,b_,r in((-12,8,4.2),(1,14.6,4.6),(14,7.4,4),(1,3,2.6))]; c.anker(2,19); c.pop(); c.pop()
    if hinten: c.hose(a,h,15,-1,1.5); c.glove(h[0],h[1],4.4,r1)
    a=(8,hip+9+g.y); h=(20+5*g.arm,hip+5+g.y+2*abs(g.arm)); z=4.4; L=12; r2=.2
    if an=='hol': h=(21,hip+13); L=15; r2=1.8
    if an=='atk': h=(KEY(u,(0,32),(.112,35),(.35,31),(.7,17),(1,20)),hip+KEY(u,(0,12),(.112,8),(1,5))); z=KEY(u,(0,6),(.112,8+4*W_),(.4,7+3*W_),(1,4.4)); L=26
    if an=='flug': h=(20,hip+20-3*sin(w)); L=15
    if an=='gag': h=(lerp(20,21,ru),lerp(hip+5,hip+11-2*wa,ru)); L=15; r2=lerp(.2,1.8,ru)
    c.hose(a,h,L,-1,1.5); c.glove(h[0],h[1],z,r2)
    if an=='atk' and u<.05: c.tempo(a[0]+2,h[1]+1,18,3,6,0)
    if an=='atk' and u<.3: [c.line([(x,hip+17),(x+q,hip+11)],.8) for x,q in((-16,-2),(-9,-1),(16,2))]
def irrlicht(c,an,u,e):
    # Zappelphilipp: schwirrt in Achten, zuckt beim Blitzen. Faxe: geht aus und zuendet sich neu an
    g=Gang(an,u,e=e); w=g.w; F1_=H('24e0f0'); F2_=H('0f90b8'); f=lambda q:3.4*sin(w*2+q*2); k=g.k; t=u if an=='gag' else 0; x=0; y=18+5*sin(w*2-.6); s=1; q=1; kipp=.12*sin(w); zug=0; W_=e.get('wild',0); aus=an=='gag' and .3<t<.62
    if an=='move': x=4*sin(w); zug=5+4*sin(2*w); kipp=-.22+.1*sin(2*w); q=1+.08*sin(2*w-1)
    if an=='hol': s=1-.36*weit(u)+.03*sin(u*50); q=1-.2*weit(u); y=18-2*weit(u)
    if an=='atk': s=KEY(u,(0,1.5),(.112,1.35),(.24,1.42),(.45,.84),(.7,1.08),(1,1))*(1+.32*W_*KEY(u,(0,1),(.3,1),(.45,0))); q=KEY(u,(0,.8),(.112,1.2),(.45,.9),(1,1)); x=KEY(u,(0,8),(.2,6),(.6,-2),(1,0)); kipp=-.25*max(k,0); y=20
    if an=='hit': q=g.sy; kipp=g.lean; y=16
    if an=='flug': q=1.25; zug=0; kipp=.3*sin(w)
    if an=='gag': s=KEY(t,(0,1),(.14,1.15),(.3,.42),(.6,.42),(.66,1.4),(.8,.92),(1,1)); y=18+KEY(t,(.2,2),(.36,-6),(.6,-6),(.68,4),(1,2)); q=KEY(t,(.6,1),(.66,1.25),(.8,.92),(1,1))
    if aus: F1_,F2_=H('8fb8c0'),H('5c808a'); f=lambda q:0
    if an=='atk' and u<.26:
        n=9; c.shape(star(x+1,y+7,(33 if u<.05 else 28)*(1+.42*W_),(18 if u<.05 else 21)*(1+.3*W_),n,.2+u*3),H('fff59a') if u<.05 else H('d6fcff'),c.ink*.9)
    c.push(x,y,kipp,s/q**.6,s*q); zz=lambda v:-zug*v
    c.shape(cat([(-10,-3),(-12,5),(-10+zz(.3),13),(-12+zz(1.1),21+f(0)),(-4+zz(.5),17),(0+zz(1.7),31+f(1)),(5+zz(.4),17),(11+zz(1),23+f(2)),(10,12),(12,5),(9,-4),(0,-7)],7),F1_,None,F2_,(-2.2,1.6)); c.anker(.5,17); c.shape(cat([(-6,-2),(-7,4),(0,9),(8,4),(6,-2),(0,-4)]),H('d6fcff') if not aus else H('c8d8dc'),0)
    if aus: g.eye='zu' if t<.5 else 'auf'
    if an=='hol' or aus: c.line(q3((-1,-1),(2.4,1.4),(6,-1)),.9)
    else: c.grin(2.4,1,6.4,4.4+3*max(k,0),2)
    augen(c,2,10,4.6,4.4,3.2,g,(.25,0) if an!='move' else (.35*sin(w),.2),1.25); nase(c,3.4,4.4,3,2.5,H('ff9a5a'),H('d8662a')); c.pop()
    for i in(-1,1):
        h=(x+i*(17+2*sin(w+i)),y+6+7*sin(w*2+i*1.6)); r=.6*i+.5*sin(w*2); z=4.2
        if an=='move': h=(x+i*16,y+4+7*sin(w*2+i*1.6-.6))
        if an=='hol': h=(x+i*(9+1.5*sin(w*2+i)),y+22+1.5*cos(w*2)); r=1.6
        if an=='hol' and W_ and u>.3: zz_=h; c.line([(x-10+20*v,y+25+4*sin(v*20+u*40)*(1 if int(v*9)%2 else -1)) for v in np.linspace(0,1,9)],1.2+c.ink,INK) if i<0 else None; c.line([(x-10+20*v,y+25+4*sin(v*20+u*40)*(1 if int(v*9)%2 else -1)) for v in np.linspace(0,1,9)],1.2,H('fff59a')) if i<0 else None
        if an=='atk': h=(x+KEY(u,(0,34),(.2,36),(.6,16),(1,17))*(1 if i>0 else KEY(u,(.3,.75),(.6,-1))),y+8+i*KEY(u,(0,8),(.3,9),(.6,0))); r=.1*i; z=KEY(u,(0,6),(.3,5.6),(.7,4.2))
        if an=='flug': h=(x+i*15,y+26+3*sin(w*2+i))
        if an=='gag': h=(h[0]+(-i*6 if aus else 0),h[1]-(5 if aus else 0))
        c.glove(h[0],h[1],z,r,'offen')
    if aus: v=ph(t,.3,.62); [c.ell(x+3*sin(v*6+i),y+16+20*((v+i*.4)%1),3.2-2*((v+i*.4)%1),2.8-1.8*((v+i*.4)%1),H('c8c4c0'),0,c.ink*.7) for i in range(2)]
    if an=='gag' and .62<t<.72: [c.line([(x+22*cos(a),y+9+22*sin(a)),(x+30*cos(a),y+9+30*sin(a))],.9) for a in np.linspace(.3,2*pi-.6,7)]
def kugel(c,g,x,y,r,dreh,q,zug=0,gesicht=True):
    # zusammengerollter Mops
    c.push(x,y,0,q,1/q); c.anker(0,r-1); c.push(0,0,dreh)
    for a in(3.6,4.3): c.push(r*cos(a),r*sin(a),a-pi/2); c.ell(0,2,3,4.2,FE1,0,None,FE2); c.pop()
    c.line(q3((-r+1,4),(-r-6,9),(-r-3,1),8),1.3,FE1); c.pop(); c.ell(0,0,r,r,P1,0,None,P2,(-2.4,2.6)); c.push(0,0,dreh)
    for a in(-.9,.1): c.shape(el(0,0,r,r,0,10,pi+a-.18,pi+a+.18)+[(-4+1*cos(a),-3)],CR,c.ink*.4)
    if gesicht: c.push(4,3,-.15,.86,.86); mopskopf(c,g,0,True); c.pop()
    c.pop(); c.pop()
def mops(c,an,u,e):
    # Rollt wie ein Fass, holt auf der Stelle Schwung wie eine durchdrehende Lok. Faxe: gaehnt und schuettelt sich, dass die Falten fliegen
    g=Gang(an,u,e=e); w=g.w; t=u if an=='gag' else 0; r=17; W_=e.get('wild',0)
    if an=='move':
        v=(2*u-.05)%1; hp=sin(pi*v)**.8; q=1+.16*np.exp(-((v if v<.5 else v-1)/.12)**2)-.07*hp; g.eye='auf'; kugel(c,g,0,r/q+5*hp,r,-2*pi*(u+.03*sin(2*w)),q)
        for i in range(3): c.line([(-23-4*i,6+9*i),(-29-7*i-5*c._b[i],6+9*i)],.9)
        if v<.3: [c.ell(-14-16*v-5*i,2+5*i*v+3*i,2.6*(1-2.6*v)+.4,2.2*(1-2.6*v)+.3,CREAM,0,c.ink*.7) for i in(0,1)]
        return
    if an=='hol':
        g.eye='kreuz'; v_=weit(u); kugel(c,g,-3-7*v_,r/(1+.26*v_),r*(1+.12*W_),-2*pi*u**1.6*(1+W_)-.6,1+(.2+.1*W_)*v_)
        for i in range(3): a=-w*1.0+i*2.1; c.line([(-7+(r*.72)*cos(a+d),r*.94+(r*.72)*sin(a+d)) for d in np.linspace(0,1.1,8)],.7,WHITE)
        for i in range(3): v=(u+i/3)%1; c.ell(-25-(13+9*W_)*v,4+(12+8*W_)*v*v+2*i,(1+.6*W_)*3.6*sin(pi*(.2+.75*v))+.6,3*sin(pi*(.2+.75*v))+.5,CREAM,0,c.ink*.8,H('d8c7a4'))
        return
    if an=='atk':
        g.eye='kreuz'; x=KEY(u,(0,12),(.112,22),(.24,20),(.6,3),(1,0)); q=KEY(u,(0,1.45),(.112,.64),(.24,.86),(.42,1.1),(.7,.95),(1,1)); y=r/q**1+KEY(u,(.2,0),(.45,10),(.75,0),(.88,2),(1,0))
        if u<.05:
            if W_: [flamme(c,x-15-4*i,y-9+9*i,1.5-.2*abs(i-1),1.5,w) for i in range(3)]
            for i in range(5): z=-12+6*i; c.line([(x-14-3*c._b[i],y+z*.8),(x-34-16*c._b[i+7],y+z*.9)],1.1 if i%2 else 1.9,INK if i%2 else P1)
        kugel(c,g,x,y,r,KEY(u,(0,-.5),(.112,-.3),(1,2*pi-.3)) if u>.05 else -.4,q)
        return
    hip=9; hit=an=='hit'; flug=an=='flug'
    c.push(0,0); sw=(.35+.25*sin(w*4)) if an!='hit' else 0
    c.push(-13,hip+8+g.y,sw-.2); c.line(cat([(0,0),(-7,2),(-8,8),(-3,8),(-4,4)],6)[:26],1.5,FE2); c.pop(); legs(c,g,hip,9,2,4,FE1,FE2,8); hz=1 if an!='gag' else KEY(t,(.05,1),(.25,1.12),(.42,1.14),(.5,.88),(.6,1),(1,1)); g.body(c,hip); c.push(0,0,0,1/hz,hz)
    sr=.5*sin(t*75)*huegel(t,.5,.92) if an=='gag' else 0
    c.shape(cat([(-13,0),(-17+3*sr,8),(-13,18),(0,21),(13,18),(17+3*sr,8),(13,0),(0,-3)]),P1,None,P2,(-2.4,2.4))
    for y,b in((3,15.4),(10,15.6)): c.shape(cat([(-b,y+5*sr),(0,y-3),(b,y-5*sr),(b-.4,y+3.2-5*sr),(0,y+.4),(-b+.4,y+3.2+5*sr)],5),CR,c.ink*.4)
    ga=huegel(t,.06,.48)**.7 if an=='gag' else 0; kopf=24+(1.2*sin(w*2-.8) if an=='idle' else 0)+(4 if flug else 0)
    c.push(2-7*sr,kopf,.07*sin(w-.8)-.9*sr+.22*ga,1+.12*abs(sr),1); g.eye='zu' if ga>.35 or abs(sr)>.05 else g.eye
    mopskopf(c,g,1.4*sin(w*2-1.5)-14*sr,ga<.3); c.anker(0,12.6)
    if ga>.3: c.ell(1,-7,5*ga+1,7*ga,H('6b1420')); c.shape(el(1,-10.5*ga,3.4*ga,2.4*ga),H('ff7a8c'),0); [c.shape([(1+s*3-1.2,-1.6),(1+s*3+1.2,-1.6),(1+s*3,-4.4)],WHITE,c.ink*.45) for s in(-1,1)]
    c.pop(); c.pop(); c.pop(); c.pop()
    if abs(sr)>.12: [c.shape(cat([(x,y),(x-1.6,y-3),(x,y-4.2),(x+1.6,y-3)],4),H('bfeaff'),c.ink*.7) for x,y in((-24-5*c._b[1],38),(25+4*c._b[2],41),(-15,51+4*c._b[3]),(17,53))]
def schlegel(c,h,r,L=9,z=1):
    L*=1+.5*(z-1); e=(h[0]+L*cos(r),h[1]+L*sin(r)); c.line([h,e],z**.5,HO); c.ell(e[0],e[1],2.5*z,2.3*z,WHITE); c.glove(h[0],h[1],3.6,.3); return e
def hase(c,an,u,e):
    # Marschiert zackig, Ohren schlackern nach. Beide Schlegel hoch, dann WUMM. Faxe: wirbelt einen Schlegel in die Luft und faengt ihn
    g=Gang(an,u,11,13,4.2,e=e); w=g.w; k=g.k; hip=12; t=u if an=='gag' else 0; F_=.12*g.arm; W_=e.get('wild',0)
    ok=.42*sin(2*w-2.2) if an=='move' else .06*sin(w*2-1) if an=='idle' else 1.0*weit(u) if an=='hol' else KEY(u,(0,1.1),(.112,.8),(.35,-1.3),(.6,.5),(.8,-.15),(1,0)) if an=='atk' else KEY(u,(0,-1.2),(.3,.9),(.6,-.4),(1,0)) if an=='hit' else .0
    c.ell(-10,hip+5+g.y+(1.5*sin(2*w-1.5) if an=='move' else 0),4.4,4.4,WHITE,0,None,H('cfd8e8')); legs(c,g,hip,13,1.7,5.4,GE,GD,4); g.body(c,hip)
    c.shape(cat([(-9,0),(-11,8),(-7,17),(6,17),(10,8),(8,0),(0,-3)]),B1,None,B2,(-1.8,2))
    c.push(-1,24,(.08*sin(w-.5) if an!='gag' else .22*huegel(t,.15,.8))-.1*k); l=24*(1 if an not in('flug','hol') else 1.12 if an=='flug' else .8)
    for s in(-1,1): # Ohren als Schlaeuche, die Spitze kommt spaeter als der Ansatz
        a=ok*(1 if s>0 else .8)+.09*sin(w*2+s-1)+s*-.16; m=(s*7,8+l*.55); sp=(m[0]-l*.62*sin(a*1.7),m[1]+l*.52*cos(a*1.5)); kn=an in('idle','gag') and s>0
        if kn: sp=(m[0]+9,m[1]+1.5+1.5*sin(w*2-1))
        q=q3((s*4,8),(m[0],m[1]+4),sp,16); c.line(q,3.6+c.ink); c.line(q,3.6,B1); c.line(q[2:-2],1.5,H('ffb8cc'))
    c.shape(cat([(-11,0),(-9,9),(0,12.4),(10,9),(12,0),(7,-7),(-5,-7)]),B1,None,B2,(-1.8,2)); c.anker(.5,10)
    if an=='hol': c.line([(-5.6,6),(1,3.4),(-5.6,1)],1); c.line([(10.4,6),(4.6,3.4),(10.4,1)],1)
    else: augen(c,2.4,3.6,4.4,4.6,3.4,g,(.25,0) if an!='gag' else (.35,.45*huegel(t,.12,.85)),1.3)
    c.grin(4,-2.4,5,3+3*max(k,0),0,False); [c.shape([(4+s*1.6-1.5,-2.4),(4+s*1.6+1.5,-2.4),(4+s*1.6+1.3,-6),(4+s*1.6-1.3,-6)],WHITE,c.ink*.5) for s in(-1,1)]; nase(c,4.6,-.4,2,1.6,H('ff7a9c'),H('d04a70')); c.pop()
    for s in(-1,1): c.shape([(0,16),(s*6,19),(s*6,13)],RT,c.ink*.8)
    q=1+.05*sin(w*2)+((1+.5*W_)*KEY(u,(0,.1),(.112,.46),(.24,.28),(.4,-.22),(.6,.1),(1,0)) if an=='atk' else 0); c.push(12,6+(1.6*sin(2*w-1.6) if an=='move' else 0),.12,q,1/q); c.shape(cat([(-9,8),(-10,-6),(0,-10),(12,-6),(12,8)],6),RT,None,RD,(-2,1.6)); [c.line([(x0,6),(x0+4.6,-7)],.7,GE) for x0 in(-8,-2.6,3,8)]
    c.ell(1,8.6,11.4,4.2-(1.6 if an=='atk' and u<.3 else 0),CR,0,None,H('d8c090'),(-1,1)); c.shape(cat([(-9.6,-5),(0,-9),(11.8,-5),(11.4,-8),(0,-12),(-9,-8)],5),GE,c.ink*.7); c.pop(); c.pop()
    for i,s in enumerate((-1,1)) if not e.get('ohne') else ():
        a=(3+s*6,hip+13+g.y); z=max(-1,min(1,1.6*sin(w*2+(0 if s>0 else pi)-.4))) if an in('move','idle','gag') else 0; h=(12+s*(9 if s>0 else 12),hip+(21 if s>0 else 16.5)+g.y+3.4*z+(1.5 if an=='move' else 0)); r=-.55+.75*z; L=13
        if an=='idle': h=(12+s*(9 if s>0 else 12),hip+(20 if s>0 else 16)+2.2*z); r=-.5+.4*z
        if an=='hol': h=(2-5*weit(u)+s*12,hip+34+12*weit(u)); r=2.0-.5*s; L=24
        if an=='atk': y=KEY(u,(0,24),(.112,14),(.3,15),(.5,30),(.72,21),(1,20)); h=(13+s*9,hip+y+(0 if s>0 else 2*ph(u,.3,.6))); r=KEY(u,(0,-.4),(.112,-1.0),(.5,.5),(1,-.45)); L=15
        if an=='flug': h=(6+s*17,hip+33+3*sin(w+s)); r=1.2-.5*s; L=18
        if an=='hit': h=(8+s*19,hip+27); r=1-.6*s
        wurf=an=='gag' and s>0; v=ph(t,.14,.8)
        if wurf: h=(h[0]+3,hip+22+7*huegel(t,.04,.2)+4*huegel(t,.74,.92)) if .0<t<.95 else h; r=.6
        if an=='atk' and u<.05: c.bogen((a[0]+4,a[1]+4),(16+s*3+5*W_,25+7*W_),2.2-.4*s,-.05,9+9*W_,WHITE,H('cfd8e8'),2)
        c.hose(a,h,L,s,1.5)
        if wurf and 0<v<1: c.glove(h[0],h[1],3.6,1.2,'offen'); y=h[1]+8+36*4*v*(1-v)*.95; q_=r-v*6*pi; c.push(h[0],y,q_); c.line([(-5,0),(5,0)],1,HO); c.ell(5,0,2.5,2.3,WHITE); c.pop()
        else: schlegel(c,h,r,9,1+W_*(1.5 if an=='hol' or an=='atk' and u<.6 else 0))
    if an=='atk' and u<.45:
        v=u/.45
        for i in range(5): a=.1+i*.72; r0=15+13*v; c.line([(15+r0*cos(a),hip+15+r0*.72*sin(a)),(15+(r0+7*(1-v)+2)*cos(a),hip+15+(r0+7*(1-v)+2)*.75*sin(a))],1)
def tentakel(c,x,y,g,u,an,vorn=None,wild=0):
    # vier Arme als Peitschen: Wurzel fuehrt, Spitze kommt nach
    w=g.w
    for i in range(4):
        s=-1 if i<2 else 1; j=i%2; a=(x+s*(8+3*j),y+2)
        if an=='hol' and s>0 or an=='hol': p=[(a[0]+(-16-6*i)*v**1.2*(.5+.8*weit(u)),a[1]+(20+5*j)*sin(v*2.0)*(1.25-.25*weit(u))+3*sin(u*40+i-3*v)*v) for v in np.linspace(0,1,14)]
        elif an=='atk' and s>0:
            z=lambda v:KEY(max(0,u-.10*v),(0,.9),(.112,1.15),(.35,1),(.6,.25),(1,0)); p=[(a[0]+lerp(16*v,(50+16*wild-12*j)*v,z(v)),a[1]+lerp(8*v-10*v*(1-v),(4-9*j)*v+(7-14*j)*sin(pi*v)*.7+4*sin(v*7-u*14)*v,z(v))) for v in np.linspace(0,1,16)]
        elif an=='flug': p=[(a[0]+s*(12+6*j)*v+3*sin(w+i+4*v)*v,a[1]+(24-4*j)*v**1.1) for v in np.linspace(0,1,14)]
        else:
            am=5.5 if an=='move' else 4; p=[]
            for v in np.linspace(0,1,15): f=sin(w*2+i*1.5-2.6*v); p.append((a[0]+s*((15+7*j)*v+3*sin(pi*v*1.1)*(v>.6)),a[1]-7*sin(pi*v)*(1-.6*j)+(9*v**2+ (4 if j else -5)*v)+am*f*v))
        c.line(p,2.6+c.ink); c.line(p,2.6,K1_); [c.ell(p[q][0],p[q][1]-1.3,.8,.8,K3_,0,0) for q in(4,8,12) if q<len(p)]
        if wild and (an=='hol' and i<2 or an=='atk' and s>0): r=7.5 if an=='hol' else 9.5*KEY(u,(0,1),(.4,1),(1,.6)); q=p[-1]; c.ell(q[0],q[1],r*1.1,r,RT,0,None,RD); c.ell(q[0]-r*.1,q[1]+r*.85,r*.42,r*.36,RT,0,c.ink*.8); c.ell(q[0]-r*.4,q[1]+r*.35,r*.22,r*.16,WHITE,0,0)
def krake(c,an,u,e):
    # Watschelt samt Zuber, das Wasser schwappt gegen den Lauf. Arme peitschen. Faxe: spuckt eine Fontaene, die Ente reitet darauf
    g=Gang(an,u,8,5,4,e=e); w=g.w; k=g.k; y=6+g.y*1.1; hub=y; g.f=[(0,0,0)]*2; t=u if an=='gag' else 0
    if an=='flug': y=10
    if an=='atk': y=6+KEY(u,(0,5),(.112,0),(1,0))
    if an!='flug':
        for i in(0,1,2,3): x=-15+i*10; f=schritt(u+i*.25,5,6) if an=='move' else (0,0,0); p=q3((x,y+3),(x+4,y-1),(x+f[0]*.8,f[1]+1.5),8); c.line(p,2.2+c.ink); c.line(p,2.2,K1_)
    kip=.09*sin(2*w-.6) if an=='move' else 0
    c.push(0,y,g.lean*.5+kip,g.sx**.6,g.sy**.6); 
    if an=='hol': tentakel(c,0,14,g,u,an,wild=e.get('wild',0))
    ks=1 if an!='gag' else KEY(t,(.05,1),(.2,1.14),(.3,1.18),(.36,.86),(.66,.9),(.76,1.06),(.86,1)); sp=an=='gag' and .32<t<.72
    if an not in('hol','atk'): tentakel(c,0,14,g,u,an)
    c.push(0,13+(3*max(0,sin(2*w-1.4)) if an=='move' else 0)-(3 if an=='hol' else 0)+(6 if an=='flug' else 0),-kip*1.3); c.push(0,0,0,ks,1/ks if ks<1 else 1); c.push(0,0,0,g.sx**.7,g.sy**.7); g2k=max(k,0)+(1.4 if sp else 0)
    if an=='hol' : g.eye='auf'
    krakenkopf(c,g,g2k-(.2 if an=='hol' else 0)); c.anker(-1,34.5); c.pop(); c.pop(); c.pop()
    if an=='atk': tentakel(c,0,14,g,u,an,wild=e.get('wild',0))
    sw=3.4*sin(2*w-2) if an=='move' else 1.2*sin(w*2)
    c.shape(cat([(-23,15),(-20,0),(0,-4),(20,0),(23,15),(0,11)],7),HO,None,HD,(-3,2)); [c.line([(x*1.1,12.6-abs(x)*-.05),(x*.98,-1.6)],.5,HD) for x in(-13,-5,4,13)]
    for y0,b in((3.4,21.4),(9.6,22.4)): c.shape(cat([(-b,y0+2.4),(0,y0-2),(b,y0+2.4),(b,y0+4.6),(0,y0+.2),(-b,y0+4.6)],5),H('8fb4c8'),c.ink*.6)
    welle=lambda x:14.4+sw*x/22+1.2*sin(w*2+x)-3*(1-(x/22)**2); [c.ell(x,welle(x),5,2.6,H('9fe6ff'),0,c.ink*.6) for x in(-17,-9,0,9,17)]
    ente=(-15,18+sw*-.6,.14*sin(w*2-1))
    if an=='gag' and .3<t<.88: v=ph(t,.34,.5)*(1-ph(t,.74,.86)); ente=(lerp(-15,6,ph(t,.3,.36)*(1-ph(t,.74,.88))),18+38*ease(v)+1.5*sin(t*50)*v,.2*sin(t*30))
    if an in('hit','flug'): ente=(-17,27,.4)
    if sp: v=ph(t,.34,.5)*(1-ph(t,.66,.74)); hh=22+34*ease(v); c.shape(cat([(3,18),(3.4,hh-4),(-1,hh),(6,hh+2.4),(13,hh),(8.6,hh-4),(8.4,18)],5),H('9fe6ff'),c.ink*.8,H('5cc0e8'),(-1,1)); [c.ell(6+s*(7+4*c._b[i]),hh-3-7*c._b[i+5],1.8,1.6,H('d6f6ff'),0,c.ink*.6) for i,s in enumerate((-1,1,-1,1))]
    c.push(ente[0],ente[1],ente[2]); c.shape(cat([(-6,0),(-7,4),(-2,4.4),(4,3.6),(6,.6),(3,-2),(-3,-2)],5),H('ffe23c'),c.ink*.8,H('e0a81e'),(-.6,.8)); c.ell(3,6.6,3.4,3.2,H('ffe23c'),0,c.ink*.8); c.shape([(5.6,7),(9.4,6.2),(5.6,5.2)],H('ff8a2e'),c.ink*.6); c.ell(4,7.4,.7,.8,INK,0,0); c.pop(); c.pop()
    if an=='move' and (2*u)%1<.3: v=((2*u)%1)/.3; [c.ell(s*(24+5*v),y+17+9*v-9*v*v,1.8,2.1,H('9fe6ff'),0,c.ink*.6) for s in(-1,1)]
def huhn(c,an,u,e):
    # Ruckt mit dem Kopf wie ein echtes Huhn. Holt Luft und schleudert das Ei hinten raus. Faxe: legt stolz ein Ei und erschrickt davor
    g=Gang(an,u,11,12,3.4,e=e); w=g.w; k=g.k; hip=12; t=u if an=='gag' else 0; f=2.4*sin(w*2-1)
    ho=-7*huegel(t,.08,.52)**.6 if an=='gag' else 0; ho+= 1.2*sin(t*60)*(.2<t<.44)
    if an=='gag' and t>.44: v=ph(t,.44,.56); ei(c,-19,5+12*v*(1-v),5.4*(1-ph(t,.94,1)*.9))
    if an=='atk' and u>.02:
        v=u; x=-20-26*v; y=8+20*v-40*v*v
        gr_=1+.85*e.get('wild',0)
        if y>4 and u<.7: c.push(x-6*(gr_-1),y+5*(gr_-1),v*9); ei(c,0,0,5.4*gr_); c.pop(); c.tempo(x+9,y,9,2,5,0,.7) if u<.35 else None
    g.y+=ho; legs(c,g,hip,13,1.5,4.4,GE,GD,3); g.body(c,hip); sc=5*sin(2*w-1.8) if an=='move' else 0 if an!='atk' else KEY(u,(0,12),(.2,10),(.5,-4),(1,0)); sc+=9 if an=='flug' else -5 if an=='hol' else 0
    for i,(x,y) in enumerate(((-24,22),(-27,14),(-22,7))): y+=sc; c.shape(cat([(-10,4+i),(x*.8,y+4+f*.5),(x,y+f*(1-.3*i)),(x*.85,y-4),(-9,-1+i)],5),(U2,RT,U2)[i],None)
    c.shape(cat([(-15,8),(-13,-1),(0,-6),(12,-1),(15,8),(10,18),(0,17),(-9,17)]),U1,None,U2,(-2.8,2.8))
    sz=2*sin(2*w-2.2) if an=='move' else 0; c.shape(cat([(-2,7),(2-sz,-4.4),(10-sz,-1.6),(14,5),(12,10),(4,9)],6),WHITE,c.ink*.8,H('d9cfe0'),(-1,1)); [c.ell(x-sz*.5,y,1.2,1.2,RT,0,0) for x,y in((3,3),(8,6),(8,1))]
    fl=10*max(0,sin(2*w-.8)) if an=='move' else 2+f*.4 if an=='idle' else 9+4*sin(w*2) if an=='hol' else KEY(u,(0,22),(.112,-5),(.35,14),(.55,-2),(1,2)) if an=='atk' else 20+4*sin(w*2) if an=='flug' else 14*abs(sin(t*45))*(t>.62)*(t<.92)
    c.shape(cat([(4,11),(-4,14+fl*.3),(-14,11+fl),(-15,6+fl*.8),(-9,4+fl*.3),(-2,5)],6),U1,None,U2,(-1,1.4))
    # der Kopf bleibt im Raum stehen und schnellt dann vor
    v=(2*u+.1)%1; bob=6*(ease(v/.25)-v)*1.15 if an=='move' else 1.2*sin(w*2); kx=0;ky=0;kr=0
    if an=='hol': kx=5*weit(u); ky=-10*weit(u); kr=-.4*weit(u)
    if an=='atk': kx=KEY(u,(0,-5),(.2,-6),(.5,6),(1,0)); ky=KEY(u,(0,7),(.2,6),(.5,-3),(1,0)); kr=KEY(u,(0,.6),(.2,.5),(.5,-.2),(1,0))
    if an=='flug': ky=6; kr=.2
    dreh=1
    if an=='gag':
        kr=.25*huegel(t,.1,.44); ky=2*huegel(t,.1,.44)
        if t>.56: dreh=-1; kx=-9*ph(t,.56,.6); ky=(-3 if t<.64 else 7); 
        if t>.9: dreh=1; kx=0; ky=0
    if an=='gag' and .14<t<.44: g.eye='kreuz' if t>.26 else 'zu'
    x0,y0=9+bob+kx,22+ky; c.line(q3((7,14),(8+bob*.3,18),(x0-1,y0-2),8),5.4+c.ink); c.line(q3((7,14),(8+bob*.3,18),(x0-1,y0-2),8),5.4,U1)
    c.push(x0,y0,kr,dreh,1); huhnkopf(c,g,(k if an=='atk' else 0)+(1.1 if an=='gag' and .62<t<.88 else 0)+(.5 if an=='flug' else 0)); c.anker(-.5,11.5); c.pop(); c.pop()
    if an=='gag' and .62<t<.8: [c.line([(-6+18*cos(a)-2,hip+30+18*sin(a)+6),(-6+25*cos(a)-2,hip+30+25*sin(a)+6)],.9) for a in(1.2,1.7,2.2)]
# ---------------------------------------------------------------- Diener: klein und viele, deshalb grosse einfache Posen
SO,SD=D.SO,D.SD
def winzling(c,an,u,e):
    # rennt kopflos mit wedelnden Armen, Biss: springt lang nach vorn und schnappt zu
    g=Gang(an,u,8,8,3,e=e); w=g.w; k=g.k; hip=5; A1=H('74e048'); B=H('3c9c34'); W_=2*w
    for s in(-1,1):
        a=(s*5,hip+8+g.y); q=W_*1+(pi if s>0 else 0); h=(a[0]+s*5+2.4*sin(q),a[1]+6.5+3*cos(q))
        if an=='idle': h=(a[0]+s*4.4,a[1]-3.6+.8*sin(W_))
        if an=='hol': h=(a[0]-7,a[1]+3+1.2*sin(W_+s))
        if an=='atk': h=(a[0]+KEY(u,(0,-8),(.112,9),(.5,7),(1,s*4)),a[1]+KEY(u,(0,1),(.112,3),(1,-3)))
        if an=='flug': h=(a[0]+s*5,a[1]+8+1.5*sin(w*2+s))
        if an=='hit': h=(a[0]+s*8,a[1]+5)
        c.line(q3(a,((a[0]+h[0])/2+s*1.6,(a[1]+h[1])/2-1),h,8),.9); c.ell(h[0],h[1],2.2,2.2,WHITE,0,c.ink*.7)
    if an=='atk': g.y+=KEY(u,(0,6),(.112,2),(.3,0)); g.f=[(KEY(u,(0,-10),(.2,-5),(.4,-4)),KEY(u,(0,3),(.2,0)),-.6*(u<.2)),(KEY(u,(0,-5),(.2,4)),KEY(u,(0,4),(.2,0)),-.4*(u<.2))]
    legs(c,g,hip,7,1.4,3.2,SO,SD,2.4); g.body(c,hip); z=-3.4*sin(2*w-1.8) if an=='move' else 1.2*sin(w*2-1) if an=='idle' else 4 if an=='hol' else KEY(u,(0,-7),(.2,-5),(.45,5),(.7,-1),(1,0)) if an=='atk' else 0; lz=2*(an=='flug')
    c.shape(cat([(-7,2),(-7.8,8),(-4,14),(-5+z,21+lz-abs(z)*.3),(2,16.5),(7.2,10),(7.8,4),(4,-1),(-3,-1)]),A1,None,B,(-1.6,1.4))
    c.eye(-.4,9.8,3.3,(.3,.1),g.eye,1.25); c.eye(5.6,9.8,2.4,(0,0),g.eye,1.25)
    o=0 if an=='hol' else KEY(u,(0,5.5),(.112,5),(.24,.6),(.5,.8),(1,2.8)) if an=='atk' else 2.8+1.2*max(0,sin(W_)) if an=='move' else 4.5 if an=='flug' else 2.8
    if o<1.2: c.shape(cat([(-1.6,5.4),(3,6),(8,5.2),(7.6,2),(-1,2)],4),WHITE,c.ink*.6); c.line([(-1,3.7),(7.6,3.6)],.4); [c.line([(q,5.4),(q,2.2)],.35) for q in(1.2,3.6,6)]
    else: c.grin(3,4.8,3.6+.3*o,o,0,False); c.shape([(1.6,4.8),(4.6,4.8),(4.4,2.6),(1.8,2.6)],WHITE,c.ink*.45)
    c.pop()
def spucker(c,an,u,e):
    # Trompete: Backen bis zum Platzen, dann wird der Ruessel lang und der Koerper duenn
    g=Gang(an,u,8,7,2.6,e=e); w=g.w; hip=6; A1,B1=H('2ee6b0'),H('149a78'); bk=1; r=1; mu=1; kn=0
    if an=='move': kn=2.6*sin(2*w-1.7); r=1+.10*sin(2*w-1.7)
    if an=='idle': kn=1.4*sin(w*2-1); bk=1+.03*sin(w*2)
    if an=='hol': bk=1.42+.05*sin(w*2); r=.62; mu=.6
    if an=='atk': bk=KEY(u,(0,.8),(.24,.84),(.5,1.1),(.75,.97),(1,1)); r=KEY(u,(0,1.75),(.112,1.95),(.3,1.6),(.5,.85),(.7,1.1),(1,1)); mu=KEY(u,(0,1.9),(.112,1.8),(.4,1.1),(1,1)); kn=KEY(u,(0,5),(.2,4),(.5,-3),(1,0))
    if an=='flug': kn=7+sin(w); r=.9
    legs(c,g,hip,8,1.4,3.6,SO,SD,2.6); g.body(c,hip); v=kn if an=='flug' else 0; x=0 if an=='flug' else kn
    c.shape(cat([(-9*bk,2),(-11*bk,10),(-7,18),(-8-x,25+v-abs(x)*.3),(-1,20),(7,18),(10*bk,10),(8*bk,2),(0,-2)]),A1,None,B1,(-2,1.8))
    if an=='hol': c.eye(-1,14.6,3.8,(0,0),'zu',1.2); c.eye(6,14.6,2.8,(0,0),'zu',1.2); [c.ell(x_,8,3.4,2.8,H('8ff5d6'),0,0) for x_ in(-7,)]
    else: c.eye(-1,14.6,3.8,(.3,.1),g.eye,1.2); c.eye(6,14.6,2.8,(.3,0),g.eye,1.2)
    b=1.6*sin(2*w-2.2) if an in('move','idle') else 0; c.shape(cat([(3,9),(10,9.6+b*.5),(15*r,11.4+b+1.5*(mu-1)),(15.6*r,3+b-1.5*(mu-1)),(10,4+b*.5),(3,3.4)],5),H('ff9ac0'),None,H('d0608c'),(0,1)); c.ell(15.4*r,7.2+b,1.6*mu,4*mu,H('6b1420'),0,c.ink*.8); c.pop()
    if an=='atk' and u<.3: x=15.4*r+4; [c.line([(x+4,hip+7+z),(x+9,hip+7+z*1.7)],.8) for z in(-5,0,5)]
def brocken(c,an,u,e):
    # kleiner Gorilla: geht auf den Faeusten, haut beide ueber Kopf herunter
    g=Gang(an,u,8,5,2.8,e=e); w=g.w; k=g.k; hip=7; A1,B1=H('38b85c'),H('1f7a40'); wb=.12*sin(w-.3) if an=='move' else 0
    def faust(s):
        f=schritt(u+(.25 if s<0 else .75),9,8) if an=='move' else (0,0,0); h=(s*24+f[0]*.8,6.5+f[1]); L=21; r=-.4 if s>0 else -1; z=8
        if an=='idle': h=(s*25,hip+1.5+1.2*sin(w*2-.8))
        if an=='hol': h=(-7+s*8.5,hip+45+sin(w*2+s)); L=34; r=.9
        if an=='atk': h=(KEY(u,(0,27),(.112,26),(.4,25),(1,s*25))+s*(6 if u<.5 else 6-6*ph(u,.5,1)),KEY(u,(0,18),(.112,7),(.24,9),(.4,7),(.62,hip+9),(1,hip+1.5))); L=KEY(u,(0,33),(.4,31),(1,21)); z=KEY(u,(0,9),(.112,11),(.4,9),(1,8))
        if an=='flug': h=(s*24,hip+30+4*sin(w+s*2)); r=1.4
        if an=='atk' and u<.05: c.bogen((3+s*2,hip+11),(23+s*3,32),2.0,.15,13,WHITE,H('cfc9c0'))
        c.hose((-16 if s<0 else 21,hip+(18 if s<0 else 11)+g.y),h,L,s,2.4); c.glove(h[0],h[1],z,r)
    faust(-1); legs(c,g,hip,8,2,5,SO,SD,8); c.push(0,hip+g.y,g.lean+wb,g.sx,g.sy); tz=3*sin(2*w-1.8) if an=='move' else 0
    c.shape(cat([(-19,0),(-24,12),(-19,25),(-6,30),(0-tz,38+1.5*sin(w*2)+(5 if an=='flug' else 0)),(4,30),(18,26),(24,12),(19,0),(0,-3)],7),A1,None,B1,(-3.4,3.4)); c.shape(cat([(-8,2),(-9,11),(4,15),(17,11),(15,1),(4,-2)]),H('b8f08a'),0)
    c.eye(-1,21.6,3.4,(.3,0),g.eye,1.15); c.eye(8.6,21.6,4.6,(.1,0),g.eye,1.15); br=1.6 if an in('hol',) else 0; c.shape(cat([(-6,27+br*.4),(4,27.6-br),(14,26.4+br*.4),(14,29.4+br*.4),(4,30.6-br),(-6,30+br*.4)],4),INK,0)
    if an=='hol': c.shape(cat([(-5,13),(4,14),(13,13),(12,8),(-4,8)],5),WHITE,c.ink*.7); [c.line([(q,13.4),(q,8.4)],.4) for q in(0,4,8)]
    else: c.grin(4,13,9,5+4*max(k,0),0,False); c.shape([(0,13),(8,13),(7.4,8.6),(.6,8.6)],WHITE,c.ink*.5); c.line([(4,13),(4,8.8)],.35)
    c.pop(); faust(1)
def kracher(c,an,u,e):
    # Panik: die Lunte brennt! Schielt nach oben und rennt
    g=Gang(an,u,9,9,3.2,e=e); w=g.w; hip=5; R,Rd=H('ff5a3c'),H('b8281a')
    if an=='die': return puff(c,u,22,14,H('ffd07a'),H('f09a30'))
    gr=1 if an!='atk' else KEY(u,(0,1.25),(.15,1.1),(.35,1.3),(.5,1.2),(.75,1.45),(1,1.55)); gr*=1+(.05*sin(u*60) if an=='atk' else 0)
    if an=='hol': gr=.95+.04*sin(w*2)
    for s in(-1,1):
        q=w*2+(pi if s>0 else 0); h=(s*11+2*sin(q),hip+20+3*cos(q)+g.y)
        if an=='idle': h=(s*(8+.6*sin(w*4)),hip+18+g.y)      # haelt sich den Kopf
        if an=='hol': h=(s*7.4,hip+13)
        if an=='atk': h=(s*13*gr,hip+16*gr)
        c.line(q3((s*5,hip+11+g.y),(s*11,hip+13+g.y),h,8),.9); c.ell(h[0],h[1],2.3,2.3,WHITE,0,c.ink*.7)
    legs(c,g,hip,7,1.4,3.2,SO,SD,2.4); c.push(0,hip+g.y,g.lean,g.sx*gr,g.sy*gr); b=1.5*(gr-1)*4 if an=='atk' else 0; c.shape(cat([(-6.6,-1),(-7-b,8),(-7,17),(7,17),(7+b,8),(6.6,-1)],4),R,None,Rd,(-1.6,1)); c.shape([(-6.8,1.6),(6.8,1.6),(6.8,4.4),(-6.8,4.4)],H('ffe23c'),c.ink*.6)
    lz=-3*sin(2*w-1.8) if an=='move' else sin(w*2-1); c.eye(-.8,12,3.4,(.05,.45),g.eye if an!='hol' else 'zu',1.25); c.eye(5,12,2.5,(.05,.45),g.eye if an!='hol' else 'zu',1.25)
    if an in('move','flug'): c.ell(2.6,6.6,2.8,2+.6*sin(w*4),H('6b1420'),0,c.ink*.6)
    elif an=='atk': c.grin(2.6,8,4.4,3,3)
    else: c.line([(-.6,7),(1,6),(2.6,7),(4.2,6),(5.8,7)],.6)
    c.line(q3((0,17),(1+lz*.4,21),(5+lz,22-abs(lz)*.4)),.95,H('d8b070')); r=3.6+1.4*sin(u*44)+(2*u if an=='atk' else 0); c.shape(star(5.6+lz,22.6-abs(lz)*.4,r*1.5,r*.6,7,u*8),H('ffe04a'),c.ink*.8); c.pop()
    if an=='move': c.schweiss(-7,hip+16+g.y,(2*u)%1,2)
# ---------------------------------------------------------------- Beschwoerer: fuchtelt mit dem Stab
def beschwoerer(c,an,u,e):
    # alter Herr mit Kapuze und Bart, stuetzt sich schwer auf den Stab. angriff: beschwoert. Faxe: nickt ein und schreckt hoch
    g=Gang(an,u,10,9,3,e=e); w=g.w; k=g.k; hip=13; V=H('8a5cd0'); Vd=H('5c3a98'); t=u if an=='gag' else 0; ni=KEY(t,(.05,0),(.5,1),(.58,1),(.62,-.5),(.72,.1),(.85,0)); sch=an=='gag' and .6<t<.8
    legs(c,g,hip,14,1.6,3.6,H('5a4636'),H('3a2c20'),3); a=(-5,hip+14+g.y); h=(-12-5*g.arm,hip+8+g.y+1.5*abs(g.arm))
    if an=='idle': h=(-11,hip+7)
    if an=='hol': h=(-14,hip+26)
    if an=='atk': h=(KEY(u,(0,-10),(.112,-17),(.6,-15),(1,-12)),hip+KEY(u,(0,24),(.112,31),(.6,28),(1,8)))
    if sch: h=(-17,hip+24)
    c.hose(a,h,15,-1,1.6); c.glove(h[0],h[1],3.8,1.8 if an in('hol','atk') or sch else -1,'offen' if an in('hol','atk') or sch else 'faust')
    g.body(c,hip); sm=5*sin(2*w-1.7) if an=='move' else 1.2*sin(w) if an!='atk' else KEY(u,(0,6),(.3,4),(.6,-4),(1,0)); c.shape(cat([(-13-sm,-4+abs(sm)*.4),(-9,8),(-7,18),(6,18),(9,8),(10-sm*.5,-3),(4-sm*.8,-5),(-4-sm,-3)]),V,None,Vd,(-2,2))
    c.push(3*ni,26+(1.6*sin(2*w-1) if an=='move' else .7*sin(w*2-.8))-4*ni,-.28*ni-(.10*sin(2*w-1.5) if an=='move' else 0)+(.18 if an=='hol' else 0)); zi=-4*sin(2*w-2.2) if an=='move' else 1.2*sin(w-1)
    zi+=4*ni if an=='gag' else KEY(u,(0,-7),(.3,-4),(.6,5),(1,0)) if an=='atk' else 0
    c.shape(cat([(-10,-7),(-12,3),(-9,12),(-14+zi,18-abs(zi)*.5),(-2,15),(7,9),(10,0),(7,-8),(0,-10)]),V,None,Vd,(-2,2)); c.ell(3,0,7,7.6,H('3a2468')); c.ell(2.4,-.6,5.8,5.6,H('f0c8a0'),0,0)
    ba=-4*sin(2*w-2) if an=='move' else 1.2*sin(w-.6); bl=0 if an!='atk' else KEY(u,(0,5),(.4,3),(1,0)); c.shape(cat([(-3,-2),(-3,-9),(1+ba,-16+abs(ba)*.4),(5+ba*.6,-13),(8,-8),(8,-2),(3,-4)]),WHITE,None,H('cfd0dc'),(-1,1.4))
    ey='zu' if .3<ni*(an=='gag') else g.eye; r=2.5*(1.35 if sch or an=='atk' and u<.5 else 1); [c.eye(3.4+s*2.9,1.8,r,(.3,0),ey,1.4) for s in(-1,1)]
    for s in(-1,1): c.shape(cat([(3.4+s*1.0,8.6+bl*.3),(3.4+s*4.8,7.6+bl*.4),(3.4+s*5.6,5.6+bl*.4),(3.4+s*1.2,6.8+bl*.3)],4),WHITE,c.ink*.6)
    if an=='atk' and u<.6: c.ell(4,-4.6,2.4,2.8,H('6b1420'),0,c.ink*.6)
    c.ell(4.4,-2.4,1.9*(1+.3*max(0,ni)),1.5,H('e08a78'),0,c.ink*.7); c.pop(); c.pop()
    if an=='gag' and .3<t<.58: v=ph(t,.3,.58); c.ell(13+2*v,hip+23,1+4*huegel(t,.3,.6),1+4*huegel(t,.3,.6),H('d6f6ff'),0,c.ink*.6)
    a=(5,hip+14+g.y); st=0
    if an=='move': f=schritt(u+.5,8,9); h=(17+f[0]*.6,hip+11+g.y*.5+f[1]*.4); rot=-.10-.018*f[0]; fuss=1
    else: h=(14,hip+12+.4*sin(w*2)); rot=-.10+.03*ni
    if an=='hol': h=(-4,hip+31+sin(w*2)); rot=.95
    if an=='atk': h=(KEY(u,(0,12),(.112,16),(.6,15),(1,14)),hip+KEY(u,(0,32),(.112,30),(.6,25),(1,12))); rot=KEY(u,(0,-.4),(.112,-.75),(.4,-.6),(.7,0),(1,-.1))
    if sch: h=(16,hip+19); rot=-.3+.1*sin(t*90)
    c.push(h[0],h[1],rot); c.line([(0,-22 if an not in('hol','atk') else -17),(0,20)],1.3+c.ink*.5); c.line([(0,-22 if an not in('hol','atk') else -17),(0,20)],1.1,H('a8683a')); zr=1 if an!='atk' else KEY(u,(0,1.5),(.112,1.9),(.6,1.4),(1,1))
    if an=='hol': zr=1.2+.12*sin(w*2)
    if an in('hol','atk') and (an=='hol' or u<.6): c.shape(star(0,23.5,8.5*zr,4*zr,8,w if an=='hol' else u*3),H('d8ffb0'),c.ink*.7)
    c.ell(0,23.5,4.4*zr**.5,4.4*zr**.5,H('7fdc5a'),0,None,H('4a9c3c'),(-.9,1)); c.pop()
    c.hose(a,h,14 if an not in('hol','atk') else 22,-1,1.6); c.glove(h[0],h[1],3.9,.2)
# ---------------------------------------------------------------- Mischungen: alte Zeichnung, neue Bewegung
def alt(f,**x):
    # Die alten Zeichnungen fragen G(an,u,...) oder key(u,...). Beide bekommen hier die neuen Zeiten untergeschoben
    def r(c,an,u,e):
        a={'hol':'atk','flug':'idle','gag':'idle'}.get(an,an); v=u
        if an=='hol': v=x.get('hol',.45)+.012*sin(2*pi*u)
        if an=='atk': kk=Gang('atk',u).k; v=x['atk'](u) if 'atk' in x else (.66 if u<.05 else .70 if u<.3 else .70+.30*ease((u-.3)/.7))
        for gl in{id(z):z for z in(f.__globals__,Q.__dict__,M.__dict__,T2.__dict__)}.values(): gl['G']=lambda a2,u2,*p,**q:Gang(an if a2==a else a2,u,*p,e=e)
        f(c,a,v)
        if an=='atk' and u<.05:
            for b in x.get('bogen',()): c.bogen(*b)
    return r
KN=(H('fff0b4'),H('dcb862'))
# ---------------------------------------------------------------- Liste: Zeichnung, Rahmen (Breite, Hoehe, Fuss x, Fuss y von oben), alter Rahmen, Eigenart, Wolke beim Verschwinden
def wolke(f,R,y,*p): return lambda c,an,u,e: puff(c,(u-.3)/.7,R,y,*p) if an=='die' and u>.3 else f(c,an,u,e)
RAHMEN={'skelett':(216,170,88,140),'bombenschleim':(180,120,90,100),'golem':(220,178,96,150),'kraehen':(230,164,110,126),'geist':(200,150,76,130),'feuerteufel':(210,150,92,130),
 'pilz':(180,132,86,112),'rollmops':(190,110,100,90),'trommelhase':(180,150,84,130),'krake':(240,130,110,110),'suppenhuhn':(190,120,110,100),'irrlicht':(212,140,82,114)}   # mit Platz fuer weite Schlaege
FIG={
 'skelett':(wolke(skelett,16,9),(150,124,58,104),(108,94,42,80),dict(stolz=-.05,lag=.14,wisch=(14,-4),hoch=56)),
 'bombenschleim':(wolke(schleim,26,14,H('dff06a'),H('a9c42e')),(140,112,66,94),(130,90,64,72),dict(bieg=.6,hoch=50,wisch=(0,0))),
 'golem':(wolke(golem,26,18,H('ffd09a'),H('e0a05a')),(166,124,72,112),(142,96,68,86),dict(wucht=1.35,bieg=.7,hoch=60,wisch=(4,-10))),
 'kraehen':(wolke(kraehen,24,26,H('a9bcff'),H('6a82e0')),(180,126,86,98),(156,96,66,86),dict(bieg=0,hoch=60,wisch=(0,0))),
 'geist':(wolke(geist,18,26,H('ffd6ec'),H('eaa0cc')),(140,106,56,96),(120,86,50,80),dict(halt=.55,bieg=.8,lag=.2,hoch=56,wisch=(16,0))),
 'feuerteufel':(wolke(teufel,18,18,H('fff0a0'),H('ecc040')),(150,114,62,102),(112,86,46,78),dict(stolz=-.10,neig=.02,lag=.2,hoch=56,wisch=(14,0))),
 'pilz':(wolke(pilz,18,14),(126,92,60,80),(104,74,48,62),dict(bieg=.8,hoch=44,wisch=(0,0))),
 'rollmops':(wolke(mops,18,17,CR,H('e0b878')),(146,88,70,74),(106,76,58,66),dict(bieg=0,hoch=50,wisch=(16,0))),
 'trommelhase':(wolke(hase,17,24,H('d8eeff'),H('94bce4')),(120,114,52,102),(96,92,42,82),dict(bieg=.7,hoch=66,wisch=(0,-6),lag=.2)),
 'krake':(wolke(krake,24,22,H('ffd0e8'),H('e07ab4')),(166,102,72,90),(146,86,66,76),dict(bieg=.7,hoch=60,wisch=(12,0))),
 'suppenhuhn':(wolke(huhn,18,18,CR,H('e0b878')),(136,92,68,80),(112,74,54,64),dict(bieg=.5,hoch=50,wisch=(0,-8))),
 'irrlicht':(wolke(irrlicht,16,18,H('c8fbff'),H('6fd2de')),(108,92,42,78),(64,76,32,68),dict(bieg=.5,hoch=48,wisch=(12,0))),
}
for n in FIG: FIG[n][3].update(schwung=1,bilder={'hol':6,'hol2':6,'atk2':10,'hol3':6,'atk3':10})
for n,r in RAHMEN.items(): FIG[n]=(FIG[n][0],r,*FIG[n][2:])
KL={'bilder':{'move':16,'idle':12,'hol':4,'atk':8,'hit':6,'die':12,'flug':0,'gag':0}}   # Mischungen sind gross, dafuer weniger Bilder
DI_={'bilder':{'move':16,'idle':12,'hol':4,'atk':8,'hit':6,'die':12,'flug':4,'gag':0}}
FIG.update({
 'diener-1-winzling':(wolke(winzling,11,7),(76,58,36,47),(60,50,28,39),dict(DI_,bieg=.8,hoch=26,ink=1.1,wisch=(9,0))),
 'diener-2-spucker':(wolke(spucker,13,10),(94,64,40,53),(80,56,34,46),dict(DI_,bieg=.7,hoch=32,ink=1.1,wisch=(6,0))),
 'diener-3-brocken':(wolke(brocken,24,16),(140,96,64,80),(124,84,58,70),dict(DI_,bieg=.6,hoch=46,wucht=1.2,ink=1.1,wisch=(3,-7))),
 'diener-4-kracher':(kracher,(92,78,44,66),(80,66,38,56),dict(DI_,bieg=.6,hoch=30,ink=1.1,wisch=(0,0))),
 'beschwoerer':(wolke(beschwoerer,16,12),(128,104,56,90),None,dict(bieg=.7,hoch=52,wisch=(6,0),neig=-.13,bilder={'flug':0})),
 'mix-knochenkoloss':(wolke(alt(M.koloss,bogen=[((-2,40),(38,56),2.0,.1,19,*KN)]),34,40),(216,164,92,150),(188,140,78,128),dict(KL,wucht=1.4,bieg=.6,hoch=92,wisch=(5,-10))),
 'mix-vulkanschleim':(alt(M.vulkan,hol=0,atk=lambda u:u),(160,154,79,138),(146,148,72,132),dict(KL,bieg=.5,hoch=70,wisch=(0,0))),
 'mix-gewitterschwarm':(alt(M.gewitter),(196,120,92,102),(170,112,80,96),dict(KL,dehn=1,bieg=.35,hoch=80,wisch=(18,-4))),
 'mix-geisterritter':(wolke(alt(M.ritter,bogen=[((14,34),(36,34),2.5,-.1,18,H('eaf2f8'),H('a7b9cc'))]),24,34,H('ffd6ec'),H('eaa0cc')),(214,150,84,118),(190,130,72,106),dict(KL,bieg=.6,hoch=84,wisch=(12,0))),
 'mix-sporenbombe':(alt(M.spore,hol=0,atk=lambda u:u),(140,132,68,114),(124,124,60,108),dict(KL,bieg=.6,hoch=70,wisch=(0,0))),
 'mix-drache':(wolke(alt(M.drache),34,40,H('b8f4e8'),H('6ad0c4')),(320,180,138,160),(300,168,128,152),dict(KL,bieg=.5,hoch=110,wisch=(12,0))),
 'mix-abrissbirne':(wolke(alt(T2.abriss),40,34,H('ffd09a'),H('e0a05a')),(196,148,106,120),(172,136,96,112),dict(KL,bieg=.3,hoch=80,wisch=(26,0))),
 'mix-poltergeist':(wolke(alt(T2.polter),34,36,H('ffd6ec'),H('eaa0cc')),(146,132,73,116),(124,114,62,104),dict(KL,dehn=1,bieg=.7,hoch=90,wisch=(0,-8))),
 'mix-strudel':(wolke(alt(T2.strudel),40,32,H('c8fff0'),H('6fd2c8')),(172,122,82,104),(150,110,72,98),dict(KL,bieg=.6,hoch=80,wisch=(10,0))),
 'mix-phoenix':(wolke(alt(T2.phoenix),36,36,H('ffe08a'),H('ff9a3c')),(150,128,75,108),(128,114,64,100),dict(KL,dehn=1,bieg=.4,hoch=70,wisch=(0,14))),
 'mix-discokugel':(wolke(alt(T2.disco),34,32,H('d8f4ff'),H('8fc8e8')),(150,130,74,104),(130,120,65,98),dict(KL,bieg=.5,hoch=80,wisch=(16,0))),
 'mix-geisterschiff':(wolke(alt(T2.schiff),42,44,H('ffd6ec'),H('eaa0cc')),(172,146,76,124),(150,134,66,116),dict(KL,dehn=1,bieg=.5,hoch=100,wisch=(12,0))),
})
FIG['beschwoerer']=FIG['beschwoerer'][:2]+((88,82,40,74),)+FIG['beschwoerer'][3:]
NAMEN+=[('hol2','ausholen-wild',10,False),('atk2','angriff-wild',14,False)]; NAMEN+=[('hol3','ausholen-pointe',10,False),('atk3','angriff-pointe',12,False)]; BILDER.update(hol2=0,atk2=0,hol3=0,atk3=0)
import zauberer; zauberer.dazu(FIG,NAMEN,BILDER,SCHLEIFE)   # rennen, jubeln, ducken, wedeln, werfen, lesen, kosten, stolpern
# ---------------------------------------------------------------- Ansehen und Einbauen
import types
_p=open('paket.py').read(); PK={'Image':Image,'os':os,'np':np}; exec(_p[_p.index('def klein('):_p.index('def faerbe(')],PK); exec(_p[_p.index('def packe('):_p.index('def hol(')],PK)
def fassung(n,an,f,e):
    # uebertriebene Fassung (hol2, atk2) und Schlusspointe (hol3, atk3) benutzen die Bewegung von hol und atk
    if an in WILD: return f,WILD[an],dict(e,wild=1)
    if an in POINTE: return (lambda c,x,u,e_:pointen.P[n](c,f,x,u,e_)),POINTE[an],e
    return f,an,e
def mach(a):
    n,an,i=a; f,gr,alt,e=FIG[n]; m=e.get('bilder',{}).get(an,BILDER[an])
    f,an,e=fassung(n,an,f,e)
    return bild(lambda c,x,u:f(c,x,u,e),gr,an,i,m,e)
def fertig(a):
    # Bild in Spielgroesse mit Aussenrand
    b=PK['klein'](mach(a)); n,an,i=a; e=FIG[n][3]; r=(140,217,115) if n.startswith('diener') else (237,219,255) if n=='beschwoerer' else (219,255,158); b=PK['rand'](b,r,1.4 if n.startswith('diener') else 2) if b.getchannel('A').getextrema()[1]>127 else b
    q=np.asarray(b)[...,3]>8; s=''.join(k for k,v in(('O',q[0].any()),('U',q[-1].any()),('L',q[:,0].any()),('R',q[:,-1].any())) if v)
    if s: print('Rand',n,an,i,s,flush=True)
    return b
def liste(n): return [(an,m) for an,*_ in NAMEN if (m:=FIG[n][3].get('bilder',{}).get(an,BILDER[an]))]
if __name__=='__main__':
    L=[x for x in sys.argv[3:] if x in FIG] or list(FIG); nur=[x for x in sys.argv[3:] if x in BILDER]
    with Pool(4) as p:
        if sys.argv[1]=='probe': # eine Zeile je Bewegung
            n=L[0]; Z=[]; 
            for an,m in liste(n):
                if nur and an not in nur or an=='die' and not nur: continue
                ix=list(range(m)) if m<=12 else [round(j*m/12) for j in range(12)]; Z.append(p.map(fertig,[(n,an,i) for i in ix],1))
            bb=[b.getbbox() for r in Z for b in r]; bb=(min(b[0] for b in bb),min(b[1] for b in bb),max(b[2] for b in bb),max(b[3] for b in bb)); Z=[[b.crop(bb) for b in r] for r in Z]; w,h=Z[0][0].size; o=Image.new('RGB',(w*max(map(len,Z)),h*len(Z)),(196,190,170))
            for y,r in enumerate(Z):
                for x,b in enumerate(r): o.paste(b,(x*w,y*h),b)
            q=min(1,2000/o.width); o.resize((int(o.width*q),int(o.height*q)),Image.LANCZOS).save(sys.argv[2])
        else:
            PK['Z']=Z0=os.path.join(sys.argv[2],''); m=json.load(open(Z0+'uebersicht.json'))
            for n in L:
                g=[]; [g.append((name,fps,loop,p.map(fertig,[(n,an,i) for i in range(FIG[n][3].get('bilder',{}).get(an,BILDER[an]))],1))) for an,name,fps,loop in NAMEN if FIG[n][3].get('bilder',{}).get(an,BILDER[an])]
                f,gr,alt,e=FIG[n]; v=m['figuren/'+n]; r=PK['packe']('figuren/'+n,g,(gr[2],gr[3])); r['faktor']=v['faktor']; r['breit']=alt[0]*2; r['hoch']=alt[3]*2; m['figuren/'+n]=r; print(n,r['speicher_kb'],'KB, vorher',v['speicher_kb'],flush=True)
                json.dump(m,open(Z0+'uebersicht.json','w'),indent=1,ensure_ascii=False)

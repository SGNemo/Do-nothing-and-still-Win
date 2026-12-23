# Rollmops, Trommelhase, Krake, Suppenhuhn und ihre geheimen Mischungen.
# Braucht toon.py, figuren_alt.py, neu.py, mehr.py und paket.py (design/figuren, stil-runde-6/werkstatt-quelltext.zip) im selben Ordner.
# Ansehen: python3 truppen2.py probe <bild.png> [Namen]   Einbauen: python3 truppen2.py packen <Ordner stil/> [Namen]
import sys, os, json, types
from neu import *
from PIL import Image
P1,P2,CR=H('1b8296'),H('0f5666'),H('fff0cc')          # Pullover vom Mops
F1,F2,MA=H('d9a066'),H('a8703c'),H('3a2a2e')          # Mopsfell, Maske
B1,B2=H('a9d8ff'),H('6fa3dc'); RT,RD=H('f0452e'),H('ac2018')
K1_,K2_,K3_=H('ff4fa8'),H('c02474'),H('ffb8dc')       # Krake
U1,U2=H('b8703a'),H('80461e'); GE,GD=H('ffc93a'),H('d8901a'); HO,HD=H('c98a4a'),H('8f5a28')
def funken(c,x,y,r,rot,col=H('ffe04a')): c.shape(star(x,y,r,r*.4,4,rot),col,c.ink*.6)
def mopskopf(c,g,k=0,zunge=True):
    # Mitte des Kopfs ist 0,0. Faltenstirn, Maske, Schielaugen, Unterbiss
    for s in(-1,1): c.shape(cat([(s*9,9),(s*15,12),(s*18,3),(s*14,-1),(s*11,4)],5),MA,None)
    c.shape(cat([(-14,2),(-12,11),(0,14),(12,11),(14,2),(11,-9),(0,-12),(-11,-9)]),F1,None,F2,(-1.8,2))
    c.line(q3((-5,9.5),(0,12),(5,9.5),8),.5,F2); c.line(q3((-3.4,7),(0,8.6),(3.4,7),8),.5,F2)
    c.shape(cat([(-8,-1),(0,2.4),(9,-1),(8,-9),(0,-11),(-7,-9)]),MA,c.ink*.5)
    augen(c,1,3.4,6,5,3.9,g,(.2,0),1.05); c.shape(cat([(-2.6,-1),(1,.8),(4.6,-1),(1,-3.6)],5),INK,c.ink*.5); c.ell(0,-.6,.9,.5,WHITE,0,0)
    if zunge: c.shape(cat([(-1,-6),(4,-6),(5+k,-13),(1.5+k,-15),(-1.6+k,-12)],5),H('ff7a8c'),c.ink*.8,H('d04a64'),(-.6,.8))
    for s in(-1,1): c.shape([(1+s*4-1.2,-6.8),(1+s*4+1.2,-6.8),(1+s*4,-3.6)],WHITE,c.ink*.45)
def mops(c,an,u):
    # zu enger Ringelpulli. Laufen heisst rollen
    if an in('move','atk'):
        n=1 if an=='move' else 2; r=17; y=r+(2.2*abs(sin(2*pi*u*n)) if an=='move' else 0); g=G('idle',u); g.eye='auf' if an=='move' else 'kreuz'; q=1.12 if an=='atk' else 1
        for i in range(3): c.line([(-22-5*i,6+9*i),(-30-7*i-4*sin(2*pi*u),6+9*i)],.9,INK)
        c.push(0,y,0,q,1/q); c.push(0,0,-2*pi*u*n)
        for a in(3.6,4.3): c.push(r*cos(a),r*sin(a),a-pi/2); c.ell(0,2,3,4.2,F1,0,None,F2); c.pop()
        c.line(q3((-r+1,4),(-r-6,9),(-r-3,1),8),1.3,F1)
        c.ell(0,0,r,r,P1,0,None,P2,(-2.4,2.6))
        for a in(-.9,.1): c.shape(el(0,0,r,r,0,10,pi+a-.18,pi+a+.18)+[(-4+1*cos(a),-3)],CR,c.ink*.4)
        c.push(4,3,-.15,.86,.86); mopskopf(c,g,0,an=='move'); c.pop(); c.pop(); c.pop(); return
    g=G(an,u,8,6,2.6); w=g.w; hip=9; wk=.1*sin(w*2)
    c.line(cat([(-13,hip+8),(-20,hip+10),(-21,hip+16),(-16,hip+16),(-17,hip+12)],6)[:26],1.5,F2); legs(c,g,hip,9,2,4,F1,F2,8); g.body(c,hip)
    c.shape(cat([(-13,0),(-17,8),(-13,18),(0,21),(13,18),(17,8),(13,0),(0,-3)]),P1,None,P2,(-2.4,2.4))
    for y,b in((3,15.4),(10,15.6)): c.shape(cat([(-b,y),(0,y-3),(b,y),(b-.4,y+3.2),(0,y+.4),(-b+.4,y+3.2)],5),CR,c.ink*.4)
    c.push(2,24,wk); mopskopf(c,g,1.4*sin(w*2)); c.pop()
    if an=='idle':
        for i in range(3): a=w+i*2.1; funken(c,2+17*cos(a),42+3*sin(a),2.6,a)
    c.pop()
def ohren(c,x,y,l,w,k=0,c1=B1,c2=B2,s0=1):
    for s in(-1,1):
        f=.10*sin(w*2+s)+.5*k; t=(x+s*5*s0-l*sin(f+s*-.16),y+l*cos(f)); m=(x+s*7.4*s0-l*.5*sin(f*.4),y+l*.5)
        if s>0 and k<.3: t=(t[0]+7,t[1]-6)
        c.hose((x+s*4*s0,y),t,l*1.02,-s,3.6*s0,c1); c.line(q3((x+s*4*s0,y+3),m,(lerp(m[0],t[0],.85),lerp(m[1],t[1],.85)),8),1.5*s0,H('ffb8cc'))
def hase(c,an,u):
    # riesige Trommel, Fliege, viel zu grosse Schuhe
    g=G(an,u,10,8,3.6); w=g.w; k=g.k; hip=12; tr=1.2*sin(w*2)
    c.ell(-10,hip+5+g.y,4.4,4.4,WHITE,0,None,H('cfd8e8')); legs(c,g,hip,13,1.7,5.4,GE,GD,4); g.body(c,hip)
    c.shape(cat([(-9,0),(-11,8),(-7,17),(6,17),(10,8),(8,0),(0,-3)]),B1,None,B2,(-1.8,2))
    c.push(-1,24,.08*sin(w)-.1*k); ohren(c,0,8,24,w,-.25*k if an=='atk' else .12*g.arm)
    c.shape(cat([(-11,0),(-9,9),(0,12.4),(10,9),(12,0),(7,-7),(-5,-7)]),B1,None,B2,(-1.8,2)); augen(c,2.4,3.6,4.4,4.6,3.4,g,(.25,0),1.3)
    c.grin(4,-2.4,5,3+2*max(k,0),0,False); [c.shape([(4+s*1.6-1.5,-2.4),(4+s*1.6+1.5,-2.4),(4+s*1.6+1.3,-6),(4+s*1.6-1.3,-6)],WHITE,c.ink*.5) for s in(-1,1)]; nase(c,4.6,-.4,2,1.6,H('ff7a9c'),H('d04a70')); c.pop()
    for s in(-1,1): c.shape([(0,16),(s*6,19),(s*6,13)],RT,c.ink*.8)
    q=1+.05*sin(w*2)+(.12*max(k,0)); c.push(12,6,.12,q,1/q); c.shape(cat([(-9,8),(-10,-6),(0,-10),(12,-6),(12,8)],6),RT,None,RD,(-2,1.6)); [c.line([(x0,6),(x0+4.6,-7)],.7,GE) for x0 in(-8,-2.6,3,8)]
    c.ell(1,8.6,11.4,4.2,CR,0,None,H('d8c090'),(-1,1)); c.shape(cat([(-9.6,-5),(0,-9),(11.8,-5),(11.4,-8),(0,-12),(-9,-8)],5),GE,c.ink*.7); c.pop(); c.pop()
    for s in(-1,1):
        z=(6*sin(w*2+s*1.6) if an!='atk' else (16*max(-k,0)-3*max(k,0))*(1 if s>0 else .8)); a=(3+s*6,hip+13+g.y); h=(12+s*9,hip+21+g.y+z*.7); c.hose(a,h,13,s,1.5); e=(h[0]+3-s*3,h[1]-5+z*.5); c.line([h,e],1,HO); c.ell(e[0],e[1],2.4,2.2,WHITE); c.glove(h[0],h[1],3.6,.3)
    if an=='atk' and k>.2:
        for i in range(4): a=.2+i*.75; c.line([(16+17*cos(a),hip+16+12*sin(a)),(16+25*k*cos(a)+3,hip+16+20*k*sin(a))],.9)
def arme(c,x,y,an,w,k,col=K1_,col2=K2_,n=4,l=20,th=2.6):
    for i in range(n):
        s=-1 if i<n/2 else 1; j=i%(n//2); f=sin(w*2+i*1.5); a=(x+s*(8+3*j),y+2); b=(x+s*(18+8*j+2*f),y+(6 if j else -5)+5*f)
        if an=='atk' and s>0: b=(b[0]+(26 if j==0 else 18)*max(k,0)-6*max(-k,0),b[1]+10*max(-k,0)+(3 if j else 6)*max(k,0))
        p=q3(a,(a[0]+s*7,b[1]-9 if j else b[1]-4),b,14); t=(b[0]+s*3,b[1]+5); p+=q3(b,(b[0]+s*4,b[1]+1),t,6)[1:]
        c.line(p,th+c.ink); c.line(p,th,col); [c.ell(p[q][0],p[q][1]-th*.5,.8,.8,K3_,0,0) for q in(4,8,12)]
def krakenkopf(c,g,k=0,s=1):
    c.push(0,0,.07*sin(g.w)-.12*k,s,s); c.shape(cat([(-12,0),(-18,14),(-16,29),(-3,37),(12,34),(19,22),(16,9),(12,0),(0,-3)]),K1_,None,K2_,(-3,3)); c.shape(cat([(-13,22),(-9,30),(-4,32),(-8,25)],5),K3_,0)
    [c.ell(x,y,r,r*.8,K3_,0,c.ink*.5) for x,y,r in((8,30,2.4),(-13,12,2),(1,32,1.6))]; augen(c,3,16.6,6.4,6.4,4.4,g,(.25,-.05),1.2)
    o=max(k,0); c.ell(5.6,5.4,3.2+1.6*o,3.4+1.4*o,H('6b1420'),0,None); c.ell(5.6,5.4,1.8+1.4*o,1.8+1.2*o,H('38080e'),0,0); c.pop()
def krake(c,an,u):
    # sitzt im Waschzuber, mit Badeente
    g=G(an,u,8,5,4); w=g.w; k=g.k; y=6+g.y*1.2; g.f=[(0,0,0)]*2
    if an=='move':
        for i in(0,1,2,3): x=-15+i*10; f=foot(u+i*.25,5,5); c.line(q3((x,y+3),(x+4,y-1),(x+f[0]*.7,f[1]+1.5),8),2.2+c.ink); c.line(q3((x,y+3),(x+4,y-1),(x+f[0]*.7,f[1]+1.5),8),2.2,K1_)
    c.push(0,y,g.lean*.5,g.sx,g.sy); arme(c,0,14,an,w,k); c.push(0,13); krakenkopf(c,g,k); c.pop()
    c.shape(cat([(-23,15),(-20,0),(0,-4),(20,0),(23,15),(0,11)],7),HO,None,HD,(-3,2)); [c.line([(x*1.1,12.6-abs(x)*-.05),(x*.98,-1.6)],.5,HD) for x in(-13,-5,4,13)]
    for y0,b in((3.4,21.4),(9.6,22.4)): c.shape(cat([(-b,y0+2.4),(0,y0-2),(b,y0+2.4),(b,y0+4.6),(0,y0+.2),(-b,y0+4.6)],5),H('8fb4c8'),c.ink*.6)
    sch=1.2*sin(w*2); [c.ell(x,14.4+sch*(1 if i%2 else -1)-3*(1-(x/22)**2),5,2.6,H('9fe6ff'),0,c.ink*.6) for i,x in enumerate((-17,-9,0,9,17))]
    c.push(-15,18+sch,.12*sin(w*2)); c.shape(cat([(-6,0),(-7,4),(-2,4.4),(4,3.6),(5,0),(0,-2)],5),H('ffe23c'),c.ink*.8,GD,(-.6,.8)); c.ell(3,7,3,3,H('ffe23c'),0,c.ink*.8); c.ell(6.6,6.6,2,.9,H('ff8a2e'),0,c.ink*.6); c.ell(3.8,7.8,.7,.9,INK,0,0); c.pop(); c.pop()
def huhnkopf(c,g,k=0,kamm=RT,kd=RD,leib=U1,ld=U2,topf=True):
    f=1.4*sin(g.w*2)
    c.shape(cat([(-7,-8),(-8,4),(-3,11),(5,11),(9,4),(8,-3),(5,-9)]),leib,None,ld,(-1.4,1.6))
    c.shape(cat([(-6,9),(-9,15+f),(-3,14),(-1,19+f),(3,14),(7,17+f),(7,9),(0,8)],6),kamm,None,kd,(-.8,1))
    if topf: c.push(-7,8,.4); c.pop()
    c.shape(cat([(8,0),(11,-3),(10,-9-f),(6,-8-f),(5,-2)],5),kamm,c.ink*.8,kd,(-.5,.8))
    o=1.4+3.4*abs(k); c.shape([(7,5.6),(19,2.4),(7,1)],GE,None,GD,(0,1)); c.shape([(7,1.4),(15.6,1.6-o),(6,-1-o*.4)],GD); augen(c,2.6,5.6,3.7,4.6,3.5,g,(.2,0),1.15)
def ei(c,x,y,r=5,col=H('fff6e0'),rot=0): c.shape(cat([(x-r*.8,y-r*.4),(x-r*.7,y+r*.5),(x,y+r*1.2),(x+r*.7,y+r*.5),(x+r*.8,y-r*.4),(x,y-r)],7),col,None,H('d8c4a0'),(-.9,1)); c.line([(x-r*.35,y+r*.2),(x-r*.1,y+r*.65)],.5,WHITE)
def huhn(c,an,u):
    # traegt eine Schuerze und legt ueberall Eier
    g=G(an,u,10,9,3.2); w=g.w; k=g.k; hip=12; f=2.4*sin(w*2)
    if an=='atk' and k>0: ei(c,-20-4*k,5+9*(1-k),5.4)
    legs(c,g,hip,13,1.5,4.4,GE,GD,3); g.body(c,hip)
    for i,(x,y) in enumerate(((-24,22),(-27,14),(-22,7))): c.shape(cat([(-10,4+i),(x*.8,y+4+f*.5),(x,y+f*(1-.3*i)),(x*.85,y-4),(-9,-1+i)],5),(U2,RT,U2)[i],None)
    c.shape(cat([(-15,8),(-13,-1),(0,-6),(12,-1),(15,8),(10,18),(0,17),(-9,17)]),U1,None,U2,(-2.8,2.8))
    c.shape(cat([(-2,7),(2,-4.4),(10,-1.6),(14,5),(12,10),(4,9)],6),WHITE,c.ink*.8,H('d9cfe0'),(-1,1)); [c.ell(x,y,1.2,1.2,RT,0,0) for x,y in((3,3),(8,6),(8,1))]
    fl=(9*abs(sin(w*2)) if an=='move' else 13*max(-k,0) if an=='atk' else 2+f*.5); c.shape(cat([(4,11),(-4,14+fl*.3),(-14,11+fl),(-15,6+fl*.8),(-9,4+fl*.3),(-2,5)],6),U1,None,U2,(-1,1.4))
    bob=3*sin(w*2) if an=='move' else 1.2*sin(w*2); c.push(9+bob+3*max(-k,0),22-5*max(-k,0)); huhnkopf(c,g,k if an=='atk' else 0); c.pop(); c.pop()
# ---------------------------------------------------------------- Mischungen
def abriss(c,an,u):
    # Rollmops + Golem: Felskugel mit Mopsgesicht, Moos und Blume
    st,sd=H('f09a44'),H('b8621e'); r=36; roll=an in('move','atk'); n=1 if an!='atk' else 2; g=G(an if not roll else 'idle',u); w=g.w
    if roll:
        for i in range(4): c.line([(-44-4*i,8+17*i),(-56-7*i-4*sin(w),8+17*i)],1.3)
    c.push(0,r*g.sy+(2.4*abs(sin(w)) if roll else 0),g.lean,g.sx,g.sy); c.push(0,0,-2*pi*u*n if roll else .06*sin(w))
    for a in(3.7,4.5,5.3): c.push(r*cos(a),r*sin(a),a-pi/2); c.ell(0,2,5.4,6,F1,0,None,F2); c.pop()
    c.shape(cat([(r*(1+.05*(i%2))*cos(i*2*pi/11),r*(1+.05*(i%2))*sin(i*2*pi/11)) for i in range(11)],6),st,None,sd,(-5,5))
    for p in([(-28,-8),(-20,-2),(-23,8)],[(24,-14),(17,-20),(19,-27)],[(-14,-26),(-6,-22),(-4,-29)]): c.line(p,.9,sd)
    c.shape(cat([(-28,20),(-20,33),(-2,41),(17,35),(28,22),(17,25),(10,18),(0,25),(-10,18),(-18,24)]),H('4fc04a'),None,H('2f8a3a'),(-1.4,2))
    b=(-3+2*sin(w*2),49); c.line([(0,38),b],1,H('2f8a3a')); [c.ell(b[0]+4.2*cos(q*1.257+w),b[1]+4.2*sin(q*1.257+w),2.8,2.8,H('ffb0d8'),0,c.ink*.6) for q in range(5)]; c.ell(b[0],b[1],2.4,2.4,H('ffd83c'),0,c.ink*.6)
    c.shape(cat([(-27,-6),(-16,-15),(4,-17),(24,-13),(29,-4),(22,-7),(4,-11),(-15,-9)],5),P1,None,P2,(-1,1.6))
    c.push(3,3,0,1.45,1.45); mopskopf(c,g,1.4*sin(w*2)); c.pop(); c.pop(); c.pop()
def polter(c,an,u):
    # Trommelhase + Geist: Bettlaken mit Hasenohren, Geschirr fliegt herum
    g=G('idle',u); w=g.w; k=key(u,(0,0),(.45,-1),(.7,1),(1,0)) if an=='atk' else 0; g.eye='kreuz' if an in('hit','die') else 'auf'; y=13+3.4*sin(w); W1,Wd=H('ffbfe0'),H('e07ab4'); q=1+.05*sin(w*2)+.1*k
    def kram(vorn):
        for i in range(5):
            a=w+i*1.257; 
            if (sin(a)<0)!=vorn: continue
            x,z=(40+5*max(k,0))*cos(a),y+30+15*sin(a)+5*sin(w*2+i); c.push(x,z,.5*sin(w*2+i*2))
            if i%5 in(0,3): c.ell(0,0,7.4,7,WHITE,0,None,H('b8c8e0')); c.ell(0,0,4.2,4,H('d6ecff'),0,c.ink*.5)
            elif i==1: c.line([(5,0),(15,2)],1.5,HD); c.shape(cat([(-7,4),(-6,-4),(5,-4),(6,4)],5),H('5a86b8'),None,H('365c88'))
            elif i==2: c.line([(-9,0),(4,0)],1.1,H('b8c8d8')); c.ell(7,0,3.6,2.6,H('dbe6f0'))
            else: c.shape(cat([(-5,5),(-4,-5),(4,-5),(5,5)],5),RT,None,RD); c.line(q3((5,3),(10,0),(4,-3),8),1,RT)
            c.pop()
    kram(False); c.push(0,y,.08*sin(w)-.1*k,1/q,q); ohren(c,2,44,28,w,-.3*k,W1,Wd,1.25)
    bot=[(-21+v*43,(0 if i%2 else 7)+2.6*sin(w*2+i)) for i,v in enumerate(np.linspace(0,1,7))]
    c.shape(cat([(-18,16),(-15,38),(-6,49),(8,49),(17,38),(21,16)]+bot[::-1],7),W1,None,Wd,(-3.6,3.4)); c.shape([(-12,12),(-4,11),(-3,19),(-11,20)],B1,c.ink*.6)
    augen(c,5,34,6.8,6.6,4.6,g,(.2,0),1.25); o=max(k,0); c.ell(6,20.6,5.4+2*o,5+3.4*o,H('6b1420'),0,c.ink*.8); c.ell(6,17.6-2*o,3,1.8,H('ff7a8c'),0,0); [c.shape([(6+s*2-1.8,25+3*o),(6+s*2+1.8,25+3*o),(6+s*2+1.5,20.6+2*o),(6+s*2-1.5,20.6+2*o)],WHITE,c.ink*.5) for s in(-1,1)]; c.pop()
    d=13*(1-max(k,0))+3+4*sin(w*2)*(an!='atk')
    for s in(-1,1): h=(12+s*d,y+20+4*sin(w)); c.hose((s*15,y+24),h,18,-s,1.7); c.ell(h[0],h[1],3.4,9.4,GE,0,None,GD,(-.8,1.4)); c.glove(h[0]+s*3,h[1],4.4,0 if s<0 else pi)
    kram(True)
def strudel(c,an,u):
    # Krake + Pilz: Krake mit Pilzhut mitten im Wasserwirbel
    g=G(an if an!='move' else 'idle',u); w=g.w; k=g.k; W=(H('3fd0c8'),H('8ff0dc'),H('2296a8'))
    for i,(a,b) in enumerate(((46,17),(36,13),(26,9.4))): c.ell(0,14,a+1.6*sin(w+i),b,W[i%3],0,None if i==0 else c.ink*.5)
    for i in range(6): a=-w+i*1.047; r=1-.09*(i%3); c.line([(42*r*cos(a+d),14+15*r*sin(a+d)) for d in np.linspace(0,.7,8)],1.1,WHITE)
    c.push(0,14,g.lean*.4,g.sx,g.sy); arme(c,0,2,an,w,k,n=6,l=22,th=3); krakenkopf(c,g,k,1.2)
    c.push(-2,34,.1*sin(w*2+.6)-.1*k); c.shape(cat([(-31,-3),(-29,9),(-16,22),(2,26),(20,21),(32,8),(32,-3),(14,-3),(-12,-3)]),H('8ddc3a'),None,H('569a1c'),(-3.6,3.4)); [c.ell(x_,y_,r,r*.8,H('f4ffd0'),0,c.ink*.6) for x_,y_,r in((-18,9,5),(0,17,5.6),(18,8.4,4.8),(1,4,3))]; c.pop(); c.pop()
    for i in range(3): a=w+i*2.09; c.ell(33*cos(a),6+5*sin(a),2.6,2.6,H('d8fff4'),0,c.ink*.7)
def phoenix(c,an,u):
    # Suppenhuhn + Feuerteufel: Feuerhuhn mit Schnurrbart
    g=G('idle',u); w=g.w; k=key(u,(0,0),(.45,-1),(.7,1),(1,0)) if an=='atk' else 0; g.eye='kreuz' if an in('hit','die') else 'auf'; f=sin(w*2); y=34+3*f; O1,O2,Y=H('ff7a1e'),H('c8400e'),H('ffe23c')
    if an=='atk' and k>0: ei(c,-4,y-18-12*k,7,H('ffb03a')); c.shape(cat([(-8,y-14-12*k),(-6,y-4-12*k),(0,y-8-10*k),(4,y-3-12*k),(5,y-14-12*k)],5),Y,c.ink*.6)
    c.push(0,y,.12*k-.05,1,1)
    for i,l in enumerate((40,48,38)): a=2.75+i*.36+.08*sin(w*2+i); t=(l*cos(a),l*sin(a)+4); c.shape(cat([(-10,4),(t[0]*.6-2,t[1]*.6+6),t,(t[0]*.6+2,t[1]*.6-6),(-10,-5)],6),(O2,RT,O1)[i],None); c.ell(t[0]*.86,t[1]*.86,4,3.4,Y,a,c.ink*.6)
    def fl(s): c.shape(cat([(s*4,6),(s*16,16+22*f),(s*30,16+27*f),(s*42,8+32*f),(s*35,3+20*f),(s*36,-5+18*f),(s*25,-3+12*f),(s*24,-10+9*f),(s*8,-6)],6),RT if s<0 else O1,None,O2,(-1.6,2.6)); c.shape(cat([(s*8,3),(s*19,10+17*f),(s*29,9+21*f),(s*22,1+12*f),(s*10,-2)],5),Y,0)
    fl(-1); c.shape(cat([(-17,7),(-14,-6),(0,-12),(14,-6),(17,7),(10,18),(-9,16)]),O1,None,O2,(-3,3)); c.shape(cat([(-3,-9),(-6,2),(0,9),(5,3),(10,8),(12,-4),(5,-10)],6),Y,0)
    for s in(-1,1): c.line([(s*4,-11),(s*4-3,-19+f)],1.2,GE); [c.line([(s*4-3,-19+f),(s*4-3+q,-22.4+f)],.8,GE) for q in(-3,0,3)]
    fl(1); c.push(12,23,.1*k,1.25,1.25); huhnkopf(c,g,max(k,0),Y,GD,O1,O2)
    zz=1.4*f
    for s in(-1,1): c.shape(cat([(12,1),(12+s*4,1.4),(12+s*8,-1.6+zz),(12+s*11,2.6+zz),(12+s*7.6,3+zz*.5-6),(12+s*4,-2.4),(12,-1.6)],5),H('8a3f1c'),c.ink*.7)
    c.pop(); c.pop()
def disco(c,an,u):
    # Rollmops + Trommelhase: Spiegelkugel mit Hasenohren
    g=G(an if an!='move' else 'idle',u); w=g.w; r=27; roll=an in('move','atk'); y=r+3+(5*abs(sin(w)) if roll else 0); T_=(H('24a8c0'),B1,H('ff6ab8'),WHITE,H('5ad0e0'),GE)
    for i in range(6): a=w*.5+i*1.047; c.push(0,y,a); c.shape([(r+4,-1.4),(r+17+4*sin(w*2+i*2),-5),(r+17+4*sin(w*2+i*2),5),(r+4,1.4)],T_[(i*2+2)%6],c.ink*.6); c.pop()
    c.push(0,y,g.lean*.4,g.sx,g.sy); ohren(c,0,r-2,27,w,.18*sin(w)-.3*k_(g),B1,B2,1.2); c.ell(0,0,r,r,B1,0,None)
    ph=u*2 if roll else u; rows=np.linspace(-pi/2,pi/2,8)
    for a,(q0,q1) in enumerate(zip(rows,rows[1:])):
        for i in range(8):
            l0=-pi/2+((i+ph*4)%8)*pi/8; l1=min(l0+pi/8,pi/2); P=lambda q,l:((r-.6)*cos(q)*sin(l),(r-.6)*sin(q))
            c.shape([P(q0,l0),P(q0,l1),P(q1,l1),P(q1,l0)],T_[(a*3+int(i-ph*0)*5+int(4*u)*(a%2))%6],.35)
    c.push(1,-2,.12*sin(w),1.15,1.15); mopskopf(c,g,1.4*sin(w*2)); c.shape(cat([(-11,1),(-11,8),(-1,8.6),(1,5),(3,8.6),(12,8),(12,1),(5,0),(1,4),(-3,0)],5),H('ff4fa8'),None,K2_,(-1,1)); c.line([(-8,6.4),(-5,3)],.7,WHITE); c.line([(5,6.4),(8,3)],.7,WHITE); c.pop(); c.pop()
    for i in range(3): a=2+i*1.9+w; funken(c,(r+3)*cos(i*2.2+1),y+(r+3)*sin(i*2.2+1),4+2.4*sin(w*2+i*2),a,WHITE)
def k_(g): return max(g.k,0)
def schiff(c,an,u):
    # Krake + Geist: Segelschiff mit Bettlaken als Segel, Kapitaen Krake
    g=G('idle',u); w=g.w; k=key(u,(0,0),(.45,-1),(.7,1),(1,0)) if an=='atk' else 0; g.eye='kreuz' if an in('hit','die') else 'auf'; y=12+3*sin(w); W1,Wd=H('ffbfe0'),H('e07ab4'); b=2.4*sin(w*2)
    c.push(0,y,.06*sin(w)-.05*k)
    c.line([(-12,16),(-12,92)],2,HD); c.line([(17,16),(17,72)],1.7,HD); c.shape(cat([(-12,92),(-26,95+b),(-34,90-b),(-26,86+b),(-12,85)],5),RT,None,RD)
    c.shape(cat([(-31,80),(-12,83),(9,80),(15+b,62),(9,42),(-10,46),(-31,41),(-25+b,60)],6),W1,None,Wd,(-3.4,3)); c.shape([(-26,48),(-18,48),(-17,56),(-25,57)],GE,c.ink*.6)
    augen(c,-6,66,7,6.8,4.8,g,(.25,0),1.2); o=max(k,0); c.ell(-4,53,4.6+2*o,3.6+2.6*o,H('6b1420'),0,c.ink*.8)
    c.push(24,24,0,.72,.72); krakenkopf(c,g,k); c.push(0,35,.12); c.shape(cat([(-20,0),(-14,9),(0,14),(15,9),(21,0),(0,4)],6),H('2a4a9c'),None,H('18306c'),(-1,1.6)); c.ell(1,7.4,2.6,2.6,GE,0,c.ink*.7); c.pop(); c.pop()
    c.shape(cat([(-44,33),(-38,10),(-24,0),(22,0),(38,10),(52,29),(30,24),(-24,24)],7),HO,None,HD,(-4,3.4)); c.line([(-37,17),(41,17)],.8,HD); c.shape([(44,26),(66,34),(45,31)],HO,c.ink*.8)
    for x in(-24,-5,14): c.ell(x,11,5,5,H('3a2a2e')); c.shape([(x-2.6,9),(x-3+0,3-4*o),(x+3.4,3-4*o),(x+2.6,9)],H('5a6478'),c.ink*.8); 
    if o>.2: [c.ell(x,-3-9*o,4+4*o,4+3*o,CREAM,0,None,H('d8c7a4')) for x in(-24,-5,14)]
    arme(c,30,16,an,w,0,n=2,th=2.2); c.pop()
    for i in range(5): x=-34+i*17; c.ell(x,5+2*sin(w*2+i*1.4),11,5,H('bfe6ff') if i%2 else H('e6f6ff'),0,c.ink*.8)
PU=lambda f,a=18,b=18,x='fff0cc',y='e0b878':tod(f,a,b,H(x),H(y))
# Breite, Hoehe, Fusspunkt x und y von oben, Groesse im Spiel
FIG2={'rollmops':(PU(mops,18,17),106,76,58,66,1.1),'trommelhase':(PU(hase,17,24,'d8eeff','94bce4'),96,92,42,82,1.08),'krake':(PU(krake,24,22,'ffd0e8','e07ab4'),146,86,66,76,1.08),'suppenhuhn':(PU(huhn,18,18),112,74,54,64,1.1),
 'mix-abrissbirne':(PU(abriss,40,34,'ffd09a','e0a05a'),172,136,96,112,1.15),'mix-poltergeist':(PU(polter,34,36,'ffd6ec','eaa0cc'),124,114,62,104,1.15),'mix-strudel':(PU(strudel,40,32,'c8fff0','6fd2c8'),150,110,72,98,1.2),
 'mix-phoenix':(PU(phoenix,36,36,'ffe08a','ff9a3c'),128,114,64,100,1.15),'mix-discokugel':(PU(disco,34,32,'d8f4ff','8fc8e8'),130,120,65,98,1.1),'mix-geisterschiff':(PU(schiff,42,44,'ffd6ec','eaa0cc'),150,134,66,116,1.2)}
AN2=[('laufen',14,True,'move'),('warten',10,True,'idle'),('angriff',17,False,'atk'),('getroffen',36,False,'hit'),('sterben',18,False,'die')]
src=open(os.path.join('.','paket.py')).read()
def bild(f,w,h,ox,oy,an,u): c=T(w,h,ox,oy,1.25); c.dk=False; f(c,an,u); return c.out()
def job2(a):
    n,Z0=a; f,w,h,ox,oy,fak=FIG2[n]; ns={'Image':Image,'os':os,'np':np,'Z':Z0}; exec(src[src.index('def klein('):src.index('def faerbe(')],ns); exec(src[src.index('def packe('):src.index('def hol(')],ns); G_=[]
    for name,fps,loop,an in AN2:
        L=[]
        for i in range(12):
            b=ns['klein'](bild(f,w,h,ox,oy,an,i/12 if loop else i/11)); b=ns['rand'](b,(219,255,158),2) if b.getchannel('A').getextrema()[1]>127 else Image.new('RGBA',b.size); q=np.asarray(b)[...,3]>8
            if q[0].any() or q[-1].any() or q[:,0].any() or q[:,-1].any(): print('Rand',n,an,i,q[0].any(),q[-1].any(),q[:,0].any(),q[:,-1].any())
            L.append(b)
        G_.append((name,fps,loop,L))
    e=ns['packe']('figuren/'+n,G_,(ox,oy)); e['faktor']=fak; return 'figuren/'+n,e
def reihe(n): f,w,h,ox,oy,_=FIG2[n]; return [bild(f,w,h,ox,oy,an,u) for an,u in(('move',.1),('move',.4),('idle',.15),('atk',.4),('atk',.68),('hit',.5))]
if __name__=='__main__':
    L=sys.argv[3:] or list(FIG2)
    with Pool(4) as p:
        if sys.argv[1]=='probe':
            R=p.map(reihe,L,1); z=.5; W=int(max(sum(b.width for b in r) for r in R)*z); o=Image.new('RGB',(W,int(sum(r[0].height for r in R)*z)),(150,150,146)); y=0
            for r in R:
                x=0
                for b in r: b=b.resize((int(b.width*z),int(b.height*z)),Image.LANCZOS); o.paste(b,(x,y),b); x+=b.width
                y+=b.height
            o.save(sys.argv[2])
        else:
            Z0=sys.argv[2]; R=dict(p.map(job2,[(n,Z0) for n in L],1)); m=json.load(open(Z0+'uebersicht.json')); m.update(R); json.dump(m,open(Z0+'uebersicht.json','w'),indent=1,ensure_ascii=False); print({k:v['speicher_kb'] for k,v in R.items()})
        if sys.argv[1]=='packen' and not sys.argv[3:]: # Eier, die im Feld liegen
            for n,col in(('ei','fff6e0'),('ei-feuer','ffb03a')):
                c=T(24,26,12,20,1.25)
                if n=='ei-feuer': c.shape(cat([(-7,0),(-9,8),(-5,11),(-3,16),(0,12),(4,17),(6,10),(9,7),(7,0),(0,-3)]),H('ff7a1e'),None,H('c8400e'),(-1,1))
                ei(c,0,5,6.4,H(col)); c.ell(2.4,8,1,.8,H('d8a878'),0,0); b=c.out(); b=b.convert('RGBa').resize((b.width//2,b.height//2),Image.BOX).convert('RGBA'); b.save(Z0+f'landschaft/{n}.png',optimize=True)

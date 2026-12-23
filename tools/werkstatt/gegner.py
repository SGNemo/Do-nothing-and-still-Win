# Alle normalen Gegner der drei Welten, gezeichnet in Posen statt in Schwingungen: ausholen, Wischbild, Treffer, Nachschwingen,
# dazu je Gegner ein eigener Abgang ("witz"). Die Auferstandenen sind dieselben Zeichnungen in bunt.
# Braucht toon.py im selben Ordner oder im PYTHONPATH.
#   python3 gegner.py <Ordner stil/>            alles packen
#   python3 gegner.py <Ordner stil/> kaktus ... nur diese
#   python3 gegner.py bogen <bild.png> <Figur>  Probebogen, eine Zeile je Bewegung
import sys,os,json
sys.path[:0]=[os.path.join(os.path.dirname(os.path.abspath(__file__)),'figuren')]
from toon import *
from types import SimpleNamespace as NS
RED=H('ff2f1e')
GRAU=dict(K1=H('2c2830'),K0=H('151217'),M1=H('8c8890'),M2=H('5e5a64'),L1=H('e9e5df'),L2=H('a9a5a6'),lieb=False)
def farben(*f): return dict(zip(('K1','K0','M1','M2','L1','L2'),f),lieb=True)

# ---------------------------------------------------------------- Zeichenflaeche
class Z(T):
    # wie T, dazu Farben der Figur, dickere Tusche auf der Schattenseite und eine Haltungslinie (biegt alles ueber der Huefte)
    def __init__(s,w,h,ox,oy,ink,pal): super().__init__(w,h,ox,oy,ink); s.__dict__.update(pal); s.kr=0; s.y0=0; s.x0=0; s.dk=True
    def P(s,p):
        a,b,c,d,e,f=s.M[-1]; k=S*SS; r=[]
        for x,y in p:
            X,Y=a*x+b*y+e,c*x+d*y+f
            if s.kr and Y>s.y0:
                v=(Y-s.y0)*s.kr; X-=s.x0; X,Y=s.x0+(1-cos(v))/s.kr+X*cos(v),s.y0+sin(v)/s.kr-X*sin(v)
            r.append(((X+s.ox)*k,(s.oy-Y)*k))
        return r
    def shape(s,p,c,ink=None,shade=None,off=(-1.6,2.2)):
        w=s.ink if ink is None else ink
        if w>.5: k=S*SS; q=[(x+w*.42*k,y+w*.5*k) for x,y in s.P(p)]; s.d.line(q+q[:2],fill=INK+(255,),width=int(w*2*k),joint='curve')
        super().shape(p,c,ink,shade,off)
    def biege(s,k,y0,x0=0): s.kr,s.y0,s.x0=k,y0,x0
    def glove(s,x,y,r=3.6,a=0,m='faust'):
        if m=='zeig': s.push(x,y,a); s.ell(r*1.5,r*.15,r*1.0,r*.36,WHITE); s.pop()
        super().glove(x,y,r,a,'offen' if m=='offen' else 'faust')

# ---------------------------------------------------------------- Posen
VOR=dict(x=0,y=0,lean=0,sq=1,bieg=0,fl=(-4,0,0),fr=(4,0,0),hl=(-12,16),hr=(12,16),al=-1,ar=0,ml='faust',mr='faust',auge='boese',mund='zaehne',auf=0,look=(.3,-.05),w=0)
def mix(a,b,t):
    if isinstance(a,(int,float)) and isinstance(b,(int,float)): return lerp(a,b,t)
    if isinstance(a,tuple) and len(a)==len(b): return tuple(lerp(p,q,t) for p,q in zip(a,b))
    return a if t<.5 else b
def pose(*d,**k):
    r={}; [r.update(q) for q in d]; r.update(k); return r
def folge(u,grund,*ks):
    # Schluesselposen: (Zeit, {Abweichungen}[, 'hart']). hart: springt am Ende hinein statt weich zu gleiten. Was fehlt, kommt aus grund.
    V=[(t,{**grund,**d},(r[0] if r else '')) for t,d,*r in ks]
    if u<=V[0][0]: return V[0][1]
    for (a,A,_),(b,B,h) in zip(V,V[1:]):
        if u<=b:
            t=(u-a)/(b-a); t=ease(t) if h=='' else t**3 if h=='hart' else 1-(1-t)**3
            return {k:mix(A[k],B[k],t) if k in B else A[k] for k in A}|{k:B[k] for k in B if k not in A}
    return V[-1][1]
def geh(u,L,h,b,lean=-.06,sp=0):
    # Schritt mit Einfedern: Ferse auf, tief, vorbei, hoch
    w=2*pi*u; q=sin(2*w-.5); return dict(fl=foot(u,L,h),fr=foot(u+.5,L,h),y=b*(.5+.5*q)-b*.35,sq=1+.075*q,lean=lean,w=w)
def an(p,hip,x,y):
    # Punkt am Koerper in Figurkoordinaten, fuer Schultern
    X,Y=x/sqrt(p.sq),y*p.sq; return (p.x+X*cos(p.lean)-Y*sin(p.lean),hip+p.y+X*sin(p.lean)+Y*cos(p.lean))
def koerper(c,p,hip): c.push(p.x,hip+p.y,p.lean,1/sqrt(p.sq),p.sq)
def beine(c,p,hip,L,w,r,sp,col,dk,wer=(0,1)):
    for i in wer:
        f=(p.fl,p.fr)[i]; a=(p.x+(-sp,sp)[i]*.6,hip+p.y+1); b=(f[0]+(-1,1)[i],f[1]+r*.8); c.hose(a,b,L,1,w); c.shoe(b[0],f[1],f[2],r,col,dk)
def arm(c,a,h,L,s,w,r,g=0,m='faust'): c.hose(a,h,max(L,hypot(h[0]-a[0],h[1]-a[1])),s,w); c.glove(h[0],h[1],r,g,m)
def zitter(u,k,f=9): return k*sin(u*2*pi*f)

# ---------------------------------------------------------------- Gesicht
def augen(c,p,x,y,d,r):
    for s in(-1,1):
        X=x+s*d; m=p.auge
        if m=='kreuz':
            c.ell(X,y,r*1.08,r*1.12,WHITE,0,c.ink*.7)
            for q in(1,-1): c.line([(X-r*.55,y-r*.6*q),(X+r*.55,y+r*.6*q)],max(.5,r*.17))
        elif m=='zu': c.line(el(X,y-r*.2,r*.95,r*.7,0,12,0,pi),max(.6,r*.2),c.L1 if c.dk else INK)
        elif m in('weit','glotz'):
            t=1.22 if m=='weit' else 1.45; e=0 if m=='weit' else r*1.15
            if e: c.shape([(X-r*.6,y-r*.5),(X+e,y+e*.5-r*.9),(X+e,y+e*.5+r*.9),(X-r*.6,y+r*.7)],WHITE)
            c.ell(X+e,y+e*.5+r*.2,r*t*(1.08 if s<0 else .9),r*t*1.12*(1.08 if s<0 else .9),WHITE,0,c.ink*.8); c.ell(X+e+p.look[0]*r*.6,y+e*.5+r*.2+p.look[1]*r,r*.42,r*.5,INK if c.lieb else RED,0,0)
            if not c.lieb: c.ell(X+e+p.look[0]*r*.6,y+e*.5+r*.2+p.look[1]*r,r*.17,r*.22,INK,0,0)
        elif c.lieb: c.eye(X,y,r*(1.25 if s<0 else .95),p.look,'auf',1.2)
        else:
            lx,ly=p.look; c.ell(X,y,r,r*1.15,WHITE,0,c.ink*.75); c.ell(X+lx*r,y+ly*r,r*.58,r*.68,RED,0,0); c.ell(X+lx*r+.1,y+ly*r,r*.22,r*.3,INK,0,0)
            c.shape([(X-r*1.12,y+r*(.62-.5*s)),(X+r*1.12,y+r*(.62+.5*s)),(X+r*.9,y+r*1.5),(X-r*.9,y+r*1.5)],c.K1 if c.dk else c.L1,0); c.line([(X-r*1.2,y+r*(.62-.55*s)),(X+r*1.2,y+r*(.62+.55*s))],max(1.1,r*.26),c.L1 if c.dk else INK)
def mund(c,p,x,y,w,h,n=4):
    m=p.mund; h*=1+p.auf
    if m=='zaehne':
        c.shape(cat([(x-w,y+1.4),(x,y),(x+w,y+2),(x+w*.72,y-h),(x-w*.6,y-h)],5),WHITE,c.ink*.75); [c.line([(q,y+.6),(q,y-h)],.4) for q in np.linspace(x-w*.6,x+w*.65,n)]; c.line([(x-w*.75,y-h*.45),(x+w*.8,y-h*.4)],.4)
    elif m=='schrei':   # aufgerissen, oben und unten Zaehne
        q=cat([(x-w*.8,y+1),(x,y+2.4),(x+w*.9,y+1.4),(x+w*.8,y-h*1.5),(x,y-h*1.9),(x-w*.7,y-h*1.4)],6); c.shape(q,WHITE,c.ink*.75); c.shape(cat([(x-w*.6,y-h*.25),(x+w*.7,y-h*.15),(x+w*.55,y-h*1.25),(x-w*.5,y-h*1.2)],6),INK,0); c.ell(x+w*.1,y-h*1.1,w*.34,h*.24,c.M1,0,0)
    elif m=='o': c.ell(x,y-h*.4,w*.42,h*.62,INK,0,c.ink*.6); c.line(el(x,y-h*.4,w*.42,h*.62),.5,c.L1)
    elif m=='zunge':
        c.line([(x-w*.8,y-h*.2),(x-w*.4,y-h*.5),(x,y-h*.2),(x+w*.4,y-h*.5),(x+w*.8,y-h*.2)],.8,c.L1 if c.dk else INK); c.shape(cat([(x+w*.1,y-h*.3),(x+w*.7,y-h*.35),(x+w*.85,y-h*1.5),(x+w*.45,y-h*1.8),(x+w*.12,y-h*1.4)],5),c.L2 if not c.lieb else H('ff8a9a'),c.ink*.7)
    elif m=='welle': c.line([(x+w*q,y-h*.4+h*.25*(-1)**i) for i,q in enumerate(np.linspace(-.8,.8,7))],.8,c.L1 if c.dk else INK)

# ---------------------------------------------------------------- Wischbilder, Wolken, Zeichen
def wisch(c,x,y,R,a0,a1,d,ry=1,col=None):
    # Sichel von a0 (duenn, alt) nach a1 (dick, jetzt), mit ausgefransten Tuschestreifen
    t=np.linspace(0,1,20); P1=[(x+R*cos(lerp(a0,a1,q)),y+R*ry*sin(lerp(a0,a1,q))) for q in t]; P2=[(x+(R-d*q**.8)*cos(lerp(a0,a1,q)),y+(R-d*q**.8)*ry*sin(lerp(a0,a1,q))) for q in t[::-1]]
    c.shape(P1+P2,col or WHITE,c.ink*.9,c.L2,(-.9,1.2))
    for r,a,b in((.32,.35,.95),(.62,.5,.98)): c.line([(x+(R-d*r)*cos(lerp(a0,a1,q)),y+(R-d*r)*ry*sin(lerp(a0,a1,q))) for q in np.linspace(a,b,10)],.45)
def tempo(c,x,y,L,n=3,d=5,w=.6):
    for i in range(n): c.line([(x-L*(1,.7,.85,.6)[i%4],y+i*d),(x,y+i*d)],w)
def krach(c,x,y,r,n=7,rot=.2): c.shape(star(x,y,r,r*.45,n,rot),WHITE); c.shape(star(x,y,r*.5,r*.24,n,rot),c.L2,0)
def spritz(c,x,y,r,n=6,a0=.2,a1=2.9):
    for i in range(n): a=lerp(a0,a1,i/(n-1)); c.line([(x+r*.7*cos(a),y+r*.7*sin(a)),(x+r*(1.15 if i%2 else 1)*cos(a),y+r*(1.15 if i%2 else 1)*sin(a))],.75)
def wolke(c,u,R,y,rest=None):
    # Abgang: Wolke in Trickfilm-Zeichnung, ein Ding bleibt einen Moment uebrig und faellt
    if rest is not None and u<.92: rest(c,u)
    q=max(1,R/17); c.push(0,0,0,q,q); puff(c,u,R/q,y/q,WHITE,H('b8b4b6')); c.pop()

# ================================================================ Friedhof
def teufel(c,p):
    hip=10; t=p.tail; c.biege(p.bieg,hip+p.y,p.x); b=an(p,hip,-6,3)
    q=q3(b,(b[0]-13,b[1]-6+t),(b[0]-13,b[1]+9+t*1.6),14); c.line(q,1.5); e=q[-1]; c.push(e[0],e[1],.5+t*.04); c.shape([(-3.6,-1),(3.6,-1),(0,6)],c.K1,c.ink*.8); c.pop()
    if p.h_hinten: hammer(c,p)
    arm(c,an(p,hip,-5,11),p.hl,11,-1,1.5,3.5,p.al,p.ml); beine(c,p,hip,11,1.7,4,3,c.M1,c.M2)
    koerper(c,p,hip); c.shape(cat([(-7.6,0),(-9,8),(-3,14),(3,14),(9,8),(7.6,0),(0,-2.6)]),c.K1,None,c.K0,(-1.6,1)); c.shape(cat([(-3,1),(-4,7),(1,10),(6,7),(5,1),(1,-1)]),c.M2,0)
    c.push(p.kx,19+p.ky,p.kl); o=p.ohr
    for s in(-1,1): c.shape(cat([(s*4,7),(s*9,9),(s*(15+o*.5),19-o*1.2),(s*(12+o*.3),7-o*.3),(s*9,2)],6),c.K1); c.line([(s*9.6,8.4),(s*(13.4+o*.4),15.4-o)],.6,c.M1)
    c.shape(cat([(-12,1),(-9,10),(0,12.6),(10,10),(13,1),(7,-9),(-5,-9)]),c.K1,None,c.K0,(-2,2)); c.shape(cat([(-7.4,1),(-6,7),(0,6),(3,4),(6,6),(11.4,7),(12.4,1),(7.4,-8),(-4,-8)]),c.L1,0,c.L2,(-1.2,1.2)); c.dk=False
    augen(c,p,3.2,2,4.3,3.6); mund(c,p,3.2,-3.4,7,3.4,4); c.dk=True; c.pop(); c.pop()
    if not p.h_hinten: hammer(c,p)
    if p.hr: arm(c,an(p,hip,6,11),p.hr,11,-1,1.5,3.7,p.ar,p.mr)
def hammer(c,p):
    if p.hr and p.hammer: c.push(p.hr[0],p.hr[1],p.ha); c.shape([(-4,-1.3),(13*p.hs,-1.3),(13*p.hs,1.3),(-4,1.3)],c.M1); c.shape(cat([(11*p.hs,-7),(20*p.hs+1,-7.4),(20*p.hs+1,7.4),(11*p.hs,7)],5),c.L2,None,c.M1,(-1.4,1.4)); c.shape([(12*p.hs,-5),(14*p.hs,-5),(14*p.hs,5),(12*p.hs,5)],c.L1,0); c.pop()
TE=pose(VOR,hl=(-13,20),hr=(12,20),ha=1.0,hs=1,hammer=1,h_hinten=False,tail=0,kx=0,ky=0,kl=0,ohr=0)
def teufel_an(c,an_,u):
    w=2*pi*u; f=lambda **k: teufel(c,NS(**pose(TE,k)))
    if an_=='laufen':   # hopst tueckisch, Hammer wippt auf der Schulter
        g=geh(u,12,9,5,-.12); f(**g,hl=(-14-5*sin(w),19+g['y']+3*cos(w)),hr=(17+4*sin(w),20+g['y']-2*sin(w)),ha=1.25+.3*sin(2*w-1.2),kl=.08*sin(2*w-1),ky=1.2*sin(2*w-1.2),tail=5*sin(2*w-1.6),ohr=2*sin(2*w-1.8),bieg=.006)
    elif an_=='warten': # laesst den Hammer in die Hand klatschen und grinst
        k=abs(sin(w)); f(sq=1+.05*sin(2*w-.4),hl=(12,15),ml='offen',al=1.2,hr=(7-1*k,18+5*k),ha=-.1+1.1*k,kl=-.05,ky=.8*sin(2*w-1),tail=4*sin(2*w-1),fl=(-6,0,0),fr=(6,0,0))
    elif an_=='ausholen': # ganz hinten, ein Bein hoch
        z=.05*sin(2*w); f(x=-4,y=1,sq=.86,lean=.34+z,bieg=-.012,fl=(-7,0,0),fr=(7,8+2*sin(w),.7),hl=(13,25),ml='zeig',al=.3,hr=(-17,31+sin(2*w)),ha=2.95+z*2,h_hinten=True,kl=-.32,tail=-4,look=(.5,0),auf=.3)
    elif an_=='angriff':
        K=[dict(x=6,y=3,sq=1.28,lean=-.55,bieg=.014,fl=(-14,4,-.9),fr=(6,0,0),hl=(-14,24),hr=(20,22),ha=-.7,hs=1.25,mund='schrei',tail=8,ohr=5),
           dict(x=8,y=-3,sq=.66,lean=-.42,bieg=.02,fl=(-12,2,-.6),fr=(9,0,0),hl=(-12,22),hr=(22,9),ha=-.75,mund='schrei',tail=10,ohr=9,ky=-3),
           dict(x=7,y=-2,sq=.8,lean=-.36,bieg=.016,fl=(-11,0,0),fr=(9,0,0),hl=(-12,17),hr=(22,10),ha=-.62,tail=2,ohr=3,ky=-1),
           dict(x=5,y=0,sq=1.12,lean=-.2,fl=(-9,0,0),fr=(8,0,0),hl=(-12,15),hr=(19,12),ha=-.4,tail=-4,ohr=-2,ky=1),
           dict(x=2,sq=1.04,lean=-.08,hr=(14,16),ha=.3,hl=(-12,17)),dict()]
        i=int(u*5.999); 
        if i==0: wisch(c,3,20,39,2.75,-.5,20)
        f(**K[i])
        if i in(1,2): spritz(c,36,1,9+3*i,6)
    elif an_=='getroffen':
        K=folge(u,TE,(0,dict(sq=.62,lean=.3,auge='glotz',mund='o',ohr=9,kl=.3,hl=(-16,25),hr=(15,27),ha=.4,tail=9,x=-3)),(.35,dict(sq=1.18,lean=.22,auge='glotz',mund='o',y=4,fl=(-8,5,.4),fr=(7,3,-.4),ohr=-3,hl=(-17,30),hr=(16,30),ha=1.4,x=-3)),(1,dict(sq=.95,auge='kreuz',mund='welle',lean=.08))); teufel(c,NS(**K))
    elif an_=='ko':     # alle viere von sich, Zunge raus
        s=sin(w); f(sq=1.05,auge='kreuz',mund='zunge',fl=(-10,3+3*s,.7),fr=(10,3-3*s,-.7),hl=(-17,27-4*s),ml='offen',al=2.4,hr=(17,27+4*s),mr='offen',ar=.8,hammer=0,ohr=6+3*s,tail=6*s,kl=.12*s)
    elif an_=='witz':   # der eigene Hammer faellt ihm auf den Kopf, er wird zur Ziehharmonika
        if u<.30: q=u/.30; hy=60-6*q; c.push(4+0*q,hy+16*sin(pi*q),4.6*pi*q+pi/2); lose_hammer(c); c.pop(); f(hammer=0,auge='weit',look=(.1,.55),mund='o',hl=(-15,12+4*q),hr=(15,12+4*q),ml='offen',mr='offen',ar=.9,al=2.2,sq=1+.08*q,ohr=-2)
        elif u<.40: c.push(3,30,-.0); c.pop(); f(hammer=0,auge='kreuz',mund='o',sq=.34,hl=(-19,6),hr=(19,6),ohr=8,ky=-4,fl=(-9,0,0),fr=(9,0,0)); c.push(3,33,pi/2+.05); lose_hammer(c); c.pop(); spritz(c,3,24,24,8,.1,3.04)
        else:
            q=(u-.40)/.60; k=.5+.32*exp_(q)*cos(q*20); 
            if q>.72: return wolke(c,(q-.72)/.28*.95,13,10,lambda c,v:(c.push(14,4+2*v,.2),lose_hammer(c,1-v*.6),c.pop()))
            zieh(c,k,lambda: f(hammer=0,auge='kreuz',mund='zunge',hl=(-14,12),hr=(14,12),ohr=5,kl=.14*sin(q*22),tail=0)); 
            for i in range(3): a=q*14+i*2.1; c.shape(star(3+13*cos(a),26+36*k*.55+3*sin(a),3,1.3,5,a),c.L1,c.ink*.6)
            c.push(20-2*q,2,.1); lose_hammer(c); c.pop()
    else: f(sq=.5,auge='kreuz',mund='o',hammer=0,ohr=7,hl=(-16,8),hr=(16,8)) if u<.2 else wolke(c,(u-.2)/.8,14,11,lambda c,v:(c.push(3+13*v,20+20*sin(pi*v*.9)-12*v,-7*v),lose_hammer(c,1-.5*v),c.pop()))
def exp_(q): return 2.718**(-3.2*q)
def lose_hammer(c,s=1): c.push(0,0,0,s,s); c.shape([(-14,-1.3),(6,-1.3),(6,1.3),(-14,1.3)],c.M1); c.shape(cat([(4,-7),(13,-7.4),(13,7.4),(4,7)],5),c.L2,None,c.M1,(-1.4,1.4)); c.pop()
def zieh(c,k,f): c.push(0,0,0,1.25-.3*k,k); f(); c.pop()

def fass(c,p):
    hip=9; c.biege(p.bieg,hip+p.y,p.x)
    arm(c,an(p,hip,-13,12),p.hl,12,-1,1.7,4.2,p.al,p.ml); beine(c,p,hip,10,1.9,4.6,6,c.M1,c.M2); koerper(c,p,hip); s=p.schwapp; b=p.back
    # Deckel hinten, Tinte schaut heraus
    c.shape(cat([(-7,24),(-8,29+s),(-3,31.6-s*.4),(3,30+s*.5),(8,29-s),(7,24)],6),INK); 
    c.shape(cat([(-14,-1),(-17-b,9),(-15-b*.5,18),(-8,22),(8,22),(16+b*.5,18),(18+b,9),(15,-1),(0,-3)],7),c.K1,None,c.K0,(-2.8,2.4)); c.shape(cat([(-13-b*.7,9),(-12-b*.5,16),(-8.4,18.8),(-9.4,12)],5),c.L1,0); c.ell(-11-b*.6,5.6,1,1.4,c.L1,0,0)
    c.shape([(-9,20.6),(9,20.6),(9,25.4),(-9,25.4)],c.L1,None,c.L2,(-1.4,1)); [c.line([(x,21.4),(x,24.6)],.4) for x in(-4.6,0,4.6)]
    c.shape(cat([(7,26),(11,22),(11.4,14-s),(8.8,13-s),(7.6,20)],5),INK,0); c.dk=True
    if p.deckel is not None: c.push(p.deckel[0],27+s*.6+p.deckel[1],p.deckel[2]); c.shape(cat([(-9,0),(-7.4,4.6),(7.4,4.6),(9,0),(0,-1.4)],5),c.M1,None,c.M2,(-1,1)); c.ell(0,7,3.2,2.8,c.L1,0,None,c.L2); c.pop()
    augen(c,p,4,12.8,5.2,4.1); mund(c,p,4,6,8.6,4.4,5); c.pop(); arm(c,an(p,hip,14,12),p.hr,12,-1,1.7,4.4,p.ar,p.mr)
FA=pose(VOR,fl=(-7,0,0),fr=(7,0,0),hl=(-21,16),hr=(23,17),schwapp=0,back=0,deckel=(0,0,0))
def fass_an(c,an_,u):
    w=2*pi*u; f=lambda **k: fass(c,NS(**pose(FA,k)))
    if an_=='laufen':   # watschelt, der Deckel klappert, Tinte schwappt gegen die Richtung
        g=geh(u,9,7,4,0); g['lean']=.17*sin(w); s=3*sin(2*w-1.4); f(**g,hl=(-22,19+g['y']+4*sin(w)),hr=(24,19+g['y']-4*sin(w)),ml='offen',mr='offen',al=2.6,ar=.5,schwapp=s,deckel=(0,1+2.6*max(0,sin(2*w-1)),.22*sin(w-1)))
    elif an_=='warten': s=1.6*sin(2*w-1); f(sq=1+.05*sin(2*w),schwapp=s,deckel=(0,max(0,s),.1*sin(w)),hl=(-19,12),hr=(21,12),al=-.4,ar=2.6)
    elif an_=='ausholen': z=sin(2*w); f(sq=.86+.02*z,back=4+z,y=-1,lean=.24,deckel=(0,3+1.5*z,.12*z),schwapp=2*z,mund='welle',fr=(9,5,.4),hl=(-23,10),hr=(24,9),x=-3)
    elif an_=='angriff':
        K=[dict(sq=1.36,lean=-.5,bieg=.01,deckel=(-13,6,1.5),schwapp=8,mund='schrei',hl=(-22,30),hr=(12,34),x=5,fl=(-9,3,-.5)),dict(sq=1.16,lean=-.34,deckel=(-15,9,2.3),schwapp=5,mund='schrei',hl=(-24,26),hr=(18,30),x=3),
           dict(sq=.78,lean=.26,deckel=(-13,4,2.0),schwapp=-2,mund='o',hl=(-22,12),hr=(24,14),x=-5),dict(sq=.9,lean=.16,deckel=(-8,3,1),schwapp=-2,mund='o',x=-4),dict(sq=1.08,lean=.04,deckel=(-2,2,.2),schwapp=2,x=-1),dict()]
        i=int(u*5.999); f(**K[i])
        if i<3:
            L=(27,24,12)[i]; h=(33,34,30)[i]; x0=(20,17,10)[i]; c.shape(cat([(x0-7,h-5),(x0-2,h+4),(x0+L*.6,h+5),(x0+L,h-1),(x0+L*.6,h-5),(x0,h-7)],6),INK); c.line([(x0,h+1.6),(x0+L*.5,h+1.8)],.7,c.M1)
            for j in range(3): c.ell(x0+L+3+j*2.4,h+(4,-3,1)[j]-i*2,1.8-j*.3,1.5-j*.2,INK)
    elif an_=='getroffen': K=folge(u,FA,(0,dict(sq=.62,back=4,auge='glotz',mund='o',deckel=(0,3,.3),schwapp=5,hl=(-25,22),hr=(27,22))),(.4,dict(sq=1.2,y=3,auge='weit',mund='o',deckel=(2,13,.9),schwapp=6,hl=(-23,30),hr=(25,30),lean=.12)),(1,dict(sq=.96,auge='kreuz',mund='welle',deckel=(0,1,-.2)))); fass(c,NS(**K))
    elif an_=='ko': s=sin(w); f(auge='kreuz',mund='zunge',fl=(-10,4+3*s,.7),fr=(10,4-3*s,-.7),hl=(-24,26-4*s),hr=(26,26+4*s),ml='offen',mr='offen',al=2.4,ar=.7,deckel=(3*s,8+2*s,.5*s),schwapp=5*s)
    elif an_=='witz':   # kippt um und laeuft aus, die Augen schwimmen in der Pfuetze und blinzeln
        if u<.28:
            q=u/.28; K=folge(q,FA,(0,dict(auge='weit',mund='o',deckel=(0,2,0))),(.55,dict(lean=.3,x=-4,auge='weit',mund='o',deckel=(-4,3,.4),fr=(9,6,.4),hl=(-23,28),hr=(18,32),schwapp=5)),(1,dict(lean=-1.25,x=2,y=3,auge='weit',mund='schrei',deckel=(3,14,1),hl=(-8,34),hr=(24,30),fl=(-13,9,-1),fr=(-6,4,-.8)),'hart')); fass(c,NS(**K))
        else:
            q=(u-.28)/.72; k=ease(q*2.2); e=1-ease((q-.82)/.18); R=26*k*e+4*e
            if q<.82: [(c.push(-14,yy,1.5+.25*sin(q*20+yy)*(q<.5)),c.line([(0,-4),(0,1)],1.9),c.shoe(-1,0,0,4.6,c.M1,c.M2),c.pop()) for yy in(5,16)]
            if q<.82: c.push(-9,11,-pi/2+.05,.95,.95); c.shape(cat([(-14,-1),(-17,9),(-15,18),(-8,22),(8,22),(16,18),(18,9),(15,-1),(0,-3)],7),c.K1 if k<.35 else c.L2,None,c.K0 if k<.35 else c.M1,(-2.8,2.4)); c.shape([(-9,20.6),(9,20.6),(9,25.4),(-9,25.4)],c.L1,None,c.L2,(-1.4,1)); c.pop()
            else: wolke(c,(q-.82)/.18,12,10)
            if R>3:
                c.shape(cat([(13-R*.35,-1),(16-R*.2,3.4),(16+R*.3,4.4),(16+R*.72,3),(16+R*.8,-1),(16+R*.4,-3.6),(16-R*.1,-3)],7),INK,c.ink*.7); c.shape(cat([(18,1.8),(18+R*.3,2.8),(18+R*.5,1.6),(18+R*.3,1.4)],5),c.M2,0)
                a='zu' if .42<q<.5 or .6<q<.66 else 'weit'; c.dk=True; augen(c,NS(auge=a,look=(.1+.5*sin(q*13),.3)),18+R*.22,5+1.4*sin(q*18),5*min(1,R/16),4.2*min(1,R/16))
                if q<.8: c.push(18+R*.72+3*q,2+sin(q*18),.2*sin(q*14)); c.shape(cat([(-7,0),(-5.6,4),(5.6,4),(7,0),(0,-1.4)],5),c.M1,None,c.M2,(-1,1)); c.ell(0,6,2.6,2.2,c.L1); c.pop()
    else: f(sq=.5,back=5,auge='kreuz',mund='o',deckel=(0,8,.3),hl=(-24,8),hr=(26,8)) if u<.2 else wolke(c,(u-.2)/.8,16,12,lambda c,v:(c.push(2-9*v,30+26*sin(pi*v*.95)-14*v,9*v),c.shape(cat([(-9,0),(-7.4,4.6),(7.4,4.6),(9,0),(0,-1.4)],5),c.M1,None,c.M2,(-1,1)),c.ell(0,7,3.2,2.8,c.L1),c.pop()))

def amboss(c,p):
    hip=14; c.biege(p.bieg,hip+p.y,p.x)
    def faust(s):
        h,a=(p.hl,p.al) if s<0 else (p.hr,p.ar); sch=an(p,hip,-19 if s<0 else 24,33 if s<0 else 26); L=max(36,hypot(h[0]-sch[0],h[1]-sch[1])); c.hose(sch,h,L,s*p.knick,3.6); q=p.pl if s>0 or p.beide else 0
        c.push(h[0],h[1],0,1+.35*q,1-.35*q); c.glove(0,0,12,a); c.pop()
    if not p.vorn: faust(-1)
    beine(c,p,hip,16,3.2,7.4,10,c.M1,c.M2); koerper(c,p,hip); d=p.horn
    c.shape(cat([(-23,-2),(-23,5),(-14,10),(-12,22),(-24,29),(-40,36+d*.6),(-52,44+d),(-45,49+d*.7),(-24,50),(31,50),(34,30),(15,22),(16,10),(25,5),(25,-2)],5),c.K1,None,c.K0,(-4,4)); c.shape(cat([(-44,46.6+d*.7),(-22,47.6),(28,47.6),(28,45.4),(-22,45.2)],5),c.L1,0); c.shape([(-20,.6),(22,.6),(22,2.6),(-20,2.6)],c.M2,0); c.dk=True
    if p.riss: c.line([(8,50),(3,42),(9,36),(4,28),(8,22)][:2+p.riss],1,c.L1)
    augen(c,p,4,37.4,7.6,5.8); mund(c,p,3,27.6,12,5.4,6); c.pop(); faust(1)
    if p.vorn: faust(-1)
AM=pose(VOR,fl=(-11,0,0),fr=(11,0,0),hl=(-37,16),hr=(40,16),al=-1,ar=-.4,horn=0,pl=0,beide=False,vorn=False,riss=0,knick=1)
def amboss_an(c,an_,u):
    w=2*pi*u; f=lambda **k: amboss(c,NS(**pose(AM,k)))
    if an_=='laufen':   # Gorillagang auf den Faeusten, jeder Schritt staucht ihn
        g=geh(u,11,7,5,-.05); g['sq']=1+.11*sin(2*w-.5); g['lean']=.10*sin(w)-.05; a,b=foot(u+.5,15,14),foot(u,15,14); f(**g,hl=(-36+a[0],11+a[1]),hr=(39+b[0],11+b[1]),horn=5*sin(2*w-1.7),al=-1.2,ar=-.5)
    elif an_=='warten': k=sin(2*w); f(sq=1+.045*k,hl=(-9+3*k,18+k),hr=(17-3*k,18+k),al=0,ar=2.9,vorn=True,horn=2*sin(2*w-1))  # laesst die Faeuste knacken
    elif an_=='ausholen': z=sin(2*w); f(sq=1.16,y=4,lean=.2+.02*z,bieg=-.004,x=-3,fl=(-13,0,0),fr=(12,8,.5),hl=(-14,84+z),hr=(12,88-z),al=1.4,ar=1.6,horn=-7,mund='schrei',vorn=False,knick=-1)
    elif an_=='angriff':
        K=[dict(sq=1.22,lean=-.35,bieg=.007,y=6,x=6,fl=(-18,6,-.7),fr=(9,3,-.3),hl=(34,42),hr=(46,34),mund='schrei',horn=12,vorn=True),dict(sq=.6,lean=-.2,x=8,y=-4,fl=(-16,0,0),fr=(12,0,0),hl=(32,9),hr=(50,8),pl=1,beide=True,mund='schrei',horn=18,vorn=True,al=-1.5,ar=-1.5),
           dict(sq=.74,lean=-.18,x=7,y=-2,hl=(32,9),hr=(50,8),pl=.6,beide=True,horn=6,vorn=True,al=-1.5,ar=-1.5,fl=(-15,0,0)),dict(sq=1.12,lean=-.1,x=4,hl=(28,12),hr=(46,11),pl=.1,beide=True,horn=-8,vorn=True,fl=(-13,0,0)),dict(sq=.97,x=1,hl=(-10,16),hr=(42,14),horn=3),dict()]
        i=int(u*5.999)
        if i==0: wisch(c,8,40,62,2.2,-.45,30)
        f(**K[i])
        if i in(1,2): spritz(c,42,2,22+5*i,8,.1,3.0)
    elif an_=='getroffen': # klingt nach wie eine Glocke
        z=(1-u)*3*(-1)**int(u*5.99); f(x=z,sq=1-.12*(1-u),auge='weit' if u<.7 else 'boese',mund='welle',horn=z*3,lean=.06*z/3)
        for i,q in enumerate((1,1.16)): r=36*q+8*u; c.line(el(-4,40,r*1.25,r*.6,0,10,.5,1.1),.9); c.line(el(-4,40,r*1.25,r*.6,0,10,2.1,2.7),.9)
    elif an_=='ko': s=sin(w); f(auge='kreuz',mund='zunge',fl=(-16,4+3*s,.6),fr=(16,4-3*s,-.6),hl=(-42,46-7*s),hr=(46,46+7*s),al=2.2,ar=.8,horn=8*s,knick=-1)
    elif an_=='witz':   # die Beinchen knicken ein, er sackt um, unten schauen die Fuesse heraus und strampeln
        if u<.3: q=u/.3; f(auge='weit',mund='welle',look=(.1,-.6),y=-3*q,x=zitter(q,1.6,4),fl=(-11-5*q,0,.3*q),fr=(11+5*q,0,-.3*q),hl=(-34,20+8*q),hr=(37,20+8*q),horn=2*sin(q*30))
        elif u<.86:
            q=(u-.3)/.56; k=ease(min(1,q*4)); 
            for s,x in((-1,-9),(1,10)): v=s*(.25+.4*sin(q*30+s))*(1-.6*q); e=(x-15*sin(v),52*k+17*cos(v)); c.hose((x,44*k),e,17,s,3.2); c.push(e[0],e[1],v+pi); c.shoe(0,-5,0,7.4,c.M1,c.M2); c.pop()
            c.push(0,2+8*(1-k)+1.4*abs(sin(q*9))*(1-q),.0,1,1-.18*(1-k)); c.push(0,0,pi); c.push(0,-50); p=NS(**pose(AM,auge='kreuz',mund='zunge'))
            c.shape(cat([(-23,-2),(-23,5),(-14,10),(-12,22),(-24,29),(-40,36),(-52,44),(-45,49),(-24,50),(31,50),(34,30),(15,22),(16,10),(25,5),(25,-2)],5),c.K1,None,c.K0,(4,-4)); c.shape(cat([(-44,46.6),(-22,47.6),(28,47.6),(28,45.4),(-22,45.2)],5),c.L1,0); augen(c,p,4,37.4,7.6,5.8); mund(c,p,3,27.6,12,5.4,6); c.pop(); c.pop(); c.pop()
            h=8+6*abs(sin(q*6)); [c.glove(x,h*.6,10,a) for x,a in((-44,2.4),(47,.6))]
            if q<.3: spritz(c,0,4,58+20*q,9,.1,3.04)
            for i in range(3): a=q*11+i*2.1; c.shape(star(30*cos(a),50+5*sin(a),4.6,2,5,a),c.L1,c.ink*.6)
        else: wolke(c,(u-.86)/.14,34,24)
    else: f(sq=.5,auge='kreuz',mund='o',hl=(-46,10),hr=(48,10),horn=16) if u<.2 else wolke(c,(u-.2)/.8,34,28,lambda c,v:[(c.push(s*(30+34*v),20+34*sin(pi*v*.9)-10*v,s*5*v),c.glove(0,0,11*(1-.4*v),0),c.pop()) for s in(-1,1)])

GOLD=dict(GRAU,G1=H('ffc928'),G0=H('c8860e'),G2=H('fff0a0'))
def waechter(c,p):
    hip=14; c.biege(p.bieg,hip+p.y,p.x); arm(c,an(p,hip,-20,22),p.hl,22,-1,2.8,7.4,p.al,p.ml); beine(c,p,hip,15,2.8,6.8,9,c.M2,c.K1); koerper(c,p,hip)
    c.push(-13,36,p.klapp); h=p.hoch; q=[(0,-4)]+el(13,10+h,13,14,0,20,pi,0)+[(26,0 if p.klapp or h>4 else -4)]; c.line(q,4.4+c.ink); c.line(q,4.2,c.L2); c.line([(x-1.2,y+1.2) for x,y in q[4:12]],1,WHITE); c.pop()
    c.shape(cat([(-23,1),(-25,20),(-22,38),(0,41),(22,38),(25,20),(23,1),(0,-3)],7),c.G1,None,c.G0,(-4,4)); c.shape(cat([(-18,18),(-16,30),(-8,34),(-10,30),(-14,24)]),c.G2,0); [c.ell(x,y,1.5,1.5,c.G0,0,0) for x,y in((-18,4),(18,4),(18.6,34))]; c.dk=False; L=c.L1; c.L1=c.G1; augen(c,p,5,26,7,5.4); c.L1=L
    a=p.auf; c.ell(5,13.6,4.4+2.4*a,4.4+2.4*a,INK,0,0); c.shape([(3-a,13),(7+a,13),(8.8+2*a,3-a),(1.2-2*a,3-a)],INK,0); c.pop(); arm(c,an(p,hip,23,15),p.hr,22,-1,2.8,7.8,p.ar,p.mr)
WA=pose(VOR,fl=(-10,0,0),fr=(10,0,0),hl=(-33,24),hr=(35,24),klapp=0,hoch=0)
def waechter_an(c,an_,u):
    w=2*pi*u; f=lambda **k: waechter(c,NS(**pose(WA,k)))
    if an_=='laufen': g=geh(u,14,12,5,.08); f(**g,hl=(-30-8*sin(w),24+g['y']+8*abs(sin(w))),hr=(32-8*sin(w),24+g['y']+8*abs(cos(w))),hoch=4*max(0,sin(2*w-1.5)),bieg=-.004)   # Paradeschritt
    elif an_=='warten': k=sin(2*w); f(sq=1+.04*k,hl=(-24,18),hr=(27,18),al=.6,ar=2.6,hoch=1.5+1.5*sin(2*w-1),look=(.45*sin(w),0))
    elif an_=='ausholen': z=sin(2*w); f(sq=.88,lean=.26,x=-6,klapp=1.0+.06*z,hoch=6,fr=(14,8,.5),hl=(-36,34),hr=(22,46+z),ar=1.2,auf=.4)
    elif an_=='angriff':
        K=[dict(sq=1.2,lean=-.5,x=8,klapp=.5,hoch=10,fl=(-18,5,-.7),hl=(-30,38),hr=(50,30),auf=1),dict(sq=.72,lean=-.4,x=11,klapp=0,hoch=-3,hr=(54,17),hl=(-28,30),fl=(-15,0,0),fr=(14,0,0),auf=1),dict(sq=.86,lean=-.3,x=9,hoch=1,hr=(50,19),hl=(-28,24),fl=(-14,0,0),auf=.6),dict(sq=1.08,lean=-.1,x=4,hoch=4,hr=(40,22)),dict(sq=1.02,x=1,hoch=1),dict()]
        i=int(u*5.999)
        if i==0: wisch(c,10,34,54,2.4,-.2,24)
        f(**K[i])
        if i==1: krach(c,64,18,13)
    elif an_=='getroffen': K=folge(u,WA,(0,dict(sq=.68,auge='weit',hoch=-4,auf=.6,hl=(-38,30),hr=(40,30))),(.4,dict(sq=1.16,auge='weit',hoch=11,y=4,hl=(-36,44),hr=(38,44))),(1,dict(sq=.97,auge='kreuz'))); waechter(c,NS(**K))
    elif an_=='ko': s=sin(w); f(auge='kreuz',auf=.7,klapp=.5+.2*s,hoch=5,fl=(-15,4+3*s,.6),fr=(15,4-3*s,-.6),hl=(-38,40-6*s),hr=(40,40+6*s),ml='offen',mr='offen',al=2.4,ar=.7)
    elif an_=='witz':   # springt auf, eine Feder mit weisser Fahne schiesst heraus
        if u<.2: q=u/.2; f(auge='weit',x=zitter(q,1.8,3),sq=1-.14*q,auf=q,hl=(-28,18),hr=(30,18))
        elif u<.84:
            q=(u-.2)/.64; h=34*(1-exp_(q*1.3)*cos(q*16)); n=9; kl=1.9; x0=3
            f(auge='kreuz' if q>.2 else 'weit',klapp=kl,hoch=4,sq=1+.12*exp_(q)*cos(q*18),auf=.8,hl=(-36,12),hr=(38,12),lean=.04*sin(q*12)); y0=52
            pts=[(x0+7*(-1)**i+.12*h*sin(q*9)*i/n,y0+h*i/n) for i in range(n+1)]; c.line(pts,1.9); c.line(pts,.9,c.L1); e=pts[-1]; c.line([e,(e[0],e[1]+16)],1.3,c.M1); fl=2*sin(q*20); c.shape(cat([(e[0],e[1]+16),(e[0]+9,e[1]+15+fl),(e[0]+17,e[1]+16-fl),(e[0]+16,e[1]+6-fl),(e[0]+8,e[1]+5+fl),(e[0],e[1]+6)],4),WHITE,None,c.L2,(-1,1))
        else: wolke(c,(u-.84)/.16,26,26)
    else: f(sq=.5,auge='kreuz',hoch=6,klapp=.8,hl=(-38,10),hr=(40,10)) if u<.2 else (c.push(0,0,0,1.5,1.5),puff(c,(u-.2)/.8,17,17,H('fff0a0'),H('ecc040')),c.pop())

# ================================================================ Western
def hut(c,x,y,r=0,s=1,k=1): c.push(x,y,r,s,s); b=4*k; c.shape(cat([(-20,b),(-14,-2),(0,-4),(14,-2),(20,b),(15,1.4+b*.2),(0,2.6),(-15,1.4+b*.2)],7),c.M1,None,c.M2,(0,1)); c.shape(cat([(-10,0),(-9,12),(-4,14),(0,11.4),(4,14),(9,12),(10,0),(0,-2)],6),c.M1,None,c.M2,(-1.6,1)); c.shape(cat([(-10,1),(-9.7,4.4),(0,3),(9.7,4.4),(10,1),(0,-.8)],5),c.L1,c.ink*.5); c.pop()
def bart(c,x,y,k,q=1): [c.shape(cat([(x,y),(x+s*6*q,y+2),(x+s*13*q,y-2+k),(x+s*16*q,y+4+k),(x+s*11*q,y-4),(x+s*5*q,y-4)],6),c.L1,c.ink*.8,c.L2) for s in(-1,1)]

def kaktus(c,p):
    hip=11; c.biege(p.bieg,hip+p.y,p.x); beine(c,p,hip,12,2,5.2,4,c.M1,c.M2)
    def ast(s,t):
        a=an(p,hip,s*10,19 if s<0 else 13); q=q3(a,(a[0]+s*(p.weit-1),a[1]-4),t,14); c.line(q,5.2+c.ink); c.line(q,5.2,c.K1)
        if p.stachel: [c.line([(b[0]-1.6*s,b[1]+1),(b[0]+1.6*s,b[1]+3)],.6,c.L1) for b in q[4::3]]
        c.glove(t[0],t[1],4.6,p.al if s<0 else p.ar,p.ml if s<0 else p.mr)
    if not p.beide: ast(-1,p.hl)
    koerper(c,p,hip); K=c.K1 if p.stachel else c.M1; c.shape(cat([(-10,0),(-12.4,20),(-11,38),(0,45),(11,38),(12.4,20),(10,0),(0,-3)],7),K,None,c.K0 if p.stachel else c.M2,(-3,2)); [c.line([(x,3),(x*1.1,9),(x*1.15,15)],.6,c.M2) for x in(-7,0,7)]
    if p.stachel: [c.line([(x,y),(x+v,y+2.4)],.65,c.L1) for x,y,v in((-13,30,-3),(-13.4,20,-3),(13,12,3),(12.8,26,3),(-12,9,-3),(-8,34,-1.6))]
    else: c.shape(cat([(-11.4,11),(11.4,11),(12,-2),(3,-4),(0,1),(-3,-4),(-12,-2)],4),WHITE,None,c.L2,(-1.4,1)); [c.ell(x,y,1.1,1.1,c.M2,0,0) for x,y in((-7,6),(-2,7),(5,5),(8,1),(-8,0))]
    augen(c,p,3.4,30,4.8,4.4); mund(c,p,3.4,16.6,7,4,4); bart(c,3.4,21.4,p.bk); hut(c,p.hut[0],40.6+p.hut[1],p.hut[2],1.08,p.kr_) if p.hut else None; c.pop()
    if p.beide: ast(-1,p.hl)
    ast(1,p.hr)
KA=pose(VOR,fl=(-6,0,0),fr=(6,0,0),hl=(-23,43),hr=(24,46),al=1.5,ar=1.5,weit=16,bk=0,hut=(0,0,0),kr_=1,stachel=True,beide=False)
def stacheln(c,x,y,r,n=9,s0=0):
    for i in range(n): a=2*pi*i/n+s0; c.line([(x+r*cos(a),y+r*sin(a)),(x+(r+6)*cos(a),y+(r+6)*sin(a))],1.2); c.line([(x+(r+.4)*cos(a),y+(r+.4)*sin(a)),(x+(r+5)*cos(a),y+(r+5)*sin(a))],.55,WHITE)
def kaktus_an(c,an_,u):
    w=2*pi*u; f=lambda **k: kaktus(c,NS(**pose(KA,k)))
    if an_=='laufen':   # breitbeiniger Cowboygang, der Hut huepft hinterher
        g=geh(u,12,11,5,0); g['lean']=.13*sin(w); f(**g,hl=(-24+2*sin(w),42+g['y']+7*sin(w)),hr=(25+2*sin(w),44+g['y']-7*sin(w)),hut=(0,1+3.4*max(0,sin(2*w-1.4)),-.13*sin(w-.8)),bk=2*sin(2*w-1.6),kr_=1+.5*sin(2*w-1.4))
    elif an_=='warten': k=sin(2*w); f(sq=1+.045*k,hl=(-23,41+1.5*k),hr=(24,44-1.5*k),bk=1.6*sin(2*w-1),hut=(0,.6+.6*k,.06*sin(w)),ml='zeig',mr='zeig')
    elif an_=='ausholen': z=sin(2*w); f(sq=1.1,lean=.2,x=-4,y=1,hl=(-38,34+z),hr=(32,42-z),al=2.6,ar=.5,ml='offen',mr='offen',weit=14,fr=(9,9,.5),mund='schrei',hut=(-1,1,.12),bk=3)
    elif an_=='angriff':   # Umarmung
        K=[dict(sq=1.14,lean=-.42,x=6,y=2,hl=(22,40),hr=(38,26),beide=True,al=.2,ar=-.2,ml='offen',mr='offen',mund='schrei',hut=(-6,6,.5),fl=(-14,4,-.8),bk=5),dict(sq=.8,lean=-.3,x=7,y=-1,hl=(27,19),hr=(26,15),beide=True,al=.6,ar=2.8,weit=22,hut=(-3,8,.35),fl=(-12,0,0),bk=-3),
           dict(sq=.9,lean=-.24,x=6,hl=(26,20),hr=(25,16),beide=True,al=.6,ar=2.8,weit=20,hut=(-1,3,.1),fl=(-11,0,0)),dict(sq=1.08,lean=-.1,x=3,hl=(8,24),hr=(27,28),beide=True,al=1,hut=(0,3,-.1)),dict(sq=1.02,x=1,hl=(-20,36),hr=(25,40)),dict()]
        i=int(u*5.999)
        if i==0: wisch(c,4,28,42,2.6,.1,20,.55)
        f(**K[i])
        if i in(1,2): stacheln(c,30,18,10+7*(i-1),9,.2)
    elif an_=='getroffen': # Stacheln sprengen ab
        K=folge(u,KA,(0,dict(sq=.64,auge='glotz',mund='o',hut=(0,5,.2),hl=(-28,28),hr=(29,30))),(.4,dict(sq=1.18,auge='weit',mund='o',y=4,hut=(-2,14,.6),hl=(-26,50),hr=(27,52),bk=4)),(1,dict(sq=.97,auge='kreuz',mund='welle',hut=(0,1,-.1)))); kaktus(c,NS(**K)); stacheln(c,0,30,20+14*u,10,.3) if u<.7 else None
    elif an_=='ko': s=sin(w); f(auge='kreuz',mund='zunge',fl=(-11,4+3*s,.7),fr=(11,4-3*s,-.7),hl=(-27,36-6*s),hr=(28,38+6*s),ml='offen',mr='offen',al=2.4,ar=.7,hut=(2*s,8+2*s,.4*s),bk=3*s)
    elif an_=='witz':   # alle Stacheln ab, steht in Unterhose da und schaemt sich
        if u<.16: f(sq=.8,auge='weit',mund='o',hut=(0,4,.1)); stacheln(c,0,30,20+110*u,12,.1)
        elif u<.84:
            q=(u-.16)/.68; z=zitter(q,.9,7); K=folge(q,pose(KA,stachel=False),(0,dict(auge='weit',mund='o',look=(.3,0),sq=1.1)),(.28,dict(auge='weit',mund='o',look=(.2,-.7),sq=1)),(.42,dict(auge='weit',mund='welle',look=(.5,0),sq=.9,hl=(-3,17),hr=(8,14),beide=True,weit=22,al=0,ar=2.8,fl=(-3,0,-.3),fr=(3,0,.3))),(.8,dict(auge='weit',mund='welle',look=(-.3,.1),sq=.9,hl=(-3,17),hr=(8,14),beide=True,weit=22,al=0,ar=2.8,fl=(-3,0,-.3),fr=(3,0,.3))),(1,dict(auge='zu',mund='welle',sq=.72,hl=(-3,14),hr=(8,12),beide=True,weit=22,al=0,ar=2.8,fl=(-3,0,-.3),fr=(3,0,.3)))); K['x']=z*(q>.4); kaktus(c,NS(**K))
        else: wolke(c,(u-.84)/.16,18,20)
    else: f(sq=.5,auge='kreuz',mund='o',hut=(0,9,.2),hl=(-28,14),hr=(29,14)) if u<.2 else wolke(c,(u-.2)/.8,18,18,lambda c,v:hut(c,14*v,34+34*sin(pi*v*.95)-22*v,-6*v,1.05*(1-.4*v)))

def revolver(c,p):
    hip=16; c.biege(p.bieg,hip+p.y,p.x); beine(c,p,hip,17,2,5.6,4,c.M1,c.M2); koerper(c,p,hip); g=p.griff
    c.push(-8,6,g); c.shape(cat([(-7,0),(-16,-8),(-22,-20),(-12,-23),(-5,-12),(5,-4),(5,6),(-7,8)],7),c.L1,None,c.L2,(-1.6,2)); [c.line([(-16+i*3.4,-12+i*2.4),(-11+i*3,-16+i*3.2)],.5) for i in range(4)]; c.pop()
    c.push(-15,27,p.hahn); c.shape(cat([(-5,-1),(-9,5),(-2,6),(4,-1)],4),c.K1); c.pop(); c.line(cat([(-3,4),(3,-6),(12,-3),(11,5)],7)[:22],1.5)
    # Lauf als biegsamer Schlauch: Winkel am Ansatz, Biegung, Laenge, Dicke vorn
    n=12; x,y,a=9,20.5,p.la; Q=[]
    for i in range(n+1): Q.append((x,y,a)); x+=p.ll/n*cos(a); y+=p.ll/n*sin(a); a+=p.lb/n
    d=lambda i:6.4+(p.ld-6.4)*(i/n)**2+p.blase*2.718**(-((i/n-p.bp)/.16)**2); o=[(x-d(i)*sin(a),y+d(i)*cos(a)) for i,(x,y,a) in enumerate(Q)]; uu=[(x+d(i)*sin(a),y-d(i)*cos(a)) for i,(x,y,a) in enumerate(Q)]; c.shape(o+uu[::-1],c.K1,None,c.K0,(0,3)); c.line(o[2:9] and [(lerp(a_[0],b_[0],.25),lerp(a_[1],b_[1],.25)) for a_,b_ in zip(o[1:9],uu[1:9])],.8,c.M1)
    x,y,a=Q[-1]; c.push(x,y,a); r=d(n)+2; c.shape([(-3,-r),(5,-r),(5,r),(-3,r)],c.M1,None,c.M2); c.ell(5,0,2.4,r-2.4,INK); c.pop(); p.muend=(x+5*cos(a),y+5*sin(a),a)
    c.shape(cat([(-18,3),(-20,18),(-16,28),(0,31),(16,28),(19,16),(16,3),(0,0)],7),c.K1,None,c.K0,(-3,3)); [c.shape([(x-1.4,2.6),(x+1.4,2.6),(x+1.4,6.4),(x-1.4,6.4)],c.M1,0) for x in(-12,-5,2,9)]
    augen(c,p,3,20,6.2,5.2); mund(c,p,3,11.6,8.6,4.6,5); hut(c,-1+p.hut[0],28.6+p.hut[1],p.hut[2],1.14)
    if p.blitz: x,y,a=p.muend; krach(c,x+13*cos(a),y+13*sin(a),p.blitz,8,.2+a)
    c.pop()
RV=pose(VOR,fl=(-6,0,0),fr=(6,0,0),griff=0,hahn=0,la=0,lb=0,ll=40,ld=6.4,blase=0,bp=0,hut=(0,0,.05),blitz=0)
def revolver_an(c,an_,u):
    w=2*pi*u; f=lambda **k: revolver(c,NS(**pose(RV,k)))
    if an_=='laufen': g=geh(u,12,11,5,.04); f(**g,la=.10*sin(2*w-1.2),lb=.55*sin(2*w-2),griff=.25*sin(2*w-1.4),hut=(0,2.4*max(0,sin(2*w-1.3)),.05+.1*sin(w)))   # der Lauf wippt wie Gummi
    elif an_=='warten': k=sin(2*w); f(sq=1+.045*k,lb=.16*sin(2*w-1),la=.03*k,griff=.08*k,look=(.3+.2*sin(w),0))
    elif an_=='ausholen': z=sin(2*w); f(sq=1.04,lean=.16,x=-4,ll=22+z,ld=10.5,blase=3,bp=.3,hahn=.9,la=-.12,griff=-.2,hut=(-1,0,.14),mund='welle',fr=(8,4,.4))
    elif an_=='angriff':
        K=[dict(sq=.94,lean=.1,ll=54,ld=9,blase=5,bp=.8,hahn=-.6,blitz=20,mund='schrei',hut=(-4,4,.3),x=-2),dict(sq=.82,lean=.42,x=-9,la=.35,ll=34,ld=12,blitz=12,hahn=-.6,mund='schrei',hut=(-6,9,.7),fr=(9,9,.6),fl=(-10,0,0),griff=-.5),
           dict(sq=.9,lean=.36,x=-9,la=.3,lb=.7,ll=38,mund='schrei',hut=(-5,7,.5),fr=(8,6,.5),fl=(-10,0,0),griff=.3),dict(sq=1.1,lean=.1,x=-5,lb=-.6,ll=42,hut=(-1,2,.1)),dict(lb=.25,x=-2),dict()]
        i=int(u*5.999); f(**K[i])
    elif an_=='getroffen': K=folge(u,RV,(0,dict(sq=.64,auge='glotz',mund='o',la=.3,lb=1.2,hut=(0,5,.2))),(.4,dict(sq=1.14,auge='weit',mund='o',lb=-2.6,la=.1,ll=46,y=3,hut=(-2,12,.5))),(1,dict(auge='kreuz',mund='welle',lb=-1.5,la=-.05))); revolver(c,NS(**K))
    elif an_=='ko': s=sin(w); f(auge='kreuz',mund='zunge',fl=(-11,4+3*s,.7),fr=(11,4-3*s,-.7),lb=-1.6+.9*s,ll=44,hut=(2*s,9+2*s,.4*s),griff=.4*s)
    elif an_=='witz':   # Lauf biegt sich herum, er schaut hinein, und dann loest es sich
        if u<.42: q=u/.42; k=ease(q*1.6); f(ll=lerp(40,96,k),la=.35*k,lb=4.4*k,auge='weit',look=(.3+.3*k,.1+.5*k),mund='o' if q>.5 else 'zaehne',sq=1-.05*k,ld=6.4)
        elif u<.52: f(ll=88,la=.35,lb=4.4,auge='weit',look=(.6,.6),mund='o',ld=11,blitz=22,sq=.9,hut=(-4,14,.7))
        elif u<.86:
            q=(u-.52)/.34; pal={k:getattr(c,k) for k in('L1','L2','M1','M2')}; c.L1,c.L2,c.M1,c.M2=c.M2,c.K1,c.K1,c.K0; f(ll=lerp(70,42,ease(q*2)),la=.2-.6*ease(q*2),lb=lerp(3.8,-1.2,ease(q*2)),auge='zu' if .45<q<.6 else 'weit',look=(.2,-.1),mund='welle',sq=.94,hut=(0,1,-.12)); [setattr(c,k,v) for k,v in pal.items()]
            for i in range(3): y=54+i*7+10*q; k=3.6-i*.7; c.ell(3+3*sin(y*.3),y,k,k*.9,c.L1,0,None,c.L2)
        else: wolke(c,(u-.86)/.14,20,18)
    else: f(sq=.5,auge='kreuz',mund='o',lb=-1.4,hut=(0,8,.2)) if u<.2 else wolke(c,(u-.2)/.8,20,18,lambda c,v:hut(c,-14*v,34+34*sin(pi*v*.95)-22*v,6*v,1.1*(1-.4*v)))

def pulver(c,p):
    hip=11; c.biege(p.bieg,hip+p.y,p.x); arm(c,an(p,hip,-14,20),p.hl,14,-1,2,5.4,p.al,p.ml); beine(c,p,hip,12,2.1,5.8,6,c.M1,c.M2); koerper(c,p,hip); b=p.back; k=1+b*.02
    c.shape(cat([(-14,0),(-19-b,17),(-14,35),(0,37),(14,35),(19+b,17),(14,0),(0,-2)],7),c.K1,None,c.K0,(-3,2.6)); [c.line(q3((x*.8,1),(x*(1.25+b*.06),17),(x*.8,34),9),.55,c.M2) for x in(-9,9)]
    for y,r in((4.5,16.6+b*.4),(29.5,16.6+b*.4)): c.shape([(-r,y),(0,y-1.6),(r,y),(r,y+4),(0,y+2.4),(-r,y+4)],c.L1,c.ink*.8,c.L2,(0,1))
    c.ell(0,35.6,12.6,3.6,c.M1,0,None,c.M2); L=p.lunte; e=(2+9*L*cos(p.lw*.5),36+19*L); q=q3((2,36),(2+6*sin(p.lw),36+12*L),(e[0]+3*sin(p.lw),e[1]),12); c.line(q,2.3); c.line(q,1.2,c.L1); x,y=q[-1]
    if p.funke>0: r=p.funke; c.shape(star(x,y+1,9.4*r,3.8*r,7,p.lw),RED); c.shape(star(x,y+1,5.2*r,2.2*r,7,-p.lw),WHITE,0)
    elif p.funke<0: [c.ell(x+2*sin(i*2+p.lw),y+4+i*5,2.8-i*.5,2.6-i*.5,c.L1,0,None,c.L2) for i in range(3)]
    augen(c,p,4,21.4,6,5); mund(c,p,4,13,9.4,5,5); c.pop(); arm(c,an(p,hip,15,20),p.hr,14,-1,2,5.4,p.ar,p.mr)
PF=pose(VOR,fl=(-7,0,0),fr=(7,0,0),hl=(-24,24),hr=(25,24),back=0,lunte=1,lw=0,funke=1)
def pulver_an(c,an_,u):
    w=2*pi*u; f=lambda **k: pulver(c,NS(**pose(PF,k)))
    fl=dict(lw=w,funke=1+.2*sin(5*w))
    if an_=='laufen':   # rennt mit wedelnden Armen, als ginge es um sein Leben
        g=geh(u,14,11,6,-.2); f(**g,**fl,hl=(-23-3*sin(2*w),41+g['y']+5*cos(2*w)),hr=(23+3*sin(2*w),43+g['y']-5*cos(2*w)),ml='offen',mr='offen',al=2.1,ar=.9,mund='schrei',back=1.2*sin(2*w))
    elif an_=='warten': k=sin(2*w); f(**fl,sq=1+.05*k,look=(.2,.55),hl=(-20,17),hr=(22,17),back=k)
    elif an_=='ausholen': z=(-1)**int(u*4); f(**fl,x=1.2*z,sq=1.04,back=7+z,auge='weit',mund='welle',hl=(-31,26),hr=(33,26),ml='offen',mr='offen',al=2.8,ar=.3,lunte=.4)
    elif an_=='angriff': b=(9,14,17,12,6,0)[int(u*5.999)]; f(lunte=.15,lw=w,funke=1.5,x=1.4*(-1)**int(u*6),back=b,sq=1+b*.012,auge='glotz' if b>8 else 'weit',mund='schrei',hl=(-26-b,30),hr=(28+b,30),ml='offen',mr='offen',al=2.6,ar=.5)
    elif an_=='getroffen': K=folge(u,PF,(0,dict(sq=.64,back=6,auge='glotz',mund='o',funke=.4,hl=(-31,30),hr=(33,30))),(.4,dict(sq=1.16,y=4,auge='weit',mund='o',funke=1.7,hl=(-29,42),hr=(31,42))),(1,dict(auge='kreuz',mund='welle'))); pulver(c,NS(**K))
    elif an_=='ko': s=sin(w); f(**fl,auge='kreuz',mund='zunge',fl=(-12,4+3*s,.7),fr=(12,4-3*s,-.7),hl=(-28,36-6*s),hr=(30,36+6*s),ml='offen',mr='offen',al=2.4,ar=.7) if False else pulver(c,NS(**pose(PF,fl_=0,lw=w,auge='kreuz',mund='zunge',fl=(-12,4+3*s,.7),fr=(12,4-3*s,-.7),hl=(-28,36-6*s),hr=(30,36+6*s),ml='offen',mr='offen',al=2.4,ar=.7)))
    elif an_=='witz':   # Lunte aus, grosse Erleichterung, dann glimmt sie doch wieder
        q=u
        if q<.60: K=folge(q/.60,PF,(0,dict(auge='weit',mund='o',look=(0,.6),funke=.5)),(.2,dict(auge='weit',mund='o',look=(0,.6),funke=-1,sq=1.06)),(.4,dict(auge='zu',mund='zaehne',funke=-1,sq=.9,hl=(-20,14),hr=(9,37),ar=2.6)),(1,dict(auge='zu',mund='zaehne',funke=-1,sq=.95,hl=(-20,14),hr=(1,36),ar=2.6))); K['funke']=-1 if q>.08 else .5; K['lw']=q*9; pulver(c,NS(**K))
        elif q<.74: k=(q-.6)/.14; f(auge='weit',mund='welle',look=(0,.6),funke=.5+1.4*k,lw=q*40,sq=1+.08*k,back=4*k,hl=(-20,16),hr=(23,16))
        else: k=(q-.74)/.26; (krach(c,0,32,42*min(1,.5+k*3),11,.1) if k<.3 else wolke(c,(k-.3)/.7,32,28))
    else: f(sq=.5,back=6,auge='kreuz',mund='o',hl=(-32,12),hr=(34,12)) if u<.2 else (krach(c,0,24,34,9,.1) if u<.32 else wolke(c,(u-.32)/.68,24,20))

def reiter(c,p):
    # Bandit auf dem Steckenpferd: pw Neigung des Steckens, pk Neigung des Pferdekopfs, maul offen
    hip=14; c.biege(0,0); beine(c,p,hip,15,1.8,4.8,3,c.M1,c.M2)
    if p.stock:
        c.push(p.x+p.sx,hip+2+p.y+p.sy,p.pw); c.line([(-26,-4),(28,2)],2.8); c.line([(-26,-4),(28,2)],1.6,c.M1); c.ell(-26,-4,4.2,4.2,c.M2); c.ell(-26,-4,1.4,1.4,c.L1,0,0)
        c.line([(28,2),(41,5)],2.8); c.line([(28,2),(41,5)],1.6,c.M1); pferd(c,p,42,5); c.pop()
    koerper(c,p,hip); c.shape(cat([(-7,0),(-8,10),(0,14),(8,10),(7,0),(0,-2)]),c.K1,None,c.K0); c.push(0,20,p.kl); t=p.tuch
    c.ell(1,3,11.6,10.6,c.L1,0,None,c.L2,(-2,2)); c.shape(cat([(-9.6,2),(2,3.6),(12.4,2),(9,-8),(3,-13),(-4,-7)],6),c.K1,None,c.K0); c.shape(cat([(-9,1),(-18,5+t),(-17,-1+t*.6),(-21,-5+t*1.3),(-9,-2)],5),c.K1); [c.ell(x,y,1.1,1.1,c.L1,0,0) for x,y in((-3,-3),(3,-5),(7,-1.6))]; c.dk=False
    augen(c,p,3.8,6,4.6,4); c.dk=True; hut(c,p.hut[0],11.4+p.hut[1],p.hut[2],.96); c.pop(); c.pop()
    if p.sack: c.push(p.x-16,hip+11+p.y,.2+p.tuch*.03); c.shape(cat([(-9,-6),(-12,3),(-5,11),(5,11),(12,3),(9,-6)],6),H('c08a4a'),None,H('8a5a2a')); c.shape(cat([(-6,11),(-8,16),(0,14),(8,16),(6,11)],5),H('c08a4a')); c.line([(-5,11.4),(5,11.4)],1.1); c.ell(0,2,4,4,H('ffd84a'),0,c.ink*.7); c.pop()
    arm(c,an(p,hip,3,9),p.hr,10,-1,1.6,4,p.ar,p.mr)
def pferd(c,p,x,y):
    c.push(x,y,-p.pw+p.pk,1.2,1.2); m=p.maul
    c.shape(cat([(-9,-5),(-10,10),(-5,21),(2,24),(9,20),(20,10),(22,4),(15,1),(7,4),(6,-5)],7),c.K1,None,c.K0,(-2,2)); c.push(8,3,-.7*m); c.shape(cat([(-3,1),(12,1.6),(12,-2.6),(3,-4),(-3,-3)],5),c.K1); c.pop()
    if m>.2: c.shape([(7,3),(19,3),(16,-1-7*m),(8,-1)],c.M2,0)
    [c.shape(cat([(a,b),(a-8,b+2+p.tuch*.5),(a-9,b+7+p.tuch*.5),(a-2,b+7)],5),c.L1,c.ink*.8,c.L2) for a,b in((-8,0),(-7,8),(-3,16))]; c.shape([(-2,22),(-1,32),(5,22)],c.K1); c.shape([(3,22),(7,31),(9,20)],c.K1); [c.shape([(a,2.4),(a+3,2.8),(a+1.4,-1)],WHITE,c.ink*.4) for a in(10,13.4,16.8)]
    c.dk=True; a=p.pauge
    if a=='boese' and not c.lieb: c.ell(6,14,4.8,5.2,WHITE,0,c.ink*.75); c.ell(7.6,13.6,2.8,3.3,RED,0,0); c.ell(7.9,13.6,1,1.6,INK,0,0); c.line([(0,20),(12,15.6)],1.5,c.L1)
    elif a=='kreuz': c.ell(6,14,4.8,5,WHITE,0,c.ink*.7); [c.line([(3.4,14-2.6*q),(8.6,14+2.6*q)],.9) for q in(-1,1)]
    else: c.ell(6,15,6,6.6,WHITE,0,c.ink*.75); c.ell(7.4,15,2,2.4,RED if not c.lieb else INK,0,0)
    c.ell(19,7,1.1,1.4,c.L1,0,0); c.pop()
RT=pose(VOR,fl=(-7,0,0),fr=(5,0,0),hr=(12,24),ar=.2,pw=.42,pk=0,maul=0,tuch=0,kl=0,hut=(0,0,.12),stock=True,sx=0,sy=0,pauge='boese',sack=False)
def reiter_an(c,an_,u,sack=False):
    w=2*pi*u; f=lambda **k: reiter(c,NS(**pose(RT,dict(sack=sack),k)))
    if an_=='laufen':   # Galopp: beide Beine fast zusammen, das Pferd nickt
        a,b=foot(u,17,12),foot(u+.38,17,12); h=6*max(0,sin(2*w-.9)); f(fl=a,fr=b,y=h-1,sq=1+.07*sin(2*w-.6),lean=-.12+.08*sin(2*w-1),w=w,pw=.42+.15*sin(2*w-1.2),pk=.22*sin(2*w-2.2),tuch=3*sin(2*w-2.4),hut=(0,2.6*max(0,sin(2*w-1.6)),.12+.1*sin(2*w)),hr=(12,24+h),maul=.3*max(0,sin(2*w)))
    elif an_=='warten': k=sin(2*w); f(sq=1+.045*k,pk=.12*sin(w),tuch=1.4*sin(2*w-1),kl=.04*k,pw=.42+.02*k)
    elif an_=='ausholen': z=sin(2*w); f(lean=.3,x=-6,y=2,pw=.85+.03*z,pk=.35,hr=(8,29),fl=(-9,0,0),fr=(4,10,.5),tuch=-3,hut=(-1,1,.2),kl=-.1,maul=.1)    # das Pferd baeumt sich auf
    elif an_=='angriff':                                                                                                         # und spuckt die Kugel
        K=[dict(lean=-.3,x=5,pw=.2,pk=-.2,maul=1.3,hr=(17,20),fl=(-15,4,-.7),tuch=6,hut=(-4,5,.5)),dict(lean=.12,x=-3,sq=.86,pw=.3,pk=.25,maul=1,hr=(9,20),tuch=-4,hut=(-3,7,.4)),dict(lean=.1,x=-4,pw=.45,pk=.3,maul=.5,tuch=-2,hr=(8,23),hut=(-1,3,.2)),dict(pw=.4,pk=-.1,maul=.1,x=-1,hr=(11,23)),dict(),dict()]
        i=int(u*5.999); f(**K[i])
        if i<2: krach(c,(75,66)[i],(33,44)[i],(15,9)[i],8,.2)
    elif an_=='getroffen': K=folge(u,pose(RT,sack=sack),(0,dict(sq=.68,auge='weit',pauge='weit',pk=-.6,hut=(0,4,.2),tuch=7,maul=.8,hr=(13,18))),(.4,dict(sq=1.14,y=4,auge='weit',pauge='weit',pk=.6,maul=1.2,hut=(-2,12,.5),tuch=-5,hr=(12,28))),(1,dict(auge='kreuz',pauge='kreuz',maul=.3))); reiter(c,NS(**K))
    elif an_=='ko': s=sin(w); f(auge='kreuz',pauge='kreuz',pk=.4*s,maul=.7,fl=(-11,4+3*s,.7),fr=(10,4-3*s,-.7),hut=(2*s,8+2*s,.4*s),tuch=5*s,hr=(12,24))
    elif an_=='witz':   # das Pferd geht allein weiter, er haengt noch kurz in der Luft und winkt
        q=u
        if q<.62: k=ease(q/.5); K=pose(RT,dict(sack=sack,y=9,fl=(-6,11+2*sin(q*40),0),fr=(5,11-2*sin(q*40),0),auge='weit' if q>.2 else 'boese',look=(.6,0) if q<.4 else (.1,-.7),hr=(15,33) if q<.4 else (15+3*sin(q*50),44),mr='offen',ar=1.2,sx=26*k,sy=-9+4*abs(sin(q*26)),pw=.42+.1*sin(q*26),pauge='boese',pk=.2*sin(q*26),hut=(0,0 if q<.4 else 2,.12))); reiter(c,NS(**K))
        elif q<.8: k=(q-.62)/.18; f(stock=False,sack=False,y=9-22*k*k if k<.65 else -6,sq=1.25 if k<.65 else .5,auge='weit' if k<.65 else 'kreuz',hut=(0,12*k+(14 if k>.65 else 0),.2),hr=(14,36-22*k),mr='offen',fl=(-6,max(0,8-14*k),0),fr=(5,max(0,8-14*k),0)); spritz(c,0,2,26,8,.1,3.04) if k>.65 else None
        else: wolke(c,(q-.8)/.2,18,14,lambda c,v:hut(c,0,24-18*v,.2,.9))
    else: f(sq=.5,auge='kreuz',pauge='kreuz',pw=.1,pk=-.3,hut=(0,8,.2),hr=(12,14)) if u<.2 else wolke(c,(u-.2)/.8,20,16,lambda c,v:(c.push(8+16*v,16+26*sin(pi*v*.95)-14*v,-5*v,1-.35*v,1-.35*v),pferd(c,NS(**pose(RT,pauge='kreuz',maul=.6,pw=0)),0,-8),c.pop()))
def goldreiter_an(c,an_,u):
    reiter_an(c,an_,u,True)
    if an_=='witz' and u>.62: # der Sack platzt, Muenzen huepfen davon
        k=(u-.62)/.38
        for i in range(7): x=(i-3)*13*(.3+k); y=14+(26+6*(i%3))*sin(pi*min(1,k*1.15))-8*k; r=4.4*(1-.5*k); c.ell(x-6,max(3,y),r*abs(cos(k*9+i))+.8,r,H('ffd84a'),0,c.ink*.8,H('d79a18'))

# ================================================================ Krimi
def fedora(c,x,y,r=0,s=1): c.push(x,y,r,s,s); c.shape(cat([(-9.6,0),(-10,11),(-5,15),(0,12.6),(6,15),(10,10),(9.6,0)],6),c.K1,None,c.K0,(-2,1.4)); c.shape(cat([(-10,1),(-10,5.6),(0,4.6),(10,5.6),(10,1),(0,0)],5),c.L1,c.ink*.5); c.shape(cat([(-20,1),(-12,3),(0,1.4),(12,3),(21,-1.4),(12,-3),(0,-2.6),(-13,-2)],7),c.K1,None,c.K0,(0,1)); c.pop()
def ganove(c,p):
    hip=10; c.biege(p.bieg,hip+p.y,p.x); beine(c,p,hip,11,2,5.2,4,c.L1,c.L2); koerper(c,p,hip); s=p.saum
    c.shape(cat([(-15+s,-3),(-12,12),(-14,26),(0,31),(14,27),(12,12),(17+s,-3),(1,-1)],7),c.L2,None,c.M1,(-3,2)); c.line([(1,-1),(1,20)],.8); [c.ell(5,y,1.2,1.2,c.K1,0,0) for y in(4,10)]; c.shape([(-12.8,13),(12.8,13),(13.2,16.8),(-13.2,16.8)],c.K1,c.ink*.6)
    c.push(0,30+p.ky,p.kl); c.shape(cat([(-10,1),(-10,11),(0,15),(12,12),(13,2),(2,-4)],6),c.L1 if p.glatze else c.K1,0 if not p.glatze else None)
    if p.glatze: c.shape(cat([(-10,1),(-10.4,9),(2,8),(13,9),(13,1),(2,-4)],6),c.K1,0); c.shape(cat([(-3,14),(-1,20*p.glatze**.3),(4,20*p.glatze**.3),(6,14)],5),c.L2,c.ink*.8); c.line([(-1,18),(4,18)],.5)
    augen(c,p,3.4,6.6,5,4.7); c.pop(); c.shape(cat([(-16,24),(-14,35),(-6,32),(1,24),(8,32),(16,35),(16,24),(0,16)],6),c.L2,None,c.M1,(-1,2)); 
    if p.mund!='zaehne': c.push(0,30+p.ky,p.kl); mund(c,p,3.4,-.5,5,3.4); c.pop()
    if p.hut: fedora(c,1+p.hut[0],42+p.ky+p.hut[1],p.hut[2],1.16)
    c.pop()
    if p.mp:
        x,y,a=p.mp; c.push(x,y,a,1.36,1.36); c.shape([(-15,-6),(-4,-3),(-4,3),(-15,2)],c.M2); c.shape([(-4,-3),(15,-2.6),(15,3),(-4,3.6)],c.K1,None,c.K0); c.ell(4,-6.4,6.4,6.4,c.M1,0,None,c.M2); c.ell(4,-6.4,2,2,c.K1,0,0); c.shape([(15,-1.2),(27,-1.2),(27,1.8),(15,1.8)],c.K1,c.ink*.8); 
        if p.blitz: krach(c,28+p.blitz*.7,.4,p.blitz,7,.3+p.blitz)
        c.pop(); R=lambda X,Y:(x+1.36*(X*cos(a)-Y*sin(a)),y+1.36*(X*sin(a)+Y*cos(a))); p.hl=R(-8,-3); p.hr=R(12,-1)
    for A,h,g,m in((an(p,hip,-9,21),p.hl,p.al,p.ml),(an(p,hip,10,21),p.hr,p.ar,p.mr)): c.hose(A,h,max(14,hypot(h[0]-A[0],h[1]-A[1])),-1,2,c.L2); c.glove(h[0],h[1],4,g,m)
GA=pose(VOR,fl=(-5,0,0),fr=(6,0,0),mp=(7,20,.1),blitz=0,saum=0,ky=0,kl=0,hut=(0,0,0),glatze=0,al=0,ar=.2)
def ganove_an(c,an_,u):
    w=2*pi*u; f=lambda **k: ganove(c,NS(**pose(GA,k)))
    if an_=='laufen': g=geh(u,12,8,4.4,0); g['lean']=.12*sin(w); f(**g,mp=(7+2*sin(w),19+g['y'],.12+.12*sin(2*w-1)),saum=3.4*sin(w-1.2),ky=1.4*sin(2*w-1.2),kl=-.1*sin(w),hut=(0,1.8*max(0,sin(2*w-1.5)),-.08*sin(w)))   # wiegt sich in den Schultern
    elif an_=='warten': k=sin(2*w); f(sq=1+.04*k,mp=(7,19+.8*k,.1),look=(.4*sin(w),0),ky=.6*sin(2*w-1),saum=.8*sin(w))
    elif an_=='ausholen': z=sin(2*w); f(sq=.9,lean=.2,x=-4,mp=(1,21+z*.5,.35),hut=(0,-1.6,-.12),ky=-1.5,kl=-.15,fr=(9,0,0),fl=(-9,0,0))
    elif an_=='angriff':  # Dauerfeuer, der ganze Kerl rattert mit
        i=int(u*5.999); s=(-1)**i; k=(1,.95,.9,.8,.3,0)[i]; f(sq=1-.10*k*(s>0),lean=.18*k+.07*s*k,x=-3*k+2*s*k,y=2*(s<0)*k,mp=(9-4*(s>0)*k,20+2*s*k,.12+.14*s*k),blitz=(15,9,14,8,0,0)[i],hut=(-1,(3+3*s)*k,.12*s*k),ky=1.4*s*k,saum=-5*k,mund='schrei' if k>.5 else 'zaehne',auf=-.2,fl=(-9*k-5*(1-k),0,0),fr=(9*k+6*(1-k),0,0))
        if k>.7: [c.push(4-7*i%11-j*5,42+5*j-i*3,i+j) or c.shape([(-2.4,-1),(2.4,-1),(2.4,1),(-2.4,1)],c.L1,c.ink*.5) or c.pop() for j in range(2)]
    elif an_=='getroffen': # der Hut fliegt, darunter waechst eine Beule
        K=folge(u,GA,(0,dict(sq=.64,auge='glotz',mund='o',hut=(0,3,.1),mp=(9,16,-.3))),(.4,dict(sq=1.14,auge='weit',mund='o',hut=(-4,17,.6),glatze=1,y=2,mp=(9,25,.5))),(1,dict(auge='kreuz',mund='welle',hut=(0,5,-.1),glatze=.8))); K['glatze']=K['glatze'] if K['glatze']>.1 else 0; ganove(c,NS(**K))
    elif an_=='ko': s=sin(w); f(auge='kreuz',mund='zunge',mp=None,glatze=1,hut=(3*s,13+2*s,.5*s),fl=(-11,4+3*s,.7),fr=(11,4-3*s,-.7),hl=(-20,34-6*s),hr=(22,34+6*s),ml='offen',mr='offen',al=2.4,ar=.7,saum=4*s)
    elif an_=='witz':   # faellt stocksteif um, Blume in der Hand, der Hut legt sich obendrauf
        if u<.36: q=(u/.36)**2.2; c.push(-8*q,0,pi/2*q); f(mp=None,auge='weit' if u<.18 else 'kreuz',mund='o',hut=(0,16*q+3,.4*q),hl=(-3,20),hr=(9,21),al=1,ar=2,glatze=.6 if q>.1 else 0,fl=(-4,0,0),fr=(5,0,0)); c.pop()
        elif u<.84:
            q=(u-.36)/.48; b=3*abs(sin(q*9))*(1-min(1,q*2.4)); c.push(18,11+b,pi/2); f(mp=None,auge='kreuz',mund='zunge',hut=None,glatze=1,hl=(4,18),hr=(9,20),al=1,ar=2,fl=(-4,0,0),fr=(5,0,0)); c.pop()
            c.hose((-3,22+b),(-3,46+2*sin(q*12)),24,.5,1.1,c.M1); [c.ell(-3+5*cos(i*1.257),48+2*sin(q*12)+5*sin(i*1.257),3.2,3.2,WHITE,0,c.ink*.7) for i in range(5)]; c.ell(-3,48+2*sin(q*12),2.6,2.6,c.M1,0,c.ink*.6); h=max(0,1-q*3); fedora(c,-32+14*sin(h*8)*h,20+48*h,.4*sin(h*9),1.1)
            if q<.16: spritz(c,-8,2,42,9,.1,3.04)
        else: c.push(-10,0); wolke(c,(u-.84)/.16,24,14); c.pop()
    else: f(sq=.5,auge='kreuz',mund='o',hut=(0,6,.1),mp=(8,12,-.2)) if u<.2 else wolke(c,(u-.2)/.8,18,16,lambda c,v:fedora(c,15*v,32+34*sin(pi*v*.95)-20*v,-6*v,1.1*(1-.4*v)))

def finger(c,p):
    # meterlanger Arm: hr Handflaeche, aw Winkel der Hand, griff 0 offen bis 1 zu, bogen Hoehe des Ellbogens
    hip=16; c.biege(p.bieg,hip+p.y,p.x)
    if p.sack: a=an(p,hip,-15+p.sack[0],16+p.sack[1]); c.push(a[0],a[1],.15+p.sack[2]); c.shape(cat([(8,8),(2,12),(-10,10),(-17,-2),(-12,-14),(2,-15),(9,-6)],7),c.M1,None,c.M2,(-2,2)); c.shape(cat([(8,5),(14,9),(12,2)],4),c.M1); c.ell(-6,-2,4,4,c.L1,0,c.ink*.6); c.ell(-6,-2,1.6,1.6,c.M2,0,0); c.pop()
    beine(c,p,hip,18,1.7,5.2,2.6,c.M1,c.K1); koerper(c,p,hip); c.shape(cat([(-6.6,-1),(-7.2,12),(-4.6,21),(4.6,21),(7.2,12),(6.6,-1),(0,-2)],6),c.L1,None,c.L2,(-1.4,1)); [c.line(q3((-6.8,y),(0,y-1.6),(6.8,y),6),1.5) for y in(3,8.4,13.8,19)]
    c.push(0,21+p.ky,p.kl,1.08,1.08); c.shape(cat([(-9,3),(-10,12),(-6,20),(2,21),(9,17),(11,9),(8,2),(0,0)],7),c.L1,None,c.L2,(-1.8,1.6)); c.shape(cat([(-10.6,7.6),(-10.6,16),(0,15),(12.2,15.8),(12.2,7.6),(0,7)],5),c.K1,0)
    b=p.bommel; c.shape(cat([(-10.4,15),(-8+b*.3,23),(1+b*.6,26.6),(8+b*.3,22),(11,15),(0,16.6)],6),c.K1,None,c.K0); c.ell(1+b,27.4,3,2.8,c.L1); augen(c,p,3.8,11.4,4.7,4.3); mund(c,p,3.2,5,5.4,3.2,3); c.pop(); c.pop()
    a=an(p,hip,4,18); h=p.hr
    if p.hl: arm(c,an(p,hip,-3,18),p.hl,12,-1,1.7,3.8,p.al,p.ml)
    c.line(q3(a,((a[0]+h[0])/2,max(a[1],h[1])+p.bogen),h,18),1.9); c.push(h[0],h[1],p.aw); g=p.griff_
    for i,q in enumerate((.55,.18,-.2,-.58)): q=q*(1-.5*g); r=14*(1-.35*g); e=(r*cos(q-1.1*g),r*sin(q-1.1*g)); m=(8*cos(q+.5),8*sin(q+.5)); P_=q3((0,0),m,e,8); c.line(P_,1.7+c.ink*.75); c.line(P_,1.7,WHITE)
    c.ell(0,0,4.4,4.2,WHITE); c.pop()
LF=pose(VOR,fl=(-4,0,0),fr=(5,0,0),hr=(36,38),hl=None,aw=-.35,griff_=0,bogen=22,sack=(0,0,0),ky=0,kl=0,bommel=0)
def finger_an(c,an_,u):
    w=2*pi*u; f=lambda **k: finger(c,NS(**pose(LF,k)))
    if an_=='laufen':   # schleicht auf Zehenspitzen, Knie bis an die Brust
        g=geh(u,14,15,6,-.16+.1*sin(2*w-1)); f(**g,hr=(35+5*sin(2*w-1),43+g['y']+4*sin(w)),aw=-.7+.35*sin(2*w-2),bogen=16+6*sin(2*w-1),sack=(-1,2.4*sin(2*w-1.5),.12*sin(2*w-1.5)),ky=1.6*sin(2*w-1.2),bommel=4*sin(2*w-2),bieg=.008*(1+sin(2*w-1)),look=(.5,0))
    elif an_=='warten': k=sin(2*w); f(sq=1+.04*k,hr=(31+2*k,40),aw=-1.0,griff_=.35+.35*sin(4*w),bogen=20,look=(.5*sin(w),0),bommel=1.6*sin(2*w-1),sack=(0,.8*k,0))   # Finger spielen
    elif an_=='ausholen': z=sin(2*w); f(sq=.86,lean=.26,x=-4,hr=(-16,52+z),aw=1.9,bogen=10,griff_=.1,fr=(8,9,.5),kl=-.2,sack=(-2,-3,.2),bommel=-3,bieg=-.01)
    elif an_=='angriff':
        K=[dict(sq=1.2,lean=-.42,x=6,hr=(62,26),aw=0,bogen=1,mund='schrei',fl=(-15,5,-.8),sack=(-6,8,.7),bommel=-8),dict(sq=.94,lean=-.36,x=6,hr=(68,20),aw=-.1,bogen=0,griff_=1,fl=(-13,0,0),sack=(-3,6,.4),bommel=-4),dict(lean=-.1,x=1,hr=(50,28),griff_=1,bogen=16,aw=.2,bommel=5,sack=(0,-3,-.2)),dict(lean=.1,x=-2,hr=(30,34),griff_=1,bogen=22,aw=.9,bommel=3),dict(hr=(28,38),griff_=.6,bogen=22,aw=0),dict()]
        i=int(u*5.999)
        if i==0: tempo(c,50,18,34,4,5,.8)
        f(**K[i])
        if i==1: spritz(c,80,17,13,7,-1.3,1.3)
    elif an_=='getroffen': K=folge(u,LF,(0,dict(sq=.64,auge='glotz',mund='o',hr=(34,14),aw=-1.4,sack=(6,18,.8),bommel=7)),(.4,dict(sq=1.18,auge='weit',mund='o',y=4,hr=(30,60),aw=.9,sack=(2,14,.5),bommel=-5)),(1,dict(auge='kreuz',mund='welle',hr=(33,34),aw=-.9))); finger(c,NS(**K))
    elif an_=='ko': s=sin(w); f(auge='kreuz',mund='zunge',fl=(-10,4+3*s,.7),fr=(10,4-3*s,-.7),hr=(30,42+10*s),aw=.5*s,bogen=14,hl=(-16,40-6*s),ml='offen',al=2.4,sack=None,bommel=6*s)
    elif an_=='witz':   # Gitter faellt herunter, er ruettelt daran
        if u<.2: q=u/.2; f(auge='weit',look=(.1,.7),mund='o',hr=(22,30),hl=(-14,26),aw=.6,sq=1-.08*q); gitter(c,64*(1-q*q)+0)
        elif u<.84:
            q=(u-.2)/.64; r=q>.25; z=zitter(q,2.2,5)*r*(q<.85); f(sq=.84 if q<.12 else 1,x=z,auge='weit' if q<.25 else 'boese' if q<.8 else 'zu',mund='o' if q<.25 else 'schrei' if q<.8 else 'welle',hr=(14+z,33),aw=1.2,griff_=1,bogen=4,hl=(-12+z,32),sack=None,al=1); gitter(c,0,z*.6); c.glove(-12+z,32,4.4); c.glove(13+z,33,4.8)
            if q<.12: spritz(c,0,2,34,9,.1,3.04)
        else: wolke(c,(u-.84)/.16,22,24)
    else: f(sq=.5,auge='kreuz',mund='o',hr=(34,10),aw=-.4,bogen=8,sack=(0,2,0)) if u<.2 else wolke(c,(u-.2)/.8,18,16,lambda c,v:(c.push(-6-14*v,22+26*sin(pi*v*.95)-14*v,5*v,1-.4*v,1-.4*v),c.shape(cat([(8,8),(2,12),(-10,10),(-17,-2),(-12,-14),(2,-15),(9,-6)],7),c.M1,None,c.M2,(-2,2)),c.ell(-6,-2,4,4,c.L1,0,c.ink*.6),c.pop()))
def gitter(c,y,z=0):
    for x in(-20,-10,0,10,20): c.line([(x+z,y+2),(x+z,y+62)],2.4); c.line([(x+z,y+2),(x+z,y+62)],1.2,c.L2)
    for h in(0,60): c.shape([(-25+z,y+h),(25+z,y+h),(25+z,y+h+5),(-25+z,y+h+5)],c.M1,None,c.M2,(0,1.6))

def motte(c,p):
    # fl. Fluegel: fs Schlag (1 oben, -1 unten), fz Breite
    c.push(p.x,20+p.y,p.lean,1/sqrt(p.sq),p.sq)
    if p.fluegel: fluegel(c,p.fs,p.fz)
    c.shape(cat([(-6.6,8),(-7.6,-4),(-4.4,-15),(p.schw,-20),(4.4,-15),(7.6,-4),(6.6,8)],6),c.L1,None,c.L2,(-1.6,1)); [c.line([(-6.6+abs(y)*.12,y),(6.6-abs(y)*.12,y)],.9) for y in(-3.4,-8.6,-13)]
    for s in(-1,1): q=q3((s*3,17),(s*7,28),(s*15+p.fu,27+p.fu*.4),9); c.line(q,1); [c.line([a,(a[0]+s*1,a[1]+4.4)],.75) for a in q[3:]]
    c.shape(cat([(-10,4),(-11,13),(0,20),(11,13),(10,4),(0,0)],6),c.K1,None,c.K0); [c.line([(x,3.4),(x*1.1,.4)],1,c.L1) for x in(-6,-3,0,3,6)] ; augen(c,p,1.4,11,5,4.9); mund(c,p,1.2,5.2,5,3,2); [c.line([(s*6,-1),(s*(10+p.bein),-7),(s*(8+p.bein),-11)],1) for s in(-1,1)]; c.pop()
def fluegel(c,f,z=1,wer=(-1,1)):
    for s in wer:
        c.push(s*4,3,0,s*z,1); c.push(0,0,-.35+.3*f); c.shape(cat([(0,-1),(12,-7),(21,-14),(25,-7),(18,1),(8,4)],6),c.M2,None,c.K1); c.pop(); c.push(0,0,.1+.75*f); c.shape(cat([(0,1),(10,15),(29,22),(35,14),(28,1),(14,-4)],7),c.M1,None,c.M2,(-2,2)); c.ell(21,9,6,6,c.L1,0,c.ink*.7); c.ell(21,9,2.8,2.8,INK,0,0); c.pop(); c.pop()
MO=pose(VOR,fluegel=True,fs=0,fz=1,schw=0,fu=0,bein=0)
def motte_an(c,an_,u):
    w=2*pi*u; f=lambda **k: motte(c,NS(**pose(MO,k)))
    if an_=='laufen': s=cos(2*w); f(fs=.9*s,fz=1-.18*(1-abs(s)),y=3.4*sin(2*w-.4),x=2.4*sin(w),lean=-.16+.14*sin(w),schw=3*sin(2*w-1),fu=-3+2*sin(2*w-1),bein=sin(2*w),sq=1+.05*sin(2*w))   # taumelt wie betrunken
    elif an_=='warten': s=cos(2*w); f(fs=.7*s,y=2*sin(2*w-.4),lean=.1*sin(w),schw=2*sin(2*w-1),fu=1.4*sin(2*w))
    elif an_=='ausholen': z=sin(2*w); f(sq=1.08,lean=.35,x=-6,y=7+z,fs=1.25,fz=.8,mund='schrei',schw=-5,fu=4,bein=3,auf=.2)
    elif an_=='angriff':
        K=[dict(sq=1.3,lean=-1.0,x=8,y=-1,fs=1.3,fz=.55,mund='schrei',auf=.8,schw=-6,fu=-7),dict(sq=.8,lean=-.75,x=12,y=-5,fs=-.6,mund='zaehne',auf=.6,schw=4,fu=5),dict(sq=.95,lean=-.6,x=10,y=-4,fs=.5,auf=.5),dict(lean=-.2,x=5,y=1,fs=-.5,schw=4),dict(x=1,y=2,fs=.6),dict()]
        i=int(u*5.999)
        if i==0: tempo(c,-6,26,24,4,6,.8)
        f(**K[i])
        if i==1: spritz(c,34,14,10,7,-1.4,1.4)
    elif an_=='getroffen': K=folge(u,MO,(0,dict(sq=.62,auge='glotz',mund='o',fs=-1,fu=6)),(.4,dict(sq=1.2,auge='weit',mund='o',y=5,fs=1.3,fz=.7,lean=.3,bein=5)),(1,dict(auge='kreuz',mund='welle',fs=-.5))); motte(c,NS(**K))
    elif an_=='ko': s=sin(w); f(auge='kreuz',mund='zunge',fs=-.9+.3*s,fz=.85,schw=5*s,fu=5*s,bein=3+3*s)
    elif an_=='witz':   # die Fluegel fallen ab, sie merkt es einen Moment spaeter
        if u<.8:
            q=u/.8; k=min(1,q/.62)
            for s in(-1,1): c.push(s*(6+16*k),22-20*k+4*sin(k*12)*(1-k),s*(.5*sin(k*11)*(1-k)-.5*k)); fluegel(c,-.5*k,1,(s,)); c.pop()
            if q<.66: f(fluegel=False,auge='weit' if q>.3 else 'boese',mund='zaehne' if q<.3 else 'o',look=(.3,0) if q<.3 else (.0,-.75) if q<.5 else (0,0),bein=2*sin(q*50),fu=0 if q<.5 else 4,sq=1 if q<.5 else 1.08,y=2)
            else: v=(q-.66)/.34; y=2-60*v*v; b=y<-14; f(fluegel=False,auge='kreuz' if b else 'weit',mund='zunge' if b else 'schrei',y=max(-13,y) if not b else -13,sq=.6 if b else 1.35,fu=-6,bein=6); spritz(c,0,1,22,8,.1,3.04) if b and v<.75 else None
        else: wolke(c,(u-.8)/.2,18,10)
    else: f(sq=.5,auge='kreuz',mund='o',fs=-.6) if u<.2 else wolke(c,(u-.2)/.8,16,18,lambda c,v:[(c.push(s*(10+22*v),22+10*sin(v*9+s)-10*v,s*.6*sin(v*12),1-.4*v,1-.4*v),fluegel(c,.2,.8,(s,)),c.pop()) for s in(-1,1)])

# ================================================================ Liste
PUR=lambda f:f
# Name: (Zeichner, Farben, Breite, Hoehe, Fuss x, Fuss y, Tusche, Rand, Faktor)
F={'gegner-tintenteufel':(teufel_an,GRAU,130,122,60,102,1.25,'g',1.0),'gegner-tintenfass':(fass_an,GRAU,140,104,66,88,1.25,'g',1.0),'gegner-koloss':(amboss_an,GRAU,240,150,108,132,1.25,'g',1.25),'gegner-waechter':(waechter_an,GOLD,190,160,86,142,1.25,'g',1.0),
 'gegner-western-kaktus':(kaktus_an,GRAU,150,124,70,108,1.3,'g',1.05),'gegner-western-revolver':(revolver_an,GRAU,200,130,74,112,1.4,'g',1.1),'gegner-western-pulverfass':(pulver_an,GRAU,150,124,74,104,1.4,'g',1.1),
 'gegner-western-reiter':(reiter_an,GRAU,210,130,80,112,1.3,'g',1.05),'gegner-western-gold':(goldreiter_an,dict(farben(H('f2b51e'),H('b97a0c'),H('ffd84a'),H('d79a18'),H('fff0b0'),H('e6c25a')),lieb=False),210,130,80,112,1.3,'g',1.15),
 'gegner-krimi-langfinger':(finger_an,GRAU,190,160,76,138,1.3,'g',1.08),'gegner-krimi-ganove':(ganove_an,GRAU,200,124,100,106,1.3,'g',1.08),'gegner-krimi-motte':(motte_an,GRAU,150,110,74,82,1.3,'g',1.0)}
T=lambda *f:farben(*map(H,f),GRAU['L1'],GRAU['L2'])
F|={'auferstanden-tintenteufel':(teufel_an,T('5ad8c0','2a9484','ffd23c','ff8a2e'),130,122,60,102,1.25,'e',1.0),'auferstanden-tintenfass':(fass_an,T('5a9cf4','2f64b8','ffd23c','ff8a2e'),140,104,66,88,1.25,'e',1.0),'auferstanden-koloss':(amboss_an,T('ff8fbe','c8558a','ffd23c','4f74d8'),240,150,108,132,1.25,'e',1.25),
 'auferstanden-western-kaktus':(kaktus_an,T('4fb85a','2f8a3e','ff8a2e','c05a10'),150,124,70,108,1.3,'e',1.0),'auferstanden-western-revolver':(revolver_an,T('3f9fe0','2468a8','ff5fae','c03a80'),200,130,74,112,1.4,'e',1.0),'auferstanden-western-pulverfass':(pulver_an,T('e2574c','a6322c','ffb52e','c97c10'),150,124,74,104,1.4,'e',1.0),
 'auferstanden-krimi-langfinger':(finger_an,farben(*map(H,('e2574c','a6322c','4fb85a','2f8a3e','fff0c8','e6cf98'))),190,160,76,138,1.3,'e',1.0),'auferstanden-krimi-ganove':(ganove_an,farben(*map(H,('2f6fd0','1d4a96','ffb52e','d08a10','ffd84a','e0ac24'))),200,124,100,106,1.3,'e',1.0),'auferstanden-krimi-motte':(motte_an,farben(*map(H,('2f8a9e','1d6474','ff8ac0','d8589a','ffe58a','e6c25a'))),150,110,74,82,1.3,'e',.95)}
AN=[('laufen',24,14,True),('warten',16,10,True),('ausholen',4,12,True),('angriff',6,17,False),('getroffen',6,18,False),('ko',6,12,True),('witz',28,24,False),('sterben',10,24,False)]
RAND={'g':((18,13,17),1.4),'e':((219,255,158),2)}
HELL=(196,190,186)
def einzel(n,a,u):
    f,pal,w,h,ox,oy,ink,r,fak=F[n]; c=Z(w,h,ox,oy,ink,pal); f(c,a,u); b=klein(c.out()); q=RAND[r]; b=rand(b,q[0],q[1])
    return rand(b,HELL,1.5) if r=='g' else b
def klein(a): return a.convert('RGBa').resize((a.width//2,a.height//2),Image.BOX).convert('RGBA')
def rand(a,c,w=2):
    from scipy.ndimage import distance_transform_edt as D
    g=np.asarray(a.getchannel('A'))>127
    if not g.any(): return Image.new('RGBA',a.size)
    k=np.clip(w+.8-D(~g),0,1)*255; r=Image.new('RGBA',a.size,c+(0,)); r.putalpha(Image.fromarray(k.astype('u1'))); r.alpha_composite(a); return r
def bilder(n):
    G=[]
    for a,z,fps,loop in AN:
        if n.startswith('auferstanden') and a in('witz','ko'): continue
        L=[einzel(n,a,i/z if loop else i/(z-1)) for i in range(z)]
        for i,b in enumerate(L):
            q=np.asarray(b)[...,3]>8
            if q[0].any() or q[-1].any() or q[:,0].any() or q[:,-1].any(): print('Rand',n,a,i)
        G.append((a,fps,loop,L))
    return n,G
def packe(j):
    # Alle Bilder eng in eine Datei, dazu die SpriteFrames fuer Godot. Gleiche Bilder liegen nur einmal darin
    Z0,n=j; _,G=bilder(n); A=[]; nr={}; wo=[]
    for *_,L in G:
        for b in L:
            k=b.tobytes()
            if k not in nr: nr[k]=len(A); A.append(b)
            wo.append(nr[k])
    bb=[b.getbbox() or (0,0,1,1) for b in A]; fl=sum((x[2]-x[0]+2)*(x[3]-x[1]+2) for x in bb); W=min(2048,max(256,int((fl*1.08)**.5))); W+=-W%4; pos={}; x=y=h=0
    for i in sorted(range(len(A)),key=lambda i:-(bb[i][3]-bb[i][1])):
        w_,h_=bb[i][2]-bb[i][0]+2,bb[i][3]-bb[i][1]+2
        if x+w_>W: x=0; y+=h; h=0
        pos[i]=(x+1,y+1); x+=w_; h=max(h,h_)
    Hh=y+h; Hh+=-Hh%4; o=Image.new('RGBA',(W,Hh)); [o.paste(b.crop(bb[i]),pos[i]) for i,b in enumerate(A)]
    o.save(Z0+'figuren/'+n+'.png',optimize=True); w,hh=A[0].size
    s=f'[gd_resource type="SpriteFrames" format=3]\n\n[ext_resource type="Texture2D" path="{n}.png" id="1"]\n'
    for i,q in enumerate(bb): bw,bh=q[2]-q[0],q[3]-q[1]; s+=f'\n[sub_resource type="AtlasTexture" id="b{i}"]\natlas = ExtResource("1")\nregion = Rect2({pos[i][0]}, {pos[i][1]}, {bw}, {bh})\nmargin = Rect2({q[0]}, {q[1]}, {w-bw}, {hh-bh})\n'
    s+='\n[resource]\nanimations = ['; T_=[]; i=0
    for a,f,l,L in G: T_.append('{\n"frames": ['+', '.join('{\n"duration": 1.0,\n"texture": SubResource("b%d")\n}'%wo[i+j] for j in range(len(L)))+'],\n"loop": %s,\n"name": &"%s",\n"speed": %.1f\n}'%(str(l).lower(),a,f)); i+=len(L)
    open(Z0+'figuren/'+n+'.tres','w').write(s+', '.join(T_)+']\n'); _,_,_,_,ox,oy,_,_,fak=F[n]
    return 'figuren/'+n,{'bild':[w,hh],'fuss':[ox*2,oy*2],'speicher_kb':W*Hh*4//1024,'faktor':fak}
if __name__=='__main__':
    if sys.argv[1]=='bogen':
        n,G=bilder(sys.argv[3]); w,h=G[0][3][0].size; sp=8; Z_=[]
        for a,_,_,L in G: Z_+= [L[::3]] if a=='laufen' else [L[::2]] if a=='warten' else [L[i:i+sp] for i in range(0,len(L),sp)]
        B=Image.new('RGBA',(w*sp,h*len(Z_)),(150,160,130,255))
        for y,r in enumerate(Z_): [B.alpha_composite(b,(x*w,y*h)) for x,b in enumerate(r)]
        B.save(sys.argv[2]); print(B.size)
    else:
        Z0=sys.argv[1].rstrip('/')+'/'; L=[n for n in F if len(sys.argv)<3 or any(q in n for q in sys.argv[2:])]
        with Pool(4) as p: R=dict(p.imap_unordered(packe,[(Z0,n) for n in L],1))
        m=json.load(open(Z0+'uebersicht.json'))
        for k,v in R.items(): alt=m.get(k,{}); v['breit'],v['hoch']=alt.get('breit',alt.get('bild',v['bild'])[0]),alt.get('hoch',alt.get('fuss',v['fuss'])[1]); m[k]=v
        json.dump(m,open(Z0+'uebersicht.json','w'),indent=1,ensure_ascii=False); print({k:v['speicher_kb'] for k,v in R.items()})

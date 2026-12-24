# Trickfilm-Zeichner: dieselben Figuren wie mit toon.py, aber mit Haltungslinie, Nachschwingen, Wischbildern und lebendigem Strich.
# Wer hier zeichnet, bekommt je Bewegung so viele Bilder wie er will. Anleitung: LIESMICH.md in diesem Ordner.
import os, json, numpy as np
from toon import *
from PIL import Image
glatt=ease
def raus(t): t=min(max(t,0),1); return 1-(1-t)**3            # schnell los, weich an
def rein(t): t=min(max(t,0),1); return t**3                  # weich los, schnell an
def feder(t,n=1.5,d=4): return 1-cos(2*pi*n*t)*np.exp(-d*t)  # schwingt ueber 1 hinaus und kommt zur Ruhe
def posen(u,*ks):
    # ks: (Zeit, {wert:zahl}[, Kurve]). Zwischen zwei Posen wird mit der Kurve der zweiten gemischt, fehlende Werte gelten als 0
    if u<=ks[0][0]: return dict(ks[0][1])
    for A,B in zip(ks,ks[1:]):
        if u<=B[0]:
            t=(B[2] if len(B)>2 else glatt)((u-A[0])/max(1e-6,B[0]-A[0])); return {k:lerp(A[1].get(k,0),B[1].get(k,0),t) for k in {*A[1],*B[1]}}
    return dict(ks[-1][1])
class F(T):
    # Leinwand mit Verformung der ganzen Figur. Alles in Figureneinheiten, Fuss bei 0,0, y nach oben
    def __init__(s,w,h,ox,oy,ink=1.25,nr=0,hoch=56):
        super().__init__(w,h,ox,oy,ink); s.nr=nr; s.hoch=hoch; s.dk=False; s.lid=INK
        s.bieg=lambda h:0.      # seitlicher Versatz je Hoehe (0 Fuss, 1 Scheitel)
        s.dehn=1.; s.kipp=0.; s.weg=(0.,0.)   # ganze Figur strecken (>1 lang und duenn), neigen, verschieben
        s.wisch=None            # (dx,dy,streifen): verwischt gegen die Bewegungsrichtung
        s.zitter=.3; r=np.random.RandomState(977+nr*31); s._p=r.uniform(0,2*pi,6); s._b=r.uniform(.1,1,64)
        s.kopf=[]               # Stellen, an denen eine Kopfbedeckung sitzt, siehe anker
        s.druck=.5              # so viel dicker ist der Strich auf der Schattenseite
    def _w(s,x,y):
        h=max(0.,y)/s.hoch; x+=s.bieg(h)*s.hoch*.5
        if s.dehn!=1: x,y=x/sqrt(s.dehn),y*s.dehn
        if s.kipp: x,y=x*cos(s.kipp)-y*sin(s.kipp),x*sin(s.kipp)+y*cos(s.kipp)
        if s.wisch:
            dx,dy,mitte=s.wisch; L=hypot(dx,dy) or 1; q=(x-mitte[0])*dx/L+(y-mitte[1])*dy/L   # wie weit vorn liegt der Punkt?
            z=(-(x-mitte[0])*dy+(y-mitte[1])*dx)/L; k=min(1,max(0,.5-q/(s.hoch*.7)))          # hinten zieht es Faeden
            b=.3+.7*sin(z*.24+s._p[0])**2; x-=dx*k*b; y-=dy*k*b
        z=s.zitter; p=s._p
        if z: x,y=x+z*sin(x*.21+y*.13+p[0])+z*.5*sin(y*.47+p[1]),y+z*sin(y*.19-x*.16+p[2])+z*.5*sin(x*.43+p[3])
        return x+s.weg[0],y+s.weg[1]
    def P(s,p):
        a,b,c,d,e,f=s.M[-1]; k=S*SS; r=[]; v=None
        for x,y in p:
            n=(a*x+b*y+e,c*x+d*y+f)
            if v is not None:
                m=int(hypot(n[0]-v[0],n[1]-v[1])/3)
                for i in range(1,m+1): t=i/(m+1); r.append((lerp(v[0],n[0],t),lerp(v[1],n[1],t)))
            r.append(n); v=n
        return [((X+s.ox)*k,(s.oy-Y)*k) for X,Y in (s._w(*q) for q in r)]
    def shape(s,p,c,ink=None,shade=None,off=(-1.6,2.2)):
        w=s.ink if ink is None else ink
        if s.druck and w>.6: k=S*SS*s.druck*w*.8; q=[(x+k*.8,y+k) for x,y in s.P(p)]; s.d.line(q+q[:2],fill=INK+(255,),width=int(w*2*S*SS),joint='curve')
        super().shape(p,c,ink,shade,off)
    def line(s,p,w,c=INK):
        # runde Gelenke, sonst reissen dicke Schlaeuche in Kurven auf
        super().line(p,w,c); k=S*SS
        if w*k>8: [s.d.ellipse((x-w*k,y-w*k,x+w*k,y+w*k),fill=c+(255,)) for x,y in s.P(p)[1:-1]]
    def anker(s,x,y):
        # Hier sitzt der Hut (rang.py). Merkt sich Ort und Neigung samt aller Verformungen, zeichnet nichts
        a,b,c,d,e,f=s.M[-1]; o,h=(s._w(a*u+b*v+e,c*u+d*v+f) for u,v in((x,y),(x,y-9))); s.kopf.append((o[0],o[1],atan2(h[0]-o[0],o[1]-h[1])))
    # ---- Zutaten
    def bogen(s,m,r,a0,a1,b,c,sh=None,strich=3):
        # Wischbogen einer Waffe oder Faust um m, von a0 (duenner Schwanz) nach a1 (volle Breite b)
        n=22; A=np.linspace(a0,a1,n); B=[b*(i/(n-1))**.8 for i in range(n)]; rr=r if hasattr(r,'__len__') else (r,r)
        o=[(m[0]+(rr[0]+q/2)*cos(a),m[1]+(rr[1]+q/2)*sin(a)) for a,q in zip(A,B)]; i=[(m[0]+(rr[0]-q/2)*cos(a),m[1]+(rr[1]-q/2)*sin(a)) for a,q in zip(A,B)]
        s.shape(o+i[::-1],c,None,sh,(0,b*.22))
        for j in range(strich): z=(j+1)/(strich+1)-.5; q0=int(n*(.12+.2*s._b[j])); q1=int(n*(.55+.35*s._b[j+9])); s.line([(m[0]+(rr[0]+z*B[t])*cos(A[t]),m[1]+(rr[1]+z*B[t])*sin(A[t])) for t in range(q0,q1)],.4)
    def tempo(s,x,y,l,n=3,ab=6,r=pi,w=.8):
        # Tempostriche hinter der Figur
        for i in range(n): z=(i-(n-1)/2)*ab; q=l*(.6+.5*s._b[i+20]); o=6*s._b[i+30]; s.line([(x+cos(r)*o-sin(r)*z,y+sin(r)*o+cos(r)*z),(x+cos(r)*(o+q)-sin(r)*z,y+sin(r)*(o+q)+cos(r)*z)],w)
    def schweiss(s,x,y,u,n=2,c=H('bfeaff')):
        for i in range(n): v=(u+i/n)%1; s.push(x-6*v-3*i,y+9*v-8*v*v,.6+.5*i); s.shape(cat([(0,3.2),(-1.5,0),(0,-1.4),(1.5,0)],5),c,s.ink*.6); s.pop()
def weit(u): return ease(u/.62) if u<.62 else 1+.05*sin((u-.62)*50)   # Ausholen als Folge: so weit ist der Koerper gespannt, die letzten zwei Bilder zittern
class Gang:
    # Bewegung einer Figur. Liefert dieselben Werte wie toon.G (y sx sy lean f k eye w arm), alte Zeichnungen laufen damit unveraendert.
    # Bewegungen: move idle hol atk hit die flug gag. u laeuft von 0 bis 1.
    def __init__(g,an,u,L=9,h=6,b=2.5,e=None):
        e=e or {}; w=2*pi*u; g.an={'hol':'atk','flug':'idle','gag':'idle'}.get(an,an); g.echt=an; g.u=u; g.w=w; g.y=0; g.sx=g.sy=1; g.lean=0; g.hit=0; g.k=0; g.eye='auf'; g.arm=sin(w); g.f=[(-4,0,0),(4,0,0)]
        wt=e.get('wucht',1.) # 1 normal, groesser schwerer
        if an=='move':
            g.f=[schritt(u,L,h,e.get('halt',.5)),schritt(u+.5,L,h,e.get('halt',.5))]
            q=(2*u-.10)%1 # 0 kurz nach dem Aufsetzen: tief, dann hoch, oben haengen bleiben
            hoch=sin(pi*min(1,max(0,(q-.12)/.88)))**(.7/wt); tief=np.exp(-((q if q<.6 else q-1)/.13)**2)
            g.y=b*(1.25*hoch-.55*tief*wt); g.sy=1+.07*hoch-.15*tief*wt; g.lean=e.get('neig',-.08)+.03*sin(2*w); g.arm=sin(w+.25*sin(2*w))
        if an=='idle': a=sin(2*w); g.sy=1+.055*a-.02*cos(4*w); g.y=0
        if an=='hol': g.k=-1.12-.07*sin(w*2); g.sy=.86+.02*sin(w*2)
        if an=='atk':
            g.k=key(u,(0,.55),(.111,1.3),(.24,1.2),(.45,.82),(.62,.95),(1,.12)); g.sy=key(u,(0,1.16),(.111,.9),(.24,.94),(.45,1.06),(.7,.98),(1,1))
        if e.get('schwung'): # Truppen: Das Ausholen laeuft auf den Schlag zu, der Einschlag quetscht haerter und schwingt laenger nach
            if an=='hol': v=weit(u); g.k=-.5-.85*v; g.sy=1.05-.27*v
            if an=='atk': g.sy=key(u,(0,1.3),(.111,.72),(.24,.8),(.42,1.16),(.62,.93),(.82,1.04),(1,1))
        if g.k: g.lean=-.24*g.k*e.get('lehn',1)
        if an=='hit':
            g.sy=key(u,(0,.5),(.14,.58),(.4,1.2),(.62,.92),(.82,1.05),(1,1)); g.eye='kreuz' if u<.6 else 'auf'; g.lean=.32*(1-ease(u))
        if an=='die': q=min(1,u/.3); g.sy=1-.6*q; g.eye='kreuz'
        if an=='flug': g.sy=1.16+.03*sin(w); g.lean=.12*sin(w); g.f=[(-7+3*sin(w),5+3*cos(w),-.7),(7+3*cos(w),2-3*sin(w),.5)]; g.y=6
        g.sx=1/g.sy
        if an=='flug': g.arm=sin(w*2)
    def body(g,c,hip): c.push(0,hip+g.y,g.lean,g.sx,g.sy)
def schritt(p,L,h,halt=.5):
    # Fuss: aufsetzen, am Boden nach hinten, abrollen, Knie hoch, vorn kurz stehen bleiben und zuklappen
    p%=1
    if p<halt: v=p/halt; return (L*(1-2*v),0,.45*max(0,1-v*7)-.35*max(0,v*5-4))
    v=(p-halt)/(1-halt); return (-L+2.12*L*ease(v*1.12)-.12*L*ease((v-.85)/.15),h*sin(pi*v**.85),key(v,(0,-.7),(.35,-.95),(.8,.5),(1,.45)))
def haltung(c,an,u,e):
    # Haltungslinie, Nachschwingen und Wischbild fuer die ganze Figur
    if e.get('dehn'): # fuer Zeichnungen, die sich nicht selbst stauchen
        c.dehn={'hol':.84+.02*sin(2*pi*u),'atk':key(u,(0,1.12),(.15,.92),(.45,1.05),(1,1)),'hit':key(u,(0,.55),(.2,.62),(.45,1.18),(.7,.94),(1,1)),'move':1+.05*sin(4*pi*u-1)}.get(an,1)
    B=e.get('bieg',1.); lag=e.get('lag',.16); w=2*pi*u
    if an=='move': st=e.get('stolz',0.); c.bieg=lambda h:(st+B*.13*sin(2*(w-2*pi*lag*h)-.9))*h**1.6
    elif an=='idle': c.bieg=lambda h:B*.07*sin(w-2*pi*lag*1.6*h)*h**1.5
    elif an=='hol': c.bieg=lambda h:-B*(.34+.02*sin(w*2))*h**1.7
    elif an=='atk' and e.get('schwung'): c.bieg=lambda h:B*key(max(0,u-lag*.6*h),(0,-.25),(.111,.66),(.26,.5),(.46,-.24),(.66,.14),(.85,-.05),(1,0))*h**1.6
    if an=='hol' and e.get('schwung'): v=weit(u); c.bieg=lambda h:-B*(.12+.42*v)*h**1.7
    if an=='atk' and e.get('schwung') and u<.05 and any(e.get('wisch',(20,0))): c.wisch=(*e.get('wisch',(20,0)),(6,c.hoch*.45))
    if an=='atk' and not e.get('schwung'):
        c.bieg=lambda h:B*key(max(0,u-lag*.5*h),(0,-.05),(.111,.42),(.3,.34),(.5,-.10),(.72,.07),(1,0))*h**1.6
        if u<.05:
            dx,dy=e.get('wisch',(20,0))
            if dx or dy: c.wisch=(dx,dy,(6,c.hoch*.45))
    if an=='hit': c.bieg=lambda h:-B*key(max(0,u-lag*.6*h),(0,.5),(.25,.3),(.5,-.22),(.75,.1),(1,0))*h**1.5
    if an=='flug': c.bieg=lambda h:B*.10*sin(w-5*h)*h
# ---- Rendern und Packen. e (Eigenart): alle Werte fuer Gang und haltung, dazu "bilder" zum Aendern der Anzahl
BILDER={'move':24,'idle':16,'hol':4,'atk':10,'hit':8,'die':12,'flug':4,'gag':28}
NAMEN=[('move','laufen',24,True),('idle','warten',16,True),('hol','ausholen',10,True),('atk','angriff',14,False),('hit','getroffen',28,False),('die','sterben',18,False),('flug','flug',14,True),('gag','faxen',20,False)]
WILD={'hol2':'hol','atk2':'atk'} # uebertriebene Fassung ab Stufe 3, dieselbe Zeichnung mit e['wild']=1
POINTE={'hol3':'hol','atk3':'atk'} # Schlusspointe, siehe pointen.py
SCHLEIFE={'move','idle','hol','flug'}
def bild(f,gr,an,i,n,e,ink=1.25):
    w,h,ox,oy=gr; c=F(w,h,ox,oy,e.get('ink',ink),i+97*list(BILDER).index(an),e.get('hoch',56)); u=i/n if an in SCHLEIFE and not(an=='hol' and e.get('schwung')) else i/max(1,n-1)
    if not(an=='die' and u>.3): haltung(c,an,u,e)
    f(c,an,u); return c.out()
def folge(f,gr,an,e): n=e.get('bilder',{}).get(an,BILDER[an]); return [bild(f,gr,an,i,n,e) for i in range(n)]

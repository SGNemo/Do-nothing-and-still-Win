# Hinweis: Die Landschaft kommt seit 23.12.2026 aus kulissen.py, hier zaehlen nur noch die Figuren.
# Figuren, Landschaft und Laternen fuer Welt 3 (Krimi). Braucht wie western.py toon.py, neu.py, diener.py, paket.py,
# dazu western.py unter dem Namen western_fig.py und welten.py (design/welten/werkstatt).
# Aufruf: python3 krimi.py <Ordner stil/> [Probebild]
import sys; ARG=list(sys.argv)
import western_fig as W
from western_fig import *
from neu import *
import welten as V
from western2 import bunt
def schattenmann(c,an,u):
    # Nur Hut, Augen und Grinsen. Schleicht, greift mit beiden Haenden zu, geblendet reisst er sie hoch
    w=2*pi*u; g=G('idle',u); g.eye='kreuz' if an=='hit' else 'auf'; c.dk=True; T1,T2=H('2b2634'),H('17121d'); L1_,D1_=H('e9e5df'),H('3f3848')
    k=key(u,(0,0),(.4,-1),(.62,1),(1,0)) if an=='atk' else 0
    sx,sy=1+.05*k,1-.06*k; lean=.03*sin(w)
    if an=='move': lean=.07*sin(w); sy=1+.035*sin(w*2)
    if an=='hit': lean=.10*sin(w*2); sy=.95+.03*sin(w*3)
    c.push(0,4,lean,sx,sy); f=5*sin(w) if an!='hit' else 3*sin(w*3)
    c.shape(cat([(-70+f,0),(-48,22),(-44,62),(-30,88),(0,94),(30,88),(44,62),(50,22),(74+f,0),(44+f,7),(24,-1),(4+f,6),(-18,-1),(-40+f,6)],8),T1,None,T2,(-10,4))
    for s in(-1,1):
        if an=='hit': h=(s*(50+3*sin(w*2+s)),124+4*cos(w*2+s)); a0=pi/2-s*.25
        elif an=='atk': h=(s*(80-16*max(k,0))+34*max(k,0),48+40*max(-k,0)-20*max(k,0)); a0=(0 if s>0 else pi)+(s*.9 if k<0 else -s*.5)*abs(k)
        else: h=(s*78+4*sin(w+s),46+7*cos(w+s*1.4)); a0=0 if s>0 else pi
        c.hose((s*36,70),h,58,-s,5.4,T1); c.push(h[0],h[1],a0)
        for i,q in enumerate((.9,.45,0,-.45)):
            z=s if a0!=pi/2-s*.25 else -s; q+=.08*sin(w*2+i)
            p=q3((0,0),(14*cos(q*z+.5*z),14*sin(q*z+.5*z)),(27*cos(q*z),27*sin(q*z)),8); c.line(p,3+c.ink*.8); c.line(p,3,L1_)
        c.ell(0,0,8,8,L1_); c.pop()
    c.shape(cat([(-40,56),(-34,86),(-14,76),(4,58),(20,76),(40,86),(46,56),(4,36)],7),D1_,None,T2,(-2,4))
    for s in(-1,1):
        if an=='hit': c.ell(6+s*14,92,10.5,11,WHITE); [c.line([(6+s*14-6,92-6*q),(6+s*14+6,92+6*q)],2.4) for q in(-1,1)]
        else: boese(c,6+s*14,92,10.5,g,s)
    if an=='hit': c.shape(cat([(-8,72),(6,75),(20,72),(16,56),(6,52),(-4,57)],7),INK,c.ink*.8); c.ell(7,58,7,3.4,M1,0,0)
    else: b=5*max(k,0); c.shape(cat([(-20,74),(6,67),(34,76),(26,60-b),(6,54-b),(-12,59-b)],7),WHITE,c.ink*.8); [c.line([(x,72-abs(x-6)*-.08),(x*.9,57-b)],.8) for x in(-10,-2,6,14,22)]
    V.fedora(c,4,107+(10+4*sin(w*2) if an=='hit' else 4*max(k,0)),-.04+(.16*sin(w*2) if an=='hit' else 0),2.7,T1,T2,L2); c.pop()
def sch(c,an,u):
    if an=='die' and u>.35: return puff(c,(u-.35)/.65,64,54,*PG)
    schattenmann(c,'hit' if an=='die' else an,u)
def vb(f,*F):
    # wie farbig(), aber mit allen sechs Farben: die Krimi-Figuren sind sonst auch als Auferstandene fast weiss
    def h(c,an,u):
        N=('K1','K0','M1','M2','L1','L2','boese'); alt=[getattr(V,n) for n in N]
        def lieb(c,x,y,r,g,s,look=(.25,0)): c.eye(x,y,r*(1.25 if s<0 else .95),look,g.eye,1.2)
        for n,v in zip(N,F+(lieb,)): setattr(V,n,v)
        try: f(c,an,u)
        finally:
            for n,v in zip(N,alt): setattr(V,n,v)
    return h
KRIMI={'gegner-krimi-ganove':(P(V.ganove),150,112,54,96,1.3,GEG_,1.08),'gegner-krimi-langfinger':(P(V.langfinger),150,100,54,84,1.3,GEG_,1.08),'gegner-krimi-motte':(P(V.motte),120,88,60,62,1.3,GEG_,1.0),
 'boss-krimi-schattenmann':(sch,310,214,150,186,2,GEG_,1.12),
 'auferstanden-krimi-ganove':(tod(vb(V.ganove,H('2f6fd0'),H('1d4a96'),H('ffb52e'),H('d08a10'),H('ffd84a'),H('e0ac24')),18,16),150,112,54,96,1.3,EIG_,1.0),
 'auferstanden-krimi-langfinger':(tod(vb(V.langfinger,H('e2574c'),H('a6322c'),H('4fb85a'),H('2f8a3e'),H('fff0c8'),H('e6cf98')),18,16),150,100,54,84,1.3,EIG_,1.0),
 'auferstanden-krimi-motte':(tod(vb(V.motte,H('2f8a9e'),H('1d6474'),H('ff8ac0'),H('d8589a'),H('ffe58a'),H('e6c25a')),18,16),120,88,60,62,1.3,EIG_,.95)}
def briefkasten(c,s): c.shape([(-3,-2),(-3,16),(3,16),(3,-2)],H('5a5668')); c.shape(cat([(-11,14),(-11,36),(-6,43),(6,43),(11,36),(11,14),(0,12.6)],5),H('3f6bb0'),None,H('2a4a80'),(-3,1)); c.shape([(-7,33),(7,33),(7,35.6),(-7,35.6)],INK,0); c.shape([(-5,20),(5,20),(5,28),(-5,28)],H('fff0c8'),c.ink*.6)
def zeitung(c,s): c.shape([(-14,1),(-3,8),(14,4),(3,-4)],H('d8d0bc'),None,H('b0a68e'),(-1,1)); [c.line([(-8+i*4,2.6+i*.6-j*2.2),(-5+i*4,4.2+i*.6-j*2.2)],.6) for i in range(4) for j in(0,1)]
def bank(c,s): [c.shape([(x-2,-2),(x-2,20),(x+2,20),(x+2,-2)],H('4a4658')) for x in(-22,22)]; c.shape([(-28,10),(-28,14),(28,14),(28,10)],H('9a7048'),None,H('6e4c30')); [c.shape([(-28,y),(-28,y+5),(28,y+5),(28,y)],H('9a7048'),None,H('6e4c30')) for y in(18,26)]
DINGE={'tonne':(V.tonne,0,44,66),'hydrant':(V.hydrant,0,34,52),'kiste':(V.kiste,0,44,58),'briefkasten':(briefkasten,0,40,68),'bank':(bank,0,70,56),'zeitung':(zeitung,0,44,36),'gully':(V.gully,0,44,36),'haus-1':(V.haus,0,120,158),'haus-2':(V.haus,1,100,188),'haus-3':(V.haus,2,120,158)}
def ding(n):
    f,s,w,h=DINGE[n]; c=T(w,h,w//2,h-18,1.6 if n.startswith('haus') else 1.2); f(c,s); a=V.klein(c.out()); q=np.asarray(a)[...,3]>8
    if q[0].any() or q[-1].any() or q[:,0].any() or q[:,-1].any(): print('Rand',n)
    return a
if __name__=='__main__':
    if len(ARG)>2:
        z=[]
        for n,(f,w,h,ox,oy,ink,rnd,fak) in KRIMI.items():
            r=[]
            for an,u in(('move',.1),('move',.6),('idle',.3),('atk',.4),('atk',.66),('hit',.5)):
                c=T(w,h,ox,oy,ink); c.dk=False; f(c,an,u); r.append(V.rand(V.klein(c.out()),rnd,2 if rnd==EIG_ else 1.4))
            z.append(r)
        z.append([ding(n) for n in DINGE])
        B=Image.new('RGBA',(max(sum(q.width for q in r) for r in z),sum(max(q.height for q in r) for r in z)),(110,112,120,255)); y=0
        for r in z:
            x=0
            for q in r: B.alpha_composite(q,(x,y)); x+=q.width
            y+=max(q.height for q in r)
        B.save(ARG[2]); sys.exit()
    W.FIG.clear(); W.FIG.update(KRIMI)
    with Pool(4) as p: R=dict(p.map(W.job,list(KRIMI),1))
    L=[]
    for s in(0,1): c=T(44,104,22,86,1.2); V.laterne(c,s); L.append(V.klein(c.out()))
    R['figuren/krimi-laterne']=W.PK.packe('figuren/krimi-laterne',[('warten',10,True,[L[0]]),('aus',10,True,[L[1]])],(22,86))
    for n in DINGE: ding(n).save(Z0+'landschaft/krimi-%s.png'%n,optimize=True)
    m=json.load(open(Z0+'uebersicht.json')); m.update(R); json.dump(m,open(Z0+'uebersicht.json','w'),indent=1,ensure_ascii=False); print({k:v.get('speicher_kb') for k,v in R.items()})

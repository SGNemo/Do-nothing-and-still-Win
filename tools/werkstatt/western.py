# Hinweis: Die Landschaft kommt seit 23.12.2026 aus kulissen.py, hier zaehlen nur noch die Figuren.
# Braucht toon.py, neu.py, diener.py, paket.py (design/figuren) und welten.py (design/welten/werkstatt) im selben Ordner.
# Figuren und Landschaft fuer Welt 2, packt sie wie paket.py. Aufruf: python3 western_fig.py <Ordner stil/>
import sys; Z0=sys.argv[1]
import welten as V, json, os
from neu import *
import neu as Q, diener as DI
V.Q=Q
def lokf(c,an,u):
    if an=='die' and u>.35: return puff(c,(u-.35)/.65,78,60,*PG)
    if an=='hit': c.push(5*sin(u*20),0,.07*sin(u*14)); V.lok(c,'move',u*.5); c.pop(); return
    if an=='atk': k=key(u,(0,0),(.4,-1),(.65,1),(1,0)); c.push(9*k,0,-.09*k); V.lok(c,'move',u); c.pop(); return
    if an=='idle': c.push(0,1.2*sin(4*pi*u)); V.lok(c,'move',0); c.pop(); return
    if an=='die': c.push(0,0,.2*u/.35); V.lok(c,'move',u); c.pop(); return
    V.lok(c,an,u)
def farbig(f,k1,k0,m1,m2):
    # Auferstandener: gleiche Form, bunt, liebe Augen. welten.py holt sich die Farben aus dem eigenen Modul
    def h(c,an,u):
        N=('K1','K0','M1','M2','boese'); alt=[getattr(V,n) for n in N]
        def lieb(c,x,y,r,g,s,look=(.25,0)): c.eye(x,y,r*(1.25 if s<0 else .95),look,g.eye,1.2)
        for n,v in zip(N,(k1,k0,m1,m2,lieb)): setattr(V,n,v)
        try: f(c,an,u)
        finally:
            for n,v in zip(N,alt): setattr(V,n,v)
    return h
P=lambda f:tod(f,18,16,*PG)
GEG_,EIG_=(18,13,17),(219,255,158)
FIG={'gegner-western-kaktus':(P(V.kaktus),104,100,52,88,1.3,GEG_,1.05),'gegner-western-reiter':(P(V.reiter),180,116,72,96,1.3,GEG_,1.05),'gegner-western-revolver':(P(V.revolver),176,112,56,96,1.4,GEG_,1.1),
 'boss-western-gegenzug':(lokf,320,236,150,208,2,GEG_,1.12),
 'auferstanden-western-kaktus':(tod(farbig(V.kaktus,H('4fb85a'),H('2f8a3e'),H('ff8a2e'),H('c05a10')),18,16),104,100,52,88,1.3,EIG_,1.0),
 'auferstanden-western-revolver':(tod(farbig(V.revolver,H('3f9fe0'),H('2468a8'),H('ff5fae'),H('c03a80')),18,16),176,112,56,96,1.4,EIG_,1.0)}
AN=[('laufen',14,True,'move'),('warten',10,True,'idle'),('angriff',17,False,'atk'),('getroffen',36,False,'hit'),('sterben',18,False,'die')]
def job(n):
    import re
    f,w,h,ox,oy,ink,rnd,fak=FIG[n]; G=[]
    for name,fps,loop,an in AN:
        L=[]
        for i in range(12):
            c=T(w,h,ox,oy,ink); c.dk=False; f(c,an,i/12 if loop else i/11); b=V.rand(V.klein(c.out()),rnd,2 if rnd==EIG_ else 1.4)
            q=np.asarray(b)[...,3]>8
            if q[0].any() or q[-1].any() or q[:,0].any() or q[:,-1].any(): print('Rand',n,an,i)
            L.append(b)
        G.append((name,fps,loop,L))
    PK.Z=Z0; e=PK.packe('figuren/'+n,G,(ox,oy)); e['faktor']=fak; return 'figuren/'+n,e
sys.argv=[sys.argv[0],Z0]
src=open('paket.py').read(); i=src.index('def packe('); j=src.index('def hol(')
import types; PK=types.SimpleNamespace(); ns={'Image':Image,'os':os,'Z':Z0}; exec(src[i:j],ns); PK.packe=ns['packe']
if __name__=='__main__':
    with Pool(4) as p: R=dict(p.map(job,list(FIG),1))
    # Waggon als Bild mit einer Bewegung, damit ihn auch die Karten zeigen koennen
    for i,n in enumerate(('wagen-1','wagen-2','wagen-3')):
        c=T(140,82,70,64,1.2); V.wagen(c,i); b=V.klein(c.out())
        if i==0: R['figuren/western-wagen']=ns['packe']('figuren/western-wagen',[('warten',10,True,[b])],(70,64))
        b.save(Z0+f'landschaft/western-{n}.png',optimize=True)
    for a,b in {'saeule':'saeule','schaedel':'schaedel','tafel-1':'tafel-1','tafel-2':'tafel-2','rad':'rad','laeufer':'laeufer'}.items():
        f,s,w,h=V.PR[a]; c=T(w,h,w//2,h-6-6,1.2); f(c,s); V.klein(c.out()).save(Z0+f'landschaft/western-{b}.png',optimize=True)
    m=json.load(open(Z0+'uebersicht.json')); m.update(R); json.dump(m,open(Z0+'uebersicht.json','w'),indent=1,ensure_ascii=False); print({k:v.get('speicher_kb') for k,v in R.items()})

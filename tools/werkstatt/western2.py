# Zweiter Schwung Figuren fuer Welt 2: Duellant, Abkuppler, Pulverfass, Goldreiter.
# Laeuft neben western_fig.py: python3 western2.py <Ordner stil/> [Probebild]
import sys; ARG=list(sys.argv)
import western_fig as W
from western_fig import *
from neu import *
import welten as V
hut=V.hut
def duellant(c,an,u):
    # lang, duenn, Hut so breit wie die Strasse. In der einen Hand die Taschenuhr, die andere zuckt ueber dem Colt
    if an=='idle': g=G('idle',u,13,9,2.4)
    else: g=G(an,u,13,9,2.4)
    w=g.w; k=g.k; hip=34; c.dk=True
    legs(c,g,hip,37,2.4,8,K1,K0,7)
    for f in g.f: c.shape(star(f[0]-9,f[1]+7,5,2,6,w),L1,c.ink*.7)       # Sporen
    c.push(0,hip+g.y,g.lean*.7+.03*sin(w),g.sx,g.sy)
    a=(-17,62); h=(-40-3*g.arm,40+3*sin(w*2)); c.hose(a,h,34,-1,3)            # Uhr
    c.line([(h[0],h[1]-4),(h[0]-3,h[1]-15)],1.2,L1); uy=h[1]-27
    c.ell(h[0]-3,uy,14,14,L1,0,None,L2,(-2,2)); c.ell(h[0]-3,uy,10.4,10.4,WHITE,0,c.ink*.7); c.ell(h[0]-3,uy+16,3.4,3,L1)
    c.line([(h[0]-3,uy),(h[0]-3,uy+8)],1.1); q=pi/2-(w if an!='idle' else pi*.12*sin(w)); c.line([(h[0]-3,uy),(h[0]-3+6*cos(q),uy+6*sin(q))],1.1,RED); c.glove(h[0],h[1],7,-1)
    sw=3*sin(w)
    c.shape(cat([(-16,74),(-22,40),(-31+sw,-14),(-14+sw,-9),(-4,-16),(8,-9),(25+sw,-15),(21,40),(16,74),(0,79)],8),K1,None,K0,(-4,3))   # Mantel
    c.shape([(-5,74),(-3,8),(5,8),(8,74)],L1,c.ink*.7,L2); [c.ell(2,y,1.6,1.6,INK,0,0) for y in(22,36,50)]
    c.shape(star(-13,56,7.4,3.2,5,pi/2),L1,c.ink*.8)
    c.shape([(-21,16),(22,20),(22,27),(-21,23)],M2); c.shape([(-2,17.5),(7,18.4),(7,26),(-2,25)],L1,c.ink*.7)
    c.push(0,78,.05*sin(w)-.14*max(-k,0)); c.shape(cat([(-15,2),(-16,20),(-9,30),(9,30),(17,20),(16,3),(8,-7),(-6,-7)],7),L1,None,L2,(-3,3)); c.dk=False
    for s in(-1,1): boese(c,4+s*7.4,17,6.2,g,s)
    c.shape(cat([(5,8),(9,13),(13,8),(9,4)],5),L2,c.ink*.7)
    m=1.4*sin(w*2)
    for s in(-1,1): c.shape(cat([(6,3),(6+s*9,6),(6+s*20,2+m),(6+s*24,9+m),(6+s*17,-4),(6+s*7,-2)],6),K1,None)
    hut(c,1,29,.07,2.15,K1,K0); c.pop()
    a=(17,62)                                                                    # Schusshand
    if an=='atk' and k>.2:
        h=(47+4*k,58); c.hose(a,h,32,1,3); c.push(h[0],h[1],.02); c.shape([(-3,-2),(4,-2),(1,-15),(-7,-14)],M1); c.shape([(-6,-1),(32,0),(32,8),(-6,9)],K1,None,K0,(0,2)); c.shape(cat([(2,-3),(2,11),(14,11),(14,-3)],5),L1,None,L2); c.shape([(27,8),(31,8),(30,12)],K1); c.pop(); c.glove(h[0]-2,h[1]-4,7,.1)
        if k>.5: c.shape(star(92,63,19,8,8,.2),WHITE); c.shape(star(91,63,9,4,8,.2),L2,0)
    else:
        c.shape(cat([(20,20),(31,18),(30,-6),(20,-4)],5),M1,None,M2); c.shape(cat([(24,20),(34,24),(33,32),(25,28)],5),L1,None,L2)
        h=(41+2*sin(w*3),27+4*sin(w*2)-6*min(k,0)); c.hose(a,h,40,1,3); c.glove(h[0],h[1],7.4,-1.2,'offen')
    c.pop()
def abkuppler(c,an,u):
    # dicker Gauner auf der Draisine, mit Enterhaken
    g=G('move' if an=='move' else an,u,1,0,0); g.f=[(-10,0,0),(9,0,0)]; w=2*pi*u; k=g.k; pump=sin(w) if an in('move','idle') else .4*k; rot=-(w if an=='move' else .6*k)
    c.dk=False; c.push(0,1.4*abs(sin(w*2))*(an=='move'),0)
    for x in(-42,42):
        c.ell(x,14,14,14,K1,0,None,K0); c.ell(x,14,8.6,8.6,L1,0,c.ink*.7); [c.line([(x-8*cos(a+rot),14-8*sin(a+rot)),(x+8*cos(a+rot),14+8*sin(a+rot))],1.2,K1) for a in(0,pi/3,2*pi/3)]; c.ell(x,14,3,3,M1,0,0)
    c.shape([(-66,20),(-66,30),(64,30),(64,20)],M1,None,M2,(0,3)); [c.line([(x,21),(x,29)],.6) for x in(-44,-22,0,22,44)]
    c.shape([(30,30),(34,58),(40,58),(44,30)],K1,None,K0); c.push(37,58,.32*pump); c.line([(-30,0),(27,0)],3.4); c.line([(-30,0),(27,0)],2,L1); c.line([(-30,-5),(-30,7)],2.6); c.line([(27,-6),(27,6)],2.6); c.pop()
    hx,hy=37-30*cos(.32*pump),58-30*sin(.32*pump); hip=42
    c.push(-16,30); legs(c,g,14,15,2.4,7,K1,K0,14); c.pop()
    c.push(-16,hip+2*pump,g.lean*.5+.07*pump,g.sx,g.sy)
    B=cat([(-26,0),(-35,18),(-31,40),(-16,52),(12,52),(29,40),(33,18),(25,0),(0,-6)],8); c.shape(B,L1,None,L2,(-5,4))      # Ringelhemd
    for y in(6,19,32,44): r=33*max(.2,1-((y-20)/40)**2)**.5; c.line(q3((-r,y),(0,y-6),(r-1,y),18),2.4,K1)
    c.shape(cat([(-28,-2),(-34,12),(0,5),(32,12),(26,-2),(0,-8)],7),K1,None,K0)
    c.shape(cat([(-14,48),(-15,70),(-4,79),(13,78),(21,68),(20,50),(10,42),(-6,42)],7),L1,None,L2,(-3,3))
    for s in(-1,1): boese(c,7+s*7,66,5.8,g,s)
    c.ell(16,60,5,4.4,M1,0,None,M2); zaehne(c,8,52,11,6,5); [c.ell(x,y,.8,.8,INK,0,0) for x,y in((-6,53),(-8,57),(-3,48),(-9,49))]
    c.shape(cat([(-17,74),(-13,90),(6,94),(20,86),(21,75),(2,79)],6),K1,None,K0,(-2,3)); c.shape(cat([(8,76),(22,76),(33,71),(30,68),(18,71)],5),M1,None,M2); c.pop()
    y0=hip+2*pump
    c.hose((8,y0+34),(hx,hy),18,-1,3.2); c.glove(hx,hy,7,.2)                     # pumpt
    if an=='hit': H0=(-46,96)
    else: H0=(-52+42*max(k,0)-6*max(-k,0),104-28*max(k,0)+4*max(-k,0))
    an_=.62-1.17*max(k,0)+.2*max(-k,0)+.08*sin(w)                          # Haken
    c.push(H0[0],H0[1],an_); c.line([(-28,0),(58,0)],3.2); c.line([(-28,0),(58,0)],1.9,M1); hk=q3((58,0),(82,2),(80,-16),10)+q3((80,-16),(76,-28),(62,-20),8); c.line(hk,5.4); c.line(hk,3.2,L1); c.pop()
    c.hose((-42,y0+34),H0,38,1,3.2); c.glove(H0[0],H0[1],7.6,.4); c.pop()
def abk(c,an,u):
    if an=='die' and u>.35: return puff(c,(u-.35)/.65,62,44,*PG)
    abkuppler(c,an,u)
def due(c,an,u):
    if an=='die' and u>.35: return puff(c,(u-.35)/.65,56,52,*PG)
    duellant(c,an,u)
def pulverfass(c,an,u):
    # Fass auf Beinen, die Lunte brennt schon
    g=G(an,u,9,7,3.2); w=g.w; k=g.k; hip=10; c.dk=True
    a=(-14,hip+18+g.y); V.arm(c,a,(-23-4*g.arm,hip+12+8*abs(sin(w))+g.y),14,-1,1.9,4.8,-1); legs(c,g,hip,12,2,5.2,M1,M2,6)
    c.push(0,hip+g.y,g.lean+.11*sin(w)*(an=='move'),g.sx*(1+.22*max(k,0)),g.sy*(1+.12*max(k,0)))
    c.shape(cat([(-14,0),(-19,17),(-14,35),(0,37),(14,35),(19,17),(14,0),(0,-2)],7),K1,None,K0,(-3,2.6)); [c.line(q3((x*.8,1),(x*1.25,17),(x*.8,34),9),.5,M2) for x in(-9,0,9)]
    for y,r in((4.5,16.4),(29.5,16.4)): c.shape([(-r,y),(0,y-1.6),(r,y),(r,y+3.8),(0,y+2.2),(-r,y+3.8)],L1,c.ink*.8,L2,(0,1))
    c.ell(0,35.6,12.6,3.4,M1,0,None,M2)
    f=[(2,36),(4,43),(10+1.5*sin(w),47),(8+2*sin(w),53)]; p=cat(f,6)[:19]; c.line(p,2.1); c.line(p,1.1,L1); x,y=p[-1]
    c.shape(star(x,y+1,8.4+1.6*sin(w*3),3.4,7,w),RED); c.shape(star(x,y+1,4.6,2,7,-w),WHITE,0)
    for s in(-1,1): boese(c,4+s*5.6,21.4,4.6,g,s)
    zaehne(c,4,13.4,9.4,5,5); c.pop()
    a=(15,hip+18+g.y); V.arm(c,a,(24+4*g.arm,hip+12+8*abs(cos(w))+g.y+8*max(k,0)),14,-1,1.9,4.8,.2)
def gold(c,an,u):
    N=('K1','K0','M1','M2','L1','L2'); alt=[getattr(V,n) for n in N]
    for n,v in zip(N,(H('f2b51e'),H('b97a0c'),H('ffd84a'),H('d79a18'),H('fff0b0'),H('e6c25a'))): setattr(V,n,v)
    try: V.reiter(c,an,u); b=1.6*sin(2*pi*u*2); c.push(-16,24+b,.2); c.shape(cat([(-9,-6),(-12,3),(-5,11),(5,11),(12,3),(9,-6)],6),H('c08a4a'),None,H('8a5a2a')); c.shape(cat([(-6,11),(-8,16),(0,14),(8,16),(6,11)],5),H('c08a4a')); c.line([(-5,11.4),(5,11.4)],1.1); c.ell(0,2,4,4,H('ffd84a'),0,c.ink*.7); c.pop()
    finally:
        for n,v in zip(N,alt): setattr(V,n,v)
def bunt(f,*F):
    # wie farbig(), nur fuer die Figuren in dieser Datei
    D=globals(); N=('K1','K0','M1','M2','boese')
    def h(c,an,u):
        alt=[D[n] for n in N]
        def lieb(c,x,y,r,g,s,look=(.25,0)): c.eye(x,y,r*(1.25 if s<0 else .95),look,g.eye,1.2)
        D.update(zip(N,F+(lieb,)))
        try: f(c,an,u)
        finally: D.update(zip(N,alt))
    return h
NEU={'boss-western-duellant':(due,272,248,114,210,2,GEG_,1.1),'boss-western-abkuppler':(abk,252,214,124,186,2,GEG_,1.1),
 'gegner-western-pulverfass':(P(pulverfass),120,112,58,98,1.4,GEG_,1.1),'gegner-western-gold':(P(gold),184,122,74,101,1.3,(120,74,8),1.15),
 'auferstanden-western-pulverfass':(tod(bunt(pulverfass,H('e2574c'),H('a6322c'),H('ffb52e'),H('c97c10')),18,16),120,112,58,98,1.4,EIG_,1.0)}
if __name__=='__main__':
    if len(ARG)>2:
        z=[]
        for n,(f,w,h,ox,oy,ink,rnd,fak) in NEU.items():
            r=[]
            for an,u in(('move',.1),('move',.6),('idle',.3),('atk',.4),('atk',.7),('hit',.5)):
                c=T(w,h,ox,oy,ink); c.dk=False; f(c,an,u); r.append(V.rand(V.klein(c.out()),rnd,2 if rnd==EIG_ else 1.4))
            z.append(r)
        B=Image.new('RGBA',(sum(max(q.width for q in r) for r in [z[0]])*6,sum(r[0].height for r in z)),(214,170,110,255)); y=0
        for r in z:
            x=0
            for q in r: B.alpha_composite(q,(x,y)); x+=q.width
            y+=r[0].height
        B.save(ARG[2]); sys.exit()
    W.FIG.clear(); W.FIG.update(NEU)
    with Pool(4) as p: R=dict(p.map(W.job,list(NEU),1))
    m=json.load(open(Z0+'uebersicht.json')); m.update(R); json.dump(m,open(Z0+'uebersicht.json','w'),indent=1,ensure_ascii=False); print({k:v.get('speicher_kb') for k,v in R.items()})

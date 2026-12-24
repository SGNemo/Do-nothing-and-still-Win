# Diener je Kesselstufe, Koloss, Waechter, Auferstandene, Orte und kleine Dinge
from mehr import *
import neu as Q, mehr as M
SO,SD=H('e07a2a'),H('9c4c14') # orange Schuhe: Erkennungszeichen aller Diener
def spucker(c,an,u):
    g=G(an,u,6,5,2.2); w=g.w; k=g.k; hip=6; A1,B1=H('2ee6b0'),H('149a78'); bk=1+.35*max(-k,0)
    legs(c,g,hip,8,1.4,3.6,SO,SD,2.6); c.push(0,hip+g.y,g.lean,g.sx,g.sy); c.shape(cat([(-9*bk,2),(-11*bk,10),(-7,18),(-8,25+2*sin(w*2)),(-1,20),(7,18),(10*bk,10),(8*bk,2),(0,-2)]),A1,None,B1,(-2,1.8))
    c.eye(-1,14.6,3.8,(.3,.1),g.eye,1.2); c.eye(6,14.6,2.8,(.3,0),g.eye,1.2); r=1+.7*max(k,0)
    c.shape(cat([(3,9),(10,9.6*1),(15*r,11.4),(15.6*r,3),(10,4),(3,3.4)],5),H('ff9ac0'),None,H('d0608c'),(0,1)); c.ell(15.4*r,7.2,1.6+.8*max(k,0),4+1.4*max(k,0),H('6b1420'),0,c.ink*.8); c.pop()
def brocken(c,an,u):
    g=G(an,u,8,5,2.4); w=g.w; k=g.k; hip=7; A1,B1=H('38b85c'),H('1f7a40'); 
    def faust(s):
        h=(s*25+5*s*sin(w)*(an=='move')*s,hip+4+4*cos(w+s)*(an=='move'))
        if an=='atk': h=(lerp(s*24,s*8,min(1,abs(k)))+(20*k if k>0 else 0),lerp(hip+2,hip+42,-k) if k<0 else lerp(hip+2,7,min(k,1)))
        c.hose((-16 if s<0 else 21,hip+(18 if s<0 else 11)+g.y),h,21 if an!='atk' else 32,s,2.4); c.glove(h[0],h[1],8,(-.4 if s>0 else -1))
    faust(-1); legs(c,g,hip,8,2,5,SO,SD,8); c.push(0,hip+g.y,g.lean+.08*sin(w)*(an=='move'),g.sx,g.sy)
    c.shape(cat([(-19,0),(-24,12),(-19,25),(-6,30),(0,38+2*sin(w*2)),(4,30),(18,26),(24,12),(19,0),(0,-3)],7),A1,None,B1,(-3.4,3.4)); c.shape(cat([(-8,2),(-9,11),(4,15),(17,11),(15,1),(4,-2)]),H('b8f08a'),0)
    c.eye(-1,21.6,3.4,(.3,0),g.eye,1.15); c.eye(8.6,21.6,4.6,(.1,0),g.eye,1.15); c.shape(cat([(-6,27),(4,27.6),(14,26.4),(14,29.4),(4,30.6),(-6,30)],4),INK,0)
    c.grin(4,13,9,5+3*max(k,0),0,False); c.shape([(0,13),(8,13),(7.4,8.6),(.6,8.6)],WHITE,c.ink*.5); c.line([(4,13),(4,8.8)],.35); c.pop(); faust(1)
def kracher(c,an,u):
    g=G(an,u,8,7,2.8); w=g.w; hip=5; R,Rd=H('ff5a3c'),H('b8281a')
    if an=='die': return puff(c,u,22,14,H('ffd07a'),H('f09a30'))
    gr=1+.5*u if an=='atk' else 1
    for s in(-1,1): h=(s*11,hip+20+2*sin(w*3+s)+g.y); c.line([(s*5,hip+11+g.y),h],.9); c.ell(h[0],h[1],2.2,2.2,WHITE,0,c.ink*.7)
    legs(c,g,hip,7,1.4,3.2,SO,SD,2.4); c.push(0,hip+g.y,g.lean,g.sx*gr,g.sy*gr); c.shape(cat([(-6.6,-1),(-7,17),(7,17),(6.6,-1)],4),R,None,Rd,(-1.6,1)); c.shape([(-6.8,1.6),(6.8,1.6),(6.8,4.4),(-6.8,4.4)],H('ffe23c'),c.ink*.6)
    c.eye(-.8,12,3.4,(0,.3),g.eye,1.25); c.eye(5,12,2.5,(.3,-.2),g.eye,1.25); c.grin(2.6,7.6,3.6,2,3); c.line(q3((0,17),(1+2*sin(w),21),(5,22)),.95,H('d8b070')); r=3.6+1.4*sin(u*44)+(2*u if an=='atk' else 0); c.shape(star(5.6,22.6,r*1.5,r*.6,7,u*8),H('ffe04a'),c.ink*.8); c.pop()
def amboss(c,an,u):
    # Koloss: wandelnder Amboss mit Riesenfaeusten
    g=G(an,u,10,6,2.6); w=g.w; k=g.k; hip=13; c.dk=True
    def faust(s):
        h=(s*38+6*s*sin(w)*(an=='move')*s,hip+4+5*cos(w+s)*(an=='move'))
        if an=='atk': h=(lerp(s*36,s*10,min(1,abs(k)))+(28*k if k>0 else 0),lerp(hip+2,hip+68,-k) if k<0 else lerp(hip+2,9,min(k,1)))
        c.hose((-18 if s<0 else 25,hip+(34 if s<0 else 25)+g.y),h,36 if an!='atk' else 48,s,3.2); c.glove(h[0],h[1],10.5,(-.4 if s>0 else -1))
    faust(-1); legs(c,g,hip,14,3,6.6,Q.M2,Q.K1,10); c.push(0,hip+g.y,g.lean+.06*sin(w)*(an=='move'),g.sx,g.sy)
    c.shape(cat([(-22,-2),(-22,5),(-14,10),(-12,22),(-24,30),(-46,42),(-44,48),(-24,49),(30,49),(32,30),(14,22),(16,10),(24,5),(24,-2)],5),Q.K1,None,Q.K0,(-4,4)); c.shape([(-20,45.4),(27,45.4),(27,47.4),(-20,47.4)],Q.M1,0)
    for s in(-1,1): Q.boese(c,3+s*7,37,5,g,s)
    Q.zaehne(c,1,27,11,5+2*max(k,0),6); c.pop(); faust(1)
def waechter(c,an,u):
    # goldenes Vorhaengeschloss, bewacht die Kiste
    g=G(an,u,10,7,3); w=g.w; k=g.k; hip=14; c.dk=False; Y,Yd=H('ffc928'),H('c8860e')
    a=(-20,hip+22+g.y); h=(-32-5*g.arm,hip+10+g.y); c.hose(a,h,22,-1,2.6); c.glove(h[0],h[1],7,-1); legs(c,g,hip,15,2.6,6,M2,K1,9)
    c.push(0,hip+g.y,g.lean+.06*sin(w)*(an=='move'),g.sx,g.sy); hb=3*max(0,sin(w*2)) if an in('move','idle') else 9*max(k,0)
    c.line([(-13,36)]+el(0,46+hb,13,14,0,20,pi,0)+[(13,36)],4.2+c.ink); c.line([(-13,36)]+el(0,46+hb,13,14,0,20,pi,0)+[(13,36)],4,L2)
    c.shape(cat([(-23,1),(-25,20),(-22,38),(0,41),(22,38),(25,20),(23,1),(0,-3)],7),Y,None,Yd,(-4,4)); c.shape(cat([(-18,18),(-16,30),(-8,34),(-10,30),(-14,24)]),H('fff0a0'),0)
    for s in(-1,1):
        if g.eye=='kreuz': c.eye(5+s*7,26,5,(0,0),'kreuz')
        else: x=5+s*7; c.ell(x,26,5,5.6,WHITE,0,c.ink*.75); c.ell(x+1.4,25.6,2.8,3.4,RED,0,0); c.ell(x+1.6,25.6,1.1,1.6,INK,0,0); c.line([(x-6,29-2.6*s),(x+6,29+2.6*s)],1.5)
    c.ell(5,14,4.2,4.2,INK,0,0); c.shape([(3,13),(7,13),(8.6,3),(1.4,3)],INK,0); c.pop()
    a=(24,hip+15+g.y); h=(33+4*g.arm+12*max(k,0),hip+12+g.y+16*max(-k,0)); c.hose(a,h,22+8*max(k,0),-1,2.6); c.glove(h[0],h[1],7.4+2*max(k,0),.2)
def bunt(f,k1,k0,m1,m2):
    # Auferstandener Gegner: gleiche Form, bunte Farben, liebe Augen, Pflaster
    def h(c,an,u):
        alt=(Q.K1,Q.K0,Q.M1,Q.M2,Q.boese); c.nr=0
        def lieb(c,x,y,r,g,s,look=(.25,0)): c.eye(x,y,r*(1.25 if s<0 else .95),look,g.eye,1.2)
        Q.K1,Q.K0,Q.M1,Q.M2,Q.boese=k1,k0,m1,m2,lieb; G_=Q.__dict__
        try: f(c,an,u)
        finally: Q.K1,Q.K0,Q.M1,Q.M2,Q.boese=alt
    return h
# ---------- Orte und Dinge, je ein Bild oder kurze Bildfolge
def nest(c,u):
    w=2*pi*u; c.shape(cat([(-46,-6),(-50,4),(-34,12),(0,15),(36,12),(50,3),(44,-7),(16,-12),(-14,-12)],6),K1,None,K0,(0,4)); c.ell(0,3,34,7,INK,0,0)
    for x,r,p in((-17,10,0),(16,11,2),(0,13,4)):
        y=8+1.6*sin(w+p); c.shape(cat([(x-r,y-2),(x-r*.8,y+r),(x,y+r*1.7),(x+r*.8,y+r),(x+r,y-2),(x,y-6)],6),L1,None,L2,(-1.6,1.6)); c.line([(x-r*.5,y+r*.8),(x-r*.1,y+r*.4),(x+r*.2,y+r*.9),(x+r*.6,y+r*.5)],.7)
        if p==4: [c.ell(x+s*4,y+4,2.6,3,RED,0,c.ink*.6) for s in(-1,1)]; [c.line([(x+s*4-3,y+8.6-1.2*s),(x+s*4+3,y+8.6+1.2*s)],1) for s in(-1,1)]
    for i in range(9): a=-pi*.05-i*pi*.9/8; c.shape(cat([(48*cos(a)-6,10*sin(a)),(50*cos(a),10*sin(a)+9+2*sin(w+i)),(48*cos(a)+6,10*sin(a))],5),K1,c.ink*.8)
def friedhof(c,u):
    import fx; B1=H('7a68c8'); 
    c.shape(cat([(-62,-4),(-58,5),(-20,9),(30,8),(62,4),(60,-6),(20,-11),(-26,-10)],6),H('6f9070'),None,H('56755e'),(0,3))
    def st(x,y,s,r,m): 
        c.push(x,y,r,s,s); c.shape([(-10,0),(-10,19)]+[(-10*cos(q),19+9*sin(q)) for q in np.linspace(0,pi,14)]+[(10,0)],H('a9b2bd'),None,H('7f879c'),(-3,2.4))
        if m: [c.ell(s_*3.4,17,1.8,2.6,INK,0,0) for s_ in(-1,1)]; c.line(q3((-4,10),(0,7.6),(4,10)),.8)
        else: c.line([(0,8),(0,22)],1.3,H('6b7286')); c.line([(-4.4,17.6),(4.4,17.6)],1.3,H('6b7286'))
        c.pop()
    st(-30,4,1.1,.1,0); st(32,3,1.05,-.12,0); st(2,2,1.5,.03+.03*sin(2*pi*u),1); [c.ell(x,y,2,2,H('c79aac'),0,c.ink*.6) for x,y in((-48,1),(-12,-5),(50,-1),(18,-6))]
def feuer(c,u):
    w=2*pi*u; [c.ell(20*cos(a),6.4*sin(a),5,4,H('8a96b0'),0,None,H('5e6a88'),(-1,1)) for a in np.linspace(.2,pi-.2,5)]
    for r in(.35,-.35): c.push(0,3,r); c.shape([(-17,-2.8),(17,-2.8),(17,2.8),(-17,2.8)],H('a8683a'),None,H('774420'),(0,1.4)); c.ell(17 if r<0 else -17,0,1.8,2.8,H('e8b97a')); c.pop()
    f=lambda q:3*sin(w*2+q*2); c.shape(cat([(-11,4),(-14,14),(-10,24),(-13,34+f(0)),(-3,28),(0,46+f(1)),(6,29),(12,36+f(2)),(12,22),(14,13),(10,4),(0,1)],7),H('ff8a2e'),None,H('e0481a'),(-2,1.6)); c.shape(cat([(-6,5),(-8,13),(-1,26+f(3)),(7,14),(6,5)]),H('ffe23c'),0)
    c.eye(-3,17,3.4,(.2,-.1),'auf',1.2); c.eye(4.4,17,2.6,(-.2,0),'auf',1.2); c.grin(1,10.6,4,3); [c.ell(20*cos(a),6.4*sin(a)-1,5.4,4.2,H('8a96b0'),0,None,H('5e6a88'),(-1,1)) for a in np.linspace(pi+.3,2*pi-.3,4)]
def kiste(c,u):
    # 8 Bilder: 0 zu, 1-3 wackelt, 4-7 springt auf
    i=int(u*8); r=(0,.08,-.08,.05,0,0,0,0)[i]; o=(0,0,0,0,.5,1.1,1.35,1.25)[i]; q=(1,1,1,.88,1.12,1.04,.98,1)[i]; c.push(0,0,r,1/q,q); W1,W2=H('c87a3a'),H('8a4e20'); Y,Yd=H('ffd23c'),H('d08e14')
    if o: 
        c.shape(cat([(-23,20),(-20,30),(0,34),(20,30),(23,20)],5),H('6b3a18')); [c.shape(star(x,24+z*min(1,o),6,2.6,5,x),k_) for x,z,k_ in((-12,14,Y),(2,22,H('24e0f0')),(14,12,H('ff6fb4')))]; [c.ell(x,23,5,4,Y,0,None,Yd,(-1,1)) for x in(-14,-5,5,14)]
        c.push(-23,20,o)
    c.shape(cat([(-24+23*(o>0),19-20*(o>0)),(-23+23*(o>0),29-20*(o>0)),(-12+23*(o>0),35-20*(o>0)),(12+23*(o>0),35-20*(o>0)),(23+23*(o>0),29-20*(o>0)),(24+23*(o>0),19-20*(o>0))],5),W1,None,W2,(-3,2.4))
    if o: c.pop()
    c.shape([(-24,0),(-24,20),(24,20),(24,0)],W1,None,W2,(-3,3)); [c.shape([(x-2.6,0),(x-2.6,20),(x+2.6,20),(x+2.6,0)],Y,None,Yd,(-.8,.8)) for x in(-17,17)]; c.shape(cat([(-6,9),(-6,22),(6,22),(6,9),(0,6)],4),Y,None,Yd,(-1,1)); c.ell(0,17,1.8,1.8,INK,0,0); c.shape([(-1,16),(1,16),(1.6,11),(-1.6,11)],INK,0); c.pop()
def tropfen(k1,k2):
    def f(c,u): r=.12*sin(2*pi*u); c.push(0,8,r); c.shape(cat([(-12,2.4*sin(2*pi*u)),(-3,5.4),(4,5),(7,0),(4,-5),(-3,-5.4)],7),k1,None,k2,(-1.2,1.2)); c.ell(3,2,1.5,1.2,WHITE,0,0); c.pop()
    return f
TT=lambda f,R,y,*p:tod(f,R,y,*p)
T1_=(H('5ad8c0'),H('2a9484'),H('ffd23c'),H('ff8a2e')); T2_=(H('5a9cf4'),H('2f64b8'),H('ffd23c'),H('ff8a2e')); T3_=(H('ff8fbe'),H('c8558a'),H('ffd23c'),H('4f74d8'))
F3={'diener-1-winzling':(tod(diener,11,7),60,50,28,39),'diener-2-spucker':(tod(spucker,13,10),80,56,34,46),'diener-3-brocken':(tod(brocken,24,16),124,84,58,70),'diener-4-kracher':(kracher,80,66,38,56),
 'koloss':(tod(amboss,30,28,*PG),204,122,102,110),'waechter':(tod(waechter,24,26,H('fff0a0'),H('ecc040')),140,108,66,98),
 'auferstanden-teufel':(tod(bunt(tinte,*T1_),13,11),92,62,40,54),'auferstanden-tintenfass':(tod(bunt(fass,*T2_),16,12),92,62,42,54),'auferstanden-koloss':(tod(bunt(amboss,*T3_),30,28),204,122,102,110)}
OR={'ort-nest':(nest,120,56,60,40,12),'ort-friedhof':(friedhof,140,64,70,48,12),'ort-lagerfeuer':(feuer,68,76,34,58,12),'kiste':(kiste,84,84,46,74,8),'geschoss-spucke':(tropfen(H('2ee6b0'),H('149a78')),32,20,16,18,4),'geschoss-tinte':(tropfen(K1,K0),32,20,16,18,4)}
def ort(n):
    f,w,h,ox,oy,k=OR[n]; o=Image.new('RGBA',(w*S*k,h*S))
    for i in range(k): c=T(w,h,ox,oy,1.3); f(c,(i+.01)/k); o.paste(c.out(),(i*w*S,0))
    o.save(f't/{n}.png'); return n,{'w':w,'h':h,'cols':k,'cnt':[k],'ox':ox,'oy':oy}
if __name__=='__main__':
    M.F2.update(F3); L=sys.argv[1:] or list(F3)+list(OR)
    with Pool(4) as p: R=dict(p.map(M.one,[x for x in L if x in M.F2],1)+p.map(ort,[x for x in L if x in OR],1))
    m=json.load(open('t/meta.json')); m.update(R); json.dump(m,open('t/meta.json','w'))

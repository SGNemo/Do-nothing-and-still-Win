# Kleine Plakatszenen für die Karten beim Level-up, 100 x 66 Einheiten (Tausch und Meister 100 x 48), Nullpunkt unten links, y nach oben.
# python3 tools/werkstatt/szenen.py stil/szenen [Kürzel ...]
# Kürzel wie im Spiel: t neue Art, n mehr davon, l Stufe, x rastet aus, f Mischung, s Werte, w Waggon, h Licht, g Gewürz, p Tausch, m Meister.
# Wichtiges in die Mitte (x 24 bis 78): links sitzen Hut und Partner, unten rechts die Nadel. Keine Schrift und keine Zahlen ins Bild.
import sys, os, re, random
WO=os.path.dirname(os.path.abspath(__file__)); STIL=os.path.join(WO,'..','..','stil','figuren',''); ZIEL=os.path.abspath(sys.argv[1]) if len(sys.argv)>1 else ''
sys.path.insert(0,os.path.join(WO,'figuren'))
import truppen as W
from toon import *
import karten as K
from functools import lru_cache
F=H; ORT=F('2c2438')
ART=['skelett','bombenschleim','irrlicht','golem','kraehen','geist','pilz','feuerteufel','rollmops','trommelhase','krake','suppenhuhn']
MIX=['knochenkoloss','vulkanschleim','gewitterschwarm','geisterritter','sporenbombe','drache','abrissbirne','poltergeist','strudel','phoenix','discokugel','geisterschiff']
# Hintergrund je Truppe: Wand hell, Wand dunkel. Immer Gegenfarbe zur Figur, sonst verschwindet sie.
GRUND=[('5a78c8','3d5499'),('b487e0','8a5cb8'),('6a4fa0','49357a'),('6fc4c0','4a9a9c'),('ffd98a','f2b45c'),('5f7fc4','41599a'),('8fc4a0','62997a'),('8a5a9a','643c78'),('f2c46a','d99a42'),('f2907a','cc6456'),('7fd0d8','4fa6b8'),('9ac4ec','6a98cc')]
GRUND=[(F(a),F(b)) for a,b in GRUND]
SCHMECKT=[F(x) for x in('e8402c','ff5fae','8f6bd8','5fb83a','c07a38','ffc93a')]
def mix(a,b,t): return tuple(int(lerp(x,y,t)) for x,y in zip(a,b))
def hell(a,t=.4): return mix(a,WHITE,t)
def dunkel(a,t=.35): return mix(a,ORT,t)
# ---------------------------------------------------------------- Figuren
@lru_cache(None)
def eigen(n,an,i):
    b=W.mach((n,an,i)); return b.crop(b.getbbox())
@lru_cache(None)
def atlas(n,an,i):
    t=open(STIL+n+'.tres').read(); r=dict(re.findall(r'id="(b\d+)"\]\natlas = [^\n]*\nregion = Rect2\(([^)]*)\)',t))
    for teil in t.split('"frames": [')[1:]:
        if f'"name": &"{an}"' in teil:
            q=re.findall(r'SubResource\("(b\d+)"\)',teil.split('],')[0]); x,y,w,h=[int(float(v)) for v in r[q[i%len(q)]].split(',')]
            b=Image.open(STIL+n+'.png').convert('RGBA').crop((x,y,x+w,y+h)); return b.crop(b.getbbox())
    raise KeyError(n+' '+an)
class B(T):
    def __init__(s,h=66): super().__init__(100,h,0,h,1.0); s.bh=h
    def setz(s,b,x,y,h,um=False,rot=0,voll=None,mitte=False,durch=1.):
        # Bild b mit Höhe h, Fußmitte (oder Mitte) bei x,y
        k=S*SS; f=h*k/b.height; b=b.resize((max(1,round(b.width*f)),max(1,round(b.height*f))),Image.LANCZOS)
        if um: b=b.transpose(Image.FLIP_LEFT_RIGHT)
        if voll: a=b.getchannel('A'); b=Image.new('RGBA',b.size,voll+(255,)); b.putalpha(a)
        if durch<1: b.putalpha(b.getchannel('A').point(lambda v:int(v*durch)))
        cx,cy=x*k,(s.oy-y)*k-(0 if mitte else b.height/2)
        if rot: b=b.rotate(rot,Image.BICUBIC,expand=True)
        s.im.alpha_composite(*zu(b,round(cx-b.width/2),round(cy-b.height/2),s.im.size)); s.d=ImageDraw.Draw(s.im)
    def fig(s,n,an,i,x,y,h,**o): s.setz(eigen(n,an,i),x,y,h,**o)
    def geg(s,n,an,i,x,y,h,**o): s.setz(atlas(n,an,i),x,y,h,**o)
    def fl(s,p,c): s.shape(p,c,0)
    def grund(s,c): s.fl([(-2,-2),(-2,70),(102,70),(102,-2)],c)
    def boden(s,y,c,wel=2,seed=0):
        r=random.Random(seed); s.fl([(-2,-2)]+q3((-2,y+r.uniform(-wel,wel)),(50,y+2*wel),(102,y+r.uniform(-wel,wel)),24)+[(102,-2)],c)
    def schatten(s,x,y,b,c=ORT,t=.35):
        k=S*SS; o=Image.new('RGBA',s.im.size); ImageDraw.Draw(o).ellipse(((x-b)*k,(s.oy-y-b*.2)*k,(x+b)*k,(s.oy-y+b*.2)*k),fill=c+(int(255*t),)); s.im.alpha_composite(o); s.d=ImageDraw.Draw(s.im)
    def glanz(s,p,c,t=.35):
        o=Image.new('RGBA',s.im.size); ImageDraw.Draw(o).polygon(s.P(p),fill=c+(int(255*t),)); s.im.alpha_composite(o); s.d=ImageDraw.Draw(s.im)
    def strahl(s,x,y,c,n=9,dreh=.1,r=130):
        for i in range(n): a=dreh+2*pi*i/n; s.fl([(x,y),(x+r*cos(a),y+r*sin(a)),(x+r*cos(a+pi/n),y+r*sin(a+pi/n))],c)
    def wolke(s,x,y,k,c,ink=0):
        q=[(-7,0,4),(-2,2.6,5.2),(4,1.6,4.6),(8.5,-.4,3.4)]
        if ink: [s.ell(x+a*k,y+b*k,r*k,r*k*.85,c,0,ink) for a,b,r in q]
        [s.ell(x+a*k,y+b*k,r*k,r*k*.85,c,0,0) for a,b,r in q]
    def mond(s,x,y,r,c=F('ffe9a0')): s.ell(x,y,r*1.25,r*1.25,mix(c,s.luft,.65),0,0); s.ell(x,y,r,r,c,0,0,mix(c,F('d8a850'),.4),(-r*.14,r*.14)); [s.ell(x+a*r,y+b*r,q*r,q*r,mix(c,F('d8a850'),.4),0,0) for a,b,q in((-.4,.3,.16),(.2,-.35,.2),(.35,.4,.1))]
    def sterne(s,n,c,seed=1,y0=34):
        r=random.Random(seed)
        for i in range(n): k=r.uniform(.5,1.3); s.fl(star(r.uniform(2,98),r.uniform(y0,s.bh-2),k*1.5,k*.5,4,r.uniform(0,1)),c)
    def grab(s,x,y,k,c=F('8f94ac'),d=F('666b88'),r=0): s.push(x,y,r,k,k); s.shape([(-5,-1),(-5,7)]+el(0,7,5,5,0,14,pi,0)+[(5,7),(5,-1)],c,None,d); s.line([(0,4),(0,10)],.7,d); s.line([(-2,8),(2,8)],.7,d); s.pop()
    def tanne(s,x,y,k,c): [s.fl([(x-(8-i*2)*k,y+(3+i*5)*k),(x,y+(13+i*5)*k),(x+(8-i*2)*k,y+(3+i*5)*k)],c) for i in range(3)]; s.fl([(x-k,y),(x-k,y+4*k),(x+k,y+4*k),(x+k,y)],c)
    def baum(s,x,y,k,c):
        s.line(q3((x,y),(x+1.5*k,y+10*k),(x-1*k,y+20*k)),1.5*k,c); [s.line(q3((x,y+a*k),(x+b*k*.6,y+a*k+1),(x+b*k,y+(a+e)*k)),.7*k,c) for a,b,e in((10,8,8),(13,-8,7),(17,6,8),(18,-4,7))]
    def flamme(s,x,y,k,r=0,a=F('ff7a24'),b=F('ffd23c')): s.push(x,y,r,k,k); s.shape(cat([(0,13),(3.6,6),(6,8),(7,1.5),(3.5,-2),(-3.5,-2),(-7,1.5),(-5,7),(-2.4,6)],6),a); s.fl(cat([(0,6),(3,2),(2.2,-1),(-2.2,-1),(-3,2)],6),b); s.pop()
    def knall(s,x,y,r,c=F('ffd23c'),i=WHITE,n=11,d=.2): s.shape(star(x,y,r,r*.62,n,d),F('ff6a2c'),1.1); s.fl(star(x,y,r*.76,r*.46,n,d),c); s.fl(star(x,y,r*.46,r*.3,n,d),i)
    def rauch(s,x,y,k,c=CREAM): [s.ell(x+a*k,y+b*k,r*k,r*k,c,0,.8) for a,b,r in((-3,0,2.6),(2.4,.6,3),(0,3.4,2.4))]; [s.ell(x+a*k,y+b*k,r*k-.3,r*k-.3,c,0,0) for a,b,r in((-3,0,2.6),(2.4,.6,3),(0,3.4,2.4))]
    def tempo(s,x,y,l,n=3,ab=4,c=INK,w=.7): [s.line([(x+(i%2)*3,y+i*ab),(x+(i%2)*3+l*(1-.25*(i%2)),y+i*ab)],w,c) for i in range(n)]
    def tropfen(s,x,y,k,c,r=0): s.push(x,y,r,k,k); s.shape(cat([(0,4),(1.2,1),(2,-1),(0,-2.6),(-2,-1),(-1.2,1)],6),c,.7); s.pop()
    def note(s,x,y,k,c=INK,r=0): s.push(x,y,r,k,k); s.ell(0,0,2,1.5,c,.4,.3); s.line([(1.7,.4),(1.7,8)],.45,c); s.line(q3((1.7,8),(5,7),(4.6,3.6)),.6,c); s.pop()
    def blitz(s,x,y,k,r=0,c=F('ffe03c')): s.push(x,y,r,k,k); s.shape([(1,9),(-4,0),(-.6,0),(-2.4,-9),(4,2),(.8,2),(3.4,9)],c); s.pop()
    def herz(s,x,y,k,c=F('f0406a'),d=F('b0284c'),r=0): s.push(x,y,r,k,k); s.shape(cat([(0,-6),(-6,.5),(-5.4,4.6),(-2.4,5.4),(0,3),(2.4,5.4),(5.4,4.6),(6,.5)],6),c,None,d); s.pop()
    def krone(s,x,y,k,r=0): s.push(x,y,r,k,k); s.shape([(-6,0),(-7.5,8),(-3.4,4.4),(0,10),(3.4,4.4),(7.5,8),(6,0)],F('ffd23c'),None,F('d99a20'),(-.8,1.4)); [s.ell(a,b,1.2,1.2,F('f0406a'),0,.6) for a,b in((-7.5,8.4),(0,10.4),(7.5,8.4))]; s.pop()
    def ding(s,n,x,y,k,r=0): s.push(x,y,r,k,k); getattr(K,n)(s); s.pop()      # Zeichnung aus karten.py
    def beine(s,x,y,k,v=0,c=F('d0402c'),d=F('8c2820'),b=4):
        # Schlauchbeine mit Schuhen, y ist der Boden, v der Schritt
        for q in(-1,1): s.hose((x+q*b*.6*k,y+9*k),(x+q*b*k+q*v*k,y+2*k+(abs(v)*.5*k if q>0 else 0)),10*k,q,1.2*k); s.shoe(x+q*b*k+q*v*k,y+(abs(v)*.5*k if q>0 else 0),.35 if q>0 and v else 0,3.6*k,c,d)
    def arm(s,a,b,L,seite=1,r=3.4,m='faust',dreh=0): s.hose(a,b,L,seite,1.2); s.glove(b[0],b[1],r,dreh,m)
    def kopfmal(s,x,y): [s.fl(star(x+a,y+b,1.8,.7,5,.3),F('ffe07a')) for a,b in((-4,0),(0,2),(4,0))]
def zu(b,x,y,gr):
    # auf die Leinwand zuschneiden
    a,c=max(0,-x),max(0,-y); r,u=min(b.width,gr[0]-x),min(b.height,gr[1]-y)
    return (b.crop((a,c,max(a+1,r),max(c+1,u))),(max(0,min(x,gr[0]-1)),max(0,min(y,gr[1]-1))))
G=lambda c,n,an,i,x,y,h,**o:c.geg('gegner-'+n,an,i,x,y,h,**o)
AU=lambda c,n,an,i,x,y,h,**o:c.geg('auferstanden-'+n,an,i,x,y,h,**o)
# ---------------------------------------------------------------- Neue Arten: jede in ihrer eigenen Szene, sie tut, was auf der Karte steht
def t0(c): # Vorhut: allein über den Hügel, die Gegner lugen schon
    c.luft=F('4a63ad'); c.grund(c.luft); c.sterne(14,F('dfe6ff')); c.mond(50,40,21); c.boden(17,F('33417a'),3,4); c.baum(9,14,1.5,F('222b55')); c.grab(84,15,1.0,r=-.12); c.fl(cat([(-10,-10),(8,9),(48,18),(92,10),(112,-10)],10),F('5d8f63'))
    c.schatten(49,16,13); c.fig('skelett','move',5,50,15,45); [c.eye(x,y,1.9,(-.3,0)) for x,y in((87,12),(91,12.4))]
def t1(c): # springt in Gruppen
    c.luft=F('b487e0'); c.grund(c.luft); c.strahl(50,48,F('c49cec'),9); c.wolke(14,54,1,F('e0c8f8')); c.wolke(88,46,.9,F('e0c8f8')); c.boden(12,F('7a4fa8'))
    c.schatten(50,9,24,t=.5)
    G(c,'tintenteufel','getroffen',1,31,5,19); G(c,'tintenteufel','getroffen',2,69,5,19,um=True); G(c,'tintenfass','warten',2,50,3,18)
    c.fig('bombenschleim','atk',1,50,27,33); c.tempo(26,56,8,2,4,WHITE); [c.line([(x,58),(x,64)],.8,WHITE) for x in(40,50,60)]
def t2(c): # beschützt den Kessel
    c.luft=F('4c3a80'); c.grund(c.luft); c.sterne(12,F('cdbff0'),3); c.tanne(8,12,1.7,F('35285e')); c.tanne(92,12,1.8,F('35285e')); c.boden(14,F('2f4a5e')); c.ell(47,26,30,24,F('6a58a8'),0,0)
    c.geg('kessel','glimmt',3,30,5,42); c.fig('irrlicht','atk',2,56,12,36)
    c.blitz(73,30,1.0,1.1,F('8ff4ff')); G(c,'tintenteufel','getroffen',2,84,8,20,um=True)
def t3(c): # steht wie eine Mauer
    c.luft=F('8fd4cc'); c.grund(c.luft); c.wolke(84,56,1,WHITE)
    for y in range(5):
        for x in range(-1,4): c.shape([(x*13+y%2*6.5-2,8+y*10),(x*13+y%2*6.5-2,17+y*10),(x*13+y%2*6.5+10,17+y*10),(x*13+y%2*6.5+10,8+y*10)],F('b8685a') if (x+y)%3 else F('cc8270'),.7)
    c.boden(9,F('4f9c74')); c.schatten(42,6,24); c.fig('golem','idle',3,43,4,49)
    G(c,'tintenfass','getroffen',1,78,4,19,um=True,rot=-12); G(c,'tintenteufel','getroffen',2,80,21,18,um=True,rot=-24); c.kopfmal(82,43)
def t4(c): # jagen weit draußen
    c.luft=F('ffd98a'); c.grund(c.luft); c.ell(50,30,30,30,F('ffeab8'),0,0); c.wolke(16,34,1.4,WHITE); c.wolke(88,50,1.1,WHITE); c.wolke(74,14,1.3,F('fff3d8')); c.boden(7,F('c98a5c'),1); [c.tanne(x,4,.55,F('a06a48')) for x in(8,18,74,92,84)]
    G(c,'tintenteufel','laufen',4,62,3,13); c.fig('kraehen','move',4,48,20,42,rot=-8)
def t5(c): # weckt Besiegte auf
    c.luft=F('41599a'); c.grund(c.luft); c.sterne(12,F('cfdcff'),5); c.mond(80,52,8); c.boden(16,F('2c4470')); c.grab(17,14,1.2); c.grab(90,13,.9,r=.1); c.boden(12,F('4d7a62'),1,2)
    c.ell(66,9,17,4,F('5a3c34'),0,.9); c.ell(66,9.6,14,2.6,F('2a1a1e'),0,0); AU(c,'tintenteufel','warten',4,67,9,24,um=True); c.fl(cat([(48,3),(52,8),(60,6),(68,7),(76,6),(84,8),(86,3),(70,0)],6),F('7a5444'))
    c.fig('geist','atk',3,38,12,42); c.note(66,40,.9,WHITE,-.2); c.note(64,53,.8,WHITE,.2)
def t6(c): # Giftfeld
    c.luft=F('b4dca8'); c.grund(c.luft); [c.fl([(x-w,0),(x-w*.8,70),(x+w*.8,70),(x+w,0)],F('82b48c')) for x,w in((10,5),(30,3),(72,4),(92,6))]; c.boden(12,F('5a8f68')); [c.wolke(x,y,k,F('8adf4a'),.0) for x,y,k in((20,13,1.4),(84,12,1.5),(50,10,1.6))]
    c.fig('pilz','idle',3,46,6,47); G(c,'tintenteufel','getroffen',3,82,6,20,um=True); [c.wolke(x,y,k,F('b4f26a'),.7) for x,y,k in((82,6,.9),(18,6,.9))]; [c.ell(x,y,r,r,F('b4f26a'),0,.7) for x,y,r in((73,38,2),(79,46,1.4),(16,36,1.6),(21,28,2.2),(87,34,1.5))]
def t7(c): # legt Feuerspuren
    c.luft=F('8a5a9a'); c.grund(c.luft); c.ell(66,20,26,26,F('ffb06a'),0,0); c.fl(cat([(-5,10),(14,32),(26,24),(44,36),(60,16),(80,30),(105,14),(105,-5),(-5,-5)],8),F('5c3a72')); c.boden(11,F('d08a5c'))
    [c.flamme(x,y,k,.25) for x,y,k in((4,10,1.7),(14,9,1.5),(24,8,1.25),(33,8,.95))]; c.schatten(58,6,14); c.fig('feuerteufel','move',5,59,5,50); c.tempo(28,30,9,3,5,F('ffe9a0'))
def t8(c): # kegelt Gruppen um
    c.luft=F('f2c46a'); c.grund(c.luft); c.fl([(-2,30),(-2,70),(102,70),(102,30)],F('d99a42')); [c.fl([(x,30),(x,66),(x+9,66),(x+9,30)],F('e4ac52')) for x in range(0,100,18)]; [c.line([(50+(x-50)*2.2,-2),(50+(x-50)*.9,30)],.35,F('c98a3c')) for x in range(10,100,10)]
    G(c,'tintenfass','getroffen',1,70,28,18,rot=40); G(c,'tintenteufel','getroffen',2,84,22,20,rot=-50,um=True); G(c,'tintenteufel','getroffen',0,82,43,17,rot=70); c.knall(66,24,11)
    c.schatten(38,7,20); c.fig('rollmops','move',3,38,6,35); c.tempo(4,14,12,4,6)
def t9(c): # trommelt alle schneller
    c.luft=F('f2907a'); c.grund(c.luft); c.strahl(48,30,F('f8a78f'),10); c.boden(13,F('a8483e'),1); [c.fig(n,'move',i,x,8,24,um=u) for n,i,x,u in(('skelett',4,18,0),('golem',8,84,0))]
    c.fig('trommelhase','atk',1,49,4,58); [c.note(x,y,k,INK,r) for x,y,k,r in((25,46,1.2,.2),(71,48,1.2,-.2),(80,37,.9,.2),(33,57,.8,0))]
def t10(c): # zieht alles auf einen Haufen
    c.luft=F('8fdce0'); c.grund(c.luft); c.wolke(15,56,1,WHITE); c.wolke(86,57,.9,WHITE); c.boden(20,F('4fa6b8'),2); c.fl(cat([(-4,14),(10,19),(24,13),(40,18),(56,13),(72,19),(88,13),(104,18),(104,-8),(-4,-8)],6),F('3a86a0'))
    c.fig('krake','atk',4,46,10,47); G(c,'tintenteufel','getroffen',2,74,16,19,um=True,rot=-20); G(c,'tintenfass','getroffen',1,81,33,15,um=True,rot=20); c.line(q3((60,30),(76,18),(84,28))+q3((84,28),(86,40),(74,37)),2.7); c.line(q3((60,30),(76,18),(84,28))+q3((84,28),(86,40),(74,37)),1.8,F('ff4fa8'))
    c.fl(cat([(-4,6),(8,11),(24,5),(40,10),(56,5),(72,11),(88,5),(104,9),(104,-8),(-4,-8)],6),F('62bccb'))
def ei(c,x,y,k,r=0,lunte=1):
    c.push(x,y,r,k,k); c.shape(cat([(0,8),(5,2),(4.6,-4),(0,-6.5),(-4.6,-4),(-5,2)],7),F('fff6e0'),None,F('dccba8')); [c.ell(a,b,1,1,F('e0432f'),0,0) for a,b in((-2,2),(2,-1),(-1,-4))]
    if lunte: c.line(q3((0,8),(1,11),(4,11)),.7); c.fl(star(5,11.5,3,1.3,7,.2),F('ff8a2e')); c.fl(star(5,11.5,1.7,.9,7,.2),F('ffe03c'))
    c.pop()
def t11(c): # legt Eier, die platzen
    c.luft=F('9ac4ec'); c.grund(c.luft); c.ell(84,52,9,9,F('fff0a8'),0,0); c.wolke(20,54,1.1,WHITE); c.boden(16,F('8ac06a')); [c.shape([(x,10),(x,24),(x+2,26.5),(x+4,24),(x+4,10)],F('e8d0a0'),.7) for x in range(-1,100,11)]; c.line([(-2,19),(102,19)],1.1,F('d0b078')); c.boden(11,F('6aa850'))
    c.shape(cat([(28,3),(32,11),(48,14),(64,11),(68,3),(48,0)],6),F('e0b050'),None,F('b0803a')); [c.line([(30+i*6,5+(i%2)*4),(37+i*6,8-(i%2)*4)],.5,F('8a5c28')) for i in range(6)]
    c.fig('suppenhuhn','idle',2,46,10,42); ei(c,76,9,1.15,-.25); ei(c,21,8,1.0,.25); ei(c,87,20,.7,-.5)
# ---------------------------------------------------------------- Mehr davon: der Kessel spuckt sie aus
def kesselrand(c,x=50,y=0,k=1.,suppe=F('79d24e')):
    c.push(x,y,0,k,k); c.shape(cat([(-36,-14),(-40,-2),(-36,8),(36,8),(40,-2),(36,-14)],6),F('4a4f74'),None,F('343856')); c.ell(0,9,38,6.2,F('6d7299'),0,None); c.ell(0,9.4,33,4.4,mix(suppe,INK,.35),0,.7); c.ell(0,8.8,31,3.4,suppe,0,0); c.pop()
def vornrand(c,x=50,y=0,k=1.):
    c.push(x,y,0,k,k); c.shape([(-38,8)]+el(0,9,38,6.2,0,30,pi,2*pi)[1:-1]+[(38,8)]+cat([(40,0),(38,-14),(-38,-14),(-40,0)],3)[0:9],F('4a4f74'),1); c.line(el(0,8.4,36.6,5.6,0,30,pi*1.04,pi*1.96),1.1,F('7f85b0')); c.eye(-7,-2.4,3,(.1,.6)); c.eye(7,-2.4,2.7,(-.1,.6)); c.pop()
def mehr(c,k):
    a,b=GRUND[k]; c.grund(b); c.strahl(50,8,mix(a,b,.35),12,.13); n=ART[k]
    kesselrand(c,50,6); [c.tropfen(x,y,1.0,F('9be86a'),r) for x,y,r in((22,30,.5),(79,31,-.5),(35,20,.2),(66,21,-.2))]
    gr={'kraehen':29,'rollmops':19,'bombenschleim':20,'golem':24,'suppenhuhn':22}.get(n,25)
    for x,y,r,i,um in((24,33,24,3,1),(76,33,-24,9,0),(38,14,10,7,1),(62,14,-10,1,0))[:2 if n=='kraehen' else 4]: c.fig(n,'move',i,x,y,gr,rot=r,um=bool(um))
    c.fig(n,'move',5,50,33,gr*1.18)
    vornrand(c,50,6)
# ---------------------------------------------------------------- Stufe: kleiner Star, riesiger Schatten mit Krone
def buehne(c,w,d): c.grund(w); [c.fl([(x,0),(x,70),(x+6,70),(x+6,0)],mix(w,d,.35)) for x in range(-4,100,12)]; c.fl([(-2,-2),(-2,13),(102,13),(102,-2)],F('9a6238')); c.fl([(-2,13),(-2,14.2),(102,14.2),(102,13)],F('6a3e28')); [c.line([(x+(x-50)*.5,-2),(x,13)],.3,F('74462a')) for x in range(0,101,12)]
def stufe(c,k):
    a,b=GRUND[k]; n=ART[k]; buehne(c,a,b); c.ell(43,35,33,31,hell(a,.45),0,0); sch=dunkel(b,.45)
    e=eigen(n,'atk',4); h=min(48,66*e.height/e.width); c.setz(e,40,13,h,voll=sch); c.ell(40,14,22,2,sch,0,0); c.krone(40,min(56,13+h-2),.85,-.08)
    c.schatten(69,8,9); c.fig(n,'idle',2,69,6,24 if n!='rollmops' else 17); [c.fl(star(x,y,r,r*.42,5,q),F('ffe07a')) for x,y,r,q in((86,48,2.6,.2),(80,38,1.7,.5),(8,50,2.4,.1))]
# ---------------------------------------------------------------- Rastet aus: rot, Zacken, Dampf
def aus(c,k):
    n=ART[k]; c.grund(F('8c1c22')); c.strahl(50,33,F('b8262a'),13,.05); c.shape(star(50,33,54,31,17,.1),F('ff7a24'),1.2); c.fl(star(50,33,43,27,17,.1),F('ffd23c')); c.fl(star(50,33,31,22,17,.1),F('fff3b0'))
    e=eigen(n,*(('move',3) if n=='rollmops' else ('move',5) if n=='kraehen' else ('atk',2))); h=min(56,70*e.height/e.width); c.setz(e,50,33,h,mitte=True,rot=4)
    for s in(-1,1): c.rauch(50+s*33,47,1.15); c.rauch(50+s*40,54,.7); c.tempo(50+s*30-4,50,0,1)
    [c.line([(50+42*cos(a),33+30*sin(a)),(50+50*cos(a),33+36*sin(a))],.9) for a in(.3,-.35,2.85,3.5)]
# ---------------------------------------------------------------- Mischungen: Premiere mit Scheinwerfern
def premiere(c,k):
    c.grund(F('3a2a5c')); c.sterne(16,F('ffe9a0'),k+3,30); c.fl([(4,0),(4,26),(12,26),(12,34),(20,34),(20,20),(28,20),(28,0)],F('2a1e48')); c.fl([(74,0),(74,24),(82,24),(82,36),(90,36),(90,22),(98,22),(98,0)],F('2a1e48'))
    for x,q in((8,38),(92,62),(28,8),(72,92)): c.glanz([(x-2,0),(q-9,68),(q+9,68),(x+2,0)],F('ffe9a0'),.32)
    c.shape(star(50,33,39,29,20,.08),F('ffc93a'),1.1); c.fl(star(50,33,33,26,20,.08),F('ffe48a')); c.fl([(30,-2),(40,12),(60,12),(70,-2)],F('c8282c')); e=eigen('mix-'+MIX[k],'atk',3); h=min(56,72*e.height/e.width); c.setz(e,50,5+(56-h)*.45,h)
# ---------------------------------------------------------------- Werte: ein großes Ding, keine Truppe
def s0(c): # Kraft: Schlaucharm mit Riesenmuskel stemmt den Amboss
    c.grund(F('ff8a5c')); c.strahl(52,30,F('ff9e74'),11); c.boden(6,F('b8482e'),1)
    c.shape(cat([(-8,6),(-8,17),(14,20),(24,33),(36,37),(48,31),(55,21),(58,30),(58,41),(69,41),(75,26),(76,12),(66,5),(40,4)],8),F('3a3050'),1.2,F('241c34'),(-1.5,3)); c.line(q3((25,29),(34,34),(43,28)),1.2,F('8a7ca8')); c.herz(33,20,1.15,r=.1); c.shape([(-3,2),(-3,22),(5,21),(7,17),(5,12),(7,7),(5,2)],WHITE,None,F('cfc9c0')); c.glove(64,44,8.6,.1)
    G(c,'koloss','getroffen',2,63,50,15); [c.line([(x,y),(x+dx,y+dy)],.9) for x,y,dx,dy in((22,40,-5,5),(35,43,0,7),(48,39,4,6))]; c.tropfen(80,40,1,F('bfe9ff'),-.6); c.tropfen(47,52,.8,F('bfe9ff'),.6)
def s1(c): # Tempo: die Unterhose rennt ohne ihren Besitzer los
    c.grund(F('ffd45c')); c.fl([(-2,34),(-2,70),(102,70),(102,34)],F('ffe48a')); c.boden(13,F('d99a3c'),1); [c.fl([(x,44+i*5),(x+w,45+i*5),(x,46+i*5)],WHITE) for i,(x,w) in enumerate(((4,40),(12,34),(2,40),(20,40)))]
    c.schatten(54,9,20); c.line(q3((49,34),(36,30),(33,20)),2.6); c.line(q3((60,34),(74,32),(74,20)),2.6); c.shoe(27,15,-.9,8.5,F('e0432f'),F('96292c')); c.shoe(73,13,.45,8.5,F('e0432f'),F('96292c'))
    c.push(55,38,-.12); c.shape(cat([(-13,-8),(-12,10),(12,10),(13,-8),(3,-7),(0,-1),(-3,-7)],6),WHITE,None,F('cfc9c0')); c.shape([(-12.5,8),(-12,12.5),(12,12.5),(12.5,8)],F('f0406a'),.9); c.herz(-6,1.5,.55); c.herz(6.5,1.5,.55); c.pop()
    [c.rauch(x,y,k) for x,y,k in((14,10,1.4),(3,13,1.0))]; c.blitz(86,46,1.2,-.2); c.tempo(6,28,15,3,5)
def s2(c): # Zähigkeit: Amboss fällt auf Topfhelm, Amboss gibt nach
    c.grund(F('7cc0f4')); c.strahl(50,34,F('96cffa'),11); c.boden(11,F('3a74b8'),1); c.schatten(50,8,20)
    c.fig('skelett','idle',2,50,6,34); c.push(48,36,.08); c.shape(cat([(-13,0),(-14,10),(-8,14),(8,14),(14,10),(13,0)],5),F('cfd6e6'),None,F('8a93a8')); c.line([(14,3),(24,1)],2,F('8a93a8')); c.line([(-14,0),(14,0)],1.4,F('8a93a8')); c.pop()
    G(c,'koloss','getroffen',1,50,46,17); [c.line([(x,y),(x+dx,y+dy)],1) for x,y,dx,dy in((27,46,-8,3),(73,46,8,3),(30,40,-8,-1),(70,40,8,-1))]
def s3(c): # Hitze: Kessel kocht über, Thermometer platzt
    c.grund(F('ff8ac0')); c.strahl(50,30,F('ff9ecc'),11); c.boden(7,F('b8386e'),1); [c.flamme(x,4,k) for x,k in((28,1.3),(40,1.7),(54,1.8),(67,1.4))]
    c.push(47,17); c.shape(cat([(-18,2),(-21,14),(-15,25),(15,25),(21,14),(18,2),(0,-3)],6),F('4a4f74'),None,F('343856')); c.ell(0,25,18,4,F('6d7299'),0); c.ell(0,25.3,15,2.6,F('fff6b0'),0,.6); c.eye(-6,13,4,(.2,.3)); c.eye(6,13,3.6,(-.2,.3)); c.grin(0,6,6,4,0); c.pop(); [c.ell(x,y,r,r,F('fff6b0'),0,.8) for x,y,r in((38,45,3),(47,48,4),(56,45,2.6),(43,55,2))]
    c.push(77,18,-.12); c.shape([(-3,2),(-3,28)]+el(0,28,3,3,0,10,pi,0)+[(3,28),(3,2)],WHITE); c.ell(0,0,5.4,5.4,F('e0202c'),0); c.line([(0,2),(0,30)],1.4,F('e0202c')); c.pop(); c.knall(81,52,7)
def w0(c): # Waggon anhängen
    c.grund(F('ffcf8a')); c.ell(30,40,13,13,F('fff0c0'),0,0); c.fl([(54,14),(56,40),(72,42),(75,14)],F('d8824c')); c.fl([(80,14),(82,32),(94,33),(97,14)],F('d8824c')); c.boden(14,F('e0a05c'),1); c.line([(-2,8.6),(102,8.6)],1,F('6a4a3c')); [c.line([(x,5.5),(x,8)],1.2,F('8a5c3c')) for x in range(2,100,8)]
    c.geg('western-wagen','warten',0,56,9,29); c.geg('western-wagen','warten',0,-9,9,29); [c.fig(n,'idle',2,x,28,h) for n,x,h in(('skelett',44,21),('golem',63,20))]; c.arm((28,20),(22,21),8); c.rauch(20,44,1.0); c.fl(star(24,30,4,1.8,8,.2),WHITE)
def h0(c): # Mehr Licht
    c.grund(F('2a2f52')); [c.fl([(x,0),(x,h),(x+w,h),(x+w,0)],F('1f2340')) for x,w,h in((0,16,46),(15,13,34),(72,14,40),(85,16,54))]; [c.fl([(x,y),(x,y+4),(x+3,y+4),(x+3,y)],F('ffd46a')) for x,y in((4,36),(10,28),(20,24),(77,30),(90,44),(94,32))]
    c.glanz([(48,56),(14,4),(86,4),(54,56)],F('ffe9a0'),.75); c.ell(50,6,37,5,F('fff0b8'),0,0); c.geg('krimi-laterne','warten',0,50,5,58); [c.line([(50+13*cos(a),50+13*sin(a)),(50+20*cos(a),50+20*sin(a))],1,F('ffe9a0')) for a in(.1,.8,2.3,3.0)]
    c.geg('gegner-krimi-langfinger','getroffen',2,76,5,22); c.fig('skelett','atk',5,29,5,25)
# ---------------------------------------------------------------- Gewürze: Küchentisch mit Karodecke, das Gewürz spielt selbst mit
def tisch(c,g):
    f=SCHMECKT[g]; w=hell(f,.45); c.grund(w); c.strahl(50,34,hell(f,.55),8,.2); c.fl([(-2,-2),(-2,14),(102,14),(102,-2)],WHITE)
    for r in range(3):
        for i in range(-1,13): 
            if (i+r)%2: c.fl([(50+(i*9-50)*(1+.12*r),14-r*5),(50+(i*9-41)*(1+.12*r),14-r*5),(50+(i*9-41)*(1+.12*(r+1)),9-r*5),(50+(i*9-50)*(1+.12*(r+1)),9-r*5)],mix(f,WHITE,.15))
    c.line([(-2,14.4),(102,14.4)],.6,dunkel(f,.4))
def held(c,n,x,y,k,r=0,v=0): c.beine(x,y,k*.9,v); c.ding(n,x,y+(9+14)*k*.93,k,r)
def g0(c): # Chili speit auf einen, der schon brennt
    tisch(c,0); held(c,'g0',36,5,1.35,0,2); c.shape(cat([(44,33),(56,40),(68,42),(62,34),(70,31),(60,28),(66,22),(54,26)],6),F('ff7a24')); c.fl(cat([(46,33),(56,36),(61,33),(55,30)],6),F('ffe03c')); G(c,'tintenteufel','getroffen',2,78,7,26,um=True,rot=-10); [c.flamme(x,y,k) for x,y,k in((70,31,.8),(80,33,1),(88,24,.8))]
def g1(c): # Pfeffer lässt das Feuer niesen
    tisch(c,0); [c.flamme(x,6,k) for x,k in((58,1.5),(69,2.4),(82,1.7))]; c.eye(67,14,2.6,(-.3,.4)); c.eye(73,14,2.3,(-.3,.4)); c.ell(70,8.4,1.6,1.4,INK,0,0); c.ding('g1',40,42,1.25,-1.9); r=random.Random(4); [c.ell(r.uniform(52,76),r.uniform(36,48),.9,.9,INK,0,0) for _ in range(16)]; c.beine(26,5,1,0); c.arm((30,22),(32,36),18,-1,4)
    c.ell(24,20,10,10,F('e0432f'),0,None,F('96292c')); c.eye(21,22,2.6,(.4,.2)); c.eye(28,22,2.4,(.4,.2)); c.grin(25,16,4,3)
def g2(c): # Brausepulver: Flasche geht hoch
    tisch(c,1); c.shape(cat([(46,10),(40,30),(28,46),(38,60),(52,54),(66,62),(76,46),(64,32),(58,10)],7),F('d8f4ff'),None,F('9cd4f0')); [c.ell(x,y,q,q,WHITE,0,.7) for x,y,q in((38,48,3),(66,50,3.4),(52,46,2.4),(24,40,2.4),(80,38,2.8),(17,52,1.6),(85,54,1.8))]; held(c,'g2',52,4,1.05); G(c,'tintenteufel','getroffen',1,20,26,18,rot=35); G(c,'tintenfass','getroffen',1,83,22,15,rot=-35)
def g3(c): # Backpulver: Schleim fällt um und platzt wie ein Kuchen
    tisch(c,1); c.knall(62,34,29); c.fig('bombenschleim','hit',1,62,18,26,rot=12); held(c,'g3',26,5,1.1,.15); G(c,'tintenteufel','getroffen',1,87,30,16,rot=-40)
def g4(c): # Knochenmehl: Pudern, und der Besiegte steht bunt auf
    tisch(c,2); c.ding('g4',38,46,1.2,-2.2); r=random.Random(2); [c.ell(r.uniform(46,68),r.uniform(26,42),q,q,WHITE,0,.4) for q in [r.uniform(.8,1.7) for _ in range(16)]]; c.arm((12,30),(26,48),22,1,4.4); G(c,'tintenteufel','sterben',0,30,5,14); AU(c,'tintenteufel','angriff',2,66,4,32); c.fl(star(85,40,3,1.2,4,0),WHITE); c.fl(star(48,16,2.4,1,4,0),WHITE)
def g5(c): # Muskat: Auferstandene hauen doppelt zu
    tisch(c,2); AU(c,'tintenfass','angriff',2,36,5,32); c.ding('g5',38,44,.62,.1); c.knall(66,22,13); G(c,'koloss','getroffen',1,79,8,24,um=True,rot=-14)
def g6(c): # Speisestärke: festgeklebt und verwundbar
    tisch(c,3); c.shape(cat([(44,4),(48,11),(60,9),(72,12),(88,8),(94,3),(70,0)],6),F('e8f3ff'),None,F('a9bfd8')); G(c,'tintenteufel','getroffen',3,71,7,30,um=True); [c.line(q3((x,7),(x+1,13),(x+d,18)),1.6,F('e8f3ff')) for x,d in((60,3),(82,-3))]; [c.ell(74,15,q,q,f,0,w) for q,f,w in((6.6,WHITE,.8),(4.4,F('e0432f'),0),(2.1,WHITE,0))]; held(c,'g6',30,5,1.2)
def g7(c): # Honig: der Hammer klebt
    tisch(c,3); held(c,'g7',30,5,1.15); G(c,'tintenteufel','angriff',4,74,7,32,um=True); c.shape(cat([(48,56),(56,59),(70,57),(82,58),(84,48),(79,44),(76,30),(73,43),(68,46),(65,24),(61,45),(56,47),(54,34),(51,47)],6),F('ffb02a'),None,F('d07c14'))
def g8(c): # Paniermehl: dicke Kruste, der Pfeil prallt ab
    tisch(c,4); c.fig('golem','idle',3,56,5,40); r=random.Random(6); c.shape(star(56,24,23,20.5,26,.1),F('e8b45c'),1,F('b98346')); c.eye(50,29,4,(.2,0)); c.eye(62,29,3.6,(-.2,0)); c.grin(56,20,7,5,3); [c.ell(56+q*cos(a),24+q*sin(a),.9,.8,F('a86c30'),0,0) for a,q in [(r.uniform(0,6.28),r.uniform(13,19)) for _ in range(22)]]; [c.shoe(x,4,0,4.5) for x in(47,63)]; c.ding('g8',23,46,.85,-.7); c.kopfmal(80,34); G(c,'tintenteufel','getroffen',1,87,6,20,um=True)
def g9(c): # Meerrettich: wer zuhaut, hüpft
    tisch(c,4); held(c,'g9',38,5,1.35); c.fl(star(60,28,9,3.6,9,.1),F('ff6a2c')); c.fl(star(60,28,6,2.8,9,.1),F('ffe03c')); G(c,'tintenteufel','getroffen',1,77,18,29,um=True,rot=-22); [c.line([(x,6),(x,13)],.8) for x in(70,77,84)]
def g10(c): # Espresso: Tasse rennt
    tisch(c,5); held(c,'g10',52,4,1.35,-.12,5); c.tempo(8,16,18,4,7); c.rauch(20,8,1.1); c.blitz(80,48,1.1,-.3); c.blitz(24,54,.9,.2)
def g11(c): # Kandis: erster Schlag sitzt
    tisch(c,5); held(c,'g11',30,4,1.05); c.push(61,31,-.5); c.shape([(-14,3),(4,5),(15,0),(4,-5),(-14,-3)],F('d9f3ff'),None,F('8cc8ea')); c.line([(-14,0),(14,0)],.6); c.pop(); c.arm((40,26),(50,37),14,1,4); c.knall(74,23,11); G(c,'tintenfass','getroffen',1,84,9,25,um=True,rot=-14)
# ---------------------------------------------------------------- Tauschgeschäfte: links bekommt man, rechts zahlt man. Der Riss geht mitten durch
RISS=[(56,50),(49,40),(55,33),(47,24),(53,16),(45,8),(49,-2)]
def tausch(c,gut,schlecht):
    c.grund(F('ffd86a')); c.strahl(24,22,F('ffe690'),10); c.boden(8,F('e0a040'),1); gut(c)
    d=B(48); d.grund(F('5d6478')); [d.line([(x,50),(x-14,-2)],.35,F('747c92')) for x in range(56,118,7)]; d.boden(8,F('444a5c'),1); schlecht(d)
    m=Image.new('L',c.im.size); ImageDraw.Draw(m).polygon(c.P(RISS+[(102,-2),(102,50)]),fill=255); c.im.paste(d.im,(0,0),m); c.d=ImageDraw.Draw(c.im); c.line(RISS,1.7); c.line(RISS,.9,PAPIER)
PAPIER=F('fff6e0')
def p0(c):
    def g(c): c.fig('skelett','atk',1,25,4,36); c.fl(star(40,34,5,2,6,.1),WHITE)
    def s(c): c.push(75,24); c.shape(cat([(-15,-8),(-18,5),(-13,15),(13,15),(18,5),(15,-8)],6),F('4a4f74'),None,F('343856')); c.ell(0,15,15,3.4,F('6d7299'),0); c.eye(-5,6,3.4,(0,-.5)); c.eye(6,6,3,(0,-.5)); c.line(q3((-4,-1),(0,2.4),(5,-1)),1); c.pop(); c.shape(cat([(70,17),(71,9),(64,4),(86,4),(79,9),(80,17)],5),F('79d24e')); c.line([(68,16),(71,19),(74,16),(77,19),(80,16),(83,18)],1)
    tausch(c,g,s)
def p1(c):
    def g(c): c.fig('golem','atk',5,25,3,34); c.herz(27,37,1.15); c.herz(42,33,.6)
    def s(c): # Schnecke mit Gewicht
        c.shape(cat([(58,6),(62,11),(84,10),(89,22),(94,21),(92,7),(76,4)],7),F('d8b48a'),None,F('a88460')); c.line([(90,21),(89,28)],.7); c.line([(93,21),(95,27)],.7); c.eye(89,29,1.9,(0,-.3)); c.eye(95,28,1.7,(0,-.3)); c.shape([(62,11),(66,33),(82,33),(86,11)],F('2c2830'),None,F('17141c')); c.line(el(74,34,5,5,0,14,0,pi),1.8); c.ell(74,21,5,5,F('8c8890'),0,.5)
    tausch(c,g,s)
def p2(c):
    def g(c): c.push(23,13); c.shape([(-15,-9),(-15,6),(15,6),(15,-9)],F('b9763f'),None,F('83502a')); c.shape([(-15,6),(-19,17),(11,19),(15,6)],F('d0905a'),None); c.pop(); [c.fig('skelett','move',i,x,y,18,rot=r) for i,x,y,r in((3,12,20,20),(8,38,25,-20),(5,25,28,0))]; c.push(23,13); c.shape([(-15,-9),(-15,5),(15,5),(15,-9)],F('b9763f'),None,F('83502a')); c.line([(-4,5),(-4,8),(4,8),(4,5)],1); c.pop()
    def s(c): c.push(75,24); c.shape(cat([(0,-15),(-15,1),(-13,11),(-6,13),(0,7)],6)[:36]+[(3,3),(-2,-2),(2,-8)],F('f0406a'),None,F('b0284c')); c.line([(0,8),(3,3),(-2,-2),(2,-8),(0,-14),],.8); [c.line([a,b],.7,F('9aa2b8')) for a,b in(((6,12),(9,11)),((13,9),(14,5)),((14,0),(11,-5)),((8,-8),(5,-12)))]; c.eye(-7,3,2.4,(0,-.4)); c.pop()
    tausch(c,g,s)
def p3(c):
    def g(c): c.fig('skelett','hol',1,17,4,30); c.fig('golem','hol',1,36,3,28); c.fl(star(27,41,4,1.7,5,.3),WHITE)
    def s(c): c.shape([(80,6),(80,40),(97,40),(97,6)],F('2c2438')); c.fl([(82,6),(82,38),(97,38),(97,6)],F('ffe9a0')); [(c.fig('diener-1-winzling','move',i,x,5,16),c.line([(x-3,14),(x-11,20)],.7,F('8a5c3c')),c.ell(x-11,20,4,3.6,F('e0432f'),0,.8),c.ell(x-12,21,.8,.8,WHITE,0,0)) for i,x in((3,78),(9,64))]
    tausch(c,g,s)
def p4(c):
    def g(c):
        [c.fig('diener-1-winzling','move',i,x,y,15,um=u) for i,x,y,u in((1,10,14,1),(5,20,24,0),(9,30,24,0),(13,40,14,0),(3,25,31,1),(7,15,18,1),(11,34,18,0))]; c.push(25,3); c.shape(cat([(-15,-2),(-18,8),(-14,14),(14,14),(18,8),(15,-2)],6),F('4a4f74'),None,F('343856')); c.eye(-5,6,3,(0,.6)); c.eye(6,6,2.7,(0,.6)); c.pop()
    def s(c): # schlaffes Gummischwert
        c.line(q3((66,10),(72,46),(84,30))+q3((84,30),(89,22),(88,9)),4); c.line(q3((66,10),(72,46),(84,30))+q3((84,30),(89,22),(88,9)),2.9,F('cfd6e6')); c.line([(59,14),(74,11)],2.6); c.line([(59,14),(74,11)],1.6,F('ffc93a')); c.line([(66,11),(64,4)],2.4); c.tropfen(94,16,1.1,F('9fd8ff')); c.eye(75,33,2.4,(0,-.5)); c.eye(81,32,2.2,(0,-.5))
    tausch(c,g,s)
def p5(c):
    def g(c):
        for x,r,f in((18,.22,'ff5fae'),(33,-.12,'4aa8ff')): c.push(x,25,r); c.shape([(-9,-14),(-9,14),(9,14),(9,-14)],PAPIER); c.shape([(-6.6,-3),(-6.6,11),(6.6,11),(6.6,-3)],F(f),.7); c.fl(star(0,4,5,2.2,5,.3),F('ffe03c')); [c.line([(-5,y),(5,y)],.6,F('a89c8a')) for y in(-7,-10.5)]; c.pop()
        c.arm((10,-4),(26,9),16,1,5.4)
    def s(c): # endlose Rechnung
        c.shape([(62,50),(62,14)]+q3((62,14),(62,5),(72,6))+q3((72,6),(96,8),(96,3))[2:]+[(99,9)]+q3((99,14),(84,15),(82,18))+[(82,50)],PAPIER,None,F('d3c19a')); [c.line([(65,y),(65+w,y)],.8) for y,w in((42,12),(38,9),(34,13),(30,7),(26,11))]; c.line([(64,21),(80,21)],1,F('c8282c')); c.push(86,30,-.3); c.fl(star(0,0,8.4,3.8,5,.3),INK); c.fl(star(0,0,6.6,2.9,5,.3),F('8f94ac')); c.pop(); c.line([(79,24),(93,36)],1.6,F('c8282c'))
    tausch(c,g,s)
def p6(c):
    def g(c): c.glanz([(20,50),(3,4),(47,4),(30,50)],WHITE,.6); c.fig('skelett','atk',4,16,4,33); c.fig('feuerteufel','atk',4,37,3,34,um=True)
    def s(c): c.push(75,17); c.shape([(-9,-1),(-10,24),(8,24),(8,-1)],F('a04038'),None,F('70282c')); c.shape([(-11,-5),(-11,1),(12,1),(12,-5)],F('c05048'),None,F('86303a')); [c.line([(x,-5),(x,-13)],1.6) for x in(-9,9)]; c.pop(); c.line([(60,6),(92,42)],3.4); c.line([(60,6),(92,42)],2.2,F('e8402c')); c.line([(60,42),(92,6)],3.4); c.line([(60,42),(92,6)],2.2,F('e8402c'))
    tausch(c,g,s)
def p7(c):
    def g(c): c.push(23,2); c.shape(cat([(-13,0),(-16,9),(-12,15),(12,15),(16,9),(13,0)],6),F('4a4f74'),None,F('343856')); c.ell(0,15,13,3,F('79d24e'),0); c.eye(-4,7,2.8,(0,.3)); c.eye(5,7,2.5,(0,.3)); c.pop(); [c.line(q3((x,21),(x-5,28),(x,33))+q3((x,33),(x+5,38),(x+2,44)),1.5,F('ff9ad0')) for x in(14,24,34)]; [(c.shape(star(x,y,q,q*.45,5,.3),WHITE,.8)) for x,y,q in((9,37,3.4),(42,30,3),(29,41,2.6))]
    def s(c):
        for x,y,h,n,i in((62,17,17,'tintenteufel',2),(76,19,17,'tintenfass',2),(90,18,17,'tintenteufel',6),(69,7,20,'tintenteufel',9),(84,6,20,'tintenfass',6),(97,6,20,'tintenteufel',4),(58,3,18,'tintenfass',9)): G(c,n,'laufen',i,x,y,h,um=True)
    tausch(c,g,s)
# ---------------------------------------------------------------- Meisterkarten: große Bühne mit rotem Vorhang
def vorhang(c,w,d,licht=True):
    c.grund(w); c.strahl(50,20,mix(w,d,.35),12,.1); c.fl([(-2,-2),(-2,9),(102,9),(102,-2)],F('8a5434')); c.fl([(-2,9),(-2,9.8),(102,9.8),(102,9)],F('5a3426'))
    if licht: c.glanz([(42,52),(14,4),(86,4),(58,52)],F('fff0b8'),.4)
def zug(c):
    R1,R2=F('c8282c'),F('8c1c28')
    for s in(-1,1):
        X=lambda x:50+s*(50-x); c.shape([(X(-3),50),(X(15),50)]+[(X(a),b) for a,b in q3((16,46),(17,24),(6,14))]+[(X(a),b) for a,b in q3((6,14),(11,6),(10,-3))]+[(X(-3),-3)],R1); [c.line([(X(a),b) for a,b in q3((x,50),(x+1,26),(x*.35,14))],.8,R2) for x in(3,7.5,12)]; c.line([(X(-2),14),(X(7),14)],1.5); c.line([(X(-2),14),(X(6.6),14)],.9,F('ffc93a'))
    for i in range(6): x=i*20; c.shape([(x-10,51)]+el(x,45,10,5.4,0,12,pi,2*pi)+[(x+10,51)],R1); c.line(el(x,44.6,9.4,5,0,12,pi*1.08,pi*1.92),.8,F('ffc93a'))
def m0(c):
    vorhang(c,F('6a4fb0'),F('4a357f')); [c.fig(n,'idle',2,x,7,h,voll=F('3a2a62')) for n,x,h in(('pilz',19,19),('golem',32,20),('geist',70,21),('feuerteufel',84,22))]; c.glanz([(44,52),(30,4),(70,4),(56,52)],F('fff6d0'),.75); c.beine(50,4,.8); c.ding('m0',50,22.5,.84); c.arm((40,22),(32,31),12,1,3.2); c.arm((60,22),(68,31),12,-1,3.2); zug(c)
def m1(c):
    vorhang(c,F('8f78d8'),F('6a54b0')); [c.fig(n,'idle',i,x,12,h) for n,i,x,h in(('skelett',2,24,23),('geist',4,37,23),('trommelhase',2,64,27),('feuerteufel',5,77,23))]; c.shape([(12,-3),(14,14),(86,14),(88,-3)],PAPIER,None); [c.shape(el(x,13,4.6,4,0,10,pi,2*pi),PAPIER,.7) for x in range(18,86,8)]; c.ding('m1',50,25,.85); zug(c)
def m2(c):
    vorhang(c,F('3c3a78'),F('2a2858'),False); c.luft=F('3c3a78'); c.ell(50,24,16,16,F('ffe9a0'),0,1.2); c.ell(50,24,13,13,PAPIER,0,.5); [c.line([(50+11*cos(a),24+11*sin(a)),(50+12.4*cos(a),24+12.4*sin(a))],.6) for a in np.linspace(0,2*pi,13)]; c.line([(50,24),(50,34)],1.1); c.line([(50,24),(51.6,30.5)],1.5); c.grab(24,8,.9); c.grab(79,8,.9); c.fig('geist','atk',3,31,14,28); AU(c,'tintenteufel','angriff',2,70,6,25); zug(c)
def m3(c):
    vorhang(c,F('7a4fa8'),F('58367f')); c.ell(50,24,24,22,F('ffb04a'),0,0); c.ding('m3',49,19,.95); c.eye(45.5,25.5,2.2,(.3,.5)); c.eye(52.5,25.5,2,(-.1,.5)); c.fig('bombenschleim','idle',3,24,4,17); c.fig('suppenhuhn','hit',2,78,4,19,um=True); zug(c)
def m4(c):
    vorhang(c,F('6a5cb0'),F('4c4086')); c.flamme(50,5,.75); [c.shape([(x,2),(x,11),(x+2.5,11),(x+2.5,2)],F('6a6480'),.8) for x in(33,64)]; G(c,'tintenteufel','warten',3,43,25,16); G(c,'tintenfass','warten',5,58,25,14); c.push(50,12); c.shape(cat([(-17,1),(-20,9),(-17,16),(17,16),(20,9),(17,1)],6),F('4a4f74'),None,F('343856')); c.eye(-5,8,2.8,m='zu'); c.eye(5,8,2.8,m='zu'); c.line(q3((-4,4),(0,2),(4,4)),.8); c.pop(); [c.tropfen(x,y,.8,F('9fd8ff')) for x,y in((32,36),(69,36))]; [c.line(q3((x,30),(x+4,34),(x,39)),.9,F('b4f26a')) for x in(24,76)]; zug(c)
def m5(c):
    vorhang(c,F('7a6ac0'),F('594a98')); c.fig('golem','atk',1,37,4,30); c.ding('m5',44,31,.75,-.35); c.knall(60,27,10); G(c,'koloss','getroffen',1,74,7,20,um=True,rot=-18); zug(c)
def m6(c):
    vorhang(c,F('8a7ad0'),F('6656a8')); c.ell(50,26,20,18,F('fff6d0'),0,0); c.push(50,3); c.hose((-6,8),(-15,4),14,1,1.5); c.hose((6,8),(15,4),14,-1,1.5); c.shoe(-13,2,.1,3.4); c.shoe(10,2,.1,3.4); c.shape(cat([(-9,5),(-12,15),(-8,24),(8,24),(12,15),(9,5)],6),F('4a4f74'),None,F('343856')); c.ell(0,24,9.4,2.2,F('6d7299'),0); c.eye(-4,17,2.6,m='zu'); c.eye(4,17,2.6,m='zu'); c.line(q3((-3,13),(0,11.6),(3,13)),.8); c.line(el(0,10,11,2.6,0,14,pi,2*pi),1.6,F('ffd23c')); c.pop(); c.arm((39,19),(29,18),11,1,3); c.arm((61,19),(71,18),11,-1,3); c.line(el(50,36,8,2.2),1.6); c.line(el(50,36,8,2.2),.9,F('ffd23c')); c.ell(24,8,7,2,WHITE,0,.8); c.ell(24,8.2,4,1,F('d3c19a'),0,0); zug(c)
def m7(c):
    vorhang(c,F('7a5cc8'),F('5a409c')); c.shape([(26,4),(26,14),(46,14),(46,4)],F('b9763f'),None,F('83502a')); c.ell(36,15,8,2,INK,0,.6); c.line(q3((36,15),(30,26),(42,25)),1.8,F('d99a20')); c.shape(cat([(41,24),(50,27),(60,40),(66,36),(66,14),(60,11),(50,21)],6),F('ffc93a'),None,F('d99a20')); c.ell(64,25,5,12.6,F('8a5a14'),0,.9)
    [c.ell(x,y,q,q,f,0,.9) for (x,y,q),f in zip(((76,26,4.6),(73,38,3.6),(75,13,3.8),(84,34,3.2),(84,19,3.4),(62,43.5,2.4)),SCHMECKT)]; c.fig('trommelhase','idle',2,20,5,20); zug(c)
def bild(id):
    n,k=id[0],int(id[1:]); random.seed(id); c=B(48 if n in 'pm' else 66); c.luft=ORT
    if n in 'nlxf': {'n':mehr,'l':stufe,'x':aus,'f':premiere}[n](c,k)
    else: globals()[id](c)
    return c.out().convert('RGB')
ALLE=[n+str(i) for n,k in(('t',12),('n',12),('l',12),('x',12),('f',12),('s',4),('w',1),('h',1),('g',12),('p',8),('m',8)) for i in range(k)]
def eins(id): bild(id).quantize(256,dither=Image.Dither.NONE).save(f'{ZIEL}/{id}.png',optimize=True)
if __name__=='__main__':
    os.makedirs(ZIEL,exist_ok=True)
    with Pool(4) as p: p.map(eins,[i for i in ALLE if i in sys.argv[2:] or i[0] in sys.argv[2:] or len(sys.argv)<3],1)

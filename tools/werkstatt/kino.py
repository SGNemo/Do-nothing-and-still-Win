# Das alte Kino. Einheit = 1280er Bild geteilt durch 8/3, x von der Mitte aus, y vom unteren Rand nach oben.
import sys, random
from toon import *
import figuren_alt as FA
Z=sys.argv[1]; K=8/3
def b(x,y): return ((x-640)/K,(720-y)/K)      # aus Bildpunkten
def R(c,x0,y0,x1,y1,col,ink=.8,sh=None,off=(-1,1.2)): c.shape([b(x0,y0),b(x1,y0),b(x1,y1),b(x0,y1)],col,ink,sh,off)
def poly(c,p,col,ink=.8,sh=None,off=(-1,1.2),weich=0): q=[b(*a) for a in p]; c.shape(cat(q,weich) if weich else q,col,ink,sh,off)
def lin(c,p,w,col=INK): c.line([b(*a) for a in p],w,col)
random.seed(4)
def wand():
    c=T(640,300,320,285,.8)
    WA,WB,HO,HD=H('7d3f52'),H('74384b'),H('7a4c33'),H('5e3826')
    R(c,-300,-100,1600,560,WA,0)
    for i in range(-12,40): 
        if i%2==0: R(c,-20+i*44,-100,24+i*44,420,WB,0)
    for x in range(-196,1500,88):
        for y in range(-20,420,92):
            yy=y+(46 if (x//88)%2 else 0)
            if yy<395: poly(c,[(x,yy-9),(x+6,yy),(x,yy+9),(x-6,yy)],H('8f5062'),0)
    # Holzsockel
    R(c,-300,420,1600,520,HO,.8); R(c,-300,410,1600,426,H('946042'),.8)
    for x in range(-280,1600,92): R(c,x,440,x+74,506,HD,.5,H('4c2c1e'),(-.8,.9))
    # Boden mit Teppich
    R(c,-300,520,1600,800,H('4d3a52'),.8)
    for i in range(-3,16): poly(c,[(640+(i-6)*150,520),(640+(i-6)*150+75,520),(640+(i-6.0)*230+115,800),(640+(i-6.0)*230,800)],H('453349'),0)
    for _ in range(60):
        x,y=random.uniform(-160,1440),random.uniform(535,720); c.ell(*b(x,y),2.6,1,H('5a4660'),0,0)
    # Buehne
    poly(c,[(318,446),(962,446),(1000,486),(280,486)],H('b57a48'),.9)
    for i in range(1,12): lin(c,[(318+i*53.6,447),(280+i*60,485)],.3,H('8a5630'))
    R(c,280,486,1000,532,H('8a5232'),.9,H('6b3c22'),(-1,3))
    for i in range(11): x=304+i*67; poly(c,[(x-16,488),(x-12,474),(x+12,474),(x+16,488)],H('caa04a'),.7,H('9a7430'))
    # Leinwand
    R(c,372,112,908,448,H('4a2c22'),.9); R(c,392,128,888,428,H('efe6cf'),.8)
    poly(c,[(392,128),(420,128),(392,170)],H('ded2b6'),0); poly(c,[(888,428),(850,428),(888,380)],H('ded2b6'),0)
    # Riss mit Flicken
    lin(c,[(862,140),(868,152),(862,162),(870,174)],.4); poly(c,[(852,146),(878,143),(881,166),(855,170)],H('d8b98a'),.5); [lin(c,[(850+i*8,y),(853+i*8,y+7)],.3) for i in range(4) for y in(142,166)]
    # Vorhaenge
    RO,RD=H('b03a40'),H('862630')
    for s in(-1,1):
        m=640; X=lambda x:m+s*(x-m)
        poly(c,[(X(320),96),(X(415),96),(X(408),190),(X(384),300),(X(392),452),(X(300),452),(X(308),280)],RO,.9,None)
        for k in range(4): lin(c,[(X(330+k*20),104),(X(326+k*17),280),(X(316+k*20),448)],.55,RD)
        poly(c,[(X(300),296),(X(396),286),(X(394),304),(X(302),314)],H('e8b43a'),.8,H('b07f1e')); c.ell(*b(X(304),322),3,5,H('e8b43a'),0,.7,H('b07f1e'))
    for i in range(7):
        x=302+i*96.6; poly(c,[(x,88),(x+97,88),(x+97,112),(x+72,138),(x+48,144),(x+24,138),(x,112)],RO,.8,RD,(-1.4,2)); lin(c,[(x+48,96),(x+48,134)],.4,RD)
    R(c,290,76,990,96,H('e0a838'),.9,H('a97a20'))
    # Leuchtschild ueber der Buehne
    poly(c,[(372,2),(908,2),(934,40),(908,88),(372,88),(346,40)],H('30283e'),1.1,H('221b2e'),(-1.5,2)); poly(c,[(386,12),(894,12),(914,42),(894,78),(386,78),(366,42)],H('4a3d5e'),.6)
    # Regal fuer die Kessel
    R(c,982,212,1264,228,H('946042'),.9,H('6a4028')); [poly(c,[(x,228),(x+20,228),(x,254)],H('7a4c33'),.7) for x in(1002,1216)]
    # Spinnweben
    for x0,s in((0,1),(1280,-1)):
        for a in(.15,.6,1.1): lin(c,[(x0,0),(x0+s*70*cos(a),70*sin(a))],.25,H('b08c98'))
        for q in(30,52): lin(c,[(x0+s*q*cos(a),q*sin(a)) for a in(.0,.15,.37,.6,.85,1.1,1.5)],.25,H('b08c98'))
    # Tresen mit Popcorn
    TR,TD=H('a35c3a'),H('7c4126')
    R(c,966,398,1330,556,TR,1,TD,(-2,3)); R(c,952,380,1340,402,H('d9a35e'),1,H('ac7638'))
    for i in range(3): R(c,986+i*104,420,1072+i*104,538,H('8d4c2e'),.6,H('6e3820'))
    [c.shape(star(*b(1029+i*104,479),9,4,5,.3),H('e8b43a'),.7) for i in range(3)]
    # Popcornmaschine
    R(c,1178,286,1262,380,H('cfe4e2'),.9,H('a9c6c6')); 
    for i in range(26): x=1186+random.random()*68; y=374-random.random()*30*(1-abs(x-1220)/60); c.ell(*b(x,y),3,2.6,H('fff2c4'),0,.45,H('e8c878'))
    poly(c,[(1170,286),(1270,286),(1254,262),(1186,262)],H('c8413e'),.9,H('962a30')); c.ell(*b(1220,258),4,3,H('e8b43a'),0,.7); R(c,1172,372,1268,384,H('c8413e'),.8)
    # Filmrollen und Kabel am Boden
    for x,y,r in((226,560,30),(262,572,22)):
        c.ell(*b(x,y),r/K,r/K*.92,H('8a93a8'),0,.9,H('636c82')); [c.ell(*b(x+r*.52*cos(a),y+r*.48*sin(a)),r/K*.24,r/K*.22,H('30283e'),0,.4) for a in np.linspace(0,2*pi,6)[:-1]]; c.ell(*b(x,y),1.6,1.5,INK,0,0)
    return c
def sitze():
    # Sitzreihe ganz vorn, dahinter sitzt das Publikum
    c=T(640,60,320,55,.8)
    for i in range(-3,18):
        x=-8+i*92+46; P1,P2=H('8a2f3c'),H('651f2c')
        poly(c,[(x-40,740),(x-41,668),(x-34,648),(x-16,640),(x+16,640),(x+34,648),(x+41,668),(x+40,740)],P1,.9,P2,(-1.6,2.6),0)
        poly(c,[(x-28,740),(x-29,676),(x-20,660),(x+20,660),(x+29,676),(x+28,740)],H('9c3a47'),.45)
        c.ell(*b(x,684),1.4,1.4,H('e8b43a'),0,.4)
    for i in range(-3,18): x=-8+i*92; R(c,x-7,690,x+7,760,H('5e3826'),.8,H('42261a'))
    return c
def buch():
    c=T(66,46,33,40,.8)
    c.shape([(-29,0),(29,0),(27,28),(-27,28)],H('7c3a2a'),.9,H('5a261c')); 
    for s in(-1,1):
        for q in(2,1,0): c.shape([(0,2+q),(s*14,4.4+q),(s*26,2+q),(s*24.6,27+q),(s*13,29+q),(0,27+q)],H('f3e7c8') if q==0 else H('d8c69c'),.5)
        for k in range(5): c.line([(s*5,22-k*3.6),(s*13,23.4-k*3.6),(s*21,22-k*3.6)],.3,H('b09a78'))
    c.ell(-13,11,5,4,H('5fae3c'),0,.5); c.ell(-13,13.4,5,1.3,H('b9ec5a'),0,.4); c.shape(star(13,10,5,2.2,5,.3),H('e8b43a'),.5)
    c.shape([(-1.4,27),(1.4,27),(2,-4),(0,-2),(-2,-4)],H('c8413e'),.5); c.eye(-5,33,3.4,(.1,-.35)); c.eye(4.4,33.4,2.8,(-.1,-.35)); return c
def topf(I,ID,extra=None):
    # kleiner Kessel fuers Regal
    c=T(42,36,21,33,.9)
    [c.shape([(s*8-2,0),(s*8+2,0),(s*8+1.4,5),(s*8-1.4,5)],ID,.8) for s in(-1,1)]
    c.shape(cat([(-15,24),(-16,14),(-11,5),(0,3),(11,5),(16,14),(15,24)],6),I,.9,ID,(-2,2)); c.ell(0,24,16.5,4,I,0,.9,ID,(-.8,.8)); c.ell(0,24.4,13,2.6,H('5fae3c'),0,.5); c.ell(-4,25,3,2,H('b9ec5a'),0,.4)
    [c.hose((s*15,20),(s*18,14),8,s,1) for s in(-1,1)]; c.eye(-4.6,14,3.4,(.2,0)); c.eye(4,14.4,2.8,(-.2,0)); c.grin(0,9,4,2.4,2)
    return c
POT={'druck':(H('c4483e'),H('8a2a2c')),'suppe':(H('e9dcc0'),H('b9a67e')),'fondue':(H('e8a02e'),H('ad6a16'))}
def speicher(c,n,k=1): im=c.out(); im=im.resize((int(im.width*k),int(im.height*k)),Image.LANCZOS) if k!=1 else im; im.save(Z+'/'+n+'.png',optimize=True); print(n,im.size)
if __name__=='__main__':
    speicher(wand(),'wand'); speicher(sitze(),'sitze'); speicher(buch(),'buch')
    speicher(topf(FA.IRON,FA.IRONd),'topf-alt')
    for n,(a,d) in POT.items(): speicher(topf(a,d),'topf-'+n)

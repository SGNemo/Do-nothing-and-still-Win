# Was die Gegenden lebendig macht: kleine Tiere, die vor Kessel und Knall fluechten, dazu Fernsicht, Neonschein und Teppich im Krimi.
# Wird von kulissen.py eingebunden. Tiere sind klein und matt gemalt, ohne Tuscherand, damit sie niemand fuer Truppen oder Gegner haelt.
from cel import *
F=lambda f,*v:(lambda b:f(b,*v))
KB='1c2138'
def auge(b,x,y,r=1.5): b.fl(el(x,y,r+1.1,r+1.3),'e8e0d0','a8a0b0',linie=0,wack=.1); b.fl(el(x+.4,y,r*.7,r),'1c1828','1c1828',linie=0,wack=0)
# Voegel schauen alle nach rechts. art: 0 sitzt, 1 pickt, 2 Fluegel oben, 3 Fluegel unten
def vogel(b,art,f,s,schnabel,g=1.0,bauch=None,kahl=False):
    k=lambda p:[(x*g,y*g) for x,y in p]; bauch=bauch or f
    if art<2:
        b.fleck(0,0,13*g,4*g,KB,.45); [b.st(k([(x,0),(x+.5,7)]),1.5,schnabel,.9,.1) for x in(-2,3)]
        b.fl(k(cat([(-19,9),(-9,16),(2,18),(9,13),(6,6),(-4,5)],6)),f,s,wack=.4); b.fl(k(cat([(0,7),(5,15),(9,12),(6,7)],5)),bauch,s,linie=0,wack=.3)
        b.fl(k(cat([(-17,9),(-7,14),(1,12),(-5,8)],5)),s,s,linie=.4,wack=.3)
        x,y=(9,22) if art==0 else (14,7)
        if kahl: b.ast(k([(5,14),(11,18) if art==0 else (12,12),(x,y)]),4*g,3*g,'c08a80','7a4c58'); b.fl(k(el(4,14,5,3.4)),'d8cfc4','8a8094',wack=.3)
        else: b.fl(k(cat([(2,12),(x-5,y),(x+3,y-3),(8,9)],5)),f,s,linie=0,wack=.2)
        b.fl(k(el(x,y,5.4,5)),'c08a80' if kahl else f,'7a4c58' if kahl else s,wack=.3); b.fl(k([(x+4,y+2),(x+11,y-1.5 if art==0 else y-5),(x+4,y-2.4)]),schnabel,linie=.4,wack=.1); auge(b,(x+1.6)*g,(y+1)*g,1.3*g)
    else:
        o=1 if art==2 else -1
        b.fl(k(cat([(-6,1),(-14,17*o),(-3,20*o),(5,2)],6)),s,s,linie=.5,wack=.4)
        b.fl(k(cat([(-20,1),(-8,5),(6,5),(12,1),(4,-4),(-8,-3)],6)),f,s,wack=.4); b.fl(k(cat([(-2,2),(-9,19*o),(4,17*o),(8,2)],6)),f,s,linie=.6,wack=.4)
        b.fl(k(el(12,4,5,4.6)),'c08a80' if kahl else f,'7a4c58' if kahl else s,wack=.3); b.fl(k([(16,6),(23,3),(16,2)]),schnabel,linie=.4,wack=.1); auge(b,13.6*g,5*g,1.3*g)
def frosch(b,art):
    f,s='7fa060','3f6250'
    if art==0: b.fleck(0,0,13,4,KB,.4); b.fl(cat([(-12,1),(-10,9),(0,13),(11,9),(12,1),(0,-1)],6),f,s,wack=.4); [b.fl(el(x,12,3.4,3.4),f,s,wack=.2) for x in(-5,6)]; [auge(b,x,13,1.4) for x in(-5,6)]; b.st(cat([(-6,6),(1,4),(8,6)],5,False),1.1,deck=.7); [b.st([(x,1),(x+4*q,0)],2.4,s,.9,.1) for x,q in((-9,-1),(9,1))]
    else: b.fl(cat([(-10,-2),(-6,5),(6,9),(13,6),(9,0),(-2,-4)],6),f,s,wack=.4); b.st(cat([(-8,-1),(-15,-1),(-19,-7)],5,False),2.8,s,.95,.1); b.st([(7,0),(12,-5)],2.4,s,.95,.1); b.fl(el(7,9,3.4,3.4),f,s,wack=.2); auge(b,8,10,1.4)
def echse(b,art):
    f,s='a8a060','5c5a50'; q=1 if art else -1; b.fleck(0,0,20,3.4,'6a4440',.4)
    b.st(cat([(-22,2+3*q),(-15,2-2*q),(-8,4)],6,False),3,f,.95,.1); [b.st(cat([(x,4),(x+3*q*z,2),(x+5*q*z,-1)],4,False),1.8,s,.95,.1) for x,z in((-6,1),(6,-1))]
    b.fl(cat([(-10,3),(-4,7),(6,7),(12,9),(18,7),(17,4),(8,3)],6),f,s,wack=.3); auge(b,13.4,7.4,1.3); [b.fl(el(x,6,1.3,1),s,s,linie=0,wack=.1) for x in(-5,0,5)]
def katze(b,art):
    f,s='8a86a0','4c4868'
    if art==0:
        b.fleck(0,0,13,4,KB,.45); b.st(cat([(-7,2),(-15,5),(-15,14),(-11,18)],6,False),3.4,f,.95,.1); b.fl(cat([(-9,0),(-9,10),(-4,19),(4,19),(8,9),(8,0)],6),f,s,wack=.4); x,y=1,24
    else:
        q=1 if art==1 else -1; b.fleck(0,0,17,3.4,KB,.4); [b.st(cat([(x,8),(x+4*q*z,4),(x+7*q*z,0)],4,False),2.8,s if z<0 else f,.95,.1) for x,z in((-10,1),(-7,-1),(8,-1),(11,1))]
        b.st(cat([(-12,12),(-21,16),(-27,14)],5,False),3.2,f,.95,.1); b.fl(cat([(-14,8),(-10,15),(4,14),(14,16),(14,9),(0,7)],6),f,s,wack=.4); x,y=17,18
    [b.fl([(x+z*6.6,y+2),(x+z*6,y+10),(x+z*1.4,y+6)],f,s,linie=.6,wack=.2) for z in(-1,1)]; b.fl(el(x,y,7.4,6.4),f,s,wack=.3)
    for z in(-2.8,3.4): b.fl(el(x+z,y+.6,1.9,2.2),'ffd24e','f4ae3a',linie=0,wack=0); b.fl(el(x+z,y+.6,.6,1.7),'1c1828','1c1828',linie=0,wack=0)
# ------------------------------------------------ Krimi: Fernsicht
def fern(b,v): # Daecher der Nachbarstrasse, nur Umriss und ein paar Lichter
    r=b.r; x=-206; i=0
    while x<206:
        w=r.uniform(38,70); h=r.uniform(120,215); f=('3c4060','464868','383c5a')[i%3]; b.fl(box(x,-6,x+w,h),f,'2a2c48',linie=.4); b.fl(box(x-2,h-3,x+w+2,h+4),'4e5072','32345a',linie=.3)
        q=(i+v)%4
        if q==0: [b.st([(x+w*.5+z*9,h),(x+w*.5+z*7,h+18)],2.4,'2c2e4a',1,.05) for z in(-1,1)]; b.fl(box(x+w*.5-12,h+16,x+w*.5+12,h+40),'4a4660','2c2a48',linie=.5); b.fl([(x+w*.5-14,h+38),(x+w*.5,h+54),(x+w*.5+14,h+38)],'3a3c5c','26284a',linie=.5)
        elif q==1: b.fl(box(x+8,h,x+18,h+22),'4a4660','2c2a48',linie=.4)
        elif q==2: b.st([(x+w*.6,h),(x+w*.6,h+34)],1.8,'2c2e4a',1,.05); [b.st([(x+w*.6-9+k,h+20+k*2),(x+w*.6+9-k,h+20+k*2)],1.4,'2c2e4a',1,.05) for k in(0,4)]
        for yy in np.arange(18,h-14,24):
            for xx in np.arange(x+9,x+w-10,15):
                if r.random()<.62: an=r.random()<.16; b.fl(box(xx,yy,xx+7,yy+11),'f6cc62' if an else '2a2e4c','e8a63e' if an else '22264a',linie=0,wack=.2,deck=.9)
        x+=w-2; i+=1
def leuchtturm(b):
    for k in range(5): b.fl([(-24+k*2.2,8+k*34),(-24+(k+1)*2.2,8+(k+1)*34),(24-(k+1)*2.2,8+(k+1)*34),(24-k*2.2,8+k*34)],('a84c50','d8d0c4')[k%2],('582a48','847a94')[k%2],linie=.7)
    b.fl(box(-19,176,19,183),'5a5668','2c2a40'); b.fl(box(-10,182,10,206),'ffd66a','f6b440',linie=.8); [b.st([(x,182),(x,206)],1.6,deck=.8) for x in(-4,4)]; b.fl([(-14,204),(0,222),(14,204)],'a84c50','582a48')
    [b.fl(el(x,150,3,4),'2a2438','1c1828',linie=0,wack=.2) for x in(-6,6)]; b.st(cat([(-7,140),(0,136),(7,140)],5,False),2)
    b.fl(cat([(-52,-6),(-40,10),(-10,15),(18,11),(44,9),(54,-6)],6),'5c5a70','34324e')
def schiff(b): # Dampfer, liegt im Hafenwasser
    b.fl(box(-84,144,108,196),'d0c8bc','7c7290',warm='d8c8a8'); b.fl(box(-52,192,62,230),'d8d0c4','847a94'); [b.fl(el(x,172,8,8),'f6cc62' if x!=8 else '4c5470','e8a63e' if x!=8 else '2c3050',linie=1) for x in(-62,-28,8,36,64,90)]; [b.fl(box(x-10,202,x+10,220),'f6cc62','e8a63e',linie=.8) for x in(-30,2,34)]
    for x in(-26,34): b.fl([(x-15,228),(x-10,288),(x+18,288),(x+15,228)],'a84c50','582a48',warm='bc6858'); b.fl(box(x-11,268,x+19,282),'e0d6c4','8a8094',linie=.6); b.fl(box(x-12,282,x+20,290),'34304a','1e1a30',linie=.6)
    b.st([(-108,140),(-104,262)],4,'5a546c',1,.05); [b.st([(-104,258),(x,y)],1.4,'5a546c',.9,.1) for x,y in((-146,156),(-40,230))]
    b.fl(cat([(-152,158),(-140,130),(-128,70),(-120,2),(138,2),(146,76),(148,150),(0,142)],6),'4c587c','282a4c',warm='646888'); b.fl([(-124,34),(-119,2),(138,2),(142,34)],'a84c50','582a48'); b.st(cat([(-148,148),(0,134),(146,142)],8,False),4,'d8ccb4',.9,.1); b.st([(-124,35),(142,35)],3,'d8ccb4',.8,.1)
    # Gesicht tief am Bug, damit es unter der Wellentafel zu sehen ist
    for x in(-104,-76): b.fl(el(x,94,10,13),'e8e0d0','a8a0b0',linie=.8); b.fl(el(x-2,92,5,8),'1c1828','1c1828',linie=0,wack=.2)
    b.st(cat([(-114,60),(-94,50),(-68,61)],6,False),4); b.st([(-52,86),(-40,56)],3,'9a98a8',.9)
    [b.fl(el(x,88,7,7),'f6cc62' if x!=48 else '34304a','e8a63e' if x!=48 else '1e1a30',linie=1) for x in(-14,17,48,79,110)]
    b.fl(cat([(x,(6 if k%2 else 1)) for k,x in enumerate(range(-142,164,17))]+[(150,-8),(0,-9),(-134,-8)],6),'6c889a','4a6280',linie=.5,rund=0)
def neon(b,f): # Spiegelung der Leuchtreklame auf nassem Pflaster: senkrechte Schlieren, keine runde Lache wie echtes Licht
    r=b.r
    for i in range(10): # je Farbe eine Saeule aus geschwungenen Balken, nach vorn schmaler
        x=-104+i*23+r.uniform(-5,5); l=r.uniform(56,100)*(1-.45*abs(x)/112); y=r.uniform(-4,4); w=r.uniform(9,13); c=f[i%len(f)]; n=int(l//11)
        for k in range(n): q=w*(1-.7*k/n); d=2.4*(1 if k%2 else -1); b.fl(cat([(x-q+d,y-k*11),(x+d*.4,y-k*11+3.6),(x+q+d,y-k*11+.6),(x+d*.4,y-k*11-3.4)],5),c,c,linie=0,deck=.62*(1-.5*k/n),rund=0,schatten=0)
def teppich(b):
    b.fl([(-30,-2),(-27,92),(27,92),(30,-2)],'a83c4a','5c2444',warm='c05a50',linie=.8); [b.st([(s*26,0),(s*23.5,91)],2.6,'d8a850',.9,.1) for s in(-1,1)]; [b.st([(-27,y),(27,y)],1.2,deck=.3) for y in(24,48,70)]
def kordel(b):
    b.fleck(0,0,44,7,KB,.45)
    for x in(-34,34): b.fl(el(x,0,8,3),'c89a4c','6c4c4c',linie=.6); b.ast([(x,0),(x,32)],3.4,3,'d8b060','7a5a50'); b.fl(el(x,35,4.4,4.4),'e8c878','8a6a54',linie=.6)
    b.st(cat([(-34,29),(-16,16),(0,12),(16,16),(34,29)],8,False),6,'b04450',1,.05)
def strahler(b): # Premierenscheinwerfer
    b.fleck(0,0,34,9,KB,.5); [b.ast([(0,24),(x,-3)],5,4,'5a5668','2c2a40') for x in(-20,2,20)]
    b.fl(cat([(-22,28),(-26,48),(-6,66),(16,58),(8,28)],6),'6c7088','34344e',warm='7c7484'); b.fl(el(8,56,20,11,-.75),'ffd66a','f6b440',linie=1); b.fl(el(9,57,11,6,-.75),'fff0b8','ffd66a',linie=0,wack=.2)
RABE=('6c6c8e','40406a','b89a74'); GEIER=('7a5c5c','4a3444','c8a05c'); TAUBE=('8e96b0','565c80','d09a78'); MOEWE=('d4d4d8','8088a4','e0a850')
def schar(n,a,g=1.0,**k): return {f'{n}-{i}':(F(lambda b,i:vogel(b,i,*a,g,**k),i),*( (int(48*g),int(38*g),int(23*g),int(6*g)) if i<2 else (int(54*g),int(58*g),int(25*g),int(29*g)) )) for i in range(4)}
NEU={'friedhof':{**schar('rabe',RABE,1.15),'frosch-0':(F(frosch,0),36,28,18,7),'frosch-1':(F(frosch,1),42,28,23,13)},
'western':{**schar('geier',GEIER,1.35,kahl=True),'echse-0':(F(echse,0),52,20,27,6),'echse-1':(F(echse,1),52,20,27,6)},
'krimi':{**schar('taube',TAUBE,1.0),**schar('moewe',MOEWE,1.2),'katze-0':(F(katze,0),38,48,20,7),'katze-1':(F(katze,1),64,42,33,7),'katze-2':(F(katze,2),64,42,33,7),
 'fern-1':(F(fern,0),400,276,200,4),'fern-2':(F(fern,1),400,276,200,4),'leuchtturm':(leuchtturm,124,240,60,14),'haus-7':(schiff,344,306,170,12),
 'neon-1':(F(neon,('ffb84e','e0506c','ffd66a')),256,130,128,112),'neon-2':(F(neon,('c86ae0','48c8d8','ffb84e')),256,130,128,112),'teppich':(teppich,76,108,38,8),'kordel':(kordel,96,52,48,10),'strahler':(strahler,72,86,34,10)}}

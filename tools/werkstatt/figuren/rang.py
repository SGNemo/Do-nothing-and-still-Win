# Raenge: was die zwoelf Truppen je Stufe auf dem Kopf tragen (Stufe 2 klein, 3 gross, 4 voellig uebertrieben), dazu der Strahlenkranz der Ausgerasteten.
# Die Figuren selbst bleiben unveraendert. truppen.py merkt sich beim Zeichnen je Bild, wo der Kopf sitzt (c.anker), daraus wird anker.json.
# Ansehen: python3 rang.py probe <bild.png> [idle|move|atk|...]   Einbauen: python3 rang.py packen <voller Pfad zu stil/>, danach --import
import sys, os, json
import truppen as TR
from truppen import *
NAMEN12=['skelett','bombenschleim','irrlicht','golem','kraehen','geist','pilz','feuerteufel','rollmops','trommelhase','krake','suppenhuhn']
RO,ROD=H('f0402c'),H('a82018'); GO,GOD=H('ffc83c'),H('d08a14'); CM,CMD=H('fff3d0'),H('d8c090'); BL,BLD=H('3f7bf0'),H('2450a8'); GR,GRD=H('4fc04a'),H('2f8a3a'); BR,BRD=H('b8703a'),H('80481e'); TK,TKD=H('24c8d8'),H('0f86a0'); PK_,PKD=H('ff8ab8'),H('d04a80'); WS,WSD=WHITE,H('cfc8d8'); NV,NVD=H('2c4a9c'),H('1a2c66')
# ---- Bausteine. 0,0 ist der Scheitel, y nach oben
def band(c,x,y,b,h,f,d=None,durch=3): c.shape([(x+q*b,y-durch*(1-q*q)) for q in np.linspace(-1,1,13)]+[(x+q*b,y+h-durch*(1-q*q)) for q in np.linspace(1,-1,13)],f,None,d,(-1.2,.6))
def kerze(c,x,y,h=7,f=RO,r=1): c.shape([(x-1.5*r,y),(x+1.5*r,y),(x+1.5*r,y+h),(x-1.5*r,y+h)],f,c.ink*.7); flamm(c,x,y+h+.6,r)
def flamm(c,x,y,r=1): c.shape(cat([(x-2.2*r,y+1.6*r),(x-1.6*r,y),(x+1.6*r,y),(x+2.2*r,y+1.6*r),(x+.4*r,y+7*r)],5),H('ffb02e'),c.ink*.7); c.ell(x,y+1.8*r,1,1.4*r,H('fff59a'),0,0)
def juwel(c,x,y,r,f): c.ell(x,y,r,r*1.15,f,0,c.ink*.6); c.ell(x-r*.3,y+r*.4,r*.3,r*.3,WHITE,0,0)
def bommel(c,x,y,r,f=WS,d=WSD): c.shape([(x+(r+(.9 if i%2 else -.3))*cos(i*pi/8),y+(r+(.9 if i%2 else -.3))*sin(i*pi/8)) for i in range(16)],f,None,d,(-.8,.8))
def stern(c,x,y,r,f=GO,dreh=pi/2): c.shape(star(x,y,r,r*.48,5,dreh),f,c.ink*.8)
def schleife(c,x,y,r,f,d): [c.shape(cat([(x,y),(x+s*r*1.5,y+r),(x+s*r*1.7,y-r*.2),(x+s*r*1.3,y-r)],5),f,c.ink*.8,d,(-.5,.5)) for s in(-1,1)]; c.ell(x,y,r*.5,r*.55,f,0,c.ink*.8)
def wimpel(c,x,y,h,f,d=None): c.line([(x,y),(x,y+h)],1); c.shape(cat([(x,y+h),(x+7,y+h-1),(x+14,y+h-3.6),(x+7,y+h-6),(x,y+h-7)],4),f,c.ink*.8,d,(-.6,.6))
def krone(c,x,y,b,h,f=GO,d=GOD,juw=(RO,TK,RO),samt=RO):
    if samt: c.shape(cat([(x-b*.8,y+2),(x-b*.86,y+h*.7),(x,y+h*1.05),(x+b*.86,y+h*.7),(x+b*.8,y+2)]),samt,None,ROD)
    o=[(x-b*1.18,y+h)]
    for i in range(4): m=-1+.5*i; o+=[(x+b*(m+.25)*1.03,y+h*.42)]+([(x+b*(m+.5)*1.18,y+h*(1.12 if i==1 else 1))] if i<4 else [])
    c.shape(o+[(x+q*b,y-1.6*(1-q*q)) for q in np.linspace(1,-1,9)],f,None,d,(-1.6,1)); [c.ell(x+b*1.18*q,y+h*(1.12 if q==0 else 1)+.6,1.5+b*.03,1.5+b*.03,f,0,c.ink*.8) for q in(-1,-.5,0,.5,1)]
    [juwel(c,x+b*q,y+h*.2-1.2*(1-q*q),1+b*.07,j) for q,j in zip((-.58,0,.58),juw)]
def zylinder(c,x,y,b,h,f,d,bd,dreh=0,krempe=1.5):
    c.push(x,y,dreh); c.shape(cat([(-b,1),(-b*1.12,h),(0,h+1.6),(b*1.12,h),(b,1),(0,-1)],7),f,None,d,(-2.4,.4)); c.shape([(-b*.98,3),(b*.98,3),(b*1.02,3+h*.2),(-b*1.02,3+h*.2)],bd,c.ink*.7); c.shape(cat([(-b*krempe,2.4),(-b*krempe*.8,-1),(0,-2),(b*krempe*.8,-1),(b*krempe,2.4),(0,.8)],6),f,None,d,(0,1)); c.pop()
def torte(c,x,y,b,h,f,d,guss,gd):
    c.shape([(x+q*b,y-1.5*(1-q*q)) for q in np.linspace(-1,1,9)]+[(x+q*b,y+h) for q in np.linspace(1,-1,9)],f,None,d,(-2.2,.4))
    n=6; t=[(x-b-.6,y+h+1)]
    for i in range(n): q=x-b+2*b*(i+.5)/n; z=y+h-(3.2 if i%2 else 5.4); t+=[(q-b/n*.7,z+.9),(q+b/n*.7,z)]
    c.shape(cat(t+[(x+b+.6,y+h+1),(x,y+h+2.4)],4),guss,c.ink*.8,gd,(0,1))
def birne(c,x,y,r,an=True): c.shape([(x-r*.45,y),(x+r*.45,y),(x+r*.45,y+r*.7),(x-r*.45,y+r*.7)],H('c8a050'),c.ink*.7); c.shape(cat([(x-r*.45,y+r*.6),(x-r,y+r*1.7),(x,y+r*2.7),(x+r,y+r*1.7),(x+r*.45,y+r*.6)],6),H('fff27a'),None,H('ffc83c'),(-r*.16,r*.16)); c.ell(x-r*.4,y+r*1.9,r*.2,r*.32,WHITE,-.4,0)
def kueken(c,x,y,r,dreh=0): c.push(x,y,dreh,r,r); c.ell(0,5,6,5.4,H('ffe23c'),0,None,H('e8ac1e'),(-1,1)); c.shape([(4.6,6.4),(9.6,5),(4.6,3.6)],H('ff8a2e'),c.ink*.7); c.eye(1.4,6.6,1.9,(.2,0),'auf',1); c.line([(-1,10.2),(-2,12.6)],.6); c.line([(0,10.4),(1,12.8)],.6); c.shape(cat([(-6,5),(-2,5.6),(-2.6,2.4),(-5,2)],4),H('ffd01e'),c.ink*.6); c.pop()
def schnecke(c,x,y,r): c.push(x,y,0,r,r); c.shape(cat([(-9,0),(-6,3),(4,3),(7,8),(10.6,8.6),(11,4),(9,0),(0,-1)],5),H('ffd9a0'),None,H('dca060'),(-.6,.8)); [c.line([(8+q,8),(8.4+q*1.6,12.6)],.7) or c.ell(8.4+q*1.6,13,1.3,1.3,WHITE,0,c.ink*.6) for q in(0,2.4)]; c.ell(-2,7.4,7,6.6,TK,0,None,TKD,(-1.2,1.2)); c.line([(-2+q*.62*cos(q*1.3),7.4+q*.62*sin(q*1.3)) for q in np.linspace(.4,7.6,22)],.7); c.pop()
def pilzhut(c,x,y,b,h,f=RO,d=ROD): c.shape(cat([(x-b,y),(x-b*.8,y+h*.6),(x,y+h),(x+b*.8,y+h*.6),(x+b,y),(x,y-h*.14)],7),f,None,d,(-1.6,1.4)); [c.ell(x+b*q,y+h*z,b*r,b*r*.8,WHITE,0,c.ink*.5) for q,z,r in((-.5,.34,.15),(.04,.66,.17),(.56,.32,.14))]
def haus(c,x,y,b,h,tuer=True): c.shape(cat([(x-b,y),(x-b*.9,y+h),(x+b*.9,y+h),(x+b,y),(x,y-1)],6),CM,None,CMD,(-1.4,0)); (c.shape([(x-2.2,y),(x-2.2,y+4)]+el(x,y+4,2.2,2.4,0,8,pi,0)+[(x+2.2,y)],BR,c.ink*.7) if tuer else c.ell(x,y+h*.5,2.3,2.3,H('ffe04a'),0,c.ink*.7))
def blatt(c,x,y,l,a,f=GR,d=GRD): c.push(x,y,a); c.shape(cat([(0,0),(l*.5,l*.24),(l,0),(l*.5,-l*.24)],5),f,c.ink*.8,d,(0,.6)); c.pop()
def locken(c,p,r,f=CM,d=CMD): [(c.ell(x,y,r*z,r*z,f,0,None,d,(-.8,.8)),c.line([(x+r*z*.5*cos(q),y+r*z*.5*sin(q)) for q in np.linspace(.4,4.6,9)],.5,d)) for x,y,z in p]
# ---- die Huete
def skelett_2(c): c.shape([(-9,-1),(0,19),(9,-1),(0,-3)],RO,None,ROD,(-2,0)); [c.ell(x,y,1.5,1.5,WS,0,0) for x,y in((-4,3),(2.6,2),(-.4,8),(3,8),(0,13))]; bommel(c,0,19,3.4,GO,GOD)
def skelett_3(c): krone(c,0,-2,10,13)
def skelett_4(c):
    # drei Kronen uebereinander, obendrauf weht die Ersatz-Unterhose
    c.line([(1,38),(1,58)],1.1); c.shape(cat([(1,57),(9,56),(18,58),(19,47),(12.6,46),(10,51),(7,46),(1,46)],3),WS,None,H('d9cfe0'),(-.8,.8))
    for x,y in((5.4,52),(14.6,53)): c.shape(cat([(x,y-2),(x-2,y+.5),(x-1,y+1.6),(x,y+.8),(x+1,y+1.6),(x+2,y+.5)],4),H('f0452e'),0)
    krone(c,1.6,27,6.4,10,samt=BL,juw=(RO,GR,RO)); krone(c,-1,13,9.4,12,samt=GR); krone(c,0,-3,13,14)
def bombenschleim_2(c): c.shape([(-6,-1),(6,-1),(8,7),(-8,7)],BL,None,BLD,(-1.6,0)); [c.line([(q*.8,0),(q,6)],.5) for q in(-4,0,4)]; c.shape(cat([(-10,7),(-8,12),(0,15),(8,12),(10,7),(0,5.4)],6),PK_,None,PKD); kerze(c,0,13,6)
def bombenschleim_3(c): torte(c,0,-2,14,13,CM,CMD,PK_,PKD); [kerze(c,x,12,7,f) for x,f in((-8,TK),(0,RO),(8,GR))]
def bombenschleim_4(c):
    torte(c,0,-3,19,14,CM,CMD,PK_,PKD); torte(c,0,12,13.6,12,H('ffd0e0'),H('e08aa8'),WS,WSD); torte(c,0,25,8.6,10,CM,CMD,RO,ROD)
    [kerze(c,x,y,6,f,.95) for x,y,f in((-16,12,TK),(16,12,GR),(-11,25,GO),(11,25,BL))]; c.ell(0,39.6,4,4,RO,0,None,ROD); c.line(q3((0,43),(1,48),(6,50),6),.8); [juwel(c,x,2.4,1.7,f) for x,f in((-12,TK),(-4,GO),(4,TK),(12,GO))]
def irrlicht_2(c): birne(c,0,-3,7.4)
def irrlicht_3(c):
    c.line([(0,0),(0,18)],1.2); [c.line([(q,-1),(q+.5,-5)],.9,GOD) for q in np.linspace(-14,14,9)]; c.shape([(-16,-1),(-8,18),(8,18),(16,-1),(0,-3)],RO,None,ROD,(-3,0)); [c.shape([(q*16,-1.4),(q*8,18),(q*8+2.4,18),(q*16+4.4,-1.6)],CM,0) for q in(-.72,-.1,.5)]; band(c,0,-2,16,3,GO,GOD,1.4); c.shape([(-8.4,16.6),(8.4,16.6),(8.4,19.4),(-8.4,19.4)],GO,c.ink*.8); c.ell(0,22,2.4,2.4,GO)
def irrlicht_4(c):
    # ein ganzer Kronleuchter, verkehrt herum
    c.shape(cat([(-5,-2),(-3,8),(-4.4,14),(0,18),(4.4,14),(3,8),(5,-2)],6),GO,None,GOD)
    for s in(-1,1):
        for b,y,z in((24,14,8),(13,24,16)): c.line(q3((0,z),(s*b*.7,z-9),(s*b,y),12),1.5+c.ink); c.line(q3((0,z),(s*b*.7,z-9),(s*b,y),12),1.5,GO); c.shape(cat([(s*b-5,y+2),(s*b-3,y-1),(s*b+3,y-1),(s*b+5,y+2)],4),GO,c.ink*.8); birne(c,s*b,y+1.6,4.3)
        [c.ell(s*q,z,1.5,2.1,H('9fe6ff'),0,c.ink*.7) for q,z in((8,1.4),(16,1.4),(22,7))]
    c.line([(0,17),(0,26)],2.6); c.line([(0,17),(0,26)],1.5,GO); birne(c,0,26,6.4)
def golem_2(c): c.shape(cat([(-13,3),(-10,-2),(0,-4),(10,-2),(13,3),(9,6),(-9,6)],6),BR,None,BRD); [ei(c,x,8,4.6,f) for x,f in((-5,H('bfeaff')),(4.6,H('ffe0ec')))]; band(c,0,1,13,4.4,H('d09050'),BRD,2.4); [c.line([(x,y),(x+z,y+1.4)],.5,BRD) for x,y,z in((-10,2,5),(-3,0,6),(5,1.4,5))]; c.line([(12,3),(17,6)],.8,BR); c.line([(-12,3),(-17,5)],.8,BR)
def golem_3(c):
    c.line(q3((0,12),(-3,20),(1,27),8),1.6+c.ink*.6); c.line(q3((0,12),(-3,20),(1,27),8),1.4,GR); blatt(c,-1,17,11,2.7); blatt(c,0,16,11,.5)
    for q in range(11): a=q*2*pi/11; c.push(1+7.6*cos(a),29+7.6*sin(a),a); c.shape(cat([(-2.4,0),(1.4,2.4),(5.6,0),(1.4,-2.4)],4),GO,c.ink*.7,GOD,(0,.6)); c.pop()
    c.ell(1,29,6.4,6.4,BR,0,c.ink,BRD); c.eye(-1.4,30,1.9,(.2,0),'auf',1); c.eye(3.2,30,1.9,(.2,0),'auf',1); c.line(q3((-1.6,26.6),(1,25),(3.6,26.6),6),.7)
    c.shape([(-9,-3),(9,-3),(11,8),(-11,8)],H('d8663a'),None,H('9c3e1c'),(-2,0)); band(c,0,7.6,13,4.4,H('e8804a'),H('9c3e1c'),1)
def golem_4(c):
    # ein Baum mit Baumhaus
    c.shape(cat([(-9,-4),(-5,4),(-5,20),(6,20),(6,4),(11,-4),(0,-2)],6),BR,None,BRD,(-1.8,0)); c.line([(0,16),(16,24)],2.8); c.line([(0,16),(16,24)],1.7,BR)
    locken_=lambda p:[c.ell(x,y,r,r*.9,GR,0,None,GRD,(-2,2)) for x,y,r in p]
    locken_(((-17,28,10),(18,33,9),(-10,42,11),(9,45,11))); c.ell(0,34,15,13,GR,0,0); [c.ell(x,y,2.3,2.3,RO,0,c.ink*.7) for x,y in((-20,27),(-9,47),(20,36),(11,49))]
    c.shape([(-9,21),(11,21),(11,34),(-9,34)],H('ffd9a0'),None,H('d09050'),(-1.6,0)); c.shape([(-13,33),(1,43),(15,33)],RO,None,ROD,(-1.6,.8)); c.shape([(-6,21),(0,21),(0,30),(-6,30)],BRD,c.ink*.7); c.ell(6,28,2.6,2.6,H('fff27a'),0,c.ink*.7); c.shape([(-12,18.6),(14,18.6),(14,21.4),(-12,21.4)],BR,c.ink*.8); [c.line([(q,18),(q,3)],.7) for q in(9,13)]; [c.line([(9,z),(13,z)],.7) for z in(6,10,14)]
def kraehen_2(c): c.shape(cat([(-8,0),(-10,6),(0,9),(9,6),(7,0)],6),WS,None,WSD); band(c,0,-.4,7.6,3,NV,NVD,.8); c.shape(cat([(3,0),(12,-1.6),(11,-3),(3,-2)],4),NV,c.ink*.8); stern(c,2,4.6,2.6)
def kraehen_3(c):
    [c.shape(cat([(s*7,3),(s*14,10),(s*20,10),(s*15,5),(s*16,2),(s*8,0)],5),GO,None,GOD,(0,1)) for s in(-1,1)]
    c.shape(cat([(-9,0),(-14,8),(0,14),(14,8),(8,0)],6),RO,None,ROD); band(c,0,-1,9,4,NV,NVD,1); c.shape(cat([(2,0),(14,-2.4),(13,-4.4),(2,-2.6)],4),INK,c.ink*.6); stern(c,1,7,4)
def kraehen_4(c):
    # haengt am eigenen Fesselballon
    [c.line([(x,10),(x*2.6,24)],.7) for x in(-5,5)]; o=cat([(-5,22),(-17,38),(-12,53),(0,58),(12,53),(17,38),(5,22)],8); c.shape(o,RO,None,ROD,(-3,2))
    for a,b in((-.62,-.2),(.2,.62)): c.shape([(17*a*sin(t)+0,22+36*(1-cos(t))/2) for t in np.linspace(.25,pi-.05,16)]+[(17*b*sin(t),22+36*(1-cos(t))/2) for t in np.linspace(pi-.05,.25,16)],CM,c.ink*.5)
    c.shape([(-5.4,20),(5.4,20),(5.4,23),(-5.4,23)],GO,c.ink*.8); stern(c,0,40,7); [c.shape(cat([(s*9,2),(s*15,8),(s*21,8),(s*16,3),(s*9,-1)],5),GO,None,GOD,(0,1)) for s in(-1,1)]; c.shape([(-9,-3),(9,-3),(10,9),(-10,9)],H('d09050'),None,BRD,(-1.6,0)); [c.line([(-9.4,q),(9.4,q)],.5,BRD) for q in(1,5)]; wimpel(c,0,57,9,GO)
def geist_2(c): c.shape(cat([(-9,-4),(-8,5),(-2,13),(8,14),(15,6),(17,-1),(13,0),(10,4),(9,-4)],6),BL,None,BLD,(-1.4,1.6)); [stern(c,x,y,2,GO) for x,y in((-3,5),(5,9))]; band(c,0,-6,10,5,WS,WSD,1.6); bommel(c,15.6,-3,3.6)
def geist_3(c): locken(c,[(-12,-9,1),(12,-9,1),(-13,-1,1),(13,-1,1),(-10,8,1.1),(10,8,1.1),(0,13,1.3),(-4,4,1.2),(5,4,1.2)],5.4); schleife(c,0,-3,4,RO,ROD)
def geist_4(c):
    # Turmfrisur mit Vogelkaefig
    locken(c,[(-14,-13,.9),(14,-13,.9),(-15,-4,1.1),(15,-4,1.1),(-13,6,1.1),(13,6,1.1),(-9,17,1.1),(9,17,1.1),(0,6,1.6),(0,18,1.3),(-5,27,1),(5,27,1)],6)
    c.shape([(-9,31),(-9,42)]+el(0,42,9,9,0,14,pi,0)+[(9,31)],H('d6f6ff'),c.ink); kueken(c,-1,31,.95); [c.line([(q,31),(q,42+sqrt(max(0,81-q*q)))],.6,GOD) for q in(-5,0,5)]; band(c,0,29.6,10,3,GO,GOD,.4); c.ell(0,53,2,2,GO,0,c.ink*.8); schleife(c,0,-1,5,RO,ROD); schleife(c,-10,12,3,TK,TKD); schleife(c,10,14,3,TK,TKD)
def pilz_2(c): schnecke(c,-1,0,1.05)
def pilz_3(c): haus(c,0,-2,8,13); c.shape([(6,17),(9.4,17),(9.4,27),(6,27)],BR,c.ink*.8); pilzhut(c,0,11,16,14,GO,GOD); c.ell(11,30,2.6,2.2,WS,0,c.ink*.7); c.ell(14,34,3.4,2.8,WS,0,c.ink*.7)
def pilz_4(c):
    # ein ganzes Pilzdorf, oben wohnt die Schnecke
    haus(c,-13,-4,6,12,False); pilzhut(c,-14,7,11,9,TK,TKD); haus(c,13,-4,6,16,False); pilzhut(c,14,11,11,9,GR,GRD); haus(c,0,-4,8,24); pilzhut(c,0,18,17,13,GO,GOD); haus(c,0,30,5.4,9,False); pilzhut(c,0,38,11,9); schnecke(c,-1,46,.78)
def feuerteufel_2(c): c.shape(cat([(-9,0),(-9.6,8),(0,13),(9.6,8),(9,0)],6),GR,None,GRD); band(c,0,1.6,9.2,3,CM,None,.6); c.shape(cat([(-15,3),(-11,-1),(0,-2.4),(11,-1),(15,3),(0,.8)],6),GR,None,GRD,(0,1))
def feuerteufel_3(c): zylinder(c,0,0,10,22,RO,ROD,GO)
def feuerteufel_4(c):
    # fuenf Huete auf einmal, der Stapel steht schief
    c.push(0,0); zylinder(c,8,52,4.4,8,TK,TKD,CM,-.24); c.push(4,41,.2,.8,.8); feuerteufel_2(c); c.pop(); zylinder(c,2,28,6.6,11,GO,GOD,BL,-.14); zylinder(c,-1,16,9,11,BL,BLD,CM,.12); zylinder(c,0,0,12,15,RO,ROD,GO,-.04,1.6); flamm(c,10.4,61,1.3); c.pop()
def rollmops_2(c): c.shape(cat([(-9,1),(-13,7),(0,11),(13,7),(9,1)],6),WS,None,WSD); band(c,0,-2,9.6,4,BL,BLD,1.4); [c.shape(cat([(-9,0),(-16-q,-3-2*q),(-17-q,-7-2*q),(-10,-3)],4),BL,c.ink*.7) for q in(0,1.6)]; bommel(c,0,11,2.6,RO,ROD)
def rollmops_3(c): c.shape(cat([(-20,3),(-14,13),(0,20),(14,13),(20,3),(10,-3),(0,-1),(-10,-3)],7),NV,None,NVD,(-2.4,2)); c.line(cat([(-19,4),(-9,-1),(0,2),(9,-1),(19,4),(9,1.6),(0,4.6),(-9,1.6)],5),.9,GO); c.ell(0,10,4.4,4.4,WS,0,c.ink*.8); c.line([(0,12.6),(0,7.4)],.8,NV); c.line(q3((-2.8,9),(0,6),(2.8,9),6),.8,NV); [c.shape(cat([(s*18,3),(s*22,1),(s*21,-4),(s*17,-2)],4),GO,c.ink*.8) for s in(-1,1)]
def rollmops_4(c):
    # Leuchtturm auf dem Felsen
    c.shape([(6,42),(26,50),(26,34)],H('fff27a'),c.ink*.6); c.shape([(-6,42),(-26,50),(-26,34)],H('fff27a'),c.ink*.6)
    c.shape(cat([(-19,-4),(-16,3),(-9,5),(0,8),(10,5),(17,3),(20,-4),(0,-6)],6),H('7ab8a0'),None,H('4a8070'),(-1.6,1.4)); f=lambda y:9.4-.1*y
    c.shape([(-f(2),3),(-f(36),36),(f(36),36),(f(2),3)],WS,None,WSD,(-2,0)); [c.shape([(-f(y),y),(-f(y+7),y+7),(f(y+7),y+7),(f(y),y)],RO,c.ink*.6,ROD,(-2,0)) for y in(6,20)]; c.shape([(-2.4,3),(2.4,3),(2.4,9)]+el(0,9,2.4,2,0,7,0,pi),BR,c.ink*.7)
    c.shape([(-9,35),(9,35),(9,37.6),(-9,37.6)],GO,c.ink*.8); c.shape([(-5.4,38),(5.4,38),(5.4,46),(-5.4,46)],H('fff27a'),c.ink*.8); c.shape(cat([(-8,46),(0,55),(8,46),(0,45)],5),RO,None,ROD); c.ell(0,54.6,1.7,1.7,GO,0,c.ink*.7)
def trommelhase_2(c): c.shape([(-7,-1),(-7.6,9),(7.6,9),(7,-1),(0,-3)],RO,None,ROD,(-2,0)); c.ell(0,9,7.6,2,RO,0,c.ink*.8); band(c,0,-1,7.2,2.6,GO,GOD,1.4); c.line([(3,8),(8.6,3)],.8,GO); c.ell(9,2,1.6,2,GO,0,c.ink*.7)
def trommelhase_3(c): c.shape(cat([(-2,20),(-5,30),(-1,37),(4,36),(5,28),(2,20)],6),WS,None,WSD); c.shape([(-9,-1),(-10.4,20),(10.4,20),(9,-1),(0,-3)],RO,None,ROD,(-2.4,0)); band(c,0,18,10.6,3,GO,GOD,.8); c.shape(cat([(-3,2),(11,-1),(14,-4),(0,-4),(-8,-2)],5),INK,c.ink*.6); band(c,0,-1,9.4,3,GO,GOD,1.4); stern(c,0,11,5.6); c.line(q3((-9.6,15),(0,2),(9.6,15),9),.8,GO)
def trommelhase_4(c):
    # Grammofon, spielt den eigenen Einmarsch
    c.shape([(-13,-3),(13,-3),(13,8),(-13,8)],BR,None,BRD,(-2,1)); c.shape([(-15,7),(15,7),(15,10),(-15,10)],BR,c.ink); c.ell(0,11,11,2.8,H('3b3b50'),0,c.ink*.8); c.ell(0,11,3.4,1,RO,0,0); [c.ell(x,2.6,1.6,1.6,GO,0,c.ink*.6) for x in(-7,0,7)]
    c.line(q3((-6,12),(-15,24),(-4,30),12),2+c.ink); c.line(q3((-6,12),(-15,24),(-4,30),12),2,GO); c.push(-4,30,.62); c.shape(cat([(-2,-2.4),(10,-6),(22,-19),(25,0),(22,19),(10,6),(-2,2.4)],6),GO,None,GOD,(-1,3)); c.ell(22.6,0,6.6,18.6,H('ff9a3c'),0,None,H('d8641e'),(-2,2)); c.ell(21.6,0,2.6,8,H('6b1420'),0,0); c.pop(); c.line([(13,2),(19,2),(19,-3)],.9); c.ell(19,-4,1.8,1.8,WS,0,c.ink*.7)
def krake_2(c): c.push(0,6,.2); c.shape(cat([(11*(1 if i%2 else .5)*cos(i*pi/5+pi/10*3),11*(1 if i%2 else .5)*sin(i*pi/5+pi/10*3)) for i in range(10)],3),H('ff9a2e'),None,H('d8641e')); c.eye(-2,1.4,2.1,(.2,0),'auf',1); c.eye(2.6,1.4,2.1,(.2,0),'auf',1); c.line(q3((-2,-2),(0,-4),(2.4,-2),6),.7); c.pop()
def krake_3(c):
    c.shape(cat([(-15,6),(-18,16),(-12,25),(0,28),(12,25),(18,16),(15,6),(0,4)],7),TK,None,TKD); [c.line([(x*.25,6),(x,25-abs(x)*.12)],.6,TKD) for x in(-12,-6,0,6,12)]; c.ell(0,7,13,4.6,H('6b1420'),0,c.ink); c.ell(0,8,5.4,5.4,WS,0,None,WSD); c.ell(-1.8,9.8,1.4,1.4,WHITE,0,0); c.shape(cat([(-17,4),(-11,-3),(0,-5),(11,-3),(17,4),(0,3)],7),TK,None,TKD); [c.line([(x*.4,-3.6),(x,1.6)],.6,TKD) for x in(-10,-4,4,10)]
def krake_4(c):
    # Springbrunnen mit drei Becken
    W,Wd=H('9fe6ff'),H('5cc0e8')
    def strahl(y0,y1,b,y2): [c.shape(q3((0,y0),(s*b*.8,y1),(s*b,y2),12)+q3((s*(b-3.4),y2),(s*b*.5,y1-4),(0,y0-5),12),W,c.ink*.7,Wd,(0,1)) for s in(-1,1)]
    def becken(y,b,h): c.shape([(-3,y-9),(3,y-9),(2.4,y),(-2.4,y)],CM,None,CMD,(-1,0)); c.shape(cat([(-b,y+h),(-b*.7,y),(0,y-1.6),(b*.7,y),(b,y+h),(0,y+h-1)],7),CM,None,CMD,(-1.6,1)); [c.ell(x*b,y+h+.4,b*.26,1.8,W,0,c.ink*.6) for x in(-.7,-.24,.24,.7)]
    becken(0,21,7); becken(18,13,5.6); becken(33,7,4.6); strahl(25,30,17,8); strahl(40,46,10.4,24); c.shape(cat([(-2.4,37),(-2,46),(-5,51),(0,54),(5,51),(2,46),(2.4,37)],5),W,c.ink*.8,Wd,(-.8,.6)); [c.ell(x,y,1.5,1.9,W,0,c.ink*.6) for x,y in((-9,52),(9,54),(-14,38),(15,40))]
def suppenhuhn_2(c): c.shape(cat([(-8.6,-3),(-9,5),(-4,12),(0,13.6),(4,12),(9,5),(8.6,-3)],6)[:41]+[(8.6,-3),(5.4,1),(3,-3),(0,1),(-3,-3),(-5.4,1)],H('fff6e0'),None,H('d8c4a0')); [c.ell(x,y,1.2,1.2,RO,0,0) for x,y in((-4,6),(2,9),(5,4))]
def suppenhuhn_3(c): schuessel(c,0,-4,15,13); kueken(c,-2,7.4,1.05); band(c,0,6,15.6,3,BL,BLD,1); c.push(11,9,-.35); c.line([(0,0),(0,11)],1.1+c.ink*.6); c.line([(0,0),(0,11)],1.1,GO); c.ell(0,13,2.6,3.4,GO,0,c.ink*.8); c.pop()
def schuessel(c,x,y,b,h): [c.shape(el(x+s*(b+1),y+h*.7,3.6,3.4),BL,c.ink) or c.ell(x+s*(b+1.6),y+h*.7,1.5,1.4,INK,0,0) for s in(-1,1)]; c.shape(cat([(x-b,y+h),(x-b*.9,y+h*.3),(x-b*.4,y),(x+b*.4,y),(x+b*.9,y+h*.3),(x+b,y+h)],6),WS,None,WSD,(-2.4,1.4)); [c.ell(x+b*q,y+h*.42,1.7,1.7,RO,0,0) for q in(-.56,0,.56)]
def suppenhuhn_4(c):
    # Artistennummer: drei Kueken auf der Terrine, das oberste traegt die Krone
    schuessel(c,0,-5,18,14); [c.line(q3((s*14,8),(s*20,4),(s*17,-3),8),1+c.ink*.6) or c.line(q3((s*14,8),(s*20,4),(s*17,-3),8),1,H('ffe04a')) for s in(-1,)]; kueken(c,1,30,1,.1); kueken(c,-2,18.6,1.2,-.1); kueken(c,0,5.4,1.45); band(c,0,6,18.6,3.4,BL,BLD,1); krone(c,0,41,5,7,samt=None)
def strahlen(c):
    # Sonnenkranz wie auf einem alten Filmplakat, dreht sich langsam
    n=14; o=[]
    for i in range(2*n): r=47 if i%4==0 else 41 if i%2==0 else 31; o.append((r*cos(i*pi/n),r*sin(i*pi/n)))
    c.shape(o,WHITE,1.5); [c.shape([(0,0),o[(i-1)%(2*n)],o[i],o[(i+1)%(2*n)]],H('ffd84a'),0) for i in range(0,2*n,4)]
R=(140,140,70,112)
def hut(n,s):
    c=F(*R,1.25,7*s+NAMEN12.index(n)); globals()['%s_%d'%(n,s)](c); b=PK['rand'](PK['klein'](c.out()),(219,255,158),2); q=np.asarray(b)[...,3]>8
    if q[0].any() or q[-1].any() or q[:,0].any() or q[:,-1].any(): print('Rand',n,s)
    return b
def kranz(): c=F(108,108,54,54,1.25); c.zitter=0; c.druck=0; strahlen(c); return PK['klein'](c.out())
def anker(a):
    # Kopfstellen eines Bildes: [x, y, Neigung] in Bildpunkten ab dem Fuss, y nach oben
    n,an,i=a; f,gr,_,e=FIG[n]; m=dict(liste(n))[an]; h=[]
    def z(c,x,u): f(c,x,u,e); h.extend(c.kopf)
    if an in WILD: an=WILD[an]; e=dict(e,wild=1)
    bild(z,gr,an,i,m,e); h=[[round(x*2,1),round(y*2,1),round(r,2)] for x,y,r in h]
    return [h[1],h[0],h[2]] if n=='kraehen' and len(h)>=3 else h   # der oberste Vogel fuehrt
def zeige(ziel,an,stufen=(1,2,3,4)):
    ix={'idle':0,'move':3,'atk':1,'hol':1}.get(an,1); W=300; h_=330; o=Image.new('RGB',(W*6,h_*2*len(stufen)),(196,190,170))
    for j,n in enumerate(NAMEN12):
        for k,s in enumerate(stufen):
            fx,fy=(j%6)*W+140,(j//6*len(stufen)+k+1)*h_-60; b=fertig((n,an,ix)); gr=FIG[n][1]
            if s==4: q=kranz(); q=q.resize((q.width*4//5,q.height//2)); o.paste(q,(fx-q.width//2,fy-q.height//2),q)
            o.paste(b,(fx-gr[2]*2,fy-gr[3]*2),b)
            for m,(x,y,r) in enumerate(anker((n,an,ix))):
                if s-(m>0)<2: continue
                q=hut(n,s-(m>0)); q=q.rotate(r*180/pi,Image.BICUBIC,center=(R[2]*2,R[3]*2)); o.paste(q,(int(fx+x-R[2]*2),int(fy-y-R[3]*2)),q)
    o.save(ziel)
if __name__=='__main__':
    if sys.argv[1]=='probe': zeige(sys.argv[2],(sys.argv[3:] or ['idle'])[0])
    else:
        Z=os.path.join(sys.argv[2],'rang',''); os.makedirs(Z,exist_ok=True); D={'huete':{},'kopf':{}}
        L=[(f'{n}-{s}',hut(n,s),(R[2]*2,R[3]*2)) for n in NAMEN12 for s in(2,3,4)]+[('kranz',kranz(),(108,108))]; W=1024; x=y=h=0; o=Image.new('RGBA',(W,2048))
        for k,b,(ox,oy) in sorted(L,key=lambda v:-(v[1].getbbox()[3]-v[1].getbbox()[1])):
            q=b.getbbox(); b=b.crop(q); 
            if x+b.width+4>W: x=0; y+=h; h=0
            o.paste(b,(x+2,y+2)); D['huete'][k]=[x+2,y+2,b.width,b.height,ox-q[0],oy-q[1]]; x+=b.width+4; h=max(h,b.height+4)
        H_=y+h; H_+=-H_%4; o.crop((0,0,W,H_)).save(Z+'huete.png',optimize=True)
        with Pool(4) as p:
            for n in NAMEN12: D['kopf'][n]={name:p.map(anker,[(n,an,i) for i in range(m)]) for an,m in liste(n) for a2,name,*_ in NAMEN if a2==an}
        json.dump(D,open(Z+'rang.json','w'),separators=(',',':')); print('huete.png',W,H_,os.path.getsize(Z+'huete.png')//1024,'KB, rang.json',os.path.getsize(Z+'rang.json')//1024,'KB')

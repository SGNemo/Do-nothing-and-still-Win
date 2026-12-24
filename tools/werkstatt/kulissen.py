# Alle gemalten Kulissen. Aufruf: python3 kulissen.py <Repo> [friedhof|western|krimi ...]
# Schreibt stil/kulissen/<welt>.png (ein Bild mit allen Dingen) und scripts/kulissen_teile.gd (wo was liegt).
import sys, os, json
from multiprocessing import Pool
from cel import *
# ------------------------------------------------ Friedhof
STEIN,STEIN_S,MOOS,MOOS_S,HOLZ,HOLZ_S='9aa0a8','565a78','7f9468','4a6058','8a7468','4a3e54'
BODEN='2c3a4a'
def gesicht(b,x,y,g,mund=1):
    # muedes Gesicht in Rinde oder Stein, nur angedeutet
    for s,r in((-1,1.0),(1,.85)):
        ex,ey=x+s*g*.85,y; b.fl([(ex+g*.52*r*cos(q),ey+g*.74*r*sin(q)) for q in np.linspace(1.15,2*pi+.35,26)]+[(ex,ey)],'2a2438','2a2438',linie=0,rund=0); b.st([(x+s*g*1.5,y+g*1.25),(x+s*g*.45,y+g*1.02)],1.7,deck=.9)
    b.fl(cat([(x-g*.8,y-g*1.15),(x,y-g*(1.15+.25*mund)),(x+g*.85,y-g*1.05),(x+g*.35,y-g*(1.7+.5*mund)),(x-g*.35,y-g*(1.65+.5*mund))],6),'2a2438','2a2438',linie=0,rund=0)
def moos(b,x,y,a,h): b.laub(x,y,a,h,MOOS,MOOS_S,5,3.6,linie=.6)
def baum(b,v):
    b.fleck(0,0,54,13,BODEN,.45)
    F,S='7d7078','3e3650'
    w=[[(-3,96),(-18,122),(-44,138),(-52,158)],[(2,100),(22,124),(48,130),(64,150)],[(0,98),(4,130),(-8,160)],[(-30,130),(-34,150),(-26,166)],[(38,128),(40,146),(32,160)],[(-6,76),(-32,86),(-50,82)],[(5,80),(34,92),(56,86)]]
    if v: w=[[(0,92),(26,112),(40,140),(66,150)],[(-2,94),(-22,112),(-28,140),(-54,152)],[(0,98),(8,128),(0,156)],[(34,124),(56,120),(70,106)],[(-26,126),(-48,122),(-62,108)],[(6,72),(30,80),(46,72)]]
    for i,p in enumerate(w): b.ast(p,9 if i<3 else 6,1.6,F,S,wack=1.0)
    b.fl(cat([(-26,-4),(-15,6),(-12,34),(-15,62),(-9,92),(-2,104),(8,98),(13,78),(11,50),(13,28),(17,8),(30,-3),(12,1),(2,-5),(-10,1)],8),F,S,warm='9a8272',wack=1.1)
    for x in(-6,1,7): b.st(cat([(x,10),(x-2,34),(x+1.5,58),(x-1,82)],6,False),1.3,deck=.45,innen=True)
    gesicht(b,-1,58,8,1.2 if v else .6); moos(b,-15,4,12,5); moos(b,16,3,10,4)
    if v: # haengende Flechten
        for x,y,l in((-50,148,26),(-40,120,22),(-20,112,20),(44,138,26),(62,144,24),(52,118,20),(26,78,14)): b.ast([(x,y),(x+2,y-l*.5),(x-1,y-l)],6,2.4,'8fa07c','6a8070',linie=.5)
    b.gras(0,34,16,13,('5c7864','7e9a74'))
def weide(b):
    # dichter runder Baum mit Laub
    b.fleck(0,0,58,14,BODEN,.45); b.fl(cat([(-22,-4),(-12,8),(-10,40),(-16,66),(12,66),(9,38),(13,8),(24,-3),(4,1)],8),'75666c','3a3248',warm='947a68')
    for x in(-4,4): b.st([(x,8),(x-1,30),(x+1,50)],1.3,deck=.45,innen=True)
    gesicht(b,0,38,7,.3)
    for x,y,a,h,f,s in((-2,118,38,26,'5f8078','2f4a5c'),(-36,88,26,20,'668a78','34505e'),(36,90,26,20,'5c7e78','2e4858'),(0,88,40,22,'7a9a7c','3f6064')): b.laub(x,y,a,h,f,s,18,9,linie=.6)
    b.gras(0,34,14,12,('5c7864','7e9a74'))
def tanne(b):
    b.fleck(0,0,40,11,BODEN,.45); b.fl(box(-5,-3,5,24),'75666c','3a3248')
    for i,(y,r) in enumerate(((16,36),(42,30),(68,23),(92,15))):
        z=[(-r,y)]+[(-r+2*r*k/7,y-(5 if k%2 else -2)) for k in range(1,7)]+[(r,y),(r*.42,y+22),(0,y+44),(-r*.42,y+22)]
        b.fl(cat(z,5),['4f7270','567a72','5e8474','6e947c'][i],'2a4454',wack=1.4,linie=.7)
    b.gras(0,20,8,9,('5c7864','7e9a74'))
def grabstein(b,v):
    b.fleck(2,0,26,8,BODEN,.5); D=8
    if v==0: p=cat([(-15,-2),(-15,16),(-15,31),(-8,41),(0,44),(8,41),(15,31),(15,16),(15,-2)],6); 
    elif v==1: p=[(-6,-2),(-6,26),(-18,26),(-18,37),(-6,37),(-6,52),(5,52),(5,37),(17,37),(17,26),(5,26),(5,-2)]
    elif v==2: p=[(-13,-2),(-14,34),(-3,44),(3,36),(6,40),(13,31),(13,-2)]
    else: p=[(-7,-2),(-6,48),(0,60),(6,48),(7,-2)]
    n=[.05,-.09,.13,-.04][v]; k=lambda q,dx=0:[(x*cos(n)-y*sin(n)+dx,x*sin(n)+y*cos(n)) for x,y in q]
    b.fl(k(p,4),'6a6c84','3c3c58',wack=.7); b.fl(k(p),'aeb2b4',STEIN_S,warm='b4aa9c',wack=.7)
    if v==0: gesicht(b,-1,26,5.5,.2); [b.st(k([(-7,y),(6,y+.5)]),1.1,deck=.4) for y in(11,7)]
    if v==1: b.st(k([(-2,8),(1,20),(-2,30)]),1.1,deck=.5)
    if v==2: [b.st(k([(-8,y),(7,y)]),1.3,deck=.45) for y in(27,22,17)]; b.st(k([(-3,43),(-1,33),(-5,26)]),1.4,deck=.7)
    if v==3: b.fl(box(-12,-3,12,6),'9fa3a8',STEIN_S,wack=.6); b.st([(-3,30),(3,30)],1.2,deck=.5)
    moos(b,-11,2,7,4); b.gras(2,20,11,10,('5c7864','7e9a74'))
def gruft(b):
    b.fleck(4,2,84,18,BODEN,.5)
    b.fl(box(-60,-3,62,7),'8f939e','4c4e6c'); b.fl(box(-54,6,56,14),'9da1a8','54567a')
    b.fl(box(-46,12,48,70),'a4a8aa','565a7a',warm='b0a494'); b.fl(box(-20,12,22,58),'4a4860','23203a',wack=.6)
    b.fl(cat([(-20,50),(-14,62),(1,68),(16,62),(22,50)],6),'4a4860','23203a',linie=.6); [b.st([(x,14),(x,56)],1.6,'8a8898',.6) for x in(-12,-4,5,13)]; b.st([(-19,36),(21,36)],1.6,'8a8898',.6)
    for x in(-38,36): b.fl(box(x-6,12,x+7,68),'b6b9b8','666a88'); b.fl(box(x-9,64,x+10,71),'b6b9b8','666a88'); b.st([(x-1,18),(x-1,60)],1.2,deck=.35)
    b.fl([(-60,70),(-60,77),(1,104),(62,77),(62,70)],'999dA8'.lower(),'4c4e70',warm='a89c90'); b.fl([(-40,77),(1,95),(42,77)],'7c8094','464868',linie=.6); gesicht(b,1,86,5,.1)
    b.fl([(-3,100),(-3,122),(4,122),(4,100)],'aeb2b4',STEIN_S); b.fl(box(-10,110,11,116),'aeb2b4',STEIN_S)
    b.st(cat([(30,68),(26,54),(31,44),(27,34)],6,False),1.5,deck=.6); moos(b,-50,76,12,5); moos(b,-52,8,12,5); moos(b,50,6,14,5)
    for x,l in((-52,30),(-46,42),(-57,20)): b.ast([(x,76),(x+2,76-l*.5),(x-1,76-l)],5.5,2.2,'7f9c74','4a6a60',linie=.5)
    b.gras(-30,34,10,11,('5c7864','7e9a74')); b.gras(44,22,9,11,('5c7864','7e9a74'))
def zaun(b,v):
    b.fleck(0,0,66,8,BODEN,.4); q=[-56,-42,-28,-14,0,14,28,42,56]; F,S='5c6078','2c2c46'
    for y in(10,29): b.ast([(-60,y),(-20,y-(2 if v else 0)),(20,y+1),(60,y-(5 if v else 0))],3.4,3.4,F,S,linie=.5)
    for i,x in enumerate(q):
        if v and i in(3,6): continue
        k=[0,1.5,-1,0,2,-2,0,1,0][i]+(5 if v and i>6 else 0); h=36+2*(i%2)
        b.ast([(x,-2),(x+k*.5,h*.5),(x+k,h)],3.6,3.0,F,S,linie=.6); b.fl([(x+k-3.6,h-1),(x+k,h+9),(x+k+3.6,h-1)],F,S,linie=.6,wack=.4)
    if v: b.st(cat([(-60,8),(-40,20),(-20,12),(0,28),(22,18)],6,False),2.4,'5f8068',.8); [b.fl(el(x,y,4,2.4,.6),'7f9c74','4a6a60',linie=.3) for x,y in((-48,17),(-34,18),(-20,10),(-6,24),(10,26))]
    b.gras(0,58,20,10,('5c7864','7e9a74'))
def tor(b):
    b.fleck(0,0,80,13,BODEN,.45)
    for s in(-1,1): b.fl(box(s*50-12,-3,s*50+12,72),'a0a4aa','54587a',warm='b0a494'); [b.st([(s*50-11,y),(s*50+11,y+1)],1.2,deck=.4) for y in(15,31,48)]; b.fl(box(s*50-16,70,s*50+16,79),'aeb2b4','5c6080'); b.fl(el(s*50,88,10,10),'aeb2b4','5c6080')
    F,S='5c6078','2c2c46'; b.ast([(-38,66),(-20,88),(0,96),(20,88),(38,66)],4.4,4.4,F,S); b.ast([(-38,56),(-20,76),(0,84),(20,76),(38,56)],3,3,F,S)
    for i,x in enumerate((-22,-10,0,10,22)): b.ast([(x,72+(8 if abs(x)<15 else 0)),(x,84+(8 if abs(x)<15 else 0))],2.4,2.4,F,S,linie=.4)
    for x in(-34,-27): b.ast([(x,2),(x-1,52)],3,3,F,S,linie=.5)     # ein Fluegel haengt offen
    b.ast([(-37,44),(-24,40)],3,3,F,S,linie=.5); b.ast([(-37,12),(-24,8)],3,3,F,S,linie=.5)
    moos(b,-58,4,12,5); moos(b,54,78,11,4); b.gras(-50,22,10,11,('5c7864','7e9a74')); b.gras(50,22,10,11,('5c7864','7e9a74'))
def engel(b):
    b.fleck(2,0,34,10,BODEN,.5); b.fl(box(-22,-3,24,9),'9195a0','4c4e6c'); b.fl(box(-16,8,18,24),'a4a8aa','565a7a')
    for s in(-1,1): b.fl(cat([(s*6,62),(s*20,86),(s*34,88),(s*32,66),(s*24,46),(s*12,38)],8),'a8acb0','5c6082'); [b.st(cat([(s*(12+i*5),58-i*2),(s*(17+i*5),70),(s*(21+i*4),80)],5,False),1.1,deck=.4) for i in range(3)]
    b.fl(cat([(-15,23),(-10,44),(-9,60),(0,66),(10,60),(12,44),(17,23)],8),'b6b9b8','62668a'); [b.st(cat([(x,26),(x*.7,42),(x*.4,54)],5,False),1.2,deck=.4) for x in(-7,1,8)]
    b.fl(el(1,75,10,11),'bcbfbd','666a8c'); gesicht(b,1,76,4.4,.0); b.fl(cat([(-8,50),(0,57),(9,50),(1,46)],6),'bcbfbd','666a8c',linie=.7)
    moos(b,-16,24,7,4); moos(b,20,3,9,4); b.gras(2,26,10,10,('5c7864','7e9a74'))
def busch(b,v):
    b.fleck(0,0,34,9,BODEN,.45)
    for x,y,a,h,f,s in(((-13,9,15,9,'5d7f74','2f4a58'),(13,8,16,8,'567870','2c4656'),(0,15,17,11,'7a9a7c','41626a')) if v==0 else ((0,8,22,7,'7e7a86','443e5a'),(-6,14,12,8,'948c90','544c66'))): b.laub(x,y,a,h,f,s,9,6.5,linie=.7)
    if v==0: [b.fl(el(x,y,2.2,2.2),'b07a80','6a4660',linie=.4,wack=.2) for x,y in((-12,9),(2,17),(12,8),(-3,7),(8,18))]
    b.gras(0,28,9,9,('5c7864','7e9a74'))
def stein(b,v):
    b.fleck(2,0,34,9,BODEN,.45)
    if v==0: b.fl(cat([(-24,-2),(-22,10),(-10,20),(6,19),(18,11),(23,-2),(0,-4)],7),'969ca6','4e5274',warm='a89e94'); b.fl(cat([(12,-3),(14,6),(24,8),(31,-2)],6),'888e9a','464a6a')
    else: [b.fl(cat([(x-r,-2),(x-r*.7,r*.9),(x+r*.3,r*1.05),(x+r,-1),(x,-3)],6),f,'4a4e70') for x,r,f in((-14,8,'8e94a0'),(1,11,'9aa0a8'),(17,7,'868c9a'))]
    b.st(cat([(-6,16),(-4,9),(-8,3)],5,False),1.2,deck=.45); moos(b,-15,4,8,4); b.gras(0,28,8,8,('5c7864','7e9a74'))
def knochen(b):
    b.fleck(0,2,30,7,BODEN,.4); F,S='c8c4b4','74708c'
    b.ast([(-18,3),(0,7),(18,12)],5,5,F,S); [b.fl(el(x,y,4.2,3.8),F,S) for x,y in((-20,6),(-19,0),(19,15),(21,9))]
    b.fl(cat([(4,0),(3,9),(9,15),(18,14),(21,7),(17,1),(11,-2)],7),F,S); [b.fl(el(x,8,2.1,2.7),'2a2438','1c1828',linie=0,wack=.2) for x in(9,15.5)]
    b.gras(-8,14,6,7,('5c7864','7e9a74'))
def grasb(b,v):
    b.fleck(0,0,20,5,BODEN,.3); b.gras(0,13,17,16 if v==0 else 11,('48665e','5c7864','7e9a74','93aa80'))
    if v: [ (b.st(cat([(x,0),(x+1,8),(x+k,14)],5,False),1.2,'5c7864',.9), b.fl(el(x+k,15,3,2.4),'b8a4b8','7a6890',linie=.4,wack=.3)) for x,k in((-9,-2),(1,1),(9,3))]
def laterne(b):
    b.fleck(0,0,18,6,BODEN,.5); F,S='5c6078','2c2c46'
    b.ast([(-2,-2),(0,34),(-1,58),(8,68),(17,64)],4,3,F,S); b.fl([(10,40),(9,56),(25,56),(24,40)],'c8b27a','8a6a5c',linie=.8); b.fl([(7,55),(17,65),(27,55)],F,S); b.fl(box(8,37,26,41),F,S); b.gras(0,14,7,9,('5c7864','7e9a74'))
# Kleinkram, der durchs Bild weht
def blatt(b,v): b.fl(cat([(-7,0),(-2,4),(5,3),(8,0),(3,-3),(-3,-3)],6),['b98a5a','8a6a80','9aa06a'][v],['7a4e44','4e3c5a','5c6a50'][v],linie=.5,wack=.3); b.st([(-9,-1),(5,1)],1,deck=.5)
# ------------------------------------------------ Western
SAND,SAND_S,ROT_,ROT_S,GRUEN,GRUEN_S='d9b07c','8a5a58','c07850','6e3c48','7e9468','3f5458'
WB='6a4440'; HALM=('a07a4c','c49a5e','8a7a50','d2b070')
def saguaro(b):
    b.fleck(6,0,34,9,WB,.45)
    for p in([(-6,44),(-24,44),(-28,56),(-28,84)],[(6,34),(24,34),(29,46),(28,70)]): b.ast(p,12,11,GRUEN,GRUEN_S); b.fl(el(p[-1][0],p[-1][1],5.6,5),GRUEN,GRUEN_S,linie=.5)
    b.fl(cat([(-9,-3),(-10,40),(-10,96),(-6,112),(0,116),(7,111),(10,94),(10,40),(9,-3)],8),'8aa070',GRUEN_S,warm='b0a868')
    for x in(-5,0,5): b.st(cat([(x,4),(x*1.1,50),(x*.9,104)],8,False),1.3,'3f5458',.55)
    for i in range(16): x,y=b.r.uniform(-8,8),b.r.uniform(8,106); b.st([(x-2,y),(x+2,y+1.5)],1,'e6e0b8',.7,.1)
    b.fl(el(-1,117,5,3.4),'d8788a','8a4260',linie=.5); b.fl(el(-28,87,3.6,2.6),'d8788a','8a4260',linie=.5); b.gras(0,18,8,9,HALM)
def kugelkaktus(b):
    b.fleck(3,0,30,8,WB,.45)
    for x,y,r in((-13,10,13),(12,8,11),(2,15,13)):
        b.fl(el(x,y,r,r*.95),'88a070',GRUEN_S); [b.st(cat([(x+k*r*.8,y-r*.7),(x+k*r*1.0,y),(x+k*r*.6,y+r*.8)],5,False),1.1,'3f5458',.5) for k in(-.6,0,.6)]
        b.fl(el(x,y+r*.95,3.6,2.6),'e09a5a','96504a',linie=.5)
    b.gras(0,24,8,8,HALM)
def agave(b):
    b.fleck(0,0,28,8,WB,.4)
    for k in(-1.25,-.95,1.2,.9,-.6,.6,-.28,.3,0): b.fl(cat([(-3+k*2,0),(k*18-3,13),(k*26,24-abs(k)*9),(k*18+3,11),(3+k*2,0)],5),'8fa888','44605e',linie=.6,wack=.5)
    b.gras(0,18,5,7,HALM)
def felsen(b,v):
    b.fleck(5,0,54 if v==0 else 40,13,WB,.5)
    L=[((-24,0),[(-48,-3),(-46,16),(-30,28),(-12,24),(-4,8),(-6,-4)]),((20,0),[(0,-4),(-2,18),(14,34),(34,30),(48,12),(46,-3)]),((0,0),[(-26,22),(-20,44),(2,52),(22,46),(26,28),(4,18)]),((0,0),[(-12,48),(-9,66),(5,71),(17,62),(16,48),(2,44)])] if v==0 else [((0,0),[(-34,-3),(-32,14),(-14,26),(8,24),(16,8),(14,-4)]),((0,0),[(6,-4),(10,12),(24,16),(35,8),(36,-3)])]
    for i,(q,p) in enumerate(L):
        b.fl(cat(p,7),['c4895e','b87a56','cc9468','d6a274'][i],ROT_S,warm='dcb484')
        ym=sum(y for x,y in p)/len(p); xm=sum(x for x,y in p)/len(p); [b.st(cat([(xm-13,ym+k),(xm,ym+k-1.5),(xm+12,ym+k+1)],5,False),1.3,'7a4448',.5,innen=True) for k in(-4,5)]
    b.gras(-20,24,8,9,HALM); b.gras(26,20,6,8,HALM)
def schichten(b,y0,y1,x0,x1,n=7):
    for i in range(n):
        y=y0+(y1-y0)*(i+.5)/n+b.r.uniform(-2,2); b.st(cat([(x0,y),(x0+(x1-x0)*.3,y+b.r.uniform(-3,3)),(x0+(x1-x0)*.65,y+b.r.uniform(-3,3)),(x1,y)],8,False),b.r.uniform(1.5,5),['8a4a4c','dca878','a4604c'][i%3],.42,.4,innen=True)
def bogen(b):
    b.fleck(6,0,86,17,WB,.5)
    p=[(-74,-4),(-70,34),(-62,66),(-40,88),(-6,96),(30,90),(56,70),(64,38),(72,-3),(40,-4),(38,28),(28,50),(4,62),(-20,56),(-34,34),(-36,-4)]
    b.fl(cat(p,8),'c88a60',ROT_S,warm='dcae80',wack=1.3); schichten(b,6,92,-74,72,11); b.fl(cat([(46,-5),(48,10),(64,14),(78,-4)],6),'b87a56',ROT_S); b.gras(-52,24,9,10,HALM); b.gras(56,22,8,9,HALM)
def schaedel(b):
    b.fleck(0,0,34,8,WB,.45); F,S='e2d6bc','8a7078'
    for s in(-1,1): b.ast([(s*9,20),(s*22,22),(s*31,32),(s*30,42)],7,1.6,F,S)
    b.fl(cat([(-12,24),(-9,10),(-6,-2),(0,-4),(6,-2),(9,10),(12,24),(0,29)],7),F,S,warm='c8a888'); [b.fl(el(s*6,15,3,3.6),'3a2834','281c2c',linie=0,wack=.3) for s in(-1,1)]; [b.fl(el(s*2,2,1.3,2),'3a2834','281c2c',linie=0,wack=.2) for s in(-1,1)]; b.gras(10,16,6,8,HALM)
def planwagen(b):
    b.fleck(4,0,72,14,WB,.5); F,S='9a6a48','563444'
    b.fl(cat([(-50,30),(-52,58),(-40,78),(-14,84),(4,80)],6)+[(8,58),(2,48),(12,40),(8,30)],'e0d2b4','8c7480',warm='c8a88c'); 
    for p in([(-34,30),(-36,56),(-28,80)],[(-12,30),(-13,58),(-8,83)],[(24,30),(28,58),(18,76),(8,80)],[(46,30),(50,54),(38,74)]): b.st(cat(p,6,False),2.6,'5a3a40',.8,.2)
    b.fl([(-56,14),(-58,32),(52,36),(54,18)],F,S,warm='b8885c'); b.st([(-56,23),(52,27)],1.4,deck=.5); rad(b,-34,13,16); rad(b,34,11,16,.25); b.ast([(54,22),(72,8),(80,0)],4,3,F,S); b.gras(0,62,16,9,HALM)
def rad(b,x,y,r,n=0):
    for k in range(5): a=k*pi/5+n; b.st([(x-r*.9*cos(a),y-r*.9*sin(a)),(x+r*.9*cos(a),y+r*.9*sin(a))],2.6,'7a5040',1,.1)
    im=[el(x,y,r,r),el(x,y,r-4.2,r-4.2)]; m=np.clip(b.maske(im[0],.4)-b.maske(im[1],.4),0,1); b.fl(None,'9a6a48','563444',m=m,linie=.7); b.fl(el(x,y,3.6,3.6),'9a6a48','563444',linie=.7)
def radb(b): b.fleck(2,0,26,7,WB,.45); rad(b,0,17,20,.2); b.gras(0,20,8,9,HALM)
def windrad(b):
    b.fleck(4,0,40,11,WB,.5); F,S='8a6a58','4c3848'
    for a,c in(((-24,-3),(-5,104)),((26,-3),(6,104)),((-9,3),(-2,104)),((11,3),(3,104))): b.ast([a,c],4,3,F,S,linie=.6)
    for y,w in((18,20),(46,15),(74,10)): b.ast([(-w,y),(w,y+1)],3,3,F,S,linie=.5); b.st([(-w,y),(w*.75,y+26)],1.8,'5a4048',.8)
    b.fl([(8,116),(34,126),(36,106),(9,112)],'b8705a','6e3c48')
    b.fl(el(-1,114,5,5),F,S); b.gras(0,30,10,9,HALM)
def windrad_rad(b): # dreht sich, siehe Umgebung._raeder
    for k in range(9): a=k*2*pi/9+.2; b.fl([(5*cos(a-.3),5*sin(a-.3)),(25*cos(a-.17),25*sin(a-.17)),(25*cos(a+.2),25*sin(a+.2)),(5*cos(a+.3),5*sin(a+.3))],'c8c0b0','6c6474',linie=.6,wack=.4)
    b.fl(el(0,0,5,5),'8a6a58','4c3848')
def wasserturm(b):
    b.fleck(6,0,48,13,WB,.5); F,S='8a6450','4a3444'
    for x0,x1 in((-32,-24),(34,26),(-12,-9),(14,11)): b.ast([(x0,-3),(x1,60)],6,5,F,S)
    for q in(((-30,10),(26,50)),((32,10),(-24,50))): b.ast(q,3,3,F,S,linie=.5)
    b.fl(box(-36,56,38,63),F,S); b.fl(cat([(-32,62),(-34,90),(-32,114),(0,117),(33,114),(35,90),(33,62),(0,60)],6),'a87c5a','5a3a48',warm='c49a6c')
    for x in range(-24,30,8): b.st([(x,64),(x*1.03,113)],1.2,'5a3a48',.55)
    for y in(74,102): b.st(cat([(-34,y),(0,y-3),(35,y)],6,False),3,'5c5064',.8)
    b.fl([(-39,113),(0,142),(40,113),(0,109)],'9c5c50','5a3044'); b.gras(0,38,12,10,HALM)
def mast(b):
    b.fleck(3,0,18,6,WB,.5); F,S='8a6450','4a3444'; b.ast([(0,-3),(1,60),(0,128)],6.5,5,F,S)
    for y,w in((116,26),(100,20)): b.ast([(-w,y),(w,y+1)],5,5,F,S); [b.fl(el(x,y+6,2.6,3.6),'a8c0bc','5c7484',linie=.5,wack=.3) for x in(-w+3,-w*.45,w*.45,w-3)]
    b.gras(0,14,7,9,HALM)
def schild(b):
    b.fleck(2,0,24,7,WB,.45); F,S='a87c5a','5a3a48'; b.ast([(-3,-3),(-1,46)],5.5,5,'8a6450','4a3444'); b.fl([(-28,28),(-27,42),(20,46),(31,38),(21,30)],F,S,warm='c49a6c'); b.fl([(22,14),(22,26),(-18,24),(-26,17),(-18,11)],F,S); [b.st([(-20,y),(16,y+2)],1.1,deck=.4) for y in(33,38)]; b.gras(0,16,7,9,HALM)
def tafelberg(b,v):
    P=[[(-150,-6),(-128,30),(-112,40),(-104,92),(-90,100),(-20,103),(26,98),(34,72),(60,70),(70,98),(98,96),(106,42),(126,28),(152,-6)],[(-96,-6),(-74,26),(-62,32),(-56,104),(-44,114),(4,116),(40,110),(50,100),(56,34),(72,24),(96,-6)],[(-150,-6),(-120,24),(-96,28),(-88,58),(-30,62),(-22,84),(48,86),(56,56),(90,54),(98,26),(126,20),(150,-6)]][v]
    b.fl(P,'c98e6e','7c4c60',warm='dcae8c',wack=1.5,licht=(-.8,.4)); schichten(b,4,100,-150,150,12)
    for i in range(16): x=b.r.uniform(-105,105); y=b.r.uniform(34,88); b.st([(x,y),(x+b.r.uniform(-2,2),y-b.r.uniform(14,34))],b.r.uniform(1.5,4),'7c4660',.4,.4,innen=True)
def duerr(b):
    b.fleck(0,0,26,7,WB,.4)
    for i in range(20): k=b.r.uniform(-1,1); h=b.r.uniform(12,26); b.st(cat([(k*4,0),(k*14,h*.6),(k*24+b.r.uniform(-4,4),h*(1.05-abs(k)*.4))],5,False),1.7,['7a5a48','a07a5a','8e6a4a'][i%3],.9,.2)
def halme(b): b.fleck(0,0,18,5,WB,.28); b.gras(0,13,16,15,HALM)
def roller(b):
    b.fl(el(0,0,18,17.5),'b08a5c','7a5444',linie=.7)
    for i in range(11): a=b.r.uniform(0,6.3); r=b.r.uniform(4,15); d=b.r.uniform(1.6,3.4); b.st(cat([(r*cos(a+d*k/4)+b.r.uniform(-1.5,1.5),r*sin(a+d*k/4)+b.r.uniform(-1.5,1.5)) for k in range(5)],5,False),1.7,['6e4c40','d2aa74'][i%3==0],.9,innen=True)
# ------------------------------------------------ Krimi (Tagfarben, dunkel macht der Shader)
KB='1e2038'
def haus(b,v):
    F,S=[('9c7a78','54405e'),('7e88a0','40466a'),('a08c74','584a5e')][v]; W,HH=[(138,330),(122,372),(138,310)][v]; an={0:(1,4,6),1:(0,5,7,10),2:(2,3,8)}[v]
    b.fl(box(-W,-2,W,HH),F,S,warm=['b08c80','8c90a8','b8a284'][v],wack=.9)
    for i in range(170): x=b.r.uniform(-W+8,W-18); y=round(b.r.uniform(92,HH-24)/7)*7; b.fl(box(x,y,x+b.r.uniform(9,14),y+5),H(F)*b.r.uniform(.72,1.12),linie=.35,deck=.55,wack=.4,innen=True)
    b.fl(box(-W-6,HH-10,W+6,HH+4),'b0aab0','5c5674'); b.fl(box(-W-2,HH-20,W+2,HH-10),'9a94a0','504a68',linie=.6)
    k=0; Y=[y for y in range(108,HH-60,72)]
    for y in Y:
        for x in((-88,0,88) if W>130 else (-66,66) if v==1 else (0,)):
            hell=k in an; k+=1
            b.fl(box(x-22,y-6,x+22,y+52),'b4aeb2','5c5674'); b.fl(box(x-16,y,x+16,y+46),'f6cc62' if hell else '4c5470','e8a63e' if hell else '2c3050',linie=.7,wack=.5)
            b.st([(x,y),(x,y+46)],3,'5a546c',1,.05); b.st([(x-16,y+24),(x+16,y+24)],3,'5a546c',1,.05); b.fl(box(x-26,y-10,x+26,y-4),'c0bab8','646080',linie=.8)
            if hell and k%2: b.fl(cat([(x-15,y+45),(x-15,y+14),(x-9,y+30),(x-5,y+45)],5),'b85a58','6e3450',linie=.5,wack=.4)
            elif not hell: b.st([(x-11,y+30),(x-3,y+40)],2,'8a94ac',.5)
    if v==1: # Feuerleiter
        for y in Y: b.fl(box(-34,y-12,34,y-7),'4a4660','28263e'); [b.st([(x,y-8),(x,y+12)],2,'3a3652',.95,.05) for x in range(-32,36,8)]; b.st([(-34,y+12),(34,y+12)],2.6,'3a3652',.95,.05)
        for a,c in zip(Y,Y[1:]): [b.st([(-22+d,a-6),(14+d,c-12)],2.4,'3a3652',.95,.05) for d in(0,10)]
    # Erdgeschoss: Tuer, Laden mit Markise
    b.fl(box(-W,78,W,88),'a09aa4','544e6c'); tx=[-88,0,86][v]; b.fl(box(tx-26,-2,tx+26,72),'b4aeb2','5c5674'); b.fl(box(tx-19,2,tx+19,66),['8a4a48','4a6a60','56608a'][v],'2e2440'); b.fl(box(tx-13,38,tx+13,60),'4c5470','2c3050',linie=.6); b.fl(el(tx+13,30,2.6,2.6),'d8b060','8a6a40',linie=.4,wack=.2); b.fl(box(tx-32,-4,tx+32,5),'b0aab0','5c5674')
    for sx,sw in([(34,78)],[(-76,34),(76,34)],[(-44,74)])[v]:
        b.fl(box(sx-sw,10,sx+sw,58),'b4aeb2','5c5674'); b.fl(box(sx-sw+6,16,sx+sw-6,56),'4c5470','2c3050'); b.st([(sx-sw*.5,22),(sx-sw*.2,50)],5,'8a94ac',.35)
        n=max(4,int(sw/9)); D=2*(sw+5)/n
        for i in range(n): x=sx-sw-5+i*D; b.fl(cat([(x,76),(x-1,52),(x+D/2,46),(x+D+1,52),(x+D,76)],5),['c46058','5a8a80','c49a50'][v] if i%2 else 'e0d6c4',['703a50','34505e','7a5648'][v] if i%2 else '8a8094',linie=.7,wack=.3)
def tonne(b):
    b.fleck(2,0,24,7,KB,.5); b.fl(cat([(-14,-3),(-16,34),(16,34),(14,-3),(0,-5)],5),'9aa4b0','4c526e'); [b.st([(x,2),(x*1.1,32)],1.4,deck=.5) for x in(-9,-3,3,9)]; b.fl(cat([(-19,34),(-12,42),(0,45),(13,42),(19,34),(0,31)],6),'aab4bc','565c78'); b.fl(el(0,47,5,2.6),'9aa4b0','4c526e'); b.fl(cat([(14,40),(20,44),(26,38),(20,34)],5),'d8ccb0','8a7a80',linie=.6)
def hydrant(b):
    b.fleck(2,0,18,6,KB,.5); F,S='c05a50','6a2e48'; b.fl(box(-10,-3,11,4),F,S); b.fl(cat([(-7,3),(-7,26),(-5,34),(0,37),(6,34),(8,26),(8,3)],6),F,S); b.fl(box(-9,24,10,29),F,S); [b.fl(el(s*10,17,4,4.6),F,S) for s in(-1,1)]; b.fl(el(0,38,3,3),F,S)
def kiste(b):
    b.fleck(3,0,30,8,KB,.5); F,S='a8825e','5a4050'
    for x,y,w,h in((-3,-3,20,26),(2,23,14,19)): b.fl(box(x-w,y,x+w,y+h),F,S,warm='bc9a6c'); [b.st([(x-w,y+h*k),(x+w,y+h*k)],1.4,deck=.55) for k in(.33,.66)]; b.st([(x-w+3,y+2),(x+w-3,y+h-2)],3.4,'7a5a4c',.6)
def briefkasten(b):
    b.fleck(2,0,18,6,KB,.5); b.fl(box(-3,-3,4,16),'5a5668','302c48'); b.fl(cat([(-13,14),(-13,38),(-7,47),(7,47),(13,38),(13,14),(0,12)],6),'5a7ca8','2e3e68'); b.fl(box(-8,34,9,37),'2a2438','1c1828',linie=0); b.fl(box(-6,20,7,29),'e4dac0','8a8094',linie=.5)
def bank(b):
    b.fleck(2,0,42,8,KB,.5); [b.fl(box(x-2.5,-3,x+2.5,22),'4a4660','28263e') for x in(-26,26)]; [b.fl(box(-33,y,33,y+6),'a07a58','5a4050',warm='b48e64') for y in(11,20,29)]
def zeitung(b): b.fleck(0,2,18,6,KB,.35); b.fl([(-16,2),(-3,10),(16,5),(4,-4)],'d8d0bc','8a8494',wack=.5); [b.st([(-8+i*5,3+i*.6-j*2.6),(-4+i*5,5+i*.6-j*2.6)],1,deck=.6) for i in range(4) for j in(0,1)]
def gully(b): b.fl(el(0,3,17,9),'6a6c80','34344e'); [b.st([(-11+abs(y-3)*.6,y),(11-abs(y-3)*.6,y)],2.2,'1c1a2c',.9,.1) for y in(-1,3,7)]
def saeule(b):
    b.fleck(4,0,34,10,KB,.5); b.fl(box(-20,-4,21,8),'8a8694','464260'); b.fl(cat([(-17,6),(-17,86),(0,88),(18,86),(18,6),(0,4)],5),'c8bca4','6c5e74')
    for x0,y0,x1,y1,f,s in((-15,46,1,80,'b8605a','6a3450'),(3,38,16,72,'6a8c98','34506a'),(-14,14,4,40,'c8a058','7a5648'),(6,12,16,33,'8a7aa0','4a4068')): b.fl([(x0,y0),(x0+.6,y1),(x1,y1-1),(x1+.4,y0+1)],f,s,linie=.6,wack=.5); b.st([(x0+3,y1-7),(x1-3,y1-7)],2.2,'ece2cc',.7); b.fl(el((x0+x1)/2,(y0+y1)/2-2,3.6,5),'ece2cc','a09098',linie=0,deck=.7)
    b.fl(cat([(-24,86),(-14,96),(0,104),(15,96),(25,86),(0,82)],6),'5a7a74','2e4656'); b.fl(el(0,106,3.6,4),'5a7a74','2e4656')
def auto(b):
    b.fleck(4,0,88,14,KB,.55); F,S='4f7078','243c50'
    b.fl(cat([(-34,38),(-30,66),(-20,73),(20,73),(32,66),(38,38)],6),F,S); [b.fl(cat([(x,42),(x+1,64),(x+w,64),(x+w+2,42)],4),'7c8aa0','3c4666',linie=.7,wack=.4) for x,w in((-27,22),(4,22))]
    b.fl(cat([(-78,16),(-76,34),(-50,42),(0,43),(44,42),(74,38),(80,24),(78,12)],6),F,S,warm='6e8480'); [b.st([(x,20),(x,40)],1.3,deck=.6) for x in(-32,2,40)]; [b.st([(x,24),(x,36)],1.6,deck=.5) for x in(50,56,62,68)]
    for x in(-48,50): b.fl(cat([(x-30,10),(x-22,28),(x,34),(x+22,28),(x+30,10),(x,16)],7),'3e5a66','202c44'); b.fl(el(x,10,15,15),'34304a','1e1a30'); b.fl(el(x,10,7.5,7.5),'c8c0b4','74708a',linie=.6)
    b.fl(el(80,30,6,7),'d8ccb0','8a7a80'); b.fl(box(-22,8,24,13),'c0b8b0','6c6880',linie=.6)
def dampf(b,v): x,y,a,h=((0,6,24,15),(2,6,21,14))[v]; b.laub(x,y,a,h,'d2d2da','a8a8bc',5,13,linie=.7); b.a*=.62 # Trickfilmwoelkchen
F=lambda f,v:(lambda b:f(b,v))
WELT={'friedhof':{'baum-1':(lambda b:baum(b,0),170,200,85,18),'baum-2':(lambda b:baum(b,1),176,190,88,18),'weide':(weide,170,172,85,18),'tanne':(tanne,100,162,50,16),
 'grab-1':(lambda b:grabstein(b,0),64,64,30,12),'grab-2':(lambda b:grabstein(b,1),64,74,30,12),'grab-3':(lambda b:grabstein(b,2),64,64,31,12),'grab-4':(lambda b:grabstein(b,3),64,80,30,12),
 'gruft':(gruft,184,146,88,18),'zaun-1':(lambda b:zaun(b,0),146,60,73,10),'zaun-2':(lambda b:zaun(b,1),146,60,71,10),'tor':(tor,176,122,88,16),'engel':(engel,88,110,42,14),
 'busch-1':(lambda b:busch(b,0),88,46,44,12),'busch-2':(lambda b:busch(b,1),88,44,44,12),'stein-1':(lambda b:stein(b,0),84,42,40,12),'stein-2':(lambda b:stein(b,1),80,34,40,12),
 'knochen':(knochen,72,36,36,10),'gras-1':(lambda b:grasb(b,0),48,32,24,8),'gras-2':(lambda b:grasb(b,1),48,32,24,8),'laterne':(laterne,60,86,24,10),
 'blatt-1':(F(blatt,0),24,16,12,8),'blatt-2':(F(blatt,1),24,16,12,8),'blatt-3':(F(blatt,2),24,16,12,8)},
'western':{'tafel-1':(F(tafelberg,0),330,124,165,12),'tafel-2':(F(tafelberg,1),216,136,108,12),'tafel-3':(F(tafelberg,2),330,108,165,12),
 'saguaro':(saguaro,88,142,44,14),'kugel':(kugelkaktus,74,52,36,12),'agave':(agave,76,44,38,12),'fels-1':(F(felsen,0),124,94,62,16),'fels-2':(F(felsen,1),94,48,46,14),'bogen':(bogen,196,126,94,20),
 'schaedel':(schaedel,80,62,40,12),'planwagen':(planwagen,164,112,78,18),'rad':(radb,60,56,30,12),'windrad':(windrad,96,160,46,14),'windrad-rad':(windrad_rad,60,60,30,30),'wasserturm':(wasserturm,116,168,56,16),'mast':(mast,66,146,33,10),'schild':(schild,72,64,36,12),
 'duerr':(duerr,68,42,34,10),'halme-1':(halme,46,32,23,8),'halme-2':(halme,46,32,23,8),'roller':(roller,48,48,24,24)},
'krimi':{'haus-1':(F(haus,0),300,352,150,10),'haus-2':(F(haus,1),268,394,134,10),'haus-3':(F(haus,2),300,332,150,10),'tonne':(tonne,64,66,30,12),'hydrant':(hydrant,46,58,22,12),'kiste':(kiste,68,62,31,14),'briefkasten':(briefkasten,46,66,22,12),
 'bank':(bank,94,54,46,14),'zeitung':(zeitung,44,28,21,10),'gully':(gully,44,28,22,10),'saeule':(saeule,82,130,38,14),'auto':(auto,190,98,94,18),'dampf-1':(F(dampf,0),96,88,48,38),'dampf-2':(F(dampf,1),96,88,48,38)}}
import akte, leben # was erst in spaeteren Akten auftaucht, dazu Tiere und Fernsicht
for m in(akte,leben):
    for w in m.NEU: WELT[w].update(m.NEU[w])
def eins(a): w,n=a; f,B,h,ox,oy=WELT[w][n]; b=Bild(B,h,ox,oy,w+n); f(b); return b.aus()
def packen(w,bilder,ziel):
    # regalweise in ein Bild, mit Abstand fuer die Verkleinerungsstufen
    n=sorted(bilder,key=lambda k:-bilder[k].height); P=8*AUS; B=1024*AUS; x=y=P; z=0; T={}
    for k in n:
        i=bilder[k]
        if x+i.width+P>B: x=P; y+=z+P; z=0
        T[k]=(x//AUS,y//AUS,i.width//AUS,i.height//AUS,WELT[w][k][3],WELT[w][k][4]); x+=i.width+P; z=max(z,i.height)
    A=Image.new('RGBA',(B,(y+z+P+127)//128*128)); [A.paste(bilder[k],(T[k][0]*AUS,T[k][1]*AUS)) for k in n]; os.makedirs(ziel+'/stil/kulissen',exist_ok=True); A.save(f'{ziel}/stil/kulissen/{w}.png'); print(w,A.size)
    return {k:T[k] for k in WELT[w]},(A.size[0]//AUS,A.size[1]//AUS)
if __name__=='__main__':
    ziel=sys.argv[1]; D=os.path.dirname(os.path.abspath(__file__))+'/kulissen.json'; alt=json.load(open(D)) if os.path.exists(D) else {}
    for w in sys.argv[2:] or WELT:
        with Pool() as p: b=dict(zip(WELT[w],p.map(eins,[(w,n) for n in WELT[w]],1)))
        T,g=packen(w,b,ziel); alt[w]={'groesse':g,'teile':T}
    json.dump(alt,open(D,'w'))
    o='class_name KulissenTeile\n## Geschrieben von tools/werkstatt/kulissen.py: wo jedes gemalte Ding im Sammelbild liegt (x, y, Breite, Höhe, Fußpunkt von links und unten).\n\n'
    o+='const GROESSE := {'+', '.join(f'"{w}": Vector2({v["groesse"][0]}, {v["groesse"][1]})' for w,v in alt.items())+'}\nconst TEILE := {\n'
    for w,v in alt.items(): o+=f'\t"{w}": {{\n'+''.join(f'\t\t"{k}": {list(t)},\n' for k,t in v['teile'].items())+'\t},\n'
    open(ziel+'/scripts/kulissen_teile.gd','w').write(o+'}\n')

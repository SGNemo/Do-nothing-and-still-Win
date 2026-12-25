# Requisiten, Klappe und Kinopublikum für den Versuch "Klappe!". Aufruf: PYTHONPATH=tools/werkstatt/figuren python3 tools/werkstatt/gags.py stil/klappe
import sys
from toon import *
Z=sys.argv[1]
GO,GD=H('ffd23c'),H('c98a14'); RO,RD=H('d8473f'),H('96292c'); PA,PD=H('fbf1d8'),H('d3c19a'); HO,HD=H('b9743c'),H('80491f'); ST,SD=H('aab2c4'),H('70788e'); SW=H('30283e')
def raus(n,w,h,ox,oy,f):
    c=T(w,h,ox,oy,1.35); f(c); c.out().save(f'{Z}/{n}.png',optimize=True)
def banane(c):
    c.shape(cat([(-3,9),(-8,8),(-17,2),(-19,0),(-10,1),(-3,4)],6),GO,None,GD); c.shape(cat([(3,9),(8,8),(17,2),(19,0),(10,1),(3,4)],6),GO,None,GD)
    c.shape(cat([(-4,9),(-5,3),(-4,-1),(1,-1),(5,3),(4,9)],6),H('ffe57a'),None,GD); c.shape(cat([(-4,8),(-3,15),(-1,18),(2,17),(4,8)],6),GO,None,GD); c.ell(.5,18,1.8,1.2,H('5b3b1c'),0,.7)
def feder(hoch):
    def f(c):
        h=26 if hoch else 7
        c.shape([(-17,0),(-17,4),(17,4),(17,0)],HO,None,HD)
        for x in(-10,0,10):
            p=[(x+(4.4 if i%2 else -4.4),4+(h-1)*i/7) for i in range(8)]; c.line(p,1.7); c.line(p,.8,ST)
        c.shape(cat([(-19,h+3),(-18,h+9),(0,h+(12 if hoch else 10)),(18,h+9),(19,h+3),(0,h+2)],6),H('ff8fc0'),None,H('c9588c'))
        for x in(-11,0,11): c.ell(x,h+7.4,1.6,1.3,PA,0,.5)
    return f
def harke(hoch):
    def f(c):
        c.push(0,14 if hoch else 9,1.5 if hoch else 0)
        c.line([(-2,0),(30,0)],2.4); c.line([(-2,0),(30,0)],1.3,HO)
        c.pop(); c.push(0,14 if hoch else 9,1.5 if hoch else 0); c.shape([(-5,-9),(-5,9),(-1.5,9),(-1.5,-9)],ST,None,SD)
        for y in(-8,-3,3,8): c.shape([(-5,y-1),(-5,y+1),(-13,y)],ST,1)
        c.pop()
    return f
def falltuer(auf):
    def f(c):
        if auf:
            c.ell(0,0,21,6,INK,0); c.ell(0,-.6,18,4.4,H('0a0608'),0,0)
            c.shape([(-21,0),(-15,18),(-7,17),(-10,3)],HO,None,HD); c.shape([(21,0),(15,18),(7,17),(10,3)],HO,None,HD)
        else:
            c.ell(0,0,21,6,HO,0,None,HD,(0,1.4)); c.line([(0,-5.6),(0,5.6)],.8); [c.line([(x,-4.6),(x,4.6)],.35) for x in(-12,-6,6,12)]
            for x in(-16,16): c.ell(x,0,1.7,1.2,GO,0,.7)
    return f
def klavier(kaputt):
    def f(c):
        if kaputt: c.push(0,0,.13)
        c.shape(cat([(-24,1),(-25,30),(-22,34),(22,34),(25,30),(24,1)],3),H('8a3d2c'),None,H('5c231b')); c.shape([(-22,16),(-24,11),(24,11),(22,16)],HO,None,HD)
        c.shape([(-20,11),(-20,17),(20,17),(20,11)],WHITE); [c.line([(x,11),(x,17)],.35) for x in range(-17,20,3)]; [c.shape([(x,13.4),(x,17),(x+1.4,17),(x+1.4,13.4)],INK,0) for x in(-15,-12,-6,-3,0,6,9,15)]
        c.shape([(-14,20),(-14,31),(14,31),(14,20)],H('a65140'),.7); c.ell(0,25.5,3.5,3.5,GO,0,.6,GD)
        if kaputt:
            c.pop(); [c.line([(x,30),(x+dx,43),(x+dx*1.8,40)],.6,ST) for x,dx in((-12,-5),(0,2),(11,7))]
            [c.shape([(x,0),(x+3,4),(x+7,1)],HO,.8) for x in(-30,24,30)]
        else: c.line([(-16,34),(0,52),(16,34)],.9,H('d9c58f')); c.line([(0,52),(0,150)],.9,H('d9c58f'))
    return f
def brett(c):
    c.shape([(-22,-17),(-22,12),(22,12),(22,-17)],SW,None,H('1f1930')); [c.line([(-22,y),(22,y)],.5,PA) for y in(9,-14)]
def arm(c):
    c.shape([(0,0),(0,6),(44,6),(44,0)],PA); [c.shape([(3+11*i,0),(8+11*i,0),(12+11*i-1,6),(6+11*i,6)],SW,0) for i in range(4)]; c.ell(1.6,2.6,1.3,1.3,GO,0,.6)
def rolle(c):
    c.ell(0,0,11,11,ST,0,None,SD); [c.ell(6.2*cos(a),6.2*sin(a),2.5,2.5,SW,0,.6) for a in np.linspace(0,2*pi,6)[:5]]; c.ell(0,0,1.8,1.8,SW,0,.4)
def marke(c):
    for r in(.6,-.6): c.push(0,0,0,1,.45); c.push(0,0,r); c.shape([(-8,-1.7),(-8,1.7),(8,1.7),(8,-1.7)],PA,.5); c.pop(); c.pop()
def ei(c): c.ell(0,5,4.4,5.4,WHITE,0,None,PD)
def funke(c): c.shape(star(0,0,9,3.4,5,.3),GO,.9)
# Vorhang, linke Hälfte
def vorhang(c):
    x=0
    c.shape([(-2,0),(-2,192),(104,192),(104,0)],RD,0)
    for i in range(9):
        w=11.4; c.shape(cat([(x,190),(x+w,190),(x+w+.6,90),(x+w,3),(x+w/2,0),(x,3),(x-.6,90)],5),RO if i%2 else H('c23b38'),.7,RD,(-2.4,1)); x+=w
    c.shape([(-2,5),(-2,9),(104,9),(104,5)],GO,.6,GD)
def schabracke(c):
    c.shape([(-2,14),(-2,40),(322,40),(322,14)],RD,0)
    for i in range(16):
        x=20.0*i; c.shape(cat([(x,40),(x+20,40),(x+20,14),(x+10,5),(x,14)],6),RO if i%2 else H('c23b38'),.9,RD,(-2,2)); c.line(q3((x,14),(x+10,1),(x+20,14)),1.1,GO)
# Publikum: Kopf von vorn. z 0 mürrisch (grau), 1 lacht, 2 brüllt vor Lachen
ART={'katze':('f39a3c','b9651a'),'hund':('c98a5a','8c5730'),'hase':('8fd0f0','5594b8'),'schwein':('ffa6c4','cf6d92'),'ente':('ffd84a','cf9a1c'),'baer':('9a6ad8','6540a0')}
def grau(h):
    r,g,b=H(h); l=int((.32*r+.5*g+.18*b)*.62+26); return (l,l-3,l-1)
def kopf(art,z):
    f,d=ART[art]; F,D=(H(f),H(d)) if z else (grau(f),grau(d)); W=WHITE if z else (196,192,190)
    def g(c):
        kip=.16 if z==2 else 0
        c.shape(cat([(-17,-14),(-15,-2),(-7,3),(7,3),(15,-2),(17,-14)],6),F if art!='ente' else W,None,D)
        c.push(0,0,kip,1,1)
        if art=='katze': [c.shape([(s*13,18),(s*12,32),(s*4,26)],F,None,D) for s in(-1,1)]
        if art=='hase': [c.ell(s*(6 if z<2 else 8),34,3.6,11,F,-s*(.12 if z else .5),None,D) for s in(-1,1)]
        if art=='baer': [c.ell(s*10.5,26,4.6,4.6,F,0,None,D) for s in(-1,1)]
        if art=='schwein': [c.shape([(s*12,20),(s*13,30),(s*4,27)],F,None,D) for s in(-1,1)]
        if art=='ente': c.line(q3((0,27),(-1,33),(4,34)),1.6); c.line(q3((0,27),(3,32),(-3,35)),1.4)
        c.ell(0,15,14.5,13,F,0,None,D)
        if art=='hund': [c.ell(s*14,14,4,9,D,s*.25,None) for s in(-1,1)]
        if z==0:
            for s in(-1,1): c.eye(s*4.8,17,3.3,(0,-.1),'halb' if 0 else 'auf'); c.shape([(s*4.8-4.6,18.4),(s*4.8-4.6,23.4),(s*4.8+4.6,23.4),(s*4.8+4.6,18.4)],F,0); c.line([(s*4.8-4,18.4),(s*4.8+4,18.4)],.8)
        elif z==1:
            for s in(-1,1): c.eye(s*4.8,18,3.4,(0,.2))
        else:
            for s in(-1,1): c.line([(s*8.4,20.6),(s*2.6,18.4),(s*8.4,16)],.95); c.shape(cat([(s*12,17),(s*16,14),(s*15,11),(s*12,12)],5),H('8fdcff'),.6)
        if art=='ente':
            if z: c.shape(cat([(-9,12),(0,14),(9,12),(8,9),(0,10),(-8,9)],5),H('ff8a2e'),.9); c.grin(0,9,6.4,5 if z==1 else 8); 
            else: c.shape(cat([(-8,10),(0,13),(8,10),(0,8)],5),(120,118,118),.9)
        else:
            if art=='schwein': c.ell(0,12.6,4.4,3.1,F,0,.9,D); [c.ell(s*1.5,12.6,.7,1.1,INK,0,0) for s in(-1,1)]
            else: c.ell(0,13,2.3,1.6,INK,0,0)
            if z==0: c.line(q3((-4.4,5.6),(0,8.6),(4.4,5.6)),.8)
            else: c.grin(0,9.4,6.6 if z==1 else 8.4,5.4 if z==1 else 10,4 if z==1 else 0)
        if art in('hase',) and z: c.shape([(-2,9.4),(-2,6.2),(2,6.2),(2,9.4)],WHITE,.5)
        c.pop()
    return g

# --- Zweite Fassung: zwölf weitere Gags, was an den Schurken hängen bleibt, was aus dem Saal fliegt
def torte(c):
    c.shape([(-10,0),(-4,5),(-4,14),(4,14),(4,5),(10,0)],HO,None,HD); c.ell(0,15,17,3.4,ST,0,None,SD)
    c.shape(cat([(-14,16),(-15,24),(-8,27),(8,27),(15,24),(14,16)],5),PA,None,PD); c.shape(cat([(-15,25),(-10,33),(-3,31),(3,35),(10,32),(15,25),(9,22),(4,25),(-2,21),(-8,24)],5),H('ff9ec8'),None,H('d1628f')); c.ell(1,36,3,3,RO,0,None,RD)
def kanone(auf):
    def f(c):
        c.push(-2,13,.55); r=3 if auf else 0
        c.shape(cat([(-15,-8),(-19,0),(-15,8),(8,8+r),(20,10+r),(20,-10-r),(8,-8-r)],4),SW,None,H('1a1522')); c.shape([(18,-11-r),(18,11+r),(23,11+r),(23,-11-r)],GO,None,GD); c.pop()
        c.ell(-4,8,9,9,HO,0,None,HD); c.ell(-4,8,2.6,2.6,GO,0,.7); [c.line([(-4+3*cos(a),8+3*sin(a)),(-4+8*cos(a),8+8*sin(a))],.7) for a in np.linspace(0,2*pi,7)[:6]]
        if auf: [c.ell(26+x,28+y,q,q,PA,0,None,PD) for x,y,q in((0,0,8),(9,3,6),(4,9,6),(-5,8,5))]
    return f
def drehtuer(z):
    def f(c):
        c.ell(0,1,22,5,HO,0,None,HD); c.shape([(-20,46),(-20,53),(20,53),(20,46)],GO,None,GD); c.line([(0,2),(0,48)],1.6)
        w=16 if z==0 else 6
        for q in(-1,1): c.shape([(0,4),(0,46),(q*w,44 if z else 45),(q*w,2)],H('8ac6d8'),.9,H('5f9bb0')); c.shape([(q*w*.25,24),(q*w*.25,40),(q*w*.75,39.6),(q*w*.75,24)],H('d4f2f8'),.4)
        c.line([(-20,2),(-20,47)],1.3); c.line([(20,2),(20,47)],1.3)
        if z: [c.line(q3((x,20+d),(x*1.3,23+d),(x*.6,26+d)),.7,PA) for x in(-19,19) for d in(0,12)]
    return f
def wippe(z):
    def f(c):
        c.shape([(-8,0),(0,12),(8,0)],RO,None,RD); c.push(0,12,.3 if z==0 else -.3); c.shape([(-26,-1),(-26,3),(26,3),(26,-1)],HO,None,HD); [c.ell(q*21,4,4,1.6,GO,0,.7) for q in(-1,1)]; c.pop()
    return f
def magnet(z):
    def f(c):
        c.shape([(-9,0),(-6,6),(6,6),(9,0)],SW); c.push(0,22,pi/2+(.12 if z else 0))
        p=[(-13,-14),(-13,2)]+[(13*cos(a),2+13*sin(a)) for a in np.linspace(pi,0,18)]+[(13,-14),(6,-14),(6,2)]+[(6*cos(a),2+6*sin(a)) for a in np.linspace(0,pi,14)]+[(-6,-14)]
        c.shape(p,RO,None,RD); [c.shape([(q*13,-14),(q*13,-7),(q*6,-7),(q*6,-14)],ST,.8) for q in(-1,1)]; c.pop()
        if z: [c.line([(-20-5*i,14+8*j),(-23-5*i,17+8*j),(-26-5*i,14+8*j)],.7,GO) for i in(0,1) for j in(0,1,2)]
    return f
def eimer(z):
    def f(c):
        if z:
            c.shape(cat([(-16,30),(-20,12),(-14,2),(0,-1),(15,2),(20,12),(14,30)],6),H('7fd0f5'),None,H('4a9ac8')); c.push(0,46,pi)
        else: c.push(0,0)
        c.shape([(-10,0),(-14,20),(14,20),(10,0)],ST,None,SD); c.ell(0,20,14,3.4,H('7fd0f5') if not z else SD,0); c.line([(-11,5),(11,5)],.7); c.line(q3((-14,20),(0,38),(14,20)),.8); c.pop()
    return f
def falle(z):
    def f(c):
        c.shape([(-18,0),(-18,4),(18,4),(18,0)],HO,None,HD)
        c.shape([(6,4),(6,8),(12,10),(13,4)],GO,.9,GD)
        p=[(-2,4),(-17,7),(-17,12),(-2,9)] if z==0 else [(-2,4),(8,16),(14,14),(10,4)]
        c.line(p,1.8); c.line(p,.8,ST); c.ell(-2,5,3,3,ST,0,None,SD)
    return f
def klecks(c):
    c.shape(cat([(-15,2),(-18,9),(-12,14),(-10,20),(-1,18),(7,22),(11,15),(18,12),(15,4),(16,-4),(9,-6),(5,-13),(0,-7),(-7,-12),(-9,-5),(-16,-5)],5),PA,None,PD); [c.ell(q*5,6,2.8,3.8,WHITE,0,.8) for q in(-1,1)]; [c.ell(q*5+.5,5.6,1.2,1.8,INK,0,0) for q in(-1,1)]; c.ell(1,-3,2.6,2.6,RO,0,.8,RD)
def flamme(z):
    def f(c):
        w=1 if z else -1
        c.shape(cat([(-10,0),(-12,10),(-7*w,16),(-5*w,25),(1,17),(6*w,30),(9,14),(12,7),(8,0)],6),H('ff7a2e'),None,H('d8461c')); c.shape(cat([(-5,1),(-6,8),(-1*w,16),(3*w,12),(6,6),(4,1)],6),GO,0)
    return f
def blase(c): c.ell(0,0,7,7,H('c4ecfa'),0,.9,H('8cc8e6')); c.ell(-2.4,2.6,2,1.4,WHITE,.6,0)
def tropfen(c): c.shape(cat([(0,8),(-4,0),(-3,-4),(0,-5.5),(3,-4),(4,0)],5),H('7fd0f5'),.9,H('4a9ac8'))
def staub(c): c.ell(-6,3,6,5,PA,0,None,PD); c.ell(5,3,7,5.4,PA,0,None,PD); c.ell(0,8,6,5,PA,0,None,PD)
def blume(c): c.line(q3((0,-14),(2,-6),(0,0)),.9,H('4f9430')); [c.ell(5.4*cos(a),4+5.4*sin(a),3.2,3.2,H('ff7ab0'),0,.8) for a in np.linspace(0,2*pi,6)[:5]]; c.ell(0,4,3,3,GO,0,.6)
def hut(c): c.ell(0,0,15,3.4,SW,0); c.shape([(-9,1),(-10,14),(10,14),(9,1)],SW,None,H('1a1522')); c.shape([(-9.2,2),(-9.4,5),(9.4,5),(9.2,2)],RO,.4)
def popcorn(c): c.ell(-3,0,4,3.6,H('fff2c4'),0,.9,H('e8c878')); c.ell(3,1,4,3.6,H('fff2c4'),0,.9,H('e8c878')); c.ell(0,4,3.6,3.4,H('fff2c4'),0,.9)
def zweite():
    raus('torte',46,48,23,44,torte)
    for h in(0,1):
        raus(f'kanone-{h}',72,52,26,48,kanone(h)); raus(f'drehtuer-{h}',56,64,28,57,drehtuer(h)); raus(f'wippe-{h}',62,32,31,28,wippe(h)); raus(f'magnet-{h}',58,44,34,40,magnet(h)); raus(f'eimer-{h}',48,54,24,49,eimer(h)); raus(f'mausefalle-{h}',44,24,22,20,falle(h)); raus(f'flamme-{h}',32,38,16,34,flamme(h))
    for n,f in(('klecks',klecks),('blase',blase),('tropfen',tropfen),('staub',staub),('blume',blume),('hut',hut),('popcorn',popcorn)): raus(n,42,42,21,26,f)
if __name__=='__main__':
    zweite()
    raus('banane',46,26,23,21,banane)
    for h in(0,1):
        raus(f'feder-{h}',46,46,23,42,feder(h)); raus(f'harke-{h}',56,56,22,50,harke(h)); raus(f'falltuer-{h}',50,32,25,23,falltuer(h)); raus(f'klavier-{h}',76,90,38,82,klavier(h))
    raus('klappe-brett',50,36,25,16,brett); raus('klappe-arm',50,12,3,9,arm); raus('rolle',26,26,13,13,rolle); raus('marke',22,12,11,6,marke); raus('ei',14,14,7,12,ei); raus('funke',22,22,11,11,funke)
    raus('vorhang',106,192,1,191,vorhang); raus('schabracke',320,42,0,40,schabracke)
    for a in ART:
        for z in range(3): raus(f'saal-{a}-{z}',50,66,25,50,kopf(a,z))

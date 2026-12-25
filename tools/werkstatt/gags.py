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
        c.push(0,14 if hoch else 2,1.5 if hoch else 0)
        c.line([(-2,0),(30,0)],2.4); c.line([(-2,0),(30,0)],1.3,HO)
        c.pop(); c.push(0,14 if hoch else 2,1.5 if hoch else 0); c.shape([(-5,-9),(-5,9),(-1.5,9),(-1.5,-9)],ST,None,SD)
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
if __name__=='__main__':
    raus('banane',46,26,23,21,banane)
    for h in(0,1):
        raus(f'feder-{h}',46,46,23,42,feder(h)); raus(f'harke-{h}',56,56,22,50,harke(h)); raus(f'falltuer-{h}',50,32,25,23,falltuer(h)); raus(f'klavier-{h}',76,90,38,82,klavier(h))
    raus('klappe-brett',50,36,25,16,brett); raus('klappe-arm',50,12,3,9,arm); raus('rolle',26,26,13,13,rolle); raus('marke',22,12,11,6,marke); raus('ei',14,14,7,12,ei); raus('funke',22,22,11,11,funke)
    raus('vorhang',106,192,1,191,vorhang); raus('schabracke',320,42,0,40,schabracke)
    for a in ART:
        for z in range(3): raus(f'saal-{a}-{z}',50,66,25,50,kopf(a,z))

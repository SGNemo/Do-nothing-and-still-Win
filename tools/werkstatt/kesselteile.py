# Einzelteile der vier Kessel für scripts/kessel.gd. Ergebnis: stil/kessel/<art>.png und stil/kessel/teile.json (je Kessel ein Eintrag)
# tiles() zeichnet den alten Kessel, die drei Funktionen darunter tauschen für ihren Kessel Teile aus und legen eigene dazu.
# Aufruf: PYTHONPATH=tools/werkstatt/figuren python3 tools/werkstatt/kesselteile.py <Projektordner>
# Die Werkstatt braucht dafür im Arbeitsordner eine Datei t/meta.json, ein leeres {} reicht
import sys, json, os
from toon import *
Z=sys.argv[1]+'/stil/kessel/'
ARTEN={'kessel':None,'kessel-druck':('c4483e','8a2a2c','f0897a'),'kessel-suppe':('e6d8ba','b39d74','fffaf0'),'kessel-fondue':('e8a02e','a8641a','ffd884')}
import figuren_alt as FA
ALT=(FA.IRON,FA.IRONd,FA.IRONl)
ST=[[H(q) for q in x] for x in FA.ST]
N=6
def tiles(art):
    I,Id,Il=ALT if ARTEN[art] is None else [H(x) for x in ARTEN[art]]
    R={}
    def t(n,w,h,ox,oy,f,ink=1.5): c=T(w,h,ox,oy,ink); c.lid=I; f(c); R[n]=(c.out(),ox,oy)
    def hinten(st,u):
        def f(c):
            b,bd=ST[st]; c.ell(0,43,27,7.5,Id); c.ell(0,42.5,23.5,5.6,bd)
            for i in range([2,4,6,8][st]):
                v=(u+i*.37)%1; bx=-17+34*((i*.618)%1); r=[2,3,4,5][st]*sin(pi*v)+.6; c.ell(bx,44+[2,5,9,13][st]*v,r,r,b,0,c.ink*.7,bd,(-.5,.7))
            c.shape(cat([(-23,43),(-15,45+st),(-6,43.5),(4,46+st*1.2),(13,44),(23,43),(16,38.5),(0,37),(-16,38.5)]),b,c.ink*.7)
        return f
    for st in range(4):
        for i in range(N): t(f'sud{st}{i}',62,31,31,64,hinten(st,i/N))
    def bauch(c):
        c.shape(cat([(-27,34),(-32,18),(-24,2),(-9,-6),(9,-6),(24,2),(32,18),(27,34)]),I,None,Id,(-4,4.5))
        c.shape(cat([(-27,24),(-26,12),(-21,8),(-23,17),(-22,27)]),Il,0)
        c.shape(cat([(-30,39),(-28,33.5),(0,30),(28,33.5),(30,39),(28,41),(0,36),(-28,41)]),Il,None,I,(0,1.8))
    t('bauch',70,54,35,45,bauch)
    for st in(2,3):
        def tropf(c):
            for q,l in((-19,9),(6,7),(21,12))[:st]: c.shape(cat([(q-3.4,37),(q-2.6,37-l),(q,34-l),(q+2.6,37-l),(q+3.4,37)]),ST[st][0],c.ink*.7)
        t(f'tropf{st}',62,28,31,42,tropf)
    t('griff',14,16,7,8,lambda c:(c.line(el(0,0,3.6,4.8,0,24),2.3),c.line(el(0,0,3.6,4.8,0,24),.9,Il)))
    t('auge',22,28,11,14,lambda c:c.ell(0,0,7,10,WHITE,0,1.1,H('d9d2c6'),(-.6,1)))
    g=atan2(.6,.9); t('pupille',14,18,7,9,lambda c:c.shape(el(0,0,4.2,6.4,0,28,g+.35,g+2*pi-.35)+[(0,0)],INK,0))
    t('lid',22,18,11,13,lambda c:c.shape(el(0,0,7.4,10,0,20,0,pi),I,1.1,Id,(-1,-1)))
    t('zu',22,10,11,5,lambda c:c.line(el(0,2,6.5,4,0,16,pi,2*pi),1.1))
    t('nase',14,12,7,6,lambda c:c.ell(0,0,4.2,3.,Il,0,None,I,(-.4,.7)))
    t('backe',10,8,5,4,lambda c:c.ell(0,0,3.2,2.1,H('c9666a'),0,0))
    t('mund0',30,14,15,7,lambda c:(c.line(q3((-7,1.5),(-1,-2),(8,2)),1.),c.ell(8,0,1.6,2.4,H('9fd8e8'),0,c.ink*.5)))
    for st in(1,2,3): t(f'mund{st}',44,28,22,6,lambda c:c.grin(0,0,[0,11,14,17][st],[0,8,8,12][st],5 if st>1 else 0,True,.04))
    t('mundo',18,18,9,9,lambda c:(c.ell(0,0,4.5,5.5,H('6b1420')),c.ell(0,-2.6,2.6,2,H('f07a6a'),0,0)))
    t('faust',26,26,13,13,lambda c:c.glove(0,0,7.6,0,'faust'))
    t('offen',30,30,14,15,lambda c:c.glove(0,0,7.6,0,'offen'))
    t('schuh',36,24,14,17,lambda c:c.shoe(0,0,0,9.5,H('8a3f1c'),H('5c2812')))
    # Mimik fuer besondere Momente
    t('augeweh',22,24,11,12,lambda c:(c.line([(-6,7),(5,0),(-6,-7)],1.7)))
    t('augefreu',22,18,11,8,lambda c:c.line(el(0,-3,6.8,8,0,16,0,pi),1.7))
    t('mundweh',38,22,19,11,lambda c:(c.shape(cat([(-13,-1),(-11,6),(0,4.4),(11,6),(13,-1),(9,-6),(0,-4.4),(-9,-6)],6),WHITE,c.ink*.9),c.line([(-12,0),(-6,1.6),(0,-.6),(6,1.6),(12,0)],.7),[c.line([(x,5),(x,-5)],.6) for x in(-8,-4,0,4,8)]))
    t('mundfreu',50,34,25,9,lambda c:c.grin(0,0,18,18,5,True,.0))
    t('mundangst',36,24,18,12,lambda c:(c.shape(cat([(-11,2),(-6,5),(0,3),(6,5),(11,2),(9,-6),(4,-4.4),(0,-7),(-4,-4.4),(-9,-6)],6),H('6b1420'),c.ink*.9),[c.shape([(x-1.7,4),(x+1.7,4),(x+1.4,1),(x-1.4,1)],WHITE,c.ink*.3) for x in(-5,-1.4,2.2,5.8)]))
    t('mundnot',36,36,16,10,lambda c:(c.shape(cat([(-9,3),(0,5),(10,3),(8,-6),(0,-8),(-8,-6)],7),H('6b1420'),c.ink*.9),c.shape(cat([(0,-3),(8,-3),(10,-13),(6,-18),(1,-14)],7),H('f07a6a'),c.ink*.8,H('c8503f'),(-1,1)),c.line([(5,-5),(6,-13)],.5,H('a83c30'))))
    t('perle',12,16,6,7,lambda c:c.shape(cat([(0,6.4),(-3.4,-.4),(0,-4),(3.4,-.4)],7),H('9fe0f4'),c.ink*.7,H('5fb4d0'),(-.7,.8)))
    t('leck',12,16,6,7,lambda c:c.shape(cat([(0,6.4),(-3.4,-.4),(0,-4),(3.4,-.4)],7),WHITE,c.ink*.7))
    # Blessuren: sitzen an festen Stellen auf dem Bauch und drehen sich mit
    def riss(p,w): return lambda c:(c.line([(x+.9,y-.7) for x,y in p],w+1.3,Il),c.line(p,w),[c.line([p[i],(p[i][0]+(4.6 if i%2 else -4.6),p[i][1]-1.6)],w*.6) for i in range(1,len(p)-1)])
    t('riss1',20,26,10,13,riss([(1,11),(-3,5),(2,1),(-2,-5),(1,-10)],1.2)); t('riss2',24,38,12,19,riss([(-2,17),(3,10),(-3,5),(3,-2),(-2,-8),(2,-16)],1.5)); t('riss3',30,34,15,17,riss([(-12,14),(-5,9),(-6,2),(2,-1),(3,-8),(11,-13)],1.6))
    t('beule',26,22,13,11,lambda c:(c.shape(cat([(-9,0),(-5,6.4),(4,7),(9,1),(5,-6),(-5,-5.6)],6),Id,c.ink*.7,INK,(1.4,-1.6)),c.line(q3((-6,-4.6),(1,-7.4),(7,-3)),.9,Il)))
    def pfl(c):
        for q in(.7,-.87): c.push(0,0,q); c.shape(cat([(-8,-3),(-9.6,0),(-8,3),(8,3),(9.6,0),(8,-3)],4),H('ffe2b8'),c.ink*.8,H('e0b684'),(-.8,1)); c.pop()
        [c.ell(x*1.3,y*1.3,.55,.55,H('b88a58'),0,0) for x in(-1,1) for y in(-1,1)]
    t('pflaster',26,26,13,13,pfl)
    t('kerbe',18,14,9,7,lambda c:c.shape([(-6,5),(-2.4,-4),(1,0),(4,-3.4),(6.4,5)],H('241c26'),c.ink*.8))
    # heller Saum um den ganzen Topf, damit er sich vom dunklen Boden abhebt
    from paket import rand
    c=T(84,74,42,66,1.5); c.shape(cat([(-27,34),(-32,18),(-24,2),(-9,-6),(9,-6),(24,2),(32,18),(27,34)]),I); c.shape(cat([(-30,39),(-28,33.5),(0,30),(28,33.5),(30,39),(28,41),(-28,41)]),I); c.ell(0,43,27,7.5,I)
    for s in(-1,1): c.ell(s*32.5,24.5,4.4,5.6,I)
    R['saum']=(rand(c.out(),H('f3ead2'),5),42,66)
    b,x,y=R['schuh']; R['schuh']=(rand(b,H('f3ead2'),4),x,y)
    t('dampf',24,22,12,11,lambda c:c.shape(cat([(-8,-4),(-9,2),(-3,7),(3,6),(9,3),(8,-4),(1,-6)],7),CREAM,c.ink*.8,H('d8c7a4'),(-1.2,1.6)))
    t('blase',26,26,13,13,lambda c:(c.ell(0,0,9,9,H('d6f6ff'),0,c.ink*.7,H('a9dcec'),(-1.6,1.8)),c.ell(-3,3.6,2.2,1.4,WHITE,.6,0)))
    {'kessel':lambda *a:0,'kessel-druck':druck,'kessel-suppe':suppe,'kessel-fondue':fondue}[art](R,t,I,Id,Il,rand)
    return R

def saum(R,rand,f,w=84,h=74,ox=42,oy=66):
    c=T(w,h,ox,oy,1.5); f(c); R['saum']=(rand(c.out(),H('f3ead2'),5),ox,oy)
def suds(t,y,a,b,w=62):
    # Gebräu in einer Öffnung bei Höhe y mit den Halbachsen a und b
    for st in range(4):
        for i in range(N):
            def f(c,st=st,u=i/N):
                col,bd=ST[st]; k=a/27; c.ell(0,y,a,b,H('3a2a2c')); c.ell(0,y-.5,a-3.4,b-1.8,bd)
                for i in range([2,4,6,8][st]):
                    v=(u+i*.37)%1; bx=(-17+34*((i*.618)%1))*k; r=[2,3,4,5][st]*sin(pi*v)+.6; c.ell(bx,y+1+[2,5,9,13][st]*v,r,r,col,0,c.ink*.7,bd,(-.5,.7))
                c.shape(cat([(-23*k,y),(-15*k,y+2+st),(-6*k,y+.5),(4*k,y+3+st*1.2),(13*k,y+1),(23*k,y),(16*k,y-4.5),(0,y-6),(-16*k,y-4.5)]),col,c.ink*.7)
            t(f'sud{st}{i}',w,31,w//2,int(y)+21,f)
def tropfen(t,y,L,w=62):
    # Gebräu läuft über den Rand, je Kesselstand mehr
    for st,n in enumerate(L):
        def f(c,st=st,n=n):
            for q,l in n: c.shape(cat([(q-3.4,y),(q-2.6,y-l),(q,y-3-l),(q+2.6,y-l),(q+3.4,y)]),ST[st][0],c.ink*.7)
        if n: t(f'tropf{st}',w,28,w//2,int(y)+5,f)

# ---- Schnellkochtopf: hoher Zylinder mit Deckel, Ventil und Manometer als Nase
def druck(R,t,I,Id,Il,rand):
    um=[(-26,41),(-27.5,22),(-26.5,3),(-20,-6),(0,-7),(20,-6),(26.5,3),(27.5,22),(26,41)]
    ST_,ST_d,ST_l=H('dccfb8'),H('a5937c'),H('fbf3e0')
    def bauch(c):
        c.shape(cat(um),I,None,Id,(-4,4)); c.shape(cat([(-23,34),(-24,14),(-20,8),(-20.5,20),(-19.5,34)]),Il,0)
        c.shape(cat([(-26.6,-1.4),(-25,-5.4),(0,-8.4),(25,-5.4),(26.6,-1.4),(0,-4.4)],6),ST_,c.ink*.8,ST_d,(0,1.2))
        c.shape(cat([(-28.6,42),(-28,36),(0,33.4),(28,36),(28.6,42),(0,38.6)],7),ST_,None,ST_d,(0,1.6))
    t('bauch',66,58,33,47,bauch); suds(t,42,26,6.6)
    tropfen(t,37,([],[],[(-17,8),(9,6)],[(-19,10),(4,6),(20,12)]))
    def deckel(c):
        c.shape(cat([(-30,-2),(-28.6,4),(-18,11),(0,14.4),(18,11),(28.6,4),(30,-2),(0,-6)],7),ST_,None,ST_d,(-3,3.4)); c.line(q3((-22,5),(-12,10.6),(-2,11.4)),1,ST_l)
        for q in(-1,1): c.shape(cat([(q*24,4),(q*33,3),(q*33.6,-7),(q*28,-8),(q*27,-2)],5),H('33262c'),c.ink*.8)
        c.shape(cat([(-7,12),(-6,17),(6,17),(7,12)],5),H('33262c'),c.ink*.8)
    t('deckel',74,34,37,22,deckel)
    t('ventil',20,24,10,20,lambda c:(c.line([(0,0),(0,6)],1.6),c.shape(cat([(-6,5),(-5,13),(5,13),(6,5)],5),H('ffc93a'),None,H('c98a1c'),(-1.4,1.4)),c.ell(0,14.6,3,2.4,H('ffe59a'))))
    t('stiel',42,18,4,9,lambda c:(c.shape(cat([(-2,-4),(-2,4),(14,5),(31,4.4),(34,0),(31,-4.4),(14,-4)],6),H('33262c'),None),c.line(q3((3,2),(14,3),(26,2.6)),.8,H('75646c')),c.ell(28.6,0,2,2,H('8a7a80'),0,0)))
    t('henkel',22,18,4,9,lambda c:(c.shape(cat([(-2,-4),(-2,4),(10,4.6),(13.6,0),(10,-4.6)],6),H('33262c'),None),c.line(q3((3,2),(6,2.8),(9,2.4)),.8,H('75646c'))))
    def uhr(c):
        c.ell(0,0,8,8,ST_,0,None,ST_d,(-1,1.2)); c.ell(0,0,6.2,6.2,WHITE,0,c.ink*.5)
        c.shape(el(0,0,5.9,5.9,0,12,-.9,.35)+[(0,0)],H('ff5a4a'),0); c.shape(el(0,0,5.9,5.9,0,12,.35,1.4)+[(0,0)],H('ffc93a'),0); c.ell(0,-.4,2.9,2.9,WHITE,0,0)
        for i in range(5): q=pi+.9-i*(pi+1.8)/4; c.line([(4.4*cos(q),4.4*sin(q)),(5.6*cos(q),5.6*sin(q))],.4)
    t('nase',22,22,11,11,uhr)
    t('nadel',10,14,5,10,lambda c:(c.shape([(-1.5,-1),(0,6.6),(1.5,-1)],INK,.3),c.ell(0,0,1.6,1.6,INK,0,0)))
    zahn=lambda c,w,h,k:(c.shape(cat([(-w,-h),(-w*.9,h),(0,h*.7),(w*.9,h),(w,-h),(0,-h*.8)],6),WHITE,c.ink*.9),c.line([(-w*.95,0),(w*.95,0)],.7),[c.line([(x*w,h*.8),(x*w,-h*.8)],.6) for x in k])
    t('mund0',30,14,15,7,lambda c:c.line([(-9,-3),(-4,-.6),(3,-.4),(9,-3)],1.4))
    t('mund1',34,18,17,9,lambda c:(c.line(q3((-10,-3),(0,3),(10,-2)),1.4),c.shape([(3,.2),(6.6,-.6),(5.4,-4)],WHITE,c.ink*.6)))
    t('mund2',34,22,17,11,lambda c:zahn(c,11,4.6,(-.6,-.2,.2,.6))); t('mund3',40,24,20,12,lambda c:zahn(c,14,6,(-.7,-.35,0,.35,.7)))
    t('mundpuste',20,16,10,8,lambda c:(c.ell(0,0,4,3,H('d86a5c')),c.line([(-2.4,0),(2.4,0)],.8),[c.line([(s*6.6,-3),(s*7.6,0),(s*6.6,3)],.7) for s in(-1,1)]))
    t('prall',26,26,13,13,lambda c:(c.ell(0,0,9,8,Il,0,None,I,(-1.6,1.8)),c.ell(-2,3,2.6,1.6,WHITE,.5,0)))
    t('mundah',24,22,12,11,lambda c:(c.ell(0,0,6,6.6,H('6b1420')),c.ell(0,-3,3.6,2.4,H('f07a6a'),0,0)))
    t('russ',58,44,29,22,lambda c:(c.shape(cat([(-21,8),(-25,1),(-18,-2),(-19,-12),(-9,-9),(-2,-16),(5,-9),(15,-13),(15,-3),(25,-2),(19,6),(22,15),(10,12),(1,18),(-8,12),(-19,16)],5),H('2c2228'),0),[c.ell(x,y,2.4,1.6,H('4c3e46'),.4,0) for x,y in((-12,9),(9,-7),(14,7))]))
    saum(R,rand,lambda c:(c.shape(cat(um),I),c.shape(cat([(-28.6,42),(-28,36),(28,36),(28.6,42)],7),I),c.ell(0,42,26,6.6,I),c.shape(cat([(-26.6,-1.4),(-25,-5.4),(0,-8.4),(25,-5.4),(26.6,-1.4)],6),I)),84,84)

# ---- Omas Suppentopf: breit und gemütlich, Blümchen, Kopftuch, Brille, Kelle
def suppe(R,t,I,Id,Il,rand):
    um=[(-31,35),(-36,22),(-34,8),(-24,-3),(0,-6),(24,-3),(34,8),(36,22),(31,35)]; BL,BLd=H('4a86d8'),H('2c5ca4'); TU,TUd=H('e8504a'),H('a83036')
    def bauch(c):
        c.shape(cat(um),I,None,Id,(-4.4,4.6)); c.shape(cat([(-30,26),(-31,14),(-26,7),(-27.5,17),(-26,28)]),WHITE,0)
        c.shape(cat([(-25,-2),(-22,-5),(0,-7.6),(22,-5),(25,-2),(0,-4)],6),BL,c.ink*.8,BLd,(0,1))
        c.shape(cat([(-34,40),(-32.6,32),(0,27.4),(32.6,32),(34,40),(0,34)],7),TU,None,TUd,(0,2.2))
        for x,y in((-26,34.6),(-16,32.4),(-5,31.2),(7,31.2),(18,32.6),(28,35)): c.ell(x,y,1.7,1.5,WHITE,0,0)
    t('bauch',84,54,42,44,bauch); suds(t,39,31,7.4,72)
    tropfen(t,35,([],[],[(-20,8),(8,6)],[(-22,9),(5,6),(24,11)]),72)
    t('griff',18,20,9,10,lambda c:(c.line(el(0,0,4.6,5.8,0,24),2.7),c.line(el(0,0,4.6,5.8,0,24),1.2,BL)))
    def knoten(c):
        for s,q in((-1,.55),(1,-.45)): c.push(0,1,q); c.shape(cat([(0,0),(s*3-3,8),(s*2-1,17),(s*2+4,16),(5,7)],6),TU,None,TUd,(-1.4,1.6)); c.ell(s*1.5+.8,10.5,1.4,1.3,WHITE,0,0); c.pop()
        c.ell(0,1,4.4,3.8,TU,0,None,TUd,(-1,1))
    t('knoten',36,30,18,23,knoten)
    def blume(c):
        for i in range(5): q=2*pi*i/5+.3; c.ell(3.4*cos(q),3.4*sin(q),2.5,2.5,BL,0,c.ink*.55)
        c.ell(0,0,2,2,H('ffd21e'),0,c.ink*.5)
    t('blume',18,18,9,9,blume)
    t('brille',28,30,14,15,lambda c:(c.line(el(0,0,9.6,10.6,0,32),2.),c.line(el(0,0,9.6,10.6,0,32),.95,H('ffc93a'))))
    t('nase',14,12,7,6,lambda c:c.ell(0,0,3.6,2.8,H('f0b8a0'),0,None,H('d08a78'),(-.4,.7)))
    t('backe',14,12,7,6,lambda c:c.ell(0,0,4.6,3.6,H('f08a8a'),0,0))
    RO=H('d8344e')
    t('mund0',30,14,15,7,lambda c:(c.line(q3((-7,2),(0,-4),(7,2)),2.1,RO),c.line(q3((-7,2),(0,-4),(7,2)),.7)))
    for st in(1,2,3):
        def m(c,st=st): w,h=[0,9,11,13][st],[0,6,8,11][st]; c.shape(el(0,1.4,w+2,h+2.6,0,20,pi,2*pi),RO,c.ink*.8); c.grin(0,0,w,h,5 if st>1 else 0,True,0)
        t(f'mund{st}',44,28,22,8,m)
    t('mundo',18,18,9,9,lambda c:(c.ell(0,0,5,5,RO,0,c.ink*.8),c.ell(0,0,2.8,2.8,H('6b1420'),0,0)))
    t('kelle',22,54,11,44,lambda c:(c.line([(0,2),(1.6,38)],2.6),c.line([(0,2),(1.6,38)],1.3,H('c98a4a')),c.ell(0,0,7.4,5.4,H('c98a4a'),0,None,H('8f5a2a'),(-1,1.4)),c.ell(0,1.2,5,2.6,H('9fd84e'),0,c.ink*.5)))
    t('duft',18,38,9,34,lambda c:[c.line(q3((0,0),(7,8),(0,15))+q3((0,15),(-7,22),(1,30)),w,k) for w,k in((2.4,INK),(1.3,CREAM))])
    t('herz',20,18,10,9,lambda c:c.shape(cat([(0,-7),(-7,0),(-6,5),(-2.6,5.6),(0,3),(2.6,5.6),(6,5),(7,0)],6),H('ff5f7e'),None,H('c43a5c'),(-1,1.2)))
    t('nadeln',44,30,22,23,lambda c:[(c.line([(s*2,-4),(-s*16,17)],1.5),c.line([(s*2,-4),(-s*16,17)],.65,H('fbf3e0')),c.ell(-s*16,17,2.2,2.2,TU,0,c.ink*.6)) for s in(-1,1)])
    def schal(c):
        c.shape([(-8,0),(8,0),(8,-7),(-8,-7)],BL,None,BLd,(-1.6,0)); [c.line([(x,-.6),(x-2,-3.4),(x,-6.4)],.45,WHITE) for x in(-5,-1,3,7)]
    t('schal',22,14,11,3,schal)
    saum(R,rand,lambda c:(c.shape(cat(um),I),c.shape(cat([(-34,40),(-32.6,32),(32.6,32),(34,40)],7),I),c.ell(0,39,31,7.4,I),[c.ell(s*37,23,5.6,6.8,I) for s in(-1,1)]),92,70,46,60)

# ---- Fonduetopf: flache Schale mit langem Stiel, Stövchen darunter, Schnurrbart, Gabeln stecken im Käse
def fondue(R,t,I,Id,Il,rand):
    um=[(-30,38),(-35,27),(-31,12),(-19,1),(0,-2),(19,1),(31,12),(35,27),(30,38)]; HO_,HOd=H('8f5326'),H('5a3216')
    def bauch(c):
        c.shape(cat(um),I,None,Id,(-4.4,4.6)); c.shape(cat([(-29,28),(-28,18),(-22,10),(-24,19),(-24,30)]),Il,0)
        c.shape(cat([(-34,41),(-33,35),(0,31),(33,35),(34,41),(0,37)],7),Il,None,I,(0,1.8))
    t('bauch',80,52,40,46,bauch); suds(t,42,31,7,72)
    tropfen(t,37,([(17,6)],[(-15,6),(20,9)],[(-21,8),(-10,5),(21,12)],[(-23,10),(-12,6),(9,6),(23,15)]),72)
    t('griff',14,16,7,8,lambda c:c.ell(0,0,3.4,3,HO_,0,None,HOd,(-.6,.8)))
    t('stiel',50,22,4,11,lambda c:(c.shape(cat([(-2,-4.6),(-2,4.6),(14,4),(32,6),(40,4),(41,0),(38,-3),(30,-3),(14,-4)],6),HO_,None,HOd,(0,2)),c.line(q3((5,1.6),(16,1),(29,2.6)),.7,H('c98a4a')),c.ell(36,1.4,1.7,1.7,INK,0,0)))
    t('nase',18,16,9,8,lambda c:c.ell(0,0,5.4,4.6,Il,0,None,I,(-.8,1)))
    def bart(c):
        for s in(-1,1): c.shape([(s*x,y) for x,y in q3((0,2.6),(8,4.4),(14,-1.6))+q3((14,-1.6),(20,-4),(20.6,3.4))+q3((20.6,3.4),(20,7.6),(16,5.4),10)+q3((16,5.4),(18.6,5.6),(18.2,2.6),8)+q3((18.2,2.6),(17,-.4),(13,2.6))[4:]+q3((13,2.6),(7,-6.4),(0,-2.4))],H('3a2230'),c.ink*.7)
    t('bart',50,22,25,12,bart)
    t('mund0',26,14,13,7,lambda c:c.line(q3((-5,0),(1,-3),(7,2)),1.2))
    for st in(1,2,3): t(f'mund{st}',44,28,22,6,lambda c,st=st:c.grin(0,0,[0,8,10,12][st],[0,6,8,11][st],5 if st>1 else 0,True,.08))
    t('brenner',30,16,15,9,lambda c:(c.shape(cat([(-9,3),(-7,-4),(7,-4),(9,3)],6),H('c9b48a'),None,H('8f7a54'),(-1.4,1.4)),c.ell(0,3.4,9,2.2,H('5a4636'),0,c.ink*.8)))
    for i,(a,b) in enumerate(((0,1.),(2.4,.92),(-2.4,1.06))): t(f'flamme{i}',22,28,11,25,lambda c,a=a,b=b:(c.shape(cat([(-6,1),(-7,7*b),(-2,12*b),(a,20*b),(3,12*b),(7,7*b),(6,1),(0,-1.4)],6),H('ff8a2e'),None),c.shape(cat([(-3,1),(-3.4,5),(a*.4,11*b),(3.4,5),(3,1)],6),H('ffe04a'),0)))
    t('knauf',16,20,8,10,lambda c:(c.shape(cat([(-3.6,-6),(-4.4,2),(0,6.4),(4.4,2),(3.6,-6)],6),WHITE,c.ink*.9,H('c8c0b4'),(-1,1.2)),c.ell(-1.4,2,1,1.6,WHITE,0,0)))
    t('happen',20,24,10,16,lambda c:(c.line([(0,0),(0,14)],1.1),c.shape(cat([(-5,-5),(-5.4,4),(5,5),(5.4,-4)],5),H('ffe9a8'),None,H('d8b058'),(-1.2,1.2))))
    t('stern',18,18,9,9,lambda c:c.shape(star(0,0,7,3,5,pi/2),H('ffe04a'),c.ink*.8))
    saum(R,rand,lambda c:(c.shape(cat(um),I),c.shape(cat([(-34,41),(-33,35),(33,35),(34,41)],7),I),c.ell(0,42,31,7,I)),92,68,46,58)

def pack(R,W=1024):
    pos={};x=y=h=0
    for n in sorted(R,key=lambda n:-R[n][0].height):
        b=R[n][0]
        if x+b.width+4>W: x=0;y+=h;h=0
        pos[n]=(x+2,y+2);x+=b.width+4;h=max(h,b.height+4)
    Hh=(y+h+3)//4*4; o=Image.new('RGBA',(W,Hh)); 
    for n in R: o.paste(R[n][0],pos[n])
    return o,pos
if __name__=='__main__':
    os.makedirs(Z,exist_ok=True); J={}
    for a in ARTEN:
        R=tiles(a); o,pos=pack(R); o.save(Z+a+'.png',optimize=True); print(a,o.size)
        J[a]={'groesse':o.size,'teile':{n:[pos[n][0],pos[n][1],R[n][0].width,R[n][0].height,R[n][1]*S,R[n][2]*S] for n in R}}
    json.dump(J,open(Z+'teile.json','w'),indent=0)

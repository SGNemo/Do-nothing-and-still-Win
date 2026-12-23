# Einzelteile des Kessels für scripts/kessel.gd. Ergebnis: stil/kessel/<art>.png und stil/kessel/teile.json
# Aufruf: PYTHONPATH=<Zeichenwerkstatt> python kesselteile.py <Projektordner>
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
    return R
def pack(R,W=1024):
    pos={};x=y=h=0
    for n in sorted(R,key=lambda n:-R[n][0].height):
        b=R[n][0]
        if x+b.width+4>W: x=0;y+=h;h=0
        pos[n]=(x+2,y+2);x+=b.width+4;h=max(h,b.height+4)
    Hh=(y+h+3)//4*4; o=Image.new('RGBA',(W,Hh)); 
    for n in R: o.paste(R[n][0],pos[n])
    return o,pos
os.makedirs(Z,exist_ok=True)
for a in ARTEN:
    R=tiles(a); o,pos=pack(R); o.save(Z+a+'.png')
json.dump({'groesse':o.size,'teile':{n:[pos[n][0],pos[n][1],R[n][0].width,R[n][0].height,R[n][1]*S,R[n][2]*S] for n in R}},open(Z+'teile.json','w'),indent=0)
print(o.size)

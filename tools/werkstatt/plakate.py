# Die beiden Filmplakate im Kino. python3 plakate.py <Ordner stil/>
import sys; ZIEL=sys.argv[1]
import western2 as W2, welten as V, figuren_alt as A, neu as Q
from neu import *
Wd,Hh=500,320
def fertig(c,name): b=c.out(); b=b.resize((Wd,Hh),Image.LANCZOS).convert('RGB'); b.save(ZIEL+'kino/plakat-%s.png'%name,optimize=True)
def feld(): c=T(Wd//2,Hh//2,Wd//4,Hh//2-14,1.4); c.dk=False; return c
def strahlen(c,x,y,n,f):
    for i in range(n): a=2*pi*i/n; c.shape([(x,y),(x+400*cos(a),y+400*sin(a)),(x+400*cos(a+pi/n),y+400*sin(a+pi/n))],f,0)
def an(c,f,x,y,s,an_='idle',u=.1,sx=1): c.push(x,y,0,s*sx,s); f(c,an_,u); c.pop()
# Western
c=feld(); c.shape([(-200,-60),(200,-60),(200,200),(-200,200)],H('f2a65a'),0); strahlen(c,20,46,14,H('f6bc6e')); c.ell(20,46,38,38,H('fbe3a0'),0,0)
c.shape([(-200,42),(-118,42),(-112,64),(-72,66),(-66,42),(-30,42),(-26,54),(4,55),(8,42),(200,42),(200,-60),(-200,-60)],H('b8674a'),.8); c.shape([(-200,30),(200,24),(200,-60),(-200,-60)],H('dba263'),.8)
c.line([(-200,-2),(200,-2)],1.2,H('6b4a3a')); c.line([(-200,3),(200,3)],1.2,H('6b4a3a'))
for x in range(-120,130,14): c.line([(x,-5),(x+4,6)],1.6,H('8a6040'))
c.push(-88,26,0,.8,.8); V.saeule(c,0); c.pop()
an(c,lambda c,a,u:V.lok(c,'move',u),-52,2,.62); an(c,W2.duellant,72,-4,.62,'idle',.3,-1); an(c,W2.pulverfass,10,-8,.62,'move',.1)
fertig(c,'western')
# Welt 1
c=feld(); c.shape([(-200,-60),(200,-60),(200,200),(-200,200)],H('5a4a78'),0); strahlen(c,0,60,14,H('66558a')); c.ell(-70,112,17,17,H('f6e8b8'),0,None,H('dcc88c'))
c.shape(cat([(-200,30),(-90,48),(0,34),(90,50),(200,30),(200,-80),(-200,-80)],8),H('4f7a4a'),.8); c.shape(cat([(-200,8),(-60,18),(60,12),(200,20),(200,-80),(-200,-80)],8),H('6fa055'),.8)
an(c,Q.koch,74,4,.8,'atk',.3,-1); an(c,Q.skelett,-78,0,.95,'move',.1); an(c,Q.schleim,-46,-8,.8,'idle',.1); an(c,Q.fass,34,-8,.8,'move',.6,-1)
c.push(-6,0,0,1.0,1.0); A.kessel(c,2,.1); c.pop()
fertig(c,'suppe')

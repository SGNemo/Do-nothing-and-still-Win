# Kleine Zeichen für Relikte, Ruhm und Schloss, je 40x40 Einheiten
import sys
from toon import *
Z=sys.argv[1]
GO,GD=H('ffd23c'),H('c98a14'); RO,RD=H('d8473f'),H('96292c'); PA,PD=H('fbf1d8'),H('d3c19a'); BL,BD=H('4aa8ff'),H('2a69b0'); SW=H('30283e')
def karte(c,x,y,r,col=PA,sd=PD): c.push(x,y,r); c.shape(cat([(-7,-10),(-7,10),(7,10),(7,-10)],3) if 0 else [(-7,-10),(-7,10),(7,10),(7,-10)],col,None,sd,(-1,1.4))
def karten(c):
    for i,(k,d) in enumerate(((BL,BD),(H('8ad24e'),H('4f9430')),(RO,RD))): a=.5-.5*i; karte(c,-8+8*i,0-abs(i-1)*1.5,a); c.ell(0,2,4,4,k,0,.8,d,(-.7,.9)); c.pop()
def neu(c):
    c.shape([(-15,-13),(-15,5),(15,5),(15,-13)],SW,None,H('1f1930'),(-1.4,2)); [c.line([(-10,-3-4*i),(10,-3-4*i)],.5,PA) for i in range(2)]
    c.push(-15,6,.32); c.shape([(0,0),(0,6),(31,6),(31,0)],PA); [c.shape([(3+9*i,0),(7+9*i,0),(10+9*i,6),(6+9*i,6)],SW,0) for i in range(3)]; c.shape([(0,0),(0,6),(31,6),(31,0)][:0] or [(0,0),(0,.1),(.1,0)],SW,0); c.pop()
def hunger(c):
    c.ell(0,0,15,15,PA,0,None,PD,(-1.5,2)); c.ell(0,0,9.6,9.6,PA,0,.5); c.eye(-3.6,1.5,2.8,(.2,.2)); c.eye(3.6,1.8,2.4,(-.2,.2)); c.grin(0,-3,4,3,2)
    c.push(-15,0,.12); c.line([(0,-13),(0,2)],1.6); c.line([(0,-13),(0,2)],.7,H('cfd6e6')); [c.line([(x,3),(x,11)],.8) for x in(-3,0,3)]; c.line([(-3,3),(3,3)],.9); c.pop()
def bereit(c):
    c.shape(cat([(-6,-5),(-6,5),(11,13),(11,-13)],3) if 0 else [(-6,-5),(-6,5),(11,13),(11,-13)],RO,None,RD,(-1.2,2)); c.ell(11,0,3.6,13,GO,0,None,GD); c.shape([(-14,-4.4),(-14,4.4),(-6,5),(-6,-5)],PA,None,PD); c.shape([(-9,-6),(-4,-7),(-6,-15),(-11,-14)],SW)
    [c.line([(16*cos(a)+2,16*sin(a)),(19.4*cos(a)+2,19*sin(a))],.9) for a in(-.35,0,.35)]
def gold(c):
    c.shape(cat([(-3,13),(3,13),(5,2),(13,-4),(11,-11),(0,-12),(-11,-11),(-13,-4),(-5,2)],6),GO,None,GD,(-1.6,2.4)); [c.ell(s*5,-8.6,2.6,1.7,INK,0,0) for s in(-1,1)]; c.ell(-2,6,1.4,3.4,H('fff3b0'),0,0); [c.shape(star(x,y,3.6,1.4,4,.4),H('fff3b0'),.6) for x,y in((-13,9),(13,10))]
def applaus(c):
    c.push(-6,-2,-.35); c.glove(0,0,10,.9,'offen'); c.pop(); c.push(8,-3,.5); c.glove(0,0,9,.8,'offen'); c.pop(); [c.line([(x,y),(x*1.25,y+4)],.9) for x,y in((-9,13),(0,14),(9,13))]
def boden(c):
    c.shape(cat([(-13,11),(-14,2),(-9,-8),(0,-10),(9,-8),(14,2),(13,11)],6),H('4a4a63'),None,H('30304a')); c.ell(0,11,14.4,3.6,H('7c7c9c'),0); c.ell(0,11.4,11,2.2,H('5fae3c'),0,.5); c.shape([(-12,-12),(-12,-6),(12,-6),(12,-12)],GO,None,GD,(-.8,1.2)); [c.ell(x,-9,1.1,1.1,GD,0,.4) for x in(-8,0,8)]
def kur(c):
    c.hose((10,4),(9,-6),16,1,1.6); c.shape(cat([(-12,7),(-11,-6),(-5,-11),(5,-11),(10,-6),(11,7)],6),PA,None,PD,(-1.4,2)); c.ell(-.5,7,11.6,3,H('8ad24e'),0); c.shape(cat([(-1,-7),(-6,-2),(-4,2),(-1,.4),(2,2),(4,-2)],6),RO,.7); [c.line(q3((x,11),(x-3,14),(x+1,18)),.8,H('7a9a7a')) for x in(-5,1,6)]
def snack(c):
    for x,y in((-7,7),(0,10),(7,7),(-3,5),(4,5),(-9,3),(9,3)): c.ell(x,y+1,4.4,4,H('fff2c4'),0,None,H('e8c878'),(-.8,1))
    c.shape([(-11,4),(11,4),(8,-14),(-8,-14)],PA,None,PD); [c.shape([(x,4),(x+4,4),(x*.73+2.6,-14),(x*.73,-14)],RO,.4) for x in(-9.6,-2,5.6)]
def druck(c): c.shape(star(0,0,18,9,9,.2),H('ff8a2e'),None,H('d8501c'),(-1,2)); c.shape(star(0,0,11,6,9,.5),GO,.6); c.ell(0,0,4,4,H('fff6c0'),0,0)
def ruhm(c): c.shape(star(0,-.5,17,8.4,5,pi/2),GO,None,GD,(-1.8,2.6)); c.eye(-3.4,1,2.5,(.2,0)); c.eye(3,1.3,2.1,(-.2,0)); c.grin(0,-3,3,2.4,0)
def schloss(c): 
    c.line([(-6.4,1)]+[(-6.4*cos(a),7+7*sin(a)) for a in np.linspace(0,pi,16)]+[(6.4,1)],2.8); c.line([(-6.4,1)]+[(-6.4*cos(a),7+7*sin(a)) for a in np.linspace(0,pi,16)]+[(6.4,1)],1.4,H('aab2c4')); c.shape([(-11,-13),(-11,3),(11,3),(11,-13)],H('8a93a8'),None,H('5e667c'),(-1.4,2)); c.ell(0,-4,2.6,2.6,INK,0,0); c.shape([(-1.4,-4),(1.4,-4),(2.2,-10),(-2.2,-10)],INK,0)
def haken(c): c.shape([(-15,0),(-10,5),(-4,-2),(10,13),(15,8),(-4,-12)],H('74e048'),1.2,H('3f9a26'),(-.8,1.4))
def frage(c): c.line(q3((-7,7),(-6,15),(1,14.4))+q3((1,14.4),(10,13),(6,4))+[(1,0),(0,-5)],4.2); c.line(q3((-7,7),(-6,15),(1,14.4))+q3((1,14.4),(10,13),(6,4))+[(1,0),(0,-5)],2.4,PA); c.ell(0,-12,3,3,PA)
for n in 'karten neu hunger bereit gold applaus boden kur snack druck ruhm schloss haken frage'.split():
    c=T(46,46,23,23,1.1); globals()[n](c); c.out().save(f'{Z}/z-{n}.png',optimize=True)

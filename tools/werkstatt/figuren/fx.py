# Effekte und Landschaft im selben Strich. Effekte sind grau gezeichnet und werden im Spiel je Seite eingefaerbt
from toon import *
A=(112,)*3; B=(182,)*3; W=(255,)*3
def wolke(c,x,y,r,a=B,b=A):
    if r>.6: c.ell(x,y,r,r*.92,a,0,None,b,(-r*.18,r*.2))
def explosion(c,u):
    if u<.25: k=30*(u/.25); c.shape(star(0,0,k,k*.55,9,.2),W); c.shape(star(0,0,k*.6,k*.34,9,.2),B,0); return
    v=(u-.25)/.75
    for i in range(9): a=2*pi*i/9+(.2 if i%2 else 0); r=12+18*ease(v*1.2); wolke(c,r*cos(a),r*.72*sin(a)+6*v,9.5*(1-v)**.7*(1.15 if i%2 else .85))
    if v<.55: wolke(c,0,2,15*(1-v*1.5))
def ring(c,u,W_=60,H_=20,n=14):
    e=ease(u**.7)
    for i in range(n): a=2*pi*i/n; wolke(c,W_*.9*e*cos(a),H_*.8*e*sin(a),5.2*(1-u)**.8*(1.2 if i%2 else .8),W if i%2 else B)
def pop(c,u):
    k=(.35+.9*ease(min(1,u*2.2)))*(1 if u<.55 else (1-u)/.45); c.shape(star(0,0,20*k,9*k,7,.3+u*.5),W); c.shape(star(0,0,11*k,5.6*k,7,.3+u*.5),B,0)
def schwung(c,u,R=34):
    a1=lerp(1.9,-1.5,ease(min(1,u*1.9))); a0=lerp(1.9,-1.2,ease(max(0,u*1.5-.45))); 
    if a0-a1<.08: return
    t=np.linspace(0,1,18); p=[(R*cos(lerp(a0,a1,q))-14,R*.8*sin(lerp(a0,a1,q))) for q in t]+[((R-11*sin(pi*q**.8))*cos(lerp(a0,a1,q))-14,(R-11*sin(pi*q**.8))*.8*sin(lerp(a0,a1,q))) for q in t[::-1]]
    c.shape(p,W,None,B,(-1.4,1.6))
def flamme(c,u):
    k=sin(pi*min(1,.18+u*.9))
    for x,h,s in((-10,24,1),(9,20,2),(0,36,0)):
        h=h*k*(1+.12*sin(u*22+s)); w=9*k
        if h>2: c.shape(cat([(x-w*.8,-24),(x-w,-24+h*.35),(x-w*.35+2*sin(u*18+s),-24+h*.75),(x+1.5*sin(u*20+s),-24+h),(x+w*.5,-24+h*.6),(x+w,-24+h*.3),(x+w*.7,-24)]),B,None,A,(-1.6,1.2)); c.shape(cat([(x-w*.4,-23),(x-w*.4,-24+h*.3),(x,-24+h*.55),(x+w*.45,-24+h*.25),(x+w*.35,-23)]),W,0)
def zacken(c,u):
    for i in range(6):
        x=-44+i*17.5; k=sin(pi*min(1,max(0,u*1.5-i*.06))); h=[13,20,27,31,22,14][i]*k
        if h>1.5: c.shape([(x-7,-20),(x-3+i-2,-20+h),(x+7,-20)],B,None,A,(-2.6,0))
def auftritt(c,u):
    if u<.5: v=u/.5; c.ell(0,-44,18*ease(v),6*ease(v),B); c.ell(0,-44,11*ease(v),3.4*ease(v),A,0,0)
    k=1-abs(u*2-1)
    for i in range(3): x=(-10,0,11)[i]; h=(24,40,28)[i]*k; c.shape(cat([(x-3,-44),(x-1.6,-44+h*.6),(x,-44+h),(x+1.6,-44+h*.6),(x+3,-44)]),W if i==1 else B)
    if u>.45: v=(u-.45)/.55; [wolke(c,(14+12*v)*cos(a),-42+(7+6*v)*sin(a),6*(1-v)) for a in np.linspace(0,2*pi,8)[:-1]]
def kraft(c,u):
    for i in range(6): a=2*pi*i/6+u*5; r=22*(1-abs(2*u-1)*.4); k=6*sin(pi*u); c.shape(star(r*cos(a),r*sin(a),k,k*.45,5,u*6),W)
FX={'small-explosion':(explosion,96,84,12),'blink-out':(auftritt,64,104,12),'ground-slam':(lambda c,u:ring(c,u),136,56,12),'roar-wave':(lambda c,u:ring(c,u,60,34,16),136,86,12),'frost-nova':(lambda c,u:ring(c,u,62,36,22),140,90,16),
 'parry':(pop,56,56,8),'lightning-impact':(pop,56,56,8),'scythe-reap':(schwung,96,72,11),'quickdraw-slash':(lambda c,u:schwung(c,u,28),96,64,10),'burning-aura':(flamme,56,64,14),'earth-spike':(zacken,128,60,14),'power-up-aura':(kraft,72,72,14)}
# ---------- Landschaft: matte Farben, damit Figuren vorne stehen
D1,D2=H('4c5560'),H('38404c'); G1,G2=H('6d7a80'),H('525d66'); HO,HD=H('6f5f58'),H('524640'); GR,GD=H('4f6a5a'),H('3c5348')
def baum(c,s):
    g=np.random.RandomState(s); m=1 if s==0 else -1
    def ast(x,y,a,l,w,d):
        x2,y2=x+l*cos(a),y+l*sin(a); p=q3((x,y),(x+l*.6*cos(a+.5*m),y+l*.6*sin(a+.5*m)),(x2,y2),10); P.append((p,w))
        if d:
            for q in(-1,1): ast(x2,y2,a+q*g.uniform(.4,.85),l*g.uniform(.55,.75),w*.6,d-1)
        else: P.append((el(x2,y2+1,2,2,0,10,0,5),w*.8))
    P=[]; ast(0,24,pi/2-.2*m,20,3.4,2)
    for p,w in P: c.line(p,w+c.ink)
    c.shape(cat([(-9,0),(-5,8),(-5,26),(4,27),(5,9),(11,0),(3,2),(-3,2)]),HO,None,HD,(-1.8,1))
    for p,w in P: c.line(p,w,HO)
    for q in(-1,1): c.ell(.6+q*2.5,17,1.5,2.4,INK,0,0)
    c.ell(.6,10.5,2.2,2.8,INK,0,0)
def grab(c,s):
    if s==0: c.push(0,0,-.1); c.shape([(-10,0),(-10,19)]+[(-10*cos(q),19+9*sin(q)) for q in np.linspace(0,pi,14)]+[(10,0)],G1,None,G2,(-3,2.4)); c.line([(0,9),(0,23)],1.2,D2); c.line([(-4,18.5),(4,18.5)],1.2,D2); c.pop()
    else: c.push(0,0,.16); c.shape([(-2.6,0),(-2.6,17),(-10,17),(-10,22),(-2.6,22),(-2.6,31),(2.6,31),(2.6,22),(10,22),(10,17),(2.6,17),(2.6,0)],G1,None,G2,(-1.4,1.4)); c.pop()
    c.shape(cat([(-15,-2),(-11,3),(-7,1),(-3,4),(2,1),(7,3.4),(12,1),(15,-2),(0,-4)]),GR,None,GD,(0,1.4))
def knochen(c,s): 
    c.push(0,5,.2); [c.ell(x,y,4,4,G1,0,None,G2,(-1,1)) for x,y in((-14,2.6),(-14,-2.6),(14,2.6),(14,-2.6))]; c.shape([(-14,-2.4),(14,-2.4),(14,2.4),(-14,2.4)],G1); c.shape([(-15.5,-2.2),(15.5,-2.2),(15.5,2.2),(-15.5,2.2)],G1,0); c.pop()
def zaun(c,s):
    for h in(8,18): c.shape([(-32,h-1.8),(30,h-.4),(30,h+3),(-32,h+1.8)],HO,None,HD,(0,1.2))
    for i in range(5): c.push(-26+i*13,0,(.05,-.08,.04,-.12,.1)[i]); c.shape([(-3.4,0),(-3.4,24),(0,29),(3.4,24),(3.4,0)],HO,None,HD,(-1.6,1)); c.pop()
def fels(c,s): c.shape(cat([(-18,-1),(-15,10),(-6,15 if s else 20),(6,13 if s else 17),(15,8),(19,-1),(0,-3)],6),D1 if 0 else G1,None,G2,(-4,3.4)); c.line([(-5,9),(-1,6),(-2,3)],.5); c.shape(cat([(10,-2),(13,5),(20,5),(24,-1),(17,-3)]),G1,None,G2,(-1.6,1.4))
def busch(c,s): c.shape(cat([(-15,-1),(-16,6),(-9,9),(-6,14),(2,12),(8,15),(12,8),(17,6),(15,-1),(0,-3)]),GR,None,GD,(-2.6,2.6)); [c.ell(x,y,1.8,1.8,H('a06a6a'),0,c.ink*.6) for x,y in((-8,4),(3,7),(10,3))]
PR={'tree':(baum,0,110,92),'tree2':(baum,3,110,92),'grave':(grab,0,40,40),'grave2':(grab,1,40,46),'bones':(knochen,0,50,28),'fence':(zaun,0,78,42),'rock1':(fels,0,60,34),'rock2':(busch,0,50,30)}
if __name__=='__main__':
    m=json.load(open('t/meta.json'))
    for n,(f,w,h,k) in FX.items():
        o=Image.new('RGBA',(w*S*8,h*S*((k+7)//8)))
        for i in range(k): c=T(w,h,w/2,h/2,1.2); f(c,(i+.5)/k); o.paste(c.out(),((i%8)*w*S,(i//8)*h*S))
        o.save(f't/fx_{n}.png'); m['fx_'+n]={'w':w,'h':h,'cols':8,'n':k}
    for n,(f,s,w,h) in PR.items(): c=T(w,h,w/2,h-6,1.); f(c,s); c.out().save(f't/prop_{n}.png')
    Image.fromarray(np.dstack([np.zeros((64,128,3),'u1'),np.clip((1-np.hypot(*np.meshgrid(np.linspace(-1,1,128),np.linspace(-1,1,64))))*14,0,1)*255]).astype('u1')).save('t/blob.png')
    json.dump(m,open('t/meta.json','w'))

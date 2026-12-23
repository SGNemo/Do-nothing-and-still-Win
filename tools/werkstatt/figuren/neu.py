# Runde 6: albernere Truppen in kraeftigen Farben, Gegner nur in Schwarz, Grau, Weiss mit roten Augen
from toon import *
from figuren_alt import *
import figuren_alt as A
RED=H('ff2f1e')
def nase(c,x,y,a,b,col,sh): c.ell(x,y,a,b,col,0,c.ink*.8,sh,(-.7,.8)); c.ell(x+a*.3,y+b*.35,a*.25,b*.2,WHITE,0,0)
def augen(c,x,y,d,r1,r2,g,look=(.25,0),h=1.3):
    # ein grosses und ein kleines Auge, die in verschiedene Richtungen schauen
    w=.22*sin(g.w*2); c.eye(x-d,y,r1,(look[0]+w,look[1]+w),g.eye,h); c.eye(x+d,y+.6,r2,(look[0]-w-.15,look[1]-w),g.eye,h)
def skelett(c,an,u):
    # Klappergestell in Herzchen-Unterhose, Topfdeckel als Schild, der Kopf huepft vom Hals
    g=G(an,u,11,9,3.4); hip=14; bone=H('fff0b4'); bd=H('dcb862'); k=g.k
    sch=(-3,hip+12+g.y); hl=(-13+3*g.arm,hip+7+g.y); c.hose(sch,hl,14,-1,1.3,bone)
    c.ell(hl[0]-1,hl[1],8,8.6,H('4f9be8'),0,None,H('2f6cb4')); c.ell(hl[0]-1,hl[1],2.4,2.6,H('ffd23c'),0,c.ink*.7)
    legs(c,g,hip,16,1.3,4.4,H('e0483a'),H('9c2820')); g.body(c,hip); c.line([(0,2),(0,14)],1.5,INK)
    for i,r in enumerate((5.6,6.4)): c.shape(cat([(-r,8+i*3.8),(0,6.8+i*3.8),(r,8+i*3.8),(r*.9,9.8+i*3.8),(0,8.9+i*3.8),(-r*.9,9.8+i*3.8)]),bone,c.ink*.75)
    c.shape(cat([(-7.4,5.4),(7.4,5.4),(8.4,-3.4),(2,-3.6),(0,-.6),(-2,-3.6),(-8.4,-3.4)],5),WHITE,None,H('d9cfe0'),(-1.2,1))
    for x,y in((-4.4,1.6),(4,2.2)): c.shape(cat([(x,y-2),(x-2,y+.5),(x-1,y+1.6),(x,y+.8),(x+1,y+1.6),(x+2,y+.5)],4),H('f0452e'),0)
    hop=abs(3.4*sin(g.w)) if an=='move' else 1.2+1.2*sin(g.w*2) if an=='idle' else 5*max(-k,0) if an=='atk' else 0
    c.push(0,20+hop,.16*sin(g.w)-.1*k,1.13,1.13); c.shape(cat([(-9,5),(-7,12),(1,14.4),(9,11),(10.6,4),(8,-1.6),(7,-6),(-1,-6),(-3.6,-1.4),(-8,0)]),bone,None,bd,(-1.4,1.8))
    augen(c,2.8,5.4,4.1,4,2.9,g); auf=2.4*(.5+.5*sin(g.w*2))+3*max(k,0)
    c.shape(cat([(-2.6,-4.4-auf),(-2,-1.8-auf*.4),(7.4,-1.8-auf*.4),(8,-4.4-auf),(6,-8-auf),(-1,-8-auf)],5),bone,None,bd,(-.8,1)); [c.line([(q,-2.6-auf*.6),(q,-5-auf)],.4) for q in(0,2.6,5.2)]; c.pop(); c.pop()
    a=(6+k,hip+10+g.y); q=.75-k*1.4 if an=='atk' else .75+.3*g.arm; h=(a[0]+(15+6*max(k,0))*cos(q-.5),a[1]+(12+6*max(k,0))*sin(q-.5)); c.hose(a,h,15,-1,1.3,bone)
    c.push(h[0],h[1],q); c.shape([(2,-1.9),(20,-2.8),(26,1.2),(20,3),(2,1.9)],H('eaf2f8'),None,H('a7b9cc'),(0,1.5)); c.shape([(0,-4.8),(2.8,-4.8),(2.8,4.8),(0,4.8)],H('ffb52e')); c.pop(); c.glove(h[0],h[1],4,q)
def schleim(c,an,u):
    g=G(an,u); w=g.w; y=0; q=1
    if an=='move': y=17*max(0,sin(w)); q=1+.28*max(0,sin(w))-.38*max(0,-sin(w))
    if an=='atk': q=1+.6*ease(u*1.2)+.05*sin(u*50)
    if an=='idle': q=1+.1*sin(w*2)
    if an=='hit': q=g.sy
    if an=='die': return puff(c,u,26,14,H('dff06a'),H('a9c42e'))
    W=(1/q**.6 if an!='atk' else q**.8); G1=H('cdee2e'); G2=H('8cb414'); sw=2.4*sin(w)
    c.push(0,y,0,W,q)
    c.shape(cat([(-19,1),(-21,9),(-15,20),(-4,26),(7,26),(17,19),(22,9),(20,1),(12,-1),(6,1.4),(-2,-1),(-9,1.4),(-15,-1)]),G1,None,G2,(-3,3.4)); c.shape(cat([(-14,17),(-8,22.5),(-6,21),(-12,14)]),H('f6ffb4'),0)
    if an=='atk': c.grin(4,9,11,7.5,5)
    else: c.grin(4,9.4,10,6.5,2); c.shape(cat([(3,5.4),(9,5.6),(13+sw,-1-abs(sw)*.6),(9.6+sw*1.3,-4.6-abs(sw)*.5),(5+sw*.6,-1.6)]),H('ff7a8c'),c.ink*.8,H('d04a64'),(-.8,.8)); c.line([(6.6,4),(8.6+sw*.8,-1.6)],.35,H('d04a64'))
    augen(c,4.6,17.6,6.6,6.4,4.2,g,(.1,.1),1.15)
    c.shape(cat([(-7,24.6),(-6.5,31),(0,33),(6.5,31),(7,24.6),(0,23.2)]),H('3b3b50'),None,H('26263a'),(-1,1.2)); c.pop()
    t=(0,y+32*q); c.line(q3(t,(1+3*sin(w),t[1]+5),(6,t[1]+7)),.95,H('d8b070'))
    r=3.8+1.2*sin(u*40)+(3*u if an=='atk' else 0); c.shape(star(6.4,t[1]+7.4,r*1.5,r*.6,7,u*8),H('ffe04a'),c.ink*.8)
def golem(c,an,u):
    # dicker Brocken aus Sandstein auf viel zu kleinen Beinen, Zahnluecke, Vogelnest-Moos
    g=G(an,u,7,6,2.6); w=g.w; st=H('f09a44'); sd=H('b8621e'); k=g.k; hip=9; bew=H('4fc04a'); wb=.10*sin(w) if an=='move' else 0
    def faust(i):
        s=(-1,1)[i]; sch=(s*20,hip+22+g.y); h=(s*29+7*s*sin(w)*(an=='move')*s,hip+4+5*cos(w+i*pi)*(an=='move')+g.y*.5)
        if an=='atk': h=(lerp(s*27,s*8,min(1,abs(k)))+(24*k if k>0 else 0),lerp(hip+2,hip+58,-k) if k<0 else lerp(hip+2,6,min(k,1)))
        c.hose(sch,h,25 if an!='atk' else 36,s,2.4); c.shape(cat([(h[0]-9.5,h[1]-6),(h[0]-10.5,h[1]+4),(h[0]-3,h[1]+10.5),(h[0]+8,h[1]+9),(h[0]+11,h[1]),(h[0]+7.5,h[1]-8),(h[0]-2,h[1]-9)],5),st,None,sd,(-1.6,2.2)); [c.line([(h[0]+q,h[1]-1.5),(h[0]+q+.6,h[1]-5.5)],.45) for q in(-2.5,1.5,5.2)]
    faust(0); legs(c,g,hip,10,2.2,4.6,H('4f74d8'),H('2f4a9c'),7)
    c.push(0,hip+g.y,g.lean+wb,g.sx,g.sy); c.shape(cat([(-20,3),(-25,17),(-19,33),(-4,39),(13,38),(24,28),(24,10),(15,-1),(-8,-2)],7),st,None,sd,(-3.6,4))
    c.shape(cat([(-21,27),(-15,37),(0,42),(14,39),(22,30),(14,32),(8,28.5),(1,33.5),(-6,29),(-13,32.5)]),bew,None,H('2f8a3a'),(-.8,1.4))
    c.line([(-17,12),(-13,15),(-14.5,19)],.5); c.line([(17,4),(13,7)],.5)
    bl=(-1.4+2.4*sin(w*2),49); c.line(q3((-1,41),(-3,44),(bl[0],bl[1]-3),6),.8,H('2f8a3a'))
    for q in range(5): c.ell(bl[0]+3.6*cos(q*1.257+w),bl[1]+3.6*sin(q*1.257+w),2.3,2.3,H('ffb0d8'),0,c.ink*.6)
    c.ell(bl[0],bl[1],2,2,H('ffd83c'),0,c.ink*.6)
    c.grin(5,8.4,11,6+3*max(k,0),0); [c.shape([(q-2,8.4),(q+2,8.4),(q+1.7,5),(q-1.7,5)],WHITE,c.ink*.5) for q in(0,9.6)]
    augen(c,4,20.6,5.2,3.2,4.6,g,(.2,.05),1.2); nase(c,5,14,5,4,H('ffb86a'),sd); c.shape(cat([(-6,27.6),(4,28.6),(14,27.4),(14,30),(4,31.2),(-6,30.4)],4),INK,0); c.pop(); faust(1)
def kraehe(c,x,y,f,s,rot,an,look,i):
    # mit Fliegerbrille und wehendem Schal
    B=H('3f6bff'); D=H('2440b4'); k=sin(f); c.push(x,y,rot,s,s); S1=H('ffd23c')
    c.shape(cat([(-1,3),(-9,5+12*k),(-15,2+15*k),(-8,1+3*k)]),D); c.shape([(-9,1),(-19,5),(-17,0),(-20,-4),(-8,-3)],D)
    c.shape(cat([(3,0),(-7,1.5+2*sin(f+1)),(-16,-3+3*sin(f)),(-15,-7+3*sin(f)),(-6,-3),(4,-3)]),S1,None,H('d08e14'),(0,1.4))
    c.shape(cat([(-10,0),(-5,6),(4,8.6),(11,6.6),(12,0),(5,-5.5),(-4,-5.5)]),B,None,D,(-1.2,1.6)); c.shape(cat([(3,-5),(9,-3.4),(12.6,0),(10.6,2),(6,-1),(1.6,-2.4)]),S1,None)
    o=4 if an=='atk' else 1.8+1.8*max(0,sin(f)); c.shape([(11,5.4),(24,3),(11,1.6)],H('ff9a2e')); c.shape([(11,1.6),(20,1.6-o),(10,-1.4-o*.4)],H('d86a14'))
    m='kreuz' if an in('hit','die') else 'auf'; c.line([(-4,8),(12,9)],1.1,H('6b4a2a'))
    for q,r in((4.6,4.4),(10.6,3.5)): c.ell(q,8.4,r+1,r*1.1+1,H('8a5a30')); c.eye(q,8.4,r-.2,(look[0]*(1 if q<5 else -1),look[1]),m,1.08)
    c.shape(cat([(2,4),(-4,6+13*k),(-11,4+18*k),(-13,1+13*k),(-10,1+7*k),(-7,-1)]),B,None,D,(-.6,1.2))
    for q in(-3,2): c.line([(q,-5),(q-2+2*k,-10),(q+1+2*k,-10.6)],.7,H('ff9a2e'))
    c.pop()
def kraehen(c,an,u):
    w=2*pi*u
    if an=='die' and u>.3: return puff(c,(u-.3)/.7,24,26,H('a9bcff'),H('6a82e0'))
    for i,(x,y) in enumerate(((-21,37),(11,53),(17,20))):
        px,py,r=x+3*cos(w+i*2),y+5*sin(w+i*2),.2*sin(w+i)
        if an=='atk': k=key((u-i*.06)%1.0001,(0,0),(.35,-.35),(.68,1),(1,0)); px+=30*k; py-=13*max(k,0); r=-.5*k
        if an in('hit','die'): r=.7*sin(u*9+i); py-=4*sin(pi*min(1,u))
        kraehe(c,px,py,w*2+i*1.7,[1,.92,1.08][i],r,an,[(.4,0),(.5,-.4),(.1,.4)][i],i)
def geist(c,an,u):
    # rosa Bettlaken, darunter schauen Beine in Ringelsocken hervor
    g=G(an,u,11,9,3.4); w=g.w; k=g.k; hip=13; Wd=H('e07ab4'); W1=H('ffbfe0'); y=9+g.y; lean=(.3 if an=='move' else .1)+.5*max(k,0)-.3*max(-k,0); H0=41*(g.sy if an!='idle' else 1+.05*sin(w*2))
    for i in(0,1):
        f=g.f[i]; a=((-4,4)[i],hip+g.y); b=(f[0]+(-1,1)[i],f[1]+3); c.hose(a,b,15,1,1.7,WHITE); m=((a[0]*.35+b[0]*.65),(a[1]*.35+b[1]*.65)); c.ell((a[0]+b[0])/2+2.4,(a[1]+b[1])/2,2.1,1,H('3f6bff'),0,0); c.shoe(b[0],f[1],f[2],4.6,H('3f6bff'),H('2440b4'))
    bot=[(-15-8*lean+v*31,y+(0 if i%2 else 5)+2.2*sin(w*2+i)) for i,v in enumerate(np.linspace(0,1,7))]
    L=[(-13-5*lean,y+14),(-11+2*lean,y+H0*.7),(-5+8*lean,y+H0)]; R=[(8+8*lean,y+H0),(14+5*lean,y+H0*.72),(16-2*lean,y+14)]
    def hand(i):
        zz=6*sin(w+i*pi); a=(13+3*lean-19*i,y+17); h=(28+7*lean+13*max(k,0)-(49+4*lean+4*max(k,0) if i else 0),y+24+zz+10*max(-k,0)-9*max(k,0)); c.hose(a,h,16+9*max(k,0),-1 if not i else 1,1.6); c.glove(h[0],h[1],4.8,1.1 if not i else 2,'offen')
    hand(1); c.shape(cat(L+[(2+8.5*lean,y+H0+5)]+R+bot[::-1],7),W1,None,Wd,(-3,2.6)); c.shape([(-8,y+9),(-1,y+8),(0,y+15),(-7,y+16)],H('ffe04a'),c.ink*.6); [c.line([(-8.6+q,y+17.4),(-7.4+q,y+15)],.4) for q in(2,5)]
    ex=6+7*lean; ey=y+H0*.74; augen(c,ex,ey,5.6,5.4,3.9,g,(.2,-.1),1.35)
    o=max(k,0); c.ell(ex+1,ey-13,4.6+2*o,5+3*o,H('6b1420'),0,c.ink*.8); c.ell(ex+.8,ey-15.4-1.5*o,2.8,2,H('ff7a8c'),0,0); hand(0)
def teufel(c,an,u):
    # Flammenkerl mit Riesenschnurrbart und gepunkteter Unterhose
    g=G(an,u,10,8,3.2); w=g.w; k=g.k; hip=12; F1=H('ffd21e'); F2=H('ec9410'); F3=H('fff59a')
    c.line(cat([(-6,hip+3+g.y),(-16,hip+1),(-22,hip+10+3*sin(w)),(-18,hip+15)],8)[:24],1.1); c.shape([(-22,hip+13+3*sin(w)),(-13,hip+16+3*sin(w)),(-19,hip+21+3*sin(w))],F1)
    a0=(-5,hip+12+g.y); h0=(-15-5*g.arm,hip+6+g.y); c.hose(a0,h0,15,-1,1.6); c.glove(h0[0],h0[1],4.3,-1.2)
    legs(c,g,hip,13,1.7,4.6,H('4fae5a'),H('2f7a3c')); g.body(c,hip); fl=lambda q:3.6*sin(w*2+q*1.9)
    c.shape(cat([(-12,1),(-15,11),(-14,22),(-15,31+fl(0)),(-7,30),(-5,43+fl(1)),(1,34),(5,47+fl(2)),(9,33),(14,38+fl(3)),(14,24),(15,11),(12,1),(0,-3)],7),F1,None,F2,(-2.6,2))
    c.shape(cat([(-13.4,6),(0,4),(13.6,6),(12,0),(4,-3.4),(0,-1.6),(-4,-3.4),(-12,0)],5),H('4f9be8'),c.ink*.9,H('2f6cb4'),(-1,1)); [c.ell(x_,y_,1.1,1.1,WHITE,0,0) for x_,y_ in((-8,2.6),(-2,1),(4,2),(9.4,2.6))]
    for s in(-1,1): c.shape(cat([(1+s*8,28),(1+s*14,30),(1+s*16,40),(1+s*11,34),(1+s*6,32)]),CREAM,None,H('cdb98a'),(-.5,1))
    augen(c,3,23,5.2,5,3.7,g,(.28,0),1.25); [c.brow(3+s*5.6,31,3.4,.45*s,1.) for s in(-1,1)]
    c.grin(3,11.6,6,2.6+4*max(k,0),3); zz=1.8*sin(w*2)
    for s in(-1,1): c.shape(cat([(3,15.4),(3+s*7,16.6),(3+s*14,14+zz),(3+s*19,20+zz),(3+s*15.6,20.4+zz),(3+s*13,17+zz),(3+s*7,11.4),(3,12.6)]),H('8a3f1c'),c.ink*.8)
    nase(c,3.6,16.6,3.8,3.2,H('ff8a5a'),H('d05a2a')); c.pop()
    a=(9+2*k,hip+9+g.y); q=.0-.5*k if an=='atk' else -.05+.2*g.arm; h=(a[0]+(13+9*max(k,0))*cos(q),a[1]+(13+9*max(k,0))*sin(q)); c.hose(a,h,16,-1,1.6)
    r=1+(1.*max(k,0)); c.push(h[0]+3,h[1]+3,0,r,r); c.shape(cat([(-4,0),(-5.5,5),(-3,9),(-2,15+fl(4)),(1.5,10),(4,13+fl(5)),(5.5,5),(4,0),(0,-2)]),H('ff9a2e'),None,H('e0601a'),(-1,.8)); c.shape(cat([(-2,1),(-2,5),(0,8),(2.4,5),(2,1)]),F3,0); c.pop(); c.glove(h[0],h[1],4.4,.6,'offen')
def pilz(c,an,u):
    # der Hut ist viel zu gross und rutscht ueber die Augen
    g=G(an,u,9,8,3); w=g.w; k=g.k; hip=8; P=H('f0402c'); Pd=H('ac2018')
    a=(-6,hip+9+g.y); h=(-14-4*g.arm+(22*max(k,0)),hip+7+g.y+8*max(-k,0)); c.hose(a,h,12,-1,1.5); c.glove(h[0],h[1],4.4,-.8)
    legs(c,g,hip,9,1.6,4.2,H('3fa89a'),H('256e68')); g.body(c,hip); c.shape(cat([(-8,0),(-9.4,8),(-7,17),(7,17),(10.4,8),(9,0),(0,-2)]),H('fff0cc'),None,H('e0b878'),(-1.8,1.6))
    c.grin(3.4,4.4,5.6,3.6+2.4*max(k,0),0); [c.shape([(3.4+s*1.5-1.4,4.4),(3.4+s*1.5+1.4,4.4),(3.4+s*1.5+1.2,1.6),(3.4+s*1.5-1.2,1.6)],WHITE,c.ink*.45) for s in(-1,1)]
    augen(c,3,11.4,4.2,3.9,3,g,(.3,-.2),1.2); nase(c,4.4,7.4,3.2,2.6,H('ff9aa0'),H('d8606c'))
    t=.2*sin(w*2+.6)-.12*k; q=1.6*abs(sin(w)) if an=='move' else 0; c.push(-2,17.6+q*2,t+.08)
    c.shape(cat([(-23,-3),(-21,8),(-11,18),(2,21),(15,17),(24,7),(24,-3),(11,-3),(-9,-3)]),P,None,Pd,(-3,2.8)); [c.ell(a,b,r,r*.8,WHITE,0,c.ink*.55) for a,b,r in((-12,8,4.2),(1,14.6,4.6),(14,7.4,4),(1,3,2.6))]; c.pop(); c.pop()
    a=(8,hip+9+g.y); h=(20+4*g.arm+13*max(k,0)-2*max(-k,0),hip+5+g.y+4*max(k,0)+9*max(-k,0)); c.hose(a,h,12+7*max(k,0),-1,1.5); c.glove(h[0],h[1],4.4+2.6*max(k,0),.2)
def irrlicht(c,an,u):
    g=G('idle',u); g.w=w=2*pi*u; y=18+4.5*sin(w); F1=H('24e0f0'); F2=H('0f90b8'); f=lambda q:3.4*sin(w*2+q*2); k=key(u,(0,0),(.45,-1),(.7,1),(1,0)) if an=='atk' else 0; g.eye='kreuz' if an=='hit' else 'auf'
    if an=='die': return puff(c,u,16,18,H('c8fbff'),H('6fd2de'))
    c.push(0,y,-.1*k+.12*sin(w),1-.12*k,1+.15*k); c.shape(cat([(-10,-3),(-12,5),(-10,13),(-12,21+f(0)),(-4,17),(0,31+f(1)),(5,17),(11,23+f(2)),(10,12),(12,5),(9,-4),(0,-7)],7),F1,None,F2,(-2.2,1.6)); c.shape(cat([(-6,-2),(-7,4),(0,9),(8,4),(6,-2),(0,-4)]),H('d6fcff'),0)
    c.grin(2.4,1,6.4,4.4+2*max(k,0),2); augen(c,2,10,4.6,4.4,3.2,g,(.25,0),1.25); nase(c,3.4,4.4,3,2.5,H('ff9a5a'),H('d8662a')); c.pop()
    for s in(-1,1): h=(s*(17+2*sin(w+s))+4*max(k,0),y+6+6*sin(w*2+s*1.6)+9*max(k,0)); c.glove(h[0],h[1],4.2,.6*s+.4*sin(w*2),'offen')
def diener(c,an,u):
    # rennt mit wedelnden Armen, Hasenzaehne
    g=G(an,u,7,6,2.6); w=g.w; k=g.k; hip=5; A1=H('74e048'); B=H('3c9c34')
    for s in(-1,1):
        q=(2.2+.5*sin(w*2+s)) if an in('move','atk') else 3.6; a=(s*5,hip+8+g.y); L=8; h=(a[0]+s*4.6+1.2*sin(w*3+s),a[1]+(6.4 if an in('move','atk') else -4)+1.5*cos(w*3)); c.line([a,h],.9); c.ell(h[0],h[1],2.1,2.1,WHITE,0,c.ink*.7)
    legs(c,g,hip,7,1.4,3.2,H('e07a2a'),H('9c4c14'),2.4); g.body(c,hip); c.shape(cat([(-7,2),(-7.8,8),(-4,14),(-5,21+2.4*sin(w*2)),(2,16.5),(7.2,10),(7.8,4),(4,-1),(-3,-1)]),A1,None,B,(-1.6,1.4))
    c.eye(-.4,9.6,3.3,(.3,.1),g.eye,1.25); c.eye(5.6,9.6,2.4,(0,0),g.eye,1.25)
    c.grin(3,4.6,3.6,2.8,0,False); c.shape([(1.6,4.6),(4.6,4.6),(4.4,2.2),(1.8,2.2)],WHITE,c.ink*.45); c.pop()
# ---------- Gegner: Stummfilm. Koerper fast schwarz, Gesicht weiss, rote Augen
K1=H('2c2830'); K0=H('151217'); M1=H('8c8890'); M2=H('5e5a64'); L1=H('e9e5df'); L2=H('a9a5a6')
def boese(c,x,y,r,g,s,look=(.3,-.05)):
    # rotes Auge, oben von einer schraegen Braue abgeschnitten
    if g.eye=='kreuz': return c.eye(x,y,r,look,'kreuz')
    c.ell(x,y,r,r*1.15,WHITE,0,c.ink*.75); c.ell(x+look[0]*r,y+look[1]*r,r*.56,r*.66,RED,0,0); c.ell(x+look[0]*r+.1,y+look[1]*r,r*.22,r*.3,INK,0,0)
    c.shape([(x-r*1.12,y+r*(.62-.5*s)),(x+r*1.12,y+r*(.62+.5*s)),(x+r*.9,y+r*1.42),(x-r*.9,y+r*1.42)],K1 if c.dk else L1,0); c.line([(x-r*1.15,y+r*(.62-.5*s)),(x+r*1.15,y+r*(.62+.5*s))],.95 if not c.dk else 1.1,INK if not c.dk else L1)
def zaehne(c,x,y,w,h,n=4):
    c.shape(cat([(x-w,y+1.2),(x,y),(x+w,y+1.8),(x+w*.7,y-h),(x-w*.6,y-h)],5),WHITE,c.ink*.75); [c.line([(q,y+.6),(q,y-h)],.4) for q in np.linspace(x-w*.6,x+w*.65,n)]; c.line([(x-w*.75,y-h*.45),(x+w*.8,y-h*.4)],.4)
def tinte(c,an,u):
    g=G(an,u,9,6,3); w=g.w; k=g.k; hip=9; c.dk=False
    a=(-5,hip+10+g.y); h=(-12-4*g.arm,hip+8+g.y); c.hose(a,h,12,-1,1.5); c.glove(h[0],h[1],3.2,-1)
    legs(c,g,hip,11,1.6,3.6,M2,K1); g.body(c,hip); c.shape(cat([(-7.4,0),(-8.4,8),(0,12),(8.4,8),(7.4,0),(0,-2)]),K1,None,K0,(-1.4,1)); hy=18
    for s in(-1,1): c.shape(cat([(s*4,hy+7),(s*8,hy+9),(s*14,hy+17),(s*11,hy+6),(s*8,hy+3)],5),K1)
    c.shape(cat([(-11,hy+1),(-8,hy+9),(0,hy+11.4),(9,hy+9),(12,hy+1),(6,hy-8),(-5,hy-8)]),K1,None,K0,(-2,2))
    c.shape(cat([(-6,hy+1),(-5,hy+6),(0,hy+5.4),(3,hy+3.6),(6,hy+5.4),(10.4,hy+6),(11.4,hy+1),(6.6,hy-7),(-3,hy-7)]),L1,0)
    for s in(-1,1): boese(c,3+s*3.9,hy+1.6,3.1,g,s)
    zaehne(c,3,hy-3.4,6,3,4); c.pop()
    a=(7,hip+8+g.y); q=.3-1.2*k; h=(a[0]+(12+5*max(k,0))*cos(q),a[1]+(9+6*max(k,0))*sin(q)); c.hose(a,h,13,-1,1.5)
    c.push(h[0],h[1],q+.8); c.shape([(0,-1.2),(8,-1.8),(8,1.8),(0,1.2)],M1); c.shape(cat([(8,-3.4),(17,-4.4),(17,4.4),(8,3.4)],4),L2,None,M1); c.pop(); c.glove(h[0],h[1],3.3,q)
def fass(c,an,u):
    # wandelndes Tintenfass, schwappt ueber
    g=G(an,u,7,5,2.6); w=g.w; k=g.k; hip=8; c.dk=True
    a=(-12,hip+13+g.y); h=(-19-3*g.arm,hip+7+g.y); c.hose(a,h,12,-1,1.6); c.glove(h[0],h[1],4,-1); legs(c,g,hip,9,1.8,4.2,M1,M2,6)
    c.push(0,hip+g.y,g.lean+.09*sin(w)*(an=='move'),g.sx,g.sy); sl=2*sin(w*2)
    c.shape(cat([(-14,-1),(-16,8),(-14,18),(-7,22),(7,22),(15,18),(17,8),(15,-1)],7),K1,None,K0,(-2.6,2.4)); c.shape(cat([(-12,10),(-11,16),(-8,18.4),(-9,12)],5),M1,0)
    c.shape([(-8,21),(8,21),(8,25),(-8,25)],L1,None,L2,(-1,1)); c.shape(cat([(-7,25),(-6,28+sl),(0,29-sl*.5),(6,28.4-sl),(7,25)],5),INK); c.shape(cat([(7,25.6),(10.6,22),(10.8,16),(8.6,15.4),(7.2,20)],5),INK,0)
    for s in(-1,1): boese(c,4+s*5,12.6,3.7,g,s)
    zaehne(c,4,5.4,8.6,4.2,5); c.pop()
    a=(13,hip+13+g.y); h=(20+3*g.arm+11*max(k,0),hip+9+g.y+12*max(-k,0)); c.hose(a,h,12+7*max(k,0),-1,1.6); c.glove(h[0],h[1],4.2+1.6*max(k,0),.2)
def auge(c,an,u):
    w=2*pi*u; f=sin(w*2); y=14+2*sin(w); k=key(u,(0,0),(.45,-1),(.7,1),(1,0)) if an=='atk' else 0; q=1-.3*sin(pi*u) if an=='hit' else 1
    c.push(8*k,y,-.15*k,1/q,q)
    for s in(-1,1): c.shape([(s*6,3),(s*14,12+9*f),(s*24,9+13*f),(s*20,3+7*f),(s*17,-1+7*f),(s*13,0+3*f),(s*9,-4+2*f)],K1 if s>0 else K0,None)
    c.ell(0,0,11.5,11.5,WHITE,0,None,L2,(-2.4,2))
    if an in('hit','die'): c.line([(-1,-4),(9,4)],1.2); c.line([(-1,4),(9,-4)],1.2)
    else: c.ell(4,-.5,5.8,6.6,RED,0,c.ink*.8); c.ell(4.8,-.5,2.6,4,INK,0,0); c.ell(2.6,2,1.2,1.5,WHITE,0,0)
    c.shape(el(0,0,11.5,11.5,0,20,.22,pi-.05)+[(0,4.5)],K1,None,K0,(-1.4,1))
    for a in((-8,-10),(-6,-10)): c.line(q3((-4+a[0]*.1,-10),(-6,-13),(-8+a[0]*.6+8,-17+2*f)),.8)
    c.pop()
A.R1,A.R2=K1,K0
def streich(c,an,u):
    g=G(an,u,9,7,3); w=g.w; k=g.k; hip=13; c.dk=False; fl=lambda q:2.8*sin(w*2+q*2)
    a=(-3,hip+16+g.y); h=(-12-4*g.arm,hip+11+g.y); c.hose(a,h,14,-1,1.6); c.glove(h[0],h[1],3.8,-1)
    legs(c,g,hip,14,1.7,3.9,M2,K1,2.4); g.body(c,hip); c.shape(cat([(-4.6,-1),(-4.8,30),(4.8,30),(4.6,-1)],5),L1,None,L2,(-1.8,1))
    s=1+.4*max(k,0); c.push(0,30,0,s,s); c.shape(cat([(-10,1),(-13,8),(-11,16),(-14,25+fl(0)),(-5,21),(-2,36+fl(1)),(4,22),(10,29+fl(2)),(11,14),(13,7),(10,1),(0,-2)],7),WHITE,None,L2,(-2.6,1.6)); c.pop()
    c.ell(1,37,9,9.4,K1,0,None,K0,(-2,2)); c.dk=True
    for q in(-1,1): boese(c,3+q*3.8,38.4,3.1,g,q)
    zaehne(c,3,33.6,5,2.8+2*max(k,0),3); c.pop()
    a=(4,hip+16+g.y); h=(13+3*g.arm+10*max(k,0),hip+14+g.y+8*max(-k,0)); c.hose(a,h,14+5*max(k,0),-1,1.6); c.glove(h[0],h[1],4,.3,'offen')
    if an=='atk' and k>.1: r=k; c.push(h[0]+5,h[1],-pi/2+.1,r,r*1.5); c.shape(cat([(-5,0),(-8,8),(-4,14),(-3,22+fl(4)),(2,15),(6,20+fl(5)),(8,8),(5,0)]),WHITE,None,L2,(-1.4,1)); c.shape(cat([(-3,2),(-3,8),(0,12),(4,8),(3,2)]),RED,0); c.pop()
def koch(c,an,u):
    g=G(an,u,17,11,4); w=g.w; k=g.k; hip=26; c.dk=False
    if an=='die' and u>.55: return puff(c,(u-.55)/.45,60,42)
    a=(-24,hip+44+g.y); h=(-41-6*g.arm,hip+22+g.y); c.hose(a,h,36,-1,4.4); c.glove(h[0],h[1],9,-1.1)
    legs(c,g,hip,28,4.4,9,M2,K1,12); g.body(c,hip)
    c.shape(cat([(-28,2),(-38,22),(-33,46),(-14,58),(14,58),(34,46),(40,22),(30,2),(0,-7)]),K1,None,K0,(-6,6)); c.shape(cat([(-12,42),(6,46),(26,42),(36,20),(28,2),(4,-4),(-12,3),(-17,22)]),L1,None,L2,(-3,3.4)); [c.ell(x_,y_,2.4,2.4,K1,0,c.ink*.8) for x_,y_ in((4,33),(4,20))]
    c.shape(cat([(12,16),(16,22),(24,20),(29,12),(23,5),(15,7)]),K1,0); c.ell(29,24,2.4,3,K1,0,0); c.ell(-6,8,2.6,3.2,K1,0,0)
    hy=68+1.6*sin(2*w); c.shape(cat([(-15,hy+14),(-22,hy+24),(-17,hy+37),(-5,hy+37),(4,hy+42),(14,hy+36),(24,hy+31),(22,hy+20),(16,hy+13)]),WHITE,None,L2,(-3.4,3)); c.shape(cat([(-16,hy+9),(-16,hy+16),(0,hy+18),(17,hy+16),(17,hy+9)],5),WHITE,None,L2)
    c.shape(cat([(-20,hy-4),(-17,hy+9),(0,hy+13),(18,hy+9),(23,hy-4),(15,hy-15),(-12,hy-15)]),L1,None,L2,(-3,3))
    for s in(-1,1): boese(c,6+s*7,hy+2.6,5.6,g,s)
    zaehne(c,7,hy-6,10,5+3*max(k,0),5); [c.shape(cat([(7,hy-3),(7+s*9,hy-1),(7+s*18,hy+4+1.5*sin(w)),(7+s*14,hy-6),(7+s*5,hy-7)]),INK,0) for s in(-1,1)]; c.ell(8,hy-1,4.8,4,M1,0,None,M2,(-.8,1)); c.pop()
    a=(26,hip+42+g.y); q=.75-1.35*k if an=='atk' else .5+.12*g.arm; h=(a[0]+(20+9*max(k,0))*cos(q-.5),a[1]+(20+9*max(k,0))*sin(q-.5))
    c.push(h[0],h[1],q+.65); c.shape([(-24,-2.4),(38,-2.8),(38,2.8),(-24,2.4)],M1,None,M2,(0,1.8)); c.ell(50,0,17,11.5,M1,0,None,M2,(-1,2)); c.ell(51,0,11,6.6,K1,0,c.ink*.8); c.pop(); c.hose(a,h,32,-1,4.4); c.glove(h[0],h[1],9.4,q)
PG=(WHITE,H('b8b4b6'))
A.F.update({'skeleton':(tod(skelett),108,94,42,80),'slime':(schleim,130,90,64,72),'golem':(tod(golem,26,18,H('ffd09a'),H('e0a05a')),142,96,68,86),'crows':(kraehen,156,96,66,86),'ghost':(tod(geist,18,26,H('ffd6ec'),H('eaa0cc')),120,86,50,80),'devil':(tod(teufel,18,18,H('fff0a0'),H('ecc040')),112,86,46,78),
 'mushroom':(tod(pilz),104,74,48,62),'wisp':(irrlicht,64,76,32,68),'imp':(tod(diener,11,7),60,50,28,39),'goblin':(tod(tinte,13,11,*PG),92,62,40,54),'inkpot':(tod(fass,16,12,*PG),92,62,42,54),'flying-eye':(tod(auge,13,14,*PG),88,62,42,48),'evil-wizard':(tod(streich,17,22,*PG),114,116,38,108),'boss':(koch,250,172,96,160)})
if __name__=='__main__':
    L=sys.argv[1:] or list(A.F)
    with Pool(4) as p: R=dict(p.map(A.one,L,1))
    m=json.load(open('t/meta.json')); m.update(R); json.dump(m,open('t/meta.json','w'))

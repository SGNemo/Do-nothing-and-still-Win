from toon import *
# ---------- Kessel: 4 Stufen mit eigener Laune, Gang mit sehr langen Beinen
IRON=H('4a4a63'); IRONd=H('30304a'); IRONl=H('7c7c9c')
ST=[('5d8f5a','3f6b45'),('79d24e','4a9a3a'),('d8ec3e','96b81e'),('fff6b0','f0c93a')]
def kessel(c,st,u):
    w=2*pi*u; sw=[.7,1,1.15,1.3][st]; Lx=30*sw; hip=58; c.lid=IRON
    F=[foot(u,Lx,24*sw),foot(u+.5,Lx,24*sw)]
    y=hip+5*sw*sin(2*w+.5)-(6 if st==0 else 0); x=3*sin(w); rot=.13*sw*sin(w)+(-.05); sq=1+.07*sw*sin(2*w-.6)
    dk=(H('8a3f1c'),H('5c2812'))
    def bein(i):
        f=F[i]; a=(x+(-11,11)[i],y-2); b=(f[0]+(-2,2)[i],f[1]+7); d=hypot(b[0]-a[0],b[1]-a[1]); L=74
        kn=1 # Knie zeigt nach vorn, wie bei einer Stelzfigur
        g=atan2(b[1]-a[1],b[0]-a[0]); o=sqrt(max(L*L-d*d,0))/2; m=((a[0]+b[0])/2-sin(g)*o*kn,(a[1]+b[1])/2+cos(g)*o*kn)
        c.line(q3(a,(a[0]*.35+m[0]*.65,a[1]*.35+m[1]*.65),m,8)+q3(m,(m[0]*.8+b[0]*.2,m[1]*.8+b[1]*.2),b,8)[1:],2.6)
        c.ell(m[0],m[1],3.6,3.4,INK); c.ell(b[0],b[1]+3.4,3.4,2.2,WHITE); c.shoe(b[0],f[1],f[2]*1.1,8,dk[0],dk[1])
    def arm(i):
        s=(-1,1)[i]; v=sin(w+(0 if i else pi)); sch=(x+s*30*cos(rot),y+20+s*30*sin(rot)); h=(sch[0]+s*(12+4*abs(v))+13*v*sw*(1 if i==0 else .8),sch[1]-17+10*abs(v)*sw)
        if st==3: h=(sch[0]+s*13+5*sin(3*w+i),sch[1]+26+5*cos(2*w+i*2))
        if st==0: h=(sch[0]+s*4+6*v,sch[1]-27)
        c.hose(sch,h,34 if st<3 else 32,s if st<3 else -s,2.); c.glove(h[0],h[1],6.2,(1.2 if st==3 else -.3)*s+.4*v,'offen' if st>1 else 'faust')
    arm(0); bein(0); bein(1)
    c.push(x,y,rot,1/sq,sq)
    # Dampf und Gebraeu hinten
    b,bd=[H(q) for q in ST[st]]
    c.ell(0,43,27,7.5,IRONd); c.ell(0,42.5,23.5,5.6,bd)
    for i in range([2,4,6,8][st]):
        v=(u*(1+st%2)+i*.37)%1; bx=-17+34*((i*.618)%1); r=[2,3,4,5][st]*sin(pi*v)+.6; c.ell(bx,44+[2,5,9,15][st]*v,r,r,b,0,c.ink*.7,bd,(-.5,.7))
    c.shape(cat([(-23,43),(-15,45+st),(-6,43.5),(4,46+st*1.2),(13,44),(23,43),(16,38.5),(0,37),(-16,38.5)]),b,c.ink*.7)
    # Bauch
    c.shape(cat([(-27,34),(-32,18),(-24,2),(-9,-6),(9,-6),(24,2),(32,18),(27,34)]),IRON,None,IRONd,(-4,4.5))
    c.shape(cat([(-27,24),(-26,12),(-21,8),(-23,17),(-22,27)]),IRONl,0)
    c.shape(cat([(-30,39),(-28,33.5),(0,30),(28,33.5),(30,39),(28,41),(0,36),(-28,41)]),IRONl,None,IRON,(0,1.8))
    if st>1:
        for q,l in((-19,9),(6,7),(21,12))[:st+0]: l=l*(1+.25*sin(w+q)); c.shape(cat([(q-3.4,37),(q-2.6,37-l),(q,34-l),(q+2.6,37-l),(q+3.4,37)]),b,c.ink*.7)
    for s in(-1,1): c.line(el(s*31.5,25,3.6,4.6,0,16),1.1)
    # Gesicht
    ex=5; blink='auf' if not(st==0) else 'halb'
    for s in(-1,1): c.eye(ex+s*8.2,17,[5.6,6.2,6.6,7.6][st],((.3,-.25) if st==0 else (.32,.05) if st<3 else (.1*s,.15)),blink,[1.2,1.4,1.45,1.35][st])
    if st: 
        for s in(-1,1): c.brow(ex+s*8.6,30.5+st+(1.2*sin(2*w) if st==3 else 0),4.2,[0,.25,-.45,.5][st]*-s,.95)
    c.ell(ex+1,8.6,3.4,2.4,IRONl,0,None,IRON,(-.4,.7))
    if st==0: c.line(q3((ex-6,1.5),(ex,-1),(ex+7,2)),.8); c.ell(ex+7,1,1.6,2.2,H('9fd8e8'),0,c.ink*.5)
    else: c.grin(ex,4,[0,10,13,16][st],[0,7,6.5,10][st],5 if st>1 else 0,True,.06)
    for s in(-1,1): c.ell(ex+s*15.5,7,2.6,1.7,H('c9666a'),0,0)
    c.pop(); arm(1)
# ---------- eigene Truppen
def skelett(c,an,u):
    g=G(an,u,10,7,3); hip=15; bone=H('f3e7c4'); bd=H('cdb98a')
    k=g.k; sch=(-3,hip+13+g.y); hl=(-11+(2*g.arm),hip+7+g.y); c.hose(sch,hl,13,-1,1.3,bone); c.ell(hl[0]-1,hl[1],6.8,7.8,H('a8683a'),0,None,H('774420')); c.ell(hl[0]-1,hl[1],2.2,2.4,H('e8b95a'),0,c.ink*.7)
    legs(c,g,hip,16,1.2,3.2,H('6b4a8a') if 0 else H('5a4636'),H('3a2c20'))
    g.body(c,hip); c.line([(0,0),(0,13)],1.3+c.ink*.0,INK); c.ell(0,1,5,3,bone,0,None,bd)
    for i,r in enumerate((5.5,6.4,5.8)): c.shape(cat([(-r,5+i*3.6),(0,3.8+i*3.6),(r,5+i*3.6),(r*.9,6.7+i*3.6),(0,5.8+i*3.6),(-r*.9,6.7+i*3.6)]),bone,c.ink*.75)
    hy=25+(1.4*sin(g.w*2) if an!='die' else 0); c.shape(cat([(-8.6,hy+2),(-6.5,hy+9),(1,hy+11.5),(8.6,hy+8),(10,hy+1),(7.4,hy-4),(6.5,hy-9),(-1,hy-9),(-3.4,hy-4.4),(-7.5,hy-3)]),bone,None,bd,(-1.2,1.6))
    for q in(-1,1): c.eye(2.8+q*4.1,hy+2.6,3.1,(.3,0),g.eye,1.35)
    for q in(0,1.9,3.8,5.6): c.line([(q-.4,hy-4.6),(q-.4,hy-7.6)],.32)
    c.line([(-2.2,hy-4.6),(7.2,hy-4.6)],.45); c.pop()
    a=(4+k,hip+13+g.y); an_=.9-k*1.5 if an=='atk' else .9+.2*g.arm; h=(a[0]+(12+5*max(k,0))*cos(an_-.5),a[1]+(12+5*max(k,0))*sin(an_-.5)); c.hose(a,h,14,-1,1.3,bone)
    c.push(h[0],h[1],an_); c.shape([(2,-1.7),(20,-2.4),(25,1.2),(20,2.6),(2,1.7)],H('dfe6ea'),None,H('a7b3bd'),(0,1.4)); c.shape([(0,-4.6),(2.6,-4.6),(2.6,4.6),(0,4.6)],H('e8b95a')); c.pop(); c.glove(h[0],h[1],3.4,an_)
def schleim(c,an,u):
    g=G(an,u); w=g.w; y=0; q=1
    if an=='move': y=13*max(0,sin(w)); q=1+.2*max(0,sin(w))-.3*max(0,-sin(w))
    if an=='atk': q=1+.55*ease(u*1.2)+.04*sin(u*50)
    if an=='idle': q=1+.07*sin(w*2)
    if an=='hit': q=g.sy
    if an=='die': return puff(c,u,26,14,H('dff06a'),H('a9c42e'))
    W=(1/q**.55 if an!='atk' else q**.8); G1=H('cbe63a'); G2=H('8fae1c')
    c.push(0,y,0,W,q)
    c.shape(cat([(-19,1),(-21,9),(-15,20),(-4,27),(7,27),(17,19),(22,9),(20,1),(12,-1),(6,1.4),(-2,-1),(-9,1.4),(-15,-1)]),G1,None,G2,(-3,3.4)); c.shape(cat([(-14,17),(-8,22.5),(-6,21),(-12,14)]),H('f4fbb0'),0)
    for a,b,r in((-13,6,1.8),(-9,11,1.2),(15,6,1.5)): c.ell(a,b,r,r,H('f4fbb0'),0,c.ink*.45)
    for s in(-1,1): c.eye(5+s*5.6,15.5,4.6,(.25,.1),g.eye,1.3)
    if an=='atk': c.grin(5,8,8.5,6,4)
    else: c.grin(5,8,6.5,4.6,0); c.shape(cat([(5.5,4.6),(8.8,5),(9.4,0),(7.6,-1.6),(5.8,0)]),H('f07a6a'),c.ink*.7)
    c.shape(cat([(-7,25),(-6.5,31),(0,33),(6.5,31),(7,25),(0,23.6)]),H('3b3b50'),None,H('26263a'),(-1,1.2)); c.pop()
    t=(0,y+32*q); f=[t,(1+2*sin(w),t[1]+5),(6,t[1]+7)]; c.line(q3(*f),.95,H('d8b070')); 
    r=3.6+1.2*sin(u*40)+(2.5*u if an=='atk' else 0); c.shape(star(6.4,t[1]+7.4,r*1.5,r*.6,7,u*8),H('fff0a0'),c.ink*.8)
def golem(c,an,u):
    g=G(an,u,10,6,2.4); w=g.w; st=H('98a3b8'); sd=H('66728c'); k=g.k; hip=13; bew=H('6fb04c')
    def faust(i):
        s=(-1,1)[i]; sch=(s*19,hip+20+g.y); h=(s*27+4*s*sin(w)*(an=='move')*s,hip+2+3*cos(w+i*pi)*(an=='move')+g.y*.5)
        if an=='atk': h=(lerp(s*27,s*8,min(1,abs(k)))+(22*k if k>0 else 0),lerp(hip+2,hip+52,-k) if k<0 else lerp(hip+2,6,min(k,1)))
        c.hose(sch,h,24 if an!='atk' else 34,s,2.8); c.shape(cat([(h[0]-8.5,h[1]-6),(h[0]-9.5,h[1]+4),(h[0]-3,h[1]+9.5),(h[0]+7,h[1]+8),(h[0]+10,h[1]),(h[0]+6.5,h[1]-8),(h[0]-2,h[1]-9)],5),st,None,sd,(-1.6,2.2)); [c.line([(h[0]+q,h[1]-1.5),(h[0]+q+.6,h[1]-5.5)],.45) for q in(-2.5,1.5,5.2)]
    faust(0); legs(c,g,hip,14,2.6,4.6,sd,H('464f66'),8)
    g.body(c,hip); c.shape(cat([(-19,3),(-23,17),(-18,31),(-4,36),(12,35),(22,26),(22,10),(14,-1),(-8,-2)],7),st,None,sd,(-3.4,3.8))
    c.shape(cat([(-20,25),(-14,34),(0,38.5),(13,36),(20,28),(13,30),(8,26.5),(1,31),(-6,27),(-12,30)]),bew,None,H('47803a'),(-.8,1.4))
    c.line([(-15,12),(-11,15),(-12.5,19)],.5); c.line([(14,4),(11,7)],.5); c.line([(-7,3),(-4,5),(-5,8)],.5)
    c.line(q3((-1,43),(-3,41),(-1,37),6),.7); 
    for q in range(5): c.ell(-1.4+3*cos(q*1.257+.3),44.5+3*sin(q*1.257+.3),1.9,1.9,WHITE,0,c.ink*.6)
    c.ell(-1.4,44.5,1.6,1.6,H('f2c53a'),0,c.ink*.6)
    for s in(-1,1): c.eye(4+s*4.6,20,3.4,(.25,.05),g.eye,1.25)
    c.brow(4,27,8.4,-.05,1.3); c.line(q3((-2,9.5),(4,6.4),(11,10)),.8); c.pop(); faust(1)
def kraehe(c,x,y,f,s,rot,an,look):
    B=H('3f63e6'); D=H('2740a8'); k=sin(f); c.push(x,y,rot,s,s)
    c.shape(cat([(-1,3),(-9,5+12*k),(-15,2+15*k),(-8,1+3*k)]),D); c.shape([(-9,1),(-19,5),(-17,0),(-20,-4),(-8,-3)],D)
    c.shape(cat([(-10,0),(-5,6),(4,8),(10,6),(11,0),(5,-5.5),(-4,-5.5)]),B,None,D,(-1.2,1.6)); c.ell(1,-3,4.5,2.6,H('a9bcff'),0,0)
    c.shape([(10,5),(21,1.6),(10,1.8)],H('ffc83a')); c.shape([(10,1.6),(17,-1.6 if an=='atk' else .2),(9,-1)],H('e29a1c'))
    c.eye(5.4,6.6,3.4,look,'kreuz' if an in('hit','die') else 'auf',1.3); c.eye(9.6,6.8,2.8,look,'kreuz' if an in('hit','die') else 'auf',1.3)
    c.shape(cat([(2,4),(-4,6+13*k),(-11,4+18*k),(-13,1+13*k),(-10,1+7*k),(-7,-1)]),B,None,D,(-.6,1.2)); c.line([(0,-5),(-3,-9),(-1,-9.4)],.5); c.line([(3,-5),(1,-9),(3,-9.4)],.5); c.pop()
def kraehen(c,an,u):
    w=2*pi*u
    if an=='die' and u>.3: return puff(c,(u-.3)/.7,24,26,H('a9bcff'),H('6a82e0'))
    for i,(x,y) in enumerate(((-20,36),(10,50),(17,20))):
        px,py,r=x,y+3*sin(w+i*2),.08*sin(w+i)
        if an=='atk': k=key((u-i*.06)%1.0001,(0,0),(.35,-.35),(.68,1),(1,0)); px+=30*k; py-=13*max(k,0); r=-.5*k
        if an in('hit','die'): r=.5*sin(u*9+i); py-=4*sin(pi*min(1,u))
        kraehe(c,px,py,w*2+i*1.7,[1.02,.94,1.1][i],r,an,[(.3,0),(.5,-.4),(.1,.4)][i])
def geist(c,an,u):
    g=G(an,u); w=g.w; k=g.k; y=9+3*sin(w); Wd=H('c9cde2'); lean=(.5 if an=='move' else .2)+.5*max(k,0)-.3*max(-k,0); H0=40*(g.sy if an!='idle' else 1)
    bot=[(-14-10*lean+v*30,y+(0 if i%2 else 6)+1.5*sin(w*2+i)) for i,v in enumerate(np.linspace(0,1,7))]
    L=[(-12-5*lean,y+14),(-10+2*lean,y+H0*.7),(-5+8*lean,y+H0)]; R=[(8+8*lean,y+H0),(13+5*lean,y+H0*.72),(15-2*lean,y+14)]
    def hand(i):
        a=(8+3*lean-10*i,y+14); h=(19+7*lean+13*max(k,0)-(30+4*lean+4*max(k,0) if i else 0),y+14+3*sin(w+i*2)+12*max(-k,0)); c.hose(a,h,14+9*max(k,0),-1 if not i else 1,1.6); c.glove(h[0],h[1],4.4,.4,'offen')
    hand(1); c.shape(cat(L+[(2+8.5*lean,y+H0+5)]+R+bot[::-1],7),WHITE,None,Wd,(-3,2.6))
    ex=6+7*lean; ey=y+H0*.74
    for s in(-1,1): c.eye(ex+s*4.8,ey,3.9,(.25,-.1),g.eye,1.6); c.brow(ex+s*5,ey+9.4,2.8,-.35*s if an!='atk' else .4*s,.7)
    c.ell(ex,ey-11,2.8+1.5*max(k,0),3.4+3*max(k,0),H('6b1420'),0,c.ink*.8); c.ell(ex-.2,ey-12.4-1.5*max(k,0),1.6,1.3,H('f07a6a'),0,0)
    bx,by=ex-1.5,ey-18; [c.shape([(bx,by),(bx+s*7,by+3.6),(bx+s*7,by-3.6)],H('f2b632'),None) for s in(-1,1)]; c.ell(bx,by,1.9,1.9,H('f2b632')); hand(0)
def teufel(c,an,u):
    g=G(an,u,9,6,2.6); w=g.w; k=g.k; hip=13; F1=H('ffd23c'); F2=H('e29f16'); F3=H('fff3a6')
    c.line(cat([(-6,hip+3+g.y),(-15,hip+1),(-20,hip+9+2*sin(w)),(-17,hip+14)],8)[:24],1.); 
    a0=(-5,hip+12+g.y); h0=(-13-4*g.arm,hip+4+g.y); c.hose(a0,h0,14,-1,1.6); c.glove(h0[0],h0[1],3.8,-1.2)
    legs(c,g,hip,14,1.7,3.8,H('6b4a2a'),H('45301c'))
    g.body(c,hip); fl=lambda q:2.6*sin(w*2+q*1.9)
    c.shape(cat([(-11,1),(-13,12),(-13,22),(-15,31+fl(0)),(-7,30),(-5,42+fl(1)),(1,34),(5,45+fl(2)),(9,33),(14,37+fl(3)),(13,24),(13,12),(11,1),(0,-2)],7),F1,None,F2,(-2.6,2)); c.shape(cat([(-6,4),(-7,12),(0,16),(8,12),(7,4),(0,1)]),F3,0)
    for s in(-1,1): c.shape(cat([(1+s*8,27),(1+s*14,29),(1+s*15,38),(1+s*11,33),(1+s*6,31)]),CREAM,None,H('cdb98a'),(-.5,1))
    for s in(-1,1): c.eye(3+s*4.8,21.5,3.9,(.28,0),g.eye,1.35); c.brow(3+s*5.2,28.6,3.2,.45*s,.9)
    c.grin(3,14.5,6.5,5 if an=='atk' else 3.6,3); [c.line(q3((3+s*.6,16.6),(3+s*5,14.8),(3+s*8.8,18.2)),.8) for s in(-1,1)]; c.pop()
    a=(9+2*k,hip+9+g.y); q=.0-.5*k if an=='atk' else -.05+.15*g.arm; h=(a[0]+(11+9*max(k,0))*cos(q),a[1]+(11+9*max(k,0))*sin(q)); c.hose(a,h,14,-1,1.6)
    r=1+(1.*max(k,0)); c.push(h[0]+3,h[1]+3,0,r,r); c.shape(cat([(-4,0),(-5.5,5),(-3,9),(-2,15+fl(4)),(1.5,10),(4,13+fl(5)),(5.5,5),(4,0),(0,-2)]),F1,None,F2,(-1,.8)); c.shape(cat([(-2,1),(-2,5),(0,8),(2.4,5),(2,1)]),F3,0); c.pop(); c.glove(h[0],h[1],4,.6,'offen')
def pilz(c,an,u):
    g=G(an,u,7,5,2.4); w=g.w; k=g.k; hip=8; P=H('f27ab8'); Pd=H('c04a90')
    for i in(1,): a=(-6,hip+10+g.y); h=(-12-3*g.arm+(20*max(k,0)),hip+6+g.y+8*max(-k,0)); c.hose(a,h,11,-1,1.5); c.glove(h[0],h[1],3.6,-.8)
    legs(c,g,hip,9,1.6,3.3,H('8a4a78'),H('5c2c50'))
    g.body(c,hip); c.shape(cat([(-8,0),(-9,9),(-7,17),(7,17),(10,9),(9,0),(0,-2)]),CREAM,None,H('d8c194'),(-1.8,1.6))
    for s in(-1,1): c.eye(3+s*3.8,9.6,2.9,(.3,0),g.eye,1.35); c.ell(3+s*8,5.4,1.5,1.,H('f0988a'),0,0)
    c.grin(3,4.6,3.6,2.8+2*max(k,0)); t=.12*sin(w*2); c.push(0,16,t)
    c.shape(cat([(-18,0),(-17,8),(-9,16),(2,18.5),(12,15),(19,7),(19,0),(9,-2.4),(-8,-2.4)]),P,None,Pd,(-2.6,2.4)); [c.ell(a,b,r,r*.8,CREAM,0,c.ink*.55) for a,b,r in((-9,8,3.2),(2,12.5,3.6),(11,6.5,2.8),(-1,3,2))]; c.pop(); c.pop()
    a=(8,hip+10+g.y); h=(16+3*g.arm+12*max(k,0)-2*max(-k,0),hip+3+g.y+4*max(k,0)+9*max(-k,0)); c.hose(a,h,11+7*max(k,0),-1,1.5); c.glove(h[0],h[1],3.6+1.6*max(k,0),.2)
def irrlicht(c,an,u):
    w=2*pi*u; y=17+3*sin(w); F1=H('35d8e4'); F2=H('178fae'); f=lambda q:2.4*sin(w*2+q*2); k=key(u,(0,0),(.45,-1),(.7,1),(1,0)) if an=='atk' else 0; e='kreuz' if an=='hit' else 'auf'
    if an=='die': return puff(c,u,16,18,H('c8fbff'),H('6fd2de'))
    c.push(0,y,-.1*k,1-.12*k,1+.15*k); c.shape(cat([(-9,-3),(-11,5),(-9,13),(-11,20+f(0)),(-4,17),(0,29+f(1)),(5,17),(10,22+f(2)),(9,12),(11,5),(8,-3),(0,-6)],7),F1,None,F2,(-2.2,1.6)); c.shape(cat([(-5,-1),(-6,4),(0,9),(7,4),(5,-1),(0,-3)]),H('d6fcff'),0)
    for s in(-1,1): c.eye(2+s*4,8.5,3.2,(.25,0),e,1.35)
    c.grin(2,1.6,4.4,3.4+2*max(k,0)); c.pop()
    for s in(-1,1): h=(s*(15+2*sin(w+s))+4*max(k,0),y+4+3*sin(w*2+s)+9*max(k,0)); c.glove(h[0],h[1],3.4,.6*s,'offen' if k>0 else 'faust')
def diener(c,an,u):
    g=G(an,u,6,4,2); w=g.w; k=g.k; hip=5; A=H('7fdc5a'); B=H('4a9c3c')
    legs(c,g,hip,7,1.4,2.7,H('5a4636'),H('3a2c20'),2.4); g.body(c,hip); c.shape(cat([(-7,2),(-7.6,8),(-4,14),(-4.5,20+1.5*sin(w*2)),(2,16.5),(7,10),(7.6,4),(4,-1),(-3,-1)]),A,None,B,(-1.6,1.4))
    for s in(-1,1): c.eye(2.2+s*3,8.6,2.6,(.3,0),g.eye,1.35)
    if an=='atk': c.grin(2.4,4,3.6,3)
    else: c.line(q3((0,3.4),(2.6,1.8),(5.4,3.8)),.6)
    c.pop()
def beschwoerer(c,an,u):
    g=G(an,u,11,7,3); w=g.w; k=g.k; hip=13; V=H('8a5cd0'); Vd=H('5c3a98')
    legs(c,g,hip,14,1.6,3.6,H('5a4636'),H('3a2c20'),3); a=(-5,hip+14+g.y); h=(-13-5*g.arm,hip+10+g.y); c.hose(a,h,14,-1,1.6); c.glove(h[0],h[1],3.7,-1)
    g.body(c,hip); fl=3*sin(w); c.shape(cat([(-12-(fl if an=='move' else 0),-4),(-9,8),(-7,18),(6,18),(9,8),(10,-3),(4,-5),(-4,-3)]),V,None,Vd,(-2,2)); hy=26+1.3*sin(2*w)
    c.shape(cat([(-10,hy-7),(-12,hy+3),(-9,hy+12),(-13,hy+17),(-2,hy+15),(7,hy+9),(10,hy),(7,hy-8),(0,hy-10)]),V,None,Vd,(-2,2)); c.ell(3,hy,7,7.6,H('3a2468'))
    c.ell(2.4,hy-.6,5.8,5.6,H('f0c8a0'),0,0); c.shape(cat([(-3,hy-2),(-3,hy-9),(1,hy-16-fl*.4),(5,hy-13),(8,hy-8),(8,hy-2),(3,hy-4)]),WHITE,None,H('cfd0dc'),(-1,1.4))
    for s in(-1,1): c.eye(3.4+s*2.9,hy+1.8,2.5,(.3,0),g.eye,1.4)
    c.ell(4.4,hy-2.4,1.9,1.5,H('e08a78'),0,c.ink*.7); c.pop()
    a=(5,hip+14+g.y); h=(13+3*g.arm,hip+12+g.y+10*max(k,0)); t=.12+.1*g.arm-.3*k; c.push(h[0],h[1],-t); c.line([(0,-17),(0,20)],1.3+c.ink*.5); c.line([(0,-17),(0,20)],1.1,H('a8683a')); c.ell(0,23.5,4.4,4.4,H('7fdc5a'),0,None,H('4a9c3c'),(-.9,1)); c.pop(); c.hose(a,h,13,-1,1.6); c.glove(h[0],h[1],3.8,.2)
# ---------- Gegner: rot und schwarz, Zaehne, boese Brauen
R1=H('d8402e'); R2=H('962018')
def tinte(c,an,u):
    g=G(an,u,9,6,3); w=g.w; k=g.k; hip=9
    a=(-5,hip+10+g.y); h=(-12-4*g.arm,hip+8+g.y); c.hose(a,h,12,-1,1.5); c.glove(h[0],h[1],3.2,-1)
    legs(c,g,hip,11,1.6,3.4,H('3a2a34'),INK); g.body(c,hip)
    c.shape(cat([(-7,0),(-8,8),(0,12),(8,8),(7,0),(0,-2)]),INK); hy=17
    for s in(-1,1): c.shape(cat([(s*5,hy+5),(s*10,hy+8),(s*13,hy+17),(s*8,hy+13),(s*2,hy+9)]),R1 if s>0 else R2)
    c.shape(cat([(-10,hy),(-9,hy+8),(0,hy+11),(9,hy+8),(11,hy),(6,hy-7),(-5,hy-7)]),R1,None,R2,(-2,2))
    for s in(-1,1): c.eye(3+s*3.9,hy+2.6,3,(.25,-.1),g.eye,1.2); c.brow(3+s*4.4,hy+6.8,3.4,.5*s,1.1)
    c.shape(cat([(-3,hy-2.4),(3,hy-3.4),(9,hy-2),(7,hy-6),(-1,hy-6)],5),WHITE,c.ink*.7); [c.line([(q,hy-2.6),(q,hy-5.8)],.35) for q in(0,3,6)]; c.pop()
    a=(6,hip+10+g.y); q=.6-1.1*k; h=(a[0]+(9+6*max(k,0))*cos(q),a[1]+(9+6*max(k,0))*sin(q)); c.hose(a,h,12,-1,1.5)
    c.push(h[0],h[1],q+.7); c.shape([(0,-1.2),(8,-1.8),(8,1.8),(0,1.2)],H('a8683a')); c.shape(cat([(8,-3.4),(17,-4.4),(17,4.4),(8,3.4)],4),H('8a8a9c'),None,H('5c5c70')); c.pop(); c.glove(h[0],h[1],3.3,q)
def auge(c,an,u):
    w=2*pi*u; f=sin(w*2); y=14+2*sin(w); k=key(u,(0,0),(.45,-1),(.7,1),(1,0)) if an=='atk' else 0; q=1-.3*sin(pi*u) if an=='hit' else 1
    c.push(8*k,y,-.15*k,1/q,q)
    for s in(-1,1): c.shape([(s*6,3),(s*14,12+9*f),(s*24,9+13*f),(s*20,3+7*f),(s*17,-1+7*f),(s*13,0+3*f),(s*9,-4+2*f)],R1 if s>0 else R2,None)
    c.ell(0,0,11.5,11.5,H('fbeee0'),0,None,H('e0b8a0'),(-2.4,2)); 
    if an in('hit','die'): c.line([(-1,-4),(9,4)],1.2); c.line([(-1,4),(9,-4)],1.2)
    else: c.ell(4,-.5,5.6,6.4,H('f0a02c'),0,c.ink*.8); g=.5; c.shape(el(4.8,-.5,3,4.4,0,24,g+.3,g+2*pi-.3)+[(4.8,-.5)],INK,0)
    c.shape(el(0,0,11.5,11.5,0,20,.22,pi-.05)+[(0,4.5)],R1,None,R2,(-1.4,1)); 
    for a in((-8,-10),(-6,-10)): c.line(q3((-4+a[0]*.1,-10),(-6,-13),(-8+a[0]*.6+8,-17+2*f)),.8)
    c.pop()
def streich(c,an,u):
    # Feuermagier: ein wuetendes Streichholz
    g=G(an,u,9,7,3); w=g.w; k=g.k; hip=13; fl=lambda q:2.8*sin(w*2+q*2)
    a=(-3,hip+16+g.y); h=(-12-4*g.arm,hip+11+g.y); c.hose(a,h,14,-1,1.6); c.glove(h[0],h[1],3.8,-1)
    legs(c,g,hip,14,1.7,3.7,H('3a2a34'),INK,2.4); g.body(c,hip); c.shape(cat([(-4.6,-1),(-4.8,30),(4.8,30),(4.6,-1)],5),H('e8c890'),None,H('b8905a'),(-1.8,1))
    s=1+.4*max(k,0); c.push(0,30,0,s,s); c.shape(cat([(-9,1),(-12,8),(-10,16),(-13,24+fl(0)),(-5,20),(-2,34+fl(1)),(4,21),(9,27+fl(2)),(10,14),(12,7),(9,1),(0,-2)],7),H('ff8a24'),None,R1,(-2.6,1.6)); c.pop()
    c.ell(1,37,8.4,8.8,R1,0,None,R2,(-2,2))
    for q in(-1,1): c.eye(3+q*3.6,38.5,2.9,(.25,0),g.eye,1.25); c.brow(3+q*4,43,3.2,.5*q,1.)
    c.grin(3,33.6,4.2,3+2*max(k,0),3,False); c.pop()
    a=(4,hip+16+g.y); h=(13+3*g.arm+10*max(k,0),hip+14+g.y+8*max(-k,0)); c.hose(a,h,14+5*max(k,0),-1,1.6); c.glove(h[0],h[1],4,.3,'offen')
    if an=='atk' and k>.1: r=k; c.push(h[0]+5,h[1],-pi/2+.1,r,r*1.5); c.shape(cat([(-5,0),(-8,8),(-4,14),(-3,22+fl(4)),(2,15),(6,20+fl(5)),(8,8),(5,0)]),H('ff8a24'),None,R1,(-1.4,1)); c.shape(cat([(-3,2),(-3,8),(0,12),(4,8),(3,2)]),H('ffe07a'),0); c.pop()
def koch(c,an,u):
    # Boss "Der Umruehrer": riesiger Koch mit Loeffel
    g=G(an,u,17,11,4); w=g.w; k=g.k; hip=26; J=H('3a2c3c'); Jd=H('241a28'); fall=0
    if an=='die':
        if u>.55: return puff(c,(u-.55)/.45,60,42)
    a=(-24,hip+44+g.y); h=(-41-6*g.arm,hip+22+g.y); c.hose(a,h,36,-1,4.4); c.glove(h[0],h[1],9,-1.1)
    legs(c,g,hip,28,4.4,9,H('5a2018'),H('380f0c'),12); g.body(c,hip)
    c.shape(cat([(-28,2),(-38,22),(-33,46),(-14,58),(14,58),(34,46),(40,22),(30,2),(0,-7)]),J,None,Jd,(-6,6)); c.shape(cat([(-12,42),(6,46),(26,42),(36,20),(28,2),(4,-4),(-12,3),(-17,22)]),R1,None,R2,(-3,3.4)); [c.ell(x_,y_,2.4,2.4,H('f2c53a'),0,c.ink*.8) for x_,y_ in((4,33),(4,20))]
    hy=68+1.6*sin(2*w); c.shape(cat([(-15,hy+14),(-22,hy+24),(-17,hy+37),(-5,hy+37),(4,hy+42),(14,hy+36),(24,hy+31),(22,hy+20),(16,hy+13)]),WHITE,None,H('d8c7b4'),(-3.4,3)); c.shape(cat([(-16,hy+9),(-16,hy+16),(0,hy+18),(17,hy+16),(17,hy+9)],5),WHITE,None,H('d8c7b4'))
    c.shape(cat([(-20,hy-4),(-17,hy+9),(0,hy+13),(18,hy+9),(23,hy-4),(15,hy-15),(-12,hy-15)]),H('eab08a'),None,H('bd7a5c'),(-3,3))
    for s in(-1,1): c.eye(6+s*7,hy+3,5,(.2,-.1),g.eye,1.15); c.brow(6+s*8,hy+9.6,7,.42*s,1.9)
    c.grin(7,hy-7,9,6+3*max(k,0),4); [c.shape(cat([(7,hy-3),(7+s*9,hy-1),(7+s*18,hy+4+1.5*sin(w)),(7+s*14,hy-6),(7+s*5,hy-7)]),INK,0) for s in(-1,1)]; c.ell(8,hy-1,4.6,3.8,H('e0705a'),0,None,H('b04838'),(-.8,1)); c.pop()
    a=(26,hip+42+g.y); q=.75-1.35*k if an=='atk' else .5+.12*g.arm; h=(a[0]+(20+9*max(k,0))*cos(q-.5),a[1]+(20+9*max(k,0))*sin(q-.5))
    c.push(h[0],h[1],q+.65); c.shape([(-24,-2.4),(38,-2.8),(38,2.8),(-24,2.4)],H('b87a3c'),None,H('8a5426'),(0,1.8)); c.ell(50,0,17,11.5,H('b87a3c'),0,None,H('8a5426'),(-1,2)); c.ell(51,0,11,6.6,H('6a3c1a'),0,c.ink*.8); c.pop(); c.hose(a,h,32,-1,4.4); c.glove(h[0],h[1],9.4,q)
F={'skeleton':(tod(skelett),96,74,38,66),'slime':(schleim,124,84,62,68),'golem':(tod(golem,26,18),134,88,64,80),'crows':(kraehen,150,86,64,78),'ghost':(tod(geist,18,26),100,76,42,70),'devil':(tod(teufel,18,18),104,80,42,72),
 'mushroom':(tod(pilz),84,58,38,52),'wisp':(irrlicht,56,70,28,64),'imp':(tod(diener,11,7),44,36,20,31),'wizard':(tod(beschwoerer,18,18),88,82,40,74),'goblin':(tod(tinte,13,11,H('e8b8a0'),H('b87a68')),86,58,40,52),'flying-eye':(tod(auge,13,14,H('e8b8a0'),H('b87a68')),80,62,36,48),'evil-wizard':(tod(streich,17,22,H('e8b8a0'),H('b87a68')),114,112,38,104),'boss':(koch,250,172,96,160)}
ROWS=['move','idle','atk','hit','die']
def one(n):
    if n=='ket':
        w,h,ox,oy=190,176,95,166; M=16; o=Image.new('RGBA',(w*S*M//2,h*S*8))
        for st in range(4):
            for i in range(M): c=T(w,h,ox,oy,1.5); kessel(c,st,i/M); o.paste(c.out(),((i%8)*w*S,(st*2+i//8)*h*S))
        o.save('t/ket.png'); return n,{'w':w,'h':h,'cols':8,'cnt':[8]*8,'ox':ox,'oy':oy,'top':8}
    f,w,h,ox,oy=F[n]; o=Image.new('RGBA',(w*S*N,h*S*5))
    for r,an in enumerate(ROWS):
        for i in range(N): c=T(w,h,ox,oy,1.9 if n=='boss' else 1.1 if n=='imp' else 1.25); f(c,an,i/N if an in('move','idle') else i/(N-1)); o.paste(c.out(),(i*w*S,r*h*S))
    o.save(f't/{n}.png'); return n,{'w':w,'h':h,'cols':N,'cnt':[N]*5,'ox':ox,'oy':oy,'top':8}
if __name__=='__main__':
    L=sys.argv[1:] or ['ket']+list(F)
    with Pool(4) as p: R=dict(p.map(one,L,1))
    try: m=json.load(open('t/meta.json'))
    except Exception: m={}
    m.update(R); json.dump(m,open('t/meta.json','w'))

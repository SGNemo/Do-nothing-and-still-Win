# Mischungen und weitere Bosse
from neu import *
import neu as N_
BONE,BD=H('fff0b4'),H('dcb862')
def koloss(c,an,u):
    # Skelett + Golem: Riese aus Knochen mit Herzchenhose und Blume
    g=G(an,u,11,7,3); w=g.w; k=g.k; hip=16; wb=.09*sin(w) if an=='move' else 0
    def faust(i):
        s=(-1,1)[i]; sch=(s*21,hip+33+g.y); h=(s*34+7*s*sin(w)*(an=='move')*s,hip+8+5*cos(w+i*pi)*(an=='move'))
        if an=='atk': h=(lerp(s*30,s*10,min(1,abs(k)))+(28*k if k>0 else 0),lerp(hip+6,hip+80,-k) if k<0 else lerp(hip+6,8,min(k,1)))
        c.hose(sch,h,34 if an!='atk' else 46,s,2.6,BONE)
        for q in(-6.5,0,6.5): c.ell(h[0]+q,h[1]-6.5,3.8,5.4,BONE,0,None,BD)
        c.shape(cat([(h[0]-11,h[1]-3),(h[0]-10,h[1]+8),(h[0],h[1]+11),(h[0]+10,h[1]+8),(h[0]+11,h[1]-3),(h[0],h[1]-5)],5),BONE,None,BD,(-1.6,2))
    faust(0); legs(c,g,hip,17,2.6,6.4,H('e0483a'),H('9c2820'),9)
    c.push(0,hip+g.y,g.lean+wb,g.sx,g.sy); c.line([(0,2),(0,40)],3)
    for i,r in enumerate((15,19,20)): c.shape(cat([(-r,13+i*9),(0,10+i*9),(r,13+i*9),(r*.92,18.4+i*9),(0,15.6+i*9),(-r*.92,18.4+i*9)]),BONE,None,BD,(-1.4,1.8))
    c.shape(cat([(-18,10),(18,10),(20,-6),(4,-7),(0,-1),(-4,-7),(-20,-6)],5),WHITE,None,H('d9cfe0'),(-2,1.6))
    for x,y in((-11,3),(10,4),(0,6)): c.shape(cat([(x,y-4),(x-4,y+1),(x-2,y+3.2),(x,y+1.6),(x+2,y+3.2),(x+4,y+1)],4),H('f0452e'),0)
    hop=abs(4*sin(w)) if an=='move' else 1.5+1.5*sin(w*2) if an=='idle' else 0; c.push(3,46+hop,.1*sin(w)-.08*k)
    c.shape(cat([(-19,9),(-15,25),(2,30),(19,24),(22,8),(16,-3),(14,-10),(-2,-10),(-8,-3),(-17,-1)]),BONE,None,BD,(-2.8,3.4))
    c.shape(cat([(-17,19),(-11,29),(2,34),(15,29),(20,19),(12,22),(6,18),(0,23),(-6,18.6),(-11,23)]),H('4fc04a'),None,H('2f8a3a'),(-.8,1.4))
    b=(2*sin(w*2),42); c.line([(0,33),b],.9,H('2f8a3a')); [c.ell(b[0]+4*cos(q*1.257+w),b[1]+4*sin(q*1.257+w),2.6,2.6,H('ffb0d8'),0,c.ink*.6) for q in range(5)]; c.ell(b[0],b[1],2.2,2.2,H('ffd83c'),0,c.ink*.6)
    augen(c,5,9,8,7.4,5.4,g); auf=3+5*max(k,0)+1.5*sin(w*2); c.shape(cat([(-6,-8-auf),(-5,-4-auf*.4),(16,-4-auf*.4),(17,-8-auf),(13,-14-auf),(-2,-14-auf)],5),BONE,None,BD,(-1.2,1.6)); [c.line([(q,-5.5-auf*.6),(q,-10-auf)],.6) for q in(0,5.4,11)]
    c.pop(); c.pop(); faust(1)
def vulkan(c,an,u):
    # Bombenschleim + Feuerteufel: Schleim mit Krater und Schnurrbart
    g=G(an,u); w=g.w; y=0; q=1; A1=H('ff8a1e'); A2=H('d0480e'); Y=H('ffe23c')
    if an=='move': y=15*max(0,sin(w)); q=1+.24*max(0,sin(w))-.32*max(0,-sin(w))
    if an=='atk': q=1+.45*ease(u*1.2)+.05*sin(u*50)
    if an=='idle': q=1+.08*sin(w*2)
    if an=='hit': q=g.sy
    if an=='die': return puff(c,u,34,18,H('ffc07a'),H('f08a30'))
    c.push(0,y,0,1/q**.6 if an!='atk' else q**.7,q); fl=lambda z:4*sin(w*2+z*2)
    for x,hh in((-7,16),(0,26),(7,14)): hh=hh*(1.6 if an=='atk' else 1); c.shape(cat([(x-5,38),(x-5,42+hh*.4),(x,42+hh+fl(x)),(x+5,42+hh*.4),(x+5,38)]),Y,None,H('ff9a2e'),(-1.4,1))
    c.shape(cat([(-29,1),(-31,12),(-22,28),(-13,40),(13,40),(24,28),(33,12),(31,1),(18,-1),(9,2),(-3,-1),(-14,2),(-22,-1)]),A1,None,A2,(-4,4.6))
    c.ell(0,40,13.6,4,H('8a2a10')); c.ell(0,39.6,10,2.4,Y,0,0)
    for x,l in((-9,12),(10,16)): l+=3*sin(w+x); c.shape(cat([(x-3.4,40),(x-3,40-l),(x,36-l),(x+3,40-l),(x+3.4,40)]),Y,c.ink*.7)
    augen(c,5,23,8,7.4,5,g,(.1,0),1.15); c.grin(5,10,11,7+4*max(0,g.k),4); zz=2.4*sin(w*2)
    for s in(-1,1): c.shape(cat([(5,15),(5+s*10,17),(5+s*19,13+zz),(5+s*26,21+zz),(5+s*21,21.6+zz),(5+s*17,17+zz),(5+s*9,9.6),(5,11.6)]),H('8a3f1c'),c.ink*.8)
    nase(c,6,16.4,5,4.2,H('ff6a5a'),H('c03a2a')); c.pop()
def gewitter(c,an,u):
    # Irrlicht + Kraehen: Wolke mit Fliegerbrille, zwei Kraehen, Blitze
    g=G('idle',u); w=g.w=2*pi*u; k=key(u,(0,0),(.45,-1),(.7,1),(1,0)) if an=='atk' else 0; y=44+4*sin(w); C1,C2=H('4ac8f0'),H('2486c0'); g.eye='kreuz' if an in('hit','die') else 'auf'
    if an=='die' and u>.25: return puff(c,(u-.25)/.75,36,30,H('a8e8ff'),H('5cb0e0'))
    for i in(0,1): a=w+i*pi; 
    kraehe(c,-36+4*cos(w),y+20+6*sin(w*2),w*2,.8,.1,an,(.4,0),0)
    bl=lambda x,l,r=0:c.push(x,y-12,r) or c.shape([(-2,0),(4,0),(1,-l*.4),(5,-l*.4),(-3,-l),(-1,-l*.55),(-5,-l*.55)],H('ffe23c'),None,H('f0a01e'),(-.8,.6)) or c.pop()
    n=1.0+.9*max(k,0); on=[.6+.5*abs(sin(w+i*1.4)) for i in range(3)]
    for i,x in enumerate((-16,2,19)): bl(x,20*n*on[i],.1*(i-1))
    c.push(0,y,-.1*k,1+.06*sin(w*2),1-.06*sin(w*2)); c.shape(cat([(-28,-8),(-34,2),(-27,12),(-18,13),(-12,23),(4,25),(13,18),(24,18),(32,8),(29,-6),(16,-11),(2,-9),(-14,-11)],7),C1,None,C2,(-4,4)); c.shape(cat([(-22,6),(-18,10),(-10,17),(-8,14),(-15,7)]),H('d6f6ff'),0)
    c.line([(-28,7),(28,9)],1.8,H('6b4a2a')); 
    for q,r in((-1,8.4),(15,6.6)): c.ell(q,7,r+1.8,r+1.8,H('8a5a30')); c.eye(q,7,r-.2,(.3 if q<5 else -.2,.1*sin(w)),g.eye,1.05)
    c.shape([(3,1),(24,-3.6),(4,-6)],H('ff9a2e'),None,H('d86a14'),(0,1)); c.pop(); kraehe(c,34+4*cos(w+2)+12*max(k,0),y-12+6*sin(w*2+2),w*2+2,.85,-.3*k,an,(.3,0),1)
def ritter(c,an,u):
    # Geist + Skelett: Bettlaken mit Ritterhelm, Schwert und Schild
    g=G(an,u,12,9,3.4); w=g.w; k=g.k; hip=15; W1,Wd=H('ffbfe0'),H('e07ab4'); S1,S2=H('5aa4f0'),H('2f6cb4'); y=10+g.y; le=.3*(an=='move')+.4*max(k,0)-.2*max(-k,0); Q=g.sy
    for i in(0,1): f=g.f[i]; c.hose(((-5,5)[i],hip+g.y),(f[0]+(-1,1)[i],f[1]+4),17,1,1.9,WHITE); c.shoe(f[0]+(-1,1)[i],f[1],f[2],5.4,H('3f6bff'),H('2440b4'))
    st=.1*sin(w); c.push(6,hip+g.y+2,.42+st); c.shape([(-30,-1.8),(26,-1.8),(26,1.8),(-30,1.8)],H('b87a3c'),None,H('8a5426'),(0,1.2)); c.pop()
    c.push(6+27*cos(.42+st),hip+g.y+2+27*sin(.42+st),.15*sin(w*2)); PF,PD=H('ff9a3c'),H('c8621a'); c.shape(cat([(-9,-2),(-10,14),(-4,20),(-12,16),(-15,6),(-13,-4)],5),H('f0452e'),c.ink*.9)
    c.shape(cat([(-6,-6),(-8,10),(-3,20),(0,26),(4,20),(12,15),(21,8),(20,1),(10,2),(4,-7)],6),PF,None,PD,(-1.6,2)); c.eye(4,13,3.6,(.3,.1),g.eye,1.2); c.line([(9,3.4),(17,4.4)],.7); c.ell(18,7.4,.9,1.2,INK,0,0); c.pop()
    bot=[(-19-8*le+v*39,y+(0 if i%2 else 6)+2.4*sin(w*2+i)) for i,v in enumerate(np.linspace(0,1,7))]
    c.shape(cat([(-16-4*le,y+20),(-13+4*le,y+42*Q),(0+7*le,y+48*Q),(14+7*le,y+42*Q),(19,y+20)]+bot[::-1],7),W1,None,Wd,(-3.4,3)); 
    c.shape([(-9,y+10),(-1,y+9),(0,y+17),(-8,y+18)],H('ffe04a'),c.ink*.6)
    hs=(-15-3*g.arm,y+22); c.push(hs[0],hs[1],.1*g.arm); c.shape(cat([(-10,10),(0,12),(10,10),(9,-4),(0,-14),(-9,-4)],6),H('ffd23c'),None,H('d8941a'),(-1.6,2)); c.shape(cat([(0,-7),(-6,1),(-3,5),(0,2.4),(3,5),(6,1)],4),H('f0452e'),c.ink*.6); c.pop()
    c.push(1+8*le,y+43*Q,-.06-.12*k+.05*sin(w),1/Q**.5,Q**.5); c.shape(cat([(-2,20),(-9,30+2*sin(w)),(-20,29+3*sin(w)),(-24,20+3*sin(w)),(-14,22),(-6,16)]),H('f0452e'),None,H('ac2018'),(0,1.6))
    c.shape(cat([(-16,-7),(-17,6),(-10,18),(3,21),(15,16),(19,4),(17,-7),(2,-10)],7),S1,None,S2,(-3,3)); c.shape(cat([(-8,-5),(-9,7),(0,10),(17,8),(17,-4),(4,-7)],6),H('3a1a34'),c.ink*.8)
    augen(c,5,1.4,5.6,5.4,3.9,g,(.2,0),1.15); c.push(-10,9,.32+.12*sin(w*2)+.5*max(k,0)); c.shape(cat([(0,-2),(3,4),(26,4),(28,-1),(14,-3)],5),H('8cc4ff'),None,S1,(0,1.2)); c.pop(); c.pop()
    a=(14+4*le,y+24); q=.85-1.6*k if an=='atk' else .85+.2*g.arm; h=(a[0]+(15+8*max(k,0))*cos(q-.5),a[1]+(15+8*max(k,0))*sin(q-.5)); c.hose(a,h,18,-1,1.8)
    c.push(h[0],h[1],q); c.shape([(2,-2.6),(30,-3.8),(38,1),(30,4.2),(2,2.6)],H('eaf2f8'),None,H('a7b9cc'),(0,2)); c.shape([(0,-6.6),(3.6,-6.6),(3.6,6.6),(0,6.6)],H('ffb52e')); c.pop(); c.glove(h[0],h[1],5,q)
def spore(c,an,u):
    # Pilz + Bombenschleim: dicke Pilzbombe mit Lunte
    g=G(an,u,9,8,3); w=g.w; k=g.k; hip=8; L1_,L2_=H('cdee2e'),H('8cb414')
    if an=='die' and u>.2: return puff(c,(u-.2)/.8,34,20,H('ffc0dc'),H('e080b0'))
    gr=1+.25*max(0,u if an=='atk' else 0); a=(-14,hip+14+g.y); h=(-24-4*g.arm,hip+9+g.y); c.hose(a,h,13,-1,1.7); c.glove(h[0],h[1],5,-.8); legs(c,g,hip,10,1.9,5,H('3fa89a'),H('256e68'),6)
    c.push(0,hip+g.y,g.lean,g.sx*gr,g.sy*gr); c.shape(cat([(-15,0),(-20,10),(-16,24),(0,29),(17,24),(21,10),(16,0),(0,-3)],7),L1_,None,L2_,(-3,3)); c.shape(cat([(-16,12),(-13,20),(-10,20),(-13,11)],5),H('f6ffb4'),0)
    if an=='atk': c.grin(5,7,10,7,5)
    else: c.grin(5,7.4,9,6,2); c.shape(cat([(5,3.6),(11,4),(14+2*sin(w),-3),(9.6+2*sin(w),-6),(6,-3)]),H('ff7a8c'),c.ink*.8,H('d04a64'),(-.8,.8))
    augen(c,5,17,6.6,6.2,4.4,g,(.2,-.1),1.15); nase(c,7,11.4,4,3.3,H('ff9aa0'),H('d8606c'))
    c.push(-1,25,.13*sin(w*2+.6)-.1*k); c.shape(cat([(-30,-3),(-28,9),(-15,22),(2,26),(19,21),(31,8),(31,-3),(14,-3),(-12,-3)]),H('f0402c'),None,H('ac2018'),(-3.6,3.4)); [c.ell(x_,y_,r,r*.8,WHITE,0,c.ink*.6) for x_,y_,r in((-17,9,5),(0,17,5.6),(18,8.4,4.8),(1,3.6,3))]
    c.shape(cat([(-7,24),(-6,31),(7,31),(8,24)],5),H('3b3b50'),None,H('26263a'),(-1,1)); c.line(q3((0,31),(2+3*sin(w),37),(8,39)),1.1,H('d8b070')); r=5+1.4*sin(u*40)+(4*u if an=='atk' else 0); c.shape(star(8.6,39.6,r*1.5,r*.6,7,u*8),H('ffe04a'),c.ink*.8); c.pop(); c.pop()
    a=(16,hip+14+g.y); h=(28+4*g.arm+10*max(k,0),hip+10+g.y+10*max(-k,0)); c.hose(a,h,14+5*max(k,0),-1,1.7); c.glove(h[0],h[1],5,.2)
    for i in range(4): v=(u+i*.27)%1; c.ell(-30+i*20+4*sin(w+i),20+44*v,2.4*sin(pi*v)+.3,2.4*sin(pi*v)+.3,H('ff8ac0'),0,c.ink*.6)
def drache(c,an,u):
    # Feuerteufel + Irrlicht: runder Drache, viel zu kleine Fluegel
    g=G(an,u,13,9,3.6); w=g.w; k=g.k; hip=18; T1,T2=0,0; flg=16+4*sin(w*2) if an in('move','idle') else 16*(1-u) if an=='die' else 14; g.y+=flg; g.f=[(-9+3*sin(w),flg-8,-.5),(7+3*sin(w+1),flg-9,-.4)]; T1,T2=H('24d0c0'),H('0f8a90'); Y,Yd=H('ffe23c'),H('eca01e'); fl=sin(w*3)
    c.push(0,hip+g.y,g.lean*.6,g.sx,g.sy); c.shape(cat([(-14,2),(-34,-4),(-48,6+4*sin(w)),(-52,18+5*sin(w)),(-44,16+4*sin(w)),(-34,8),(-14,20)]),T1,None,T2,(-1,2.4)); sw=(-52,20+5*sin(w)); c.shape(cat([(sw[0]-5,sw[1]-3),(sw[0]-8,sw[1]+8),(sw[0]-1,sw[1]+18+3*fl),(sw[0]+6,sw[1]+8),(sw[0]+4,sw[1]-3)]),H('ff8a2e'),None,H('e04a14'),(-1.2,1)); c.pop()
    legs(c,g,hip,19,3,8,H('ff8a2e'),H('b8500e'),9); c.push(0,hip+g.y,g.lean,g.sx,g.sy)
    [(c.push(sx*14,34,sx*(-.1-.55*fl),sx,1),c.shape(cat([(0,-5),(8,14),(26,30),(48,34),(42,20),(50,10),(36,8),(34,-4),(20,0)],5),H('ff8a2e'),None,H('d0480e'),(-1.6,2)),c.line([(6,6),(44,30)],.7,H('d0480e')),c.line([(8,3),(45,11)],.7,H('d0480e')),c.pop()) for sx in(-1,1)]
    c.shape(cat([(-20,-1),(-26,16),(-18,38),(0,46),(18,38),(26,16),(20,-1),(0,-6)]),T1,None,T2,(-4,4)); c.shape(cat([(-8,0),(-11,16),(-3,32),(12,34),(22,20),(19,2),(6,-4)]),Y,None,Yd,(-2,2.4)); [c.line(q3((-9+i*.6,6+i*8),(5,3+i*8),(20-i*.6,8+i*8)),.6,Yd) for i in range(3)]
    c.shape(cat([(-24,6),(0,2),(24,6),(20,-4),(7,-9),(0,-4),(-7,-9),(-20,-4)],5),H('ff6fb4'),None,H('c83a86'),(-1,1.4)); [c.ell(x_,y_,1.7,1.7,WHITE,0,0) for x_,y_ in((-14,1),(-4,-1),(7,-1),(16,1.4))]
    c.push(6,46,-.14*k+.05*sin(w)); [c.shape(cat([(-20+i*2,8+i*9),(-29+i*3,14+i*10),(-18+i*3,17+i*8)],4),H('ff8a2e'),None,H('d0480e'),(-.6,1)) for i in range(3)]
    for s in(-1,1): c.shape(cat([(s*8,28),(s*13,30),(s*17,42),(s*9,37)]),CREAM,None,H('cdb98a'),(-.6,1))
    c.shape(cat([(-19,4),(-19,22),(-6,33),(9,32),(16,22),(32,19),(39,10),(34,1),(14,-5),(-10,-5)]),T1,None,T2,(-3,3.4)); o=max(k,0); c.shape(cat([(8,2),(36,4),(34,-2-15*o),(20,-6-17*o),(8,-4-10*o)],5),H('6b1420'),c.ink*.8); [c.shape([(x_,3),(x_+5,3.4),(x_+2.4,-2.4)],WHITE,c.ink*.5) for x_ in(12,20,28)]
    augen(c,3,20,8,8,5.8,g,(.3,-.05),1.15); [c.ell(x_,14.4,1.5,2,INK,0,0) for x_ in(29,34)]; zz=2.6*sin(w*2)
    for s,l in((-1,20),(1,16)): c.shape(cat([(31,9),(31+s*8,10),(31+s*l*.8,5+zz),(31+s*l*1.15,11+zz),(31+s*l,1+zz),(31+s*8,4)]),H('8a3f1c'),c.ink*.8)
    if k>.2: r=k; c.push(38,-4,-pi/2+.1,r,r*1.7); c.shape(cat([(-6,0),(-11,12),(-7,22),(-5,34+4*fl),(2,25),(8,31-4*fl),(11,12),(6,0)]),H('ff8a2e'),None,H('e0481a'),(-1.6,1)); c.shape(cat([(-3,2),(-5,12),(0,20),(6,12),(3,2)]),Y,0); c.pop()
    c.pop()
    for s in(-1,1): a=(s*18+4,30); h=(s*24+8+3*sin(w+s)+6*max(k,0),18+3*cos(w+s)+8*max(-k,0)); c.hose(a,h,15,s,2.2,T1); c.glove(h[0],h[1],5,.3*s)
    c.pop()
# ---------- Bosse, schwarz-weiss
def deckel(c,an,u,sitz=False):
    g=G(an,u,18,14,5); w=g.w; k=g.k; hip=30; c.dk=False; hy=0; big=1
    if an=='die' and u>.5: return puff(c,(u-.5)/.5,60,44,*PG)
    if sitz: hip=0; g.y=abs(3*sin(w*2)) if an!='hit' else 0
    elif an=='atk': hy=44*max(0,sin(pi*min(1,u/.66)))if u<.66 else 0; g.y+=hy; g.f=[(-8,hy*.8,-.3),(8,hy*.8,-.3)]; g.sy=1.12 if u<.6 else 1-.4*sin(pi*(u-.6)/.4) if u>.6 else 1; g.sx=1/g.sy; g.lean=0
    if not sitz: legs(c,g,hip,34,4,10,M2,K1,16)
    def arm(s):
        a=(s*46,hip+14+g.y); h=(s*(66+4*sin(w+s)),hip+(32 if an=='atk' else 4+6*sin(w*2+s))+g.y); 
        if sitz: h=(s*50,-14)
        c.hose(a,h,30,s,3.6); c.glove(h[0],h[1],9.5,(.4 if s>0 else 2.7) if not sitz else -1.5,'offen')
    arm(-1); arm(1); c.push(0,hip+g.y,g.lean+(.07*sin(w) if an=='move' else 0),g.sx,g.sy)
    c.shape(cat([(-56,2),(-54,14),(-40,32),(-18,43),(18,43),(40,32),(54,14),(56,2)],7),M1,None,M2,(-6,6)); c.shape(cat([(-44,16),(-34,29),(-22,36),(-20,31),(-32,23),(-39,12)],6),L1,0)
    c.shape(cat([(-62,-5),(-63,3),(-54,7),(0,3),(54,7),(63,3),(62,-5),(0,-9)],7),K1,None,K0,(0,2.4)); [c.ell(x_,1-abs(x_)*-.05,2,2,L2,0,c.ink*.6) for x_ in(-48,-24,48)]
    c.shape(cat([(-8,42),(-9,50),(9,50),(8,42)],5),K1); wob=3*sin(w*2); c.ell(wob*.4,57,15,8.6,K1,0,None,K0,(-2,2.6)); c.ell(wob*.4-5,60,4,1.8,M1,0,0)
    c.shape(cat([(-20,7),(-19,28),(0,34),(32,31),(42,16),(38,5),(8,2)],6),L1,None,L2,(-3,3))
    for s in(-1,1): boese(c,11+s*11,20,7.4,g,s)
    zaehne(c,12,8.6,17,6 if an!='atk' else 7,7); c.pop()
def gourmet(c,an,u):
    # frisst Anfuehrer: Ei mit Riesenmaul, Zylinder, Monokel, Lätzchen, Gabel
    g=G(an,u,15,10,4); w=g.w; k=g.k; hip=20; c.dk=True; o=max(k,0)*1.0+(.18+.1*sin(w*2) if an in('move','idle') else 0)
    if an=='die' and u>.55: return puff(c,(u-.55)/.45,62,46,*PG)
    a=(-38,hip+44+g.y); h=(-58-6*g.arm,hip+24+g.y); c.push(h[0],h[1],2.0+.1*g.arm); c.shape(cat([(-4,-3),(24,-5),(44,-3),(46,2),(24,4),(-4,3)],4),L1,None,L2,(0,1.6)); c.pop(); c.hose(a,h,32,-1,4); c.glove(h[0],h[1],9,-1.1)
    legs(c,g,hip,22,4.4,10,M2,K1,16); c.push(0,hip+g.y,g.lean*.7+(.06*sin(w) if an=='move' else 0),g.sx,g.sy)
    c.shape(cat([(-36,0),(-50,26),(-44,56),(-24,78),(6,84),(34,76),(50,54),(54,26),(40,0),(0,-9)]),K1,None,K0,(-7,7))
    c.shape(cat([(-14,30),(8,24),(44,30),(48,12),(30,-3),(6,-6),(-14,6)],6),WHITE,None,L2,(-2.6,3)); [c.shape([(x_,y_),(x_+7,y_),(x_+7,y_-7),(x_,y_-7)],M1,0) for x_,y_ in((-6,20),(8,20),(22,20),(1,13),(15,13),(29,13),(8,6),(22,6))]
    mh=9+34*o; c.shape(cat([(-26,48),(8,45),(48,50),(46,46-mh*.7),(28,42-mh),(-4,42-mh),(-24,46-mh*.7)],7),INK,None); c.shape(cat([(-8,40-mh*.75),(10,41-mh*.62),(32,41-mh*.75),(26,43-mh),(0,43-mh)],5),RED,0)
    for i in range(6): x_=-20+i*11.4; c.shape([(x_,48),(x_+10.4,48.4),(x_+9,40.4),(x_+1.4,40.4)],WHITE,c.ink*.6)
    if o>.4: [c.shape([(-10+i*11,42-mh*.86),(-1+i*11,42-mh*.86),(-2+i*11,49-mh*.86),(-9+i*11,49-mh*.86)],WHITE,c.ink*.6) for i in range(4)]
    for s in(-1,1): boese(c,10+s*12,63,7,g,s)
    if g.eye!='kreuz': c.line(el(22,63,10.6,10.6),1.5,L1); c.line(q3((32,60),(42,48),(38,36)),.6,L1)
    for s in(-1,1): zz=2*sin(w*2); c.shape(cat([(12,53),(12+s*14,56),(12+s*24,63+zz),(12+s*22,54+zz),(12+s*10,49)]),M2,c.ink*.8)
    c.push(-4,80,.12+.08*sin(w*2)); c.shape(cat([(-30,-3),(-30,3),(0,6),(30,3),(30,-3),(0,-5)],6),K1,None,K0,(0,1.6)); c.shape([(-19,3),(-22,36),(22,36),(19,3)],K1,None,K0,(-5,3)); c.shape([(-19.4,5),(-20.2,13),(20.2,13),(19.4,5)],L1,c.ink*.7); c.pop(); c.pop()
    a=(42,hip+44+g.y); q=1.2-1.5*k if an=='atk' else 1.2+.14*g.arm; h=(a[0]+(22+14*max(k,0))*cos(q-.7),a[1]+(22+14*max(k,0))*sin(q-.7)); c.push(h[0],h[1],q); c.shape([(-16,-2.4),(34,-2.4),(34,2.4),(-16,2.4)],M1,None,M2,(0,1.6)); c.shape(cat([(32,-3),(40,-11),(46,-11),(46,11),(40,11),(32,3)],4),M1,None,M2,(0,1.6)); [c.shape([(44,z-1.8),(64,z-1.2),(64,z+1.2),(44,z+1.8)],M1,c.ink*.8) for z in(-8.6,0,8.6)]; c.pop(); c.hose(a,h,34,-1,4); c.glove(h[0],h[1],9.4,q)
def deckelk(c,an,u):
    # liegt benommen auf dem Knauf, Beine zappeln, Sterne kreisen
    w=2*pi*u; kip=.13*sin(w); c.dk=False
    if an=='die' and u>.4: return puff(c,(u-.4)/.6,60,34,*PG)
    c.push(0,18,kip)
    for s in(-1,1): f=(s*16+10*sin(w*2+s),54+5*cos(w*2+s*2)); c.hose((s*12,28),f,30,s,4); c.shoe(f[0],f[1],.5*s+.3*sin(w*2),10,M2,K1)
    c.ell(0,-6,14,9,K1,0,None,K0,(-2,2)); c.shape(cat([(-9,0),(-8,8),(8,8),(9,0)],5),K1)
    c.shape(cat([(-56,36),(-54,24),(-40,10),(-18,2),(18,2),(40,10),(54,24),(56,36)],7),M1,None,M2,(-5,4)); c.shape(cat([(-62,32),(-63,39),(0,36),(63,39),(62,32),(0,29)],7),K1,None,K0,(0,2.4))
    c.shape(cat([(-24,28),(-22,13),(0,6),(26,10),(34,20),(30,29),(4,30)],6),L1,None,L2,(-2,2))
    for s in(-1,1):
        x=8+s*10; p=[(x+(1+i*.34)*cos(i*.62+w),18+(1+i*.34)*sin(i*.62+w)) for i in range(16)]; c.ell(x,18,7,7.4,WHITE,0,c.ink*.75); c.line(p,.7,RED)
    c.line(q3((2,10),(8,13+sin(w)),(16,10)),1); 
    for s in(-1,1): h=(s*70,22+5*sin(w+s)); c.hose((s*50,28),h,24,-s,3.4); c.glove(h[0],h[1],8.5,-.6 if s>0 else 3.6,'offen')
    c.pop()
    for i in range(4): a=w+i*pi/2; c.shape(star(34*cos(a),88+7*sin(a),7,3,5,w),H('ffd83c'),c.ink*.7)
def deckelsitz(c,an,u): deckel(c,an if an!='move' else 'idle',u,True)
F2={'mix-knochenkoloss':(tod(koloss,34,40),188,140,78,128),'mix-vulkanschleim':(vulkan,146,148,72,132),'mix-gewitterschwarm':(gewitter,170,112,80,96),'mix-geisterritter':(tod(ritter,24,34,H('ffd6ec'),H('eaa0cc')),190,130,72,106),'mix-sporenbombe':(spore,124,124,60,108),'mix-drache':(tod(drache,34,40,H('b8f4e8'),H('6ad0c4')),300,168,128,152),
 'boss-deckel':(deckel,250,196,125,184),'boss-deckel-sitz':(deckelsitz,220,136,110,96),'boss-deckel-benommen':(deckelk,196,150,98,128),'boss-feinschmecker':(gourmet,258,196,100,176)}
INKS={'mix-drache':1.6,'mix-knochenkoloss':1.6}
def one(n):
    f,w,h,ox,oy=F2[n]; o=Image.new('RGBA',(w*S*N,h*S*5))
    for r,an in enumerate(A.ROWS):
        for i in range(N): c=T(w,h,ox,oy,1.9 if n[:4]=='boss' else INKS.get(n,1.4)); f(c,an,i/N if an in('move','idle') else i/(N-1)); o.paste(c.out(),(i*w*S,r*h*S))
    o.save(f't/{n}.png'); return n,{'w':w,'h':h,'cols':N,'cnt':[N]*5,'ox':ox,'oy':oy,'top':8}
if __name__=='__main__':
    L=sys.argv[1:] or list(F2)
    with Pool(4) as p: R=dict(p.map(one,L,1))
    m=json.load(open('t/meta.json')); m.update(R); json.dump(m,open('t/meta.json','w'))

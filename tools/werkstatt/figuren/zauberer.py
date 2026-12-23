# Was der Beschwoerer ausser Laufen, Warten und Zaubern noch treibt. truppen.py haengt diese Bewegungen an seine an (dazu()).
# Kuerzel, Name im Spiel (scripts/beschwoerer.gd), Bilder je Sekunde, Schleife, Anzahl
from trickfilm import *
MEHR=[('ren','rennt',24,True,12),('jub','jubelt',16,True,10),('duc','duckt',14,True,6),('wed','wedelt',16,True,8),('wir','wirft',16,False,10),('lie','liest',8,True,14),('kos','kostet',10,False,16),('sto','stolpert',16,False,14)]
V,Vd=H('8a5cd0'),H('5c3a98'); HOLZ=H('a8683a')
def ph(t,a,b): return min(1,max(0,(t-a)/(b-a)))
def stab(c,x,y,r,gl=1):
    c.push(x,y,r); c.line([(0,-22),(0,20)],1.3+c.ink*.5); c.line([(0,-22),(0,20)],1.1,HOLZ); c.ell(0,23.5,4.4*gl,4.4*gl,H('7fdc5a'),0,None,H('4a9c3c'),(-.9,1)); c.pop()
def kutte(c,g,hip,sm=0,kopf=(0,0),dreh=0,zi=0,auge='auf',blick=(.3,0),gross=1,mund=None,ba=0,braue=0):
    # Robe und Kopf wie in truppen.beschwoerer, Haltung frei waehlbar
    g.body(c,hip); c.shape(cat([(-13-sm,-4+abs(sm)*.4),(-9,8),(-7,18),(6,18),(9,8),(10-sm*.5,-3),(4-sm*.8,-5),(-4-sm,-3)]),V,None,Vd,(-2,2))
    c.push(kopf[0],26+kopf[1],dreh); c.shape(cat([(-10,-7),(-12,3),(-9,12),(-14+zi,18-abs(zi)*.5),(-2,15),(7,9),(10,0),(7,-8),(0,-10)]),V,None,Vd,(-2,2)); c.ell(3,0,7,7.6,H('3a2468')); c.ell(2.4,-.6,5.8,5.6,H('f0c8a0'),0,0)
    c.shape(cat([(-3,-2),(-3,-9),(1+ba,-16+abs(ba)*.4),(5+ba*.6,-13),(8,-8),(8,-2),(3,-4)]),WHITE,None,H('cfd0dc'),(-1,1.4))
    [c.eye(3.4+s*2.9,1.8,2.5*gross,blick,auge,1.4) for s in(-1,1)]
    for s in(-1,1): b=braue; c.shape(cat([(3.4+s*1.0,8.6+b),(3.4+s*4.8,7.6+b*.4),(3.4+s*5.6,5.6+b*.4),(3.4+s*1.2,6.8+b)],4),WHITE,c.ink*.6)
    if mund: c.ell(4,-4.8,*mund,H('6b1420'),0,c.ink*.6)
    c.ell(4.4,-2.4,1.9,1.5,H('e08a78'),0,c.ink*.7); c.pop(); c.pop()
def arm(c,a,h,L=16,s=-1,m='faust',r=0,z=3.9): c.hose(a,h,L,s,1.6); c.glove(h[0],h[1],z,r,m)
def zauberer(c,an,u,e):
    w=2*pi*u; hip=13; BE=(14,1.6,3.6,H('5a4636'),H('3a2c20'),3)
    if an=='ren': # Panik: Arme hoch, Robe fliegt, Stab im Schlepp
        g=Gang('move',u,13,11,4,e=dict(neig=-.26)); q=g.w*2
        stab(c,-14,hip+27+g.y+1.5*sin(q),1.15+.08*sin(q)); arm(c,(-5,hip+14+g.y),(-13,hip+27+g.y+1.5*sin(q)),16,1)
        arm(c,(6,hip+15+g.y),(27+2*sin(q*2),hip+33+g.y+3*cos(q*2)),25,-1,'offen',1.1); legs(c,g,hip,*BE); kutte(c,g,hip,7*sin(q-1.7)-3,(2,1.6*sin(q-1)),-.06,-7-3*sin(q-2),'auf',(.45+.25*sin(w),0),1.35,(3,3.6),-5-2*sin(q),1.6)
        c.schweiss(-9,hip+38+g.y,(2*u)%1,2)
    if an=='jub': # Luftsprung, Stab hoch
        g=Gang('idle',u); j=max(0,sin(w)); t=max(0,-sin(w)); g.y=15*j; g.sy=1+.14*j-.2*t; g.sx=1/g.sy; g.f=[(-5-3*j,g.y*1.0,-.5*j),(5+3*j,g.y*.9,.5*j)]
        arm(c,(-5,hip+14+g.y),(-15-2*j,hip+24+g.y+9*j),20,-1,'offen',2.2); legs(c,g,hip,*BE); kutte(c,g,hip,-3*j,(0,2*j-2*t),.1*sin(w),-4+8*j,'zu',(.3,.3),1.1,(3.4,3.2+j),-3*j,2)
        h=(13,hip+26+g.y+6*j); stab(c,h[0],h[1],-.35+.25*sin(w),1.15); arm(c,(6,hip+15+g.y),h,20,1)
    if an=='duc': # kauert, Kapuze ins Gesicht gezogen, zittert
        z=.9*sin(w*3); g=Gang('idle',u); g.y=-5; g.sy=.72; g.sx=1.18; g.lean=0; stab(c,-17+z*.3,4.2,1.45); legs(c,g,hip,*BE)
        kutte(c,g,hip,2+z,(1+z,-3),-.12,-6+z,'zu',(0,0),1,(3.4,1.5),z,2); y=hip+15; arm(c,(-5,hip+7),(-6+z,y+6),15,1); arm(c,(7,hip+7),(12+z,y+4),15,-1); c.schweiss(-10,y+12,u,2)
    if an=='wed': # wedelt mit einem Tuch Luft zu
        g=Gang('idle',u); q=sin(w); g.lean=-.10-.05*q; stab(c,-14,hip+9,.14); arm(c,(-5,hip+13),(-13,hip+9),15,1); legs(c,g,hip,*BE); kutte(c,g,hip,2*q,(1,.8*cos(w)),-.05,3*cos(w),'auf',(.5,.3),1.05,(2,2.4),2*cos(w),1)
        h=(19,hip+20+11*q); r=.25+.75*q; c.push(h[0],h[1],r); f=5*cos(w); c.shape(cat([(0,-2),(9,-5-f*.5),(21,-4+f),(23,7+f),(10,8-f*.4),(0,4)],6),H('fff3d6'),None,H('d8c49a'),(0,1.8)); [c.line([(x,-3),(x+1,6)],.5,H('e8504a')) for x in(7,13,18)]; c.pop(); arm(c,(6,hip+15),h,18,-1); c.schweiss(-8,hip+36,u,1)
    if an=='wir': # holt etwas aus der Kutte und wirft es im Bogen in den Kessel
        g=Gang('idle',u); k=key(u,(0,0),(.3,-1),(.5,1.1),(1,0)); g.lean=-.2*k; g.sy=1+.12*k; g.sx=1/g.sy; stab(c,-14,hip+10,.16); arm(c,(-5,hip+13),(-13,hip+10),15,1); legs(c,g,hip,*BE); kutte(c,g,hip,-3*k,(k,0),-.1*k,-5*k,'auf',(.4,.35),1.05,(2.4,2.8) if k>.2 else None,-3*k,1.4*max(0,k))
        h=(key(u,(0,8),(.3,-4),(.5,21),(1,9)),hip+key(u,(0,12),(.3,30),(.5,34),(1,11)))
        if u<.42: c.push(h[0]+3,h[1]+5,u*5); [c.ell(q*3,0,2.6,3.4,H('f0402c') if q else H('fff3d6'),0,c.ink*.7) for q in(-1,1,0)]; c.pop()
        if .4<u<.8: v=ph(u,.4,.8); c.push(24+20*v,hip+42+16*sin(pi*(.25+.4*v)),v*9); [c.ell(q*3,0,2.6,3.4,H('f0402c') if q else H('fff3d6'),0,c.ink*.7) for q in(-1,1,0)]; c.pop()
        arm(c,(6,hip+15),h,20,-1,'offen' if u>.4 and u<.85 else 'faust',1)
    if an=='lie': # liest im Rezeptbuch, blaettert um, zieht die Brauen hoch
        g=Gang('idle',u); stab(c,-13,hip+9,.1); legs(c,g,hip,*BE); b=ph(u,.55,.85); hoch=1 if .3<u<.5 else 0; arm(c,(-5,hip+13),(-4,hip+7),12,1); kutte(c,g,hip,.8*sin(w),(2,-1.4),-.12,1.5*sin(w),'auf',(.35+.25*cos(w*2)*(u<.5),-.35),1.05+.15*hoch,None,.8*sin(w),2.4*hoch)
        y=hip+10; hb=(24-(16*sin(pi*b) if 0<b<1 else 0),y-2+(6*sin(pi*b) if 0<b<1 else 0)); c.hose((6,hip+14),(24,y-4),20,-1,1.6); c.push(15,y,-.12); c.shape([(-12,-6),(0,-8),(12,-6),(12,9),(0,7),(-12,9)],H('b8452e'),None,H('7c2a1e'),(0,1.4)); c.shape(cat([(-10.6,-4),(-5,-4.4),(0,-6),(0,8),(-5,9.6),(-10.6,9.6)],4),CREAM,c.ink*.5); c.shape(cat([(10.6,-4),(5,-4.4),(0,-6),(0,8),(5,9.6),(10.6,9.6)],4),CREAM,c.ink*.5)
        [c.line([(s*3,q),(s*8.4,q+.5)],.35,H('9a8a78')) for s in(-1,1) for q in(5.6,3,.4,-2)]
        if 0<b<1: x=9.6*cos(pi*b); c.shape(cat([(0,-6),(x*.6,-3+3*sin(pi*b)),(x,-3+5*sin(pi*b)),(x,10+4*sin(pi*b)),(x*.6,10.6+3*sin(pi*b)),(0,8)],4),WHITE,c.ink*.5)
        c.pop(); c.glove(hb[0]+2,hb[1],3.6)
    if an=='kos': # nascht heimlich vom Loeffel: zu heiss, dann koestlich
        g=Gang('idle',u); heiss=.42<u<.68; z=1.2*sin(u*80) if heiss else 0; stab(c,-14,hip+9,.12); arm(c,(-5,hip+13),(-13,hip+9) if not heiss else (-14,hip+24+z),16,1 if not heiss else -1,'offen' if heiss else 'faust',2); legs(c,g,hip,*BE)
        kutte(c,g,hip,z,(1+z,0),0,3 if heiss else 0,'zu' if u>.7 else 'auf',(.5,0) if not heiss else (.1,.4),1.4 if heiss else 1,(3,3.4) if heiss else (1.6,1.8) if .2<u<.42 else (3.4,1.6) if u>.7 else None,z,2.6 if heiss else .6)
        q=key(u,(0,0),(.22,1),(.4,1),(.5,0),(1,0)); h=(lerp(19,13,q),hip+lerp(9,16,q)); c.push(h[0],h[1],lerp(-.5,.35,q)); c.line([(0,-5),(0,9)],1.9); c.line([(0,-5),(0,9)],.8,HOLZ); c.ell(0,11,3.6,2.8,HOLZ,0,c.ink*.8); c.ell(0,11.6,2.2,1.4,H('9fd84e') if u<.4 else HOLZ,0,0); c.pop(); arm(c,(6,hip+14),h,15,1)
        if heiss: [c.ell(15+7*ph(u,.42,.68)+i*4,hip+27+3*i+8*ph(u,.42,.68),2.4-.4*i,2-.3*i,CREAM,0,c.ink*.6) for i in(0,1)]
    if an=='sto': # tritt sich auf die Kutte, rudert, faengt sich
        g=Gang('move',ph(u,0,.25)*.5+ph(u,.7,1)*.5,10,9,3); f=key(u,(.12,0),(.35,1),(.6,.9),(.8,-.25),(1,0)); g.lean=-.75*f; g.y+=-3*max(0,f)
        if f>.4: g.f=[(-15,9*f,-1.1),(4,0,0)]
        r=u*42; stab(c,-15-3*f,hip+20+16*f,.9*f,1); arm(c,(-5+5*f,hip+14),(-13-3*f,hip+20+14*f+3*sin(r)*f),20,1); arm(c,(6+7*f,hip+15-5*f),(16+18*f+4*cos(r)*f,hip+11+8*f+7*sin(r)*f),20,-1,'offen' if f>.3 else 'faust'); legs(c,g,hip,*BE); kutte(c,g,hip,-5*f,(1,0),.25*f,-9*f,'auf',(.4,-.2*f),1+.4*max(0,f),(2.8,3.4) if f>.3 else None,5*f,2*max(0,f))
def dazu(FIG,NAMEN,BILDER,SCHLEIFE):
    kz={m[0] for m in MEHR}; f,*rest=FIG['beschwoerer']; e=rest[-1]
    def r(c,an,u,e): return zauberer(c,an,u,e) if an in kz else f(c,an,u,e)
    for k,n,fps,l,m in MEHR:
        NAMEN.append((k,n,fps,l)); BILDER[k]=0; e['bilder'][k]=m
        if l: SCHLEIFE.add(k)
    FIG['beschwoerer']=(r,(136,120,60,100),*rest[1:])

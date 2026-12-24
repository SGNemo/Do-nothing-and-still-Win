# Schlusspointen der zwoelf Truppen: jeder x-te Schlag ist ein eigener Gag mit einem viel zu grossen Ding.
# Jede Funktion zeichnet Ausholen ('hol', 6 Bilder) und Schlag ('atk', 10 Bilder). hinten() liegt hinter der Figur, vorn() davor.
# Die Figur selbst kommt aus truppen.py. e['ohne']=1 nimmt ihr dort die eigene Waffe aus der Hand.
from trickfilm import *
KEY=key; GO=H('ffc83a'); GOD=H('d08a1a'); HOLZ=H('a8683a'); HOLZD=H('6e3f20'); EIS=H('6a6f86'); EISD=H('41455a'); MET=H('c4cbdb'); METD=H('838ba6'); BONE=H('fff0b4'); BONED=H('dcb862')
def strahlen(c,x,y,r,n=7,l=9,a0=0,a1=2*pi,w=1.): [c.line([(x+r*cos(a),y+r*sin(a)),(x+(r+l*(.7+.6*c._b[i]))*cos(a),y+(r+l*(.7+.6*c._b[i]))*sin(a))],w) for i,a in enumerate(np.linspace(a0,a1,n))]
def knall(c,x,y,r,u,f=H('fff59a')): # Stern im Moment des Einschlags
    if .05<u<.3: c.shape(star(x,y,r*(1.1-.8*(u-.1)),r*.6,9,.3+u),f,c.ink*.9)
def splitter(c,x,y,v,n,zeichne,weit=30,hoch=26): # fliegt vom Einschlag weg, v 0 bis 1
    for i in range(n): a=.25+2.6*(i+.5*c._b[i])/n; q=v*(.75+.5*c._b[i+9]); c.push(x+weit*q*cos(a),y+hoch*q*sin(a)*1.6-34*q*q,i*1.3+7*v,1-.35*v,1-.35*v); zeichne(i); c.pop()
def schwung(u,a,b): # Winkel einer schweren Keule: Wischbild, Aufschlag, nachfedern, zurueck auf die Schulter
    return KEY(u,(0,lerp(a,b,.7)),(.111,b),(.24,b+.06),(.36,b-.04),(.55,b+.1),(.8,lerp(b,a,.55)),(1,lerp(b,a,.8)))
def poppt(an,u): return KEY(u,(0,.45),(.2,.95),(.4,1.12),(.6,1)) if an=='hol' else 1-.75*ph(u,.72,1) # das Ding waechst aus dem Nichts und schrumpft wieder weg
def keule(c,an,u,wurzel,a,b,ding,lang,bogen=None,hand=2,arme=None,aw=1.4,L=20,sch=(0,24)):
    # Zwei Haende an einem riesigen Ding. a ausgeholt, b unten. Liefert den Ort der Spitze
    q=lerp(1.2,a,weit(u)) if an=='hol' else schwung(u,a,b); x,y=wurzel(u)
    if an=='atk' and u<.05 and bogen: c.bogen((x,y),lang*.8,a-.1,b+.35,lang*.62,*bogen,3)
    z=poppt(an,u); c.push(x,y,q,z,z); ding(); c.pop()
    for i in range(hand):
        h=(x+(2+7*i)*cos(q),y+(2+7*i)*sin(q)); 
        if arme: c.hose((sch[0]-4+8*i,sch[1]),h,L,-1 if i else 1,aw,arme)
        c.glove(h[0],h[1],4.4,q)
    return x+lang*cos(q),y+lang*sin(q)
# ---------------------------------------------------------------- je Truppe
def skelett(c,f,an,u,e): # schwingt einen Riesenknochen wie einen Baseballschlaeger
    def ding(): c.shape(cat([(-4,-3),(10,-3.4),(34,-5),(44,-6),(50,-14),(60,-11),(59,-1),(59,4),(60,13),(50,15),(44,7),(34,5),(10,3.4),(-4,3)],6),BONE,None,BONED,(-1,2.4)); c.line([(16,1),(24,1.4)],.6,WHITE); c.line([(38,-2),(43,-1)],.5)
    ich=lambda:f(c,an,u,dict(e,ohne=1)); k=lambda:keule(c,an,u,lambda u:(-6,30) if an=='hol' else (KEY(u,(0,6),(.111,12),(.6,6),(1,2)),KEY(u,(0,30),(.111,20),(.6,24),(1,26))),2.55,-.22,ding,58,(H('fff8dc'),BONED),2,BONE,1.3,22,(0,25))
    if an=='hol': k(); ich()
    else:
        ich(); s=k(); knall(c,s[0]-4,s[1],17,u)
        if u>.05: splitter(c,s[0]-8,s[1],ph(u,.05,.7),4,lambda i:c.shape(cat([(-4,-1),(4,-1),(5,-3),(6,0),(5,3),(4,1),(-4,1),(-5,3),(-6,0),(-5,-3)],4),BONE,c.ink*.7)) if u<.7 else None
def ph(t,a,b): return min(1,max(0,(t-a)/(b-a)))
def golem(c,f,an,u,e): # reisst einen ganzen Baum aus und benutzt ihn als Fliegenklatsche
    def ding():
        c.shape(cat([(-9,-7),(-3,-4),(26,-4),(26,4),(-3,4),(-9,8),(-7,3),(-13,1),(-7,-2)],5),HOLZ,None,HOLZD,(-.6,2)); [c.line([(5+7*i,1.5),(10+7*i,.5)],.5,HOLZD) for i in range(3)]
        c.shape(cat([(22,-9),(30,-18),(44,-19),(56,-13),(61,0),(56,14),(44,19),(30,18),(22,9),(19,0)],6),H('5cc84a'),None,H('2f8a3a'),(-2,3)); [c.ell(x,y,2.6,2.5,H('f0452e'),0,c.ink*.6) for x,y in((32,9),(47,11),(38,-10),(52,-4))]
        c.ell(37,3.6,3,2.6,WHITE,0,c.ink*.7); c.ell(37,-3.6,3,2.6,WHITE,0,c.ink*.7); [c.ell(36,y,1.2,1.2,INK,0,0) for y in(3.6,-3.6)]; c.ell(30.6,0,2.2,3.4,H('6b1420'),0,c.ink*.6)
    ich=lambda:f(c,an,u,e); k=lambda:keule(c,an,u,lambda u:(2,54) if an=='hol' else (KEY(u,(0,22),(.111,30),(.6,24),(1,20)),KEY(u,(0,36),(.111,17),(.6,26),(1,30))),2.3,-.2,ding,58,(H('a8e86a'),H('5cc84a')),0)
    if an=='hol': k(); ich()
    else:
        ich(); s=k(); knall(c,s[0]-8,s[1]-6,20,u,H('fff0c0')); x,y=s[0]-12,s[1]
        if .05<u<.85: splitter(c,x,y,ph(u,.05,.85),7,lambda i:c.shape(cat([(-4,0),(0,2.4),(4,0),(0,-2.4)],4),H(('5cc84a','8ee05a','f0452e')[i%3]),c.ink*.7),34,30)
def schleim(c,f,an,u,e): # wird zum Tonnengewicht und plumpst
    if an=='hol': return f(c,an,u,dict(e,wild=1))
    q=KEY(u,(0,1.2),(.111,.72),(.24,.86),(.42,1.08),(.62,.97),(.8,1),(1,1)); v=ph(u,.72,1); hoch=KEY(u,(0,12),(.111,0)); G1=H('cdee2e'); G2=H('8fae1c')
    if u<.05: c.tempo(0,70,16,5,9,pi/2,1.1)
    if .05<u<.6: [c.ell(s*(34+22*ph(u,.05,.6)+4*i),4+7*i*ph(u,.05,.6),7*(1-ph(u,.05,.6))+1,5*(1-ph(u,.05,.6))+1,CREAM,0,c.ink*.8,H('d8c7a4')) for s in(-1,1) for i in range(2)]
    if v>=1: return f(c,an,1,e)
    c.push(0,hoch,0,1/q,q); b=lerp(1,.9,v)
    c.ell(0,44*b,9,9,G1,0,None,G2); c.ell(0,45*b,4,4.4,H('5a6a20'),0,c.ink*.8)
    c.shape(cat([(-31,0),(-32,3),(-21,35),(-17,40),(17,40),(21,35),(32,3),(31,0),(0,-1)],6),G1,None,G2,(-3,3)); c.anker(0,40)
    g=Gang('idle',.2); g.eye='kreuz' if u<.24 else 'auf'; [c.eye(s*7-1,25,5,(.25,0),g.eye) for s in(-1,1)]; c.grin(0,15,10,7 if u<.5 else 5,3); c.line([(-16,34),(-19,24)],1,WHITE); c.pop()
def irrlicht(c,f,an,u,e): # rammt einen Riesenstecker hinein
    def ding():
        for s in(-1,1): c.shape([(30,s*6-2),(43,s*6-2),(43,s*6+2),(30,s*6+2)],GO,c.ink*.8,GOD,(0,1))
        c.shape(cat([(4,-5),(10,-11),(28,-13),(31,-10),(31,10),(28,13),(10,11),(4,5)],5),H('ff5fae'),None,H('c02a78'),(-1,2.6)); c.line([(14,7),(25,8)],1,WHITE); c.shape([(0,-3),(6,-3),(6,3),(0,3)],EIS,c.ink*.8)
    v=weit(u) if an=='hol' else 0; x=-18-14*v if an=='hol' else KEY(u,(0,18),(.111,30),(.3,27),(.6,14),(1,8)); y=26 if an=='hol' else 24
    kab=cat([(-30,6),(-22,2),(x-18,8+4*sin(u*9)),(x-10,y+6),(x,y)],8)[8:33]; c.line(kab,1.6+c.ink); c.line(kab,1.6,EIS)
    z=poppt(an,u); ich=lambda:f(c,an,u,dict(e,wild=1 if an=='atk' and u<.6 else 0))
    if an=='atk': ich()
    c.push(x,y,.5*v if an=='hol' else 0,z,z); ding(); c.pop()
    if an=='hol': ich()
    else: c.glove(x+8,y-9,4.4,.4); c.glove(x+13,y+9,4.4,.4)
    if an=='atk' and u<.6:
        X=x+45
        if u>.05: knall(c,X+2,y,19,u,H('d6fcff'))
        for i in range(4):
            a=-1.15+i*.77; c.push(X,y,a); m=.8+.5*c._b[i+int(u*30)%9]; c.shape([(12,-1),(22*m,4),(21*m,1),(34*m,2),(22*m,-4),(23*m,-1)],H('ffe45a'),c.ink*.8); c.pop()
def kraehen(c,f,an,u,e): # schleppen ein Klavier heran und lassen es fallen
    def klavier(q):
        c.push(0,0,0,1/q,q); c.shape([(-22,0),(-22,34),(-17,37),(17,37),(22,34),(22,0)],HOLZ,None,HOLZD,(-3,3)); c.shape([(-25,13),(25,13),(25,19),(-25,19)],WHITE,c.ink*.9); [c.shape([(x,15.4),(x+2.2,15.4),(x+2.2,19),(x,19)],INK,0) for x in(-20,-15,-7,-2,3,11,16)]
        c.shape([(-25,8),(25,8),(25,13),(-25,13)],HOLZD,c.ink*.9); [c.eye(s*7,28,3.8,(.2,-.3),'kreuz' if an=='atk' else 'auf') for s in(-1,1)]; [c.ell(s*17,-1,3,2.6,GO,0,c.ink*.8) for s in(-1,1)]; c.pop()
    if an=='hol':
        v=weit(u); x,y,r=4-12*v,14+24*v,.12*sin(u*30)-.16*v; [c.line([(x+dx*.8,y+36),(x+dx,y+50)],.8,H('d8c7a4')) for dx in(-17,0,17)]; c.push(0,16*v); f(c,'hol',u*.5,dict(e,wild=1)); c.pop(); c.push(x,y,r); klavier(1); c.pop(); return
    q=KEY(u,(0,1.25),(.111,.55),(.24,.7),(.4,1.1),(.55,.95),(1,1)); y=KEY(u,(0,20),(.111,0)); v=ph(u,.05,.8); c.push(0,12); f(c,'move',(u*2)%1,e); c.pop()
    if u<.05: c.tempo(30,72,18,5,9,pi/2,1.2)
    if u<.86: c.push(30,y,-.14*ph(u,.2,.5)); klavier(q*(1-.8*ph(u,.7,.86))); c.pop()
    if .05<u<.9: splitter(c,30,22,v,8,lambda i:c.shape([(-2,-5),(2,-5),(2,5),(-2,5)],WHITE if i%3 else INK,c.ink*.8),50,48)
    if .05<u<.5: [c.ell(30+s*(24+20*v),3+5*v,7*(1-v)+1,5*(1-v)+1,CREAM,0,c.ink*.8,H('d8c7a4')) for s in(-1,1)]
def geist(c,f,an,u,e): # klatscht mit einer meterlangen Zunge zu
    f(c,an,u,dict(e,wild=0)); Z1=H('ff7a8c'); Z2=H('d0405c')
    if an=='hol':
        v=weit(u); x,y=-4-3*v,38-6*v; c.ell(x+6,y-6,4+7*v,3+5.5*v,H('ffd6ec'),0,None,H('e07ab4')); c.line(q3((x+1,y-6),(x+7,y-3-2*v),(x+13,y-6)),.9); return
    l=KEY(u,(0,62),(.111,74),(.3,70),(.55,30),(.75,6),(1,0)); 
    if l<3: return
    x,y=15,26; n=16; w=lambda t:7.5-2*t+3.5*max(0,t-.7); m=lambda t:(x+l*t,y+(20*sin(pi*t*.9) if u<.05 else 5*sin(t*7-u*22)*t)-(4+10*t)*(u>.05)*t)
    P=[m(t) for t in np.linspace(0,1,n)]; T_=np.linspace(0,1,n); c.shape(cat([(a,b+w(t)) for (a,b),t in zip(P,T_)]+[(P[-1][0]+8,P[-1][1])]+[(a,b-w(t)) for (a,b),t in list(zip(P,T_))[::-1]],3),Z1,None,Z2,(0,3)); c.line(P[1:-2],.7,Z2); knall(c,P[-1][0]-2,P[-1][1]+2,18,u)
    if .05<u<.6: splitter(c,P[-1][0]-6,P[-1][1],ph(u,.05,.6),5,lambda i:c.shape(cat([(0,4),(-2.6,-1),(0,-3),(2.6,-1)],4),H('bfeaff'),c.ink*.7))
def pilz(c,f,an,u,e): # laesst es krachen: aus dem Hut steigt eine Wolke, die selbst ein Pilz ist
    f(c,an,u,dict(e,wild=1 if an=='hol' else 0)); L1=H('d9a6f0'); L2=H('9a5cc4')
    if an=='hol':
        v=weit(u); [c.ell(s*(16+5*((u*2+i*.5)%1)),30+10*((u*2+i*.5)%1),(1+3*v)*(1-.6*((u*2+i*.5)%1)),(1+2.6*v)*(1-.6*((u*2+i*.5)%1)),L1,0,c.ink*.7) for s in(-1,1) for i in(0,1)]; return
    if u>.9: return
    v=KEY(u,(0,.35),(.111,.9),(.24,1),(.6,1.08),(.9,.5)); h=36; k=1-.9*ph(u,.66,.9); c.push(0,h,0,v,v)
    for x,y,r in((-5,2,7),(5,2,7),(0,9,7),(-4,15,6),(4,16,6)): c.ell(x,y,r*k,r*k*.95,L1,0,None,L2)
    for i,(x,y,r) in enumerate(((-24,26,9),(24,26,9),(-14,34,12),(14,34,12),(0,38,14),(0,25,12))): c.ell(x*(1+.12*sin(i+u*9)),y,r*k,r*k*.92,L1,0,None,L2,(-1.5,2.6))
    if k>.7: [c.eye(s*6,33,4.4,(.2,-.1),'kreuz' if u<.05 else 'auf') for s in(-1,1)]; c.grin(0,25,7,5,0)
    c.pop()
    if k>.6: c.kopf.clear(); c.anker(0,h+47*v) # der Hut reitet auf der Wolke
    if .05<u<.7: splitter(c,0,h+20,ph(u,.05,.7),7,lambda i:c.ell(0,0,3,2.8,L1 if i%2 else L2,0,c.ink*.7),50,20)
def teufel(c,f,an,u,e): # ballt eine Faust aus Feuer
    f1,f2,f3=H('ff9a2e'),H('e0601a'),H('ffe45a'); w=u*40
    def faust(x,y,s,zug):
        c.push(x,y,0,s,s); z=[zug*(.7+.5*sin(w+i*2.1)) for i in range(4)]
        c.shape(cat([(12,-11),(17,0),(12,12),(-2,15),(-12-z[0],17),(-10-z[1]*.5,9),(-18-z[2]*1.3,4),(-11-z[1]*.5,-2),(-15-z[3],-10),(-4,-13)],6),f1,None,f2,(-1.6,2.4))
        c.ell(1,1,11,11.5,f3,0,c.ink*.8); [c.ell(12,y0,6.4,3.9,f3,0,c.ink*.9,H('ffb83a'),(-.6,1)) for y0 in(-7.6,-2.4,2.8,8)]; c.shape(cat([(-6,-3),(-2,2.4),(7,2.6),(10,-1),(6,-4.4),(-1,-5.4)],5),f3,c.ink*.9,H('ffb83a'),(-.6,1)); c.pop()
    if an=='hol': v=weit(u); faust(-14-10*v,36+2*v,.5+.75*v,5+4*v); f(c,an,u,dict(e,ohne=1)); return
    f(c,an,u,dict(e,ohne=1)); s=KEY(u,(0,1.5),(.111,1.75),(.3,1.6),(.6,.9),(.85,.2),(1,.02)); x=KEY(u,(0,30),(.111,46),(.3,44),(.6,30),(1,20)); knall(c,x+18,24,24,u)
    if s>.15: faust(x,22,s,KEY(u,(0,24),(.111,8),(.4,4)))
    if .05<u<.7: splitter(c,x+14,20,ph(u,.05,.7),6,lambda i:c.shape(cat([(0,5),(-3,-1),(0,-4),(3,-1)],4),f1 if i%2 else f3,c.ink*.7))
def mops(c,f,an,u,e): # Bowling: alle Neune
    if an=='hol': return f(c,an,u,dict(e,wild=1))
    f(c,an,u,e); X=38; v=ph(u,.05,.75)
    def kegel(): c.shape(cat([(-5,-12),(-6.4,-3),(-2.4,6),(-3.4,11),(0,14.4),(3.4,11),(2.4,6),(6.4,-3),(5,-12)],5),WHITE,None,H('cfd8e8'),(-1,1.4)); c.shape([(-2.8,6.6),(2.8,6.6),(3.1,8.8),(-3.1,8.8)],H('f0452e'),c.ink*.5)
    if u<.05: [(c.push(X+9*(i%3)+4*(i//3),13+3*(i//3)),kegel(),c.pop()) for i in(3,4,0,1,2)]; return
    knall(c,X-2,17,20,u)
    if u<.75: splitter(c,X-6,20,v,6,lambda i:kegel(),44,40)
def hase(c,f,an,u,e): # laesst zwei Riesenbecken zusammenkrachen
    def becken(x,y,b,s):
        mitte=(x+s*(b*.5+2.5),y); c.push(x,y,0,1,poppt(an,u)); x=y=0; c.ell(x,y,b,23,GO,0,None,GOD,(-1.2,2.6)); c.ell(x,y,b*.62,14,GO,0,.4); c.ell(x+s*b*.3,y,b*.4+1,5,GOD,0,c.ink*.7); c.pop(); c.glove(*mitte,4.2,0)
    if an=='hol':
        v=weit(u); y=32+5*v; c.push(-6-26*v,y,.25); becken(0,0,4+5*v,-1); c.pop(); f(c,an,u,dict(e,ohne=1)); c.push(14+24*v,y,-.25); becken(0,0,4+5*v,1); c.pop(); return
    f(c,an,u,dict(e,ohne=1)); d=KEY(u,(0,9),(.111,2.4),(.24,3.4),(.4,5),(.7,18),(1,15)); y=KEY(u,(0,30),(.111,27),(.7,31),(1,25)); zz=1.4*(1 if int(u*9+.5)%2 else -1)*(u<.6); X=17
    if u<.05: c.tempo(X-30,y,12,3,9,pi,1.1); c.tempo(X+30,y,12,3,9,0,1.1)
    knall(c,X,y,34,u); becken(X-d+zz,y,5,-1); becken(X+d+zz,y,5,1)
    if .05<u<.65: v=ph(u,.05,.65); [c.line([(X+s*(22+20*v+7*j)*cos(a),y+(24+18*v+7*j)*sin(a)) for a in np.linspace(-.55,.55,8)],1.1-.3*j) for s in(-1,1) for j in(0,1)]
def krake(c,f,an,u,e): # haut mit einer Bratpfanne zu
    def ding(): c.shape(cat([(0,-2.4),(24,-2.8),(24,2.8),(0,2.4)],4),HOLZ,None,HOLZD,(0,1.4)); c.ell(43,0,21,19,EIS,0,None,EISD,(-1.6,2.6)); c.ell(43,0,16,14.4,EISD,0,c.ink*.6); c.ell(41,2,9,8,WHITE,0,c.ink*.5); c.ell(42,2,4,3.8,H('ffc21e'),0,c.ink*.5)
    f(c,an,u,e); q=lerp(1.4,2.35,weit(u)) if an=='hol' else schwung(u,2.35,-.12); x,y=(-6,42) if an=='hol' else (KEY(u,(0,26),(.111,32),(.6,24),(1,18)),KEY(u,(0,34),(.111,16),(.6,26),(1,32)))
    if an=='atk' and u<.05: c.bogen((x,y),44,2.3,.2,34,MET,METD,3)
    p=q3((9,20),(16,34) if an=='atk' else (6,38),(x+3*cos(q),y+3*sin(q)),14); c.line(p,3+c.ink); c.line(p,3,H('ff4fa8')); z=poppt(an,u); c.push(x,y,q,z,z); ding(); c.pop(); c.ell(x+4*cos(q),y+4*sin(q),4.6,4.4,H('ff4fa8'),0,None,H('c42a78'))
    if an=='atk':
        s=(x+48*cos(q),y+48*sin(q)); knall(c,s[0]+6,s[1]-4,22,u,H('e8f2ff'))
        if .05<u<.5: strahlen(c,s[0],s[1],27,7,8,.2,2.6)
def huhn(c,f,an,u,e): # legt ein Ei mit brennender Lunte
    def ei(x,y,s,r):
        c.push(x,y,r,s,s); c.line(q3((0,15),(3,21),(9,21)),1.1,H('d8c7a4')); c.ell(0,0,12,15,EIS,0,None,EISD,(-2,3)); c.ell(-4,6,2.6,3.6,WHITE,.4,0); [c.eye(-3.4+7*i,1,2.9,(-.2,.2),'auf') for i in(0,1)]; c.line(q3((-4,-6),(0,-8.4),(4,-6)),.8); c.shape(star(10,21,6,2.8,7,u*9),H('ffe04a'),c.ink*.7); c.pop()
    if an=='hol': v=weit(u); f(c,an,u,e); ei(-19-3*v,9+5*v,.3+.75*v,.1*sin(u*50)); return
    x=-26-34*u; y=15+46*u-62*u*u
    if u<.8: ei(x,y,1.2*(1-.5*ph(u,.6,.8)),5*u); c.tempo(x+16,y,12,3,8,0,1) if u<.4 else None
    f(c,an,u,e)
    if .05<u<.4: strahlen(c,-18,16,8,5,8,2.2,4.2)
P={'skelett':skelett,'bombenschleim':schleim,'irrlicht':irrlicht,'golem':golem,'kraehen':kraehen,'geist':geist,'pilz':pilz,'feuerteufel':teufel,'rollmops':mops,'trommelhase':hase,'krake':krake,'suppenhuhn':huhn}

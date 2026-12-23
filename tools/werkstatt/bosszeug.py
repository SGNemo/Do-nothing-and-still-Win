# Werkzeug fuer die Bosse: Posen mit Halten, Haltungslinie, Wischbilder, Gesichter mit Laune, Blessuren.
# Braucht toon.py und neu.py aus der Figuren-Werkstatt im Python-Pfad.
import sys, os, re, json
from toon import *
import toon
K1=H('2c2830'); K0=H('151217'); K2=H('46414c'); M1=H('8c8890'); M2=H('5e5a64'); M0=H('bab6b8'); L1=H('e9e5df'); L2=H('a9a5a6'); RED=H('ff2f1e'); RD=H('b3160c')
FPS=24

class B(T):
    # wie T, dazu: Biegung der ganzen Figur, lebendiger Strich, Schattenseite dicker
    bend=0; y0=0; HH=100; boil=0; dk=False
    def welt(s,x,y):
        # Wo landet dieser Punkt nach allen Drehungen und der Biegung?
        a,b,c,d,e,f=s.M[-1]; X,Y=a*x+b*y+e,c*x+d*y+f
        if s.bend and Y>s.y0: t=min((Y-s.y0)/s.HH,1.5); X+=s.bend*s.HH*t*t*.5; Y-=s.bend**2*s.HH*t**3*.12
        return X,Y
    def los(s): s.M.append((1,0,0,1,0,0)); s.alt=s.bend; s.bend=0   # starre Dinge biegen sich nicht mit
    def fest(s): s.M.pop(); s.bend=s.alt
    def P(s,p):
        k=S*SS; R=[]
        for x,y in p:
            X,Y=s.welt(x,y)
            q=s.boil*1.9; X+=.22*sin(Y*.23+q)+.12*sin(X*.31-q*1.3); Y+=.22*sin(X*.21+q*1.7)
            R.append(((X+s.ox)*k,(s.oy-Y)*k))
        return R
    def shape(s,p,c,ink=None,shade=None,off=(-1.6,2.2)):
        k=S*SS; w=(s.ink if ink is None else ink)*k
        if w>2*k*.4:
            q=[(x+w*.32,y+w*.42) for x,y in s.P(p)]; s.d.line(q+q[:2],fill=INK+(255,),width=int(w*2),joint='curve')
        T.shape(s,p,c,ink,shade,off)
    def glied(s,a,m,b,w0,w1,c=K1,n=14):
        # Schlauchglied ueber einen Knickpunkt, wird zur Hand hin duenner oder dicker
        p=q3(a,m,b,n)
        for col,z in((INK,s.ink),(c,0)):
            if col==c and c in(INK,): break
            q=s.P(p); k=S*SS
            for i,(x,y) in enumerate(q):
                r=(lerp(w0,w1,i/(n-1))+z)*k; s.d.ellipse((x-r,y-r,x+r,y+r),fill=col+(255,))
                if i: s.d.line([q[i-1],(x,y)],fill=col+(255,),width=int(2*r))
    def arm(s,a,h,L,side,w=4.4,c=K1):
        d=hypot(h[0]-a[0],h[1]-a[1]); g=atan2(h[1]-a[1],h[0]-a[0])+pi/2; o=sqrt(max(L*L-d*d,0))*.85*side
        # gestreckt wird er duenn wie ein Gummiband
        dn=min(1,(L/max(d,1))**.6); s.glied(a,((a[0]+h[0])/2+cos(g)*o,(a[1]+h[1])/2+sin(g)*o),h,w*dn,w*.86*dn,c)
        if c!=INK and dn>.5: # Glanz auf dem Schlauch
            m=((a[0]+h[0])/2+cos(g)*o,(a[1]+h[1])/2+sin(g)*o); p=q3(a,m,h,14)[3:9]; s.line([(x-w*.3,y+w*.35) for x,y in p],w*.13,M2)

# ---------------------------------------------------------------- Zeit
def misch(a,b,t):
    if isinstance(a,(int,float)) and isinstance(b,(int,float)): return a+(b-a)*t
    if isinstance(a,tuple) and isinstance(b,tuple) and len(a)==len(b): return tuple(misch(x,y,t) for x,y in zip(a,b))
    return b if t>=.5 else a
KURVE={'weich':ease,'rein':lambda t:t*t*t,'raus':lambda t:1-(1-t)**3,'zack':lambda t:1-(1-t)**5,'gleich':lambda t:t,'halt':lambda t:0. if t<1 else 1.,
 'feder':lambda t:1+(-(1-t)**2)*cos(t*7.5) if t<1 else 1.}
def folge(posen,u,basis):
    # posen: [(Zeit, Kurve dorthin, {Aenderungen gegen basis})]
    voll=[(t,k,{**basis,**p}) for t,k,p in posen]
    if u<=voll[0][0]: return dict(voll[0][2])
    for (a,_,p),(b,k,q) in zip(voll,voll[1:]):
        if u<=b: z=KURVE[k]((u-a)/max(b-a,1e-6)); return {n:misch(p[n],q[n],z) if n in p else q[n] for n in q}
    return dict(voll[-1][2])

# ---------------------------------------------------------------- Zeichen
def wisch(c,x,y,r0,r1,a0,a1,hell=WHITE,dk=M0,n=5):
    # Sichel aus lauter Schlaegen: vorn dick und hell, hinten laeuft sie in Streifen aus
    f=np.linspace(0,1,48); A=[(x+r1*cos(lerp(a0,a1,t)),y+r1*sin(lerp(a0,a1,t))) for t in f]
    I=[(x+lerp(r1*.97,r0,t**.8)*cos(lerp(a0,a1,t)),y+lerp(r1*.97,r0,t**.8)*sin(lerp(a0,a1,t))) for t in f[::-1]]
    c.shape(A+I,hell,c.ink*.9)
    for i in range(n):
        r=lerp(r0,r1,(i+.7)/n); s=.55-.4*(i/n)+.12*(i%2); c.line([(x+r*cos(lerp(a0,a1,t)),y+r*sin(lerp(a0,a1,t))) for t in np.linspace(s,.98,24)],.9 if i%2 else 1.6,dk)
def striche(c,x,y,r0,r1,n,a0=0,a1=2*pi,w=1.2,col=INK):
    for i in range(n): a=lerp(a0,a1,(i+.5)/n); z=1 if i%2 else .72; c.shape([(x+r0*cos(a-.03*w),y+r0*sin(a-.03*w)),(x+r0*cos(a+.03*w),y+r0*sin(a+.03*w)),(x+r1*z*cos(a),y+r1*z*sin(a))],col,0)
def tropfen(c,x,y,r,a=pi/2,col=WHITE): c.push(x,y,a-pi/2); c.shape(cat([(0,r*1.7),(-r*.85,-r*.1),(0,-r),(r*.85,-r*.1)],7),col,c.ink*.7,M0,(-.8,1)); c.pop()
def dampf(c,x,y,r,u,vx=1,vy=.6,n=4):
    for i in range(n): t=(u+i/n)%1; k=r*sin(pi*min(1,t*1.15+.05)); (k>.6) and c.ell(x+vx*t*r*4.2,y+vy*t*r*4.2+r*.5*sin(t*7),k,k*.86,WHITE,0,c.ink*.8,M0,(-1,1.4))
def pflaster(c,x,y,r,a=.6):
    c.push(x,y,a)
    for q in(0,pi/2): c.push(0,0,q); c.shape(cat([(-r,-r*.36),(-r*1.18,0),(-r,r*.36),(r,r*.36),(r*1.18,0),(r,-r*.36)],4),WHITE,c.ink*.7,L2,(-.6,.8)); c.pop()
    [c.ell(a_*r*.16,b_*r*.16,.5,.5,M2,0,0) for a_ in(-1,1) for b_ in(-1,1)]; c.pop()
def beule(c,x,y,r,a=0,u=0):
    # Beule waechst aus dem Kopf und pocht
    k=1+.1*sin(u*4*pi); c.push(x,y,a,k,k); c.shape(cat([(-r*.8,-r*.3),(-r*.85,r*.6),(0,r*1.5),(r*.85,r*.6),(r*.8,-r*.3)],7),L1,None,L2,(-1.4,1)); c.ell(-r*.2,r*.9,r*.24,r*.3,WHITE,0,0)
    c.pop()
def riss(c,p,w=1.1,col=INK):
    c.line(p,w,col)
    for i in range(1,len(p)-1):
        (x0,y0),(x,y),(x1,y1)=p[i-1],p[i],p[i+1]; g=atan2(y-y0,x-x0)+(.9 if i%2 else -.9); l=hypot(x1-x,y1-y)*.55; c.line([(x,y),(x+l*cos(g),y+l*sin(g))],w*.65,col)
def flicken(c,x,y,a,b,r=.2,col=M1):
    c.push(x,y,r); c.shape([(-a,-b),(-a*.9,b),(a,b*.92),(a*.94,-b)],col,c.ink*.6)
    for q in(-.6,0,.6): [c.line([(q*a,z*b*.72),(q*a,z*b*1.28)],.55) for z in(-1,1)]; [c.line([(z*a*.75,q*b),(z*a*1.25,q*b)],.55) for z in(-1,1)]
    c.pop()
def schwindel(c,x,y,rx,ry,u,n=4,r=7,vorn=None):
    # Sterne kreisen um den Kopf, vorn groesser als hinten
    for i in range(n):
        a=2*pi*(u+i/n); v=sin(a)<0
        if vorn is None or vorn==v: k=r*(1 if v else .7); c.shape(star(x+rx*cos(a),y+ry*sin(a),k,k*.44,5,u*6+i),WHITE,c.ink*.8,M0,(-.6,.8))

# ---------------------------------------------------------------- Gesicht
# Laune: Braue (Winkel, Hoehe), Auge offen, Pupille, Blick, Mund (Breite, offen, Laecheln, Zaehne)
LAUNE={
 'boese':  dict(br=.5,bh=.15,auf=.8,pu=1,bl=(.3,-.05),m=(1,.32,.55,'voll')),
 'grins':  dict(br=.62,bh=.05,auf=.62,pu=.9,bl=(.35,.0),m=(1.15,.42,.9,'voll')),
 'ziel':   dict(br=.6,bh=.1,auf=.5,pu=.72,bl=(.5,-.05),m=(.62,.2,-.25,'voll')),
 'brüll':  dict(br=.75,bh=.35,auf=1.05,pu=.62,bl=(.2,-.05),m=(1.05,1.25,-.15,'oben')),
 'lach':   dict(br=-.1,bh=.5,auf=0,pu=0,bl=(0,0),m=(1.15,1.0,.75,'oben')),
 'schreck':dict(br=-.5,bh=.75,auf=1.3,pu=.42,bl=(.05,0),m=(.6,.75,-.55,'zitter')),
 'schmerz':dict(br=.7,bh=-.1,auf=-1,pu=0,bl=(0,0),m=(1,.42,-.7,'voll')),
 'müde':   dict(br=-.4,bh=.1,auf=.42,pu=.95,bl=(.1,-.3),m=(.8,.4,-.5,'zunge')),
 'ko':     dict(br=-.4,bh=.35,auf=-2,pu=0,bl=(0,0),m=(.85,.5,-.35,'zunge')),
 'schlaf': dict(br=-.2,bh=.15,auf=-3,pu=0,bl=(0,0),m=(.5,.25,.3,'nix')),
 'lecker': dict(br=.35,bh=.3,auf=.7,pu=1,bl=(.4,.1),m=(1.1,.3,.95,'leck')),
}
def laune(a,b=None,t=0):
    x=LAUNE[a]
    if b is None or t<=0: return x
    y=LAUNE[b]; return y if t>=1 else {k:misch(x[k],y[k],t) for k in x} | {'auf':y['auf'] if min(x['auf'],y['auf'])<0 else misch(x['auf'],y['auf'],t)}
def auge(c,x,y,r,s,L,u=0,haut=L1,braue=INK,h=1.2,blau=False,g=1.25):
    # ein Auge mit Lid und Braue. s: -1 hinteres, 1 vorderes. blau: Veilchen
    a=L['auf']; w=.95*c.ink*.8
    if blau: c.ell(x,y-r*.06,r*1.42,r*1.5,M1,.1*s,c.ink*.5,M2,(-1,1.6))
    if a==-1: # zugekniffen
        c.line([(x+s*r*.85,y+r*.62),(x-s*r*.62,y),(x+s*r*.85,y-r*.62)],g)
    elif a==-2: # Kringel
        c.ell(x,y,r*1.05,r*1.1,WHITE,0,c.ink*.75); p=[(x+r*.88*i/19*cos(i*.66+u*2*pi*s),y+r*.92*i/19*sin(i*.66+u*2*pi*s)) for i in range(20)]; c.line(p,g*.62,RED)
    elif a==-3 or a==0:
        q=el(x,y-(r*.1 if a==0 else -r*.3),r*.95,r*.8,0,14,0 if a==0 else pi,pi if a==0 else 2*pi); c.line(q,g*1.05)
    else:
        c.ell(x,y,r,r*h,WHITE,0,c.ink*.8,L2,(-r*.1,r*.14)); px,py=x+L['bl'][0]*r,y+L['bl'][1]*r; k=L['pu']*(.8 if blau else 1)
        c.ell(px,py,r*.6*k,r*.72*k,RED,0,0); c.ell(px,py,r*.27*k,r*.38*k,INK,0,0); c.ell(px-r*.2*k,py+r*.28*k,r*.13,r*.16,WHITE,0,0)
        if a<1.1: # Lid schneidet von oben ab
            q=L['br']*.55*s; t=y+r*h*(2*min(a,1)-1)*.8; c.shape([(x-r*1.13,t-q*r),(x+r*1.13,t+q*r),(x+r*1.05,y+r*h*1.12),(x+r*.4,y+r*h*1.3),(x-r*.4,y+r*h*1.3),(x-r*1.05,y+r*h*1.12)],haut,0); c.line([(x-r*1.0,t-q*r),(x+r*1.0,t+q*r)],g*.6)
    if braue: # kraeftige Braue, aussen spitz
        b=L['br']*s; X,Y=x,y+r*h*(1.12+L['bh']*.8) if a>=.0 or a==-2 else y+r*(1.15+L['bh']*.5); z=r*1.18
        c.push(X,Y,b); c.shape(cat([(-z,-r*.05),(-z*.3,r*.3),(z*.6,r*.32),(z,0),(z*.5,-r*.08),(-z*.3,-r*.05)] if s<0 else [(z,-r*.05),(z*.3,r*.3),(-z*.6,r*.32),(-z,0),(-z*.5,-r*.08),(z*.3,-r*.05)],5),braue,0); c.pop()
def mund(c,x,y,w,L,u=0,luecke=(),zunge=M1,dick=1,beben=0,innen=H('1a1016')):
    # luecke: fehlende Zaehne (Nummern von hinten)
    m,o,s,z=L['m']; w*=m; o*=w; b=beben*sin(u*40)*.06*w
    top=q3((-w,s*w*.42+b),(0,-s*w*.42),(w,s*w*.46-b),15); f=lambda t:(sin(pi*t))**.62
    bot=[(px*.97,py-o*f(i/14)*1.0) for i,(px,py) in enumerate(top)]
    c.push(x,y); 
    if z=='nix': c.line(top,dick*.9); c.pop(); return
    c.shape(top+bot[::-1],WHITE if z=='voll' else innen,c.ink*.85)
    N=7
    if z=='voll':
        mid=[(a[0],(a[1]+q[1])/2) for a,q in zip(top,bot)]; c.line(mid[1:-1],dick*.5)
        for i in range(1,N): t=i/N; j=int(round(t*14)); c.line([top[j],bot[j]],dick*.42)
        for i in luecke: j0,j1=int(round(i/N*14)),int(round((i+1)/N*14)); c.shape(top[j0:j1+1]+mid[j0:j1+1][::-1],innen,0)
    else:
        if z in('zunge','leck','oben'):
            tx=w*.12; ty=min(q[1] for q in bot)
            if z=='oben': c.shape([p for p in el(tx,ty+o*.02,w*.5,o*.36,0,20,0,pi)],zunge,0)
        zh=min(o*.3,w*.26)*(1 if z!='zunge' else .8)
        for i in range(N):
            if i in luecke: continue
            j0,j1=int(round(i/N*14)),int(round((i+1)/N*14)); d=zh*(.45+.55*f((i+.5)/N))*(1+.25*(z=='zitter')*sin(u*30+i*2)); c.shape(top[j0:j1+1]+[(top[j1][0]*.97,top[j1][1]-d),(top[j0][0]*.97,top[j0][1]-d)],WHITE,c.ink*.35)
        if z=='zitter': 
            for i in range(1,N-1): j=int(round((i+.5)/N*14)); c.shape([(bot[j][0]-w*.12,bot[j][1]+.4),(bot[j][0]+w*.12,bot[j][1]+.4),(bot[j][0]+w*.1,bot[j][1]+zh*.8),(bot[j][0]-w*.1,bot[j][1]+zh*.8)],WHITE,c.ink*.3)
        if z=='zunge': q=1.5*sin(u*2*pi); c.shape(cat([(w*.05,-o*.45),(w*.62,-o*.4),(w*.72+q,-o*1.5),(w*.42+q*1.4,-o*2.1),(w*.1+q,-o*1.5)],7),zunge,c.ink*.8,M2 if zunge==M1 else None,(-1,1)); c.line([(w*.35,-o*.7),(w*.42+q,-o*1.6)],dick*.35)
        if z=='leck': q=sin(u*4*pi); c.shape(cat([(w*.2,-o*.2),(w*.75,s*w*.1),(w*(1.05+.1*q),s*w*.75),(w*.85,s*w*.95),(w*.6,s*w*.45)],7),zunge,c.ink*.8)
    for q,(X,Y) in((-1,top[0]),(1,top[-1])): c.line([(X+q*w*.02,Y+w*.14),(X+q*w*.07,Y),(X+q*w*.01,Y-w*.12)],dick*.7)
    c.pop()

# ---------------------------------------------------------------- Ausgabe
def rand(a,c,w):
    from scipy.ndimage import distance_transform_edt as D
    al=a.getchannel('A'); g=np.asarray(al.point(lambda v:255 if v>127 else 0)); k=np.clip(w+.8-D(g==0),0,1)*255
    r=Image.new('RGBA',a.size,c+(0,)); r.putalpha(Image.fromarray(k.astype('u1'))); r.alpha_composite(a); return r
PX=1.6 # Bildpunkte je Einheit, die uebrigen Figuren haben 2. Reicht fuer 1440p, spart ein Drittel Speicher
def klein(im): return im.convert('RGBa').reduce(int(S*SS/PX)).convert('RGBA')
def bild(boss,an,i,d=0):
    # boss: dict(f=Zeichenfunktion,w,h,ox,oy,ink); an: Eintrag aus boss['an']
    c=B(boss['w'],boss['h'],boss['ox'],boss['oy'],boss.get('ink',2)); n=an['n']; c.boil=i//2 if not an['loop'] else (i//2)%max(1,n//2)
    boss['f'](c,an['p'],i/n if an['loop'] else i/max(1,n-1),d,i); return rand(rand(klein(c.im),(18,13,17),1.0),(196,190,184),.8)  # duenner heller Saum, damit er aus der Horde heraussticht

# Trickfilmmaschine fuer die Kulissen: glatte Farbflaechen, farbige Tuschelinie, ein harter Schatten.
# Die Linie ist dunkelblau statt schwarz und duenner als bei den Figuren, damit die Karte hinter dem Kampf bleibt. Braucht numpy, scipy, pillow.
import numpy as np, zlib
from math import cos, sin, pi
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter as gf, distance_transform_edt as edt
AUS=2            # Bildpunkte je Spielpunkt im fertigen Bild
SS=AUS*3
TUSCHE='332c48'
def H(s): return np.array([int(s[i:i+2],16)/255 for i in(0,2,4)],np.float32)
def st(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def rausch(r,shape,s,wrap=False):
    n=gf(r.standard_normal(shape).astype(np.float32),s,mode='wrap' if wrap else 'reflect'); n-=n.mean(); return n/(n.std()+1e-9)
def cat(p,n=8,zu=True):
    # weiche Kurve durch alle Punkte
    m=len(p); o=[]
    for i in range(m if zu else m-1):
        g=(lambda k:p[k%m]) if zu else (lambda k:p[min(max(k,0),m-1)])
        a,b,c,d=(np.array(g(i+k),float) for k in(-1,0,1,2))
        for t in np.arange(n)/n: o.append(tuple(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3)))
    if not zu: o.append(tuple(p[-1]))
    return o
def el(x,y,a,b,r=0,n=30): return [(x+a*cos(q)*cos(r)-b*sin(q)*sin(r),y+a*cos(q)*sin(r)+b*sin(q)*cos(r)) for q in np.linspace(0,2*pi,n,endpoint=False)]
def box(x0,y0,x1,y1): return [(x0,y0),(x0,y1),(x1,y1),(x1,y0)]
def hart(x,b=.7): return np.clip(x/b+.5,0,1) # Kante mit genau einem Bildpunkt Uebergang
class Bild:
    # w, h in Spielpunkten, Fusspunkt (ox, oy) von links und unten
    def __init__(s,w,h,ox,oy,name='',tusche=TUSCHE):
        s.name=name; s.w,s.h,s.ox,s.oy=w,h,ox,oy; s.W,s.H=w*SS,h*SS; s.r=np.random.default_rng(zlib.crc32(name.encode()))
        s.c=np.zeros((s.H,s.W,3),np.float32); s.a=np.zeros((s.H,s.W),np.float32); s.l=np.zeros_like(s.a); s.tu=H(tusche)
        s.dick=1.25 if max(w,h)<200 else 1.6 # grosse Dinge vertragen eine kraeftigere Linie
    def pt(s,p): return [((x+s.ox)*SS,s.H-(y+s.oy)*SS) for x,y in p]
    def maske(s,p,rund=0,weich=0): # auf dem ganzen Blatt, fuer Ringe und Aehnliches
        im=Image.new('L',(s.W,s.H)); ImageDraw.Draw(im).polygon(s.pt(p),255); return np.asarray(im,np.float32)/255
    def _auf(s,Z,c,a):
        A,C=s.a[Z],s.c[Z]; o=a+A*(1-a); s.c[Z]=np.where(o[...,None]>1e-4,(c*a[...,None]+C*(A*(1-a))[...,None])/np.maximum(o,1e-4)[...,None],C); s.a[Z]=o
    def _feld(s,x0,y0,x1,y1,rand):
        R=int(rand*SS)+4; return (slice(max(0,int(y0)-R),min(s.H,int(y1)+R)),slice(max(0,int(x0)-R),min(s.W,int(x1)+R)))
    def fl(s,p,f,sch=None,licht=(-.6,.8),linie=1.0,wack=.8,deck=1.0,warm=None,innen=False,weich=0,koernung=0,m=None,rund=None,schatten=1.0):
        # eine Farbflaeche: Umriss p oder fertige Maske m, Farbe f, Schatten sch, linie: Dicke der Tusche, 0 ist ohne
        f=H(f) if isinstance(f,str) else np.asarray(f,np.float32); sch=f*np.array([.72,.70,.80]) if sch is None else (H(sch) if isinstance(sch,str) else np.asarray(sch,np.float32))
        sch=f*.45+sch*.55 # Schatten bleibt ruhig
        if warm is not None: f=f*.75+H(warm)*.25
        if m is None:
            q=s.pt(p); x0,y0,x1,y1=min(x for x,y in q),min(y for x,y in q),max(x for x,y in q),max(y for x,y in q); Z=s._feld(x0,y0,x1,y1,6)
            hh,ww=Z[0].stop-Z[0].start,Z[1].stop-Z[1].start
            if hh<=0 or ww<=0: return
            im=Image.new('L',(ww,hh)); ImageDraw.Draw(im).polygon([(x-Z[1].start,y-Z[0].start) for x,y in q],255); M=np.asarray(im,np.float32)/255; ganz=None
        else:
            if not (m>.5).any(): return m
            ys,xs=np.nonzero(m>.5); x0,x1,y0,y1=xs.min(),xs.max(),ys.min(),ys.max(); Z=s._feld(x0,y0,x1,y1,6); M=m[Z]
        kl=min(x1-x0,y1-y0)/SS
        # Ecken runden wie mit weicher Feder, kleine Dinge bleiben, wie sie sind
        g=min(2.4,kl*.10) if rund is None else rund
        if g>.25 and M.shape[0]>3: M=np.where(gf(M,g*SS)>.5,1.,0.)
        on=M>.5
        if not on.any(): return
        d=edt(on)-edt(~on) # innen positiv
        a=hart(d,1.5)*deck
        if innen: a=a*(s.a[Z]>.5)*(1-s.l[Z])
        # Schatten: was uebrig bleibt, wenn man die Flaeche zum Licht schiebt
        off=min(6.5,max(.8,kl*.17))*SS*schatten; L=np.array(licht)/np.hypot(*licht)
        hell=np.zeros_like(d); dy,dx=int(round(-L[1]*off)),int(round(L[0]*off)); H_,W_=d.shape
        hell[max(0,dy):H_+min(0,dy),max(0,dx):W_+min(0,dx)]=d[max(0,-dy):H_-max(0,dy),max(0,-dx):W_-max(0,dx)]
        t=(1-hart(hell,2.)) if schatten>0 else np.zeros_like(d); c=f*(1-t[...,None])+sch*t[...,None]
        s._auf(Z,c.clip(0,1),a)
        if linie>0:
            yy,xx=np.mgrid[0:H_,0:W_]; u=((xx-W_/2)/W_+(yy-H_/2)/H_).clip(-.6,.6) # rechts unten dicker, wie mit der Feder gezogen
            w=s.dick*min(1.,.45+.55*linie)*(1+.45*u)*SS*min(1.,.35+kl/16); z=hart(w*.62-np.abs(d+w*.12),1.5)*deck
            if innen: z=z*(s.a[Z]>.5)*(1-s.l[Z])
            else: s.l[Z]=np.maximum(s.l[Z]*(1-a),z)
            s._auf(Z,np.broadcast_to(s.tu*.86+sch*.14,c.shape),z)
        return
    def st(s,p,b,f=None,deck=.8,trocken=.5,innen=False):
        # Federstrich, laeuft an den Enden duenn aus
        q=s.pt(p); f=s.tu if f is None else H(f) if isinstance(f,str) else f; Z=s._feld(min(x for x,y in q),min(y for x,y in q),max(x for x,y in q),max(y for x,y in q),b)
        hh,ww=Z[0].stop-Z[0].start,Z[1].stop-Z[1].start
        if hh<=0 or ww<=0: return
        im=Image.new('L',(ww,hh)); D=ImageDraw.Draw(im); q=[(x-Z[1].start,y-Z[0].start) for x,y in q]
        z=[q[0]]; 
        for a,c in zip(q,q[1:]): k=max(1,int(np.hypot(c[0]-a[0],c[1]-a[1])/3)); z+=[(a[0]+(c[0]-a[0])*i/k,a[1]+(c[1]-a[1])*i/k) for i in range(1,k+1)]
        n=len(z)-1
        for i,(x,y) in enumerate(z): w=max(b,1.0)*SS*(.45+.55*min(1,4*min(i,n-i)/max(n,1)))/2; D.ellipse((x-w,y-w,x+w,y+w),255)
        m=gf(np.asarray(im,np.float32)/255,.8)*(min(1,deck*1.15) if f is s.tu else min(1,.6+deck*.45))
        if innen: m=m*(s.a[Z]>.5)*(1-s.l[Z])
        s._auf(Z,np.broadcast_to(f,m.shape+(3,)),m)
    def ast(s,p,b0,b1,f,sch=None,**k):
        # Ast oder Stamm: Mittellinie, Dicke am Anfang und Ende
        p=cat(p,6,False); L=[];R=[]; n=len(p)
        for i,(x,y) in enumerate(p):
            a,b=p[max(0,i-1)],p[min(n-1,i+1)]; dx,dy=b[0]-a[0],b[1]-a[1]; l=max(1e-6,(dx*dx+dy*dy)**.5); w=(b0+(b1-b0)*i/(n-1))/2
            L.append((x-dy/l*w,y+dx/l*w)); R.append((x+dy/l*w,y-dx/l*w))
        return s.fl(L+R[::-1],f,sch,rund=0,**k)
    def laub(s,x,y,a,b,f,sch,n=16,gr=7,linie=1.0,**k):
        # Laubwolke: runde Beulen ringsum, innen ein paar Bogen
        z=max(5,int(round(pi*(a+b)/(gr*1.7)))); im=Image.new('L',(s.W,s.H)); D=ImageDraw.Draw(im); D.polygon(s.pt(el(x,y,a*.92,b*.92)),255); v=s.r.uniform(0,6)
        for i in range(z): q=v+i*2*pi/z; g=gr*s.r.uniform(.85,1.2); (px,py),=s.pt([(x+a*.82*cos(q),y+b*.82*sin(q))]); D.ellipse((px-g*SS,py-g*.85*SS,px+g*SS,py+g*.85*SS),255)
        s.fl(None,f,sch,m=np.asarray(im,np.float32)/255,linie=max(.7,linie),rund=.3)
        for i in range(max(1,int(a*b/170)) if a>9 else 0):
            q=s.r.uniform(0,2*pi); r=s.r.uniform(.15,.6); px,py=x+a*r*cos(q),y+b*r*sin(q); s.st(el(px,py,gr*.55,gr*.45,0,24)[13:23],1.3,H(sch)*.8+s.tu*.2,.8,innen=True)
    def gras(s,x,b,n,h,f,deck=.9):
        # Bueschel aus wenigen dicken Halmen statt vieler duenner
        k=max(1,int(round(n/7)))
        for i in range(k):
            q=x-b+2*b*(i+.5)/k+s.r.uniform(-.2,.2)*b/k; g=h*s.r.uniform(.75,1.0); w=max(3.4,h*.30); p=[]
            for z,hh in((-1.9,.55),(-.65,1.0),(.75,.82),(1.9,.5)): p+=[(q+(z-.55)*w,-1),(q+z*w*1.35,g*hh),(q+(z+.55)*w,-1)]
            s.fl(p+[(q+w,-2),(q-w,-2)],f[min(1,len(f)-1)],f[0],linie=.12,rund=0,deck=1)
    def fleck(s,x,y,a,b,f,deck=.3): # Standschatten, flach und mit klarer Kante
        s.fl(el(x,y,a*.80,b*.72,0,60),H(f)*.7,linie=0,deck=min(.34,deck*.65),rund=0,schatten=0)
    def aus(s):
        k=SS//AUS; q=np.dstack([s.c*s.a[...,None],s.a]).reshape(s.h*AUS,k,s.w*AUS,k,4).mean((1,3)); a=q[...,3:]; c=np.where(a>1e-3,q[...,:3]/np.maximum(a,1e-3),s.tu)
        return Image.fromarray((np.dstack([c,a]).clip(0,1)*255+.5).astype(np.uint8),'RGBA')

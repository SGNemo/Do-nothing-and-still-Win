# Malmaschine fuer die Kulissen: nasse Farbflaechen mit Pigmentrand, Koernung und gebrochener farbiger Linie,
# damit sich die Hintergruende von den getuschten Figuren absetzen. Braucht numpy, scipy, pillow.
import numpy as np, zlib
from math import cos, sin, pi
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter as gf, map_coordinates as mc, distance_transform_edt as edt
SS=3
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
class Bild:
    # w, h in Spielpunkten, Fusspunkt (ox, oy) von links und unten
    def __init__(s,w,h,ox,oy,name='',tusche='2a2438'):
        s.name=name; s.w,s.h,s.ox,s.oy=w,h,ox,oy; s.W,s.H=w*SS,h*SS; s.r=np.random.default_rng(zlib.crc32(name.encode()))
        s.c=np.zeros((s.H,s.W,3),np.float32); s.a=np.zeros((s.H,s.W),np.float32); s.tu=H(tusche)
        sh=(s.H,s.W); s.korn=rausch(s.r,sh,1.0)*.6+rausch(s.r,sh,2.4)*.5
        s.wolke=rausch(s.r,sh,17); s.mittel=rausch(s.r,sh,6); s.dx=rausch(s.r,sh,8)*.7+rausch(s.r,sh,3)*.35; s.dy=rausch(s.r,sh,8)*.7+rausch(s.r,sh,3)*.35
        s.yy,s.xx=np.mgrid[0:s.H,0:s.W].astype(np.float32)
    def pt(s,p): return [((x+s.ox)*SS,s.H-(y+s.oy)*SS) for x,y in p]
    def maske(s,p,wack=1.0,weich=.8):
        im=Image.new('L',(s.W,s.H)); ImageDraw.Draw(im).polygon(s.pt(p),255); return s._w(np.asarray(im,np.float32)/255,wack,weich)
    def _w(s,m,wack,weich):
        if wack>0: m=mc(m,(s.yy+s.dy*wack*SS,s.xx+s.dx*wack*SS),order=1,mode='constant')
        return gf(m,weich)
    def auf(s,c,a):
        o=a+s.a*(1-a); s.c=np.where(o[...,None]>1e-4,(c*a[...,None]+s.c*(s.a*(1-a))[...,None])/np.maximum(o,1e-4)[...,None],s.c); s.a=o
    def _teil(s,p,rand,malen):
        # nur den Ausschnitt rechnen, in dem gemalt wird
        q=s.pt(p); R=int(rand*SS)+12; x0=max(0,int(min(x for x,y in q))-R); x1=min(s.W,int(max(x for x,y in q))+R); y0=max(0,int(min(y for x,y in q))-R); y1=min(s.H,int(max(y for x,y in q))+R)
        if x1<=x0 or y1<=y0: return
        t=object.__new__(Bild); t.__dict__.update(s.__dict__); Z=(slice(y0,y1),slice(x0,x1))
        for n in('c','a','korn','wolke','mittel','dx','dy'): setattr(t,n,getattr(s,n)[Z])
        t.W,t.H=x1-x0,y1-y0; t.yy,t.xx=np.mgrid[0:t.H,0:t.W].astype(np.float32); t.pt=lambda P:[(x-x0,y-y0) for x,y in Bild.pt(s,P)]; t.ganz=True
        malen(t); s.c[Z]=t.c; s.a[Z]=t.a
    ganz=False
    def fl(s,p,f,sch=None,**k):
        if s.ganz or k.get('m') is not None: s._fl(p,f,sch,**k)
        else: s._teil(p,2+3*k.get('wack',.8)+2*k.get('weich',.8),lambda t:t._fl(p,f,sch,**k))
    def st(s,p,b,*a,**k): s._teil(p,b+3,lambda t:t._st(p,b,*a,**k))
    def _fl(s,p,f,sch=None,licht=(-.6,.8),linie=1.0,wack=.8,deck=1.0,warm=None,innen=False,weich=.8,koernung=1.0,m=None):
        # eine Farbflaeche: p Umriss, f Farbe, sch Schattenfarbe, warm: Farbe, die hineinlaeuft
        f=H(f) if isinstance(f,str) else f; sch=f*np.array([.62,.62,.74]) if sch is None else (H(sch) if isinstance(sch,str) else sch)
        if m is None: m=s.maske(p,wack,weich)
        if innen: m=m*st(.4,.9,s.a)
        on=m>.5
        if not on.any(): return m
        ys,xs=np.nonzero(on); x0,x1,y0,y1=xs.min(),xs.max()+1,ys.min(),ys.max()+1
        u=((s.xx-x0)/(x1-x0)-.5)*2; v=-((s.yy-y0)/(y1-y0)-.5)*2
        d=edt(on)/SS; rund=np.exp(-d/ max(2.5,min(x1-x0,y1-y0)/SS*.16))
        li=u*licht[0]+v*licht[1]                      # 1 im Licht, -1 im Schatten
        k=-li*.75+s.wolke*.22+s.mittel*.10+rund*.35*(-li>.0)
        t=.30*st(-.55,.0,k)+.38*st(.10,.24,k)+.32*st(.50,.60,k)   # drei Lasuren, Kanten halb trocken
        c=f*(1-t[...,None])+sch*t[...,None]
        c=c+(1-c)*(.20*st(.45,1.0,li+s.mittel*.12)*(1-t))[...,None]  # Papier scheint durch
        if warm is not None: c=c+(H(warm)-c)*(.55*st(.3,1.3,s.wolke+s.mittel*.3))[...,None]
        c=c*(1-.20*np.exp(-d/1.3)*(1+.5*s.mittel).clip(0,2))[...,None]*(1+.045*koernung*s.korn)[...,None]
        a=m*deck
        if linie>0:                                     # farbige Linie, mal dick, mal fast weg
            z=(.55+.35*s.mittel+.25*(-li)).clip(.0,1.2)*linie; l=on*st(z*1.5+.45,z*1.5-.35,d)*(.45+.5*z.clip(0,1)); c=c*(1-l[...,None])+s.tu*l[...,None]
        s.auf(c.clip(0,1),a); return m
    def _st(s,p,b,f=None,deck=.8,trocken=.5,innen=False):
        # Pinselstrich, laeuft an den Enden duenn aus
        f=s.tu if f is None else H(f); im=Image.new('L',(s.W,s.H)); D=ImageDraw.Draw(im); q=s.pt(p); n=len(q)-1
        for i in range(n):
            w=b*SS*(.35+.65*sin(pi*min(1,max(0,(i+.7)/(n+.4)))))
            D.line([q[i],q[i+1]],255,max(1,round(w))); D.ellipse((q[i+1][0]-w/2,q[i+1][1]-w/2,q[i+1][0]+w/2,q[i+1][1]+w/2),255)
        m=s._w(np.asarray(im,np.float32)/255,.35,.7)*(1-trocken*st(.2,1.4,s.korn*.6+s.mittel*.5))
        if innen: m=m*st(.4,.9,s.a)
        s.auf(np.broadcast_to(f,s.c.shape)*(1+.04*s.korn)[...,None],m*deck)
    def ast(s,p,b0,b1,f,sch=None,**k):
        # Ast oder Stamm: Mittellinie, Dicke am Anfang und Ende
        p=cat(p,6,False); L=[];R=[]; n=len(p)
        for i,(x,y) in enumerate(p):
            a,b=p[max(0,i-1)],p[min(n-1,i+1)]; dx,dy=b[0]-a[0],b[1]-a[1]; l=max(1e-6,(dx*dx+dy*dy)**.5); w=(b0+(b1-b0)*i/(n-1))/2
            L.append((x-dy/l*w,y+dx/l*w)); R.append((x+dy/l*w,y-dx/l*w))
        return s.fl(L+R[::-1],f,sch,**k)
    def laub(s,x,y,a,b,f,sch,n=16,gr=7,**k):
        # Laubmasse aus vielen Tupfern
        im=Image.new('L',(s.W,s.H)); D=ImageDraw.Draw(im)
        for i in range(n*3):
            q=s.r.uniform(0,2*pi); z=s.r.uniform(.0,1)**.5; g=gr*s.r.uniform(.6,1.25)
            (px,py),=s.pt([(x+a*z*cos(q),y+b*z*sin(q))]); D.ellipse((px-g*SS,py-g*.72*SS,px+g*SS,py+g*.72*SS),255)
        m=s._w(np.asarray(im,np.float32)/255,1.5,.8); s.fl(None,f,sch,m=m,**k)
        for i in range(n): # Lichttupfer
            q=s.r.uniform(.2,.9)*pi; z=s.r.uniform(.1,.85); px,py=x+a*z*cos(q),y+b*z*sin(q); g=gr*s.r.uniform(.22,.5)
            s.fl(el(px,py,g*1.3,g*.7,s.r.uniform(-.5,.5)),H(f)*.55+.45*np.array([1,1,.86]),H(f),linie=0,deck=.5,innen=True,wack=1.2)
    def gras(s,x,b,n,h,f,deck=.9):
        for i in range(n):
            q=x+s.r.uniform(-b,b); g=h*s.r.uniform(.5,1.1); k=s.r.uniform(-.5,.5)*g
            s.st(cat([(q,-1),(q+k*.3,g*.55),(q+k,g)],5,False),1.7,f[i%len(f)],deck,.25)
    def fleck(s,x,y,a,b,f,deck=.3): # weicher Fleck auf dem Boden, haelt das Bild im Grund fest
        d=((s.xx/SS-s.ox-x)/a)**2+((s.H/SS-s.yy/SS-s.oy-y)/b)**2; m=st(1.0,.25,d+.18*s.mittel)*deck; s.auf(np.broadcast_to(H(f),s.c.shape),m)
    def aus(s):
        r=np.minimum(np.minimum(s.xx,s.W-1-s.xx),np.minimum(s.yy,s.H-1-s.yy)); s.a=s.a*st(0,5*SS,r) # nichts endet mit harter Bildkante
        q=np.dstack([s.c*s.a[...,None],s.a]); q=q.reshape(s.h,SS,s.w,SS,4).mean((1,3)); a=q[...,3:]; c=np.where(a>1e-3,q[...,:3]/np.maximum(a,1e-3),s.tu)
        return Image.fromarray((np.dstack([c,a]).clip(0,1)*255+.5).astype(np.uint8),'RGBA')

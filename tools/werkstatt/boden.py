# Boeden der drei Welten als nahtlose Bilder, die Farben mischt erst der Shader (stil/shader/aquarell.gdshaderinc).
# Aufruf: python3 boden.py <Repo> [papier friedhof western krimi karte ...]
import sys, os
from multiprocessing import Pool
from scipy.spatial import cKDTree
from aquarell import *
def norm(x,a=2,b=98): lo,hi=np.percentile(x,(a,b)); return np.clip((x-lo)/(hi-lo),0,1)
def save(z,n,*k): Image.fromarray((np.dstack(k).clip(0,1)*255+.5).astype(np.uint8)).save(f'{z}/stil/kulissen/{n}.png'); print(n)
class Blatt:
    def __init__(s,N,seed): s.N=N; s.i=Image.new('L',(N,N)); s.D=ImageDraw.Draw(s.i); s.r=np.random.default_rng(seed)
    def _v(s,p,rand):
        xs=[q[0] for q in p]; ys=[q[1] for q in p]
        for a in(-s.N,0,s.N):
            for b in(-s.N,0,s.N):
                if max(xs)+a>-rand and min(xs)+a<s.N+rand and max(ys)+b>-rand and min(ys)+b<s.N+rand: yield [(x+a,y+b) for x,y in p]
    def strich(s,p,w,v):
        for q in s._v(p,w+2):
            n=len(q)-1
            for i in range(n):
                k=max(1,w*(.4+.6*sin(pi*(i+.6)/(n+.2)))); s.D.line([q[i],q[i+1]],int(v*255),round(k))
    def flaeche(s,p,v):
        for q in s._v(p,2): s.D.polygon(q,int(v*255))
    def aus(s,weich=.7): return gf(np.asarray(s.i,np.float32)/255,weich,mode='wrap')
def trocken(m,r,k=.5): # Pinselstriche setzen aus, wo das Papier rau ist
    n=rausch(r,m.shape,1.6,True)*.6+rausch(r,m.shape,5,True)*.5; return m*(1-k*st(.0,1.3,n))
def zellen(N,n,r,ry=1.0,punkte=None):
    # Steinplatten: Abstand zur Fuge und Nummer der Platte
    p=r.uniform(0,N,(n,2)) if punkte is None else punkte
    if punkte is None:
        for _ in range(4): # gleichmaessiger verteilen
            q=np.concatenate([p+[a*N,b*N] for a in(-1,0,1) for b in(-1,0,1)]); d,i=cKDTree(q).query(p,k=2); p=(p+(p-q[i[:,1]])*.18)%N
    q=np.concatenate([p+[a*N,b*N] for a in(-1,0,1) for b in(-1,0,1)]); yy,xx=np.mgrid[0:N,0:N]; dx=rausch(r,(N,N),14,True)*3; dy=rausch(r,(N,N),14,True)*3
    d,i=cKDTree(q).query(np.dstack([xx+dx,yy+dy]).reshape(-1,2),k=2,workers=1); return (d[:,1]-d[:,0]).reshape(N,N),(i[:,0]%len(p)).reshape(N,N)
def papier(z):
    N=1024; r=np.random.default_rng(5); s=(N,N)
    korn=norm(rausch(r,s,.9,True)*.6+rausch(r,s,2.2,True)*.6+rausch(r,s,6,True)*.25,.5,99.5)
    # Wasserraender: scharfe Pigmentkante, nach innen auslaufend
    v=np.zeros(s,np.float32)
    for sig,tt,g in((70,(-.9,.1,1.0),1.0),(34,(-.8,.7),.6)):
        n=rausch(r,s,sig,True)+.10*rausch(r,s,9,True)+.05*rausch(r,s,4,True)
        for t in tt: v+=g*np.where(n>t,np.exp(-abs(n-t)/.10),np.exp(-abs(t-n)/.012))
    wolke=norm(rausch(r,s,90,True)+.45*rausch(r,s,38,True)+.2*rausch(r,s,16,True))
    save(z,'papier',korn,(v/1.6).clip(0,1),wolke)
def friedhof(z):
    N=2048; a,b=Blatt(N,1),Blatt(N,2); r=a.r; dicht=rausch(r,(N,N),75,True)
    for i in range(5200): # Grasbueschel aus wenigen Strichen
        x,y=r.uniform(0,N,2)
        if dicht[int(y),int(x)]<r.uniform(-.7,1.9): continue
        for j in range(r.integers(2,6)):
            q=x+r.uniform(-11,11); h=r.uniform(9,25); k=r.uniform(-.45,.45)*h; p=[(q,y),(q+k*.3,y-h*.55),(q+k,y-h)]
            (a if r.uniform()<.6 else b).strich(p,r.uniform(2,4.2),r.uniform(.45,1))
    for i in range(520): # breite Pinselzuege
        x,y=r.uniform(0,N,2); l=r.uniform(50,170); w=r.uniform(-.35,.35); (a if i%2 else b).strich([(x+l*t,y+l*t*w+8*sin(3*t)) for t in np.linspace(0,1,8)],r.uniform(7,17),r.uniform(.10,.24))
    for i in range(420): # Laub und Blueten
        x,y=r.uniform(0,N,2); (b if i%3 else a).flaeche(el(x,y,r.uniform(3,6),r.uniform(2,3.4),r.uniform(0,3)),r.uniform(.5,.95))
    e,n=zellen(N,560,r); da=r.uniform(0,1,560)[n]<.62; hell=r.uniform(.52,.86,560)[n]; kante=st(7,12,e)
    B=np.where(da,.40+(hell-.40)*kante-.36*np.exp(-((e-8)/3.2)**2),.42); c=Blatt(N,3)
    for i in range(3600): # Kies zwischen den Platten
        x,y=r.uniform(0,N,2)
        if da[int(y),int(x)] and e[int(y),int(x)]>6: continue
        g=r.uniform(2.4,6.5); c.flaeche(el(x,y+1.8,g*1.1,g*.8),.12); c.flaeche(el(x,y,g,g*.66),r.uniform(.5,.85))
    k=np.asarray(c.i,np.float32)/255; B=np.where(k>0,k,B)+.03*rausch(r,(N,N),7,True); save(z,'boden-friedhof',trocken(a.aus(),r),trocken(b.aus(),r),gf(B,.8,mode='wrap'))
def western(z):
    N=2048; a,b=Blatt(N,11),Blatt(N,12); r=a.r
    f=rausch(r,(N,N),120,True)*30
    for i in range(560): # Windrippeln im Sand
        x,y=r.uniform(0,N,2); l=r.uniform(120,420); g=r.uniform(.02,.05); p=[(x+l*t,y+f[int(y),int(x+l*t)%N]*1.0+7*sin(l*t*g)) for t in np.linspace(0,1,16)]
        w=r.uniform(3,8); v=r.uniform(.3,.75); a.strich(p,w,v); b.strich([(q[0]+4,q[1]-w*1.2) for q in p],w*.9,v)
    for i in range(300): x,y=r.uniform(0,N,2); l=r.uniform(80,240); (a if i%2 else b).strich([(x+l*t,y+10*sin(3*t)) for t in np.linspace(0,1,8)],r.uniform(12,26),r.uniform(.08,.2))
    for i in range(900): x,y=r.uniform(0,N,2); g=r.uniform(2,7); a.flaeche(el(x+1,y+2,g*1.15,g*.8),.8); b.flaeche(el(x,y,g*.8,g*.5),.9)
    for i in range(700): # duerre Halme
        x,y=r.uniform(0,N,2); [a.strich([(x,y),(x+k*.4,y-h*.5),(x+k,y-h)],2.4,.7) for k,h in((-9,13),(-2,18),(8,14))]
    e,n=zellen(N,230,r); hell=r.uniform(.42,.72,230)[n]; d=5+3*rausch(r,(N,N),20,True); B=hell-.42*st(d+3,d-3,e)+.16*np.exp(-((e-d-7)/4)**2); save(z,'boden-western',trocken(a.aus(),r),trocken(b.aus(),r),gf(B,.8,mode='wrap'))
def krimi(z):
    N=2048; r=np.random.default_rng(21); R,C=32,28; ph,pw=N/R,N/C; p=[]
    for j in range(R):
        for i in range(C): p.append(((i+.5*(j%2)+.5+r.uniform(-.1,.1))*pw%N,((j+.5+r.uniform(-.09,.09))*ph)%N))
    p=np.array(p); q=np.concatenate([p+[a*N,b*N] for a in(-1,0,1) for b in(-1,0,1)]); yy,xx=np.mgrid[0:N,0:N]; dx=rausch(r,(N,N),9,True)*1.6; dy=rausch(r,(N,N),9,True)*1.6
    # Kopfsteine mit runden Ecken: Abstand in gestauchtem Mass
    P=np.dstack([(xx+dx)/pw,(yy+dy)/ph]).reshape(-1,2); Q=q/[pw,ph]; d,i=cKDTree(Q).query(P,k=1,p=4); d=d.reshape(N,N); i=i.reshape(N,N); o=(P-Q[i.ravel()]).reshape(N,N,2); hell=r.uniform(0,1,len(p))[i%len(p)]
    fuge=st(.40,.475,d+.018*rausch(r,(N,N),6,True)); li=(-o[...,0]*.5-o[...,1])*2; glanz=st(.35,.85,li+.12*rausch(r,(N,N),7,True))*(1-fuge)*(.35+.65*hell); schatten=st(.1,.9,-li)*(1-fuge)*.42+.22*(1-hell)*(1-fuge)
    A=np.clip(fuge*.95+schatten,0,1)
    G=6; e=np.minimum(np.abs(((xx+dx*1.4)/(N/G)+.5*((yy//(N/8))%2))%1-.5)*-1+.5,1); u=e*N/G; v=np.abs(((yy+dy*1.4)/(N/8))%1-.5)*-1+.5; v=v*N/8; e=np.minimum(u,v); c=Blatt(N,22)
    for _ in range(26): # Risse
        x,y=r.uniform(0,N,2); w=r.uniform(0,6.3); s=[(x,y)]
        for k in range(r.integers(4,9)): w+=r.uniform(-.7,.7); x+=26*cos(w); y+=26*sin(w); s.append((x,y))
        c.strich(s,3.4,.8)
    pl=(np.floor((xx+dx*1.4)/(N/G)+.5*((yy//(N/8))%2)).astype(int)%G*7+(yy//(N/8)).astype(int)*13)%11/11; B=.62+.10*pl-.5*st(7,3,e)+.13*np.exp(-((e-11)/4)**2)-.35*c.aus(); save(z,'boden-krimi',trocken(gf(A,.8,mode='wrap'),r,.25),trocken(gf(glanz,.9,mode='wrap'),r,.6),gf(B,.8,mode='wrap'))
def karte(z):
    # Friedhof von oben, 144 m im Quadrat: rot Weg (ueber .5), gruen Farbton, blau Graeberfeld oder Wildnis
    N=512; r=np.random.default_rng(33); s=(N,N); n=rausch(r,s,30,True)+.12*rausch(r,s,9,True); gy,gx=np.gradient(n); g=np.sqrt(gx*gx+gy*gy)+.010
    d=np.abs(n)/g*144/N                  # ungefaehrer Abstand zur Wegmitte in Metern
    w=1.7+.35*rausch(r,s,14,True); R=np.clip(.5+(w-gf(d.clip(0,14),1.0,mode='wrap'))/16,0,1)
    save(z,'karte-friedhof',R,norm(rausch(r,s,34,True)+.3*rausch(r,s,12,True)),norm(rausch(r,s,26,True)))
F=dict(papier=papier,friedhof=friedhof,western=western,krimi=krimi,karte=karte)
def los(a): F[a[0]](a[1])
if __name__=='__main__':
    os.makedirs(sys.argv[1]+'/stil/kulissen',exist_ok=True)
    with Pool(4) as p: p.map(los,[(n,sys.argv[1]) for n in(sys.argv[2:] or F)],1)

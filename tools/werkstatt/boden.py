# Boeden der drei Welten als nahtlose Bilder, flach und getuscht wie im Trickfilm. Die Farben mischt der Shader (stil/shader/trickboden.gdshaderinc).
# Aufruf: python3 boden.py <Repo> [papier flecken friedhof western krimi karte ...]
# Kanaele der Boeden: rot Tusche (Halme, Risse, Fugen), gruen helle Zeichen (Blueten, Glanz), blau Platten (0 Tusche, .45 Fuge, ab .6 Stein in drei Helligkeiten)
import sys, os
from multiprocessing import Pool
from scipy.spatial import cKDTree
from scipy.ndimage import distance_transform_edt as edt, zoom
from cel import *
def norm(x,a=2,b=98): lo,hi=np.percentile(x,(a,b)); return np.clip((x-lo)/(hi-lo),0,1)
def save(z,n,*k): Image.fromarray((np.dstack(k).clip(0,1)*255+.5).astype(np.uint8)).save(f'{z}/stil/kulissen/{n}.png'); print(n)
class Blatt: # nahtloses Blatt, doppelt gross gezeichnet
    def __init__(s,N,seed): s.N=N; s.i=Image.new('L',(2*N,2*N)); s.D=ImageDraw.Draw(s.i); s.r=np.random.default_rng(seed)
    def _v(s,p,rand):
        xs=[q[0] for q in p]; ys=[q[1] for q in p]
        for a in(-1,0,1):
            for b in(-1,0,1):
                dx,dy=a*s.N,b*s.N
                if max(xs)+dx>-rand and min(xs)+dx<s.N+rand and max(ys)+dy>-rand and min(ys)+dy<s.N+rand: yield [((x+dx)*2,(y+dy)*2) for x,y in p]
    def flaeche(s,p,v=1.):
        for q in s._v(p,4): s.D.polygon(q,int(v*255))
    def strich(s,p,b,v=1.): # Federstrich, an den Enden duenn
        z=[p[0]]
        for a,c in zip(p,p[1:]): k=max(1,int(np.hypot(c[0]-a[0],c[1]-a[1])/1.2)); z+=[(a[0]+(c[0]-a[0])*i/k,a[1]+(c[1]-a[1])*i/k) for i in range(1,k+1)]
        n=len(z)-1
        for q in s._v(z,b):
            for i,(x,y) in enumerate(q): w=b*(.35+.65*min(1,3*min(i,n-i)/max(1,n))); s.D.ellipse((x-w,y-w,x+w,y+w),int(v*255))
    def aus(s): return np.asarray(s.i.resize((s.N,s.N),Image.BOX),np.float32)/255
def streu(N,n,r,ab): # Punkte mit Mindestabstand, nahtlos
    p=[]
    for _ in range(n*30):
        q=r.uniform(0,N,2)
        if all(np.hypot(*(((q-o)+N/2)%N-N/2))>ab for o in p): p.append(q)
        if len(p)>=n: break
    return p
def zellen(N,n,r,runden=3):
    p=r.uniform(0,N,(n,2))
    for _ in range(runden): # gleichmaessiger verteilen
        q=np.concatenate([p+[a*N,b*N] for a in(-1,0,1) for b in(-1,0,1)]); t=cKDTree(q); g=np.stack(np.meshgrid(np.arange(0,N,8),np.arange(0,N,8)),-1).reshape(-1,2).astype(float); i=t.query(g)[1]%n
        for k in range(n):
            m=i==k
            if m.any(): d=((g[m]-p[k])+N/2)%N-N/2; p[k]=(p[k]+d.mean(0)*.7)%N
    q=np.concatenate([p+[a*N,b*N] for a in(-1,0,1) for b in(-1,0,1)]); yy,xx=np.mgrid[0:N,0:N]; dx=rausch(r,(N,N),26,True)*4; dy=rausch(r,(N,N),26,True)*4
    d,i=cKDTree(q).query(np.dstack([xx+dx,yy+dy]).reshape(-1,2),k=2,workers=1); return (d[:,1]-d[:,0]).reshape(N,N),(i[:,0]%n).reshape(N,N)
def platten(e,n,zahl,r,fuge,da=1.0,rund=7,linie=3.2):
    # runde Steinplatten mit Tuscherand und hartem Schatten unten
    N=e.shape[0]; z=(r.uniform(0,1,zahl)<da)[n]; m=gf(((e>fuge)&z).astype(np.float32),rund,mode='wrap')>.55
    T=np.pad(m,64,mode='wrap'); d=(edt(T)-edt(~T))[64:-64,64:-64]; ton=np.array([.68,.80,.92])[r.integers(0,3,zahl)][n]
    s=np.roll(np.roll(d,-5,0),-2,1) # Schatten rechts unten
    B=ton-.13*(1-hart(s-linie,1.5)); B=.45+(B-.45)*hart(d,1.5); li=hart(linie/2-np.abs(d-linie*.3),1.5); return B*(1-li)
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
def flecken(z):
    # Drei Sorten runder Flecken als Abstand zum Rand (die beiden grossen sind Kerne, der Shader zieht sie nach aussen auf, das rundet Ecken): .5 ist der Rand, je .1 rund 13 Bildpunkte. So bleibt jede Kante im Shader glatt
    N=1024; r=np.random.default_rng(44); k=[]
    for sig,t in((52,.75),(30,1.05),(15,.75)):
        n=rausch(r,(N,N),sig,True); m=np.pad(n>t,128,mode='wrap'); d=(edt(m)-edt(~m))[128:-128,128:-128]; k.append(.5+gf(d,sig*.3,mode='wrap')/128)
    save(z,'flecken',*k)
def friedhof(z):
    N=2048; a,b=Blatt(N,1),Blatt(N,2); r=a.r
    for x,y in streu(N,150,r,95): # Grasbueschel: drei, vier Halme
        g=r.uniform(.8,1.25)
        for q,k,h in((-9,-7,15),(-2,-2,24),(5,5,20),(11,10,12))[:r.integers(3,5)]: a.strich(cat([(x+q*g,y),(x+(q+k*.35)*g,y-h*.6*g),(x+(q+k)*g,y-h*g)],5,False),2.0*g,.9)
    for x,y in streu(N,120,r,100): # kleine Bodenwellen
        l=r.uniform(16,34); a.strich(cat([(x-l,y+3),(x-l*.3,y-3),(x+l*.4,y-2),(x+l,y+4)],6,False),1.7,.55)
    for x,y in streu(N,46,r,150): # Bluemchen in kleinen Gruppen
        for _ in range(r.integers(1,4)):
            u,v=x+r.uniform(-34,34),y+r.uniform(-22,22); [b.flaeche(el(u+4.6*cos(w),v+3.7*sin(w),3.6,2.9),1) for w in np.arange(5)*2*pi/5+r.uniform(0,1)]; b.flaeche(el(u,v,2,1.6),0)
    for x,y in streu(N,90,r,110): # helle Halme
        for q,k,h in((-5,-6,13),(1,1,19),(7,8,12)): b.strich([(x+q,y),(x+q+k*.4,y-h*.6),(x+q+k,y-h)],2.6,.6)
    e,n=zellen(N,300,r); save(z,'boden-friedhof',a.aus(),b.aus(),platten(e,n,300,r,17,.74,9,4.2))
def western(z):
    N=2048; a,b=Blatt(N,11),Blatt(N,12); r=a.r
    for x,y in streu(N,64,r,170): # Windrippeln: zwei, drei geschwungene Striche uebereinander
        l=r.uniform(50,105); v=r.uniform(.6,.9)
        for j in range(r.integers(2,4)):
            q=x+r.uniform(-24,24); h=y+j*17; m=l*(1-.22*j); p=cat([(q-m,h+3),(q-m*.45,h-5),(q,h+1),(q+m*.5,h-5),(q+m,h+2)],7,False); a.strich(p,2.0,v); b.strich([(u,w+5) for u,w in p],2.2,.55)
    for x,y in streu(N,110,r,105): # Kiesel
        for _ in range(r.integers(1,4)):
            g=r.uniform(3,7); u,v=x+r.uniform(-20,20),y+r.uniform(-12,12); a.flaeche(el(u+.8,v+1,g*1.3+1.6,g*.85+1.6),.9); a.flaeche(el(u,v,g*1.3,g*.85),0); b.flaeche(el(u,v,g*1.3,g*.85),0); b.flaeche(el(u-.8,v-.8,g,g*.6),.7)
    for x,y in streu(N,90,r,115): # duerre Halme
        [a.strich([(x+q,y),(x+q+k*.4,y-h*.55),(x+q+k,y-h)],1.9,.85) for q,k,h in((-6,-7,13),(0,-1,20),(6,7,14))]
    e,n=zellen(N,170,r); save(z,'boden-western',a.aus(),b.aus(),platten(e,n,170,r,11,.86,8,3.6))
def krimi(z):
    N=2048; r=np.random.default_rng(21); R,C=32,28; ph,pw=N/R,N/C; p=[]
    for j in range(R):
        for i in range(C): p.append(((i+.5*(j%2)+.5+r.uniform(-.07,.07))*pw%N,((j+.5+r.uniform(-.06,.06))*ph)%N))
    p=np.array(p); q=np.concatenate([p+[a*N,b*N] for a in(-1,0,1) for b in(-1,0,1)]); yy,xx=np.mgrid[0:N,0:N]; dx=rausch(r,(N,N),14,True)*2; dy=rausch(r,(N,N),14,True)*2
    # Kopfsteine: gezeichnet sind nur Gruppen davon, dazwischen bleibt die Strasse flach
    P=np.dstack([(xx+dx)/pw,(yy+dy)/ph]).reshape(-1,2); Q=q/[pw,ph]; d,i=cKDTree(Q).query(P,k=1,p=4); d=d.reshape(N,N); i=i.reshape(N,N)%len(p); o=(P-(Q[cKDTree(Q).query(P,k=1,p=4)[1]])).reshape(N,N,2)
    gross=rausch(r,(N,N),120,True); w=gross[p[:,1].astype(int)%N,p[:,0].astype(int)%N]+.35*r.standard_normal(len(p)); da=(w>.35)[i]
    rand=hart((d-.405)*pw,1.6)*hart((.468-d)*pw,1.6)*da
    dunkel=hart(((-o[...,0]*.45-o[...,1])*-1-.25)*pw,2)*hart((.41-d)*pw,2)*da*.30
    glanz=hart((.055-np.abs(np.hypot(o[...,0],o[...,1]*1.05)-.27))*pw,1.6)*((-o[...,0]*.6-o[...,1])>.17)*(r.uniform(0,1,len(p))<.42)[i]*da
    G=6; e=np.minimum(np.abs(((xx+dx)/(N/G)+.5*((yy//(N/8))%2))%1-.5)*-1+.5,1); u=e*N/G; v=np.abs(((yy+dy)/(N/8))%1-.5)*-1+.5; v=v*N/8; e=np.minimum(u,v); c=Blatt(N,22)
    for x,y in streu(N,12,r,300): # Risse
        w=r.uniform(0,6.3); s=[(x,y)]
        for k in range(r.integers(3,6)): w+=r.uniform(-.8,.8); x+=26*cos(w); y+=26*sin(w); s.append((x,y))
        c.strich(s,2.4,1)
    pl=(np.floor((xx+dx)/(N/G)+.5*((yy//(N/8))%2)).astype(int)%G*7+(yy//(N/8)).astype(int)*13)%3/2; B=.63+.09*pl; B=B*(1-.62*np.maximum(hart(4.2-e,1.5),c.aus())); save(z,'boden-krimi',np.maximum(rand,dunkel),glanz,B)
def karte(z):
    # Friedhof von oben, 144 m im Quadrat: rot Weg (ueber .5), gruen Farbton, blau Graeberfeld oder Wildnis
    N=512; r=np.random.default_rng(33); s=(N,N); n=rausch(r,s,30,True)+.12*rausch(r,s,9,True); gy,gx=np.gradient(n); g=np.sqrt(gx*gx+gy*gy)+.010
    d=np.abs(n)/g*144/N                  # ungefaehrer Abstand zur Wegmitte in Metern
    w=1.7+.35*rausch(r,s,14,True); R=np.clip(.5+(w-gf(d.clip(0,14),1.0,mode='wrap'))/16,0,1)
    save(z,'karte-friedhof',R,norm(rausch(r,s,34,True)+.3*rausch(r,s,12,True)),norm(rausch(r,s,26,True)))
    # Derselbe Weg fein und mit echtem Abstand zum Rand, nur fuer den Shader: (Wert - .5) * 9 Meter
    M=2048; g=zoom(np.pad(R,16,mode='wrap'),4,order=3)[64:-64,64:-64]; m=np.pad(gf(g,7,mode='wrap')+.012*rausch(r,(M,M),16,True)>.5,128,mode='wrap'); d=(edt(m)-edt(~m))[128:-128,128:-128]
    Image.fromarray(((.5+gf(d,5,mode='wrap')/128).clip(0,1)*255+.5).astype(np.uint8)).save(f'{z}/stil/kulissen/weg-friedhof.png')
F=dict(papier=papier,flecken=flecken,friedhof=friedhof,western=western,krimi=krimi,karte=karte)
def los(a): F[a[0]](a[1])
if __name__=='__main__':
    os.makedirs(sys.argv[1]+'/stil/kulissen',exist_ok=True)
    with Pool(4) as p: p.map(los,[(n,sys.argv[1]) for n in(sys.argv[2:] or F)],1)

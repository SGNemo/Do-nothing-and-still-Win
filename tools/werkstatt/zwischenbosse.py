# Zwischenbosse: Wackelpudding, Zwiebel, harte Nuss, Totengraeber, Radieschen auf dem Hochrad, Herr Ober.
# PYTHONPATH=tools/werkstatt:tools/werkstatt/figuren python3 tools/werkstatt/zwischenbosse.py packen stil [zwischen-pudding ...]
# ... zwischenbosse.py bogen zwischen-pudding probe.png [laufen,wut] [Stufe 0-2]
# Alle teilen sich eine Haltung (pose), jede Figur biegt sie sich zurecht und zeichnet sich dann selbst.
import bosse as BO
from bosse import *
s=sin
GR=dict(x=0,y=0,bend=0,lean=0,sx=1,sy=1,fl=(-9,0,0),fr=(10,0,0),hl=(-38,30),hr=(38,30),hm='faust',q=.4,L='boese',w=None,ex=None,k=0,rad=0,hut=0,hutr=0)
def pose(an,u,d,i,Z={}):
    w=2*pi*u; P={**GR,'L':['boese','boese','müde'][d],**Z.get('grund',{})}; hl,hr=P['hl'],P['hr']
    f=Z.get(an)
    if f: return {**P,**f(u,d,i,w,P)}
    if an=='laufen':
        a,b=lauf2(u,Z.get('schritt',17),Z.get('hub',12)); return {**P,'fl':a,'fr':b,'y':5*abs(s(w)),'x':2.5*s(w),'lean':-.07+.08*s(w),'bend':.14*s(w-.7),'sy':1+.07*cos(2*w),'sx':1-.06*cos(2*w),'k':-.1*s(w-.6),'hl':(hl[0]+6*s(w),hl[1]+5*cos(w)),'hr':(hr[0]+6*s(w),hr[1]-5*cos(w)),'q':P['q']+.12*s(w-.5),'hut':2*abs(s(w-.5)),'hutr':.1*s(w-1.2)}
    if an=='warten':
        b=s(w)
        if d==2: return {**P,'sy':1+.05*b,'sx':1-.04*b,'bend':.3,'k':-.14+.05*b,'hl':(hl[0]*.9,hl[1]-14),'hr':(hr[0]*.9,hr[1]-12+2*b),'q':P['q']-.2,'L':'müde'}
        return {**P,'sy':1+.05*b,'sx':1-.04*b,'bend':.05*s(w-.6),'k':.06*b,'hl':(hl[0],hl[1]+2*b),'hr':(hr[0],hr[1]+3*b),'q':P['q']+.08*s(w+1),'L':'grins' if d==0 else 'boese'}
    if an=='ausholen':
        H=dict(bend=-.6,lean=.1,x=-9,y=-3,sy=.9,sx=1.09,hl=(-20,84),hr=(-4,96),q=2.5,k=.18,L='ziel',fr=(18,9,.5),fl=(-12,0,0),hut=2,hutr=.2)
        q=folge([(0,'weich',{}),(.25,'weich',{'bend':.2,'sy':.9,'sx':1.09,'hr':(hr[0],hr[1]-10),'L':'ziel'}),(.65,'raus',H),(1,'gleich',H)],u,P)
        if u>.55: z=1.3*s(i*2.4); q['x']+=z; q['q']+=.03*z
        return q
    if an=='angriff':
        S=dict(bend=.95,lean=-.14,x=14,y=-5,sy=.88,sx=1.12,hr=(58,14),hl=(38,20),q=-.5,k=-.2,L='brüll',fl=(-20,3,-.5),fr=(18,0,0),hut=14,hutr=-.4)
        q=folge([(0,'gleich',S),(.12,'zack',{**S,'sy':.76,'sx':1.24,'hut':22}),(.35,'raus',{**S,'hut':12}),(.65,'weich',{'bend':-.12,'sy':1.08,'sx':.94,'L':'grins'}),(1,'weich',{'L':'grins'})],u,P)
        if i==0: q['w']=(2.3,-.4)
        if i in(1,2,3): q['ex']=('rums',i)
        return q
    if an=='getroffen':
        q=[1,.75,.35][i]; return {**P,'bend':-.6*q,'lean':.14*q,'sy':1-.2*q,'sx':1+.17*q,'k':.25*q,'hl':(-46,56),'hr':(48,62),'hm':'offen','L':'schmerz','x':-5*q,'hut':12*q,'hutr':.4*q,'q':P['q']+.5*q}
    if an=='spott':
        b=abs(s(u*pi*4)); return {**P,'bend':-.45-.12*b,'sy':.95+.1*b,'sx':1.05-.08*b,'y':3*b,'k':.2,'hl':(-14,22+3*b),'hr':(44,60+6*b),'L':'lach','hut':4*b}
    if an=='wut':
        b=s(i*2.6); q=folge([(0,'gleich',{'L':'schmerz','bend':-.4,'sy':.84,'sx':1.14}),(.25,'weich',{'L':'schreck','sy':1.12,'sx':.93}),(.45,'rein',{'L':'boese','sy':.7,'sx':1.25,'bend':.4}),(.56,'zack',{'L':'brüll','sy':1.18,'sx':.92,'bend':-.25,'hl':(-50,72),'hr':(52,76),'hut':16}),(.9,'gleich',{'L':'brüll','sy':1.12,'sx':.95,'bend':-.25,'hl':(-50,72),'hr':(52,76),'hut':12}),(1,'weich',{})],u,P)
        if .5<u<.92: q['x']=1.6*b; q['ex']=('dampf',(u-.5)/.42)
        return q
    if an=='ko': return {**P,'x':8*s(w),'lean':.13*s(w),'bend':.4*s(w-.6),'k':.25*s(w-1.1),'fl':(-16+4*s(w),3*max(0,s(w)),.2),'fr':(17+4*s(w),3*max(0,-s(w)),-.2),'hl':(-40,14),'hr':(42,16+3*cos(w)),'hm':'offen','L':'ko','ex':('sterne',u),'q':-.8+.1*s(w),'hutr':.3*s(w-1.4)}
    if an=='auftritt': return folge([(0,'gleich',{'sy':.5,'sx':1.4,'y':-3,'L':'schmerz'}),(.18,'raus',{'sy':1.2,'sx':.88,'y':14,'L':'schreck','hl':(-48,66),'hr':(50,70),'hut':12}),(.34,'rein',{'sy':.86,'sx':1.1}),(.55,'weich',{'L':'grins','bend':.7,'hr':(30,8),'hl':(-44,50)}),(.72,'halt',{'L':'grins','bend':.7,'hr':(30,8),'hl':(-44,50)}),(.86,'weich',{'L':'grins','bend':-.2}),(1,'weich',{'L':'grins'})],u,P)

# ---------------------------------------------------------------- Teile, die alle brauchen
def fuesse(c,p,hip,sp=9,r=9,w0=4.4,col=M2,dk=K1,bein=K1):
    for f,q in((p['fl'],-1),(p['fr'],1)):
        a=(p['x']*.6+q*sp,hip+p['y']+3); b=(f[0]+q*2,f[1]+7); c.glied(a,((a[0]+b[0])/2+6,(a[1]+b[1])/2+2),b,w0,w0*.88,bein); c.shoe(b[0],f[1],f[2],r,col,dk)
def auf(c,p,hip,H): c.y0=hip+p['y']; c.HH=H; c.bend=p['bend']; c.push(p['x'],hip+p['y'],p['lean'],p['sx'],p['sy'])
def zu(c): c.pop(); c.bend=0
def hand(c,p,a,h,L=36,w=4.4,r=8.8,side=None,ding=None): # ding zeichnet, was er haelt, im Griff
    A=c.welt(*a); h=c.welt(*h); c.los(); L=min(L,hypot(h[0]-A[0],h[1]-A[1])*1.25+7); c.arm(A,h,L,side if side else(1 if h[0]>A[0] else -1),w)
    if ding: c.push(h[0],h[1],p['q']); ding(); c.pop()
    c.glove(h[0],h[1],r,atan2(h[1]-A[1],h[0]-A[0])-.2,p['hm']); c.fest()
def gesicht(c,p,d,x,y,w,ra,ab,Id,haut=L1,my=None,luecke=True,braue=INK,h=1.2):
    Lx=laune(p['L']); mund(c,x,y-(my if my else ra*1.7),w,Lx,Id,((3,),(1,3,5))[d-1] if d and luecke else (),dick=1.2,beben=p['L'] in('brüll','schmerz'))
    for q in(-1,1):
        if Lx['auf'] in(0,-1,-3): c.ell(x+q*ab,y,ra*1.02,ra*1.05,haut,0,0)
        auge(c,x+q*ab,y,ra*(.92 if q<0 else 1.04),q,Lx,Id,haut,braue,h,d==2 and q<0,1.4)
def beiwerk(c,p,i,kopf,breit,vorn=60):
    e=p['ex']
    if p['w']: a,b=p['w']; wisch(c,p['x']+14,46,38,66,a,b)
    if not e: return
    if e[0]=='rums': striche(c,p['x']+vorn,10,14+7*e[1],34+7*e[1],8,.1,pi-.1,1.6)
    if e[0]=='dampf': [dampf(c,p['x']+q*breit*.7,kopf-16,7,e[1]*2,q,.4,4) for q in(-1,1)]
    if e[0]=='sterne': schwindel(c,p['x']+18*s(2*pi*e[1]),kopf+8,breit,8,e[1],4,8)

# ================================================================ Der Wackelpudding
def wabbel(k): # wackelt laenger nach als alle anderen
    def f(u,d,i,w,P): a,b=lauf2(u,12,8); return {'fl':a,'fr':b,'y':9*abs(s(w)),'x':2*s(w),'bend':.34*s(w-1),'lean':-.05,'sy':1+.17*cos(2*w-.4),'sx':1-.14*cos(2*w-.4),'k':.5*s(2*w-1.3),'hl':(-44+4*s(w),40+8*cos(w)),'hr':(46+4*s(w),40-8*cos(w)),'hut':5*abs(s(w-.7)),'hutr':.3*s(w-1.4)}
    return f
def pud_auf(u,d,i,w,P): # platscht vom Himmel, schwingt aus, wirft einen Kuss mit dem Bauch
    t=max(0,u-.12); z=2.718**(-4.2*t); return {'sy':1-.55*z*cos(t*26),'sx':1+.5*z*cos(t*26),'bend':.35*z*s(t*19),'hut':26*z*abs(s(t*13)),'hutr':z*s(t*9),'hl':(-50,30+34*z),'hr':(52,30+34*z),'hm':'offen' if u<.5 else 'faust','L':'schreck' if u<.2 else 'lecker' if u<.75 else 'grins'}
PUD=dict(grund=dict(hl=(-45,38),hr=(47,38)),laufen=wabbel(0),auftritt=pud_auf)
def pudding(c,an,u,d,i):
    p=pose(an,u,d,i,PUD); Id=i*.13; hip=15; fuesse(c,p,hip,13,9)
    auf(c,p,hip,84); b=3*p['k']+1.4*s(Id*22)
    p['hl'][0]<0 and hand(c,p,(-30,34),p['hl'],32)
    # gewellter Koerper, unten breit
    R=[(-45-b,2),(-47-b,12),(-42,30),(-37+b,48),(-32+b,62),(-14,68),(8,69),(28+b,63),(35+b,48),(41,30),(47-b,12),(45-b,2),(30,-4),(15,-1),(0,-5),(-15,-1),(-30,-4)]
    c.shape(cat(R,6),L1,None,L2,(-6,5))
    for x0,x1 in((-26,-21),(-9,-7),(9,8),(26,22)): c.line(q3((x0*1.15-b*.5,3),(x0*1.05,24),(x1*1.05+b*.7,44)),1.0,L2)
    # Karamell laeuft in Nasen herunter
    n=1.6*s(Id*9); c.shape(cat([(-34+b,56),(-31+b,43-n),(-26,41),(-22,50),(-15,52),(-12,43+n),(-7,43),(-3,53),(10,54),(14,46-n),(20,45),(23,53),(29,48+n),(34+b,48),(35+b,58),(26+b,68),(6,73),(-16,72),(-29+b,66)],6),K1,None,K0,(-2,4)); c.line(q3((-25+b,62),(-14,68),(2,69)),1.7,M1)
    if d>=1: c.shape(cat([(42,26),(33,24),(31,14),(38,9),(46,10)],5),M0,c.ink*.7,M1,(1,-1)); c.shape(cat([(-40,20),(-35,17),(-36,11),(-44,10)],4),M0,c.ink*.6)
    if d>=2: c.shape(cat([(-20,71),(-16,58),(-8,56),(-3,62),(-4,75)],5),M0,c.ink*.8,M1,(1,-2)); tropfen(c,38,42-((i*1.3)%12),3.4)
    gesicht(c,p,d,4,34,21,9.6,12,Id,L1,17)
    # Kirsche mit Stiel
    c.push(4,74+p['hut'],p['hutr']); c.ell(0,7,10,9.4,K1,0,None,K0,(-2,3)); c.ell(-3.4,10.4,2.2,2.8,WHITE,0,0); c.line(q3((1,15),(4,24),(13,28)),1.5); c.pop()
    hand(c,p,(32,34),p['hr'],33); zu(c); beiwerk(c,p,i,116,36)

# ================================================================ Die Zwiebel
def zw_auf(u,d,i,w,P): # kullert herein, faltet sich auf, schnaeuzt sich
    if u<.35: return {'lean':(1-u/.35)*7,'y':10*(1-u/.35)+4*abs(s(u*30)),'x':-26*(1-u/.35),'fl':(-6,24,1),'fr':(8,22,1),'hl':(-24,34),'hr':(24,34),'L':'schmerz'}
    return folge([(.35,'gleich',{'sy':.74,'sx':1.2,'L':'schreck'}),(.5,'feder',{'L':'müde'}),(.62,'weich',{'L':'schmerz','hr':(12,42),'hl':(-6,38),'bend':.3}),(.8,'zack',{'L':'schmerz','hr':(12,42),'hl':(-6,38),'bend':.55,'sy':.86,'sx':1.1,'hut':8}),(1,'weich',{'L':'boese'})],u,P)
def zw_an(u,d,i,w,P): # heult im Bogen los
    return folge([(0,'gleich',{'bend':.5,'sy':.84,'sx':1.14,'L':'brüll','hl':(-46,60),'hr':(48,62),'hm':'offen','ex':('heult',u)}),(.7,'weich',{'bend':.2,'L':'brüll','hl':(-46,60),'hr':(48,62),'hm':'offen','ex':('heult',u)}),(1,'weich',{'L':'müde'})],u,P)
ZWI=dict(grund=dict(hl=(-40,26),hr=(42,28)),auftritt=zw_auf,angriff=zw_an)
def zwiebel(c,an,u,d,i):
    p=pose(an,u,d,i,ZWI); Id=i*.13; hip=17; w=2*pi*u; fuesse(c,p,hip,10,8.6)
    auf(c,p,hip,90); hand(c,p,(-30,30),p['hl'],33)
    F=[(M1,M2,K2),(M0,M1,M2),(WHITE,L2,M0)][d]; g=[1,.93,.86][d]
    c.push(0,0,0,g,g)
    # Schopf
    for q,l in((-.55,20),(.5,22),(0,30)): z=q+p['hutr']*.8+.07*s(w+q*4); c.shape(cat([(-4+q*4,62),(-5+q*8+l*s(z)*.5,62+l*.6),(l*s(z)*1.4,64+l+p['hut']*.4),(4+q*8+l*s(z)*.5,62+l*.55),(5+q*4,62)],6),K2 if q else M2,None,K1,(-1.2,.6))
    c.shape(cat([(-16,-2),(-38,8),(-44,28),(-34,48),(-14,60),(-6,70),(8,70),(16,60),(36,48),(46,28),(39,8),(18,-2),(0,-5)],7),F[0],None,F[1],(-6,6))
    for x in(-32,-19,19,33): c.line(q3((x*.3,66),(x*1.42,34),(x*.5,-2)),1.0,F[2])
    if d<2: # Schale loest sich
        c.shape(cat([(-42,34),(-54,40+2*s(w)),(-56,30),(-44,20)],5),F[0],c.ink*.8,F[1],(1,2))
        if d==1: c.shape(cat([(-14,60),(-27,71+2*s(w)),(-34,60),(-24,53)],5),F[0],c.ink*.8,F[1],(1,2)); c.shape(cat([(44,20),(56,14),(52,6),(39,8)],5),F[0],c.ink*.8,F[1])
    else: # nur noch die Unterhose
        c.shape(cat([(-41,14),(-20,9),(0,8),(22,9),(42,14),(36,4),(18,-3),(0,-6),(-18,-3),(-34,4)],6),K1,None,K0,(-2,2)); [c.ell(x,y,2.6,2.6,WHITE,0,0) for x,y in((-24,4),(-6,1),(12,2),(28,6))]
    # Gesicht auf hellem Feld, damit man den Blick sieht
    c.shape(cat([(-20,10 if d<2 else 14),(-27,30),(-18,47),(4,51),(28,46),(35,29),(27,10 if d<2 else 14),(4,5 if d<2 else 12)],7),L1 if d<2 else WHITE,c.ink*.6 if d<2 else 0)
    gesicht(c,p,d,5,33,17,9.6,12,Id,L1 if d<2 else WHITE,15)
    e=p['ex']; heult=e and e[0]=='heult'
    for q in(-1,1): # sie weint immer
        x=5+q*21
        if heult:
            for k in range(6): t=((k/6)+e[1]*2.4)%1; tropfen(c,x+q*52*t,34+26*s(pi*min(1,t*1.1))-30*t*t,4.4*(1-.35*t),pi/2-q*(1.6*t))
        else: t=(u*(2 if an in('laufen','warten','ko') else 3)+(.5 if q>0 else 0))%1; tropfen(c,x+q*3*t,29-22*t,3.6*min(1,t*4))
    c.pop()
    def tuch(): c.shape(cat([(0,3),(5,-4),(3,-14),(8,-20+2*s(w)),(-2,-17),(-9,-21),(-6,-10),(-7,-3)],5),WHITE,c.ink*.8,L2)
    p['q']*=.3; hand(c,p,(33,30),p['hr'],33,ding=tuch); zu(c); beiwerk(c,p,i,112,34)

# ================================================================ Die harte Nuss
def nuss_auf(u,d,i,w,P): # knallt auf den Boden, der Boden gibt nach, nicht sie. Dann Muskeln zeigen
    return folge([(0,'gleich',{'y':-10,'sy':.96,'sx':1.04,'L':'boese','hl':(-46,20),'hr':(48,20)}),(.2,'gleich',{'y':-10,'L':'boese'}),(.32,'raus',{'y':6,'L':'boese'}),(.45,'weich',{'hl':(-52,64),'hr':(54,64),'L':'grins','sy':1.05}),(.58,'zack',{'hl':(-38,74),'hr':(40,74),'L':'grins','sy':.95,'sx':1.06}),(.72,'weich',{'hl':(-52,64),'hr':(54,64),'L':'grins'}),(.84,'zack',{'hl':(-38,74),'hr':(40,74),'L':'lach','sy':.95,'sx':1.06}),(1,'weich',{'L':'grins'})],u,P)
NUS=dict(grund=dict(hl=(-50,22),hr=(52,24)),auftritt=nuss_auf,schritt=14,hub=9)
def nuss(c,an,u,d,i):
    p=pose(an,u,d,i,NUS); Id=i*.13; hip=16; p['bend']*=.35; p['sy']=1+(p['sy']-1)*.55; p['sx']=1+(p['sx']-1)*.55; fuesse(c,p,hip,13,10.5,5.4)
    auf(c,p,hip,84); hand(c,p,(-36,40),p['hl'],40,7.4,11)
    if d==2: # oben offen, der Kern schaut heraus
        for x,y,a,b in((-14,58,13,13),(14,60,14,13),(0,66,12,12),(-26,50,9,10),(27,51,9,10)): c.ell(x,y+p['hut']*.3,a,b,L1,0,None,L2,(-2,3))
        [c.line(q3((x-5,60),(x,66),(x+5,59)),1,M1) for x in(-14,0,14)]
    O=[(-18,-3),(-40,8),(-48,30),(-40,54),(-18,68),(2,71),(22,68),(43,54),(50,30),(42,8),(20,-3),(0,-6)] if d<2 else [(-18,-3),(-40,8),(-48,30),(-45,46),(-36,42),(-29,53),(-19,45),(-9,56),(2,46),(12,55),(21,45),(30,54),(38,42),(48,46),(50,30),(42,8),(20,-3),(0,-6)]
    c.shape(cat(O,6) if d<2 else O,M1,None,M2,(-6,6))
    # Naht und Runzeln
    if d<2: c.line(q3((-47,50),(2,64),(48,50)),1.7,K1); c.line(q3((-44,54),(2,68),(45,54)),1.1,M0)
    for a_,m_,b_ in(((-38,40),(-44,26),(-34,12)),((-30,50),(-34,46),(-37,47)),((39,40),(46,26),(36,12)),((-26,6),(-14,-1),(-6,3)),((12,2),(22,0),(30,8)),((-41,30),(-36,28),(-37,20)),((43,29),(39,26),(41,18))): c.line(q3(a_,m_,b_),1.3,M2 if d<2 else K2)
    c.shape(cat([(-26,16),(-27,38),(-10,46),(14,46),(32,38),(31,16),(4,8)],7),L1,c.ink*.7,L2,(-2,3))
    gesicht(c,p,d,3,31,15,9.4,12.4,Id,L1,16)
    for q in(-1,1): c.shape(cat([(3+q*1,21),(3+q*12,24),(3+q*24,20),(3+q*30,29+s(Id*8)),(3+q*20,14),(3+q*8,15)],6),K1,0) # Schnurrbart
    if d>=1: riss(c,[(20,69) if d<2 else (12,55),(14,58),(22,50),(16,42) if d<2 else (24,44)],1.5); riss(c,[(-46,24),(-36,28),(-32,22),(-24,26)],1.2)
    if d>=2: riss(c,[(48,14),(38,18),(34,10),(24,12)],1.3); pflaster(c,-33,36,6,.4)
    # Melone, winzig
    y=70 if d<2 else 78; c.push(2,y+p['hut'],p['hutr']-.08); c.shape(cat([(-13,1),(-12,12),(0,18),(12,12),(13,1),(0,-2)],6),K1,None,K0,(-2,2)); c.shape(cat([(-20,3),(-12,0),(0,-1.5),(12,0),(20,3),(13,-4),(0,-6),(-13,-4)],6),K1,None,K0,(0,1)); c.line(q3((-12,4),(0,1.6),(12,4)),1.4,L1); c.pop()
    hand(c,p,(38,40),p['hr'],41,7.4,11); zu(c); beiwerk(c,p,i,114,40)

# ================================================================ Der Totengraeber, ein Maulwurf
def tot_auf(u,d,i,w,P): # Schaufel zuerst, dann er. Klopft sich den Dreck ab, zieht den Hut
    q=folge([(0,'gleich',{'y':-96,'hr':(20,104),'q':1.5,'L':'boese'}),(.2,'raus',{'y':-70,'hr':(20,108),'q':1.5}),(.3,'halt',{'y':-70,'hr':(20,108),'q':1.5}),(.46,'raus',{'y':10,'hr':(46,60),'q':1.3,'sy':1.12,'sx':.92,'L':'grins','hut':14}),(.56,'rein',{'sy':.86,'sx':1.12,'L':'grins','q':1.3}),(.74,'weich',{'hl':(-14,118),'bend':.5,'hut':10,'hutr':.5,'L':'grins','q':1.5}),(.86,'weich',{'hl':(-14,118),'bend':.5,'hut':10,'hutr':.5,'L':'grins','q':1.5}),(1,'weich',{'L':'grins'})],u,P); q['ex']=('erde',u) if u<.62 else None; return q
TOT=dict(grund=dict(hl=(-30,30),hr=(38,36),q=1.35),auftritt=tot_auf,schritt=15)
def graeber(c,an,u,d,i):
    p=pose(an,u,d,i,TOT); Id=i*.13; hip=19; w=2*pi*u; unten=p['y']<-20
    if unten: c.d.rectangle((0,0,0,0)); p['fl']=(-9,p['y'],0); p['fr']=(10,p['y'],0)
    fuesse(c,p,hip,9,9,4.4,K1,K0); auf(c,p,hip,100); hand(c,p,(-22,46),p['hl'],35,4.6,9.4)
    # Gehrock mit Schoessen
    sw=4*s(w-.8) if an=='laufen' else 1.5*s(w); c.shape(cat([(-26,8),(-38+sw,-10),(-26+sw,-13),(-14,-1),(12,-1),(26+sw*.6,-12),(36+sw*.6,-7),(29,10),(27,40),(16,56),(-14,56),(-24,42)],6),K1,None,K0,(-5,6))
    c.shape(cat([(-6,54),(-12,28),(-4,2),(14,2),(22,28),(18,54)],6),L1,None,L2,(-2,3)); [c.ell(5+.4*k,12+k*11,2,2,K1,0,0) for k in range(3)]
    c.shape(cat([(5,50),(-7,56),(-7,44)],4),K1,c.ink*.5); c.shape(cat([(7,50),(19,56),(19,44)],4),K1,c.ink*.5)
    if d>=1: flicken(c,-22,20,6,5,.3,M1); c.shape(cat([(-34+sw,-9),(-31+sw,0),(-27+sw,-9)],3),L1,0)
    if d>=2: flicken(c,25,14,5,5,-.2,M1)
    # Maulwurfskopf: Schnauze nach vorn, dicke Brille
    c.push(2,58,p['k']); c.shape(cat([(-24,0),(-27,18),(-16,34),(6,37),(23,28),(29,16),(24,2),(6,-6),(-12,-6)],7),K2,None,K1,(-4,4))
    c.shape(cat([(0,-4),(-6,8),(4,17),(26,17),(43,12),(45,5),(30,-3),(14,-8)],7),L1,None,L2,(-2,3)); c.ell(45,11,6.6,5.8,K1,0,None,K0,(-1,2)); c.ell(43.4,13,1.8,1.6,WHITE,0,0)
    Lx=laune(p['L']); mund(c,20,1,13,Lx,Id,((3,),(1,3,5))[d-1] if d else (),dick=1); [c.line([(28,9),(38+q*3,18+q*7+s(Id*7+q))],.6) for q in(0,1)]
    for q in(-1,1): X=6+q*11.4+2; c.ell(X,20,11.6,11.6,M1,0,None,M2,(-1,2)); auge(c,X,20,8.6,q,Lx,Id,K2,None if Lx['auf']>0 else INK,1.0,False,1.3); (d>=1 and q>0) and riss(c,[(X-6,26),(X,20),(X-2,16),(X+6,13)],.8)
    # Zylinder mit Trauerflor
    c.push(-2,34+p['hut'],p['hutr']-.1); zz=0 if d<2 else -5; c.shape(cat([(-15,0),(-17,28+zz),(0,30+zz*2),(17,29),(15,0),(0,-3)],5),K1,None,K0,(-3,2)); c.shape(cat([(-15.4,3),(-15.8,11),(0,9),(15.8,11),(15.4,3),(0,0)],5),L1,c.ink*.5,L2); c.shape(cat([(-25,2),(-14,1),(0,-2),(14,1),(25,2),(15,-4),(0,-6),(-15,-4)],6),K1,None,K0,(0,1)); c.shape(cat([(-15,6),(-25,2+2*s(w)),(-30,-10+3*s(w)),(-24,-9),(-17,1)],5),K0,c.ink*.5); c.pop(); c.pop()
    def schaufel():
        c.shape([(-34,-2.2),(34,-2.2),(34,2.2),(-34,2.2)],M1,None,M2,(0,1)); c.shape([(-34,-8),(-29,-8),(-29,8),(-34,8)],K1); c.shape(cat([(32,-9),(33,-12),(50,-12),(62,-4),(64,0),(62,4),(50,12),(33,12),(32,9)],5),M0,None,M1,(-2,3)); c.line([(38,0),(56,0)],1,M1)
        if d>=2: c.shape([(58,-6),(52,-2),(58,3),(64,1)],K0,0)
    hand(c,p,(20,46),p['hr'],36,4.6,9.6,ding=schaufel); zu(c)
    if unten or(p['ex'] and p['ex'][0]=='erde'):
        # alles unter dem Boden verschwindet, davor ein Erdhaufen
        k=S*SS; y=int(c.oy*k); c.im.paste((0,0,0,0),(0,y,c.im.width,c.im.height)); c.d=ImageDraw.Draw(c.im)
        c.shape(cat([(-46,0),(-30,10+2*s(i*2)),(-10,14),(12,13+2*s(i*2+1)),(32,9),(48,0),(0,-4)],6),K2,None,K1,(-3,4)); [c.ell(x+3*s(i+x),14+abs(24*s(i*.9+x)),3,2.6,K2,0,c.ink*.7) for x in(-36,-20,24,40)]
    beiwerk(c,p,i,150,30,70)

# ================================================================ Das rasende Radieschen auf dem Hochrad
def rad_l(u,d,i,w,P): return {'rad':-2*w,'y':1.6*abs(s(2*w)),'bend':.2+.05*s(2*w),'lean':-.05+.03*s(w),'sy':1+.05*cos(2*w),'sx':1-.04*cos(2*w),'hut':-1.1+.12*s(3*w),'L':['grins','boese','müde'][d]}
def rad_w(u,d,i,w,P): return {'rad':.25*s(w),'lean':.05*s(w),'bend':.06*s(w-.5),'sy':1+.05*s(w),'sx':1-.04*s(w),'hut':-.15+.1*s(w),'L':['grins','boese','müde'][d]}
def rad_auf(u,d,i,w,P): # Vollbremsung, das Hinterrad steigt, Klingeln
    q=folge([(0,'gleich',{'x':-34,'lean':-.1,'rad':0,'hut':-1.2,'L':'brüll','bend':.3}),(.22,'raus',{'x':10,'lean':-.62,'rad':-9,'hut':.7,'L':'schreck','bend':.5}),(.36,'halt',{'x':10,'lean':-.62,'rad':-9,'hut':.7,'L':'schreck'}),(.5,'rein',{'x':0,'lean':.06,'rad':-9,'sy':.8,'sx':1.15,'hut':-.6,'L':'schmerz'}),(.62,'feder',{'rad':-9,'L':'grins'}),(1,'gleich',{'rad':-9,'L':'lach'})],u,P)
    if u>.66: q['ex']=('kling',i)
    if u<.36: q['ex']=('brems',i)
    return q
def rad_h(u,d,i,w,P): return {'lean':.16*ease(u*1.6)+.01*s(i*2.4),'bend':-.3*ease(u*1.6),'rad':-w,'hut':-.6,'hr':(-10,78),'L':'ziel'}
def rad_a(u,d,i,w,P): return folge([(0,'gleich',{'lean':-.14,'bend':.5,'hr':(56,56),'hm':'offen','L':'brüll','hut':-1.1,'rad':-3}),(.4,'weich',{'lean':-.08,'bend':.2,'hr':(50,34),'L':'grins','rad':-5}),(1,'weich',{'rad':-2*pi,'L':'grins'})],u,P)
def rad_sturz(u,d,i,w,P): return {'liegt':1,'L':'ko','ex':('sterne',u),'rad':-3*w,'hut':.3*s(w)}
RAD=dict(grund=dict(hr=(28,8),hl=(16,6),liegt=0,hut=0),laufen=rad_l,warten=rad_w,auftritt=rad_auf,ausholen=rad_h,angriff=rad_a,ko=rad_sturz,sturz=rad_sturz)
def rad_(c,x,y,r,a,n,dd):
    k=1 if not dd else 1+.04*sin(a*3)
    for col,w in((INK,4.4),(M0,2.4)): c.line(el(x,y,r*k,r/k,.3 if dd else 0,44),w,col)
    for j in range(n): z=a+j*pi/n; c.line([(x-r*cos(z),y-r*sin(z)),(x+r*cos(z),y+r*sin(z))],.7,K2)
    c.ell(x,y,4,4,K1)
def radi_kopf(c,p,d,i,u,Id):
    w=2*pi*u # Blaetter wehen
    for q,l in((-.34,34),(.34,32),(0,42)):
        z=q+p['hut']*-1; c.push(0,40,z+.06*s(3*w+q*5)); c.shape(cat([(-2.4,0),(-3,l*.36),(-10,l*.5),(-6,l*.62),(-11,l*.8),(0,l*1.05),(10,l*.8),(6,l*.62),(10,l*.5),(3,l*.36),(2.4,0)],5),M2 if q else M1,None,K2,(-1.4,1)); c.line([(0,2),(0,l*.85)],.8,K1); c.pop()
    c.shape(cat([(-18,2),(-30,14),(-29,32),(-14,43),(6,43),(24,34),(30,16),(20,2),(6,-4),(-6,-4)],7),K2,None,K1,(-5,5)); c.shape(cat([(-18,2),(-26,9),(-14,12),(0,9),(16,12),(27,9),(20,2),(6,-4),(0,-16),(-6,-4)],7),L1,c.ink*.5,L2)
    c.shape(cat([(-15,12),(-17,28),(-4,36),(14,36),(26,28),(25,12),(5,7)],7),L1,0)
    if d>=1: pflaster(c,-22,28,5.4,.5)
    if d>=2: c.shape(cat([(20,40),(16,30),(24,26),(32,30)],4),L1,c.ink*.6,L2); tropfen(c,-24,20-((i*1.2)%9),3)
    gesicht(c,p,d,5,23,14,8,9.6,Id,L1,13)
    # Fliegerkappe mit Brille auf der Stirn
    c.shape(cat([(-8,35),(-8,42),(2,43),(4,38),(6,43),(17,41),(17,34),(5,33)],5),M0,c.ink*.7,M1)
def radieschen(c,an,u,d,i):
    p=pose(an,u,d,i,RAD); Id=i*.13; w=2*pi*u
    if p.get('liegt'): # das Rad liegt um, er sitzt daneben und sieht Sterne
        rad_(c,-26,22,34,p['rad'],6,1); rad_(c,18,9,10,p['rad']*2,3,0); c.line([(-26,22),(10,40),(18,10)],2.6)
        for q in(0,1): b=(52+q*8,6+4*s(w+q*2)); c.glied((30,16),(42,24),b,4,3.6); c.shoe(b[0],b[1]-4,.7,8.4,M2,K1)
        c.push(26,18,.1*s(w)); radi_kopf(c,p,d,i,u,Id); c.pop(); hand(c,p,(14,28),(-4,12),24,3.8,7.6); beiwerk(c,{**p,'x':26},i,96,28); return
    R=36; c.push(p['x'],p['y'],p['lean']); c.bend=0
    h=(-44,11); rad_(c,h[0],h[1],10.5,p['rad']*3,3,0); c.line(q3((0,82),(-34,74),h),2.8); c.line(q3((0,82),(-34,74),h),1.2,M1)
    ped=lambda q:(9*cos(p['rad']+q),R+9*sin(p['rad']+q))
    sit=(-4,84)
    b=ped(pi); c.glied(sit,(14,(sit[1]+b[1])/2+8),(b[0],b[1]+3),3.8,3.6); c.shoe(b[0],b[1]-3,0,7.6,M2,K1)
    rad_(c,0,R,R,p['rad'],7,d>=2)
    c.line([(0,R),(4,86),(8,96)],2.8); c.line([(0,R),(4,86)],1.2,M1); c.line([(4,98),(20,97)],2.4)
    b=ped(0); c.glied(sit,(22,(sit[1]+b[1])/2+10),(b[0],b[1]+3),3.8,3.6); c.shoe(b[0],b[1]-3,0,7.6,M2,K1)
    c.y0=88; c.HH=70; c.bend=p['bend']; c.push(-4,88,0,p['sx'],p['sy']); hand(c,p,(-18,16),p['hl'],24,3.8,7.4,-1); radi_kopf(c,p,d,i,u,Id); hand(c,p,(24,16),p['hr'],26,3.8,7.8); c.pop(); c.bend=0
    e=p['ex']
    if e and e[0]=='kling': striche(c,22,100,9+2*s(e[1]*2),17+4*s(e[1]*2),7,-.6,2.2,1.6)
    if e and e[0]=='brems': [c.line([(10-k*12,3+k*3),(-8-k*16,5+k*4)],1) for k in range(3)]; dampf(c,-6,4,5,u*4,-1,.3,3)
    c.pop()
    if e and e[0]=='dampf': beiwerk(c,p,i,140,30)

# ================================================================ Herr Ober, ein Pinguin mit Silbertablett
def ober_auf(u,d,i,w,P): # schlittert auf dem Bauch herein, steht auf, lueftet die Haube
    if u<.3: return {'lean':-1.35,'y':-4,'x':-40*(1-u/.3)-10,'fl':(-40*(1-u/.3)-34,12,-1.2),'fr':(-40*(1-u/.3)-40,6,-1.2),'hr':(26,70),'hl':(-30,20),'q':1.3,'L':'grins','ex':('rutsch',i)}
    return folge([(.3,'gleich',{'sy':1.2,'sx':.86,'y':18,'L':'schreck'}),(.44,'rein',{'sy':.82,'sx':1.15,'L':'grins'}),(.56,'feder',{'L':'grins'}),(.74,'weich',{'bend':.75,'L':'grins','hr':(34,66),'q':.1,'hl':(-20,20)}),(.86,'weich',{'bend':.75,'L':'grins','hr':(34,66),'q':.1,'hl':(-20,20)}),(1,'weich',{'L':'grins'})],u,P)
def ober_block(u,d,i,w,P): q=[1,.6,.25][min(i,2)]; return {'lean':.1*q,'x':-6*q,'hr':(36-8*q,46),'q':-.1,'sy':1-.08*q,'sx':1+.07*q,'L':'lach','ex':('pling',i)}
OBE=dict(grund=dict(hl=(-30,20),hr=(38,46),q=0.),auftritt=ober_auf,schritt=11,hub=7,block=ober_block)
def ober(c,an,u,d,i):
    p=pose(an,u,d,i,OBE); Id=i*.13; hip=11; w=2*pi*u; fuesse(c,p,hip,10,9,4.6,M1,M2,M1)
    auf(c,p,hip,100); 
    # Fluegel hinten als Arm
    hand(c,p,(-24,52),p['hl'],34,5.2,9)
    c.shape(cat([(-20,6),(-31,-6),(-24,-9),(-8,-2),(12,-2),(27,6),(33,26),(29,48),(20,64),(0,70),(-20,64),(-30,46),(-33,24)],7),K1,None,K0,(-5,6))
    c.shape(cat([(-9,50),(-15,26),(-8,3),(10,-1),(25,8),(29,28),(23,52),(8,58)],7),L1,None,L2,(-2,3)); [c.ell(9+k*.6,12+k*11,2,2,K1,0,0) for k in range(3)]
    if d>=1: c.shape(cat([(-6,30),(2,33),(3,24),(-4,20)],4),M1,0); c.ell(17,18,3.4,2.6,M1,0,0)
    if d>=2: flicken(c,-23,28,6,5,.2,M1)
    # Kopf
    c.push(1,64,p['k']); c.shape(cat([(-23,-4),(-26,14),(-15,31),(4,35),(21,28),(27,12),(22,-5),(0,-11)],7),K1,None,K0,(-4,4)); c.shape(cat([(-9,-3),(-13,12),(-6,23),(4,18),(13,24),(23,14),(20,-3),(6,-8)],7),L1,0)
    Lx=laune(p['L']); mund(c,8,-2,12,Lx,Id,(),dick=1); [auge(c,5+q*8.4,13,7.4 if q<0 else 8.2,q,Lx,Id,L1,None,1.15,d==2 and q<0,1.2) for q in(-1,1)]
    c.shape(cat([(4,8),(16,10),(33,5),(17,1),(5,2)],5),M1,None,M2,(0,2)) # Schnabel
    c.shape(cat([(-14,30),(-6,39+p['hut']*.3),(-2,34),(5,41+p['hut']*.3),(8,33)],5),K1,c.ink*.6); d>=2 and pflaster(c,-16,20,5.6,.4)
    c.pop()
    c.push(5,54); [c.shape(cat([(0,0),(q*13,7),(q*13,-6)],4),L1,c.ink*.7,L2) for q in(-1,1)]; c.ell(0,0,3.6,3.6,L1,0,c.ink*.7); c.pop()
    def tablett(): # gross wie ein Schild, hochkant vor sich
        z=[0,.05,.12][d]; c.push(9,0,z); c.shape(cat([(-4,-46),(-9,0),(-4,46),(5,46),(9,0),(5,-46)],7),M0,None,M1,(-2,3)); c.shape(cat([(-1,-39),(-5,0),(-1,39),(4,39),(7,0),(4,-39)],7),L1,c.ink*.5,M0,(-2,2)); c.line(q3((1,30),(-1,16),(1,4)),1.5,WHITE); c.line([(2,-20),(2,-28)],1.3,WHITE)
        if d>=1: [c.ell(3,y,2.4,4,M1,0,c.ink*.5) for y in(-12,22)]
        if d>=2: [c.ell(2,y,2.6,4.6,M1,0,c.ink*.5) for y in(8,-30)]; c.shape([(9,40),(1,34),(-4,46),(4,50)],K0,0)
        c.pop()
    c.shape(cat([(-34,14),(-30,24),(-20,25),(-20,8),(-26,2),(-32,3)],4),WHITE,c.ink*.7,L2) if p['L']!='ko' else None # Serviette ueberm Arm
    hand(c,p,(24,50),p['hr'],34,5.2,9.2,ding=tablett); zu(c); e=p['ex']
    if e and e[0]=='pling': c.shape(star(p['x']+54,58,17-3*e[1],6,8,.3*e[1]),WHITE); striche(c,p['x']+54,58,20+5*e[1],32+7*e[1],8,-1.2,1.2,1.5)
    if e and e[0]=='rutsch': [c.line([(p['x']-70-k*7,8+k*9),(p['x']-98-k*5,8+k*9)],1.1) for k in range(3)]; dampf(c,p['x']-60,5,5,u*5,-1,.3,3)
    beiwerk(c,p,i,130,28)

ST=dict(ausholen=10,angriff=11,laufen=12,warten=10,auftritt=26,spott=14,wut=16)
KO_=sl('ko',12,14,1)
BO.BOSSE.clear(); BO.BOSSE.update({
 'zwischen-pudding':dict(f=pudding,w=300,h=210,ox=150,oy=170,ink=2,an=an_(**ST)+[KO_]),
 'zwischen-zwiebel':dict(f=zwiebel,w=290,h=250,ox=145,oy=200,ink=2,an=an_(**ST)+[KO_]),
 'zwischen-nuss':dict(f=nuss,w=270,h=210,ox=130,oy=170,ink=2,an=an_(**ST)+[KO_]),
 'zwischen-graeber':dict(f=graeber,w=340,h=270,ox=165,oy=215,ink=2,an=an_(**ST)+[KO_]),
 'zwischen-radieschen':dict(f=radieschen,w=280,h=250,ox=140,oy=215,ink=2,an=an_(**ST)+[KO_,sl('sturz',12,14)]),
 'zwischen-ober':dict(f=ober,w=350,h=250,ox=190,oy=200,ink=2,an=an_(**ST)+[dict(p='block',n=3,fps=16,loop=False,st=3),KO_]),
})
# Breite, Hoehe der Figur in Bildpunkten, Vergroesserung im Spiel
BO.KERN.clear(); BO.KERN.update({'zwischen-pudding':(170,180,1.15),'zwischen-zwiebel':(160,175,1.1),'zwischen-nuss':(180,170,1.2),'zwischen-graeber':(170,235,1.1),'zwischen-radieschen':(180,225,1.1),'zwischen-ober':(150,190,1.15)})
if __name__=='__main__':
    if sys.argv[1]=='alle': # eine Uebersicht: jede Figur in ihren wichtigsten Haltungen
        R=[]
        for n,b in BO.BOSSE.items():
            A={a['p']:a for a in b['an']}; R.append([BO.bild(b,A[a],int(t*(A[a]['n']-1)),d) for a,t,d in(('laufen',.2,0),('warten',.3,0),('auftritt',.1,0),('auftritt',.6,0),('ausholen',.9,0),('angriff',0,0),('angriff',.2,1),('getroffen',0,1),('laufen',.6,1),('warten',.5,2),('wut',.6,2),('ko',.2,0))])
        W=max(q.width for r in R for q in r); Hh=max(q.height for r in R for q in r); o=Image.new('RGBA',(W*12,Hh*len(R)),(196,186,158,255))
        for y,r in enumerate(R): [o.alpha_composite(q,(x*W,y*Hh+Hh-q.height)) for x,q in enumerate(r)]
        o.convert('RGB').save(sys.argv[2])
    else: BO.haupt()

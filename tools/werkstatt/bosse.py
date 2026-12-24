# Alle Bosse: Posen, Mimik, drei Schadensstufen.
# PYTHONPATH=<Ordner mit toon.py>:tools/werkstatt python3 tools/werkstatt/bosse.py packen stil [boss-deckel ...]   zeichnet und packt
# ... bosse.py bogen boss-deckel probe.png [laufen,wut] [Stufe 0-2]   legt die Bilder nebeneinander
from bosszeug import *
import bosszeug as Z

# Bewegungen, die jeder Boss hat: Name -> Bilder, Bilder je Sekunde, Schleife
def lauf2(u,L,h): return foot(u,L,h),foot(u+.5,L,h)

# ================================================================ Der Umruehrer
KB=dict(y=0,x=0,bend=0,lean=0,sx=1,sy=1,kopf=0,kx=0,ky=0,hr=0,hy=0,hs=1,bauch=0,fl=(-9,0,0),fr=(10,0,0),
        hand=(-41,22),hm='faust',lh=(46,52),lq=.95,w=None,L='boese',L2=None,Lt=0,extra=None,vorn=1,tz=0)
def koch_pose(an,u,d,i):
    w=2*pi*u; s=sin; P=KB
    if an=='laufen': # watschelt, Bauch und Muetze schwingen nach
        a,b=lauf2(u,19,13); return {**P,'fl':a,'fr':b,'y':5*abs(s(w))-1,'x':3*s(w),'lean':-.07+.07*s(w),'bend':.1*s(w-.7),'sy':1+.06*cos(2*w),'sx':1-.05*cos(2*w),'bauch':3.5*s(w-.9),'kopf':-.09*s(w-.6),'hr':.17*s(w-1.4),
            'hand':(-43-7*s(w),22+3*cos(w)),'lh':(45+5*s(w),50+5*cos(2*w)),'lq':.95+.13*s(w-.5),'L':['boese','boese','müde'][d]}
    if an=='warten':
        b=s(w); 
        if d==2: return {**P,'sy':1+.05*b,'sx':1-.04*b,'bend':.32,'kopf':-.16+.05*b,'hr':-.12,'lh':(43,30+1.5*b),'lq':1.5,'hand':(-36,10),'L':'müde','bauch':1.5*s(w-.8)}
        return {**P,'sy':1+.045*b,'sx':1-.035*b,'bauch':2*s(w-.8),'kopf':.06*s(w),'hr':.07*s(w-.8),'lh':(44+5*cos(w*2),50+4*s(w*2)),'lq':.95+.22*s(w*2+1),'hand':(-30,30+1.5*b),'L':'grins' if d==0 else 'boese'}
    if an=='ausholen': # lehnt sich zurueck, Loeffel hinter dem Kopf, zittert vor Kraft
        z=1.3*s(i*2.4); H={'bend':-.75,'lean':.12,'x':-12,'y':-4,'sy':.9,'sx':1.09,'lh':(-22,96),'lq':2.75,'hand':(-6,102),'kopf':.2,'hr':.24,'bauch':5,'L':'ziel','fr':(20,9,.55),'fl':(-13,0,0)}
        q=folge([(0,'weich',{}),(.22,'weich',{'bend':.2,'sy':.92,'sx':1.07,'lh':(50,34),'lq':.4,'L':'ziel'}),(.62,'raus',H),(1,'gleich',H)],u,P); 
        if u>.55: q['x']+=z; q['lq']+=.03*z; q['kopf']-=.02*z
        return q
    if an=='angriff': # Bild 0 Wischbild, 1 bis 3 Einschlag, dann Nachschwingen
        S={'bend':1.15,'lean':-.16,'x':16,'y':-7,'sy':.9,'sx':1.1,'lh':(66,20),'lq':-.5,'hand':(44,30),'kopf':-.24,'hr':-.5,'hy':24,'bauch':-5,'L':'brüll','fl':(-24,3,-.5),'fr':(18,0,0)}
        T_={**S,'sy':.78,'sx':1.2,'hy':34,'hr':.25,'lq':-.62}
        q=folge([(0,'gleich',S),(.11,'zack',T_),(.33,'raus',{**S,'hy':20,'hr':.35}),(.6,'weich',{'bend':.45,'lh':(56,34),'lq':.1,'hy':-3,'hs':.8,'L':'grins','sy':1.07,'sx':.95}),(.8,'weich',{'bend':-.12,'hs':1.08,'L':'grins','lq':1.1}),(1,'weich',{'L':'grins'})],u,P)
        if i==0: q['w']=(2.5,-.5)
        if i in(1,2,3): q['extra']=('platsch',i); q['x']+=(-1)**i*1.6
        return q
    if an=='getroffen':
        q=[1,.75,.35][i]; return {**P,'bend':-.7*q,'lean':.14*q,'sy':1-.16*q,'sx':1+.13*q,'kopf':.3*q,'hr':.45*q,'hy':10*q,'lh':(52,70),'lq':1.5+.4*q,'hand':(-50,46),'hm':'offen','L':'schmerz','x':-6*q}
    if an=='auftritt': # richtet sich auf, wirbelt den Loeffel, Loeffel auf den Boden, Grinsen
        H={'L':'grins','lh':(50,30),'lq':1.62,'hand':(-33,24),'bend':-.35,'sy':1.08,'sx':.96,'kopf':.1}
        q=folge([(0,'gleich',{'sy':.55,'sx':1.35,'bend':.3,'hy':-6,'hs':.6,'L':'boese','lh':(52,30),'lq':.2}),(.12,'raus',{'sy':1.16,'sx':.9,'hy':16,'L':'boese','lh':(64,66),'lq':1.2}),(.24,'weich',{'lh':(64,66),'lq':1.2,'L':'boese'}),(.5,'gleich',{'lh':(64,70),'lq':1.2-2*pi,'L':'grins','kopf':.05}),(.62,'rein',{**H,'lq':1.62-2*pi,'lh':(52,24),'sy':.93,'sx':1.05}),(.7,'raus',{**H,'lq':1.62-2*pi}),(1,'gleich',{**H,'lq':1.62-2*pi})],u,P)
        if .24<u<.5: q['extra']=('wirbel',i)
        if u>.7: q['kopf']+=.05*s(i*1.3); q['hr']=.1*s(i*1.3)
        return q
    if an=='spott': # kostet vom Loeffel, dann Bauchlacher
        if u<.42: return folge([(0,'gleich',{}),(.4,'weich',{'lh':(38,72),'lq':2.0,'kopf':-.1,'L':'lecker','bend':.15}),(1,'gleich',{'lh':(36,72),'lq':2.06,'kopf':-.14,'L':'lecker','bend':.18})],u/.42,P)
        b=abs(s((u-.42)/.58*pi*3)); return {**P,'bend':-.55-.15*b,'sy':.95+.1*b,'sx':1.05-.08*b,'y':2*b,'kopf':.22+.08*b,'hr':.12+.12*b,'hy':5*b,'hand':(-8,20+3*b),'lh':(50,58+7*b),'lq':1.05,'L':'lach','bauch':3*b}
    if an=='wut': # Kopf laeuft an, Muetze geht hoch, stampft auf
        b=s(i*2.6); q=folge([(0,'gleich',{'L':'schmerz','bend':-.5,'sy':.86,'sx':1.12}),(.25,'weich',{'L':'schreck','bend':0,'sy':1.12,'sx':.93,'hand':(-46,40)}),(.45,'rein',{'L':'boese','sy':.7,'sx':1.24,'bend':.5,'hand':(-44,8),'lh':(50,18),'lq':.5,'hy':-5,'hs':.75}),(.55,'zack',{'L':'brüll','sy':1.16,'sx':.93,'bend':-.3,'hand':(-58,66),'lh':(60,70),'lq':1.25,'hy':22}),(.9,'gleich',{'L':'brüll','sy':1.12,'sx':.95,'bend':-.3,'hand':(-58,66),'lh':(60,70),'lq':1.25,'hy':16}),(1,'weich',{'L':'boese'})],u,P)
        if .5<u<.92: q['x']=1.6*b; q['kopf']=.05*b; q['lq']+=.1*b; q['extra']=('dampf',(u-.5)/.42); q['hy']+=3*b
        return q
    if an=='sturm': # rennt los, den Loeffel wie eine Lanze voraus, Dampf aus den Ohren
        a,b=lauf2(u,27,17); return {**P,'fl':a,'fr':b,'y':6*abs(s(w))-4,'x':6,'lean':-.2+.03*s(2*w),'bend':.5+.07*s(2*w),'sy':.95+.05*cos(2*w),'sx':1.06-.05*cos(2*w),'bauch':3*s(2*w-.9),'kopf':-.1,'hr':.5+.12*s(2*w),'hy':5*abs(s(w-.5)),
            'hand':(-54,50+6*s(2*w)),'lh':(56,44+3*s(2*w)),'lq':.02+.05*s(2*w),'L':'brüll','extra':('dampf',.35+.5*(i%4)/4)}
    if an=='ko': # taumelt, Loeffel im Boden, Sterne; Schleife
        return {**P,'x':9*s(w),'lean':.13*s(w),'bend':.45*s(w-.6),'kopf':.28*s(w-1.1),'hr':.35*s(w-1.6)-.2,'hy':3,'fl':(-17+4*s(w),3*max(0,s(w)),.2),'fr':(18+4*s(w),3*max(0,-s(w)),-.2),'hand':(-44,8+4*s(w)),'hm':'offen','lh':(47,18+3*cos(w)),'lq':-1.0+.12*s(w),'L':'ko','sy':.94+.03*cos(2*w),'sx':1.05,'bauch':5*s(w-.9),'extra':('sterne',u)}
def koch(c,an,u,d,i):
    p=koch_pose(an,u,d,i); hip=26; Lx=laune(p['L']); c.y0=hip+p['y']; c.HH=100; Id=i*.13
    # Fuesse zuerst, sie bleiben am Boden
    for n,q in((0,-1),(1,1)):
        f=p['fl' if n==0 else 'fr']; a=(p['x']*.6+q*9,hip+p['y']+3); b=(f[0]+q*2,f[1]+8); c.glied(a,((a[0]+b[0])/2+7+4*q,(a[1]+b[1])/2+2),b,5,4.4); c.shoe(b[0],f[1],f[2],10.5,M2,K1)
    c.bend=p['bend']; c.push(p['x'],hip+p['y'],p['lean'],p['sx'],p['sy']); bx=p['bauch']
    h=p['hand']; hinten=h[0]<5
    def linke(): c.arm((-25,45),h,37,-1 if h[1]<70 else 1,4.8); c.glove(h[0],h[1],9.6,atan2(h[1]-45,h[0]+25)-.2,p['hm'])
    if hinten: linke()
    # Koerper: Jacke, Schuerze, Knoepfe
    c.shape(cat([(-27,2),(-39+bx*.4,20-abs(bx)*.3),(-35,46),(-16,59),(14,59),(35,47),(42+bx,22),(31+bx*.5,1),(0,-8)]),K1,None,K0,(-6,6))
    c.shape(cat([(-31,45),(-35,25),(-31.5,26),(-28,44)],5),M2,0)
    c.shape(cat([(-13,44),(6,48),(27,43),(38+bx,21),(29+bx*.6,1),(4,-6),(-13,1),(-19+bx*.5,21)]),L1,None,L2,(-3,3.4))
    c.line(q3((-13,44),(-8,56),(-2,60)),1.6,L1); c.line(q3((27,43),(24,54),(18,58)),1.6,L1)
    [c.ell(x_+bx*.4,y_,2.4,2.4,K1,0,c.ink*.8) for x_,y_ in((4,33),(4,20))]
    c.shape(cat([(12+bx,16),(16+bx,22),(24+bx,20),(29+bx,12),(23+bx,5),(15+bx,7)]),K1,0); c.ell(29+bx,24,2.4,3,K1,0,0); c.ell(-6+bx*.5,8,2.6,3.2,K1,0,0)
    if d>=1: flicken(c,-24,14,6,5,.3,M1); c.shape(cat([(20+bx,-1),(24+bx,8),(29+bx,3),(32+bx,9),(33+bx,-1)],4),K1,c.ink*.6)
    if d>=2: c.shape(cat([(-9+bx*.5,40),(-3,30),(-8,25),(-1,17),(3,28),(0,33),(3,43)],3),K1,c.ink*.5); pflaster(c,14+bx,31,5.4,.3)
    # Kopf, gross genug fuer die Mimik
    hy=66+p['ky']; c.push(p['kx'],hy-6,p['kopf'],1.24,1.24); c.shape(cat([(-20,2),(-17,15),(0,19),(18,15),(23,2),(17,-10),(-13,-10)]),L1,None,L2,(-3,3))
    mo=Lx['m'][1]; mund(c,7,-1.6,13,Lx,Id,((3,),(1,3,4))[d-1] if d else (),dick=1.1,beben=p['L'] in('brüll','schmerz'))
    m=1.4*sin(i*.9); up=2 if mo>.8 else 0; hang=[0,0,-6][d]
    for s in(-1,1): e=hang if s<0 or d==2 else 0; c.shape(cat([(8,2.4+up),(8+s*8,4+up),(8+s*17,4+m+e+up),(8+s*23,10+m+e*1.7+up),(8+s*22,3+m+e*1.5+up),(8+s*14,-.6+e*.8+up),(8+s*5,-.4+up)]),INK,0)
    for s in(-1,1): auge(c,6.4+s*7.4,11.2,6.4 if s<0 else 7.2,s,Lx,Id,L1,INK,1.2,d==2 and s>0)
    c.ell(9,4.6+up*.5,5.2,4.2,M1,0,None,M2,(-.8,1)); c.ell(10.6,6+up*.5,1.4,1,WHITE,0,0)
    if d>=1: beule(c,-16,13,5.2,.75,u)
    if d>=2: tropfen(c,24,13-((i*1.1)%8),2.6)
    # Muetze sitzt lose
    c.push(0,15.5+p['hy'],p['hr'],1/max(.6,p['hs'])**.5,p['hs']); ein=[0,5,10][d]
    c.shape(cat([(-15,5),(-23,15),(-18,28-ein),(-6,28-ein*.4),(4,33-ein*1.2),(14,27),(25,22-ein*.3),(22,11),(16,4)]),WHITE,None,L2,(-3.4,3)); c.line(q3((-6,8),(-7,14),(-9,18)),.7,L2); c.line(q3((7,8),(8,14),(11,18)),.7,L2)
    if d==1: flicken(c,9,17,4.6,4,-.2,L2)
    if d==2: c.shape(cat([(-2,30-ein),(1,17),(6,22),(9,14),(12,29-ein*.4)],3),K1,c.ink*.6); c.shape(cat([(-15,14),(-9,18),(-4,14),(-9,10)],4),K1,c.ink*.5)
    c.shape(cat([(-16,0),(-16,7),(0,9.6),(17,7),(17,0),(0,1.6)],5),WHITE,None,L2); c.pop(); c.pop()
    if not hinten: linke()
    # Loeffel und rechter Arm, der Loeffel bleibt starr
    A=c.welt(28,43); h=c.welt(*p['lh']); q=p['lq']; kn=[0,.12,.3][d]; e=p['extra']; hx,hy=h
    c.los()
    if p['w']: a0,a1=p['w']; wisch(c,A[0]-4,A[1],46,sqrt((hx-A[0])**2+(hy-A[1])**2)+58,a0,a1,WHITE,M0,6)
    if e and e[0]=='wirbel':
        for r in range(3): W=q-r*2.1; wisch(c,hx,hy,20,54-5*r,W+1.7,W,WHITE,M0,3)
    c.push(hx,hy,q); c.shape([(-22,-2.7),(20,-3),(38,-3+kn*22),(38,3+kn*22),(20,3),(-22,2.7)],M1,None,M2,(0,1.8)); c.push(38,kn*22,kn*1.8); c.ell(13,0,18.5,12.6,M1,0,None,M2,(-1,2)); c.ell(14.4,0,12,7.4,K1,0,c.ink*.8); c.line(el(14.4,0,8.6,4.6,0,9,.5,2.2),.9,M1)
    if d==2: c.shape([(26,-9),(34,-3),(27,-1),(33,5),(22,3)],K0,0)
    c.pop(); c.pop()
    c.arm(A,h,37,-1 if hx>A[0]-20 else 1,4.8); c.glove(hx,hy,10.4,q,'faust'); c.fest()
    c.pop(); c.bend=0
    if e and e[0]=='platsch': X=hx+50*cos(q); striche(c,X,2,16+7*e[1],44+8*e[1],7,.2,pi-.2,1.7)
    if e and e[0]=='dampf': [dampf(c,p['x']+6+s*26,112,8,e[1]*2,s*1.0,.35,4) for s in(-1,1)]
    if e and e[0]=='sterne': schwindel(c,p['x']+16*sin(2*pi*u),158,40,9,e[1],5,8)
def an_(ausholen=12,angriff=12,laufen=16,warten=12,getroffen=3,**mehr):
    L=[('laufen',laufen,24,1,3),('warten',warten,12,1,3),('ausholen',ausholen,24,0,3),('angriff',angriff,24,0,3),('getroffen',getroffen,18,0,3)]+[(k,n,24,0,1) for k,n in mehr.items()]
    return [dict(p=p,n=n,fps=f,loop=bool(l),st=s) for p,n,f,l,s in L if n]
def sl(p,n=12,fps=16,st=3): return dict(p=p,n=n,fps=fps,loop=True,st=st)
KO=sl('ko',16,16,1); STD=dict(auftritt=24,spott=22,wut=22)
s=sin

# ================================================================ Der Deckel
DB=dict(y=0,x=0,lean=0,bend=0,sx=1,sy=1,fl=(-10,0,0),fr=(12,0,0),hl=(-68,18),hr=(68,18),hm='offen',L='boese',kn=0,ky=0,extra=None,hip=30)
def deckel_pose(an,u,d,i):
    w=2*pi*u; P=DB
    if an=='laufen': # trippelt, der Rand klappert nach
        a,b=lauf2(u*2,15,13); return {**P,'fl':a,'fr':b,'y':5*abs(s(2*w)),'lean':.10*s(w),'sy':1+.07*cos(4*w),'sx':1-.05*cos(4*w),'kn':.35*s(w-.9),'ky':2*abs(s(2*w-.6)),'hl':(-68-3*s(w),24+13*s(2*w)),'hr':(68+3*s(w),24-13*s(2*w)),'L':['boese','boese','müde'][d]}
    if an=='warten': b=s(w); return {**P,'sy':1+.06*b,'sx':1-.045*b,'ky':1.5*s(w-.7),'kn':.12*s(w),'hl':(-52,2+2*b),'hr':(52,2+2*b),'hm':'faust','L':['grins','boese','müde'][d]}
    if an=='flug': return {**P,'fl':(-24,22+4*s(w),.7),'fr':(26,26-4*s(w),.6),'y':30,'sy':1.2,'sx':.88,'ky':6,'hl':(-62,72+6*s(w)),'hr':(62,72-6*s(w)),'L':'lach'}
    if an=='getroffen': q=[1,.7,.3][i]; return {**P,'sy':1-.28*q,'sx':1+.16*q,'lean':.22*q,'kn':.9*q,'ky':12*q,'hl':(-72,50),'hr':(72,50),'L':'schmerz'}
    if an=='auftritt':
        q=folge([(0,'gleich',{'sy':.5,'sx':1.3,'L':'boese','ky':-3}),(.2,'raus',{'sy':1.2,'sx':.9,'ky':16,'y':12,'hl':(-60,66),'hr':(60,66),'L':'brüll'}),(.5,'gleich',{'sy':1.12,'sx':.94,'ky':8,'hl':(-66,64),'hr':(66,64),'L':'brüll'}),(.66,'rein',{'hl':(-15,20),'hr':(15,20),'hm':'faust','L':'boese'}),(.78,'zack',{'hl':(-44,6),'hr':(44,6),'hm':'faust','L':'grins','sy':1.05}),(1,'gleich',{'L':'grins','hl':(-46,6),'hr':(46,6),'hm':'faust'})],u,P)
        if .2<u<.55: q['lean']=.06*s(i*2.6); q['x']=1.5*s(i*3.1)
        return q
    if an=='spott': b=abs(s(u*pi*4)); return {**P,'bend':0,'lean':.12*s(u*pi*4),'sy':.94+.14*b,'sx':1.05-.1*b,'ky':9*b,'kn':.4*s(u*pi*8),'hl':(-50,4+16*b),'hr':(66,34+18*b),'L':'lach'}
    if an=='wut':
        q=folge([(0,'gleich',{'L':'schmerz','sy':.72,'sx':1.18}),(.25,'weich',{'L':'schreck','sy':1.1,'ky':10}),(.42,'rein',{'L':'boese','sy':.6,'sx':1.26,'hl':(-60,-2),'hr':(60,-2)}),(.52,'zack',{'L':'brüll','sy':1.22,'sx':.88,'ky':26,'hl':(-64,70),'hr':(64,70),'hm':'faust'}),(.9,'gleich',{'L':'brüll','sy':1.14,'sx':.92,'ky':20,'hl':(-64,70),'hr':(64,70),'hm':'faust'}),(1,'weich',{'L':'boese'})],u,P)
        if .48<u<.92: q['x']=2*s(i*2.6); q['kn']=.5*s(i*2.1); q['extra']=('dampf',(u-.48)/.42)
        return q
    return {**P,'x':8*s(w),'lean':.2*s(w),'sy':.95,'kn':.7*s(w-1),'ky':3,'fl':(-18+4*s(w),3*max(0,s(w)),.2),'fr':(20+4*s(w),3*max(0,-s(w)),-.2),'hl':(-66,6+5*s(w)),'hr':(66,6-5*s(w)),'L':'ko','extra':('sterne',u)} # ko
def sitz_pose(an,u,d,i):
    w=2*pi*u; P={**DB,'hip':0,'fl':None,'fr':None,'hl':(-50,-15),'hr':(50,-15),'hm':'offen','L':['grins','boese','müde'][d]}
    if an in('warten','laufen'): z=s(i*2.9); return {**P,'y':1.5+1.5*abs(z),'lean':.035*z,'ky':2*abs(z),'kn':.12*z,'sy':1+.03*s(w)} # der Kessel drueckt von unten
    if an=='ausholen': # stemmt sich hoch, holt Schwung
        z=s(i*2.4); return folge([(0,'weich',{}),(.3,'weich',{'sy':.82,'sx':1.08,'L':'ziel'}),(.7,'raus',{'y':34,'sy':1.2,'sx':.88,'ky':-4,'lean':.05*z,'L':'ziel'}),(1,'gleich',{'y':37,'sy':1.22,'sx':.87,'ky':-4,'lean':.07*z,'L':'ziel'})],u,P)
    if an=='angriff':
        S={'y':-3,'sy':.62,'sx':1.2,'ky':-5,'L':'brüll'}; q=folge([(0,'gleich',{**S,'sy':1.35,'sx':.82,'y':14,'ky':14}),(.09,'zack',S),(.3,'raus',{'y':-1,'sy':.74,'sx':1.13,'ky':15,'L':'brüll'}),(.5,'weich',{'sy':1.12,'sx':.94,'y':4,'ky':-3,'L':'lach'}),(.7,'weich',{'sy':.96,'ky':3,'L':'lach'}),(1,'weich',{'L':'grins'})],u,P)
        if i==0: q['extra']=('fall',0)
        if i in(1,2,3): q['extra']=('klong',i); q['x']=2.5*(-1)**i
        return q
    if an=='getroffen': q=[1,.7,.3][i]; return {**P,'y':10*q,'lean':.24*q,'sy':1-.12*q,'ky':10*q,'kn':.8*q,'L':'schmerz'}
    if an=='spott': b=abs(s(u*pi*4)); return {**P,'lean':.09*s(u*pi*4),'y':5*b,'sy':.95+.12*b,'ky':8*b,'hr':(44+6*b,44+14*b),'L':'lach'}
    q=deckel_pose('wut',u,d,i); return {**q,'hip':0,'fl':None,'fr':None,'hl':(-50,-15),'hr':(50,-15)}
def deckel_zeichne(c,p,u,d,i):
    hip=p['hip']; Lx=laune(p['L']); Id=i*.13; Y=hip+p['y']
    if p['fl']:
        for n,q in((0,-1),(1,1)): f=p['fl' if n==0 else 'fr']; a=(p['x']*.6+q*17,Y+2); b=(f[0]+q*4,f[1]+8); c.glied(a,((a[0]+b[0])/2+8,(a[1]+b[1])/2+3),b,4.6,4.2); c.shoe(b[0],f[1],f[2],10.5,M2,K1)
    c.push(p['x'],Y,p['lean'],p['sx'],p['sy'])
    vorn=p['fl'] is None
    def arme():
        for q,h in((-1,p['hl']),(1,p['hr'])): c.arm((q*46,12),h,26,q,4.2); c.glove(h[0],h[1],10.4,(atan2(h[1]-12,h[0]-q*46) if abs(h[0]-q*46)+abs(h[1]-12)>16 else 0) if not (vorn and h[1]<0) else -1.5,p['hm'])
    if not vorn: arme()
    db=[0,7,12][d]
    c.shape(cat([(-57,2),(-54,17),(-42,35-db*.5),(-19,47),(18,47),(34,41-db*.3),(43,33),(55,16),(57,2)],7),M1,None,M2,(-6,6)); c.shape(cat([(-46,17),(-36,31-db*.4),(-23,39),(-21,34),(-33,25),(-41,13)],6),L1,0); c.ell(-16,41,3.4,1.8,L1,-.2,0)
    if d>=1: c.shape(cat([(-46,30),(-35,33),(-29,24),(-37,20),(-46,22)],5),M2,c.ink*.5,K1,(1.5,-1.5)); riss(c,[(33,41),(38,34),(35,28),(42,22)],.9)
    # Gesicht, fast so breit wie der Deckel
    c.shape(cat([(-24,8),(-23,30),(-2,41),(30,38),(45,20),(41,6),(8,2)],6),L1,None,L2,(-3,3))
    mund(c,11,15.5,18,{**Lx,'m':(Lx['m'][0],min(.62,Lx['m'][1]*.75),Lx['m'][2]*.5,Lx['m'][3] if Lx['m'][3]!='zunge' else 'zitter')},Id,((4,),(1,4,5))[d-1] if d else (),dick=1.2,beben=p['L'] in('brüll','schmerz'))
    for q in(-1,1): auge(c,10+q*11.4,28,8 if q<0 else 9.2,q,Lx,Id,L1,INK,1.12,d==2 and q<0,1.5)
    if d>=2: pflaster(c,-14,14,5.4,.5); riss(c,[(-8,46),(-12,38),(-7,33),(-11,28)],1.2); tropfen(c,42,30-((i*1.1)%9),2.8)
    c.shape(cat([(-63,-5),(-64,3.5),(-54,8),(0,4),(54,8),(64,3.5),(63,-5),(0,-9)] if d<2 else [(-63,-7),(-64,2),(-54,8),(-30,2),(0,4),(24,7),(54,5),(64,5),(63,-3),(26,-3),(0,-9),(-30,-10)],7),K1,None,K0,(0,2.4)); c.line(q3((-56,4),(-20,1),(20,1.4)),.8,M2); [c.ell(x_,0,2,2,L2,0,c.ink*.6) for x_ in((-48,-24,24,48) if d==0 else (-24,48))]
    # Knauf: ab Stufe 1 locker, am Ende auf einer Sprungfeder
    ky=p['ky']+[0,2,9][d]; c.push(0,46,p['kn']*(.5+.5*d))
    if ky>3: pts=[(5*(-1)**k*(1 if 0<k<7 else 0),(ky+6)*k/7) for k in range(8)]; c.line(pts,2.2); c.line(pts,1,M0)
    else: c.shape(cat([(-8,-3),(-9,7),(9,7),(8,-3)],5),K1)
    c.ell(0,13+ky,15.5,9,K1,0,None,K0,(-2,2.6)); c.ell(-5.5,16.4+ky,4.2,1.9,M1,0,0); c.pop()
    if vorn: arme()
    c.pop(); e=p['extra']
    if e and e[0]=='klong': striche(c,0,6,70+7*e[1],100+7*e[1],9,.12,pi-.12,1.8)
    if e and e[0]=='fall': [c.line([(x,62+abs(x)*-.2),(x,96-abs(x)*.2)],1.4,M0 if k%2 else WHITE) for k,x in enumerate((-44,-26,26,44))]
    if e and e[0]=='dampf': [dampf(c,q*46,Y+48,8,e[1]*2,q*1.1,.5,4) for q in(-1,1)]
    if e and e[0]=='sterne': schwindel(c,p['x']+12*s(2*pi*u),114,42,9,e[1],5,8)
def deckel(c,an,u,d,i): deckel_zeichne(c,deckel_pose(an,u,d,i),u,d,i)
def sitz(c,an,u,d,i): deckel_zeichne(c,sitz_pose(an,u,d,i),u,d,i)
def ruecken(c,an,u,d,i): # liegt auf dem Knauf und strampelt
    w=2*pi*u; q=[1,.6,.3][i] if an=='getroffen' else 0; Lx=laune('schmerz' if q else 'ko'); c.push(0,20+5*q,.15*s(w)+.2*q,1+.1*q,1-.16*q)
    for z in(-1,1): f=(z*17+13*s(w*2+z*1.4),62+9*cos(w*2+z*2)); a=(z*13,28); c.glied(a,((a[0]+f[0])/2+z*8,46),f,4.6,4.2); c.shoe(f[0],f[1],.6*z+.5*s(w*2+z),10.5,M2,K1)
    for z in(-1,1): h=(z*(72+3*s(w)),30+9*s(w*2+z)); c.arm((z*48,29),h,28,-z,4.2); c.glove(h[0],h[1],10,-.6 if z>0 else 3.6,'offen')
    c.ell(0,-8,15.5,9.4,K1,0,None,K0,(-2,2)); c.shape(cat([(-9,0),(-8,8),(8,8),(9,0)],5),K1)
    c.shape(cat([(-57,36),(-54,22),(-41,6),(-19,-3),(19,-3),(41,6),(54,22),(57,36)],7),M1,None,M2,(-5,4)); c.shape(cat([(-46,24),(-38,11),(-30,7),(-33,14),(-40,25)],5),L1,0)
    c.shape(cat([(-26,29),(-24,10),(0,1),(30,5),(38,18),(33,29),(4,31)],6),L1,None,L2,(-2,2))
    for z in(-1,1): auge(c,7+z*11,18.6,7.6,z,Lx,u*2,L1,INK,1.1,d==2 and z<0,1.5)
    mund(c,8,8.6,9,{**Lx,'m':(1,.34,-.35,'zunge' if not q else 'voll')},u); 
    if d>=1: riss(c,[(-40,8),(-32,15),(-36,21),(-28,27)],1.1)
    if d>=2: pflaster(c,34,12,5,.4); riss(c,[(44,10),(39,17),(46,22)],1)
    c.shape(cat([(-63,32),(-64,40),(0,36.5),(64,40),(63,32),(0,29)],7),K1,None,K0,(0,2.4)); c.pop(); schwindel(c,0,104,42,9,u,5,8)

# ================================================================ Der Feinschmecker
FB=dict(y=0,x=0,bend=0,lean=0,sx=1,sy=1,fl=(-10,0,0),fr=(12,0,0),auf=.25,zu=0,L='boese',hl=(-60,28),ql=2.0,hr=(66,50),qr=1.2,hutr=.1,huty=0,backe=0,w=None,extra=None)
def fein_pose(an,u,d,i):
    w=2*pi*u; P={**FB,'L':['boese','boese','müde'][d]}
    if an=='laufen': a,b=lauf2(u,17,12); return {**P,'fl':a,'fr':b,'y':6*abs(s(w)),'lean':-.05+.09*s(w),'sy':1+.07*cos(2*w),'sx':1-.055*cos(2*w),'auf':.28+.2*s(2*w),'hutr':.1+.16*s(w-1.1),'huty':2*abs(s(w-.5)),'hl':(-60-6*s(w),26+5*cos(w)),'ql':2+.2*s(w),'hr':(66+5*s(w),50+5*cos(w)),'qr':1.2+.16*s(w-.5)}
    if an=='warten': b=s(w); return {**P,'sy':1+.05*b,'sx':1-.035*b,'auf':.2+.08*b,'hutr':.1+.05*s(w-.6),'hl':(-46+10*max(0,s(2*w)),40),'ql':1.0+.3*s(2*w),'hr':(52-10*max(0,s(2*w)),40),'qr':2.1-.3*s(2*w),'L':['lecker','grins','müde'][d]} # wetzt das Besteck
    if an=='ausholen': z=s(i*2.4); return folge([(0,'weich',{}),(.3,'weich',{'sy':.86,'sx':1.1,'auf':.05}),(.7,'raus',{'bend':-.65,'lean':.1,'sy':1.12,'sx':1.02,'auf':1.25,'L':'ziel','hl':(-66,74),'hr':(52,92),'qr':1.6,'ql':1.7,'hutr':.4,'huty':6}),(1,'gleich',{'bend':-.72,'x':1.4*z,'lean':.12,'sy':1.14,'sx':1.03,'auf':1.4+.07*z,'L':'ziel','hl':(-66,76),'hr':(52,94),'qr':1.6,'ql':1.7,'hutr':.42,'huty':7})],u,P)
    if an=='angriff': # schnappt zu, kaut mit dicken Backen, schluckt
        S={'bend':1.0,'x':22,'lean':-.14,'y':-3,'fl':(-26,3,-.5),'hl':(-52,58),'hr':(70,64),'hutr':-.45,'huty':22}
        q=folge([(0,'gleich',{**S,'auf':1.75,'sx':1.2,'sy':1.02,'L':'brüll'}),(.09,'zack',{**S,'auf':0,'zu':1,'sy':.72,'sx':1.26,'L':'schmerz','huty':28}),(.27,'raus',{**S,'x':12,'bend':.6,'auf':0,'zu':1,'sy':.85,'sx':1.14,'L':'grins','backe':1}),(.4,'weich',{'auf':0,'zu':1,'backe':1,'L':'lach','huty':-2}),(.8,'gleich',{'auf':0,'zu':1,'backe':1,'L':'lach'}),(.9,'weich',{'auf':0,'zu':1,'backe':0,'sy':1.12,'sx':.94,'L':'lecker'}),(1,'weich',{'L':'lecker'})],u,P)
        if u>.38 and u<.86: q['backe']=1+.3*s(i*2.1); q['sy']=1+.05*s(i*2.1+1)
        if i==0: q['w']=1
        if i in(1,2): q['extra']=('haps',i)
        return q
    if an=='schluerft': z=s(i*2.4); return {**P,'fl':(-24,0,0),'fr':(24,0,0),'x':8+1.5*z,'bend':.34+.03*z,'lean':-.05,'sy':1.04+.04*s(w),'sx':1.12-.03*s(w),'auf':1.45+.14*s(2*w),'L':'ziel','hl':(-68,52+4*s(w)),'ql':2.4,'hr':(74,70+4*s(w+1)),'qr':1.0,'hutr':-.3+.1*s(2*w),'huty':8+3*s(2*w)}
    if an=='getroffen': q=[1,.7,.3][i]; return {**P,'bend':-.5*q,'lean':.15*q,'sy':1-.22*q,'sx':1+.18*q,'auf':.5*q,'L':'schmerz','hutr':.5*q,'huty':10*q,'hl':(-70,48),'hr':(74,62),'qr':1.6}
    if an=='auftritt':
        q=folge([(0,'gleich',{'sy':.55,'sx':1.3,'auf':0,'zu':1,'huty':-4}),(.16,'raus',{'sy':1.14,'huty':18,'auf':.6}),(.32,'weich',{'hr':(42,56),'qr':2.2,'hl':(-34,56),'ql':.95,'L':'ziel'}),(.42,'zack',{'hr':(26,60),'qr':2.2,'hl':(-18,60),'ql':.95,'L':'grins'}),(.52,'weich',{'hr':(42,56),'qr':2.2,'hl':(-34,56),'ql':.95,'L':'grins'}),(.6,'zack',{'hr':(26,60),'qr':2.2,'hl':(-18,60),'ql':.95,'L':'grins'}),(.78,'raus',{'hl':(-66,78),'hr':(66,84),'ql':1.8,'qr':1.35,'auf':1.2,'L':'brüll','sy':1.1}),(1,'gleich',{'hl':(-66,78),'hr':(66,84),'ql':1.8,'qr':1.35,'auf':1.1+.12*s(i*2.2),'L':'brüll','sy':1.08})],u,P); return q
    if an=='spott': b=abs(s(u*pi*3)); return {**P,'bend':-.3-.2*b,'sy':.95+.1*b,'auf':.5+.6*b,'L':'lach','huty':6*b,'hutr':.2+.15*b,'hl':(-20,14+4*b),'ql':2.6,'hr':(66,58+8*b)}
    if an=='wut':
        q=folge([(0,'gleich',{'L':'schmerz','sy':.8,'sx':1.15,'auf':.1}),(.24,'weich',{'L':'schreck','sy':1.08,'huty':10,'auf':.4}),(.42,'rein',{'L':'boese','sy':.66,'sx':1.24,'auf':0,'zu':1,'hl':(-60,4),'hr':(66,8),'huty':-4}),(.52,'zack',{'L':'brüll','auf':1.5,'sy':1.14,'bend':-.4,'hl':(-70,80),'hr':(66,88),'qr':1.4,'huty':26}),(.9,'gleich',{'L':'brüll','auf':1.4,'sy':1.1,'bend':-.35,'hl':(-70,80),'hr':(66,88),'qr':1.4,'huty':18}),(1,'weich',{})],u,P)
        if .48<u<.92: q['x']=2*s(i*2.6); q['hutr']=.2*s(i*1.9); q['extra']=('dampf',(u-.48)/.42)
        return q
    if an=='satt': b=s(w); return {**P,'fl':(-24,2,.9),'fr':(34,2,.9),'y':-14,'sy':.8+.09*b,'sx':1.2-.05*b,'auf':.12+.1*max(0,b),'L':'schlaf','hl':(-66,-2),'ql':3.0,'hr':(66,2),'qr':-.1,'hutr':-.38,'huty':-3+2*b,'extra':('blase',u)}
    return {**P,'x':9*s(w),'lean':.15*s(w),'bend':.4*s(w-.7),'sy':.94+.03*cos(2*w),'sx':1.06,'auf':.35+.1*s(2*w),'L':'ko','fl':(-19+4*s(w),3*max(0,s(w)),.2),'fr':(20+4*s(w),3*max(0,-s(w)),-.2),'hl':(-58,10+4*s(w)),'ql':3.4,'hr':(60,14-4*s(w)),'qr':-.7,'hutr':.3*s(w-1.4),'huty':2,'extra':('sterne',u)}
def fein(c,an,u,d,i):
    p=fein_pose(an,u,d,i); hip=20; Lx=laune(p['L']); Id=i*.13; Y=hip+p['y']; c.y0=Y; c.HH=95; c.dk=True; o=p['auf']; e=p['extra']; sa=an=='satt'
    for n,q in((0,-1),(1,1)): f=p['fl' if n==0 else 'fr']; a=(p['x']*.6+q*12,Y+3); b=(f[0]+q*2,f[1]+8); c.glied(a,((a[0]+b[0])/2+6,(a[1]+b[1])/2+2),b,5,4.6); c.shoe(b[0],f[1],f[2],11,M2,K1)
    c.bend=p['bend']; c.push(p['x'],Y,p['lean'],p['sx'],p['sy'])
    A=c.welt(-40,44); h=c.welt(*p['hl']); c.los() # Messer
    c.push(h[0],h[1],p['ql']); c.shape(cat([(-4,-3.4),(22,-6),(46,-3.6),(50,3),(24,4.4),(-4,3.4)],4),L1,None,L2,(0,1.6)) if d<2 else c.shape([(-4,-3.4),(22,-6),(33,-4.6),(28,-.5),(35,4),(24,4.4),(-4,3.4)],L1,None,L2,(0,1.6)); c.shape([(-16,-3),(-16,3),(2,3.6),(2,-3.6)],K2); c.pop(); c.arm(A,h,34,-1,4.8); c.glove(h[0],h[1],9.8,p['ql']); c.fest()
    ba=p['backe']
    c.shape(cat([(-37,0),(-51-4*ba,26),(-46-5*ba,56),(-26,79),(6,86),(35,78),(52+5*ba,56),(55+5*ba,26),(41,0),(0,-9)]),K1,None,K0,(-7,7)); c.shape(cat([(-43,50),(-47,32),(-42,30),(-39,48)],5),M2,0); c.ell(-35,60,3,4,M2,-.5,0)
    if d>=1: flicken(c,-33,16,6.4,5.4,.25,M1); pflaster(c,-26,66,5,.4)
    # Latz unter dem Maul, das Maul ueberdeckt ihn
    c.shape(cat([(-16,28),(8,24),(45,28),(50,10),(32,-4),(6,-7),(-14,4)],6),WHITE,None,L2,(-2.6,3)); [c.shape([(x_,y_),(x_+7,y_),(x_+7,y_-7),(x_,y_-7)],M1,0) for x_,y_ in((-6,20),(8,20),(22,20),(1,13),(15,13),(29,13),(8,6),(22,6))]
    if d>=1: c.shape(cat([(33,2),(40,14),(45,8),(47,16),(50,4),(40,-3)],4),K1,c.ink*.5); [c.ell(x_,y_,r_,r_*1.1,K1,0,0) for x_,y_,r_ in((-3,10,2.6),(2,5,1.6))]
    fl=(3,) if d==1 else (1,3,4) if d==2 else ()
    if p['zu']: # Maul zu, kaut
        m=q3((-26-4*ba,44),(10,30-3*ba),(48+4*ba,46)); c.line(m,2,M0); [c.line([(x_,y_-4),(x_+1,y_+4)],1.3,M0) for x_,y_ in m[::5]]
        for q in(-1,1): ba>.2 and c.ell(11+q*(38+4*ba),42,10*ba,12*ba,K2,0,c.ink,K1,(-2,2))
    else:
        mh=10+34*o; wd=1+.1*max(0,o-1); X=lambda x:11+(x-11)*wd
        c.shape(cat([(X(-27),50),(8,46),(X(50),52),(X(48),47-mh*.7),(28,43-mh),(-4,43-mh),(X(-25),47-mh*.7)],7),INK,None,None); c.line(cat([(X(-27),50),(8,46),(X(50),52),(X(48),47-mh*.7),(28,43-mh),(-4,43-mh),(X(-25),47-mh*.7)],7),.9,M1)
        zu=5*s(i*1.3)*(o>.6); c.shape(cat([(-9,41-mh*.76),(10,43-mh*(.6 if o<.7 else .5)),(33,41-mh*.76),(27,45-mh),(0,45-mh)],5),RED,0,RD,(-1,2)); o>.6 and c.line([(12,42-mh*.6),(12+zu*.3,45-mh*.9)],.8,RD)
        for k in range(6):
            if k in fl: continue
            x_=X(-21+k*11.6); z=12 if k in(1,4) else 9; c.shape([(x_,50-.4*(k in(2,3))),(x_+10.4,50.4-.4*(k in(2,3))),(x_+9,50-z),(x_+1.4,50-z)],WHITE,c.ink*.6,L2,(-1,0))
        if o>.35: [c.shape([(-10+k*11,43-mh*.88),(-1+k*11,43-mh*.88),(-2+k*11,51-mh*.88),(-9+k*11,51-mh*.88)],WHITE,c.ink*.6) for k in range(4) if not(d==2 and k==2)]
    # Augen, Monokel, Schnurrbart
    for q in(-1,1): c.push(11+q*12.6,66,0); auge(c,0,0,8.2 if q<0 else 9,q,Lx,Id,K1,L1,1.15,d==2 and q<0,1.4) if Lx['auf']>0 else (c.ell(0,0,9.4,10,L1,0,c.ink*.7),auge(c,0,0,7.6,q,Lx,Id,L1,L1,1.1,False,1.4)); c.pop()
    if p['L'] not in('schmerz',): c.line(el(23.6,66,12,12.6),2.3); c.line(el(23.6,66,12,12.6),1.1,L1); c.line(q3((35,63),(46,50),(41,36)),.7,L1); (d>=1 and riss(c,[(16,74),(22,69),(20,64),(28,58)],.8,INK))
    for q in(-1,1): z=2*s(i*.8); hg=-9 if d==2 or (d==1 and q>0) else 0; c.shape(cat([(12,55),(12+q*14,58),(12+q*25,65+z+hg),(12+q*23,55+z+hg),(12+q*10,51)]),L2,c.ink*.8,M1,(-1,1.4))
    c.ell(13,57,4.6,3.8,M1,0,c.ink*.8,M2)
    if d>=2: tropfen(c,44,74-((i*1.1)%9),3)
    if d>=1: beule(c,24,80,5.6,-.4,u)
    # Zylinder
    hk=[36,33,20][d]; c.push(-5,83+p['huty'],p['hutr']); c.shape(cat([(-31,-3),(-31,3),(0,6),(31,3),(31,-3),(0,-5)],6),K1,None,K0,(0,1.6))
    c.shape([(-19,3),(-23,hk),(23,hk),(19,3)] if d<2 else [(-19,3),(-25,10),(-17,16),(-24,hk+3),(20,hk-2),(25,12),(19,3)],K1,None,K0,(-5,3)); c.shape([(-15,6),(-17,hk-3),(-13,hk-3),(-12,6)],M2,0); c.shape([(-19.4,5),(-20.2,13),(20.2,13),(19.4,5)],L1,c.ink*.7)
    if d>=1: c.shape(cat([(2,hk+1),(9,hk+5),(23,hk+7),(24,hk+3),(12,hk)],4),K1,c.ink*.8); c.push(20,hk+4,.5); c.line([(0,0),(10,9)],1); c.pop()
    c.pop()
    A=c.welt(44,44); h=c.welt(*p['hr']); c.los(); q=p['qr'] # Gabel
    if p['w']: [c.shape(cat([(p['x']-40-k*14,Y+20+k*26),(p['x']-70-k*18,Y+24+k*26),(p['x']-40-k*14,Y+29+k*26)],4),WHITE,c.ink*.7) for k in range(3)]
    c.push(h[0],h[1],q); c.shape([(-18,-2.6),(34,-2.6),(34,2.6),(-18,2.6)],M1,None,M2,(0,1.6)); c.shape(cat([(32,-3),(41,-12),(47,-12),(47,12),(41,12),(32,3)],4),M1,None,M2,(0,1.6)); [c.shape([(45,z-1.9),(66 if d<2 or z else 54,z-1.2+(d==2)*z*.5),(66 if d<2 or z else 54,z+1.2+(d==2)*z*.5),(45,z+1.9)],M1,c.ink*.8) for z in(-9.4,0,9.4)]; c.pop(); c.arm(A,h,36,-1,4.8); c.glove(h[0],h[1],10,q); c.fest(); c.pop(); c.bend=0
    if e and e[0]=='haps': striche(c,p['x']+44,58,38+8*e[1],64+9*e[1],8,-.9,1.5,1.8)
    if e and e[0]=='dampf': [dampf(c,p['x']+6+q*48,96,8,e[1]*2,q*1.1,.4,4) for q in(-1,1)]
    if e and e[0]=='sterne': schwindel(c,p['x']+16*s(2*pi*u),152,46,10,e[1],5,8)
    if e and e[0]=='blase': r=3+10*max(0,s(2*pi*u)); c.ell(38+r,66+r*.6,r,r,WHITE,0,c.ink*.8,M0,(-1,1.4)); c.ell(35+r,69+r*.8,r*.2,r*.28,M0,0,0)

# ================================================================ Der Duellant
UB=dict(y=0,x=0,bend=0,lean=0,sx=1,sy=1,fl=(-9,0,0),fr=(12,0,0),hl=(-40,40),hr=(41,27),hm='offen',colt=None,cq=0,uhr=0,kopf=0,ky=0,hutr=.05,huty=0,mantel=0,L='boese',blitz=0,extra=None,zeiger=None)
def duell_pose(an,u,d,i):
    w=2*pi*u; P={**UB,'L':['boese','boese','müde'][d]}
    if an=='laufen': # breitbeinig, Huefte schwingt, Mantel weht nach
        a,b=lauf2(u,17,12); return {**P,'fl':a,'fr':b,'y':4*abs(s(w)),'lean':-.05+.05*s(w),'bend':.16*s(w-.8),'sy':1+.05*cos(2*w),'kopf':-.08*s(w-.5),'hutr':.05+.08*s(w-1.1),'mantel':7*s(w-1),'hl':(-40-4*s(w),40+3*cos(w)),'uhr':.4*s(w-.8),'hr':(42+4*s(w),28)}
    if an=='warten': b=s(w); return {**P,'sy':1+.035*b,'sx':1-.03*b,'bend':-.1+.05*s(w-.5),'uhr':.35*s(w),'hr':(41,27+4*s(2*w)),'mantel':2*s(w),'L':['ziel','boese','müde'][d]}
    if an=='duell': # starrt, Finger zucken ueber dem Colt, der Zeiger rast
        z=s(i*2.7); return {**P,'fl':(-22,0,0),'fr':(24,0,0),'y':-9,'bend':.42,'lean':-.05,'sy':.95,'sx':1.04,'kopf':-.14,'hutr':-.1,'hr':(46+1.6*z,20+2*s(i*1.9)),'hl':(-46,52),'uhr':.1*z,'L':'ziel','zeiger':w*2,'mantel':8+3*s(w),'extra':('schweiss',u) if d else None}
    if an=='ausholen': z=s(i*2.4); return folge([(0,'weich',{}),(.35,'raus',{'bend':-.35,'y':-6,'hr':(38,14),'L':'ziel','fl':(-18,0,0),'fr':(20,0,0),'hutr':-.08}),(1,'weich',{'bend':-.5,'y':-8,'lean':.06,'hr':(36+1.5*z,12),'L':'ziel','fl':(-20,0,0),'fr':(22,0,0),'hutr':-.12,'mantel':-6})],u,P)
    if an=='angriff': # Knall, Rueckstoss, Hut fliegt, pustet den Lauf aus
        S={'colt':1,'hr':(52,58),'cq':0,'bend':-.75,'lean':.12,'x':-8,'huty':13,'hutr':.3,'fl':(-22,0,0),'fr':(20,5,.5),'mantel':-13,'L':'brüll'}
        q=folge([(0,'gleich',{**S,'bend':.5,'lean':-.1,'x':10,'huty':2,'hr':(62,60),'blitz':1,'mantel':8}),(.1,'zack',{**S,'cq':.75,'hr':(44,70),'blitz':.7}),(.3,'raus',{**S,'cq':.5,'huty':16}),(.5,'weich',{'colt':1,'hr':(36,82),'cq':1.45,'huty':-2,'L':'ziel'}),(.8,'gleich',{'colt':1,'hr':(35,84),'cq':1.5,'L':'ziel','kopf':-.06}),(1,'weich',{'colt':1,'hr':(42,34),'cq':-1.2,'L':'grins'})],u,P)
        if .45<u<.85: q['extra']=('rauch',(u-.45)/.4)
        return q
    if an=='getroffen': q=[1,.7,.3][i]; return {**P,'bend':-.75*q,'lean':.13*q,'sy':1-.13*q,'sx':1+.1*q,'huty':12*q,'hutr':.4*q,'hl':(-46,64),'uhr':1.4*q,'hr':(46,60),'L':'schmerz','mantel':-10*q}
    if an=='auftritt': # Hut tief im Gesicht, hebt langsam den Kopf, laesst die Uhr aufschnappen
        return folge([(0,'gleich',{'sy':.6,'sx':1.25,'L':'ziel','huty':-10}),(.12,'raus',{'sy':1.1,'huty':-9,'kopf':-.2,'mantel':12}),(.42,'gleich',{'huty':-11,'kopf':-.22,'hutr':-.02,'L':'ziel','mantel':3}),(.6,'raus',{'huty':3,'kopf':.12,'hutr':.12,'L':'boese','bend':-.2}),(1,'gleich',{'huty':0,'kopf':.06,'L':'grins','bend':-.22,'hl':(-46,66),'uhr':.1*s(i)})],u,P)
    if an=='spott': b=abs(s(u*pi*3)); return {**P,'bend':-.35-.12*b,'sy':.97+.06*b,'huty':5*b,'hutr':.1+.08*b,'kopf':.12+.05*b,'hr':(30,66),'colt':1,'cq':1.6+u*4*pi,'L':'lach','hl':(-22,38+3*b)}
    if an=='wut':
        q=folge([(0,'gleich',{'L':'schmerz','sy':.84,'sx':1.12,'bend':-.4}),(.24,'weich',{'L':'schreck','sy':1.12,'huty':14}),(.42,'rein',{'L':'boese','sy':.72,'sx':1.2,'bend':.4,'huty':-6}),(.52,'zack',{'L':'brüll','sy':1.14,'bend':-.3,'hl':(-54,82),'hr':(54,80),'hm':'faust','huty':24,'mantel':10}),(.9,'gleich',{'L':'brüll','sy':1.1,'bend':-.3,'hl':(-54,82),'hr':(54,80),'hm':'faust','huty':17,'mantel':10}),(1,'weich',{})],u,P)
        if .48<u<.92: q['x']=1.8*s(i*2.6); q['uhr']=.5*s(i*1.7); q['hutr']=.12*s(i*2.1); q['extra']=('dampf',(u-.48)/.42)
        return q
    return {**P,'x':9*s(w),'lean':.13*s(w),'bend':.6*s(w-.7),'kopf':.25*s(w-1.1),'hutr':.3*s(w-1.6),'huty':2,'fl':(-18+4*s(w),3*max(0,s(w)),.2),'fr':(20+4*s(w),3*max(0,-s(w)),-.2),'hl':(-42,20+5*s(w)),'uhr':.8*s(w-.6),'hr':(42,18-5*s(w)),'mantel':7*s(w-1),'L':'ko','extra':('sterne',u)}
def duellant(c,an,u,d,i):
    p=duell_pose(an,u,d,i); hip=34; Lx=laune(p['L']); Id=i*.13; Y=hip+p['y']; c.y0=Y; c.HH=104; e=p['extra']; w=2*pi*u
    for n,q in((0,-1),(1,1)): f=p['fl' if n==0 else 'fr']; a=(p['x']*.6+q*7,Y+3); b=(f[0]+q,f[1]+8); c.glied(a,((a[0]+b[0])/2+6,(a[1]+b[1])/2+2),b,3.6,3.3); c.shape(star(b[0]-11,f[1]+8,5.4,2.2,6,w*2),L1,c.ink*.6); c.shoe(b[0],f[1],f[2],9,K1,K0); c.line([(b[0]-6,f[1]+4),(b[0]-9,f[1]+7)],1,L2)
    c.bend=p['bend']; c.push(p['x'],Y,p['lean'],p['sx'],p['sy']); m=p['mantel']
    A=c.welt(-17,62); h=c.welt(*p['hl']); c.los(); c.arm(A,h,35,-1,3.8) # Uhr pendelt an der Kette
    c.push(h[0],h[1],p['uhr']); c.line([(0,-4),(0,-15)],1.2,L1); c.ell(0,-14,3.4,3,L1); c.ell(0,-28,15,15,L1,0,None,L2,(-2,2)); c.ell(0,-28,11,11,WHITE,0,c.ink*.7); [c.line([(9*cos(z),-28+9*sin(z)),(10.4*cos(z),-28+10.4*sin(z))],.6) for z in np.linspace(0,2*pi,9)[:-1]]
    z=pi/2-(p['zeiger'] if p['zeiger'] is not None else .5+.3*i%6*.4); c.line([(0,-28),(0,-20)],1.1); c.line([(0,-28),(8*cos(z),-28+8*sin(z))],1.2,RED); d>=1 and riss(c,[(-10,-24),(-4,-27),(-1,-34),(5,-37)],.8); c.pop(); c.glove(h[0],h[1],8.6,-1); c.fest()
    c.shape(cat([(-16,75),(-23,40),(-32+m,-14),(-15+m,-7),(-4+m*.8,-17),(8+m*.8,-8),(26+m,-15),(22,40),(16,75),(0,80)],8),K1,None,K0,(-4,3)); c.shape(cat([(-15,68),(-20,42),(-24+m*.7,8),(-20+m*.6,10),(-16,44),(-12,66)],5),M2,0)
    c.shape([(-5,75),(-3+m*.2,8),(6+m*.2,8),(9,75)],L1,c.ink*.7,L2); [c.ell(2.4,y,1.7,1.7,INK,0,0) for y in(20,34,48)]; c.shape(star(-13,57,8,3.5,5,pi/2+(d>=1)*.6),L1,c.ink*.8,L2,(-.6,.8))
    if d>=1: flicken(c,-17,28,5,4.4,.2,M1); [(c.ell(x_,y_,2.8,3,L1,0,c.ink*.5),c.ell(x_,y_,1.4,1.6,INK,0,0)) for x_,y_ in((15,54),(17,2))[:d+1]]
    if d>=2: c.shape(cat([(12+m,-14),(14+m*.7,4),(18+m*.6,-4),(22+m*.6,6),(25+m,-12)],3),M2,c.ink*.5); pflaster(c,-8,42,5,.4)
    c.shape([(-22,15),(23,19),(23,26.4),(-22,22.6)],M2); c.shape([(-3,16.8),(8,17.8),(8,26.4),(-3,25.4)],L1,c.ink*.7)
    c.shape(cat([(20,20),(32,18),(31,-6),(20,-4)],5),M1,None,M2)
    if p['colt'] is None: c.shape(cat([(24,20),(35,24),(34,33),(25,28)],5),L1,None,L2)
    # Kopf
    c.push(0,77+p['ky'],p['kopf'],1.16,1.16); c.shape(cat([(-15,2),(-16,20),(-9,30),(9,30),(18,20),(17,3),(9,-8),(-6,-8)],7),L1,None,L2,(-3,3))
    mo=Lx['m'][1]; mund(c,6,-1.5,8,Lx,Id,((3,),(1,3,4))[d-1] if d else (),dick=1,beben=p['L'] in('brüll','schmerz'))
    for q in(-1,1): auge(c,4+q*7.6,17,6.6 if q<0 else 7.4,q,Lx,Id,L1,INK,1.2,d==2 and q>0)
    c.shape(cat([(4,8.6),(9,14.6),(14.4,8.8),(9.4,4)],5),L2,c.ink*.7)
    mm=1.4*s(i*.8); hg=[0,0,-9][d]; up=1.5 if mo>.8 else 0
    for q in(-1,1):
        kurz=d>=1 and q>0; E=hg; c.shape(cat([(6,3+up),(6+q*9,6+up),(6+q*20,2+mm+E+up),(6+q*25,10+mm+E*1.6+up),(6+q*17,-4+E*.7+up),(6+q*7,-2+up)] if not kurz else [(6,3+up),(6+q*8,6+up),(6+q*13,3+up),(6+q*16,7),(6+q*14,0),(6+q*17,-2),(6+q*7,-2+up)],6),K1,c.ink*.8,None)
    if d>=2: tropfen(c,20,20-((i*1.1)%9),2.6)
    c.push(1,32+p['huty'],p['hutr'],2.1,2.1); c.shape(cat([(-19,3.4),(-14,-2),(0,-4),(14,-2),(19,3.4),(15,1.8),(0,2.6),(-15,1.8)] if d<2 else [(-19,-1),(-14,-3),(0,-4),(14,-2),(19,4),(15,1.8),(0,2.6),(-15,0)],7),K1,None,K0,(0,1)); c.shape(cat([(-10,0),(-9,12),(-4,14.4),(0,11.4),(4,14.4),(9,12),(10,0),(0,-2)],6),K1,None,K0,(-1.6,1)); c.shape(cat([(-7,5.4),(-7,11),(-5,12),(-5,5.6)],4),M2,0); c.shape(cat([(-10,1),(-9.7,4.4),(0,3),(9.7,4.4),(10,1),(0,-.8)],5),L1,c.ink*.5)
    if d>=1: [(c.ell(x_,y_,1.7,1.9,WHITE,0,c.ink*.4)) for x_,y_ in((4,8.6),(-3.6,9.6),(13.6,0))[:2*d-1]]
    c.pop(); c.pop()
    A=c.welt(18,62); h=c.welt(*p['hr']); c.los(); q=p['cq']
    if p['colt']:
        c.arm(A,h,34,1 if h[1]<A[1]+12 else -1,3.8); c.push(h[0],h[1],q); c.shape([(-3,-2),(4,-2),(0,-15),(-8,-14)],M1); c.shape([(-6,-1),(34,0),(34,8.4),(-6,9.4)],K1,None,K0,(0,2)); c.line([(0,7),(30,6.4)],.7,M1); c.shape(cat([(2,-3),(2,11.4),(15,11.4),(15,-3)],5),L1,None,L2); [c.line([(5+k*4,-2),(5+k*4,10)],.5) for k in range(3)]; c.shape([(28,8),(33,8),(31,13)],K1); c.shape(cat([(-6,8),(-11,14),(-7,14),(-2,9)],4),K1); c.glove(0,0,8.6)
        if p['blitz']: z=p['blitz']; c.shape(star(60,4,30*z,11*z,9,.2),WHITE); c.shape(star(56,4,15*z,6*z,8,.5),M0,0); striche(c,58,4,34*z,52*z,9,-1.2,1.2,1.4)
        if e and e[0]=='rauch': dampf(c,37,5,4.5,e[1]*1.4,.6,.0,3)
        c.pop()
    else: c.arm(A,h,41,1,3.8); c.glove(h[0],h[1],9,-1.2 if h[1]<50 else 1.2,p['hm'])
    c.fest(); c.pop(); c.bend=0
    if e and e[0]=='schweiss': [tropfen(c,20+k*34,150-((u*2+k*.4)%1)*26,3.4) for k in(0,1)]
    if e and e[0]=='dampf': [dampf(c,p['x']+6+q*26,134,7,e[1]*2,q*1.0,.35,4) for q in(-1,1)]
    if e and e[0]=='sterne': schwindel(c,p['x']+26*s(w),196,40,9,e[1],5,8)
def duell_liegt(c,u,d,i): # auf dem Ruecken, Hut im Gesicht, Beine in der Luft
    w=2*pi*u; b=s(w); c.push(0,4)
    for q in(-1,1): f=(30+q*9+4*s(w*2+q),40+10*s(w*2+q*1.5)); a=(20,16+q*3); c.glied(a,(42+q*4,20),f,3.8,3.4); c.push(f[0],f[1],1.2+.3*s(w*2+q)); c.shoe(0,0,0,9,K1,K0); c.shape(star(-11,3,5.4,2.2,6,w),L1,c.ink*.6); c.pop()
    c.shape(cat([(28,2),(26,22+2*b),(0,27+3*b),(-34,22),(-40,2),(-20,-3),(10,-4)],7),K1,None,K0,(-3,5)); c.shape([(22,18+2*b),(-30,17),(-31,10),(22,9)],L1,c.ink*.7,L2); c.shape(star(-22,21,7,3,5,.4),L1,c.ink*.8)
    h=(-16,48+5*s(w*2)); c.arm((-26,18),h,30,1,3.8); c.push(h[0],h[1],.2*s(w)); c.shape([(-1,0),(1,0),(1,24),(-1,24)],L1,c.ink*.7); c.shape(cat([(1,24),(20,22+3*s(w*2)),(22,10+3*s(w*2)),(1,11)],4),WHITE,None,L2); c.pop(); c.glove(h[0],h[1],8.6,1.4) # weisse Fahne
    c.push(-58,14,pi/2-.15); c.shape(cat([(-15,-16),(-17,4),(-9,16),(9,16),(17,4),(15,-16),(0,-20)],7),L1,None,L2,(-3,3)); [auge(c,q*7,2,7,q,LAUNE['ko'],u*2,L1,None,1.1) for q in(-1,1)]; c.ell(-1,-6,4.4,3.8,L2,0,c.ink*.7); [c.shape(cat([(0,-9),(q*10,-7),(q*22,-12),(q*20,-17),(q*8,-13)],6),K1,c.ink*.8) for q in(-1,1)]; c.pop()
    c.push(-80,8+2*b,1.25); hutx(c,0,0,1.9); c.pop(); c.pop(); schwindel(c,-56,62,34,8,u,4,7)
def hutx(c,x,y,k): c.push(x,y,0,k,k); c.shape(cat([(-19,3.4),(-14,-2),(0,-4),(14,-2),(19,3.4),(15,1.8),(0,2.6),(-15,1.8)],7),K1,None,K0,(0,1)); c.shape(cat([(-10,0),(-9,12),(-4,14.4),(0,11.4),(4,14.4),(9,12),(10,0),(0,-2)],6),K1,None,K0,(-1.6,1)); c.shape(cat([(-10,1),(-9.7,4.4),(0,3),(9.7,4.4),(10,1),(0,-.8)],5),L1,c.ink*.5); c.pop()
def duell(c,an,u,d,i): duell_liegt(c,u,d,i) if an=='liegt' else duellant(c,an,u,d,i)

# ================================================================ Der Abkuppler
AB=dict(x=0,y=0,lean=0,bend=0,sx=1,sy=1,pump=0,rad=0,hub=0,H=(-46,74),hq=.62,kopf=0,kap=0,kapr=0,L='boese',hl=None,w=None,extra=None,kipp=0)
def abk_pose(an,u,d,i):
    w=2*pi*u; P={**AB,'L':['boese','boese','müde'][d]}
    if an=='laufen': b=s(w); return {**P,'pump':.34*b,'rad':-w,'hub':1.6*abs(s(2*w)),'y':5*b,'bend':-.28*b,'sy':1+.08*b,'sx':1-.06*b,'kopf':.1*s(w-.7),'kap':1.5*max(0,s(w-.6)),'hq':.62+.14*s(w-.8),'H':(-46-3*b,74+4*s(w-.5))}
    if an=='warten': b=s(w); return {**P,'sy':1+.05*b,'sx':1-.04*b,'hq':.62+.3*s(w),'H':(-46,74+3*b),'kopf':.05*s(w-.6),'L':['grins','boese','müde'][d]}
    if an=='ausholen': z=s(i*2.4); return folge([(0,'weich',{}),(.3,'weich',{'bend':.3,'H':(-38,50),'hq':.2,'sy':.9,'L':'ziel'}),(.7,'raus',{'bend':-.6,'sy':1.12,'H':(-58,96),'hq':1.7,'L':'ziel','kipp':.08}),(1,'gleich',{'bend':-.66,'x':1.4*z,'sy':1.14,'H':(-58,98),'hq':1.8+.03*z,'L':'ziel','kipp':.1})],u,P)
    if an=='angriff':
        S={'bend':1.0,'lean':-.12,'x':12,'sy':.88,'sx':1.1,'H':(34,42),'hq':-.62,'L':'brüll','kap':16,'kapr':-.3,'kipp':-.09}
        q=folge([(0,'gleich',S),(.1,'zack',{**S,'sy':.76,'sx':1.18,'hq':-.75,'kap':24}),(.34,'raus',{**S,'kap':12,'kipp':-.02}),(.62,'weich',{'bend':.2,'H':(-10,60),'hq':.1,'L':'grins','kap':-1}),(1,'weich',{'L':'grins'})],u,P)
        if i==0: q['w']=(2.5,-.6)
        if i in(1,2,3): q['extra']=('platsch',i)
        return q
    if an=='zieht': # Haken im Waggon, lehnt sich weit zurueck und zerrt
        b=max(0,s(w)); return {**P,'bend':-.75-.35*b,'lean':.2+.08*b,'x':-10-4*b,'sy':1.06-.06*b,'H':(34-9*b,52),'hq':-.08,'hl':(46-9*b,50),'L':['grins','boese','schmerz'][d] if b<.3 else 'schmerz','kap':2*b,'kopf':.18*b,'rad':.5*b,'kipp':.03*b,'extra':('zug',u)}
    if an=='getroffen': q=[1,.7,.3][i]; return {**P,'bend':-.6*q,'lean':.16*q,'sy':1-.2*q,'sx':1+.16*q,'H':(-52,92),'hq':1.4*q+.4,'L':'schmerz','kap':12*q,'kapr':.4*q,'kipp':.1*q}
    if an=='auftritt': return folge([(0,'gleich',{'bend':-.6,'L':'schreck','kipp':.16,'rad':0}),(.2,'raus',{'bend':.5,'kipp':-.06,'L':'ziel','kap':8}),(.45,'weich',{'bend':-.3,'H':(-50,100),'hq':1.4,'L':'brüll','kap':3}),(.75,'gleich',{'bend':-.3,'H':(-50,100),'hq':1.4-2*pi,'L':'brüll'}),(1,'weich',{'L':'grins','hq':.62-2*pi})],u,P)
    if an=='spott': b=abs(s(u*pi*3)); return {**P,'bend':-.4-.2*b,'sy':.95+.1*b,'sx':1.04-.06*b,'kap':6*b,'kapr':.15*b,'kopf':.12*b,'L':'lach','hl':(4,20+4*b)}
    if an=='wut':
        q=folge([(0,'gleich',{'L':'schmerz','sy':.82,'sx':1.14}),(.24,'weich',{'L':'schreck','sy':1.1,'kap':12}),(.42,'rein',{'L':'boese','sy':.7,'sx':1.22,'bend':.4}),(.52,'zack',{'L':'brüll','sy':1.14,'bend':-.35,'H':(-56,96),'hq':1.5,'hl':(44,92),'kap':22}),(.9,'gleich',{'L':'brüll','sy':1.1,'bend':-.35,'H':(-56,96),'hq':1.5,'hl':(44,92),'kap':16}),(1,'weich',{})],u,P)
        if .48<u<.92: q['x']=1.8*s(i*2.6); q['hub']=2.4*abs(s(i*1.6)); q['extra']=('dampf',(u-.48)/.42)
        return q
    if an=='benommen': return {**P,'bend':.55*s(w),'lean':.12*s(w-.4),'kopf':.3*s(w-.9),'kapr':.5,'H':(-46,40),'hq':-1.0+.1*s(w),'hl':(38,20+4*s(w)),'L':'ko','kipp':.03*s(w),'extra':('sterne',u)}
    return {**P,'x':6*s(w),'bend':.7*s(w),'lean':.16*s(w-.4),'kopf':.3*s(w-.9),'kapr':.6*s(w-1.3),'kap':3,'H':(-50,26+4*s(w)),'hq':-1.1,'hl':(42,12-4*s(w)),'L':'ko','kipp':.05*s(w),'hub':1.5*abs(s(w)),'extra':('sterne',u)}
def abkuppler(c,an,u,d,i):
    p=abk_pose(an,u,d,i); Lx=laune(p['L']); Id=i*.13; e=p['extra']; hip=42
    c.push(0,p['hub'],p['kipp'])
    for x in(-42,42):
        ei=(d>=1 and x>0)*(.12 if d==1 else .24); c.push(x,14,p['rad']); c.ell(0,0,14.6*(1+ei),14.6*(1-ei),K1,0,None,K0,(0,0)); c.ell(0,0,9,9,L1,0,c.ink*.7); [c.line([(-8*cos(a),-8*sin(a)),(8*cos(a),8*sin(a))],1.2,K1) for a in(0,pi/3,2*pi/3)]; c.ell(0,0,3.2,3.2,M1,0,0); c.pop()
    c.shape([(-66,20),(-66,30),(64,30),(64,20)] if d<2 else [(-66,18),(-66,28),(-10,31),(64,29),(64,19),(-10,21)],M1,None,M2,(0,3)); [c.line([(x,21),(x,29)],.6) for x in(-44,-22,0,22,44)]; d>=1 and riss(c,[(24,30),(27,26),(23,23),(26,20)],1)
    c.shape([(30,30),(34,58),(40,58),(44,30)],K1,None,K0); pu=p['pump']; c.push(37,58,pu); c.line([(-30,0),(27,0)],3.4); c.line([(-30,0),(27,0)],2,L1); c.line([(-30,-6),(-30,8)],3); c.line([(27,-7),(27,7)],3); c.pop()
    for q in(-1,1): c.shoe(-16+q*11,30,0,8.6,K1,K0)
    c.y0=hip; c.HH=90; c.bend=p['bend']; c.push(-16+p['x'],hip+p['y'],p['lean'],p['sx'],p['sy'])
    r_=lambda y:34.5*max(.2,1-((y-20)/40)**2)**.5
    c.shape(cat([(-27,0),(-36,18),(-32,40),(-16,53),(12,53),(30,40),(34,18),(26,0),(0,-6)],8),L1,None,L2,(-5,4))
    for y in(6,19,32,44): r=r_(y)-1; c.line(q3((-r,y),(0,y-7),(r-1,y),18),2.8,K1)
    if d>=1: flicken(c,-20,25,6,5,.2,M1)
    if d>=2: c.shape(cat([(12,38),(18,30),(14,27),(22,20),(25,30),(21,40)],3),K1,c.ink*.5); pflaster(c,17,31,5,.3)
    c.shape(cat([(-29,-2),(-35,12),(0,5),(33,12),(27,-2),(0,-8)],7),K1,None,K0); c.line([(-14,6),(-15,12)],1.6); c.line([(16,6),(17,12)],1.6)
    # Kopf
    c.push(3,50,p['kopf'],1.2,1.2); c.shape(cat([(-17,-3),(-18,16),(-7,26),(10,25),(19,15),(18,0),(8,-9),(-9,-9)],7),L1,None,L2,(-3,3)); c.shape(cat([(-16,-1),(-10,-8),(8,-9),(17,-2),(12,5),(-8,4)],6),M0,0)
    mund(c,5,1,12,Lx,Id,((3,),(1,3,4))[d-1] if d else (),dick=1.1,beben=p['L'] in('brüll','schmerz')); [c.ell(x,y,.8,.8,INK,0,0) for x,y in((-11,2),(-13,-2),(-7,-6),(13,-4))]
    for q in(-1,1): auge(c,5+q*7.4,14.4,6.4 if q<0 else 7.2,q,Lx,Id,L1,INK,1.2,d==2 and q>0)
    c.ell(9,7.4,5.8,5,M1,0,None,M2); c.ell(11,9.4,1.5,1.1,WHITE,0,0)
    if d>=2: tropfen(c,22,17-((i*1.1)%9),2.6); beule(c,-15,17,5,.7,u)
    c.push(0,20+p['kap'],p['kapr']+[0,.1,-.22][d]); c.shape(cat([(-18,-1),(-16,12),(0,18),(15,13),(19,1),(2,3)],6),K1,None,K0,(-2,3)); c.shape(cat([(-13,3),(-12,10),(-7,12),(-9,4)],4),M2,0); c.shape(cat([(6,1),(20,2),(32,-3),(29,-7),(16,-4)],5),M1,None,M2); d>=1 and flicken(c,3,10,4,3.6,.2,M1); c.pop(); c.pop()
    B0=c.welt(24,34); A=c.welt(-26,34); H0=c.welt(*p['H']); hl=c.welt(*p['hl']) if p['hl'] else None; c.los()
    if hl is None: hl=(37-30*cos(pu),58-30*sin(pu))
    q=p['hq']; hx,hy=H0
    if p['w']: a0,a1=p['w']; wisch(c,A[0]+8,A[1],44,sqrt((hx-A[0])**2+(hy-A[1])**2)+44,a0,a1,WHITE,M0,6)
    c.push(hx,hy,q); c.line([(-28,0),(46,0)],3.6); c.line([(-28,0),(46,0)],2.1,M1); hk=q3((46,0),(72,3),(70,-17),10)+q3((70,-17),(66,-30),(50,-21),8)[1:]; c.line(hk,6); c.line(hk,3.7,L1); c.line([(x-.6,y+1) for x,y in hk[3:9]],.8,WHITE); c.pop()
    c.arm(B0,hl,22,-1,4); c.glove(hl[0],hl[1],8.6,.2,'faust'); c.arm(A,H0,38,1 if hx<A[0]+20 else -1,4); c.glove(hx,hy,9.2,q)
    c.fest(); c.pop(); c.bend=0; c.pop()
    if e and e[0]=='platsch': striche(c,hx+58*cos(q),6,14+7*e[1],42+8*e[1],7,.2,pi-.2,1.7)
    if e and e[0]=='zug': max(0,s(2*pi*u))>.5 and [tropfen(c,-30+k*26,140+6*k,3.2,.5+k) for k in range(2)]
    if e and e[0]=='dampf': [dampf(c,-10+q*28,122,7,e[1]*2,q*1.0,.35,4) for q in(-1,1)]
    if e and e[0]=='sterne': schwindel(c,-12+30*s(2*pi*u),158,40,9,e[1],5,8)

# ================================================================ Der Gegenzug
ZB=dict(x=0,y=0,lean=0,bend=0,sx=1,sy=1,f=None,L='boese',qualm=1,pfeife=0,schl=0,maulauf=0,extra=None,fahr=0,pq=0)
def zug_pose(an,u,d,i):
    w=2*pi*u; P={**ZB,'L':['boese','boese','müde'][d]}
    if an=='laufen': b=s(2*w); return {**P,'f':[foot(u+k*.27,17,14) for k in range(4)],'y':5*abs(b),'lean':-.04+.05*s(2*w+.6),'sx':1+.045*cos(4*w),'sy':1-.055*cos(4*w),'schl':.16*s(2*w-1),'fahr':1.5*b}
    if an=='warten': b=s(w); return {**P,'sy':1+.045*b,'sx':1-.025*b,'schl':.05*s(w-.6),'y':1*b,'L':['grins','boese','müde'][d],'f':[(0,3*max(0,s(w*2+k)) if k==3 else 0,0) for k in range(4)]}
    if an=='ausholen': z=s(i*2.4); return folge([(0,'weich',{}),(.3,'weich',{'sy':.86,'sx':1.06,'L':'ziel'}),(1,'raus',{'lean':.2,'x':-15+1.4*z,'y':6,'sx':.88,'sy':1.14,'L':'ziel','schl':.35,'f':[(0,0,0),(0,0,0),(5,12,.5),(8,22,.7)],'pfeife':1,'extra':('pfiff',i)})],u,{**P,'f':[(0,0,0)]*4})
    if an=='angriff':
        F=[(-14,3,-.5),(-10,0,0),(10,0,0),(14,0,0)]; S={'f':F,'lean':-.12,'x':22,'y':-6,'sx':1.18,'sy':.9,'L':'brüll','schl':-.4}
        q=folge([(0,'gleich',{**S,'sx':1.3,'sy':.82}),(.1,'zack',{**S,'sx':.84,'sy':1.12,'x':26,'L':'schmerz','schl':.5}),(.32,'raus',{**S,'sx':1.06,'sy':.97,'x':16,'L':'grins'}),(.6,'weich',{'L':'grins','sy':1.05,'sx':.97}),(1,'weich',{'L':'grins'})],u,{**P,'f':[(0,0,0)]*4})
        if i==0: q['extra']=('sturm',0)
        if i in(1,2,3): q['extra']=('rums',i)
        return q
    if an=='flug': # zurueckgeworfen: alle Fuesse bremsen, Funken fliegen
        z=s(i*2.5); return {**P,'lean':.16+.02*z,'x':z,'y':2,'sx':.9,'sy':1.08,'f':[(12,0,.45)]*4,'L':'schreck','schl':.5+.1*z,'extra':('brems',i)}
    if an=='getroffen': q=[1,.7,.3][i]; return {**P,'f':[(0,0,0)]*4,'lean':.09*q,'sx':1-.13*q,'sy':1+.08*q,'x':-8*q,'schl':.4*q,'L':'schmerz','qualm':1.4}
    if an=='auftritt': return folge([(0,'gleich',{'sx':1.2,'sy':.85,'L':'ziel'}),(.2,'raus',{'lean':.17,'sx':.92,'sy':1.12,'L':'brüll','pfeife':1}),(.75,'gleich',{'lean':.15+.02*s(i*2.5),'sx':.94,'sy':1.1,'L':'brüll','pfeife':1,'extra':('pfiff',i)}),(1,'weich',{'L':'grins'})],u,{**P,'f':[(0,0,0)]*4})
    if an=='spott': b=abs(s(u*pi*4)); return {**P,'f':[(0,0,0)]*4,'sy':.95+.12*b,'sx':1.03-.06*b,'lean':.05*b,'schl':.25*b,'L':'lach','qualm':1+.4*b}
    if an=='wut':
        q=folge([(0,'gleich',{'L':'schmerz','sx':.88,'sy':1.05}),(.24,'weich',{'L':'schreck','sy':1.1}),(.42,'rein',{'L':'boese','sy':.74,'sx':1.12}),(.52,'zack',{'L':'brüll','sy':1.14,'sx':.96,'lean':.09,'pfeife':1,'qualm':1.7}),(.9,'gleich',{'L':'brüll','sy':1.1,'sx':.97,'lean':.08,'pfeife':1,'qualm':1.7}),(1,'weich',{})],u,{**P,'f':[(0,0,0)]*4})
        if .48<u<.92: q['x']=2*s(i*2.6); q['schl']=.3*s(i*1.8); q['extra']=('dampf',(u-.48)/.42)
        return q
    return {**P,'f':[(5*s(w+k),2.5*max(0,s(w+k*1.5)),0) for k in range(4)],'lean':.09*s(w),'sy':.95+.05*s(2*w),'sx':1.02,'schl':.45*s(w-.8),'L':'ko','qualm':.6,'extra':('sterne',u)}
def gegenzug(c,an,u,d,i):
    p=zug_pose(an,u,d,i); w=2*pi*u; Lx=laune(p['L']); Id=i*.13; y=28+p['y']; e=p['extra']; f=p['f']
    for k in(0,2,1,3):
        x=(-62,-22,16,54)[k]+p['x']*.4; q=f[k]; b=(x+q[0],q[1]+7); a=(x+p['x']*.4,y+4); c.glied(a,((a[0]+b[0])/2+7,(a[1]+b[1])/2+2),b,4.6,4.2); c.shoe(b[0],q[1],q[2],10,M1,M2)
    # Qualm, am Ende russig
    c.push(p['x'],y,p['lean'],p['sx'],p['sy']); sr=p['schl']+[0,-.12,-.34][d]; ko=c.welt(42,58); 
    kx,ky=ko[0]-44*sin(sr+p['lean'])*p['sy'],ko[1]+44*cos(sr+p['lean'])*p['sy']; c.los(); QF=[(L1,L2),(M0,M1),(M1,M2)][d]
    for k in(5,4,3,2,1,0): t=(k+(u*(4 if an in('laufen','ko','warten') else 6))%1)/6; r=(6+21*t)*p['qualm']*(1-.35*max(0,t-.75)*4); c.ell(kx-t*78-4,ky+8+t*30+3*s(w+k),r,r*.88,QF[0],0,None,QF[1],(-2,3))
    c.fest(); c.push(42,56,sr); c.shape(cat([(-9,0),(-13,34),(-16,42),(16,42),(13,34),(9,0)],5) if d<2 else cat([(-9,0),(-9,16),(-15,24),(-15,42),(16,40),(12,22),(11,14),(9,0)],5),K1,None,K0,(-4,2)); c.shape([(-18,39),(18,39),(18,47),(-18,47)],M1,None,M2,(0,2)); c.line([(-8,8),(-10,32)],1.4,M2); d>=1 and pflaster(c,2,22,5,.3); c.pop()
    c.push(0,59,0,1,1+.3*p['pfeife']); c.shape(cat([(-7,0),(-9,12),(0,18),(9,12),(7,0)],5),M1,None,M2,(0,1)); c.pop()
    if p['pfeife']: g0=c.welt(0,78); c.los(); [c.line([(g0[0]+q*8*cos(z),g0[1]+4+14*sin(z)),(g0[0]+q*24*cos(z),g0[1]+4+26*sin(z))],1.3) for q in(-1,1) for z in(.4,.9)]; c.fest()
    dl=[0,5,9][d]
    c.shape(cat([(-50,6),(-52,56),(-20,61-dl*.4),(0,62-dl),(20,61),(56,60),(74,50),(78,30),(72,8),(0,2)],8),K1,None,K0,(-3,8)); c.shape([(-46,50),(-6,54-dl*.8),(-6,50-dl*.8),(-46,46)],M2,0); [c.shape([(x-2,4),(x+2,4),(x+2,61-dl*(x>-9)*.9),(x-2,61-dl*(x>-9)*.9)],M2,c.ink*.5) for x in(-26,-4)]
    if d>=1: flicken(c,-37,26,7,6,.15,M1); c.shape(cat([(-20,38),(-9,42),(-8,30),(-17,27)],5),K0,c.ink*.5,M2,(1.4,-1.4))
    if d>=2: riss(c,[(-24,12),(-14,18),(-18,24),(-8,30)],1.3,M1); g0=c.welt(-12,20); c.los(); dampf(c,g0[0],g0[1],4,u*2,-.7,.7,2); c.fest()
    c.shape([(-92,2),(-93,84),(-43,84),(-44,2)],K1,None,K0,(-6,4)); c.shape([(-88,8),(-89,78),(-86,78),(-85,8)],M2,0); c.push(-68,82,-.0+(d>=1)*.06+.3*max(0,p['schl'])*(d>=1)); c.shape(cat([(-34,0),(-31,11),(0,16),(31,11),(34,0)],5),M1,None,M2,(0,3)); c.pop(); c.shape([(-83,46),(-83,74),(-54,74),(-54,46)],L1,None,L2)
    c.ell(-68,57+p['fahr'],7.6,9,K1,0,0); [c.ell(-68+q*3.2+1,58+p['fahr'],2,2.4,RED,0,0) for q in(-1,1)]; hutx(c,-68,64+p['fahr'],.72)
    # Gesicht vorn auf dem Kessel
    c.shape(cat([(6,6),(4,42),(18,58),(46,59),(70,54),(79,30),(70,6),(38,2)],7),L1,None,L2,(-4,4)); L2x={**Lx,'m':(Lx['m'][0],Lx['m'][1]*.72,Lx['m'][2]*.75,Lx['m'][3])}
    mund(c,42,21,25,L2x,Id,((3,),(1,3,5))[d-1] if d else (),dick=1.5,beben=p['L'] in('brüll','schmerz'))
    for q in(-1,1): auge(c,40+q*14.4,40,10 if q<0 else 11.4,q,Lx,Id,L1,INK,1.12,d==2 and q<0,1.8)
    if d>=2: pflaster(c,14,18,6,.4); tropfen(c,70,46-((i*1.3)%10),3.4)
    c.shape([(66,8),(106,-18),(56,-18),(50,4)] if d<2 else [(66,8),(98,-12),(92,-17),(80,-14),(56,-18),(50,4)],M1,None,M2,(0,2)); [c.line([(62+k*7,6-k*2.4),(60+k*12,-17)],1) for k in range(1,4)]
    c.shape([(74,50),(80,53),(80,58),(72,57)],K1); c.ell(84,57,10,10,WHITE if d<2 else M1,0,None,L2); (d<2 and c.ell(84,57,5.6,5.6,WHITE,0,c.ink*.5)); d>=1 and riss(c,[(76,61),(82,58),(84,52),(90,50)],.9); c.pop()
    if e and e[0]=='sturm': [c.shape(cat([(-104-k*12,24+k*24),(-150-k*6,27+k*24),(-104-k*12,31+k*24)],4),WHITE,c.ink*.7) for k in range(4)]
    if e and e[0]=='rums': striche(c,p['x']+86,46,26+8*e[1],56+9*e[1],8,-1.3,1.3,1.9)
    if e and e[0]=='brems':
        for k in range(4): X=(-62,-22,16,54)[k]+26; c.shape(star(X+4*s(i*3+k),5+3*s(i*2+k),9,3.6,5,i+k),WHITE,c.ink*.7); c.line([(X+10,8),(X+20,14+4*s(i+k))],1)
    if e and e[0]=='dampf': [dampf(c,p['x']+44+q*46,y+66,9,e[1]*2,q*.9,.5,4) for q in(-1,1)]
    if e and e[0]=='sterne': schwindel(c,p['x']+44,146,44,10,e[1],5,9)

# ================================================================ Der Schattenmann
SB=dict(x=0,y=0,bend=0,lean=0,sx=1,sy=1,hl=(-74,44),hr=(80,44),al=None,ar=None,L='grins',huty=0,hutr=0,saum=0,kr=0,w=None,extra=None)
def schatten_pose(an,u,d,i):
    w=2*pi*u; P={**SB,'L':['grins','boese','müde'][d]}
    if an=='laufen': # schleicht wie auf Zehenspitzen, Haende tasten voraus
        return {**P,'bend':.28+.22*s(w),'lean':-.04+.05*s(w),'sy':1+.09*s(2*w),'sx':1-.06*s(2*w),'y':4*max(0,s(2*w)),'hl':(-58+14*s(w),56+18*cos(w)),'hr':(76+14*s(w),56-18*cos(w)),'al':2.2+.4*s(w),'ar':.9-.4*s(w),'hutr':.1*s(w-1),'huty':2*max(0,s(2*w-.8)),'saum':7*s(w)}
    if an=='warten': b=s(w); return {**P,'sy':1+.05*b,'sx':1-.035*b,'hl':(-22,42+4*s(2*w)),'hr':(34,42-4*s(2*w)),'al':.6,'ar':2.5,'saum':4*s(w),'hutr':.05*s(w)} # reibt sich die Haende
    if an=='greift': # kommt ins Licht, Arme weit nach vorn
        b=s(w); return {**P,'bend':.75+.12*b,'lean':-.08,'x':4,'sy':1.05+.05*s(2*w),'hl':(70+5*b,78+9*s(w)),'hr':(94+5*b,52-9*s(w)),'al':-.1,'ar':-.1,'L':['grins','boese','boese'][d],'saum':8*s(w),'hutr':-.08,'huty':1+1.5*s(2*w),'kr':1}
    if an=='ausholen': z=s(i*2.4); return folge([(0,'weich',{}),(.28,'weich',{'sy':.74,'sx':1.15,'L':'ziel'}),(.7,'raus',{'sy':1.24,'sx':.92,'bend':-.5,'hl':(-58,124),'hr':(72,126),'al':1.7,'ar':1.3,'L':'brüll','huty':6,'kr':1}),(1,'gleich',{'sy':1.27,'sx':.92,'bend':-.55,'x':1.6*z,'hl':(-58,126),'hr':(72,128),'al':1.7,'ar':1.3,'L':'brüll','huty':7,'kr':1})],u,P)
    if an=='angriff':
        S={'bend':1.05,'lean':-.12,'x':14,'sy':.86,'sx':1.12,'hl':(62,16),'hr':(92,22),'al':-.7,'ar':-.6,'L':'brüll','huty':16,'hutr':-.25,'kr':1,'saum':-12}
        q=folge([(0,'gleich',S),(.1,'zack',{**S,'sy':.72,'sx':1.2,'huty':24}),(.34,'raus',{**S,'huty':10}),(.65,'weich',{'hl':(-30,60),'hr':(60,60),'bend':0,'L':'grins','huty':-2}),(1,'weich',{'L':'grins'})],u,P)
        if i==0: q['w']=1
        if i in(1,2,3): q['extra']=('kratz',i)
        return q
    if an=='getroffen': q=[1,.7,.3][i]; return {**P,'bend':-.6*q,'lean':.12*q,'sy':1-.18*q,'sx':1+.12*q,'hl':(-72,84),'hr':(76,88),'al':2.4,'ar':.7,'L':'schmerz','huty':12*q,'hutr':.3*q,'saum':8*q}
    if an=='geblendet': # Hand vor den Augen, windet sich im Licht
        return {**P,'bend':-.5+.25*s(w),'lean':.1+.05*s(w),'sy':.94+.05*s(2*w),'sx':1.04,'hl':(-52+6*s(w),98+7*cos(w)),'hr':(46+3*s(2*w),104+2*cos(w)),'al':2.2,'ar':2.5,'L':'schmerz','huty':6+3*s(2*w),'hutr':.25+.1*s(w),'saum':8*s(w),'extra':('schweiss',u)}
    if an=='auftritt': # erst nur ein Klecks mit Augen, dann waechst er in die Hoehe
        return folge([(0,'gleich',{'sy':.34,'sx':1.3,'L':'boese','huty':0,'hl':(-60,6),'hr':(66,6)}),(.3,'gleich',{'sy':.38,'sx':1.28,'L':'boese','hl':(-60,6),'hr':(66,6),'x':3*s(i*1.4)}),(.55,'raus',{'sy':1.3,'sx':.84,'hl':(-60,120),'hr':(70,122),'al':1.8,'ar':1.3,'L':'brüll','huty':14,'kr':1}),(.85,'weich',{'sy':1.12,'hl':(-66,112),'hr':(76,114),'al':1.9,'ar':1.2,'L':'grins','kr':1}),(1,'gleich',{'sy':1.1,'hl':(-66,112),'hr':(76,114),'al':1.9,'ar':1.2,'L':'grins','kr':1})],u,P)
    if an=='spott': b=abs(s(u*pi*4)); return {**P,'bend':-.35-.15*b,'sy':.95+.12*b,'sx':1.04-.06*b,'hl':(-16,34+4*b),'hr':(28,34+4*b),'al':.3,'ar':2.8,'L':'lach','huty':6*b,'hutr':.1*s(u*pi*8)}
    if an=='wut':
        q=folge([(0,'gleich',{'L':'schmerz','sy':.8,'sx':1.12}),(.24,'weich',{'L':'schreck','sy':1.12,'huty':14}),(.42,'rein',{'L':'boese','sy':.6,'sx':1.2}),(.52,'zack',{'L':'brüll','sy':1.24,'sx':.92,'hl':(-76,112),'hr':(84,114),'al':2.0,'ar':1.1,'kr':1,'huty':24}),(.9,'gleich',{'L':'brüll','sy':1.2,'sx':.93,'hl':(-76,112),'hr':(84,114),'al':2.0,'ar':1.1,'kr':1,'huty':17}),(1,'weich',{})],u,P)
        if .48<u<.92: q['x']=2*s(i*2.6); q['saum']=9*s(i*1.6); q['hutr']=.12*s(i*2.1); q['extra']=('dampf',(u-.48)/.42)
        return q
    return {**P,'x':8*s(w),'bend':.6*s(w-.5),'lean':.12*s(w),'hl':(-66,20+5*s(w)),'hr':(72,20-5*s(w)),'al':3.4,'ar':-.3,'L':'ko','huty':4,'hutr':.35*s(w-1.2),'saum':9*s(w),'extra':('sterne',u)}
def schattenmann(c,an,u,d,i):
    p=schatten_pose(an,u,d,i); w=2*pi*u; Lx=laune(p['L']); Id=i*.13; T1,T2,T3,TK=H('2b2634'),H('17121d'),H('4a4256'),H('3f3848'); e=p['extra']
    c.y0=8; c.HH=116; c.bend=p['bend']; c.push(p['x'],4+p['y'],p['lean'],p['sx'],p['sy']); f=p['saum']+4*s(i*.8)
    lo=[0,1,2][d]; c.shape(cat([(-72+f,0),(-49,22),(-44,62),(-31,89),(0,95),(31,89),(45,62),(51,22),(76+f,0),(58+f*.8,3),(45+f,8+6*lo),(34+f*.6,1),(24,-1),(4+f,6+5*lo),(-8,0),(-20,-1),(-32+f*.7,2+4*lo),(-42+f,6+3*lo),(-56+f,1)],7),T1,None,T2,(-10,4)); c.shape(cat([(-34,78),(-41,58),(-45,24),(-40,24),(-36,56),(-29,76)],5),T3,0)
    [c.line(q3((x0,44),(x0-3,24),(x0*1.4+f*.5,8)),1,T2) for x0 in(-16,8,28)]
    if d>=1: flicken(c,-24,30,7,6,.2,M1); c.ell(26,34,4.4,5,T3,0,c.ink*.6)
    if d>=2: flicken(c,16,20,6,6,-.2,M2); c.ell(-8,18,3.8,4.4,T3,0,c.ink*.6)
    A=[c.welt(-37,70),c.welt(37,70)]; HH=[c.welt(*p['hl']),c.welt(*p['hr'])]
    def hand(q):
        k=(q+1)//2; h=HH[k]; a=p['al' if q<0 else 'ar']; a=(0 if q>0 else pi) if a is None else a
        c.los(); 
        if p['w']: # drei Krallenspuren
            for z in range(3): r=66+z*17-(q<0)*22; wisch(c,A[k][0]+6,A[k][1]-6,r-9,r,1.9-z*.05,-.75-z*.04,WHITE,M0,1)
        c.arm(A[k],h,60,-q if h[1]<A[k][1]+20 else q,5.6,T1); c.push(h[0],h[1],a,1.1,1.1)
        sp=.62 if not p['kr'] else .8
        for z in(-1.4,-.5,.4,1.3):
            v=z*sp*.62+.07*s(i*1.1+z); L=26 if not p['kr'] else 30; bi=(-.5 if p['kr'] else .25)*(1 if q>0 else -1); P3=q3((4*cos(v),4*sin(v)),(L*.6*cos(v),L*.6*sin(v)),(L*cos(v+bi*.5),L*sin(v+bi*.5)),9)
            for col,g in((INK,c.ink),(L1,0)):
                pt=c.P(P3); K=S*SS
                for j,(X,Y) in enumerate(pt): r=(3.7*(1-.55*(j/8)**2 if p['kr'] else 1)+g)*K; c.d.ellipse((X-r,Y-r,X+r,Y+r),fill=col+(255,)); j and c.d.line([pt[j-1],(X,Y)],fill=col+(255,),width=int(2*r))
        c.ell(0,0,9,8.6,L1,0,None,L2,(-.8,1.4)); c.pop(); c.fest()
    vor=an in('greift','angriff','warten','spott','geblendet'); vor or (hand(-1),hand(1))
    c.shape(cat([(-42,56),(-35,87),(-14,77),(4,57),(20,77),(41,87),(47,56),(4,35)],7),TK,None,T2,(-2,4)); c.line(q3((-32,80),(-36,66),(-30,56)),1.2,T3)
    L3={**Lx,'m':(Lx['m'][0],Lx['m'][1]*.85,Lx['m'][2],Lx['m'][3])}
    mund(c,7,72,27 if p['L']!='ziel' else 20,L3,Id,((3,),(1,4,5))[d-1] if d else (),dick=1.7,beben=p['L'] in('brüll','schmerz'))
    for q in(-1,1): z=Lx['auf']; (z in(0,-1,-3)) and c.ell(7+q*15.6,93,12.4,12,L1,0,c.ink*.8); auge(c,7+q*15.6,93,11 if q<0 else 12.6,q,Lx,Id,T1 if z>0 else L1,None if z>0 else INK,1.06,d==2 and q>0,1.9)
    if d>=2: pflaster(c,-20,78,6,.4); tropfen(c,42,100-((i*1.3)%10),3.4)
    c.push(4,106+p['huty'],-.04+p['hutr'],2.7,2.7); k=c.ink; c.ink=k/1; c.shape(cat([(-9.6,0),(-10,11),(-5,15),(0,12.6),(6,15),(10,10),(9.6,0)] if d<2 else [(-9.6,0),(-11,8),(-5,10),(-1,13.4),(5,9),(10,10.4),(9.6,0)],6),T1,None,T2,(-2,1.4)); c.shape(cat([(-7.4,5.6),(-7.6,10),(-5.4,12) if d<2 else (-6,9),(-5.6,5.8)],4),T3,0); c.shape(cat([(-10,1),(-10,5),(0,4),(10,5),(10,1),(0,0)],5),L2,k*.5); c.shape(cat([(-19,1),(-12,3),(0,1.4),(12,3),(20,-1.4),(12,-3),(0,-2.6),(-13,-2)],7),T1,None,T2,(0,1))
    if d>=1: [c.ell(x_,y_,1.5,1.7,WHITE,0,k*.35) for x_,y_ in((4,8),(-3,8.6),(15,-.6))[:2*d-1]]
    c.pop(); vor and (hand(-1),hand(1)); c.pop(); c.bend=0
    if e and e[0]=='kratz': striche(c,HH[1][0]+22,8,14+7*e[1],44+8*e[1],7,.2,pi-.2,1.7)
    if e and e[0]=='schweiss': [tropfen(c,-46+k*46,158-((u*2+k*.35)%1)*30,3.6) for k in(0,1,2)]
    if e and e[0]=='dampf': [dampf(c,p['x']+7+q*44,132,8,e[1]*2,q*1.0,.35,4) for q in(-1,1)]
    if e and e[0]=='sterne': schwindel(c,p['x']+24*s(w),176,50,11,e[1],5,9)


# ================================================================ Die Obermotte
MB=dict(x=0,y=0,lean=0,bend=0,sx=1,sy=1,fl=0,hl=(-40,30),hr=(46,30),hm='offen',L='boese',ky=0,kr=0,sr=0,glut=.25,dick=1,bein=0,extra=None,w=None,liegt=0)
mix=lambda a,b,t:tuple(int(round(x+(y-x)*t)) for x,y in zip(a,b))
LICHTGELB=H('ffe07a'); LICHTHELL=H('fff6c8')
def motte_pose(an,u,d,i):
    w=2*pi*u; P={**MB,'L':['grins','boese','müde'][d]}; f=s(2*w)
    if an=='laufen': return {**P,'fl':f,'y':9*s(2*w-1.2),'lean':-.10+.05*s(w),'sy':1+.06*s(2*w-1.4),'sx':1-.05*s(2*w-1.4),'hl':(-44+4*s(w),24+6*s(2*w-.8)),'hr':(48+4*s(w),24-6*s(2*w-.8)),'sr':.12*s(w-1),'bein':s(2*w-1.8)}
    if an=='warten': return {**P,'fl':f,'y':6*s(2*w-1.2),'sy':1+.05*s(2*w-1.4),'hl':(-14,20+4*s(2*w)),'hr':(18,20-4*s(2*w)),'hm':'faust','sr':.08*s(w),'bein':.6*s(2*w-1.8)} # reibt sich die Pfoten
    if an=='sturz': return {**P,'fl':.9+.1*s(4*w),'lean':-.75,'y':14+3*s(4*w),'sy':1.14,'sx':.92,'hl':(-58,58+4*s(4*w)),'hr':(66,14-4*s(4*w)),'L':'brüll','sr':.35,'bein':1}
    if an=='ausholen': z=s(i*2.4); return folge([(0,'weich',{}),(.3,'weich',{'sy':.84,'sx':1.1,'L':'ziel','fl':-.8}),(.75,'raus',{'y':34,'sy':1.18,'sx':.94,'fl':1.1,'hl':(-58,84),'hr':(62,86),'L':'brüll','sr':-.25,'lean':.18}),(1,'gleich',{'y':36,'x':1.6*z,'sy':1.2,'sx':.93,'fl':1.15,'hl':(-58,88),'hr':(62,90),'L':'brüll','sr':-.28,'lean':.2})],u,P)
    if an=='angriff': # beisst ein Stueck Licht ab und schluckt, der Bauch leuchtet auf
        S_={'lean':-.5,'x':18,'y':-6,'sy':.86,'sx':1.12,'fl':-.9,'L':'brüll','hl':(52,30),'hr':(76,38),'sr':.4}
        return folge([(0,'gleich',S_),(.12,'zack',{**S_,'sy':.76,'sx':1.2}),(.4,'raus',{'L':'lecker','hl':(-8,52),'hr':(14,54),'glut':1,'dick':1.12,'sy':1.08}),(.7,'weich',{'L':'lecker','glut':1,'dick':1.2,'hl':(-22,6),'hr':(26,6),'fl':.5}),(1,'weich',{'glut':.6,'fl':-.3})],u,P)
    if an=='getroffen': q=[1,.7,.3][i]; return {**P,'fl':-1.1*q,'lean':.3*q,'sy':1-.18*q,'sx':1+.13*q,'hl':(-62,60),'hr':(66,64),'L':'schmerz','sr':.6*q,'ky':8*q}
    if an=='ko': # vollgefressen auf dem Hintern, der Bauch glueht, sie kommt nicht hoch
        return {**P,'liegt':1,'y':-22,'fl':-1.0+.12*s(w),'dick':1.62+.05*s(w),'glut':1,'sy':.94+.04*s(w),'sx':1.03-.02*s(w),'lean':.05*s(w),'hl':(-58,2+3*s(w)),'hr':(62,2-3*s(w)),'L':'ko','sr':.3+.12*s(w-1),'bein':s(w),'extra':('sterne',u)}
    if an=='auftritt': return folge([(0,'gleich',{'y':-20,'sy':.6,'sx':.7,'fl':-1.2,'L':'boese','hl':(-20,40),'hr':(24,40)}),(.25,'raus',{'y':30,'sy':1.2,'sx':.95,'fl':1.2,'L':'brüll','hl':(-62,86),'hr':(66,88),'sr':-.3}),(.45,'weich',{'y':18,'fl':-.8,'L':'brüll','hl':(-62,80),'hr':(66,82)}),(.62,'weich',{'y':20,'fl':1,'L':'grins','hl':(-60,70),'hr':(64,72)}),(.8,'weich',{'y':12,'fl':-.8,'L':'grins','hl':(-14,24),'hr':(20,24)}),(1,'weich',{'y':14,'fl':.9,'L':'lecker','hl':(-14,30),'hr':(20,30)})],u,P)
    if an=='spott': b=abs(s(u*pi*4)); return {**P,'fl':s(u*8*pi),'y':8+5*b,'lean':.1,'sy':1+.08*b,'hl':(-22,2+4*b),'hr':(26,2+4*b),'dick':1.1+.06*b,'glut':.4+.5*b,'L':'lach','sr':.12*s(u*pi*8),'ky':3*b}
    q=folge([(0,'gleich',{'L':'schmerz','sy':.8,'fl':-1}),(.25,'weich',{'L':'schreck','sy':1.12,'fl':1.1,'sr':-.4,'ky':8}),(.45,'rein',{'L':'boese','sy':.72,'sx':1.18,'fl':-.8}),(.55,'zack',{'L':'brüll','sy':1.2,'fl':1.1,'hl':(-64,80),'hr':(68,82),'y':16}),(.9,'weich',{'L':'brüll','fl':-.6,'hl':(-60,70),'hr':(64,72),'y':12}),(1,'weich',{'L':'boese'})],u,P)
    if .5<u<.92: q['fl']=s(i*1.9); q['x']=1.6*s(i*2.6); q['extra']=('dampf',(u-.5)/.42)
    return q
def obermotte(c,an,u,d,i):
    p=motte_pose(an,u,d,i); Lx=laune(p['L']); Id=i*.13; f=p['fl']; e=p['extra']; g=p['glut']; k=p['dick']
    FL,FD,FK=H('8f8794'),H('5f5868'),H('3a3444'); G=mix(M1,LICHTGELB,min(1,g*1.1)); G2=mix(M2,H('f0a83a'),min(1,g))
    c.y0=20; c.HH=110; c.bend=p['bend']; c.push(p['x'],52+p['y'],p['lean'],p['sx'],p['sy'])
    # Fluegel: unten zwei kleine, oben zwei grosse mit Augen, die mitgucken
    for q in(-1,1):
        z=1-.34*max(0,-f); c.push(q*12,26,q*(.10+.42*f)*-1,q*z,1)
        r=[0,5,11][d]
        c.shape(cat([(0,0),(22,-8),(48,-26),(66,-46),(72,-34),(66,-14),(46,2),(18,10)],7),FL,None,FD,(-2,3)); c.ell(50,-20,8.6,9.6,FK,.6,c.ink*.6); c.ell(50,-20,4,4.6,G,.6,0)
        c.shape(cat([(0,0),(20,34),(58,62),(98,72),(108,60),(104,42-r),(96-r,38),(100,24),(82,6),(46,-6),(14,-6)],7),FL,None,FD,(-3,4))
        c.shape(cat([(22,24),(56,50),(92,60),(96,52),(60,40),(26,16)],6),FK,0)
        c.ell(74,31,14.4,15.6,L1,0,c.ink*.8); c.ell(75,31,9.4,10.8,FK,0,0); c.ell(76,32,4.4,5.4,RED if d<2 else M2,0,0); c.ell(72.6,36,1.8,2.1,WHITE,0,0)
        [c.line(q3((18+j*9,2-j),(34+j*12,10+j*4),(52+j*13,12+j*8)),.9,FD) for j in range(3)]
        if d>=1: c.shape(cat([(99,50),(90,47),(93,41),(86,38),(100,33)],3),INK,0)
        if d>=2: flicken(c,46,24,7,6,.3,L2); c.ell(30,28,3.6,4.2,INK,0,0)
        c.pop()
    # Beinchen
    for q in(-1,1):
        fx=q*(15+8*p['liegt']*k)+2*p['bein']*q; fy=-44-3*p['bein']*q if not p['liegt'] else -28
        c.glied((q*9,-20),(q*16,-32),(fx,fy),3.4,3.0); c.shoe(fx,fy-3,(-.25 if not p['liegt'] else 1.1*q),8.6,M2,K1)
    # Bauch: dick, geringelt, leuchtet von dem, was sie gefressen hat
    c.push(0,-4,0,k,.6+.4*k); 
    if g>.5: c.ell(0,-10,37,33,LICHTHELL,0,0)
    c.shape(cat([(-22,10),(-29,-10),(-22,-30),(0,-39),(22,-30),(29,-10),(22,10),(0,18)],7),G,None,G2,(-3,4))
    for y in(3,-9,-21): c.line(q3((-26+abs(y+9)*.25,y),(0,y-7),(26-abs(y+9)*.25,y)),1.7,mix(FK,H('a8651c'),g))
    c.ell(-11,-6,4.6,8,LICHTHELL if g>.4 else L2,.35,0); c.pop()
    if d>=1: pflaster(c,13*k,-12,5.6,.4)
    # Pelzkragen
    zk=[(cos(a)*(27+4*(j%2)),20+sin(a)*(15+3.4*(j%2))) for j,a in enumerate(np.linspace(0,2*pi,30,endpoint=False))]
    c.shape(cat(zk,3),L1,None,L2,(-2,3)); [c.line(q3((x_,14),(x_-1,9),(x_-3,6)),.9,L2) for x_ in(-14,-4,8,18)]
    # Kopf mit Lampenschirm als Hut
    c.push(0,40+p['ky']*.4,p['kr'],1.12,1.12)
    for q in(-1,1): # Fuehler wie Federn
        A=q3((q*8,16),(q*20,44),(q*46,46+5*f),12); c.line(A,2.2+c.ink*.4,INK)
        for j in range(3,12): x_,y_=A[j]; c.line([(x_-q*3,y_+7-j*.25),(x_,y_),(x_-q*1,y_-7+j*.25)],1.2,FK)
    c.shape(cat([(-22,2),(-19,18),(0,25),(19,18),(23,2),(15,-11),(-13,-11)]),FL,None,FD,(-3,3)); c.shape(cat([(-15,-9),(-17,0),(0,4),(18,0),(16,-9),(0,-13)],6),L1,0)
    mund(c,2,-1.4,15,Lx,Id,((3,),(1,4))[d-1] if d else (),dick=1.2,beben=p['L'] in('brüll','schmerz'))
    for q in(-1,1): auge(c,2+q*9.4,11.6,8.6 if q<0 else 9.6,q,Lx,Id,FL,INK,1.15,d==2 and q>0,1.4)
    if d>=2: beule(c,-17,19,5,.7,u)
    c.push(0,21+p['ky'],p['sr'],1,1); an_l=g>.5 # der Schirm
    c.shape([(-24,0),(-13,24),(13,24),(24,0)],mix(L1,LICHTGELB,.5 if an_l else .15),None,mix(L2,H('e0a040'),.4),(-3,2)); c.shape(cat([(-25,-2),(-24,3),(0,.4),(24,3),(25,-2),(0,-5)],5),M2,c.ink*.7); c.shape([(-13,22),(-12,26),(12,26),(13,22)],M2,c.ink*.7)
    for x_ in(-20,-12,-4,4,12,20): c.line([(x_,-3),(x_,-8)],1.5,INK); c.ell(x_,-9,1.9,2.1,M1,0,c.ink*.4)
    c.line([(-9,3),(-5,22)],.8,L2); c.line([(9,3),(5,22)],.8,L2)
    if d>=1: flicken(c,8,12,5,4,.2,M1)
    if d>=2: c.shape(cat([(-23,2),(-17,9),(-14,4),(-9,12),(-7,2)],3),INK,0)
    c.pop(); c.pop()
    A=[c.welt(-22,22),c.welt(22,22)]; Hd=[c.welt(p['hl'][0],p['hl'][1]),c.welt(p['hr'][0],p['hr'][1])]; c.los()
    for j,q in((0,-1),(1,1)): c.arm(A[j],Hd[j],48,-q if Hd[j][1]<A[j][1]+16 else q,3.9); c.glove(Hd[j][0],Hd[j][1],9,atan2(Hd[j][1]-A[j][1],Hd[j][0]-A[j][0]),p['hm'])
    c.fest(); c.pop(); c.bend=0
    if e and e[0]=='sterne': schwindel(c,p['x'],146,46,10,e[1],5,8)
    if e and e[0]=='dampf': [dampf(c,p['x']+q*44,124,8,e[1]*2,q*1.0,.35,4) for q in(-1,1)]

# ================================================================ Der Kommissar
CB=dict(x=0,y=0,lean=0,bend=0,sx=1,sy=1,fl=(-14,0,0),fr=(15,0,0),lh=(56,58),lq=-.12,hand=(-44,34),hm='faust',L='boese',kopf=0,huty=0,hutr=0,bart=0,mantel=0,an=1,extra=None,buch=0,w=None)
def kommissar_pose(an,u,d,i):
    w=2*pi*u; P={**CB,'L':['ziel','boese','müde'][d]}
    if an=='laufen': # wichtiger Gang, Mantel schwingt, Lampe wippt
        a,b=lauf2(u,20,12); return {**P,'fl':a,'fr':b,'y':5*abs(s(w))-1,'x':2*s(w),'lean':-.05+.05*s(w),'sy':1+.05*cos(2*w),'sx':1-.04*cos(2*w),'kopf':-.06*s(w-.6),'hutr':.09*s(w-1.2),'mantel':7*s(w-.8),'bart':.16*s(2*w),'hand':(-44-6*s(w),30+4*cos(w)),'lh':(56+3*s(w),58+4*cos(2*w)),'lq':-.12+.07*s(w)}
    if an=='warten': b=s(w); return {**P,'sy':1+.04*b,'sx':1-.03*b,'bart':.2*s(2*w),'kopf':.05*b,'lh':(56,58+2*b),'lq':-.1+.1*s(w),'hand':(-20,86+2*b),'hm':'faust','mantel':2*b} # zwirbelt den Bart
    if an=='ausholen': z=1.3*s(i*2.4); return folge([(0,'weich',{}),(.25,'weich',{'sy':.9,'sx':1.07,'L':'ziel'}),(.7,'raus',{'bend':-.6,'lean':.12,'x':-10,'lh':(4,128),'lq':1.5,'hand':(-50,60),'L':'brüll','huty':6,'fr':(22,9,.5),'mantel':-8}),(1,'gleich',{'bend':-.62,'lean':.12,'x':-10+z,'lh':(2,130),'lq':1.55,'hand':(-50,62),'L':'brüll','huty':7,'fr':(22,9,.5),'mantel':-9})],u,P)
    if an=='angriff':
        S_={'bend':.62,'lean':-.2,'x':16,'sy':.9,'sx':1.12,'lh':(72,26),'lq':-.7,'hand':(-34,60),'L':'brüll','huty':22,'hutr':-.4,'mantel':12,'fl':(-24,2,-.4)}
        q=folge([(0,'gleich',S_),(.12,'zack',{**S_,'sy':.78,'sx':1.2,'huty':30}),(.38,'raus',{**S_,'huty':14}),(.65,'weich',{'L':'grins','huty':-2}),(1,'weich',{'L':'grins'})],u,P)
        if i==0: q['w']=(2.2,-.5)
        if i in(1,2,3): q['extra']=('platsch',i)
        return q
    if an=='getroffen': q=[1,.7,.3][i]; return {**P,'bend':-.6*q,'lean':.12*q,'sy':1-.15*q,'sx':1+.11*q,'hand':(-54,70),'hm':'offen','lh':(62,78),'lq':.5*q,'L':'schmerz','huty':14*q,'hutr':.4*q,'bart':.6*q}
    if an=='ko': # schreibt mit rauchendem Stift das Protokoll, schwitzt, Lampe steht am Boden
        return {**P,'buch':1,'an':0,'bend':.34+.04*s(w),'lean':-.02,'sy':.95+.03*s(2*w),'kopf':-.14+.05*s(w),'hand':(0,34+1.5*s(w)),'lh':(24+5*s(8*w),46+3*s(4*w+1)),'L':'ziel','bart':.18*s(4*w),'hutr':-.08,'extra':('schweiss',u)}
    if an=='auftritt': return folge([(0,'gleich',{'sy':.7,'sx':1.16,'L':'ziel','huty':-6,'an':0,'lh':(46,40)}),(.2,'raus',{'sy':1.1,'L':'ziel','an':0,'lh':(54,64)}),(.35,'gleich',{'L':'ziel','an':0,'lh':(56,66),'lq':-.05}),(.4,'zack',{'L':'brüll','an':1,'sy':1.12,'sx':.94,'lh':(66,72),'lq':-.05,'huty':14,'bart':.5}),(.75,'weich',{'L':'brüll','lh':(66,72),'lq':-.2,'hand':(-52,70),'hm':'offen'}),(1,'weich',{'L':'grins','hand':(-20,86)})],u,P)
    if an=='spott': b=abs(s(u*pi*4)); return {**P,'bend':-.3-.12*b,'sy':.96+.09*b,'sx':1.04-.06*b,'hand':(-26,30+3*b),'lh':(54,60+4*b),'L':'lach','bart':.4*b,'huty':5*b,'hutr':.1*s(u*pi*8)}
    q=folge([(0,'gleich',{'L':'schmerz','sy':.84,'sx':1.12}),(.25,'weich',{'L':'schreck','sy':1.12,'huty':16,'bart':.7}),(.45,'rein',{'L':'boese','sy':.72,'sx':1.2,'huty':-4}),(.55,'zack',{'L':'brüll','sy':1.14,'sx':.94,'huty':16,'hand':(-54,84),'lh':(66,90),'lq':.4,'bart':.6}),(.9,'weich',{'L':'brüll','huty':9,'hand':(-52,74),'lh':(64,80),'lq':.3}),(1,'weich',{'L':'boese'})],u,P)
    if .5<u<.92: q['x']=1.7*s(i*2.6); q['extra']=('dampf',(u-.5)/.42); q['fr']=(18,8*abs(s(i*1.1)),.2)
    return q
def handlampe(c,hx,hy,q,an,d):
    c.push(hx,hy,q); c.shape([(-15,-4),(-15,4),(6,5),(6,-5)],K2,None,K0); c.shape(cat([(2,-9),(2,9),(16,17),(26,20),(28,0),(26,-20),(16,-17)],5),M1,None,M2,(-1,4)); c.ell(27,0,6.6,20,LICHTGELB if an else L2,0,None,H('f0b83c') if an else M1,(-1,2))
    if an: c.ell(27.4,2,3,11,LICHTHELL,0,0); [c.line([(38,j*9),(50+3*(j%2),j*15)],2.0,LICHTGELB) for j in(-1,0,1)]
    c.line([(8,-10),(8,10)],1.1,M2)
    if d>=1: riss(c,[(24,16),(28,7),(25,1),(29,-6)],1)
    c.pop()
def kommissar(c,an,u,d,i):
    p=kommissar_pose(an,u,d,i); hip=24; Lx=laune(p['L']); c.y0=hip; c.HH=100; Id=i*.13; e=p['extra']; TM,TD,TH=H('6e675f'),H('4a443f'),H('8d857b')
    for n,q in((0,-1),(1,1)):
        f=p['fl' if n==0 else 'fr']; a=(p['x']*.6+q*11,hip+p['y']+4); b=(f[0]+q*2,f[1]+8); c.glied(a,((a[0]+b[0])/2+6+3*q,(a[1]+b[1])/2+2),b,5.4,4.8); c.shoe(b[0],f[1],f[2],11.5,K1,K0)
    c.bend=p['bend']; c.push(p['x'],hip+p['y'],p['lean'],p['sx'],p['sy']); m=p['mantel']; h=p['hand']
    def linke(): c.arm((-26,58),h,42,-1 if h[1]<80 else 1,6.4,TM); c.glove(h[0],h[1],10,atan2(h[1]-58,h[0]+26),p['hm'])
    vorn=p['buch'] or h[0]>-32
    if not vorn: linke()
    # Trenchcoat: breite Schultern, Guertel, Saum schwingt
    c.shape(cat([(-31+m*.3,30),(-40+m,-6),(-30+m*.8,-10),(-12+m*.6,-6),(4+m*.6,-10),(20+m*.8,-6),(40+m,-9),(34+m*.3,30),(38,52),(26,70),(0,75),(-25,70),(-37,52)],7),TM,None,TD,(-5,6))
    c.line(q3((3,70),(1,34),(5+m*.6,-8)),1.4,TD); c.shape(cat([(-34,31),(-34,23),(0,19),(35,23),(35,31),(0,27)],5),TD,c.ink*.8); c.shape([(-6,19),(-6,30),(8,30),(8,19)],L2,c.ink*.7); c.shape([(-2.6,22),(-2.6,27),(4.6,27),(4.6,22)],TD,0)
    for x_,y_ in((-11,52),(-11,40),(16,52),(16,40)): c.ell(x_,y_,2.6,2.8,TD,0,c.ink*.5)
    c.shape(cat([(-22,71),(-30,58),(-14,50),(2,64)],4),TH,None,TD,(-1,2)); c.shape(cat([(22,71),(31,58),(16,50),(2,64)],4),TH,None,TD,(-1,2)); c.shape([(-5,68),(3,60),(9,68),(5,46),(2,42),(-1,46)],K1,c.ink*.6)
    c.shape(star(-19,40,8,3.6,5,.3),LICHTGELB,c.ink*.8,H('d89a30'),(-.8,1)) # Marke
    if d>=1: flicken(c,22,8,7,6,.2,M1); pflaster(c,-22,12,5,.5)
    if d>=2: c.shape(cat([(-38+m,-5),(-31+m*.9,8),(-27+m*.8,-3),(-21+m*.7,6),(-17+m*.7,-6)],3),K0,0); flicken(c,-6,8,6,5,-.2,L2)
    # Kopf: Bulldoggenkinn, Schnauzer, kleine Augen unterm Hut
    c.push(2,86+p['huty']*.12,p['kopf'],1.26,1.26); c.shape(cat([(-23,-8),(-21,10),(0,18),(21,11),(26,-6),(20,-19),(2,-23),(-17,-19)]),L1,None,L2,(-3,3.4)); c.ell(-22,0,5,7,L1,.1,None,L2); c.line(q3((-12,-17),(2,-21),(16,-16)),1,L2)
    mund(c,6,-12.6,12,Lx,Id,((3,),(1,4))[d-1] if d else (),dick=1.1,beben=p['L'] in('brüll','schmerz'))
    for q in(-1,1): auge(c,5+q*8.2,6.8,7 if q<0 else 7.8,q,Lx,Id,L1,INK,1.15,d==2 and q>0)
    b=p['bart']
    for q in(-1,1): c.push(6,-5.4,q*b,q*.82,.72); c.shape(cat([(0,3.4),(9,4.6),(19,1),(26,6),(29,11),(28,1),(20,-6),(9,-6.4),(0,-2.6)],6),M2,None,K2,(-.8,1)); c.line(q3((5,1),(13,1),(21,-2)),.9,M1); c.pop()
    c.ell(7,1.6,6.2,5,M1,0,None,M2,(-1,1.4)); c.ell(9,3.4,1.7,1.2,WHITE,0,0)
    if d>=1: beule(c,-18,11,5,.8,u)
    c.push(1,12.6+p['huty'],-.05+p['hutr'],1,1); ein=[0,3,7][d]
    c.shape(cat([(-19,0),(-20,17),(-12,27-ein),(0,22-ein*1.4),(12,28-ein*.5),(20,17),(19,0)],6),TM,None,TD,(-3,3)); c.shape(cat([(-20,1),(-20,8),(0,6),(20,8),(20,1),(0,0)],5),K1,c.ink*.6); c.shape(cat([(-34,1),(-22,5),(0,2.4),(22,5),(36,-2),(22,-5.4),(0,-4.4),(-23,-4)],7),TM,None,TD,(0,1.8)); c.line(q3((-8,24-ein),(-2,17),(-1,11)),1.1,TD)
    if d>=2: c.ell(10,16,2.4,2.8,WHITE,0,c.ink*.5)
    c.pop(); c.pop()
    A=c.welt(29,58); h2=c.welt(*p['lh']); hx,hy=h2; q=p['lq']
    if p['buch']: # Notizbuch in der einen, Stift in der anderen Hand
        bx,by=c.welt(12,30); linke(); c.los(); c.push(bx,by,.12); c.shape([(-17,-3),(-15,19),(17,21),(19,-1)],WHITE,None,L2,(-1,2)); c.shape([(-18,-5),(-17,-1),(20,1),(20,-3)],K1,c.ink*.5); [c.line([(-11,14-j*4.6),(-11+(24 if j<int(3*u)+1 else 8),15-j*4.6)],1,K2) for j in range(3)]; c.pop()
        c.arm(A,h2,42,-1,6.4,TM); c.push(hx,hy,2.3); c.shape([(-14,-2),(-14,2),(8,2),(13,0),(8,-2)],LICHTGELB,c.ink*.7); c.pop(); c.glove(hx,hy,9,2.4,'faust'); c.fest(); handlampe_boden=(c.welt(66,-22+0)); c.los(); handlampe(c,handlampe_boden[0]+8,14,.25,0,d); c.fest()
    else:
        c.los()
        if p['w']: wisch(c,A[0]-4,A[1],44,sqrt((hx-A[0])**2+(hy-A[1])**2)+40,p['w'][0],p['w'][1],LICHTHELL,LICHTGELB,6)
        handlampe(c,hx,hy,q,p['an'],d); c.arm(A,h2,42,-1 if hx>A[0]-20 else 1,6.4,TM); c.glove(hx,hy,10.4,q,'faust'); c.fest()
        if vorn: linke()
    c.pop(); c.bend=0
    if e and e[0]=='platsch': striche(c,hx+22,3,14+7*e[1],42+8*e[1],7,.2,pi-.2,1.7)
    if e and e[0]=='schweiss': [tropfen(c,p['x']-38+k_*42,150-((u*2+k_*.35)%1)*26,3.4) for k_ in(0,1,2)]
    if e and e[0]=='dampf': [dampf(c,p['x']+4+q_*36,134,8,e[1]*2,q_*1.0,.35,4) for q_ in(-1,1)]

BOSSE={
 'boss-krimi-obermotte':dict(f=obermotte,w=400,h=330,ox=200,oy=275,ink=2,an=an_(**STD)+[sl('sturz',8,24),KO]),
 'boss-krimi-kommissar':dict(f=kommissar,w=400,h=310,ox=180,oy=262,ink=2,an=an_(**STD)+[KO]),
 'boss-umruehrer':dict(f=koch,w=400,h=310,ox=180,oy=255,ink=2,an=an_(**STD)+[sl('sturm',8,24),KO]),
 'boss-deckel':dict(f=deckel,w=290,h=280,ox=145,oy=240,ink=2,an=an_(0,0,**STD)+[sl('flug',4,12),KO]),
 'boss-deckel-sitz':dict(f=sitz,w=310,h=260,ox=155,oy=175,ink=2,an=an_(laufen=0,spott=22,wut=22)),
 'boss-deckel-benommen':dict(f=ruecken,w=260,h=210,ox=130,oy=170,ink=2,an=an_(0,0,0,16)),
 'boss-western-duellant':dict(f=duell,w=400,h=330,ox=170,oy=280,ink=2,an=an_(angriff=18,**STD)+[sl('duell',12,18),sl('liegt',16,14,1),KO]),
 'boss-western-abkuppler':dict(f=abkuppler,w=380,h=310,ox=190,oy=260,ink=2,an=an_(**STD)+[sl('zieht',16,16),sl('benommen',16,16,1),KO]),
 'boss-western-gegenzug':dict(f=gegenzug,w=430,h=310,ox=220,oy=260,ink=2,an=an_(**STD)+[sl('flug',4,16),KO]),
 'boss-krimi-schattenmann':dict(f=schattenmann,w=410,h=320,ox=190,oy=270,ink=2,an=an_(**STD)+[sl('greift',16,20),sl('geblendet',16,18),KO]),
 'boss-feinschmecker':dict(f=fein,w=380,h=310,ox=170,oy=270,ink=2,an=an_(angriff=20,**STD)+[sl('satt',24,16),sl('schluerft',8,18),KO]),
}

def bogen(name,out,wahl=None,d=None,je=8):
    b=BOSSE[name]; R=[]
    with Pool(4) as p:
        for a in b['an']:
            if wahl and a['p'] not in wahl: continue
            for q in ([d] if d is not None else range(a['st'])) if a['st']>1 else [2 if a['p']=='ko' else 0 if a['p'] in('auftritt','spott') else 1]:
                I=sorted({int(round(x)) for x in np.linspace(0,a['n']-1,min(je,a['n']))}); R.append(p.starmap(bild,[(b,a,i,q) for i in I]))
    W,Hh=R[0][0].size; o=Image.new('RGBA',(W*max(map(len,R)),Hh*len(R)),(196,186,158,255))
    for y,r in enumerate(R):
        for x,q in enumerate(r): o.alpha_composite(q,(x*W,y*Hh))
    o=o.convert('RGB'); k=min(1,2000/o.width); o.resize((int(o.width*k),int(o.height*k)),Image.LANCZOS).save(out)
def portraet(name,ziel):
    # kleines Standbild fuers Rezeptbuch, damit das Kino nicht das ganze Bossblatt laedt
    b=BOSSE[name]; w=next(a for a in b['an'] if a['p']=='warten'); q=bild(b,w,0,0); q=q.crop(q.getbbox()); k=min(1,300/max(q.size)); q=q.convert('RGBa').resize((round(q.width*k),round(q.height*k)),Image.LANCZOS).convert('RGBA'); o=Image.new('RGBA',(q.width+4,q.height+4)); o.paste(q,(2,2)); o.save(f'{ziel}/kino/{name}.png',optimize=True)
def packe(name,ziel):
    # alle Bilder eng in eine Datei, dazu SpriteFrames. Die Stufen heissen laufen, laufen-2, laufen-3
    b=BOSSE[name]; J=[(b,a,i,d if a['st']>1 else dict(ko=2,wut=1,benommen=1,satt=1,liegt=1).get(a['p'],0)) for a in b['an'] for d in range(a['st']) for i in range(a['n'])]
    with Pool(4) as p: A=p.starmap(bild,J,4)
    W,Hh=A[0].size; bb=[a.getbbox() for a in A]; R=[None]*len(A); x=y=h=0; Bw=4096 if len(A)>60 else 2048
    for k,(a,q) in enumerate(zip(A,bb)):
        if q[0]==0 or q[1]==0 or q[2]==W or q[3]==Hh: print('Rand',name,J[k][1]['p'],J[k][2],J[k][3])
    for k in sorted(range(len(A)),key=lambda k:-(bb[k][3]-bb[k][1])):
        w_,h_=bb[k][2]-bb[k][0]+4,bb[k][3]-bb[k][1]+4
        if x+w_>Bw: x=0; y+=h; h=0
        R[k]=(x+2,y+2); x+=w_; h=max(h,h_)
    o=Image.new('RGBA',(Bw,(y+h+3)//4*4))
    for a,q,r in zip(A,bb,R): o.paste(a.crop(q),r)
    import imagequant; o=imagequant.quantize_pil_image(o,dithering_level=0,max_colors=256,min_quality=0,max_quality=100); o.save(f'{ziel}/figuren/{name}.png',optimize=True)
    L=['[gd_resource type="SpriteFrames" format=3]','',f'[ext_resource type="Texture2D" path="{name}.png" id="1"]','']
    for k,(q,r) in enumerate(zip(bb,R)): w_,h_=q[2]-q[0],q[3]-q[1]; L+=[f'[sub_resource type="AtlasTexture" id="b{k}"]','atlas = ExtResource("1")',f'region = Rect2({r[0]}, {r[1]}, {w_}, {h_})',f'margin = Rect2({q[0]}, {q[1]}, {W-w_}, {Hh-h_})','']
    k=0; an=[]
    for a in b['an']:
        for d in range(a['st']):
            fr=', '.join('{"duration": 1.0, "texture": SubResource("b%d")}'%(k+i) for i in range(a['n'])); k+=a['n']
            an.append('{"frames": [%s], "loop": %s, "name": &"%s", "speed": %.1f}'%(fr,str(a['loop']).lower(),a['p']+('-%d'%(d+1) if d else ''),a['fps']))
    L+=['[resource]','animations = ['+', '.join(an)+']','']; open(f'{ziel}/figuren/{name}.tres','w').write('\n'.join(L))
    print(name,len(A),'Bilder',o.size,os.path.getsize(f'{ziel}/figuren/{name}.png')//1024,'KB'); return W,Hh,b['ox']*PX,b['oy']*PX,o.size[0]*o.size[1]*4//1024
# So breit und hoch ist die Figur selbst (Bildpunkte), der Rahmen ist wegen der Wischbilder viel groesser
KERN={'boss-krimi-obermotte':(330,300,1.12),'boss-krimi-kommissar':(240,330,1.12),'boss-umruehrer':(300,320,1.2),'boss-deckel':(300,240,1),'boss-deckel-sitz':(300,150,1),'boss-deckel-benommen':(300,170,1),'boss-feinschmecker':(300,330,1.02),'boss-western-duellant':(210,390,1.1),'boss-western-abkuppler':(320,300,1.1),'boss-western-gegenzug':(420,300,1.12),'boss-krimi-schattenmann':(330,310,1.12)}
def haupt(): # auch von zwischenbosse.py benutzt
    if sys.argv[1]=='packen': # python3 bosse.py packen <Ordner stil> [Namen]
        ziel=sys.argv[2]; U=json.load(open(ziel+'/uebersicht.json'))
        for n in sys.argv[3:] or list(BOSSE):
            if n not in('boss-deckel-sitz','boss-deckel-benommen'): portraet(n,ziel)
            W,Hh,ox,oy,kb=packe(n,ziel); e=U.setdefault('figuren/'+n,{}); e.update(bild=[W,Hh],fuss=[ox,oy],speicher_kb=kb,breit=int(KERN[n][0]*PX/2),hoch=int(KERN[n][1]*PX/2),faktor=round(KERN[n][2]*2/PX,4)); json.dump(U,open(ziel+'/uebersicht.json','w'),indent=1,ensure_ascii=False)
    if sys.argv[1]=='bogen': bogen(sys.argv[2],sys.argv[3],sys.argv[4].split(',') if len(sys.argv)>4 and sys.argv[4] else None,int(sys.argv[5]) if len(sys.argv)>5 else None)
if __name__=='__main__': haupt()

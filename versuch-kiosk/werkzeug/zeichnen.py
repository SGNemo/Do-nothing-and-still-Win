#!/usr/bin/env python3
"""Zeichnet alle Bilder des Versuchs: Zombie-Umrisse, den Typen, Mäher, Bäume, Autos, Laternen."""
import cairo, math, numpy as np, os, random
from scipy import ndimage as nd
from PIL import Image
AUS=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','bild')
S=4
def flaeche(w,h,s=S):
    f=cairo.ImageSurface(cairo.FORMAT_ARGB32,w*s,h*s); c=cairo.Context(f); c.scale(s,s)
    c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND); return f,c
def feld(f):
    a=np.ndarray((f.get_height(),f.get_width(),4),np.uint8,f.get_data()).astype(float)/255
    al=a[...,3:4]; rgb=np.where(al>0,a[...,:3]/np.maximum(al,1e-6),0)[...,::-1]
    return np.concatenate([rgb,al],-1)
def klein(a,s=S):
    h,w,k=a.shape; pre=a.copy(); pre[...,:3]*=pre[...,3:4]
    p=pre.reshape(h//s,s,w//s,s,k).mean((1,3)); p[...,:3]/=np.maximum(p[...,3:4],1e-6); return p
def speichern(a,n): Image.fromarray((np.clip(a,0,1)*255+.5).astype(np.uint8)).save(os.path.join(AUS,n))
def glied(c,pts,w0,w1=None):
    w1=w1 or w0; n=14
    for (x0,y0),(x1,y1) in zip(pts,pts[1:]):
        for i in range(n+1):
            t=i/n; c.arc(x0+(x1-x0)*t,y0+(y1-y0)*t,(w0+(w1-w0)*t)/2,0,7); c.fill()
        w0,w1=w1,w1*.85
def bein(hx,hy,fx,fy,l,vor=1):
    dx,dy=fx-hx,fy-hy; d=min(math.hypot(dx,dy),2*l-.01); a=math.atan2(dy,dx); b=math.acos(d/(2*l))
    return hx+l*math.cos(a-b*vor),hy+l*math.sin(a-b*vor)

# ---------- Zombies ----------
Z=[dict(h=74,b=21,kopf=12.5,lean=9,arm='haengt',hut='schlips'),
   dict(h=78,b=20,kopf=12,lean=5,arm='vor',hut='kappe'),
   dict(h=70,b=40,kopf=12.5,lean=5,arm='kurz',hut='dutt'),
   dict(h=96,b=16,kopf=11,lean=15,arm='lang',hut='haare'),
   dict(h=104,b=54,kopf=14,lean=16,arm='gorilla',hut='horn')]
def zombie(z,ph,breit=0):
    f,c=flaeche(128,128,6); g,e=flaeche(128,128,6); c.set_source_rgb(1,1,1); e.set_source_rgb(1,1,1)
    s=math.sin(ph); bob=abs(math.cos(ph))*2.2; B=z['b']; H=z['h']; boden=121
    hy=boden-H*.42+bob*.6; hx=60-z['lean']*.25
    sx=hx+z['lean']+s*1.5; sy=boden-H*.80+bob
    l=(boden-hy)*.56; w=max(8,B*.34)
    for v in(1,-1):
        fx=hx+v*s*H*.17+2; fy=boden-3-max(0,v*math.cos(ph))*7
        kx,ky=bein(hx+v*B*.12,hy,fx,fy,l); glied(c,[(hx+v*B*.12,hy),(kx,ky),(fx,fy)],w,w*.8)
        c.save(); c.translate(fx+4,fy+1); c.scale(8+B*.05,3.6); c.arc(0,0,1,0,7); c.restore(); c.fill()
    # Rumpf
    c.new_path(); c.move_to(sx-B*.5,sy+4); c.curve_to(sx-B*.4,sy-7,sx+B*.35,sy-7,sx+B*.5,sy+4)
    dick=.75 if z['arm']=='kurz' else .45
    c.curve_to(sx+B*dick+2,(sy+hy)/2,hx+B*(dick+.05),hy-4,hx+B*.42,hy+7)
    c.line_to(hx+B*.15,hy+3); c.line_to(hx-B*.05,hy+9); c.line_to(hx-B*.3,hy+4); c.line_to(hx-B*.48,hy+8)
    c.curve_to(hx-B*.55,hy-6,sx-B*.62,(sy+hy)/2,sx-B*.5,sy+4); c.fill()
    # Arme
    sw=math.sin(ph+.6)*3; aw=max(6.5,B*.24)
    A={'haengt':[((-4,2),(4,15),(10,29)),((3,2),(16,10),(29,7))],
       'vor':[((0,2),(16,3),(33,-2)),((-2,4),(15,9),(31,8))],
       'kurz':[((8,4),(24,10),(33,4)),((-6,4),(8,18),(20,24))],
       'lang':[((0,2),(9,24),(22,44)),((-3,2),(17,14),(35,22))],
       'gorilla':[((-16,6),(-6,34),(6,58)),((16,6),(37,28),(38,58))]}[z['arm']]
    for i,(p,q,r) in enumerate(A):
        k=sw*(1 if i else -1); pts=[(sx+p[0],sy+p[1]),(sx+q[0],sy+q[1]+k*.4),(sx+r[0]+k*.4,sy+r[1]+k)]
        glied(c,pts,aw,aw*.8); x,y=pts[2]
        for d in(-.7,0,.7):
            c.set_line_width(2.6); a=math.atan2(pts[2][1]-pts[1][1],pts[2][0]-pts[1][0])+d; c.move_to(x,y); c.line_to(x+math.cos(a)*7,y+math.sin(a)*7); c.stroke()
    # Kopf
    k=z['kopf']; kx=sx+k*.55; ky=sy-k*.95+math.sin(ph*2)*1.0
    c.save(); c.translate(kx,ky); c.rotate(.18+s*.06); c.save(); c.scale(k,k*1.05); c.arc(0,0,1,0,7); c.restore(); c.fill()
    c.rectangle(-k*.1,k*.35,k*.95,k*.75); c.fill(); c.set_line_width(3)
    h=z['hut']
    if h=='kappe':
        c.arc(-k*.1,-k*.25,k*1.02,math.pi,0); c.fill(); c.rectangle(-k*1.9,-k*.45,k*1.3,3.4); c.fill()
    if h=='dutt': c.arc(-k*.75,-k*1.05,k*.55,0,7); c.fill()
    if h=='haare':
        for a in(-2.7,-2.2,-1.8,-1.4): c.move_to(0,-k*.5); c.line_to(math.cos(a)*k*1.6,math.sin(a)*k*1.55); c.stroke()
    if h=='horn':
        c.arc(-k*.5,-k*.2,k*.8,0,7); c.fill()
    if h=='schlips':
        for a in(-2.9,-2.5): c.move_to(0,-k*.4); c.line_to(math.cos(a)*k*1.45,math.sin(a)*k*1.4); c.stroke()
    m=c.get_matrix(); c.restore()
    if h=='schlips':
        c.move_to(sx+B*.35,sy+2); c.curve_to(sx+B*.7,sy+8,sx+B*.8,sy+14,sx+B*1.0+s*2,sy+20); c.set_line_width(5); c.stroke()
    e.set_matrix(m)
    for x,r in((k*.18,k*.22),(k*.72,k*.18)): e.arc(x,-k*.08,r,0,7); e.fill()
    A_=feld(f)[...,3]; E_=feld(g)[...,3]
    d=nd.distance_transform_edt(A_>.5); D=8*6; t=np.clip(d/D,0,1); hh=np.sqrt(1-(1-t)**2)*D
    hh=nd.gaussian_filter(hh,6.0); gy,gx=np.gradient(hh); n=np.sqrt(gx**2+gy**2+.35)
    return klein(np.stack([.5-gx/n*.5,.5-gy/n*.5,E_,A_],-1),3)
def zombies():
    speichern(np.concatenate([np.concatenate([zombie(z,i/8*2*math.pi) for i in range(8)],1) for z in Z],0),'zombies.png')

# ---------- Der Typ ----------
OUT=(.055,.06,.13)
def col(c,f): c.set_source_rgb(*f)
def form(c,f,lw=5):
    p=c.copy_path(); col(c,OUT); c.set_line_width(lw*2); c.stroke(); c.append_path(p); col(c,f); c.fill()
def strich(c,pts,w,f,lw=4.5):
    for ww,ff in((w+lw*2,OUT),(w,f)):
        col(c,ff); c.set_line_width(ww); c.move_to(*pts[0])
        if len(pts)==3: c.curve_to(*pts[0],*pts[1],*pts[2]) if False else (c.line_to(*pts[1]),c.line_to(*pts[2]))
        else: c.line_to(*pts[1])
        c.stroke()
GELB=(1.0,.72,.16); GELBD=(.86,.52,.08); JEANS=(.20,.33,.62); JEANSD=(.14,.23,.46); HAUT=(1.0,.80,.66); HAUTD=(.88,.62,.50); HAAR=(.34,.16,.12); WEISS=(.97,.96,.92); ROT=(.92,.25,.27)
def typ(ph,zustand):
    f,c=flaeche(256,256,3); s=math.sin(ph); bob=abs(math.cos(ph))*4; boden=240
    hx,hy=122,172+bob*.7
    def einbein(v,fa):
        p=ph if v>0 else ph+math.pi; sn=math.sin(p); auf=max(0,math.cos(p))
        fx=hx+sn*32; fy=boden-9-auf*13; kx,ky=bein(hx,hy,fx,fy,33)
        strich(c,[(hx,hy),(kx,ky),(fx,fy)],21,fa)
        c.save(); c.translate(fx,fy); c.rotate(-.45*max(0,sn)*(1-auf)+.5*max(0,-sn)*(auf*.8+.3)); c.new_path(); c.move_to(-11,8); c.line_to(-11,-6); c.curve_to(0,-10,8,-4,22,0); c.curve_to(27,3,26,9,24,9); c.close_path(); form(c,WEISS,4.5)
        col(c,ROT); c.rectangle(-10,4.5,34,4); c.fill(); c.restore()
    einbein(-1,JEANSD)
    sy=112+bob; sx=122
    # Kaffeearm hinten (Schluck: Becher am Mund)
    hebe=zustand==1
    hand=(178,99+bob) if hebe else (188,160+bob*1.3+s*1.5)
    ell=(158,142+bob) if hebe else (150,166+bob)
    strich(c,[(sx+6,sy+8),ell,hand],19,GELBD)
    c.save(); c.translate(hand[0]+3,hand[1]-6); c.rotate(-.95 if hebe else .04+s*.03)
    c.new_path(); c.move_to(-10,-20); c.line_to(10,-20); c.line_to(7.5,14); c.line_to(-7.5,14); c.close_path(); form(c,WEISS,4)
    col(c,(.55,.33,.20)); c.move_to(-9.2,-9); c.line_to(9.2,-9); c.line_to(8.2,4); c.line_to(-8.2,4); c.close_path(); c.fill()
    c.rectangle(-11.5,-25,23,6); form(c,(.25,.22,.28),3.2); c.restore()
    c.new_path(); c.arc(hand[0]-3,hand[1]-1,7.5,0,7); form(c,HAUTD,3.5)
    einbein(1,JEANS)
    # Hoodie
    c.new_path(); c.move_to(100,sy+2); c.curve_to(104,sy-12,140,sy-12,146,sy+2); c.curve_to(152,sy+30,148,hy-10,147,hy+9); c.curve_to(135,hy+14,108,hy+14,98,hy+9); c.curve_to(94,hy-20,95,sy+20,100,sy+2); c.close_path(); form(c,GELB)
    col(c,GELBD); c.move_to(99,sy+22); c.curve_to(97,hy-20,98,hy-6,99,hy+8); c.curve_to(106,hy+11,112,hy+12,116,hy+12); c.curve_to(106,hy-10,104,sy+34,108,sy+8); c.close_path(); c.fill()
    c.set_line_width(3); c.move_to(100,hy+2); c.curve_to(112,hy+6,134,hy+6,146,hy+2); c.stroke()
    # Kapuze im Nacken
    c.new_path(); c.save(); c.translate(107,sy-7); c.scale(20,13); c.arc(0,0,1,0,7); c.restore(); form(c,GELBD)
    # Kopf
    c.save(); c.translate(128,71+bob*1.15); c.rotate(-.10 if hebe else .13+.02*s)
    c.new_path(); c.move_to(-31,-6); c.curve_to(-33,-46,32,-48,34,-8); c.curve_to(36,2,37,8,34,18); c.curve_to(26,37,-8,38,-20,26); c.curve_to(-30,18,-31,8,-31,-6); c.close_path(); form(c,HAUT)
    # Haare
    c.new_path(); c.move_to(-35,8); c.curve_to(-46,-34,-24,-52,4,-51); c.curve_to(12,-60,20,-56,16,-50); c.curve_to(36,-48,42,-26,37,-13); c.curve_to(28,-20,22,-26,8,-25); c.curve_to(-2,-21,-8,-14,-11,-6); c.curve_to(-14,6,-16,18,-22,24); c.curve_to(-30,22,-34,16,-35,8); c.close_path(); form(c,HAAR)
    # Auge: halb zu, gelangweilt
    for x in(10,28):
        c.new_path(); c.save(); c.translate(x,3); c.scale(6.5 if x<20 else 5.2,7.5); c.arc(0,0,1,0,7); c.restore(); col(c,(1,1,1)); c.fill()
        c.arc(x+2,6,3.1,0,7); col(c,OUT); c.fill()
        c.rectangle(x-8,-6,15.5,8.5); col(c,HAUTD); c.fill(); c.set_line_width(3); col(c,OUT); c.move_to(x-7.5,2.8); c.line_to(x+7,2.8); c.stroke()
    c.set_line_width(3.2); col(c,HAAR); c.move_to(4,-10); c.line_to(16,-9); c.move_to(24,-9); c.line_to(33,-10); c.stroke()
    c.set_line_width(3); col(c,OUT); c.move_to(20,8); c.curve_to(25,14,25,15,19,15); c.stroke()
    c.move_to(12,23); c.line_to(25,22); c.stroke()
    # Kopfhörer
    c.set_line_width(12); col(c,OUT); c.arc(-2,-6,43,math.pi*1.06,math.pi*1.62); c.stroke(); c.set_line_width(5); col(c,ROT); c.arc(-2,-6,43,math.pi*1.06,math.pi*1.62); c.stroke()
    c.new_path(); c.save(); c.translate(-20,3); c.scale(11,15); c.arc(0,0,1,0,7); c.restore(); form(c,ROT,4.5)
    c.save(); c.translate(-20,3); c.scale(5,8); c.arc(0,0,1,0,7); c.restore(); col(c,(.65,.12,.18)); c.fill()
    c.restore()
    # Handyarm vorn
    hx2,hy2=166,140+bob*1.1
    strich(c,[(113,sy+12),(118,154+bob),(hx2-4,hy2+4)],20,GELB)
    c.save(); c.translate(hx2+5,hy2-9); c.rotate(-.42); c.rectangle(-5.5,-17,11,32); form(c,(.13,.14,.22),4); col(c,(.62,.95,1)); c.rectangle(-7.5,-15,4,27); c.fill(); c.restore()
    c.new_path(); c.arc(hx2,hy2+1,8,0,7); form(c,HAUT,3.5)
    return klein(feld(f),3)
def der_typ():
    speichern(np.concatenate([np.concatenate([typ(i/12*2*math.pi,z) for i in range(12)],1) for z in(0,1)],0),'typ.png')

# ---------- Kleinkram ----------
def maeher():
    f,c=flaeche(128,128); c.translate(64,68)
    c.save(); c.scale(1,.72); c.arc(0,0,42,0,7); c.restore(); form(c,(.16,.20,.24),4)
    c.new_path(); c.save(); c.translate(0,-9); c.scale(36,25); c.arc(0,0,1,0,7); c.restore(); form(c,(.36,.86,.36),4)
    c.new_path(); c.save(); c.translate(-7,-16); c.scale(18,9); c.arc(0,0,1,0,7); c.restore(); col(c,(.66,1,.60)); c.fill()
    col(c,OUT); c.arc(14,-10,4.5,0,7); c.fill(); c.arc(27,-8,4,0,7); c.fill(); c.set_line_width(3); c.move_to(15,3); c.line_to(27,3); c.stroke()
    speichern(klein(feld(f)),'maeher.png')
def baeume():
    random.seed(5); t=[]
    for k in range(4):
        f,c=flaeche(256,320); c.set_source_rgb(1,1,1); bx=128; glied(c,[(bx,312),(bx+4,220),(bx-3,150)],17,11)
        for a in(-.9,-.3,.4,1.0): glied(c,[(bx,200),(bx+math.sin(a)*60,200-math.cos(a)*70)],9,4)
        for i in range(34):
            a=random.random()*7; r=random.random()**.6
            c.arc(bx+math.cos(a)*r*82,112+math.sin(a)*r*70,random.uniform(16,31),0,7); c.fill()
        A_=feld(f)[...,3]; d=nd.distance_transform_edt(A_>.5); r=nd.gaussian_filter(np.random.default_rng(k).random(A_.shape),22); r=(r-r.min())/(np.ptp(r))
        hh=np.minimum(d,60)+r*110; hh=nd.gaussian_filter(hh,5); gy,gx=np.gradient(hh); n=np.sqrt(gx**2+gy**2+.8)
        t.append(klein(np.stack([.5-gx/n*.5,.5-gy/n*.5,A_*0,A_],-1)))
    speichern(np.concatenate(t,1),'baeume.png')
def autos():
    t=[]
    for f1,f2 in(((.30,.36,.56),(.22,.27,.44)),((.50,.27,.36),(.38,.19,.28)),((.27,.44,.46),(.19,.33,.36))):
        f,c=flaeche(256,160)
        for x in(62,196): c.new_path(); c.arc(x,130,18,0,7); form(c,(.10,.11,.19),4); c.arc(x,130,8,0,7); col(c,(.36,.38,.50)); c.fill()
        c.new_path(); c.move_to(18,126); c.curve_to(12,92,22,88,52,82); c.curve_to(70,48,84,42,122,42); c.curve_to(164,42,174,54,190,80); c.curve_to(232,84,242,92,240,126); c.close_path(); form(c,f1,4)
        c.new_path(); c.move_to(18,126); c.curve_to(16,112,16,108,20,104); c.line_to(240,104); c.line_to(240,126); c.close_path(); col(c,f2); c.fill()
        for p in([(66,80),(82,54),(118,53),(118,80)],[(127,80),(127,53),(156,55),(176,80)]):
            c.new_path(); c.move_to(*p[0]); [c.line_to(*q) for q in p[1:]]; c.close_path(); col(c,(.10,.13,.25)); c.fill()
        col(c,(1,.9,.6)); c.rectangle(230,94,9,9); c.fill(); col(c,(.9,.2,.2)); c.rectangle(18,94,7,10); c.fill()
        for x in(62,196): c.new_path(); c.arc(x,130,17,0,7); col(c,(.10,.11,.19)); c.fill(); c.arc(x,130,8,0,7); col(c,(.36,.38,.50)); c.fill()
        t.append(klein(feld(f)))
    speichern(np.concatenate(t,1),'autos.png')
def laterne():
    f,c=flaeche(128,320); col(c,OUT); c.set_line_width(9); c.move_to(40,312); c.line_to(40,60); c.curve_to(40,24,60,20,88,24); c.stroke()
    c.set_line_width(3.4); col(c,(.30,.35,.52)); c.move_to(38,310); c.line_to(38,60); c.curve_to(39,26,60,20,88,23); c.stroke()
    c.rectangle(74,22,32,8); form(c,(.30,.35,.52),3); c.new_path(); c.save(); c.translate(90,32); c.scale(13,6); c.arc(0,0,1,0,3.15); c.restore(); col(c,(1,.93,.70)); c.fill()
    speichern(klein(feld(f)),'laterne.png')
def zeichen():
    """Fünf Zeichen fürs Handy, dazu Kiosk und Kaffeebecher."""
    F=[(.35,.80,1.0),(1.0,.62,.16),(1.0,.36,.72),(.42,.92,.40),(1.0,.92,.55)]; t=[]
    for k in range(5):
        f,c=flaeche(128,128); c.translate(64,64)
        if k==0:
            c.move_to(12,-50); c.line_to(-30,8); c.line_to(-4,8); c.line_to(-14,50); c.line_to(32,-14); c.line_to(6,-14); c.line_to(26,-50); c.close_path(); form(c,F[0],5)
        if k==1:
            c.save(); c.rotate(.6); c.set_line_width(12); col(c,OUT); c.move_to(0,10); c.line_to(0,54); c.stroke(); c.set_line_width(5); col(c,(.85,.65,.42)); c.move_to(0,10); c.line_to(0,53); c.stroke()
            c.rectangle(-15,-26,30,46); form(c,F[1],5); col(c,(1,.95,.85)); c.rectangle(-15,-10,30,9); c.fill(); c.rectangle(-15,6,30,9); c.fill()
            c.new_path(); c.move_to(-21,-26); c.line_to(0,-56); c.line_to(21,-26); c.close_path(); form(c,ROT,5); c.restore()
        if k==2:
            c.set_line_width(20); col(c,OUT); c.arc(0,6,38,math.pi,0); c.stroke(); c.set_line_width(10); col(c,F[2]); c.arc(0,6,38,math.pi,0); c.stroke()
            for x in(-38,38): c.new_path(); c.save(); c.translate(x,20); c.scale(14,23); c.arc(0,0,1,0,7); c.restore(); form(c,F[2],5)
        if k==3:
            c.save(); c.scale(1.12,1.12); c.save(); c.scale(1,.72); c.arc(0,9,42,0,7); c.restore(); form(c,(.16,.20,.24),4)
            c.new_path(); c.save(); c.translate(0,-3); c.scale(36,25); c.arc(0,0,1,0,7); c.restore(); form(c,F[3],4)
            col(c,OUT); c.arc(12,-5,4.5,0,7); c.fill(); c.arc(25,-3,4,0,7); c.fill(); c.set_line_width(3); c.move_to(13,8); c.line_to(25,8); c.stroke(); c.restore()
        if k==4:
            c.save(); c.rotate(-.5); c.move_to(8,-14); c.line_to(60,-36); c.line_to(60,36); c.line_to(8,14); c.close_path(); c.set_source_rgba(1,.93,.55,.75); c.fill()
            c.rectangle(-54,-11,44,22); form(c,(.42,.46,.62),5); c.new_path(); c.move_to(-12,-12); c.line_to(8,-22); c.line_to(8,22); c.line_to(-12,12); c.close_path(); form(c,F[4],5); c.restore()
        t.append(klein(feld(f)))
    speichern(np.concatenate(t,1),'zeichen.png')
def kiosk():
    f,c=flaeche(512,420,3)
    c.rectangle(50,150,412,250); form(c,(.36,.30,.48),6)
    c.rectangle(80,205,240,110); form(c,(1.0,.86,.50),5)
    col(c,(.80,.50,.30)); c.rectangle(80,262,240,5); c.fill()
    random.seed(3)
    for r in(0,1):
        for i in range(11):
            h=random.uniform(18,38); col(c,random.choice([(.85,.30,.32),(.30,.55,.80),(.35,.70,.45),(.95,.95,.90),(.90,.60,.20)])); c.rectangle(88+i*21,262-h if r==0 else 314-h,15,h); c.fill()
    c.rectangle(350,205,84,195); form(c,(.26,.22,.38),5); c.rectangle(362,218,60,90); form(c,(.70,.62,.52),4)
    for i in range(8):
        c.new_path(); x=36+i*55; c.move_to(x,150); c.line_to(x+55,150); c.line_to(x+55,186); c.arc(x+27.5,186,27.5,0,math.pi); c.close_path(); form(c,ROT if i%2 else WEISS,4)
    c.rectangle(90,52,330,84); form(c,(.10,.10,.22),7)
    c.select_font_face('DejaVu Sans',cairo.FONT_SLANT_NORMAL,cairo.FONT_WEIGHT_BOLD); c.set_font_size(66)
    e=c.text_extents('KIOSK'); c.move_to(255-e.width/2-e.x_bearing,118); c.set_line_width(9); c.text_path('KIOSK'); p=c.copy_path(); c.set_source_rgba(1,.35,.55,.55); c.stroke(); c.append_path(p); col(c,(1,.86,.92)); c.fill()
    speichern(klein(feld(f),3),'kiosk.png')
if __name__=='__main__':
    os.makedirs(AUS,exist_ok=True); zombies(); der_typ(); maeher(); baeume(); autos(); laterne(); zeichen(); kiosk()

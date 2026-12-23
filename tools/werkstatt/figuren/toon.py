# Gummischlauch-Stil: Tuschelinie, runde Formen, Schlauchglieder, Handschuhe. Einheit = Spielpixel, y nach oben, Blick nach rechts
import numpy as np, json, sys
from PIL import Image, ImageDraw, ImageChops
from multiprocessing import Pool
from math import sin,cos,pi,hypot,atan2,sqrt
S=4; SS=2; N=12
INK=(26,18,24); CREAM=(252,241,214); WHITE=(255,253,244)
H=lambda x:tuple(int(x[k:k+2],16) for k in(0,2,4))
lerp=lambda a,b,t:a+(b-a)*t
def ease(t): t=min(max(t,0),1); return t*t*(3-2*t)
def key(u,*ks):
    for (a,x),(b,y) in zip(ks,ks[1:]):
        if u<=b: return lerp(x,y,ease((u-a)/(b-a)))
    return ks[-1][1]
def el(x,y,a,b,r=0,n=36,a0=0,a1=2*pi): return [(x+a*cos(q)*cos(r)-b*sin(q)*sin(r),y+a*cos(q)*sin(r)+b*sin(q)*cos(r)) for q in np.linspace(a0,a1,n)]
def cat(p,n=8):
    # geschlossene weiche Kurve durch die Punkte
    r=[];m=len(p)
    for i in range(m):
        a,b,c,d=[np.array(p[(i+k)%m],float) for k in(-1,0,1,2)]
        for j in range(n): t=j/n; r.append(tuple(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3)))
    return r
def q3(a,b,c,n=16): return [((1-t)**2*a[0]+2*t*(1-t)*b[0]+t*t*c[0],(1-t)**2*a[1]+2*t*(1-t)*b[1]+t*t*c[1]) for t in np.linspace(0,1,n)]
class T:
    def __init__(s,w,h,ox,oy,ink=1.25): s.w,s.h,s.ox,s.oy,s.ink=w,h,ox,oy,ink; s.im=Image.new('RGBA',(w*S*SS,h*S*SS)); s.d=ImageDraw.Draw(s.im); s.M=[(1,0,0,1,0,0)]
    def push(s,x=0,y=0,r=0,sx=1,sy=1):
        a,b,c,d,e,f=s.M[-1]; A,B,C,D=cos(r)*sx,-sin(r)*sy,sin(r)*sx,cos(r)*sy
        s.M.append((a*A+b*C,a*B+b*D,c*A+d*C,c*B+d*D,a*x+b*y+e,c*x+d*y+f))
    def pop(s): s.M.pop()
    def P(s,p): a,b,c,d,e,f=s.M[-1]; k=S*SS; return [((a*x+b*y+e+s.ox)*k,(s.oy-(c*x+d*y+f))*k) for x,y in p]
    def shape(s,p,c,ink=None,shade=None,off=(-1.6,2.2)):
        k=S*SS; q=s.P(p); w=(s.ink if ink is None else ink)*k
        if w>0: s.d.line(q+q[:2],fill=INK+(255,),width=int(w*2),joint='curve')
        s.d.polygon(q,fill=c+(255,))
        if shade:
            x0,y0=max(0,int(min(a for a,_ in q))-2),max(0,int(min(b for _,b in q))-2); x1,y1=int(max(a for a,_ in q))+3,int(max(b for _,b in q))+3
            m=Image.new('L',(max(1,x1-x0),max(1,y1-y0))); ImageDraw.Draw(m).polygon([(a-x0,b-y0) for a,b in q],fill=255); n=Image.new('L',m.size); ImageDraw.Draw(n).polygon([(a-x0+off[0]*k,b-y0-off[1]*k) for a,b in q],fill=255); s.im.paste(shade+(255,),(x0,y0),ImageChops.subtract(m,n))
    def ell(s,x,y,a,b,c,r=0,ink=None,shade=None,off=(-1.6,2.2)): s.shape(el(x,y,a,b,r),c,ink,shade,off)
    def line(s,p,w,c=INK):
        q=s.P(p); k=S*SS; s.d.line(q,fill=c+(255,),width=max(1,int(w*2*k)),joint='curve')
        for x,y in(q[0],q[-1]): s.d.ellipse((x-w*k,y-w*k,x+w*k,y+w*k),fill=c+(255,))
    def hose(s,a,b,L,side,w=1.9,c=INK):
        d=hypot(b[0]-a[0],b[1]-a[1]); g=atan2(b[1]-a[1],b[0]-a[0])+pi/2; o=sqrt(max(L*L-d*d,0))*.85*side; m=((a[0]+b[0])/2+cos(g)*o,(a[1]+b[1])/2+sin(g)*o); p=q3(a,m,b)
        if c!=INK: s.line(p,w+s.ink)
        s.line(p,w,c)
    def glove(s,x,y,r=3.6,a=0,m='faust'):
        s.push(x,y,a)
        if m=='offen':
            for q in(-.75,-.1,.55): s.ell(r*1.15*cos(q),r*1.15*sin(q),r*.62,r*.40,WHITE,q)
        s.ell(-r*.15,r*.8,r*.32,r*.55,WHITE,.5); s.ell(0,0,r,r*.92,WHITE,0,None,H('cfc9c0'),(-.6,.9))
        s.line([(-r*.2,r*.25),(r*.35,r*.2)],.28); s.ell(-r*.95,0,r*.35,r*.75,WHITE); s.pop()
    def shoe(s,x,y,a=0,r=4,c=H('7a4a26'),sh=H('4e2c16')): s.push(x,y,a); s.shape(cat([(-r*.75,0),(-r*.8,r*.8),(-r*.1,r*1.1),(r*.7,r*.95),(r*1.55,r*.75),(r*1.6,0)]),c,None,sh,(-.5,1)); s.pop()
    def eye(s,x,y,r,look=(.25,0),m='auf',h=1.45):
        if m=='kreuz':
            for q in(1,-1): s.line([(x-r*.7,y-r*.8*q),(x+r*.7,y+r*.8*q)],.55)
            return
        if m=='zu': s.line(el(x,y+r*.2,r*.9,r*.6,0,12,pi,2*pi),.6); return
        s.ell(x,y,r,r*h,WHITE,0,s.ink*.75); px,py=x+look[0]*r,y+look[1]*r; a,b=r*.55,r*h*.6
        g=atan2(.6,.9); s.shape(el(px,py,a,b,0,28,g+.35,g+2*pi-.35)+[(px,py)],INK,0)
        if m=='halb': s.shape(el(x,y,r,r*h,0,20,0,pi),s.lid,s.ink*.6)
    def brow(s,x,y,r,a,w=.8): s.line([(x-r*cos(a),y-r*sin(a)),(x+r*cos(a),y+r*sin(a))],w)
    def grin(s,x,y,w,h,teeth=0,tongue=True,r=0):
        s.push(x,y,r); p=el(0,0,w,h,0,20,pi,2*pi)
        s.shape(p,H('6b1420'),s.ink*.8)
        if tongue and h>1.6: s.shape(el(w*.1,-h*.72,w*.5,h*.26),H('f07a6a'),0)
        if teeth: s.shape([(-w*.88,0),(w*.88,0),(w*.72,-h*.38),(-w*.72,-h*.38)],WHITE,0); [s.line([(w*q,0),(w*q*.95,-h*.38)],.25) for q in np.linspace(-.6,.6,teeth)]
        s.line([(-w-.9,.7),(-w,0),(w,0),(w+.9,.7)],s.ink*.45); s.pop()
    def out(s): return s.im.resize((s.w*S,s.h*S),Image.LANCZOS)
def foot(p,L,h):
    p%=1
    if p<.5: return (L*(1-4*p),0,0)
    v=(p-.5)*2; return (-L+2*L*ease(v),h*sin(pi*v),lerp(-.9,.5,v)*sin(pi*v))
def star(x,y,r1,r2,n,r=0): return [(x+(r1 if i%2==0 else r2)*cos(pi*i/n+r),y+(r1 if i%2==0 else r2)*sin(pi*i/n+r)) for i in range(2*n)]
def puff(c,u,R=16,y=9,col=CREAM,sh=H('d8c7a4')):
    # Wolke, in der jede Figur verschwindet
    for i in range(7):
        a=2*pi*i/7+.4; r=R*(.35+.75*ease(u*1.3)); k=(6.5*sin(pi*min(1,.25+u*.8)))*(1.1 if i%2 else .85)
        if k>.5: c.ell(r*cos(a),y+r*.7*sin(a),k,k,col,0,None,sh)
    if u<.6: k=9*(1-u*1.4); c.ell(0,y,k,k*.9,col,0,None,sh)
    for i in range(3): a=.6+i*1.0; r=R*(.8+.9*u); k=2.6*(1-u); c.shape(star(r*cos(a),y+r*sin(a),k,k*.45,5,u*4),H('ffe07a'),c.ink*.6)
# Grundbewegung fuer alle Laeufer
class G:
    def __init__(g,an,u,L=9,h=6,b=2.5):
        w=2*pi*u; g.y=0; g.sx=g.sy=1; g.lean=0; g.f=[(-4,0,0),(4,0,0)]; g.hit=0; g.k=0; g.eye='auf'; g.w=w; g.arm=sin(w); g.an=an; g.u=u
        if an=='move': g.f=[foot(u,L,h),foot(u+.5,L,h)]; g.y=b*abs(sin(w)); g.sy=1+.06*cos(2*w); g.sx=1/g.sy; g.lean=-.08
        if an=='idle': g.sy=1+.045*sin(w*2); g.sx=1/g.sy
        if an=='atk': g.k=key(u,(0,0),(.45,-1),(.68,1.15),(.8,.95),(1,0)); g.lean=-.22*g.k; g.sy=1+(.14*g.k if g.k<0 else .05*g.k); g.sx=1/g.sy
        if an=='hit': q=sin(pi*u); g.sy=1-.38*q; g.sx=1/g.sy; g.eye='kreuz'; g.lean=.25*q
        if an=='die': q=min(1,u/.3); g.sy=1-.6*q; g.sx=1+.5*q; g.eye='kreuz'
    def body(g,c,hip): c.push(0,hip+g.y,g.lean,g.sx,g.sy)
def tod(f,R=16,y=9,col=CREAM,sh=H('d8c7a4')):
    def r(c,an,u):
        if an=='die' and u>.3: return puff(c,(u-.3)/.7,R,y,col,sh)
        f(c,an,u)
    return r
def legs(c,g,hip,L,w=1.7,sh=3.4,col=H('7a4a26'),dk=H('4e2c16'),sp=3,back=None):
    for i in((0,) if back==0 else (1,) if back==1 else (0,1)):
        f=g.f[i]; a=((-sp if i==0 else sp)*.6,hip+g.y); b=(f[0]+(-1 if i==0 else 1),f[1]+sh*.8); c.hose(a,b,L,1,w); c.shoe(b[0],f[1],f[2],sh,col,dk)

# Korn (kachelbar, 256x256: R Korn, G weiche Flecken) und Staub (8 Fusseln) für den Kinofilter
import sys, numpy as np
from math import *
from scipy.ndimage import gaussian_filter as G
from PIL import Image, ImageDraw, ImageFilter
Z=sys.argv[1]+'/stil/film/'; import os; os.makedirs(Z,exist_ok=True); R=np.random.default_rng(7)
def n(s): a=G(R.standard_normal((256,256)),s,mode='wrap'); a/=a.std(); return np.clip(.5+a*.17,0,1)
k=n(.75)*.6+n(1.7)*.4; f=n(22)
Image.fromarray((np.dstack([k,f,k])*255).astype('u1')).save(Z+'korn.png')
S=4; im=Image.new('L',(8*64*S,64*S)); d=ImageDraw.Draw(im)
def haar(i,pts,w):
    t=np.linspace(0,1,40); P=np.array(pts,float); m=len(P)-1; q=sum(comb(m,j)*((1-t)**(m-j)*t**j)[:,None]*P[j] for j in range(m+1)); q=[((i*64+x)*S,y*S) for x,y in q]
    d.line(q,fill=255,width=int(w*S),joint='curve')
haar(0,[(8,50),(20,0),(50,70),(56,12)],1.5); haar(1,[(10,10),(70,20),(10,60),(50,54)],1.3); haar(2,[(20,8),(30,30),(28,56)],1.8); haar(3,[(6,34),(30,20),(58,38)],1.2)
for i in range(4,8):
    r=[7,4,10,5][i-4]; a=np.linspace(0,2*pi,18,endpoint=False); rr=r*(1+.45*R.standard_normal(18)*.8); d.polygon([((i*64+32+c*cos(x)*(1.4 if i==6 else 1))*S,(32+c*sin(x)*(.5 if i==6 else 1))*S) for x,c in zip(a,rr)],fill=255)
    for _ in range(4): x,y=R.uniform(14,50,2); q=R.uniform(.6,1.8); d.ellipse([(i*64+x-q)*S,(y-q)*S,(i*64+x+q)*S,(y+q)*S],fill=255)
im=im.resize((512,64),Image.LANCZOS).filter(ImageFilter.GaussianBlur(.5)); o=Image.new('RGBA',im.size,(255,255,255,0)); o.putalpha(im); o.save(Z+'staub.png')

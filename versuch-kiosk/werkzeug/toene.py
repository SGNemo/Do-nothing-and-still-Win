#!/usr/bin/env python3
"""Baut alle Töne selbst: drei Musikspuren, die mit der Stärke dazukommen, und kurze weiche Geräusche."""
import numpy as np, os, subprocess, tempfile
from scipy import signal as sg
from scipy.io import wavfile
R=44100; ZIEL=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','ton'); rng=np.random.default_rng(4)
def raus(x,n,laut=.8,q=5):
    x=np.asarray(x); x=x/max(1e-9,np.abs(x).max())*laut
    with tempfile.NamedTemporaryFile(suffix='.wav') as f:
        wavfile.write(f.name,R,(x*32767).astype(np.int16)); subprocess.run(['ffmpeg','-v','error','-y','-i',f.name,'-c:a','libvorbis','-q:a',str(q),os.path.join(ZIEL,n+'.ogg')],check=True)
def tief(x,f,o=2): return sg.sosfilt(sg.butter(o,f,'low',fs=R,output='sos'),x,axis=0)
def hoch(x,f,o=2): return sg.sosfilt(sg.butter(o,f,'high',fs=R,output='sos'),x,axis=0)
def hz(m): return 440*2**((m-69)/12)
def t(s): return np.arange(int(s*R))/R
# ---- Musik: 80 Schläge, 8 Takte, nahtlos
S=60/80; TAKT=4*S; L=int(8*TAKT*R)
def leer(): return np.zeros((L,2))
def dazu(b,x,s,pan=0.,g=1.):
    i=(int(s*R)+np.arange(len(x)))%L; np.add.at(b[:,0],i,x*g*min(1,1-pan)); np.add.at(b[:,1],i,x*g*min(1,1+pan))
def epiano(m,d,v=1.):
    x=t(d+.6); f=hz(m); h=np.exp(-x*1.5)*np.minimum(1,x/.006)*np.where(x>d,np.exp(-(x-d)*9),1)
    w=1+.0015*np.sin(2*np.pi*.7*x)
    return v*h*np.sin(2*np.pi*f*x*w+1.1*np.exp(-x*5)*np.sin(2*np.pi*f*2*x))+v*.12*h*np.sin(4*np.pi*f*x)*np.exp(-x*4)
AK=[[57,60,64,67,71],[50,57,60,65,64],[55,59,65,64,69],[48,55,59,64,67],[53,57,60,64,67],[52,56,62,67,71],[57,60,64,67,71],[52,56,62,65,71]]
G=[45,38,43,36,41,40,45,40]
a=leer()
for k,ak in enumerate(AK):
    for s0,d,v in((0,2.2,.8),(2.5,.9,.45)):
        for j,m in enumerate(ak): dazu(a,epiano(m,d*S,v*(.9 if j else 1)),k*TAKT+s0*S+j*.012+(.02 if s0 else 0),(j-2)*.14)
MEL=[(0,1.5,76),(0,2.5,74),(0,3,71),(1,2,72),(1,3.5,69),(2,1,71),(2,1.75,74),(2,3,76),(3,2,79),(3,3,76),(4,1.5,77),(4,2.5,76),(4,3.25,72),(5,2,74),(5,3,71),(6,.5,72),(6,1.5,76),(6,3,81),(7,1,80),(7,2.5,76)]
for k,s0,m in MEL: dazu(a,epiano(m,1.1*S,.42),k*TAKT+s0*S+.015,.25)
a=tief(np.concatenate([a,a]),3200)[L:]; kn=np.zeros(L); kn[rng.integers(0,L,150)]=rng.uniform(-.25,.25,150)
a+=hoch(tief(kn,5000),900)[:,None]*.8+tief(rng.standard_normal((L,2)),1800)*.004
b=leer()
for k in range(8):
    for s0 in(0,1.75,2.5):
        x=t(.32); dazu(b,np.sin(2*np.pi*(46*x+38*(1-np.exp(-x*30))/30))*np.exp(-x*11),k*TAKT+s0*S,0,.95 if s0!=1.75 else .55)
    for s0 in(1,3):
        x=t(.22); dazu(b,(tief(hoch(rng.standard_normal(len(x)),700),4200)*np.exp(-x*22)*.8+np.sin(2*np.pi*190*x)*np.exp(-x*32)*.5),k*TAKT+s0*S+.012,0,.48)
    for j in range(8):
        x=t(.05); dazu(b,hoch(rng.standard_normal(len(x)),6500)*np.exp(-x*90),k*TAKT+(j*.5+(.09 if j%2 else 0))*S,.3,.10 if j%2 else .16)
    for s0,d,q in((0,1.4,0),(1.75,.6,0),(2.5,1.0,7),(3.5,.4,12)):
        x=t(d*S); f=hz(G[k]+q); dazu(b,np.tanh(1.6*np.sin(2*np.pi*f*x))*np.minimum(1,x/.01)*np.minimum(1,(d*S-x)/.04)*np.exp(-x*1.2),k*TAKT+s0*S,0,.50)
b=tief(np.concatenate([b,b]),7500)[L:]
c=leer()
for k,ak in enumerate(AK):
    n=[ak[1]+12,ak[2]+12,ak[4]+12,ak[3]+12,ak[2]+24,ak[4]+12,ak[3]+12,ak[2]+12]
    for j in range(16):
        x=t(.5); f=hz(n[j%8]); dazu(c,(np.sin(2*np.pi*f*x)+.3*np.sin(4*np.pi*f*x))*np.exp(-x*9)*np.minimum(1,x/.004),k*TAKT+j*.25*S,.6*np.sin(j*1.3),.16+.05*(j%4==0))
    for m in ak[1:4]:
        x=t(TAKT+.5); h=np.minimum(1,x/.6)*np.minimum(1,(TAKT+.5-x)/.6)
        for ve,p in((-.12,-.5),(.12,.5)): dazu(c,tief(sg.sawtooth(2*np.pi*hz(m+12+ve)*x),900)*h,k*TAKT,p,.055)
c=tief(np.concatenate([c,c]),5200)[L:]
m=max(np.abs(a+b+c).max(),1e-9)
for x,n in((a,'musik-1'),(b,'musik-2'),(c,'musik-3')): raus(x,n,np.abs(x).max()/m*.85)
# ---- Geräusche: kurz, weich, tief genug für Dauerfeuer
for i in range(3):
    x=t(.55); n=rng.standard_normal(len(x)); f=70+i*14
    raus(tief(n,1500-i*250)*np.exp(-x*13)*.8+np.sin(2*np.pi*(f*x+30*(1-np.exp(-x*22))/22))*np.exp(-x*9)+hoch(n,3500)*np.exp(-x*8)*(rng.random(len(x))>.985)*.8,f'rakete-{i+1}',.8)
    x=t(.28); z=hoch(rng.standard_normal(len(x)),1400)*np.exp(-x*26)*(.4+.6*(sg.square(2*np.pi*(70+i*17)*x)>0)); raus(tief(z,6000)+.5*np.sin(2*np.pi*(120-i*10)*x)*np.exp(-x*24),f'blitz-{i+1}',.7)
    x=t(.5); raus(np.sin(2*np.pi*((44+4*i)*x+55*(1-np.exp(-x*24))/24))*np.exp(-x*7.5)+.12*tief(rng.standard_normal(len(x)),900)*np.exp(-x*30),f'bass-{i+1}',.9)
    x=t(.16); raus(tief(sg.sawtooth(2*np.pi*(150+30*i)*x*(1-x)),1300)*np.exp(-x*20)+tief(rng.standard_normal(len(x)),2500)*np.exp(-x*36)*.7,f'maeher-{i+1}',.6)
    x=t(.4); f=900-120*i; raus(tief(np.sin(2*np.pi*(f*x-600*x*x))*np.exp(-x*10)+.35*rng.standard_normal(len(x))*np.exp(-x*14),3000),f'strahl-{i+1}',.6)
x=t(.62); an=((x<.2)|((x>.3)&(x<.5))).astype(float); an=tief(an,60); raus(tief(sg.square(2*np.pi*155*x),700)*an,'summen',.6)
x=t(.2); raus(np.sin(2*np.pi*520*x)*np.exp(-x*28)+.5*np.sin(2*np.pi*780*x)*np.exp(-x*22),'tipp',.6)
def folge(ns,d=.13,aus=1.6):
    g=np.zeros(int((len(ns)*d+aus)*R))
    for i,m in enumerate(ns): y=epiano(m,1.0); k=int(i*d*R); y=y[:len(g)-k]; g[k:k+len(y)]+=y
    return tief(g,4000)
raus(folge([64,69,72,76,81]),'kreis',.7); raus(folge([60,64,67,71,76,79],.16),'da',.75); raus(folge([64,62,59,52],.28),'leer',.7)

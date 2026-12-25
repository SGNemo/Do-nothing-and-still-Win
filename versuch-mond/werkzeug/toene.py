"""Schreibt die Pfeife für den Flug (Lotusflöte, wird im Spiel in der Höhe verbogen) und das Rühren der Trommel vor dem Ziel."""
import numpy as np, wave, os
R=44100; Z=os.path.join(os.path.dirname(__file__),'..','ton')
def w(n,x):
    f=wave.open(os.path.join(Z,n),'wb'); f.setnchannels(1); f.setsampwidth(2); f.setframerate(R)
    f.writeframes((np.clip(x,-1,1)*32767).astype('<i2').tobytes()); f.close()
r=np.random.default_rng(3)
n=R*2; t=np.arange(n)/R # 600 Hz, 12 ganze Vibrato-Wellen: läuft nahtlos im Kreis
ph=2*np.pi*600*t+0.55*np.sin(2*np.pi*6*t)
a=np.sin(ph)+0.18*np.sin(2*ph)+0.07*np.sin(3*ph)
F=np.fft.rfft(r.normal(size=n)); q=np.fft.rfftfreq(n,1/R); F*=np.exp(-((q-1200)/500)**2); h=np.fft.irfft(F,n); h/=abs(h).max()
w('pfeife.wav',0.5*a+0.10*h)
n=int(R*2.0); x=np.zeros(n)
for i in range(40): # Trommelwirbel
    p=int(i*n/40); m=int(R*0.09); u=np.arange(m)/R
    s=(r.normal(size=m)*np.exp(-u*55)*0.5+np.sin(2*np.pi*190*u)*np.exp(-u*40)*0.6)*(0.8+0.2*(i%2))
    idx=(p+np.arange(m))%n; x[idx]+=s
w('wirbel.wav',0.5*x)

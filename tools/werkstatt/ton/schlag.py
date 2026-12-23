"""Schläge finden: Tempoverlauf per Viterbi, dann Schläge per dynamischer Programmierung"""
import sys,os,json
import ohr,librosa,numpy as np
from scipy.signal import butter,sosfilt
p,ziel=sys.argv[1],float(sys.argv[2]); sr=22050; H=128; f=sr/H
x=ohr.lade(p,sr); oe=librosa.onset.onset_strength(y=x,sr=sr,hop_length=H,aggregate=np.median); oe=oe/oe.std()
lo=librosa.onset.onset_strength(y=sosfilt(butter(4,150,'low',fs=sr,output='sos'),x).astype(np.float32),sr=sr,hop_length=H,fmax=300,n_mels=16); lo=lo/lo.std()
w=oe-np.convolve(oe,np.ones(345)/345,'same')
T=np.linspace(ziel*.87,ziel*1.13,105); win=int(8*f); hop=int(f); C=[]
t=np.arange(win)/f
for a in range(0,max(1,len(w)-win),hop):
    s=w[a:a+win]*np.hanning(win); C.append([abs((s*np.exp(-2j*np.pi*b/60*t)).sum())+.5*abs((s*np.exp(-2j*np.pi*b/30*t)).sum()) +.5*abs((s*np.exp(-2j*np.pi*b/120*t)).sum()) for b in T])
C=np.array(C); C/=C.max(1,keepdims=True); pen=(np.subtract.outer(T,T)/ziel*100)**2*.02
D=C[0].copy(); B=[]
for c in C[1:]: M=D[None,:]-pen; j=M.argmax(1); B.append(j); D=M.max(1)+c
k=[D.argmax()]
for j in B[::-1]: k.append(j[k[-1]])
bpm=T[np.array(k[::-1])]; mitte=(np.arange(len(bpm))*hop+win/2)/f; lok=np.interp(np.arange(len(w))/f,mitte,bpm)
# DP
sm=np.convolve(oe,np.hanning(9)/np.hanning(9).sum(),'same'); per=60*f/lok; S=sm.copy(); P=-np.ones(len(sm),int)
for i in range(len(sm)):
    q=per[i]; a=int(i-1.3*q); b=int(i-.75*q)
    if a<0: continue
    r=np.arange(a,b+1); v=S[r]-60*np.log((i-r)/q)**2; j=v.argmax(); S[i]+=v[j]; P[i]=r[j]
i=len(sm)-1-int(np.argmax(S[::-1][:int(4*f)])); beats=[i]
while P[i]>=0: i=P[i]; beats.append(i)
b=np.array(beats[::-1]); bt=b/f; iv=np.diff(bt); mid=((b[:-1]+b[1:])/2).astype(int)
g=[lo[b[q::2]].mean() for q in (0,1)]; g4=[round(float(lo[b[q::4]].mean()),2) for q in range(4)]
# feste Abschnitte: Stärke Schlag gegen Mitte
teil=[round(float(sm[c].mean()/max(.01,sm[m].mean())),1) for c,m in zip(np.array_split(b[:-1],10),np.array_split(mid,10))]
print(f"{p}: {len(b)} Schläge, Tempo Mittel {60/np.median(iv):.1f}, je Zehntel {[round(60/np.median(c)) for c in np.array_split(iv,10)]}, Streuung {iv.std()/iv.mean()*100:.1f}%, Abstand {iv.min():.3f}..{iv.max():.3f}")
print("   Schlag/Mitte je Zehntel",teil,"Bass je Viererplatz",g4)
json.dump([round(float(v),3) for v in bt],open(p[:-4]+'.json','w'))

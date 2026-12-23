# meldet Bilder, deren Figur den Rahmen beruehrt; Platz fuer den Aussenrand: 5 Punkte
import json,sys,numpy as np
from PIL import Image
from multiprocessing import Pool
Image.MAX_IMAGE_PIXELS=None
m=json.load(open('t/meta.json')); R=['move','idle','atk','hit','die']
def f(n):
    d=m[n]; a=np.asarray(Image.open(f't/{n}.png'))[...,3]>8; W,H_=d['w']*4,d['h']*4; b=[]
    for r in range(len(d.get('cnt',[0]))):
        for i in range(d['cols']):
            q=a[r*H_:r*H_+H_,i*W:i*W+W]; s=''.join(k for k,v in(('L',q[:,:5].any()),('R',q[:,-5:].any()),('O',q[:5].any()),('U',q[-5:].any())) if v)
            if s: b.append(f"{R[r] if len(d['cnt'])==5 else r}{i}{s}")
    return n,b
if __name__=='__main__':
    with Pool(4) as p:
        for n,b in p.map(f,[k for k in m if not k.startswith('fx_')]):
            if b: print(n,m[n]['w'],m[n]['h'],m[n]['ox'],m[n]['oy'],' '.join(b))

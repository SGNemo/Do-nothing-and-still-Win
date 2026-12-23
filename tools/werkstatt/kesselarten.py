# Kesselarten: derselbe Kessel in anderem Metall. Ergebnis: neu/figuren/kessel-*.png und .tres
import sys, json
sys.argv=['x','neu/']
import figuren_alt as FA, paket as P
from toon import *
FARBE={'druck':('c4483e','8a2a2c','f0897a'),'suppe':('e6d8ba','b39d74','fffaf0'),'fondue':('e8a02e','a8641a','ffd884')}
def mach(n):
    FA.IRON,FA.IRONd,FA.IRONl=[H(x) for x in FARBE[n]]
    _,d=FA.one('ket') if False else (0,None)
    w,h,ox,oy=190,176,95,166; gr=[]
    for st,(s,f) in enumerate((('glimmt',.55),('brodelt',.75),('kocht',.95),('glueht',1.25))):
        L=[]
        for i in range(16): c=T(w,h,ox,oy,1.5); FA.kessel(c,st,i/16); L.append(P.klein(c.out()))
        gr.append((s,f*16,True,L))
    return n,P.packe('figuren/kessel-'+n,gr,(ox,oy))
if __name__=='__main__':
    with Pool(3) as p: R=dict(p.map(mach,FARBE))
    f='/home/user/Do-nothing-and-still-Win/stil/uebersicht.json'; j=json.load(open(f))
    for n,e in R.items(): j['figuren/kessel-'+n]=e
    json.dump(j,open(f,'w'),indent=1,ensure_ascii=False)

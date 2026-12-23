# Packt alle Figuren eng, Aussenrand schon eingerechnet, dazu SpriteFrames fuer Godot
import json,os,sys,numpy as np
from PIL import Image,ImageFilter,ImageDraw
from multiprocessing import Pool
Image.MAX_IMAGE_PIXELS=None
Z=sys.argv[1] if len(sys.argv)>1 else '/home/user/src/pak/'
m=json.load(open('t/meta.json')); EIG=(219,255,158); DIE=(140,217,115); BES=(237,219,255); GEG=(18,13,17)
# alter Name: (neuer Name, Gruppe, Rand, Hoehe im Verhaeltnis zum Skelett oder None)
FIG={'skeleton':('skelett',EIG,1),'slime':('bombenschleim',EIG,None),'golem':('golem',EIG,None),'crows':('kraehen',EIG,None),'ghost':('geist',EIG,None),'devil':('feuerteufel',EIG,None),'mushroom':('pilz',EIG,None),'wisp':('irrlicht',EIG,None),'wizard':('beschwoerer',BES,None),
'goblin':('gegner-tintenteufel',GEG,None),'inkpot':('gegner-tintenfass',GEG,None),'flying-eye':('gegner-fliegeauge',GEG,None),'evil-wizard':('gegner-feuermagier',GEG,None),'koloss':('gegner-koloss',GEG,None),'waechter':('gegner-waechter',GEG,None),'boss':('boss-umruehrer',GEG,3.0),
'boss-deckel':('boss-deckel',GEG,None),'boss-deckel-sitz':('boss-deckel-sitz',GEG,None),'boss-deckel-benommen':('boss-deckel-benommen',GEG,None),'boss-feinschmecker':('boss-feinschmecker',GEG,2.6),
'diener-1-winzling':('diener-1-winzling',DIE,.55),'diener-2-spucker':('diener-2-spucker',DIE,.65),'diener-3-brocken':('diener-3-brocken',DIE,1.0),'diener-4-kracher':('diener-4-kracher',DIE,.55),
'mix-knochenkoloss':('mix-knochenkoloss',EIG,2.2),'mix-vulkanschleim':('mix-vulkanschleim',EIG,1.7),'mix-gewitterschwarm':('mix-gewitterschwarm',EIG,None),'mix-geisterritter':('mix-geisterritter',EIG,1.9),'mix-sporenbombe':('mix-sporenbombe',EIG,1.7),'mix-drache':('mix-drache',EIG,None),
'auferstanden-teufel':('auferstanden-tintenteufel',EIG,None),'auferstanden-tintenfass':('auferstanden-tintenfass',EIG,None),'auferstanden-koloss':('auferstanden-koloss',EIG,None)}
FAK={'gegner-koloss':1.25,'auferstanden-koloss':1.25,'mix-gewitterschwarm':1.1,'mix-drache':1.1}
AN=[('laufen',14,True),('warten',10,True),('angriff',17,False),('getroffen',36,False),('sterben',18,False)]
ORT={'ort-nest':(8,True),'ort-friedhof':(8,True),'ort-lagerfeuer':(12,True),'kiste':(12,False),'geschoss-spucke':(12,True),'geschoss-tinte':(12,True)}
RAMP={'gruen':('1a1218','5fae3c','b9ec5a','fffbe0'),'gegner':('1a1218','7a757e','d8d3ce','ffffff'),'gold':('1a1218','e29f16','ffd23c','fff6c0'),'tuerkis':('1a1218','1f9fb8','7fecf2','ffffff'),'hell':('1a1218','9aa0c0','dfe2f2','ffffff')}
FX={'small-explosion':('explosion',('gruen','gold','gegner'),22),'blink-out':('auftritt',('gruen','gegner'),24),'ground-slam':('bodenring',('gruen','gegner'),22),'roar-wave':('welle',('gruen','gegner'),24),'parry':('treffer',('gruen','gegner'),30),'scythe-reap':('schwung-gross',('gruen','hell'),26),'quickdraw-slash':('schwung-klein',('gruen','gegner'),30),'burning-aura':('flamme',('gold',),18),'earth-spike':('zacken',('gruen',),24),'power-up-aura':('kraft',('gold',),18),'lightning-impact':('blitztreffer',('tuerkis',),24)}
def klein(a): return a.convert('RGBa').resize((a.width//2,a.height//2),Image.BOX).convert('RGBA')
def rand(a,c,w=2):
    al=a.getchannel('A'); g=np.asarray(al.point(lambda v:255 if v>127 else 0)); from scipy.ndimage import distance_transform_edt as D
    d=D(g==0); k=np.clip(w+.8-d,0,1)*255; r=Image.new('RGBA',a.size,c+(0,)); r.putalpha(Image.fromarray(k.astype('u1'))); r.alpha_composite(a); return r
def faerbe(a,n):
    v=np.asarray(a).astype(float)/255; q=v[...,:3]; l=np.clip(q.max(-1)*.75+q.sum(-1)*.33*.35,0,1); P=np.array([[int(h[i:i+2],16)/255 for i in(0,2,4)] for h in RAMP[n]])
    o=np.stack([np.interp(l,[0,.4,.72,1],P[:,i]) for i in range(3)]+[v[...,3]],-1); return Image.fromarray((o*255+.5).astype('u1'))
def packe(name,gr,an):
    # gr: Liste (animname,fps,loop,[Bilder gleicher Groesse])
    A=[]; [A.append(b) for _,_,_,L in gr for b in L]; bb=[b.getbbox() or (0,0,1,1) for b in A]; W=min(2048,max(256,int((sum((x[2]-x[0]+2)*(x[3]-x[1]+2) for x in bb)*1.12)**.5))); W=max(W,max(x[2]-x[0] for x in bb)+2)
    pos={}; x=y=h=0
    for i in sorted(range(len(A)),key=lambda i:-(bb[i][3]-bb[i][1])):
        w_,h_=bb[i][2]-bb[i][0]+2,bb[i][3]-bb[i][1]+2
        if x+w_>W: x=0;y+=h;h=0
        pos[i]=(x+1,y+1); x+=w_; h=max(h,h_)
    H=y+h; H+=-H%4; W+=-W%4; o=Image.new('RGBA',(W,H))
    for i,b in enumerate(A): o.paste(b.crop(bb[i]),pos[i])
    o.save(Z+name+'.png',optimize=True); w,hh=A[0].size
    s=f'[gd_resource type="SpriteFrames" format=3]\n\n[ext_resource type="Texture2D" path="{os.path.basename(name)}.png" id="1"]\n'
    for i,q in enumerate(bb): bw,bh=q[2]-q[0],q[3]-q[1]; s+=f'\n[sub_resource type="AtlasTexture" id="b{i}"]\natlas = ExtResource("1")\nregion = Rect2({pos[i][0]}, {pos[i][1]}, {bw}, {bh})\nmargin = Rect2({q[0]}, {q[1]}, {w-bw}, {hh-bh})\n'
    s+='\n[resource]\nanimations = ['; i=0; T=[]
    for n,f,l,L in gr: T.append('{\n"frames": ['+', '.join('{\n"duration": 1.0,\n"texture": SubResource("b%d")\n}'%(i+j) for j in range(len(L)))+'],\n"loop": %s,\n"name": &"%s",\n"speed": %.1f\n}'%(str(l).lower(),n,f)); i+=len(L)
    open(Z+name+'.tres','w').write(s+', '.join(T)+']\n'); return {'bild':[w,hh],'fuss':[an[0]*2,an[1]*2],'speicher_kb':W*H*4//1024}
def hol(a,d,r,i): w,h=d['w']*4,d['h']*4; return klein(a.crop((i*w,r*h,i*w+w,r*h+h)))
def job(k):
    if k.startswith('fx:'):
        _,n,f=k.split(':'); d=m['fx_'+n]; a=Image.open(f't/fx_{n}.png'); z=f'effekte/{FX[n][0]}-{f}'
        return z,packe(z,[('spielen',FX[n][2],False,[faerbe(hol(a,d,i//8,i%8),f) for i in range(d['n'])])],(d['w']//2,d['h']//2))
    d=m[k]; a=Image.open(f't/{k}.png')
    if k=='ket': return 'figuren/kessel',packe('figuren/kessel',[(s,f*16,True,[hol(a,d,r*2+i//8,i%8) for i in range(16)]) for r,(s,f) in enumerate((('glimmt',.55),('brodelt',.75),('kocht',.95),('glueht',1.25)))],(d['ox'],d['oy']))
    if k in ORT: z='orte/'+k; return z,packe(z,[('spielen',*ORT[k],[hol(a,d,0,i) for i in range(d['cols'])])],(d['ox'],d['oy']))
    n,c,vh=FIG[k]; dn=DIE_W if c==DIE else 2; G=[(x,f,l,[(rand(b,c,dn) if r<4 else b) for b in(hol(a,d,r,i) for i in range(12))]) for r,(x,f,l) in enumerate(AN)]
    b=G[1][3][0].getbbox(); hoch=(b[3]-b[1]-4)/2; e=packe('figuren/'+n,G,(d['ox'],d['oy'])); e['faktor']=round(FAK.get(n,1) if vh is None else vh*56/hoch,2); return 'figuren/'+n,e
DIE_W=1.4
if __name__=='__main__':
    for q in('figuren','effekte','orte','landschaft'): os.makedirs(Z+q,exist_ok=True)
    J=['boss-deckel','boss-feinschmecker','boss','mix-drache','ket']; J+=[k for k in FIG if k not in J]+list(ORT)+[f'fx:{n}:{f}' for n,v in FX.items() for f in v[1]]
    with Pool(4) as p: R=dict(p.map(job,J,1))
    N={'tree':'baum-1','tree2':'baum-2','grave':'grab-1','grave2':'grab-2','bones':'knochen','fence':'zaun','rock1':'stein','rock2':'busch'}
    for a,b in N.items(): klein(Image.open(f't/prop_{a}.png')).save(Z+f'landschaft/{b}.png',optimize=True); d=Image.open(f't/prop_{a}.png').size; R['landschaft/'+b]={'bild':[d[0]//2,d[1]//2],'fuss':[d[0]//4,d[1]//2-12]}
    Image.open('t/blob.png').save(Z+'landschaft/schatten.png')
    json.dump(R,open(Z+'uebersicht.json','w'),indent=1,ensure_ascii=False); print('MB unkomprimiert',sum(v.get('speicher_kb',0) for v in R.values())/1024); print({k:v['faktor'] for k,v in R.items() if 'faktor' in v})

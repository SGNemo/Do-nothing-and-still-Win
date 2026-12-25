#!/usr/bin/env python3
# tools/feld.py runs "name=.. welt=.. .." ... : teilt jede Messung in Pakete auf 4 Kerne
import sys,subprocess,json,os,re
from concurrent.futures import ThreadPoolExecutor
runs=int(sys.argv[1]); P=4
W=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
jobs=[]
for a in sys.argv[2:]:
    n=max(1,runs//4)
    for i in range(0,runs,n): jobs.append((a,i+1,min(n,runs-i)))
def go(j):
    a,f,n=j
    p=subprocess.run(['godot','--headless','--path','.','-s','tools/runde.gd','--']+a.split()+[f'from={f}',f'runs={n}'],cwd=W,capture_output=True,text=True)
    err=[l for l in (p.stdout+p.stderr).splitlines() if 'SCRIPT' in l]
    return a,[json.loads(l) for l in p.stdout.splitlines() if l.startswith('{')],err[:2]
erg={}
def zeige(a):
    z=erg[a]; k=len(z)
    if not k: print(a,'leer'); return
    s=[x for x in z if x['sieg']]; t=[x['sturm'] for x in z if not x['sieg']]
    w=lambda lo,hi: sum(lo<=x<=hi for x in t)
    b=[ [x['bosse'][i] for x in z if len(x['bosse'])>i] for i in range(3)]
    print(f"{a[:70]:70s} Sieg {100*len(s)//k:3d}%  tot: bis5 {w(0,5)}, M1 {w(6,6)}, B1 {w(7,7)}, Akt2 {w(8,12)}, M2 {w(13,13)}, B2 {w(14,14)}, Akt3 {w(15,19)}, M3 {w(20,20)}, B3 {w(21,21)} | Karten {sum(x['karten'] for x in z)//k} Ausbau {sum(x['ausbau'] for x in z)//k} Rang {[sum(x['rang']==i for x in z) for i in range(3)]} | weit {sum(x['sturm'] if not x['sieg'] else 22 for x in z)/k:.1f} Zeit {sum(x['zeit'] for x in z)//k} Siegzeit {sum(x['zeit'] for x in s)//max(1,len(s))} Boss {[f'{sum(q)//len(q)}/{max(q)}' if q else '-' for q in b]} hängt {[x['s'] for x in z if x['h']]}")
    if k>=48:
        for l in range(12):
            q=[x for x in z if x['lieb']==l]
            if q: print(f"   Truppe {l:2d}: {sum(x['sieg'] for x in q)}/{len(q)} weit {sum(x['sturm'] if not x['sieg'] else 22 for x in q)/len(q):.1f} Ausbau {sum(x['ausbau'] for x in q)//len(q)} B3 {[x['bosse'][2] for x in q if len(x['bosse'])>2]}")

from concurrent.futures import as_completed
with ThreadPoolExecutor(P) as ex:
    f={}
    for q in jobs: f[ex.submit(go,q)]=q
    offen={a:sum(q[0]==a for q in jobs) for a in sys.argv[2:]}
    for x in as_completed(f):
        a,z,e=x.result(); erg.setdefault(a,[]).extend(z)
        if e: print('!!',a,e)
        offen[a]-=1
        if offen[a]==0: zeige(a); sys.stdout.flush()

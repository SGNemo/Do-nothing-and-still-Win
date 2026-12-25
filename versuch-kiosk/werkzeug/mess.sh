#!/bin/bash
# Misst klug gegen blind: werkzeug/mess.sh 24 [erste Saat]
cd "$(dirname "$0")/.."; N=$((${1:-24}/2)); S=${2:-1}; rm -f /tmp/mess-*
for a in klug blind; do for k in 0 1; do godot --headless --path . -s werkzeug/bots.gd -- art=$a runs=$N saat=$((S+k*N)) > /tmp/mess-$a-$k 2>/dev/null & done; done; wait
python3 - <<'P'
import re,glob,collections
for a in('klug','blind'):
    d=collections.defaultdict(list); r=[]
    for f in glob.glob(f'/tmp/mess-{a}-*'):
        for l in open(f):
            m=re.match(r'\w+ (\d+) ende=(-?\d+) t=(\d+) tote=(\d+) kaffee=(\d+).*?max=\S+\s+(\S+)',l)
            if m: d[m[6]].append((m[2]=='1',int(m[3]),int(m[4])//1000))
    n=sum(map(len,d.values())); print(a,f"{sum(e for v in d.values() for e,*_ in v)}/{n}")
    for k,v in sorted(d.items()): print('  ',k,f"{sum(e for e,*_ in v)}/{len(v)}",'Zeit',sorted(t for _,t,_ in v),'Tausend Tote',sorted(x for *_,x in v))
P

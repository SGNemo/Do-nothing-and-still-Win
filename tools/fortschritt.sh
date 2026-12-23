#!/bin/bash
# Relikt-Baum und Fortschritt auf allen Kernen: tools/fortschritt.sh baum 24 | tools/fortschritt.sh weg 8
cd "$(dirname "$0")/.."; W=${1:-baum}; N=${2:-24}; J=$(nproc); P=$(( (N + J - 1) / J ))
if [ $W != weg ]; then for i in $(seq 0 $((J-1))); do godot --headless --path . --script tools/fortschritt.gd -- was=$W runs=$P from=$((i*P+${FROM:-1})) ${NUR:+nur=$NUR} 2>&1 & done
else seq 1 $N | xargs -P $J -I{} godot --headless --path . --script tools/fortschritt.gd -- was=weg from={} laenge=${L:-24} 2>&1; fi | python3 -c '
import sys, collections as C
b=C.OrderedDict(); w=C.defaultdict(list)
for l in sys.stdin:
    c=l.strip().split(";")
    if c[0]=="B": b.setdefault(c[1],C.OrderedDict()).setdefault(c[2],[]).append([float(x) for x in c[3:]])
    elif c[0]=="W": w[int(c[1])].append([float(x) for x in c[2:]])
    elif "ERROR" in l: print(l,end="")
m=lambda a,i: sum(x[i] for x in a)/max(1,len(a))
for n,s in b.items():
    a=[x for k,v in s.items() if not k.startswith("immer") for x in v]
    print("%-24s Sieg %3.0f%% (%d Runs)  Bosse %.1f  Minuten %4.1f  Ruhm %4.0f   " % (n,100*m(a,0),len(a),m(a,1),m(a,2)/60,m(a,3)) + "  ".join("%s %.0f%%"%(k,100*m(v,0)) for k,v in s.items()))
if w: print("Run  Sieg  Bosse  Minuten  Ruhm  Aufgaben  Relikte  Buch  (Schnitt aus %d Spielständen)" % len(w[1]))
t=0
for n in sorted(w): a=w[n]; t+=m(a,2)/3600; print("%3d  %3.0f%%  %4.1f  %6.1f  %5.0f  %6.1f  %7.1f  %5.1f   nach %.1f Stunden" % (n,100*m(a,0),m(a,1),m(a,2)/60,m(a,3),m(a,4),m(a,5),m(a,6),t))
'

#!/bin/bash
# Misst alle Truppen in allen Fassungen: tools/varianten.sh [Runs je Truppe, 4] [weitere Optionen wie style=fast]
# Zeile: Fassung (0 Original), Truppe, Siege, mittlerer letzter Sturm und Sturm des Kipppunkts. ART=4 FASSUNG=2 misst nur eine.
cd "$(dirname "$0")/.."; n=${1:-4}; shift; export OPT="$*"
d=$(mktemp -d)
for v in ${FASSUNG:-0 1 2}; do for i in $(seq 0 $((n - 1))); do echo "$v $((i * 12 + 1)) $*"; done; done |
	xargs -P "$(nproc)" -L1 bash -c 'godot --headless --path . -s tools/dammbruch.gd -- runs=${RUNS:-12} art=${ART:-alle} v=$1 from=$2 $OPT 2>&1 | grep -E "^ *[0-9]+ |ERROR|at:" > '"$d"'/$1-$2' _ 2>/dev/null
grep -hE "ERROR|at:" "$d"/* | sort | uniq -c | head
python3 -I - "$d" <<'PY'
import sys, re, glob, collections
e = collections.defaultdict(list)
for f in glob.glob(sys.argv[1] + '/*'):
	v = int(f.split('/')[-1][0])
	for z in open(f):
		m = re.match(r'\s*(\d+) (\S.*?)\s+(SIEG|tot ) Sturm\s+(\d+),\s+(\d+) s.*Brüche \[(?:"(\d+):)?', z)
		if m: e[m[2], v].append((m[2].strip(), m[3] == 'SIEG', int(m[4]), int(m[6] or 99)))
for (k, v), l in sorted(e.items(), key=lambda x: (x[0][1], x[0][0])):
	print('%d %-16s %2d/%d Sturm %4.1f kippt %4.1f' % (v, k, sum(x[1] for x in l), len(l), sum(x[2] for x in l) / len(l), sum(x[3] for x in l) / len(l)))
for v in range(3):
	l = [x for (k, w), y in e.items() if w == v for x in y]
	if l: print('Fassung', v, 'Siege %d von %d' % (sum(x[1] for x in l), len(l)))
PY
rm -r "$d"

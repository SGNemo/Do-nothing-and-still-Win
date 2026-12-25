"""Misst den Spannungsbogen von "Zwei Töpfe" auf allen Kernen: python3 tools/bogen.py 3 g0,g1,g2,g3,g4,blind,breit [setz=WERT:1,...]
Je Etappe: Sekunden im Mittel, verlorene Herzen je Run, tiefster Stand der Front, wie viele dort verlieren."""
import json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
n = int(sys.argv[1]); wer = sys.argv[2].split(","); setz = sys.argv[3] if len(sys.argv) > 3 else "setz="; ab = int(os.environ.get("AB", 1))
ort = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def lauf(a):
    r = subprocess.run(["timeout", os.environ.get("ZEIT", "100"), "godot", "--headless", "--path", ort, "-s", "tools/bogen.gd", "--", "runs=1", f"ab={a[1]}", f"wie={a[0]}", setz], capture_output=True, text=True).stdout
    return [json.loads(z[6:]) for z in r.splitlines() if z.startswith("BOGEN ")]
with ThreadPoolExecutor(os.cpu_count()) as p:
    alle = [x for l in p.map(lauf, [(w, ab + 37 * i) for i in range(n) for w in wer]) for x in l]
for w in wer:
    l = [x for x in alle if x["wie"] == w]
    print(f"{w:6} Siege {sum(x['sieg'] for x in l)}/{len(l)} von {n}  Minuten {sum(x['zeit'] for x in l) / max(1, len(l)) / 60:.1f}  Ende {[len(x['et']) for x in l if not x['sieg']]}")
for e in range(10):
    l = [x["et"][e] for x in alle if len(x["et"]) > e]
    if l:
        k = len(l)
        print(f"Topf {e+1:2}: {sum(x[0] for x in l)/k:5.0f} s  Herzen {sum(x[1] for x in l)/k:4.1f}  Front {sum(x[2] for x in l)/k:4.2f}  Form {sum(x[3] for x in l)/k:3.1f}  Ende {sum(1 for x in alle if len(x['et'])==e+1 and not x['sieg'])} von {k}")

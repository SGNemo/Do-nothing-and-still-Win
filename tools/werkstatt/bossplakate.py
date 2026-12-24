# Große Bossbilder für die Vorstellung vor dem Kampf (scripts/auftritt.gd): je Boss zwei Posen, gleicher Fußpunkt, gleiche Größe.
# python3 tools/werkstatt/bossplakate.py stil [boss-deckel ...]      braucht numpy, pillow, scipy, imagequant. Danach godot --import
import os, sys; sys.path[:0] = [os.path.join(os.path.dirname(os.path.abspath(__file__)), 'figuren')]
from bosse import *
from multiprocessing import Pool
# Bewegung und Bild: erst lauert er, dann legt er los
POSEN = {'boss-umruehrer': (('auftritt', 20), ('spott', 12)), 'boss-deckel': (('auftritt', 20), ('auftritt', 8)), 'boss-feinschmecker': (('auftritt', 8), ('auftritt', 20)),
    'boss-western-duellant': (('auftritt', 8), ('auftritt', 20)), 'boss-western-abkuppler': (('spott', 12), ('auftritt', 20)), 'boss-western-gegenzug': (('spott', 12), ('auftritt', 8)),
    'boss-krimi-obermotte': (('spott', 12), ('auftritt', 8)), 'boss-krimi-kommissar': (('auftritt', 6), ('auftritt', 14)),
    'boss-krimi-schattenmann': (('spott', 12), ('auftritt', 20))}
HOCH = 560 # so hoch ist das größere der beiden Bilder höchstens

def gross(name, pose):
    b = BOSSE[name]; an = next(a for a in b['an'] if a['p'] == pose[0]); i = pose[1]; n = an['n']
    c = B(b['w'], b['h'], b['ox'], b['oy'], b.get('ink', 2)); c.boil = i // 2
    b['f'](c, an['p'], i / max(1, n - 1), 0, i); return c.im

def male(name, ziel):
    import imagequant
    A = [gross(name, p) for p in POSEN[name]]; bb = [a.getbbox() for a in A]
    r = (min(q[0] for q in bb), min(q[1] for q in bb), max(q[2] for q in bb), max(q[3] for q in bb))
    k = min(HOCH / (r[3] - r[1]), 640 / (r[2] - r[0]))
    for i, a in enumerate(A):
        q = a.crop(r).convert('RGBa'); q = q.resize((round(q.width * k), round(q.height * k)), Image.LANCZOS).convert('RGBA')
        o = Image.new('RGBA', ((q.width + 11) // 4 * 4, (q.height + 11) // 4 * 4)); o.paste(q, (4, 4)); o = rand(o, (18, 13, 17), 2.0)
        o = imagequant.quantize_pil_image(o, dithering_level=0, max_colors=128, min_quality=0, max_quality=100)
        f = f'{ziel}/titel/{name}-{i + 1}.png'; o.save(f, optimize=True); print(f, o.size, os.path.getsize(f) // 1024, 'KB')

if __name__ == '__main__':
    os.makedirs(sys.argv[1] + '/titel', exist_ok=True)
    with Pool(4) as p: p.starmap(male, [(n, sys.argv[1]) for n in sys.argv[2:] or POSEN])

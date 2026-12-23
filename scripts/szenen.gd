class_name Szenen
## Kleine Filmplakate auf den Karten, gezeichnet von tools/werkstatt/szenen.py (100 x 66 Einheiten, Tausch und Meister 100 x 48).
## Fehlt zu einer Karte das Bild, zeigt sie wie früher ihr Symbol auf Strahlen.

## Ausschnitt im kleinen Fenster: Mitte (x, y von unten) und Breite in Einheiten. Links unten liegt dort die Nadel, rechts unten der Hut.
## Erst das Kürzel selbst, sonst seine Sorte.
const KLEIN := {"t": Vector3(49, 32, 48), "n": Vector3(48, 40, 50), "l": Vector3(54, 33, 64), "x": Vector3(50, 33, 50), "f": Vector3(50, 33, 56), "s": Vector3(51, 32, 58),
	"w": Vector3(52, 31, 48), "h": Vector3(50, 38, 54), "g": Vector3(42, 31, 48), "p": Vector3(27, 24, 48), "m": Vector3(50, 22, 42),
	"t2": Vector3(54, 30, 48), "t4": Vector3(44, 42, 46), "t5": Vector3(50, 30, 54), "t8": Vector3(50, 28, 54), "t10": Vector3(50, 32, 54), "g0": Vector3(46, 32, 54), "g1": Vector3(42, 34, 60),
	"g2": Vector3(52, 34, 52), "g3": Vector3(52, 32, 62), "g4": Vector3(52, 34, 60), "g5": Vector3(48, 28, 54), "g6": Vector3(34, 30, 52), "g7": Vector3(38, 32, 54), "g8": Vector3(54, 26, 50), "g10": Vector3(54, 28, 48), "g11": Vector3(54, 26, 54), "m7": Vector3(56, 24, 46)}

## Welche Szene zu einer Karte gehört: neue Art, mehr davon (n), Stufe (l) oder letzte Stufe (x), sonst ihr eigenes Kürzel
static func kuerzel(s: Sim, id: String) -> String:
	var i := Sim.num(id)
	if id[0] == "t" and s.count[i] > 0:
		return "n%d" % i
	if id[0] == "l":
		return ("x%d" if s.level[i] + s.card_gain(id) >= Sim.MAX_LEVEL else "l%d") % i
	return "w0" if id[0] == "w" else ("h0" if id[0] == "h" else id)

static func bild(k: String) -> Texture2D:
	var weg := "res://stil/szenen/%s.png" % k
	return load(weg) if ResourceLoader.exists(weg) else null

static func klein(k: String) -> Vector3:
	return KLEIN.get(k, KLEIN[k[0]])

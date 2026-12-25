class_name Regeln
extends RefCounted
## Alle Spielregeln von "Bis zum Mond", ohne Bild und Ton.
## Der Kessel hat Tempo und Höhe. Ein Flug ist Tempo mal Höhe weit. Wo er herunterkommt, steht der Nächste der Reihe und haut drauf.

enum { SKELETT, GOLEM, KRAEHEN, KRAKE, ROLLMOPS, BOMBE, FEUER, HUHN, GEIST, PILZ, HASE, IRRLICHT }
const ARTEN := [
	{"bild": "skelett", "name": "Skelett"}, {"bild": "golem", "name": "Golem"}, {"bild": "kraehen", "name": "Krähen"},
	{"bild": "krake", "name": "Krake"}, {"bild": "rollmops", "name": "Rollmops"}, {"bild": "bombenschleim", "name": "Bombenschleim"},
	{"bild": "feuerteufel", "name": "Feuerteufel"}, {"bild": "suppenhuhn", "name": "Suppenhuhn"}, {"bild": "geist", "name": "Geist"},
	{"bild": "pilz", "name": "Pilz"}, {"bild": "trommelhase", "name": "Trommelhase"}, {"bild": "irrlicht", "name": "Irrlicht"}]
const HOECHSTE := 3
const BANK := 3
const LEBEN := 3
const RUNDEN := 10

enum { FREI, GEGENWIND, SCHLAMM, RUECKENWIND, EIS, DECKEL, FEINSCHMECKER, UMRUEHRER, MOND }
const STRECKE := [
	{"name": "Freie Bahn", "text": "Nichts im Weg."},
	{"name": "Gegenwind", "text": "Vor jedem Schlag gehen 20 % Tempo verloren."},
	{"name": "Schlamm", "text": "Vor jedem Schlag gehen 20 % Höhe verloren."},
	{"name": "Rückenwind", "text": "Vor jedem Schlag kommen 15 % Tempo dazu."},
	{"name": "Glatteis", "text": "Am Ende rutscht der Kessel dreimal so weit."},
	{"name": "Der Deckel", "text": "Hockt auf dem Kessel. Alles, was Höhe bringt, wirkt nur halb."},
	{"name": "Der Feinschmecker", "text": "Frisst deine stärkste Figur. Sie schlägt diese Runde nicht."},
	{"name": "Der Umrührer", "text": "Rührt deine Reihe durcheinander. Gut ist, wem der Platz egal ist."},
	{"name": "Der Mond", "text": "Einmal treffen. Mitten ins Gesicht."}]

const ZIELE := [25, 40, 60, 100, 175, 210, 420, 750, 1000, 2500]
const FERN := 2.0
const STOSS := 5.0 # so tritt der Beschwörer den Kessel los
const ROLLE := [0.34, 0.14, 0.06]

class Kerl:
	var art := 0
	var stufe := 1
	var wuchs := 0.0 # nur der Rollmops wächst
	func _init(a := 0, s := 1) -> void:
		art = a
		stufe = s

var rng := RandomNumberGenerator.new()
var reihe: Array[Kerl] = []
var bank: Array[Kerl] = []
var runde := 1
var beulen := 0
var plan: Array[int] = []
var rekord := 0.0
var letzter := 0.0
var fern := false # die Wette
var karten := 0 # so viele darf man noch nehmen

func neu(seed_: int) -> void:
	rng.seed = seed_
	reihe = [Kerl.new(SKELETT), Kerl.new(GOLEM)]
	bank = []
	runde = 1
	beulen = 0
	rekord = 0.0
	letzter = 0.0
	fern = false
	var chefs := [DECKEL, FEINSCHMECKER, UMRUEHRER]
	var wege := [GEGENWIND, SCHLAMM, RUECKENWIND, EIS]
	_mische(chefs)
	_mische(wege)
	plan = [FREI, wege[0], chefs[0], wege[1], wege[2], chefs[1], wege[3], wege[0], chefs[2], MOND]

func _mische(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t

func strecke() -> int:
	if runde <= plan.size():
		return plan[runde - 1]
	return [GEGENWIND, DECKEL, SCHLAMM, UMRUEHRER, EIS, FEINSCHMECKER][(runde - 11) % 6]

func plaetze() -> int:
	return 3 if runde < 3 else 4 if runde < 5 else 5 if runde < 7 else 6

func ziel() -> float:
	return float(ZIELE[runde - 1]) if runde <= RUNDEN else ZIELE[-1] * pow(2.5, runde - RUNDEN)

func ziel_fern() -> float:
	return ziel() * FERN

func darf_wetten() -> bool:
	return runde > 1 and runde != RUNDEN

static func text(k: Kerl) -> String:
	var s := k.stufe
	match k.art:
		SKELETT: return "+%d Tempo" % (4 * s)
		GOLEM: return "+%d Höhe" % (4 * s)
		KRAEHEN: return "+%d Höhe für jeden, der vor ihnen dran war" % (2 * s)
		KRAKE: return "+%d Tempo für jeden, der nach ihr noch kommt" % (2 * s)
		ROLLMOPS: return "+%d Tempo. Wächst: jede geschaffte Runde %d mehr" % [roundi(2 * s + k.wuchs), 2 * s]
		BOMBE: return "Höhe mal %s" % _mal(1.0 + 0.3 * s)
		FEUER: return "Tempo mal %s" % _mal(1.0 + 0.3 * s)
		HUHN: return "Wundertüte: Höhe mal 1 bis mal %s" % _mal(1.4 + 0.5 * s)
		GEIST: return "Trägt ihn: Dieser eine Flug geht %d-mal so weit" % (1 + s)
		PILZ:
			if s == 1:
				return "Trampolin: Der kleinere Wert wird so groß wie der größere"
			return "Trampolin: Beide werden so groß wie der größere, dann mal %s" % _mal(1.0 + 0.1 * (s - 1))
		HASE: return "Macht den vor ihm nach" if s == 1 else "Macht den vor ihm %d-mal nach" % s
		IRRLICHT: return "Feuert an: Der Nächste schlägt %d-mal" % (1 + s)
	return ""

static func kurz(k: Kerl) -> String:
	var s := k.stufe
	match k.art:
		SKELETT: return "+%d Tempo" % (4 * s)
		GOLEM: return "+%d Höhe" % (4 * s)
		KRAEHEN: return "+%d Höhe je davor" % (2 * s)
		KRAKE: return "+%d Tempo je danach" % (2 * s)
		ROLLMOPS: return "+%d Tempo" % roundi(2 * s + k.wuchs)
		BOMBE: return "Höhe ×%s" % _mal(1.0 + 0.3 * s)
		FEUER: return "Tempo ×%s" % _mal(1.0 + 0.3 * s)
		HUHN: return "Höhe ×1 bis ×%s" % _mal(1.4 + 0.5 * s)
		GEIST: return "Flug ×%d" % (1 + s)
		PILZ: return "gleicht aus" if s == 1 else "gleicht aus, ×%s" % _mal(1.0 + 0.1 * (s - 1))
		HASE: return "macht nach" if s == 1 else "macht %d× nach" % s
		IRRLICHT: return "Nächster %d×" % (1 + s)
	return ""

static func _mal(f: float) -> String:
	return ("%.1f" % f).trim_suffix(".0").replace(".", ",")

## Wer in welcher Folge wirklich schlägt. Umrührer und Feinschmecker greifen hier ein.
func aufstellung(z: RandomNumberGenerator) -> Array[Kerl]:
	var r: Array[Kerl] = reihe.duplicate()
	if strecke() == UMRUEHRER:
		for i in range(r.size() - 1, 0, -1):
			var j := z.randi_range(0, i)
			var t := r[i]
			r[i] = r[j]
			r[j] = t
	return r

func opfer() -> Kerl:
	var o: Kerl = null
	if strecke() == FEINSCHMECKER:
		for k in reihe:
			if o == null or k.stufe > o.stufe:
				o = k
	return o

## Rechnet einen ganzen Wurf aus. fluege: je Flug von, bis, Gipfel, wer geschlagen hat (-1 Beschwörer, -2 Ausrollen), Tempo, Höhe.
func wurf(saat: int) -> Dictionary:
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var r := aufstellung(z)
	var o := opfer()
	var weg := strecke()
	var t := STOSS
	var h := STOSS
	var x := 0.0
	var fluege: Array[Dictionary] = []
	var d := t * h * 0.2
	fluege.append({"von": x, "bis": x + d, "gipfel": h * h * 0.05, "wer": -1, "tempo": t, "hoehe": h, "mal": 1, "schweb": 1.0})
	x += d
	var nochmal := 0 # Irrlicht
	var dran := 0
	for i in r.size():
		var k := r[i]
		if k == o:
			continue
		match weg:
			GEGENWIND: t *= 0.8
			SCHLAMM: h *= 0.8
			RUECKENWIND: t *= 1.15
		var wirkt := k
		var mal := 1 + nochmal
		nochmal = 0
		if k.art == HASE:
			var j := i - 1
			while j >= 0 and (r[j].art == HASE or r[j] == o):
				j -= 1
			if j >= 0:
				wirkt = r[j]
				mal *= k.stufe
			else:
				wirkt = null
		var schweb := 1.0
		if wirkt != null and wirkt.art == IRRLICHT:
			mal = 1 # sonst schaukeln sich Irrlicht und Trommelhase ins Endlose
		mal = mini(mal, 8)
		var vor_t := t
		var vor_h := h
		var ei := 0.0
		if wirkt != null:
			for m in mal:
				var hh := h
				var s := wirkt.stufe
				match wirkt.art:
					SKELETT: t += 4.0 * s
					GOLEM: h += 4.0 * s
					KRAEHEN: h += 2.0 * s * dran
					KRAKE: t += 2.0 * s * (r.size() - 1 - i)
					ROLLMOPS: t += 2.0 * s + wirkt.wuchs
					BOMBE: h *= 1.0 + 0.3 * s
					FEUER: t *= 1.0 + 0.3 * s
					HUHN:
						ei = z.randf_range(1.0, 1.4 + 0.5 * s)
						h *= ei
					GEIST: schweb += s
					PILZ:
						var g := maxf(t, h) * (1.0 + 0.1 * (s - 1))
						t = g
						h = g
					IRRLICHT: nochmal += s
				if weg == DECKEL and h > hh:
					h = hh + (h - hh) * 0.5
		dran += 1
		d = t * h * 0.2 * schweb
		fluege.append({"von": x, "bis": x + d, "gipfel": h * h * 0.05, "wer": i, "kerl": k, "tempo": t, "hoehe": h, "vor_t": vor_t, "vor_h": vor_h, "mal": mal, "schweb": schweb, "ei": ei, "wirkt": wirkt})
		x += d
	var letzte := t * h * 0.2
	var g2 := h * h * 0.05
	for f in ROLLE:
		var w: float = letzte * f * z.randf_range(0.8, 1.2) * (3.0 if weg == EIS else 1.0)
		fluege.append({"von": x, "bis": x + w, "gipfel": g2 * f * 0.6, "wer": -2, "tempo": t, "hoehe": h, "mal": 1, "schweb": 1.0})
		x += w
	return {"fluege": fluege, "weit": x, "reihe": r, "opfer": o}

## Nach dem Wurf. Gibt "geschafft" (Runde weiter), "beule" und "karten".
func werte(weit: float) -> Dictionary:
	letzter = weit
	rekord = maxf(rekord, weit)
	var nah := weit >= ziel()
	var wette := fern and darf_wetten()
	var ja := nah and (not wette or weit >= ziel_fern())
	if not ja:
		beulen += 1
	karten = 2 if ja and wette else 1
	if nah:
		for k in reihe:
			if k.art == ROLLMOPS:
				k.wuchs += 2.0 * k.stufe
	return {"geschafft": nah, "beule": not ja, "vorbei": beulen >= LEBEN, "mond": nah and runde == RUNDEN, "wette": wette}

func weiter() -> void:
	runde += 1
	fern = false

func alle() -> Array[Kerl]:
	var a: Array[Kerl] = reihe.duplicate()
	a.append_array(bank)
	return a

func finde(art: int) -> Kerl:
	for k in alle():
		if k.art == art:
			return k
	return null

func ziehe() -> Array[int]:
	var frei: Array[int] = []
	var habe: Array[int] = []
	for a in ARTEN.size():
		var k := finde(a)
		if k == null:
			frei.append(a)
		elif k.stufe < HOECHSTE:
			habe.append(a)
	var aus: Array[int] = []
	while aus.size() < 3 and frei.size() + habe.size() > 0:
		var topf := habe if habe.size() > 0 and (frei.is_empty() or rng.randf() < 0.45) else frei
		aus.append(topf.pop_at(rng.randi_range(0, topf.size() - 1)))
	return aus

func voll() -> bool:
	return reihe.size() >= plaetze() and bank.size() >= BANK

## Nimmt eine Karte. Wer neu ist, stellt sich hinten an oder geht auf die Bank.
func nimm(art: int) -> Kerl:
	karten -= 1
	var k := finde(art)
	if k != null:
		k.stufe += 1
		return k
	k = Kerl.new(art)
	if reihe.size() < plaetze():
		reihe.append(k)
	else:
		bank.append(k)
	return k

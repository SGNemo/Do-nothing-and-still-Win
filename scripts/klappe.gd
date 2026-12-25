class_name Klappe
extends RefCounted
## Versuch "Klappe!": Regeln ohne Bild. Eine Bühne mit neun Marken, auf jeder höchstens ein Gag.
## Schurken laufen von links nach rechts und stolpern von Gag zu Gag. Solange einer nicht wieder auf die Füße kommt,
## zählt jeder weitere Gag einen Lacher mehr als der davor. Vor jeder Klappe ändert man genau eine Sache.

const MARKEN := 9
const SCHRITT := 1.0 / 30.0
const ROLLEN_MAX := 8
const ROLLE := 40.0 # Sekunden, dann ist die Filmrolle durch

## Weite in Marken, plus ist rechts. sonder: was der Gag noch tut
const GAGS := {
	"banane": {"name": "Bananenschale", "weit": 2, "text": "Rutscht 2 nach rechts."},
	"golem": {"name": "Golem", "weit": 3, "text": "Haut ihn 3 nach rechts."},
	"feder": {"name": "Matratze", "weit": 4, "text": "Schleudert ihn 4 nach rechts."},
	"geist": {"name": "Geist", "weit": -3, "text": "Buh! Er springt 3 zurück."},
	"huhn": {"name": "Suppenhuhn", "weit": -2, "text": "Scheucht ihn 2 zurück."},
	"harke": {"name": "Harke", "weit": -1, "text": "Stiel ins Gesicht, 1 zurück."},
	"kraehen": {"name": "Krähen", "weit": 0, "sonder": "tragen", "text": "Tragen ihn zum nächsten Gag rechts, egal wie weit."},
	"krake": {"name": "Krake", "weit": 1, "sonder": "seife", "text": "1 nach rechts. Eingeseift fliegt er danach immer 1 weiter."},
	"hase": {"name": "Trommelhase", "weit": 1, "sonder": "tusch", "text": "1 nach rechts. Der nächste Gag bringt dreimal so viele Lacher."},
	"bombe": {"name": "Bombenschleim", "weit": 2, "sonder": "bumm", "text": "2 nach rechts. Reißt alle mit, die in der Nähe sind."},
	"falltuer": {"name": "Falltür", "weit": 0, "sonder": "falltuer", "text": "Er fällt hinein und kommt oben an Marke 1 wieder heraus."},
	"klavier": {"name": "Klavier", "weit": 0, "sonder": "klavier", "text": "Schlusspointe: dreimal so viele Lacher, danach ist er platt."},
}
const REGIE := {
	"tritt": {"name": "Tritt vom Star", "text": "Der Kessel steht rechts und tritt jeden einmal 5 zurück."},
	"bohnern": {"name": "Frisch gebohnert", "text": "Auf einer leeren Marke rutscht jeder erst mal eins weiter."},
	"doppel": {"name": "Doppelgänger", "text": "Jeder zweite Schurke kommt doppelt."},
	"zugabe": {"name": "Zugabe", "text": "Jeder Gag klappt bei jedem Schurken einmal öfter."},
	"running": {"name": "Running Gag", "text": "Wer aufsteht, zählt ab der Hälfte weiter statt ab null."},
	"krampf": {"name": "Lachkrampf", "text": "Ab dem sechsten Gag am Stück zählt jeder Lacher doppelt."},
	"wand": {"name": "Gummiwand", "text": "Wer links gegen die Wand fliegt, prallt einmal 2 nach rechts ab."},
	"rempler": {"name": "Rempelei", "text": "Wer in einen anderen hineinfliegt, zählt dreifach."},
}
const SCHURKEN := {
	"teufel": {"figur": "gegner-tintenteufel", "name": "Der Teufel", "schwer": 0},
	"dieb": {"figur": "gegner-krimi-langfinger", "name": "Der Langfinger", "schwer": 0},
	"ganove": {"figur": "gegner-krimi-ganove", "name": "Der Ganove", "schwer": 0},
	"fass": {"figur": "gegner-tintenfass", "name": "Das Tintenfass", "schwer": 1},
	"koloss": {"figur": "gegner-koloss", "name": "Der Amboss", "schwer": 1},
	"auge": {"figur": "gegner-fliegeauge", "name": "Das Auge", "schwer": -1},
}
## ziel: Lacher für einen vollen Saal. rollen: so viele Filmrollen gibt es für die Szene dazu
const SZENEN: Array[Dictionary] = [
	{"name": "Der Teufel kommt", "welt": "friedhof", "wer": ["teufel"], "ziel": 5, "rollen": 6, "abstand": 1.0},
	{"name": "Drei auf einen Streich", "welt": "friedhof", "wer": ["teufel", "teufel", "teufel"], "ziel": 50, "rollen": 3, "abstand": 1.1},
	{"name": "Die schweren Jungs", "welt": "western", "wer": ["fass", "fass", "teufel", "fass", "koloss"], "ziel": 240, "rollen": 3, "abstand": 0.9},
	{"name": "Leichte Beute", "welt": "western", "wer": ["auge", "dieb", "auge", "dieb", "auge", "dieb"], "ziel": 550, "rollen": 3, "abstand": 0.8},
	{"name": "Überfall zu zehnt", "welt": "krimi", "wer": ["ganove", "fass", "auge", "dieb", "ganove", "koloss", "dieb", "auge", "ganove", "fass"], "ziel": 1700, "rollen": 3, "abstand": 0.6},
	{"name": "Die Premiere", "welt": "krimi", "wer": ["teufel", "ganove", "dieb", "teufel", "auge", "fass", "ganove", "dieb", "teufel", "koloss", "auge", "ganove", "teufel", "dieb", "fass", "ganove", "teufel", "auge", "dieb", "ganove", "koloss", "teufel", "dieb", "ganove"], "ziel": 5500, "rollen": 3, "abstand": 0.4},
]

# --- Der Lauf durch den ganzen Film
var wuerfel := RandomNumberGenerator.new()
var buehne: Array = [] # je Marke null oder {"id", "stufe"}
var regie: Array[String] = []
var szene := 0
var rollen := 0
var klappe_nr := 0 # wievielte Klappe dieser Szene
var angebot: Array[String] = []
var verdient := {} # Gag: Lacher im ganzen Film
var bestes := 0 # meiste Lacher in einer Klappe
var laengste := 0 # längste Kette

func neu(saat: int) -> void:
	wuerfel.seed = saat
	buehne.resize(MARKEN)
	buehne.fill(null)
	rollen = SZENEN[0].rollen
	ziehen()

func ziehen() -> void:
	var topf: Array[String] = []
	for id: String in GAGS:
		var selten: bool = GAGS[id].has("sonder")
		if szene == 0 and klappe_nr < 2 and selten:
			continue # erst die einfachen
		for i in 2 if selten else 3:
			topf.append(id)
	angebot.clear()
	while angebot.size() < 3:
		var id: String = topf[wuerfel.randi() % topf.size()]
		if id not in angebot:
			angebot.append(id)

func setzen(id: String, marke: int) -> void:
	var da: Variant = buehne[marke]
	if da != null and da.id == id:
		da.stufe = mini(3, da.stufe + 1)
	else:
		buehne[marke] = {"id": id, "stufe": 1}

func umstellen(von: int, nach: int) -> void:
	var a: Variant = buehne[von]
	var b: Variant = buehne[nach]
	if a != null and b != null and a.id == b.id and a.stufe + b.stufe <= 3:
		b.stufe += a.stufe
		buehne[von] = null
		return
	buehne[von] = b
	buehne[nach] = a

func dreh() -> Dreh:
	var d := Dreh.new()
	d.aufbau(buehne, regie, SZENEN[szene])
	return d

## Nach der Klappe. Gibt "weiter" (Saal voll), "nochmal" oder "aus" zurück.
func gedreht(d: Dreh) -> String:
	klappe_nr += 1
	rollen -= 1
	bestes = maxi(bestes, d.lacher)
	laengste = maxi(laengste, d.laengste)
	for id: String in d.je_gag:
		verdient[id] = int(verdient.get(id, 0)) + int(d.je_gag[id])
	if d.lacher >= int(SZENEN[szene].ziel):
		return "weiter"
	if rollen <= 0:
		return "aus"
	ziehen()
	return "nochmal"

func naechste_szene() -> bool:
	szene += 1
	klappe_nr = 0
	if szene >= SZENEN.size():
		return false
	rollen = mini(ROLLEN_MAX, rollen + int(SZENEN[szene].rollen))
	ziehen()
	return true

func regie_angebot() -> Array[String]:
	var r: Array[String] = []
	for id: String in REGIE:
		if id not in regie:
			r.append(id)
	for i in range(r.size() - 1, 0, -1):
		var j := wuerfel.randi() % (i + 1)
		var t := r[i]
		r[i] = r[j]
		r[j] = t
	return r.slice(0, 3)

# --- Eine Klappe
enum {DRAUSSEN, LAEUFT, GAG, FLIEGT, LIEGT, WEG}

class Schurke:
	var art := "teufel"
	var schwer := 0
	var zustand := DRAUSSEN
	var x := -1.2 # in Marken
	var warte := 0.0
	var t := 0.0
	var dauer := 0.4
	var von := 0.0
	var nach := 0.0
	var hoch := 1.0 # Flughöhe
	var kette := 0
	var seife := 0
	var tusch := 1
	var gebohnert := false
	var getreten := false
	var geprallt := false
	var platt := false
	var genommen := {} # Marke: wie oft schon
	var zuletzt := -1 # auf dieser Marke gerade gelandet
	var marke := -1 # Gag, der ihn gerade hat
	var gerempelt := 0
	var fall := false # kommt aus der Falltür von oben

class Dreh:
	var schurken: Array[Schurke] = []
	var buehne: Array = []
	var regie: Array[String] = []
	var zeit := 0.0
	var lacher := 0
	var laengste := 0
	var je_gag := {}
	var ereignisse: Array[Dictionary] = [] # leert, wer zeichnet
	var fertig := false
	var weg: Array[Dictionary] = [] # Probe: der Weg des Ersten

	func aufbau(b: Array, r: Array[String], s: Dictionary) -> void:
		buehne = b
		regie = r
		var wann := 0.0
		var i := 0
		for art: String in s.wer:
			for n in 2 if "doppel" in r and i % 2 == 0 else 1:
				var k := Schurke.new()
				k.art = art
				k.schwer = SCHURKEN[art].schwer
				k.warte = wann
				schurken.append(k)
				wann += float(s.abstand)
			i += 1

	func alles() -> void:
		while not fertig:
			schritt(SCHRITT)
			ereignisse.clear()

	func schritt(dt: float) -> void:
		if fertig:
			return
		zeit += dt
		fertig = true
		for k in schurken:
			if k.zustand != WEG:
				fertig = false
				_einer(k, dt)
		if zeit >= ROLLE:
			fertig = true

	func _einer(k: Schurke, dt: float) -> void:
		k.t += dt
		match k.zustand:
			DRAUSSEN:
				if zeit >= k.warte:
					k.zustand = LAEUFT
			LAEUFT:
				var vorher := k.x
				k.x += dt * 1.25
				var m := int(floorf(k.x))
				if m >= 0 and m < MARKEN and floorf(vorher) < m and _kann(k, m):
					k.x = m
					_gag(k, m)
				elif k.x > MARKEN - 0.4:
					if not _rand_rechts(k):
						if k.x > MARKEN + 0.6:
							k.zustand = WEG
			GAG:
				if k.t >= k.dauer:
					_los(k)
			FLIEGT:
				var u := minf(1.0, k.t / k.dauer)
				k.x = lerpf(k.von, k.nach, u)
				_rempeln(k)
				if u >= 1.0:
					_landen(k)
			LIEGT:
				if k.t >= k.dauer:
					k.zustand = LAEUFT
					k.platt = false
					k.kette = k.kette / 2 if "running" in regie else 0
					k.seife = 0
					k.tusch = 1
					k.gebohnert = false
					k.x += 0.01

	func _kann(k: Schurke, m: int) -> bool:
		if buehne[m] == null:
			return false
		return int(k.genommen.get(m, 0)) < int(buehne[m].stufe) + (1 if "zugabe" in regie else 0)

	func _lachen(k: Schurke, id: String, mal: int) -> void:
		k.kette += 1
		laengste = maxi(laengste, k.kette)
		var n := k.kette * mal * k.tusch
		k.tusch = 1
		if "krampf" in regie and k.kette >= 6:
			n *= 2
		lacher += n
		je_gag[id] = int(je_gag.get(id, 0)) + n
		ereignisse.append({"was": "lachen", "wer": k, "x": k.x, "n": n, "kette": k.kette, "id": id})

	func _gag(k: Schurke, m: int) -> void:
		k.genommen[m] = int(k.genommen.get(m, 0)) + 1
		k.marke = m
		k.zustand = GAG
		k.t = 0.0
		var id: String = buehne[m].id
		k.dauer = 0.26
		if id == "klavier":
			k.dauer = 0.5
		_lachen(k, id, 3 if id == "klavier" else 1)
		weg.append({"x": float(m), "kette": k.kette, "id": id})
		ereignisse.append({"was": "gag", "wer": k, "marke": m, "id": id})

	func weite(k: Schurke, n: int) -> int:
		var plus := k.seife - k.schwer
		return signi(n) * maxi(1, absi(n) + plus)

	func _los(k: Schurke) -> void:
		var m := k.marke
		k.marke = -1
		var g: Dictionary = GAGS[buehne[m].id]
		match String(g.get("sonder", "")):
			"klavier":
				k.platt = true
				_liegen(k, 1.3)
				return
			"falltuer":
				k.fall = true
				_fliegen(k, 0.0, 0.7, 0.0)
				return
			"tragen":
				var z := m + 1
				while z < MARKEN and not _kann(k, z):
					z += 1
				_fliegen(k, float(z), 0.35 + 0.12 * (z - m), 1.6)
				return
			"seife":
				var n := weite(k, g.weit)
				k.seife += 1
				_fliegen(k, k.x + n, _dauer(n), _hoehe(n))
				return
			"tusch":
				k.tusch = 3
			"bumm":
				for a in schurken:
					if a != k and absf(a.x - k.x) < 1.3 and a.zustand in [LAEUFT, LIEGT] and a.x > -0.6:
						a.platt = false
						if a.zustand == LAEUFT:
							a.kette = maxi(a.kette, 0)
						_lachen(a, "bombe", 1)
						_fliegen(a, roundf(a.x) + weite(a, g.weit), _dauer(2), 1.2)
		var w := weite(k, g.weit)
		_fliegen(k, k.x + w, _dauer(w), _hoehe(w))

	func _dauer(n: int) -> float:
		return 0.34 + 0.09 * absi(n)

	func _hoehe(n: int) -> float:
		return 0.35 + 0.3 * absi(n)

	func _fliegen(k: Schurke, nach: float, dauer: float, hoch: float) -> void:
		k.zustand = FLIEGT
		k.t = 0.0
		k.von = k.x
		k.nach = nach
		k.dauer = dauer
		k.hoch = hoch
		k.zuletzt = -1

	func _liegen(k: Schurke, dauer: float) -> void:
		k.zustand = LIEGT
		k.t = 0.0
		k.dauer = dauer

	func _rand_rechts(k: Schurke) -> bool:
		if "tritt" in regie and not k.getreten:
			k.getreten = true
			k.x = MARKEN - 0.4
			_lachen(k, "tritt", 1)
			ereignisse.append({"was": "tritt", "wer": k})
			_fliegen(k, float(MARKEN - 1 + weite(k, -5)), _dauer(5), 1.9)
			return true
		return false

	func _landen(k: Schurke) -> void:
		k.fall = false
		if k.nach < 0.0:
			k.x = 0.0
			ereignisse.append({"was": "wand", "wer": k})
			if "wand" in regie and not k.geprallt:
				k.geprallt = true
				_lachen(k, "wand", 1)
				_fliegen(k, float(weite(k, 2)), _dauer(3), _hoehe(3))
				return
		if k.nach > MARKEN - 1:
			if _rand_rechts(k):
				return
			k.zustand = LAEUFT # fliegt aus dem Bild
			k.x = maxf(k.x, float(MARKEN))
			return
		var m := int(roundf(k.x))
		k.x = m
		if _kann(k, m):
			_gag(k, m)
			return
		if "bohnern" in regie and not k.gebohnert:
			k.gebohnert = true
			ereignisse.append({"was": "bohnern", "wer": k})
			_fliegen(k, k.x + (signf(k.nach - k.von) if k.nach != k.von else 1.0), 0.32, 0.0)
			return
		weg.append({"x": float(m), "kette": 0, "id": ""})
		ereignisse.append({"was": "plumps", "wer": k})
		_liegen(k, 0.75)

	## Wer in einen anderen hineinfliegt, reißt ihn mit: Der zählt an der Kette des Ersten weiter.
	func _rempeln(k: Schurke) -> void:
		if k.fall or k.hoch > 0.1 and k.t / k.dauer < 0.6 or k.kette < 1:
			return
		for a in schurken:
			if a == k or a.zustand != LAEUFT or a.x < -0.4 or a.gerempelt >= 2 or absf(a.x - k.x) > 0.45:
				continue
			a.gerempelt += 1
			a.kette = maxi(a.kette, mini(k.kette, 12))
			_lachen(a, "rempler", 3 if "rempler" in regie else 1)
			ereignisse.append({"was": "rempler", "wer": a, "von": k})
			var r := 1 if k.nach >= k.von else -1
			_fliegen(a, clampf(roundf(a.x) + weite(a, 2 * r), -1.0, MARKEN), _dauer(2), _hoehe(2))

## Der Weg, den der erste Schurke allein nähme, für die gestrichelte Linie beim Setzen
static func probe(b: Array, r: Array[String], art: String) -> Array[Dictionary]:
	var d := Dreh.new()
	d.aufbau(b, r, {"wer": [art], "abstand": 1.0})
	d.schurken.resize(1)
	d.alles()
	return d.weg

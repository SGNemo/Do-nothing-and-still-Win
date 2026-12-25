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
	"torte": {"name": "Torte", "weit": -2, "mal": 2, "text": "Mitten ins Gesicht: 2 zurück und doppelt so viele Lacher."},
	"skelett": {"name": "Skelett", "weit": 1, "oft": 2, "text": "Stellt ein Bein: 1 nach rechts. Klappt bei jedem Schurken zweimal."},
	"kanone": {"name": "Kanone", "weit": 6, "halt": 0.55, "text": "Schießt ihn 6 nach rechts."},
	"rollmops": {"name": "Rollmops", "weit": 3, "sonder": "rollen", "text": "Rollt ihn 3 nach rechts. Er reißt jeden um, der im Weg steht."},
	"feuer": {"name": "Feuerteufel", "weit": 2, "sonder": "feuer", "text": "2 nach rechts. Mit brennender Hose zählt jeder weitere Gag wie zwei."},
	"pilz": {"name": "Pilz", "weit": 0, "sonder": "pilz", "text": "Wirft ihn dahin zurück, wo er hergeflogen kam."},
	"irrlicht": {"name": "Irrlicht", "weit": 1, "sonder": "blind", "text": "1 nach rechts. Geblendet fliegt er beim nächsten Gag falsch herum."},
	"drehtuer": {"name": "Drehtür", "weit": 1, "mal_gag": 3, "halt": 0.6, "text": "Drei Runden, zählt wie drei Gags. Dann 1 nach rechts."},
	"wippe": {"name": "Wippe", "weit": 0, "sonder": "wippe", "text": "Wirft ihn noch mal genauso weit, wie er gerade geflogen ist."},
	"magnet": {"name": "Magnet", "weit": 0, "sonder": "ziehen", "text": "Zieht ihn zum nächsten Gag links, egal wie weit."},
	"eimer": {"name": "Wassereimer", "weit": 2, "sonder": "nass", "text": "2 nach rechts. Nass rutscht er auf der nächsten leeren Marke weiter."},
	"mausefalle": {"name": "Mausefalle", "weit": 1, "sonder": "falle", "text": "1 nach rechts. Bleibt an ihm hängen: Jeder weitere Gag bringt 3 Lacher extra."},
}
## Kommt einer aus dem ersten Gag direkt in den zweiten, passiert mehr. mal: Lacher, weit: so viel weiter, mit: reißt alle im Umkreis mit,
## sonder: weiter = bis zum nächsten Gag, neu = alle Gags klappen bei ihm noch einmal, heil = das Klavier beendet nichts
const KOMBIS := {
	"krake>banane": {"name": "Seifenoper", "mal": 3, "sonder": "weiter", "text": "Er rutscht bis zum nächsten Gag."},
	"eimer>feuer": {"name": "Dampfkessel", "mal": 3, "weit": 3, "mit": 1.5, "text": "Es zischt, und alle in der Nähe fliegen mit."},
	"feuer>bombe": {"name": "Feuerwerk", "mal": 3, "mit": 3.2, "text": "Reißt die halbe Bühne mit."},
	"feder>klavier": {"name": "Klavierkonzert", "mal": 2, "sonder": "heil", "text": "Er springt aus dem Klavier wieder heraus und stolpert weiter."},
	"geist>falltuer": {"name": "Vor Schreck im Boden", "mal": 2, "sonder": "neu", "text": "Alle Gags klappen bei ihm noch einmal."},
	"torte>huhn": {"name": "Frühstück", "mal": 5, "text": "Das Huhn pickt die Torte ab. Fünfmal so viele Lacher."},
	"golem>wippe": {"name": "Volltreffer", "mal": 3, "weit": 2, "text": "Fliegt 2 weiter."},
	"kanone>magnet": {"name": "Kanonenkugel am Band", "mal": 4, "mit": 1.5, "text": "Kommt zurück und nimmt alle an der Landestelle mit."},
	"skelett>drehtuer": {"name": "Knochenmühle", "mal": 3, "text": "Dreht dreimal so schnell."},
	"mausefalle>geist": {"name": "Massenpanik", "mal": 2, "mit": 2.5, "text": "Sein Schrei jagt alle anderen mit zurück."},
	"irrlicht>harke": {"name": "Blinde Kuh", "mal": 5, "sonder": "weiter", "text": "Er tappt weiter bis zum nächsten Gag."},
	"rollmops>kraehen": {"name": "Fliegender Fisch", "mal": 3, "mit": 1.6, "text": "Die Krähen nehmen gleich alle mit."},
}
const EINFACH: Array[String] = ["banane", "golem", "feder", "geist", "huhn", "harke", "torte", "skelett", "kanone"]
## Wie lange und wie hoch er nach diesem Gag fliegt, gegenüber dem Üblichen
const FLUG := {"banane": [0.85, 0.05], "golem": [0.8, 0.5], "feder": [1.45, 1.6], "geist": [1.2, 0.0], "huhn": [1.2, 0.35], "harke": [1.3, 0.05], "krake": [1.2, 0.0], "hase": [1.3, 0.5], "bombe": [1.15, 1.3], "torte": [1.0, 0.35], "skelett": [1.1, 0.6], "kanone": [0.7, 0.45], "rollmops": [1.0, 0.0], "feuer": [1.0, 0.0], "pilz": [1.25, 1.3], "irrlicht": [1.3, 0.0], "drehtuer": [1.2, 0.0], "wippe": [1.25, 1.5], "eimer": [0.9, 0.05], "mausefalle": [1.2, 0.7]}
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
	"feinschmecker": {"figur": "boss-feinschmecker", "name": "Der Feinschmecker", "schwer": 0},
	"schattenmann": {"figur": "boss-krimi-schattenmann", "name": "Der Schattenmann", "schwer": 0},
	"kommissar": {"figur": "boss-krimi-kommissar", "name": "Der Kommissar", "schwer": 0},
	"obermotte": {"figur": "boss-krimi-obermotte", "name": "Die Obermotte", "schwer": 0},
}
## Stars mit eigener Macke. Sie kommen als Erste, deshalb zeigt die gestrichelte Linie ihren Weg.
const STARS := {
	"feinschmecker": {"titel": "Der Feinschmecker hat Hunger", "text": "Er frisst jeden Gag, der ihn erwischt hat.", "ziel": [36, 2600]},
	"schattenmann": {"titel": "Der Schattenmann taucht auf", "text": "Er kommt mitten auf der Bühne aus dem Boden.", "ziel": [95, 12000]},
	"kommissar": {"titel": "Der Kommissar ermittelt", "text": "Er versiegelt, wo es zuletzt am lautesten war.", "ziel": [80, 8500]},
	"obermotte": {"titel": "Die Obermotte flattert", "text": "Bei ihr wirkt jeder Gag andersherum: rechts ist links.", "ziel": [85, 11000]},
}
## Was der Saal in dieser Szene sehen will. ziel: je Platz im Film (Szene 2, 4, 5)
const WUENSCHE := {
	"licht": {"titel": "Im Rampenlicht", "text": "Der Saal sieht nur, was im Scheinwerfer passiert.", "ziel": {1: 75, 3: 320, 4: 1100}},
	"alle": {"titel": "Keiner bleibt trocken", "text": "Jeder Schurke muss %d Gags am Stück abbekommen.", "ziel": {1: 4, 3: 8, 4: 11}},
	"atem": {"titel": "In einem Rutsch", "text": "Einer muss %d Gags am Stück abbekommen, ohne aufzustehen.", "ziel": {1: 7, 3: 15, 4: 20}},
	"baustelle": {"titel": "Vorsicht, Baustelle", "text": "Drei Marken sind gesperrt. Was dort steht, tut nichts.", "ziel": {1: 95, 3: 480, 4: 1050}},
}
## Die sechs Plätze im Film. art: lachen, wunsch (aus WUENSCHE gezogen), star (aus STARS gezogen, nur seine Lacher zählen)
## oder premiere (Star und alle anderen, alles zählt). ziel: Lacher für einen vollen Saal. rollen: Filmrollen dazu
const PLAN: Array[Dictionary] = [
	{"art": "lachen", "name": "Der Teufel kommt", "welt": "friedhof", "wer": ["teufel", "teufel", "teufel"], "ziel": 26, "rollen": 6, "abstand": 0.9},
	{"art": "wunsch", "welt": "friedhof", "wer": ["teufel", "dieb", "teufel", "dieb", "teufel"], "rollen": 3, "abstand": 1.1},
	{"art": "star", "welt": "western", "wer": ["fass", "teufel", "dieb", "fass"], "rollen": 3, "abstand": 1.4},
	{"art": "wunsch", "welt": "western", "wer": ["auge", "dieb", "auge", "dieb", "auge", "dieb"], "rollen": 3, "abstand": 0.8},
	{"art": "wunsch", "welt": "krimi", "wer": ["ganove", "fass", "auge", "dieb", "ganove", "koloss", "dieb", "auge", "ganove", "fass"], "rollen": 3, "abstand": 0.6},
	{"art": "premiere", "welt": "krimi", "wer": ["ganove", "dieb", "teufel", "auge", "fass", "ganove", "dieb", "teufel", "koloss", "auge", "ganove", "teufel", "dieb", "fass", "ganove", "teufel", "auge", "dieb", "ganove", "koloss", "teufel", "dieb"], "rollen": 3, "abstand": 0.4, "rolle": 50.0},
]

# --- Der Lauf durch den ganzen Film
var wuerfel := RandomNumberGenerator.new()
var buehne: Array = [] # je Marke null oder {"id", "stufe"}
var regie: Array[String] = []
var szenen: Array[Dictionary] = [] # die sechs dieses Films
var szene := 0
var siegel := -1 # Marke, die der Kommissar gesperrt hat
var rollen := 0
var klappe_nr := 0 # wievielte Klappe dieser Szene
var angebot: Array[String] = []
var fundus: Array[String] = [] # diese Gags gibt es in diesem Film
var verdient := {} # Gag: Lacher im ganzen Film
var bestes := 0 # meiste Lacher in einer Klappe
var laengste := 0 # längste Kette

func neu(saat: int) -> void:
	wuerfel.seed = saat
	buehne.resize(MARKEN)
	buehne.fill(null)
	_drehplan()
	rollen = szenen[0].rollen
	_fundus()
	_requisite()
	ziehen()

## Jeder Film hat andere Szenen: drei der vier Wünsche und zwei der vier Stars
func _drehplan() -> void:
	var wuensche := _gemischt(WUENSCHE.keys())
	var stars := _gemischt(STARS.keys())
	szenen.clear()
	for i in PLAN.size():
		var s := PLAN[i].duplicate(true)
		match String(s.art):
			"lachen":
				s.text = "Bring den ganzen Saal zum Lachen."
			"wunsch":
				_wunsch(s, i, wuensche.pop_back())
			"star", "premiere":
				_star(s, stars.pop_back())
		szenen.append(s)

func _wunsch(s: Dictionary, platz: int, id: String) -> void:
	s.wunsch = id
	s.name = WUENSCHE[id].titel
	s.text = WUENSCHE[id].text
	s.ziel = WUENSCHE[id].ziel[platz]
	if id in ["alle", "atem"]:
		s.text = s.text % s.ziel
	if id == "alle":
		s.je = s.ziel
		s.ziel = s.je * s.wer.size()
	if id == "licht":
		var m := wuerfel.randi_range(2, 5)
		s.licht = [m, m + 1, m + 2]
	if id == "baustelle":
		s.sperre = [[1, 4, 6], [2, 4, 7], [1, 3, 6], [3, 4, 5]][wuerfel.randi() % 4]

func _star(s: Dictionary, id: String) -> void:
	s.star = id
	s.text = STARS[id].text + (" Nur sein Stolpern zählt." if s.art == "star" and id != "obermotte" else " Nur ihr Stolpern zählt." if s.art == "star" else "")
	s.name = STARS[id].titel if s.art == "star" else "Die Premiere mit " + {"feinschmecker": "dem Feinschmecker", "schattenmann": "dem Schattenmann", "kommissar": "dem Kommissar", "obermotte": "der Obermotte"}[id]
	s.ziel = STARS[id].ziel[0 if s.art == "star" else 1]
	s.wer = [id] + s.wer

func _gemischt(a: Array) -> Array:
	var r := a.duplicate()
	for i in range(r.size() - 1, 0, -1):
		var j := wuerfel.randi() % (i + 1)
		var t: Variant = r[i]
		r[i] = r[j]
		r[j] = t
	return r

## Marken, auf denen gerade kein Gag zündet
func gesperrt() -> Array:
	var r: Array = szenen[szene].get("sperre", []).duplicate()
	if siegel >= 0:
		r.append(siegel)
	return r

## Der Kommissar versiegelt die lauteste Marke. Vor der ersten Klappe schaut er sich an, was dasteht.
func _versiegeln(je: Dictionary) -> void:
	siegel = -1
	if szenen[szene].get("star", "") != "kommissar":
		return
	if je.is_empty():
		var d := dreh()
		d.alles()
		je = d.je_marke
	var bw := 0
	for m: int in je:
		if int(je[m]) > bw:
			bw = je[m]
			siegel = m

## Jeder Film hat seinen eigenen Fundus: drei bis vier vollständige Kombis, dazu einfache Gags, zusammen vierzehn
func _fundus() -> void:
	fundus.clear()
	var paare := KOMBIS.keys()
	while fundus.size() < 7:
		for id: String in paare.pop_at(wuerfel.randi() % paare.size()).split(">"):
			if id not in fundus:
				fundus.append(id)
	var rest: Array = GAGS.keys()
	var einfache := 0
	for id in fundus:
		einfache += 1 if id in EINFACH else 0
	while fundus.size() < 14:
		var id: String = rest.pop_at(wuerfel.randi() % rest.size())
		if id in fundus or einfache < 6 and id not in EINFACH:
			if id not in fundus:
				rest.append(id)
			continue
		einfache += 1 if id in EINFACH else 0
		fundus.append(id)

## Drei einfache Gags stehen schon da, gleich die erste Klappe soll was zeigen
func _requisite() -> void:
	var einfache: Array = fundus.filter(func(id: String) -> bool: return id in EINFACH)
	for m: int in [1, 4, 6]:
		setzen(einfache.pop_at(wuerfel.randi() % einfache.size()), m)

func ziehen() -> void:
	var topf: Array[String] = []
	for id in fundus:
		if szene == 0 and klappe_nr < 2 and id not in EINFACH:
			continue # erst die einfachen
		var n := 2
		for b: Variant in buehne:
			if b != null and (b.id == id or KOMBIS.has(b.id + ">" + id) or KOMBIS.has(id + ">" + b.id)):
				n += 1 # was zur Bühne passt, kommt öfter
		for i in n:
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
	d.aufbau(buehne, regie, szenen[szene], gesperrt())
	return d

## Nach der Klappe. Gibt "weiter" (Saal voll), "nochmal" oder "aus" zurück.
func gedreht(d: Dreh) -> String:
	klappe_nr += 1
	rollen -= 1
	bestes = maxi(bestes, d.lacher)
	laengste = maxi(laengste, d.laengste)
	for id: String in d.je_gag:
		verdient[id] = int(verdient.get(id, 0)) + int(d.je_gag[id])
	if d.voll():
		return "weiter"
	if rollen <= 0:
		return "aus"
	_versiegeln(d.je_marke)
	ziehen()
	return "nochmal"

func naechste_szene() -> bool:
	szene += 1
	klappe_nr = 0
	if szene >= szenen.size():
		return false
	rollen = mini(ROLLEN_MAX, rollen + int(szenen[szene].rollen))
	_versiegeln({})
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
	var star := ""
	var beste := 0 # längste Kette in dieser Klappe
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
	var letzter := "" # Gag davor, für die Kombis
	var stil := "" # so fliegt er gerade
	var kombi := {} # wirkt beim Abflug
	var kombis := [] # hatte er schon
	var flug := 0 # letzte Weite in Marken
	var brennt := false
	var nass := false
	var blind := false
	var falle := 0
	var russ := false
	var torte := false
	var fall := false # kommt aus der Falltür von oben

class Dreh:
	var schurken: Array[Schurke] = []
	var buehne: Array = []
	var regie: Array[String] = []
	var zeit := 0.0
	var laenge := ROLLE
	var lacher := 0
	var laengste := 0
	var je_gag := {}
	var ereignisse: Array[Dictionary] = [] # leert, wer zeichnet
	var fertig := false
	var plan := {} # die Szene
	var sperre: Array = [] # Marken ohne Wirkung
	var gefressen := {}
	var je_marke := {}
	var zaehlt := 0 # Lacher, die der Saal in dieser Szene gelten lässt
	var weg: Array[Dictionary] = [] # Probe: der Weg des Ersten

	func aufbau(b: Array, r: Array[String], s: Dictionary, zu: Array = []) -> void:
		buehne = b
		plan = s
		sperre = zu
		regie = r
		var wann := 0.0
		var i := 0
		laenge = float(s.get("rolle", ROLLE))
		for art: String in s.wer:
			for n in 2 if "doppel" in r and i % 2 == 0 and not STARS.has(art) else 1:
				var k := Schurke.new()
				k.art = art
				k.schwer = SCHURKEN[art].schwer
				k.star = art if STARS.has(art) else ""
				if art == "schattenmann":
					k.x = 3.55
				k.warte = wann
				schurken.append(k)
				wann += float(s.abstand)
			i += 1

	## So weit ist der Saal: je nach Szene Lacher, die längste Kette oder wie viele schon genug abbekommen haben
	func wert() -> int:
		match String(plan.get("wunsch", "")):
			"atem":
				return laengste
			"alle":
				var n := 0
				for k in schurken:
					n += mini(k.beste, int(plan.je))
				return n
		return zaehlt

	func ziel() -> int:
		return int(plan.je) * schurken.size() if plan.get("wunsch", "") == "alle" else int(plan.ziel)

	func voll() -> bool:
		return wert() >= ziel()

	func gilt(k: Schurke) -> bool:
		if plan.art == "star":
			return k.star != ""
		return not plan.has("licht") or int(roundf(k.x)) in plan.licht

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
		if zeit >= laenge or plan.art == "star" and schurken[0].zustand == WEG:
			fertig = true

	func _einer(k: Schurke, dt: float) -> void:
		k.t += dt
		match k.zustand:
			DRAUSSEN:
				if zeit >= k.warte and (k.star == "schattenmann" or _tuer_frei()):
					k.zustand = LAEUFT
			LAEUFT:
				var vorher := k.x
				k.x += dt * _tempo(k)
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
					_aufgestanden(k)
					k.x += 0.01

	## Am Eingang ist nur Platz für zwei, sonst steht alles auf einem Haufen
	func _tuer_frei() -> bool:
		var n := 0
		for a in schurken:
			if a.zustand in [LAEUFT, GAG, LIEGT] and a.x < 0.45:
				n += 1
		return n < 2

	func _aufgestanden(k: Schurke) -> void:
		k.seife = 0
		k.tusch = 1
		k.gebohnert = false
		k.letzter = ""
		k.stil = ""
		k.brennt = false
		k.nass = false
		k.blind = false
		k.falle = 0
		k.russ = false
		k.torte = false

	## Zu Fuß geht es zügig: bis zum nächsten Gag im Laufschritt, ohne weiteren Gag vor sich rennt er hinaus
	func _tempo(k: Schurke) -> float:
		for m in range(maxi(0, ceili(k.x)), MARKEN):
			if _kann(k, m):
				return 1.7 if m - k.x < 1.2 else 3.2
		return 4.2

	func _kann(k: Schurke, m: int) -> bool:
		if buehne[m] == null or m in sperre or gefressen.has(m):
			return false
		return int(k.genommen.get(m, 0)) < int(buehne[m].stufe) + int(GAGS[buehne[m].id].get("oft", 1)) - 1 + (1 if "zugabe" in regie else 0) + (1 if k.star != "" and k.star != "feinschmecker" else 0)

	func _lachen(k: Schurke, id: String, mal: int) -> void:
		k.kette += 2 if k.brennt else 1
		laengste = maxi(laengste, k.kette)
		k.beste = maxi(k.beste, k.kette)
		var n := k.kette * mal * k.tusch + 3 * k.falle
		k.tusch = 1
		if "krampf" in regie and k.kette >= 6:
			n *= 2
		lacher += n
		if gilt(k):
			zaehlt += n
			if k.marke >= 0:
				je_marke[k.marke] = int(je_marke.get(k.marke, 0)) + n
		je_gag[id] = int(je_gag.get(id, 0)) + n
		ereignisse.append({"was": "lachen", "wer": k, "x": k.x, "n": n, "kette": k.kette, "id": id, "gilt": gilt(k)})

	func _gag(k: Schurke, m: int) -> void:
		k.genommen[m] = int(k.genommen.get(m, 0)) + 1
		k.marke = m
		k.zustand = GAG
		k.t = 0.0
		var id: String = buehne[m].id
		var g: Dictionary = GAGS[id]
		k.dauer = float(g.get("halt", 0.26))
		if id == "klavier":
			k.dauer = 0.5
		k.stil = id
		k.kombi = {}
		var paar := k.letzter + ">" + id
		var mal := int(g.get("mal", 1))
		if KOMBIS.has(paar) and paar not in k.kombis:
			k.kombis.append(paar)
			k.kombi = KOMBIS[paar]
			mal *= int(k.kombi.mal)
			k.dauer += 0.15
			if k.kombi.get("sonder", "") == "neu":
				k.genommen.clear()
				k.genommen[m] = 1
			ereignisse.append({"was": "kombi", "wer": k, "paar": paar})
		k.letzter = id
		if id == "klavier":
			mal *= 3
		for i in int(g.get("mal_gag", 1)):
			_lachen(k, id, mal)
		weg.append({"x": float(m), "kette": k.kette, "id": id, "kombi": paar if not k.kombi.is_empty() else ""})
		ereignisse.append({"was": "gag", "wer": k, "marke": m, "id": id})

	func weite(k: Schurke, n: int) -> int:
		var plus := k.seife - k.schwer
		return signi(n) * maxi(1, absi(n) + plus)

	func _los(k: Schurke) -> void:
		var m := k.marke
		k.marke = -1
		var id: String = buehne[m].id
		var g: Dictionary = GAGS[id]
		var w := weite(k, g.weit) if g.weit != 0 else 0
		var sonder := String(g.get("sonder", ""))
		var kombi := k.kombi
		k.kombi = {}
		if k.star == "feinschmecker":
			gefressen[m] = true
			ereignisse.append({"was": "gefressen", "wer": k, "marke": m})
		var blind := k.blind != (k.star == "obermotte")
		k.blind = false
		match sonder:
			"klavier":
				if kombi.get("sonder", "") != "heil":
					k.platt = true
					_liegen(k, 1.3)
					return
				w = -3
			"falltuer":
				k.fall = true
				_fliegen(k, 0.0, 0.9, 0.0)
				return
			"tragen", "ziehen":
				var r := 1 if (sonder == "tragen") != blind else -1
				var z := m + r
				while z >= 0 and z < MARKEN and not _kann(k, z):
					z += r
				_mitreissen(k, kombi, r * 2)
				k.flug = z - m
				_fliegen(k, float(z), 0.35 + 0.12 * absi(z - m), 1.6 if sonder == "tragen" else 0.15)
				return
			"pilz":
				w = -k.flug if k.flug != 0 else -2
			"wippe":
				w = k.flug if k.flug != 0 else 2
			"seife":
				k.seife += 1
			"tusch":
				k.tusch = 3
			"feuer":
				k.brennt = true
				k.nass = false
			"blind":
				k.blind = true
			"nass":
				k.nass = true
				k.brennt = false
				k.russ = false
				k.torte = false
			"falle":
				k.falle += 1
			"bumm":
				k.russ = true
				_mitreissen(k, {"mit": 1.3} if kombi.is_empty() else kombi, w)
				kombi = {}
		if id == "torte":
			k.torte = true
		if blind:
			w = -w
		w += signi(w) * int(kombi.get("weit", 0))
		if kombi.get("sonder", "") == "weiter":
			var r := signi(w)
			var z := m + r
			while z >= 0 and z < MARKEN and not _kann(k, z):
				z += r
			w = z - m
		_mitreissen(k, kombi, w)
		k.flug = w
		var f: Array = FLUG.get(id, [1.0, 1.0])
		_fliegen(k, k.x + w, _dauer(w) * float(f[0]), _hoehe(w) * float(f[1]))

	func _mitreissen(k: Schurke, kombi: Dictionary, w: int) -> void:
		if not kombi.has("mit"):
			return
		for a in schurken:
			if a != k and a.zustand in [LAEUFT, LIEGT] and absf(a.x - k.x) < float(kombi.mit) and a.x > -0.6:
				a.platt = false
				a.stil = "bombe"
				_lachen(a, "bombe", 1)
				_fliegen(a, clampf(roundf(a.x) + weite(a, 2 * signi(w)), -1.0, MARKEN), _dauer(2), 1.2)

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
			k.stil = "golem"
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
		if k.nass or "bohnern" in regie and not k.gebohnert:
			if k.nass:
				k.nass = false
			else:
				k.gebohnert = true
			k.stil = "banane"
			ereignisse.append({"was": "bohnern", "wer": k})
			_fliegen(k, k.x + (signf(k.nach - k.von) if k.nach != k.von else 1.0), 0.32, 0.0)
			return
		weg.append({"x": float(m), "kette": 0, "id": ""})
		ereignisse.append({"was": "plumps", "wer": k})
		_liegen(k, 0.6)

	## Wer in einen anderen hineinfliegt, reißt ihn mit: Der zählt an der Kette des Ersten weiter.
	func _rempeln(k: Schurke) -> void:
		if k.fall or k.hoch > 0.1 and k.t / k.dauer < 0.6 or k.kette < 1:
			return
		for a in schurken:
			if a == k or a.zustand != LAEUFT or a.x < -0.4 or a.gerempelt >= 2 and k.stil != "rollmops" or absf(a.x - k.x) > 0.45:
				continue
			a.gerempelt += 1
			a.stil = "rempler"
			a.kette = maxi(a.kette, mini(k.kette, 12))
			_lachen(a, "rempler", 3 if "rempler" in regie else 1)
			ereignisse.append({"was": "rempler", "wer": a, "von": k})
			var r := 1 if k.nach >= k.von else -1
			_fliegen(a, clampf(roundf(a.x) + weite(a, 2 * r), -1.0, MARKEN), _dauer(2), _hoehe(2))

## Der Weg, den der erste Schurke allein nähme, für die gestrichelte Linie beim Setzen
func probe(b: Array) -> Array[Dictionary]:
	var d := Dreh.new()
	d.aufbau(b, regie, szenen[szene], gesperrt())
	d.schurken.resize(1)
	d.alles()
	return d.weg

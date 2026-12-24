class_name Save
extends RefCounted
## Der Spielstand. Geschrieben wird immer erst eine neue Datei, dann getauscht, die alte bleibt als Sicherung.
## Neue Versionen: VERSION hochzählen und in _upgrade einen Schritt ergänzen, nie alte Schritte ändern.

const VERSION := 1
const FILE := "spielstand.json"
const RUN_FILE := "lauf.json"

var dir := "user://"
var note := "" # Meldung beim Laden, die das Kino zeigt
var data := {}

static func fresh() -> Dictionary:
	return {"version": VERSION, "ruhm": 0, "aufgaben": [], "relikte": [],
		"varianten": {}, # Truppe -> {"stufe": gekaufte Rollen 0 bis 2, "wahl": Rolle im nächsten Run}, siehe variante.gd
		"kessel": "alt", "welt": "suppe",
		"buch": {"truppen": [], "mischungen": [], "fundstuecke": [], "bosse": [], "zusammenspiele": []},
		"stufe": 0, "stufe_frei": 0, # Schwierigkeit: gewählt und höchste offene, siehe Meta.STUFEN
		"zahlen": {"runs": 0, "siege": 0, "gegner": 0, "welle": 0, "western": 0, "siege_western": 0, "krimi": 0, "siege_krimi": 0, "stempel": {}},
		"sprache": "", "ton": true, "musik": 60, "geraeusche": 80, "filmklang": 80, "filmlook": 2, # Kinofilter: 0 aus bis 3 stark
		"ruhig": false, "vollbild": false, "schrift": false, # weniger Wackeln, Vollbild, große Schrift
		"zoom": 1.0, # im Kampf, 1 ist normal, kleiner ist näher
		"klein": {"groesse": 0, "schirm": -1, "x": 1.0, "y": 1.0, "zoom": 1.0}, # kleines Fenster, siehe fenster.gd
		"gesehen": [], # Tipps für neue Spieler, siehe einstieg.gd
		"zettel": [], "zettel_an": -1, # Merkzettel: bis zu drei Builds aus früheren Runs, siehe merken()
		"angesehen": {"aufgaben": [], "buch": [], "kessel": [], "filme": [], "stufe": []}, # was im Kino nicht mehr als neu gilt, siehe neu()
		"laeufe": [], # die letzten Runs, der neueste zuerst, siehe lauf_von()
		"letzter_lauf": "",
		"kampf": 2} # seit 0.30 der neue Kampf. Fehlt das, kommt der Stand von früher, siehe _load()

func _init(where := "user://") -> void:
	dir = where if where.ends_with("/") else where + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	_load()

# ---------------------------------------------------------------- Lesen

static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var j := JSON.new() # meldet kaputte Dateien nicht als Fehler
	if j.parse(FileAccess.get_file_as_string(path)) != OK or not j.data is Dictionary:
		return {}
	return j.data

func _load() -> void:
	var found := {}
	var any := false
	for ending: String in ["", ".neu", ".alt"]: # die beste lesbare Fassung zählt
		var path := dir + FILE + ending
		any = any or FileAccess.file_exists(path)
		var d := read_json(path)
		if d.has("version"):
			found = d
			if ending != "" and FileAccess.file_exists(dir + FILE):
				note = "Der Spielstand war beschädigt. Die Sicherung ist geladen."
			break
	if found.is_empty():
		if any: # nichts lesbar: aufheben statt überschreiben
			DirAccess.rename_absolute(_abs(FILE), _abs(FILE + ".kaputt"))
			note = "Der Spielstand war nicht mehr lesbar. Es geht von vorn los."
		found = _from_prototype()
	var v := int(found.get("version", 0))
	if v > VERSION: # von einer neueren Fassung des Spiels: Kopie aufheben
		write(dir + "spielstand-v%d.json" % v, found)
		note = "Dieser Spielstand kommt aus einer neueren Version. Eine Kopie ist aufgehoben."
	elif v < VERSION:
		_upgrade(found, v)
	if any and not found.is_empty() and not found.has("kampf"): # Stand aus der Zeit vor dem neuen Kampf: gilt weiter, eine Kopie bleibt liegen
		write(dir + "spielstand-vor-0.30.json", found)
	data = _clean(found)

func _upgrade(d: Dictionary, _from: int) -> void:
	# Hier kommen spätere Schritte hinein: if _from < 2: …
	d.version = VERSION

## Füllt fehlende Felder auf und wirft weg, was es nicht mehr gibt. Unbekannte Felder bleiben erhalten.
func _clean(d: Dictionary) -> Dictionary:
	var base := fresh()
	var kennt_neu := d.has("angesehen") # ältere Stände: alles gilt als gesehen, sonst wehen überall Fähnchen
	if not d.has("gesehen") and d.get("zahlen") is Dictionary and int(d.zahlen.get("runs", 0)) >= 3: # kennt das Spiel schon
		d.gesehen = Einstieg.TEXT.keys()
	if not d.has("filmlook") and d.get("film") is bool and not d.film: # früher gab es nur an und aus
		d.filmlook = 0
	for k: String in base:
		if not d.has(k) or not _same_kind(d[k], base[k]):
			d[k] = base[k]
		elif base[k] is Dictionary:
			for k2: String in base[k]:
				if not d[k].has(k2) or not _same_kind(d[k][k2], base[k][k2]):
					d[k][k2] = base[k][k2]
	d.version = VERSION
	d.ruhm = maxi(0, int(d.ruhm))
	d.aufgaben = _known(d.aufgaben, Meta.TASKS.map(func(t: Dictionary) -> String: return t.id))
	d.relikte = _known(d.relikte, Meta.RELICS.map(func(r: Dictionary) -> String: return r.id))
	for i in Meta.BOOK_KEYS.size():
		d.buch[Meta.BOOK_KEYS[i]] = _known(d.buch[Meta.BOOK_KEYS[i]], Meta.BOOK_IDS[i])
	data = d
	set_relics(Meta.supported(relics()))
	var rollen: Dictionary = d.varianten
	d.varianten = {}
	for id: Variant in rollen:
		if Meta.T_IDS.has(id) and rollen[id] is Dictionary:
			var st := clampi(int(rollen[id].get("stufe", 0)), 0, 2)
			if st > 0:
				d.varianten[id] = {"stufe": st, "wahl": clampi(int(rollen[id].get("wahl", 0)), 0, st)}
	if glory_free() < 0: # Preise haben sich geändert: alles zurückgeben, neu verteilen kostet nichts
		d.relikte = []
	if glory_free() < 0:
		d.varianten = {}
	d.stufe_frei = clampi(int(d.stufe_frei), 1 if int(d.zahlen.siege) > 0 else 0, Meta.STUFEN.size() - 1)
	d.stufe = clampi(int(d.stufe), 0, d.stufe_frei)
	d.zettel = d.zettel.filter(_zettel_heil).slice(0, ZETTEL)
	d.zettel_an = clampi(int(d.zettel_an), -1, d.zettel.size() - 1)
	d.laeufe = d.laeufe.filter(_lauf_heil).slice(0, LAEUFE)
	if not pot_open(pot()):
		d.kessel = "alt"
	if not world_open(world()):
		d.welt = Meta.WORLDS[0].id
	if not kennt_neu:
		for was: String in base.angesehen:
			d.angesehen[was] = stand(was)
	return d

static func _same_kind(a: Variant, b: Variant) -> bool:
	return typeof(a) == typeof(b) or (a is float and b is int)

static func _known(list: Array, all: Array) -> Array:
	var out: Array = []
	for id: Variant in list:
		if id is String and all.has(id) and not out.has(id):
			out.append(id)
	return out

## Die Prototypen bis Version 8 haben nur mitgezählt. Das wird übernommen.
static var old_file := OS.get_data_dir().path_join("Godot" if OS.has_feature("windows") else "godot").path_join("app_userdata/Nicht umrühren!/statistik.json")

func _from_prototype() -> Dictionary:
	var d := fresh()
	var o := read_json(old_file)
	if o.is_empty():
		return d
	var part := func(k: String) -> Dictionary: return o[k] if o.get(k) is Dictionary else {}
	d.ruhm = int(o.get("ruhm", 0))
	var runs: Dictionary = part.call("runs")
	d.zahlen.siege = int(runs.get("gewonnen", 0))
	d.zahlen.runs = d.zahlen.siege + int(runs.get("verloren", 0))
	var names: Array = [Sim.T_NAMES.slice(0, Sim.KINDS), Sim.T_NAMES.slice(Sim.KNOCHEN, Sim.ALL_KINDS), Sim.FINDS.map(func(f: Array) -> String: return f[0]),
		Meta.BOSS_KINDS.map(func(k: int) -> String: return Sim.E_NAMES[k])]
	for i in 4:
		var seen: Dictionary = part.call(Meta.BOOK_KEYS[i])
		for n in names[i].size():
			if seen.has(names[i][n]):
				d.buch[Meta.BOOK_KEYS[i]].append(Meta.BOOK_IDS[i][n])
	if d.zahlen.runs > 0:
		d.aufgaben.append("premiere")
		note = "Dein Fortschritt aus dem Prototyp ist übernommen."
	for b: String in d.buch.bosse:
		d.aufgaben.append(b)
	if not d.buch.mischungen.is_empty():
		d.aufgaben.append("geheimrezept")
	if d.zahlen.siege >= 3:
		d.aufgaben.append("happyend")
	return d

# ---------------------------------------------------------------- Schreiben

func _abs(f: String) -> String:
	return ProjectSettings.globalize_path(dir + f)

static func write(path: String, d: Dictionary) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d, "\t"))
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	return ok

func store() -> bool:
	if not write(dir + FILE + ".neu", data) or read_json(dir + FILE + ".neu").is_empty():
		push_warning("Spielstand konnte nicht geschrieben werden")
		return false
	if not read_json(dir + FILE).is_empty(): # nur eine lesbare Fassung wird zur Sicherung
		DirAccess.rename_absolute(_abs(FILE), _abs(FILE + ".alt"))
	return DirAccess.rename_absolute(_abs(FILE + ".neu"), _abs(FILE)) == OK

# ---------------------------------------------------------------- Fortschritt

func done(id: String) -> bool:
	return data.aufgaben.has(id)

func pot_open(i: int) -> bool:
	return i == 0 or done(Meta.unlocked_by("kessel", i).id)

func pot() -> int:
	return Meta.pot_index(data.kessel)

func set_pot(i: int) -> void:
	if pot_open(i):
		data.kessel = Meta.POTS[i].id
		store()

## Die anderen Filme laufen, sobald der erste Boss von Welt 1 einmal besiegt war.
func world_open(i: int) -> bool:
	return i == 0 or done("umruehrer")

## Ein Film, der schon läuft und noch nie zu sehen war. -1: keiner
func fresh_film() -> int:
	for i in range(1, Meta.WORLDS.size()):
		if world_open(i) and int(data.zahlen[Meta.WORLDS[i].id]) == 0:
			return i
	return -1

func world() -> int:
	return Meta.world_index(data.welt)

func set_world(i: int) -> void:
	if world_open(i):
		data.welt = Meta.WORLDS[i].id
		store()

func set_stufe(i: int) -> void:
	if i >= 0 and i <= int(data.stufe_frei):
		data.stufe = i
		store()

## Höchste mit diesem Kessel gewonnene Vorstellung plus eins, 0 = noch keine.
func stamps(i: int) -> int:
	return int(data.zahlen.stempel.get(Meta.POTS[i].id, 0))

func troops() -> Array[int]:
	var out := Meta.START_TROOPS.duplicate()
	for t in Meta.TASKS:
		if t.lohn[0] == "truppe" and done(t.id):
			out.append(int(t.lohn[1]))
	return out

func finds() -> Array[int]:
	var out := Meta.START_FINDS.duplicate()
	for t in Meta.TASKS:
		if t.lohn[0] == "fund" and done(t.id):
			out.append(int(t.lohn[1]))
	return out

## Verdienter Ruhm: aus Runs und aus Aufgaben. Ausgegeben ist, was die Relikte kosten.
func glory_total() -> int:
	var n := int(data.ruhm)
	for id: String in data.aufgaben:
		var t := Meta.task(id)
		if t.lohn[0] == "ruhm":
			n += int(t.lohn[1])
	return n

func glory_free() -> int:
	var n := glory_total()
	for i in relics():
		n -= Meta.cost(i)
	for id: String in data.varianten:
		for v in int(data.varianten[id].stufe):
			n -= Variante.PREIS[v + 1]
	return n

# ---------------------------------------------------------------- Rollen der Truppen (variante.gd)

## So viele neue Rollen kann diese Truppe schon
func rollen(k: int) -> int:
	return int(data.varianten.get(Meta.T_IDS[k], {}).get("stufe", 0))

## Diese spielt sie im nächsten Run, 0 ist das Original
func rolle(k: int) -> int:
	return int(data.varianten.get(Meta.T_IDS[k], {}).get("wahl", 0))

func rolle_zu_haben(k: int) -> bool:
	return rollen(k) < 2 and troops().has(k) and glory_free() >= Variante.PREIS[rollen(k) + 1]

## Lernt die nächste Rolle und spielt sie gleich. Gelerntes bleibt.
func lerne_rolle(k: int) -> bool:
	if not rolle_zu_haben(k):
		return false
	var st := rollen(k) + 1
	data.varianten[Meta.T_IDS[k]] = {"stufe": st, "wahl": st}
	store()
	return true

func waehle_rolle(k: int, v: int) -> void:
	if v >= 0 and v <= rollen(k) and rollen(k) > 0:
		data.varianten[Meta.T_IDS[k]].wahl = v
		store()

## Je Truppe die gewählte Rolle. Was noch nicht frei ist, spielt sich selbst.
func besetzung() -> Array[int]:
	var out: Array[int] = []
	for k in Sim.KINDS:
		out.append(rolle(k) if troops().has(k) else 0)
	return out

func relics() -> Array[int]:
	var out: Array[int] = []
	for id: String in data.relikte:
		out.append(Meta.relic_index(id))
	return out

func set_relics(list: Array[int]) -> void:
	data.relikte = list.map(func(i: int) -> String: return Meta.RELICS[i].id)

## Kaufen, oder bei einem Relikt, das man schon hat, zurückgeben (samt allem, was daran hängt).
func toggle_relic(i: int) -> bool:
	var have := relics()
	if have.has(i):
		have.erase(i)
		have = Meta.supported(have)
	elif Meta.reachable(i, have) and glory_free() >= Meta.cost(i):
		have.append(i)
	else:
		return false
	set_relics(have)
	store()
	return true

## Was der nächste Run davon mitbekommt.
func load_out() -> Dictionary:
	return {"troops": troops(), "finds": finds(), "relics": relics(), "varianten": besetzung(), "pot": pot(), "welt": data.welt, "stufe": int(data.stufe), "karten": Einstieg.kartensorten(self), "rezept": rezept()}

# ---------------------------------------------------------------- Merkzettel
## Ein Zettel: {"karten": ["t1", "t10", "g2", "p0", "m3"], "werte": [1, 4, 0, 2], "welle": 17, "sieg": true}

const ZETTEL := 3

static func _zettel_heil(z: Variant) -> bool:
	return z is Dictionary and z.get("karten") is Array and z.get("werte") is Array and z.werte.size() == 4 and not z.karten.is_empty() \
		and z.karten.all(func(id: Variant) -> bool: return id is String and (Karten.alle().has(id) or id.length() > 1 and id[0] == "t" and id.substr(1).is_valid_int() and Sim.num(id) < Sim.KINDS))

## Was von diesem Run auf einen Zettel käme: seine Truppen, die stärksten zuerst, dann die besonderen Karten.
static func zettel_von(sim: Sim) -> Dictionary:
	var arten: Array = range(Sim.KINDS).filter(func(k: int) -> bool: return sim.dabei(k))
	arten.sort_custom(func(a: int, b: int) -> bool: return sim.gewicht(a) > sim.gewicht(b))
	var karten: Array = arten.map(func(k: int) -> String: return "t%d" % k)
	karten.append_array(Karten.alle().filter(sim.hat_karte))
	return {"karten": karten, "werte": sim.stat.duplicate(), "welle": sim.wave + 1, "sieg": sim.won and sim.bosses >= 3}

## Hebt einen Zettel auf und nimmt ihn gleich für den nächsten Run. Sind alle Plätze voll, geht der älteste, der gerade nicht gilt.
## Steht derselbe Build schon drauf, gilt er einfach wieder.
func merken(z: Dictionary) -> void:
	for i in data.zettel.size():
		if _gleich(data.zettel[i].karten, z.karten):
			data.zettel_an = i
			store()
			return
	if data.zettel.size() >= ZETTEL:
		zettel_weg(_opfer())
	data.zettel.append(z)
	data.zettel_an = data.zettel.size() - 1
	store()

func _opfer() -> int:
	return 1 if int(data.zettel_an) == 0 else 0

## Name des Zettels, der für den nächsten Platz macht. Leer: es ist noch Platz.
func fliegt_raus() -> String:
	return Kino.zettel_name(data.zettel[_opfer()]) if data.zettel.size() >= ZETTEL else ""

static func _gleich(a: Array, b: Array) -> bool:
	return a.size() == b.size() and a.all(func(id: String) -> bool: return b.has(id))

func steht_drauf(karten: Array) -> bool:
	return data.zettel.any(func(z: Dictionary) -> bool: return _gleich(z.karten, karten))

func zettel_weg(i: int) -> void:
	data.zettel.remove_at(i)
	var an := int(data.zettel_an)
	data.zettel_an = -1 if an == i else an - (1 if an > i else 0)
	store()

func zettel_an(i: int) -> void:
	data.zettel_an = -1 if int(data.zettel_an) == i else i
	store()

func rezept() -> Array:
	return data.zettel[int(data.zettel_an)].karten.duplicate() if int(data.zettel_an) >= 0 else []

# ---------------------------------------------------------------- Neues im Kino

## Alles, was es hinter dieser Tafel gerade gibt, als Kürzel. Was von Anfang an da ist, fehlt.
func stand(was: String) -> Array[String]:
	var out: Array[String] = []
	match was:
		"aufgaben":
			out.assign(data.aufgaben)
		"buch":
			for k in Meta.BOOK_KEYS.size():
				for i in Meta.BOOK_SIZE[k]:
					if in_book(k, i):
						out.append("%d-%d" % [k, i])
		"kessel":
			for i in range(1, Meta.POTS.size()):
				if pot_open(i):
					out.append(Meta.POTS[i].id)
		"filme":
			for i in range(1, Meta.WORLDS.size()):
				if world_open(i):
					out.append(Meta.WORLDS[i].id)
		"stufe":
			for i in range(1, int(data.stufe_frei) + 1):
				out.append(str(i))
	return out

func neu(was: String) -> Array[String]:
	return stand(was).filter(func(id: String) -> bool: return not data.angesehen.get(was, []).has(id))

func angesehen(was: String) -> void:
	if not neu(was).is_empty():
		data.angesehen[was] = stand(was)
		store()

# ---------------------------------------------------------------- Rückblick
## Ein Lauf ist reine Erinnerung fürs Kino (rueckblick.gd), kein Run wird daraus nachgespielt.

const LAEUFE := 8
enum { SIEG, ZERBROCHEN, AUFGEHOERT, ABGEBROCHEN } # nie umsortieren, steht im Spielstand

static func lauf_von(sim: Sim, ruhm: int) -> Dictionary:
	var z := zettel_von(sim)
	var ende := SIEG if sim.won and not sim.stopped or sim.bosses >= 3 else AUFGEHOERT if sim.stopped else ZERBROCHEN if sim.hp <= 0.0 else ABGEBROCHEN
	var l := {"welt": sim.welt(), "topf": Meta.POTS[sim.pot].id, "stufe": sim.stufe, "welle": sim.wave + 1, "wellen": sim.last_wave(), "bosse": sim.bosses,
		"ende": ende, "von": "", "kind": 0, "ruhm": ruhm, "zeit": sim.time / Sim.PACE, "karten": z.karten, "werte": z.werte, "anteile": Rueckblick.anteile(sim).slice(0, 6)}
	if sim.hp <= 0.0:
		l.kind = sim.defeat_reason().kind
		l.von = sim.enemy_name(l.kind)
	return l

static func _lauf_heil(l: Variant) -> bool:
	if not l is Dictionary:
		return false
	for k: String in ["stufe", "welle", "wellen", "bosse", "ende", "kind", "ruhm", "zeit"]:
		if not (l.get(k) is float or l.get(k) is int):
			return false
	return l.get("welt") is String and l.get("topf") is String and l.get("von") is String and int(l.stufe) in range(Meta.STUFEN.size()) \
		and int(l.kind) in range(Sim.E_NAMES.size()) and Meta.POTS.any(func(p: Dictionary) -> bool: return p.id == l.topf) \
		and l.get("karten") is Array and l.get("werte") is Array and l.werte.size() == 4 and (l.karten.is_empty() or _zettel_heil(l)) \
		and l.get("anteile") is Array and l.anteile.all(func(a: Variant) -> bool: return a is Array and a.size() == 2 and a[0] is String and a[1] is float and _quelle_heil(a[0]))

static func _quelle_heil(id: String) -> bool:
	return id in ["w", "u", "f"] or id.substr(1).is_valid_int() and (id[0] == "t" and Sim.num(id) in range(Sim.KINDS) or id[0] == "f" and Sim.num(id) in range(Sim.MIX.size()))

## Das günstigste Relikt, das als Nächstes zu haben ist: [Nummer, fehlender Ruhm]. Leer: alle da.
func naechstes_relikt() -> Array:
	var have := relics()
	var best := -1
	for i in Meta.RELICS.size():
		if not have.has(i) and Meta.reachable(i, have) and (best < 0 or Meta.cost(i) < Meta.cost(best)):
			best = i
	return [] if best < 0 else [best, maxi(0, Meta.cost(best) - glory_free())]

func in_book(chapter: int, i: int) -> bool:
	return data.buch[Meta.BOOK_KEYS[chapter]].has(Meta.BOOK_IDS[chapter][i])

func book_count() -> int:
	return data.buch.values().reduce(func(n: int, l: Variant) -> int: return n + (l.size() if l is Array else 0), 0)

## Aufgaben, die dieser Run schon erfüllt hat und die noch offen waren.
func fulfilled(sim: Sim) -> Array[String]:
	var out: Array[String] = []
	for t in Meta.TASKS:
		if not done(t.id):
			var p := Meta.progress(t.id, sim, data.zahlen)
			if p[0] >= p[1]:
				out.append(t.id)
	return out

## Drei offene Aufgaben als Vorschlag, möglichst aus jeder Art eine.
func suggested() -> Array[String]:
	var out: Array[String] = []
	var arts := [3, 0, 1, 2] if world() == 1 else [0, 1, 2]
	for round_ in 3:
		for art: int in arts:
			var open := Meta.TASKS.filter(func(t: Dictionary) -> bool: return t.art == art and not done(t.id) and not out.has(t.id))
			if not open.is_empty() and out.size() < 3:
				out.append(open[0].id)
	return out

## Anteil an allem, was es zu holen gibt, 0 bis 1. So bunt ist das Kino.
func share() -> float:
	return float(data.aufgaben.size() + data.relikte.size() + book_count()) / (Meta.TASKS.size() + Meta.RELICS.size() + Meta.book_total())

## Run zu Ende: alles auf einmal verbuchen und sichern. Gibt zurück, was neu ist.
func finish(sim: Sim, run_id := "") -> Dictionary:
	var news := {"parts": sim.glory_parts(sim.stopped), "ruhm": sim.glory(sim.stopped), "tasks": [], "book": [], "erster": Einstieg.erster_run(self), "beste": int(data.zahlen.welle)}
	var karten: Array = zettel_von(sim).karten
	news.gemerkt = steht_drauf(karten)
	news.raus = fliegt_raus()
	if run_id != "" and data.letzter_lauf == run_id: # schon verbucht
		return news
	news.tasks = fulfilled(sim)
	for m: Array in Meta.met(sim):
		if not in_book(m[0], m[1]):
			data.buch[Meta.BOOK_KEYS[m[0]]].append(Meta.BOOK_IDS[m[0]][m[1]])
			news.book.append(m)
	data.ruhm = int(data.ruhm) + int(news.ruhm)
	data.aufgaben.append_array(news.tasks)
	var z: Dictionary = data.zahlen
	z.runs = int(z.runs) + 1
	z.siege = int(z.siege) + (1 if sim.bosses >= 3 else 0)
	if sim.welt() == "western":
		z.western = int(z.western) + 1
		z.siege_western = int(z.siege_western) + (1 if sim.bosses >= 3 else 0)
	elif sim.welt() == "krimi":
		z.krimi = int(z.krimi) + 1
		z.siege_krimi = int(z.siege_krimi) + (1 if sim.won or sim.bosses >= 3 else 0)
	z.gegner = int(z.gegner) + sim.kills
	z.welle = maxi(int(z.welle), sim.wave + 1)
	if sim.bosses >= 3:
		var id: String = Meta.POTS[sim.pot].id
		z.stempel[id] = maxi(int(z.stempel.get(id, 0)), sim.stufe + 1)
		if sim.stufe >= int(data.stufe_frei) and data.stufe_frei < Meta.STUFEN.size() - 1:
			data.stufe_frei = sim.stufe + 1
			news.stufe = data.stufe_frei
	data.letzter_lauf = run_id
	data.laeufe = [lauf_von(sim, news.ruhm)] + data.laeufe.slice(0, LAEUFE - 1)
	news.relikt = naechstes_relikt()
	news.ziel = suggested().slice(0, 1)
	store()
	drop_run()
	return news

# ---------------------------------------------------------------- Laufender Run
## Gespeichert werden nur Startwert und Entscheidungen, daraus lässt sich der Run genau nachspielen.

static func game_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version"))

func store_run(run: Dictionary) -> void:
	if write(dir + RUN_FILE + ".neu", run):
		DirAccess.rename_absolute(_abs(RUN_FILE + ".neu"), _abs(RUN_FILE))

func drop_run() -> void:
	for f: String in [RUN_FILE, RUN_FILE + ".neu"]:
		if FileAccess.file_exists(dir + f):
			DirAccess.remove_absolute(_abs(f))

## Der unterbrochene Run, falls er noch passt. Einer aus einer älteren Version bringt wenigstens seinen Ruhm.
func open_run() -> Dictionary:
	var r := read_json(dir + RUN_FILE)
	if not (r.get("wahl") is Array and r.get("load") is Dictionary and r.has("seed") and r.has("id")) or r.id == data.letzter_lauf:
		drop_run()
		return {}
	if r.get("spiel") != game_version():
		give_glory(r)
		return {}
	return r

func give_glory(r: Dictionary) -> void:
	data.ruhm = int(data.ruhm) + maxi(0, int(r.get("ruhm", 0)))
	data.letzter_lauf = r.id
	store()
	drop_run()
	note = "Der letzte Run passt nicht mehr zu dieser Version. Sein Ruhm ist gutgeschrieben."

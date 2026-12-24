extends SceneTree
## Prüft Spielstand, Relikte und Fortsetzen ohne Grafik. godot --headless --path . --script tools/spielstand.gd

var bad := 0
const D := "user://test-spielstand"

func ok(what: String, yes: bool) -> void:
	print("%s  %s" % ["ok   " if yes else "FEHLER", what])
	bad += 0 if yes else 1

func _abs(n: String) -> String:
	return ProjectSettings.globalize_path(D + "/" + n)

func wipe() -> void:
	for f in DirAccess.get_files_at(D):
		DirAccess.remove_absolute(_abs(f))

func put(n: String, text: String) -> void:
	var f := FileAccess.open(D + "/" + n, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _initialize() -> void:
	Save.old_file = "user://gibt-es-nicht.json"
	DirAccess.make_dir_recursive_absolute(_abs(""))
	wipe()
	# Neustart
	var s := Save.new(D)
	ok("Neuer Stand ist leer", s.glory_total() == 0 and s.troops().size() == Meta.START_TROOPS.size() and s.finds().size() == 6)
	ok("Erster Start: im Kino nur Kessel und Startknopf", ["aufgaben", "relikte", "buch", "kessel", "filme"].all(func(w: String) -> bool: return not Einstieg.im_kino(s, w)))
	s.data.zahlen.runs = 1
	s.data.ruhm = 60
	ok("Nach dem ersten Run: Relikte und Aufgaben, erster Tipp zu Relikten", Einstieg.im_kino(s, "relikte") and not Einstieg.im_kino(s, "buch") and Einstieg.kino_tipp(s) == "k-relikte")
	Einstieg.merken(s, "k-relikte")
	s = Save.new(D)
	ok("Gesehene Tipps kommen nicht wieder", Einstieg.kino_tipp(s) == "k-aufgaben")
	wipe()
	put("spielstand.json", '{"version": 1, "zahlen": {"runs": 9}}')
	s = Save.new(D)
	ok("Wer das Spiel kennt, sieht alles und keine Tipps", Einstieg.im_kino(s, "kessel") and Einstieg.kino_tipp(s) == "" and s.data.gesehen.size() == Einstieg.TEXT.size())
	# Rollen der Truppen und die Regie
	wipe()
	s = Save.new(D)
	s.data.ruhm = 1700
	ok("Rolle zu teuer oder Truppe noch zu", s.rolle_zu_haben(Sim.SKELETT) and not s.rolle_zu_haben(Sim.HUHN))
	ok("Rollen kommen der Reihe nach und spielen gleich", s.lerne_rolle(Sim.SKELETT) and s.lerne_rolle(Sim.SKELETT) and not s.lerne_rolle(Sim.SKELETT) and s.rolle(Sim.SKELETT) == 2 and s.glory_free() == 400)
	s.waehle_rolle(Sim.SKELETT, 1)
	s.waehle_rolle(Sim.GOLEM, 1) # nicht gelernt
	s = Save.new(D)
	ok("Gewählte Rolle bleibt und geht in den Run", s.load_out().varianten == [1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0] and s.rollen(Sim.SKELETT) == 2)
	s.data.ruhm = 1000 # Preise geändert
	s.data.relikte = ["karten"]
	s.store()
	s = Save.new(D)
	ok("Reicht der Ruhm nicht mehr, kommt alles zurück", s.relics().is_empty() and s.rollen(Sim.SKELETT) == 0 and s.glory_free() == 1000)
	s.data.varianten = {"skelett": "kaputt", "golem": {"stufe": 9, "wahl": 7}, "quatsch": {"stufe": 1}}
	s.data.ruhm = 5000
	s.store()
	s = Save.new(D)
	ok("Unsinn bei den Rollen wird geheilt", s.rollen(Sim.GOLEM) == 2 and s.rolle(Sim.GOLEM) == 2 and s.data.varianten.size() == 1)
	ok("Die Regie hat eigene Preise und eine eigene Wurzel", Meta.cost(Sim.R_STAMM) == 800 and s.toggle_relic(Sim.R_STAMM) and not s.toggle_relic(Sim.R_PROBE))
	# Fähnchen für Neues
	wipe()
	put("spielstand.json", '{"version": 1, "aufgaben": ["premiere", "umruehrer", "feinschmecker"], "stufe_frei": 2, "buch": {"truppen": ["skelett"]}, "zahlen": {"runs": 9, "siege": 2}}')
	s = Save.new(D)
	ok("Alter Stand: nichts gilt als neu", s.data.angesehen.keys().all(func(w: String) -> bool: return s.neu(w).is_empty()) and s.stand("kessel") == ["druck"])
	s.data.aufgaben.append("diaet")
	s.data.buch.truppen.append("golem")
	s.store()
	s = Save.new(D)
	ok("Neues bleibt neu, bis man nachsieht", s.neu("kessel") == ["suppe"] and s.neu("aufgaben") == ["diaet"] and s.neu("buch") == ["0-3"] and s.neu("stufe").is_empty())
	s.angesehen("kessel")
	s = Save.new(D)
	ok("Nachgesehen gilt nur für diese Tafel", s.neu("kessel").is_empty() and s.neu("aufgaben") == ["diaet"])
	wipe()
	s = Save.new(D)
	s.data.ruhm = 500
	s.data.aufgaben = ["premiere", "abgang"]
	ok("Zählt Ruhm aus Runs und Aufgaben", s.glory_total() == 600)
	ok("Wurzel kaufbar", s.toggle_relic(0) and s.glory_free() == 540)
	ok("Ohne Verbindung nicht kaufbar", not s.toggle_relic(3))
	ok("Nächstes kaufbar", s.toggle_relic(1) and s.glory_free() == 540 - Meta.cost(1))
	ok("Zu teuer", not s.toggle_relic(3))
	s = Save.new(D)
	ok("Neustart behält alles", s.relics() == [0, 1] and s.glory_free() == 540 - Meta.cost(1) and s.troops().has(Sim.KRAEHEN))
	s.toggle_relic(0)
	ok("Zurückgeben nimmt Anhängendes mit und gibt alles zurück", s.relics().is_empty() and s.glory_free() == 600)
	# Absturz beim Schreiben
	s.toggle_relic(5)
	var good := FileAccess.get_file_as_string(D + "/spielstand.json")
	put("spielstand.json.neu", good.left(40))
	s = Save.new(D)
	ok("Halb geschriebene neue Datei stört nicht", s.relics() == [5] and s.note == "")
	put("spielstand.json", good.left(100))
	s = Save.new(D)
	ok("Kaputte Datei: Sicherung geladen", s.glory_total() == 600 and s.note != "")
	s.store()
	s.store()
	DirAccess.rename_absolute(_abs("spielstand.json"), _abs("spielstand.json.neu"))
	s = Save.new(D)
	ok("Absturz zwischen den beiden Umbenennungen", s.glory_total() == 600 and s.note == "")
	wipe()
	put("spielstand.json", "kein json")
	put("spielstand.json.alt", "")
	s = Save.new(D)
	ok("Alles kaputt: von vorn, alte Datei aufgehoben", s.glory_total() == 0 and FileAccess.file_exists(D + "/spielstand.json.kaputt"))
	# Andere Versionen
	wipe()
	put("spielstand.json", '{"version": 0, "ruhm": 77, "aufgaben": ["premiere", "gibtsnicht", 5], "relikte": ["bereit"], "buch": "quatsch"}')
	s = Save.new(D)
	ok("Älterer, lückenhafter Stand wird aufgefüllt", s.data.version == 1 and s.glory_total() == 77 and s.data.aufgaben == ["premiere"] and s.relics().is_empty() and s.book_count() == 0)
	wipe()
	put("spielstand.json", '{"version": 9, "ruhm": 50, "neues_feld": 3}')
	s = Save.new(D)
	s.store()
	ok("Neuerer Stand: Kopie bleibt, Unbekanntes auch", FileAccess.file_exists(D + "/spielstand-v9.json") and int(Save.read_json(D + "/spielstand.json").neues_feld) == 3)
	# Prototyp bis Version 8
	wipe()
	put("statistik.json", '{"runs": {"gewonnen": 1, "verloren": 4}, "ruhm": 420, "bosse": {"Der Umrührer": 3, "Der Deckel": 1}, "truppen": {"Skelett": 5, "Pilz": 1}, "fundstuecke": {"Glut": 2}, "mischungen": {"Drache": 1}}')
	Save.old_file = D + "/statistik.json"
	s = Save.new(D)
	ok("Prototyp übernommen", s.glory_total() == 420 and s.done("premiere") and s.done("deckel") and not s.done("feinschmecker") and s.in_book(1, 5) and s.in_book(0, 6) and s.in_book(2, 6) and s.data.zahlen.runs == 5)
	Save.old_file = "user://gibt-es-nicht.json"
	# Vorstellungen: die nächste öffnet sich erst mit einem Sieg auf der höchsten offenen
	wipe()
	s = Save.new(D)
	s.set_stufe(1)
	ok("Ohne Sieg nur die normale Vorstellung", s.load_out().stufe == 0)
	var show_ := Sim.new(1, false, s.load_out())
	show_.bosses = 3
	var first := s.finish(show_, "a")
	s.finish(show_, "b")
	ok("Erster Sieg öffnet genau eine, nochmal dieselbe öffnet nichts", first.get("stufe") == 1 and s.data.stufe_frei == 1 and s.stamps(0) == 1)
	s.set_stufe(1)
	s = Save.new(D)
	ok("Gewählte Vorstellung bleibt nach Neustart", s.load_out().stufe == 1)
	var late := Sim.new(1, false, s.load_out())
	late.bosses = 3
	late.wave = 21
	var plain := Sim.new(1)
	plain.bosses = 3
	plain.wave = 21
	s.finish(late, "c")
	ok("Mehr Ruhm und ein Stempel mehr", late.glory() == int(plain.glory() * (1.0 + Sim.STUFE_RUHM)) and s.stamps(0) == 2 and s.data.stufe_frei == 2)
	put("spielstand.json", '{"version": 1, "zahlen": {"siege": 2}, "stufe": 9}')
	s = Save.new(D)
	ok("Alter Stand mit Sieg hat die erste offen", s.data.stufe_frei == 1 and s.data.stufe == 1)
	# Merkzettel
	wipe()
	s = Save.new(D)
	var topf := Sim.new(4, false, {"troops": [1, 10], "finds": [], "relics": []})
	for id: String in ["t1", "t10", "g2"]:
		topf.offer = [id]
		topf.paused = true
		topf.take(id)
	s.merken(Save.zettel_von(topf))
	s = Save.new(D)
	ok("Merkzettel hält Truppen und Gewürz über den Neustart", s.rezept().has("t1") and s.rezept().has("t10") and s.rezept().has("g2") and s.load_out().rezept == s.rezept())
	for i in 3:
		s.merken({"karten": ["t%d" % i], "werte": [0, 0, 0, 0], "welle": 5, "sieg": false})
	ok("Höchstens drei Zettel, der neueste gilt", s.data.zettel.size() == Save.ZETTEL and s.rezept() == ["t2"])
	s.zettel_an(2)
	ok("Nochmal antippen: keiner gilt", s.rezept().is_empty())
	s.zettel_an(2)
	s.zettel_weg(0)
	ok("Wegwerfen verschiebt den gültigen mit", s.rezept() == ["t2"])
	s.zettel_weg(1)
	ok("Der gültige ist weg: keiner gilt", s.rezept().is_empty() and s.data.zettel.size() == 1)
	put("spielstand.json", '{"version": 1, "zettel": [{"karten": ["t99"], "werte": [0,0,0,0]}, {"karten": ["quatsch"]}, 7], "zettel_an": 2}')
	s = Save.new(D)
	ok("Kaputte Zettel fliegen raus", s.data.zettel.is_empty() and s.rezept().is_empty())
	s = Save.new(D)
	s.merken({"karten": ["t1", "t2"], "werte": [0, 0, 0, 0], "welle": 5, "sieg": false})
	s.zettel_an(0)
	s.merken({"karten": ["t2", "t1"], "werte": [1, 0, 0, 0], "welle": 9, "sieg": false})
	ok("Derselbe Build kommt nicht doppelt auf den Merkzettel, gilt aber wieder", s.data.zettel.size() == 1 and s.data.zettel_an == 0 and s.steht_drauf(["t2", "t1"]))
	# Rückblick
	wipe()
	put("spielstand.json", '{"version": 1, "ruhm": 5, "zahlen": {"runs": 9}}')
	s = Save.new(D)
	ok("Alter Stand ohne Rückblick lädt mit leerer Liste", s.data.laeufe.is_empty() and s.glory_total() == 5)
	for i in Save.LAEUFE + 2:
		topf.wave = i
		topf.hp = 0.0
		s.finish(topf, "l-%d" % i)
	s.finish(topf, "l-%d" % (Save.LAEUFE + 1))
	s = Save.new(D)
	ok("Rückblick hält die letzten Runs über den Neustart, der neueste zuerst, keinen doppelt", s.data.laeufe.size() == Save.LAEUFE and int(s.data.laeufe[0].welle) == Save.LAEUFE + 2 and int(s.data.laeufe[1].welle) == Save.LAEUFE + 1)
	s.merken({"karten": s.data.laeufe[3].karten, "werte": s.data.laeufe[3].werte, "welle": 3, "sieg": false})
	s = Save.new(D)
	ok("Build aus dem Rückblick gemerkt", s.rezept().has("t10") and s.rezept().has("g2"))
	var heil: Dictionary = s.data.laeufe[0]
	var krumm: Array = [heil, 7, {"welle": 3}]
	for wechsel: Dictionary in [{"karten": ["t99"]}, {"topf": "eimer"}, {"kind": 40}, {"anteile": [["t77", 3.0]]}, {"anteile": [["", 3.0]]}, {"karten": null}, {"stufe": 60}]:
		krumm.append(heil.merged(wechsel, true))
	put("spielstand.json", JSON.stringify({"version": 1, "laeufe": krumm}))
	s = Save.new(D)
	ok("Kaputte Einträge im Rückblick fliegen raus", s.data.laeufe.size() == 1)
	# Kesselregeln
	var gear := {"troops": range(Sim.KINDS), "finds": [], "relics": [], "pot": Sim.K_DRUCK}
	var k := Sim.new(5, false, gear)
	for i in 3:
		k.paused = true
		k.take(k.offer[0])
	ok("Dritte Karte: voll", k.will_bang() and k.hp == k.max_hp)
	k.offer = ["s1"]
	k.paused = true
	k.take("s1")
	ok("Vierte Karte knallt und kostet ein Fünftel", k.druck == 0 and is_equal_approx(k.hp, k.max_hp * 0.8))
	k.druck = 3
	k.paused = true
	k.keep()
	ok("Auslassen lässt Dampf ab", k.druck == 1)
	gear.pot = Sim.K_SUPPE
	k = Sim.new(5, false, gear)
	ok("Suppentopf zeigt drei Karten", k.offer.size() == 3)
	for i in 3:
		k.paused = true
		k.keep()
	k.offer = ["s0"]
	k.paused = true
	k.take("s0")
	ok("Zweimal köcheln: vierfach, danach wieder einfach", k.stat[0] == 4 and k.card_times() == 1)
	gear.pot = Sim.K_FONDUE
	k = Sim.new(5, false, gear)
	for i in range(1, 7):
		k.offer = ["t%d" % i]
		k.paused = true
		k.take("t%d" % i)
	ok("Fonduetopf: sieben Arten, dann ist Schluss", k.kinds() == 7 and not k.available("t7") and is_equal_approx(k.variety(), 4 * Sim.FONDUE_UP - Sim.FONDUE_AB_WERK))
	# Ruhm nur einmal
	wipe()
	s = Save.new(D)
	var sim := Bots.play(3, "jedes 4.", "ein Favorit")
	var news := s.finish(sim, "a-1")
	var had := s.glory_total()
	s.finish(sim, "a-1")
	ok("Derselbe Run zählt nur einmal (%d Ruhm, %d Aufgaben, %d im Buch)" % [news.ruhm, news.tasks.size(), news.book.size()], s.glory_total() == had and had > 0 and s.data.zahlen.runs == 1)
	# Fortsetzen: unterbrechen, über die Datei zurückholen, muss genau gleich enden
	for load_out: Dictionary in [s.load_out(), {"troops": range(Sim.KINDS), "finds": range(Sim.FINDS.size()), "relics": range(15), "pot": 3}, {"troops": range(Sim.KINDS), "finds": range(Sim.FINDS.size()), "relics": range(15), "pot": 1, "welt": "western"}, {"troops": range(Sim.KINDS), "finds": range(Sim.FINDS.size()), "relics": range(15), "pot": 0, "welt": "krimi"}]:
		var whole := _run(load_out, 9999)
		var cut := _run(load_out, 9)
		s.store_run({"id": "b-1", "spiel": Save.game_version(), "seed": 21, "load": load_out, "wahl": cut[1], "ruhm": 33})
		var again := _continue(Save.new(D).open_run())
		ok("Fortgesetzter Run endet genau gleich", whole[0].fingerprint() == again.fingerprint() and again.tick > 100)
	# Zweite Welt: erst zu, dann offen, und ihre Bosse zählen nur für sie
	wipe()
	s = Save.new(D)
	s.set_world(1)
	ok("Western ist am Anfang zu", s.world() == 0 and s.load_out().welt == "suppe")
	s.data.aufgaben.append("umruehrer")
	s.set_world(1)
	s = Save.new(D)
	ok("Western nach dem ersten Boss offen und gemerkt", s.world() == 1 and s.load_out().welt == "western")
	for i in 3:
		Volldampf.BOSS_ZUG[i] *= 0.05
		Finster.BOSS_NACHT[i] *= 0.05
	var ride := []
	for versuch in range(21, 41): # gebraucht wird ein Run mit mindestens einem Boss
		ride = _run({"troops": range(Sim.KINDS), "finds": range(Sim.FINDS.size()), "relics": range(15), "pot": 0, "welt": "western"}, 9999, versuch, 1)
		if ride[0].bosses > 0:
			break
	s.finish(ride[0], "c-1")
	ok("Western-Bosse zählen nur im Western (%d besiegt)" % ride[0].bosses, ride[0].bosses > 0 and s.done("duellant") and not s.done("deckel") and s.data.buch.bosse[0] == "duellant" and s.data.zahlen.western == 1)
	# Dritte Welt: hat jetzt auch drei Akte und zählt als ganzer Film
	s.set_world(2)
	ok("Krimi wählbar und als neu gemeldet", s.load_out().welt == "krimi" and s.fresh_film() == 2)
	var wins := int(s.data.zahlen.siege)
	var case := _run({"troops": range(Sim.KINDS), "finds": range(Sim.FINDS.size()), "relics": range(15), "pot": 0, "welt": "krimi"}, 9999, 22, 3)
	s.finish(case[0], "d-1")
	ok("Krimi-Sieg zählt, seine Bosse nur im Krimi", case[0].bosses == 3 and s.data.zahlen.siege_krimi == 1 and s.data.zahlen.siege == wins + 1 and s.data.buch.bosse.has("schattenmann") and not s.done("deckel") and s.fresh_film() == -1)
	s.store_run({"id": "b-1", "spiel": Save.game_version(), "seed": 21, "load": s.load_out(), "wahl": [], "ruhm": 33})
	var old := s.open_run()
	old.spiel = "0.1"
	s.store_run(old)
	had = s.glory_total()
	ok("Run aus alter Version: Ruhm gutgeschrieben, Datei weg", s.open_run().is_empty() and s.glory_total() == had + 33 and not FileAccess.file_exists(D + "/lauf.json"))
	put("lauf.json", "{kaputt")
	ok("Kaputter Lauf wird ignoriert", s.open_run().is_empty())
	wipe()
	print("Fehler: ", bad)
	quit(1 if bad else 0)

func _pick(sim: Sim) -> String:
	if sim.decision:
		sim.go_on()
		return "weiter"
	if sim.player_level % 3 == 0 and sim.pinned == "": # vormerken
		sim.pin(sim.offer[-1])
		return "merk:" + sim.pinned
	if sim.can_redeal() and sim.player_level % 5 == 0 and sim.redeals > sim.bosses:
		sim.redeal()
		return "neu"
	if sim.player_level % 4 == 0:
		sim.keep()
		return "nichts"
	var id := sim.offer[(sim.player_level * 7) % sim.offer.size()]
	sim.take(id)
	return id

## bosse: gezielt spielen und nach so vielen Bossen aufhören
func _run(load_out: Dictionary, n: int, seed_ := 21, bosse := 99) -> Array:
	var sim := Meta.new_sim(seed_, true, load_out)
	var log_: Array = []
	while not sim.over and log_.size() < n and sim.time < 2500.0:
		if sim.decision and sim.bosses >= bosse:
			sim.stop()
			break
		if sim.paused:
			if bosse < 99 and not sim.decision:
				if not (sim as Dammbruch).nimm():
					sim.keep()
			else:
				log_.append(_pick(sim))
		sim.step()
		sim.events.clear()
	return [sim, log_]

func _continue(run: Dictionary) -> Sim:
	var sim := Meta.new_sim(int(run.seed), false, run.load)
	var list: Array = run.wahl.duplicate()
	while not sim.over and sim.time < 2500.0:
		if sim.paused:
			if list.is_empty():
				sim.record_events = true
				_pick(sim)
			else:
				var c: String = list.pop_front()
				match c:
					"weiter": sim.go_on()
					"neu": sim.redeal()
					"nichts": sim.keep()
					_ when c.begins_with("merk:"): sim.pin(c.substr(5))
					_: sim.take(c)
		sim.step()
		sim.events.clear()
	return sim

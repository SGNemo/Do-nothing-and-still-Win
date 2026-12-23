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
	ok("Neuer Stand ist leer", s.glory_total() == 0 and s.troops().size() == 4 and s.finds().size() == 6)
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
	# Ruhm nur einmal
	wipe()
	s = Save.new(D)
	var sim := Bots.play(3, "jedes 4.", "ein Favorit")
	var news := s.finish(sim, "a-1")
	var had := s.glory_total()
	s.finish(sim, "a-1")
	ok("Derselbe Run zählt nur einmal (%d Ruhm, %d Aufgaben, %d im Buch)" % [news.ruhm, news.tasks.size(), news.book.size()], s.glory_total() == had and had > 0 and s.data.zahlen.runs == 1)
	# Fortsetzen: unterbrechen, über die Datei zurückholen, muss genau gleich enden
	for load_out: Dictionary in [s.load_out(), {"troops": range(Sim.KINDS), "finds": range(Sim.FINDS.size()), "relics": range(15), "pot": 3}, {"troops": range(Sim.KINDS), "finds": range(Sim.FINDS.size()), "relics": range(15), "pot": 1, "welt": "western"}]:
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
	var ride := _run({"troops": range(Sim.KINDS), "finds": range(Sim.FINDS.size()), "relics": range(15), "pot": 0, "welt": "western"}, 9999)
	s.finish(ride[0], "c-1")
	ok("Western-Bosse zählen nur im Western (%d besiegt)" % ride[0].bosses, ride[0].bosses > 0 and s.done("duellant") and not s.done("deckel") and s.data.buch.bosse[0] == "duellant" and s.data.zahlen.western == 1)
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
	if sim.can_redeal() and sim.player_level == 5:
		sim.redeal()
		return "neu"
	if sim.player_level % 4 == 0:
		sim.keep()
		return "nichts"
	var id := sim.offer[(sim.player_level * 7) % sim.offer.size()]
	sim.take(id)
	return id

func _run(load_out: Dictionary, n: int) -> Array:
	var sim := Meta.new_sim(21, true, load_out)
	var log_: Array = []
	while not sim.over and log_.size() < n and sim.time < 2500.0:
		if sim.paused:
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
					_: sim.take(c)
		sim.step()
		sim.events.clear()
	return sim

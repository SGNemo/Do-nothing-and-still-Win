extends SceneTree
## Leerer gegen vollen Relikt-Baum und der Weg vom ersten Run an, ohne Grafik.
## … -- was=baum runs=6 from=1        vergleicht Ausrüstungen, Ausgabe je Run als "B;…"
## … -- was=weg from=1                ein ganzer Spielstand von null an, Ausgabe je Run als "W;…"
## … -- was=einzeln                  was jedes Relikt einzeln wert ist
## Zusammenfassen: tools/fortschritt.sh

const PLAYS: Array = [["jedes 4.", "ein Favorit"], ["erste 4", "gleichmäßig"], ["nie auslassen", "zufällig"]]

func _initialize() -> void:
	var o := {"was": "baum", "runs": "6", "from": "1", "laenge": "30"}
	for a in OS.get_cmdline_user_args():
		o[a.split("=")[0]] = a.split("=")[1]
	if o.was == "einzeln":
		_singles(int(o.from), int(o.runs), o.get("nur", ""))
	elif o.was == "baum":
		_trees(int(o.from), int(o.runs))
	else:
		_journey(int(o.from), int(o.laenge))
	quit()

static func gear(troops: Array, finds: Array, relics: Array, pot := 0) -> Dictionary:
	return {"troops": troops, "finds": finds, "relics": relics, "pot": pot}

func play(s: int, keep: String, style: String, load_out: Dictionary, endless := false) -> Sim:
	var sim := Sim.new(s, false, load_out)
	var r := RandomNumberGenerator.new()
	r.seed = s * 7919 + 13
	while not sim.over and sim.time < 5400.0:
		if sim.paused:
			if sim.decision and sim.bosses >= 3 and not endless:
				sim.stop()
				break
			if sim.can_redeal() and sim.player_level > 6 and not sim.decision: # schwache Hand: neu ziehen
				var top := 0.0
				for id in sim.offer:
					top = maxf(top, Bots.score(sim, id, style, r))
				if top < 7.0:
					sim.redeal()
			Bots.choose(sim, keep, style, r)
		sim.step()
	return sim

func _trees(from: int, runs: int) -> void:
	var a8 := range(Sim.KINDS)
	var a12 := range(Sim.FINDS.size())
	var sets := {"Anfang": gear(Meta.START_TROOPS, Meta.START_FINDS, []), "alles frei, Baum leer": gear(a8, a12, []),
		"nur Drehbuch": gear(a8, a12, range(0, 5)), "nur Besetzung": gear(a8, a12, range(5, 10)), "nur Requisite": gear(a8, a12, range(10, 15)),
		"Baum voll": gear(a8, a12, range(15)), "Schnellkochtopf": gear(a8, a12, [], 1), "Suppentopf": gear(a8, a12, [], 2), "Fonduetopf": gear(a8, a12, [], 3)}
	for n: String in sets:
		for p: Array in PLAYS + ([["immer auslassen", "zufällig"]] if n in ["Baum voll", "alles frei, Baum leer"] else []):
			for s in range(from, from + runs):
				var sim := play(s, p[0], p[1], sets[n])
				print("B;%s;%s;%d;%d;%.0f;%d;%d" % [n, p[0] + ", " + p[1], int(sim.bosses >= 3), sim.bosses, sim.time / Sim.PACE, sim.glory(), sim.player_level])

## Der volle Baum und derselbe ohne je ein Relikt: Wie weit die Siegquote fällt, so viel ist es wert.
## Mit nur=5,6 umgekehrt: leerer Baum und genau dieses eine Relikt.
func _singles(from: int, runs: int, only: String) -> void:
	for k in range(-1, 15) if only == "" else Array(only.split(",")).map(func(x: String) -> int: return int(x)):
		var rel := range(15)
		rel.erase(k)
		if only != "" and k >= 0:
			rel = [k]
		for p: Array in PLAYS:
			for s in range(from, from + runs):
				var sim := play(s, p[0], p[1], gear(range(Sim.KINDS), range(Sim.FINDS.size()), rel))
				print("B;%s;%s;%d;%d;%.0f;%d;%d" % ["Baum voll" if k < 0 else ("ohne " if only == "" else "nur ") + Meta.RELICS[k].name, p[0] + ", " + p[1], int(sim.bosses >= 3), sim.bosses, sim.time / Sim.PACE, sim.glory(), sim.player_level])

func _journey(from: int, n: int) -> void:
	Save.old_file = "user://gibt-es-nicht.json"
	var d := "user://test-weg-%d" % from
	var s := Save.new(d)
	s.data = Save.fresh()
	for i in n:
		var p: Array = PLAYS[(i + from) % 3]
		var sim := play(from * 1000 + i, p[0], p[1], s.load_out())
		var news := s.finish(sim, str(i + 1))
		var bought := true
		while bought: # immer das Billigste, was geht
			bought = false
			var have := s.relics()
			var best := -1
			for k in 15:
				if not have.has(k) and Meta.reachable(k, have) and Meta.cost(k) <= s.glory_free() and (best < 0 or Meta.cost(k) < Meta.cost(best)):
					best = k
			if best >= 0:
				bought = s.toggle_relic(best)
		print("W;%d;%d;%d;%.0f;%d;%d;%d;%d" % [i + 1, int(sim.bosses >= 3), sim.bosses, sim.time / Sim.PACE, news.ruhm, s.data.aufgaben.size(), s.relics().size(), s.book_count()])
	for f in DirAccess.get_files_at(d):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(d + "/" + f))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(d))

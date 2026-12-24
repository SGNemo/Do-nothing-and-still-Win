extends SceneTree
## Prüft Speichern und Fortsetzen im Kampf: spielt einen Run, spielt seine Entscheidungen nach und vergleicht die Prüfwerte.
## godot --headless --path . -s tools/fortsetzen.gd -- [runs=4] [welt=suppe]

func _init() -> void:
	var o := {"runs": "4", "welt": "suppe"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var gut := 0
	for s in range(1, int(o.runs) + 1):
		var gear := {"troops": range(12), "finds": range(16), "relics": range(15), "pot": s % 4, "stufe": s % 6, "welt": o.welt, "karten": 3, "rezept": []}
		var a := Meta.new_sim(s, true, gear)
		var wahl := []
		var stand := {}
		var r := RandomNumberGenerator.new()
		r.seed = s
		while not a.over and wahl.size() < 45:
			if a.paused:
				if wahl.size() == 20:
					stand = {"n": 20, "wert": a.fingerprint()}
				wahl.append(waehle(a, r))
			a.step()
			a.events.clear()
		var b := Meta.new_sim(s, false, JSON.parse_string(JSON.stringify(gear))) # so kommt es aus der Datei zurück
		var i := 0
		var mitte := true
		while not b.over and (i < wahl.size() or b.time < a.time):
			if b.paused:
				if i == stand.get("n", -1):
					mitte = b.fingerprint() == stand.wert
					b.record_events = true # ab hier würde die Person weiterspielen
				tu(b, wahl[i])
				i += 1
			b.step()
		var ok: bool = mitte and a.over == b.over and a.time == b.time and a.fingerprint() == b.fingerprint()
		gut += 1 if ok else 0
		print("%s Seed %d, Kessel %d, Vorstellung %d: %d Entscheidungen, Welle %d, %s" % ["ok    " if ok else "FALSCH", s, s % 4, s % 6, wahl.size(), a.wave + 1, "Sieg" if a.won else "läuft noch" if not a.over else "tot"])
	print("SUMME %d von %d gleich" % [gut, int(o.runs)])
	quit(0 if gut == int(o.runs) else 1)

func waehle(s: Sim, r: RandomNumberGenerator) -> String:
	if s.decision:
		s.go_on()
		return "weiter"
	if r.randf() < 0.1:
		s.keep()
		return "nichts"
	if s.can_redeal() and r.randf() < 0.1:
		s.redeal()
		return "neu"
	var d := s as Dammbruch
	if d != null:
		for id in s.offer: # nimm() verrät nicht, was es genommen hat
			if d.hilft(id, d.liebling() if d.liebling() >= 0 else 0) >= 1.0 and s.take(id):
				return id
	var id: String = s.offer[r.randi_range(0, s.offer.size() - 1)]
	s.take(id)
	return id

func tu(s: Sim, was: String) -> void:
	match was:
		"weiter":
			s.go_on()
		"nichts":
			s.keep()
		"neu":
			s.redeal()
		_:
			s.take(was)

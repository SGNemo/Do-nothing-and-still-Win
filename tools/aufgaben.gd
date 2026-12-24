extends SceneTree
## Ist jede Aufgabe zu schaffen, und wird sie richtig gezählt? Spielt gezielt auf jede hin.
## godot --headless --path . --script tools/aufgaben.gd -- runs=8 nur=premiere,flop baum=voll alles=1
## Ohne Angabe mit dem, was man ganz am Anfang hat, plus Krähen (die bringt der erste Run sicher).

var r := RandomNumberGenerator.new()

func _initialize() -> void:
	var o := {"runs": "8", "from": "1", "nur": "", "baum": "leer", "alles": "0"}
	for a in OS.get_cmdline_user_args():
		o[a.split("=")[0]] = a.split("=")[1]
	var load_out := {"troops": Meta.START_TROOPS + [Sim.KRAEHEN], "finds": Meta.START_FINDS, "relics": range(15) if o.baum == "voll" else [], "pot": 0}
	if o.alles == "1":
		load_out.troops = range(Sim.KINDS)
		load_out.finds = range(Sim.FINDS.size())
	for t in Meta.TASKS:
		if o.nur != "" and not o.nur.split(",").has(t.id):
			continue
		var hits := 0
		var best := 0
		var need := 1
		for s in range(int(o.from), int(o.from) + int(o.runs)):
			var p := play(t.id, s, load_out)
			best = maxi(best, p[0])
			need = p[1]
			hits += 1 if p[0] >= p[1] else 0
		print("A;%s;%d;%s;%d;%d" % [t.id, hits, o.runs, best, need])
	quit()

func play(id: String, s: int, load_out: Dictionary) -> Array[int]:
	load_out = load_out.duplicate()
	load_out.stufe = {"nachteule": Sim.V_ZUGABE, "abspann": Sim.V_FINALE}.get(id, 0)
	if id in ["topfgucker", "buffet"]:
		load_out.pot = Sim.K_FONDUE
	load_out.welt = "western" if Meta.task(id).art == 3 else "suppe"
	var sim: Sim = Meta.new_sim(s, false, load_out)
	Western.bot_wagons = 2 if id == "kurzzug" else 4
	r.seed = s * 7919 + 13
	var limit := 5000.0 if id == "ueberlaenge" else 3600.0
	while not sim.over and sim.time < limit:
		if sim.paused:
			if sim.decision:
				if id == "abgang":
					sim.stop()
				elif sim.bosses >= 3 and id != "ueberlaenge":
					sim.stop()
				else:
					sim.go_on()
			else:
				wish(id, sim)
		sim.step()
		if sim.tick % 40 == 0: # geschafft, der Rest des Runs ist egal
			var p := Meta.progress(id, sim, {"stempel": {"alt": 1, "druck": 1, "suppe": 1}})
			if p[0] >= p[1]:
				break
	return Meta.progress(id, sim, {"stempel": {"alt": 1, "druck": 1, "suppe": 1}}) # der letzte Kessel fehlt noch

## Eine einfache Spielweise, die auf die Aufgabe hinarbeitet.
func wish(id: String, sim: Sim) -> void:
	var n := sim.player_level - 1
	match id:
		"flop":
			return sim.keep()
		"diaet":
			if n >= 3 and n % 3 == 1:
				return sim.keep()
		"hosentasche":
			if n >= 8 and n <= 13:
				return sim.keep()
	var best := ""
	var bs := -1.0
	for c in sim.offer:
		var v := Bots.score(sim, c, "ein Favorit", r)
		var i := Sim.num(c)
		var fresh := c[0] == "t" and sim.count[i] == 0
		match id:
			"knochenjob":
				v = -9.0 if fresh and sim.bosses == 0 else Bots.score(sim, c, "Skelett", r)
			"kammerspiel":
				v = -9.0 if fresh and (sim.kinds() >= 2 or not i in [Sim.MOPS, Sim.HASE]) and sim.bosses < 2 else v # Partner des Skeletts
			"steinlos":
				v = -9.0 if c == "t3" else v
			"ensemble", "buffet":
				v = 20.0 if fresh else v
			"geheimrezept":
				v = Bots.score(sim, c, "Mischung 1", r)
			"takt":
				v = 20.0 if c == "s1" else v
			"sieben":
				v = Bots.score(sim, c, "Schleim", r)
			"slapstick":
				v = Bots.score(sim, c, "Mops", r)
			"eiersalat":
				v = Bots.score(sim, c, "Huhn", r)
			"muskel":
				v = 20.0 if c == "s0" else v
			"geburtstag":
				v = 20.0 if c == "s3" else v
			"dreifach":
				v = Bots.score(sim, c, "gleichmäßig", r) + (10.0 if c[0] == "l" else (4.0 if c[0] == "s" else 0.0)) - (30.0 if c[0] == "f" else 0.0)
			"menue":
				v = 15.0 if c[0] == "t" else v
		if v > bs:
			bs = v
			best = c
	if best == "" or not sim.take(best):
		sim.keep()

extends RefCounted
## Prüfstand für Builds: Ein fertiger Aufbau startet mitten im Run und bekommt keine Karten mehr. Gemessen wird, wie lange er durchhält.
## Oder mit kraft=1: vier Wellen, jede stellt eine andere Frage, der Kessel hält alles aus. Gemessen werden Schaden an Gegnern und am Kessel.
## tools/bau.sh datei [seeds=6] [welle=9] [set=…]. Je Zeile der Datei ein Aufbau: "Name|t1:3:2 t7:3:3 s0:2 g4 p2 m3 x11"
## t = Art:Karten:Stufe, s = Wert, g/p/m = Gewürz, Tauschgeschäft, Meisterkarte, x = Fundstück, k = Kessel, d = sein Druck oder Köcheln.

const KURZ := 50.0 # so lange dauert jede der vier Wellen

static func run(o: Dictionary) -> void:
	var lines := FileAccess.get_file_as_string(o.bau).split("\n", false)
	for i in range(int(o.teil), lines.size(), int(o.teile)):
		var name := lines[i].get_slice("|", 0)
		var t: Array[int] = []
		var last: Sim
		var d := []
		d.resize(Sim.SRC_MIX + 1)
		d.fill(0.0)
		var weh := 0.0
		for s in int(o.seeds):
			last = halten(lines[i].get_slice("|", 1), int(o.welle), 500 + s, o.welt, o.has("kraft"))
			t.append(int(last.dealt.reduce(func(a: float, b: float) -> float: return a + b) / 1000.0) if o.has("kraft") else int(last.time - 125.0 * int(o.welle)))
			weh += (1e9 - last.hp) / 1000.0 / int(o.seeds)
			for q in d.size():
				d[q] += last.dealt[q]
		print("B;%s;%s;%s;%.2f;%s" % [name, "-".join(t.map(func(x: int) -> String: return str(x))), "-".join(d.map(func(x: float) -> String: return str(int(x / 1000.0)))), weh, "-".join(last.duo_dmg.map(func(x: float) -> String: return str(int(x / 1000.0))))] + ";S " + "-".join(last.skill_dmg.map(func(x: float) -> String: return str(int(x / 1000.0)))) + " mal " + "-".join(last.skill_mal.map(func(x: int) -> String: return str(x))))

static func halten(teile: String, w: int, s: int, welt := "", kraft := false) -> Sim:
	var pot := 0
	for c in teile.split(" ", false):
		if c[0] == "k":
			pot = Sim.num(c)
	var sim: Sim = Meta.new_sim(s, false, {"welt": welt, "troops": range(Sim.KINDS), "finds": [], "relics": [], "pot": pot})
	while sim.wave_kinds.size() < w + 6:
		sim._plan_waves()
	sim.wave = w
	sim.bosses = w / Sim.SECTION
	sim.time = 125.0 * w
	sim.player_level = 2 + int(w * 1.3)
	sim.drive = sim._drive()
	if not teile.contains("t0:"): # das erste Skelett ist sonst immer dabei
		sim.count[0] = 0
		sim.troops.clear()
	for c in teile.split(" ", false):
		var p := c.split(":")
		var i := int(p[0].substr(1))
		match c[0]:
			"t":
				while sim.count[i] < int(p[1]):
					sim._learn("t", i)
				sim.level[i] = int(p[2])
			"s":
				sim.stat[i] = int(p[1])
			"g", "p", "m":
				sim._learn(c[0], i)
			"f":
				sim._fuse(i)
			"x":
				sim.finds.append(i)
			"d": # so viel Druck hat der Schnellkochtopf, so lange köchelt die Suppe schon
				sim.druck = i if pot == Sim.K_DRUCK else 0
				sim.sud = mini(i, 1) if pot == Sim.K_SUPPE else 0
	sim._taste()
	sim._refresh_hp()
	sim.xp_bonus = 0.0
	sim.extra_picks = 0
	sim.next_at = 1e12
	sim.hp = sim.max_hp
	sim.wave_left = sim.wave_len()
	sim.offer = []
	sim.paused = false
	if kraft:
		for q in 4:
			sim.wave_kinds[w + q] = Fragen.WELLE[(q + s) % 4]
			sim.fragen[w + q] = (q + s) % 4
		sim.boss = null
		sim.max_hp = 1e9
		sim.hp = 1e9
		sim.wave_left = KURZ
		while sim.wave < w + 4:
			var vorher := sim.wave
			sim.step()
			if sim.wave != vorher:
				sim.wave_left = KURZ
		return sim
	while not sim.over and sim.time < 125.0 * w + 4000.0:
		if sim.decision:
			sim.go_on()
		sim.step()
	return sim

extends RefCounted
## Prüfstand: Welche Truppe beantwortet welche Frage? Ein fester Aufbau steht eine einzige Welle durch, gemessen wird der Schaden am Kessel.
## tools/fragen.sh [seeds=6] [welt=western] [welle=10] [set=…]. Kleiner ist besser, 100 = Schnitt aller Truppen bei dieser Frage.

static func run(o: Dictionary) -> void:
	for k in range(int(o.teil), Sim.KINDS, int(o.teile)):
		for q in range(-1, Fragen.ANZAHL):
			var sum := 0.0
			for s in int(o.seeds):
				sum += _welle(o, k, q, 100 + s)
			print("P;%d;%d;%.1f" % [k, q, sum / int(o.seeds)])

static func _welle(o: Dictionary, k: int, q: int, s: int) -> float:
	var sim: Sim = Meta.new_sim(s, false, {"welt": o.welt})
	var w := int(o.welle)
	while sim.wave_kinds.size() < w + 3:
		sim._plan_waves()
	if o.welt == "western":
		sim.set("MAX_WAGONS", 4)
		for i in 2:
			sim.call("_couple")
	sim.wave = w
	sim.wave_kinds[w] = Fragen.WELLE[q] if q >= 0 else Sim.W_GEMISCHT
	sim.fragen[w] = q
	sim.time = 130.0 * w
	sim.player_level = 2 + int(w * 1.3)
	sim.stat.assign([w / 5, w / 5, w / 5, w / 5])
	for n in 4 - sim.count[k]:
		sim._learn("t", k)
	sim.level[k] = clampi(1 + w / 5, 1, 3)
	if k != Sim.SKELETT:
		sim._learn("t", Sim.SKELETT)
	sim._refresh_hp()
	sim.next_at = 1e12
	sim.max_hp = 1e7
	sim.hp = 1e7
	sim.offer = []
	sim.paused = false
	sim.wave_left = sim.wave_len()
	while sim.wave == w and not sim.over:
		sim.step()
	return sim.fragen_log.reduce(func(a: float, z: Array) -> float: return a + z[2], 0.0) * sim.max_hp

class_name Bots
extends RefCounted
## Spielweisen für die Simulation: wie oft auslassen (KEEP) und welche Karte nehmen (STYLES).

const KEEP: Array[String] = ["nie auslassen", "erste 2", "erste 4", "erste 8", "jedes 4.", "jedes 3.", "jedes 2.", "Mitte", "spät", "ab Level 15 jedes 2.", "schwache Karten", "zum Kessel", "immer auslassen"]
const STYLES: Array[String] = ["gleichmäßig", "ein Favorit", "zufällig", "Skelett", "Schleim", "Irrlicht", "Golem", "Krähen", "Geist", "Pilz", "Feuer", "Mops", "Hase", "Krake", "Huhn",
	"Mischung 1", "Mischung 2", "Mischung 3", "Mischung 4", "Mischung 5", "Mischung 6", "Mischung 7", "Mischung 8", "Mischung 9", "Mischung 10", "Mischung 11", "Mischung 12", "Vielfalt",
	"blind", "erste Karte", "schlau", "schlau Scharf", "schlau Knallig", "schlau Spukig", "schlau Schleimig", "schlau Herzhaft", "schlau Spritzig"]

## Wert einer Karte für eine Truppe im Mittelpunkt: ausrasten, dafür nötige Werte, mehr davon.
static func _focus(sim: Sim, id: String, f: int) -> float:
	var i := Sim.num(id)
	match id[0]:
		"l":
			return 10.0 if i == f else 5.0
		"s":
			if i == Sim.GLUTHITZE:
				return 5.5 - sim.stat[i]
			if sim.missing(f)[i] > 0:
				return 8.0
			var later: Array = Sim.NEEDS[f][2]
			return 6.0 if later[i] > sim.stat[i] else 3.0
	if i == f:
		return 9.0 if sim.count[i] < 3 else 6.5
	return 7.5 if sim.count[i] == 0 and sim.player_level > 4 else 2.5

static func score(sim: Variant, id: String, style: String, r: RandomNumberGenerator) -> float:
	var i := Sim.num(id)
	if id[0] == "w": # Welt 2: noch ein Waggon, sobald alles besetzt ist
		return 8.5 if sim.wagons.size() < Western.bot_wagons and sim.seats_taken() >= sim.seats() - 1 else -0.5
	if id[0] == "h": # Welt 3: mehr Licht, nach und nach
		return r.randf() * 10.0 if style == "zufällig" and sim.helle < Krimi.bot_licht else (7.0 if sim.helle < mini(Krimi.bot_licht, 1 + sim.player_level / 4) else -0.5)
	if id[0] == "f": # Goldkarten nimmt fast jeder
		return 11.0 if style != "zufällig" else 5.0 + r.randf() * 5.0
	if Karten.eigen(id) and style != "zufällig": # Gewürze, Tauschgeschäfte, Meisterkarten
		return Karten.passt(sim, id) * 9.0
	match style:
		"zufällig":
			return r.randf() * 10.0
		"gleichmäßig": # immer das, wovon am wenigsten da ist
			var have: int = {"t": sim.count, "l": sim.level, "s": sim.stat}[id[0]][i]
			return 9.0 - have + r.randf() * 0.5
		"Vielfalt": # von allem etwas, dann aufwerten
			if id[0] == "t":
				return 12.0 if sim.count[i] == 0 else 6.0
			return 9.0 if id[0] == "l" else 8.0 - sim.stat[i] + r.randf() * 0.5
		"ein Favorit": # die Truppe, in der schon am meisten steckt
			var f := 0
			for k in Sim.KINDS:
				if sim.count[k] + 2 * sim.level[k] > sim.count[f] + 2 * sim.level[f]:
					f = k
			return _focus(sim, id, f)
	if style.begins_with("Mischung"): # zwei Truppen gemeinsam ausrasten lassen
		var best := 0.0
		for f: int in Sim.MIX[int(style.get_slice(" ", 1)) - 1]:
			if not sim.merged.has(f) and not sim.raging(f):
				best = maxf(best, _focus(sim, id, f) + (2.0 if id == "t%d" % f and sim.count[f] == 0 else 0.0))
		return best if best > 0.0 else 9.0 - ({"t": sim.count, "l": sim.level, "s": sim.stat}[id[0]][i] as int)
	return _focus(sim, id, STYLES.find(style) - 3)

static func choose(sim: Sim, keep: String, style: String, r: RandomNumberGenerator) -> void:
	if sim.decision: # nach dem dritten Boss ist Schluss
		if sim.bosses >= 3:
			sim.stop()
		else:
			sim.go_on()
		return
	if Schlau.NAMEN.has(style): # entscheidet auch selbst, wann er auslässt
		Schlau.choose(sim, style)
		return
	if style in ["passend", "unpassend"]: # wie "schlau", achtet aber auf die Fragen der Wellen oder nimmt gerade das Falsche
		var top := ""
		var most := -1.0
		for id in sim.offer:
			var v := Schlau.wert(sim, id, []) * (1.0 + (1.2 if style == "passend" else -0.9) * Fragen.gesucht(sim, id))
			if v > most:
				most = v
				top = id
		sim.take(top)
		return
	if style == "blind": # klickt irgendwo hin, "erste Karte" immer ganz links
		sim.take(sim.offer[r.randi_range(0, sim.offer.size() - 1)])
		return
	if style == "erste Karte":
		sim.take(sim.offer[0])
		return
	var best := ""
	var bs := -1.0
	for id in sim.offer:
		var s := score(sim, id, style, r)
		if s > bs:
			bs = s
			best = id
	var n := sim.player_level - 1 # die erste Karte nimmt jeder
	var hold := false
	match keep:
		"immer auslassen":
			hold = true
		"erste 2":
			hold = n >= 1 and n <= 2
		"erste 4":
			hold = n >= 1 and n <= 4
		"erste 8":
			hold = n >= 1 and n <= 8
		"jedes 4.":
			hold = n % 4 == 3
		"jedes 3.":
			hold = n % 3 == 2
		"Mitte": # vier am Stück zwischen Boss 1 und 2
			hold = n >= 12 and n <= 15
		"spät":
			hold = n >= 20 and n <= 23
		"jedes 2.":
			hold = n % 2 == 1
		"ab Level 15 jedes 2.":
			hold = n >= 15 and n % 2 == 1
		"schwache Karten": # lässt nur aus, wenn nichts Passendes dabei ist
			hold = bs < 5.5 and sim.player_level > 2 and sim.kept * 4 < sim.player_level # höchstens jedes vierte Mal
		"zum Kessel": # spielt so, wie es der Kessel belohnt
			match sim.pot:
				Sim.K_DRUCK: # Dampf ablassen, wenn der Knall zu weh täte
					hold = sim.will_bang() and (sim.hp < sim.max_hp * 0.75 or sim.boss != null)
				Sim.K_SUPPE: # erst köcheln lassen, bis es sich lohnt
					hold = n >= 2 and sim.sud < 2 and (sim.sud == 1 or bs < 8.0) and sim.hp > sim.max_hp * 0.5
				_:
					hold = bs < 5.5 and sim.player_level > 2 and sim.kept * 4 < sim.player_level
	if hold or not sim.take(best):
		sim.keep()

static func play(seed_value: int, keep: String, style: String, endless := false, lows: Array = [], load_out := {}, welt := "") -> Sim:
	load_out = load_out.duplicate()
	load_out.welt = welt
	var sim := Meta.new_sim(seed_value, false, load_out)
	var r := RandomNumberGenerator.new()
	r.seed = seed_value * 7919 + 13
	while not sim.over and sim.time < 6000.0:
		if endless and sim.decision:
			sim.go_on()
		elif sim.paused:
			choose(sim, keep, style, r)
		sim.step()
		while lows.size() <= sim.wave: # tiefster Stand des Kessels je Welle, in Prozent
			lows.append(100.0)
		lows[sim.wave] = minf(lows[sim.wave], sim.hp / Sim.K_HP * 100.0)
	return sim

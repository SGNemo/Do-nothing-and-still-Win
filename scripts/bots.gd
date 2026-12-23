class_name Bots
extends RefCounted
## Spielweisen für die Simulation: wie oft behalten (KEEP) und welche Karte nehmen (STYLES).

const KEEP: Array[String] = ["nie behalten", "mind. brodelt", "mind. kocht", "mind. glüht", "jedes 4. behalten", "jedes 2. behalten", "schwache Karten", "immer behalten"]
const STYLES: Array[String] = ["gleichmäßig", "ein Favorit", "zufällig", "Skelett", "Schleim", "Irrlicht", "Golem", "Krähen", "Geist", "Pilz", "Feuer", "Mischung 1", "Mischung 2", "Mischung 3", "Mischung 4", "Mischung 5", "Mischung 6"]

## Wert einer Karte für eine Truppe im Mittelpunkt: ausrasten, dafür nötige Werte, mehr davon.
static func _focus(sim: Sim, id: String, f: int) -> float:
	var i := int(id[1])
	match id[0]:
		"l":
			return 10.0 if i == f else 5.0
		"s":
			if sim.missing(f)[i] > 0:
				return 8.0
			var later: Array = Sim.NEEDS[f][2]
			return 6.0 if later[i] > sim.stat[i] else 3.0
	if i == f:
		return 9.0 if sim.count[i] < 3 else 6.5
	return 7.5 if sim.count[i] == 0 and sim.player_level > 4 else 2.5

static func score(sim: Sim, id: String, style: String, r: RandomNumberGenerator) -> float:
	var i := int(id[1])
	if id[0] == "f": # Goldkarten nimmt fast jeder
		return 11.0 if style != "zufällig" else 5.0 + r.randf() * 5.0
	match style:
		"zufällig":
			return r.randf() * 10.0
		"gleichmäßig": # immer das, wovon am wenigsten da ist
			var have: int = {"t": sim.count, "l": sim.level, "s": sim.stat}[id[0]][i]
			return 9.0 - have + r.randf() * 0.5
		"ein Favorit": # die Truppe, in der schon am meisten steckt
			var f := 0
			for k in Sim.KINDS:
				if sim.count[k] + 2 * sim.level[k] > sim.count[f] + 2 * sim.level[f]:
					f = k
			return _focus(sim, id, f)
	if style.begins_with("Mischung"): # zwei Truppen gemeinsam ausrasten lassen
		var best := 0.0
		for f: int in Sim.MIX[int(style[-1]) - 1]:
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
	var best := ""
	var bs := -1.0
	for id in sim.offer:
		var s := score(sim, id, style, r)
		if s > bs:
			bs = s
			best = id
	var after := Sim.stage_for(sim.essence - sim.price())
	var hold := false
	match keep:
		"immer behalten":
			hold = true
		"mind. brodelt":
			hold = after < 1
		"mind. kocht":
			hold = after < 2
		"mind. glüht":
			hold = after < 3
		"jedes 4. behalten":
			hold = sim.player_level % 4 == 0
		"jedes 2. behalten":
			hold = sim.player_level % 2 == 0
		"schwache Karten": # behält nur, wenn nichts Passendes dabei ist
			hold = bs < 5.5 and sim.player_level > 2
	if hold or not sim.take(best):
		sim.keep()

static func play(seed_value: int, keep: String, style: String) -> Sim:
	var sim := Sim.new(seed_value)
	var r := RandomNumberGenerator.new()
	r.seed = seed_value * 7919 + 13
	while not sim.over and sim.time < 3600.0:
		if sim.paused:
			choose(sim, keep, style, r)
		sim.step()
	return sim

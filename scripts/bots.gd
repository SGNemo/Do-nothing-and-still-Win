class_name Bots
extends RefCounted
## Kaufstrategien für die Simulation. Gleiche Einkaufsliste, unterschiedlich viel Zurückhaltung.

const KEEP := {
	"alles behalten": -1,
	"alles ausgeben": 0,
	"mind. brodelt halten": 90,
	"mind. kocht halten": 200,
	"mind. glüht halten": 380,
	"25 % behalten": 25,
	"50 % behalten": 90,
	"75 % behalten": 75,
	"nach Vorschau": -2,
}

## Einkaufsstile: Reihenfolge, in der gekauft wird (wiederholt sich).
const STYLES := {
	"breit": ["t0", "t2", "t1", "l0", "s0", "l2", "t0", "l1", "s2", "t2", "s1", "t1", "l0", "l2", "s2", "s1", "l0", "l2", "s0", "l1", "l1"],
	"Skelett": ["t0", "t0", "l0", "s2", "t0", "l0", "s2", "l0", "t0", "s0", "t0", "t2", "s1"],
	"Schleim": ["t1", "t1", "l1", "s0", "t1", "l1", "s0", "l1", "t1", "s1", "t0", "s2", "t0"],
	"Irrlicht": ["t2", "t2", "l2", "s1", "t2", "l2", "s1", "l2", "t2", "s0", "t0", "t0", "s2"],
}

static func shop(sim: Sim, keep: String, style: String, r: RandomNumberGenerator, memo: Dictionary) -> void:
	var floor_e := 0
	var kind := sim.wave_kinds[sim.wave]
	match keep:
		"alles behalten":
			return
		"25 % behalten", "50 % behalten", "75 % behalten":
			floor_e = int(sim.essence * KEEP[keep] / 100.0)
		"nach Vorschau":
			floor_e = [90, 200, 0, 90, 90][kind]
		_:
			floor_e = KEEP[keep]
	if style == "zufällig":
		while true:
			var opts: Array[String] = []
			for id: String in ["t0", "t1", "t2", "l0", "l1", "l2", "s0", "s1", "s2"]:
				if sim.can_buy(id) and sim.essence - sim.cost(id) >= floor_e:
					opts.append(id)
			if opts.is_empty():
				return
			sim.buy(opts[r.randi_range(0, opts.size() - 1)])
	var list: Array = STYLES[style]
	var misses := 0
	var i: int = memo.get("i", 0)
	while misses < list.size():
		var id: String = list[i % list.size()]
		if sim.cost(id) < 0: # nicht (mehr) möglich
			i += 1
			misses += 1
			continue
		if sim.essence - sim.cost(id) < floor_e or not sim.buy(id):
			break # darauf wird gespart
		i += 1
		misses = 0
	memo["i"] = i

static func play(seed_value: int, keep: String, style: String) -> Sim:
	var sim := Sim.new(seed_value)
	var r := RandomNumberGenerator.new()
	r.seed = seed_value * 7919 + 13
	var memo := {}
	while not sim.over and sim.time < 1500.0:
		if sim.paused:
			shop(sim, keep, style, r, memo)
			sim.resume()
		sim.step()
	return sim

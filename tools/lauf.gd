extends RefCounted
## Gemeinsamer Teil der Simulation, läuft im Editor-Godot (simulate.gd) und in der schnellen Fassung (schnell.sh).
## Werte ausprobieren, ohne die Datei zu ändern: set="POWER:1.3,T_DMG.3:60"

static func run(args: PackedStringArray) -> void:
	var o := {"runs": "50", "from": "1", "styles": ",".join(Bots.STYLES), "keep": ",".join(Bots.KEEP), "endlos": "0", "set": ""}
	for a in args:
		var kv := a.split("=")
		o[kv[0]] = kv[1]
	var sc: GDScript = load("res://scripts/sim.gd")
	for part: String in o.set.split(",", false):
		var name := part.get_slice(":", 0)
		var v := float(part.get_slice(":", 1))
		if name.contains("."):
			var arr: Array = sc.get(name.get_slice(".", 0))
			arr[int(name.get_slice(".", 1))] = v
		else:
			assert(sc.get(name) != null)
			sc.set(name, v)
		if not name.contains(".") and sc.get(name) != v:
			print("ERROR: unbekannter Wert ", name)
			return
	for style: String in o.styles.split(","):
		for keep: String in o.keep.split(","):
			if keep == "immer auslassen" and style != "gleichmäßig":
				continue # kauft nie, der Stil ist egal
			for s in range(int(o.from), int(o.from) + int(o.runs)):
				var lows: Array = []
				print(line(Bots.play(s, keep, style, o.endlos == "1", lows), s, keep, style) + ";" + join(lows))

static func join(a: Array) -> String:
	return "-".join(a.map(func(x: Variant) -> String: return str(int(x))))

static func line(m: Sim, s: int, keep: String, style: String) -> String:
	return "R;" + ";".join([style, keep, s, int(m.won), int(m.time), int(m.hp), int(m.earned), m.taken, m.wave, join(m.wave_kinds.slice(0, m.wave + 1)), m.defeat_reason().kind,
		join(m.level_times), m.player_level, m.kept, m.chests, join(m.dealt), join(m.count), join(m.level), join(m.finds), m.bosses, join(m.mixes), join(m.boss_times)].map(func(x: Variant) -> String: return str(x)))

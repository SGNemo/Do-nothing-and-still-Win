extends RefCounted
## Gemeinsamer Teil der Simulation, läuft im Editor-Godot (simulate.gd) und in der schnellen Fassung (schnell.sh).
## Werte ausprobieren, ohne die Datei zu ändern: set="POWER:1.3,T_DMG.3:60"

static func run(args: PackedStringArray) -> void:
	var o := {"runs": "50", "from": "1", "styles": ",".join(Bots.STYLES), "keep": ",".join(Bots.KEEP), "endlos": "0", "set": "", "ausr": "", "welt": "", "topf": "0", "stufe": "0", "seeds": "6", "welle": "10"}
	for a in args:
		var kv := a.split("=")
		o[kv[0]] = kv[1]
	var sc: GDScript = load("res://scripts/sim.gd")
	for part: String in o.set.split(",", false):
		var name := part.get_slice(":", 0)
		sc = load("res://scripts/%s.gd" % (name.get_slice("/", 0).to_lower() if name.contains("/") else "sim"))
		name = name.get_slice("/", 1) if name.contains("/") else name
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
	if o.has("bau"):
		load("res://tools/bau.gd").run(o)
		return
	if o.has("jagd"): # nur die Bosskämpfe
		load("res://tools/jagd.gd").run(o, gear(o.ausr, int(o.topf), int(o.stufe)))
		return
	if o.has("teil"): # Prüfstand für die Fragen
		load("res://tools/fragen.gd").run(o)
		return
	if o.has("plaene"): # feste Builds, je Zeile "Name|t1 t10 g2 m3". zettel=1: der Build steht auf dem Merkzettel
		_plaene(o)
		return
	for style: String in o.styles.split(","):
		for keep: String in o.keep.split(","):
			if keep == "immer auslassen" and style != "gleichmäßig":
				continue # kauft nie, der Stil ist egal
			for s in range(int(o.from), int(o.from) + int(o.runs)):
				var lows: Array = []
				var m := Bots.play(s, keep, style, o.endlos == "1", lows, gear(o.ausr, int(o.topf), int(o.stufe)), o.welt)
				print(line(m, s, keep, style) + ";" + join(lows) + ";" + karten(m) + ";" + " ".join(Bots.folge))
				for i in m.fragen_log.size():
					var q: Array = m.fragen_log[i]
					if q[0] >= 0:
						print("Q;%d;%d;%d;%.1f;%.3f;%d;%s;%s" % [q[4], i, q[0], q[1], q[2], int(m.over and not m.won and i == m.wave), join(q[3]), style])
				if m is Krimi:
					print("K;%d;%d;%d;%d;%d;%d;%d" % [int(m.won), m.helle, m.ausgefressen, m.gerettet, m.verpasst, m.erwischt, int(100.0 * m.dunkel_zeit / maxf(1.0, m.gegner_zeit))])
				if m is Western:
					print("W;%d;%d;%d;%d;%d;%d;%d;%d;%d;%d;%d" % [int(m.won), m.wagons.size(), m.seats_taken(), m.wrecks, m.crashes, m.duels[0], m.duels[1], m.torn, m.gold_got, m.booms, m.first_crashes])

## Ausrüstung: ausr=start wie im allerersten Run, ausr=voll mit allen Relikten, sonst alles frei ohne Relikte.
static func gear(n: String, pot := 0, stufe := 0) -> Dictionary:
	var out := {"troops": range(Sim.KINDS), "finds": range(Sim.FINDS.size()), "relics": range(15) if n == "voll" else [], "pot": pot, "stufe": stufe}
	if n.begins_with("r"): # einzelne Relikte zum Messen: r5.6.7
		out.relics = Array(n.substr(1).split(".", false)).map(func(x: String) -> int: return int(x))
	if n.begins_with("start"): # start, starttruppen (alle Funde), startfunde (alle Truppen)
		out.troops = Meta.START_TROOPS if n != "startfunde" else out.troops
		out.finds = Meta.START_FINDS if n != "starttruppen" else out.finds
	return out

static func join(a: Array) -> String:
	return "-".join(a.map(func(x: Variant) -> String: return str(int(x))))

static func line(m: Sim, s: int, keep: String, style: String) -> String:
	return "R;" + ";".join([style, keep, s, int(m.won), int(m.time), int(m.hp), int(m.earned), m.taken, m.wave, join(m.wave_kinds.slice(0, m.wave + 1)), m.defeat_reason().kind,
		join(m.level_times), m.player_level, m.kept, m.chests, join(m.dealt), join(m.count), join(m.level), join(m.finds), m.bosses, join(m.mixes), join(m.boss_times)].map(func(x: Variant) -> String: return str(x)))

## Genommene Gewürze, Tauschgeschäfte, Meisterkarte und Combos ab Stufe 2 am Ende, für die Auswertung.
static func karten(m: Sim) -> String:
	var out: Array[String] = []
	for id in Karten.alle():
		if m.hat_karte(id):
			out.append(id)
	for g in Geschmack.ANZAHL:
		if m.combo(g) > 0:
			out.append("%s %d" % [Geschmack.NAMES[g], m.combo(g)])
	return ",".join(out)

## Kommt der Build zustande, und gewinnt er dann? Ausgabe "Z;Name;Seed;Sieg;Wellen;Truppen da;Truppen soll;Karten da;Karten soll;fertig bei Level;Folge"
static func _plaene(o: Dictionary) -> void:
	for l in FileAccess.get_file_as_string(o.plaene).split("\n", false):
		var ziel: Array[String] = []
		ziel.assign(l.get_slice("|", 1).split(" ", false))
		for s in range(int(o.from), int(o.from) + int(o.runs)):
			var g := gear(o.ausr, int(o.topf), int(o.stufe))
			if o.get("zettel", "0") == "1":
				g.rezept = ziel.filter(func(id: String) -> bool: return id[0] != "s")
			var stil: String = "plan" if not ziel.is_empty() else l.get_slice("|", 0)
			Schlau.ziel = ziel
			var m := Bots.play(s, "nie auslassen", stil, false, [], g, o.welt)
			var da := [0, 0, 0, 0]
			for id in ziel:
				if id[0] != "s":
					var x := 0 if id[0] == "t" else 2
					da[x + 1] += 1
					da[x] += int(m.dabei(Sim.num(id)) if x == 0 else m.hat_karte(id))
			print("Z;%s;%d;%d;%d;%d;%d;%d;%d;%s;%s" % [l.get_slice("|", 0), s, int(m.won), m.wave, da[0], da[1], da[2], da[3], " ".join(Bots.folge), join(m.duo_dmg.map(func(x: float) -> float: return x / 1000.0))])

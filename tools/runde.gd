extends SceneTree
## Spielt ganze Runs mit Ausrüstung und gibt je Run eine Zeile JSON aus, zusammengefasst von tools/feld.py
# runs from welt ausr topf stufe style(nimm|nebenbei|blind|schlau|geschmack...) art endlos
func _init() -> void:
	var o := {"runs": "8", "style": "nebenbei", "from": "1", "art": "-1", "topf": "0", "stufe": "0", "ausr": "start", "welt": "suppe", "name": "x"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	if o.has("set"):
		for teil: String in o.set.split(","):
			var wo: String = teil.get_slice("/", 0)
			var sk: GDScript = load("res://scripts/%s.gd" % wo.to_lower())
			var was: String = teil.get_slice("/", 1).get_slice(":", 0)
			var wert: float = float(teil.get_slice(":", 1))
			if was.contains("."):
				var feld: Array = sk.get(was.get_slice(".", 0))
				feld[int(was.get_slice(".", 1))] = wert
			else:
				sk.set(was, wert)
	for s in range(int(o.from), int(o.from) + int(o.runs)):
		var aus := {"troops": Meta.START_TROOPS if o.ausr == "start" else range(12), "finds": Meta.START_FINDS if o.ausr == "start" else range(Sim.FINDS.size()),
			"relics": range(15) if o.ausr == "voll" else [], "karten": 0 if o.ausr == "erst" else 3, "pot": int(o.topf), "stufe": int(o.stufe), "welt": o.welt}
		if o.ausr == "erst":
			aus.troops = Meta.START_TROOPS
			aus.finds = Meta.START_FINDS
		if o.has("v"):
			aus.varianten = range(12).map(func(_k: int) -> int: return int(o.v))
		var sim: Dammbruch = Meta.new_sim(s, false, aus)
		sim.lieb = (s - 1) % 12 if o.art == "alle" else int(o.art)
		if o.style == "knall":
			var kn := range(12).filter(func(k: int) -> bool: return Karten.knallt(k))
			sim.lieb = kn[s % kn.size()]
		if sim.lieb >= 0 and not sim.offer.has("t%d" % sim.lieb):
			sim.offer[0] = "t%d" % sim.lieb
		var r := RandomNumberGenerator.new()
		r.seed = s
		var n := 0
		var haengt := 0
		var karten := 0
		while not sim.over and sim.time < 3000.0:
			n += 1
			if n % 500 == 0 and o.has("laut"):
				printerr(n, " ", sim.time, " ", sim.wave, " ", sim.paused, sim.offer, sim.decision, " ", sim.hp, " ", sim.enemies.size(), " ", Time.get_ticks_msec())
			if n > 80000:
				haengt = 1
				break
			if sim.decision:
				if sim.bosses < 3 or o.has("endlos"):
					sim.go_on()
				else:
					sim.stop()
					break
			if sim.paused:
				karten += 1
				if o.style == "nimm":
					if not sim.nimm():
						sim.keep()
				elif o.style in ["geschmack", "knall", "wenige", "viele"]:
					if not baue(sim, o.style):
						sim.keep()
				else:
					Bots.choose(sim, "", o.style, r)
			sim.step()
		if sim.time >= 3000.0 and not sim.over:
			haengt = 1
		var bb: Array = sim.protokoll.filter(func(z: Array) -> bool: return z[1] == "Boss weg").map(func(z: Array) -> int: return int(z[2] / 1.76))
		print(JSON.stringify({"name": o.name, "s": s, "sieg": sim.bosses >= 3 or sim.won, "sturm": sim.wave + 1, "zeit": int(sim.time / 1.76), "karten": karten, "bosse": bb, "h": haengt, "lieb": sim.lieb, "hp": sim.protokoll.filter(func(z: Array) -> bool: return z[1] == "geschafft").map(func(z: Array) -> int: return z[2]), "kippw": sim.protokoll.filter(func(z: Array) -> bool: return String(z[1]).to_lower().contains("kipp") or String(z[1]).to_lower().contains("bruch")).map(func(z: Array) -> int: return z[3]), "not": sim.protokoll.filter(func(z: Array) -> bool: return z[1] == "Notkarte").map(func(z: Array) -> int: return z[3]), "rang": Array(sim.rang).max(), "ausbau": int(Array(sim.ausbau).max()), "wuchs": sim.protokoll.filter(func(z: Array) -> bool: return String(z[1]).begins_with("DREHT")).map(func(z: Array) -> int: return z[3] + 1), "kipp": sim.brueche[0][0] if not sim.brueche.is_empty() else 0, "arten": range(12).filter(func(k: int) -> bool: return sim.level[k] >= 4), "leben": int(sim.hp / sim.max_hp * 100)}))
	quit()

func baue(s: Dammbruch, stil: String) -> bool:
	if s.lieb < 0:
		s.lieb = 0
	var ziel := s.lieb
	if s.raging(s.lieb): # wer als Nächstes ausrasten soll
		for k in Sim.KINDS:
			if s.count[k] > 0 and not s.raging(k) and (ziel == s.lieb or s.level[k] > s.level[ziel]) and (stil != "geschmack" or teilt(k, s.lieb)):
				ziel = k
	var best := ""
	var bw := 0.0
	for id in s.offer:
		var w := s.hilft(id, ziel) + 0.8 * s.hilft(id, s.lieb) + (0.1 if id[0] == "s" else 0.0)
		var i := Sim.num(id)
		if id[0] == "t" and s.count[i] == 0 and i != s.lieb:
			match stil:
				"geschmack":
					w = 3.0 if s.kipp and teilt(i, s.lieb) else 0.0
				"knall":
					w = 4.0 if Karten.knallt(i) else 0.0
				"wenige":
					w = 3.0 if s.kipp and s.kinds() < 2 else 0.0
				"viele":
					w = 3.5 if s.kipp else 1.2
		if id[0] == "f" and stil == "wenige":
			w = 0.0
		if w > bw:
			bw = w
			best = id
	return best != "" and s.take(best)

func teilt(a: int, b: int) -> bool:
	return Geschmack.VON[a].any(func(g: int) -> bool: return Geschmack.VON[b].has(g))

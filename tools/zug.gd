extends SceneTree
## Vergleicht Western und Friedhof mit den neuen Kampfregeln. Je Zeile: Welt; Truppe im Mittelpunkt; Seed; Sieg; Welle; Kipp; Zeit; …
## tools/zug.sh <Runs je Feld> [welten=western,friedhof] [arten=0,1,…] [stil=fokus|blind]

func _init() -> void:
	var o := {"runs": "4", "from": "1", "welten": "western,friedhof", "arten": "0,1,2,3,4,5,6,7,8,9,10,11", "stil": "fokus", "verlauf": "0"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	for w: String in o.welten.split(","):
		for art: String in o.arten.split(","):
			for s in range(int(o.from), int(o.from) + int(o.runs)):
				_lauf(w, int(art), s, o)
	quit()

func _lauf(w: String, art: int, s: int, o: Dictionary) -> void:
	var sim: Dammbruch = Meta.new_sim(s, false, {"versuch": 1, "troops": range(Sim.KINDS), "finds": [], "relics": [], "karten": 0, "welt": w if w == "western" else "suppe"})
	var r := RandomNumberGenerator.new()
	r.seed = s
	var eng := 0.0
	var tief := 1.0
	var kipp := -1.0
	var ms := 0.0
	var folge := []
	while not sim.over and sim.time < 1500.0:
		if sim.paused:
			var id := _wahl(sim, art, o.stil, r)
			folge.append(id)
			sim.take(id)
		var uhr := Time.get_ticks_usec()
		sim.step()
		ms += Time.get_ticks_usec() - uhr
		eng = maxf(eng, sim.enge)
		tief = minf(tief, sim.hp / sim.max_hp)
		if sim.kipp and kipp < 0.0:
			kipp = sim.wave
		if o.verlauf == "1" and sim.tick % 100 == 0:
			print("  %4.0f Welle %d %s Leben %d%% Enge %.2f Gegner %d Besiegte %d Tempo %.2f %s" % [sim.time, sim.wave, ["sammelt", "stürmt", "Luft"][sim.lage], int(100.0 * sim.hp / sim.max_hp), sim.enge, sim.enemies.size(), sim.kills, sim.kp.distance_to(sim.kp_prev) * 10.0, str(sim.wagons.map(func(x) -> int: return int(100.0 * x.hp / x.max_hp))) if sim is Zug else ""])
	print("R;%s;%d;%d;%d;%d;%.0f;%.0f;%.2f;%.2f;%d;%.2f;%s;%s" % [w, art, s, int(sim.won), sim.wave, kipp, sim.time, tief, eng, sim.kills, ms / 1000.0 / maxf(1.0, sim.time * 10.0),
		"wracks=%d fass=%d ab=%d wagen=%d" % [sim.wrecks, sim.booms, sim.abgehaengt, sim.wagons.size()] if sim is Zug else "", " ".join(folge)])

## Ein Spieler, der eine Truppe groß macht. blind: klickt irgendwohin.
func _wahl(sim: Dammbruch, art: int, stil: String, r: RandomNumberGenerator) -> String:
	if stil == "blind":
		return sim.offer[r.randi_range(0, sim.offer.size() - 1)]
	var best := ""
	var bs := -1.0
	for id in sim.offer:
		var i := Sim.num(id)
		var p := Bots._focus(sim, id, art) if id[0] != "w" else (8.5 if sim.seats_taken() >= sim.seats() and art in Zug.OBEN else 2.0)
		p += r.randf() * 0.1
		if p > bs:
			bs = p
			best = id
	return best

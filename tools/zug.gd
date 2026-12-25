extends SceneTree
## Vergleicht Western und Friedhof mit den neuen Kampfregeln. Je Zeile: Welt; Truppe im Mittelpunkt; Seed; Sieg; Welle; Kipp; Zeit; …
## tools/zug.sh <Runs je Feld> [welten=western,friedhof] [arten=0,1,…] [stil=fokus|blind] [verlauf=1 alle zehn Sekunden|2 Leben je Sturm]

func _init() -> void:
	var o := {"runs": "4", "from": "1", "welten": "western,friedhof", "arten": "0,1,2,3,4,5,6,7,8,9,10,11", "stil": "fokus", "verlauf": "0"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	if o.has("licht"): # so oft nimmt der Automat im Krimi "Mehr Licht"
		Finster.bot_licht = int(o.licht)
	if o.has("werte"): # werte=HAERTER:1.6,HALBDUNKEL:0.5 zum Ausprobieren, nur Krimi
		for x: String in o.werte.split(","):
			load("res://scripts/finster.gd").set(x.get_slice(":", 0), float(x.get_slice(":", 1)))
	if o.has("zug"): # zug=REITER_SCHUSS:0.3,BANDE_WEH:0.5 zum Ausprobieren, nur Western
		for x: String in o.zug.split(","):
			load("res://scripts/volldampf.gd").set(x.get_slice(":", 0), float(x.get_slice(":", 1)))
	for w: String in o.welten.split(","):
		for art: String in o.arten.split(","):
			for s in range(int(o.from), int(o.from) + int(o.runs)):
				_lauf(w, int(art), s, o)
	quit()

func _lauf(w: String, k: int, s: int, o: Dictionary) -> void:
	var sim: Dammbruch = Meta.new_sim(s, false, {"versuch": 1, "troops": range(Sim.KINDS), "finds": [], "relics": [], "karten": 0, "welt": w if w != "friedhof" else "suppe"})
	sim.lieb = k
	if not sim.offer.has("t%d" % k): # die erste Karte liegt zum Messen sicher aus
		sim.offer[0] = "t%d" % k
	var r := RandomNumberGenerator.new()
	r.seed = s
	var tief := [1.0, 1.0, 1.0, 1.0]
	var ms := 0.0
	var karten := 0
	var leben := [] # am Anfang jedes Sturms
	while not sim.over and sim.time < 2400.0:
		if sim.paused:
			karten += 1
			if o.stil == "blind" or o.stil == "fast" and r.randf() < 0.25:
				sim.take(sim.offer[r.randi_range(0, sim.offer.size() - 1)])
			elif not sim.nimm():
				sim.keep()
		var uhr := Time.get_ticks_usec()
		sim.step()
		ms += Time.get_ticks_usec() - uhr
		if sim.wave >= leben.size():
			leben.append("%d@%.0f" % [int(100.0 * sim.hp / sim.max_hp), sim.time / 1.76])
		tief[mini(3, sim.wave / 7)] = minf(tief[mini(3, sim.wave / 7)], sim.hp / sim.max_hp)
		if o.verlauf == "1" and sim.tick % 100 == 0:
			print("  %4.0f Sturm %d %s Leben %d%% Enge %.2f Gegner %d Besiegte %d Tempo %.2f %s %s" % [sim.time, sim.wave + 1, ["sammelt", "stürmt", "Luft"][sim.lage], int(100.0 * sim.hp / sim.max_hp), sim.enge, sim.enemies.size(), sim.kills, sim.kp.distance_to(sim.kp_prev) * 10.0, str(sim.wagons.map(func(x) -> int: return int(100.0 * x.hp / x.max_hp))) if sim is Volldampf else "", "Boss %d%%" % int(100.0 * sim.boss.hp / sim.boss.max_hp) if sim.boss != null else ""])
	if o.verlauf == "2":
		print("L;%s;%s;%d;%s;von %s" % [w, Sim.T_NAMES[k], s, " ".join(PackedStringArray(leben)), str(sim.hurt_by.map(func(x: float) -> int: return int(x)))])
	var bosszeit := []
	for i in range(1, sim.boss_times.size(), 2):
		bosszeit.append(int((sim.boss_times[i] - sim.boss_times[i - 1]) / 1.76))
	print("R;%s;%d;%d;%d;%d;%.0f;%.0f;%.2f;%.2f;%d;%.2f;%s;%s;%s" % [w, k, s, int(sim.won), sim.wave, sim.brueche[0][0] if not sim.brueche.is_empty() else 0, sim.time / 1.76, tief[0], tief[1], sim.kills, ms / 1000.0 / maxf(1.0, sim.time * 10.0),
		"wracks=%d fass=%d ab=%d wagen=%d duelle=%s krach=%d" % [sim.wrecks, sim.booms, sim.abgehaengt, sim.wagons.size(), sim.duels, sim.crashes] if sim is Volldampf else "licht=%d dunkel=%.2f wieder=%d lampen=%d haft=%d" % [sim.helle, sim.dunkel_zeit / maxf(1.0, sim.gegner_zeit), sim.wieder, sim.ausgefressen, sim.verhaftet] if sim is Finster else "", str(sim.brueche.map(func(b: Array) -> String: return "%d:%s" % [b[0], Sim.T_NAMES[b[2]]])), bosszeit])

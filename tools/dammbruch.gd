extends SceneTree
## Misst den Versuch: godot --headless --path . -s tools/dammbruch.gd -- runs=8 style=Mops [verlauf=1]

func _init() -> void:
	var o := {"runs": "8", "style": "schritt", "from": "1"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	for s in range(int(o.from), int(o.from) + int(o.runs)):
		var sim: Dammbruch = Meta.new_sim(s, false, {"versuch": 2 if o.has("gemischt") else 1, "troops": [0, 3, 8] if not o.has("gemischt") else [0, 1, 2, 4, 5], "finds": [], "relics": [], "karten": 0})
		var r := RandomNumberGenerator.new()
		r.seed = s
		var tief := 1.0
		var tief_n := 1.0
		var kurve := []
		var eng := 0.0
		var zuletzt := 0
		var best := 0 # meiste Besiegte in 2,2 Spielsekunden, also einer echten bei x1
		var spur := []
		var lang := 0.0
		var summe := 0.0
		while not sim.over and sim.time < 1500.0:
			if sim.paused:
				if o.style == "schritt":
					if not sim.nimm():
						sim.keep()
				elif o.style == "fast": # nimmt jede vierte Karte irgendwas
					sim.take(sim.schritt() if sim.offer.has(sim.schritt()) and r.randf() < 0.75 else sim.offer[r.randi_range(0, sim.offer.size() - 1)])
				elif o.style == "nichts":
					sim.keep()
				else:
					Bots.choose(sim, "nie auslassen", o.style, r)
			var uhr := Time.get_ticks_usec()
			sim.step()
			lang = maxf(lang, (Time.get_ticks_usec() - uhr) / 1000.0)
			summe += (Time.get_ticks_usec() - uhr) / 1000.0
			if sim.kipp:
				tief_n = minf(tief_n, sim.hp / sim.max_hp)
			else:
				tief = minf(tief, sim.hp / sim.max_hp)
				eng = maxf(eng, sim.enge)
			spur.append(sim.kills)
			if spur.size() > 22:
				best = maxi(best, sim.kills - spur[spur.size() - 23])
			if sim.tick % 100 == 0:
				kurve.append("%d%%/%d" % [int(sim.hp / sim.max_hp * 100), sim.enemies.size()])
		print("Seed %d: %s nach %.0f s echt, Kipp bei %.0f, tiefstes Leben vorher %d%% nachher %d%%, Enge %.2f, Besiegte %d, beste Sekunde %d, Kette %d, Kugel %d" % [s, "Sieg" if sim.won else "tot", sim.time / 1.76, (sim.time - sim.kipp_t) / 1.76 if sim.kipp else -1.0, tief * 100, tief_n * 100, eng, sim.kills, best, sim.kette_best, sim.roll_best])
		print("   Kugeln: %s, zurückgeschlagen %d, Welle %d, Schritt im Mittel %.1f ms, längster %.1f" % [str(sim.kugeln.max() if not sim.kugeln.is_empty() else 0), sim.zurueck, sim.wave + 1, summe / sim.time * 0.1, lang])
		if o.has("verlauf"):
			print("  ", " ".join(kurve))
			for z in sim.protokoll:
				print("  ", z)
	quit()

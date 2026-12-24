extends SceneTree
## Misst den neuen Kampf: godot --headless --path . -s tools/dammbruch.gd -- runs=8 [from=1] [art=4] [style=nimm|fast|blind|nichts] [zb=0: ohne Zwischenbosse] [verlauf=1]
## v=1 oder v=2: alle Truppen in dieser Variante, varianten=0,1,2,... je Truppe. relikte=15,16,17,18,19: die Regie
## art: diese Truppe zuerst, art=alle: Seed n nimmt Truppe n

func _init() -> void:
	var o := {"runs": "8", "style": "nimm", "from": "1", "art": "-1"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	Zwischenboss.AN = float(o.get("zb", "1"))
	for s in range(int(o.from), int(o.from) + int(o.runs)):
		var sim: Dammbruch = Meta.new_sim(s, false, {"versuch": 1, "troops": range(12), "finds": [], "relics": Array(o.get("relikte", "").split(",", false)).map(func(x: String) -> int: return int(x)), "karten": 0, "varianten": o.get("varianten", "").split(",") if not o.has("v") else range(12).map(func(_k: int) -> int: return int(o.v))})
		sim.lieb = (s - 1) % 12 if o.art == "alle" else int(o.art)
		if sim.lieb >= 0 and not sim.offer.has("t%d" % sim.lieb): # die erste Karte liegt zum Messen sicher aus
			sim.offer[0] = "t%d" % sim.lieb
		var r := RandomNumberGenerator.new()
		r.seed = s
		var tief := [1.0, 1.0, 1.0, 1.0]
		var best := 0 # meiste Besiegte in 2,2 Spielsekunden, also einer echten bei x1
		var spur := []
		var lang := 0.0
		var summe := 0.0
		var karten := 0
		while not sim.over and sim.time < 2400.0:
			if sim.paused:
				karten += 1
				if o.style == "nichts":
					sim.keep()
				elif o.style == "blind" or o.style == "fast" and r.randf() < 0.25:
					sim.take(sim.offer[r.randi_range(0, sim.offer.size() - 1)])
				elif not sim.nimm():
					sim.keep()
			var uhr := Time.get_ticks_usec()
			sim.step()
			lang = maxf(lang, (Time.get_ticks_usec() - uhr) / 1000.0)
			summe += (Time.get_ticks_usec() - uhr) / 1000.0
			tief[mini(3, sim.wave / 7)] = minf(tief[mini(3, sim.wave / 7)], sim.hp / sim.max_hp)
			spur.append(sim.kills)
			if spur.size() > 22:
				best = maxi(best, sim.kills - spur[spur.size() - 23])
		print("%2d %-13s %s Sturm %2d, %3.0f s, %2d Karten, Leben %s, Bosse %s s, besiegt %4d, Spitze %3d, Funken %3d, Brüche %s, Ausbau %s, Schritt %.1f/%.0f ms" % [s, sim.art_name(sim.lieb) if sim.lieb >= 0 else "-", "SIEG" if sim.won else "tot ", sim.wave + 1, sim.time / 1.76, karten, "/".join(tief.slice(0, 3).map(func(x: float) -> String: return str(int(x * 100)))), sim.protokoll.filter(func(z: Array) -> bool: return z[1] == "Boss weg").map(func(z: Array) -> int: return int(z[2] / 1.76)), sim.kills, best, sim.funken,
			str(sim.brueche.map(func(b: Array) -> String: return "%d:%s" % [b[0], Sim.T_NAMES[b[2]]])), str(sim.ausbau.slice(0, 12).filter(func(x: float) -> bool: return x > 0.0)), summe / sim.time * 0.1, lang])
		if not sim.zwischen_log.is_empty() or not sim.zwischen.is_empty():
			print("     Zwischenbosse: ", ", ".join(sim.zwischen_log.map(func(z: Array) -> String: return "%s %.0f s (%d%%)" % [Zwischenboss.NAMEN[z[0]].get_slice(" ", 1), z[2] / 1.76, z[3] * 100])), "" if sim.zwischen.is_empty() else ", offen: %s mit %d%% nach %.0f s" % [Zwischenboss.NAMEN[sim.zwischen_art], Zwischenboss.rest(sim) * 100, (sim.time - sim.zwischen_seit) / 1.76])
		if not sim.relics.is_empty():
			print("     Regie: %d Dominos, Generalprobe bis Akt %d" % [sim.dominos, sim.probe_ab])
		if o.has("verlauf"):
			for z in sim.protokoll:
				print("  ", z)
	quit()

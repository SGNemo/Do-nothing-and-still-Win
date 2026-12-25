extends SceneTree
## Misst den neuen Kampf: godot --headless --path . -s tools/dammbruch.gd -- runs=8 [from=1] [art=4] [style=nimm|fast|blind|nichts|geschmack|knall|wenige|viele] [zb=0: ohne Zwischenbosse] [verlauf=1]
## v=1 oder v=2: alle Truppen in dieser Variante (nur=1: nur die Truppe aus art), varianten=0,1,2,... je Truppe. relikte=15,16,17,18,19: die Regie
## Mit Ausrüstung: ausr=start|frei|voll [topf=0..3] [stufe=0..5] [skip=4: jedes vierte Mal nichts nehmen] [endlos=1 bis=35: dort aufhören] [welt=western]. Ohne ausr: nur Truppen und Werte. set=Zutaten/NAME:Wert ändert einen Stellwert.
## Die letzten vier Stile bauen je einen Aufbau, den ein Kessel belohnen soll. Vergleichen mit endlos=1: Wer weiter kommt, ist stärker (Zeile WEIT).
## art: diese Truppe zuerst, art=alle: Seed n nimmt Truppe n

func _init() -> void:
	var o := {"runs": "8", "style": "nimm", "from": "1", "art": "-1", "topf": "0", "stufe": "0", "skip": "0"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	if o.has("set"):
		for teil: String in o.set.split(","):
			var wo: String = teil.get_slice("/", 0)
			load({"Zutaten": "res://scripts/zutaten.gd", "Rausch": "res://scripts/rausch.gd", "Karten": "res://scripts/karten.gd"}[wo]).set(teil.get_slice("/", 1).get_slice(":", 0), float(teil.get_slice(":", 1)))
	var siege := 0
	var kipps := []
	var weit := []
	var bonus := 0.0
	var proben := 0
	Zwischenboss.AN = float(o.get("zb", "1"))
	for s in range(int(o.from), int(o.from) + int(o.runs)):
		var ausr := {"versuch": 1, "troops": range(12), "finds": [], "relics": [], "karten": 0} if not o.has("ausr") else {
			"troops": Meta.START_TROOPS if o.ausr == "start" else range(12), "finds": Meta.START_FINDS if o.ausr == "start" else range(Sim.FINDS.size()),
			"relics": range(15) if o.ausr == "voll" else [], "karten": 0 if o.ausr == "start" and o.has("erster") else 3, "pot": int(o.topf), "stufe": int(o.stufe), "welt": o.get("welt", "suppe")}
		ausr.varianten = Array(o.get("varianten", "").split(",")) if not o.has("v") else range(12).map(func(_k: int) -> int: return int(o.v))
		if o.has("nur"): # nur die Truppe, um die es geht, spielt ihre Rolle, sonst misst man alle auf einmal
			for k in 12:
				ausr.varianten[k] = int(o.v) if k == ((s - 1) % 12 if o.art == "alle" else int(o.art)) else 0
		ausr.relics = Array(ausr.relics) + Array(o.get("relikte", "").split(",", false)).map(func(x: String) -> int: return int(x))
		var sim: Dammbruch = Meta.new_sim(s, false, ausr)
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
		var runden := 0
		while not sim.over and sim.time < 2400.0 and sim.wave < int(o.get("bis", "999")):
			runden += 1
			if runden > 60000:
				print("HÄNGT ", sim.offer, " ", sim.paused, " ", sim.decision)
				break
			if sim.decision:
				if sim.bosses < 3 or o.has("endlos"):
					sim.go_on()
				else:
					sim.stop()
					break
			if sim.paused:
				karten += 1
				if int(o.skip) > 0 and karten % int(o.skip) == 0:
					sim.keep()
				elif o.style == "nichts":
					sim.keep()
				elif o.style == "blind" or o.style == "fast" and r.randf() < 0.25:
					sim.take(sim.offer[r.randi_range(0, sim.offer.size() - 1)])
				elif o.style in ["geschmack", "knall", "wenige", "viele"]:
					if not baue(sim, o.style):
						sim.keep()
				elif not sim.nimm():
					sim.keep()
			var uhr := Time.get_ticks_usec()
			sim.step()
			lang = maxf(lang, (Time.get_ticks_usec() - uhr) / 1000.0)
			summe += (Time.get_ticks_usec() - uhr) / 1000.0
			tief[mini(3, sim.wave / 7)] = minf(tief[mini(3, sim.wave / 7)], sim.hp / sim.max_hp)
			spur.append(sim.kills)
			if sim.kipp and sim.wave < sim.sturm_zahl() and runden % 5 == 0: # was der Kessel gerade beiträgt, je ausgerasteter Truppe
				var pot := sim.pot
				for k in Sim.KINDS:
					if sim.count[k] > 0 and sim.raging(k):
						var mit := Zutaten.wucht(sim, k) * sim._haste()
						sim.pot = -1
						bonus += mit / (Zutaten.wucht(sim, k) * sim._haste())
						sim.pot = pot
						proben += 1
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
			print("   Sorten %s, Funde %s, Kisten %d, Duos %s, Mischungen %s, XP %d %%, Auferstandene %d, Gedränge %d, Knall %d" % [sim.count.slice(0, 12), sim.finds, sim.chests, sim.duo_dmg.map(func(x: float) -> int: return int(x / 1000)), sim.mixes, int(sim.xp_bonus * 100), sim.raised_max, sim.crowd_max, sim.blast_best])
		siege += 1 if sim.won or sim.bosses >= 3 else 0
		weit.append(sim.wave + 1)
		kipps.append(sim.brueche[0][0] if not sim.brueche.is_empty() else 99)
	kipps.sort()
	print("SUMME %s: %d von %d gewonnen, erster Kipppunkt im Mittel in Sturm %s" % [OS.get_cmdline_user_args(), siege, int(o.runs), kipps[kipps.size() / 2]])
	print("WEIT %s: %s im Mittel Sturm %.1f" % [OS.get_cmdline_user_args(), weit, weit.reduce(func(a: int, b: int) -> int: return a + b) / float(weit.size())])
	print("KESSEL %s: ausgerastete Truppen sind durch ihn im Mittel x%.2f" % [OS.get_cmdline_user_args(), bonus / maxi(1, proben)])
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

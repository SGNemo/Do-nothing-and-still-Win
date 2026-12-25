extends SceneTree
## godot --headless --path . -s werkzeug/bots.gd -- 200
func _init() -> void:
	var n := int((OS.get_cmdline_user_args() + PackedStringArray(["100"]))[0])
	for stil in [OS.get_cmdline_user_args()[1]]:
		var siege := 0
		var ende := {}
		var arten := {}
		var weit := []
		weit.resize(11)
		for i in 11: weit[i] = []
		for s in n:
			var r := Regeln.new()
			r.neu(s * 7919 + 13)
			var b := RandomNumberGenerator.new()
			b.seed = s
			var saat := s * 1000
			while true:
				saat += 1
				if stil == "zufall":
					r._mische(r.reihe)
				elif stil == "mensch":
					Helfer.ordne(r, b, 12)
				elif stil in ["klug", "gierig"]:
					Helfer.ordne(r, b, 60)
				if stil == "gierig" or stil == "klug":
					r.fern = r.darf_wetten() and Helfer.schaetz(r) > r.ziel_fern() * (1.0 if stil == "gierig" else 1.25)
				var w := r.wurf(saat)
				weit[r.runde].append(w.weit / r.ziel())
				var e := r.werte(w.weit)
				if e.vorbei or e.mond:
					if e.mond:
						siege += 1
						for k in r.reihe: arten[k.art] = arten.get(k.art, 0) + 1
					else:
						var w0: String = "%d %s" % [r.runde, Regeln.STRECKE[r.strecke()].name]
						ende[w0] = ende.get(w0, 0) + 1
					break
				if e.geschafft: r.weiter()
				while r.karten > 0:
					var z := r.ziehe()
					if z.is_empty(): break
					var a: int = z[b.randi_range(0, z.size() - 1)]
					if stil in ["klug", "gierig", "mensch"]:
						var best := -1.0
						for c in z:
							var p := Helfer.probe(r, c, b, 40 if stil != "mensch" else 6)
							if p > best:
								best = p
								a = c
					var neu := r.finde(a) == null
					if neu and r.voll():
						r.bank.pop_at(b.randi_range(0, r.bank.size() - 1))
					r.nimm(a)
		var med := []
		for i in range(1, 11):
			weit[i].sort()
			med.append("-" if weit[i].is_empty() else "%.1f" % weit[i][weit[i].size() / 2])
		var namen := {}
		for a in arten: namen[Regeln.ARTEN[a].name] = arten[a]
		print(stil, " Siege ", siege, "/", n, " Ende ", ende, " weit/ziel ", med, "\n   ", namen)
	quit()


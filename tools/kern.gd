extends SceneTree
## Misst den einfachen Kampf: godot --headless --path . -s tools/kern.gd -- runs=20 [verlauf=1] [ab=1]
func _init() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	for p: String in o.get("setz", "").split(",", false): # Werte ausprobieren: setz=MENGE:0.7,WACHE:1
		(load("res://scripts/topfkrieg.gd") as GDScript).set(p.get_slice(":", 0), float(p.get_slice(":", 1)) if not "/" in p else Array(p.get_slice(":", 1).split("/")).map(func(q: String) -> float: return float(q))) # Listen mit /
	var runs := int(o.get("runs", 20))
	for wie: String in o.get("wie", "blind,neu,satt,topf,klug" if o.has("topfkrieg") else "blind,futter,zweier,klug" if o.has("schmelze") else "blind,raeumer,brecher,klug").split(","):
		var siege := 0
		var ende := {}
		var zeit := 0.0
		var um := 0
		var menge := 0
		var ms := 0.0
		var herz := 0
		var extra: Array[String] = [] # je Run: Etappe, tiefstes Leben, wie oft übergekocht
		var schritte := 0
		for i in runs:
			var s: Kern = (Topfkrieg if o.has("topfkrieg") else Schmelze if o.has("schmelze") else Kern).new(i + int(o.get("ab", 1)), o.has("ev"))
			var z := RandomNumberGenerator.new()
			z.seed = i * 77 + 5
			var t0 := Time.get_ticks_usec()
			while not s.over and s.time < 3000.0:
				if s.paused:
					s.automat(wie, z)
				s.step()
				s.events.clear()
				schritte += 1
			ms += (Time.get_ticks_usec() - t0) / 1000.0
			siege += 1 if s.won else 0
			if not s.won:
				ende[s.wave + 1] = ende.get(s.wave + 1, 0) + 1
			zeit += s.time / 1.75
			um += s.umgehauen
			menge = maxi(menge, s.crowd_max)
			if s is Topfkrieg:
				extra.append("%d:%d%%/%d" % [s.wave + 1, s.knapp * 100.0, s.ueber_n])
				herz += s.ueber_n
			if o.has("verlauf"):
				for v: Array in s.verlauf:
					print("   ", v)
				print("  %s Seed %d Sieg=%s Sturm %d Zeit %.0f s Leben %.0f bester Schlag %d" % [wie, s.seed_value, s.won, s.wave + 1, s.time / 1.75, s.hp, s.bester])
		if o.has("topfkrieg"):
			print("         ", extra)
			wie += " Herzen weg %.1f" % (float(herz) / runs)
		print("%-8s Siege %d/%d  echte Sekunden %.0f  umgehauen %d  zugleich %d  Ende %s  ms je Schritt %.2f" % [wie, siege, runs, zeit / runs, um / runs, menge, ende, ms / schritte])
	quit()

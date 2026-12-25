extends SceneTree
## Misst ganze Runs ohne Fenster: godot --headless --path . -s werkzeug/bots.gd -- art=klug runs=6 saat=1
func _init() -> void:
	var o := {art = "klug", runs = "4", saat = "1", bis = "480"}
	for a in OS.get_cmdline_user_args():
		var t := a.split("="); o[t[0]] = t[1]
	var siege := 0
	for r in int(o.runs):
		var s := Sim.new(int(o.saat) + r); s.laut = false
		var t0 := Time.get_ticks_usec(); var spur := ""; var schlimm := 0
		while s.ende == 0 and s.weg < float(o.bis):
			var q := Time.get_ticks_usec()
			s.tick()
			schlimm = maxi(schlimm, Time.get_ticks_usec() - q)
			if not s.angebot.is_empty(): s.nimm(waehle(s, o.art))
			if s.schritt % 1800 == 0: spur += " | %d' L%d n%d %d/s K%d" % [s.zeit / 60, s.licht, s.n, s.totrate, s.kaffee]
		siege += 1 if s.ende == 1 else 0
		var k := ""
		for c in s.genommen: k += {neu = "+", mehr = "x2", pfeil = ""}[c.art] + "ZRBMS"[c.a] + (">" + "ZRBMS"[c.b] if c.has("b") else "") + " "
		print("%s %d ende=%d t=%d tote=%d kaffee=%d ms/schritt=%.2f max=%.1f  %s%s" % [o.art, int(o.saat) + r, s.ende, s.zeit, s.tote, s.kaffee, (Time.get_ticks_usec() - t0) / 1000.0 / s.schritt, schlimm / 1000.0, k, spur])
	print("SIEGE %s %d von %s" % [o.art, siege, o.runs])
	quit()

static func waehle(s: Sim, art: String) -> int:
	if art == "nichts": return -1
	if art == "blind": return s.rng.randi() % s.angebot.size()
	var b := 0; var bw := -1.0
	for j in s.angebot.size():
		var c: Dictionary = s.angebot[j]; var w := s.rng.randf() * 0.5
		var kreis := {}
		for k in s.pfeile: if s.im_kreis(k / 5, k % 5): kreis[k / 5] = true; kreis[k % 5] = true
		if c.art == "pfeil":
			if s.pfeile.has(c.a * 5 + c.b): w += 4.0 if s.im_kreis(c.a, c.b) else 1.0
			elif s.kreis_mit(c.a, c.b): w += 10.0 if kreis.is_empty() else (3.0 if kreis.has(c.a) and kreis.has(c.b) else 2.5)
			else: w += 2.0 if kreis.is_empty() else 0.5
		elif c.art == "mehr": w += 5.0 if kreis.has(c.a) else 1.0
		if w > bw: bw = w; b = j
	return b

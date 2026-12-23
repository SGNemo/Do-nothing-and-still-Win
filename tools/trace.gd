extends SceneTree
## Ein ganzer Run als Protokoll, Zeiten in Minuten bei Tempo x1: -- <Seed> <Auslassen> <Karten>
func _initialize() -> void:
	var o := OS.get_cmdline_user_args()
	var m := Sim.new(int(o[0]), true)
	var r := RandomNumberGenerator.new()
	r.seed = int(o[0]) * 7919 + 13
	var w := {"low": 1.0, "most": 0, "kills": 0}
	var clock := func() -> String: return "%2d:%02d" % [int(m.time / 132.0), int(m.time / 2.2) % 60]
	var status := func() -> String: return "Kessel %3d %% (tiefster Stand %3d %%), Level %d, besiegt %d, höchstens %d Gegner" % [m.hp / 10, w.low * 100, m.player_level, m.kills - w.kills, w.most]
	print("%s  %s" % [clock.call(), Sim.W_NAMES[0]])
	while not m.over and m.time < 6000.0:
		if m.paused:
			Bots.choose(m, o[1], o[2], r)
		m.events.clear()
		m.step()
		w.low = minf(w.low, m.hp / Sim.K_HP)
		w.most = maxi(w.most, m.enemies.size())
		for e: Dictionary in m.events:
			match e.e:
				"wave":
					print("       ", status.call())
					print("%s  %s" % [clock.call(), Sim.W_NAMES[m.wave_kinds[m.wave]]])
					w.merge({"low": 1.0, "most": 0, "kills": m.kills}, true)
				"place":
					if e.kind != Sim.ORT_BOSS:
						print("       %s %s" % [clock.call(), Sim.O_NAMES[e.kind]])
				"chest":
					print("       %s Kiste: %s" % [clock.call(), e.text.replace("\n", ", ")])
				"fuse", "lid", "burp", "patched":
					print("       %s %s" % [clock.call(), e.e])
	print("       ", status.call())
	print("%s  Ende, gewonnen=%s, Bosse %d, Anzahl %s, Stufe %s, Werte %s" % [clock.call(), m.won, m.bosses, m.count, m.level, m.stat])
	quit()

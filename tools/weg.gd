extends SceneTree
## Weg des Kessels und Bewegung der Horde: Laufen die Diener nur hinterher?
func _initialize() -> void:
	for s in [3, 5, 8]:
		var sim := Sim.new(s)
		var r := RandomNumberGenerator.new()
		r.seed = s
		var turned := 0.0
		var stand := 0
		var front := 0
		var side := 0
		var back := 0
		var kinds := {}
		var last := sim.heading
		var line := ""
		var from := [0, 0, 0, 0]
		var most := 0
		while not sim.over and sim.time < 1320.0:
			if sim.paused:
				Bots.choose(sim, "mind. brodelt", "gleichmäßig", r)
			sim.step()
			turned += absf(angle_difference(last, sim.heading))
			last = sim.heading
			stand += 1 if sim.pace_now < 0.05 else 0
			most = maxi(most, sim.enemies.size() + sim.minions.size() + sim.troops.size())
			if sim.tick % 10 == 0 and sim.pace_now >= 0.05:
				for u in sim.minions:
					var a := absf(angle_difference(sim.heading, (u.pos - sim.kp).angle()))
					if a < 1.05: front += 1
					elif a < 2.09: side += 1
					else: back += 1
			if sim.tick % 10 == 0:
				for e in sim.enemies:
					if e.pos.distance_to(sim.kp) < 12.0:
						from[int(posmod((e.pos - sim.kp).angle() - sim.heading + PI / 4, TAU) / (PI / 2)) % 4] += 1
			if sim.tick % 600 == 0:
				line += "(%d,%d) " % [sim.kp.x, sim.kp.y]
		var n := maxf(1.0, front + side + back)
		var m := maxf(1.0, from[0] + from[1] + from[2] + from[3])
		print("Seed %d: %.0f Grad gedreht, steht %.0f %% der Zeit, Diener vorn %.0f %% seitlich %.0f %% hinten %.0f %%, Gegner vorn/rechts/hinten/links %.0f/%.0f/%.0f/%.0f %%, höchstens %d Figuren" % [s, rad_to_deg(turned), 100.0 * stand / sim.tick, 100 * front / n, 100 * side / n, 100 * back / n, 100 * from[0] / m, 100 * from[1] / m, 100 * from[2] / m, 100 * from[3] / m, most])
		print("  ", line)
	quit()

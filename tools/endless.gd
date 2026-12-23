extends SceneTree
## Spielt über den dritten Boss hinaus: wie lange hält man endlos durch? Aufruf: … -- <Seed>
func _initialize() -> void:
	var sd := int(OS.get_cmdline_user_args()[0])
	var sim := Sim.new(sd)
	var r := RandomNumberGenerator.new()
	r.seed = sd * 7919 + 13
	while not sim.over and sim.time < 3000.0:
		if sim.decision:
			sim.go_on()
		elif sim.paused:
			Bots.choose(sim, "mind. kocht", "Krähen", r)
		sim.step()
	print("Seed %d: zu Ende=%s, Welle %d, Bosse %d, Zeit %.0f, Ruhm %d, gewonnen=%s" % [sd, sim.over, sim.wave, sim.bosses, sim.time, sim.glory(), sim.won])
	quit()

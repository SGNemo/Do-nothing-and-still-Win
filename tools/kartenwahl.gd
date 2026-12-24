extends SceneTree
## Bilder vom Level-up, ohne zu spielen. Aufbau und Karten kommen aus den Startoptionen von main.gd:
## tools/kartenwahl.sh <Bild.png> truppen=0:2,3 hat=g2 karten=t0,l3,s1,t8 [wave=8 lang=en maus=300,300 warte=1.5 klein=1 welt=western topf=1]
func _initialize() -> void:
	var opt := {}
	for a in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var m: Node = load("res://main.tscn").instantiate()
	root.add_child(m)
	await create_timer(1.6).timeout
	if opt.has("stat"): # Werte setzen, etwa stat=2,1,0,1
		for k in 4:
			m.sim.stat[k] = int(opt.stat.get_slice(",", k))
		m.sim._refresh_hp()
	if opt.has("level"):
		m.sim.player_level = int(opt.level)
	if opt.has("klein"):
		m.hud.klein.state = ""
	m.hud.open_shop()
	await create_timer(1.2).timeout
	if opt.has("maus"): # erst daneben, dann drauf, sonst merkt der Knopf nichts
		for p in 2:
			var e := InputEventMouseMotion.new()
			e.position = Vector2(float(opt.maus.get_slice(",", 0)) + p, float(opt.maus.get_slice(",", 1)))
			e.global_position = e.position
			Input.parse_input_event(e)
			await create_timer(0.1).timeout
		await create_timer(float(opt.get("warte", "1.2"))).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(opt.bild)
	quit()

extends SceneTree
## Bilder von der Pause und von „Mein Run“, Aufruf über tools/meinrun.sh
func _initialize() -> void:
	var m: Node = load("res://main.tscn").instantiate()
	root.add_child(m)
	await create_timer(3.0).timeout
	var o: Dictionary = m.opt
	if o.has("stat"):
		for k in 4: m.sim.stat[k] = int(o.stat.get_slice(",", k))
	if o.has("finds"): m.sim.finds.assign(range(int(o.finds)))
	for i in m.sim.dealt.size(): m.sim.dealt[i] = 40.0 * ((i * 7) % 5) # irgendein Schaden, damit die Balken etwas zeigen
	m.pause_an()
	for i in int(o.get("folge", "0")): # die Pause geht auf, ein Bild je Zwölftelsekunde
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s-f%02d.png" % [o.bild, i])
		await create_timer(0.03).timeout
	await create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(o.bild + "-pause.png")
	m.pause._zeig("run")
	for id: String in o.get("stueck", "t0").split(","):
		m.pause.tafel.zeig(id)
		await create_timer(0.8).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s-%s.png" % [o.bild, id])
	for seite: String in o.get("seiten", "").split(",", false): # etwa seiten=einstellungen,frage
		m.pause._zeig(seite)
		await create_timer(0.9).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s-%s.png" % [o.bild, seite])
	print("Tafel ", m.pause.tafel.size)
	quit()

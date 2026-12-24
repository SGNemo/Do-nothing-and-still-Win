extends SceneTree
## Zeigt die Truppenvarianten nach dem Ausrasten: tools/variantenbilder.sh <Ordner> [was=0:1,3:2,…] [wave=8] [ab=9] [bilder=3] [alle=8]
## was: Truppe:Fassung, leer heißt alle 24. ab: so viele Spielsekunden werden vorgespult. alle: Bilder Abstand. lang=en: englisch.

var main: Node
var opt := {}

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_los()

func _los() -> void:
	await process_frame
	var was: Array = Array(opt.get("was", "").split(",", false))
	if was.is_empty():
		for k in 12:
			was.append_array(["%d:1" % k, "%d:2" % k])
	for w: String in was:
		var k := int(w.get_slice(":", 0))
		var v := int(w.get_slice(":", 1))
		var wahl := range(12).map(func(i: int) -> String: return str(v if i == k else 0))
		main.opt.varianten = ",".join(wahl)
		main.opt.rausch = str(k)
		main.opt.wave = opt.get("wave", "8")
		Texte.use(opt.get("lang", "de"))
		main.new_run(3)
		main.world.bring_colour(true)
		var s: Dammbruch = main.sim
		var ab := float(opt.get("ab", "9"))
		while s.time < ab and not s.over:
			if s.paused:
				if not s.nimm():
					s.keep()
			s.step()
			s.events.clear()
		var n := int(opt.get("bilder", "3"))
		var i := 0
		main.hud.shop.hide()
		for f in 12 + n * int(opt.get("alle", "8")):
			if s.paused:
				if not s.nimm():
					s.keep()
				main.hud.shop.hide()
			s.hp = s.max_hp
			await process_frame
			if f >= 12 and (f - 12) % int(opt.get("alle", "8")) == 0:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/%02d-%d-%03d.jpg" % [opt.ordner, k, v, i], 0.92)
				i += 1
		print("Bild ", Variante.titel(k, v))
	quit()

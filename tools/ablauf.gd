extends SceneTree
## Prüft das Einlaufen der Schlusstafel: Ein Klick oder eine Taste macht alles auf einmal fertig, Knöpfe gehen sofort, beim zweiten Öffnen läuft nichts mehr.
## xvfb-run godot --path . --audio-driver Dummy --script tools/ablauf.gd

var fehler := 0

func ist(ok: bool, was: String) -> void:
	print("%s %s" % ["ok    " if ok else "FEHLER", was])
	fehler += 0 if ok else 1

func _initialize() -> void:
	_run()

func klick(wo: Vector2) -> void:
	for runter: bool in [true, false]:
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT
		m.pressed = runter
		m.position = wo
		m.global_position = wo
		root.push_input(m, true)
		for i in 8: # gehalten wie von einer echten Hand
			await process_frame

func verborgen(n: Node) -> int:
	var x := 0
	if n is Control and n.is_visible_in_tree() and (n.modulate.a < 1.0 or n.offset_transform_scale.x < 0.9 and not n is BaseButton):
		x = 1
	for c in n.get_children():
		x += verborgen(c)
	return x

func neu(news: Dictionary) -> Ergebnis:
	var sim := Meta.new_sim(3, false, {"troops": [3, 4, 7, 9], "finds": range(8), "relics": []})
	sim.wave = 13
	sim.bosses = 1
	sim.hp = 0.0
	sim.over = true
	sim.dealt[4] = 60.0
	sim.dealt[5] = 40.0
	var r := Ergebnis.new()
	root.add_child(r)
	r.open(sim, news)
	return r

func _run() -> void:
	Texte.setup()
	await process_frame
	var news := {"ruhm": 214, "parts": [120, 60, 34, 0, 0], "tasks": ["masse"], "book": [[0, 4]], "beste": 9, "relikt": [3, 46]}
	var r := neu(news)
	await create_timer(0.3).timeout
	ist(r.ab.laeuft and r.total.text == "+0" and verborgen(r) > 3, "läuft nacheinander ein")
	await klick(Vector2(640, 300))
	ist(not r.ab.laeuft and r.total.text == "+214" and verborgen(r) == 0, "ein Klick, und alles steht da")
	r.free()
	r = neu(news)
	ist(not r.ab.laeuft and r.total.text == "+214" and verborgen(r) == 0, "dieselbe Auswertung läuft nicht zweimal")
	r.free()
	r = neu(news.duplicate())
	await create_timer(0.2).timeout
	var k := InputEventKey.new()
	k.keycode = KEY_DOWN
	k.pressed = true
	root.push_input(k, true)
	ist(not r.ab.laeuft, "eine Taste geht auch")
	r.free()
	r = neu(news.duplicate())
	var da := [false]
	r.kino_pressed.connect(func() -> void: da[0] = true)
	await create_timer(0.3).timeout
	var kino: Button = r.body.get_child(-1).get_child(-1)
	await klick(kino.get_global_rect().get_center())
	ist(da[0], "Knopf geht mitten im Einlaufen, mit dem ersten Klick")
	r.free()
	r = neu(news.duplicate())
	var t := Time.get_ticks_msec()
	while r.ab.laeuft and Time.get_ticks_msec() - t < 20000:
		await process_frame
	ist(not r.ab.laeuft and verborgen(r) == 0 and r.ab.t < 4.0, "läuft von selbst zu Ende, nach %.1f s (ab dem dritten Mal schneller)" % (r.ab.t / r.ab.tempo))
	print("Fehler: %d" % fehler)
	quit(fehler)

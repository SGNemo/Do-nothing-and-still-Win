extends SceneTree
## Prüft den Zoom, ohne Grafik, in unter einer Minute: godot --headless --path . --script tools/zoom.gd -- save=user://zoomtest lang=de
## Gegner erscheinen in allen Welten außerhalb des weitesten Bildes, Rad und Tasten wirken nur im Kampf, die Stufe bleibt gespeichert.

const ORT := "user://zoomtest/"
var m: Node
var fehler := 0

func _initialize() -> void:
	_run()

func ist(gut: bool, was: String) -> void:
	print("ok      " if gut else "FEHLER  ", was)
	fehler += 0 if gut else 1

func warte() -> void:
	for i in 3:
		await process_frame

func rad(wohin: MouseButton, mal := 1) -> void:
	for i in mal:
		for unten: bool in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = wohin
			e.pressed = unten
			e.factor = 1.0
			e.position = Vector2(640, 360)
			root.push_input(e, true) # ohne Grafik ist das Fenster winzig, deshalb gleich in Bildpunkten des Spiels
			await warte()

func taste(k: Key) -> void:
	for unten: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.pressed = unten
		Input.parse_input_event(e)
		await warte()

## Ist der Ort bei größtem Abstand im Bild? Fragt die echte Kamera.
func im_bild(w: World, p: Vector2) -> bool:
	return Rect2(Vector2.ZERO, w.get_viewport().get_visible_rect().size).has_point(w.cam.unproject_position(World.v3(p)))

func welt(name: String) -> void:
	seed(4)
	m.opt.welt = name
	m.new_run(4)
	var w: World = m.world
	var s: Sim = m.sim
	w.near(false, World.ZOOM_WEIT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var da := {}
	var kamen := 0
	var drin := 0
	while not s.over and s.time < 420.0:
		if s.paused:
			if s.decision:
				s.go_on()
			else:
				Bots.choose(s, "jedes 4.", "Vielfalt", rng)
			continue
		s.step()
		s.events.clear()
		w.rig.position = w.v3(s.kp) + w._ahead()
		w._zoomen(0.0)
		for e in s.enemies:
			if not da.has(e.id):
				da[e.id] = true
				if e.anlauf > 0.0:
					kamen += 1
					drin += int(im_bild(w, e.pos))
	ist(kamen > 50 and drin == 0, "%s: %d Gegner liefen herein, davon %d schon im Bild" % [name, kamen, drin])

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ORT))
	for f in DirAccess.get_files_at(ORT):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ORT + f))
	change_scene_to_file("res://main.tscn")
	while current_scene == null:
		await process_frame
	m = current_scene
	await warte()
	m.new_run(3)
	while m.blende.laeuft or m.hud.titel.haelt:
		await process_frame
	await rad(MOUSE_BUTTON_WHEEL_DOWN)
	ist(m.world.zoom_ziel == 1.0, "bei der ersten Karte tut sich nichts")
	m.decide(m.sim.offer[0]) # jeder Run beginnt mit einer Karte
	await warte()
	ist(m._im_kampf(), "der Kampf läuft")
	await rad(MOUSE_BUTTON_WHEEL_DOWN, 2)
	ist(is_equal_approx(m.world.zoom_ziel, 1.2), "Rad nach unten geht weiter weg (%.1f)" % m.world.zoom_ziel)
	await rad(MOUSE_BUTTON_WHEEL_DOWN, 6)
	ist(is_equal_approx(m.world.zoom_ziel, World.ZOOM_WEIT), "und hört an der Grenze auf (%.1f)" % m.world.zoom_ziel)
	await taste(KEY_0)
	ist(m.world.zoom_ziel == 1.0, "0 stellt auf normal")
	await taste(KEY_PLUS)
	await rad(MOUSE_BUTTON_WHEEL_UP)
	ist(is_equal_approx(m.world.zoom_ziel, 0.8), "Plus und Rad nach oben gehen näher (%.1f)" % m.world.zoom_ziel)
	m.sim.earned += 100000.0
	while not m.sim.paused:
		await process_frame
	await warte()
	await rad(MOUSE_BUTTON_WHEEL_DOWN)
	await taste(KEY_MINUS)
	ist(is_equal_approx(m.world.zoom_ziel, 0.8), "bei der Kartenwahl tut sich nichts")
	m.sim.over = true
	m._sichern()
	ist(is_equal_approx(Save.new(ORT).data.zoom, 0.8), "die Stufe ist gespeichert")
	m.process_mode = Node.PROCESS_MODE_DISABLED
	for n: String in ["suppe", "western", "krimi"]:
		welt(n)
	print("Zoom: ", "in Ordnung" if fehler == 0 else "%d Fehler" % fehler)
	quit(1 if fehler else 0)

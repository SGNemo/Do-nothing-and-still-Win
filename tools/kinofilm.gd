extends SceneTree
## Kurze Führung durchs Kino als Film, braucht einen Spielstand von tools/kinobilder.sh:
## xvfb-run -a godot --path . --audio-driver Dummy --resolution 1280x720 --fixed-fps 30 --write-movie /tmp/kino.avi --script tools/kinofilm.gd -- save=user://kinobilder lang=de

func _initialize() -> void:
	var m: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await _warte(2.0)
	for was: String in ["aufgaben", "buch", "relikte", "filme"]:
		m.kino.show_panel(was)
		await _warte(1.7)
		if was == "relikte":
			m.save.toggle_relic(7)
			m.kino.bought = 7
			m.kino.refresh()
			m.kino.bought = -1
			await _warte(1.2)
		m.kino.close()
		await _warte(0.7)
	m.kino.start_pressed.emit()
	await _warte(4.0)
	m._szene(m.to_kino)
	await _warte(2.0)
	quit()

func _warte(s: float) -> void:
	for i in int(s * 30.0):
		await process_frame

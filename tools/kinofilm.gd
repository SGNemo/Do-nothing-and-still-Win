extends SceneTree
## Kurze Führung durchs Kino als Film, braucht einen Spielstand von tools/kinobilder.sh (mit neu=1 ist auch etwas auszupacken):
## xvfb-run -a godot --path . --audio-driver Dummy --resolution 1280x720 --fixed-fps 30 --write-movie /tmp/kino.avi --script tools/kinofilm.gd -- save=user://kinobilder lang=de

func _initialize() -> void:
	var m: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await _warte(2.0)
	for was: String in ["relikte", "buch", "kessel"]:
		m.kino.show_panel(was)
		await _warte(1.2 if was == "relikte" else 2.4)
		if was == "relikte":
			for i in [7, 11, 11]: # kaufen, kaufen, zurückgeben
				m.kino.relikt(i)
				m.kino._explain(i)
				await _warte(1.3)
		elif was == "kessel":
			m.kino._waehlen(func() -> void: m.save.set_pot(1))
			await _warte(1.0)
		m.kino.close()
		await _warte(1.2)
	m.kino.start_pressed.emit()
	await _warte(4.0)
	m._szene(m.to_kino)
	await _warte(2.0)
	quit()

func _warte(s: float) -> void:
	for i in int(s * 30.0):
		await process_frame

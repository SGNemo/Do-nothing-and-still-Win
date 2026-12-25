extends SceneTree
## Bedienprobe für "Klappe!" mit echten Mausereignissen: Karte nehmen, setzen, warten, umstellen.
## godot --path . --fixed-fps 30 -s tools/klappe_klick.gd -- seed=3 tempo=3
var n := 0
var s: Node
var bilder := ""

func _initialize() -> void:
	s = load("res://klappe.tscn").instantiate()
	root.add_child(s)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ziel="):
			bilder = a.substr(5)

func _maus(p: Vector2, klick: bool) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	root.push_input(m)
	if klick:
		for an in [true, false]:
			var b := InputEventMouseButton.new()
			b.button_index = MOUSE_BUTTON_LEFT
			b.pressed = an
			b.position = p
			b.global_position = p
			root.push_input(b)

func _foto(name_: String) -> void:
	if bilder != "":
		root.get_texture().get_image().save_png(bilder + "/" + name_ + ".png")

func _process(_d: float) -> bool:
	n += 1
	if n == 10:
		_foto("1-wahl")
		_maus(Vector2(320, 620), true)
		print("Karte in der Hand: ", s.gewaehlt)
	if n == 14:
		_maus(Vector2(132 + 127, 400), false)
	if n == 18:
		_foto("2-setzen")
		_maus(Vector2(132 + 127, 400), true)
		print("Bühne: ", s.spiel.buehne, " Phase ", s.phase)
	if n > 30 and s.phase == 0 and s.spiel.klappe_nr == 1 and s.gegriffen < 0:
		_maus(Vector2(132 + 127, 400), true)
		print("gegriffen: ", s.gegriffen)
		_maus(Vector2(132 + 127 * 4, 400), false)
		_foto("3-greifen")
		_maus(Vector2(132 + 127 * 4, 400), true)
		print("umgestellt: ", s.spiel.buehne)
	if s.phase == 0 and s.spiel.klappe_nr == 2:
		s.rest = 0.0
		s._ende(true)
	if s.phase == 5:
		if s.t > 0.5:
			_foto("4-plakat")
			_maus(Vector2(640, 595), true)
			print("Neuer Film: Phase ", s.phase, " Szene ", s.spiel.szene)
			return true
	return n > 3000

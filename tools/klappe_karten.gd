extends SceneTree
## Zeigt alle Karten, ein Beispiel mit Kombi-Vorschau und das Drehbuch: godot --path . --fixed-fps 30 -s tools/klappe_karten.gd -- ziel=<Ordner>
var n := 0
var s: Node
var ordner := ""
var alle: Array = Klappe.GAGS.keys() + Klappe.REGIE.keys()

func _initialize() -> void:
	s = load("res://klappe.tscn").instantiate()
	root.add_child(s)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ziel="):
			ordner = a.substr(5)

func _process(_d: float) -> bool:
	n += 1
	var i := n / 6
	if i < alle.size() / 3 + 1:
		if n % 6 == 0:
			var drei: Array[String] = []
			for j in 3:
				if i * 3 + j < alle.size():
					drei.append(alle[i * 3 + j])
			if not drei.is_empty():
				s._karten_zeigen(drei, Klappe.REGIE.has(drei[0]))
		if n % 6 == 5:
			root.get_texture().get_image().get_region(Rect2i(150, 535, 990, 170)).save_png(ordner + "/karten-%02d.png" % i)
		return false
	if n % 6 == 0 and s.weg.size() < 4:
		s.kennt = ["torte>huhn", "golem>wippe"]
		s.spiel.setzen("golem", 1)
		s.spiel.setzen("wippe", 4)
		s.spiel.setzen("torte", 8)
		s._buehne_bauen()
		s._weg_neu()
		return false
	if n % 6 == 4 and s.buch == null:
		root.get_texture().get_image().save_png(ordner + "/x-kombi.png")
		s._buch_zeigen()
		return false
	if n % 6 == 3 and s.buch != null:
		root.get_texture().get_image().save_png(ordner + "/y-buch.png")
		return true
	return false

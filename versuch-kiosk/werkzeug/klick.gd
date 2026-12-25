extends SceneTree
## Spielt mit echten Klicks: erste Karte nehmen, Pause auf, Weiter, dann bis zum Schluss vorspulen und "Noch mal" drücken.
var n := 0; var h: Node; var ok := []
func _initialize() -> void:
	h = load("res://haupt.tscn").instantiate(); root.add_child(h)
func _klick(p: Vector2) -> void:
	for g in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = g; e.position = p; e.global_position = p; root.push_input(e, true)
func _taste(k: Key) -> void:
	var e := InputEventKey.new(); e.keycode = k; e.pressed = true; root.push_input(e, true)
func _process(_d: float) -> bool:
	n += 1
	if n == 310: ok.append(["Wahl liegt aus", h.s.angebot.size() == 3]); _klick(h.h.karten[1].get_center())
	if n == 335: ok.append(["Klick nimmt Karte", h.s.gewaehlt == 1]); _taste(KEY_ESCAPE)
	if n == 345: ok.append(["Pause", h.h.pause]); _klick(h.h.knoepfe["weiter"].get_center())
	if n == 355: ok.append(["Weiter", not h.h.pause]); h.s.kaffee = 0.01; h.s.kaffee = -1.0
	if n == 480: ok.append(["Schluss", h.s.ende == -1 and h.h.knoepfe.has("neu")]); _klick(h.h.knoepfe["neu"].get_center())
	if n == 495: ok.append(["Neuer Run", h.s.ende == 0 and h.s.weg < 2.0])
	if n == 800: _taste(KEY_2)
	if n == 825:
		ok.append(["Taste 2", h.s.gewaehlt == 1])
		for o in ok: print("OK  " if o[1] else "FEHLT  ", o[0])
		quit()
	return false

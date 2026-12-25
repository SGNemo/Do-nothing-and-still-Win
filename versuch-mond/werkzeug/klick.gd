extends SceneTree
## Prüft Ziehen, Tauschen, Bank, Wette und "Wer geht?" mit echten Mausereignissen. Aufruf: godot --headless --path . -s werkzeug/klick.gd
var h
func maus(p: Vector2, unten) -> void:
	if unten == null:
		var m := InputEventMouseMotion.new()
		m.position = p
		h._input(m)
	else:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = p
		e.pressed = unten
		h._input(e)
func zieh(a: Vector2, b: Vector2) -> void:
	maus(a, true); maus(b, null); maus(b, false)
func arten(a: Array) -> Array: return a.map(func(k): return k.art)
func soll(was: String, ist, erwartet) -> void:
	print("ok   " if ist == erwartet else "FEHLER ", was, " ", ist)
func _init() -> void: _los.call_deferred()
func _los() -> void:
	h = load("res://haupt.tscn").instantiate()
	root.add_child(h)
	await process_frame
	h._aufstellung()
	var r: Regeln = h.regeln
	var hoch := Vector2(0, -30)
	zieh(h.platz(0) + hoch, h.platz(1) + hoch); soll("umstellen", arten(r.reihe), [1, 0])
	zieh(h.platz(1) + hoch, h.bankplatz(0)); soll("auf die Bank", [arten(r.reihe), arten(r.bank)], [[1], [0]])
	zieh(h.platz(0) + hoch, h.bankplatz(2)); soll("der Letzte bleibt", arten(r.reihe), [1])
	zieh(h.bankplatz(0) + Vector2(0, -20), h.platz(0) + hoch); soll("zurück nach vorn", arten(r.reihe), [0, 1])
	r.reihe.append(Regeln.Kerl.new(9)); r.bank = [Regeln.Kerl.new(5), Regeln.Kerl.new(6), Regeln.Kerl.new(7)] as Array[Regeln.Kerl]
	h._aufstellung()
	zieh(h.bankplatz(1) + Vector2(0, -20), h.platz(2) + hoch); soll("tauschen bei voller Reihe", [arten(r.reihe), arten(r.bank)], [[0, 1, 6], [5, 9, 7]])
	h.stand = h.KARTEN; r.karten = 1; h.ergebnis = {"geschafft": true, "wette": false, "beule": false}
	h._nimm(4); soll("Wer geht?", h.stand, h.GEHEN)
	maus(Vector2(130, 400), true); soll("ersetzt", [arten(r.reihe), r.runde, h.stand], [[4, 1, 6], 2, h.AUFSTELLUNG])
	maus(h.platz(1) + hoch, null); soll("Zettel", h.zettel != null, true)
	quit()

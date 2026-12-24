class_name Rauschschild
extends Control
## Der große Moment einer Truppe: Sie rastet aus oder dreht noch einmal auf. Knallt im Atemholen vor dem Dammbruch auf
## und fliegt danach in die Truppenleiste, wo der Balken mit ihrer Wucht steht.

const DAUER := 1.9

class Knall extends Control:
	var farbe := Color("ffb52e")
	func _init(g: float) -> void:
		custom_minimum_size = Vector2(g, g)
		mouse_filter = MOUSE_FILTER_IGNORE
		add_to_group(Requisite.LEBT)
	func _draw() -> void:
		var m := size * 0.5
		var r := size.y * 0.72
		var dreh := Requisite.bild * 0.12
		for z: Array in [[r, Requisite.INK], [r - 7.0, Requisite.RED], [r * 0.82, farbe], [r * 0.6, Color("ffe27a")]]:
			var p := PackedVector2Array()
			for i in 24:
				p.append(m + Vector2.from_angle(TAU * i / 24.0 + dreh) * z[0] * (1.0 if i % 2 == 0 else 0.74))
			Requisite.flaeche(p, z[1])
		Requisite.raus(self)

static func zeig(hud: Hud, kind: int, rang: int, tempo := 1.0) -> void:
	for c in hud.get_children():
		if c is Rauschschild or c is Zwischenschild: # das hier geht vor
			c.queue_free()
	var r := Rauschschild.new()
	r.theme = hud.titel.theme if hud.titel.theme != null else Ui.theme()
	hud.add_child(r)
	Zwischenschild.da = r
	if hud.banner_tween != null: # auch die Banderole räumt das Feld
		hud.banner_tween.kill()
	hud.banner.modulate.a = 0.0
	r._auf(hud, kind, rang, tempo)

func _auf(hud: Hud, kind: int, rang: int, tempo: float) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var s := hud.sim as Dammbruch
	var k := minf(size.x / 1280.0, size.y / 720.0) * (1.6 if hud.klein.visible else 1.0)
	var brett := Control.new()
	brett.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(brett)
	var t := Requisite.Tafel.new(Vector4(134, 10, 34, 14))
	t.farbe = Color("a3271a")
	t.zier = Color("ffd866")
	t.hohl = true
	t.rad = 13.0
	t.mouse_filter = MOUSE_FILTER_IGNORE
	brett.add_child(t)
	var v := Ui.rows(t, 2)
	Ui.shadow(Ui.title(v, tr(["%s: ausgerastet!", "%s: jetzt erst recht!", "%s: nicht mehr zu bremsen!"][rang]) % tr(s.art_name(kind)), 40, Color("fff3d6")), 8)
	var h := Ui.line(v, 12)
	var neu := s.wucht(kind)
	Ui.label(h, "Wucht", 21, Color("ffe08a")).size_flags_vertical = SIZE_SHRINK_CENTER
	if rang > 0: # so viel war es eben noch
		Ui.title(h, str(Kraftprobe.zahl(neu * (1.0 + Dammbruch.RANG_WUCHT * (rang - 1)) / (1.0 + Dammbruch.RANG_WUCHT * rang))), 28, Color("ffc9a8"))
		h.add_child(Kartenblatt.Pfeil.new(22.0))
	h.add_child(Kraftprobe.Messer.new(s, kind, 132.0))
	t.reset_size()
	var knall := Knall.new(116.0)
	brett.add_child(knall)
	knall.size = Vector2(116, 116)
	knall.position = Vector2(-8.0, t.size.y * 0.5 - 58.0)
	var bild := Icon.make("t%d" % kind, 112)
	brett.add_child(bild)
	bild.size = Vector2(112, 112)
	bild.position = Vector2(-6.0, t.size.y * 0.5 - 58.0)
	bild.pivot_offset = Vector2(56, 90)
	brett.size = t.size
	brett.pivot_offset = t.size * 0.5
	var mitte := Vector2(size.x * 0.5, size.y * 0.775 - t.size.y * 0.5 * k - 10.0)
	brett.position = mitte - brett.size * 0.5
	brett.scale = Vector2.ONE * k * 2.2
	brett.modulate.a = 0.0
	brett.rotation = -0.12
	var tw := create_tween().set_speed_scale(tempo)
	tw.tween_property(brett, "modulate:a", 1.0, 0.06)
	tw.parallel().tween_property(brett, "scale", Vector2.ONE * k, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(brett, "rotation", -0.02, 0.28)
	tw.tween_callback(Regung.hopp.bind(bild, 1.6))
	tw.tween_interval(DAUER)
	tw.tween_property(brett, "scale", Vector2.ONE * k * 0.15, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(brett, "position:y", size.y * 0.86 - brett.size.y * 0.5, 0.25).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)

class_name Kulisse
extends RefCounted
## Gezeichnete Bühnenteile für das Kino: Plakate, Tafeln am Seil, Lichtkegel, Knalleffekt.

const ART_FARBE: Array[Color] = [Color("3f8f86"), Color("d9822f"), Color("a8497a"), Color("b5622f")]

## Strahlenkranz, sauber auf ein Rechteck beschnitten
static func strahlen(auf: CanvasItem, r: Rect2, c: Color, n := 10, dreh := 0.0) -> void:
	auf.draw_rect(r, c)
	var ecken := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var m := r.get_center() + Vector2(0, r.size.y * 0.12)
	var l := r.size.length()
	for i in n:
		var a := dreh + TAU * i / n
		var keil := PackedVector2Array([m, m + Vector2.from_angle(a) * l, m + Vector2.from_angle(a + PI / n) * l])
		for teil in Geometry2D.intersect_polygons(keil, ecken):
			auf.draw_colored_polygon(teil, c.lightened(0.18))

## Knopf, der wie ein Filmplakat an der Wand hängt: Strahlen hinter dem Bild, Nagel oben, pendelt bei Berührung.
class Plakat extends Button:
	var farbe := Color("3f8f86")
	var bild := Rect2(8, 8, 116, 98)
	var nagel := true
	func _draw() -> void:
		if bild.size.x > 0.0:
			Kulisse.strahlen(self, bild, farbe)
			var r := bild
			Tusche.pinsel(get_canvas_item(), PackedVector2Array([r.position, r.position + Vector2(r.size.x * 0.5, 0.8), Vector2(r.end.x, r.position.y)]), 2.4, Ui.INK)
			Tusche.pinsel(get_canvas_item(), PackedVector2Array([Vector2(r.position.x, r.end.y), r.end - Vector2(r.size.x * 0.5, 0.8), r.end]), 2.8, Ui.INK)
		if nagel:
			Kulisse.nagel(self, Vector2(size.x * 0.5, 4))

## Zwei Seile, an denen eine Tafel hängt
static func seile(c: Control) -> void:
	for x: float in [150.0, c.size.x - 150.0]:
		c.draw_line(Vector2(x, -900), Vector2(x, 6), Ui.INK, 9.0, true)
		c.draw_line(Vector2(x, -900), Vector2(x, 4), Color("cda565"), 5.0, true)
		for i in 45:
			c.draw_line(Vector2(x - 2.4, -4 - i * 20), Vector2(x + 2.4, -10 - i * 20), Color("8a6634"), 1.6, true)
		c.draw_circle(Vector2(x, 8), 8.0, Ui.INK, true, -1.0, true)
		c.draw_circle(Vector2(x, 8), 5.0, Ui.GOLD, true, -1.0, true)

## Samt in Falten
static func samt(c: Control, r: Rect2, hell: Color, dunkel: Color) -> void:
	c.draw_rect(r, hell)
	for i in 15:
		var x := r.position.x + (i + 0.5) * r.size.x / 15.0
		var p := PackedVector2Array()
		for k in 9:
			p.append(Vector2(x + sin(k * 0.8 + i) * 5.0, r.position.y + 4 + (r.size.y - 8) * k / 8.0))
		Tusche.pinsel(c.get_canvas_item(), p, 9.0, dunkel)
	c.draw_polyline(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]), Color(Ui.INK, 0.85), 2.2, true)

## Fällt aus dem Schnürboden, schlägt kurz durch und pendelt aus
const SCHLEIER := 0.16 # so lange blendet alles, was nur kommt oder geht: Schleier, Titelkarten, Kopfzeilen

static func fallen(pc: Control) -> void:
	if Film.ruhig: # "Weniger Bewegung": nur einblenden
		sanft(pc, true)
		return
	pc.offset_transform_enabled = true
	pc.offset_transform_pivot_ratio = Vector2(0.5, 0.0)
	pc.offset_transform_position.y = -780.0
	var tw := pc.create_tween()
	tw.tween_property(pc, "offset_transform_position:y", 16.0, 0.24).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(pc, "offset_transform_position:y", -11.0, 0.1).set_ease(Tween.EASE_OUT)
	tw.tween_property(pc, "offset_transform_position:y", 0.0, 0.1).set_ease(Tween.EASE_IN)
	var sw := pc.create_tween()
	sw.tween_interval(0.22)
	for k: float in [0.012, -0.007, 0.003, 0.0]:
		sw.tween_property(pc, "offset_transform_rotation", k, 0.13).set_trans(Tween.TRANS_SINE)

## Der Rückweg: Die Tafel holt kurz Schwung und fährt nach oben aus dem Bild. Klicks gehen ab sofort durch sie hindurch.
static func hoch(pc: Control, danach := Callable()) -> Tween:
	tot(pc)
	if Film.ruhig:
		return sanft(pc, false, danach)
	pc.offset_transform_enabled = true
	var tw := pc.create_tween()
	tw.tween_property(pc, "offset_transform_position:y", 20.0, 0.06).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(pc, "offset_transform_position:y", -820.0, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	if danach.is_valid():
		tw.tween_callback(danach)
	return tw

## Weich ein- oder ausblenden, nie hart an und aus
static func sanft(c: CanvasItem, da: bool, danach := Callable()) -> Tween:
	if da:
		c.modulate.a = 0.0
	var tw := c.create_tween()
	tw.tween_property(c, "modulate:a", 1.0 if da else 0.0, SCHLEIER)
	if danach.is_valid():
		tw.tween_callback(danach)
	return tw

## Dasselbe für Teile, die jedes Bild neu gefragt werden, ob sie da sein sollen
static func blendet(c: CanvasItem, da: bool, delta: float) -> void:
	c.modulate.a = move_toward(c.modulate.a if c.visible else 0.0, 1.0 if da else 0.0, delta / SCHLEIER)
	c.visible = c.modulate.a > 0.0

## Nur noch Bild: nimmt samt Inhalt weder Maus noch Tastatur an
static func tot(c: Control, ja := true) -> void:
	c.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED if ja else Control.MOUSE_BEHAVIOR_INHERITED
	c.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if ja else Control.FOCUS_BEHAVIOR_INHERITED

static func nagel(c: Control, p: Vector2) -> void:
	c.draw_circle(p + Vector2(1.5, 2), 5.5, Color(Ui.INK, 0.4), true, -1.0, true)
	c.draw_circle(p, 5.5, Ui.INK, true, -1.0, true)
	c.draw_circle(p, 3.6, Color("cfd6e6"), true, -1.0, true)
	c.draw_circle(p + Vector2(-1, -1), 1.3, Color.WHITE, true, -1.0, true)

## Bild vor einem Strahlenkranz, wie auf den Plakaten im Kino
class Strahlenbild extends Control:
	var farbe := Color("3f8f86")
	var bretter := 0.0 # so hoch ist unten der Bühnenboden
	static func neu(bild: String, breit: float, hoch: float, gross: float, c: Color) -> Strahlenbild:
		var s := Strahlenbild.new()
		s.farbe = c
		s.custom_minimum_size = Vector2(breit, hoch)
		s.size_flags_vertical = SIZE_SHRINK_CENTER
		s.mouse_filter = MOUSE_FILTER_IGNORE
		if bild != "":
			var ic := Icon.make(bild, gross)
			ic.size = Vector2(gross, gross)
			ic.position = (s.custom_minimum_size - ic.size) * 0.5
			s.add_child(ic)
		return s
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		Kulisse.strahlen(self, r, farbe, 12, 0.1)
		if bretter > 0.0:
			var y := size.y - bretter
			draw_rect(Rect2(0, y, size.x, bretter), Color("b57a48"))
			for i in range(1, 6):
				draw_line(Vector2(size.x * i / 6.0, y), Vector2(size.x * (i + (i - 3) * 0.12) / 6.0, size.y), Color("8a5630"), 2.0, true)
			draw_line(Vector2(0, y), Vector2(size.x, y), Ui.INK, 3.0)
		draw_rect(r, Ui.INK, false, 3.0)

## Tafel, die an zwei Seilen aus dem Schnürboden fällt. Der Hintergrund richtet sich nach dem Inhalt.
class Tafel extends PanelContainer:
	var sorte := ""
	const GRUND := {"aufgaben": Color("8a5a3a"), "buch": Color("a33a3c"), "relikte": Color("2a2026"), "kessel": Color("946042"), "stufe": Color("8c2f38"), "filme": Color("8c2f38"), "zettel": Color("3a2c3c"), "run": Color("33293f"), "pause": Color("33293f"), "einstellungen": Color("6b4a34")}
	func _ready() -> void:
		var s := Ui.box(GRUND[sorte], Ui.INK, 14, 22)
		s.dick = 5.0
		s.tiefe = 7.0
		s.wurf = Vector2(7, 9)
		add_theme_stylebox_override("panel", s)
	func _draw() -> void:
		var it := get_canvas_item()
		Kulisse.seile(self)
		var r := Rect2(Vector2(13, 13), size - Vector2(26, 26))
		var zufall := RandomNumberGenerator.new()
		zufall.seed = 5
		match sorte:
			"aufgaben": # Kork
				_flaeche(r, Color("c99b66"))
				for i in 260:
					var p := r.position + Vector2(zufall.randf(), zufall.randf()) * (r.size - Vector2(14, 14)) + Vector2(7, 7)
					draw_circle(p, zufall.randf_range(1.2, 3.4), [Color("b08050"), Color("dcb381"), Color("9c6c40")][i % 3])
			"buch": # aufgeschlagene Seiten mit Falz und Lesezeichen
				var m := size.x * 0.5
				for i in 3:
					_flaeche(Rect2(r.position.x + i * 3.0, r.position.y + 4 - i * 2.0, r.size.x - i * 6.0, r.size.y - 4), Color("d9c9a2").lightened(i * 0.2))
				_flaeche(Rect2(r.position + Vector2(8, 0), r.size - Vector2(16, 6)), Ui.PAPER)
				for i in 10:
					draw_line(Vector2(m - 20 + i * 4.4, r.position.y + 2), Vector2(m - 20 + i * 4.4, r.end.y - 8), Color(0.45, 0.3, 0.2, 0.035 * (5.0 - absf(i - 4.5))), 4.6)
				Tusche.pinsel(it, PackedVector2Array([Vector2(m, r.position.y), Vector2(m + 1, r.get_center().y), Vector2(m, r.end.y - 6)]), 3.0, Color(Ui.INK, 0.7))
			"relikte": # Leinwand als Filmstreifen
				_flaeche(Rect2(r.position + Vector2(24, 0), r.size - Vector2(48, 0)), Color("efe4c8"))
				for i in 17:
					for x: float in [16.0, size.x - 32.0]:
						draw_rect(Rect2(x, 20 + i * (size.y - 48) / 16.4, 15, 20), Color("efe4c8"))
			"kessel": # Bretter
				for i in 5:
					var y := r.position.y + r.size.y * i / 5.0
					_flaeche(Rect2(r.position.x, y, r.size.x, r.size.y / 5.0 - 3.0), Color("b57a48") if i % 2 == 0 else Color("ab7040"))
					for k in 3:
						var a := Vector2(r.position.x + zufall.randf_range(20, r.size.x * 0.6), y + 24 + k * 32)
						Tusche.pinsel(it, PackedVector2Array([a, a + Vector2(90, 5), a + Vector2(190, -3), a + Vector2(300, 2)]), 2.4, Color("8a5630"))
			"einstellungen": # Schalttafel im Vorführraum: Papier, an den Ecken verschraubt
				_flaeche(r, Ui.PAPER)
				for e: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
					var m := r.position + Vector2(13, 13) + e * (r.size - Vector2(26, 26))
					draw_circle(m, 6.5, Ui.INK, true, -1.0, true)
					draw_circle(m, 4.5, Color("c9bfae"), true, -1.0, true)
					draw_line(m - Vector2(3, 2), m + Vector2(3, 2), Ui.INK, 1.8, true)
			"filme", "stufe":
				Kulisse.samt(self, r, Color("a83a42"), Color("862630"))
			"run", "pause": # vor dem roten Vorhang dunkler Samt
				Kulisse.samt(self, r, Color("51415f"), Color("45364f"))
	func _flaeche(r: Rect2, c: Color) -> void:
		draw_rect(r, c)
		var p := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position])
		draw_polyline(p, Color(Ui.INK, 0.85), 2.2, true)

## Lichtkegel des Projektors mit tanzendem Staub
class Licht extends Control:
	const VON := Vector2(640, 780)
	var staub: Array[Vector3] = [] # Weg im Kegel, Seite, Größe
	var bild := -1
	var hell := 1.0
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
		for i in 22:
			staub.append(Vector3(randf(), randf_range(-1, 1), randf_range(1.0, 2.6)))
	func lauf(t: float) -> void:
		if int(t * 24.0) == bild:
			return
		bild = int(t * 24.0)
		if bild % 2 == 0:
			hell = randf_range(0.8, 1.0)
		queue_redraw()
	func _draw() -> void:
		var c := Color(1.0, 0.93, 0.72)
		draw_polygon(PackedVector2Array([VON - Vector2(26, 0), VON + Vector2(26, 0), Vector2(884, 130), Vector2(396, 130)]),
			PackedColorArray([Color(c, 0.2 * hell), Color(c, 0.2 * hell), Color(c, 0.05 * hell), Color(c, 0.05 * hell)]))
		for i in staub.size():
			var s := staub[i]
			var h := fposmod(s.x + bild * 0.0012 * (1.0 + s.z * 0.3), 1.0)
			var seite := clampf(s.y + sin(bild * 0.03 + i) * 0.2, -0.95, 0.95)
			var p := VON.lerp(Vector2(640, 130), h) + Vector2(seite * lerpf(26.0, 244.0, h), 0)
			draw_circle(p, s.z, Color(c, 0.4 * sin(h * PI)), true, -1.0, true)

## Kurzer gezeichneter Knall: Stern, Striche, weg. Räumt sich selbst auf.
class Knall extends Control:
	var t := 0.0
	var gross := 60.0
	var farbe := Color("ffc93a")
	static func bei(p: Node, wo: Vector2, r := 60.0, c := Color("ffc93a")) -> void:
		var k := Knall.new()
		k.position = wo
		k.gross = r
		k.farbe = c
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		k.z_index = 5
		p.add_child(k)
	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
		if t > 0.42:
			queue_free()
	func _draw() -> void:
		var x := floorf(t * 24.0) / 10.0 # auf 24 Bilder je Sekunde gezeichnet
		var it := get_canvas_item()
		if x < 0.4:
			for durch in 2:
				var p := PackedVector2Array()
				for i in 20:
					p.append(Vector2.from_angle(TAU * i / 20.0 + x) * gross * (0.75 + x) * (1.0 if i % 2 == 0 else 0.6) * (1.0 if durch == 0 else 0.86))
				draw_colored_polygon(p, Ui.INK if durch == 0 else farbe.lightened(0.5 - x))
		for i in 9:
			var r := Vector2.from_angle(TAU * i / 9.0 + 0.3)
			var a := gross * lerpf(0.8, 1.9, sqrt(minf(x, 1.0)))
			var b := a + gross * 0.5 * (1.0 - minf(x, 1.0))
			if b - a > 1.0:
				Tusche.pinsel(it, PackedVector2Array([r * a, r * (a + b) * 0.5, r * b]), 7.0 * (1.0 - x * 0.6), Ui.INK)
				Tusche.pinsel(it, PackedVector2Array([r * (a + 2), r * (a + b) * 0.5, r * (b - 2)]), 3.0 * (1.0 - x * 0.6), farbe)

## Sterne fliegen im Bogen von einem Teil zum anderen, einer nach dem anderen. Hält nichts auf, räumt sich selbst auf.
class Flug extends Control:
	const STERN := preload("res://stil/kino/z-ruhm.png")
	var von: Control
	var nach: Control
	var zahl := 6
	var dauer := 0.34
	var t := 0.0
	static func los(p: Node, a: Control, b: Control, n: int, sek: float) -> void:
		var f := Flug.new()
		f.von = a
		f.nach = b
		f.zahl = n
		f.dauer = sek
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(f)
	func _process(delta: float) -> void:
		t += minf(delta, 0.033)
		queue_redraw()
		if t > dauer * 1.5 or not is_instance_valid(von) or not is_instance_valid(nach):
			queue_free()
	func _draw() -> void:
		if not is_instance_valid(von) or not is_instance_valid(nach):
			return
		var um := get_global_transform().affine_inverse()
		var a: Vector2 = um * von.get_global_rect().get_center()
		var b: Vector2 = um * nach.get_global_rect().get_center()
		var quer := (b - a).orthogonal().normalized() * minf(110.0, a.distance_to(b) * 0.3)
		for i in zahl:
			var x := floorf((t - dauer * 0.5 * i / zahl) * 24.0) / 24.0 / dauer
			if x < 0.0 or x > 1.0:
				continue
			var weg := x * x * (3.0 - 2.0 * x)
			var m := (a + b) * 0.5 + quer * (1.0 if i % 2 == 0 else -0.5)
			var r := 34.0 * (1.0 - 0.35 * absf(x - 0.5) * 2.0)
			draw_set_transform(a.lerp(m, weg).lerp(m.lerp(b, weg), weg), x * 5.0 + i)
			draw_texture_rect(STERN, Rect2(-r * 0.5, -r * 0.5, r, r), false)

## Packpapier mit Fragezeichen über etwas Neuem. Wackelt kurz und reißt in der Mitte auf.
class Huelle extends Control:
	const PAPIER := Color("c9975a")
	var warte := 0.5
	var offen: Callable
	var t := 0.0
	var auf := false
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
	func _process(delta: float) -> void:
		var alt := t
		t += minf(delta, 0.033)
		if not auf and t >= warte + 0.3:
			auf = true
			Knall.bei(get_parent(), position + size * 0.5, clampf(minf(size.x, size.y) * 0.42, 34.0, 110.0))
			offen.call()
		if t > warte and int(t * 24.0) != int(alt * 24.0):
			queue_redraw()
		if t > warte + 0.62:
			queue_free()
	func _draw() -> void:
		var x := clampf((floorf(t * 24.0) / 24.0 - warte - 0.3) / 0.3, 0.0, 1.0)
		var riss := PackedVector2Array() # von oben nach unten
		for i in 9:
			riss.append(Vector2(size.x * 0.5 + (13.0 if i % 2 == 0 else -13.0), size.y * i / 8.0))
		var wackel := sin(t * 60.0) * 0.022 * minf(1.0, 160.0 / size.x) if t > warte and not auf else 0.0
		for seite: float in [-1.0, 1.0]:
			var p := riss.duplicate()
			p.append(Vector2(size.x if seite > 0.0 else 0.0, size.y))
			p.append(Vector2(size.x if seite > 0.0 else 0.0, 0.0))
			draw_set_transform_matrix(Transform2D(0.0, size * 0.5 + Vector2(seite * x * size.x * 0.4, x * x * 60.0)) * Transform2D(wackel + seite * x * 0.35, Vector2.ZERO) * Transform2D(0.0, -size * 0.5))
			draw_colored_polygon(p, Color(PAPIER if seite < 0.0 else PAPIER.lightened(0.07), 1.0 - x * x))
			for i in 4: # Knitter
				var y := size.y * (0.14 + i * 0.22)
				var a := size.x * (0.06 if seite < 0.0 else 0.62)
				draw_line(Vector2(a, y), Vector2(a + size.x * 0.3, y + 9.0 * (1.0 if i % 2 == 0 else -1.0)), Color(PAPIER.darkened(0.18), 1.0 - x), 2.0, true)
			if auf:
				p.append(p[0])
				draw_polyline(p, Color(Ui.INK, 1.0 - x * x), 3.0, true)
		if not auf:
			draw_rect(Rect2(Vector2.ZERO, size), Ui.INK, false, 3.0)
			var g := int(clampf(minf(size.x, size.y) * 0.62, 30.0, 170.0))
			var w := Ui.LOBSTER.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, g).x
			var wo := Vector2(size.x * 0.5 - w * 0.5, size.y * 0.5 + g * 0.34)
			draw_string_outline(Ui.LOBSTER, wo, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, g, 12, Ui.INK)
			draw_string(Ui.LOBSTER, wo, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, g, Color("fff3d6"))

## Lässt ein Bedienelement aufspringen, nach einer kurzen Wartezeit
static func plopp(k: Control, warte := 0.0, von := 0.3) -> void:
	k.offset_transform_enabled = true
	k.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	k.offset_transform_scale = Vector2.ONE * von
	k.modulate.a = 0.0
	var tw := k.create_tween()
	if warte > 0.0:
		tw.tween_interval(warte)
	tw.tween_property(k, "modulate:a", 1.0, 0.04)
	tw.parallel().tween_property(k, "offset_transform_scale", Vector2(0.92, 1.12), 0.1).set_ease(Tween.EASE_OUT)
	tw.tween_property(k, "offset_transform_scale", Vector2(1.05, 0.95), 0.07)
	tw.tween_property(k, "offset_transform_scale", Vector2.ONE, 0.08)

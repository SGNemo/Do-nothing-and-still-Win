class_name Requisite
extends RefCounted
## Gezeichnete Requisiten für die Anzeigen: Kinokarte, Banderole, Röhre, Kessel im Anschnitt, Filmstreifen, Glühbirnen, runde Knöpfe.
## Alles wird aus Punkten gezeichnet, bleibt also auf jedem Monitor scharf. Rechteckige Kästen kommen weiter aus Ui.box.
## Was sich wie von Hand gezeichnet bewegen soll, steht in der Gruppe LEBT und wird achtmal je Sekunde neu gezeichnet (siehe Hud.draw).

const INK := Color("1a1218")
const PAPER := Color("f6ebd2")
const SHADE := Color("dcc9a2")
const GOLD := Color("ffc93a")
const RED := Color("e8402c")
const LOBSTER: FontFile = preload("res://stil/lobster.ttf")
const LEBT := "requisite_lebt"

static var bild := 0 # die wievielte Zeichnung, zählt achtmal je Sekunde

# ---------------------------------------------------------------- Zeichenwerkzeug

## Immer dieselbe Unruhe für dieselbe Stelle und Zeichnung, von -1 bis 1
static func unruhe(i: int, s: int) -> float:
	return fposmod(sin(i * 12.9898 + s * 78.233) * 43758.5453, 1.0) * 2.0 - 1.0

static func bogen(p: PackedVector2Array, m: Vector2, r: float, von: float, bis: float) -> void:
	var n := maxi(3, int(r * absf(bis - von) / 5.0))
	for i in n + 1:
		p.append(m + Vector2.from_angle(lerpf(von, bis, float(i) / n)) * r)

## Rechteck im Uhrzeigersinn. hohl: Ecken nach innen wie bei alten Eintrittskarten. kerbe: so weit von oben sitzen links und rechts die Abrisskerben.
static func eckig(r: Rect2, rad: float, hohl := false, kerbe := -1.0, tief := 8.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	var a := r.position
	var b := r.end
	var i := 0.0 if hohl else rad
	var w := -PI * 0.5 if hohl else PI * 0.5
	var los := PI * 0.5 if hohl else PI
	bogen(p, a + Vector2(i, i), rad, los, los + w)
	los = PI if hohl else -PI * 0.5
	bogen(p, Vector2(b.x - i, a.y + i), rad, los, los + w)
	if kerbe >= 0.0:
		bogen(p, Vector2(b.x, a.y + kerbe), tief, -PI * 0.5, -PI * 1.5)
	los = -PI * 0.5 if hohl else 0.0
	bogen(p, b - Vector2(i, i), rad, los, los + w)
	los = 0.0 if hohl else PI * 0.5
	bogen(p, Vector2(a.x + i, b.y - i), rad, los, los + w)
	if kerbe >= 0.0:
		bogen(p, Vector2(a.x, a.y + kerbe), tief, PI * 0.5, -PI * 0.5)
	return p

static func oval(m: Vector2, r: Vector2, n := 28) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		p.append(m + Vector2.from_angle(TAU * i / n) * r)
	return p

static func stern(m: Vector2, aussen: float, innen: float, n: int, dreh := -PI * 0.5) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n * 2:
		p.append(m + Vector2.from_angle(dreh + PI * i / n) * (aussen if i % 2 == 0 else innen))
	return p

## Weiche geschlossene Linie durch wenige Punkte
static func weich(a: Array, gross: Vector2, n := 6) -> PackedVector2Array:
	var p := PackedVector2Array()
	var m := a.size() / 2
	for i in m:
		var q: Array[Vector2] = []
		for k: int in [-1, 0, 1, 2]:
			var j := posmod(i + k, m) * 2
			q.append(Vector2(a[j], a[j + 1]) * gross)
		for k in n:
			p.append(q[1].cubic_interpolate(q[2], q[0], q[3], float(k) / n))
	return p

## Lange Kanten unterteilen, damit sie zittern können
static func fein(p: PackedVector2Array, schritt := 26.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		var n := maxi(1, int(a.distance_to(b) / schritt))
		for k in n:
			out.append(a.lerp(b, float(k) / n))
	return out

## Umriss nach außen (oder mit negativem Wert nach innen) versetzt, von Hand etwas ungleichmäßig
static func versetzt(p: PackedVector2Array, weit: float, wackel: float, s: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in n:
		var d := p[(i + 1) % n] - p[(i - 1 + n) % n]
		if d.length_squared() < 0.0001:
			out.append(p[i])
			continue
		d = d.normalized()
		out.append(p[i] + Vector2(d.y, -d.x) * (weit + wackel * unruhe(i, s)))
	return out

## Fläche ohne Fehlermeldung, falls sich der Umriss einmal selbst schneidet
static func flaeche(c: CanvasItem, p: PackedVector2Array, f: Color) -> void:
	var tri := Geometry2D.triangulate_polygon(p) if p.size() > 2 else PackedInt32Array()
	if tri.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), tri, p, PackedColorArray([f]))

static func strich(c: CanvasItem, p: PackedVector2Array, f: Color, w: float, zu := true) -> void:
	if zu:
		p = p.duplicate()
		p.append(p[0])
	c.draw_polyline(p, f, w, true)

## Fläche mit Tuschelinie, die dicker und dünner wird, und einem Schatten unten rechts (stil.md)
static func form(c: CanvasItem, p: PackedVector2Array, f: Color, w := 3.0, s := 0, dunkel := 0.12, wurf := 0.0) -> void:
	p = fein(p)
	var aussen := versetzt(p, w * 0.75, w * 0.22, s)
	var innen := versetzt(p, -w * 0.25, w * 0.14, s + 7)
	if wurf > 0.0: # harter Schlagschatten
		var q := aussen.duplicate()
		for i in q.size():
			q[i] += Vector2(0.75, 1.0) * wurf
		flaeche(c, q, Color(INK, 0.45))
	flaeche(c, aussen, INK)
	strich(c, aussen, INK, 1.2)
	if dunkel > 0.0:
		flaeche(c, innen, f.darkened(dunkel))
		var hell := innen.duplicate()
		for i in hell.size():
			hell[i] -= Vector2(3.0, 4.0)
		for teil in Geometry2D.intersect_polygons(innen, hell):
			flaeche(c, teil, f)
	else:
		flaeche(c, innen, f)
	strich(c, innen, INK, 1.4)

## Ein Teil einer Fläche, zum Beispiel die Suppe im Topf
static func schnitt(c: CanvasItem, a: PackedVector2Array, b: PackedVector2Array, f: Color) -> void:
	for teil in Geometry2D.intersect_polygons(a, b):
		if not Geometry2D.is_polygon_clockwise(teil):
			flaeche(c, teil, f)

static func strahlen(c: CanvasItem, feld: PackedVector2Array, m: Vector2, f: Color, n := 10, dreh := 0.0) -> void:
	for i in n:
		var a := dreh + TAU * i / n
		schnitt(c, feld, PackedVector2Array([m, m + Vector2.from_angle(a) * 900.0, m + Vector2.from_angle(a + PI / n) * 900.0]), f)

static func schrift(c: CanvasItem, m: Vector2, text: String, gross: int, f: Color, kontur := 0) -> void:
	var w := LOBSTER.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, gross).x
	var p := Vector2(m.x - w * 0.5, m.y + (LOBSTER.get_ascent(gross) - LOBSTER.get_descent(gross)) * 0.5)
	if kontur > 0:
		c.draw_string_outline(LOBSTER, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, gross, kontur, INK)
	c.draw_string(LOBSTER, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, gross, f)

static func punkt(c: CanvasItem, m: Vector2, r: float, f: Color) -> void:
	c.draw_circle(m, r, f, true, -1.0, true)

## Schwungvoll aufgehen, wie alles in diesem Film
static func plopp(c: Control, von := Vector2(0.6, 1.3), dauer := 0.5) -> void:
	c.pivot_offset = c.size * 0.5
	c.scale = von
	c.create_tween().tween_property(c, "scale", Vector2.ONE, dauer).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)

# ---------------------------------------------------------------- Tafeln und Karten

## Papptafel, die sich nach ihrem Inhalt richtet
class Tafel extends PanelContainer:
	var farbe := PAPER:
		set(v):
			farbe = v
			queue_redraw()
	var hohl := false
	var rad := 12.0
	var zier := Color.TRANSPARENT # innere Zierlinie wie auf Stummfilmtafeln
	var schnur := 0.0 # so lang hängt sie an zwei Schnüren
	var wurf := 4.0
	var kranz := Color.TRANSPARENT # Strahlen dahinter, drehen sich ruckweise
	var hand := false # ein weißer Handschuh hält sie von rechts ins Bild
	func _init(innen: Vector4 = Vector4(12, 8, 12, 8)) -> void: # links, oben, rechts, unten
		mouse_filter = MOUSE_FILTER_IGNORE
		var s := StyleBoxEmpty.new()
		s.content_margin_left = innen.x
		s.content_margin_top = innen.y
		s.content_margin_right = innen.z
		s.content_margin_bottom = innen.w
		add_theme_stylebox_override("panel", s)
		resized.connect(queue_redraw)
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var nagel := get_theme_stylebox("panel").content_margin_left * 0.6
		if kranz.a > 0.0:
			var p := PackedVector2Array()
			for i in 32:
				p.append(size * 0.5 + Vector2.from_angle(TAU * i / 32 + Requisite.bild * 0.05) * (size * 0.5 + Vector2.ONE * (36.0 if i % 2 == 0 else 8.0)))
			Requisite.form(self, p, kranz, 3.0, Requisite.bild % 3, 0.0)
		if hand:
			draw_polyline(PackedVector2Array([Vector2(size.x + 6, size.y * 0.5 + 8), Vector2(size.x + 34, size.y * 0.5 + 18), Vector2(size.x + 70, size.y * 0.5 + 12), Vector2(size.x + 140, size.y * 0.5 + 22)]), INK, 13.0, true)
		if schnur > 0.0:
			for x: float in [nagel, size.x - nagel]:
				draw_line(Vector2(x, 7), Vector2(x + (4.0 if x < size.x * 0.5 else -4.0), -schnur), INK, 3.5, true)
		Requisite.form(self, Requisite.eckig(r, rad, hohl), farbe, 3.0, int(size.x), 0.12, wurf)
		if schnur > 0.0:
			for x: float in [nagel, size.x - nagel]:
				Requisite.punkt(self, Vector2(x, 7), minf(3.5, nagel * 0.3), INK)
		if zier.a > 0.0:
			for k in 2:
				Requisite.strich(self, Requisite.versetzt(Requisite.fein(Requisite.eckig(r.grow(-9.0 - k * 5.0), rad, true)), 0.0, 0.5, k), zier, 2.5 if k == 0 else 1.2)
		if hand:
			draw_set_transform(Vector2(size.x, size.y * 0.5))
			var weiss := Color("fffdf6")
			Requisite.form(self, Requisite.eckig(Rect2(12, -5, 14, 32), 5.0), weiss, 3.0, 1, 0.1)
			Requisite.form(self, Requisite.oval(Vector2(3, 11), Vector2(15, 18), 20), weiss, 3.0, 2, 0.1)
			for i in 3:
				Requisite.form(self, Requisite.oval(Vector2(-9, 0 + i * 11), Vector2(10, 5.5), 16), weiss, 2.6, 3 + i, 0.08)
			draw_set_transform(Vector2.ZERO)

## Eintrittskarte zum Anklicken. Inhalt liegt als Kind darauf.
class Karte extends Button:
	var farbe := PAPER
	var bildfarbe := Color.TRANSPARENT # Strahlen hinter dem Bild
	var bildhoch := 112.0
	var abriss := 0.0 # Höhe des Abschnitts unten, 0: keiner
	var kerben := false # Kerben in der Mitte, für liegende Karten
	var rad := 13.0
	var stolz := 1.06 # so viel größer unter der Maus
	var neigung := 0.02
	var wurf := 4.0
	var drauf := false
	var weg := false # genommen und unterwegs in den Kessel
	var bewegt: Tween
	func _init() -> void:
		for st: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		resized.connect(func() -> void:
			pivot_offset = size * 0.5
			queue_redraw())
		mouse_entered.connect(_maus.bind(true))
		mouse_exited.connect(_maus.bind(false))
		button_down.connect(func() -> void: _zu(Vector2(1.05, 0.9), 0.0, 0.08, Tween.TRANS_QUAD))
		button_up.connect(func() -> void: _maus(drauf))
	func _zu(gross: Vector2, dreh: float, dauer: float, art: Tween.TransitionType) -> void:
		if weg:
			return
		if bewegt != null:
			bewegt.kill()
		bewegt = create_tween().set_parallel()
		bewegt.tween_property(self, "scale", gross, dauer).set_ease(Tween.EASE_OUT).set_trans(art)
		bewegt.tween_property(self, "rotation", dreh, dauer).set_ease(Tween.EASE_OUT).set_trans(art)
	func _maus(an: bool) -> void:
		drauf = an and not disabled
		z_index = 1 if drauf else 0
		_zu(Vector2.ONE * (stolz if drauf else 1.0), (neigung if get_index() % 2 == 0 else -neigung) if drauf else 0.0, 0.4, Tween.TRANS_ELASTIC)
		if drauf: # unter der Maus fängt die Zeichnung an zu leben
			add_to_group(LEBT)
		elif is_in_group(LEBT):
			remove_from_group(LEBT)
		queue_redraw()
	## Fliegt in den Kessel und ist dann weg
	func hinein(ziel: Vector2) -> void:
		weg = true
		mouse_filter = MOUSE_FILTER_IGNORE
		z_index = 2
		if bewegt != null:
			bewegt.kill()
		bewegt = create_tween()
		bewegt.tween_property(self, "scale", Vector2(1.12, 0.94), 0.1)
		bewegt.tween_property(self, "position", ziel - size * 0.5, 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		bewegt.parallel().tween_property(self, "rotation", TAU, 0.42).set_ease(Tween.EASE_IN)
		bewegt.parallel().tween_property(self, "scale", Vector2.ONE * 0.08, 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		bewegt.tween_callback(queue_free)
	## Wird umgedreht auf den Tisch gelegt
	func geben(warten: float) -> void:
		pivot_offset = size * 0.5
		scale = Vector2(0.0, 1.1)
		rotation = -0.12
		if bewegt != null:
			bewegt.kill()
		bewegt = create_tween()
		bewegt.tween_interval(warten)
		bewegt.tween_property(self, "scale", Vector2.ONE, 0.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		bewegt.parallel().tween_property(self, "rotation", 0.0, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	func _draw() -> void:
		var s := get_index() * 5 + (Requisite.bild % 3 if drauf else 0)
		var f := Color("a89c8a") if disabled else (farbe.lerp(Color.WHITE, 0.45) if drauf else farbe)
		var ny := size.y - abriss if abriss > 0.0 else (size.y * 0.5 if kerben else -1.0)
		Requisite.form(self, Requisite.eckig(Rect2(Vector2.ZERO, size), rad, true, ny, minf(9.0, size.y * 0.12)), f, 3.6 if drauf else 3.0, s, 0.13, wurf * (2.0 if drauf else 1.0))
		var linie := Color(INK, 0.55)
		if bildfarbe.a > 0.0:
			var feld := Requisite.eckig(Rect2(11, 11, size.x - 22, bildhoch), 9.0, true)
			var b := bildfarbe if not disabled else Color("8f8578")
			Requisite.flaeche(self, feld, b.lerp(PAPER, 0.35))
			Requisite.strahlen(self, feld, Vector2(size.x * 0.5, 11.0 + bildhoch * 0.55), b.lerp(PAPER, 0.62), 9, 0.1 + (Requisite.bild % 24) * 0.03 * float(drauf))
			Requisite.strich(self, Requisite.versetzt(Requisite.fein(feld), 0.0, 0.7, s), INK, 2.4)
		if abriss > 0.0:
			var x := 16.0
			while x < size.x - 18.0:
				draw_line(Vector2(x, ny), Vector2(x + 6.0, ny), linie, 2.0, true)
				x += 12.0
		elif kerben:
			Requisite.strich(self, Requisite.versetzt(Requisite.fein(Requisite.eckig(Rect2(Vector2.ZERO, size).grow(-7.0), rad, true)), 0.0, 0.6, s), Color(INK, 0.3), 1.6)
		if text != "": # die Schrift des Knopfs selbst läge unter der Karte
			var schr := get_theme_font("font")
			var g := get_theme_font_size("font_size")
			var zeilen := atr(text).split("\n")
			var y := size.y * 0.5 - schr.get_height(g) * zeilen.size() * 0.5 + schr.get_ascent(g)
			for z in zeilen:
				draw_string(schr, Vector2(0, y), z, HORIZONTAL_ALIGNMENT_CENTER, size.x, g, INK)
				y += schr.get_height(g)

## Gezackter Aufkleber mit kurzem Text
class Marke extends Control:
	var text := ""
	var farbe := GOLD
	var gross := 16
	func _init(t: String, f: Color, g: int) -> void:
		text = t
		farbe = f
		gross = g
		mouse_filter = MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(LOBSTER.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x + g * 1.7, g * 2.3)
		size = custom_minimum_size
		pivot_offset = size * 0.5
		rotation = -0.16
	func _draw() -> void:
		var p := PackedVector2Array()
		for i in 28:
			p.append(size * 0.5 + Vector2.from_angle(TAU * i / 28) * size * (0.5 if i % 2 == 0 else 0.4))
		Requisite.form(self, p, farbe, 2.6, 3, 0.1, 2.0)
		Requisite.schrift(self, size * 0.5, text, gross, Color.WHITE if farbe == RED else INK)

## Banderole hinter einer Überschrift: als Kind an ein Label hängen, sie passt sich dem Text an.
class Band extends Control:
	var farbe := RED
	var hoch := 1.25 # Höhe gegenüber der Schrift
	func _init(f := RED, h := 1.25) -> void:
		farbe = f
		hoch = h
		show_behind_parent = true
		mouse_filter = MOUSE_FILTER_IGNORE
		set_anchors_preset(PRESET_FULL_RECT)
		resized.connect(queue_redraw)
	func _draw() -> void:
		var l: Label = get_parent()
		if l.text == "":
			return
		var g := l.get_theme_font_size("font_size")
		var w := l.get_theme_font("font").get_string_size(l.atr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, g).x * 0.5 + g * 0.5
		var h := g * hoch * 0.5
		var m := size * 0.5
		for s: float in [-1.0, 1.0]: # Enden liegen dahinter und etwas tiefer
			var p := PackedVector2Array([m + Vector2(s * (w - g * 0.25), h * -0.55), m + Vector2(s * (w + g * 0.95), h * -0.4), m + Vector2(s * (w + g * 0.55), h * 0.4), m + Vector2(s * (w + g * 0.95), h * 1.25), m + Vector2(s * (w - g * 0.25), h * 1.3)])
			if s < 0.0:
				p.reverse()
			Requisite.form(self, p, farbe.darkened(0.28), maxf(2.0, g * 0.06), 2, 0.0)
		var k := PackedVector2Array()
		for i in 13:
			var u := i / 6.0 - 1.0
			k.append(m + Vector2(u * w, -h + h * 0.22 * u * u))
		for i in 13:
			var u := 1.0 - i / 6.0
			k.append(m + Vector2(u * w, h + h * 0.22 * u * u))
		Requisite.form(self, k, farbe, maxf(2.2, g * 0.07), 5, 0.16, g * 0.08)

# ---------------------------------------------------------------- Anzeigen

## Gezeichnete Röhre, die sich füllt
class Rohr extends Control:
	var value := 0.0:
		set(v):
			if absf(v - value) * maxf(size.x, 1.0) >= 0.5 or (v != value and (v <= 0.0 or v >= 1.0)):
				value = v
				queue_redraw()
	var farbe := GOLD:
		set(v):
			if farbe != v:
				farbe = v
				queue_redraw()
	var kopf := "" # was vorne mitläuft: "stern", "rolle" oder nichts
	func _init(f: Color, g: Vector2) -> void:
		farbe = f
		custom_minimum_size = g
		mouse_filter = MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
	func _draw() -> void:
		var h := size.y
		if size.x < h * 2.0:
			return
		var r := Rect2(Vector2.ZERO, size)
		Requisite.form(self, Requisite.eckig(r, h * 0.48), Color("3a2c33"), 3.0, 1, 0.0, 2.0)
		var x := lerpf(h * 0.5, size.x - 1.0, clampf(value, 0.0, 1.0))
		if value > 0.001:
			var innen := r.grow(-1.5)
			var voll := Requisite.eckig(innen, innen.size.y * 0.48)
			var q := PackedVector2Array([Vector2(-9, -9)]) # vorne schwappt es
			for i in 7:
				q.append(Vector2(x + 3.0 * sin(i * 1.9 + value * 40.0) + (2.0 if i % 2 == 0 else -2.0), -2.0 + (h + 4.0) * i / 6.0))
			q.append(Vector2(-9, h + 9))
			Requisite.schnitt(self, voll, q, farbe)
			var y := h * 0.3 # Glanz oben, Schatten unten
			if x > h * 1.4:
				draw_line(Vector2(h * 0.55, y), Vector2(x - h * 0.6, y), farbe.lerp(Color.WHITE, 0.65), maxf(2.0, h * 0.13), true)
				draw_line(Vector2(h * 0.5, h * 0.82), Vector2(x - h * 0.4, h * 0.82), farbe.darkened(0.22), maxf(2.0, h * 0.15), true)
			if value < 0.995:
				draw_line(q[1], q[7], INK, 2.0, true)
		Requisite.strich(self, Requisite.versetzt(Requisite.fein(Requisite.eckig(r, h * 0.48)), 0.0, 0.5, 4), INK, 3.0)
		var m := Vector2(clampf(x, h * 0.5, size.x - h * 0.4), h * 0.5)
		if kopf == "stern":
			Requisite.form(self, Requisite.stern(m, h * 0.85, h * 0.42, 5, -PI * 0.5 + value * 9.0), Color("fff0a8"), 2.4, 2, 0.12)
		elif kopf == "rolle":
			Requisite.form(self, Requisite.oval(m, Vector2.ONE * h * 0.95, 20), PAPER, 2.4, 2, 0.14)
			for i in 5:
				Requisite.punkt(self, m + Vector2.from_angle(value * 60.0 + TAU * i / 5) * h * 0.52, h * 0.19, INK)
			Requisite.punkt(self, m, h * 0.1, INK)

## Kessel im Anschnitt: So viel Suppe, wie er noch Leben hat. Unter der Hälfte bekommt er Risse.
class Topf extends Control:
	var leben := 1.0
	var zeigt := 1.0 # läuft dem Leben nach, damit man den Verlust sieht
	var ruck := 0.0
	func _init(g: float) -> void:
		custom_minimum_size = Vector2(g, g)
		mouse_filter = MOUSE_FILTER_IGNORE
		add_to_group(LEBT)
	static func ton(l: float) -> Color:
		return Color("74e048") if l > 0.6 else (GOLD if l > 0.3 else RED)
	func lauf(l: float, delta: float) -> void:
		if l < leben - 0.004:
			ruck = minf(1.0, ruck + 0.35 + (leben - l) * 6.0)
		leben = l
		zeigt = lerpf(zeigt, l, 1.0 - exp(-delta * 5.0))
		ruck = maxf(0.0, ruck - delta * 2.6)
		pivot_offset = Vector2(size.x * 0.5, size.y)
		scale = Vector2(1.0 + 0.12 * ruck, 1.0 - 0.1 * ruck)
		var bang := 0.02 if l < 0.3 else 0.0
		rotation = 0.06 * ruck * sin(ruck * 26.0) + bang * sin(Time.get_ticks_msec() * 0.018)
	func _draw() -> void:
		var g := size
		var s := Requisite.bild % 3
		var eisen := Color("4b5070")
		for x: float in [0.27, 0.73]: # Füße
			Requisite.form(self, Requisite.eckig(Rect2(Vector2(x - 0.06, 0.84) * g, Vector2(0.12, 0.14) * g), 4.0), eisen.darkened(0.25), 2.6, s, 0.0)
		for x: float in [0.045, 0.955]: # Henkel
			draw_arc(Vector2(x, 0.47) * g, g.x * 0.085, 0.0, TAU, 20, INK, g.x * 0.085, true)
			draw_arc(Vector2(x, 0.47) * g, g.x * 0.085, 0.0, TAU, 20, eisen.lightened(0.1), g.x * 0.035, true)
		var bauch := Requisite.weich([0.13, 0.27, 0.87, 0.27, 0.97, 0.58, 0.78, 0.87, 0.5, 0.94, 0.22, 0.87, 0.03, 0.58], g)
		Requisite.form(self, bauch, eisen, 4.0, s, 0.2, 3.0)
		var glas := Requisite.versetzt(bauch, -g.x * 0.075, 0.0, 0)
		Requisite.flaeche(self, glas, Color("241a2c"))
		var hoch := lerpf(0.9, 0.3, zeigt) * g.y
		var f := ton(leben)
		var welle := PackedVector2Array([Vector2(g.x, g.y), Vector2(0, g.y)])
		for i in 11:
			welle.append(Vector2(g.x * i / 10.0, hoch + g.y * 0.022 * sin(i * 1.7 + Requisite.bild * 0.8)))
		Requisite.schnitt(self, glas, welle, f.darkened(0.12))
		var tief := welle.duplicate()
		for i in tief.size():
			tief[i].y += g.y * 0.05
		Requisite.schnitt(self, glas, tief, f)
		for i in 3: # Blasen steigen auf
			var y := lerpf(0.84, hoch / g.y + 0.06, fposmod(Requisite.bild * 0.045 + i * 0.37, 1.0))
			if y > hoch / g.y + 0.05:
				Requisite.punkt(self, Vector2(0.28 + 0.21 * i + 0.02 * sin(Requisite.bild * 0.7 + i), y) * g, g.x * (0.03 + 0.008 * i), f.lerp(Color.WHITE, 0.55))
		Requisite.strich(self, glas, INK, 2.6)
		draw_line(Vector2(0.15, 0.45) * g, Vector2(0.14, 0.6) * g, Color(1, 1, 1, 0.75), g.x * 0.035, true)
		Requisite.form(self, Requisite.eckig(Rect2(Vector2(0.06, 0.17) * g, Vector2(0.88, 0.13) * g), g.y * 0.06), eisen.lightened(0.16), 3.4, s + 9, 0.2)
		if leben < 0.5:
			_riss([0.8, 0.31, 0.74, 0.42, 0.82, 0.49, 0.77, 0.6])
		if leben < 0.3:
			_riss([0.2, 0.33, 0.27, 0.43, 0.19, 0.5, 0.29, 0.63, 0.24, 0.72])
		Requisite.schrift(self, Vector2(0.5, 0.61) * g, str(ceili(leben * 100.0)), int(g.y * 0.37), Color.WHITE, int(g.y * 0.11))
	func _riss(a: Array) -> void:
		var p := PackedVector2Array()
		for i in range(0, a.size(), 2):
			p.append(Vector2(a[i], a[i + 1]) * size)
		draw_polyline(p, INK, size.x * 0.045, true)

## Filmstreifen für die Truppenleiste
class Streifen extends PanelContainer:
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		var s := StyleBoxEmpty.new()
		s.set_content_margin_all(13)
		s.content_margin_left = 9
		s.content_margin_right = 9
		add_theme_stylebox_override("panel", s)
		resized.connect(queue_redraw)
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		Requisite.form(self, Requisite.eckig(r, 5.0), Color("2b2028"), 2.5, 6, 0.0, 3.0)
		var x := 8.0
		while x < size.x - 10.0:
			for y: float in [3.5, size.y - 9.5]:
				draw_rect(Rect2(x, y, 7, 6), Color("e9dcc0", 0.9))
			x += 15.0

## Ein Bild auf dem Filmstreifen. heiss: ausgerastet, mit Strahlen
class Filmbild extends PanelContainer:
	var heiss := false
	var hell := false # kann aufsteigen
	var leer := false
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		var s := StyleBoxEmpty.new()
		s.set_content_margin_all(4)
		s.content_margin_right = 8
		add_theme_stylebox_override("panel", s)
		resized.connect(queue_redraw)
	func _draw() -> void:
		var feld := Requisite.eckig(Rect2(Vector2.ZERO, size), 4.0)
		if leer: # wie das Startband einer Filmrolle
			Requisite.flaeche(self, feld, Color("5b4e52"))
			var m := size * 0.5
			draw_arc(m, minf(m.x, m.y) * 0.62, 0.0, TAU, 28, Color(PAPER, 0.28), 2.0, true)
			draw_line(Vector2(m.x, 4), Vector2(m.x, size.y - 4), Color(PAPER, 0.2), 1.5)
			draw_line(Vector2(4, m.y), Vector2(size.x - 4, m.y), Color(PAPER, 0.2), 1.5)
			return
		Requisite.flaeche(self, feld, Color("ffb52e") if heiss else PAPER)
		if heiss:
			Requisite.strahlen(self, feld, Vector2(26, size.y * 0.5), Color("ffe27a"), 9, Requisite.bild * 0.05)
		if hell or heiss:
			Requisite.strich(self, feld, RED if heiss else Color("f0a010"), 3.5)

## Kleine Sterne für die Stufe
class Sterne extends Control:
	var voll := 1
	var von := 4
	func _init(v: int, n: int, g := 13.0) -> void:
		voll = v
		von = n
		custom_minimum_size = Vector2(g * n, g)
		size_flags_vertical = SIZE_SHRINK_CENTER
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var g := size.y
		for i in von:
			var p := Requisite.stern(Vector2(g * (i + 0.5), g * 0.54), g * 0.52, g * 0.24, 5)
			Requisite.flaeche(self, p, (RED if voll >= von else Color("e79a12")) if i < voll else Color(INK, 0.13))
			Requisite.strich(self, p, INK if i < voll else Color(INK, 0.35), 1.3)

## Gedruckter Schnörkel für leere Stellen
class Schnoerkel extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(96, 16)
		size_flags_vertical = SIZE_SHRINK_CENTER
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := Color("7a675c", 0.7)
		var m := size * 0.5
		Requisite.flaeche(self, Requisite.stern(m, 7.0, 3.0, 4), c)
		for s: float in [-1.0, 1.0]:
			var p := PackedVector2Array()
			for i in 13:
				p.append(m + Vector2(s * (12.0 + i * 2.6), sin(i * 0.52) * -4.0))
			draw_polyline(p, c, 2.0, true)
			Requisite.punkt(self, p[12], 2.6, c)

## Runder Knopf mit gezeichnetem Zeichen. Der Text bleibt gesetzt (Übersetzung, Hinweis unter der Maus), wird aber nicht gezeigt.
class Knopf extends Button:
	var zeichen := ""
	var drauf := false
	func _init(z: String, g := 38.0) -> void:
		zeichen = z
		clip_text = true
		custom_minimum_size = Vector2(g, g)
		pivot_offset = custom_minimum_size * 0.5
		for st: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		for st: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
			add_theme_color_override(st, Color.TRANSPARENT)
		mouse_entered.connect(_maus.bind(true))
		mouse_exited.connect(_maus.bind(false))
		button_down.connect(func() -> void: scale = Vector2(1.12, 0.82))
		button_up.connect(func() -> void: Requisite.plopp(self, Vector2(1.12, 0.82), 0.4))
	func _maus(an: bool) -> void:
		drauf = an
		if an:
			Requisite.plopp(self, Vector2(0.88, 1.14), 0.4)
		queue_redraw()
	func _get_tooltip(_p: Vector2) -> String:
		return atr(text) + (" (%s)" % tooltip_text if tooltip_text != "" else "")
	func _draw() -> void:
		var g := size.x
		Requisite.form(self, Requisite.oval(size * 0.5, size * 0.46, 26), GOLD if drauf else PAPER, 2.8, zeichen.length(), 0.14, 2.5)
		var z := func(a: Array) -> PackedVector2Array:
			var p := PackedVector2Array()
			for i in range(0, a.size(), 2):
				p.append(Vector2(a[i], a[i + 1]) * g)
			return p
		var w := g * 0.07
		var aus := text.ends_with(" aus")
		match zeichen:
			"tempo":
				Requisite.schrift(self, size * 0.5, "x" + text.get_slice("x", text.get_slice_count("x") - 1), int(g * 0.5), INK)
			"ton": # Trichter
				Requisite.flaeche(self, z.call([0.22, 0.42, 0.34, 0.42, 0.52, 0.26, 0.52, 0.74, 0.34, 0.58, 0.22, 0.58]), INK)
				if not aus:
					draw_arc(Vector2(0.52, 0.5) * g, g * 0.13, -0.9, 0.9, 10, INK, w * 0.8, true)
					draw_arc(Vector2(0.52, 0.5) * g, g * 0.24, -0.9, 0.9, 12, INK, w * 0.8, true)
			"film": # Filmrolle
				Requisite.punkt(self, size * 0.5, g * 0.28, INK)
				for i in 5:
					Requisite.punkt(self, size * 0.5 + Vector2.from_angle(TAU * i / 5 - PI * 0.5) * g * 0.165, g * 0.062, PAPER)
				Requisite.punkt(self, size * 0.5, g * 0.035, PAPER)
			"voll": # vier Ecken nach außen
				for a: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var e := size * 0.5 + a * g * 0.23
					draw_polyline(PackedVector2Array([e - Vector2(a.x * g * 0.16, 0), e, e - Vector2(0, a.y * g * 0.16)]), INK, w, true)
			"klein": # großes Bild, kleines Fenster in der Ecke
				Requisite.strich(self, Requisite.eckig(Rect2(Vector2(0.24, 0.3) * g, Vector2(0.52, 0.4) * g), 2.0), INK, w * 0.8)
				Requisite.flaeche(self, Requisite.eckig(Rect2(Vector2(0.5, 0.49) * g, Vector2(0.24, 0.19) * g), 1.0), INK)
			"gross": # Pfeil aus der Ecke
				draw_line(Vector2(0.68, 0.68) * g, Vector2(0.36, 0.36) * g, INK, w, true)
				Requisite.flaeche(self, z.call([0.27, 0.27, 0.54, 0.3, 0.3, 0.54]), INK)
			"groesse": # Doppelpfeil
				draw_line(Vector2(0.35, 0.65) * g, Vector2(0.65, 0.35) * g, INK, w, true)
				Requisite.flaeche(self, z.call([0.73, 0.27, 0.7, 0.52, 0.48, 0.3]), INK)
				Requisite.flaeche(self, z.call([0.27, 0.73, 0.52, 0.7, 0.3, 0.48]), INK)
			"kino": # Eintrittskarte
				draw_set_transform(size * 0.5, -0.3)
				var karte := Requisite.eckig(Rect2(-g * 0.29, -g * 0.17, g * 0.58, g * 0.34), g * 0.06, true)
				Requisite.flaeche(self, karte, RED)
				Requisite.strich(self, karte, INK, w * 0.7)
				Requisite.flaeche(self, Requisite.stern(Vector2.ZERO, g * 0.12, g * 0.055, 5), PAPER)
				draw_set_transform(Vector2.ZERO)
		if aus:
			draw_line(Vector2(0.24, 0.76) * g, Vector2(0.76, 0.24) * g, INK, w * 2.2, true)
			draw_line(Vector2(0.24, 0.76) * g, Vector2(0.76, 0.24) * g, RED, w * 1.2, true)

# ---------------------------------------------------------------- Ränder

## Glühbirnen rund ums Bild, wie am Eingang eines Kinos: Hier wartet eine Wahl.
class Lampen extends Control:
	var breit := 20.0
	var abstand := 44.0
	func _init(b: float, a: float) -> void:
		breit = b
		abstand = a
		mouse_filter = MOUSE_FILTER_IGNORE
		set_anchors_preset(PRESET_FULL_RECT)
		add_to_group(LEBT)
	func _draw() -> void:
		var b := breit
		for r: Rect2 in [Rect2(0, 0, size.x, b), Rect2(0, size.y - b, size.x, b), Rect2(0, 0, b, size.y), Rect2(size.x - b, 0, b, size.y)]:
			draw_rect(r, Color("8c2317"))
		draw_rect(Rect2(Vector2.ONE * b, size - Vector2.ONE * b * 2.0), INK, false, 3.0)
		draw_rect(Rect2(Vector2.ONE * 1.5, size - Vector2.ONE * 3.0), INK, false, 3.0)
		var k := 0
		var innen := size - Vector2.ONE * b
		var nx := maxi(2, roundi(innen.x / abstand))
		var ny := maxi(2, roundi(innen.y / abstand))
		for i in (nx + ny) * 2:
			var p := Vector2(innen.x * i / nx, 0) if i < nx else Vector2(innen.x, innen.y * (i - nx) / ny) if i < nx + ny \
				else Vector2(innen.x * (1.0 - float(i - nx - ny) / nx), innen.y) if i < nx * 2 + ny else Vector2(0, innen.y * (1.0 - float(i - nx * 2 - ny) / ny))
			p += Vector2.ONE * b * 0.5
			var an := (k + Requisite.bild / 3) % 3 != 0
			draw_circle(p, b * 0.36, INK)
			draw_circle(p, b * 0.27, Color("ffe27a") if an else Color("b9722c"))
			if an:
				draw_circle(p - Vector2.ONE * b * 0.07, b * 0.1, Color("fffbe0"))
			k += 1

## Rote Zacken vom Rand, wenn der Kessel knapp wird
class Zacken extends Control:
	var tief := 40.0
	func _init(t: float) -> void:
		tief = t
		mouse_filter = MOUSE_FILTER_IGNORE
		set_anchors_preset(PRESET_FULL_RECT)
		add_to_group(LEBT)
	func _draw() -> void:
		var s := Requisite.bild / 2 % 4
		for seite in 4:
			var lang := size.x if seite % 2 == 0 else size.y
			var a: Vector2 = [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)][seite]
			var laengs: Vector2 = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP][seite]
			var rein := Vector2(-laengs.y, laengs.x)
			var n := maxi(4, int(lang / (tief * 1.1)))
			var p := PackedVector2Array([a - rein * 9.0])
			for i in n * 2 + 1:
				var spitz := tief * (0.75 + 0.35 * Requisite.unruhe(i + seite * 50, s)) if i % 2 == 1 else tief * 0.16
				p.append(a + laengs * lang * i / (n * 2.0) + rein * spitz)
			p.append(a + laengs * lang - rein * 9.0)
			p.reverse()
			Requisite.flaeche(self, p, RED)
			draw_polyline(p.slice(1, p.size() - 1), INK, 4.0, true)

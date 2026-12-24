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

# Alles landet erst in einem gemeinsamen Netz und geht mit raus() auf einmal an die Grafikkarte.
# Einzelne draw_…-Aufrufe je Linie und Fläche wären mehrere hundert Zeichenaufrufe je Bild.
static var _ort := PackedVector2Array()
static var _farbe := PackedColorArray()
static var _ecken := PackedInt32Array()
static var lage := Transform2D.IDENTITY # gilt für alles, was gerade dazukommt

static func raus(c: CanvasItem) -> void:
	if not _ecken.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _ecken, _ort, _farbe)
	_ort = PackedVector2Array()
	_farbe = PackedColorArray()
	_ecken = PackedInt32Array()
	lage = Transform2D.IDENTITY

## Einfarbige Fläche. Schneidet sich der Umriss einmal selbst, fehlt sie nur, ohne Fehlermeldung.
static func flaeche(p: PackedVector2Array, f: Color) -> void:
	var tri := Geometry2D.triangulate_polygon(p) if p.size() > 2 else PackedInt32Array()
	if tri.is_empty():
		return
	var n := _ort.size()
	_ort.append_array(lage * p)
	for i in tri.size():
		tri[i] += n
	_ecken.append_array(tri)
	var viele := PackedColorArray()
	viele.resize(p.size())
	viele.fill(f)
	_farbe.append_array(viele)

## Linie mit weichem Rand
static func linie(p: PackedVector2Array, f: Color, w: float, zu := false) -> void:
	var n := p.size()
	if n < 2:
		return
	var los := _ort.size()
	var klar := Color(f, 0.0)
	var h := maxf(0.1, w * 0.5 - 0.4)
	for i in n:
		var d := p[(i + 1) % n if zu else mini(i + 1, n - 1)] - p[(i - 1 + n) % n if zu else maxi(i - 1, 0)]
		var q := Vector2(-d.y, d.x).normalized()
		for k: float in [-h - 0.9, -h, h, h + 0.9]:
			_ort.append(lage * (p[i] + q * k))
		_farbe.append(klar)
		_farbe.append(f)
		_farbe.append(f)
		_farbe.append(klar)
	for i in (n if zu else n - 1):
		var a := los + i * 4
		var b := los + (i + 1) % n * 4
		for k in 3:
			_ecken.append_array(PackedInt32Array([a + k, a + k + 1, b + k, a + k + 1, b + k + 1, b + k]))

static func strecke(a: Vector2, b: Vector2, f: Color, w: float) -> void:
	linie(PackedVector2Array([a, b]), f, w)

static func ecken(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])

static func kasten(r: Rect2, f: Color) -> void:
	flaeche(ecken(r), f)

static func ring(m: Vector2, r: float, von: float, bis: float, f: Color, w: float) -> void:
	var p := PackedVector2Array()
	bogen(p, m, r, von, bis)
	linie(p, f, w)

static func punkt(m: Vector2, r: float, f: Color) -> void:
	var n := clampi(int(r * 2.2), 8, 28)
	var los := _ort.size()
	var klar := Color(f, 0.0)
	_ort.append(lage * m)
	_farbe.append(f)
	for i in n:
		var d := Vector2.from_angle(TAU * i / n)
		_ort.append(lage * (m + d * maxf(0.1, r - 0.4)))
		_ort.append(lage * (m + d * (r + 0.5)))
		_farbe.append(f)
		_farbe.append(klar)
		var a := los + 1 + i * 2
		var b := los + 1 + (i + 1) % n * 2
		_ecken.append_array(PackedInt32Array([los, a, b, a, a + 1, b, a + 1, b + 1, b]))

## Fläche mit Tuschelinie, die dicker und dünner wird, und einem Schatten unten rechts (stil.md)
static func form(p: PackedVector2Array, f: Color, w := 3.0, s := 0, dunkel := 0.12, wurf := 0.0) -> void:
	p = fein(p)
	var aussen := versetzt(p, w * 0.75, w * 0.22, s)
	var innen := versetzt(p, -w * 0.25, w * 0.14, s + 7)
	if wurf > 0.0: # harter Schlagschatten
		var q := aussen.duplicate()
		for i in q.size():
			q[i] += Vector2(0.75, 1.0) * wurf
		flaeche(q, Color(INK, 0.45))
	flaeche(aussen, INK)
	linie(aussen, INK, 1.2, true)
	if dunkel > 0.0:
		flaeche(innen, f.darkened(dunkel))
		var hell := innen.duplicate()
		for i in hell.size():
			hell[i] -= Vector2(3.0, 4.0)
		for teil in Geometry2D.intersect_polygons(innen, hell):
			flaeche(teil, f)
	else:
		flaeche(innen, f)
	linie(innen, INK, 1.4, true)

## Ein Teil einer Fläche, zum Beispiel die Suppe im Topf
static func schnitt(a: PackedVector2Array, b: PackedVector2Array, f: Color) -> void:
	for teil in Geometry2D.intersect_polygons(a, b):
		if not Geometry2D.is_polygon_clockwise(teil):
			flaeche(teil, f)

static func strahlen(feld: PackedVector2Array, m: Vector2, f: Color, n := 10, dreh := 0.0) -> void:
	for i in n:
		var a := dreh + TAU * i / n
		schnitt(feld, PackedVector2Array([m, m + Vector2.from_angle(a) * 900.0, m + Vector2.from_angle(a + PI / n) * 900.0]), f)

static func schrift(c: CanvasItem, m: Vector2, text: String, gross: int, f: Color, kontur := 0) -> void:
	raus(c) # die Schrift liegt über allem, was bis hier gezeichnet ist
	var w := LOBSTER.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, gross).x
	var p := Vector2(m.x - w * 0.5, m.y + (LOBSTER.get_ascent(gross) - LOBSTER.get_descent(gross)) * 0.5)
	if kontur > 0:
		c.draw_string_outline(LOBSTER, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, gross, kontur, INK)
	c.draw_string(LOBSTER, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, gross, f)

## Schrift eines Labels verkleinern, bis der Text in die Breite passt
static func passend(l: Label, gross: int, breit: float, fest := false) -> void: # fest: bleibt auch bei großer Schrift so
	if not fest:
		l.set_meta("schrift", gross) # beide für Ui.nachziehen
		l.set_meta("schrift_breit", breit)
		gross = Ui.punkt(gross)
	var w := l.get_theme_font("font").get_string_size(l.atr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, gross).x
	l.add_theme_font_size_override("font_size", mini(gross, int(gross * breit / maxf(w, 1.0))))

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
	func farbe_sanft(f: Color) -> void: # nur neu zeichnen, wenn sie sich ändert
		if farbe != f:
			farbe = f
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
			Requisite.form(p, kranz, 3.0, Requisite.bild % 3, 0.0)
		if hand:
			Requisite.linie(PackedVector2Array([Vector2(size.x + 6, size.y * 0.5 + 8), Vector2(size.x + 34, size.y * 0.5 + 18), Vector2(size.x + 70, size.y * 0.5 + 12), Vector2(size.x + 140, size.y * 0.5 + 22)]), INK, 13.0)
		if schnur > 0.0:
			for x: float in [nagel, size.x - nagel]:
				Requisite.strecke(Vector2(x, 7), Vector2(x + (4.0 if x < size.x * 0.5 else -4.0), -schnur), INK, 3.5)
		Requisite.form(Requisite.eckig(r, rad, hohl), farbe, 3.0, int(size.x), 0.12, wurf)
		if schnur > 0.0:
			for x: float in [nagel, size.x - nagel]:
				Requisite.punkt(Vector2(x, 7), minf(3.5, nagel * 0.3), INK)
		if zier.a > 0.0:
			for k in 2:
				Requisite.linie(Requisite.versetzt(Requisite.fein(Requisite.eckig(r.grow(-9.0 - k * 5.0), rad, true)), 0.0, 0.5, k), zier, 2.5 if k == 0 else 1.2, true)
		if hand:
			Requisite.lage = Transform2D(0.0, Vector2(size.x, size.y * 0.5))
			var weiss := Color("fffdf6")
			Requisite.form(Requisite.eckig(Rect2(12, -5, 14, 32), 5.0), weiss, 3.0, 1, 0.1)
			Requisite.form(Requisite.oval(Vector2(3, 11), Vector2(15, 18), 20), weiss, 3.0, 2, 0.1)
			for i in 3:
				Requisite.form(Requisite.oval(Vector2(-9, 0 + i * 11), Vector2(10, 5.5), 16), weiss, 2.6, 3 + i, 0.08)
			Requisite.lage = Transform2D.IDENTITY
		Requisite.raus(self)

## Eintrittskarte zum Anklicken. Inhalt liegt als Kind darauf.
class Karte extends Button:
	var farbe := PAPER
	var bildfarbe := Color.TRANSPARENT # Strahlen hinter dem Bild
	var bildhoch := 130.0
	var szene: Texture2D # kleines Filmplakat statt der Strahlen, siehe szenen.gd
	var ausschnitt := Vector3.ZERO # im kleinen Fenster: Mitte und Breite in Einheiten, dann sitzt das Bild links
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
	## Die Szene füllt ihr Feld ganz. Was zu hoch ist, fällt vor allem oben weg, denn die Füße sollen drauf bleiben.
	func _plakat(s: int) -> void:
		var r := Rect2(11, 11, size.x - 22, bildhoch)
		var gross := szene.get_size()
		var teil := Vector2.ONE * minf(gross.x / r.size.x, gross.y / r.size.y) * r.size
		var ab := (gross - teil) * Vector2(0.5, 0.75)
		if ausschnitt.z > 0.0:
			r = Rect2(7, size.y * 0.5 - 26, 52, 52)
			var e := gross.x / 100.0 # eine Einheit in Bildpunkten
			teil = Vector2.ONE * ausschnitt.z * e
			ab = (Vector2(ausschnitt.x * e, gross.y - ausschnitt.y * e) - teil * 0.5).clamp(Vector2.ZERO, gross - teil)
		if drauf: # unter der Maus fährt die Kamera heran und wackelt etwas
			var ran := teil * 0.07
			ab += ran * (Vector2.ONE + 0.5 * Vector2.from_angle(Requisite.bild * 0.9))
			teil -= ran * 2.0
		var feld := Requisite.eckig(r, 9.0 if ausschnitt.z == 0.0 else 5.0, true)
		var uv := PackedVector2Array()
		for p in feld:
			uv.append((ab + (p - r.position) / r.size * teil) / gross)
		Requisite.raus(self) # erst das Papier, dann das Bild, darüber der Rahmen
		draw_colored_polygon(feld, Color("9a9088") if disabled else Color.WHITE, uv, szene)
		Requisite.linie(Requisite.versetzt(Requisite.fein(feld), 0.0, 0.7, s), INK, 2.4 if ausschnitt.z == 0.0 else 1.6, true)
	func _draw() -> void:
		var s := get_index() * 5 + (Requisite.bild % 3 if drauf else 0)
		var f := Color("a89c8a") if disabled else (farbe.lerp(Color.WHITE, 0.45) if drauf else farbe)
		var ny := size.y - abriss if abriss > 0.0 else (size.y * 0.5 if kerben else -1.0)
		Requisite.form(Requisite.eckig(Rect2(Vector2.ZERO, size), rad, true, ny, minf(9.0, size.y * 0.12)), f, 3.6 if drauf else 3.0, s, 0.13, wurf * (2.0 if drauf else 1.0))
		var linie := Color(INK, 0.55)
		if szene != null:
			_plakat(s)
		elif bildfarbe.a > 0.0:
			var feld := Requisite.eckig(Rect2(11, 11, size.x - 22, bildhoch), 9.0, true)
			var b := bildfarbe if not disabled else Color("8f8578")
			Requisite.flaeche(feld, b.lerp(PAPER, 0.35))
			Requisite.strahlen(feld, Vector2(size.x * 0.5, 11.0 + bildhoch * 0.55), b.lerp(PAPER, 0.62), 9, 0.1 + (Requisite.bild % 24) * 0.03 * float(drauf))
			Requisite.linie(Requisite.versetzt(Requisite.fein(feld), 0.0, 0.7, s), INK, 2.4, true)
		if abriss > 0.0:
			var x := 16.0
			while x < size.x - 18.0:
				Requisite.strecke(Vector2(x, ny), Vector2(x + 6.0, ny), linie, 2.0)
				x += 12.0
		elif kerben:
			Requisite.linie(Requisite.versetzt(Requisite.fein(Requisite.eckig(Rect2(Vector2.ZERO, size).grow(-7.0), rad, true)), 0.0, 0.6, s), Color(INK, 0.3), 1.6, true)
		Requisite.raus(self)
		if text != "": # die Schrift des Knopfs selbst läge unter der Karte
			var schr := get_theme_font("font")
			var g := get_theme_font_size("font_size")
			var zeilen := atr(text).split("\n")
			var y := size.y * 0.5 - schr.get_height(g) * zeilen.size() * 0.5 + schr.get_ascent(g)
			for z in zeilen:
				draw_string(schr, Vector2(0, y), z, HORIZONTAL_ALIGNMENT_CENTER, size.x, g, INK)
				y += schr.get_height(g)
		Requisite.raus(self)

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
		Requisite.form(p, farbe, 2.6, 3, 0.1, 2.0)
		Requisite.schrift(self, size * 0.5, text, gross, Color.WHITE if farbe == RED else INK)
		Requisite.raus(self)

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
			Requisite.raus(self)
			return
		var g := l.get_theme_font_size("font_size")
		var w := l.get_theme_font("font").get_string_size(l.atr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, g).x * 0.5 + g * 0.5
		var h := g * hoch * 0.5
		var m := size * 0.5
		for s: float in [-1.0, 1.0]: # Enden liegen dahinter und etwas tiefer
			var p := PackedVector2Array([m + Vector2(s * (w - g * 0.25), h * -0.55), m + Vector2(s * (w + g * 0.95), h * -0.4), m + Vector2(s * (w + g * 0.55), h * 0.4), m + Vector2(s * (w + g * 0.95), h * 1.25), m + Vector2(s * (w - g * 0.25), h * 1.3)])
			if s < 0.0:
				p.reverse()
			Requisite.form(p, farbe.darkened(0.28), maxf(2.0, g * 0.06), 2, 0.0)
		var k := PackedVector2Array()
		for i in 13:
			var u := i / 6.0 - 1.0
			k.append(m + Vector2(u * w, -h + h * 0.22 * u * u))
		for i in 13:
			var u := 1.0 - i / 6.0
			k.append(m + Vector2(u * w, h + h * 0.22 * u * u))
		Requisite.form(k, farbe, maxf(2.2, g * 0.07), 5, 0.16, g * 0.08)
		Requisite.raus(self)

# ---------------------------------------------------------------- Anzeigen

## Gezeichnete Röhre, die sich füllt
class Rohr extends Control:
	var gezeigt := 0.0
	var zuletzt := -1
	var value := 0.0: # wird jedes Bild gesetzt, neu gezeichnet höchstens achtmal je Sekunde
		set(v):
			value = v
			if zuletzt != Requisite.bild and absf(v - gezeigt) * maxf(size.x, 1.0) >= 0.5:
				zuletzt = Requisite.bild
				queue_redraw()
	var farbe := GOLD:
		set(v):
			if farbe != v:
				farbe = v
				queue_redraw()
	var teile := 1: # in so viele Felder geteilt
		set(v):
			if teile != v:
				teile = v
				queue_redraw()
	var spur := 0.0 # so voll war sie eben noch, heller Rest dahinter
	func nachlauf(delta: float) -> void:
		spur = value if value > spur or spur - value > 0.6 else move_toward(spur, value, delta * maxf(0.06, (spur - value) * 1.6))
		if spur - value > 0.004 and zuletzt != Requisite.bild:
			zuletzt = Requisite.bild
			queue_redraw()
	var kopf := "" # was vorne mitläuft: "stern", "rolle" oder nichts
	func _init(f: Color, g: Vector2) -> void:
		farbe = f
		custom_minimum_size = g
		mouse_filter = MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
	func _draw() -> void:
		gezeigt = value
		var h := size.y
		if size.x < h * 2.0:
			Requisite.raus(self)
			return
		var r := Rect2(Vector2.ZERO, size)
		Requisite.form(Requisite.eckig(r, h * 0.48), Color("3a2c33"), 3.0, 1, 0.0, 2.0)
		var x := lerpf(h * 0.5, size.x - 1.0, clampf(value, 0.0, 1.0))
		if spur > value + 0.004:
			var rest := r.grow(-1.5)
			Requisite.schnitt(Requisite.eckig(rest, rest.size.y * 0.48), PackedVector2Array([Vector2(-9, -9), Vector2(size.x * spur, -9), Vector2(size.x * spur, h + 9), Vector2(-9, h + 9)]), Color("ffe6b0"))
		if value > 0.001:
			var innen := r.grow(-1.5)
			var voll := Requisite.eckig(innen, innen.size.y * 0.48)
			var q := PackedVector2Array([Vector2(-9, -9)]) # vorne schwappt es
			for i in 7:
				q.append(Vector2(x + 3.0 * sin(i * 1.9 + value * 40.0) + (2.0 if i % 2 == 0 else -2.0), -2.0 + (h + 4.0) * i / 6.0))
			q.append(Vector2(-9, h + 9))
			Requisite.schnitt(voll, q, farbe)
			var y := h * 0.3 # Glanz oben, Schatten unten
			if x > h * 1.4:
				Requisite.strecke(Vector2(h * 0.55, y), Vector2(x - h * 0.6, y), farbe.lerp(Color.WHITE, 0.65), maxf(2.0, h * 0.13))
				Requisite.strecke(Vector2(h * 0.5, h * 0.82), Vector2(x - h * 0.4, h * 0.82), farbe.darkened(0.22), maxf(2.0, h * 0.15))
			if value < 0.995:
				Requisite.strecke(q[1], q[7], INK, 2.0)
		for i in range(1, teile):
			Requisite.strecke(Vector2(size.x * i / teile, 1.5), Vector2(size.x * i / teile, h - 1.5), INK if size.x * i / teile < x else Color("cdbfa8"), 2.4)
		Requisite.linie(Requisite.versetzt(Requisite.fein(Requisite.eckig(r, h * 0.48)), 0.0, 0.5, 4), INK, 3.0, true)
		var m := Vector2(clampf(x, h * 0.5, size.x - h * 0.4), h * 0.5)
		if kopf == "stern":
			var gleich := value > 0.9 and value < 0.995 # gleich ist es so weit
			if gleich:
				Requisite.form(Requisite.stern(m, h * 1.35, h * 0.8, 9, Requisite.bild * 0.12), farbe, 2.0, Requisite.bild % 3, 0.1)
			Requisite.form(Requisite.stern(m, h * (1.0 if gleich and Requisite.bild % 4 < 2 else 0.85), h * 0.42, 5, -PI * 0.5 + value * 9.0), Color("fff0a8"), 2.4, 2, 0.12)
		elif kopf == "rolle":
			Requisite.form(Requisite.oval(m, Vector2.ONE * h * 0.95, 20), PAPER, 2.4, 2, 0.14)
			for i in 5:
				Requisite.punkt(m + Vector2.from_angle(value * 60.0 + TAU * i / 5) * h * 0.52, h * 0.19, INK)
			Requisite.punkt(m, h * 0.1, INK)
		Requisite.raus(self)

## Kessel im Anschnitt: So viel Suppe, wie er noch Leben hat. Unter der Hälfte bekommt er Risse.
class Topf extends Control:
	var leben := 1.0
	var zeigt := 1.0 # läuft dem Leben nach, damit man den Verlust sieht
	var ruck := 0.0
	var herz := 0.0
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
		if l < 0.3 and not Film.ruhig: # Herzklopfen, schneller, je knapper es wird
			herz = fposmod(herz + delta * lerpf(2.0, 1.1, l / 0.3), 1.0)
			scale *= 1.0 + 0.11 * Regung.puls(herz)
		rotation = 0.06 * ruck * sin(ruck * 26.0) + bang * sin(Time.get_ticks_msec() * 0.018)
	func _draw() -> void:
		var g := size
		var s := Requisite.bild % 3
		var eisen := Color("4b5070")
		for x: float in [0.27, 0.73]: # Füße
			Requisite.form(Requisite.eckig(Rect2(Vector2(x - 0.06, 0.84) * g, Vector2(0.12, 0.14) * g), 4.0), eisen.darkened(0.25), 2.6, s, 0.0)
		for x: float in [0.045, 0.955]: # Henkel
			Requisite.ring(Vector2(x, 0.47) * g, g.x * 0.085, 0.0, TAU, INK, g.x * 0.085)
			Requisite.ring(Vector2(x, 0.47) * g, g.x * 0.085, 0.0, TAU, eisen.lightened(0.1), g.x * 0.035)
		var bauch := Requisite.weich([0.13, 0.27, 0.87, 0.27, 0.97, 0.58, 0.78, 0.87, 0.5, 0.94, 0.22, 0.87, 0.03, 0.58], g)
		Requisite.form(bauch, eisen, 4.0, s, 0.2, 3.0)
		var glas := Requisite.versetzt(bauch, -g.x * 0.075, 0.0, 0)
		Requisite.flaeche(glas, Color("241a2c"))
		var hoch := lerpf(0.9, 0.3, zeigt) * g.y
		var f := ton(leben)
		var welle := PackedVector2Array([Vector2(g.x, g.y), Vector2(0, g.y)])
		for i in 11:
			welle.append(Vector2(g.x * i / 10.0, hoch + g.y * 0.022 * sin(i * 1.7 + Requisite.bild * 0.8)))
		Requisite.schnitt(glas, welle, f.darkened(0.12))
		var tief := welle.duplicate()
		for i in tief.size():
			tief[i].y += g.y * 0.05
		Requisite.schnitt(glas, tief, f)
		for i in 3: # Blasen steigen auf
			var y := lerpf(0.84, hoch / g.y + 0.06, fposmod(Requisite.bild * 0.045 + i * 0.37, 1.0))
			if y > hoch / g.y + 0.05:
				Requisite.punkt(Vector2(0.28 + 0.21 * i + 0.02 * sin(Requisite.bild * 0.7 + i), y) * g, g.x * (0.03 + 0.008 * i), f.lerp(Color.WHITE, 0.55))
		Requisite.linie(glas, INK, 2.6, true)
		Requisite.strecke(Vector2(0.15, 0.45) * g, Vector2(0.14, 0.6) * g, Color(1, 1, 1, 0.75), g.x * 0.035)
		Requisite.form(Requisite.eckig(Rect2(Vector2(0.06, 0.17) * g, Vector2(0.88, 0.13) * g), g.y * 0.06), eisen.lightened(0.16), 3.4, s + 9, 0.2)
		if leben < 0.5:
			_riss([0.8, 0.31, 0.74, 0.42, 0.82, 0.49, 0.77, 0.6])
		if leben < 0.3:
			_riss([0.2, 0.33, 0.27, 0.43, 0.19, 0.5, 0.29, 0.63, 0.24, 0.72])
		Requisite.schrift(self, Vector2(0.5, 0.61) * g, str(ceili(leben * 100.0)), int(g.y * 0.37), Color.WHITE, int(g.y * 0.11))
		Requisite.raus(self)
	func _riss(a: Array) -> void:
		var p := PackedVector2Array()
		for i in range(0, a.size(), 2):
			p.append(Vector2(a[i], a[i + 1]) * size)
		Requisite.linie(p, INK, size.x * 0.045)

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
		Requisite.form(Requisite.eckig(r, 5.0), Color("2b2028"), 2.5, 6, 0.0, 3.0)
		var x := 8.0
		while x < size.x - 10.0:
			for y: float in [3.5, size.y - 9.5]:
				Requisite.kasten(Rect2(x, y, 7, 6), Color("e9dcc0", 0.9))
			x += 15.0
		Requisite.raus(self)

## Ein Bild auf dem Filmstreifen. heiss: ausgerastet, mit Strahlen
class Filmbild extends PanelContainer:
	var heiss := false
	var hell := false # kann aufsteigen
	var leer := false
	var feier := false # goldene Strahlen, gerade aufgestiegen oder neu
	func feiern(dauer: float) -> void:
		feier = true
		add_to_group(LEBT)
		await get_tree().create_timer(dauer).timeout
		feier = false
		remove_from_group(LEBT)
		queue_redraw()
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
			Requisite.flaeche(feld, Color("5b4e52"))
			var m := size * 0.5
			Requisite.ring(m, minf(m.x, m.y) * 0.62, 0.0, TAU, Color(PAPER, 0.28), 2.0)
			Requisite.strecke(Vector2(m.x, 4), Vector2(m.x, size.y - 4), Color(PAPER, 0.2), 1.5)
			Requisite.strecke(Vector2(4, m.y), Vector2(size.x - 4, m.y), Color(PAPER, 0.2), 1.5)
			Requisite.raus(self)
			return
		Requisite.flaeche(feld, Color("ffb52e") if heiss else PAPER)
		if heiss:
			Requisite.strahlen(feld, Vector2(26, size.y * 0.5), Color("ffe27a"), 9, Requisite.bild * 0.05)
		elif feier:
			Requisite.strahlen(feld, Vector2(30, size.y * 0.5), Color("ffd866"), 9, Requisite.bild * 0.09)
		if hell or heiss or feier:
			Requisite.linie(feld, RED if heiss else Color("f0a010"), 3.5, true)
		Requisite.raus(self)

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
			Requisite.flaeche(p, (RED if voll >= von else Color("e79a12")) if i < voll else Color(INK, 0.13))
			Requisite.linie(p, INK if i < voll else Color(INK, 0.35), 1.3, true)
		Requisite.raus(self)

## Rundes Siegel eines Geschmacks. Muss mit raus() enden, damit mehrere in einen Zeichenaufruf passen.
static func siegel(m: Vector2, r: float, g: int, an := true) -> void:
	var c := Geschmack.COLOR[g] if an else Color("fff6e2") # wirkt noch nicht: nur das Zeichen ist bunt, nicht der Grund
	punkt(m, r, INK)
	punkt(m, r - maxf(1.5, r * 0.11), c)
	var hell := PAPER if an else Geschmack.COLOR[g]
	var alt := lage
	lage = alt * Transform2D(0.0, m)
	var z := func(a: Array, f: Color) -> void:
		var p := weich(a, Vector2.ONE * r, 5)
		flaeche(p, f)
	match g:
		Geschmack.SCHARF: # Schote
			z.call([-0.3, -0.42, 0.12, -0.34, 0.3, 0.06, 0.16, 0.44, -0.24, 0.66, -0.06, 0.3, -0.2, -0.04], hell)
			strecke(Vector2(-0.12, -0.36) * r, Vector2(0.1, -0.68) * r, INK, 0.17 * r)
		Geschmack.KNALLIG: # Zacken wie im Trickfilm
			flaeche(stern(Vector2.ZERO, 0.74 * r, 0.36 * r, 8), hell)
			punkt(Vector2.ZERO, 0.2 * r, INK)
		Geschmack.SPUKIG: # Gespenst
			z.call([0.0, -0.64, 0.4, -0.36, 0.44, 0.2, 0.46, 0.56, 0.22, 0.4, 0.0, 0.6, -0.22, 0.4, -0.46, 0.56, -0.44, 0.2, -0.4, -0.36], hell)
			punkt(Vector2(-0.16, -0.18) * r, 0.11 * r, INK)
			punkt(Vector2(0.18, -0.18) * r, 0.11 * r, INK)
		Geschmack.SCHLEIMIG: # Tropfen
			z.call([0.0, -0.7, 0.2, -0.22, 0.44, 0.18, 0.3, 0.52, 0.0, 0.64, -0.3, 0.52, -0.44, 0.18, -0.2, -0.22], hell)
			punkt(Vector2(-0.14, 0.24) * r, 0.12 * r, c)
		Geschmack.HERZHAFT: # Keule
			z.call([0.1, -0.56, 0.46, -0.4, 0.5, -0.04, 0.22, 0.2, -0.12, 0.24, -0.26, 0.04, -0.2, -0.34], hell)
			strecke(Vector2(-0.12, 0.14) * r, Vector2(-0.42, 0.44) * r, hell, 0.2 * r)
			punkt(Vector2(-0.52, 0.4) * r, 0.13 * r, hell)
			punkt(Vector2(-0.38, 0.54) * r, 0.13 * r, hell)
		Geschmack.SPRITZIG: # Zitronenscheibe
			punkt(Vector2.ZERO, 0.66 * r, hell)
			for i in 6:
				var a := TAU * i / 6.0
				flaeche(PackedVector2Array([Vector2.from_angle(a + 0.52) * 0.12 * r, Vector2.from_angle(a + 0.14) * 0.54 * r, Vector2.from_angle(a + 0.52) * 0.58 * r, Vector2.from_angle(a + 0.9) * 0.54 * r]), c.darkened(0.12))
	lage = alt

## Wie weit ein Geschmack ist: Siegel und vier Punkte, ein Punkt je Art. neu: so viele kämen mit dieser Karte dazu.
class Combo extends Control:
	var g := 0
	var hat := 0
	var neu := 0
	var rand := 0.0 # mit Täfelchen dahinter
	func _init(geschmack: int, arten: int, dazu := 0, gross := 28.0, tafel := false) -> void:
		g = geschmack
		hat = arten
		neu = dazu
		rand = 4.0 if tafel else 0.0
		custom_minimum_size = Vector2(gross * 1.12 + gross * 0.4 * 4.0 + rand * 2.5, gross + rand * 2.0)
		size_flags_vertical = SIZE_SHRINK_CENTER
		mouse_filter = MOUSE_FILTER_STOP if tafel else MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var h := size.y - rand * 2.0
		if rand > 0.0:
			var feld := Requisite.eckig(Rect2(Vector2.ONE, size - Vector2.ONE * 2.0), size.y * 0.45)
			Requisite.flaeche(feld, GOLD if hat >= 2 else Color("cdbfa8"))
			Requisite.linie(feld, INK, 2.4, true)
		Requisite.lage = Transform2D(0.0, Vector2(rand, rand))
		Requisite.siegel(Vector2(h, h) * 0.5, h * 0.5, g, hat + neu >= 2)
		for i in 4:
			var m := Vector2(h * 1.12 + h * 0.4 * (i + 0.5), h * 0.5)
			var r := h * (0.13 if i == 0 else 0.18) # der erste zählt noch nicht
			Requisite.punkt(m, r, INK)
			if i < hat:
				Requisite.punkt(m, r - 1.6, Geschmack.COLOR[g])
			elif i < hat + neu:
				Requisite.flaeche(Requisite.stern(m, r * 1.7, r * 0.85, 5), INK)
				Requisite.flaeche(Requisite.stern(m, r * 1.7 - 2.0, r * 0.85 - 1.0, 5), GOLD)
			else:
				Requisite.punkt(m, r - 1.6, PAPER)
		Requisite.lage = Transform2D.IDENTITY
		Requisite.raus(self)

## Gedruckter Schnörkel für leere Stellen
class Schnoerkel extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(96, 16)
		size_flags_vertical = SIZE_SHRINK_CENTER
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := Color("7a675c", 0.7)
		var m := size * 0.5
		Requisite.flaeche(Requisite.stern(m, 7.0, 3.0, 4), c)
		for s: float in [-1.0, 1.0]:
			var p := PackedVector2Array()
			for i in 13:
				p.append(m + Vector2(s * (12.0 + i * 2.6), sin(i * 0.52) * -4.0))
			Requisite.linie(p, c, 2.0)
			Requisite.punkt(p[12], 2.6, c)
		Requisite.raus(self)

## Runder Knopf mit gezeichnetem Zeichen. Der Text bleibt gesetzt (Übersetzung, Hinweis unter der Maus), wird aber nicht gezeigt.
class Knopf extends Button:
	var zeichen := ""
	var an := false # eingerastet, für Schalter
	var greif := 0.0 # so weit daneben zählt noch als getroffen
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
	func _has_point(p: Vector2) -> bool:
		return Rect2(Vector2.ZERO, size).grow(greif).has_point(p)
	func _get_tooltip(_p: Vector2) -> String:
		return atr(text) + (" (%s)" % tooltip_text if tooltip_text != "" else "")
	func _draw() -> void:
		var g := size.x
		Requisite.form(Requisite.oval(size * 0.5, size * 0.46, 26), GOLD if drauf or an else PAPER, 2.8, zeichen.length(), 0.14, 2.5)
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
				Requisite.flaeche(z.call([0.22, 0.42, 0.34, 0.42, 0.52, 0.26, 0.52, 0.74, 0.34, 0.58, 0.22, 0.58]), INK)
				if not aus:
					Requisite.ring(Vector2(0.52, 0.5) * g, g * 0.13, -0.9, 0.9, INK, w * 0.8)
					Requisite.ring(Vector2(0.52, 0.5) * g, g * 0.24, -0.9, 0.9, INK, w * 0.8)
			"film": # Filmrolle
				Requisite.punkt(size * 0.5, g * 0.28, INK)
				for i in 5:
					Requisite.punkt(size * 0.5 + Vector2.from_angle(TAU * i / 5 - PI * 0.5) * g * 0.165, g * 0.062, PAPER)
				Requisite.punkt(size * 0.5, g * 0.035, PAPER)
			"naeher", "weiter": # Lupe mit Plus oder Minus
				Requisite.strecke(Vector2(0.58, 0.58) * g, Vector2(0.75, 0.75) * g, INK, g * 0.11)
				Requisite.punkt(Vector2(0.44, 0.44) * g, g * 0.24, INK)
				Requisite.punkt(Vector2(0.44, 0.44) * g, g * 0.17, PAPER)
				Requisite.strecke(Vector2(0.35, 0.44) * g, Vector2(0.53, 0.44) * g, INK, w)
				if zeichen == "naeher":
					Requisite.strecke(Vector2(0.44, 0.35) * g, Vector2(0.44, 0.53) * g, INK, w)
			"pause":
				for x: float in [0.33, 0.55]:
					Requisite.flaeche(Requisite.eckig(Rect2(Vector2(x, 0.29) * g, Vector2(0.13, 0.42) * g), g * 0.03), INK)
			"regler": # Zahnrad
				for i in 8:
					Requisite.strecke(size * 0.5, size * 0.5 + Vector2.from_angle(TAU * i / 8.0) * g * 0.3, INK, g * 0.12)
				Requisite.punkt(size * 0.5, g * 0.22, INK)
				Requisite.punkt(size * 0.5, g * 0.095, GOLD if drauf or an else PAPER)
			"voll": # vier Ecken nach außen
				for a: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var e := size * 0.5 + a * g * 0.23
					Requisite.linie(PackedVector2Array([e - Vector2(a.x * g * 0.16, 0), e, e - Vector2(0, a.y * g * 0.16)]), INK, w)
			"klein": # großes Bild, kleines Fenster in der Ecke
				Requisite.linie(Requisite.eckig(Rect2(Vector2(0.24, 0.3) * g, Vector2(0.52, 0.4) * g), 2.0), INK, w * 0.8, true)
				Requisite.flaeche(Requisite.eckig(Rect2(Vector2(0.5, 0.49) * g, Vector2(0.24, 0.19) * g), 1.0), INK)
			"gross": # Pfeil aus der Ecke
				Requisite.strecke(Vector2(0.68, 0.68) * g, Vector2(0.36, 0.36) * g, INK, w)
				Requisite.flaeche(z.call([0.27, 0.27, 0.54, 0.3, 0.3, 0.54]), INK)
			"groesse": # Doppelpfeil
				Requisite.strecke(Vector2(0.35, 0.65) * g, Vector2(0.65, 0.35) * g, INK, w)
				Requisite.flaeche(z.call([0.73, 0.27, 0.7, 0.52, 0.48, 0.3]), INK)
				Requisite.flaeche(z.call([0.27, 0.73, 0.52, 0.7, 0.3, 0.48]), INK)
			"kino": # Eintrittskarte
				Requisite.lage = Transform2D(-0.3, size * 0.5)
				var karte := Requisite.eckig(Rect2(-g * 0.29, -g * 0.17, g * 0.58, g * 0.34), g * 0.06, true)
				Requisite.flaeche(karte, RED)
				Requisite.linie(karte, INK, w * 0.7, true)
				Requisite.flaeche(Requisite.stern(Vector2.ZERO, g * 0.12, g * 0.055, 5), PAPER)
				Requisite.lage = Transform2D.IDENTITY
			"nadel": # Reißzwecke, eingerastet steckt sie gerade
				Requisite.lage = Transform2D(0.0 if an else 0.6, size * 0.5)
				Requisite.strecke(Vector2(0, 0.08) * g, Vector2(0, 0.31) * g, INK, w * 0.9)
				var kopf := Requisite.eckig(Rect2(-g * 0.1, -g * 0.24, g * 0.2, g * 0.24), g * 0.03, true)
				var rand := Requisite.eckig(Rect2(-g * 0.2, -g * 0.02, g * 0.4, g * 0.11), g * 0.05, true)
				for f: PackedVector2Array in [kopf, rand]:
					Requisite.flaeche(f, RED if an else Color("b9b0a2"))
					Requisite.linie(f, INK, w * 0.7, true)
				Requisite.lage = Transform2D.IDENTITY
			"ende": # Kreuz
				Requisite.strecke(Vector2(0.33, 0.33) * g, Vector2(0.67, 0.67) * g, RED, w * 1.4)
				Requisite.strecke(Vector2(0.67, 0.33) * g, Vector2(0.33, 0.67) * g, RED, w * 1.4)
		if aus:
			Requisite.strecke(Vector2(0.24, 0.76) * g, Vector2(0.76, 0.24) * g, INK, w * 2.2)
			Requisite.strecke(Vector2(0.24, 0.76) * g, Vector2(0.76, 0.24) * g, RED, w * 1.2)
		Requisite.raus(self)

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
			Requisite.kasten(r, Color("8c2317"))
		Requisite.linie(Requisite.ecken(Rect2(Vector2.ONE * b, size - Vector2.ONE * b * 2.0)), INK, 3.0, true)
		Requisite.linie(Requisite.ecken(Rect2(Vector2.ONE * 1.5, size - Vector2.ONE * 3.0)), INK, 3.0, true)
		var k := 0
		var innen := size - Vector2.ONE * b
		var nx := maxi(2, roundi(innen.x / abstand))
		var ny := maxi(2, roundi(innen.y / abstand))
		for i in (nx + ny) * 2:
			var p := Vector2(innen.x * i / nx, 0) if i < nx else Vector2(innen.x, innen.y * (i - nx) / ny) if i < nx + ny \
				else Vector2(innen.x * (1.0 - float(i - nx - ny) / nx), innen.y) if i < nx * 2 + ny else Vector2(0, innen.y * (1.0 - float(i - nx * 2 - ny) / ny))
			p += Vector2.ONE * b * 0.5
			var an := (k + Requisite.bild / 3) % 3 != 0
			Requisite.punkt(p, b * 0.36, INK)
			Requisite.punkt(p, b * 0.27, Color("ffe27a") if an else Color("b9722c"))
			if an:
				Requisite.punkt(p - Vector2.ONE * b * 0.07, b * 0.1, Color("fffbe0"))
			k += 1
		Requisite.raus(self)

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
			Requisite.flaeche(p, RED)
			Requisite.linie(p.slice(1, p.size() - 1), INK, 4.0)
		Requisite.raus(self)

class_name Tusche
extends StyleBox
## Gezeichnete Flächen für Knöpfe, Karten und Tafeln: eine Tuschelinie, die dicker und dünner wird,
## einfarbig gefüllt, genau ein dunklerer Schatten unten rechts. Passt überall hin, wo Godot eine StyleBox nimmt.

const FORMEN: Array[String] = ["blatt", "karte", "ticket", "band", "stern", "blase"]

var form := "blatt" # blatt: runde Ecken, karte: eingezogene Ecken, ticket: gelocht, band: Schleife, stern: Knall, blase: Sprechblase
var farbe := Color("f6ebd2")
var linie := Color("1a1218")
var dick := 3.2 # Tuschelinie
var ecke := 12.0
var wackel := 1.1 # wie krumm die Hand zeichnet
var tiefe := 5.0 # Breite des Schattens unten rechts
var wurf := Vector2(3, 4) # Schlagschatten, null = keiner
var zier := 0 # 1 dünner Rahmen innen, 2 dazu Schnörkel in den Ecken
var zier_farbe := Color("1a1218", 0.55)
var zipfel := Vector2.ZERO # Spitze der Sprechblase, gemessen von der Mitte
var strich := 0 # andere Zahl, andere Hand

static func neu(form_: String, c: Color, border: Color, r: float, pad: float) -> Tusche:
	var s := Tusche.new()
	s.form = form_
	s.farbe = c
	s.linie = border
	s.ecke = r
	s.set_content_margin_all(pad)
	return s

## Dieselbe Fläche in einer anderen Farbe
func in_farbe(c: Color, border := linie) -> Tusche:
	var s: Tusche = duplicate()
	for k: String in ["form", "dick", "ecke", "wackel", "tiefe", "wurf", "zier", "zier_farbe", "zipfel", "strich"]:
		s.set(k, get(k))
	s.farbe = c
	s.linie = border
	return s

func rand_innen(x: float, y: float) -> Tusche:
	content_margin_left = x
	content_margin_right = x
	content_margin_top = y
	content_margin_bottom = y
	return self

func _get_draw_rect(rect: Rect2) -> Rect2:
	var r := rect.grow(dick + 2.0).expand(rect.end + wurf + Vector2.ONE * 2.0)
	return r if form != "blase" else r.expand(rect.get_center() + zipfel)

## Umriss im Uhrzeigersinn
func _umriss(r: Rect2) -> PackedVector2Array:
	var p := PackedVector2Array()
	var e := minf(ecke, minf(r.size.x, r.size.y) * 0.5)
	var m := r.get_center()
	match form:
		"stern":
			var n := 9 + int(r.size.x / 40.0)
			for i in n * 2:
				var a := TAU * i / (n * 2.0) - PI * 0.5
				p.append(m + Vector2(cos(a), sin(a)) * r.size * 0.5 * (1.0 if i % 2 == 0 else 0.78))
			return _dicht(p)
		"band":
			var k := minf(16.0, r.size.y * 0.42)
			return _dicht(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x - k, m.y), r.end, Vector2(r.position.x, r.end.y), Vector2(r.position.x + k, m.y)]))
	var ecken: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		var innen := ecken[i] + Vector2(1 if i in [0, 3] else -1, 1 if i < 2 else -1) * e
		var a0 := PI + i * PI * 0.5
		for k in 6:
			var w := k / 5.0
			if form == "karte": # von außen angeknabbert
				var a := a0 - PI * 0.5 - w * PI * 0.5
				p.append(ecken[i] + Vector2(cos(a), sin(a)) * e * Vector2(1, 1))
			else:
				var a := a0 + w * PI * 0.5
				p.append(innen + Vector2(cos(a), sin(a)) * e)
		if form == "ticket" and i in [1, 3]:
			var x := r.end.x if i == 1 else r.position.x
			var g := minf(9.0, r.size.y * 0.16)
			for k in 7:
				var a := (-PI * 0.5 - k * PI / 6.0) if i == 1 else (PI * 0.5 - k * PI / 6.0)
				p.append(Vector2(x, m.y) + Vector2(cos(a), sin(a)) * g)
		if form == "blase" and zipfel != Vector2.ZERO and i == _seite():
			var quer := Vector2(0, 1) if i % 2 == 1 else Vector2(1, 0)
			var fuss := Vector2(r.end.x if i == 1 else r.position.x, clampf(m.y + zipfel.y * 0.4, r.position.y + e + 9.0, maxf(r.position.y + e + 9.0, r.end.y - e - 9.0)))
			if i % 2 == 0:
				fuss = Vector2(clampf(m.x + zipfel.x * 0.4, r.position.x + e + 9.0, r.end.x - e - 9.0), r.position.y if i == 0 else r.end.y)
			var dreh := 1.0 if i < 2 else -1.0
			p.append(fuss - quer * 9.0 * dreh)
			p.append(m + zipfel)
			p.append(fuss + quer * 9.0 * dreh)
	return _dicht(p)

## 0 oben, 1 rechts, 2 unten, 3 links
func _seite() -> int:
	if absf(zipfel.x) > absf(zipfel.y) * 2.0:
		return 1 if zipfel.x > 0.0 else 3
	return 2 if zipfel.y > 0.0 else 0

## Lange Kanten unterteilen, damit die Hand unterwegs zittern kann
func _dicht(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		var l := a.distance_to(b)
		if l < 0.3:
			continue
		var n := maxi(1, int(l / 18.0))
		for k in n:
			out.append(a.lerp(b, float(k) / n))
	return out

static func _welle(x: float, s: float) -> float:
	return sin(x * 0.041 + s * 2.1) * 0.55 + sin(x * 0.093 + s * 4.7) * 0.3 + sin(x * 0.23 + s) * 0.15

func _draw(item: RID, rect: Rect2) -> void:
	if rect.size.x < 6.0 or rect.size.y < 6.0:
		return
	var p := _umriss(rect.grow(-dick * 0.5))
	var n := p.size()
	var nor := PackedVector2Array()
	var weg := PackedFloat32Array()
	var s := float(strich) + fmod(rect.size.x * 0.37 + rect.size.y * 0.71, 9.0) # jede Größe ein bisschen anders gezeichnet
	var l := 0.0
	for i in n:
		var d := (p[(i + 1) % n] - p[i - 1 if i > 0 else n - 1]).normalized()
		nor.append(Vector2(d.y, -d.x))
		weg.append(l)
		l += p[i].distance_to(p[(i + 1) % n])
	for i in n: # am Ende weich in den Anfang zurück
		var ab := smoothstep(0.0, 40.0, l - weg[i])
		p[i] += nor[i] * _welle(weg[i], s) * wackel * ab
	var licht := Vector2(0.55, 0.84)
	if wurf != Vector2.ZERO:
		_flaeche(item, p, wurf, Color(0.05, 0.02, 0.05, 0.4 * farbe.a))
	if farbe.a > 0.0:
		var hell := p
		if tiefe > 0.0 and farbe.a > 0.9:
			_flaeche(item, p, Vector2.ZERO, farbe.darkened(0.17).lerp(Color("8a4a3a"), 0.1))
			hell = PackedVector2Array()
			for i in n:
				hell.append(p[i] - licht * maxf(0.0, nor[i].dot(licht)) * tiefe * (1.0 + 0.35 * _welle(weg[i] * 1.7, s + 3.0)))
		_flaeche(item, hell, Vector2.ZERO, farbe)
	if zier > 0:
		_zier(item, rect, s)
	if linie.a > 0.0 and dick > 0.0:
		var w := PackedFloat32Array()
		for i in n:
			w.append(dick * 0.5 * (1.0 + 0.3 * _welle(weg[i] * 1.4, s + 6.0) * smoothstep(0.0, 40.0, l - weg[i]) + 0.22 * nor[i].dot(licht)))
		zug(item, p, nor, w, linie, true)

func _flaeche(item: RID, p: PackedVector2Array, um: Vector2, c: Color) -> void:
	var pts := PackedVector2Array([Vector2.ZERO])
	var idx := PackedInt32Array()
	var mitte := Vector2.ZERO
	var n := p.size()
	for i in n:
		mitte += p[i] / n
		pts.append(p[i] + um)
		idx.append_array([0, i + 1, (i + 1) % n + 1])
	pts[0] = mitte + um
	RenderingServer.canvas_item_add_triangle_array(item, idx, pts, PackedColorArray([c]))

## Pinselstrich mit wechselnder Breite und weichem Rand
static func zug(item: RID, p: PackedVector2Array, nor: PackedVector2Array, halb: PackedFloat32Array, c: Color, zu: bool) -> void:
	var pts := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var leer := Color(c, 0.0)
	var n := p.size()
	for i in n:
		for k: float in [-halb[i] - 0.5, -halb[i] + 0.5, halb[i] - 0.5, halb[i] + 0.5]:
			pts.append(p[i] + nor[i] * k)
		col.append_array([leer, c, c, leer])
		if i < n - 1 or zu:
			var a := i * 4
			var b := ((i + 1) % n) * 4
			for k in 3:
				idx.append_array([a + k, a + k + 1, b + k, a + k + 1, b + k + 1, b + k])
	RenderingServer.canvas_item_add_triangle_array(item, idx, pts, col)

## Freier Pinselstrich, an den Enden dünner. Für alles, was sich selbst zeichnet.
static func pinsel(item: RID, p: PackedVector2Array, breite: float, c: Color) -> void:
	var nor := PackedVector2Array()
	var w := PackedFloat32Array()
	var n := p.size()
	for i in n:
		var d := (p[mini(i + 1, n - 1)] - p[maxi(i - 1, 0)]).normalized()
		nor.append(Vector2(d.y, -d.x))
		w.append(breite * 0.5 * (0.35 + 0.65 * sin(PI * clampf((i + 0.5) / n, 0.0, 1.0))))
	zug(item, p, nor, w, c, false)

func _zier(item: RID, rect: Rect2, s: float) -> void:
	var r := rect.grow(-dick - 6.0)
	var e := 18.0 if zier > 1 else 0.0
	var ecken: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		var a := ecken[i]
		var b := ecken[(i + 1) % 4]
		var d := (b - a).normalized()
		var p := _dicht(PackedVector2Array([a + d * e, b - d * e])) # läuft zu, die zweite Hälfte ist der Rückweg
		p = p.slice(0, p.size() / 2 + 1)
		for k in p.size():
			p[k] += Vector2(d.y, -d.x) * _welle(k * 18.0, s + i) * 0.7
		pinsel(item, p, 1.8, zier_farbe)
		if zier > 1: # Ecke: eingezogener Bogen mit einem Punkt davor
			var q := (ecken[(i + 3) % 4] - a).normalized()
			var bogen := PackedVector2Array()
			for k in 9:
				var w := k / 8.0 * PI * 0.5
				bogen.append(a + (d * cos(w) + q * sin(w)) * e)
			pinsel(item, bogen, 3.0, zier_farbe)
			RenderingServer.canvas_item_add_circle(item, a + (d + q) * 5.0, 3.0, zier_farbe, true)

class_name Topf
extends Node2D
## Der Kessel als Ball: Bauch, Gesicht und schlackernde Gummiglieder. Nullpunkt ist die Mitte des Bauchs.

const G := 0.5
static var tafel: Texture2D
static var teile := {}
var dreh := 0.0
var laune := "froh" # froh, angst, weh, wirr, jubel, stolz
var quetsch := Vector2.ONE
var beulen := 0
var glut := 0.0 # wie heiß es unterm Kessel hergeht, 0 bis 1
var steht := false
var deckel := false
var enden: Array[Vector2] = [Vector2(-60, -30), Vector2(60, -30), Vector2(-25, 80), Vector2(25, 80)]
var wucht: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var alt := Vector2.ZERO
var t := 0.0
var blinz := 2.0
static var deckelbild: Texture2D

func _init() -> void:
	if tafel == null:
		tafel = load("res://bild/kessel.png")
		deckelbild = load("res://bild/boss-deckel.png")
		teile = JSON.parse_string(FileAccess.get_file_as_string("res://bild/teile.json")).kessel.teile

func versetzt(p: Vector2) -> void: # ohne dass die Glieder hinterherfliegen
	position = p
	alt = p

func _process(dt: float) -> void:
	if dt <= 0.0:
		return
	t += dt
	blinz -= dt
	if blinz < -0.12:
		blinz = randf_range(1.5, 4.0)
	quetsch = quetsch.lerp(Vector2.ONE, 1.0 - exp(-dt * 12.0))
	var weg := (position - alt).limit_length(60.0)
	alt = position
	for i in 4:
		var ruhe: Vector2
		if steht:
			ruhe = [Vector2(-74, 6 + 4 * sin(t * 4)), Vector2(74, 6 - 4 * sin(t * 4)), Vector2(-24, 74), Vector2(24, 74)][i]
			if laune == "jubel" and i < 2:
				ruhe = Vector2(-70 if i == 0 else 70, -62 + 14 * sin(t * 14 + i * 2))
			ruhe = ruhe.rotated(-dreh)
			ruhe = ruhe.rotated(dreh)
		else:
			ruhe = [Vector2(-82, -34), Vector2(82, -34), Vector2(-34, 78), Vector2(34, 78)][i]
			ruhe = ruhe.rotated(dreh) + Vector2(sin(t * 23 + i * 2.1), cos(t * 19 + i * 1.7)) * 12.0
		var zug := (ruhe - enden[i]) * 190.0 - wucht[i] * 13.0
		wucht[i] += zug * minf(dt, 0.02)
		enden[i] += wucht[i] * minf(dt, 0.02) - weg * 0.55
		var ab := enden[i]
		var am := _ansatz(i)
		if (ab - am).length() > 92.0:
			enden[i] = am + (ab - am).normalized() * 92.0
	queue_redraw()

func _ansatz(i: int) -> Vector2:
	return Vector2([-58, 58, -24, 24][i], [-8, -8, 34, 34][i]).rotated(dreh) * quetsch

func _teil(n: String, p: Vector2, s := 1.0, spiegel := false, dr := 0.0) -> void:
	var a: Array = teile[n]
	var m := Transform2D(dreh, quetsch, 0.0, Vector2.ZERO) * Transform2D(dr, Vector2(-s if spiegel else s, s), 0.0, p)
	draw_set_transform_matrix(m)
	draw_texture_rect_region(tafel, Rect2(-a[4] * G, -a[5] * G, a[2] * G, a[3] * G), Rect2(a[0], a[1], a[2], a[3]))

func _glied(i: int, dicke: float) -> void:
	var a := _ansatz(i)
	var e := enden[i]
	var mitte := (a + e) * 0.5
	var fehlt := maxf(0.0, 78.0 - (e - a).length()) * 0.5
	var quer := (e - a).orthogonal().normalized() * fehlt * (1.0 if i % 2 == 0 else -1.0)
	var pts := PackedVector2Array()
	for k in 13:
		var u := k / 12.0
		pts.append(a.lerp(mitte + quer, u).lerp((mitte + quer).lerp(e, u), u))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_polyline(pts, Color("dcd6c8"), dicke + 3.5, true)
	draw_polyline(pts, Color("1a1218"), dicke, true)

func _ende(i: int, n: String) -> void:
	var a := _ansatz(i)
	var e := enden[i]
	var r := (e - a).angle()
	var b: Array = teile[n]
	var m := Transform2D(r if i < 2 else (0.0 if steht else r - PI / 2), Vector2.ONE, 0.0, e)
	if i == 0:
		m = m * Transform2D(0.0, Vector2(1, -1), 0.0, Vector2.ZERO)
	draw_set_transform_matrix(m)
	draw_texture_rect_region(tafel, Rect2(-b[4] * 0.36, -b[5] * 0.36, b[2] * 0.36, b[3] * 0.36), Rect2(b[0], b[1], b[2], b[3]))

func _draw() -> void:
	for i in [2, 3]:
		_glied(i, 7.0)
		_ende(i, "schuh")
	for i in [0, 1]:
		_glied(i, 6.0)
	_teil("griff", Vector2(-66, -8))
	_teil("griff", Vector2(66, -8))
	_teil("bauch", Vector2(0, 38))
	var bild := int(t * 9.0) % 6
	var st := clampi(int(glut * 3.99), 0, 3)
	_teil("sud%d%d" % [st, bild], Vector2(0, 50))
	var schau := Vector2(5, 0).rotated(-dreh) if not steht else Vector2(3, 0)
	match laune:
		"weh":
			_teil("augeweh", Vector2(-22, -14), 0.85)
			_teil("augeweh", Vector2(22, -14), 0.85, true)
			_teil("nase", Vector2(0, 4))
			_teil("mundweh", Vector2(0, 22), 0.8)
		"jubel", "stolz":
			_teil("augefreu", Vector2(-22, -12), 0.9)
			_teil("augefreu", Vector2(22, -12), 0.9)
			_teil("nase", Vector2(0, 2))
			_teil("mundfreu" if laune == "jubel" else "mund2", Vector2(0, 12), 0.85)
		"wirr":
			for s in [-1.0, 1.0]:
				_teil("auge", Vector2(22 * s, -14), 0.95)
				_teil("pupille", Vector2(22 * s, -14) + Vector2(8, 0).rotated(t * 9.0 * s), 0.6)
			_teil("nase", Vector2(0, 5))
			_teil("mundangst", Vector2(0, 22), 0.6)
		_:
			var gr := 1.12 if laune == "angst" else 1.0
			for s in [-1.0, 1.0]:
				if blinz < 0.0:
					_teil("zu", Vector2(22 * s, -12))
				else:
					_teil("auge", Vector2(22 * s, -14), gr)
					_teil("pupille", Vector2(22 * s, -12) + schau, 0.6 if laune == "angst" else 0.95)
			_teil("nase", Vector2(0, 5))
			if laune == "angst":
				_teil("mundangst", Vector2(0, 22), 0.75)
			else:
				_teil("mund2", Vector2(0, 14), 0.8)
	if beulen > 0:
		_teil("beule", Vector2(-44, 14), 0.8)
		_teil("pflaster", Vector2(44, 18), 0.7)
	if beulen > 1:
		_teil("riss2", Vector2(-20, 24), 0.7)
		_teil("beule", Vector2(30, -34), 0.7)
	if deckel:
		draw_set_transform_matrix(Transform2D(dreh, quetsch, 0.0, Vector2.ZERO))
		draw_texture_rect(deckelbild, Rect2(-80, -152, 160, 117), false)
	for i in [0, 1]:
		_ende(i, "offen" if laune in ["jubel", "angst"] else "faust")
	draw_set_transform_matrix(Transform2D.IDENTITY)

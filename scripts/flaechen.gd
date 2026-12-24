class_name Flaechen
extends MeshInstance3D
## Angriffsflächen deiner Truppen am Boden: Beim Ausholen füllt sich die Fläche, beim Einschlag ist sie voll, blitzt einmal und ist weg.
## Reine Darstellung, die Regeln werden nur gelesen. Bisher nur im Versuch, siehe dammbruch_welt.gd.
## Farbe der Truppe mit cremefarbenem Rand. Rot bleibt den Warnungen der Bosse.

const MAX := 9 # so viele zugleich, sonst wird es ein Teppich
const NACH := 0.28 # so lange blitzt eine Fläche nach dem Einschlag
const RAND := Color("fff6d8")
enum { KREIS, FAECHER, BAHN }

class Feld:
	var form := KREIS
	var p: Vector2
	var dir := Vector2.RIGHT
	var r := 1.0 # Radius, bei der Bahn die halbe Breite
	var lang := 0.0
	var k := 0.0 # so voll
	var c: Color
	var vorrang := 0.0
	var t := 0.0 # Zeit seit dem Einschlag
	var gesehen := 0

var im := ImmediateMesh.new()
var felder := {} # Kennung -> Feld
var nach: Array[Feld] = []
var bild := 0

func _init() -> void:
	mesh = im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-5000, -5, -5000), Vector3(10000, 20, 10000))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.no_depth_test = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = World.P_FIELD
	material_override = m

func leer() -> void:
	felder.clear()
	nach.clear()
	im.clear_surfaces()

## Einmal je Bild für jede Fläche, die gerade gefüllt wird. k von 0 bis 1.
func zeig(id: int, form: int, p: Vector2, r: float, k: float, c: Color, vorrang: float, dir := Vector2.RIGHT, lang := 0.0) -> void:
	var f: Feld = felder.get(id)
	if f == null:
		f = Feld.new()
		felder[id] = f
	f.form = form
	f.p = p
	f.dir = dir
	f.r = r
	f.lang = lang
	f.k = clampf(k, 0.0, 1.0)
	f.c = c
	f.vorrang = vorrang
	f.gesehen = bild

## Der Einschlag, im selben Bild wie das Wischbild der Figur
func trifft(id: int) -> void:
	if felder.has(id):
		_schlag(felder[id])
		felder.erase(id)

func _schlag(f: Feld) -> void:
	if nach.size() >= MAX:
		return
	var n := Feld.new()
	n.form = f.form
	n.p = f.p
	n.dir = f.dir
	n.r = f.r
	n.lang = f.lang
	n.k = 1.0
	n.c = f.c
	nach.append(n)

func zeichne(delta: float) -> void:
	im.clear_surfaces()
	var da: Array[Feld] = []
	for id: int in felder.keys():
		var f: Feld = felder[id]
		if f.gesehen != bild:
			felder.erase(id)
		else:
			da.append(f)
	bild += 1
	da.sort_custom(func(a: Feld, b: Feld) -> bool: return a.vorrang > b.vorrang)
	var wahl: Array[Feld] = []
	for f in da: # was fast auf demselben Fleck liegt, zeigt nur einer
		if wahl.size() >= MAX:
			break
		if not wahl.any(func(o: Feld) -> bool: return o.form == f.form and o.p.distance_to(f.p) < 0.7 * minf(o.r, f.r) and o.dir.dot(f.dir) > 0.5):
			wahl.append(f)
	for i in range(nach.size() - 1, -1, -1):
		nach[i].t += delta
		if nach[i].t >= NACH:
			nach.remove_at(i)
	if wahl.is_empty() and nach.is_empty():
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in wahl:
		_male(f, 0.2, 0.55, 0.65 + 0.35 * f.k, 1.0)
	for f in nach:
		var q := 1.0 - f.t / NACH
		_male(f, 0.0, 0.75 * q, q, 1.0 + 0.1 * (1.0 - q))
	im.surface_end()

func _umriss(f: Feld, r: float, lang: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var a := f.dir.angle()
	match f.form:
		KREIS:
			for i in 28:
				out.append(f.p + Vector2.from_angle(i * TAU / 28) * r)
		FAECHER: # ein gutes Drittel vor der Figur
			out.append(f.p)
			for i in 13:
				out.append(f.p + Vector2.from_angle(a - 1.15 + 2.3 * i / 12.0) * r)
		BAHN: # gerade Spur mit rundem Ende
			var q := f.dir.orthogonal()
			var ende := f.p + f.dir * maxf(0.0, lang - r)
			out.append(f.p + q * r)
			for i in 11:
				out.append(ende + Vector2.from_angle(q.angle() + (PI if q.angle_to(f.dir) > 0.0 else -PI) * i / 10.0) * r)
			out.append(f.p - q * r)
	return out

func _male(f: Feld, grund: float, voll: float, rand: float, mal: float) -> void:
	var aussen := _umriss(f, f.r * mal, f.lang)
	var innen := aussen if f.k >= 1.0 else _umriss(f, f.r * f.k, f.lang) if f.form != BAHN else _umriss(f, f.r, maxf(f.r, f.lang * f.k))
	if grund > 0.0:
		_flaeche(aussen, Color(f.c, grund))
	_flaeche(innen, Color(f.c.lerp(Color.WHITE, 0.25 if f.k < 1.0 else 0.5), voll))
	var n := aussen.size()
	for i in n: # Rand, ein wenig ungleich dick wie mit dem Pinsel
		var p := aussen[i]
		var q := aussen[(i + 1) % n]
		var quer := (q - p).orthogonal().normalized() * (0.085 + 0.035 * sin(i * 1.7))
		_ecke(p + quer, Color(RAND, rand)); _ecke(q + quer, Color(RAND, rand)); _ecke(q - quer, Color(RAND, rand))
		_ecke(p + quer, Color(RAND, rand)); _ecke(q - quer, Color(RAND, rand)); _ecke(p - quer, Color(RAND, rand))

func _flaeche(p: PackedVector2Array, c: Color) -> void:
	for i in range(1, p.size() - 1):
		_ecke(p[0], c)
		_ecke(p[i], c)
		_ecke(p[i + 1], c)

func _ecke(p: Vector2, c: Color) -> void:
	im.surface_set_color(c)
	im.surface_add_vertex(Vector3(p.x, 0.03, p.y))

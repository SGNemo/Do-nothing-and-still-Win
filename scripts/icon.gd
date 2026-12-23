class_name Icon
extends Control
## Selbst gezeichnete Symbole, damit das Level-up fast ohne Text auskommt.

const COLOR := {
	"s0": Color(1.0, 0.45, 0.3), "s1": Color(1.0, 0.85, 0.25), "s2": Color(0.45, 0.7, 1.0),
	"t0": Color(0.92, 0.8, 0.55), "t1": Color(0.4, 0.95, 0.4), "t2": Color(0.45, 0.88, 1.0),
	"t3": Color(0.72, 0.74, 0.8), "t4": Color(0.45, 0.52, 1.0), "t5": Color(0.2, 0.88, 0.8),
	"t6": Color(0.78, 0.45, 1.0), "t7": Color(1.0, 0.58, 0.2),
	"f0": Color(1.0, 0.8, 0.3), "f1": Color(1.0, 0.8, 0.3), "f2": Color(1.0, 0.8, 0.3), "f3": Color(1.0, 0.8, 0.3), "f4": Color(1.0, 0.8, 0.3), "f5": Color(1.0, 0.8, 0.3),
	"kiste": Color(0.75, 0.48, 0.22),
	"kessel": Color(0.45, 0.42, 0.6)}

var kind := "s0"
var filled := true # leer = fehlt noch
var tint := Color(0.4, 1.0, 0.4) # Inhalt des Kessels

static func make(k: String, size: float, full := true) -> Icon:
	var i := Icon.new()
	i.kind = k
	i.filled = full
	i.custom_minimum_size = Vector2(size, size)
	i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i

func _p(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in range(0, a.size(), 2):
		out.append(Vector2(a[k], a[k + 1]) * size)
	return out

func _shape(a: Array, c: Color) -> void:
	var pts := _p(a)
	if filled:
		draw_colored_polygon(pts, c)
	else:
		draw_colored_polygon(pts, Color(0.09, 0.07, 0.15))
		pts.append(pts[0])
		draw_polyline(pts, Color(c, 0.75), maxf(1.5, size.x * 0.06), true)

func _dot(x: float, y: float, r: float, c: Color) -> void:
	draw_circle(Vector2(x, y) * size, r * size.x, c, true, -1.0, true)

func _draw() -> void:
	if kind[0] == "f": # Mischung: beide Zutaten ineinander, dahinter ein goldener Schein
		draw_circle(size * 0.5, size.x * 0.5, Color(1.0, 0.75, 0.2, 0.28), true, -1.0, true)
		var m: Array = Sim.MIX[int(kind[1])]
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * 0.66)
		_paint("t%d" % m[0])
		draw_set_transform(size * 0.34, 0.0, Vector2.ONE * 0.66)
		_paint("t%d" % m[1])
		return
	_paint(kind)

## Symbol einer Truppe, normal oder Mischung
static func of(k: int) -> String:
	return "t%d" % k if k < Sim.KINDS else "f%d" % (k - Sim.KNOCHEN)

func _paint(kind: String) -> void:
	var c: Color = COLOR[kind]
	var dark := Color(0.1, 0.08, 0.16)
	match kind:
		"s0": # Schwert
			_shape([0.86, 0.06, 0.94, 0.14, 0.46, 0.68, 0.32, 0.54], c)
			_shape([0.2, 0.5, 0.3, 0.42, 0.58, 0.7, 0.5, 0.8], c.darkened(0.25))
			_shape([0.28, 0.62, 0.38, 0.72, 0.16, 0.94, 0.06, 0.84], c.darkened(0.45))
		"s1": # Blitz
			_shape([0.6, 0.04, 0.16, 0.56, 0.44, 0.56, 0.34, 0.96, 0.84, 0.38, 0.54, 0.38], c)
		"s2": # Schild
			_shape([0.5, 0.05, 0.9, 0.2, 0.86, 0.6, 0.5, 0.96, 0.14, 0.6, 0.1, 0.2], c)
		"t0": # Schädel
			_dot(0.5, 0.42, 0.36, c)
			draw_rect(Rect2(Vector2(0.32, 0.65) * size, Vector2(0.36, 0.26) * size), c)
			_dot(0.36, 0.44, 0.1, dark)
			_dot(0.64, 0.44, 0.1, dark)
			for x: float in [0.44, 0.56]:
				draw_line(Vector2(x, 0.76) * size, Vector2(x, 0.91) * size, dark, size.x * 0.04)
		"t1": # Bombenschleim
			_dot(0.5, 0.62, 0.34, c)
			draw_rect(Rect2(Vector2(0.16, 0.62) * size, Vector2(0.68, 0.3) * size), c)
			draw_line(Vector2(0.5, 0.3) * size, Vector2(0.62, 0.14) * size, Color(0.6, 0.5, 0.4), size.x * 0.06)
			_dot(0.65, 0.11, 0.08, Color(1.0, 0.75, 0.2))
			_dot(0.37, 0.62, 0.07, dark)
			_dot(0.63, 0.62, 0.07, dark)
		"t2": # Irrlicht
			_dot(0.5, 0.38, 0.36, Color(c, 0.25))
			_shape([0.26, 0.42, 0.74, 0.42, 0.5, 0.96], c.darkened(0.2))
			_dot(0.5, 0.36, 0.25, c)
			_dot(0.5, 0.33, 0.12, Color.WHITE)
		"t3": # Golem
			_shape([0.2, 0.36, 0.8, 0.36, 0.74, 0.82, 0.26, 0.82], c)
			_shape([0.34, 0.1, 0.66, 0.1, 0.66, 0.36, 0.34, 0.36], c.lightened(0.15))
			_dot(0.13, 0.58, 0.13, c.darkened(0.15))
			_dot(0.87, 0.58, 0.13, c.darkened(0.15))
			_shape([0.28, 0.82, 0.46, 0.82, 0.46, 0.96, 0.28, 0.96], c.darkened(0.2))
			_shape([0.54, 0.82, 0.72, 0.82, 0.72, 0.96, 0.54, 0.96], c.darkened(0.2))
			_dot(0.43, 0.23, 0.05, Color(0.3, 1.0, 0.95))
			_dot(0.57, 0.23, 0.05, Color(0.3, 1.0, 0.95))
		"t4": # Krähe
			_shape([0.04, 0.2, 0.42, 0.42, 0.4, 0.66, 0.2, 0.56], c)
			_shape([0.96, 0.2, 0.8, 0.56, 0.6, 0.66, 0.58, 0.42], c)
			_dot(0.5, 0.52, 0.16, c.darkened(0.2))
			_dot(0.5, 0.34, 0.11, c)
			_shape([0.44, 0.38, 0.56, 0.38, 0.5, 0.52], Color(1.0, 0.8, 0.3))
			_shape([0.42, 0.62, 0.58, 0.62, 0.64, 0.88, 0.36, 0.88], c.darkened(0.3))
		"t5": # Geist
			_dot(0.5, 0.4, 0.32, c)
			_shape([0.18, 0.4, 0.82, 0.4, 0.82, 0.92, 0.66, 0.78, 0.5, 0.94, 0.34, 0.78, 0.18, 0.92], c)
			_dot(0.38, 0.42, 0.07, dark)
			_dot(0.62, 0.42, 0.07, dark)
		"t6": # Pilz
			_shape([0.38, 0.5, 0.62, 0.5, 0.66, 0.94, 0.34, 0.94], Color(0.95, 0.9, 0.84))
			_shape([0.06, 0.54, 0.14, 0.28, 0.34, 0.1, 0.66, 0.1, 0.86, 0.28, 0.94, 0.54], c)
			_dot(0.34, 0.32, 0.08, Color(1, 0.92, 1))
			_dot(0.62, 0.24, 0.07, Color(1, 0.92, 1))
			_dot(0.72, 0.43, 0.06, Color(1, 0.92, 1))
		"t7": # Feuerteufel
			_shape([0.5, 0.02, 0.7, 0.3, 0.86, 0.24, 0.88, 0.64, 0.7, 0.92, 0.3, 0.92, 0.12, 0.64, 0.16, 0.32, 0.34, 0.38], c)
			_dot(0.5, 0.68, 0.2, Color(1.0, 0.88, 0.4))
			_dot(0.38, 0.6, 0.06, dark)
			_dot(0.62, 0.6, 0.06, dark)
		"kiste":
			_shape([0.1, 0.44, 0.9, 0.44, 0.9, 0.88, 0.1, 0.88], c)
			_shape([0.14, 0.2, 0.86, 0.2, 0.92, 0.42, 0.08, 0.42], c.lightened(0.2))
			_shape([0.42, 0.36, 0.58, 0.36, 0.58, 0.58, 0.42, 0.58], tint)
		"kessel":
			_shape([0.1, 0.38, 0.9, 0.38, 0.8, 0.8, 0.62, 0.92, 0.38, 0.92, 0.2, 0.8], c)
			draw_rect(Rect2(Vector2(0.05, 0.3) * size, Vector2(0.9, 0.12) * size), c.lightened(0.2))
			draw_rect(Rect2(Vector2(0.13, 0.24) * size, Vector2(0.74, 0.08) * size), tint)
			_dot(0.35, 0.16, 0.07, tint)
			_dot(0.58, 0.1, 0.09, tint)

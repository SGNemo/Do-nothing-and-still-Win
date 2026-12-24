class_name Icon
extends Control
## Selbst gezeichnete Symbole, damit das Level-up fast ohne Text auskommt.

const COLOR := {
	"s0": Color("ff6a3c"), "s1": Color("ffc93a"), "s2": Color("4aa8ff"), "s3": Color("ff5fae"),
	"t0": Color("fff0b4"), "t1": Color("cdee2e"), "t2": Color("24e0f0"), "t3": Color("f09a44"),
	"t4": Color("3f6bff"), "t5": Color("ffbfe0"), "t6": Color("f0402c"), "t7": Color("ffd21e"),
	"t8": Color("1b8296"), "t9": Color("a9d8ff"), "t10": Color("ff4fa8"), "t11": Color("b8703a"),
	"f0": Color("ffc93a"), "f1": Color("ffc93a"), "f2": Color("ffc93a"), "f3": Color("ffc93a"), "f4": Color("ffc93a"), "f5": Color("ffc93a"),
	"f6": Color("ffc93a"), "f7": Color("ffc93a"), "f8": Color("ffc93a"), "f9": Color("ffc93a"), "f10": Color("ffc93a"), "f11": Color("ffc93a"),
	"g": Color("8fd0c0"), "p": Color("e0705a"), "m": Color("8a6be0"), # je Sorte, siehe farbe()
	"q0": Color("e07ab8"), "q1": Color("96a6be"), "q2": Color("e8703c"), "q3": Color("3fb8c8"),
	"w0": Color("d8703c"), "h0": Color("ffd46a"), "kiste": Color("c07a38"), "kessel": Color("3a3f58"), "wand": Color("b8583c")}
const INK := Color("1a1218")

static var held := {} # Bilder festhalten, sonst sind sie beim nächsten Bild wieder weg
var rim := INK
var disc := Color.TRANSPARENT # Farbfläche hinter dem Bild
var kind := "s0"
var _keep: SpriteFrames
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

## Hintergrund einer Karte. Gewürze haben die Farbe ihres Geschmacks.
static func farbe(k: String) -> Color:
	return COLOR[k] if COLOR.has(k) else Geschmack.COLOR[Sim.num(k) / 2] if k[0] == "g" else COLOR[k[0]]

func _p(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in range(0, a.size(), 2):
		out.append(Vector2(a[k], a[k + 1]) * size)
	return out

func _shape(a: Array, c: Color) -> void:
	var pts := _p(a)
	if not filled:
		c = Color(c, 0.35)
	draw_colored_polygon(pts, c)
	pts.append(pts[0])
	draw_polyline(pts, rim, maxf(1.5, size.x * 0.06), true)

func _dot(x: float, y: float, r: float, c: Color) -> void:
	draw_circle(Vector2(x, y) * size, r * size.x, c, true, -1.0, true)

func _draw() -> void:
	if disc.a > 0.0:
		draw_circle(size * 0.5, size.x * 0.5, INK, true, -1.0, true)
		draw_circle(size * 0.5, size.x * 0.5 - 3.0, disc.lightened(0.45), true, -1.0, true)
	if kind == "wand": # Ziegel im Verband
		for z in 3:
			for s in 3:
				var x := s * 0.46 - (0.23 if z % 2 else 0.0)
				var l := maxf(0.03, x)
				var r := minf(0.97, x + 0.46)
				if r - l > 0.05:
					_shape([l, 0.14 + z * 0.24, r, 0.14 + z * 0.24, r, 0.38 + z * 0.24, l, 0.38 + z * 0.24], COLOR.wand.lightened(0.12 * ((z + s) % 2)))
		return
	match kind[0]:
		"@": # Bild aus dem Kino
			if not held.has(kind):
				held[kind] = load("res://stil/kino/%s.png" % kind.substr(1))
			var tx: Texture2D = held[kind]
			var k := minf(size.x / tx.get_width(), size.y / tx.get_height())
			var sz := tx.get_size() * k
			draw_texture_rect(tx, Rect2((size - sz) * 0.5, sz), false)
		"q": # Hut einer Frage, siehe fragen.gd
			if not held.has(kind):
				held[kind] = load("res://stil/hut/frage-%s.png" % kind.substr(1))
			draw_texture_rect(held[kind], Rect2(Vector2.ZERO, size), false)
		"#": # irgendeine Figur
			_figure(kind.substr(1), "warten", 1.0)
		"g", "p", "m", "u", "r": # Gewürze, Tauschgeschäfte, Meisterkarten, Fundstücke, Relikte
			if not held.has(kind):
				held[kind] = load("res://stil/karten/%s.png" % kind)
			draw_texture_rect(held[kind], Rect2(size * 0.04, size * 0.92), false)
		"d": # Zusammenspiel: seine zwei Truppen nebeneinander
			var paar: Array = Duo.PAARE[Sim.num(kind)]
			_figure("figuren/" + World.TROOP[paar[0]], "warten", 0.64, Vector2(-0.18, -0.12))
			_figure("figuren/" + World.TROOP[paar[1]], "warten", 0.64, Vector2(0.18, 0.12))
		"t":
			_figure("figuren/" + World.TROOP[Sim.num(kind)], "warten", 0.92 if disc.a > 0.0 else 1.0)
		"a": # Geschmack
			Requisite.siegel(size * 0.5, size.x * 0.5, Sim.num(kind), filled)
			Requisite.raus(self)
		"w":
			_figure("figuren/western-wagen", "warten", 0.95)
		"h":
			_figure("figuren/krimi-laterne", "warten", 1.0)
		"f":
			_figure("figuren/" + World.TROOP[Sim.KNOCHEN + Sim.num(kind)], "warten", 1.0)
		_:
			if disc.a > 0.0:
				draw_set_transform(size * 0.2, 0.0, Vector2.ONE * 0.6)
			_paint(kind)

## Ein Standbild der Figur, so groß wie der Platz es zulässt.
func _figure(n: String, anim: String, part: float, wo := Vector2.ZERO) -> void:
	var frames := load("res://stil/%s.tres" % n) as SpriteFrames
	_keep = frames
	var tx := frames.get_frame_texture(anim, 0) as AtlasTexture
	var sz := tx.region.size
	var k := minf(size.x / sz.x, size.y / sz.y) * part
	draw_texture_rect_region(tx.atlas, Rect2((size - sz * k) * 0.5 + wo * size, sz * k), tx.region)

## Symbol einer Truppe, normal oder Mischung
static func of(k: int) -> String:
	return "t%d" % k if k < Sim.KINDS else "f%d" % (k - Sim.KNOCHEN)

func _paint(kind: String) -> void:
	var c: Color = COLOR[kind]
	match kind:
		"s0": # Schwert
			_shape([0.86, 0.06, 0.94, 0.14, 0.46, 0.68, 0.32, 0.54], c)
			_shape([0.2, 0.5, 0.3, 0.42, 0.58, 0.7, 0.5, 0.8], c.darkened(0.25))
			_shape([0.28, 0.62, 0.38, 0.72, 0.16, 0.94, 0.06, 0.84], c.darkened(0.45))
		"s1": # Blitz
			_shape([0.6, 0.04, 0.16, 0.56, 0.44, 0.56, 0.34, 0.96, 0.84, 0.38, 0.54, 0.38], c)
		"s2": # Schild
			_shape([0.5, 0.05, 0.9, 0.2, 0.86, 0.6, 0.5, 0.96, 0.14, 0.6, 0.1, 0.2], c)
		"s3": # Hitze: Flamme
			_shape([0.5, 0.04, 0.68, 0.32, 0.78, 0.26, 0.86, 0.58, 0.72, 0.88, 0.5, 0.96, 0.28, 0.88, 0.14, 0.58, 0.24, 0.36, 0.38, 0.44], c)
			_dot(0.5, 0.7, 0.15, c.lightened(0.6))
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

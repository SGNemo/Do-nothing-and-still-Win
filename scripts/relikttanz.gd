class_name Relikttanz
extends Control
## Ein Relikt wird lebendig: Dem Bild wachsen Schlaucharme, Handschuhe und Schuhe, es springt aus seinem Platz und tanzt, winkt oder verneint.
## Haltungen stehen in SZENEN, dazwischen wird übergeblendet und wie im alten Trickfilm auf 12 Bilder je Sekunde gehalten. Nimmt keine Klicks.

const R := 23.0 # halbe Größe des Bilds
const HALT := 12.0 # Bilder je Sekunde
## Je Haltung: Zeit, Ort x, Ort y, Breite, Höhe, Neigung, linke Hand, rechte Hand (vom Bauch aus, in halben Größen), linker Fuß, rechter Fuß (x in halben Größen, y über dem Boden)
const SZENEN := {
	"kauf": [
		[0.0, 0, 6, 1.25, 0.7, 0.0, Vector2(-1.2, 0.5), Vector2(1.2, 0.5), Vector2(-0.5, 0), Vector2(0.5, 0)],
		[0.10, 0, -20, 0.8, 1.3, 0.0, Vector2(-0.8, -1.5), Vector2(0.8, -1.5), Vector2(-0.3, 10), Vector2(0.3, 10)],
		[0.24, 0, -44, 1.0, 1.0, 0.0, Vector2(-1.6, -1.0), Vector2(1.6, -1.0), Vector2(-1.1, 34), Vector2(1.1, 34)],
		[0.38, 0, -12, 0.85, 1.2, 0.0, Vector2(-1.3, -1.3), Vector2(1.3, -1.3), Vector2(-0.4, 4), Vector2(0.4, 4)],
		[0.46, 0, 5, 1.3, 0.72, 0.0, Vector2(-1.6, 0.3), Vector2(1.6, 0.3), Vector2(-0.7, 0), Vector2(0.7, 0)],
		[0.62, -3, -8, 0.95, 1.06, -0.12, Vector2(-1.5, -0.7), Vector2(1.3, 0.6), Vector2(-0.3, 0), Vector2(1.5, 16)],
		[0.76, 0, 1, 1.1, 0.9, 0.0, Vector2(-1.3, 0.3), Vector2(1.3, 0.3), Vector2(-0.5, 0), Vector2(0.5, 0)],
		[0.90, 3, -8, 0.95, 1.06, 0.12, Vector2(-1.3, 0.6), Vector2(1.5, -0.7), Vector2(-1.5, 16), Vector2(0.3, 0)],
		[1.04, 0, 1, 1.1, 0.9, 0.0, Vector2(-1.3, 0.3), Vector2(1.3, 0.3), Vector2(-0.5, 0), Vector2(0.5, 0)],
		[1.18, 0, -8, 0.94, 1.08, 0.0, Vector2(-1.6, -0.9), Vector2(1.6, -0.9), Vector2(-0.6, 0), Vector2(0.6, 0)],
		[1.50, 0, -7, 0.97, 1.04, 0.0, Vector2(-1.5, -1.0), Vector2(1.5, -1.0), Vector2(-0.6, 0), Vector2(0.6, 0)],
		[1.66, 0, 6, 1.15, 0.85, 0.0, Vector2(-0.8, 0.4), Vector2(0.8, 0.4), Vector2(-0.3, 0), Vector2(0.3, 0)]],
	"winken": [
		[0.0, 0, 0, 1.0, 1.0, 0.0, Vector2(-0.5, 0.4), Vector2(0.6, 0.2), Vector2.ZERO, Vector2.ZERO],
		[0.16, 0, -3, 0.97, 1.05, 0.0, Vector2(-0.9, 0.7), Vector2(1.2, -1.0), Vector2.ZERO, Vector2.ZERO],
		[0.32, 0, -3, 1.0, 1.0, 0.0, Vector2(-0.9, 0.7), Vector2(1.7, -0.5), Vector2.ZERO, Vector2.ZERO],
		[0.48, 0, -3, 0.97, 1.05, 0.0, Vector2(-0.9, 0.7), Vector2(1.1, -1.1), Vector2.ZERO, Vector2.ZERO],
		[0.64, 0, -3, 1.0, 1.0, 0.0, Vector2(-0.9, 0.7), Vector2(1.7, -0.5), Vector2.ZERO, Vector2.ZERO],
		[0.80, 0, -3, 0.97, 1.05, 0.0, Vector2(-0.9, 0.7), Vector2(1.2, -1.0), Vector2.ZERO, Vector2.ZERO],
		[1.0, 0, 0, 1.0, 1.0, 0.0, Vector2(-0.5, 0.4), Vector2(0.6, 0.2), Vector2.ZERO, Vector2.ZERO]],
	"nein": [
		[0.0, 0, 0, 1.0, 1.0, 0.0, Vector2(-0.6, 0.4), Vector2(0.6, 0.4), Vector2.ZERO, Vector2.ZERO],
		[0.10, 0, 1, 1.05, 0.95, 0.0, Vector2(-1.5, -0.5), Vector2(1.5, -0.5), Vector2.ZERO, Vector2.ZERO],
		[0.24, -2, 1, 1.05, 0.95, 0.0, Vector2(0.3, 0.5), Vector2(-0.3, 0.3), Vector2.ZERO, Vector2.ZERO],
		[0.38, 0, 1, 1.05, 0.95, 0.0, Vector2(-1.5, 0.2), Vector2(1.5, 0.2), Vector2.ZERO, Vector2.ZERO],
		[0.52, 2, 1, 1.05, 0.95, 0.0, Vector2(0.3, 0.3), Vector2(-0.3, 0.5), Vector2.ZERO, Vector2.ZERO],
		[0.66, 0, 1, 1.05, 0.95, 0.0, Vector2(-1.5, 0.2), Vector2(1.5, 0.2), Vector2.ZERO, Vector2.ZERO],
		[0.80, 0, 0, 1.0, 1.0, 0.0, Vector2(-0.6, 0.4), Vector2(0.6, 0.4), Vector2.ZERO, Vector2.ZERO]],
	"weg": [
		[0.0, 0, -4, 0.95, 1.1, 0.0, Vector2(-0.9, 0.6), Vector2(1.2, -1.1), Vector2(-0.4, 0), Vector2(0.4, 0)],
		[0.14, 0, -4, 1.0, 1.0, 0.0, Vector2(-0.9, 0.6), Vector2(1.7, -0.6), Vector2(-0.4, 0), Vector2(0.4, 0)],
		[0.28, 0, -4, 0.95, 1.1, 0.0, Vector2(-0.9, 0.6), Vector2(1.2, -1.1), Vector2(-0.4, 0), Vector2(0.4, 0)],
		[0.42, 0, -4, 1.0, 1.0, 0.0, Vector2(-0.9, 0.6), Vector2(1.7, -0.6), Vector2(-0.4, 0), Vector2(0.4, 0)],
		[0.58, 0, 8, 1.2, 0.7, 0.0, Vector2(-0.6, 0.4), Vector2(0.6, 0.4), Vector2(-0.3, 0), Vector2(0.3, 0)]]}
const LANDET := 0.42 # da staubt es beim Kauf

var bild: Control # das Bild auf dem Platz, solange getanzt wird, ist es weg
var koerper: Icon
var folge: Array
var szene := ""
var t := 0.0
var jetzt: Array
var gross := 1.0

## knopf: der Platz, ic: das Bild darauf
static func los(knopf: Control, ic: Control, kuerzel: String, was: String) -> Relikttanz:
	for c in knopf.get_children():
		if c is Relikttanz:
			c._ende()
	var r := Relikttanz.new()
	r.bild = ic
	r.szene = was
	r.folge = SZENEN[was]
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = ic.position + ic.size * 0.5
	r.z_index = 4 if was in ["kauf", "weg"] else 1
	r.koerper = Icon.make(kuerzel, R * 2.0)
	r.koerper.size = Vector2.ONE * R * 2.0
	r.koerper.pivot_offset = Vector2.ONE * R
	r.add_child(r.koerper)
	knopf.add_child(r)
	ic.hide()
	r._stellen()
	return r

func _ende() -> void:
	if is_instance_valid(bild):
		bild.show()
	set_process(false)
	hide()
	queue_free()

func _process(delta: float) -> void:
	var alt := int(t * HALT)
	t += minf(delta, 0.05)
	if t > float(folge[-1][0]) + 0.06:
		_ende()
	elif int(t * HALT) != alt:
		_stellen()

func _stellen() -> void:
	var x := floorf(t * HALT) / HALT
	var i := 0
	while i < folge.size() - 2 and x > float(folge[i + 1][0]):
		i += 1
	var a: Array = folge[i]
	var b: Array = folge[i + 1]
	var k := clampf((x - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
	jetzt = range(a.size()).map(func(n: int) -> Variant: return lerp(a[n], b[n], k) if a[n] is Vector2 else lerpf(a[n], b[n], k))
	gross = 1.0 + 0.5 * smoothstep(0.0, 0.2, x) * (1.0 - smoothstep(1.45, 1.66, x)) if szene == "kauf" else 1.0
	koerper.scale = Vector2(jetzt[3], jetzt[4]) * gross
	koerper.rotation = jetzt[5]
	koerper.position = _mitte() - koerper.pivot_offset
	queue_redraw()

func _mitte() -> Vector2:
	return Vector2(jetzt[1], float(jetzt[2]) - (gross - 1.0) * R)

func _schlauch(a: Vector2, knick: Vector2, b: Vector2) -> void:
	var p := PackedVector2Array()
	for i in 9:
		var k := i / 8.0
		p.append(a.lerp(knick, k).lerp(knick.lerp(b, k), k))
	draw_polyline(p, Ui.INK, 4.6 * gross, true)

func _draw() -> void:
	if jetzt.is_empty():
		return
	var m := _mitte()
	var r := R * gross
	var boden := R + 9.0
	if folge[0][8] != Vector2.ZERO: # Beine
		for s in 2:
			var seite := -1.0 if s == 0 else 1.0
			var f: Vector2 = jetzt[8 + s]
			var fuss := Vector2(f.x * r, boden - f.y * gross)
			var huefte := m + Vector2(seite * r * 0.35, r * 0.7 * float(jetzt[4]))
			_schlauch(huefte, (huefte + fuss) * 0.5 + Vector2(seite * 6.0, 0), fuss)
			draw_set_transform(fuss + Vector2(seite * 4.0, 0), 0.0, Vector2(1.5, 1.0))
			draw_circle(Vector2.ZERO, 6.4 * gross, Ui.INK, true, -1.0, true)
			draw_circle(Vector2(0, -0.6), 4.4 * gross, Color("a8552e"), true, -1.0, true)
			draw_set_transform(Vector2.ZERO)
	for s in 2:
		var seite := -1.0 if s == 0 else 1.0
		var hand := m + (jetzt[6 + s] as Vector2) * r
		var schulter := m + Vector2(seite * r * 0.6, 0)
		_schlauch(schulter, (schulter + hand) * 0.5 + Vector2(seite * 5.0, 7.0), hand)
		var weg := (hand - schulter).angle()
		for durch in 2: # Handschuh: Ballen, drei Finger, Daumen
			var c := Ui.INK if durch == 0 else Color("fffdf6")
			var dick := 2.0 if durch == 0 else 0.0
			for w: float in [-0.65, 0.0, 0.65]:
				draw_circle(hand + Vector2.from_angle(weg + w) * 6.0 * gross, 3.0 * gross + dick, c, true, -1.0, true)
			draw_circle(hand, 5.0 * gross + dick, c, true, -1.0, true)
	if szene == "kauf" and t > LANDET and t < LANDET + 0.34: # Staub
		var x := (t - LANDET) / 0.34
		for i in 6:
			var seite := -1.0 if i % 2 == 0 else 1.0
			var p := Vector2(seite * (r * 0.8 + (18.0 + i * 5.0) * sqrt(x)), boden - (i / 2) * 5.0 * x)
			draw_circle(p, (8.0 - i * 0.5) * (1.0 - x * 0.8), Color(Ui.INK, 1.0 - x), true, -1.0, true)
			draw_circle(p, maxf(0.1, (8.0 - i * 0.5) * (1.0 - x * 0.8) - 2.0), Color(Ui.PAPER, 1.0 - x), true, -1.0, true)

class_name Klopfhand
extends Control
## Der Kessel klopft von innen an die Scheibe, wenn er lange auf eine Karte wartet. Die Faust trifft genau mit dem Geräusch kessel-wartet.
## Nullpunkt ist die Stelle an der Scheibe, der Arm kommt von unten.

signal klopft # jetzt muss das Geräusch loslaufen
const SCHLAEGE: Array[float] = [0.0, 0.27, 1.45, 1.72] # Sekunden im Geräusch
const VOR := 0.45 # so lange braucht die Hand bis zur Scheibe
const ENDE := 2.7
const HALT := 24.0

var t := -1.0
var nah := 0.0 # 1: Faust liegt an der Scheibe
var hoch := 0.0

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()

func los() -> void:
	t = 0.0
	show()

func weg() -> void:
	t = -1.0
	hide()

func _process(delta: float) -> void:
	if t < 0.0:
		return
	var alt := t
	t += minf(delta, 0.05)
	if alt < VOR and t >= VOR:
		klopft.emit()
	if t > VOR + ENDE:
		weg()
		return
	if int(t * HALT) == int(alt * HALT):
		return
	var x := t - VOR
	hoch = smoothstep(0.0, VOR * 0.7, t) * (1.0 - smoothstep(ENDE - 0.4, ENDE - 0.05, x))
	nah = 0.0
	for s in SCHLAEGE: # holt kurz aus, schlägt schnell zu, geht langsamer zurück
		nah = maxf(nah, smoothstep(s - 0.07, s, x) * (1.0 - smoothstep(s + 0.05, s + 0.17, x)))
	queue_redraw()

func _draw() -> void:
	var it := get_canvas_item()
	var x := t - VOR
	for s in SCHLAEGE: # Ringe und Striche auf dem Glas
		var k := (x - s) / 0.32
		if k >= 0.0 and k < 1.0:
			draw_arc(Vector2(0, -14), 58.0 + 46.0 * sqrt(k), 0.0, TAU, 40, Color(1, 1, 1, 0.75 * (1.0 - k)), 4.0 * (1.0 - k) + 1.0, true)
			for i in 9:
				var r := Vector2.from_angle(PI + PI * i / 8.0)
				var a := 62.0 + 22.0 * sqrt(k)
				var p := PackedVector2Array([r * a, r * (a + 10.0), r * (a + 20.0 * (1.0 - k) + 4.0)])
				for n in 3:
					p[n].y -= 14.0
				Tusche.pinsel(it, p, 9.0, Ui.INK)
				Tusche.pinsel(it, p, 4.5, Color("fff3b0"))
	var gross := 0.9 + 0.2 * nah
	var neig := lerpf(-0.2, 0.0, nah)
	draw_set_transform(Vector2(0, (1.0 - hoch) * 190.0 + (1.0 - nah) * 12.0), neig, Vector2.ONE * gross)
	var weiss := Color("fffdf6")
	# Arm und Stulpe
	draw_line(Vector2(4, 40), Vector2(14, 240), Color("fffdf6"), 36.0, true) # heller Rand, die Nacht dahinter ist schwarz
	draw_line(Vector2(4, 40), Vector2(14, 240), Ui.INK, 28.0, true)
	draw_line(Vector2(-3, 60), Vector2(6, 240), Color("5d5670"), 5.0, true)
	_form(Requisite.eckig(Rect2(-31, 32, 66, 25), 11.0), weiss)
	# Faust von vorn: Handrücken, vier Knöchel, Daumen quer darüber
	_form(Requisite.eckig(Rect2(-46, -40, 92, 80), 26.0), weiss)
	for i in 4:
		_form(Requisite.eckig(Rect2(-49 + i * 24.5, -52 + [5, 0, 1, 7][i], 25, 52), 11.5), weiss)
	for i in 3: # Nähte
		draw_line(Vector2(-22 + i * 22, 8), Vector2(-20 + i * 20, 24), Color(Ui.INK, 0.45), 2.5, true)
	_form(Requisite.eckig(Rect2(-52, -4, 58, 24), 12.0), weiss)
	draw_set_transform(Vector2.ZERO)

func _form(p: PackedVector2Array, c: Color) -> void:
	draw_colored_polygon(p, c)
	var zu := p.duplicate()
	zu.append(p[0])
	draw_polyline(zu, Ui.INK, 4.6, true)

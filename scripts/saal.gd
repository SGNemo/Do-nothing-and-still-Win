class_name Saal
extends Control
## Der Kinosaal um die Pause: Vorhang an beiden Seiten, vorn die Sitzreihe mit den eigenen Truppen, links der Kessel des Runs.
## Liegt hinter den Tafeln und nimmt keine Klicks an, nur der Kessel lässt sich anstupsen. Fährt beim Öffnen einmal kurz herein.

const ROT := Color("b0373f")
const FALTE := Color("862630")
const KESSEL := Vector2(196, 694) # hier steht er, die Lehnen verdecken seine Füße
const PLAETZE: Array[float] = [1120.0, 985.0, 60.0, 1215.0, 1052.0, 330.0, 925.0, 395.0]
const SPRUECHE: Array[String] = ["Kleine Pause. Ich halte die Suppe warm.", "Hol dir ruhig Popcorn. Ich laufe nicht weg.", "Keiner rührt sich. Und keiner rührt um!", "Der Film läuft erst weiter, wenn du sitzt."]
const AUS: Array[String] = ["Das war's. Der Abspann ist auch schön."] # der Run ist schon zu Ende

var topf: Kinokessel
var hops := Vector2.ZERO # Stauchung und Tempo
var blase: PanelContainer
var teile: Array[Array] = [] # was hereinfährt, und von wo

func _init(sim: Sim, faehrt: bool) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	var links := Vorhang.new()
	var rechts := Vorhang.new()
	rechts.scale.x = -1.0
	rechts.set_anchors_preset(PRESET_TOP_RIGHT)
	var oben := Schabracke.new()
	resized.connect(func() -> void: # der Vorhang reicht immer bis zum Boden
		links.scale.y = maxf(1.0, size.y / 720.0)
		rechts.scale.y = links.scale.y)
	add_child(links)
	add_child(rechts)
	add_child(oben)
	var reihe := Control.new() # Kessel, Publikum und Sitze, mittig wie im Kino
	reihe.mouse_filter = MOUSE_FILTER_IGNORE
	reihe.set_anchors_preset(PRESET_CENTER_BOTTOM) # steht immer unten, auch in hohen Fenstern
	reihe.position = Vector2(-640, -720)
	add_child(reihe)
	topf = Kinokessel.new(Meta.POTS[sim.pot].bild, 2, 1.2)
	topf.position = KESSEL
	reihe.add_child(topf)
	var platz := 0
	for k in Sim.ALL_KINDS:
		if sim.count[k] > 0 and platz < PLAETZE.size():
			var s := Kino._sprite("figuren/" + World.TROOP[k], reihe, Vector2(PLAETZE[platz], 706), 0.72, "warten")
			s.frame = (k * 5) % 12
			s.flip_h = PLAETZE[platz] > 640.0
			platz += 1
	var sitze := TextureRect.new()
	sitze.texture = load("res://stil/kino/sitze.png")
	sitze.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sitze.position = Vector2(-1280.0 / 6.0, 606)
	sitze.size = Vector2(5120.0 / 3.0, 160)
	sitze.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sitze.mouse_filter = MOUSE_FILTER_IGNORE
	reihe.add_child(sitze)
	var knopf := Control.new()
	knopf.position = KESSEL + Vector2(-60, -145)
	knopf.size = Vector2(120, 140)
	knopf.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			hops.y = 3.4
			sagt(SPRUECHE if not sim.over else AUS))
	reihe.add_child(knopf)
	blase = PanelContainer.new()
	blase.custom_minimum_size = Vector2(230, 60)
	blase.position = Vector2(92, 492)
	blase.grow_vertical = GROW_DIRECTION_BEGIN
	blase.mouse_filter = MOUSE_FILTER_IGNORE
	var luft := Ui.box(Color("fffaf0"), Ui.INK, 22, 12, "blase")
	luft.zipfel = Vector2(0, 82)
	blase.add_theme_stylebox_override("panel", luft)
	reihe.add_child(blase)
	sagt(SPRUECHE if not sim.over else AUS)
	teile = [[links, Vector2(-190, 0)], [rechts, Vector2(-190, 0)], [oben, Vector2(0, -80)], [reihe, Vector2(0, 170)]]
	if faehrt:
		for t in teile: # vom ersten Bild an draußen, sonst blitzt der Saal kurz auf
			t[0].offset_transform_enabled = true
			t[0].offset_transform_position = t[1]
		_fahrt.call_deferred()

func sagt(was: Array[String]) -> void:
	var alt: String = blase.get_child(0).text if blase.get_child_count() > 0 else ""
	var wahl := was.filter(func(s: String) -> bool: return s != alt)
	if wahl.is_empty():
		return
	Ui.clear(blase)
	Ui.block(blase, wahl[randi() % wahl.size()], 16, Ui.INK, 206).vertical_alignment = VERTICAL_ALIGNMENT_CENTER

## Vorhang von den Seiten, Sitze von unten. Hält nichts auf, die Tafel ist sofort bedienbar.
func _fahrt() -> void:
	for t in teile:
		create_tween().tween_property(t[0], "offset_transform_position", Vector2.ZERO, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

## Und wieder hinaus, wenn der Film weiterläuft
func raus() -> void:
	for t in teile:
		t[0].offset_transform_enabled = true
		create_tween().tween_property(t[0], "offset_transform_position", t[1] * 1.15, 0.24).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)

## Hierum schließt sich die Blende auf dem Weg ins Kino
func topf_mitte() -> Vector2:
	return topf.get_global_transform_with_canvas() * Vector2(0, -60)

func _process(delta: float) -> void:
	var d := minf(delta, 0.033)
	topf.lauf(d)
	hops.y += (-hops.x * 340.0 - hops.y * 11.0) * d
	hops.x += hops.y * d
	topf.scale = Vector2(1.0 - hops.x * 0.6, 1.0 + hops.x)
	topf.position.y = KESSEL.y - maxf(0.0, hops.x) * 60.0

## Eine Bahn Samt, mit goldener Schnur gerafft
class Vorhang extends Control:
	const RAND: Array[Vector2] = [Vector2(172, 0), Vector2(166, 120), Vector2(146, 250), Vector2(112, 372), Vector2(100, 420), Vector2(112, 470), Vector2(124, 600), Vector2(130, 740)]
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		size = Vector2(180, 740)
	func _innen(teil: float) -> PackedVector2Array: # eine Falte, von oben nach unten
		var p := PackedVector2Array()
		for r in RAND:
			p.append(Vector2(-30.0 + (r.x + 30.0) * teil, r.y))
		return p
	func _draw() -> void:
		var it := get_canvas_item()
		var kante := _innen(1.0)
		var flaeche := kante.duplicate()
		flaeche.append(Vector2(-30, 740))
		flaeche.append(Vector2(-30, 0))
		draw_colored_polygon(flaeche, ROT)
		for i in 5:
			Tusche.pinsel(it, _innen(0.3 + i * 0.145), 8.0, FALTE)
		Tusche.pinsel(it, kante, 5.0, Ui.INK)
		var band := PackedVector2Array([Vector2(-30, 398), Vector2(108, 408), Vector2(108, 432), Vector2(-30, 428)])
		draw_colored_polygon(band, Color("e8ae35"))
		band.append(band[0])
		draw_polyline(band, Ui.INK, 4.0, true)

## Volants am oberen Rand
class Schabracke extends Control:
	const BOGEN := 116.0
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		set_anchors_preset(PRESET_TOP_WIDE)
		resized.connect(queue_redraw)
	func _draw() -> void:
		var it := get_canvas_item()
		var n := ceili(size.x / BOGEN)
		var b := size.x / n
		for i in n:
			var p := PackedVector2Array([Vector2(i * b, -40)])
			for k in 9:
				p.append(Vector2(i * b + b * k / 8.0, 16.0 + sin(PI * k / 8.0) * 26.0))
			p.append(Vector2((i + 1) * b, -40))
			draw_colored_polygon(p, ROT if i % 2 == 0 else ROT.darkened(0.06))
			Tusche.pinsel(it, PackedVector2Array([Vector2((i + 0.5) * b, -4), Vector2((i + 0.5) * b, 36)]), 5.0, FALTE)
			Tusche.pinsel(it, p.slice(1, 10), 4.0, Ui.INK)

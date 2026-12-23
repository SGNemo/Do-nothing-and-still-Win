class_name Film
extends Control
## Kinofilter: liegt über dem ganzen Bild und lässt es wie eine alte Filmrolle aussehen.
## Läuft wie ein Projektor mit zwölf Bildern je Sekunde, dazwischen wird nichts neu berechnet.

static var an := true # Einstellung, gilt für Spiel und Kino
const KORN := preload("res://stil/film/korn.png")
const STAUB := preload("res://stil/film/staub.png")

var kraft := 1.0
var wackeln := Vector2.ZERO # so weit springt das Filmbild gerade, in Bildhöhen
var iris := 9.0
var blende: Tween
var mat := ShaderMaterial.new()
var glas := ColorRect.new()
var takt := 0.0
var fusseln: Array[Array] = [] # Bild, Ort, Größe, Drehung, Farbe, noch so viele Filmbilder
var kratzer := 0.0 # Restzeit
var kratzer_x := 0.0
var pause := 5.0
var ruck := 0.0

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	glas.set_anchors_preset(Control.PRESET_FULL_RECT)
	glas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glas.show_behind_parent = true
	mat.shader = preload("res://stil/shader/film.gdshader")
	mat.set_shader_parameter("korn", KORN)
	glas.material = mat
	add_child(glas)

## Irisblende geht auf, wie am Anfang alter Trickfilme.
func auf(mitte: Vector2) -> void:
	if not an:
		return
	mat.set_shader_parameter("iris_mitte", mitte / size)
	if blende != null:
		blende.kill()
	iris = 0.0
	mat.set_shader_parameter("iris", 0.0)
	blende = create_tween()
	blende.tween_property(self, "iris", 0.2, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	blende.tween_interval(0.35)
	blende.tween_property(self, "iris", 1.3, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	blende.tween_property(self, "iris", 9.0, 0.0)

## Irisblende schließt sich bis auf ein Guckloch, wie am Schluss alter Trickfilme, und bleibt so stehen.
func zu(mitte: Vector2, rest: float, warten: float, dauer: float) -> void:
	if not an:
		return
	mat.set_shader_parameter("iris_mitte", mitte / size)
	if blende != null:
		blende.kill()
	iris = 1.3
	blende = create_tween()
	blende.tween_interval(warten)
	blende.tween_property(self, "iris", rest * 0.85, dauer * 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	blende.tween_property(self, "iris", rest, dauer * 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Blende sofort ganz öffnen, weil es losgeht.
func offen() -> void:
	if blende != null and blende.is_valid():
		blende.kill()
		blende = create_tween()
		blende.tween_property(self, "iris", 1.3, 0.35)
		blende.tween_property(self, "iris", 9.0, 0.0)

func lauf(delta: float) -> void:
	visible = an
	if not an:
		wackeln = Vector2.ZERO
		return
	if blende != null and blende.is_valid():
		mat.set_shader_parameter("iris", iris)
	takt += delta
	pause -= delta
	kratzer -= delta
	if takt < 1.0 / 12.0:
		return
	takt = fmod(takt, 1.0 / 12.0)
	if pause <= 0.0: # ab und zu ein Kratzer, dabei ruckt der Film
		pause = randf_range(9.0, 16.0)
		kratzer = randf_range(0.5, 1.1)
		kratzer_x = randf_range(0.08, 0.92)
		ruck = 1.0
	ruck *= 0.45
	wackeln = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 0.0011 * kraft + Vector2(0, ruck * 0.012)
	mat.set_shader_parameter("bild", size * get_viewport().get_screen_transform().get_scale())
	mat.set_shader_parameter("sprung", Vector2(randf(), randf()))
	mat.set_shader_parameter("ruck", wackeln)
	mat.set_shader_parameter("hell", randf_range(-1.0, 1.0) + ruck)
	mat.set_shader_parameter("kraft", kraft)
	for i in range(fusseln.size() - 1, -1, -1):
		fusseln[i][5] -= 1
		if fusseln[i][5] <= 0:
			fusseln.remove_at(i)
		else:
			fusseln[i][1] += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * size.y * 0.004
	if fusseln.size() < 5 and randf() < 0.5 * kraft:
		var haar := randf() < 0.3
		var dunkel := randf() < 0.55
		fusseln.append([randi_range(0, 3) if haar else randi_range(4, 7), Vector2(randf(), randf()) * size,
			size.y * (randf_range(0.05, 0.11) if haar else randf_range(0.02, 0.05)), randf() * TAU,
			Color(0.07, 0.05, 0.06, 0.8) if dunkel else Color(1.0, 0.96, 0.86, 0.75), randi_range(1, 2) if not haar else randi_range(1, 5)])
	queue_redraw()

func _draw() -> void:
	for f in fusseln:
		draw_set_transform(f[1], f[3])
		draw_texture_rect_region(STAUB, Rect2(-f[2] * 0.5, -f[2] * 0.5, f[2], f[2]), Rect2(f[0] * 64, 0, 64, 64), f[4])
	draw_set_transform(Vector2.ZERO)
	if kratzer > 0.0: # senkrechter Kratzer, zittert und reißt ab
		kratzer_x += randf_range(-0.002, 0.002)
		var y := randf_range(-0.2, 0.2) * size.y
		while y < size.y:
			var l := randf_range(0.15, 0.5) * size.y
			var x := (kratzer_x + randf_range(-0.0006, 0.0006)) * size.x
			draw_line(Vector2(x, y), Vector2(x + 1.0, y + l), Color(1.0, 0.95, 0.82, randf_range(0.25, 0.6)), size.y * 0.0022)
			y += l + randf_range(0.0, 0.12) * size.y

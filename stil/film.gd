class_name Film
extends Control
## Kinofilter: liegt über dem ganzen Bild und lässt es wie eine alte Filmrolle aussehen.
## Läuft wie ein Projektor mit zwölf Bildern je Sekunde. Alles steckt in einem Durchgang (stil/shader/film.gdshader), im Spielfeld
## auch das Entfärben. Je voller das Bild, desto ruhiger der Film (voll), die Anzeigen liegen darüber und bleiben scharf.

const RAND: Array[float] = [0.0, 0.6, 1.0, 1.3] # Rand, Lampe, Flackern
const KORNIG: Array[float] = [0.0, 0.55, 0.9, 1.6]
const SCHIMMER: Array[float] = [0.0, 0.5, 0.95, 1.6]
const SAEUME: Array[float] = [0.0, 1.2, 2.4, 4.5]
const KNALL: Array[float] = [0.0, 0.3, 0.55, 0.9]
const ZITTERN: Array[float] = [0.0, 0.55, 1.0, 1.5]
const WACKELN: Array[float] = [0.0, 0.5, 1.0, 1.6]
const ZEICHNUNGEN := 7.5 # so oft je Sekunde werden die Umrisse neu gezeichnet
static var staerke := 2 # Einstellung, gilt für Spiel und Kino: 0 aus bis 3 stark
static var ruhig := false # Einstellung: Bild und Umrisse stehen still, die Kamera wackelt nicht
static var takt_zeit := 0.0
const KORN := preload("res://stil/film/korn.png")
const STAUB := preload("res://stil/film/staub.png")

var kraft := 1.0
var spielfeld := false # im Spiel: mit Schimmer, Säumen, Farbgebung und Entfärben. Im Kino stehen Texte unter dem Filter, dort ohne
var grau := false # es ist noch nicht alles bunt, der Filter muss laufen, auch wenn der Film aus ist
var voll := 0.0 # 0: leeres Bild, 1: volle Horde
var klein := false # kleines Fenster
var marken := 0 # Überblendzeichen oben rechts, noch so viele Filmbilder
var wackeln := Vector2.ZERO # so weit springt das Filmbild gerade, in Bildhöhen
var iris := 9.0
var blende: Tween
var zieht_mit := Callable() # wo das Guckloch gerade hingehört, solange es sich schließt
var mat := ShaderMaterial.new()
var glas := ColorRect.new()
var takt := 0.0
var fusseln: Array[Array] = [] # Bild, Ort, Größe, Drehung, Farbe, noch so viele Filmbilder
var kratzer := 0.0 # Restzeit
var kratzer_x := 0.0
var pause := 5.0
var ruck := 0.0
var schwimmen := 0.0

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	glas.set_anchors_preset(Control.PRESET_FULL_RECT)
	glas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glas.show_behind_parent = true
	mat.shader = preload("res://stil/shader/film.gdshader")
	mat.set_shader_parameter("korn", KORN)
	mat.set_shader_parameter("radius", 1000.0) # nichts entfärben, im Spielfeld stellt World das um
	glas.material = mat
	add_child(glas)

## Irisblende geht auf, wie am Anfang alter Trickfilme.
func auf(mitte: Vector2) -> void:
	zieht_mit = Callable()
	if staerke == 0:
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

## Irisblende schließt sich bis auf ein Guckloch, wie am Schluss alter Trickfilme, und bleibt so stehen. `mitte` gibt die Stelle im Bild, das Guckloch bleibt ihr auf den Fersen, auch wenn die Kamera noch fährt.
func zu(mitte: Callable, rest: float, warten: float, dauer: float) -> void:
	if staerke == 0:
		return
	zieht_mit = mitte
	if blende != null:
		blende.kill()
	iris = 1.3
	blende = create_tween()
	blende.tween_interval(warten)
	blende.tween_property(self, "iris", rest * 0.85, dauer * 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	blende.tween_property(self, "iris", rest, dauer * 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Das Licht fällt auf eine Stelle, ringsum wird es dunkler. Der Kessel behält sein eigenes. ort, topf: Anteil am Bild, r und topf_r: Radius in Bildhöhen, stark: 0 bis 1.
func scheinwerfer(ort: Vector2, topf: Vector2, r: float, topf_r: float, stark: float) -> void:
	mat.set_shader_parameter("spot", Vector4(ort.x, ort.y, r, stark))
	mat.set_shader_parameter("spot_topf", Vector3(topf.x, topf.y, topf_r))

## Blende sofort ganz öffnen, weil es losgeht.
func offen() -> void:
	zieht_mit = Callable()
	if blende != null and blende.is_valid():
		blende.kill()
		blende = create_tween()
		blende.tween_property(self, "iris", 1.3, 0.35)
		blende.tween_property(self, "iris", 9.0, 0.0)

## Zwei kurze Punkte oben rechts (zwischen Tafel und Knöpfen, sonst liegen sie unter den Fundstücken), wie sie dem Vorführer den Rollenwechsel ankündigen. Hier heißt das: Gleich kommt ein Boss.
func rollenwechsel() -> void:
	marken = 28

func lauf(delta: float) -> void:
	var an := staerke > 0
	visible = an or grau
	mat.set_shader_parameter("an", 1.0 if an else 0.0)
	takt_zeit = fmod(takt_zeit + delta * ZEICHNUNGEN, 4096.0)
	if spielfeld and is_visible_in_tree() or not an:
		RenderingServer.global_shader_parameter_set("film_takt", takt_zeit)
		RenderingServer.global_shader_parameter_set("film_zittern", (0.0 if ruhig else ZITTERN[staerke]) * (1.0 - 0.5 * voll) * (0.5 if klein else 1.0))
	if not an:
		wackeln = Vector2.ZERO
		if not fusseln.is_empty() or kratzer > 0.0:
			fusseln.clear()
			kratzer = 0.0
			queue_redraw()
		return
	if zieht_mit.is_valid():
		mat.set_shader_parameter("iris_mitte", zieht_mit.call() / size)
	if blende != null and blende.is_valid():
		mat.set_shader_parameter("iris", iris)
	takt += delta
	pause -= delta
	kratzer -= delta
	if takt < 1.0 / 12.0:
		return
	takt = fmod(takt, 1.0 / 12.0)
	var ruhe := (1.0 - 0.6 * voll) * (0.6 if klein else 1.0) # in vollem oder kleinem Bild stört Unruhe zuerst
	if pause <= 0.0: # ab und zu ein Kratzer, dabei ruckt der Film
		pause = randf_range(9.0, 16.0) / maxf(0.4, WACKELN[staerke] * ruhe)
		kratzer = randf_range(0.5, 1.1)
		kratzer_x = randf_range(0.08, 0.92)
		ruck = ruhe
	ruck *= 0.45
	marken = maxi(0, marken - 1)
	schwimmen += 1.0 / 12.0
	var stand := Vector2(sin(schwimmen * 1.9), sin(schwimmen * 2.7 + 1.0)) * 0.0007 # das Filmbild schwimmt langsam in der Bühne
	wackeln = ((Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 0.0009 + stand) * kraft * ruhe + Vector2(0, ruck * 0.012)) * (0.0 if ruhig else WACKELN[staerke])
	mat.set_shader_parameter("bild", size * get_viewport().get_screen_transform().get_scale())
	mat.set_shader_parameter("sprung", Vector2(randf(), randf()))
	mat.set_shader_parameter("ruck", wackeln)
	mat.set_shader_parameter("hell", (randf_range(-1.0, 1.0) + ruck) * ruhe * (0.25 if ruhig else 1.0))
	mat.set_shader_parameter("kraft", kraft * RAND[staerke])
	mat.set_shader_parameter("koernig", kraft * KORNIG[staerke] * ruhe)
	mat.set_shader_parameter("schimmer", SCHIMMER[staerke] * (1.0 - 0.35 * voll) if spielfeld else 0.0)
	mat.set_shader_parameter("saeume", SAEUME[staerke] if spielfeld and not klein else 0.0)
	mat.set_shader_parameter("knall", KNALL[staerke] if spielfeld else 0.0)
	for i in range(fusseln.size() - 1, -1, -1):
		fusseln[i][5] -= 1
		if fusseln[i][5] <= 0:
			fusseln.remove_at(i)
		else:
			fusseln[i][1] += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * size.y * 0.004
	if fusseln.size() < 5 and randf() < 0.5 * kraft * KORNIG[staerke] * ruhe:
		var haar := randf() < 0.3
		var dunkel := randf() < 0.55
		fusseln.append([randi_range(0, 3) if haar else randi_range(4, 7), Vector2(randf(), randf()) * size,
			size.y * (randf_range(0.05, 0.11) if haar else randf_range(0.02, 0.05)), randf() * TAU,
			Color(0.07, 0.05, 0.06, 0.8) if dunkel else Color(0.97, 0.96, 0.92, 0.75), randi_range(1, 2) if not haar else randi_range(1, 5)])
	queue_redraw()

func _draw() -> void:
	for f in fusseln:
		draw_set_transform(f[1], f[3])
		draw_texture_rect_region(STAUB, Rect2(-f[2] * 0.5, -f[2] * 0.5, f[2], f[2]), Rect2(f[0] * 64, 0, 64, 64), f[4])
	draw_set_transform(Vector2.ZERO)
	if marken > 23 or (marken > 0 and marken < 6): # zweimal kurz
		draw_set_transform(size * Vector2(0.715, 0.075), 0.12, Vector2(1.0, 0.82))
		draw_circle(Vector2.ZERO, size.y * 0.019, Color(0.05, 0.04, 0.05, 0.9))
		draw_circle(Vector2.ZERO, size.y * 0.0145, Color(1.0, 0.95, 0.8, 0.95))
		draw_set_transform(Vector2.ZERO)
	if kratzer > 0.0: # senkrechter Kratzer, zittert und reißt ab
		kratzer_x += randf_range(-0.002, 0.002)
		var y := randf_range(-0.2, 0.2) * size.y
		while y < size.y:
			var l := randf_range(0.15, 0.5) * size.y
			var x := (kratzer_x + randf_range(-0.0006, 0.0006)) * size.x
			draw_line(Vector2(x, y), Vector2(x + 1.0, y + l), Color(0.97, 0.95, 0.9, randf_range(0.25, 0.6) * (1.0 - 0.4 * voll)), size.y * 0.0022)
			y += l + randf_range(0.0, 0.12) * size.y

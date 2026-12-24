class_name Blende
extends CanvasLayer
## Szenenwechsel wie im alten Trickfilm: Die Iris schließt sich, auf Wunsch kommt eine Titelkarte, dann geht sie wieder auf.
## Ein Klick oder eine Taste kürzt die Titelkarte ab. Solange `haelt` gilt, soll die Spielzeit stehen.

signal oeffnet # im Dunkeln ist alles fertig, jetzt geht das Bild auf

const ZU := 0.46 # zu und auf ist dieselbe Bewegung: sanft los, sanft an, ohne Halt dazwischen
const AUF := 0.46
const DUNKEL := 0.08
const KARTE := 1.5
const KARTE_BILD := 2.1 # mit Bild daneben

var haelt := false
var laeuft := false
var zeigt := false # die Titelkarte steht und lässt sich wegklicken
var flaeche := ColorRect.new()
var stoff := ShaderMaterial.new()
var karte := PanelContainer.new()
var titel: Label
var unter: Label
var reihe: HBoxContainer
var bild: Control # steht für diesen einen Wechsel neben dem Text
var tween: Tween
var t := 0.0

var auf := Vector2.INF # hier geht das Bild das nächste Mal auf

func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS # schließt sich auch über der Pause
	stoff.shader = load("res://scripts/blende.gdshader")
	flaeche.material = stoff
	flaeche.set_anchors_preset(Control.PRESET_FULL_RECT)
	flaeche.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_weiter())
	add_child(flaeche)
	karte.theme = Ui.theme()
	karte.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	karte.grow_horizontal = Control.GROW_DIRECTION_BOTH
	karte.grow_vertical = Control.GROW_DIRECTION_BOTH
	karte.custom_minimum_size = Vector2(760, 290)
	karte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := Ui.box(Color("1d161b"), Color("1d161b"), 20, 44)
	s.wurf = Vector2.ZERO
	s.tiefe = 0.0
	s.zier = 2
	s.zier_farbe = Color("f0e2bf")
	karte.add_theme_stylebox_override("panel", s)
	karte.offset_transform_enabled = true
	karte.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	add_child(karte)
	karte.hide()
	reihe = Ui.line(karte, 24)
	reihe.alignment = BoxContainer.ALIGNMENT_CENTER
	var v := Ui.rows(reihe, 10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	titel = Ui.block(v, "", 54, Color("f6ebd2"), 640)
	titel.add_theme_font_override("font", Ui.LOBSTER)
	unter = Ui.block(v, "", 22, Ui.GOLD, 640)
	hide()
	set_process(false)

## Schließt um `mitte` (Bildpunkte), ruft im Dunkeln `danach` auf und öffnet um die Bildmitte (oder um `auf`, wenn `danach` das setzt).
func wechsel(mitte: Vector2, danach: Callable, text := "", drunter := "", mit: Control = null) -> void:
	if laeuft:
		return
	_an()
	if bild != null:
		bild.queue_free()
	bild = mit
	if bild != null:
		reihe.add_child(bild)
	for l: Label in [titel, unter]:
		l.custom_minimum_size.x = 640.0 if bild == null else 440.0
	haelt = true
	auf = Vector2.INF
	stoff.set_shader_parameter("mitte", mitte)
	var weit := _weit(mitte)
	_radius(weit)
	tween.tween_method(_radius, weit, 0.0, ZU).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		_radius(-10.0)
		danach.call())
	if text != "":
		tween.tween_callback(_zeig_karte.bind(text, drunter))
		tween.tween_interval(KARTE if bild == null else KARTE_BILD)
	else:
		tween.tween_interval(DUNKEL)
	tween.tween_callback(oeffnen)

## Nur das Öffnen, für Stellen, an denen es schon dunkel sein soll
func oeffnen() -> void:
	var weg := karte.visible
	_an()
	_radius(-10.0)
	if weg: # die Karte blendet aus, erst dann kommt das Bild
		zeigt = false
		tween.tween_property(karte, "modulate:a", 0.0, Kulisse.SCHLEIER)
	tween.tween_callback(_auf)

func _auf() -> void:
	oeffnet.emit()
	_an()
	karte.hide()
	haelt = false
	flaeche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m: Vector2 = auf if auf != Vector2.INF else get_viewport().get_visible_rect().size * 0.5
	auf = Vector2.INF
	stoff.set_shader_parameter("mitte", m)
	tween.tween_method(_radius, 0.0, _weit(m), AUF).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		laeuft = false
		hide()
		set_process(false))

func _an() -> void:
	laeuft = true
	show()
	set_process(true)
	flaeche.mouse_filter = Control.MOUSE_FILTER_STOP
	stoff.set_shader_parameter("groesse", get_viewport().get_visible_rect().size)
	if tween != null:
		tween.kill()
	tween = create_tween()

func _weit(m: Vector2) -> float:
	return (m.max(get_viewport().get_visible_rect().size - m)).length() + 60.0

func _radius(r: float) -> void:
	stoff.set_shader_parameter("radius", r)

func _zeig_karte(text: String, drunter: String) -> void:
	titel.text = text
	unter.text = drunter
	unter.visible = drunter != ""
	karte.offset_transform_scale = Vector2.ONE * minf(1.0, get_viewport().get_visible_rect().size.x / 860.0) # kleines Fenster
	karte.show()
	zeigt = true
	Kulisse.sanft(karte, true)

func _weiter() -> void:
	if haelt and zeigt:
		oeffnen()

func _unhandled_key_input(e: InputEvent) -> void:
	if laeuft and haelt and e.is_pressed():
		get_viewport().set_input_as_handled()
		_weiter()

func _process(delta: float) -> void:
	t += delta
	var bild := 0.0 if Film.ruhig else floorf(t * 12.0)
	stoff.set_shader_parameter("bild", bild)
	stoff.set_shader_parameter("groesse", get_viewport().get_visible_rect().size)
	if karte.visible: # der Bildstand alter Projektoren wackelt
		karte.offset_transform_position = Vector2(sin(bild * 7.3), cos(bild * 5.1)) * 1.2

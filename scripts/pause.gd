class_name Pause
extends CanvasLayer
## Pausenmenü im Kampf und das Einstellungsfenster, das auch das Kino benutzt. Solange im Kampf etwas offen ist, steht der ganze
## Baum still (get_tree().paused in main.gd), nur hier, im Ton und bei der Tastatur läuft es weiter.

signal weiter # zurück in den Kampf
signal kino # der Run wartet, siehe Main.to_kino
signal beenden # Run beenden, Ruhm mitnehmen
signal zugemacht # Einstellungen verlassen, bitte sichern

var seite := "" # pause, run, frage, einstellungen oder leer
var im_kampf := false
var sim: Sim
var hud: Hud
var lies: Callable
var setz: Callable
var root := Control.new()
var saal: Saal
var film := Film.new() # derselbe Kinofilter wie überall
var halter := Control.new() # der Inhalt, wird je Seite neu gebaut
var tafel: Control
var geht: Tween # der Abgang läuft noch
var schleier := ColorRect.new()
var erster: Control # hier beginnt die Tastatur

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	root.theme = Ui.theme()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	schleier.color = Color(0.08, 0.06, 0.08, 0.66)
	root.add_child(schleier)
	schleier.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	schleier.gui_input.connect(func(e: InputEvent) -> void: # ein Klick daneben geht einen Schritt zurück
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			zurueck())
	halter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(halter)
	halter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	film.kraft = 0.75
	root.add_child(film)
	hide()

func _process(delta: float) -> void:
	if visible:
		film.lauf(delta)

func offen() -> bool:
	return seite != ""

## Im Kampf: das Pausenmenü
func pause(s: Sim) -> void:
	sim = s
	im_kampf = true
	MeinRun.zuletzt = ""
	_zeig("pause")

## Im Kino: gleich die Einstellungen
func einstellungen() -> void:
	im_kampf = false
	_zeig("einstellungen")

## gleich: ohne Abgang, etwa im Dunkeln der Blende
func zu(gleich := false) -> void:
	if seite == "einstellungen":
		zugemacht.emit()
	if seite == "":
		return
	seite = ""
	erster = null
	Kulisse.tot(root) # der Kampf darunter ist sofort wieder bedienbar, hier geht nur noch das Bild
	if gleich or tafel == null:
		_weg()
		return
	Kulisse.hoch(tafel)
	if saal != null:
		saal.raus()
	geht = root.create_tween()
	geht.tween_property(schleier, "modulate:a", 0.0, Kulisse.SCHLEIER).set_delay(0.06)
	geht.tween_interval(0.1)
	geht.tween_callback(_weg)

func _weg() -> void:
	Ui.clear(halter)
	tafel = null
	_saal(false)
	hide()

## Einen Schritt zurück, auch für Esc
func zurueck() -> void:
	match seite:
		"pause":
			weiter.emit()
		"frage", "run":
			_zeig("pause")
		"einstellungen":
			if im_kampf:
				zugemacht.emit()
				_zeig("pause")
			else:
				zu()

## Nach einem Sprachwechsel
func neu() -> void:
	if offen():
		_zeig(seite, false)

## Im Kampf sitzt man in der Pause im Kino. Bleibt stehen, solange man zwischen den Seiten blättert.
func _saal(an: bool, faehrt := true) -> void:
	if saal != null and (not an or not faehrt):
		root.remove_child(saal)
		saal.queue_free()
		saal = null
	if an and saal == null:
		saal = Saal.new(sim, faehrt)
		root.add_child(saal)
		root.move_child(saal, halter.get_index())

func _zeig(was: String, springt := true) -> void:
	var frisch := seite == ""
	if geht != null:
		geht.kill()
		geht = null
		_weg()
	if frisch:
		Kulisse.tot(root, false)
		schleier.modulate.a = 1.0
		if springt:
			Kulisse.sanft(schleier, true)
	var alt := tafel
	if alt != null and springt: # die alte Seite bleibt im Bild, bis die neue sie ablöst
		halter.remove_child(alt)
		root.add_child(alt)
		root.move_child(alt, halter.get_index())
	seite = was
	show()
	if im_kampf:
		_saal(true, springt)
	Ui.clear(halter)
	match was:
		"einstellungen":
			_einstellungen()
		"frage":
			_frage()
		"run":
			_mein_run()
		_:
			_pause()
	if springt:
		if was != "pause" or frisch:
			Kulisse.fallen(tafel) # vor die alte
			if alt != null:
				Kulisse.tot(alt)
				var tw := alt.create_tween() # erst wenn die neue sie fast verdeckt
				tw.tween_property(alt, "modulate:a", 0.0, 0.1).set_delay(0.14)
				tw.tween_callback(alt.queue_free)
		else: # zurück: die Seite davor fährt hoch, dahinter hing die Pause die ganze Zeit
			root.move_child(alt, halter.get_index() + 1)
			Kulisse.hoch(alt, alt.queue_free)

func _mitte(c: Control) -> void:
	tafel = c
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.set_anchors_preset(Control.PRESET_CENTER)
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BOTH
	halter.add_child(c)

## Leuchtschild mit Lampen ringsum, wie über der Leinwand im Kino
class Leuchtschild extends Control:
	var takt := 0
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(440, 92)
	func _process(_delta: float) -> void:
		var jetzt := Time.get_ticks_msec() / 620
		if jetzt != takt:
			takt = jetzt
			queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2(4, 4), size - Vector2(8, 8))
		for lage: Array in [[0.0, Ui.INK], [4.0, Color("2f2a42")], [22.0, Color("4d3f5e")]]:
			draw_colored_polygon(_eck(r.grow(-lage[0])), lage[1])
		var p := _eck(r.grow(-13.0))
		var k := 0
		for i in p.size():
			var a := p[i]
			var b := p[(i + 1) % p.size()]
			var n := maxi(1, roundi(a.distance_to(b) / 25.0))
			for j in n:
				var m := a.lerp(b, float(j) / n)
				var c := Color("fff3b0") if (k + takt) % 3 else Color("ffc93a")
				draw_circle(m, 9.0, Color(c, 0.2), true, -1.0, true)
				draw_circle(m, 5.4, Ui.INK, true, -1.0, true)
				draw_circle(m, 3.8, c, true, -1.0, true)
				k += 1
	static func _eck(r: Rect2) -> PackedVector2Array:
		var s := r.size.y * 0.3
		return PackedVector2Array([r.position + Vector2(s, 0), Vector2(r.end.x - s, r.position.y), Vector2(r.end.x, r.get_center().y), Vector2(r.end.x - s, r.end.y), Vector2(r.position.x + s, r.end.y), Vector2(r.position.x, r.get_center().y)])

## Tafel mit Leuchtschild und Knöpfen
func _schild(titel: String, text: String) -> VBoxContainer:
	var t := Kulisse.Tafel.new()
	t.sorte = "pause"
	_mitte(t)
	var rand := MarginContainer.new()
	for s: Array in [["left", 26], ["right", 26], ["top", 10], ["bottom", 14]]:
		rand.add_theme_constant_override("margin_" + s[0], s[1])
	t.add_child(rand)
	var v := Ui.rows(rand, 10)
	v.custom_minimum_size.x = 440
	var schild := Leuchtschild.new()
	v.add_child(schild)
	var l := Ui.shadow(Ui.title(schild, titel, 52, Color("ffe9a0")), 10)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Requisite.passend(l, 52, 350.0)
	Ui.shadow(Ui.block(v, text, 20, Color("fff3d6"), 440), 6)
	return v

func _knopf(p: Node, text: String, c: Color, f: Callable) -> Button:
	var b := Requisite.Karte.new()
	b.farbe = c
	b.kerben = true
	b.stolz = 1.04
	b.neigung = 0.0
	b.text = text
	b.add_theme_font_override("font", Ui.LOBSTER)
	Ui.schrift(b, 27)
	b.custom_minimum_size = Vector2(440, 62)
	b.pressed.connect(f)
	p.add_child(b)
	return b

func _pause() -> void:
	var stand := tr("Welle %d von %d, Level %d") % [sim.wave + 1, sim.last_wave(), sim.player_level] if sim.wave < sim.last_wave() else tr("Endlos, Welle %d, Level %d") % [sim.wave + 1, sim.player_level]
	var v := _schild("Pause", stand + "\n" + tr("%s Minuten gespielt") % Hud.clock(sim.time / Sim.PACE))
	erster = _knopf(v, "Weiterspielen", Color("cdee9a"), weiter.emit)
	_knopf(v, "Mein Run", Ui.PAPER, _zeig.bind("run"))
	_knopf(v, "Einstellungen", Ui.PAPER, _zeig.bind("einstellungen"))
	_knopf(v, "Ins Kino, der Run wartet" if not sim is Dammbruch else "Von vorn", Ui.PAPER, kino.emit)
	if not sim.over:
		_knopf(v, "Run beenden", Color("f0a79c"), _zeig.bind("frage"))

func _frage() -> void:
	var v := _schild("Run beenden?", tr("Du nimmst %d Ruhm mit. Diesen Run kannst du danach nicht mehr weiterspielen.") % sim.glory())
	erster = _knopf(v, "Nein, weiterspielen", Color("cdee9a"), weiter.emit)
	_knopf(v, "Ja, Run beenden", Color("f0a79c"), beenden.emit)

func _mein_run() -> void:
	var r := MeinRun.new(sim, hud, zurueck)
	_mitte(r)
	erster = r.erster

## Kopfzeile einer Tafel: rotes Band und Zurück
static func kopf(v: Node, titel: String, raus: Callable) -> void:
	var h := Ui.line(v, 10)
	var band := PanelContainer.new()
	band.add_theme_stylebox_override("panel", Ui.box(Ui.RED, Ui.INK, 0, 0, "band").rand_innen(34, 1))
	h.add_child(band)
	Ui.shadow(Ui.title(band, titel, 36, Color("fff3d6")), 7)
	Ui.push(h)
	var x := Ui.button(h, "Zurück", 20, raus)
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Ui.paint(x, Color("e58a80"), Color("ffb3a6"))

func _einstellungen() -> void:
	var pc := Kulisse.Tafel.new()
	pc.sorte = "einstellungen"
	pc.custom_minimum_size.x = 900
	_mitte(pc)
	var rand := MarginContainer.new()
	for s: String in ["left", "right"]:
		rand.add_theme_constant_override("margin_" + s, 18)
	rand.add_theme_constant_override("margin_bottom", 4)
	pc.add_child(rand)
	var v := Ui.rows(rand, 8 if Ui.gross else 12)
	kopf(v, "Einstellungen", zurueck)
	var e := Einstellungen.new(lies, setz)
	v.add_child(e)
	erster = e.erster
	Ui.block(v, "Tasten: Pfeile wählen, Enter nimmt, Esc geht zurück, F9 kleines Fenster, F11 Vollbild", 15, Ui.PAPER_DIM)

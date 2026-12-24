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
var halter := Control.new() # der Inhalt, wird je Seite neu gebaut
var tafel: Control
var erster: Control # hier beginnt die Tastatur

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	root.theme = Ui.theme()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var schleier := ColorRect.new()
	schleier.color = Color(0.08, 0.06, 0.08, 0.66)
	root.add_child(schleier)
	schleier.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	schleier.gui_input.connect(func(e: InputEvent) -> void: # ein Klick daneben geht einen Schritt zurück
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			zurueck())
	halter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(halter)
	halter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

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

func zu() -> void:
	if seite == "einstellungen":
		zugemacht.emit()
	seite = ""
	Ui.clear(halter)
	erster = null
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

func _zeig(was: String, springt := true) -> void:
	seite = was
	show()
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
		Kulisse.plopp(tafel, 0.0, 0.85)

func _mitte(c: Control) -> void:
	tafel = c
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.set_anchors_preset(Control.PRESET_CENTER)
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BOTH
	halter.add_child(c)

## Schrifttafel wie im Stummfilm, dieselbe wie bei der Frage nach einem Boss
func _schild(titel: String, text: String) -> VBoxContainer:
	var t := Requisite.Tafel.new(Vector4(56, 28, 56, 40))
	t.farbe = Ui.PANEL
	t.hohl = true
	t.rad = 18.0
	t.zier = Ui.PAPER
	_mitte(t)
	var v := Ui.rows(t, 12)
	v.custom_minimum_size.x = 440
	Ui.title(v, titel, 54, Ui.GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.block(v, text, 20, Ui.PALE, 440)
	var luft := Control.new()
	luft.custom_minimum_size.y = 4
	v.add_child(luft)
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
	_knopf(v, "Ins Kino, der Run wartet", Ui.PAPER, kino.emit)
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
	var pc := PanelContainer.new()
	var s := Ui.box(Ui.PAPER, Ui.INK, 14, 22 if Ui.gross else 26)
	s.zier = 1
	s.zier_farbe = Color(Ui.INK, 0.25)
	s.dick = 5.0
	s.wurf = Vector2(7, 9)
	pc.add_theme_stylebox_override("panel", s)
	pc.custom_minimum_size.x = 860
	_mitte(pc)
	var v := Ui.rows(pc, 8 if Ui.gross else 12)
	kopf(v, "Einstellungen", zurueck)
	var e := Einstellungen.new(lies, setz)
	v.add_child(e)
	erster = e.erster
	Ui.block(v, "Tasten: Pfeile wählen, Enter nimmt, Esc geht zurück, F9 kleines Fenster, F11 Vollbild", 15, Ui.PAPER_DIM)

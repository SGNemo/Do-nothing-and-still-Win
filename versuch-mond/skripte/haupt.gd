extends Node2D
## Ablauf: Titel, Aufstellung, Wurf, Karten, Ende.

enum { TITEL, AUFSTELLUNG, WURF, KARTEN, GEHEN, ENDE }
const FARBEN := [Color("fff0b4"), Color("f09a44"), Color("5c82ff"), Color("ff6fb0"), Color("35b3b8"), Color("cdee2e"), Color("ffb01e"), Color("ffe9c9"), Color("ffbfe0"), Color("f0402c"), Color("9fc4ff"), Color("24e0f0")]
const BLAU := Color("7fd4ff")
const ORANGE := Color("ffb45e")
const TUSCHE := Color("1a1218")
const PAPIER := Color("f7ecd2")
const FUSS := -62.0

var regeln := Regeln.new()
var welt := Welt.new()
var topf := Topf.new()
var effekte := Effekte.new()
var ton := Ton.new()
var chef: Figur2D # der Beschwörer
var stand := TITEL
var ui := Control.new()
var tafel: Control # was gerade zu sehen ist
var film: ShaderMaterial
var lob: Font = load("res://bild/lobster.ttf")
var fra: Font = load("res://bild/fraunces.ttf")
var figuren: Array[Figur2D] = [] # in der Aufstellung
var schlaeger := {} # im Wurf: Flugnummer -> Figur
var gepackt: Figur2D = null
var zettel: Control
var kam := Vector2(380, -140)
var kam_z := 1.0
var beben := 0.0
var schnell := 1.0
var zeitlupe := 1.0
var wurf := {}
var nr := 0
var u := 0.0
var phase := ""
var uhr := 0.0
var schlagzahl := 0
var meter := 0.0
var saat := 1
var begleiter: Figur2D = null
var spurzeit := 0.0
var fahne_da := false
var fern_da := false
var blitz := 0.0
var auto := false
var arg := {}
var ergebnis := {}
var bestes := 0.0
var zahl: Label
var balken: Control
var tacho: Control
var tacho_t := 5.0
var tacho_h := 5.0
var stoss_t := 0.0
var stoss_h := 0.0

func _ready() -> void:
	randomize()
	for a in OS.get_cmdline_user_args():
		var p := a.split("=")
		arg[p[0]] = p[1] if p.size() > 1 else "1"
	auto = arg.has("auto")
	schnell = float(arg.get("tempo", 1.0))
	var c := ConfigFile.new()
	if c.load("user://stand.cfg") == OK:
		bestes = c.get_value("stand", "bestes", 0.0)
	var hinten := CanvasLayer.new()
	hinten.layer = -10
	hinten.add_child(welt.himmel)
	add_child(hinten)
	add_child(welt)
	welt.add_child(effekte)
	chef = Figur2D.von("beschwoerer")
	welt.add_child(chef)
	welt.add_child(topf)
	topf.scale = Vector2.ONE * 0.95
	var vorn := CanvasLayer.new()
	vorn.layer = 5
	add_child(vorn)
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vorn.add_child(ui)
	var ganz := CanvasLayer.new()
	ganz.layer = 4 # unter Schrift und Knöpfen, damit die lesbar bleiben
	add_child(ganz)
	var r := ColorRect.new()
	r.size = Vector2(1280, 720)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	film = ShaderMaterial.new()
	film.shader = load("res://skripte/film.gdshader")
	r.material = film
	ganz.add_child(r)
	add_child(ton)
	regeln.neu(int(arg.get("seed", randi())))
	saat = regeln.rng.randi()
	if arg.has("reihe"): # zum Ansehen: reihe=0:3,9:2 runde=10
		regeln.reihe.clear()
		for a in arg.reihe.split(","):
			regeln.reihe.append(Regeln.Kerl.new(int(a.get_slice(":", 0)), int(a.get_slice(":", 1))))
	regeln.runde = int(arg.get("runde", 1))
	_titel()

# ---------- Kleinteile ----------

func kasten(farbe: Color, rand := 5, rund := 14, schatten := 5) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = farbe
	s.set_border_width_all(rand)
	s.border_color = TUSCHE
	s.set_corner_radius_all(rund)
	s.shadow_color = Color(0.05, 0.02, 0.05, 0.55)
	s.shadow_size = 1 if schatten > 0 else 0
	s.shadow_offset = Vector2(schatten, schatten)
	s.set_content_margin_all(10)
	return s

func brett(p: Rect2, farbe := PAPIER, wohin: Control = null, maus := false) -> Panel:
	var k := Panel.new()
	k.position = p.position
	k.size = p.size
	k.add_theme_stylebox_override("panel", kasten(farbe))
	k.mouse_filter = Control.MOUSE_FILTER_STOP if maus else Control.MOUSE_FILTER_IGNORE
	(wohin if wohin else tafel).add_child(k)
	return k

func schrift(text: String, p: Rect2, gross := 24, farbe := TUSCHE, wohin: Control = null, schoen := true, mitte := true) -> Label:
	var l := Label.new()
	l.text = text
	l.position = p.position
	l.size = p.size
	l.add_theme_font_override("font", lob if schoen else fra)
	l.add_theme_font_size_override("font_size", gross)
	l.add_theme_color_override("font_color", farbe)
	if farbe.get_luminance() > 0.55:
		l.add_theme_color_override("font_outline_color", TUSCHE)
		l.add_theme_constant_override("outline_size", int(gross * 0.32) + 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if mitte else HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(wohin if wohin else tafel).add_child(l)
	l.size = p.size
	return l

func knopf(text: String, p: Rect2, farbe: Color, tun: Callable, gross := 28, wohin: Control = null) -> Button:
	var b := Button.new()
	b.text = text
	b.position = p.position
	b.size = p.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", lob)
	b.add_theme_font_size_override("font_size", gross)
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(n, TUSCHE)
	b.add_theme_stylebox_override("normal", kasten(farbe))
	b.add_theme_stylebox_override("hover", kasten(farbe.lightened(0.25)))
	b.add_theme_stylebox_override("pressed", kasten(farbe.darkened(0.15), 5, 14, 1))
	b.pivot_offset = p.size / 2
	b.mouse_entered.connect(func(): _feder(b, 1.05))
	b.mouse_exited.connect(func(): _feder(b, 1.0))
	b.pressed.connect(func():
		ton.spiel("kino-stempel", -6.0)
		tun.call())
	(wohin if wohin else tafel).add_child(b)
	return b

func _feder(k: Control, s: float) -> void:
	var t := k.create_tween()
	t.tween_property(k, "scale", Vector2.ONE * s, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func neue_tafel() -> void:
	if tafel:
		tafel.queue_free()
	zettel = null
	figuren.clear()
	gepackt = null
	tafel = Control.new()
	tafel.size = Vector2(1280, 720)
	tafel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(tafel)

func _herein(k: CanvasItem, von: Vector2, wart := 0.0) -> void:
	var ziel: Vector2 = k.position
	k.position = ziel + von
	var t := k.create_tween()
	t.tween_interval(wart)
	t.tween_property(k, "position", ziel, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ---------- Titel ----------

func _titel() -> void:
	stand = TITEL
	neue_tafel()
	welt.bahn = []
	welt.fahnen = []
	welt.baue(7, 40.0)
	welt.mond = Vector2(830, -330)
	_startplatz()
	kam = Vector2(380, -140)
	topf.laune = "jubel"
	ton.lied("kino0")
	ton.musik_laut = -13.0
	schrift("Bis zum Mond", Rect2(120, 30, 660, 130), 104, Color("ffd24a"))
	schrift("Deine Bande schlägt den Kessel wie einen Ball.\nWo er runterkommt, steht der Nächste und haut drauf.\nDu bestimmst, wer in welcher Reihenfolge dran ist.", Rect2(100, 164, 700, 110), 22, PAPIER, null, false)
	var k := knopf("Losspielen", Rect2(430, 590, 300, 84), Color("ffd24a"), _aufstellung, 40)
	_herein(k, Vector2(0, 200))
	knopf("Beenden", Rect2(1120, 650, 140, 50), PAPIER, func(): get_tree().quit(), 22)
	if bestes > 0:
		schrift("Bester Wurf: " + Welt.weite(bestes), Rect2(430, 545, 300, 36), 24, PAPIER)
	_bande_zeigen()
	if auto:
		get_tree().create_timer(1.5).timeout.connect(_aufstellung)

func _bande_zeigen() -> void:
	for i in 5:
		var f := Figur2D.neu([0, 1, 9, 6, 8][i])
		f.position = Vector2(400 + i * 120, 500 + (i % 2) * 16)
		tafel.add_child(f)
		f.spiel("faxen", true)

func _startplatz() -> void:
	effekte.leer()
	topf.versetzt(Vector2(0, FUSS - 12))
	topf.steht = true
	topf.dreh = 0.0
	topf.deckel = false
	topf.visible = true
	topf.beulen = regeln.beulen
	topf.laune = "froh"
	chef.position = Vector2(-120, 6)
	chef.spiel("warten")
	kam_z = 1.0

# ---------- Aufstellung ----------

func platz(i: int) -> Vector2:
	return Vector2(400 + 138 * i, 500)

func bankplatz(i: int) -> Vector2:
	return Vector2(400 + 138 * i, 672)

func _aufstellung() -> void:
	if stand != AUFSTELLUNG:
		kam = Vector2(380, -140)
		welt.kam = kam
		welt.zoom = 1.0
	stand = AUFSTELLUNG
	neue_tafel()
	welt.mond = Vector2.INF
	welt.mond_treffer = 0.0
	welt.bahn = []
	welt.fahnen = []
	welt.baue(regeln.runde, 60.0)
	_startplatz()
	var o := welt.ort(regeln.ziel())
	ton.lied(["loeffel1", "saloon2", "krimi3", "finale4"][o] if regeln.runde != 2 else "loeffel3")
	ton.musik_laut = -18.0
	_kopf()
	# Wette
	if regeln.darf_wetten():
		var a := knopf("Nahe Fahne  %s\n1 Karte" % Welt.weite(regeln.ziel()), Rect2(716, 96, 260, 78), Color("ff8a70") if not regeln.fern else PAPIER, func():
			regeln.fern = false
			_aufstellung(), 22)
		var b := knopf("Ferne Fahne  %s\n2 Karten" % Welt.weite(regeln.ziel_fern()), Rect2(990, 96, 270, 78), Color("ffd24a") if regeln.fern else PAPIER, func():
			regeln.fern = true
			_aufstellung(), 22)
		schrift("Deine Wette: Verfehlst du die Fahne, gibt es eine Beule.", Rect2(716, 178, 544, 30), 18, PAPIER, null, false)
	else:
		schrift("Ziel: " + Welt.weite(regeln.ziel()), Rect2(800, 96, 420, 60), 46, Color("ffd24a"))
		schrift("Verfehlst du es, gibt es eine Beule.", Rect2(716, 160, 544, 30), 18, PAPIER, null, false)
	# Strecke
	var s: Dictionary = Regeln.STRECKE[regeln.strecke()]
	var chef_da := regeln.strecke() in [Regeln.DECKEL, Regeln.FEINSCHMECKER, Regeln.UMRUEHRER]
	brett(Rect2(20, 96, 520, 92), Color("e9e5df") if chef_da else PAPIER)
	var links := 34
	if chef_da:
		var t := TextureRect.new()
		t.texture = load("res://bild/boss-%s.png" % ["deckel", "feinschmecker", "umruehrer"][regeln.strecke() - Regeln.DECKEL])
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.position = Vector2(22, 88)
		t.size = Vector2(104, 104)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tafel.add_child(t)
		links = 132
	schrift(s.name, Rect2(links, 100, 530 - links, 36), 27, Color("8f1f1f") if chef_da else TUSCHE, null, true, false)
	schrift(s.text, Rect2(links, 134, 530 - links, 46), 16, TUSCHE, null, false, false)
	if regeln.letzter > 0:
		schrift("Letzter Wurf: " + Welt.weite(regeln.letzter), Rect2(20, 198, 300, 30), 21, PAPIER, null, true, false)
	schrift("Weit = Tempo × Höhe", Rect2(500, 212, 420, 36), 26, PAPIER)
	# Bank
	brett(Rect2(326, 590, 444, 118), Color(0.16, 0.12, 0.17, 0.9))
	schrift("Bank", Rect2(334, 590, 60, 30), 20, PAPIER, null, true, false)
	_reihe_zeigen()
	var los := knopf("Abschlag!", Rect2(990, 606, 260, 90), Color("ffd24a"), _los, 42)
	_herein(los, Vector2(0, 160))
	if regeln.runde == 1:
		schrift("Ziehe die Figuren, um sie umzustellen. Links schlägt zuerst.", Rect2(796, 606, 180, 96), 18, PAPIER, null, false)
	elif regeln.bank.size() > 0 and regeln.reihe.size() < regeln.plaetze():
		schrift("In der Reihe ist noch Platz!", Rect2(790, 606, 190, 90), 24, Color("ffd24a"))
	if auto:
		_auto_aufstellung()

func _kopf() -> void:
	var n := Regeln.RUNDEN
	schrift("Runde %d" % regeln.runde if regeln.runde <= n else "Endlos, Runde %d" % regeln.runde, Rect2(20, 14, 240, 60), 38, Color("ffd24a"), null, true, false)
	for i in n:
		var x := 300 + i * 66
		var jetzt := i + 1 == regeln.runde
		var weg: int = regeln.plan[i]
		var p := Panel.new()
		var g := 52 if jetzt else 40
		p.size = Vector2(g, g)
		p.position = Vector2(x - g / 2.0, 44 - g / 2.0)
		p.add_theme_stylebox_override("panel", kasten(Color("ffd24a") if jetzt else Color("8bbf6a") if i + 1 < regeln.runde else PAPIER, 4, 30, 2))
		p.tooltip_text = "Runde %d, %s\n%s: %s" % [i + 1, Welt.weite(Regeln.ZIELE[i]), Regeln.STRECKE[weg].name, Regeln.STRECKE[weg].text]
		tafel.add_child(p)
		if weg in [Regeln.DECKEL, Regeln.FEINSCHMECKER, Regeln.UMRUEHRER]:
			var t := TextureRect.new()
			t.texture = load("res://bild/boss-%s.png" % ["deckel", "feinschmecker", "umruehrer"][weg - Regeln.DECKEL])
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			t.size = Vector2(56, 56)
			t.position = Vector2(x - 28, 14)
			t.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tafel.add_child(t)
		elif weg == Regeln.MOND:
			var m := Panel.new()
			m.size = Vector2(56, 56)
			m.position = Vector2(x - 28, 16)
			m.mouse_filter = Control.MOUSE_FILTER_IGNORE
			m.add_theme_stylebox_override("panel", kasten(Color("f8ebc0"), 4, 30, 2))
			tafel.add_child(m)
			schrift("Mond", Rect2(x - 28, 16, 56, 56), 17)
		else:
			schrift(str(i + 1), Rect2(x - 20, 24, 40, 40), 22)
	for i in Regeln.LEBEN:
		var t := TextureRect.new()
		var a := AtlasTexture.new()
		a.atlas = load("res://bild/kessel.png")
		a.region = Rect2(342, 2, 280, 216)
		t.texture = a
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.size = Vector2(62, 48)
		t.position = Vector2(1060 + i * 68, 18)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tafel.add_child(t)
		if i >= Regeln.LEBEN - regeln.beulen:
			t.modulate = Color(0.35, 0.3, 0.35, 0.7)
			schrift("×", Rect2(1060 + i * 68, 10, 62, 60), 52, Color("ff6a55"))

func _reihe_zeigen() -> void:
	for i in 6:
		var frei := i < regeln.plaetze()
		var p := Panel.new()
		p.size = Vector2(118, 34)
		p.position = platz(i) + Vector2(-59, -14)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", kasten(Color("8a5a34") if frei else Color(0.2, 0.17, 0.22, 0.45), 4, 17, 4 if frei else 0))
		tafel.add_child(p)
		if frei:
			var m := Panel.new()
			m.size = Vector2(34, 34)
			m.position = platz(i) + Vector2(-76, -14)
			m.mouse_filter = Control.MOUSE_FILTER_IGNORE
			m.add_theme_stylebox_override("panel", kasten(Color("ffd24a"), 4, 17, 2))
			tafel.add_child(m)
			schrift(str(i + 1), Rect2(platz(i) + Vector2(-76, -14), Vector2(34, 34)), 20)
			if i >= regeln.reihe.size():
				schrift("frei", Rect2(platz(i) + Vector2(-40, -14), Vector2(100, 34)), 18, PAPIER)
		else:
			schrift("ab Runde %d" % [0, 0, 0, 3, 5, 7][i], Rect2(platz(i) + Vector2(-59, -14), Vector2(118, 34)), 16, PAPIER)
	for i in regeln.reihe.size():
		_figur_dazu(regeln.reihe[i], platz(i), 0.8)
	for i in regeln.bank.size():
		_figur_dazu(regeln.bank[i], bankplatz(i), 0.55)
	for i in regeln.reihe.size():
		var k := regeln.reihe[i]
		var l := schrift(Regeln.kurz(k), Rect2(platz(i) + Vector2(-68, 22), Vector2(136, 50)), 19, _wertfarbe(k.art))
		l.vertical_alignment = VERTICAL_ALIGNMENT_TOP

func _wertfarbe(art: int) -> Color:
	if art in [Regeln.SKELETT, Regeln.KRAKE, Regeln.ROLLMOPS, Regeln.FEUER]:
		return BLAU
	if art in [Regeln.GOLEM, Regeln.KRAEHEN, Regeln.BOMBE, Regeln.HUHN]:
		return ORANGE
	return Color("d6ff9e")

func _figur_dazu(k: Regeln.Kerl, p: Vector2, s: float) -> Figur2D:
	var f := Figur2D.neu(k.art, k.stufe)
	f.set_meta("kerl", k)
	f.position = p
	f.scale = Vector2.ONE * s
	if k == regeln.opfer():
		f.modulate = Color(0.45, 0.42, 0.48)
	tafel.add_child(f)
	figuren.append(f)
	for i in k.stufe - 1:
		var st := schrift("★", Rect2(p + Vector2(-46 + i * 24, -40 if s > 0.6 else -30), Vector2(30, 30)), 22, Color("ffd24a"), null, false)
		f.set_meta("s%d" % i, st)
	return f

func _unter(p: Vector2) -> Figur2D:
	var best: Figur2D = null
	var ab := 9999.0
	for f in figuren:
		var d := absf(p.x - f.position.x)
		var oben := 125.0 * f.scale.x * f.groesse()
		if d < 62 and p.y < f.position.y + 60 and p.y > f.position.y - oben and d < ab:
			best = f
			ab = d
	return best

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_F11 or (e.keycode == KEY_ESCAPE and stand == TITEL):
			if e.keycode == KEY_ESCAPE:
				get_tree().quit()
			get_window().mode = Window.MODE_WINDOWED if get_window().mode != Window.MODE_WINDOWED else Window.MODE_FULLSCREEN
		elif e.keycode == KEY_ESCAPE:
			regeln.neu(randi())
			ton.trommeln(false)
			ton.pf_laut = -60.0
			_raeume_wurf()
			_titel()
		elif e.keycode == KEY_M:
			ton.aus = not ton.aus
		return
	if stand != AUFSTELLUNG and stand != GEHEN:
		return
	if e is InputEventMouseMotion:
		if gepackt:
			gepackt.position = e.position + Vector2(0, 50)
		else:
			_zettel_zeigen(_unter(e.position))
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			var f := _unter(e.position)
			if f and stand == GEHEN:
				_geht(f.get_meta("kerl"))
			elif f:
				gepackt = f
				f.z_index = 10
				f.spiel("getroffen")
				ton.spiel("kino-papier", -6.0)
				_zettel_zeigen(null)
		elif gepackt:
			_ablegen(e.position)

func _ablegen(p: Vector2) -> void:
	var k: Regeln.Kerl = gepackt.get_meta("kerl")
	gepackt = null
	var i := clampi(roundi((p.x - platz(0).x) / 138.0), 0, 5)
	var war_reihe := k in regeln.reihe
	if p.y > 575 and p.x < 800:
		if war_reihe and regeln.reihe.size() > 1:
			if i < regeln.bank.size():
				var j := regeln.reihe.find(k)
				regeln.reihe[j] = regeln.bank[i]
				regeln.bank[i] = k
			elif regeln.bank.size() < Regeln.BANK:
				regeln.reihe.erase(k)
				regeln.bank.append(k)
	elif p.y <= 575:
		i = mini(i, regeln.plaetze() - 1)
		if war_reihe:
			regeln.reihe.erase(k)
			regeln.reihe.insert(mini(i, regeln.reihe.size()), k)
		elif regeln.reihe.size() < regeln.plaetze():
			regeln.bank.erase(k)
			regeln.reihe.insert(mini(i, regeln.reihe.size()), k)
		else:
			var j := regeln.bank.find(k)
			regeln.bank[j] = regeln.reihe[i]
			regeln.reihe[i] = k
	ton.spiel("kino-stempel", -4.0)
	_aufstellung()

func _zettel_zeigen(f: Figur2D) -> void:
	if zettel:
		if f and zettel.get_meta("f") == f:
			return
		zettel.queue_free()
		zettel = null
	if f == null:
		return
	var k: Regeln.Kerl = f.get_meta("kerl")
	zettel = Control.new()
	zettel.set_meta("f", f)
	zettel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zettel.z_index = 20
	tafel.add_child(zettel)
	var p := Vector2(clampf(f.position.x - 150, 10, 960), f.position.y - 250 if f.position.y < 600 else f.position.y - 220)
	brett(Rect2(p, Vector2(310, 104)), PAPIER, zettel)
	schrift("%s, Stufe %d" % [Regeln.ARTEN[k.art].name, k.stufe], Rect2(p + Vector2(8, 6), Vector2(294, 34)), 25, TUSCHE, zettel)
	schrift(Regeln.text(k), Rect2(p + Vector2(12, 38), Vector2(286, 60)), 18, TUSCHE, zettel, false)

func _auto_aufstellung() -> void:
	var b := RandomNumberGenerator.new()
	Helfer.ordne(regeln, b, 60)
	regeln.fern = regeln.darf_wetten() and Helfer.schaetz(regeln) > regeln.ziel_fern() * 1.25
	for f in figuren:
		f.queue_free()
	figuren.clear()
	auto = false
	_aufstellung()
	auto = true
	await get_tree().create_timer(float(arg.get("denk", 1.6))).timeout
	if stand == AUFSTELLUNG:
		_los()

# ---------- Wurf ----------

func _los() -> void:
	if stand != AUFSTELLUNG:
		return
	stand = WURF
	saat += 1
	wurf = regeln.wurf(saat)
	var fl: Array = wurf.fluege
	var px := 0.0
	for f in fl:
		f.px0 = px
		px += welt.strecke_px(f.bis - f.von)
		f.px1 = px
		var h: float = sqrt(f.gipfel * 20.0)
		f.hv = minf(46.0 * pow(h, 0.85), 7000.0)
		f.dauer = (0.28 + 0.3 * sqrt((f.px1 - f.px0) / 100.0) + 0.006 * sqrt(f.hv)) * (0.8 if f.wer == -2 else 1.0)
	welt.bahn = fl
	var mondrunde := regeln.runde == Regeln.RUNDEN
	welt.baue(regeln.runde * 31 + 5, maxf(wurf.weit, regeln.ziel_fern()))
	welt.fahnen = [{"px": welt.px_von(regeln.ziel()), "text": "Ziel", "farbe": Color("e8452f")}]
	if regeln.darf_wetten() and regeln.fern:
		welt.fahnen[0].text = "Nahe"
		welt.fahnen.append({"px": welt.px_von(regeln.ziel_fern()), "text": "Wette", "farbe": Color("e0a11b")})
	if regeln.rekord > 0 and regeln.rekord != regeln.ziel():
		welt.fahnen.append({"px": welt.px_von(regeln.rekord), "text": "Rekord", "farbe": Color("3f78c9")})
	if mondrunde:
		welt.fahnen.clear()
		var x := welt.px_von(regeln.ziel())
		var y := -260.0
		for f in fl:
			if regeln.ziel() > f.von and regeln.ziel() <= f.bis:
				var v: float = (regeln.ziel() - f.von) / (f.bis - f.von)
				y = _hoehe(f, v)
		welt.mond = Vector2(x - 40, minf(y + 30, -190.0))
	fahne_da = false
	fern_da = false
	phase = "abgang"
	uhr = 0.0
	nr = 0
	u = 0.0
	meter = 0.0
	# Die Bande rennt los, der Umrührer wirbelt sie vorher durcheinander
	var alte := figuren.duplicate()
	for f in alte:
		f.reparent(ui)
		if f.position.y > 600:
			f.queue_free()
	neue_tafel()
	_wurf_anzeige()
	var warte := 0.0
	var weg := regeln.strecke()
	if weg in [Regeln.DECKEL, Regeln.FEINSCHMECKER, Regeln.UMRUEHRER]:
		warte = 1.7
		_chefauftritt(weg, alte)
	uhr = -warte
	for f in alte:
		if not is_instance_valid(f) or f.position.y > 600:
			continue
		var t: Tween = f.create_tween()
		if weg == Regeln.UMRUEHRER:
			var i: int = wurf.reihe.find(f.get_meta("kerl"))
			t.tween_interval(0.5)
			t.tween_property(f, "position:y", 380.0 + (i % 2) * 60, 0.3).set_trans(Tween.TRANS_SINE)
			t.tween_property(f, "position", platz(i), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_interval(maxf(0.0, warte - 1.3))
		else:
			t.tween_interval(warte)
		t.tween_callback(f.spiel.bind("laufen", false, 1.6))
		t.tween_property(f, "position:x", f.position.x + 1300.0, 0.85).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_callback(f.queue_free)
	ton.musik_laut = -11.0
	for i in fl.size():
		if fl[i].wer >= 0:
			var f := Figur2D.neu(fl[i].kerl.art, fl[i].kerl.stufe)
			f.position = Vector2(fl[i].px0 - 78.0 * f.groesse(), 10)
			welt.add_child(f)
			welt.move_child(f, 1)
			schlaeger[i] = f

func _chefauftritt(weg: int, alte: Array) -> void:
	ton.spiel("boss-kommt", -8.0)
	var t := TextureRect.new()
	t.texture = load("res://bild/boss-%s.png" % ["deckel", "feinschmecker", "umruehrer"][weg - Regeln.DECKEL])
	t.position = Vector2(1300, 230)
	t.pivot_offset = Vector2(110, 240)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tafel.add_child(t)
	var w := t.create_tween()
	var zu := Vector2(960, 250)
	if weg == Regeln.DECKEL:
		zu = Vector2(158, 214)
	var opfer: Figur2D = null
	if weg == Regeln.FEINSCHMECKER:
		for f in alte:
			if is_instance_valid(f) and f.get_meta("kerl") == wurf.opfer:
				opfer = f
				zu = f.position + Vector2(-90, -235)
	w.tween_property(t, "position", zu, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	w.parallel().tween_property(t, "rotation", 0.12, 0.6)
	if weg == Regeln.DECKEL:
		w.tween_callback(func():
			ton.spiel("kessel-getroffen", -4.0)
			beben = 14.0
			topf.deckel = true
			topf.quetsch = Vector2(1.3, 0.7)
			t.queue_free())
	elif weg == Regeln.FEINSCHMECKER:
		w.tween_property(t, "scale", Vector2(1.25, 0.8), 0.12)
		w.tween_callback(func():
			if is_instance_valid(opfer):
				opfer.queue_free()
			ton.spiel("ruelpser", -4.0))
		w.tween_property(t, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		w.tween_property(t, "position:x", 1400.0, 0.5)
	else:
		w.tween_property(t, "rotation", -0.5, 0.2)
		w.tween_property(t, "rotation", 0.5, 0.2)
		w.tween_property(t, "rotation", 0.0, 0.2)
		w.tween_property(t, "position:x", 1400.0, 0.5)

func _wurf_anzeige() -> void:
	zahl = schrift("0 m", Rect2(340, 6, 600, 84), 68, PAPIER)
	balken = Control.new()
	balken.position = Vector2(340, 92)
	balken.size = Vector2(600, 30)
	balken.mouse_filter = Control.MOUSE_FILTER_IGNORE
	balken.draw.connect(_male_balken)
	tafel.add_child(balken)
	tacho = Control.new()
	tacho.position = Vector2(24, 590)
	tacho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tacho.draw.connect(_male_tacho)
	tafel.add_child(tacho)
	tacho_t = Regeln.STOSS
	tacho_h = Regeln.STOSS
	var b := knopf("Ablauf ×%d" % int(schnell), Rect2(1090, 650, 170, 54), PAPIER, func(): pass, 24)
	b.pressed.connect(func():
		schnell = {1.0: 2.0, 2.0: 4.0}.get(schnell, 1.0)
		b.text = "Ablauf ×%d" % int(schnell))

func _male_balken() -> void:
	var ziel := regeln.ziel_fern() if regeln.fern and regeln.darf_wetten() else regeln.ziel()
	var ganz := ziel * 1.25
	balken.draw_rect(Rect2(-5, -5, 610, 26), TUSCHE)
	balken.draw_rect(Rect2(0, 0, 600, 16), Color("4a4152"))
	balken.draw_rect(Rect2(0, 0, 600 * minf(meter / ganz, 1.0), 16), Color("8bd45a") if meter >= ziel else Color("ffd24a"))
	for z in [regeln.ziel()] + ([ziel] if ziel != regeln.ziel() else []):
		var x: float = 600 * z / ganz
		balken.draw_line(Vector2(x, -10), Vector2(x, 26), TUSCHE, 8)
		balken.draw_line(Vector2(x, -8), Vector2(x, 24), Color("ff5a3c") if z == regeln.ziel() else Color("ffd24a"), 4)
		balken.draw_string_outline(lob, Vector2(x - 80, 46), Welt.weite(z), HORIZONTAL_ALIGNMENT_CENTER, 160, 21, 8, TUSCHE)
		balken.draw_string(lob, Vector2(x - 80, 46), Welt.weite(z), HORIZONTAL_ALIGNMENT_CENTER, 160, 21, PAPIER)
	if regeln.letzter > 0 and regeln.letzter < ganz:
		var x := 600 * regeln.letzter / ganz
		balken.draw_line(Vector2(x, -4), Vector2(x, 20), Color("7fb4ff"), 3)

func _male_tacho() -> void:
	var e := [["Tempo", tacho_t, BLAU, stoss_t, 0], ["Höhe", tacho_h, ORANGE, stoss_h, 200]]
	for a in e:
		var g: float = 1.0 + 0.35 * a[3]
		tacho.draw_set_transform(Vector2(a[4], 0), 0.0, Vector2.ONE)
		tacho.draw_style_box(kasten(Color(0.16, 0.12, 0.17, 0.92)), Rect2(0, 0, 172, 104))
		tacho.draw_string(lob, Vector2(0, 32), a[0], HORIZONTAL_ALIGNMENT_CENTER, 172, 24, PAPIER)
		tacho.draw_set_transform(Vector2(a[4] + 86, 82), 0.0, Vector2.ONE * g)
		var s := _zahl(a[1])
		var b := lob.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
		tacho.draw_string_outline(lob, Vector2(-b / 2, 4), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, 12, TUSCHE)
		tacho.draw_string(lob, Vector2(-b / 2, 4), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, a[2])
	tacho.draw_set_transform(Vector2(172, 64))
	tacho.draw_string_outline(lob, Vector2(4, 0), "×", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 12, TUSCHE)
	tacho.draw_string(lob, Vector2(4, 0), "×", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, PAPIER)

func _zahl(f: float) -> String:
	return Welt.punkte(roundi(f)) if f < 1e7 else "%.1e" % f

func _hoehe(f: Dictionary, v: float) -> float:
	var form := 4.0 * v * (1.0 - v)
	if f.schweb > 1.0:
		form = pow(form, 0.45)
	return FUSS - f.hv * form

func _process(dt_echt: float) -> void:
	var dt := minf(dt_echt, 0.05)
	blitz = maxf(0.0, blitz - dt * 5.0)
	film.set_shader_parameter("blitz", blitz)
	var m := maxf(meter if stand == WURF else 0.0, regeln.rekord if stand != TITEL else 400.0)
	film.set_shader_parameter("farbe", clampf(0.22 + 0.78 * log(1.0 + m / 12.0) / log(18.0), 0.22, 1.0))
	if stand == WURF:
		_wurf_schritt(dt * schnell * zeitlupe)
	var z := kam_z
	welt.zoom = lerpf(welt.zoom, z, 1.0 - exp(-dt * 5.0 * maxf(1.0, schnell * 0.7)))
	beben = maxf(0.0, beben - dt * 60.0)
	var f := 1.0 - exp(-dt * (9.0 if stand == WURF else 4.0) * maxf(1.0, schnell * 0.7))
	welt.kam = welt.kam.lerp(kam, f) + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * beben * 0.4
	if stand == WURF and phase == "flug": # der Kessel bleibt immer unter der großen Zahl im Bild
		welt.kam.y = minf(welt.kam.y, topf.position.y + 205.0 / welt.zoom)
	topf.scale = Vector2.ONE * 0.95 / sqrt(clampf(welt.zoom, 0.3, 1.0))
	welt.schatten = Vector2(topf.position.x, clampf(1.0 + (topf.position.y - FUSS) / 500.0, 0.0, 1.0) if not (stand == ENDE or phase == "mond") else 0.0)
	stoss_t = maxf(0.0, stoss_t - dt * 4.0)
	stoss_h = maxf(0.0, stoss_h - dt * 4.0)

func _wurf_schritt(dt: float) -> void:
	var fl: Array = wurf.fluege
	if tacho:
		tacho.queue_redraw()
		balken.queue_redraw()
		zahl.text = Welt.weite(meter)
	match phase:
		"abgang":
			uhr += dt
			kam = Vector2(100, -150)
			if uhr > 0.65 and chef.bild.animation != &"angriff":
				chef.spiel("angriff")
				topf.laune = "angst"
			if uhr > 1.05:
				ton.eins("wumms", 4, -3.0)
				ton.spiel("kessel-getroffen", -10.0)
				_knall(Vector2(-50, -50), 1.0, Color("c78bff"))
				_abflug(0)
		"flug":
			_flug(dt)
		"schlag":
			uhr -= dt
			if uhr <= 0.0:
				_schlag()
		"mond":
			uhr += dt
			kam = welt.mond + Vector2(-60, 0)
			kam_z = 0.95
			if uhr > 3.4:
				_ende(true)
		"liegt":
			uhr += dt
			if uhr > (1.5 if ergebnis.geschafft else 1.9):
				_nach_wurf()

func _abflug(n: int) -> void:
	nr = n
	u = 0.0
	phase = "flug"
	topf.steht = false
	var f: Dictionary = wurf.fluege[n]
	spurzeit = 0.0
	if n > 0 and f.wer >= 0:
		var art: int = f.wirkt.art if f.wirkt else -1
		if art in [Regeln.GEIST, Regeln.KRAEHEN]:
			begleiter = Figur2D.neu(art, f.wirkt.stufe)
			begleiter.spiel("flug" if art == Regeln.GEIST else "laufen", false, 1.5)
			welt.add_child(begleiter)

func _flug(dt: float) -> void:
	var fl: Array = wurf.fluege
	var f: Dictionary = fl[nr]
	u = minf(1.0, u + dt / f.dauer)
	var vor := topf.position
	var p := Vector2(lerpf(f.px0, f.px1, u), _hoehe(f, u))
	topf.position = p
	meter = lerpf(f.von, f.bis, u)
	var steigt := p.y < vor.y
	topf.dreh += dt * (9.0 if f.wer != -2 else 6.0) * (0.25 if f.schweb > 1.0 else 1.0)
	topf.glut = clampf(log(maxf(1.0, f.tempo * f.hoehe / 25.0)) / 6.0, 0.0, 1.0)
	topf.laune = ("jubel" if steigt else ("angst" if u > 0.72 else "froh")) if f.wer != -2 else "wirr"
	# Pfeife
	ton.pf_laut = -19.0 if f.hv > 90.0 and u < 0.94 else -60.0
	var hoehe := (FUSS - p.y) / 1500.0
	ton.pfeife.pitch_scale = clampf(0.75 + 0.9 * pow(maxf(hoehe, 0.0), 0.45), 0.5, 2.6)
	if begleiter:
		begleiter.position = p + Vector2(0, -36)
		if u > 0.93:
			effekte.sterne(p, 5, Color("ffffff"), 0.5)
			begleiter.queue_free()
			begleiter = null
	# Spur
	spurzeit += p.distance_to(vor)
	if spurzeit > 30.0:
		spurzeit = 0.0
		var c := Color("c78bff")
		if f.wer >= 0:
			c = FARBEN[f.kerl.art]
		elif f.wer == -2:
			c = PAPIER
		effekte.spur.append([p, c])
		if f.wer >= 0 and f.wirkt and f.wirkt.art == Regeln.FEUER and u < 0.6:
			effekte.staub(p, 2, 0.5, Color("ff8a2a"))
	# Kamera schaut etwas voraus
	var vv := minf(1.0, u + 0.3 / f.dauer)
	var voraus := maxf(-_hoehe(f, vv), -p.y)
	kam_z = clampf(640.0 / (voraus * 0.72 + 520.0), 0.32, 1.0)
	kam.x = p.x + 190.0
	kam.y = minf(-165.0 / welt.zoom, p.y + 190.0 / welt.zoom)
	# gleich ist jemand dran
	if nr + 1 < fl.size() and schlaeger.has(nr + 1):
		var s: Figur2D = schlaeger[nr + 1]
		if (1.0 - u) * f.dauer < 0.42 and s.bild.animation != &"ausholen":
			s.spiel("ausholen", false, 1.6)
	# Fahnen
	var ziel := regeln.ziel()
	if not fahne_da and meter >= ziel:
		fahne_da = true
		if regeln.runde == Regeln.RUNDEN:
			_mondtreffer()
			return
		_jubel(welt.px_von(ziel))
	if regeln.fern and regeln.darf_wetten() and not fern_da and meter >= regeln.ziel_fern():
		fern_da = true
		_jubel(welt.px_von(regeln.ziel_fern()))
	# Spannung: es wird knapp
	var gilt := regeln.ziel_fern() if regeln.fern and regeln.darf_wetten() else ziel
	var knapp: bool = f.wer == -2 and meter < gilt and meter > gilt * 0.7 and wurf.weit > gilt * 0.8
	zeitlupe = lerpf(zeitlupe, 0.4 if knapp else 1.0, 0.25)
	ton.trommeln(knapp)
	if u >= 1.0:
		ton.pf_laut = -60.0
		if nr + 1 >= fl.size():
			_liegt()
		elif fl[nr + 1].wer == -2:
			ton.eins("treffer", 4, -8.0, 0.8)
			effekte.staub(Vector2(p.x, 0), 8, clampf(f.hv / 300.0, 0.5, 1.6))
			topf.quetsch = Vector2(1.35, 0.65)
			beben = clampf(f.hv / 40.0, 2.0, 12.0)
			_abflug(nr + 1)
		else:
			phase = "schlag"
			schlagzahl = 0
			uhr = 0.0
			_schlag()

func _schlag() -> void:
	var f: Dictionary = wurf.fluege[nr + 1]
	var s: Figur2D = schlaeger[nr + 1]
	var p := Vector2(f.px0, FUSS)
	if schlagzahl == 0:
		s.spiel("angriff", false, 1.5)
		topf.laune = "weh"
	if schlagzahl < f.mal:
		schlagzahl += 1
		var v: float = float(schlagzahl) / f.mal
		var stark := clampf(0.7 + 0.25 * f.kerl.stufe + 0.12 * schlagzahl, 0.8, 2.2)
		tacho_t = lerpf(f.vor_t, f.tempo, v)
		tacho_h = lerpf(f.vor_h, f.hoehe, v)
		if absf(f.tempo - f.vor_t) > 0.4: stoss_t = 1.0
		if absf(f.hoehe - f.vor_h) > 0.4: stoss_h = 1.0
		topf.quetsch = Vector2(1.45, 0.6)
		topf.position = p + Vector2(randf_range(-8, 8), -randf_range(0, 26))
		topf.dreh += 0.9
		_knall(p + Vector2(-26, 14), stark, FARBEN[f.kerl.art])
		var art: int = f.wirkt.art if f.wirkt else -1
		if art == Regeln.BOMBE:
			effekte.bild("explosion-gold", p, 1.0 + 0.3 * f.kerl.stufe)
			ton.eins("explosion", 2, -4.0)
		elif art == Regeln.FEUER:
			effekte.staub(p, 16, 1.4, Color("ff8a2a"))
			ton.eins("explosion", 2, -9.0, 1.4)
		else:
			ton.eins("wumms", 4, -3.0 + f.kerl.stufe, 1.0 + 0.06 * schlagzahl)
		if schlagzahl == 1:
			_worte(f, p)
		uhr = 0.16 if f.mal > 1 else 0.13
		if f.mal > 4:
			uhr = 0.1
	else:
		tacho_t = f.tempo
		tacho_h = f.hoehe
		s.spiel("faxen")
		_abflug(nr + 1)

func _worte(f: Dictionary, p: Vector2) -> void:
	var o := p + Vector2(0, -130)
	effekte.wort(o + Vector2(0, -56), Regeln.ARTEN[f.kerl.art].name + (" ×%d" % f.mal if f.mal > 1 else ""), PAPIER, 34)
	var dt: float = f.tempo - f.vor_t
	var dh: float = f.hoehe - f.vor_h
	if f.wirkt == null:
		effekte.wort(o, "Niemand zum Nachmachen", Color("cccccc"), 30)
	elif f.wirkt.art == Regeln.GEIST:
		effekte.wort(o, "Schwebt ×%d" % roundi(f.schweb), Color("ffd0ea"), 46)
	elif f.wirkt.art == Regeln.IRRLICHT:
		effekte.wort(o, "Feuert an!", Color("8ff4ff"), 46)
	else:
		var y := 0.0
		if dt > 0.4:
			effekte.wort(o + Vector2(-20, y), "+%s Tempo" % _zahl(dt), BLAU, 46)
			y += 46.0
		if dh > 0.4:
			effekte.wort(o + Vector2(20, y), "+%s Höhe" % _zahl(dh), ORANGE, 46)

func _knall(p: Vector2, stark: float, farbe: Color) -> void:
	effekte.strahlen(p, 110.0 * stark)
	effekte.ring(p, 120.0 * stark, farbe)
	effekte.sterne(p, int(7 * stark), farbe, stark)
	effekte.staub(Vector2(p.x, 0), int(6 * stark), stark)
	beben = maxf(beben, 9.0 * stark)
	if stark > 1.25:
		blitz = 0.22

func _jubel(px: float) -> void:
	effekte.konfetti(Vector2(px, -60), 60)
	ton.trommeln(false)
	ton.spiel("level-up", -4.0)
	zahl.add_theme_color_override("font_color", Color("b6ff7a"))
	zahl.pivot_offset = zahl.size / 2
	var t := zahl.create_tween()
	t.tween_property(zahl, "scale", Vector2.ONE * 1.3, 0.1)
	t.tween_property(zahl, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _mondtreffer() -> void:
	phase = "mond"
	uhr = 0.0
	zeitlupe = 1.0
	ton.trommeln(false)
	ton.pf_laut = -60.0
	welt.mond_treffer = 0.01
	topf.position = welt.mond + Vector2(-76, -34)
	topf.laune = "wirr"
	topf.steht = false
	topf.dreh = -0.5
	_knall(topf.position, 2.6, Color("ffd24a"))
	effekte.konfetti(topf.position, 120)
	blitz = 1.0
	beben = 34.0
	ton.eins("explosion", 2, 0.0, 0.7)
	ton.spiel("kessel-getroffen", 0.0)
	ton.spiel("gewonnen", -3.0)
	if begleiter:
		begleiter.queue_free()
		begleiter = null

func _liegt() -> void:
	meter = wurf.weit
	zeitlupe = 1.0
	ton.trommeln(false)
	ergebnis = regeln.werte(wurf.weit)
	bestes = maxf(bestes, wurf.weit)
	var c := ConfigFile.new()
	c.set_value("stand", "bestes", bestes)
	c.save("user://stand.cfg")
	phase = "liegt"
	uhr = 0.0
	topf.steht = true
	topf.dreh = 0.0
	topf.versetzt(Vector2(topf.position.x, FUSS - 12))
	topf.beulen = regeln.beulen
	effekte.staub(Vector2(topf.position.x, 0), 8, 0.8)
	kam_z = 1.0
	kam = Vector2(topf.position.x + 60, -165)
	if ergebnis.beule:
		topf.laune = "weh"
		ton.spiel("verloren", -5.0)
		var gilt := regeln.ziel_fern() if regeln.fern and regeln.darf_wetten() else regeln.ziel()
		effekte.wort(topf.position + Vector2(0, -130), "Es fehlen %s" % Welt.weite(maxf(1.0, gilt - wurf.weit)), Color("ff8a70"), 44)
	else:
		topf.laune = "jubel"
		ton.spiel("kiste", -8.0)

func _raeume_wurf() -> void:
	for k in schlaeger:
		schlaeger[k].queue_free()
	schlaeger.clear()
	if begleiter:
		begleiter.queue_free()
		begleiter = null
	zeitlupe = 1.0

func _nach_wurf() -> void:
	if ergebnis.vorbei:
		_ende(false)
		return
	_karten(true)

# ---------- Karten ----------

func _karten(neu: bool) -> void:
	stand = KARTEN
	var angebot := regeln.ziehe()
	if angebot.is_empty():
		_weiter()
		return
	neue_tafel()
	ton.musik_laut = -18.0
	_dunkel()
	var kopf := "Geschafft!" if not ergebnis.beule else ("Wette verloren, aber weiter geht's" if ergebnis.geschafft else "Zu kurz, eine Beule. Noch einmal!")
	if ergebnis.wette and not ergebnis.beule:
		kopf = "Wette gewonnen!"
	schrift(kopf + "  " + Welt.weite(wurf.weit), Rect2(140, 10, 1000, 62), 44, Color("b6ff7a") if not ergebnis.beule else Color("ff9a80"))
	_bogenbild(Rect2(60, 80, 1160, 250), neu)
	schrift("Wen nimmst du?" + ("  (noch %d Karten)" % regeln.karten if regeln.karten > 1 else ""), Rect2(300, 334, 680, 46), 32, Color("ffd24a"))
	for i in angebot.size():
		_karte(angebot[i], Rect2(195 + i * 310, 384, 270, 312), i)
	if auto:
		await get_tree().create_timer(float(arg.get("denk", 1.6))).timeout
		var b := RandomNumberGenerator.new()
		var a := angebot[0]
		var best := -1.0
		for c in angebot:
			var w := Helfer.probe(regeln, c, b, 40)
			if w > best:
				best = w
				a = c
		if stand == KARTEN:
			_nimm(a)

func _dunkel() -> void:
	var r := ColorRect.new()
	r.color = Color(0.08, 0.05, 0.1, 0.72)
	r.size = Vector2(1280, 720)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tafel.add_child(r)

func _karte(art: int, p: Rect2, i: int) -> void:
	var hat := regeln.finde(art)
	var k := Regeln.Kerl.new(art, hat.stufe + 1 if hat else 1)
	if hat:
		k.wuchs = hat.wuchs
	var b := knopf("", p, PAPIER, _nimm.bind(art))
	var innen := Panel.new()
	innen.position = Vector2(14, 50)
	innen.size = Vector2(p.size.x - 28, 142)
	innen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	innen.clip_contents = true
	innen.add_theme_stylebox_override("panel", kasten(FARBEN[art].lerp(Color("6d7f86"), 0.45), 4, 8, 0))
	b.add_child(innen)
	var f := Figur2D.neu(art, k.stufe)
	f.position = Vector2(p.size.x / 2 - 14, 128)
	f.scale = Vector2.ONE * [0.95, 0.85, 0.75][k.stufe - 1]
	f.spiel("faxen", true)
	innen.add_child(f)
	schrift(Regeln.ARTEN[art].name, Rect2(8, 8, p.size.x - 16, 40), 29, TUSCHE, b)
	schrift("Neu" if not hat else "Stufe %d" % k.stufe, Rect2(p.size.x - 92, 168, 80, 30), 21, Color("b6ff7a") if hat else Color("ffd24a"), b)
	schrift(Regeln.text(k), Rect2(14, 198, p.size.x - 28, 76), 19, TUSCHE, b, false)
	if hat:
		schrift("bisher: " + Regeln.kurz(hat), Rect2(14, 274, p.size.x - 28, 28), 16, Color("6b5a50"), b, false)
	_herein(b, Vector2(0, 420), 0.08 * i)

func _nimm(art: int) -> void:
	if stand != KARTEN:
		return
	ton.spiel("neue-truppe-1", -4.0)
	if regeln.finde(art) == null and regeln.voll():
		_wer_geht(art)
		return
	regeln.nimm(art)
	_nach_karte()

func _nach_karte() -> void:
	if regeln.karten > 0:
		_karten(false)
	else:
		_weiter()

func _weiter() -> void:
	_raeume_wurf()
	if ergebnis.geschafft:
		regeln.weiter()
	_aufstellung()

var kommt := 0
func _wer_geht(art: int) -> void:
	stand = GEHEN
	kommt = art
	neue_tafel()
	_dunkel()
	schrift("%s will mit. Wer geht dafür?" % Regeln.ARTEN[art].name, Rect2(140, 60, 1000, 70), 46, Color("ffd24a"))
	schrift("Klick auf eine Figur.", Rect2(140, 130, 1000, 40), 22, PAPIER, null, false)
	var alle := regeln.alle()
	for i in alle.size():
		_figur_dazu(alle[i], Vector2(130 + i * 128, 430), 0.7)
		schrift(Regeln.kurz(alle[i]), Rect2(130 + i * 128 - 62, 448, 124, 60), 17, _wertfarbe(alle[i].art))
	knopf("Doch niemand, Karte liegen lassen", Rect2(420, 600, 440, 64), PAPIER, func():
		regeln.karten -= 1
		_nach_karte(), 24)
	if auto:
		await get_tree().create_timer(0.8).timeout
		_geht(regeln.bank[0])

func _geht(k: Regeln.Kerl) -> void:
	if k in regeln.bank:
		regeln.bank.erase(k)
		regeln.nimm(kommt)
	else:
		var i := regeln.reihe.find(k)
		regeln.reihe[i] = Regeln.Kerl.new(kommt)
		regeln.karten -= 1
	ton.spiel("kino-papier")
	_nach_karte()

## Die ganze Flugbahn als Bild: jede Figur ihr eigener Bogen, so sieht man, wer was gebracht hat.
func _bogenbild(p: Rect2, neu: bool) -> void:
	brett(p, Color("f3e6c6"))
	var c := Control.new()
	c.position = p.position
	c.size = p.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tafel.add_child(c)
	var fl: Array = wurf.fluege
	var breit: float = fl[-1].px1
	var ziel_px := welt.px_von(regeln.ziel())
	var s := (p.size.x - 120.0) / maxf(breit, ziel_px)
	var hoch := 1.0
	for f in fl:
		hoch = maxf(hoch, f.hv)
	var sy := minf(150.0 / hoch, s * 2.6)
	var boden := p.size.y - 44.0
	c.set_meta("v", 0.0 if neu else 1.0)
	c.draw.connect(func():
		var v: float = c.get_meta("v")
		c.draw_line(Vector2(30, boden), Vector2(p.size.x - 30, boden), TUSCHE, 5)
		var frei := -999.0
		for i in Welt.ORTE.size():
			var x := welt.px_von(Welt.ORTE[i].ab) * s + 50.0
			if x < p.size.x - 110.0 and x > frei:
				frei = x + 125.0
				c.draw_rect(Rect2(x, boden + 2, 10, 14), Welt.ORTE[i].tief)
				c.draw_string(fra, Vector2(x + 14, boden + 16), Welt.ORTE[i].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("6b5a50"))
		for z in [[regeln.ziel() if stand != KARTEN or true else 0.0, Color("e8452f")]] + ([[regeln.ziel_fern(), Color("e0a11b")]] if ergebnis.wette else []):
			var x: float = welt.px_von(z[0]) * s + 50.0
			if x < p.size.x - 20:
				c.draw_line(Vector2(x, boden), Vector2(x, boden - 90), TUSCHE, 5)
				c.draw_colored_polygon(PackedVector2Array([Vector2(x + 2, boden - 90), Vector2(x + 34, boden - 78), Vector2(x + 2, boden - 64)]), z[1])
		for f in fl:
			if f.px0 > breit * v:
				break
			var farbe: Color = Color("a76be0") if f.wer == -1 else Color("9a8c7c") if f.wer == -2 else FARBEN[f.kerl.art]
			var pts := PackedVector2Array()
			for k in 33:
				var w := k / 32.0
				if lerpf(f.px0, f.px1, w) > breit * v:
					break
				pts.append(Vector2(lerpf(f.px0, f.px1, w) * s + 50.0, boden + (_hoehe(f, w) - FUSS) * sy))
			if pts.size() > 1:
				c.draw_polyline(pts, TUSCHE, 11, true)
				c.draw_polyline(pts, farbe, 6, true)
			var mitte := Vector2((f.px0 + f.px1) * 0.5 * s + 50.0, boden - f.hv * sy)
			if f.wer >= 0 and pts.size() > 30:
				var t := Welt.weite(f.bis - f.von)
				c.draw_string_outline(lob, mitte + Vector2(-60, -8), t, HORIZONTAL_ALIGNMENT_CENTER, 120, 20, 7, Color("f3e6c6"))
				c.draw_string(lob, mitte + Vector2(-60, -8), t, HORIZONTAL_ALIGNMENT_CENTER, 120, 20, TUSCHE))
	for f in fl:
		if f.wer >= 0:
			var g := Figur2D.neu(f.kerl.art, f.kerl.stufe)
			g.position = Vector2(f.px0 * s + 44.0, boden + 2)
			g.scale = Vector2.ONE * 0.34
			c.add_child(g)
	if neu:
		var t := c.create_tween()
		t.tween_method(func(v: float):
			c.set_meta("v", v)
			c.queue_redraw(), 0.0, 1.0, 0.9)

# ---------- Ende ----------

func _ende(mond: bool) -> void:
	stand = ENDE
	if auto:
		print('ENDE mond=', mond, ' runde=', regeln.runde, ' weit=', wurf.weit, ' bild=', Engine.get_process_frames())
	neue_tafel()
	if mond:
		ergebnis = regeln.werte(wurf.weit)
		bestes = maxf(bestes, wurf.weit)
		schrift("Volltreffer!", Rect2(20, 30, 460, 130), 88, Color("ffd24a"))
		schrift("Der Mond ist getroffen. Ohne ihn im Weg wären es %s gewesen." % Welt.weite(wurf.weit), Rect2(40, 160, 400, 90), 23, PAPIER, null, false)
		var b := knopf("Weiter, endlos", Rect2(80, 600, 300, 80), Color("ffd24a"), func():
			ergebnis.geschafft = true
			_karten(true), 36)
		_herein(b, Vector2(0, 200))
	else:
		_dunkel()
		schrift("Kessel kaputt", Rect2(240, 24, 800, 100), 76, Color("ff9a80"))
		_bogenbild(Rect2(60, 150, 1160, 250), true)
		schrift("Runde %d. Weitester Wurf: %s. Es fehlten %s." % [regeln.runde, Welt.weite(regeln.rekord), Welt.weite(maxf(1.0, (regeln.ziel_fern() if ergebnis.wette and wurf.weit >= regeln.ziel() else regeln.ziel()) - wurf.weit))], Rect2(140, 420, 1000, 50), 28, PAPIER)
	var k := knopf("Neuer Versuch", Rect2(500 if not mond else 420, 600, 280, 80), PAPIER if mond else Color("ffd24a"), func():
		_raeume_wurf()
		regeln.neu(randi())
		_aufstellung(), 36)
	_herein(k, Vector2(0, 200), 0.1)
	if auto:
		await get_tree().create_timer(3.0).timeout
		if mond and arg.has("endlos"):
			ergebnis.geschafft = true
			_karten(true)
			return
		get_tree().quit()

extends Node2D
## Versuch "Klappe!": Bild und Bedienung. Die Regeln stehen in klappe.gd.
## Startoptionen nach "--": auto=klug|naheliegend spielt selbst, seed=N, szene=N beginnt später, tempo=2, bild=<Datei> speichert Bilder

const BODEN := 455.0
const LINKS := 132.0
const FELD := 127.0
const PX := 0.7 # Bildpunkte je Punkt der Figurenbilder
const PLAETZE := 60
const TIERE: Array[String] = ["katze", "hund", "hase", "schwein", "ente", "baer"]
const HIMMEL := {"friedhof": [Color("3d3560"), Color("a7779a")], "western": [Color("4aa0b8"), Color("f7d38a")], "krimi": [Color("4a5c8c"), Color("a9b6d0")]}
const PLANKEN := {"friedhof": Color("7d6a86"), "western": Color("c98a54"), "krimi": Color("6d7288")}
const KULISSE := {
	"friedhof": [["schloss", 640, 0.95], ["kapelle", 270, 0.8], ["gruft", 985, 0.85], ["baum-1", 95, 1.0], ["baum-2", 1190, 1.05], ["tanne", 440, 0.8], ["laterne", 820, 0.9]],
	"western": [["tafel-1", 340, 1.3], ["tafel-3", 940, 1.3], ["saloon", 610, 1.0], ["kirche", 905, 0.85], ["wasserturm", 330, 1.0], ["saguaro", 110, 0.9], ["windrad", 1160, 1.1]],
	"krimi": [["haus-4", 150, 0.75], ["haus-2", 1135, 0.78], ["haus-1", 400, 0.72], ["haus-5", 890, 0.8], ["haus-3", 640, 0.8], ["zelle", 270, 0.8], ["saeule", 1010, 0.8]],
}
const TEILE := {
	"friedhof": {"schloss": [8, 8, 354, 358, 174, 28], "kapelle": [370, 8, 260, 300, 122, 26], "baum-1": [638, 8, 170, 200, 85, 18], "baum-2": [816, 8, 176, 190, 88, 18], "tanne": [186, 374, 100, 162, 50, 16], "gruft": [294, 374, 184, 146, 88, 18], "laterne": [104, 554, 60, 86, 24, 10]},
	"western": {"saloon": [346, 8, 282, 228, 138, 16], "kirche": [8, 8, 170, 282, 82, 14], "wasserturm": [8, 298, 116, 168, 56, 16], "saguaro": [832, 298, 88, 142, 44, 14], "tafel-1": [660, 474, 330, 124, 165, 12], "tafel-3": [180, 618, 330, 108, 165, 12], "windrad": [430, 298, 96, 160, 46, 14]},
	"krimi": {"haus-1": [592, 8, 300, 352, 150, 10], "haus-2": [8, 8, 268, 394, 134, 10], "haus-3": [8, 410, 300, 332, 150, 10], "haus-4": [284, 8, 300, 388, 150, 10], "haus-5": [8, 750, 300, 286, 150, 10], "saeule": [868, 1044, 82, 130, 38, 14], "zelle": [536, 1328, 64, 120, 30, 12]},
}
## Gags, die eine Figur vorführt, und solche mit gezeichneter Requisite
const FIGUREN := {"golem": "golem", "geist": "geist", "huhn": "suppenhuhn", "kraehen": "kraehen", "krake": "krake", "hase": "trommelhase", "bombe": "bombenschleim", "skelett": "skelett", "rollmops": "rollmops", "feuer": "feuerteufel", "pilz": "pilz", "irrlicht": "irrlicht"}
const FUSS := {"banane": Vector2(23, 21), "feder": Vector2(23, 42), "harke": Vector2(22, 50), "falltuer": Vector2(25, 23), "klavier": Vector2(38, 82), "torte": Vector2(23, 44), "kanone": Vector2(26, 48), "drehtuer": Vector2(28, 57), "wippe": Vector2(31, 28), "magnet": Vector2(34, 40), "eimer": Vector2(24, 49), "mausefalle": Vector2(22, 20)}
const EINZEL: Array[String] = ["banane", "torte"] # Requisiten mit nur einem Bild
const GEDAECHTNIS := "user://klappe.json" # entdeckte Kombis
const HEISS: Array[Color] = [Color("fff8e4"), Color("ffe27a"), Color("ffb638"), Color("ff7a2e"), Color("ff4a5e"), Color("ff5fc0")]

enum {WAHL, ANSAGE, DREHEN, SCHLUSS, REGIE, ENDE}

class Darsteller:
	extends Node2D
	var id := ""
	var stufe := 1
	var bild: Node2D
	var zurueck := 0.0
	var ruck := 0.0

class Figurbild:
	extends Node2D
	var s := AnimatedSprite2D.new()
	func _init(name_: String, px: float) -> void:
		var m: Dictionary = Figur.liste["figuren/" + name_]
		s.sprite_frames = load("res://stil/figuren/" + name_ + ".tres")
		s.centered = false
		s.offset = -Vector2(m.fuss[0], m.fuss[1])
		s.scale = Vector2.ONE * px * float(m.get("faktor", 1.0))
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(s)
		spiel("warten")
	func spiel(a: String, neu := false) -> void:
		if not s.sprite_frames.has_animation(a):
			a = "getroffen" if a in ["ko", "witz"] else "warten"
		if neu or s.animation != a or not s.is_playing() and s.sprite_frames.get_animation_loop(a):
			s.play(a)
			s.frame = 0

class Gast:
	var tier := 0
	var ort := Vector2.ZERO
	var stufe := 0
	var ziel := 0
	var takt := 0.0
	var hops := 0.0

var spiel := Klappe.new()
var dreh: Klappe.Dreh
var phase := WAHL
var t := 0.0
var tempo := 1.0
var satt := 0.0
var satt_ziel := 0.0
var saat := 0
var auto := ""
var bildordner := ""
var bild_nr := 0
var rest := 0.0

var kulisse := Node2D.new()
var mat := ShaderMaterial.new()
var truppe := Node2D.new()
var leute := Node2D.new()
var spur := Node2D.new()
var vorn := Node2D.new()
var saal := Node2D.new()
var oben := CanvasLayer.new()
var hinweis: Label
var kopf: Label
var saalzahl: Label
var wunsch: Label # was der Saal in dieser Szene sehen will
var star: Figurbild # wartet beim Umbauen schon auf der Bühne
var rueckblick := ""
var rollenbild := Control.new()
var karten := Control.new()
var klappenbild := Node2D.new()
var klappenarm := Sprite2D.new()
var klappentext := Label.new()
var regisseur: Figurbild
var topf := Sprite2D.new()
var tempoknopf: Button
var schnitt: Button

var darsteller: Array = []
var gestalten := {} # Schurke: Figurbild
var tiefe := {} # Schurke: so weit vorn läuft er
var spuren := {} # Schurke: Array von Orten
var gaeste: Array[Gast] = []
var funken: Array[Dictionary] = []
var zahlen: Array[Dictionary] = []
var gezeigt := 0.0 # so viele Gäste lachen schon
var beben := 0.0
var gewaehlt := "" # Karte in der Hand
var gegriffen := -1 # Gag in der Hand
var zeigt := -1 # Marke unter der Maus
var weg: Array[Dictionary] = []
var weg_fuer := ""
var geist: Node2D # Vorschau des Gags an der Maus
var w := RandomNumberGenerator.new()
var musik := AudioStreamPlayer.new()
var musik_nr := -1
var stimmen: Array[AudioStreamPlayer] = []
var stimme := 0
var zeig := "" # Startoption zum Ansehen: diese Aufgabe oder dieser Star kommt in der Startszene
var zuletzt_ton := {}
var auto_warten := 0.0
var bilder := {}
var letzter_knueller := 0.0
var teile: Array[Dictionary] = [] # Staub, Blasen, Blumen: Bild, Ort, Schwung, Zeit
var kleber := {} # Schurke: was an ihm klebt
var kennt: Array = [] # entdeckte Kombis
var zettel := Control.new() # "Neue Kombi" oben im Bild
var zettel_t := 9.0
var zettel_text: Label
var buch: Panel
var buchknopf: Button
var welle := 9.0 # La-Ola im Saal
var welle_von := 0.0

func _ready() -> void:
	if Figur.liste.is_empty():
		Figur.liste = JSON.parse_string(FileAccess.get_file_as_string("res://stil/uebersicht.json"))
	get_window().title = "Klappe! (Versuch)"
	saat = int(Time.get_unix_time_from_system())
	var ab := 0
	for a in OS.get_cmdline_user_args():
		var p := a.split("=")
		match p[0]:
			"auto": auto = p[1]
			"seed": saat = int(p[1])
			"tempo": tempo = float(p[1])
			"bild": bildordner = p[1]
			"szene": ab = int(p[1]) - 1
			"zeig": zeig = p[1]
	w.seed = saat
	mat.shader = preload("res://scripts/klappe_grau.gdshader")
	add_child(kulisse)
	add_child(truppe)
	add_child(spur)
	add_child(leute)
	vorn.z_index = 8
	add_child(vorn)
	saal.z_index = 7
	add_child(saal)
	spur.draw.connect(_male_spur)
	vorn.draw.connect(_male_vorn)
	saal.draw.connect(_male_saal)
	_rahmen()
	_gaeste()
	oben.layer = 2
	add_child(oben)
	_anzeigen()
	var filmlage := CanvasLayer.new()
	filmlage.layer = 1
	add_child(filmlage)
	var f := Film.new()
	Film.staerke = 1
	filmlage.add_child(f)
	set_meta("film", f)
	musik.volume_db = -11.0
	add_child(musik)
	for i in 10:
		var s := AudioStreamPlayer.new()
		add_child(s)
		stimmen.append(s)
	if auto == "" and FileAccess.file_exists(GEDAECHTNIS):
		var g: Variant = JSON.parse_string(FileAccess.get_file_as_string(GEDAECHTNIS))
		if g is Dictionary:
			for paar: Variant in g.get("kombis", []):
				if paar is String and Klappe.KOMBIS.has(paar):
					kennt.append(paar)
	_neues_spiel(ab)

func _neues_spiel(ab := 0) -> void:
	spiel = Klappe.new()
	spiel.neu(saat)
	for i in ab:
		for n in 3:
			KlappeBot.tu(spiel, KlappeBot.zug(spiel, "klug", w))
			spiel.ziehen()
		spiel.regie.append(spiel.regie_angebot()[0])
		spiel.naechste_szene()
	if zeig != "" and ab > 0:
		var s: Dictionary = Klappe.PLAN[ab].duplicate(true)
		if Klappe.STARS.has(zeig):
			spiel._star(s, zeig)
		else:
			spiel._wunsch(s, ab, zeig)
		spiel.szenen[ab] = s
		spiel.siegel = -1
		spiel._versiegeln({})
	_szene_auf()

func _szene_auf() -> void:
	_kulisse_bauen(spiel.szenen[spiel.szene].welt)
	satt_ziel = 0.0
	satt = 0.0
	for g in gaeste:
		g.ziel = 0
	_musik(spiel.szene)
	rueckblick = ""
	_wahl()

func _musik(n: int) -> void:
	if n == musik_nr:
		return
	musik_nr = n
	var s: AudioStreamOggVorbis = load(["res://ton/musik-schleich-voll1.ogg", "res://ton/musik-loeffel-voll2.ogg", "res://ton/musik-tour-voll1.ogg", "res://ton/musik-tour-voll2.ogg", "res://ton/musik-tour-voll3.ogg", "res://ton/musik-tour-voll4.ogg"][n])
	s.loop = true
	musik.stream = s
	musik.play()

func _ton(name_: String, hoehe := 1.0, laut := -6.0, pause := 0.05) -> void:
	var jetzt := Time.get_ticks_msec() / 1000.0
	if jetzt - float(zuletzt_ton.get(name_, -9.0)) < pause:
		return
	zuletzt_ton[name_] = jetzt
	var s := stimmen[stimme]
	stimme = (stimme + 1) % stimmen.size()
	s.stream = load("res://ton/" + name_ + ".ogg")
	s.pitch_scale = hoehe
	s.volume_db = laut
	s.play()

# --- Aufbau

func _bild(name_: String) -> Texture2D:
	if not bilder.has(name_):
		bilder[name_] = load("res://stil/klappe/" + name_ + ".png") # festhalten, sonst ist es beim Malen schon wieder weg
	return bilder[name_]

func _kulisse_bauen(welt: String) -> void:
	for c in kulisse.get_children():
		c.queue_free()
	var g := Gradient.new()
	g.set_color(0, HIMMEL[welt][0])
	g.set_color(1, HIMMEL[welt][1])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 8
	gt.height = 256
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var himmel := Sprite2D.new()
	himmel.texture = gt
	himmel.centered = false
	himmel.scale = Vector2(1500 / 8.0, 440 / 256.0)
	himmel.position = Vector2(-110, 0)
	himmel.material = mat
	kulisse.add_child(himmel)
	var atlas: Texture2D = load("res://stil/kulissen/" + welt + ".png")
	for k: Array in KULISSE[welt]:
		var r: Array = TEILE[welt][k[0]]
		var s := Sprite2D.new()
		s.texture = atlas
		s.region_enabled = true
		s.region_rect = Rect2(r[0] * 2, r[1] * 2, r[2] * 2, r[3] * 2)
		s.centered = false
		s.offset = Vector2(-r[4] * 2, -(r[3] - r[5]) * 2)
		s.scale = Vector2.ONE * 0.5 * float(k[2])
		s.position = Vector2(k[1], 420)
		s.modulate = Color(0.88, 0.88, 0.94)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.material = mat
		kulisse.add_child(s)
	var boden := Node2D.new()
	boden.material = mat
	var farbe: Color = PLANKEN[welt]
	boden.draw.connect(func() -> void:
		boden.draw_rect(Rect2(-110, 408, 1500, 92), farbe)
		for i in 17:
			var x := -40.0 + i * 85.0
			boden.draw_line(Vector2(640 + (x - 640) * 0.93, 408), Vector2(640 + (x - 640) * 1.05, 500), farbe.darkened(0.35), 2.0, true)
		boden.draw_line(Vector2(-110, 408), Vector2(1390, 408), Ui.INK, 3.0)
		boden.draw_rect(Rect2(-110, 500, 1500, 34), farbe.darkened(0.5))
		boden.draw_line(Vector2(-110, 500), Vector2(1390, 500), Ui.INK, 4.0))
	kulisse.add_child(boden)
	for m in Klappe.MARKEN:
		var s := Sprite2D.new()
		s.texture = _bild("marke")
		s.scale = Vector2.ONE * 0.6
		s.position = Vector2(_x(m), BODEN + 14)
		s.modulate.a = 0.65
		kulisse.add_child(s)

func _rahmen() -> void:
	for seite in 2:
		var v := Sprite2D.new()
		v.texture = _bild("vorhang")
		v.centered = false
		v.scale = Vector2(-0.24 if seite == 1 else 0.24, 0.68)
		v.position = Vector2(1332 if seite == 1 else -52, -10)
		v.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(v)
	var o := Sprite2D.new()
	o.texture = _bild("schabracke")
	o.centered = false
	o.scale = Vector2(1.02, 0.5)
	o.position = Vector2(-10, -30)
	o.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(o)
	topf.texture = load("res://stil/kino/topf-suppe.png")
	topf.position = Vector2(1236, BODEN - 40)
	topf.scale = Vector2.ONE * 0.75
	topf.visible = false
	add_child(topf)
	regisseur = Figurbild.new("beschwoerer", 0.62)
	regisseur.position = Vector2(48, 530)
	add_child(regisseur)

func _gaeste() -> void:
	for reihe in 3:
		for i in 20:
			var g := Gast.new()
			g.tier = w.randi() % TIERE.size()
			if gaeste.size() > 0 and gaeste[-1].tier == g.tier:
				g.tier = (g.tier + 1) % TIERE.size()
			g.ort = Vector2(18 + i * 64 + (32 if reihe % 2 == 1 else 0), 598 + reihe * 58)
			g.takt = w.randf() * TAU
			gaeste.append(g)

func _anzeigen() -> void:
	var t_ := Control.new()
	t_.set_anchors_preset(Control.PRESET_FULL_RECT)
	t_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	oben.add_child(t_)
	kopf = _schrift(t_, 26, Ui.PALE, Ui.LOBSTER)
	kopf.position = Vector2(84, 36)
	saalzahl = _schrift(t_, 20, Ui.PALE)
	saalzahl.position = Vector2(84, 97)
	wunsch = _schrift(t_, 21, Ui.GOLD)
	wunsch.position = Vector2(84, 68)
	rollenbild.position = Vector2(1190, 48)
	rollenbild.draw.connect(_male_rollen)
	rollenbild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t_.add_child(rollenbild)
	hinweis = _schrift(t_, 20, Ui.PALE)
	hinweis.position = Vector2(140, 502)
	hinweis.size = Vector2(1000, 30)
	hinweis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	karten.mouse_filter = Control.MOUSE_FILTER_IGNORE
	karten.set_anchors_preset(Control.PRESET_FULL_RECT)
	oben.add_child(karten)
	tempoknopf = _knopf(t_, "Tempo 1x", Vector2(1078, 668), Vector2(92, 38), func() -> void:
		tempo = 1.0 if tempo >= 3.0 else tempo + 1.0
		tempoknopf.text = "Tempo %dx" % int(tempo))
	schnitt = _knopf(t_, "Schnitt!", Vector2(1178, 668), Vector2(92, 38), func() -> void:
		if phase == DREHEN:
			dreh.fertig = true)
	buchknopf = _knopf(t_, "Drehbuch", Vector2(84, 130), Vector2(110, 34), _buch_zeigen)
	zettel.position = Vector2(640, 90)
	oben.add_child(zettel)
	var zk := Panel.new()
	zk.add_theme_stylebox_override("panel", _kasten(Ui.PAPER, Ui.INK, 4))
	zk.position = Vector2(-190, -24)
	zk.size = Vector2(380, 48)
	zk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zettel.add_child(zk)
	zettel_text = _schrift(zk, 23, Ui.INK, Ui.LOBSTER)
	zettel_text.add_theme_constant_override("outline_size", 0)
	zettel_text.size = Vector2(380, 48)
	zettel_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zettel_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	klappenbild.position = Vector2(640, 280)
	oben.add_child(klappenbild)
	var b := Sprite2D.new()
	b.texture = _bild("klappe-brett")
	b.scale = Vector2.ONE * 1.7
	klappenbild.add_child(b)
	klappenarm.texture = _bild("klappe-arm")
	klappenarm.centered = false
	klappenarm.offset = Vector2(-12, -36)
	klappenarm.scale = Vector2.ONE * 1.7
	klappenarm.position = Vector2(-148, -72)
	klappenbild.add_child(klappenarm)
	klappentext.add_theme_font_override("font", Ui.LOBSTER)
	klappentext.add_theme_font_size_override("font_size", 34)
	klappentext.add_theme_color_override("font_color", Ui.PALE)
	klappentext.position = Vector2(-145, -58)
	klappentext.size = Vector2(290, 166)
	klappentext.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	klappentext.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	klappentext.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	klappenbild.add_child(klappentext)
	klappenbild.visible = false

func _schrift(p: Node, n: int, c: Color, f: Font = Ui.TEXT) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", n)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Ui.INK)
	l.add_theme_constant_override("outline_size", 7)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return l

func _kasten(c: Color, rand := Ui.INK, breit := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = rand
	s.set_border_width_all(breit)
	s.set_corner_radius_all(12)
	s.set_content_margin_all(8)
	return s

func _knopf(p: Node, text: String, ort: Vector2, gr: Vector2, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = ort
	b.size = gr
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Ui.TEXT)
	b.add_theme_font_size_override("font_size", 17)
	for z in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(z, Ui.INK)
	b.add_theme_stylebox_override("normal", _kasten(Ui.PAPER, Ui.INK, 3))
	b.add_theme_stylebox_override("hover", _kasten(Ui.GOLD, Ui.INK, 3))
	b.add_theme_stylebox_override("pressed", _kasten(Ui.GOLD, Ui.INK, 3))
	b.pressed.connect(f)
	p.add_child(b)
	return b

func _x(m: float) -> float:
	return LINKS + m * FELD

## Ein Gag als Bild: Figur oder Requisite. Fuß am Ursprung.
func _gagbild(id: String, px := PX) -> Node2D:
	if FIGUREN.has(id):
		return Figurbild.new(FIGUREN[id], px)
	var n := Node2D.new()
	var s := Sprite2D.new()
	s.name = "s"
	s.texture = _bild(id + ("" if id in EINZEL else "-0"))
	s.centered = false
	s.offset = -FUSS[id] * 4.0
	s.scale = Vector2.ONE * px * 0.95
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	n.add_child(s)
	if id == "drehtuer":
		s.scale *= 0.95
	if id == "klavier":
		s.position.y = -190 * px / PX
	return n

func _buehne_bauen() -> void:
	for c in truppe.get_children():
		c.queue_free()
	darsteller.clear()
	for m in Klappe.MARKEN:
		var b: Variant = spiel.buehne[m]
		if b == null:
			darsteller.append(null)
			continue
		var d := Darsteller.new()
		d.id = b.id
		d.stufe = b.stufe
		d.bild = _gagbild(b.id)
		d.add_child(d.bild)
		d.position = Vector2(_x(m), BODEN - (14 if FIGUREN.has(b.id) else 0))
		d.scale = Vector2.ONE * (0.92 + 0.16 * (b.stufe - 1))
		truppe.add_child(d)
		darsteller.append(d)
	topf.visible = "tritt" in spiel.regie

# --- Wählen

func _wahl() -> void:
	phase = WAHL
	t = 0.0
	gewaehlt = ""
	gegriffen = -1
	auto_warten = 1.4
	_leere_leute()
	_buehne_bauen() # was gefressen wurde, steht wieder da
	_star_wartet()
	_karten_zeigen(spiel.angebot, false)
	_weg_neu()
	_kopf_neu()

func _star_wartet() -> void:
	var id: String = spiel.szenen[spiel.szene].get("star", "")
	star = null
	if id == "":
		return
	star = Figurbild.new(Klappe.SCHURKEN[id].figur, _groesse(id))
	star.position = Vector2(_x(3.5 if id == "schattenmann" else -0.7), BODEN + 30)
	star.z_index = 3
	star.spiel("spott")
	leute.add_child(star)

func _groesse(art: String) -> float:
	return PX * (0.72 if art == "koloss" else 0.62 if Klappe.STARS.has(art) else 1.0)

## Was an der letzten Klappe noch gefehlt hat
func _fehlt() -> String:
	var s: Dictionary = spiel.szenen[spiel.szene]
	match String(s.get("wunsch", s.get("star", ""))):
		"atem":
			return "Der Beste kam auf %d am Stück, gebraucht werden %d." % [dreh.laengste, s.ziel]
		"alle":
			var n := 0
			for k in dreh.schurken:
				n += 1 if k.beste < int(s.je) else 0
			return "%s noch keine %d am Stück abbekommen." % ["Einer hat" if n == 1 else "%d haben" % n, s.je]
	return "Letzte Klappe: %d von 60 haben gelacht." % mini(59, int(60.0 * dreh.wert() / float(dreh.ziel())))

func _kopf_neu() -> void:
	var s: Dictionary = spiel.szenen[spiel.szene]
	wunsch.text = s.text
	kopf.text = "Szene %d von %d: %s" % [spiel.szene + 1, spiel.szenen.size(), s.name]
	rollenbild.queue_redraw()

func _karten_zeigen(ids: Array[String], regie: bool) -> void:
	for c in karten.get_children():
		c.queue_free()
	if ids.is_empty():
		return
	for i in ids.size():
		var id := ids[i]
		var k := Button.new()
		k.focus_mode = Control.FOCUS_NONE
		k.size = Vector2(300, 150)
		k.position = Vector2(640 + (i - 1) * 322 - 150, 545)
		k.add_theme_stylebox_override("normal", _kasten(Ui.PAPER))
		k.add_theme_stylebox_override("hover", _kasten(Color("fff6df"), Ui.GOLD, 5))
		k.add_theme_stylebox_override("pressed", _kasten(Color("fff6df"), Ui.GOLD, 5))
		k.set_meta("id", id)
		karten.add_child(k)
		var name_: String = Klappe.REGIE[id].name if regie else Klappe.GAGS[id].name
		var text: String = Klappe.REGIE[id].text if regie else Klappe.GAGS[id].text
		if not regie:
			var b := _gagbild(id, 0.5)
			b.position = Vector2(62, 118)
			if id == "klavier":
				b.get_node("s").position.y = 0
				b.get_node("s").scale *= 0.85
			k.add_child(b)
		else:
			var b := _regiebild(id)
			b.position = Vector2(62, 112)
			k.add_child(b)
		var l := _schrift(k, 25, Ui.INK, Ui.LOBSTER)
		l.add_theme_constant_override("outline_size", 0)
		l.text = name_
		l.position = Vector2(122, 10)
		var e := _schrift(k, 17 if text.length() < 44 else 15, Color("4a3a34"))
		e.add_theme_constant_override("outline_size", 0)
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		e.position = Vector2(122, 46)
		e.size = Vector2(170, 96)
		e.text = text
		k.pressed.connect(func() -> void:
			if regie:
				_regie_nehmen(id)
			elif phase == WAHL:
				gegriffen = -1
				gewaehlt = "" if gewaehlt == id else id
				_ton("kino-papier")
				_hand_neu())

func _hand_neu() -> void:
	for k in karten.get_children():
		if k.has_meta("id"):
			var an: bool = k.get_meta("id") == gewaehlt and gewaehlt != ""
			k.position.y = 527 if an else 545
			k.add_theme_stylebox_override("normal", _kasten(Color("fff6df") if an else Ui.PAPER, Ui.GOLD if an else Ui.INK, 6 if an else 4))
	if geist != null:
		geist.queue_free()
		geist = null
	var id := gewaehlt
	if gegriffen >= 0:
		id = spiel.buehne[gegriffen].id
	if id != "":
		geist = _gagbild(id)
		geist.modulate = Color(1, 1, 1, 0.75)
		geist.visible = false
		truppe.add_child(geist)
	_weg_neu()

func _weg_neu() -> void:
	var b := spiel.buehne
	if zeigt >= 0 and (gewaehlt != "" or gegriffen >= 0 and gegriffen != zeigt):
		var alt := b.duplicate(true)
		if gewaehlt != "":
			spiel.setzen(gewaehlt, zeigt)
		else:
			spiel.umstellen(gegriffen, zeigt)
		b = spiel.buehne
		spiel.buehne = alt
	weg = spiel.probe(b)
	for m in Klappe.MARKEN:
		if darsteller[m] != null:
			darsteller[m].modulate.a = 0.25 if geist != null and (m == zeigt or m == gegriffen) and zeigt >= 0 else 1.0

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_F11:
			get_window().mode = Window.MODE_WINDOWED if get_window().mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		if e.keycode == KEY_ESCAPE:
			gewaehlt = ""
			gegriffen = -1
			if phase == WAHL:
				_hand_neu()
	if phase != WAHL or auto != "" or buch != null:
		return
	if e is InputEventMouseMotion:
		_maus(e.position)
	if e is InputEventMouseButton and e.pressed:
		_maus(e.position)
		if e.button_index == MOUSE_BUTTON_RIGHT:
			gewaehlt = ""
			gegriffen = -1
			_hand_neu()
		elif e.button_index == MOUSE_BUTTON_LEFT and zeigt >= 0:
			_klick(zeigt)

func _maus(p: Vector2) -> void:
	var m := int(roundf((p.x - LINKS) / FELD))
	if p.y < 230 or p.y > 530 or m < 0 or m >= Klappe.MARKEN:
		m = -1
	if m != zeigt:
		zeigt = m
		_weg_neu()

func _klick(m: int) -> void:
	if gewaehlt != "":
		spiel.setzen(gewaehlt, m)
	elif gegriffen >= 0:
		if gegriffen == m:
			gegriffen = -1
			_hand_neu()
			return
		spiel.umstellen(gegriffen, m)
	elif spiel.buehne[m] != null:
		gegriffen = m
		_ton("kino-papier")
		_hand_neu()
		return
	else:
		return
	gewaehlt = ""
	gegriffen = -1
	_hand_neu()
	_ton("kino-stempel")
	_buehne_bauen()
	_ansage()

# --- Drehen

func _ansage() -> void:
	phase = ANSAGE
	t = 0.0
	weg.clear()
	_karten_zeigen([], false)
	klappentext.text = "Szene %d\nKlappe %d" % [spiel.szene + 1, spiel.klappe_nr + 1]
	klappenbild.visible = true
	for g in gaeste:
		g.ziel = 0
	satt_ziel = 0.0
	gezeigt = 0.0

func _los() -> void:
	phase = DREHEN
	t = 0.0
	rest = 0.0
	dreh = spiel.dreh()
	letzter_knueller = 0.0
	_leere_leute()
	leute.y_sort_enabled = false
	var i := 0
	for k in dreh.schurken:
		tiefe[k] = [8.0, 24.0, -6.0, 16.0, 2.0, 32.0][i % 6]
		i += 1
		var f := Figurbild.new(Klappe.SCHURKEN[k.art].figur, _groesse(k.art))
		if k.art == "schattenmann":
			f.scale = Vector2(1.2, 0.02) # kommt aus dem Boden
		f.position = Vector2(-200, BODEN)
		f.z_index = int(tiefe[k] / 8.0) + 1
		leute.add_child(f)
		gestalten[k] = f
		spuren[k] = []
		kleber[k] = {}

func _leere_leute() -> void:
	for c in leute.get_children():
		c.queue_free()
	gestalten.clear()
	spuren.clear()
	kleber.clear()
	teile.clear()
	tiefe.clear()

func _ereignis(e: Dictionary) -> void:
	match String(e.was):
		"lachen":
			var kette: int = e.kette
			var p := _ort(e.wer)
			if kette >= 3:
				letzter_knueller = dreh.zeit
			var fuehrt := true # nur der Längste bekommt eine Zahl, sonst stehen überall welche
			for a: Klappe.Schurke in gestalten:
				if a != e.wer and a.kette > kette and a.zustand in [Klappe.GAG, Klappe.FLIEGT]:
					fuehrt = false
			if kette >= 2 and fuehrt and e.gilt:
				zahlen.append({"p": p + Vector2(0, -118), "t": 0.0, "n": kette})
				if zahlen.size() > 14:
					zahlen.pop_front()
			_ton("gegner-platzt", minf(0.8 + 0.07 * kette, 2.4), -9.0, 0.06)
			var soll := mini(PLAETZE * 3, int(60.0 * dreh.wert() / float(dreh.ziel())))
			var anzahl := clampi(soll - int(gezeigt), 0, 8)
			for i in anzahl:
				_funke(p + Vector2(0, -60), kette)
			gezeigt = maxf(gezeigt, soll)
			satt_ziel = minf(1.0, soll / 60.0)
			if kette >= 5:
				beben = minf(7.0, beben + kette * 0.35)
			_gaeste_wecken(soll)
			if kette >= 6 and soll >= 25 and w.randf() < 0.6:
				_werfen("popcorn")
			if soll >= 120 and w.randf() < 0.35:
				_werfen("blume" if w.randf() < 0.6 else "hut")
			if kette % 10 == 0 and welle > 0.8:
				welle = 0.0
				welle_von = p.x
			if kette == 8:
				regisseur.spiel("jubelt", true)
		"gag":
			var d: Darsteller = darsteller[e.marke]
			d.ruck = 1.0
			if d.bild is Figurbild:
				d.bild.spiel("angriff", true)
				d.zurueck = 0.5
			else:
				d.zurueck = 0.4
				if d.id not in EINZEL:
					d.bild.get_node("s").texture = _bild(d.id + "-1")
			if d.id == "klavier":
				_ton("kessel-getroffen", 1.2, -5.0)
				beben = maxf(beben, 6.0)
				d.zurueck = 0.8
				var s: Sprite2D = d.bild.get_node("s")
				s.position.y = 0
			if d.id == "kraehen":
				var ziel := e.marke as int + 1
				while ziel < Klappe.MARKEN and not dreh._kann(e.wer, ziel):
					ziel += 1
				var tw := create_tween()
				var dauer := (0.35 + 0.12 * (ziel - int(e.marke))) / tempo
				d.bild.position = Vector2(0, -50)
				tw.tween_interval(0.26 / tempo)
				tw.tween_property(d.bild, "position", Vector2((ziel - int(e.marke)) * FELD, -150), dauer * 0.5)
				tw.tween_property(d.bild, "position", Vector2((ziel - int(e.marke)) * FELD, -90), dauer * 0.5)
				tw.tween_property(d.bild, "position", Vector2.ZERO, 0.35 / tempo)
			if d.id == "bombe":
				beben = maxf(beben, 6.0)
				_knall(d.position + Vector2(0, -40))
		"gefressen":
			var d: Darsteller = darsteller[e.marke]
			var tw := create_tween()
			tw.tween_property(d, "scale", Vector2.ZERO, 0.22 / tempo)
			_ton("kino-papier", 0.7, -4.0)
			for i in 7:
				_streuen("staub", d.position + Vector2(0, -30), 1.0)
		"kombi":
			_entdeckt(e.paar, _ort(e.wer))
		"tritt":
			var tw := create_tween()
			topf.rotation = 0.0
			tw.tween_property(topf, "rotation", -0.7, 0.08 / tempo)
			tw.tween_property(topf, "rotation", 0.0, 0.25 / tempo)
			_ton("kessel-getroffen", 1.5, -8.0)
		"wand":
			_ton("kino-stempel", 0.8, -8.0)
			_knall(Vector2(_x(-0.55), BODEN - 60), 0.7, "treffer-gegner")
		"rempler":
			_knall(_ort(e.wer) + Vector2(0, -50), 0.75, "treffer-gruen")
		"plumps":
			_ton("kino-stempel", 0.6, -14.0)

func _knall(p: Vector2, gr := 1.2, art := "explosion-gold") -> void:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = load("res://stil/effekte/" + art + ".tres")
	s.position = p
	s.scale = Vector2.ONE * gr * 0.7
	s.play(s.sprite_frames.get_animation_names()[0])
	s.animation_looped.connect(s.queue_free)
	s.animation_finished.connect(s.queue_free)
	vorn.add_child(s)

func _funke(p: Vector2, kette: int) -> void:
	var g := gaeste[w.randi() % gaeste.size()]
	funken.append({"von": p, "nach": g.ort + Vector2(0, -60), "t": -w.randf() * 0.12, "d": 0.45 + w.randf() * 0.2, "c": _hitze(kette), "p": p})

func _hitze(kette: int) -> Color:
	return HEISS[clampi((kette - 1) / 2, 0, HEISS.size() - 1)]

## soll: 0 bis 180. Bis 60 fängt jeder einmal an zu lachen, danach brüllen immer mehr.
func _gaeste_wecken(soll: int) -> void:
	for i in gaeste.size():
		var g := gaeste[(i * 23) % gaeste.size()] # verstreut statt der Reihe nach
		var neu := 0
		if i < soll:
			neu = 1
		if i < soll - 60:
			neu = 2
		if neu > g.ziel:
			g.ziel = neu

func _ort(k: Klappe.Schurke) -> Vector2:
	var p := Vector2(_x(k.x), BODEN + float(tiefe.get(k, 8.0)))
	if k.zustand == Klappe.FLIEGT:
		var u := clampf(k.t / k.dauer, 0.0, 1.0)
		if k.fall:
			p.x = _x(k.von) if u < 0.4 else _x(k.nach)
			p.y += 60.0 * u if u < 0.4 else -520.0 * (1.0 - (u - 0.4) / 0.6)
		else:
			p.y -= 4.0 * u * (1.0 - u) * k.hoch * 105.0
	return p

func _leute_zeichnen(dt: float) -> void:
	for k: Klappe.Schurke in gestalten:
		var f: Figurbild = gestalten[k]
		var p := _ort(k)
		f.position = p
		f.visible = k.zustand != Klappe.WEG and k.x > -1.15
		f.modulate = Color(0.3, 0.27, 0.32) if k.russ else Color.WHITE
		f.s.speed_scale = 1.0
		f.s.flip_h = false
		f.rotation = 0.0
		var ziel := Vector2.ONE
		var linie: Array = spuren[k]
		var u := clampf(k.t / k.dauer, 0.0, 1.0)
		match k.zustand:
			Klappe.LAEUFT:
				f.spiel("laufen")
				if not k.russ:
					f.modulate = Color(0.78, 0.78, 0.82) # wer nur läuft, tritt zurück
			Klappe.GAG:
				ziel = _im_gag(k, f, u)
			Klappe.FLIEGT:
				ziel = _im_flug(k, f, u, dt)
				linie.append(p + Vector2(0, -45))
			Klappe.LIEGT:
				if k.platt: # Ziehharmonika: platt, dann wackelnd wieder lang
					f.spiel("ko")
					var a := clampf((u - 0.35) / 0.65, 0.0, 1.0)
					ziel = Vector2(1.5 - 0.5 * a, 0.2 + 0.8 * a + 0.35 * sin(k.t * 22.0) * a * (1.0 - a) * 2.0)
				elif f.s.sprite_frames.has_animation("witz") and k.kette >= 3:
					f.spiel("witz") # jeder Schurke hat seine eigene Pointe, ohne das Wölkchen am Ende
					f.s.speed_scale = 0.0
					f.s.frame = 8 + int(u * 13.0)
				else:
					f.spiel("ko")
					f.rotation = sin(k.t * 16.0) * 0.12
		f.scale = f.scale.lerp(ziel, 1.0 - exp(-dt * 20.0))
		_kleben(k, f)
		if linie.size() > (11 if k.zustand == Klappe.FLIEGT else 0):
			linie.pop_front()

## Dreht um die Körpermitte statt um die Füße
func _drehen(f: Figurbild, w_: float) -> void:
	f.rotation = w_
	f.position += Vector2(0, -45) - Vector2(0, -45).rotated(w_)

## Der Moment im Gag, bevor er abfliegt
func _im_gag(k: Klappe.Schurke, f: Figurbild, u: float) -> Vector2:
	f.spiel("getroffen")
	match k.stil:
		"banane": # Beine weg
			_drehen(f, -1.3 * u)
			f.position.y -= 26.0 * u
			return Vector2(1.0, 1.0)
		"feder": # drückt sich ein
			f.position.y -= 20.0 * (1.0 - u)
			return Vector2(1.35, 0.55)
		"geist": # fährt aus der Haut
			f.position += Vector2(w.randf_range(-3, 3), -46.0 * sin(u * PI))
			return Vector2(0.62, 1.6)
		"harke": # Stiel im Gesicht
			f.position.x += 8.0
			return Vector2(0.4, 1.15)
		"golem", "tritt":
			f.position.x += 14.0 * u
			return Vector2(0.55, 1.2)
		"hase": # Trommelwirbel auf dem Kopf
			f.position.y += 5.0 * sin(k.t * 80.0)
			return Vector2(1.3, 0.65)
		"falltuer": # merkt es noch nicht
			f.spiel("laufen")
			f.s.speed_scale = 3.0
			return Vector2.ONE
		"kanone":
			f.position += Vector2(-6, -18)
			_drehen(f, 0.9)
			f.visible = u < 0.35 # steckt im Rohr
			return Vector2(0.7, 0.7)
		"drehtuer":
			f.position.y -= 4.0
			return Vector2(cos(k.t * 34.0), 1.0)
		"feuer":
			f.position.y -= 34.0 * absf(sin(u * PI))
			return Vector2(0.85, 1.25)
		"torte", "eimer":
			f.rotation = -0.3 * u
			return Vector2(0.9, 1.05)
		"klavier":
			return Vector2(1.6, 0.15)
		"magnet":
			f.rotation = 0.4 * u
			return Vector2(1.35, 0.8)
		"irrlicht":
			return Vector2(1.0 + 0.2 * sin(k.t * 50.0), 1.1)
		"mausefalle":
			f.position.y -= 24.0 * absf(sin(k.t * 24.0))
			return Vector2(0.85, 1.2)
		"huhn", "skelett":
			f.rotation = 0.5 * u
			return Vector2(1.1, 0.95)
	f.rotation = sin(k.t * 60.0) * 0.12
	return Vector2(1.25, 0.72)

## So fliegt, rutscht, rollt oder rennt er weiter
func _im_flug(k: Klappe.Schurke, f: Figurbild, u: float, dt: float) -> Vector2:
	f.spiel("getroffen")
	var r := signf(k.nach - k.von)
	var weit := absf(k.nach - k.von)
	if k.fall:
		if u < 0.4:
			f.spiel("laufen")
			f.s.speed_scale = 4.0
			f.modulate.a = clampf((0.4 - u) * 6.0, 0.0, 1.0)
			return Vector2(1.0, 1.0) if u < 0.2 else Vector2(0.6, 1.5)
		return Vector2(0.8, 1.35)
	match k.stil:
		"banane", "eimer": # auf dem Hosenboden, Beine in der Luft
			_drehen(f, -1.35 * r + sin(k.t * 30.0) * 0.08)
			f.position.y += 14.0
			_streuen("tropfen" if k.stil == "eimer" else "staub", f.position, dt * 9.0)
			return Vector2(1.0, 1.1)
		"krake": # Pirouette auf Seife
			_streuen("blase", f.position + Vector2(0, -20), dt * 14.0)
			return Vector2(cos(k.t * 20.0), 1.05)
		"drehtuer": # noch schwindlig
			return Vector2(cos(k.t * 26.0 * (1.0 - u * 0.6)), 1.0)
		"golem", "kanone", "tritt": # gestreckt wie ein Geschoss
			_drehen(f, r * 1.25)
			if k.stil == "kanone":
				_streuen("staub", f.position, dt * 14.0)
			return Vector2(0.8, 1.45)
		"geist", "feuer": # rennt
			f.spiel("laufen")
			f.s.speed_scale = 3.5
			f.s.flip_h = r < 0.0
			_streuen("staub", f.position, dt * 12.0)
			return Vector2(1.0 + 0.1 * sin(k.t * 40.0), 1.15)
		"huhn", "mausefalle", "hase": # hüpft davon
			var n := 2.0 if k.stil == "huhn" else 3.0
			f.position.y -= 40.0 * absf(sin(u * PI * n)) - 12.0 * sin(u * PI)
			f.rotation = 0.25 * sin(u * PI * n * 2.0)
			var a := absf(sin(u * PI * n))
			return Vector2(1.25 - 0.4 * a, 0.7 + 0.5 * a)
		"harke", "irrlicht": # torkelt
			f.spiel("ko")
			f.s.speed_scale = 2.0
			f.rotation = 0.35 * sin(k.t * 14.0)
			return Vector2(1.0, 1.0)
		"rollmops": # wird zur Kugel
			_drehen(f, r * TAU * weit * 0.75 * u)
			f.position.y += 12.0
			_streuen("staub", f.position, dt * 8.0)
			return Vector2(1.05, 0.72)
		"kraehen": # hängt am Kragen
			f.rotation = 0.25 * sin(k.t * 9.0)
			return Vector2(0.9, 1.2)
		"magnet": # wird langgezogen
			_drehen(f, r * 1.4)
			return Vector2(0.75, 1.6)
		"feder", "pilz", "wippe":
			_drehen(f, r * TAU * u)
			return Vector2(0.9, 1.2) if u < 0.25 else Vector2.ONE
	_drehen(f, r * TAU * (2.0 if k.stil == "bombe" else 1.0) * u)
	return Vector2.ONE

## Torte, Flamme und Mausefalle bleiben an ihm hängen, solange die Kette läuft
func _kleben(k: Klappe.Schurke, f: Figurbild) -> void:
	var da: Dictionary = kleber[k]
	for z: Array in [["klecks", k.torte, Vector2(4, -62), 0.34], ["flamme-1", k.brennt, Vector2(-22, -6), 0.5], ["mausefalle-1", k.falle > 0, Vector2(20, -28), 0.36], ["tropfen", k.nass, Vector2(-16, -84), 0.4], ["funke", k.tusch > 1, Vector2(0, -112), 0.4], ["blase", k.seife > 0, Vector2(20, -80), 0.45]]:
		if z[1] and not da.has(z[0]):
			var s := Sprite2D.new()
			s.texture = _bild(z[0])
			s.position = z[2]
			s.scale = Vector2.ONE * float(z[3])
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			f.add_child(s)
			da[z[0]] = s
		elif not z[1] and da.has(z[0]):
			da[z[0]].queue_free()
			da.erase(z[0])
	if da.has("flamme-1"):
		da["flamme-1"].scale = Vector2(0.5 + 0.08 * sin(k.t * 40.0), 0.5 + 0.12 * cos(k.t * 33.0))

func _streuen(bild: String, p: Vector2, wieoft: float) -> void:
	if teile.size() < 90 and w.randf() < wieoft:
		teile.append({"b": bild, "p": p + Vector2(w.randf_range(-10, 10), w.randf_range(-6, 4)), "v": Vector2(w.randf_range(-20, 20), w.randf_range(-50, -15)), "g": -20.0 if bild == "blase" else 40.0, "t": 0.0, "d": 0.55, "gr": w.randf_range(0.2, 0.38), "dreh": 0.0})

## Aus dem Saal fliegt etwas auf die Bühne
func _werfen(bild: String) -> void:
	if teile.size() > 120:
		return
	var g := gaeste[w.randi() % gaeste.size()]
	g.hops = 1.0
	var ziel := Vector2(w.randf_range(80, 1200), w.randf_range(410, 490))
	var v := Vector2((ziel.x - g.ort.x) / 1.1, -560.0 - w.randf() * 120.0)
	teile.append({"b": bild, "p": g.ort + Vector2(0, -60), "v": v, "g": 900.0, "t": 0.0, "d": 1.25, "gr": 0.32 if bild == "popcorn" else 0.42, "dreh": w.randf_range(-7, 7)})

func _entdeckt(paar: String, p: Vector2) -> void:
	_knall(p + Vector2(0, -50), 1.0)
	welle = 0.0
	welle_von = p.x
	if gezeigt >= 25.0:
		for i in 5:
			_werfen("popcorn")
	if paar in kennt:
		return
	kennt.append(paar)
	var d := FileAccess.open(GEDAECHTNIS, FileAccess.WRITE)
	if d != null and auto == "":
		d.store_string(JSON.stringify({"kombis": kennt}))
	zettel_text.text = "Neue Kombi: " + String(Klappe.KOMBIS[paar].name)
	zettel_t = 0.0
	_ton("kiste", 1.1, -8.0)

func _buch_zeigen() -> void:
	if buch != null:
		buch.queue_free()
		buch = null
		return
	buch = Panel.new()
	buch.add_theme_stylebox_override("panel", _kasten(Ui.PAPER, Ui.INK, 6))
	buch.position = Vector2(210, 60)
	buch.size = Vector2(860, 600)
	oben.add_child(buch)
	var titel := _schrift(buch, 32, Ui.RED, Ui.LOBSTER)
	titel.add_theme_constant_override("outline_size", 0)
	titel.position = Vector2(30, 16)
	titel.text = "Drehbuch: %d von %d Kombis gefunden" % [kennt.size(), Klappe.KOMBIS.size()]
	var i := 0
	for paar: String in Klappe.KOMBIS:
		var o := Vector2(30 + (i % 2) * 410, 74 + (i / 2) * 76)
		var da := paar in kennt
		var ids := paar.split(">")
		var a := _schrift(buch, 20, Ui.INK if da else Color("a5937f"))
		a.add_theme_constant_override("outline_size", 0)
		a.position = o
		# der erste Gag steht immer da, sonst wäre es reines Raten
		a.text = "%s: %s, dann %s" % [Klappe.KOMBIS[paar].name, Klappe.GAGS[ids[0]].name, Klappe.GAGS[ids[1]].name] if da else "???: %s, dann ???" % Klappe.GAGS[ids[0]].name
		a.autowrap_mode = TextServer.AUTOWRAP_OFF
		a.add_theme_font_size_override("font_size", 16)
		if da:
			var b := _schrift(buch, 15, Color("7a675c"))
			b.add_theme_constant_override("outline_size", 0)
			b.position = o + Vector2(0, 24)
			b.text = Klappe.KOMBIS[paar].text
		i += 1
	_knopf(buch, "Zu", Vector2(370, 540), Vector2(120, 42), _buch_zeigen)

func _process(delta: float) -> void:
	var dt := delta * tempo
	t += dt
	(get_meta("film") as Film).lauf(delta)
	satt = move_toward(satt, satt_ziel, delta * 0.8)
	mat.set_shader_parameter("satt", satt)
	mat.set_shader_parameter("hell", 0.95 + 0.05 * satt)
	beben = maxf(0.0, beben - delta * 18.0)
	position = Vector2(w.randf_range(-1, 1), w.randf_range(-1, 1)) * beben
	match phase:
		WAHL:
			_wahl_lauf(delta)
		ANSAGE:
			klappenarm.rotation = -0.5 if t < 0.5 else minf(0.0, -0.5 + (t - 0.5) * 9.0)
			klappenbild.scale = Vector2.ONE * minf(1.0, 0.4 + t * 4.0)
			if t >= 0.55 and t - dt < 0.55:
				_ton("kino-stempel", 1.3, -3.0)
			if t > 1.0:
				klappenbild.visible = false
				_los()
		DREHEN:
			rest += dt
			while rest >= Klappe.SCHRITT and not dreh.fertig:
				rest -= Klappe.SCHRITT
				dreh.schritt(Klappe.SCHRITT)
				for e in dreh.ereignisse:
					_ereignis(e)
				dreh.ereignisse.clear()
				_leute_zeichnen(Klappe.SCHRITT)
			if dreh.voll() and dreh.zeit - letzter_knueller > 2.6:
				dreh.fertig = true # Saal ist voll und es passiert nichts Großes mehr
			if dreh.fertig:
				phase = SCHLUSS
				t = 0.0
		SCHLUSS:
			if t > 0.9:
				_auswerten()
	for d: Darsteller in darsteller:
		if d == null:
			continue
		d.ruck = maxf(0.0, d.ruck - dt * 5.0)
		d.bild.scale = Vector2(1.0 + 0.18 * d.ruck, 1.0 - 0.18 * d.ruck)
		if d.zurueck > 0.0:
			d.zurueck -= dt
			if d.zurueck <= 0.0:
				if d.bild is Figurbild:
					d.bild.spiel("warten")
				elif d.id not in EINZEL:
					d.bild.get_node("s").texture = _bild(d.id + "-0")
					if d.id == "klavier":
						d.bild.get_node("s").position.y = -190
	for i in range(funken.size() - 1, -1, -1):
		funken[i].t += delta
		if funken[i].t > funken[i].d:
			funken.remove_at(i)
	for i in range(zahlen.size() - 1, -1, -1):
		zahlen[i].t += delta
		if zahlen[i].t > 0.7:
			zahlen.remove_at(i)
	for i in range(teile.size() - 1, -1, -1):
		var e := teile[i]
		e.t += delta
		e.v.y += e.g * delta
		e.p += e.v * delta
		if e.t > e.d:
			teile.remove_at(i)
	welle += delta
	zettel_t += delta
	zettel.visible = zettel_t < 2.4
	zettel.scale = Vector2.ONE * minf(1.0, 0.5 + zettel_t * 4.0)
	buchknopf.visible = phase == WAHL
	for g in gaeste:
		if g.stufe != g.ziel:
			g.stufe = g.ziel
			g.hops = 1.0
		g.hops = maxf(0.0, g.hops - delta * 3.0)
	_texte()
	tempoknopf.visible = phase in [ANSAGE, DREHEN]
	schnitt.visible = phase == DREHEN and dreh.voll()
	spur.queue_redraw()
	vorn.queue_redraw()
	saal.queue_redraw()
	rollenbild.queue_redraw()
	if bildordner != "": # nur zeichnen, was gespeichert wird. Braucht --fixed-fps, keine GPU-Partikel verwenden
		RenderingServer.render_loop_enabled = Engine.get_process_frames() % 60 >= 54 or Engine.get_process_frames() % 60 == 0
	if bildordner != "" and Engine.get_process_frames() % 60 == 0:
		bild_nr += 1
		get_viewport().get_texture().get_image().save_jpg(bildordner + "/%03d.jpg" % bild_nr, 0.85)

func _wahl_lauf(delta: float) -> void:
	if geist != null:
		geist.visible = zeigt >= 0
		if zeigt >= 0:
			geist.position = Vector2(_x(zeigt), BODEN)
	if auto == "":
		return
	auto_warten -= delta
	if auto_warten <= 0.0:
		KlappeBot.tu(spiel, KlappeBot.zug(spiel, auto, w))
		_buehne_bauen()
		_ansage()

func _texte() -> void:
	var lachen := 0
	for g in gaeste:
		if g.stufe > 0:
			lachen += 1
	saalzahl.text = "Es lachen %d von 60" % lachen
	match phase:
		WAHL:
			if zeigt >= 0 and gewaehlt == "" and gegriffen < 0 and spiel.buehne[zeigt] != null:
				var b: Dictionary = spiel.buehne[zeigt]
				hinweis.text = "%s: %s%s Klicken zum Umstellen." % [Klappe.GAGS[b.id].name, Klappe.GAGS[b.id].text, "" if b.stufe == 1 else " Klappt %dmal je Schurke." % b.stufe]
			elif gewaehlt != "" or gegriffen >= 0:
				hinweis.text = "Auf welche Marke? Die gelbe Linie zeigt, wie der erste Schurke dann stolpert."
			else:
				hinweis.text = (rueckblick + " " if rueckblick != "" else "") + "Ändere eine Sache: neuer Gag oder umstellen."
				if spiel.szene == 0 and spiel.klappe_nr == 0:
					hinweis.text = "Bring den ganzen Saal zum Lachen! Nimm einen Gag und stell ihn auf eine Marke."
				elif spiel.szene == 0 and spiel.klappe_nr == 1:
					hinweis.text = "Landet er gleich im nächsten Gag, statt aufzustehen, lacht der Saal lauter."
				elif spiel.szene == 0 and spiel.klappe_nr == 2:
					hinweis.text = "Den gleichen Gag noch mal draufstellen: Er klappt dann einmal öfter."
		DREHEN:
			hinweis.text = ""
		REGIE:
			hinweis.text = "Der Saal tobt! Such dir einen Trick für den ganzen Film aus."
		_:
			hinweis.text = ""

func _auswerten() -> void:
	var e := spiel.gedreht(dreh)
	match e:
		"weiter":
			_ton("level-up", 1.0, -5.0)
			regisseur.spiel("jubelt", true)
			if spiel.szene + 1 >= spiel.szenen.size():
				_ende(true)
				return
			phase = REGIE
			t = 0.0
			_leere_leute()
			_karten_zeigen(spiel.regie_angebot(), true)
			if auto != "":
				get_tree().create_timer(1.6).timeout.connect(func() -> void: _regie_nehmen(karten.get_child(karten.get_child_count() - 1).get_meta("id")))
		"nochmal":
			regisseur.spiel("wedelt", true)
			rueckblick = _fehlt()
			_wahl()
		"aus":
			_ende(false)

func _regie_nehmen(id: String) -> void:
	if phase != REGIE:
		return
	spiel.regie.append(id)
	_ton("kino-kauf")
	spiel.naechste_szene()
	_szene_auf()

## Schlussplakat. Der Titel kommt von den Gags, die am meisten Lacher gebracht haben.
func _ende(sieg: bool) -> void:
	phase = ENDE
	_leere_leute()
	_karten_zeigen([], false)
	_ton("gewonnen" if sieg else "verloren", 1.0, -4.0)
	var beste := spiel.verdient.keys().filter(func(a: String) -> bool: return Klappe.GAGS.has(a))
	beste.sort_custom(func(a: String, b: String) -> bool: return spiel.verdient[a] > spiel.verdient[b])
	var artikel := {"banane": "die Bananenschale", "golem": "der Golem", "feder": "die Matratze", "geist": "der Geist", "huhn": "das Suppenhuhn", "harke": "die Harke", "kraehen": "die Krähen", "krake": "die Krake", "hase": "der Trommelhase", "bombe": "der Bombenschleim", "falltuer": "die Falltür", "klavier": "das Klavier", "torte": "die Torte", "skelett": "das Skelett", "kanone": "die Kanone", "rollmops": "der Rollmops", "feuer": "der Feuerteufel", "pilz": "der Pilz", "irrlicht": "das Irrlicht", "drehtuer": "die Drehtür", "wippe": "die Wippe", "magnet": "der Magnet", "eimer": "der Wassereimer", "mausefalle": "die Mausefalle"}
	var titel: String = Klappe.SCHURKEN[spiel.szenen[spiel.szene].wer[0]].name
	if beste.size() > 1:
		titel += ", " + artikel[beste[0]] + " und " + artikel[beste[1]]
	elif beste.size() == 1:
		titel += " und " + artikel[beste[0]]
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _kasten(Ui.PAPER, Ui.INK, 6))
	p.size = Vector2(520, 560)
	p.position = Vector2(380, 80)
	karten.add_child(p)
	var o := _schrift(p, 20, Color("7a675c"))
	o.add_theme_constant_override("outline_size", 0)
	var l := _schrift(p, 40, Ui.RED, Ui.LOBSTER)
	l.add_theme_constant_override("outline_size", 0)
	var u := _schrift(p, 19, Ui.INK)
	u.add_theme_constant_override("outline_size", 0)
	u.text = ("Alle sechs Szenen im Kasten." if sieg else "In Szene %d ging der Film aus." % (spiel.szene + 1)) + "\nLängster Stolperer: %d %s am Stück" % [spiel.laengste, "Gag" if spiel.laengste == 1 else "Gags"]
	var y := 22.0
	for z: Array in [[o, 30.0], [l, 150.0]]:
		z[0].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		z[0].position = Vector2(24, y)
		z[0].size = Vector2(472, z[1])
		z[0].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		z[0].vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		y += z[1] + 4
	o.text = "Heute Abend im Kino" if sieg else "Leider nie ins Kino gekommen" # Text zuletzt, sonst bricht er bei Breite null um
	l.text = titel
	u.position = Vector2(24, 412)
	u.size = Vector2(472, 60)
	u.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var held := Figurbild.new(Klappe.SCHURKEN[spiel.szenen[spiel.szene].wer[0]].figur, 0.95)
	held.spiel("getroffen" if sieg else "ko")
	held.position = Vector2(260, 390)
	held.rotation = 0.2 if sieg else 0.0
	p.add_child(held)
	for i in mini(2, beste.size()):
		var b := _gagbild(beste[i], 0.7)
		if beste[i] == "klavier":
			b.get_node("s").position.y = 0
		b.position = Vector2(100 if i == 0 else 420, 395)
		p.add_child(b)
	_knopf(p, "Neuer Film", Vector2(180, 492), Vector2(160, 48), func() -> void:
		saat += 1
		_neues_spiel())

# --- Malen

func _male_spur() -> void:
	for k: Klappe.Schurke in spuren:
		var l: Array = spuren[k]
		var c := _hitze(maxi(1, k.kette))
		for i in range(1, l.size()):
			var u := i / float(l.size())
			c.a = 0.75 * u
			spur.draw_line(l[i - 1], l[i], c, 3.0 + u * minf(26.0, 6.0 + k.kette * 2.4), true)
	if phase == WAHL:
		_male_weg()

func _male_weg() -> void:
	var vorher := Vector2(_x(-0.7), BODEN - 6)
	var c := Color("ffd23c")
	for i in weg.size():
		var p := Vector2(_x(weg[i].x), BODEN - 6)
		var kette: int = weg[i].kette
		if kette == 1 or i == 0: # zu Fuß
			_striche(vorher, p, 0.0, Color(1, 1, 1, 0.55))
		else:
			_striche(vorher, p, -36.0 - 22.0 * absf(p.x - vorher.x) / FELD, Color("ff5fc0") if String(weg[i].get("kombi", "")) != "" else c)
		vorher = p
	if weg.size() > 0 and weg[-1].kette == 0:
		_striche(vorher, Vector2(1290, BODEN - 6), 0.0, Color(1, 1, 1, 0.55))

func _striche(a: Vector2, b: Vector2, hoch: float, c: Color) -> void:
	var n := maxi(6, int(a.distance_to(b) / 9.0))
	var alt := a
	for i in range(1, n + 1):
		var u := i / float(n)
		var p := a.lerp(b, u) + Vector2(0, 4.0 * u * (1.0 - u) * hoch)
		if (i + int(t * 6.0)) % 2 == 0:
			spur.draw_line(alt, p, Ui.INK, 8.0, true)
			spur.draw_line(alt, p, c, 4.0, true)
		alt = p

func _male_vorn() -> void:
	if phase == WAHL:
		var je := {} # Marke: Nummern der Gags, die dort zünden
		for z in weg:
			if z.kette > 0:
				var m := int(z.x)
				je[m] = je.get(m, []) + [z.kette]
		for m: int in je:
			var text := ""
			for n: int in je[m]:
				text += ("" if text == "" else " · ") + str(n)
			_mitte(vorn, text, Vector2(_x(m), BODEN + 38), 26, Ui.GOLD)
		for z in weg:
			if String(z.get("kombi", "")) != "":
				_mitte(vorn, Klappe.KOMBIS[z.kombi].name if z.kombi in kennt else "Kombi?", Vector2(_x(z.x), BODEN - 135), 24, Color("ff8fd4"))
	_male_regeln()
	for m in Klappe.MARKEN:
		var b: Variant = spiel.buehne[m]
		if b != null and b.stufe > 1:
			for i in b.stufe:
				vorn.draw_texture_rect(_bild("funke"), Rect2(_x(m) - 9.0 * b.stufe + i * 18.0, BODEN - 128, 20, 20), false)
	for f in funken:
		if f.t < 0.0:
			continue
		var u: float = f.t / f.d
		var p: Vector2 = (f.von as Vector2).lerp(f.nach, u * u) + Vector2(0, -90.0 * 4.0 * u * (1.0 - u) * 0.5)
		vorn.draw_circle(p, 8.0, Ui.INK, true, -1, true)
		vorn.draw_circle(p, 5.5, f.c, true, -1, true)
	for e in teile:
		var tex := _bild(e.b)
		var gr: Vector2 = tex.get_size() * float(e.gr)
		vorn.draw_set_transform(e.p, float(e.dreh) * float(e.t))
		vorn.draw_texture_rect(tex, Rect2(-gr * 0.5, gr), false, Color(1, 1, 1, clampf((float(e.d) - float(e.t)) * 5.0, 0.0, 1.0)))
	vorn.draw_set_transform(Vector2.ZERO)
	for z in zahlen:
		var u: float = z.t / 0.7
		var n: int = z.n
		var c := _hitze(n)
		c.a = 1.0 - u * u
		_mitte(vorn, str(n), z.p + Vector2(0, -34.0 * u), mini(24 + n * 2, 52), c)

## Scheinwerfer, Absperrungen, Siegel und die Sterne über allen, die ihr Soll geschafft haben
func _male_regeln() -> void:
	if phase == ENDE:
		return
	var s: Dictionary = spiel.szenen[spiel.szene]
	if s.has("licht") and phase != REGIE:
		var a := _x(s.licht[0] - 0.5)
		var b := _x(s.licht[2] + 0.5)
		var m := (a + b) * 0.5
		var c := Color(0.03, 0.02, 0.06, 0.5)
		vorn.draw_colored_polygon(PackedVector2Array([Vector2(-60, -20), Vector2(m - 45, -20), Vector2(a, 500), Vector2(-60, 500)]), c)
		vorn.draw_colored_polygon(PackedVector2Array([Vector2(m + 45, -20), Vector2(1340, -20), Vector2(1340, 500), Vector2(b, 500)]), c)
		vorn.draw_colored_polygon(PackedVector2Array([Vector2(m - 45, -20), Vector2(m + 45, -20), Vector2(b, 500), Vector2(a, 500)]), Color(1.0, 0.93, 0.65, 0.13))
	for m: int in s.get("sperre", []):
		_bock(_x(m))
	if spiel.siegel >= 0 and phase != REGIE:
		for r: float in [-0.35, 0.35]:
			var o := Vector2(_x(spiel.siegel), BODEN - 38)
			var l := Vector2(62, 0).rotated(r)
			vorn.draw_line(o - l, o + l, Ui.INK, 19.0, true)
			vorn.draw_line(o - l * 0.97, o + l * 0.97, Color("ffcf3a"), 13.0, true)
			for i in 5:
				var q := o + l * (-0.8 + i * 0.4)
				vorn.draw_line(q + Vector2(-4, 6), q + Vector2(4, -6), Ui.INK, 5.0, true)
	if s.has("je") and phase in [DREHEN, SCHLUSS]:
		for k: Klappe.Schurke in gestalten:
			if k.beste >= int(s.je) and gestalten[k].visible:
				vorn.draw_texture_rect(_bild("funke"), Rect2(gestalten[k].position + Vector2(-15, -140), Vector2(30, 30)), false)

func _bock(x: float) -> void:
	for r: float in [-1.0, 1.0]:
		vorn.draw_line(Vector2(x + 38 * r, BODEN - 40), Vector2(x + 46 * r, BODEN + 22), Ui.INK, 11.0, true)
		vorn.draw_line(Vector2(x + 38 * r, BODEN - 40), Vector2(x + 46 * r, BODEN + 20), Color("8a6a4c"), 5.0, true)
	vorn.draw_rect(Rect2(x - 54, BODEN - 46, 108, 26), Ui.INK)
	vorn.draw_rect(Rect2(x - 50, BODEN - 42, 100, 18), Ui.PALE)
	for i in 4:
		var l := x - 46 + i * 25.0
		vorn.draw_colored_polygon(PackedVector2Array([Vector2(l, BODEN - 24), Vector2(l + 12, BODEN - 24), Vector2(l + 20, BODEN - 42), Vector2(l + 8, BODEN - 42)]), Ui.RED)

func _mitte(wo: CanvasItem, text: String, p: Vector2, gr: int, c: Color) -> void:
	var b := Ui.LOBSTER.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	var o := p - Vector2(b * 0.5, 0)
	wo.draw_string_outline(Ui.LOBSTER, o, text, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, 9, Color(Ui.INK, c.a))
	wo.draw_string(Ui.LOBSTER, o, text, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, c)

func _male_saal() -> void:
	saal.draw_rect(Rect2(-60, 532, 1400, 240), Color("2a1c24"))
	var dunkel := phase in [WAHL, REGIE]
	var jetzt := Time.get_ticks_msec() / 1000.0
	for i in gaeste.size():
		var g := gaeste[i]
		var tex := _bild("saal-%s-%d" % [TIERE[g.tier], g.stufe])
		var y := 0.0
		if g.stufe > 0:
			y = -absf(sin(jetzt * (9.0 if g.stufe == 1 else 14.0) + g.takt)) * (5.0 if g.stufe == 1 else 13.0)
		y -= sin(g.hops * PI) * 16.0
		var lauf := welle * 1500.0 - absf(g.ort.x - welle_von) # die Welle läuft von der Kombi nach außen
		if welle < 1.4 and lauf > 0.0 and lauf < 330.0:
			y -= 34.0 * sin(lauf / 330.0 * PI)
		var gr := Vector2(200, 264) * 0.42
		saal.draw_texture_rect(tex, Rect2(g.ort + Vector2(-gr.x * 0.5, y - 200 * 0.42), gr), false, Color(0.62, 0.62, 0.68) if dunkel else Color.WHITE)

func _male_rollen() -> void:
	var tex := _bild("rolle")
	for i in spiel.rollen:
		rollenbild.draw_texture_rect(tex, Rect2(-i * 40.0, 0, 42, 42), false)
	var text := "Filmrollen"
	rollenbild.draw_string_outline(Ui.TEXT, Vector2(-40, 60), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Ui.INK)
	rollenbild.draw_string(Ui.TEXT, Vector2(-40, 60), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Ui.PALE)
	if phase == DREHEN: # so viel Film ist noch auf der Rolle
		var u := 1.0 - dreh.zeit / dreh.laenge
		rollenbild.draw_arc(Vector2(21 - (spiel.rollen - 1) * 40.0, 21), 23.0, -PI * 0.5, -PI * 0.5 + TAU * u, 40, Ui.GOLD, 5.0, true)

func _regiebild(id: String) -> Node2D:
	match id:
		"tritt", "zugabe", "krampf":
			var s := Sprite2D.new()
			s.texture = topf.texture if id == "tritt" else _bild("funke" if id == "zugabe" else "saal-katze-2")
			s.scale = Vector2.ONE * (0.55 if id == "tritt" else 0.85 if id == "zugabe" else 0.4)
			s.position = Vector2(0, -34)
			var n := Node2D.new()
			n.add_child(s)
			return n
		"doppel":
			return Figurbild.new("gegner-tintenteufel", 0.5)
		"rempler":
			return Figurbild.new("gegner-koloss", 0.4)
	return _gagbild({"bohnern": "banane", "running": "huhn", "wand": "feder"}[id], 0.5)

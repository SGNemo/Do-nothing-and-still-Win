class_name Kino
extends CanvasLayer
## Der Ort zwischen den Runs: ein leeres, graues Kino, das mit jedem Fortschritt bunter und voller wird.
## Bühne in Bildpunkten von 1280 mal 720, immer mittig im Fenster.

signal start_pressed
signal resume_pressed
signal finish_pressed
signal settings_pressed
signal quit_pressed
signal klang(name: String, db: float)

const FOOT := Vector2(566, 612) # hier steht der Kessel
const SAYINGS: Array[String] = [
	"Heute ist auch noch ein Topf.",
	"Ich hab schon mal vorgeglüht.",
	"Setz dich. Mach nichts. Du kannst das.",
	"Früher war hier jeder Platz besetzt.",
	"Popcorn ist auch nur ein sehr kleiner Bombenschleim.",
	"Wer rührt, fliegt.",
	"Farbe ist wie Suppe. Man braucht Geduld."]
const AFTER_LOSS: Array[String] = [
	"Ein Topf hat keinen schlechten Tag. Nur einen heißen.",
	"Einmal löten, dann geht das wieder.",
	"Morgen wird weitergekocht."]

var save: Save
var running := false # ein angefangener Run wartet
var lost := false
var root := Control.new()
var stage := Control.new()
var props := Control.new() # alles, was sich mit dem Fortschritt ändert
var overlay := Control.new()
var wall := ShaderMaterial.new()
var seats := ShaderMaterial.new()
var film := Film.new()
var licht := Kulisse.Licht.new()
var kettle: Node2D # der Kinokessel
var hops := Vector2.ZERO # Federung des Kessels: Streckung und Tempo
var jubel := 0.0 # so lange hüpft das Publikum noch
var relic_at: Array[Vector2] = []
var crowd := Node2D.new()
var sign_: Marquee
var bubble: Label
var balloon: PanelContainer
var corner: HBoxContainer
var open_panel := "" # aufgaben, buch, relikte, kessel
var tab := 0
var detail: Label
var detail_2: Label
var radius := 90.0
var t := 0.0
var talk := 0.0
var hand := Einstieg.Hand.new()
var tipp := "" # darauf zeigt der Kessel gerade, siehe einstieg.gd
var marken := {} # Tafel -> Fähnchen für Neues
var neue: Array[String] = [] # was auf der offenen Tafel neu ist, Kürzel wie in Save.stand()
var enthuellt: Array[String] = [] # was seit dem Aufschlagen schon ausgepackt wurde
var gewaehlt := false # gerade eine Karte ausgesucht: Die Schleife knallt drauf
var geaendert := false # nach dem Schließen meldet sich die passende Zeile im Kino
var ruhm_war := -1 # zuletzt gezeigter Ruhm, von dort zählt die Leinwand weiter
var eben_offen := false # das Kino ging gerade auf
var lebend: Kinokessel # der gewählte Kessel auf der Tafel
var lauf := {} # Ausrüstung des wartenden Runs
var spots := {} # Tafel -> Stelle im Kino, für den Handschuh

## Lampen rund um das Schild. So viele brennen, wie Fortschritt da ist.
class Marquee extends Control:
	var share := 0.0
	var beat := 0
	func _draw() -> void:
		var p: PackedVector2Array = [Vector2(386, 7), Vector2(894, 7), Vector2(921, 41), Vector2(894, 84), Vector2(386, 84), Vector2(359, 41)]
		var dots: Array[Vector2] = []
		for i in p.size():
			var a := p[i]
			var b := p[(i + 1) % p.size()]
			var n := maxi(1, int(a.distance_to(b) / 25.0))
			for k in n:
				dots.append(a.lerp(b, float(k) / n))
		var lit := int(ceilf(share * dots.size()))
		for i in dots.size():
			var on := (i * 7) % dots.size() < lit
			var c := Color("6f6678") if not on else (Color("fff3b0") if (i + beat) % 3 else Color("ffc93a"))
			if on:
				draw_circle(dots[i], 9.0, Color(c, 0.22), true, -1.0, true)
			draw_circle(dots[i], 5.4, Ui.INK, true, -1.0, true)
			draw_circle(dots[i], 3.8, c, true, -1.0, true)

## Verbindungen zwischen den Relikten
class Lines extends Control:
	const GRAU := Color("a99c84")
	var list: Array = [] # [von, nach, Farbe, ob das Gold erst hineinläuft]
	var wide := 5.0
	var weit := 1.0: # so weit ist das Gold gelaufen
		set(x):
			weit = x
			queue_redraw()
	func _draw() -> void:
		for l: Array in list:
			draw_line(l[0], l[1], Ui.INK, wide + 4.0, true)
			draw_line(l[0], l[1], GRAU if l[3] else l[2], wide, true)
			if l[3] and weit > 0.0:
				var bis: Vector2 = (l[0] as Vector2).lerp(l[1], weit)
				draw_line(l[0], bis, l[2], wide, true)
				if weit < 1.0:
					draw_circle(bis, wide * 1.7, Ui.INK, true, -1.0, true)
					draw_circle(bis, wide * 1.2, Color("fff3b0"), true, -1.0, true)

func _ready() -> void:
	layer = 5
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = Ui.theme()
	add_child(root)
	var back := ColorRect.new()
	back.color = Color("2c2629")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(back)
	stage.set_anchors_preset(Control.PRESET_CENTER)
	stage.offset_left = -640
	stage.offset_right = 640
	stage.offset_top = -360
	stage.offset_bottom = 360
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stage)
	# Das Bild ist 1707 mal 800 groß, sein Nullpunkt liegt 213 links und 40 über der Bühne
	_picture("wand", wall, Rect2(-1280.0 / 6.0, -40, 5120.0 / 3.0, 800))
	sign_ = Marquee.new()
	sign_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(sign_)
	stage.add_child(licht)
	var name_ := Ui.title(stage, str(ProjectSettings.get_setting("application/config/name")), 50, Color("ffe9a0"))
	name_.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	Ui.shadow(name_, 10)
	name_.position = Vector2(340, 12)
	name_.size = Vector2(600, 66)
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	props.set_anchors_preset(Control.PRESET_FULL_RECT)
	props.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(props)
	var shadow := Sprite2D.new()
	shadow.texture = load("res://stil/landschaft/schatten.png")
	shadow.position = FOOT + Vector2(0, -2)
	shadow.scale = Vector2(150.0, 44.0) / shadow.texture.get_size()
	shadow.modulate.a = 0.5
	stage.add_child(shadow)
	kettle = Node2D.new()
	kettle.position = FOOT
	stage.add_child(kettle)
	var poke := Control.new() # wer den Kessel anstupst, bekommt eine Antwort
	poke.position = FOOT + Vector2(-60, -145)
	poke.size = Vector2(120, 145)
	poke.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			hop()
			if tipp == "":
				say())
	stage.add_child(poke)
	stage.add_child(crowd)
	_picture("sitze", seats, Rect2(-1280.0 / 6.0, 606, 5120.0 / 3.0, 160))
	stage.add_child(hand)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner = Ui.line(root, 6)
	root.add_child(overlay)
	corner.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -16
	corner.offset_top = 14
	film.kraft = 0.75
	root.add_child(film)

func _picture(n: String, m: ShaderMaterial, r: Rect2) -> void:
	var p := TextureRect.new()
	p.texture = load("res://stil/kino/%s.png" % n)
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.position = r.position
	p.size = r.size
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.shader = load("res://scripts/kino.gdshader")
	m.set_shader_parameter("groesse", r.size)
	m.set_shader_parameter("versatz", r.position)
	m.set_shader_parameter("mitte", FOOT + Vector2(0, -60))
	p.material = m
	stage.add_child(p)

func open(s: Save, has_run: bool, after_loss := false) -> void:
	save = s
	running = has_run
	lost = after_loss
	show()
	close()
	eben_offen = true
	refresh()
	eben_offen = false
	say()

func _color_radius() -> float:
	return 100.0 + 1050.0 * pow(save.share(), 0.8)

func draw(delta: float) -> void:
	t += delta
	film.lauf(delta)
	radius = lerpf(radius, _color_radius(), minf(1.0, delta * 1.5))
	wall.set_shader_parameter("radius", radius)
	seats.set_shader_parameter("radius", radius)
	if sign_.beat != int(t * 1.6):
		sign_.beat = int(t * 1.6)
		sign_.queue_redraw()
	var step := floorf(t * 12.0) / 12.0
	wall.set_shader_parameter("zeit", step)
	licht.lauf(t)
	var d := minf(delta, 0.033)
	hops.y += (-hops.x * 340.0 - hops.y * 11.0) * d
	hops.x += hops.y * d
	if is_instance_valid(kettle):
		if kettle is Kinokessel:
			(kettle as Kinokessel).lauf(d)
		kettle.scale = Vector2(1.0 - hops.x * 0.6, 1.0 + hops.x)
		kettle.position.y = FOOT.y - maxf(0.0, hops.x) * 60.0
	if is_instance_valid(lebend):
		lebend.lauf(d)
	jubel = maxf(0.0, jubel - delta)
	for s: Node2D in crowd.get_children():
		s.position.y = s.get_meta("sitz") - absf(sin(t * 9.0 + s.position.x)) * 16.0 * minf(1.0, jubel)
	talk -= delta
	if talk < 0.0:
		say()

func say() -> void:
	talk = 14.0
	if bubble == null:
		return
	var text := SAYINGS[randi() % SAYINGS.size()]
	if save.note != "":
		text = save.note
		save.note = ""
		talk = 25.0
	elif lost:
		text = AFTER_LOSS[randi() % AFTER_LOSS.size()]
		lost = false
	elif Einstieg.erster_run(save):
		text = "Leer hier. Koch was, dann kommt schon jemand."
	elif tipp != "":
		text = Einstieg.TEXT[tipp]
	elif not running and not save.neu("filme").is_empty():
		text = "Wir haben einen neuen Film! Rechts kannst du ihn aussuchen."
	bubble.text = text
	if is_instance_valid(balloon):
		Kulisse.plopp(balloon, 0.0, 0.6)
		hops.y -= 1.6

func hop() -> void:
	hops.y -= 3.4

# ---------------------------------------------------------------- Kino

func refresh() -> void:
	Ui.clear(props)
	Ui.clear(corner)
	spots.clear()
	_corner()
	_kettle_and_crowd()
	marken.clear()
	if Einstieg.im_kino(save, "aufgaben"):
		_posters()
	if Einstieg.im_kino(save, "relikte"):
		_screen()
	else:
		_first_screen()
	if Einstieg.im_kino(save, "buch"):
		_book()
	if not save.data.get("laeufe", []).is_empty(): # Rückblick auf die letzten Runs
		_tag(Rect2(24, 514, 142, 34), "Letzte Runs", "zettel", 1)
	_programm()
	_ticket()
	_blase()
	_point()
	sign_.share = maxf(0.08, save.share())
	sign_.queue_redraw()
	if open_panel != "":
		show_panel(open_panel, tab)

func _corner() -> void:
	_round("Einstellungen", "regler", settings_pressed)
	_round("Beenden", "ende", quit_pressed)

## Runder Knopf mit Zeichen, derselbe wie im Kampf
func _round(text: String, sign_name: String, what: Signal) -> Button:
	var b := Requisite.Knopf.new(sign_name)
	b.text = text
	b.pressed.connect(func() -> void: what.emit())
	corner.add_child(b)
	return b

static var sizes := {}

static func _sprite(n: String, into: Node, at: Vector2, zoom: float, anim: String) -> AnimatedSprite2D:
	if sizes.is_empty():
		sizes = JSON.parse_string(FileAccess.get_file_as_string("res://stil/uebersicht.json"))
	var m: Dictionary = sizes[n]
	var s := AnimatedSprite2D.new()
	s.sprite_frames = load("res://stil/%s.tres" % n)
	s.centered = false
	s.offset = -Vector2(m.fuss[0], m.fuss[1])
	s.scale = Vector2.ONE * zoom * float(m.get("faktor", 1.0))
	s.position = at
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	into.add_child(s)
	s.play(anim)
	return s

func _kettle_and_crowd() -> void:
	var at := kettle.get_index()
	stage.remove_child(kettle)
	kettle.queue_free()
	kettle = Kinokessel.new(Meta.POTS[save.pot()].bild, clampi(int(save.share() * 4.0), 0, 3), 1.25)
	kettle.position = FOOT
	stage.add_child(kettle)
	stage.move_child(kettle, at)
	Ui.clear(crowd)
	# Wen man kennt, der sitzt im Publikum, jede Art auf ihrem Platz: die Mischungen hinten, die Truppen vorn.
	const CHAIRS: Array[int] = [3, 8, 2, 9, 4, 10, 1, 7, 11, 0, 5, 6]
	for chapter: int in [1, 0]:
		for k in CHAIRS.size():
			if save.in_book(chapter, k):
				var seat := CHAIRS[k]
				var s := _sprite("figuren/" + World.TROOP[k + chapter * Sim.KINDS], crowd, Vector2(44 + seat * 106 + chapter * 46, 712 - chapter * 6), 0.72 - chapter * 0.34, "warten")
				s.frame = (k * 5) % 12
				s.flip_h = seat > 5
				s.set_meta("sitz", s.position.y)

func _spot(r: Rect2, panel: String, at_tab := -1, back := Color.TRANSPARENT) -> Button:
	var b := Button.new()
	b.position = r.position
	b.size = r.size
	if back.a > 0.0:
		Ui.paint(b, back, Color.WHITE, 6)
	else: # unsichtbar, beim Überfahren ein goldener Rahmen
		for st: String in ["normal", "pressed", "disabled"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		var h := Ui.box(Color(Ui.GOLD, 0.14), Ui.GOLD, 10, 4)
		h.wurf = Vector2.ZERO
		b.add_theme_stylebox_override("hover", h)
	b.pressed.connect(func() -> void: show_panel(panel, at_tab))
	props.add_child(b)
	Feder.an(b, 0.01)
	if not spots.has(panel):
		spots[panel] = b
	return b

func _fill(b: Control, pad := 8, sep := 4) -> VBoxContainer:
	var v := Ui.rows(b, sep)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = pad
	v.offset_right = -pad
	v.offset_top = pad
	v.offset_bottom = -pad
	return v

## Die drei nächsten Aufgaben, darüber der Weg zu allen
func _posters() -> void:
	var ids := save.suggested().slice(0, 2 if Ui.gross else 3) # große Schrift: zwei hohe statt drei flache
	var hoch := 137 if Ui.gross else 88
	var all := _tag(Rect2(24, 90, 276, 38), "%s  %d/%d" % [tr("Aufgaben"), save.data.aufgaben.size(), Meta.TASKS.size()], "aufgaben")
	spots.alle = all
	_marke(all, "aufgaben", tr("%d geschafft!") % save.neu("aufgaben").size(), -24.0)
	for i in ids.size():
		var task := Meta.task(ids[i])
		var b := _poster(Rect2(24, 138 + i * (hoch + 7), 276, hoch), task.art, Kulisse.ART_FARBE[task.art], Ui.PAPER)
		b.bild = Rect2(8, 9, 70, 70)
		b.nagel = false
		var pic := Icon.make(Ui.reward_pic(task.lohn), 54)
		pic.disc = Color("fff0c0")
		pic.position = Vector2(16, 17)
		pic.size = Vector2(54, 54)
		b.add_child(pic)
		var v := Ui.rows(b, -1)
		v.position = Vector2(86, 2)
		v.size = Vector2(184, hoch - 6)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		_passt(Ui.title(v, task.name, 21, Ui.INK), 184)
		Ui.block(v, Ui.task_text(task), 14, Ui.INK, 184, false).add_theme_constant_override("line_spacing", -3)
	if ids.is_empty():
		var e := _poster(Rect2(24, 138, 276, 278), 0, Ui.RED, Ui.PAPER)
		e.bild = Rect2(9, 9, 258, 260)
		var ev := _fill(e)
		ev.alignment = BoxContainer.ALIGNMENT_CENTER
		ev.add_child(Icon.make("@z-haken", 90))
		Ui.shadow(Ui.block(ev, "Alles geschafft!", 30, Color("fff6dd"), 200), 8).add_theme_font_override("font", Ui.LOBSTER)

## Schrift so weit verkleinern, dass die Zeile hineinpasst. In jeder Sprache.
func _passt(l: Label, breit: float, klein := 13) -> Label:
	var f := l.get_theme_font("font")
	var n := l.get_theme_font_size("font_size")
	while n > klein and f.get_string_size(tr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, n).x > breit:
		n -= 1
	l.add_theme_font_size_override("font_size", n)
	return l

## Rotes Fähnchen: Hier gibt es etwas, das du noch nicht gesehen hast. Verschwindet, sobald man nachsieht.
func _marke(b: Control, was: String, text := "Neu!", hoch := -13.0) -> void:
	if not save.neu(was).is_empty():
		marken[was] = _faehnchen(b, text, Vector2(8, hoch))
		if eben_offen: # eins nach dem anderen
			Kulisse.plopp(marken[was], 0.5 + marken.size() * 0.16, 0.2)

static func _faehnchen(b: Control, text: String, ab := Vector2(8, -13), schrift := 17) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", Ui.box(Ui.RED, Ui.INK, 8, 0).rand_innen(10, 0))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pc)
	Ui.shadow(Ui.title(pc, text, schrift, Color("fff3d6")), 5)
	pc.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pc.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pc.offset_right = ab.x
	pc.offset_top = ab.y
	pc.offset_bottom = ab.y # nur so hoch wie der Text
	pc.offset_transform_enabled = true
	pc.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	pc.offset_transform_rotation = 0.05
	return pc

func _poster(r: Rect2, at_tab: int, back: Color, paper: Color) -> Kulisse.Plakat:
	var b := Kulisse.Plakat.new()
	b.position = r.position
	b.size = r.size
	b.farbe = back
	Ui.paint(b, paper, Color("fff9e8"), 3)
	b.pressed.connect(func() -> void: show_panel("aufgaben", at_tab))
	props.add_child(b)
	var f := Feder.an(b, 0.05)
	f.haengt(randf_range(0.008, 0.024) * (1.0 if int(r.position.x + r.position.y) % 4 < 2 else -1.0))
	if not spots.has("aufgaben"):
		spots["aufgaben"] = b
	return b

## Mitte eines Relikts in einem Baum von 1 mal 1 je Ast
static func _node_at(i: int) -> Vector2:
	return [Vector2(0.5, 0.09), Vector2(0.25, 0.36), Vector2(0.75, 0.36), Vector2(0.5, 0.63), Vector2(0.5, 0.9)][i % 5]

static func _tree_lines(into: Control, have: Array[int], where: Callable, wide: float, frisch: Array, liste: Array) -> Lines:
	var l := Lines.new()
	l.wide = wide
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i: int in liste:
		for n: int in Meta.NEED[i % 5]:
			var from := i - i % 5 + n
			l.list.append([where.call(from), where.call(i), Ui.GOLD if have.has(from) and have.has(i) else Lines.GRAU, have.has(from) and have.has(i) and (frisch.has(from) or frisch.has(i))])
	into.add_child(l)
	return l

## Ein Relikt oder die nächste Rolle einer Truppe, für die Leinwand
func _ding(relikt_: int, k: int) -> Dictionary:
	if k < 0:
		return {"name": Meta.RELICS[relikt_].name, "text": Meta.RELICS[relikt_].text, "bild": Ui.RELIC_PIC[relikt_], "preis": Meta.cost(relikt_)}
	var r := save.rollen(k) + 1
	return {"name": Variante.titel(k, r), "text": Variante.von(k, r).text, "bild": "t%d" % k, "preis": Variante.PREIS[r]}

## Auf der Leinwand: wie viel Ruhm da ist und was man dafür bekommt. Den ganzen Baum zeigt erst die Tafel.
func _screen() -> void:
	var b := _spot(Rect2(412, 146, 456, 278), "relikte")
	var have := save.relics()
	var free := save.glory_free()
	var offen: Array = range(Meta.RELICS.size()).filter(func(i: int) -> bool: return not have.has(i) and Meta.reachable(i, have))
	offen.sort_custom(func(x: int, y: int) -> bool: return Meta.cost(x) < Meta.cost(y) or Meta.cost(x) == Meta.cost(y) and x < y)
	var can: Array = offen.filter(func(i: int) -> bool: return Meta.cost(i) <= free)
	var v := _fill(b, 8, 2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var row := Ui.line(v, 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(Icon.make("@z-ruhm", 50))
	var zahl := Ui.title(row, tr("%d Ruhm") % free, 44, Ui.INK)
	if eben_offen and ruhm_war >= 0 and ruhm_war < free:
		_zaehlen(zahl, ruhm_war, free, 0.5, 0.9)
		Kulisse.plopp(row.get_child(0), 0.45, 1.6)
	ruhm_war = free
	# Neben den Relikten steht immer auch eine Rolle, die sich eine Truppe leisten kann
	var dinge: Array = can.map(func(i: int) -> Dictionary: return _ding(i, -1))
	var truppen: Array = range(Sim.KINDS).filter(func(k: int) -> bool: return save.rolle_zu_haben(k))
	if not truppen.is_empty():
		dinge.insert(mini(2, dinge.size()), _ding(-1, truppen[int(save.data.zahlen.runs) % truppen.size()]))
	var lernt: Array = save.troops().filter(func(k: int) -> bool: return save.rollen(k) < 2)
	lernt.sort_custom(func(x: int, y: int) -> bool: return save.rollen(x) < save.rollen(y) or save.rollen(x) == save.rollen(y) and x < y)
	if not dinge.is_empty():
		Ui.block(v, "Dafür bekommst du zum Beispiel:" if dinge.size() > 3 else "Dafür bekommst du:", 19, Color("b0301c"))
		var h := Ui.line(v, 4)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		for d: Dictionary in dinge.slice(0, 3):
			var k := Ui.rows(h, 0)
			k.custom_minimum_size.x = 140
			Erklaerung.an(k, func() -> Dictionary: return Erklaerung.zettel(d.name, [Erklaerung.zeile(d.text)], d.bild, "", Ui.GOLD), Vector2.DOWN)
			var ic := Icon.make(d.bild, 76)
			ic.disc = Color("a9dc6a")
			k.add_child(ic)
			var n := Ui.title(k, d.name, 20, Ui.INK)
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_passt(n, 138)
			Ui.block(k, tr("%d Ruhm") % d.preis, 16, Color("3f7a22"))
	elif not offen.is_empty() or not lernt.is_empty():
		var d := _ding(offen[0], -1) if not offen.is_empty() else _ding(-1, lernt[0])
		if not lernt.is_empty() and _ding(-1, lernt[0]).preis < d.preis:
			d = _ding(-1, lernt[0])
		Ui.block(v, "Als Nächstes:", 19, Ui.PAPER_DIM)
		var h := Ui.line(v, 14)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		var ic := Icon.make(d.bild, 76)
		ic.disc = Color("cfc3a6")
		h.add_child(ic)
		var k := Ui.rows(h, 4)
		k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		Ui.title(k, d.name, 26, Ui.INK)
		_balken(k, 230, float(free) / d.preis)
		Ui.label(k, tr("Noch %d Ruhm") % (d.preis - free), 17, Color("8a4a24"))
	else:
		Ui.block(v, "Alles gelernt, alles leuchtet!", 28, Color("3f7a22")).add_theme_font_override("font", Ui.LOBSTER)
	Ui.block(v, tr("%d von %d Relikten gehören dir") % [have.size(), Meta.RELICS.size()], 16, Ui.PAPER_DIM)

## Zahl läuft vom alten zum neuen Wert
func _zaehlen(l: Label, von: int, bis: int, warte: float, dauer: float) -> void:
	var setz := func(x: float) -> void: l.text = tr("%d Ruhm") % roundi(x)
	setz.call(von)
	var tw := l.create_tween()
	tw.tween_interval(maxf(0.01, warte))
	tw.tween_method(setz, float(von), float(bis), dauer).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)

static func _balken(p: Node, breit: float, anteil: float, hoch := 18.0) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(breit, hoch)
	bar.max_value = 1.0
	bar.step = 0.001
	bar.value = anteil
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var voll := Ui.box(Ui.GOLD, Ui.INK, 8, 0)
	voll.wurf = Vector2.ZERO
	bar.add_theme_stylebox_override("fill", voll)
	p.add_child(bar)
	return bar

## Vor dem ersten Run: Zwischentitel wie im Stummfilm statt Relikten
func _first_screen() -> void:
	var v := Ui.rows(props, 14)
	v.position = Vector2(424, 172)
	v.custom_minimum_size = Vector2(432, 226)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	Ui.block(v, "Ein Kessel zieht los.", 36, Ui.INK, 420).add_theme_font_override("font", Ui.LOBSTER)
	Ui.block(v, "Er kocht sich seine eigene Truppe, und die kämpft ganz von allein.", 20, Ui.INK, 420)
	Ui.block(v, "Du suchst nur die Zutaten aus.", 20, Color("b0301c"), 420)

## Der Handschuh zeigt auf das Nächste, was ein neuer Spieler noch nicht kennt.
func _point() -> void:
	tipp = Einstieg.kino_tipp(save) if not running else ""
	match tipp:
		"k-relikte":
			hand.zeig(spots.relikte, Vector2.LEFT, 0.3)
		"k-aufgaben":
			hand.zeig(spots.alle, Vector2.RIGHT)
		"k-buch":
			hand.zeig(spots.buch, Vector2.RIGHT)
		"k-kessel":
			hand.zeig(spots.kessel, Vector2.LEFT)
		"k-stufe":
			hand.zeig(spots.stufe, Vector2.LEFT)
		_:
			hand.zeig(spots.start if Einstieg.erster_run(save) else null, Vector2.LEFT)

func _tipp_done() -> void:
	if tipp != "":
		Einstieg.merken(save, tipp)
		tipp = ""

func _book() -> void:
	var b := _spot(Rect2(24, 428, 276, 80), "buch", -1, Ui.PAPER)
	var pic := TextureRect.new()
	pic.texture = load("res://stil/kino/buch.png")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.position = Vector2(6, 4)
	pic.size = Vector2(104, 72)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	var v := Ui.rows(b, -2)
	v.position = Vector2(118, 6)
	v.size = Vector2(150, 68)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_passt(Ui.title(v, "Rezeptbuch", 25, Ui.INK), 148)
	Ui.label(v, tr("%d von %d") % [save.book_count(), Meta.book_total()], 16, Ui.PAPER_DIM)
	_marke(b, "buch", tr("%d neu") % save.neu("buch").size())

## Rechts steht alles, was den nächsten Run ausmacht, darunter der Startknopf. Wartet ein Run, steht hier, womit er läuft.
func _programm() -> void:
	var l: Dictionary = save.load_out() if not running else lauf
	if l.is_empty():
		return
	var film_: Dictionary = Meta.WORLDS[Meta.world_index(str(l.get("welt", "")))]
	var stufe := clampi(int(l.get("stufe", 0)), 0, Meta.STUFEN.size() - 1)
	var pot: Dictionary = Meta.POTS[clampi(int(l.get("pot", 0)), 0, Meta.POTS.size() - 1)]
	var zeilen: Array = [] # Tafel, Bild, Überschrift, Wert, dazu Name und Text für den Zettel unter der Maus
	if Einstieg.im_kino(save, "filme"):
		zeilen.append(["filme", "@plakat-" + film_.id, "Film", tr(film_.genre), film_.name, film_.text])
	if Einstieg.im_kino(save, "kessel"):
		zeilen.append(["kessel", "@topf-" + pot.id, "Kessel", tr(pot.name), pot.name, pot.text])
	if int(save.data.stufe_frei) > 0 and film_.id != "krimi": # die Probe gibt es nur in einer Schwierigkeit
		zeilen.append(["stufe", "@z-ruhm", tr("Vorstellung") + (" · " + _stufe_pay(stufe) if stufe > 0 else ""), tr(Meta.STUFEN[stufe].name), Meta.STUFEN[stufe].name, Meta.STUFEN[stufe].text])
	if not running and not save.data.zettel.is_empty():
		var an := int(save.data.zettel_an)
		zeilen.append(["zettel", "@z-karten", "Merkzettel", tr("Keiner") if an < 0 else ""])
	if zeilen.is_empty():
		return
	const HOCH := 78
	var tafel := Panel.new()
	var h := zeilen.size() * (HOCH + 5) + 44
	tafel.position = Vector2(950, 478 - h)
	tafel.size = Vector2(312, h)
	tafel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tafel.add_theme_stylebox_override("panel", Ui.box(Color("5a2f36"), Ui.INK, 12, 0))
	props.add_child(tafel)
	var kopf := Ui.shadow(Ui.title(tafel, "Dieser Run wartet" if running else "Nächster Run", 27, Color("fff3d6")), 7)
	kopf.position = Vector2(0, 2)
	kopf.size = Vector2(312, 38)
	kopf.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in zeilen.size():
		var z: Array = zeilen[i]
		var b := _spot(Rect2(959, tafel.position.y + 41 + i * (HOCH + 5), 294, HOCH), z[0], -1, Ui.PAPER)
		b.disabled = running
		if z.size() > 5:
			Erklaerung.an(b, func() -> Dictionary: return Erklaerung.zettel(z[4], [Erklaerung.zeile(z[5])], z[1]), Vector2.LEFT)
		var pic := Icon.make(z[1], 68)
		pic.position = Vector2(7, 5)
		pic.size = Vector2(68, 68)
		b.add_child(pic)
		var v := Ui.rows(b, -3)
		v.position = Vector2(84, 4)
		v.size = Vector2(180, HOCH - 8)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		_passt(Ui.label(v, z[2], 15, Ui.PAPER_DIM), 176)
		var wert := Ui.title(v, z[3], 25, Ui.INK)
		wert.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_passt(wert, 172, 15)
		if z[3] == "": # Merkzettel: Bilder statt langer Namen
			wert.hide()
			_zettel_bilder(v, save.data.zettel[int(save.data.zettel_an)])
		if not running:
			var pfeil := Pfeil.new()
			pfeil.position = Vector2(272, HOCH * 0.5)
			b.add_child(pfeil)
			_marke(b, z[0])

## Die Truppen eines Merkzettels in einer Zeile, höchstens vier Bilder breit
func _zettel_bilder(p: Node, z: Dictionary) -> void:
	var arten: Array = z.karten.filter(func(id: String) -> bool: return id[0] == "t")
	var reihe := Ui.line(p, 3)
	for id: String in arten.slice(0, 4 if arten.size() == 4 else 3):
		reihe.add_child(Icon.make(id, 42))
	if arten.size() > 4:
		Ui.title(reihe, "+%d" % (arten.size() - 3), 22, Ui.INK).size_flags_vertical = Control.SIZE_SHRINK_CENTER

## Kleiner Haken nach rechts: Hier lässt sich etwas ändern
class Pfeil extends Node2D:
	func _draw() -> void:
		Tusche.pinsel(get_canvas_item(), PackedVector2Array([Vector2(-4, -9), Vector2(5, 0), Vector2(-4, 9)]), 4.0, Color(Ui.INK, 0.6))

func _tag(r: Rect2, text: String, panel: String, at_tab := -1) -> Button:
	var b := _spot(r, panel, at_tab, Ui.PAPER)
	Ui.paint(b, Ui.PAPER, Ui.GOLD, 0, Ui.INK, "band")
	b.text = text
	b.add_theme_font_override("font", Ui.LOBSTER)
	Ui.schrift(b, 22 if r.size.y > 36 else 19)
	for st: String in ["normal", "hover", "pressed"]:
		b.get_theme_stylebox(st).set_content_margin_all(2)
	return b

func _ticket() -> void:
	var b := Ui.button(props, "", 30, func() -> void:
		_tipp_done()
		hop()
		jubel = 1.0
		(resume_pressed if running else start_pressed).emit())
	spots.start = b
	b.position = Vector2(950, 488)
	b.size = Vector2(312, 84 if running else 98)
	var ticket := Ui.box(Ui.GOLD, Ui.INK, 12, 8, "ticket")
	ticket.zier = 1
	ticket.zier_farbe = Color("8a5a10", 0.8)
	ticket.dick = 4.5
	Ui.look(b, ticket, Color("ffe27a"))
	(b.get_child(0, true) as Feder).atmen()
	var v := _fill(b, 6, -5)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	Ui.block(v, "Weiterspielen" if running else "Vorhang auf!", 42, Ui.INK, 270).add_theme_font_override("font", Ui.LOBSTER)
	if not running:
		Ui.block(v, "Neuer Run", 16, Ui.INK, 200)
	else:
		var e := Ui.button(props, "Run beenden und Ruhm mitnehmen", 16, func() -> void: finish_pressed.emit())
		e.position = Vector2(950, 580)
		e.size = Vector2(312, 38)

func _blase() -> void:
	var pc := PanelContainer.new()
	pc.position = Vector2(178, 550)
	pc.custom_minimum_size = Vector2(290, 62)
	var air := Ui.box(Color("fffaf0"), Ui.INK, 24, 12, "blase")
	air.zipfel = Vector2(212, -60)
	pc.add_theme_stylebox_override("panel", air)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	props.add_child(pc)
	balloon = pc
	bubble = Ui.block(pc, bubble.text if is_instance_valid(bubble) else "", 16, Ui.INK, 260)
	bubble.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

# ---------------------------------------------------------------- Tafeln

func close() -> void:
	var was := open_panel
	open_panel = ""
	if was != "" and board != null and is_instance_valid(board): # die alte Tafel fährt nach oben weg
		for alt: Control in [veil, board]: # der Schleier geht mit
			overlay.remove_child(alt)
			root.add_child(alt)
			root.move_child(alt, overlay.get_index())
			Kulisse.tot(alt)
		Kulisse.sanft(veil, false, veil.queue_free)
		Kulisse.hoch(board, board.queue_free)
		board = null
	Ui.clear(overlay)
	if geaendert and spots.has(was): # hier steht jetzt, was du ausgesucht hast
		var b: Button = spots[was]
		b.create_tween().tween_callback(func() -> void:
			Feder.von(b).stoss(-5.0, 0.8)
			Kulisse.Knall.bei(b, Vector2(41, 39), 30.0)).set_delay(0.2)
	geaendert = false
	if was != "" and tipp == "": # der nächste Tipp, falls einer wartet
		_point()
		if tipp != "":
			say()

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and open_panel != "" and event.is_pressed() and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

var board: Kulisse.Tafel
var veil: Button # dunkelt das Kino hinter der Tafel ab
var falling := false
var fresh := false # Tafel oder Seite wurde gerade aufgeschlagen

## Ohne Reiter schlägt die Tafel dort auf, wo es etwas Neues oder noch etwas zu tun gibt.
func show_panel(which: String, at_tab := -1) -> void:
	var falls := open_panel != which
	var neu := open_panel == ""
	if at_tab < 0:
		at_tab = _reiter(which)
	falling = falls
	fresh = falls or tab != at_tab
	open_panel = which
	tab = at_tab
	if falls: # beim Aufschlagen gilt Neues als gesehen, die Fähnchen auf der Tafel bleiben bis zum Schließen
		neue = save.neu(which)
		enthuellt.clear()
		geaendert = false
		save.angesehen(which)
		if marken.has(which):
			marken[which].hide()
	if tipp == "k-" + which:
		_tipp_done()
		hand.zeig(null)
	Ui.clear(overlay)
	veil = Button.new() # Klick daneben schließt
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	for st: String in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.08, 0.06, 0.08, 0.72)
		veil.add_theme_stylebox_override(st, s)
	veil.pressed.connect(close)
	overlay.add_child(veil)
	if neu:
		Kulisse.sanft(veil, true)
	var pc := Kulisse.Tafel.new()
	pc.sorte = which
	board = pc
	pc.set_anchors_preset(Control.PRESET_CENTER)
	pc.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	pc.custom_minimum_size = Vector2(1150, 664)
	pc.mouse_filter = Control.MOUSE_FILTER_STOP
	pc.offset_transform_enabled = true
	pc.offset_transform_pivot_ratio = Vector2(0.5, 0.0)
	overlay.add_child(pc)
	if falls:
		Kulisse.fallen(pc)
	var v := Ui.rows(pc, 8)
	var head := Ui.line(v, 10)
	var band := PanelContainer.new()
	band.add_theme_stylebox_override("panel", Ui.box(Ui.RED, Ui.INK, 0, 0, "band").rand_innen(34, 1))
	head.add_child(band)
	Ui.shadow(Ui.title(band, {"aufgaben": "Aufgaben", "buch": "Rezeptbuch", "relikte": ["Relikte", "Regie", "Rollen"][at_tab], "kessel": "Welcher Kessel läuft los?", "stufe": "Welche Vorstellung?", "filme": "Was läuft heute?", "zettel": "Merkzettel" if at_tab == 0 else "Letzte Runs"}[which], 36, Color("fff3d6")), 7)
	Ui.push(head)
	match which:
		"aufgaben":
			_tabs(head, Meta.ARTEN, range(Meta.ARTEN.size()).map(func(a: int) -> bool: return neue.any(func(id: String) -> bool: return Meta.task(id).art == a)))
			_task_page(v)
		"buch":
			_tabs(head, range(Meta.BOOK.size()).map(func(a: int) -> String:
				return tr(Meta.BOOK[a]) if a != at_tab else "%s %d/%d" % [tr(Meta.BOOK[a]), range(Meta.BOOK_SIZE[a]).filter(func(i: int) -> bool: return save.in_book(a, i)).size(), Meta.BOOK_SIZE[a]]), range(Meta.BOOK.size()).map(func(a: int) -> bool: return neue.any(func(id: String) -> bool: return id.begins_with("%d-" % a))))
			_book_page(v)
		"relikte":
			_tabs(head, ["Relikte", "Regie", "Truppen"])
			if tab == 2:
				_rollen_page(head, v)
			else:
				_relic_page(head, v, tab == 1)
		"kessel":
			_pot_page(v)
		"stufe":
			_stufen_page(v)
		"filme":
			_film_page(v)
		"zettel":
			_tabs(head, ["Merkzettel", "Letzte Runs"])
			if tab == 0:
				_zettel_page(v)
			else:
				Rueckblick.seite(self, v)
	var x := Ui.button(head, "Zurück", 18, close)
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Ui.paint(x, Color("e58a80"), Color("ffb3a6"))

func _reiter(which: String) -> int:
	var frisch := save.neu(which)
	match which:
		"aufgaben":
			for a in Meta.ARTEN.size():
				if frisch.any(func(id: String) -> bool: return Meta.task(id).art == a):
					return a
			var offen := save.suggested()
			return int(Meta.task(offen[0]).art) if not offen.is_empty() else 0
		"buch":
			return int(frisch[0].get_slice("-", 0)) if not frisch.is_empty() else 0
	return 0

func _tabs(p: Node, names: Array, frisch: Array = []) -> void:
	for i in names.size():
		var b := Ui.button(p, names[i], 18, func() -> void: show_panel(open_panel, i))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if i == tab:
			Ui.paint(b, Ui.GOLD)
		elif i < frisch.size() and frisch[i]:
			_faehnchen(b, "Neu!", Vector2(6, -19), 14)

func _grid(p: Node, columns: int, gap := 12) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", gap)
	g.add_theme_constant_override("v_separation", gap)
	p.add_child(g)
	return g

func _card(p: Node, sz: Vector2, c: Color, border := Ui.INK) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = sz
	pc.add_theme_stylebox_override("panel", Ui.box(c, border, 10, 10))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(pc)
	return pc

## Karten springen beim Aufschlagen nacheinander auf, schräg angepinnt sind sie immer.
func _pop(k: Control, i: int, tilt := 0.0) -> void:
	k.offset_transform_enabled = true
	k.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	k.offset_transform_rotation = tilt * (1.0 if (i * 7) % 5 < 2 else -1.0) * (0.5 + 0.5 * float((i * 3) % 4) / 3.0)
	if fresh:
		Kulisse.plopp(k, (0.26 if falling else 0.0) + i * 0.018, 0.7)

## Neues steckt beim ersten Aufschlagen in Packpapier und reißt von selbst auf. Hält keinen Klick auf.
func _verhuellen(auf: Control, r: Rect2, id: String, i := 0, laut := true) -> void:
	if not neue.has(id) or enthuellt.has(id):
		return
	var h := Kulisse.Huelle.new()
	h.position = r.position
	h.size = r.size
	h.warte = (0.55 if falling else 0.25) + mini(i, 5) * 0.12
	h.offen = func() -> void:
		if not enthuellt.has(id):
			enthuellt.append(id)
		if laut:
			jubel = 1.2
			klang.emit("kino-papier", -2.0)
	auf.add_child(h)

## Der Haken wird aufgestempelt
func _stempeln(haken: Control, auf: Control, i: int) -> void:
	if not fresh:
		return
	var w := (0.6 if falling else 0.25) + i * 0.14
	Kulisse.plopp(haken, w, 2.6)
	haken.create_tween().tween_callback(func() -> void:
		Kulisse.Knall.bei(auf, haken.position + haken.size * 0.5, 24.0, Color("a9dc6a"))
		klang.emit("kino-stempel", -6.0)).set_delay(w + 0.12)

## Offene Aufgaben groß, erledigte nur noch als Bild in der Leiste darunter
func _task_page(p: Node) -> void:
	var hier := Meta.TASKS.filter(func(t: Dictionary) -> bool: return t.art == tab)
	var fertig := hier.filter(func(t: Dictionary) -> bool: return save.done(t.id))
	var offen := hier.filter(func(t: Dictionary) -> bool: return not save.done(t.id))
	var hot := save.suggested() # Vorschläge zuerst
	offen = offen.filter(func(t: Dictionary) -> bool: return hot.has(t.id)) + offen.filter(func(t: Dictionary) -> bool: return not hot.has(t.id))
	var platz := 556.0 - (84.0 if not fertig.is_empty() else 0.0)
	var zeilen := maxi(1, ceili(offen.size() / 3.0))
	var hoch := minf(168.0, (platz - 14.0 * (zeilen - 1)) / zeilen)
	var eng := zeilen > 3 # vier Reihen: alles eine Spur kleiner
	if offen.is_empty():
		_task_fertig(p, fertig)
		return
	var g := _grid(p, 3, 14)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for i in offen.size():
		var task: Dictionary = offen[i]
		var pc := _card(g, Vector2(356, hoch), Color("ffe9a6") if hot.has(task.id) else Ui.PAPER)
		_pop(pc, i, 0.006)
		if eng:
			pc.get_theme_stylebox("panel").set_content_margin_all(5)
		var h := Ui.line(pc, 12)
		var pic := Icon.make(Ui.reward_pic(task.lohn), 74 if eng else 84)
		pic.disc = Kulisse.ART_FARBE[task.art].lightened(0.2)
		h.add_child(pic)
		var v := Ui.rows(h, -2 if eng else 1)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var kopf := Ui.line(v, 8)
		_passt(Ui.title(kopf, task.name, (18 if Ui.gross else 24) if eng else 26, Ui.INK), 236)
		Ui.block(v, Ui.task_text(task), (13 if Ui.gross else 16) if eng else 17, Ui.INK, 244, false).add_theme_constant_override("line_spacing", -5 if Ui.gross and eng else -2)
		var pr := Meta.progress(task.id, null, save.data.zahlen)
		if pr[1] > 1 and eng: # neben dem Namen ist noch Platz
			Ui.push(kopf)
			Ui.label(kopf, "%d/%d" % pr, 16, Color("b0301c"))
		elif pr[1] > 1:
			var stand := Ui.line(v, 8)
			_balken(stand, 110, float(pr[0]) / pr[1], 14).size_flags_vertical = Control.SIZE_SHRINK_CENTER
			Ui.label(stand, "%d/%d" % pr, 15, Ui.INK)
		_passt(Ui.label(v, Ui.reward_text(task.lohn), 13 if Ui.gross and eng else 16, Color("8a4a24")), 236)
		var pin := Pin.new() # Reißzwecke, golden bei Vorschlägen
		pin.farbe = Ui.GOLD if hot.has(task.id) else Kulisse.ART_FARBE[task.art]
		pc.add_child(pin)
	if fertig.is_empty():
		return
	Ui.push(p)
	var leiste := _card(p, Vector2(0, 76), Color("dfe8c2"))
	leiste.get_theme_stylebox("panel").set_content_margin_all(6)
	var h := Ui.line(leiste, 12)
	Ui.title(h, "Geschafft", 26, Color("3f7a22"))
	for task: Dictionary in fertig:
		var b := Button.new()
		b.custom_minimum_size = Vector2(64, 64)
		for st: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		Erklaerung.an(b, func() -> Dictionary: return Erklaerung.zettel(task.name, [Erklaerung.zeile(Ui.task_text(task)), Erklaerung.zeile(Ui.reward_text(task.lohn), "", "gut")], Ui.reward_pic(task.lohn)))
		Feder.an(b, 0.03)
		h.add_child(b)
		var pic := Icon.make(Ui.reward_pic(task.lohn), 60)
		pic.disc = Kulisse.ART_FARBE[task.art].lightened(0.2)
		pic.position = Vector2(2, 2)
		pic.size = Vector2(60, 60)
		b.add_child(pic)
		var tick := Icon.make("@z-haken", 30)
		tick.position = Vector2(36, 34)
		tick.size = Vector2(30, 30)
		b.add_child(tick)
		if neue.has(task.id):
			_faehnchen(b, "Neu!", Vector2(6, -12), 14)
			_stempeln(tick, b, neue.find(task.id))

## Alles auf dieser Seite geschafft: die Urkunden hängen als Sammlung an der Wand
func _task_fertig(p: Node, fertig: Array) -> void:
	Ui.push(p)
	Ui.shadow(Ui.block(p, "Alles geschafft!", 34, Color("fff6dd")), 8).add_theme_font_override("font", Ui.LOBSTER)
	var g := _grid(p, 4 if fertig.size() > 9 else 3, 12)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sp := g.columns
	for i in fertig.size():
		var task: Dictionary = fertig[i]
		var pc := _card(g, Vector2((1090.0 - 12.0 * (sp - 1)) / sp, 146), Color("e9f0cd"))
		pc.get_theme_stylebox("panel").set_content_margin_all(7)
		_pop(pc, i, 0.006)
		Erklaerung.an(pc, func() -> Dictionary: return Erklaerung.zettel(task.name, [Erklaerung.zeile(Ui.task_text(task)), Erklaerung.zeile(Ui.reward_text(task.lohn), "", "gut")], Ui.reward_pic(task.lohn)))
		var h := Ui.line(pc, 10)
		var bild := Control.new()
		bild.custom_minimum_size = Vector2(80, 80)
		bild.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(bild)
		var pic := Icon.make(Ui.reward_pic(task.lohn), 74)
		pic.disc = Kulisse.ART_FARBE[task.art].lightened(0.2)
		pic.size = Vector2(74, 74)
		bild.add_child(pic)
		var tick := Icon.make("@z-haken", 38)
		tick.position = Vector2(46, 44)
		tick.size = Vector2(38, 38)
		bild.add_child(tick)
		var v := Ui.rows(h, 2)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var platz := pc.custom_minimum_size.x - 108.0
		_passt(Ui.title(v, task.name, 23, Ui.INK), platz)
		Ui.block(v, Ui.reward_text(task.lohn), 15, Color("3f7a22"), platz, false).add_theme_constant_override("line_spacing", -2)
		var pin := Pin.new()
		pin.farbe = Color("7fbf4a")
		pc.add_child(pin)
		if neue.has(task.id):
			_faehnchen(bild, "Neu!", Vector2(-40, -12), 14)
			_stempeln(tick, bild, neue.find(task.id))
	Ui.push(p)

## Reißzwecke oben in der Mitte einer Karte
class Pin extends Control:
	var farbe := Color("ffc93a")
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var p := Vector2(size.x * 0.5, -8)
		draw_circle(p + Vector2(2, 3), 7.0, Color(Ui.INK, 0.35), true, -1.0, true)
		draw_circle(p, 7.0, Ui.INK, true, -1.0, true)
		draw_circle(p, 5.0, farbe, true, -1.0, true)
		draw_circle(p + Vector2(-1.5, -1.5), 1.6, Color(1, 1, 1, 0.8), true, -1.0, true)

## Links alle Bilder, rechts groß, was gerade ausgesucht ist
func _book_page(p: Node) -> void:
	var n := Meta.BOOK_SIZE[tab]
	var pages := Ui.line(p, 40)
	pages.alignment = BoxContainer.ALIGNMENT_CENTER
	pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var links := CenterContainer.new()
	links.custom_minimum_size = Vector2(520, 556)
	pages.add_child(links)
	var spalten := 3 if n <= 12 else 4
	var g := _grid(links, spalten, 8)
	var breit := (512.0 - 8.0 * (spalten - 1)) / spalten
	var seite := Control.new()
	seite.custom_minimum_size = Vector2(500, 556)
	seite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pages.add_child(seite)
	var rechts := Ui.rows(seite, 6)
	rechts.alignment = BoxContainer.ALIGNMENT_CENTER
	rechts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var knoepfe: Array[Button] = []
	var zeig := func(i: int) -> void:
		for k in knoepfe.size():
			knoepfe[k].set_pressed_no_signal(k == i)
		for h in seite.get_children():
			if h is Kulisse.Huelle:
				h.queue_free()
		_book_entry(rechts, i)
	var bekannt := range(n).filter(func(i: int) -> bool: return save.in_book(tab, i))
	var frisch := bekannt.filter(func(i: int) -> bool: return neue.has("%d-%d" % [tab, i]))
	for i in n:
		var known := bekannt.has(i)
		var b := Button.new()
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(breit, minf(breit + 4.0, 540.0 / ceili(float(n) / spalten) - 8.0))
		var look := Ui.box(Color("fffaf0") if known else Color("ddcfae"), Ui.INK, 10, 4)
		look.wurf = Vector2.ZERO
		look.dick = 2.4
		Ui.look(b, look, Color("fff3cf"))
		var an := look.in_farbe(Ui.GOLD)
		b.add_theme_stylebox_override("pressed", an)
		b.add_theme_stylebox_override("hover_pressed", an)
		Feder.an(b, 0.01)
		_pop(b, i)
		b.mouse_entered.connect(zeig.bind(i))
		b.pressed.connect(zeig.bind(i))
		g.add_child(b)
		knoepfe.append(b)
		var v := _fill(b, 4, 0)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(_book_pic(i, b.custom_minimum_size.y - 46.0))
		var name_ := Ui.title(v, Ui.book_name(tab, i) if known else "???", 19, Ui.INK)
		name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_passt(name_, breit - 10.0, 12)
		if frisch.has(i):
			_verhuellen(b, Rect2(Vector2.ZERO, b.custom_minimum_size), "%d-%d" % [tab, i], frisch.find(i), i != frisch[0])
			_faehnchen(b, "Neu!", Vector2(4, -8), 15)
	zeig.call((frisch + bekannt + [0])[0]) # am liebsten etwas Neues
	if not frisch.is_empty():
		_verhuellen(seite, Rect2(14, 14, 472, 528), "%d-%d" % [tab, frisch[0]])

func _book_pic(i: int, gross: float) -> Icon:
	var known := save.in_book(tab, i)
	var secret := not known and tab in [1, 4] # bei Mischungen verriete schon der Umriss zu viel
	var pic := Icon.make("@z-frage" if secret else Ui.book_pic(tab, i), gross)
	if known and tab == 0:
		pic.disc = World.TROOP_COLOR[i]
	pic.modulate = Color.WHITE if known or secret else Color(0.02, 0.01, 0.02, 0.7)
	return pic

func _book_entry(v: Control, i: int) -> void:
	Ui.clear(v)
	var known := save.in_book(tab, i)
	var text := ""
	if known:
		text = [Meta.T_JOKE, Meta.M_JOKE, Meta.F_JOKE, Meta.B_JOKE, Duo.TEXT][tab][i]
	else:
		match tab:
			0, 2:
				var by := Meta.unlocked_by("truppe" if tab == 0 else "fund", i)
				if not by.is_empty() and not save.done(by.id):
					text = tr("Gibt es für die Aufgabe „%s“.") % tr(by.name)
				else:
					text = "Lern es dem Kessel mit einer Karte." if tab == 0 else "Steckt irgendwo in einer Kiste."
			1:
				text = Meta.M_HINT[i]
			3:
				text = Meta.B_HINT[i]
			4:
				text = "Zwei Truppen, die zusammen mehr können."
	var lebt := known and tab < 2 # eigene Truppen stehen leibhaftig da
	var b := Buehne.new()
	b.custom_minimum_size = Vector2(440, 250 if lebt else 270) if not Ui.gross else Vector2(440, 168)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.farbe = (World.TROOP_COLOR[i].darkened(0.25) if tab == 0 else [Color(), Color("c98a14"), Color("3f8f86"), Color("8c3a3f"), Color("a8497a")][tab]) if known else Color("a3957a")
	v.add_child(b)
	if lebt:
		_auftritt(b, "figuren/" + World.TROOP[i + tab * Sim.KINDS])
	else:
		var pic := _book_pic(i, 220)
		var g := b.custom_minimum_size.y - 40.0
		pic.position = Vector2(220.0 - g * 0.5, 20)
		pic.size = Vector2(g, g)
		b.add_child(pic)
		Kulisse.plopp(pic, 0.0, 0.8)
	Ui.block(v, Ui.book_name(tab, i) if known else "???", 40, Ui.INK, 480).add_theme_font_override("font", Ui.LOBSTER)
	if known and tab == 2: # Fundstücke: erst die Wirkung, dann der Witz
		Ui.block(v, Sim.FINDS[i][1], 23, Ui.INK, 460)
	Ui.block(v, text, 23 if not known or tab > 2 else 15 if Ui.gross else 19, Ui.PAPER_DIM if tab != 4 else Ui.INK, 460)
	if known and tab == 0:
		_book_werte(v, i)
	elif known and tab == 4:
		var paar := _reihe(v)
		for k: int in Duo.PAARE[i]:
			paar.add_child(Icon.make("t%d" % k, 84))

## Kleine Bühne mit Strahlenkranz für den großen Eintrag
class Buehne extends Control:
	var farbe := Color("3f8f86")
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var r := Rect2(Vector2(3, 3), size - Vector2(6, 6))
		Kulisse.strahlen(self, r, farbe, 14)
		draw_rect(Rect2(r.position.x, r.end.y - 34, r.size.x, 34), farbe.darkened(0.35))
		var p := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position])
		draw_polyline(p, Ui.INK, 5.0, true)

## Die Figur wartet auf der Bühne. Zum Einstand und auf jeden Klick zeigt sie ihren Angriff.
static func _auftritt(b: Control, figur: String) -> void:
	var s := _sprite(figur, b, Vector2(b.custom_minimum_size.x * 0.5, b.custom_minimum_size.y - 24), 1.0, "warten")
	var m: Dictionary = sizes[figur]
	var zoom := minf((b.custom_minimum_size.y - 40.0) / m.hoch, (b.custom_minimum_size.x - 110.0) / m.breit)
	s.scale = Vector2.ONE * zoom
	var los := func() -> void:
		s.play("angriff")
		var tw := s.create_tween()
		tw.tween_property(s, "scale", Vector2(zoom * 1.1, zoom * 0.88), 0.06)
		tw.tween_property(s, "scale", Vector2(zoom * 0.95, zoom * 1.06), 0.09)
		tw.tween_property(s, "scale", Vector2.ONE * zoom, 0.08)
	s.animation_finished.connect(func() -> void: s.play("warten"))
	s.animation_looped.connect(func() -> void:
		if s.animation == &"angriff":
			s.play("warten"))
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			los.call())
	b.create_tween().tween_callback(los).set_delay(0.12)

## Skill, Ausrasten und Geschmäcker, derselbe Inhalt wie auf den Zetteln unter der Maus
func _book_werte(v: Control, k: int) -> void:
	for z: Dictionary in Erklaerung.truppe(null, k, save).zeilen:
		var h := Ui.line(v, 6)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		if z.bild != "":
			h.add_child(Icon.make(z.bild, 36))
		var l := Ui.block(h, z.text, 16, Ui.INK if z.art == "" else Color("8a4a24"), 0.0 if not z.bilder.is_empty() else 440.0 if z.bild == "" else 410.0)
		l.add_theme_constant_override("line_spacing", -2)
		if not z.bilder.is_empty():
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
		for bild: String in z.bilder:
			h.add_child(Icon.make(bild, 28))

static func _stufe_pay(i: int) -> String:
	return str(TranslationServer.translate("+%d %% Ruhm")) % roundi(Sim.STUFE_RUHM * i * 100.0)

## Sechs Vorstellungen untereinander, jede behält die Regeln der vorigen.
func _stufen_page(p: Node) -> void:
	var free := int(save.data.stufe_frei)
	Ui.block(p, "Jede Vorstellung behält die Regeln der vorigen und legt eine drauf.", 19, Color("fff3d6"))
	for i in Meta.STUFEN.size():
		var open_ := i <= free
		var on := int(save.data.stufe) == i
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 80)
		b.disabled = not open_
		Ui.paint(b, Ui.GOLD if on else (Ui.PAPER if open_ else Color("cfc0a0")), Color("fff9e8"), 10, Ui.INK, "ticket")
		if open_:
			var f := Feder.an(b, 0.004)
			if on and gewaehlt:
				f.stoss(-1.6)
		_pop(b, i)
		b.pressed.connect(func() -> void:
			_waehlen(func() -> void: save.set_stufe(i)))
		p.add_child(b)
		var h := Ui.line(b, 16)
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 26
		h.offset_right = -26
		var mark := Icon.make("@z-haken" if on else "@z-schloss", 44)
		mark.self_modulate.a = 1.0 if on or not open_ else 0.0 # Platz bleibt frei, wo beides nicht passt
		h.add_child(mark)
		var name_ := Ui.title(h, Meta.STUFEN[i].name if open_ else "???", 27, Ui.INK)
		name_.custom_minimum_size.x = 285
		_passt(name_, 285)
		var v := Ui.rows(h, 0)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Ui.block(v, Meta.STUFEN[i].text if open_ else ("Kommt nach einem Sieg in der Vorstellung davor." if i == free + 1 else ""), 14 if Ui.gross else 17, Ui.INK, 520, false).add_theme_constant_override("line_spacing", -4)
		if open_ and i > 0:
			Ui.block(v, tr("Gegner halten %d %% mehr aus und schlagen %d %% härter zu.") % [roundi(Sim.STUFE_HP * i * 100.0), roundi(Sim.STUFE_DMG * i * 100.0)], 12 if Ui.gross else 15, Ui.PAPER_DIM if not on else Ui.INK, 520, false)
		var pay := Ui.title(h, "Normal" if i == 0 else _stufe_pay(i), 24, Color("8a4a24") if open_ else Ui.PAPER_DIM)
		pay.custom_minimum_size.x = 150
		pay.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if on and gewaehlt:
			Kulisse.plopp(mark, 0.0, 2.4)
			b.create_tween().tween_callback(func() -> void: Kulisse.Knall.bei(b, Vector2(48, 40), 32.0)).set_delay(0.1)
		if neue.has(str(i)):
			_verhuellen(b, Rect2(4, 4, 1096, 72), str(i), neue.find(str(i)))
			_faehnchen(b, "Neu!", Vector2(-14, -10))

func _waehlen(was: Callable) -> void:
	was.call()
	gewaehlt = true
	geaendert = true
	klang.emit("kino-stempel", -4.0)
	refresh()
	gewaehlt = false

## Auswahlkarte: die gewählte strahlt und hat einen goldenen Rahmen
func _choice(b: Button, i: int, on: bool, open_: bool) -> void:
	var s := Ui.box(Color("fff3cf") if on else (Ui.PAPER if open_ else Color("cfc0a0")), Ui.INK, 12, 8)
	s.zier = 2 if open_ else 1
	s.zier_farbe = Color("c98a14") if on else Color(Ui.INK, 0.35)
	s.dick = 4.5 if on else 3.2
	Ui.look(b, s, Color("fffaf0"))
	if open_:
		var f := Feder.an(b, 0.012)
		if on and gewaehlt:
			f.stoss(-2.4, 0.25)
	_pop(b, i)

## Schleife quer über den unteren Rand
func _next_up(b: Control, text := "Läuft als Nächstes") -> void:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", Ui.box(Ui.RED, Ui.INK, 0, 0, "band").rand_innen(30, 1))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pc)
	Ui.shadow(Ui.title(pc, text, 22, Color("fff3d6")), 5)
	pc.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	pc.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pc.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pc.offset_bottom = 20
	if gewaehlt: # knallt drauf
		Kulisse.plopp(pc, 0.0, 2.2)
		pc.create_tween().tween_callback(func() -> void: Kulisse.Knall.bei(b, Vector2(b.size.x * 0.5, b.size.y - 2), 70.0)).set_delay(0.1)

func _pot_page(p: Node) -> void:
	var g := _grid(p, 4)
	for i in Meta.POTS.size():
		var pot: Dictionary = Meta.POTS[i]
		var open_ := save.pot_open(i)
		var b := Button.new()
		b.custom_minimum_size = Vector2(266, 540)
		b.disabled = not open_
		var on := save.pot() == i
		_choice(b, i, on, open_)
		b.pressed.connect(func() -> void:
			_waehlen(func() -> void: save.set_pot(i)))
		g.add_child(b)
		var v := _fill(b, 14, 4)
		if on: # Platz für die Schleife
			v.offset_bottom = -36
		var buehne := Buehne.new()
		var bh := 140.0 if Ui.gross else 176.0
		buehne.custom_minimum_size = Vector2(238, bh)
		buehne.farbe = Color(pot.farbe) if open_ else Color("8d8069")
		v.add_child(buehne)
		if on: # der gewählte steht leibhaftig da
			lebend = Kinokessel.new(pot.bild, 1, bh * 0.0068)
			lebend.position = Vector2(119, bh - 18)
			buehne.add_child(lebend)
		else:
			var pic := Icon.make("@topf-" + pot.id, bh - 30.0)
			pic.modulate = Color.WHITE if open_ else Color(0.1, 0.08, 0.1, 0.75)
			pic.position = Vector2(119.0 - (bh - 30.0) * 0.5, 16)
			pic.size = Vector2.ONE * (bh - 30.0)
			buehne.add_child(pic)
		_passt(Ui.title(v, pot.name if open_ else "???", 30, Ui.INK), 236).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if open_:
			_kessel_kurz(v, pot)
		else: # was zu tun ist, damit er kommt
			var task := Meta.unlocked_by("kessel", i)
			Ui.block(v, "Kommt mit der Aufgabe", 16, Ui.PAPER_DIM, 236)
			v.add_child(Icon.make("@z-schloss", 44))
			_passt(Ui.title(v, task.name, 25, Color("8a4a24")), 236).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			Ui.block(v, Ui.task_text(task), 17, Ui.INK, 232)
		Ui.push(v)
		if save.stamps(i) > 0: # ein Stern je gewonnener Vorstellung
			var row := Ui.line(v, 2)
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			for k in Meta.STUFEN.size():
				var star := Icon.make("@z-ruhm", 30)
				star.modulate = Color.WHITE if k < save.stamps(i) else Color(0.2, 0.17, 0.2, 0.25)
				row.add_child(star)
			Erklaerung.an(row, func() -> Dictionary: return Erklaerung.zettel("Gewonnene Vorstellungen", [Erklaerung.zeile("Je Stern eine Vorstellung, die du mit diesem Kessel gewonnen hast.")], "@z-ruhm", "", Ui.GOLD))
		if on:
			_next_up(b)
		if neue.has(pot.id):
			_verhuellen(b, Rect2(5, 5, 256, 530), pot.id, neue.find(pot.id))
			_faehnchen(b, "Neu!", Vector2(4, -10), 22)

## Ein Kessel in drei Zeilen. Der ganze Text steht auf dem Zettel unter der Maus.
func _kessel_kurz(v: Node, pot: Dictionary) -> void:
	_passt(Ui.title(v, pot.fuer, 22, Color("b0301c")), 236).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rand := MarginContainer.new()
	rand.add_theme_constant_override("margin_left", 5)
	rand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(rand)
	var punkte := Ui.rows(rand, 9)
	for k: String in ["gut", "schlecht"]:
		for text: String in pot[k]:
			var h := Ui.line(punkte, 9)
			var z := Vorzeichen.new()
			z.plus = k == "gut"
			h.add_child(z)
			Ui.block(h, text, 14 if Ui.gross else 17, Ui.INK, 194, false).add_theme_constant_override("line_spacing", -2)
	Erklaerung.an(punkte, func() -> Dictionary: return Erklaerung.zettel(pot.name, [Erklaerung.zeile(pot.text)], "@topf-" + pot.id))

## Rundes Plus oder Minus vor einer Zeile
class Vorzeichen extends Control:
	var plus := true
	func _init() -> void:
		custom_minimum_size = Vector2(26, 26)
		size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var m := Vector2(13, 13)
		draw_circle(m, 12.5, Ui.INK, true, -1.0, true)
		draw_circle(m, 10.0, Color("6fae3f") if plus else Ui.RED, true, -1.0, true)
		draw_line(m - Vector2(5.5, 0), m + Vector2(5.5, 0), Color("fffaf0"), 3.6, true)
		if plus:
			draw_line(m - Vector2(0, 5.5), m + Vector2(0, 5.5), Color("fffaf0"), 3.6, true)

var vorher: Array[int] = [] # Relikte vor dem letzten Klick, daraus ergibt sich, was sich gerade bewegt
var umbau := false
var fuss: HBoxContainer
const AST_FARBE: Array[Color] = [Color("a8497a"), Color("4f74b8"), Color("3f8f86"), Color("b0602c")] # damit es auch ganz am Anfang nicht grau ist

## Ein Relikt kaufen oder zurückgeben, mit allem, was dazugehört
func relikt(i: int) -> void:
	var alt := save.relics()
	if save.toggle_relic(i):
		_umbauen(alt)

func _umbauen(alt: Array[int]) -> void:
	vorher = alt.duplicate()
	umbau = true
	refresh()
	umbau = false

## Stern und Zahl oben: so viel Ruhm ist frei
func _kasse(head: Node, bewegt: int, flug: float) -> Control:
	var free := save.glory_free()
	var stern := Icon.make("@z-ruhm", 40)
	head.add_child(stern)
	var zahl := Ui.title(head, tr("%d Ruhm") % free, 30, Ui.INK)
	zahl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if bewegt != 0:
		_zaehlen(zahl, free + bewegt, free, 0.0 if bewegt > 0 else flug * 0.8, 0.35)
	return stern

## Drei Äste nebeneinander, die Regie hat eine eigene Seite: Sie ist teuer und ändert Regeln, deshalb steht dort auch gleich, was sie tut.
const REGIE_ORT: Array[Vector2] = [Vector2(150, 190), Vector2(420, 72), Vector2(420, 274), Vector2(690, 190), Vector2(950, 190)]

func _relic_page(head: Node, p: Node, regie := false) -> void:
	var liste := range(Meta.REGIE, Meta.RELICS.size()) if regie else range(Meta.REGIE)
	var g := 100.0 if regie else 72.0 # so groß ist ein Knopf
	var have := save.relics()
	var free := save.glory_free()
	var rein: Array = have.filter(func(i: int) -> bool: return not vorher.has(i)) if umbau else []
	var raus: Array = vorher.filter(func(i: int) -> bool: return not have.has(i)) if umbau else []
	const FLUG := 0.34 # so lange sind die Sterne unterwegs
	var bewegt := 0
	for i: int in rein:
		bewegt += Meta.cost(i)
	for i: int in raus:
		bewegt -= Meta.cost(i)
	var stern := _kasse(head, bewegt, FLUG)
	var back := Ui.button(head, "Alles zurückgeben", 18, func() -> void:
		var alt := save.relics()
		save.set_relics([])
		save.store()
		_umbauen(alt))
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.disabled = have.is_empty()
	var area := Control.new()
	area.custom_minimum_size = Vector2(1106, 436)
	p.add_child(area)
	for k: int in ([3] if regie else [0, 1, 2]): # Leinwände nebeneinander
		var pc := _card(area, Vector2(1052 if regie else 346, 434), Color("fffaf0"))
		pc.position = Vector2(27 + (0 if regie else k * 353), 0)
		var oben := Ui.line(pc)
		oben.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_passt(Ui.title(oben, Meta.BRANCHES[k], 26, AST_FARBE[k].darkened(0.15)), 118)
		Ui.push(oben)
		Ui.title(oben, "%d/5" % have.filter(func(i: int) -> bool: return i / 5 == k).size(), 24, AST_FARBE[k].darkened(0.15))
	var where := func(i: int) -> Vector2:
		if regie:
			return REGIE_ORT[i - Meta.REGIE]
		return Vector2((i / 5) * 353 + 30, 0) + _node_at(i) * Vector2(340, 402) + Vector2(0, 4)
	var linien := _tree_lines(area, have, where, 7.0 if regie else 5.0, rein, liste)
	if not rein.is_empty(): # das Gold läuft mit den Sternen zum neuen Relikt
		linien.weit = 0.0
		linien.create_tween().tween_property(linien, "weit", 1.0, FLUG)
	var winker := []
	for i: int in liste:
		var mine := have.has(i)
		var near := Meta.reachable(i, have)
		var can := near and free >= Meta.cost(i)
		var b := Button.new()
		b.size = Vector2(g, g)
		b.position = where.call(i) - Vector2(g * 0.5, g * 0.5 + 2.0)
		var faerben := func(c: Color) -> void:
			for st: String in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(st, Ui.box(c if st == "normal" else c.lightened(0.4), Ui.INK if st == "normal" else Color("c8413e"), int(g * 0.5), 4))
		faerben.call(Color("cdee9a") if can and not mine or rein.has(i) else Ui.GOLD if mine else AST_FARBE[i / 5].lerp(Color("fff4dc"), 0.45 if near else 0.62))
		var ic := Icon.make(Ui.RELIC_PIC[i], g - 22.0)
		ic.position = Vector2(11, 11)
		ic.size = Vector2(g - 22.0, g - 22.0)
		b.add_child(ic)
		b.mouse_entered.connect(func() -> void: _explain(i))
		b.focus_entered.connect(func() -> void: _explain(i))
		_namensschild(area, where.call(i) + Vector2(0, g * 0.5 - 3.0), Meta.RELICS[i].name, Color("ffe08a") if mine else Color("e4f3c4") if can else Color("e6dcc2"), Ui.INK if mine or near else Ui.PAPER_DIM)
		area.add_child(b)
		if not mine:
			_preisschild(b, Meta.cost(i), can)
		if regie and not Ui.gross: # hier ist Platz für die Wirkung
			var was := Ui.block(area, Meta.RELICS[i].text, 15, Ui.INK if mine or near else Ui.PAPER_DIM, 250)
			was.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			was.size = Vector2(250, 0)
			was.position = where.call(i) + Vector2(-125, g * 0.5 + 27.0)
			was.add_theme_constant_override("line_spacing", -3)
		var f := Feder.an(b, 0.0)
		b.pressed.connect(func() -> void:
			if have.has(i) or can:
				relikt(i)
			else: # geht nicht: schüttelt den Kopf, unten steht warum
				Relikttanz.los(b, ic, Ui.RELIC_PIC[i], "nein")
			_explain(i))
		if can and not mine: # bezahlbar: winkt ab und zu
			winker.append([b, ic, Ui.RELIC_PIC[i]])
		if rein.has(i):
			var zeit := FLUG
			Kulisse.Flug.los(overlay, stern, b, clampi(Meta.cost(i) / 25, 4, 9), zeit)
			f.stoss(1.5)
			b.create_tween().tween_callback(func() -> void:
				faerben.call(Ui.GOLD)
				Relikttanz.los(b, ic, Ui.RELIC_PIC[i], "kauf")
				Kulisse.Knall.bei(area, where.call(i), 58.0)
				klang.emit("kino-kauf", -9.0)
				jubel = 1.6
				hop()).set_delay(zeit)
		elif raus.has(i):
			Kulisse.Flug.los(overlay, b, stern, 4, FLUG)
			Relikttanz.los(b, ic, Ui.RELIC_PIC[i], "weg")
		elif near and not mine and umbau and not Meta.reachable(i, vorher): # ab jetzt zu haben
			b.create_tween().tween_callback(func() -> void:
				if can:
					Relikttanz.los(b, ic, Ui.RELIC_PIC[i], "winken")
				Kulisse.Knall.bei(area, where.call(i), 40.0, Color("cdee9a") if can else Color("e4d8b8"))).set_delay(FLUG + 0.22)
	if not winker.is_empty(): # reihum, nie mehrere zugleich
		var uhr := Timer.new()
		uhr.wait_time = 2.2
		area.add_child(uhr)
		uhr.start()
		var dran := [randi() % winker.size()]
		uhr.timeout.connect(func() -> void:
			dran[0] = (dran[0] + 1) % winker.size()
			var w: Array = winker[dran[0]]
			if (w[1] as Control).visible and not Film.ruhig:
				Relikttanz.los(w[0], w[1], w[2], "winken"))
	if not raus.is_empty(): # kommt am Zähler an
		stern.create_tween().tween_callback(func() -> void:
			Kulisse.plopp(stern, 0.0, 1.6)
			klang.emit("kino-stempel", -6.0)).set_delay(FLUG)
	var side := MarginContainer.new()
	side.add_theme_constant_override("margin_left", 27)
	side.add_theme_constant_override("margin_right", 27)
	p.add_child(side)
	var foot := _card(side, Vector2(0, 98), Color("fffaf0"))
	foot.get_theme_stylebox("panel").set_content_margin_all(7)
	fuss = Ui.line(foot, 16)
	_fuss("@z-ruhm", "Regie: Hier ändern sich die Regeln" if regie else "Relikte gelten in jedem Run", "Ein Klick kauft, noch ein Klick gibt den vollen Ruhm zurück. Umverteilen kostet nichts.")

## Schild unter einem Relikt. Deckt die Verbindungen ab, damit nichts durch die Schrift läuft.
func _namensschild(auf: Control, oben: Vector2, text: String, papier: Color, schrift: Color) -> void:
	var pc := PanelContainer.new()
	var s := Ui.box(papier, Ui.INK, 6, 0).rand_innen(9, 1)
	s.dick = 2.2
	s.wurf = Vector2(1, 2)
	pc.add_theme_stylebox_override("panel", s)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	auf.add_child(pc)
	_passt(Ui.label(pc, text, 16, schrift), 142)
	pc.reset_size()
	pc.position = oben - Vector2(pc.get_combined_minimum_size().x * 0.5, 0)

## Preis als Anhänger rechts oben am Knopf, federt mit ihm
func _preisschild(b: Control, kosten: int, geht: bool) -> void:
	var pc := PanelContainer.new()
	var s := Ui.box(Color("3f7a22") if geht else Color("8f8272"), Ui.INK, 8, 0).rand_innen(6, 0)
	s.dick = 2.2
	s.wurf = Vector2(1, 2)
	pc.add_theme_stylebox_override("panel", s)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.position = Vector2(b.size.x * 0.72, 0)
	b.add_child(pc)
	Ui.label(pc, str(kosten), 13 if Ui.gross else 16, Color("fffaf0"))

## Unter dem Baum: Bild, Name und Wirkung groß, rechts, was ein Klick tut
func _fuss(bild: String, name_: String, text: String, wert := "", lage := "", farbe := Ui.INK) -> void:
	Ui.clear(fuss)
	var ic := Icon.make(bild, 74)
	ic.disc = Color("ffe9a6")
	fuss.add_child(ic)
	var v := Ui.rows(fuss, -2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	Ui.title(v, name_, 27, Ui.INK)
	var breit := 640.0 if wert != "" else 900.0
	var l := Ui.block(v, text, 20, Ui.INK, breit, false)
	l.add_theme_constant_override("line_spacing", -3)
	if Ui.TEXT.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.punkt(20)).x > breit * 1.9:
		Ui.schrift(l, 16)
	if wert == "":
		return
	var w := Ui.rows(fuss, -1)
	w.custom_minimum_size.x = 270
	w.alignment = BoxContainer.ALIGNMENT_CENTER
	var kopf := Ui.title(w, wert, 27, farbe)
	kopf.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_passt(kopf, 268)
	Ui.block(w, lage, 17, farbe, 268).add_theme_constant_override("line_spacing", -3)

func _explain(i: int) -> void:
	var r: Dictionary = Meta.RELICS[i]
	var have := save.relics()
	var cost := Meta.cost(i)
	var ist := [tr("%d Ruhm") % cost, "Klick zum Kaufen", Color("3f7a22")]
	if have.has(i):
		ist = ["Gehört dir", tr("Ein Klick gibt %d Ruhm zurück.") % cost, Color("8a5a10")]
	elif not Meta.reachable(i, have):
		ist = [tr("%d Ruhm") % cost, "Erst muss eins darüber leuchten.", Ui.PAPER_DIM]
	elif save.glory_free() < cost:
		ist = [tr("%d Ruhm") % cost, tr("Dir fehlen noch %d.") % (cost - save.glory_free()), Color("b0301c")]
	_fuss(Ui.RELIC_PIC[i], r.name, r.text, ist[0], ist[1], ist[2])

# ---------------------------------------------------------------- Rollen der Truppen

var rollen_k := -1 # diese Truppe steht gerade auf der Bühne
var gelernt := -1 # eben gelernt: Diese Rolle tritt gleich auf

## Links alle Truppen, rechts die gewählte leibhaftig und darunter ihre drei Rollen
func _rollen_page(head: Node, p: Node) -> void:
	const FLUG := 0.34
	if rollen_k < 0: # die erste, für die es etwas gibt
		var offen := range(Sim.KINDS).filter(func(k: int) -> bool: return save.rolle_zu_haben(k))
		rollen_k = offen[0] if not offen.is_empty() else 0
	var k := rollen_k
	var stern := _kasse(head, Variante.PREIS[save.rollen(k)] if gelernt >= 0 else 0, FLUG)
	var h := Ui.line(p, 16)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var g := _grid(h, 3, 8)
	for i in Sim.KINDS:
		var frei := save.troops().has(i)
		var b := Button.new()
		b.custom_minimum_size = Vector2(112, 126)
		var s := Ui.box(Ui.GOLD if i == k else Ui.PAPER if frei else Color("cfc0a0"), Ui.INK, 10, 4)
		Ui.look(b, s, Color("fffaf0"))
		Feder.an(b, 0.01)
		_pop(b, i)
		b.pressed.connect(func() -> void:
			rollen_k = i
			klang.emit("kino-papier", -8.0)
			refresh())
		g.add_child(b)
		var ic := Icon.make("t%d" % i, 78)
		ic.position = Vector2(17, 7)
		ic.size = Vector2(78, 78)
		ic.modulate = Color.WHITE if frei else Color(0.05, 0.03, 0.05, 0.6)
		b.add_child(ic)
		var punkte := Rollenpunkte.new()
		punkte.hat = save.rollen(i)
		punkte.wahl = save.rolle(i)
		punkte.geht = save.rolle_zu_haben(i)
		punkte.position = Vector2(56, 104)
		b.add_child(punkte)
	var v := Ui.rows(h, 10)
	var buehne := Buehne.new()
	buehne.custom_minimum_size = Vector2(716, 146 if Ui.gross else 196)
	buehne.farbe = World.TROOP_COLOR[k].darkened(0.25) if save.troops().has(k) else Color("a3957a")
	v.add_child(buehne)
	if not save.troops().has(k):
		var pic := Icon.make("t%d" % k, 150)
		pic.position = Vector2(283, 18)
		pic.size = Vector2(150, 150)
		pic.modulate = Color(0.02, 0.01, 0.02, 0.7)
		buehne.add_child(pic)
		var by := Meta.unlocked_by("truppe", k)
		var kasten := _card(v, Vector2(716, 316), Color("fffaf0"))
		var w := Ui.rows(kasten, 8)
		w.alignment = BoxContainer.ALIGNMENT_CENTER
		Ui.title(w, "???", 34, Ui.INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		w.add_child(Icon.make("@z-schloss", 60))
		Ui.block(w, "Kommt mit der Aufgabe", 18, Ui.PAPER_DIM, 640)
		Ui.title(w, by.name, 28, Color("8a4a24")).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Ui.block(w, Ui.task_text(by), 19, Ui.INK, 640)
		return
	var los := _aufstellung(buehne, k, save.rolle(k), 0.12 if gelernt < 0 else FLUG)
	var reihe := Ui.line(v, 10)
	for r in 3:
		_rolle(reihe, k, r, stern, los)
	if gelernt >= 0:
		buehne.create_tween().tween_callback(func() -> void:
			Kulisse.Knall.bei(buehne, Vector2(358, 110), 120.0)
			klang.emit("kino-kauf", -9.0)
			jubel = 1.6
			hop()).set_delay(FLUG)

## Eine der drei Karten: Original oder gelernte Rolle zum Auswählen, die nächste zum Kaufen, die übernächste noch zu
func _rolle(p: Node, k: int, r: int, stern: Control, los: Callable) -> void:
	var hat := r <= save.rollen(k)
	var on := save.rolle(k) == r
	var dran := r == save.rollen(k) + 1
	var geht := dran and save.rolle_zu_haben(k)
	var b := Button.new()
	b.custom_minimum_size = Vector2(232, 362 if Ui.gross else 312)
	_choice(b, r, on, hat or dran)
	p.add_child(b)
	var v := _fill(b, 11, 3)
	if on:
		v.offset_bottom = -30
	_passt(Ui.title(v, Variante.titel(k, r), 26, Ui.INK if hat or dran else Ui.PAPER_DIM), 208).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var werte := Ui.line(v, 6)
	werte.alignment = BoxContainer.ALIGNMENT_CENTER
	var w := Variante.werte(k, r)
	for i in 2:
		werte.add_child(Icon.make("s%d" % w[i], 38 if i == 0 else 27))
	Erklaerung.an(werte, func() -> Dictionary: return Erklaerung.zettel(Variante.titel(k, r), [Erklaerung.zeile(tr("Braucht vor allem %s, dazu etwas %s.") % [tr(Sim.S_NAMES[w[0]]), tr(Sim.S_NAMES[w[1]])])], "s%d" % w[0], "", Ui.GOLD))
	Ui.block(v, Variante.von(k, r).text if r > 0 else Hud.NEW_TEXT[k], 14 if Ui.gross else 16, Ui.INK, 200).add_theme_constant_override("line_spacing", -3)
	Ui.title(v, "Ausgerastet", 18, Color("b0301c")).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.block(v, Variante.von(k, r).rausch if r > 0 else Dammbruch.AUSRASTER[k], 13 if Ui.gross else 15, Ui.INK, 200).add_theme_constant_override("line_spacing", -3)
	Ui.push(v)
	if on:
		_next_up(b, "Tritt auf")
	elif hat:
		_passt(Ui.title(v, "Auftreten lassen", 19, Color("3f7a22")), 208).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		var preis := Ui.line(v, 6)
		preis.alignment = BoxContainer.ALIGNMENT_CENTER
		preis.add_child(Icon.make("@z-ruhm" if dran else "@z-schloss", 32))
		Ui.title(preis, str(Variante.PREIS[r]), 26, Color("3f7a22") if geht else Ui.PAPER_DIM)
		var text := "Klick, und sie lernt es" if geht else tr("Dir fehlen noch %d.") % (Variante.PREIS[r] - save.glory_free()) if dran else "Erst die Rolle davor"
		Ui.block(v, text, 15, Color("3f7a22") if geht else Color("b0301c") if dran else Ui.PAPER_DIM, 208)
	b.pressed.connect(func() -> void:
		if hat:
			if on: # noch einmal ansehen
				los.call()
			else:
				_waehlen(func() -> void: save.waehle_rolle(k, r))
		elif not lernen(k):
			Feder.an(b, 0.0).stoss(-0.8))
	if r == gelernt:
		Kulisse.Flug.los(overlay, stern, b, 8, 0.34)

func lernen(k: int) -> bool:
	if not save.lerne_rolle(k):
		return false
	gelernt = save.rollen(k)
	gewaehlt = true
	geaendert = true
	refresh()
	gewaehlt = false
	gelernt = -1
	return true

## Punkte unter dem Bild: je Rolle einer, gold gefüllt ist gelernt, der große tritt auf, grün lockt
class Rollenpunkte extends Control:
	var hat := 0
	var wahl := 0
	var geht := false
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		for i in 3:
			var m := Vector2((i - 1) * 24.0, 0)
			var r := 9.0 if i == wahl else 6.5
			draw_circle(m, r + 2.5, Ui.INK, true, -1.0, true)
			draw_circle(m, r, Color("ffc93a") if i <= hat else Color("8fd05a") if geht and i == hat + 1 else Color("a99c84"), true, -1.0, true)

## Die Truppe in ihrer Rolle: so viele Figuren, so groß und so gefärbt wie im Kampf. Gibt zurück, womit sie noch einmal zuschlägt.
func _aufstellung(b: Control, k: int, r: int, warte: float) -> Callable:
	var figur := "figuren/" + World.TROOP[k]
	var n: int = clampi(Variante.von(k, r).figuren if r > 0 and Variante.von(k, r).figuren > 0 else Sim.BODIES[k], 1, 4)
	var alle: Array[AnimatedSprite2D] = []
	var breit := b.custom_minimum_size.x
	var hoch := b.custom_minimum_size.y
	for i in n:
		var s := _sprite(figur, b, Vector2(breit * 0.5 + (i - (n - 1) * 0.5) * minf(150.0, 460.0 / n), hoch - 20.0 - 6.0 * (i % 2)), 1.0, "warten")
		var m: Dictionary = sizes[figur]
		var g: float = Variante.von(k, r).gross if r > 0 else 1.0
		s.scale = Vector2.ONE * minf((hoch - 34.0) / m.hoch, 340.0 / m.breit) * clampf(1.25 * g, 0.75, 1.55)
		s.modulate = Variantenbild.farbe(k, r).lerp(Color.WHITE, 0.4)
		s.frame = i * 2 % maxi(1, s.sprite_frames.get_frame_count("warten"))
		s.animation_finished.connect(func() -> void: s.play("warten"))
		s.animation_looped.connect(func() -> void:
			if s.animation != &"warten":
				s.play("warten"))
		alle.append(s)
	var los := func() -> void:
		for i in alle.size():
			var s := alle[i]
			s.create_tween().tween_callback(func() -> void:
				s.play("angriff-wild" if s.sprite_frames.has_animation("angriff-wild") else "angriff")).set_delay(0.09 * i)
	b.create_tween().tween_callback(los).set_delay(warte)
	return los

# ---------------------------------------------------------------- Filme

func _film_page(p: Node) -> void:
	Ui.push(p)
	var g := _grid(p, 3, 14)
	for i in Meta.WORLDS.size():
		var film_: Dictionary = Meta.WORLDS[i]
		var open_ := save.world_open(i)
		var on := save.world() == i
		var b := Button.new()
		b.custom_minimum_size = Vector2(358, 512 if Ui.gross else 486)
		b.disabled = not open_
		_choice(b, i, on, open_)
		b.pressed.connect(func() -> void:
			_waehlen(func() -> void: save.set_world(i)))
		g.add_child(b)
		var v := _fill(b, 18, 8)
		var pic := TextureRect.new()
		pic.texture = load("res://stil/kino/plakat-%s.png" % film_.id)
		pic.custom_minimum_size = Vector2(326, 209)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.modulate = Color.WHITE if open_ else Color(0.16, 0.13, 0.16)
		v.add_child(pic)
		var rim := Panel.new() # vergoldeter Rahmen um das Plakat
		var gold := Ui.box(Color.TRANSPARENT, Ui.GOLD if on else Color("8a6a3a"), 4, 0)
		gold.wurf = Vector2.ZERO
		gold.dick = 6.0
		rim.add_theme_stylebox_override("panel", gold)
		rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -4)
		pic.add_child(rim)
		Ui.block(v, film_.name if open_ else "Demnächst", 27, Ui.INK, 322).add_theme_font_override("font", Ui.LOBSTER)
		Ui.block(v, film_.text if open_ else tr("Läuft an, sobald du die Aufgabe „%s“ geschafft hast.") % tr(Meta.task("umruehrer").name), 18, Ui.INK, 322)
		Ui.push(v)
		var za: Dictionary = save.data.zahlen
		var runs := int(za.runs) - int(za.western) - int(za.krimi) if i == 0 else int(za.get(film_.id, 0))
		var siege := int(za.siege) - int(za.siege_western) if i == 0 else int(za.get("siege_" + str(film_.id), 0))
		if open_ and runs > 0:
			Ui.block(v, tr("Gespielt: %d, gewonnen: %d") % [runs, siege], 17, Color("8a4a24"), 322)
		if on: # Platz für die Schleife
			v.offset_bottom = -34
		if on:
			_next_up(b)
		if neue.has(film_.id):
			_verhuellen(b, Rect2(5, 5, 348, 476), film_.id, neue.find(film_.id))
			_faehnchen(b, "Neu!", Vector2(4, -12), 22)
	Ui.push(p)

# ---------------------------------------------------------------- Merkzettel

## Nach den beiden Truppen, die am meisten gebracht haben
static func zettel_name(z: Dictionary, zahl := 2) -> String:
	var ts := TranslationServer
	var arten: Array = z.karten.filter(func(id: String) -> bool: return id[0] == "t").slice(0, zahl)
	return " + ".join(arten.map(func(id: String) -> String: return ts.translate(Sim.T_NAMES[Sim.num(id)])))

## Bis zu drei aufgehobene Builds. Einer davon gilt für den nächsten Run, oder keiner.
func _zettel_page(p: Node) -> void:
	Ui.push(p)
	var g := _grid(p, 3, 14)
	for i in Save.ZETTEL:
		var da: bool = i < save.data.zettel.size()
		var on := int(save.data.zettel_an) == i
		var b := Button.new()
		b.custom_minimum_size = Vector2(358, 470)
		b.disabled = not da
		_choice(b, i, on, da)
		g.add_child(b)
		var v := _fill(b, 18, 8)
		if not da:
			v.alignment = BoxContainer.ALIGNMENT_CENTER
			Ui.block(v, "Leer. Nach einem Run kannst du dir merken, womit du gespielt hast.", 17, Ui.PAPER_DIM, 300)
			continue
		b.pressed.connect(func() -> void:
			_waehlen(func() -> void: save.zettel_an(i)))
		var z: Dictionary = save.data.zettel[i]
		if on: # Platz für die Schleife
			v.offset_bottom = -44
		Ui.block(v, zettel_name(z), 29, Ui.INK, 322).add_theme_font_override("font", Ui.LOBSTER)
		Ui.block(v, tr("Gewonnen") if z.get("sieg", false) else tr("Bis Welle %d") % int(z.get("welle", 1)), 19, Color("3f7a22") if z.get("sieg", false) else Ui.PAPER_DIM, 322)
		var arten := _reihe(v)
		var rest := _reihe(v)
		for id: String in z.karten:
			var ic := Icon.make(id, 76 if id[0] == "t" else 58)
			(arten if id[0] == "t" else rest).add_child(ic)
			Erklaerung.an(ic, _karte_kurz.bind(id))
		var werte := _reihe(v)
		for s in 4:
			if int(z.werte[s]) > 0:
				var ws := Icon.make("s%d" % s, 32)
				werte.add_child(ws)
				Erklaerung.an(ws, func() -> Dictionary: return Erklaerung.wert(null, s))
				Ui.label(werte, str(int(z.werte[s])), 22, Ui.INK)
		Ui.push(v)
		var weg := Ui.button(v, "Wegwerfen", 15, func() -> void:
			save.zettel_weg(i)
			refresh())
		weg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		Ui.paint(weg, Color("e58a80"), Color("ffb3a6"))
		if on:
			_next_up(b, "Gilt im nächsten Run")
	Ui.push(p)
	Ui.block(p, "Was auf dem Zettel steht, liegt im nächsten Run öfter aus. Nehmen musst du es selbst.", 18, Ui.PAPER)

## Was eine Karte vom Merkzettel tut, ohne laufenden Run
func _karte_kurz(id: String) -> Dictionary:
	if id[0] == "t":
		return Erklaerung.truppe(null, Sim.num(id), save)
	var t: Array = {"g": Karten.GEWUERZE, "p": Karten.HANDEL, "m": Karten.MEISTER}[id[0]][Sim.num(id)]
	var z := [Erklaerung.zeile(tr(t[1]).replace("%s", "…"), "", "gut")]
	if t.size() > 2:
		z.append(Erklaerung.zeile(t[2], "", "schlecht"))
	return Erklaerung.zettel(t[0], z, id, Erklaerung.SORTE[id[0]][0], Icon.farbe(id))

func _reihe(p: Node) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.alignment = FlowContainer.ALIGNMENT_CENTER
	f.custom_minimum_size.x = 322
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(f)
	return f

## Wo der Kessel im Fenster steht, dorthin schließt sich die Blende
func focus() -> Vector2:
	return stage.global_position + FOOT + Vector2(0, -78)

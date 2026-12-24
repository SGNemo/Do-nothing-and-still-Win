class_name Kino
extends CanvasLayer
## Der Ort zwischen den Runs: ein leeres, graues Kino, das mit jedem Fortschritt bunter und voller wird.
## Bühne in Bildpunkten von 1280 mal 720, immer mittig im Fenster.

signal start_pressed
signal resume_pressed
signal finish_pressed
signal language_pressed
signal sound_pressed
signal film_pressed
signal fullscreen_pressed
signal quit_pressed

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
var sound_btn: Button
var film_btn: Button
var open_panel := "" # aufgaben, buch, relikte, kessel
var tab := 0
var detail: Label
var detail_2: Label
var radius := 90.0
var t := 0.0
var talk := 0.0
var hand := Einstieg.Hand.new()
var tipp := "" # darauf zeigt der Kessel gerade, siehe einstieg.gd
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
	var list: Array = [] # [von, nach, Farbe]
	var wide := 5.0
	func _draw() -> void:
		for l: Array in list:
			draw_line(l[0], l[1], Ui.INK, wide + 4.0, true)
			draw_line(l[0], l[1], l[2], wide, true)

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
	refresh()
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
	elif save.fresh_film() > 0:
		text = "Wir haben einen neuen Film! Frag am Kartenschalter."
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
	if Einstieg.im_kino(save, "aufgaben"):
		_posters()
	if Einstieg.im_kino(save, "relikte"):
		_screen()
	else:
		_first_screen()
	if Einstieg.im_kino(save, "buch"):
		_book()
	if Einstieg.im_kino(save, "kessel"):
		_shelf()
	_ticket()
	if Einstieg.im_kino(save, "filme"):
		_now_showing()
	if not save.data.zettel.is_empty() and not running:
		var an := int(save.data.zettel_an)
		_tag(Rect2(956, 496, 262, 36), "Merkzettel: keiner" if an < 0 else tr("Merkzettel: %s") % zettel_name(save.data.zettel[an], 1), "zettel")
	_point()
	sign_.share = maxf(0.08, save.share())
	sign_.queue_redraw()
	if open_panel != "":
		show_panel(open_panel, tab)

func _corner() -> void:
	var b := Ui.button(corner, "English" if TranslationServer.get_locale() == "de" else "Deutsch", 15, func() -> void: language_pressed.emit())
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sound_btn = _round("Ton an" if save.data.ton else "Ton aus", "ton", sound_pressed)
	film_btn = _round(Film.NAMEN[Film.staerke], "film", film_pressed)
	_round("Vollbild", "voll", fullscreen_pressed).tooltip_text = "F11"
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

func _spot(r: Rect2, panel: String, at_tab := 0, back := Color.TRANSPARENT) -> Button:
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

func _posters() -> void:
	var ids := save.suggested()
	for i in 3:
		var r := Rect2(24 + (i % 2) * 142, 98 + (i / 2) * 184, 134, 176)
		if i >= ids.size():
			var e := _poster(r, i, Kulisse.ART_FARBE[i], Ui.PAPER)
			e.bild = Rect2(9, 9, 116, 158)
			var ev := _fill(e)
			Ui.push(ev)
			ev.add_child(Icon.make("@z-haken", 60))
			Ui.push(ev)
			continue
		var task := Meta.task(ids[i])
		var b := _poster(r, task.art, Kulisse.ART_FARBE[task.art], Ui.PAPER)
		var pic := Icon.make(Ui.reward_pic(task.lohn), 58)
		pic.disc = Color("fff0c0")
		b.bild = Rect2(8, 8, 118, 92)
		b.add_child(pic)
		var head := Ui.shadow(Ui.block(b, task.name, 18, Color("fff6dd"), 112), 6)
		head.add_theme_font_override("font", Ui.LOBSTER)
		head.add_theme_constant_override("line_spacing", -5)
		head.position = Vector2(11, 12)
		head.size = Vector2(112, 0)
		var two := head.get_line_count() > 1
		pic.position = Vector2(43, 50) if two else Vector2(40, 40)
		pic.size = Vector2(48, 48) if two else Vector2(54, 54)
		var text := Ui.block(b, Ui.task_text(task), 12, Ui.INK, 116)
		text.add_theme_constant_override("line_spacing", -1)
		text.position = Vector2(9, 102)
		text.size = Vector2(116, 68)
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var all := _poster(Rect2(166, 282, 134, 176), 0, Ui.RED, Ui.PAPER)
	all.bild = Rect2(8, 8, 118, 160)
	spots.alle = all
	var av := _fill(all)
	Ui.push(av)
	Ui.shadow(Ui.block(av, "Alle Aufgaben", 27, Color("fff6dd"), 100), 8).add_theme_font_override("font", Ui.LOBSTER)
	Ui.shadow(Ui.block(av, tr("%d von %d") % [save.data.aufgaben.size(), Meta.TASKS.size()], 17, Color("fff6dd"), 100), 6)
	Ui.push(av)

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

static func _tree_lines(into: Control, have: Array[int], where: Callable, wide: float) -> void:
	var l := Lines.new()
	l.wide = wide
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in Meta.RELICS.size():
		for n: int in Meta.NEED[i % 5]:
			var from := i - i % 5 + n
			l.list.append([where.call(from), where.call(i), Ui.GOLD if have.has(from) and have.has(i) else Color("a99c84")])
	into.add_child(l)

func _screen() -> void:
	var b := _spot(Rect2(412, 146, 456, 278), "relikte")
	var have := save.relics()
	var where := func(i: int) -> Vector2:
		return Vector2(28 + (i / 5) * 136, 50) + _node_at(i) * Vector2(128, 172)
	_tree_lines(b, have, where, 2.6)
	for i in Meta.RELICS.size():
		var ic := Icon.make(Ui.RELIC_PIC[i], 32)
		ic.disc = Ui.GOLD if have.has(i) else Color("cfc3a6")
		ic.position = where.call(i) - Vector2(16, 16)
		ic.size = Vector2(32, 32)
		ic.modulate = Color.WHITE if have.has(i) else Color(0.75, 0.72, 0.68)
		b.add_child(ic)
	var h := Ui.title(b, "Relikte", 34, Ui.INK)
	h.position = Vector2(0, 4)
	h.size = Vector2(456, 42)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var free := save.glory_free()
	var can := 0
	for i in Meta.RELICS.size():
		can += 1 if not have.has(i) and Meta.reachable(i, have) and Meta.cost(i) <= free else 0
	var row := Ui.line(b, 8)
	row.position = Vector2(0, 226)
	row.size = Vector2(456, 40)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(Icon.make("@z-ruhm", 34))
	Ui.title(row, tr("%d Ruhm") % free, 27, Ui.INK)
	if can > 0:
		var hint := Ui.label(row, tr("(etwas zu holen!)"), 16, Color("b0301c"))
		Feder.an(hint).atmen()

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
			hand.zeig(spots.alle, Vector2.DOWN)
		"k-buch":
			hand.zeig(spots.buch, Vector2.LEFT)
		"k-kessel":
			hand.zeig(spots.kessel, Vector2.LEFT)
		"k-stufe":
			hand.zeig(spots.stufe, Vector2.UP)
		_:
			hand.zeig(spots.start if Einstieg.erster_run(save) else null, Vector2.DOWN if running else Vector2.RIGHT) # rechts steht dann „Run beenden“

func _tipp_done() -> void:
	if tipp != "":
		Einstieg.merken(save, tipp)
		tipp = ""

func _book() -> void:
	var b := _spot(Rect2(984, 278, 168, 106), "buch")
	var pic := TextureRect.new()
	pic.texture = load("res://stil/kino/buch.png")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	_tag(Rect2(986, 404, 270, 34), "%s  %d/%d" % [tr("Rezeptbuch"), save.book_count(), Meta.book_total()], "buch")

func _shelf() -> void:
	for i in Meta.POTS.size():
		var open_ := save.pot_open(i)
		var s := _spot(Rect2(986 + i * 69, 148, 67, 66), "kessel")
		var ic := Icon.make("@topf-" + Meta.POTS[i].id, 60)
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.offset_left = 2
		ic.offset_right = -2
		ic.offset_top = 10
		ic.modulate = Color.WHITE if open_ else Color(0.12, 0.1, 0.12, 0.85)
		s.add_child(ic)
		if not open_:
			var q := Icon.make("@z-frage", 30)
			q.position = Vector2(18, 24)
			q.size = Vector2(30, 30)
			s.add_child(q)
	_tag(Rect2(1040, 232, 160, 30), "Kessel wählen", "kessel")

func _tag(r: Rect2, text: String, panel: String) -> void:
	var b := _spot(r, panel, 0, Ui.PAPER)
	Ui.paint(b, Ui.PAPER, Ui.GOLD, 0, Ui.INK, "band")
	b.text = text
	b.add_theme_font_override("font", Ui.LOBSTER)
	b.add_theme_font_size_override("font_size", 19)
	for st: String in ["normal", "hover", "pressed"]:
		b.get_theme_stylebox(st).set_content_margin_all(2)

func _ticket() -> void:
	var b := Ui.button(props, "", 30, func() -> void:
		_tipp_done()
		hop()
		jubel = 1.0
		(resume_pressed if running else start_pressed).emit())
	spots.start = b
	b.position = Vector2(676, 538)
	b.size = Vector2(264, 78)
	var ticket := Ui.box(Ui.GOLD, Ui.INK, 12, 8, "ticket")
	ticket.zier = 1
	ticket.zier_farbe = Color("8a5a10", 0.8)
	ticket.dick = 4.0
	Ui.look(b, ticket, Color("ffe27a"))
	(b.get_child(0, true) as Feder).atmen()
	var v := _fill(b, 6, -4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	Ui.block(v, "Weiterspielen" if running else "Vorhang auf!", 34, Ui.INK, 200).add_theme_font_override("font", Ui.LOBSTER)
	Ui.block(v, "Der Run wartet auf dich" if running else "Neuer Run", 14, Ui.INK, 200)
	if running:
		var e := Ui.button(props, "Run beenden und Ruhm mitnehmen", 14, func() -> void: finish_pressed.emit())
		e.position = Vector2(956, 566)
		e.size = Vector2(262, 40)
	elif int(save.data.stufe_frei) > 0 and Meta.WORLDS[save.world()].id != "krimi": # die Probe gibt es nur in einer Schwierigkeit
		var e := _spot(Rect2(956, 540, 262, 74), "kessel", 0, Ui.PAPER)
		Ui.paint(e, Ui.PAPER, Color("fff9e8"), 12, Ui.INK, "ticket")
		spots.stufe = e
		var w := _fill(e, 6, -2)
		w.alignment = BoxContainer.ALIGNMENT_CENTER
		Ui.block(w, Meta.STUFEN[save.data.stufe].name, 22, Ui.INK, 240).add_theme_font_override("font", Ui.LOBSTER)
		Ui.block(w, _stufe_pay(save.data.stufe), 14, Ui.PAPER_DIM, 240)
	var pc := PanelContainer.new()
	pc.position = Vector2(178, 536)
	pc.custom_minimum_size = Vector2(290, 62)
	var air := Ui.box(Color("fffaf0"), Ui.INK, 24, 12, "blase")
	air.zipfel = Vector2(212, -46)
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
		var old := board
		board = null
		overlay.remove_child(old)
		root.add_child(old)
		root.move_child(old, overlay.get_index() + 1)
		old.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var out := old.create_tween()
		out.tween_property(old, "offset_transform_position:y", 26.0, 0.07)
		out.tween_property(old, "offset_transform_position:y", -820.0, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		out.tween_callback(old.queue_free)
	Ui.clear(overlay)
	if was != "" and tipp == "": # der nächste Tipp, falls einer wartet
		_point()
		if tipp != "":
			say()

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and open_panel != "" and event.is_pressed() and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

var board: Kulisse.Tafel
var falling := false
var fresh := false # Tafel oder Seite wurde gerade aufgeschlagen

func show_panel(which: String, at_tab := 0) -> void:
	var falls := open_panel != which
	falling = falls
	fresh = falls or tab != at_tab
	open_panel = which
	tab = at_tab
	if tipp == "k-" + which or tipp == "k-stufe" and which == "kessel":
		_tipp_done()
		hand.zeig(null)
	Ui.clear(overlay)
	var veil := Button.new() # Klick daneben schließt
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	for st: String in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.08, 0.06, 0.08, 0.72)
		veil.add_theme_stylebox_override(st, s)
	veil.pressed.connect(close)
	overlay.add_child(veil)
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
	if falls: # fällt aus dem Schnürboden, schlägt kurz durch und pendelt aus
		pc.offset_transform_position.y = -780.0
		var tw := pc.create_tween()
		tw.tween_property(pc, "offset_transform_position:y", 16.0, 0.24).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(pc, "offset_transform_position:y", -11.0, 0.1).set_ease(Tween.EASE_OUT)
		tw.tween_property(pc, "offset_transform_position:y", 0.0, 0.1).set_ease(Tween.EASE_IN)
		var sw := pc.create_tween()
		sw.tween_interval(0.22)
		for k: float in [0.012, -0.007, 0.003, 0.0]:
			sw.tween_property(pc, "offset_transform_rotation", k, 0.13).set_trans(Tween.TRANS_SINE)
	var v := Ui.rows(pc, 8)
	var head := Ui.line(v, 10)
	var band := PanelContainer.new()
	band.add_theme_stylebox_override("panel", Ui.box(Ui.RED, Ui.INK, 0, 0, "band").rand_innen(34, 1))
	head.add_child(band)
	Ui.shadow(Ui.title(band, {"aufgaben": "Aufgaben", "buch": "Rezeptbuch", "relikte": "Relikte", "kessel": "Welcher Kessel läuft los?", "filme": "Was läuft heute?", "zettel": "Merkzettel" if at_tab == 0 else "Letzte Runs"}[which], 36, Color("fff3d6")), 7)
	Ui.push(head)
	match which:
		"aufgaben":
			_tabs(head, Meta.ARTEN)
			_task_page(v)
		"buch":
			_tabs(head, Meta.BOOK)
			_book_page(v)
		"relikte":
			_relic_page(head, v)
		"kessel":
			_pot_page(v)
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

func _tabs(p: Node, names: Array[String]) -> void:
	for i in names.size():
		var b := Ui.button(p, names[i], 18, func() -> void: show_panel(open_panel, i))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if i == tab:
			Ui.paint(b, Ui.GOLD)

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

func _task_page(p: Node) -> void:
	var g := _grid(p, 4)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var hot := save.suggested()
	var i := 0
	for task in Meta.TASKS:
		if task.art != tab:
			continue
		var done := save.done(task.id)
		var pc := _card(g, Vector2(264, 164), Color("dfe8c2") if done else (Color("ffe9a6") if hot.has(task.id) else Ui.PAPER))
		_pop(pc, i, 0.008)
		i += 1
		var v := Ui.rows(pc, 3)
		Ui.title(v, task.name, 23, Ui.INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var h := Ui.line(v, 8)
		h.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var pic := Icon.make(Ui.reward_pic(task.lohn), 54)
		pic.disc = Kulisse.ART_FARBE[task.art].lightened(0.2)
		h.add_child(pic)
		if done: # abgehakt, quer über das Bild
			var tick := Icon.make("@z-haken", 46)
			tick.position = Vector2(17, 20)
			tick.size = Vector2(46, 46)
			pic.modulate = Color(1, 1, 1, 0.75)
			pic.add_child(tick)
		var side := Ui.rows(h, 2)
		side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		Ui.block(side, Ui.task_text(task), 14, Ui.INK, 180, false).add_theme_constant_override("line_spacing", 0)
		var pr := Meta.progress(task.id, null, save.data.zahlen)
		if not done and pr[1] > 1:
			Ui.block(side, tr("%d von %d") % pr, 14, Color("b0301c"), 180, false)
		Ui.block(v, Ui.reward_text(task.lohn), 14, Color("3f7a22") if done else Color("8a4a24"), 236)
		var pin := Pin.new() # Reißzwecke, golden bei Vorschlägen
		pin.farbe = Ui.GOLD if hot.has(task.id) else Kulisse.ART_FARBE[task.art]
		pc.add_child(pin)
	Ui.block(p, "Gelber Zettel: ein Vorschlag für den nächsten Run. Es zählen aber immer alle.", 15, Ui.INK)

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

## Zwei aufgeschlagene Seiten, dazwischen der Falz
func _book_page(p: Node) -> void:
	var n := Meta.BOOK_SIZE[tab]
	var per := ceili(n / 4.0) * 2 # Einträge je Seite
	var high := {4: 120.0, 3: 172.0, 2: 250.0}[per / 2] as float
	var big := high > 200.0
	var pages := Ui.line(p, 44)
	pages.alignment = BoxContainer.ALIGNMENT_CENTER
	pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var g: Array[GridContainer] = [_grid(pages, 2, 8), _grid(pages, 2, 8)]
	for i in n:
		var known := save.in_book(tab, i)
		var pc := _card(g[i / per], Vector2(252, high), Color("fffaf0") if known else Color("ddcfae"))
		var look := pc.get_theme_stylebox("panel") as Tusche
		look.wurf = Vector2.ZERO
		look.dick = 2.4
		_pop(pc, i)
		var h: BoxContainer = Ui.rows(pc, 6) if big else Ui.line(pc, 8)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		var secret := not known and tab in [1, 4] # bei Mischungen verriete schon der Umriss zu viel
		var pic := Icon.make("@z-frage" if secret else Ui.book_pic(tab, i), 96 if big else (72 if high > 130.0 else 52))
		if known and tab == 0:
			pic.disc = World.TROOP_COLOR[i]
		pic.modulate = Color.WHITE if known or secret else Color(0.02, 0.01, 0.02, 0.7)
		h.add_child(pic)
		var wide := 226.0 if big else (148.0 if high > 130.0 else 168.0)
		var v := Ui.rows(h, 2)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var name_ := Ui.block(v, Ui.book_name(tab, i) if known else "???", 22 if big else 19, Ui.INK, wide, big)
		name_.add_theme_font_override("font", Ui.LOBSTER)
		name_.add_theme_constant_override("line_spacing", -4)
		var text := ""
		var sub := ""
		if known:
			text = [Meta.T_JOKE, Meta.M_JOKE, Meta.F_JOKE, Meta.B_JOKE, Duo.TEXT][tab][i]
			if tab == 2:
				sub = Sim.FINDS[i][1]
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
		if sub != "":
			Ui.block(v, sub, 13, Ui.INK, wide, false).add_theme_constant_override("line_spacing", -1)
		Ui.block(v, text, 12 if tab == 2 else (15 if big else 13), Ui.PAPER_DIM, wide, big).add_theme_constant_override("line_spacing", -1)

static func _stufe_pay(i: int) -> String:
	var ts := TranslationServer
	return ts.translate("+%d %% Ruhm") % roundi(Sim.STUFE_RUHM * i * 100.0) if i > 0 else str(ts.translate("Schwierigkeit wählen"))

## Sechs Vorstellungen, jede behält die Regeln der vorigen.
func _stufen_row(p: Node) -> void:
	var free := int(save.data.stufe_frei)
	var h := Ui.line(p, 8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in Meta.STUFEN.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(174, 62)
		b.disabled = i > free
		var on := int(save.data.stufe) == i
		Ui.paint(b, Ui.GOLD if on else (Ui.PAPER if i <= free else Color("cfc0a0")), Color("fff9e8"), 10, Ui.INK, "ticket")
		Feder.an(b, 0.02)
		_pop(b, i)
		b.mouse_entered.connect(_explain_stufe.bind(i))
		b.pressed.connect(func() -> void:
			save.set_stufe(i)
			refresh())
		h.add_child(b)
		var v := _fill(b, 4, -2)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		Ui.block(v, Meta.STUFEN[i].name if i <= free else "???", 15, Ui.INK, 150).add_theme_font_override("font", Ui.LOBSTER)
		Ui.block(v, "Normal" if i == 0 else _stufe_pay(i), 13, Ui.PAPER_DIM, 160)
	var foot := _card(p, Vector2(0, 92), Ui.PAPER)
	var w := Ui.rows(foot, 2)
	w.alignment = BoxContainer.ALIGNMENT_CENTER
	detail = Ui.block(w, "", 17, Ui.INK)
	detail_2 = Ui.block(w, "", 14, Ui.PAPER_DIM)
	_explain_stufe(int(save.data.stufe))

func _explain_stufe(i: int) -> void:
	var free := int(save.data.stufe_frei)
	if i > free:
		detail.text = "Kommt nach einem Sieg in der Vorstellung davor."
		detail_2.text = ""
		return
	var s: Dictionary = Meta.STUFEN[i]
	detail.text = "%s: %s" % [tr(s.name), tr(s.text)]
	if i == 0:
		detail_2.text = "Nach dem ersten Sieg gibt es spätere Vorstellungen: härter, mit mehr Ruhm." if free == 0 else ""
		return
	var also: Array[String] = [tr("Gegner halten %d %% mehr aus und schlagen %d %% härter zu.") % [roundi(Sim.STUFE_HP * i * 100.0), roundi(Sim.STUFE_DMG * i * 100.0)]]
	for k in range(1, i):
		also.append(tr(Meta.STUFEN[k].text))
	detail_2.text = tr("Dazu: %s") % " ".join(also)

## Auswahlkarte: die gewählte strahlt und hat einen goldenen Rahmen
func _choice(b: Button, i: int, on: bool, open_: bool) -> void:
	var s := Ui.box(Color("fff3cf") if on else (Ui.PAPER if open_ else Color("cfc0a0")), Ui.INK, 12, 8)
	s.zier = 2 if open_ else 1
	s.zier_farbe = Color("c98a14") if on else Color(Ui.INK, 0.35)
	s.dick = 4.5 if on else 3.2
	Ui.look(b, s, Color("fffaf0"))
	if open_:
		Feder.an(b, 0.012)
	_pop(b, i)

## Schleife quer über den unteren Rand
func _next_up(b: Control) -> void:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", Ui.box(Ui.RED, Ui.INK, 0, 0, "band").rand_innen(30, 1))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pc)
	Ui.shadow(Ui.title(pc, "Läuft als Nächstes", 22, Color("fff3d6")), 5)
	pc.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	pc.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pc.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pc.offset_bottom = 20

func _pot_page(p: Node) -> void:
	var g := _grid(p, 4)
	for i in Meta.POTS.size():
		var pot: Dictionary = Meta.POTS[i]
		var open_ := save.pot_open(i)
		var b := Button.new()
		b.custom_minimum_size = Vector2(266, 380)
		b.disabled = not open_
		var on := save.pot() == i
		_choice(b, i, on, open_)
		b.pressed.connect(func() -> void:
			save.set_pot(i)
			refresh())
		g.add_child(b)
		var v := _fill(b, 14, 4)
		if on: # Platz für die Schleife
			v.offset_bottom = -36
		var pic := Icon.make("@topf-" + pot.id, 104)
		pic.modulate = Color.WHITE if open_ else Color(0.1, 0.08, 0.1, 0.75)
		v.add_child(pic)
		Ui.block(v, pot.name if open_ else "???", 27, Ui.INK, 200).add_theme_font_override("font", Ui.LOBSTER)
		Ui.block(v, pot.text if open_ else tr("Gibt es für die Aufgabe „%s“.") % tr(Meta.unlocked_by("kessel", i).name), 15, Ui.INK, 236)
		Ui.push(v)
		if save.stamps(i) > 0: # ein Stern je gewonnener Vorstellung
			var row := Ui.line(v, 2)
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			for k in Meta.STUFEN.size():
				var star := Icon.make("@z-ruhm", 24)
				star.modulate = Color.WHITE if k < save.stamps(i) else Color(0.2, 0.17, 0.2, 0.25)
				row.add_child(star)
		if on:
			_next_up(b)
	Ui.push(p)
	_stufen_row(p)

var bought := -1 # gerade gekauftes Relikt, für den Knall

func _relic_page(head: Node, p: Node) -> void:
	var have := save.relics()
	var free := save.glory_free()
	head.add_child(Icon.make("@z-ruhm", 40))
	Ui.title(head, tr("%d Ruhm") % free, 30, Ui.INK).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var back := Ui.button(head, "Alles zurückgeben", 18, func() -> void:
		save.set_relics([])
		save.store()
		refresh())
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.disabled = have.is_empty()
	var area := Control.new()
	area.custom_minimum_size = Vector2(1106, 458)
	p.add_child(area)
	for k in 3: # drei Leinwände nebeneinander
		var pc := _card(area, Vector2(346, 456), Color("fffaf0"))
		pc.position = Vector2(27 + k * 353, 0)
		Ui.title(Ui.rows(pc), Meta.BRANCHES[k], 26, Ui.PAPER_DIM)
	var where := func(i: int) -> Vector2:
		return Vector2((i / 5) * 353 + 30, 0) + _node_at(i) * Vector2(340, 430) + Vector2(0, 4)
	_tree_lines(area, have, where, 5.0)
	for i in Meta.RELICS.size():
		var mine := have.has(i)
		var near := Meta.reachable(i, have)
		var can := near and free >= Meta.cost(i)
		var b := Button.new()
		b.size = Vector2(72, 72)
		b.position = where.call(i) - Vector2(36, 38)
		var c := Ui.GOLD if mine else (Color("cdee9a") if can else Color("cfc0a0"))
		for st: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, Ui.box(c if st == "normal" else c.lightened(0.4), Ui.INK if st == "normal" else Color("c8413e"), 36, 4))
		var ic := Icon.make(Ui.RELIC_PIC[i], 50)
		ic.position = Vector2(11, 11)
		ic.size = Vector2(50, 50)
		ic.modulate = Color.WHITE if mine or near else Color(1, 1, 1, 0.45)
		b.add_child(ic)
		b.mouse_entered.connect(func() -> void: _explain(i))
		b.pressed.connect(func() -> void:
			var owned := have.has(i)
			if save.toggle_relic(i):
				bought = -1 if owned else i
				refresh()
				bought = -1
			_explain(i))
		area.add_child(b)
		var f := Feder.an(b, 0.04)
		if can and not mine: # bezahlbar: macht auf sich aufmerksam
			f.atmen()
		if bought == i:
			f.stoss(-6.0, 1.2)
			Kulisse.Knall.bei(area, where.call(i), 58.0)
			jubel = 1.6
			hop()
		var n := Ui.block(area, Meta.RELICS[i].name, 15, Ui.INK, 160)
		n.autowrap_mode = TextServer.AUTOWRAP_OFF
		n.custom_minimum_size.x = 0.0
		n.add_theme_color_override("font_outline_color", Color("fffaf0")) # hält die Linien auf Abstand
		n.add_theme_constant_override("outline_size", 9)
		n.reset_size()
		n.position = where.call(i) + Vector2(-n.size.x * 0.5, 36)
		if not mine:
			var price := Ui.label(area, str(Meta.cost(i)), 17, Color("3f7a22") if can else Ui.PAPER_DIM)
			price.position = where.call(i) + Vector2(42, -14)
	var side := MarginContainer.new()
	side.add_theme_constant_override("margin_left", 27)
	side.add_theme_constant_override("margin_right", 27)
	p.add_child(side)
	var foot := _card(side, Vector2(0, 74), Color("fffaf0"))
	var v := Ui.rows(foot, 2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	detail = Ui.block(v, "Relikte gelten in jedem Run. Klick zum Kaufen, noch ein Klick gibt den vollen Ruhm zurück.", 19, Ui.INK)
	detail_2 = Ui.block(v, "Umverteilen kostet nichts.", 15, Ui.PAPER_DIM)

func _explain(i: int) -> void:
	var r: Dictionary = Meta.RELICS[i]
	detail.text = "%s: %s" % [tr(r.name), tr(r.text)]
	var have := save.relics()
	var cost := Meta.cost(i)
	if have.has(i):
		detail_2.text = tr("Gehört dir. Ein Klick gibt %d Ruhm zurück.") % cost
	elif not Meta.reachable(i, have):
		detail_2.text = tr("Kostet %d Ruhm. Erst muss eins darüber leuchten.") % cost
	elif save.glory_free() < cost:
		detail_2.text = tr("Kostet %d Ruhm. Dir fehlen noch %d.") % [cost, cost - save.glory_free()]
	else:
		detail_2.text = tr("Kostet %d Ruhm. Klick zum Kaufen.") % cost

# ---------------------------------------------------------------- Filme

## Leiste über dem Startknopf: welcher Film läuft, ein Klick wechselt ihn. Während eines Runs steht er fest.
func _now_showing() -> void:
	var i := save.world()
	if running:
		return
	var neu := save.fresh_film()
	var fresh := neu > 0 and i != neu
	_tag(Rect2(676, 496, 264, 36), tr("Neu im Programm: %s") % tr(Meta.WORLDS[neu].genre) if fresh else tr("Heute läuft: %s") % tr(Meta.WORLDS[i].genre), "filme")
	if fresh:
		Ui.paint(props.get_child(props.get_child_count() - 1), Ui.GOLD, Color("fff0b0"), 0, Ui.INK, "band")

func _film_page(p: Node) -> void:
	Ui.push(p)
	var g := _grid(p, 3, 14)
	for i in Meta.WORLDS.size():
		var film_: Dictionary = Meta.WORLDS[i]
		var open_ := save.world_open(i)
		var on := save.world() == i
		var b := Button.new()
		b.custom_minimum_size = Vector2(358, 452)
		b.disabled = not open_
		_choice(b, i, on, open_)
		b.pressed.connect(func() -> void:
			save.set_world(i)
			refresh())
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
		Ui.block(v, film_.text if open_ else tr("Läuft an, sobald du die Aufgabe „%s“ geschafft hast.") % tr(Meta.task("umruehrer").name), 16, Ui.INK, 322)
		Ui.push(v)
		if on:
			_next_up(b)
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
		b.custom_minimum_size = Vector2(358, 400)
		b.disabled = not da
		_choice(b, i, on, da)
		g.add_child(b)
		var v := _fill(b, 18, 8)
		if not da:
			v.alignment = BoxContainer.ALIGNMENT_CENTER
			Ui.block(v, "Leer. Nach einem Run kannst du dir merken, womit du gespielt hast.", 17, Ui.PAPER_DIM, 300)
			continue
		b.pressed.connect(func() -> void:
			save.zettel_an(i)
			refresh())
		var z: Dictionary = save.data.zettel[i]
		Ui.block(v, zettel_name(z), 25, Ui.INK, 322).add_theme_font_override("font", Ui.LOBSTER)
		Ui.block(v, tr("Gewonnen") if z.get("sieg", false) else tr("Bis Welle %d") % int(z.get("welle", 1)), 16, Color("3f7a22") if z.get("sieg", false) else Ui.PAPER_DIM, 322)
		var arten := _reihe(v)
		var rest := _reihe(v)
		for id: String in z.karten:
			var ic := Icon.make(id, 58 if id[0] == "t" else 48)
			(arten if id[0] == "t" else rest).add_child(ic)
		var werte := _reihe(v)
		for s in 4:
			if int(z.werte[s]) > 0:
				werte.add_child(Icon.make("s%d" % s, 26))
				Ui.label(werte, str(int(z.werte[s])), 18, Ui.INK)
		Ui.push(v)
		var weg := Ui.button(v, "Wegwerfen", 15, func() -> void:
			save.zettel_weg(i)
			refresh())
		weg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		Ui.paint(weg, Color("e58a80"), Color("ffb3a6"))
		if on:
			var band := Ui.block(v, "Gilt im nächsten Run", 18, Color("9a5a10"), 322)
			band.add_theme_font_override("font", Ui.LOBSTER)
	Ui.push(p)
	Ui.block(p, "Was auf dem Zettel steht, liegt im nächsten Run öfter aus. Nehmen musst du es selbst.", 18, Ui.PAPER)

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

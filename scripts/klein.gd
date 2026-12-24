class_name Klein
extends Control
## Anzeige für das kleine Fenster (480 x 270 gerechnet, siehe fenster.gd). Eigene, größere Schrift statt verkleinertem Bild.
## Seitenblick: Der Rahmen ist dunkel, wenn alles läuft, rot, wenn es knapp wird, und golden, wenn eine Wahl wartet.
## Liest nur aus Sim und Hud. Gewählt wird über dieselben Signale wie in der großen Anzeige.

signal big_pressed
signal size_pressed

const PAD := 14
const GUARD := 0.5 # so lange nach dem Aufgehen zählen Klicks nicht, falls man gerade etwas anderes anklicken wollte

var hud: Hud
var fenster: Fenster
var state := "" # was gerade aufgebaut ist
var opened := 0.0
var t := 0.0
var fight := Control.new()
var sign_: Requisite.Tafel
var wave: Label
var danach: Icon # Hut der nächsten Welle oder der Boss, der gleich kommt
var pfeil: Label
var boss: Requisite.Rohr
var boss_bild: Icon
var life: Requisite.Topf
var xp: Requisite.Rohr
var level: Label
var banner: Label
var toast: Requisite.Tafel
var toast_icon: Icon
var toast_title: Label
var toast_text: Label
var veil := ColorRect.new()
var panel := VBoxContainer.new() # Karten, Boss-Frage oder Ergebnis
var hint: Label
var buttons := HBoxContainer.new()
var sound_btn: Button
var lamps := Requisite.Lampen.new(11.0, 26.0)
var teeth := Requisite.Zacken.new(20.0)
var frame := Panel.new()
var frame_box := StyleBoxFlat.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP # hier lässt sich das Fenster ziehen
	theme = hud.root.theme
	_fill(fight, self)
	fight.add_child(teeth)
	sign_ = Requisite.Tafel.new(Vector4(12, 0, 12, 3))
	sign_.schnur = 20.0
	sign_.rad = 7.0
	sign_.wurf = 2.0
	sign_.position = Vector2(PAD, 12)
	fight.add_child(sign_)
	var zeile := hud._icons(sign_, 5)
	wave = _titel(zeile, "", 20, Hud.INK)
	pfeil = _text(zeile, "►", 12, Color("7a675c"))
	danach = Icon.make("q0", 25)
	zeile.add_child(danach)
	boss = hud.bar(fight, Hud.RED, Vector2(210, 15))
	boss.position = Vector2(PAD + 26, 50)
	boss_bild = Icon.make(Ui.BOSS_PIC[0], 34)
	boss_bild.disc = Hud.RED
	boss_bild.size = boss_bild.custom_minimum_size
	boss_bild.position = Vector2(-22, -10)
	boss.add_child(boss_bild)
	life = Requisite.Topf.new(78.0)
	fight.add_child(life)
	life.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	life.position = Vector2(PAD - 4, size.y - 78 - 9)
	xp = hud.bar(fight, Hud.GOLD, Vector2(0, 19), "stern")
	xp.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	xp.offset_left = PAD + 84
	xp.offset_right = -PAD - 2
	xp.offset_top = -PAD - 19
	xp.offset_bottom = -PAD
	level = _on_bar(xp, 14)
	banner = _titel(fight, "", 28)
	hud._shadow(banner)
	banner.add_child(Requisite.Band.new())
	banner.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	banner.offset_top = 66
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_build_toast()
	veil.color = Color(0.1, 0.07, 0.09, 0.72)
	_fill(veil, self)
	panel.add_theme_constant_override("separation", 6)
	_fill(panel, self)
	panel.offset_left = PAD
	panel.offset_top = 6
	panel.offset_right = -PAD
	panel.offset_bottom = -PAD
	_fill(lamps, self)
	frame_box.draw_center = false
	frame_box.set_corner_radius_all(12)
	frame.add_theme_stylebox_override("panel", frame_box)
	_fill(frame, self)
	_build_buttons()
	hide()

## Schrift, die bei "Schrift: Groß" bleibt, wie sie ist: Hier ist sie schon für das kleine Fenster gemacht.
func _text(p: Node, text := "", gross := 18, c := Hud.PALE) -> Label:
	return hud.label(p, text, gross, c, true)

func _titel(p: Node, text := "", gross := 34, c := Hud.PALE) -> Label:
	return hud.title(p, text, gross, c, true)

func _passend(l: Label, gross: int, breit: float) -> void:
	Requisite.passend(l, gross, breit, true)

func _fill(c: Control, p: Node) -> void:
	c.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(c)
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func _on_bar(b: Requisite.Rohr, size_: int) -> Label:
	var l := _titel(b, "", size_, Color.WHITE)
	l.add_theme_color_override("font_outline_color", Hud.INK)
	l.add_theme_constant_override("outline_size", 5)
	l.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

func _build_toast() -> void:
	toast = Requisite.Tafel.new(Vector4(10, 4, 10, 6))
	fight.add_child(toast)
	toast.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	toast.grow_horizontal = GROW_DIRECTION_BEGIN
	toast.grow_vertical = GROW_DIRECTION_BEGIN
	toast.offset_right = -PAD - 2
	toast.offset_bottom = -PAD - 32
	var h := hud._icons(toast, 8)
	toast_icon = Icon.make("kiste", 34)
	h.add_child(toast_icon)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(v)
	toast_title = _titel(v, "", 18, Hud.INK)
	toast_text = _text(v, "", 13, Hud.INK)
	toast_text.custom_minimum_size.x = 170
	toast_text.add_theme_constant_override("line_spacing", -4)
	toast_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

## Nur zu sehen, wenn die Maus über dem Fenster ist
func _build_buttons() -> void:
	buttons.add_theme_constant_override("separation", 4)
	add_child(buttons)
	buttons.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	buttons.grow_horizontal = GROW_DIRECTION_BEGIN
	buttons.offset_right = -PAD
	buttons.offset_top = 7
	hud._small(buttons, "Größe", "groesse", size_pressed.emit, "", 32.0)
	sound_btn = hud._small(buttons, "Ton an", "ton", hud.sound_pressed.emit, "", 32.0)
	hud._small(buttons, "Groß", "gross", big_pressed.emit, "F9", 32.0)

func _gui_input(e: InputEvent) -> void:
	var m := e as InputEventMouseButton
	if m == null or not m.pressed or m.button_index != MOUSE_BUTTON_LEFT:
		return
	if m.double_click:
		big_pressed.emit()
	else:
		fenster.grab()

# ---------------------------------------------------------------- Jedes Bild

func draw(delta: float) -> void:
	var sim := hud.sim
	if sim == null or not visible:
		return
	t += delta
	var want := "kampf"
	if sim.over:
		want = "ende" if not hud.news.is_empty() and not hud.szene else ""
	elif sim.paused and not hud.szene:
		want = "boss" if sim.decision else "karten %d %s %s %d" % [sim.player_level, sim.offer, sim.pinned, sim.redeals]
	if want != state:
		state = want
		_open(want)
	var share := sim.hp / sim.max_hp
	var pulse := 0.5 + 0.5 * sin(t * 4.5)
	var c := Hud.INK
	if sim.over:
		c = Hud.GOLD.darkened(0.3) if sim.won else Hud.RED.darkened(0.3)
	elif sim.paused:
		c = Hud.INK
	elif share < 0.4:
		c = Hud.RED.lerp(Color("5a0f0a"), pulse * 0.7)
	if frame_box.border_color != c:
		frame_box.border_color = c
	frame_box.set_border_width_all(4 if share < 0.4 and not sim.paused else 3)
	lamps.visible = sim.paused and not hud.szene and not sim.over and not hud.farblos
	teeth.visible = share < 0.4
	teeth.tief = lerpf(18.0, 7.0, clampf(share / 0.4, 0.0, 1.0)) # je knapper, desto länger
	var over := fenster.hovered() and not fenster.dragging()
	buttons.visible = over
	if hint != null:
		hint.visible = not over
		if hud.nag.visible:
			hint.text = hud.nag_label.text
	fight.visible = (not sim.paused or hud.szene) and not sim.over
	veil.visible = not fight.visible and not hud.szene
	if fight.visible:
		life.lauf(share, delta)
		_fight(sim, over)

func _fight(sim: Sim, over: bool) -> void:
	var there := sim.boss != null
	sign_.visible = not over and not hud.titel.besetzt()
	var had := wave.text
	boss.visible = there and not over
	if there:
		wave.text = sim.enemy_name(sim.boss.kind)
		boss.value = hud.boss_bar.value
		boss.spur = hud.boss_bar.spur
		hud._bild(boss_bild, hud.boss_face.kind)
	else:
		var n := "%d/%d" % [sim.wave + 1, sim.last_wave()] if sim.wave < sim.last_wave() else "%d" % (sim.wave + 1)
		wave.text = "%s  %s" % [n, tr(sim.wave_name(sim.wave_kinds[sim.wave]))]
	var k: int = sim.wave_kinds[sim.wave + 1]
	var bild := ""
	if not there and not sim.is_boss_wave() and hud.einstieg.zeigt("wellen"):
		if k >= Sim.W_BOSS1 and k <= Sim.W_BOSS3:
			bild = Ui.BOSS_PIC[Programm.boss_bild(sim, k - Sim.W_BOSS1)]
		elif sim.fragen[sim.wave + 1] >= 0:
			bild = "q%d" % sim.fragen[sim.wave + 1]
	var neu := danach.visible != (bild != "")
	danach.visible = bild != ""
	pfeil.visible = danach.visible
	if bild != "":
		hud._bild(danach, bild)
	if wave.text != had or neu:
		sign_.reset_size()
	xp.value = hud.xp_bar.value
	level.text = hud.xp_label.text
	if xp.value > 0.9:
		xp.queue_redraw()
	# Ansagen und Kisten kommen fertig aus der großen Anzeige
	banner.modulate.a = hud.banner.modulate.a
	banner.pivot_offset = banner.size * 0.5
	banner.scale = hud.banner.scale
	if banner.text != hud.banner.text:
		banner.text = hud.banner.text
		_fit(banner, 28, 380)
		(banner.get_child(0) as Control).queue_redraw()
	toast.modulate.a = hud.toast.modulate.a if not hud.titel.haelt else 0.0
	toast.position = size - Vector2(PAD + 2, PAD + 30) - toast.size
	if toast_title.text != hud.toast_title.text or toast_text.text != hud.toast_text.text:
		toast_title.text = hud.toast_title.text
		toast_text.text = hud.toast_text.text
		toast_icon.kind = hud.toast_icon.kind
		toast_icon.tint = hud.toast_icon.tint
		toast_icon.queue_redraw()
		toast.farbe = hud.toast.farbe
		toast.size = Vector2.ZERO

func _fit(l: Label, size_: int, wide: float) -> void:
	_passend(l, size_, wide)

# ---------------------------------------------------------------- Wahl

func _open(what: String) -> void:
	hint = null
	for c in panel.get_children():
		panel.remove_child(c)
		c.queue_free()
	opened = t
	match what.get_slice(" ", 0):
		"karten":
			_cards()
		"boss":
			_boss()
		"ende":
			_end()

## Klicks zählen erst nach kurzer Zeit und nur einmal.
func _pick(f: Callable) -> void:
	if t - opened >= GUARD:
		f.call()

func _head(text: String, side: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.mouse_filter = MOUSE_FILTER_IGNORE
	h.custom_minimum_size.y = 28
	h.add_theme_constant_override("separation", 10)
	panel.add_child(h)
	var l := _titel(h, text, 22, Hud.GOLD)
	hud._shadow(l)
	hint = _text(h, side, 13, Hud.PALE)
	hint.size_flags_horizontal = SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return h

func _cards() -> void:
	var sim := hud.sim
	_head(tr("Level %d") % sim.player_level, hud._wave_hint())
	var g := GridContainer.new()
	g.columns = 2
	g.mouse_filter = MOUSE_FILTER_IGNORE
	g.size_flags_vertical = SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	panel.add_child(g)
	for id in sim.offer:
		_card(g, id)
	var neu := sim.can_redeal() and hud.einstieg.zeigt("neuziehen")
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 6)
	last.mouse_filter = MOUSE_FILTER_IGNORE
	if sim.offer.size() % 2 == 1:
		g.add_child(last)
	else:
		panel.add_child(last)
	last.size_flags_horizontal = SIZE_EXPAND_FILL
	last.size_flags_vertical = SIZE_EXPAND_FILL
	last.size_flags_stretch_ratio = 0.5 # neben zwei Reihen Karten eine halbe
	var skip := _choice(last, hud.keep_pressed.emit, Color("b9b5ae") if hud.farblos else Color("cdee9a"))
	var tight := neu and last.get_parent() == g # fünf Karten und Neuziehen: wenig Platz
	_centered(_words(skip, "Nichts nehmen", tr("+%d %% XP") % roundi(sim.skip_gain() * 100.0) if tight and sim.pot != Sim.K_SUPPE else Hud.keep_words(sim, true)))
	if neu:
		var again := _choice(last, hud.redeal_pressed.emit, Hud.PAPER)
		again.size_flags_stretch_ratio = 0.6
		again.tooltip_text = Hud.redeal_words(sim)
		var w := _words(again, "Andere Karten", "" if tight else Hud.redeal_words(sim))
		_centered(w)
		if tight:
			var l: Label = w.get_child(0)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.add_theme_font_size_override("font_size", 16)
			l.add_theme_constant_override("line_spacing", -4)
			w.get_child(1).hide()
			var s := skip.get_child(0) as VBoxContainer
			_passend(s.get_child(0), 17, 108.0)
			(s.get_child(1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _centered(v: VBoxContainer) -> void:
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	for l: Label in v.get_children():
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _choice(p: Node, f: Callable, c: Color) -> Requisite.Karte:
	var b := Requisite.Karte.new()
	b.farbe = c
	b.rad = 7.0
	b.stolz = 1.02
	b.neigung = 0.0
	b.wurf = 2.0
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.size_flags_vertical = SIZE_EXPAND_FILL
	b.pressed.connect(_pick.bind(f))
	p.add_child(b)
	return b

## Zwei Zeilen Text in einem Knopf, left: Platz für ein Bild
func _words(b: Button, head: String, text: String, left := 0) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", -1)
	b.add_child(v)
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.offset_left = 8 + left
	v.offset_right = -7
	v.offset_top = 4
	v.offset_bottom = -4
	_titel(v, head, 18, Hud.INK)
	_text(v, text, 13, Hud.INK).add_theme_constant_override("line_spacing", -3)
	return v

## So viele Zeilen braucht ein Text auf einer Karte.
func _zeilen(text: String, s: int) -> int:
	return roundi(Ui.TEXT.get_multiline_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, 149.0, s).y / Ui.TEXT.get_height(s))

func _card(g: Node, id: String) -> void:
	var sim := hud.sim
	var i := Sim.num(id)
	var own := Hud.card_own(id)
	var b := _choice(g, hud.take_pressed.emit.bind(id), Hud.card_paper(id))
	b.disabled = not sim.can_take(id)
	var words := Hud.card_words(sim, id)
	var face := Icon.make(own, 50)
	var plakat := Szenen.kuerzel(sim, id)
	b.szene = Szenen.bild(plakat)
	if b.szene != null: # das Bild malt die Karte selbst, hier hängt nur noch der Hut dran
		b.ausschnitt = Szenen.klein(plakat)
		face.self_modulate.a = 0.0
	face.disc = Icon.farbe(own)
	b.add_child(face)
	face.set_anchors_and_offsets_preset(PRESET_CENTER_LEFT)
	face.position = Vector2(8, -25)
	if hud.einstieg.zeigt("wellen"): # Hut der Frage, gegen die diese Karte hilft
		var y := 30.0 # rechts am Bild, links sitzt die Nadel
		for q in Fragen.offen(sim):
			if Fragen.hilft(sim, id, q) > 0.0:
				var hut := Icon.make("q%d" % q, 24)
				face.add_child(hut)
				hut.size = Vector2(24, 24)
				hut.position = Vector2(30.0, y)
				y -= 24.0
	var v := _words(b, words[0], words[1], 56)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	(v.get_child(1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var eng := _zeilen(words[1], 13) > 2
	if eng:
		(v.get_child(1) as Label).add_theme_font_size_override("font_size", 11)
	var haken := Hud.card_catch(sim, id)
	if haken != "": # wenig Platz: beide Sätze kleiner
		(v.get_child(1) as Label).add_theme_font_size_override("font_size", 11)
		eng = _zeilen(words[1], 11) + _zeilen(haken, 11) > 2
		var y := _text(v, haken, 11, Color("b3261a"))
		y.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		y.add_theme_constant_override("line_spacing", -3)
		if eng:
			y.add_theme_font_size_override("font_size", 10)
			(v.get_child(1) as Label).add_theme_font_size_override("font_size", 10)
			(v.get_child(0) as Label).add_theme_font_size_override("font_size", 14)
			v.add_theme_constant_override("separation", -3)
	var mark := Hud.card_mark(sim, id)
	if not mark.is_empty():
		var m := Requisite.Marke.new(tr(mark[0]), mark[1], 13)
		b.add_child(m)
		m.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	if id[0] == "s" and i < 3: # Wem fehlt dieser Wert?
		var h := _corner(b)
		for k in Sim.KINDS:
			if sim.count[k] > 0 and sim.missing(k)[i] > 0:
				if h.get_child_count() == 0:
					_text(h, "▲", 12, Hud.PAPER_DIM) # damit steigt auf
				h.add_child(Icon.make("t%d" % k, 20))
	elif id[0] == "t":
		if sim.count[i] == 0:
			var neu := Requisite.Marke.new(tr("NEU"), Icon.COLOR[own].lightened(0.2), 12)
			b.add_child(neu)
			neu.position = Vector2(-5, -5)
		var taste := sim.new_taste(id) if hud.einstieg.zeigt("combo") else []
		if taste.is_empty():
			hud._fehlt(_corner(b), i, 16)
		else:
			var h := _corner(b)
			var full := Hud.combo_hits(sim, taste)
			for f: int in taste:
				h.add_child(Icon.make("a%d" % f, 19, full.has(f)))
			if not full.is_empty(): # wenig Platz: nur die Regel, die gleich gilt
				(v.get_child(1) as Label).text = Geschmack.REGEL[full[0]][Geschmack.stufe(sim.aroma[full[0]] + 1) - 1]
	elif id[0] == "g": # wem hilft das?
		var h := _corner(b)
		for k in Karten.wer(sim, id).slice(0, 4):
			h.add_child(Icon.make(Icon.of(k), 20))
		if h.get_child_count() == 0: # grau: hilft gerade niemandem
			h.add_child(Icon.make("a%d" % (i / 2), 19, false))
	var corner: HBoxContainer = null
	for c in b.get_children():
		corner = c as HBoxContainer if c is HBoxContainer else corner
	if hud.einstieg.zeigt("merken") and not b.disabled: # vormerken
		var nadel := Requisite.Knopf.new("nadel", 24.0)
		nadel.an = sim.pinned == id
		nadel.greif = 4.0
		nadel.text = "Vorgemerkt: liegt wieder dabei" if nadel.an else "Vormerken"
		b.add_child(nadel)
		nadel.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
		nadel.position = Vector2(3, b.size.y - 26)
		nadel.pressed.connect(_pick.bind(hud.pin_pressed.emit.bind(id)))
	_passend(v.get_child(0), 14 if eng else 18, 150.0 - (corner.get_combined_minimum_size().x if corner != null else 0.0))

## Zeichen oben rechts auf einer Karte, neben dem Namen
func _corner(b: Control) -> HBoxContainer:
	var h := hud._icons(b, 2)
	h.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	h.grow_horizontal = GROW_DIRECTION_BEGIN
	h.offset_right = -10
	h.offset_top = 6
	return h

func _boss() -> void:
	var sim := hud.sim
	_head(hud.ask_title.text, "")
	var x := _text(panel, "", 14)
	x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	x.size_flags_vertical = SIZE_EXPAND_FILL
	x.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	x.text = hud.ask_text.text
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.custom_minimum_size.y = 74
	panel.add_child(h)
	for go: bool in [true, false]:
		var b := _choice(h, func() -> void:
			hud.ask.hide()
			(hud.go_on_pressed if go else hud.stop_pressed).emit(), Hud.PAPER)
		b.text = hud.ask_go.text if go else tr("Aufhören\n%d Ruhm") % sim.glory(true)
		b.add_theme_font_size_override("font_size", 18)

func _end() -> void:
	var sim := hud.sim
	_head("", "")
	var l := _titel(panel, Ergebnis.headline(sim), 28, Hud.GOLD if sim.won else Color("ff8a70"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fit(l, 28, 440)
	var parts: Array[String] = [tr("+%d Ruhm") % hud.news.ruhm]
	if hud.news.tasks.size() > 0:
		parts.append(tr("Erledigte Aufgaben: %d") % hud.news.tasks.size())
	var y := _text(panel, " · ".join(parts), 17)
	y.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var why := _text(panel, "", 14, Hud.DIM)
	why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	why.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why.size_flags_vertical = SIZE_EXPAND_FILL
	if sim.hp <= 0.0:
		var r := sim.defeat_reason()
		why.text = tr("Zerstört von: %s (%d %% des Schadens am Ende).") % [tr(sim.enemy_name(r.kind)), r.share]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.custom_minimum_size.y = 56
	panel.add_child(h)
	_choice(h, big_pressed.emit, Hud.GOLD).text = "Auswertung ansehen"
	_choice(h, hud.result.again_pressed.emit.bind(false), Hud.PAPER).text = "Gleich nochmal"

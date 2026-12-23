class_name Klein
extends Control
## Anzeige für das kleine Fenster (480 x 270 gerechnet, siehe fenster.gd). Eigene, größere Schrift statt verkleinertem Bild.
## Seitenblick: Der Rahmen ist dunkel, wenn alles läuft, rot, wenn es knapp wird, und golden, wenn eine Wahl wartet.
## Liest nur aus Sim und Hud. Gewählt wird über dieselben Signale wie in der großen Anzeige.

signal big_pressed
signal size_pressed

const PAD := 12
const GUARD := 0.5 # so lange nach dem Aufgehen zählen Klicks nicht, falls man gerade etwas anderes anklicken wollte

var hud: Hud
var fenster: Fenster
var state := "" # was gerade aufgebaut ist
var opened := 0.0
var t := 0.0
var fight := Control.new()
var wave: Label
var boss: ProgressBar
var life: ProgressBar
var life_text: Label
var xp: ProgressBar
var level: Label
var banner: Label
var toast: PanelContainer
var toast_icon: Icon
var toast_title: Label
var toast_text: Label
var veil := ColorRect.new()
var panel := VBoxContainer.new() # Karten, Boss-Frage oder Ergebnis
var hint: Label
var buttons := HBoxContainer.new()
var sound_btn: Button
var frame := Panel.new()
var frame_box := StyleBoxFlat.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP # hier lässt sich das Fenster ziehen
	theme = hud.root.theme
	_fill(fight, self)
	wave = hud.title(fight, "", 20)
	hud._shadow(wave)
	wave.position = Vector2(PAD + 4, 8)
	boss = hud.bar(fight, Hud.RED, Vector2(200, 13))
	boss.position = Vector2(PAD + 4, 36)
	var low := VBoxContainer.new()
	low.mouse_filter = MOUSE_FILTER_IGNORE
	low.add_theme_constant_override("separation", 3)
	fight.add_child(low)
	low.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	low.grow_vertical = GROW_DIRECTION_BEGIN
	low.offset_left = PAD + 2
	low.offset_right = -PAD - 2
	low.offset_bottom = -PAD
	life = hud.bar(low, Color("74e048"), Vector2(0, 21))
	life_text = _on_bar(life, 14)
	xp = hud.bar(low, Hud.GOLD.darkened(0.1), Vector2(0, 17))
	level = _on_bar(xp, 12)
	banner = hud.title(fight, "", 28)
	hud._shadow(banner)
	banner.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	banner.offset_top = 40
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
	frame_box.draw_center = false
	frame_box.set_corner_radius_all(12)
	frame.add_theme_stylebox_override("panel", frame_box)
	_fill(frame, self)
	_build_buttons()
	hide()

func _fill(c: Control, p: Node) -> void:
	c.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(c)
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func _on_bar(b: ProgressBar, size_: int) -> Label:
	b.mouse_filter = MOUSE_FILTER_IGNORE
	var l := hud.label(b, "", size_, Color.WHITE)
	l.add_theme_color_override("font_outline_color", Hud.INK)
	l.add_theme_constant_override("outline_size", 5)
	l.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

func _build_toast() -> void:
	toast = PanelContainer.new()
	toast.mouse_filter = MOUSE_FILTER_IGNORE
	fight.add_child(toast)
	toast.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	toast.grow_horizontal = GROW_DIRECTION_BEGIN
	toast.grow_vertical = GROW_DIRECTION_BEGIN
	toast.offset_right = -PAD - 2
	toast.offset_bottom = -PAD - 48
	var h := hud._icons(toast, 8)
	toast_icon = Icon.make("kiste", 34)
	h.add_child(toast_icon)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(v)
	toast_title = hud.title(v, "", 18)
	toast_text = hud.label(v, "", 13)
	toast_text.custom_minimum_size.x = 170
	toast_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

## Nur zu sehen, wenn die Maus über dem Fenster ist
func _build_buttons() -> void:
	buttons.add_theme_constant_override("separation", 4)
	add_child(buttons)
	buttons.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	buttons.grow_horizontal = GROW_DIRECTION_BEGIN
	buttons.offset_right = -PAD
	buttons.offset_top = 7
	_button("Größe", size_pressed.emit)
	sound_btn = _button("Ton an", hud.sound_pressed.emit)
	Ui.paint(_button("Groß", big_pressed.emit), Hud.GOLD, Color("fff0b0"))

func _button(text: String, f: Callable) -> Button:
	var b := hud._small(buttons, text, f)
	b.add_theme_font_size_override("font_size", 13)
	for st: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, Hud.box(Hud.GOLD if st != "normal" else Hud.PAPER, Hud.INK, 8, 4))
	return b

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
		want = "boss" if sim.decision else "karten %d %s" % [sim.player_level, sim.offer]
	if want != state:
		state = want
		_open(want)
	var share := sim.hp / sim.max_hp
	var pulse := 0.5 + 0.5 * sin(t * (2.2 if sim.paused else 4.5))
	var c := Hud.INK
	if sim.over:
		c = Hud.GOLD.darkened(0.3) if sim.won else Hud.RED.darkened(0.3)
	elif sim.paused:
		c = Hud.GOLD.lerp(Color("fff3c4"), pulse * 0.6)
	elif share < 0.4:
		c = Hud.RED.lerp(Color("5a0f0a"), pulse * 0.7)
	if frame_box.border_color != c:
		frame_box.border_color = c
	frame_box.set_border_width_all(5 if sim.paused or share < 0.4 else 3)
	var over := fenster.hovered() and not fenster.dragging()
	buttons.visible = over
	if hint != null:
		hint.visible = not over
		if hud.nag.visible:
			hint.text = hud.nag_label.text
	sound_btn.text = hud.sound_btn.text
	fight.visible = (not sim.paused or hud.szene) and not sim.over
	veil.visible = not fight.visible and not hud.szene
	if fight.visible:
		_fight(sim, share, over)

func _fight(sim: Sim, share: float, over: bool) -> void:
	var there := sim.boss != null
	wave.visible = not over
	boss.visible = there and not over
	if there:
		wave.text = sim.enemy_name(sim.boss.kind)
		boss.value = sim.boss.hp / sim.boss.max_hp
	else:
		var n := "%d/%d" % [sim.wave + 1, sim.last_wave()] if sim.wave < sim.last_wave() else "%d" % (sim.wave + 1)
		wave.text = "%s  %s" % [n, tr(sim.wave_name(sim.wave_kinds[sim.wave]))]
	life.value = share
	var fill: StyleBoxFlat = life.get_theme_stylebox("fill")
	var c := Color("74e048") if share > 0.6 else (Hud.GOLD if share > 0.3 else Hud.RED)
	if fill.bg_color != c:
		fill.bg_color = c
	life_text.text = "%d %%" % ceili(share * 100.0)
	xp.value = hud.xp_bar.value
	level.text = hud.xp_label.text
	# Ansagen und Kisten kommen fertig aus der großen Anzeige
	banner.modulate.a = hud.banner.modulate.a
	if banner.text != hud.banner.text:
		banner.text = hud.banner.text
		_fit(banner, 28, 440)
	toast.modulate.a = hud.toast.modulate.a
	if toast_title.text != hud.toast_title.text or toast_text.text != hud.toast_text.text:
		toast_title.text = hud.toast_title.text
		toast_text.text = hud.toast_text.text
		toast_title.add_theme_color_override("font_color", hud.toast_icon.tint)
		toast_icon.kind = hud.toast_icon.kind
		toast_icon.tint = hud.toast_icon.tint
		toast_icon.queue_redraw()
		toast.add_theme_stylebox_override("panel", Hud.box(Color(Hud.PANEL, 0.95), hud.toast_icon.tint, 10, 6))
		toast.size = Vector2.ZERO

func _fit(l: Label, size_: int, wide: float) -> void:
	var w := l.get_theme_font("font").get_string_size(tr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
	l.add_theme_font_size_override("font_size", mini(size_, int(size_ * wide / maxf(w, 1.0))))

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
	var l := hud.title(h, text, 22, Hud.GOLD)
	hud._shadow(l)
	hint = hud.label(h, side, 13, Hud.PALE)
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
	var skip := _choice(last, hud.keep_pressed.emit, Color("b9b5ae") if hud.grau.visible else Color("cdee9a"))
	var tight := sim.can_redeal() and last.get_parent() == g # fünf Karten und Neuziehen: wenig Platz
	_centered(_words(skip, "Nichts nehmen", tr("+%d %% XP") % roundi(sim.skip_gain() * 100.0) if tight and sim.pot != Sim.K_SUPPE else Hud.keep_words(sim, true)))
	if sim.can_redeal():
		var again := _choice(last, hud.redeal_pressed.emit, Hud.PAPER)
		again.size_flags_stretch_ratio = 0.6
		again.tooltip_text = "einmal pro Run"
		var w := _words(again, "Neue Karten", "" if tight else "einmal pro Run")
		_centered(w)
		if tight:
			var l: Label = w.get_child(0)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.add_theme_font_size_override("font_size", 16)
			l.add_theme_constant_override("line_spacing", -4)
			w.get_child(1).hide()

func _centered(v: VBoxContainer) -> void:
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	for l: Label in v.get_children():
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _choice(p: Node, f: Callable, c: Color) -> Button:
	var b := Button.new()
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.size_flags_vertical = SIZE_EXPAND_FILL
	b.clip_contents = true
	b.add_theme_stylebox_override("normal", Hud.box(c, Hud.INK, 10, 4))
	b.add_theme_stylebox_override("hover", Hud.box(c.lightened(0.45), Hud.GOLD, 10, 4))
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
	hud.title(v, head, 18, Hud.INK)
	hud.label(v, text, 13, Hud.INK).add_theme_constant_override("line_spacing", -3)
	return v

func _card(g: Node, id: String) -> void:
	var sim := hud.sim
	var i := Sim.num(id)
	var own := id if id[0] in ["s", "f", "w", "h"] else "t%d" % i
	var special := id[0] == "l" or id[0] == "f"
	var b := _choice(g, hud.take_pressed.emit.bind(id), Hud.GOLD if id[0] == "f" else (Color("ffe9a8") if special else Hud.PAPER))
	b.disabled = not sim.can_take(id)
	var words := Hud.card_words(sim, id)
	var face := Icon.make(own, 50)
	face.disc = Icon.COLOR[own]
	b.add_child(face)
	face.set_anchors_and_offsets_preset(PRESET_CENTER_LEFT)
	face.position = Vector2(8, -25)
	var v := _words(b, words[0], words[1], 56)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_fit(v.get_child(0), 18, 156)
	(v.get_child(1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var mark := Hud.card_mark(sim, id)
	if not mark.is_empty():
		var m := hud.label(b, mark[0], 12, Hud.INK if mark[1] != Hud.RED else Color.WHITE)
		m.add_theme_stylebox_override("normal", Hud.box(mark[1], Hud.INK, 6, 4))
		m.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
		m.grow_horizontal = GROW_DIRECTION_BEGIN
		m.grow_vertical = GROW_DIRECTION_BEGIN
		m.offset_right = -4
		m.offset_bottom = -4
	if id[0] == "s" and i < 3: # Wem fehlt dieser Wert?
		var h := hud._icons(v, 3)
		h.alignment = BoxContainer.ALIGNMENT_BEGIN
		for k in Sim.KINDS:
			if sim.count[k] > 0 and sim.missing(k)[i] > 0:
				if h.get_child_count() == 0:
					hud.label(h, "Aufstieg:", 12, Hud.PAPER_DIM)
				h.add_child(Icon.make("t%d" % k, 20))
	elif id[0] == "t":
		if sim.count[i] == 0:
			var neu := hud.label(b, "NEU", 11, Hud.INK)
			neu.add_theme_stylebox_override("normal", Hud.box(Icon.COLOR[own], Hud.INK, 6, 1))
			neu.position = Vector2(4, 3)
		var h := hud._icons(v)
		h.alignment = BoxContainer.ALIGNMENT_BEGIN
		hud._needs(h, i, 15, true)

func _boss() -> void:
	var sim := hud.sim
	_head(hud.ask_title.text, "")
	var x := hud.label(panel, "", 14)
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
	var l := hud.title(panel, Ergebnis.headline(sim), 28, Hud.GOLD if sim.won else Color("ff8a70"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fit(l, 28, 440)
	var parts: Array[String] = [tr("+%d Ruhm") % hud.news.ruhm]
	if hud.news.tasks.size() > 0:
		parts.append(tr("Erledigte Aufgaben: %d") % hud.news.tasks.size())
	var y := hud.label(panel, " · ".join(parts), 17)
	y.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var why := hud.label(panel, "", 14, Hud.DIM)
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

class_name Hud
extends CanvasLayer
## Anzeige und Level-up. Die Wahl läuft über Signale, geändert wird nur die Sim.

signal take_pressed(id: String)
signal keep_pressed
signal go_on_pressed
signal stop_pressed
signal redeal_pressed
signal kino_pressed
signal speed_pressed
signal sound_pressed
signal fullscreen_pressed
signal film_pressed
signal small_pressed

const GOLD := Color("ffc93a")
const PALE := Color("f9f0dc") # Schrift auf Tusche
const DIM := Color("cdbfa8")
const INK := Color("1a1218")
const PANEL := Color("2a2026")
const PAPER := Color("f6ebd2") # Karten sehen aus wie Tafeln in alten Stummfilmen
const PAPER_DIM := Color("7a675c")
const RED := Color("e8402c")
const LOBSTER: FontFile = preload("res://stil/lobster.ttf")
const RAGE_TEXT: Array[String] = ["Kommt fast sofort zurück", "Wirft drei Mini-Schleime", "Blitz springt fünfmal", "Zerbricht in Brocken", "Stiehlt XP", "Jeder Tote steht auf", "Gift springt weiter", "Brennende explodieren",
	"Prallt ab und rollt weiter", "Trommelwirbel: alle schlagen zu", "Packt alle, bis ihnen schwindlig ist", "Aus jedem Ei schlüpft einer"]
const NEW_TEXT: Array[String] = ["Geht als Vorhut", "Springt in Gruppen", "Beschützt den Kessel", "Steht wie eine Mauer", "Jagen weit draußen", "Weckt Besiegte auf", "Giftfeld am Weg", "Legt Feuerspuren",
	"Kegelt Gruppen um", "Trommelt alle schneller", "Zieht Gegner auf einen Haufen", "Legt Eier, die platzen"]
const MIX_TEXT: Array[String] = ["Mauer, die Skelette abwirft", "Springt und hinterlässt Feuer", "Wolke voller Blitze", "Reitet durch, Tote folgen ihm", "Lässt Giftwolken stehen", "Speit Feuer von oben",
	"Hört nie auf zu rollen", "Lärm schubst alle weg", "Saugt alle an und vergiftet sie", "Wirft brennende Eier ab", "Wer sie sieht, muss tanzen", "Feuert nach beiden Seiten"]
const S_TEXT: Array[String] = ["Alle: +20 % Schaden", "Alle: +15 % Tempo", "Alle: +25 % Leben", "Nachschub kommt 35 % schneller"]
const W_TEXT: Array[String] = ["", "viele auf einmal", "sie werfen von weitem", "wenige, aber dicke", "rührt XP aus dem Kessel", "blockiert den Kessel", "frisst Truppen, Nachschub hilft",
	"leicht, viele Kisten", "die Toten helfen dir", "Nester am Weg", "Gegner von allen Seiten", "alles gleichzeitig", "der Kessel erholt sich"]
const NAGS: Array[String] = [
	"Blubb. Ich koche hier nicht zum Spaß.",
	"Nimm dir Zeit. Ich bin nur ein Kessel mit Gefühlen.",
	"Die Skelette spielen schon Karten.",
	"Ich warte. Aber nicht umrühren!"]

var sim: Sim
var root := Control.new()
var left: VBoxContainer
var wave_label: Label
var wave_bar: ProgressBar
var hp_bar: ProgressBar
var hp_label: Label
var ess_label: Label
var stage_label: Label
var next_label: Label
var next_wave: Label
var boss_box: VBoxContainer
var boss_bar: ProgressBar
var banner: Label
var banner_tween: Tween
var danger: Panel
var veil: ColorRect
var glow: Panel
var shop: VBoxContainer
var shop_title: Label
var shop_wave: Label
var card_row: HBoxContainer
var keep_btn: Button
var keep_icon: Icon
var keep_label: Label
var xp_bar: ProgressBar
var xp_label: Label
var unit_row: HBoxContainer
var unit_state := ""
var find_box: VBoxContainer
var toast: PanelContainer
var toast_icon: Icon
var toast_title: Label
var toast_text: Label
var toast_glow: Panel
var toast_tween: Tween
var result := Ergebnis.new()
var redeal_btn: Button
var ask: PanelContainer
var ask_title: Label
var ask_text: Label
var ask_go: Button
var ask_stop: Button
var nag: PanelContainer
var nag_label: Label
var speed_btn: Button
var sound_btn: Button
var film_btn: Button
var corner: HBoxContainer
var wave_room := 0.0
var klein := Klein.new() # Anzeige für das kleine Fenster
var kino_btn: Button
var small_btn: Button
var einstieg := Einstieg.new(self) # Tipps und was der erste Run noch versteckt
var news := {} # Auswertung des letzten Runs
var szene := false # ein Boss fällt um oder das Schlussbild läuft: noch keine Tafel und kein Schleier, siehe main.gd
var grau := ColorRect.new() # nimmt am Anfang eines Runs die Farbe weg
var t := 0.0
var shown_stage := -1

func _ready() -> void:
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	th.default_font_size = 18
	th.set_color("font_color", "Label", PALE)
	th.set_stylebox("panel", "PanelContainer", box(Color(PANEL, 0.97), PAPER, 16, 16))
	th.set_stylebox("normal", "Button", box(PAPER, INK, 10, 8))
	th.set_stylebox("hover", "Button", box(GOLD, INK, 10, 8))
	th.set_stylebox("pressed", "Button", box(GOLD.darkened(0.2), INK, 10, 8))
	th.set_stylebox("disabled", "Button", box(Color("a89c8a"), INK, 10, 8))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for st: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		th.set_color(st, "Button", INK)
	th.set_color("font_disabled_color", "Button", Color("5c5048"))
	th.set_stylebox("background", "ProgressBar", box(Color(PANEL, 0.95), INK, 8, 0))
	root.theme = th
	add_child(root)
	_build_danger()
	_build_top()
	_build_units()
	_build_finds()
	grau.set_anchors_preset(Control.PRESET_FULL_RECT) # Karten liegen darüber und sind das einzig Bunte
	grau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/grau.gdshader")
	grau.material = m
	root.add_child(grau)
	_build_shop()
	root.add_child(result)
	_build_decision()
	_build_corner()
	root.add_child(einstieg)
	klein.hud = self
	add_child(klein)

static func box(bg: Color, border: Color, radius: int, pad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s

func label(p: Node, text := "", size := 18, c := PALE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	p.add_child(l)
	return l

## Überschrift in geschwungener Schrift
func title(p: Node, text := "", size := 34, c := PALE) -> Label:
	var l := label(p, text, size, c)
	l.add_theme_font_override("font", LOBSTER)
	return l

func bar(p: Node, c: Color, size: Vector2) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = size
	b.max_value = 1.0
	b.step = 0.001
	b.add_theme_stylebox_override("fill", box(c, INK, 8, 0))
	p.add_child(b)
	return b

func _shadow(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 8)

func _build_danger() -> void:
	danger = _frame(Color(1.0, 0.08, 0.05), 90)
	veil = ColorRect.new()
	veil.color = Color(0.1, 0.07, 0.09, 0.62)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(veil)
	glow = _frame(GOLD, 34)

func _frame(c: Color, w: int) -> Panel:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = c
	s.set_border_width_all(w)
	s.border_blend = true
	s.bg_color = Color(c, 0.0)
	p.add_theme_stylebox_override("panel", s)
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(p)
	return p

func _build_top() -> void:
	left = VBoxContainer.new()
	left.position = Vector2(22, 16)
	left.add_theme_constant_override("separation", 3)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(left)
	stage_label = title(left, "", 40, GOLD)
	_shadow(stage_label)
	ess_label = title(left, "", 27)
	_shadow(ess_label)
	next_label = label(left, "", 16, DIM)
	_shadow(next_label)
	hp_bar = bar(left, Color("74e048"), Vector2(270, 20))
	hp_label = label(left, "", 16, DIM)
	_shadow(hp_label)
	var mid := VBoxContainer.new()
	mid.set_anchors_preset(Control.PRESET_CENTER_TOP)
	mid.grow_horizontal = Control.GROW_DIRECTION_BOTH
	mid.offset_top = 16
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mid)
	wave_label = title(mid, "", 29)
	_shadow(wave_label)
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_bar = bar(mid, PAPER, Vector2(340, 13))
	next_wave = label(mid, "", 15, DIM)
	_shadow(next_wave)
	next_wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_box = VBoxContainer.new()
	mid.add_child(boss_box)
	boss_bar = bar(boss_box, RED, Vector2(520, 24))
	banner = title(root, "", 76, PALE)
	_shadow(banner)
	banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	banner.offset_top = 110
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.modulate.a = 0.0

func _center(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_CENTER)
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.add_child(c)

func _build_units() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	v.offset_left = 14
	v.offset_right = -14
	v.offset_bottom = -8
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(v)
	unit_row = HBoxContainer.new()
	unit_row.alignment = BoxContainer.ALIGNMENT_CENTER
	unit_row.add_theme_constant_override("separation", 6)
	unit_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(unit_row)
	xp_bar = bar(v, GOLD.darkened(0.1), Vector2(0, 20))
	xp_label = label(xp_bar, "", 14, Color.WHITE)
	_shadow(xp_label)
	xp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

func _build_finds() -> void:
	find_box = VBoxContainer.new()
	find_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	find_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	find_box.offset_right = -18
	find_box.offset_top = 62
	find_box.add_theme_constant_override("separation", 1)
	find_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(find_box)
	toast_glow = _frame(GOLD, 46)
	toast_glow.modulate.a = 0.0
	toast = PanelContainer.new()
	toast.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	toast.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	toast.grow_vertical = Control.GROW_DIRECTION_BOTH
	toast.offset_right = -20
	toast.modulate.a = 0.0
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast)
	var h := _icons(toast, 12)
	toast_icon = Icon.make("kiste", 64)
	h.add_child(toast_icon)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	toast_title = title(v, "", 30)
	toast_text = label(v, "", 16)
	toast_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_text.custom_minimum_size.x = 230

## Kiste geöffnet: kurzer Moment am rechten Rand, das Spiel läuft weiter.
func show_chest(rare: int, lines: Array) -> void:
	var parts: Array[String] = []
	for l: Array in lines:
		match l[0]:
			"stufe":
				parts.append((tr("%s: Gratis-Stufe %d, rastet aus!") if l[2] >= Sim.MAX_LEVEL else tr("%s: Gratis-Stufe %d")) % [tr(Sim.T_NAMES[l[1]]), l[2]])
			"fund":
				parts.append("%s: %s" % [tr(Sim.FINDS[l[1]][0]), tr(Sim.FINDS[l[1]][1])])
			"xp":
				parts.append("+%d XP" % l[1])
	show_toast("kiste", tr(Sim.RARITY[rare]) + ("!" if rare > 1 else ""), "\n".join(parts), World.RARE_COLOR[rare], rare)

func show_task(id: String) -> void:
	var t_ := Meta.task(id)
	show_toast("@z-haken", tr("Aufgabe erledigt!"), "%s\n%s" % [tr(t_.name), Ui.reward_text(t_.lohn)], Color("74e048"), 3)

func show_toast(pic: String, head: String, text: String, c: Color, rare: int) -> void:
	toast_title.text = head
	toast_icon.kind = pic
	toast_title.add_theme_color_override("font_color", c)
	toast_text.text = text
	toast_icon.tint = c
	toast_icon.queue_redraw()
	toast.add_theme_stylebox_override("panel", box(Color(PANEL, 0.97), c, 14, 12))
	(toast_glow.get_theme_stylebox("panel") as StyleBoxFlat).border_color = c
	if toast_tween != null:
		toast_tween.kill()
	toast_tween = create_tween()
	toast.modulate.a = 0.0
	toast_tween.tween_property(toast, "modulate:a", 1.0, 0.15)
	toast_tween.parallel().tween_property(toast_glow, "modulate:a", 0.25 + 0.2 * rare, 0.15)
	toast_tween.tween_property(toast_glow, "modulate:a", 0.0, 0.9)
	toast_tween.tween_interval(2.4 + 0.6 * rare)
	toast_tween.tween_property(toast, "modulate:a", 0.0, 0.5)
	toast_tween.finished.connect(func() -> void: toast_tween = null)

func refresh_finds() -> void:
	if find_box.get_child_count() == sim.finds.size():
		return
	for c in find_box.get_children():
		find_box.remove_child(c)
		c.queue_free()
	for f in sim.finds:
		var l := label(find_box, Sim.FINDS[f][0], 15, GOLD)
		_shadow(l)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.tooltip_text = Sim.FINDS[f][1]
		l.mouse_filter = Control.MOUSE_FILTER_PASS

func _icons(p: Node, sep := 3) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	return h

## Diese Werte fehlen noch für die nächste Stufe.
func _needs(p: Node, i: int, size: float, paper := false) -> void:
	var h := _icons(p)
	var c := Color("b0301c") if paper else GOLD
	if sim.raging(i):
		label(h, "ausgerastet!", int(size * 0.8), c)
		return
	var miss := sim.missing(i)
	for k in 3: # nur was fehlt, damit fünf Einheiten nebeneinander passen
		for n in miss[k]:
			var ic := Icon.make("s%d" % k, size, false)
			ic.rim = INK if paper else Icon.COLOR["s%d" % k]
			h.add_child(ic)
	if miss.max() == 0:
		label(h, "bereit", int(size * 0.8), c)

## Leiste unten: je Einheit Anzahl, Stufe und was ihr zum Aufstieg fehlt.
func refresh_units() -> void:
	var signs := einstieg.zeigt("zeichen")
	var state := str(sim.count, sim.level, sim.stat, signs)
	if state == unit_state:
		return
	unit_state = state
	for c in unit_row.get_children():
		unit_row.remove_child(c)
		c.queue_free()
	for i in Sim.ALL_KINDS:
		if sim.count[i] == 0:
			continue
		var pc := PanelContainer.new()
		var on := true
		pc.add_theme_stylebox_override("panel", box(Color(PANEL, 0.92), GOLD if sim.raging(i) or (on and sim.ready(i)) else Color("8a7a6a"), 12, 6))
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pc.modulate.a = 1.0 if on else 0.5
		unit_row.add_child(pc)
		var h := _icons(pc, 8)
		h.add_child(Icon.make(Icon.of(i), 44))
		if i >= Sim.KINDS:
			label(h, Sim.T_NAMES[i], 17, GOLD)
			continue
		if sim.max_kinds() > Sim.MAX_KINDS: # Fonduetopf: sieben Arten, sonst wird die Zeile breiter als das Bild
			var two := VBoxContainer.new()
			two.add_theme_constant_override("separation", -2)
			two.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_child(two)
			var up := _icons(two, 5)
			label(up, "x%d" % sim.bodies(i, sim.count[i]), 17)
			label(up, tr("St.%d") % sim.level[i], 13, DIM)
			if signs:
				_needs(_icons(two, 1), i, 13)
		else:
			label(h, "x%d" % sim.bodies(i, sim.count[i]), 20)
			label(h, tr("St.%d") % sim.level[i], 14, DIM)
			if signs:
				_needs(h, i, 17)
		if _brewing(i): # kleiner Hinweis: Da lässt sich etwas mischen
			label(h, "?", 22, GOLD)
	for i in sim.max_kinds() - sim.kinds(): # freie Plätze
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", box(Color(PANEL, 0.35), Color("8a7a6a", 0.5), 12, 6))
		pc.custom_minimum_size = Vector2(56, 56)
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		unit_row.add_child(pc)
	if not signs:
		return
	var st := _icons(unit_row, 4)
	for k in 4:
		st.add_child(Icon.make("s%d" % k, 24))
		label(st, "%d " % sim.stat[k], 20)

## Ist diese Truppe ausgerastet und ein möglicher Partner schon dabei? Verrät nicht, was herauskommt.
func _brewing(i: int) -> bool:
	for m: Array in Sim.MIX:
		if m.has(i):
			var other: int = m[0] if m[1] == i else m[1]
			if sim.count[other] > 0 and (sim.raging(i) or sim.raging(other)):
				return true
	return false

func _build_shop() -> void:
	shop = VBoxContainer.new()
	_center(shop)
	shop.offset_top = -40
	shop.offset_bottom = -40
	shop.add_theme_constant_override("separation", 12)
	shop_title = title(shop, "", 54, PALE)
	_shadow(shop_title)
	shop_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_wave = label(shop, "", 19)
	_shadow(shop_wave)
	shop_wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_row = _icons(shop, 16)
	keep_btn = Button.new()
	keep_btn.custom_minimum_size = Vector2(0, 74)
	keep_btn.add_theme_stylebox_override("normal", box(Color("cdee9a"), INK, 14, 8))
	keep_btn.add_theme_stylebox_override("hover", box(Color("e6ffb8"), GOLD, 14, 8))
	keep_btn.pressed.connect(func() -> void: keep_pressed.emit())
	shop.add_child(keep_btn)
	var h := _icons(keep_btn, 14)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	keep_icon = Icon.make("kessel", 64)
	h.add_child(keep_icon)
	keep_label = label(h, "", 24, INK)
	redeal_btn = Button.new() # nur mit dem Relikt "Klappe, die zweite!"
	redeal_btn.text = "Andere Karten ziehen (einmal pro Run)"
	redeal_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	redeal_btn.pressed.connect(func() -> void: redeal_pressed.emit())
	shop.add_child(redeal_btn)
	nag = PanelContainer.new()
	nag.set_anchors_preset(Control.PRESET_CENTER_TOP)
	nag.grow_horizontal = Control.GROW_DIRECTION_BOTH
	nag.offset_top = 574
	nag.add_theme_stylebox_override("panel", box(PAPER, INK, 18, 10))
	root.add_child(nag)
	nag_label = label(nag, "", 19, INK)

## Name und Wirkung einer Karte, auch für das kleine Fenster
static func card_words(s: Sim, id: String) -> Array[String]:
	var ts := TranslationServer
	var i := Sim.num(id)
	match id[0]:
		"f":
			return [Sim.T_NAMES[Sim.KNOCHEN + i], MIX_TEXT[i]]
		"s":
			return [Sim.S_NAMES[i], S_TEXT[i]]
		"w", "h":
			var own: Array[String] = []
			own.assign(s.extra_card(id))
			return own
		"t":
			if s.count[i] == 0:
				return [Sim.T_NAMES[i], NEW_TEXT[i]]
			return ["%s +%d" % [ts.translate(Sim.T_NAMES[i]), Sim.BODIES[i] * s.card_gain(id)], "%d ► %d" % [s.bodies(i, s.count[i]), s.bodies(i, s.count[i] + s.card_gain(id))]]
	if s.level[i] + s.card_gain(id) == Sim.MAX_LEVEL:
		return [Sim.T_NAMES[i], ts.translate("Rastet aus! %s") % ts.translate(RAGE_TEXT[i])]
	return [Sim.T_NAMES[i], ts.translate("Stufe %d ► %d") % [s.level[i], s.level[i] + s.card_gain(id)]]

## Was der Kessel gerade treibt, leer beim alten Kessel. Auch für das kleine Fenster.
static func pot_words(s: Sim) -> String:
	var ts := TranslationServer
	match s.pot:
		Sim.K_DRUCK:
			return ts.translate("Druck: voll! Die nächste Karte knallt") if s.will_bang() else ts.translate("Druck: %d von %d") % [s.druck, Sim.MAX_DRUCK]
		Sim.K_SUPPE:
			return ts.translate("Es köchelt: Die nächste Karte zählt %d-fach") % s.card_times() if s.sud > 0 else ""
		Sim.K_FONDUE:
			return ts.translate("Vielfalt: alle %d %% stärker") % roundi(s.variety() * 100.0)
	return ""

## Aufschrift für "Nichts nehmen", in drei Längen
static func keep_words(s: Sim, brief := false) -> String:
	var ts := TranslationServer
	var gain := roundi(s.skip_gain() * 100.0)
	if s.pot == Sim.K_SUPPE and s.sud < Sim.SUD.size() - 1:
		var next: int = Sim.SUD[s.sud + 1]
		return ts.translate("Nächste Karte x%d, +%d %% XP") % [next, gain] if brief else ts.translate("Köcheln lassen: Die nächste Karte zählt %d-fach, +%d %% XP") % [next, gain]
	if s.pot == Sim.K_DRUCK and s.druck > 0:
		return ts.translate("Dampf ablassen, +%d %% XP") % gain if brief else ts.translate("Nichts nehmen: Dampf ablassen und +%d %% XP bis zum Ende des Runs") % gain
	return ts.translate("+%d %% XP bis zum Ende") % gain if brief else ts.translate("Nichts nehmen: +%d %% XP bis zum Ende des Runs") % gain

## Schild an einer Karte: zählt mehrfach oder lässt den Topf knallen. [Text, Farbe] oder leer
static func card_mark(s: Sim, id: String) -> Array:
	if s.will_bang():
		return ["KNALL!", RED]
	if s.card_times() > 1 and id[0] != "f":
		return ["x%d" % s.card_gain(id), Color("cdee9a")]
	return []

func _add_card(id: String) -> void:
	var i := Sim.num(id)
	var own := id if id[0] in ["s", "f", "w", "h"] else "t%d" % i
	var c: Color = Icon.COLOR[own]
	var special := id[0] == "l" or id[0] == "f"
	var b := Button.new()
	b.custom_minimum_size = Vector2(218 if sim.offer.size() < 5 else 200, 262)
	b.add_theme_stylebox_override("normal", box(Color("ffe9a8") if special else PAPER, INK, 16, 10))
	b.add_theme_stylebox_override("hover", box(Color("fffaf0"), GOLD, 16, 10))
	b.disabled = not sim.can_take(id)
	b.pressed.connect(func() -> void: take_pressed.emit(id))
	card_row.add_child(b)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 12
	v.offset_left = 10
	v.offset_right = -10
	v.offset_bottom = -12
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var face := Icon.make(own, 104)
	face.disc = c
	v.add_child(face)
	if id[0] == "f":
		b.add_theme_stylebox_override("normal", box(GOLD, INK, 16, 10))
	var words := card_words(sim, id)
	var tl := title(v, words[0], 25, INK)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var x := label(v, words[1], 17, INK)
	x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(gap)
	var signs := einstieg.zeigt("zeichen")
	if signs and id[0] == "s" and i < 3: # Wem fehlt dieser Wert für den Aufstieg?
		var h := _icons(v, 5)
		for k in Sim.KINDS:
			if sim.count[k] > 0 and sim.missing(k)[i] > 0:
				if h.get_child_count() == 0:
					label(h, "Aufstieg:", 15, PAPER_DIM)
				h.add_child(Icon.make("t%d" % k, 36))
	elif signs and id[0] == "t":
		_needs(v, i, 22, true)
	if id[0] == "t" and sim.count[i] == 0:
		var neu := label(b, "NEU", 15, INK)
		neu.add_theme_stylebox_override("normal", box(c, INK, 8, 4))
		neu.position = Vector2(8, 8)
	var mark := card_mark(sim, id)
	if not mark.is_empty():
		var m := label(b, mark[0], 19, INK if mark[1] != RED else Color.WHITE)
		m.add_theme_stylebox_override("normal", box(mark[1], INK, 8, 4))
		m.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		m.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		m.offset_right = -8
		m.offset_top = 8
	if id[0] == "f":
		var gold := label(b, "GEHEIME MISCHUNG", 14, INK)
		gold.add_theme_stylebox_override("normal", box(PAPER, INK, 8, 4))
		gold.position = Vector2(12, -14)
func _wrap(l: Label, h: int) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(250, h)
	return l

func _build_decision() -> void:
	ask = PanelContainer.new()
	_center(ask)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 680
	v.add_theme_constant_override("separation", 14)
	ask.add_child(v)
	ask_title = title(v, "", 46, GOLD)
	ask_text = _wrap(label(v, "", 20), 60)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	for go: bool in [true, false]:
		var b := Button.new()
		b.add_theme_font_size_override("font_size", 21)
		b.custom_minimum_size = Vector2(334, 84)
		b.pressed.connect(func() -> void:
			ask.hide()
			(go_on_pressed if go else stop_pressed).emit())
		h.add_child(b)
		if go:
			ask_go = b
		else:
			ask_stop = b

## Nach einem Boss: aufhören oder weiter?
func show_decision() -> void:
	shop.hide()
	ask_title.text = tr("%s ist besiegt!") % tr(sim.enemy_name(sim.boss_kinds()[(sim.bosses - 1) % 3]))
	if sim.bosses < 3:
		var nxt: String = sim.enemy_name(sim.boss_kinds()[sim.bosses])
		ask_text.text = tr("Als nächster Boss kommt: %s.\nWer jetzt aufhört, bekommt die Hälfte Ruhm obendrauf. Zerbricht der Kessel später, fehlt nur dieser Bonus.") % tr(nxt)
		ask_go.text = "Weiter"
	else:
		ask_text.text = "Der Run ist gewonnen. Endlos wird es immer schwerer, dein Ruhm ist dabei sicher."
		ask_go.text = "Endlos weiter"
	ask_stop.text = tr("Aufhören\n%d Ruhm") % sim.glory(true)
	ask.show()
	einstieg.boss_frage()

func _build_corner() -> void:
	var h := HBoxContainer.new()
	corner = h
	h.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	h.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	h.offset_right = -16
	h.offset_top = 14
	root.add_child(h)
	speed_btn = _small(h, tr("Tempo x%d") % 1, func() -> void: speed_pressed.emit())
	speed_btn.tooltip_text = "Nur zum Testen"
	sound_btn = _small(h, "Ton an", func() -> void: sound_pressed.emit())
	film_btn = _small(h, "Film an", func() -> void: film_pressed.emit())
	_small(h, "Vollbild", func() -> void: fullscreen_pressed.emit()).tooltip_text = "F11"
	small_btn = _small(h, "Klein", func() -> void: small_pressed.emit())
	small_btn.tooltip_text = "Kleines Fenster in der Bildschirmecke (F9)"
	kino_btn = _small(h, "Ins Kino", func() -> void: kino_pressed.emit())

func _small(p: Node, text: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(f)
	p.add_child(b)
	return b

# ---------------------------------------------------------------- Anzeige

func start(s: Sim) -> void:
	sim = s
	result.hide()
	ask.hide()
	nag.hide()
	unit_state = ""
	toast.modulate.a = 0.0
	toast_glow.modulate.a = 0.0
	open_shop()

func open_shop() -> void:
	shop.show()
	nag.hide()
	for c in card_row.get_children():
		card_row.remove_child(c)
		c.queue_free()
	for id in sim.offer:
		_add_card(id)
	redeal_btn.visible = sim.can_redeal()
	keep_btn.visible = einstieg.zeigt("auslassen")
	shop_wave.visible = einstieg.zeigt("wellen")
	small_btn.visible = einstieg.zeigt("klein")
	speed_btn.visible = not Einstieg.erster_run(einstieg.save)
	film_btn.visible = speed_btn.visible
	keep_btn.add_theme_stylebox_override("normal", box(Color("b9b5ae") if grau.visible else Color("cdee9a"), INK, 14, 8)) # am Anfang sind nur die Karten bunt
	shop_title.text = tr("Level %d") % sim.player_level
	shop_wave.text = _wave_hint() + ("\n" + pot_words(sim) if pot_words(sim) != "" else "")
	keep_icon.tint = World.STAGE_COLOR[sim.stage()] if not grau.visible else Color("8d8a86")
	keep_icon.queue_redraw()
	keep_label.text = keep_words(sim)
	if sim.xp_bonus > 0.0:
		keep_label.text += "\n" + tr("Bisher: +%d %%") % roundi(sim.xp_bonus * 100.0)
	keep_label.add_theme_font_size_override("font_size", 20)
	# Karten kurz aufploppen lassen
	card_row.modulate.a = 0.0
	create_tween().tween_property(card_row, "modulate:a", 1.0, 0.25)
	einstieg.karten()

func close_shop(extra := "") -> void:
	shop.hide()
	nag.hide()
	if extra != "":
		show_banner(extra)

func _wave_hint() -> String:
	if sim.boss != null:
		return tr("%s ist da!") % tr(sim.enemy_name(sim.boss.kind))
	var k := sim.wave_kinds[sim.wave + 1]
	var tip := sim.wave_tip(k) if sim.wave_tip(k) != "" else W_TEXT[k]
	return tr("Als Nächstes: %s") % tr(sim.wave_name(k)) + (" (%s)" % tr(tip) if tip != "" else "")

func show_banner(text: String) -> void:
	banner.text = text
	if banner_tween != null:
		banner_tween.kill()
	banner_tween = create_tween()
	var tw := banner_tween
	tw.tween_property(banner, "modulate:a", 1.0, 0.2)
	tw.tween_interval(1.2)
	tw.tween_property(banner, "modulate:a", 0.0, 0.7)

func show_nag(i: int) -> void:
	nag_label.text = NAGS[i % NAGS.size()]
	nag.show()
	einstieg.weg()

func show_end(what: Dictionary) -> void:
	news = what
	shop.hide()
	nag.hide()
	result.open(sim, news)

static func clock(s: float) -> String:
	return "%d:%02d" % [int(s) / 60, int(s) % 60]

## Zwischen großer und kleiner Anzeige wechseln. Der Grauschleier vom Anfang des Runs wandert mit.
func set_small(on: bool) -> void:
	if klein.visible == on:
		return
	root.visible = not on
	klein.visible = on
	grau.reparent(klein if on else root, false)
	grau.get_parent().move_child(grau, 0 if on else shop.get_index())
	klein.state = ""

## hole: Mitte und Radius der Farbe, siehe World.colour_hole
func draw_grey(hole: Vector3) -> void:
	grau.visible = hole.z >= 0.0
	if grau.visible:
		var m: ShaderMaterial = grau.material
		m.set_shader_parameter("mitte", Vector2(hole.x, hole.y))
		m.set_shader_parameter("radius", hole.z)
		m.set_shader_parameter("seite", root.size.x / root.size.y)
		m.set_shader_parameter("zeit", t)

func draw(delta: float) -> void:
	if sim == null:
		return
	t += delta
	var s := sim.stage()
	stage_label.text = tr("Kessel %s") % tr(Sim.STAGE_NAMES[s])
	if s != shown_stage: # nur bei Änderung, sonst wird die Anzeige jedes Bild neu aufgebaut
		shown_stage = s
		stage_label.add_theme_color_override("font_color", World.STAGE_COLOR[s].lightened(0.3))
	ess_label.text = tr("+%d %% XP") % roundi(sim.xp_bonus * 100.0)
	ess_label.visible = sim.xp_bonus > 0.0
	next_label.text = tr("voller geht es nicht") if s == 3 else tr("ab Level %d: %s") % [Sim.STAGE_LEVEL[s + 1], tr(Sim.STAGE_NAMES[s + 1])]
	var life := sim.hp / sim.max_hp
	hp_bar.value = life
	var c := Color("74e048") if life > 0.6 else (GOLD if life > 0.3 else RED)
	var fill: StyleBoxFlat = hp_bar.get_theme_stylebox("fill")
	if fill.bg_color != c:
		fill.bg_color = c
	hp_label.text = tr("Kessel hält zu %d %%") % ceili(life * 100.0)
	for more: String in [sim.extra_line(), pot_words(sim), Meta.STUFEN[sim.stufe].name if sim.stufe > 0 else ""]:
		if more != "":
			hp_label.text += "\n" + tr(more)
	var k := sim.wave_kinds[sim.wave]
	var head: String = (tr("Welle %d von %d: %s") % [sim.wave + 1, sim.last_wave(), tr(sim.wave_name(k))]) if sim.wave < sim.last_wave() else tr("Endlos, Welle %d: %s") % [sim.wave + 1, tr(sim.wave_name(k))]
	var room := maxf(240.0, (corner.position.x - 14.0 - root.size.x * 0.5) * 2.0)
	if wave_label.text != head or room != wave_room: # lange Namen kleiner, sonst stoßen sie an die Knöpfe
		wave_label.text = head
		wave_room = room
		wave_label.add_theme_font_size_override("font_size", mini(29, int(29 * room / LOBSTER.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 29).x)))
	wave_bar.value = 1.0 - sim.wave_left / sim.wave_len()
	wave_bar.visible = not sim.is_boss_wave()
	next_wave.visible = not sim.is_boss_wave() and not sim.paused and einstieg.zeigt("wellen")
	next_wave.text = "" if sim.is_boss_wave() else tr("danach: %s") % tr(sim.wave_name(sim.wave_kinds[sim.wave + 1]))
	xp_bar.value = clampf((sim.earned - sim.last_at) / maxf(1.0, sim.next_at - sim.last_at), 0.0, 1.0) if not sim.paused else 1.0
	xp_label.text = tr("Level %d") % sim.player_level
	refresh_units()
	refresh_finds()
	einstieg.draw(delta)
	toast_glow.visible = not sim.over
	toast.visible = not sim.paused and not sim.over # im Level-up warten und danach weiterzeigen
	if toast_tween != null and toast_tween.is_valid():
		if sim.paused:
			toast_tween.pause()
		elif not toast_tween.is_running():
			toast_tween.play()
	boss_box.visible = sim.boss != null
	if sim.boss != null:
		boss_bar.value = sim.boss.hp / sim.boss.max_hp
	danger.modulate.a = clampf((0.45 - life) / 0.35, 0.0, 1.0) * (0.45 + 0.2 * sin(t * 4.0)) if not sim.over else 0.0
	left.visible = not sim.paused and not sim.over
	banner.visible = not sim.paused and not sim.over
	veil.visible = (sim.paused or sim.over) and not szene
	glow.visible = sim.paused and not szene and not sim.over and not grau.visible
	glow.modulate.a = 0.4 + 0.2 * sin(t * 1.5)

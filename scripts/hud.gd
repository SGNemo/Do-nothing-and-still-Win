class_name Hud
extends CanvasLayer
## Anzeige und Level-up. Die Wahl läuft über Signale, geändert wird nur die Sim.

signal take_pressed(id: String)
signal keep_pressed
signal go_on_pressed
signal stop_pressed
signal redeal_pressed
signal pin_pressed(id: String)
signal pause_pressed
signal speed_pressed
signal sound_pressed # nur im kleinen Fenster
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
const NEW_TEXT: Array[String] = ["Geht als Vorhut und wirft seinen Kopf", "Springt in Gruppen und hüpft weiter", "Blitzt am Kessel, jeder fünfte donnert", "Steht wie eine Mauer und zahlt es heim", "Jagen weit draußen und lassen Gegner fallen", "Weckt Besiegte auf und fährt in Gegner", "Giftfeld am Weg, und er muss niesen", "Legt Feuerspuren und eine Stichflamme",
	"Kegelt Gruppen um, am Ende kracht es", "Trommelt alle schneller und macht Skills bereit", "Zieht Gegner heran und ohrfeigt sie", "Legt Eier, jedes fünfte ist ein Riesenei"]
const MIX_TEXT: Array[String] = ["Mauer, die Skelette abwirft", "Springt und hinterlässt Feuer", "Wolke voller Blitze", "Reitet durch, Tote folgen ihm", "Lässt Giftwolken stehen", "Speit Feuer von oben",
	"Hört nie auf zu rollen", "Lärm schubst alle weg", "Saugt alle an und vergiftet sie", "Wirft brennende Eier ab", "Wer sie sieht, muss tanzen", "Feuert nach beiden Seiten"]
const S_TEXT: Array[String] = ["Alle: +20 % Schaden", "Alle: +15 % Tempo", "Alle: +25 % Leben", "Nachschub kommt 35 % schneller"]
const W_TEXT: Array[String] = ["", "viele auf einmal", "sie werfen von weitem", "wenige, aber dicke", "rührt XP aus dem Kessel", "blockiert den Kessel", "frisst Truppen, Nachschub hilft",
	"leicht, viele Kisten", "die Toten helfen dir", "Nester am Weg", "Gegner von allen Seiten", "alles gleichzeitig", "der Kessel erholt sich", ""]
const NAGS: Array[String] = [
	"Blubb. Ich koche hier nicht zum Spaß.",
	"Nimm dir Zeit. Ich bin nur ein Kessel mit Gefühlen.",
	"Die Skelette spielen schon Karten.",
	"Ich warte. Aber nicht umrühren!"]

var sim: Sim
var root := Control.new()
var left := Control.new()
var left_sign: Requisite.Tafel
var wave_label: Label
var mid := VBoxContainer.new()
var wave_sign: Requisite.Tafel
var wave_bar: Requisite.Rohr
var hp_bar: Requisite.Topf
var hp_label: Label
var ess_label: Label
var stage_label: Label
var next_label: Label
var next_wave: Label
var next_icon: Icon
var programm := Programm.new()
var boss_box: HBoxContainer
var boss_face: Icon
var boss_bar: Requisite.Rohr
var banner: Label
var banner_tween: Tween
var danger: Requisite.Zacken
var veil: ColorRect
var glow: Requisite.Lampen
var shop: VBoxContainer
var shop_title: Label
var shop_wave: Label
var card_row: HBoxContainer
var keep_btn: Requisite.Karte
var keep_icon: Icon
var keep_label: Label
var xp_bar: Requisite.Rohr
var leiste: Array[Control] = [] # Truppen, Werte und Level am unteren Rand, jedes scheint für sich durch
var durch: Array[float] = [0.0, 0.0, 0.0] # so lange noch
var xp_label: Label
var unten := VBoxContainer.new() # Truppen, Combos, Level
var unit_row: HBoxContainer
var stat_sign: Requisite.Tafel
var stat_row: HBoxContainer
var combo_row: HBoxContainer
var unit_state := ""
var find_sign: Requisite.Tafel
var find_box: VBoxContainer
var toast: Requisite.Tafel
var toast_icon: Icon
var toast_title: Label
var toast_text: Label
var toast_tween: Tween
var result := Ergebnis.new()
var redeal_btn: Requisite.Karte
var ask: Requisite.Tafel
var ask_title: Label
var ask_text: Label
var ask_go: Button
var ask_stop: Button
var nag: Requisite.Tafel
var nag_label: Label
var speed_btn: Button
var corner: HBoxContainer
var wave_room := 0.0
var klein := Klein.new() # Anzeige für das kleine Fenster
var pause_btn: Button
var small_btn: Button
var einstieg := Einstieg.new(self) # Tipps und was der erste Run noch versteckt
var news := {} # Auswertung des letzten Runs
var szene := false # ein Boss fällt um oder das Schlussbild läuft: noch keine Tafel und kein Schleier, siehe main.gd
var grau := World.graufilter() # nimmt den Anzeigen die Farbe, mit jedem Level weniger
var farblos := true # noch gar keine Farbe im Run
var t := 0.0
var titel := Titel.new(self) # Zwischentitel und Bossvorstellung, unter allen Anzeigen
var schluss := Schlussbild.new(self)
var topf := Vector2(640, 320) # wo der Kessel gerade im Bild steht, setzt main.gd
var shown_stage := -1

func _ready() -> void:
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Ui.theme()
	add_child(titel)
	add_child(root)
	_build_danger()
	_build_top()
	_build_units()
	_build_finds()
	root.add_child(schluss)
	root.add_child(grau)
	_build_shop()
	root.add_child(result)
	_build_decision()
	_build_corner()
	root.add_child(einstieg)
	klein.hud = self
	add_child(klein)
	_grau_ordnen()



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

func bar(p: Node, c: Color, size: Vector2, kopf := "") -> Requisite.Rohr:
	var b := Requisite.Rohr.new(c, size)
	b.kopf = kopf
	p.add_child(b)
	return b

func _shadow(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 8)

func _build_danger() -> void:
	danger = Requisite.Zacken.new(38.0)
	root.add_child(danger)
	veil = ColorRect.new()
	veil.color = Color(0.1, 0.07, 0.09, 0.62)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(veil)
	glow = Requisite.Lampen.new(18.0, 42.0)
	root.add_child(glow)



func _build_top() -> void:
	left.position = Vector2(20, 18)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(left)
	left_sign = Requisite.Tafel.new(Vector4(56, 6, 16, 8))
	left_sign.position = Vector2(62, 14)
	left.add_child(left_sign)
	var v := Ui.rows(left_sign, -2)
	stage_label = title(v, "", 27, INK)
	next_label = label(v, "", 14, Color("5a4a40"))
	ess_label = title(v, "", 21, Color("2f7a1c"))
	hp_label = label(v, "", 15, INK)
	hp_bar = Requisite.Topf.new(108.0)
	left.add_child(hp_bar)
	mid.set_anchors_preset(Control.PRESET_CENTER_TOP)
	mid.grow_horizontal = Control.GROW_DIRECTION_BOTH
	mid.offset_top = 22
	mid.add_theme_constant_override("separation", 8)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mid)
	wave_sign = Requisite.Tafel.new(Vector4(38, 4, 38, 8))
	wave_sign.schnur = 40.0
	wave_sign.hohl = true
	wave_sign.rad = 9.0
	wave_sign.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mid.add_child(wave_sign)
	var w := Ui.rows(wave_sign, 4)
	wave_label = title(w, "", 26, INK)
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_bar = bar(w, Color("ee8a2c"), Vector2(330, 13), "rolle")
	var nx := _icons(w, 6)
	next_wave = label(nx, "", 14, Color("5a4a40"))
	next_icon = Icon.make("q0", 26)
	nx.add_child(next_icon)
	boss_box = Ui.line(mid, 0)
	boss_box.alignment = BoxContainer.ALIGNMENT_CENTER
	boss_box.custom_minimum_size.y = 62
	boss_bar = bar(boss_box, RED, Vector2(500, 26))
	boss_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	boss_face = Icon.make("kiste", 62)
	boss_face.disc = RED
	boss_face.size = boss_face.custom_minimum_size
	boss_face.position = Vector2(-38, -18)
	boss_bar.add_child(boss_face)
	banner = title(root, "", 58, PALE)
	_shadow(banner)
	banner.add_child(Requisite.Band.new())
	banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	banner.offset_top = 142
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.modulate.a = 0.0

func _center(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_CENTER)
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.add_child(c)

func _build_units() -> void:
	var v := unten
	v.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	v.offset_left = 28
	v.offset_right = -28
	v.offset_bottom = -23
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(v)
	combo_row = _icons(v, 7)
	var h := _icons(v, 10)
	var film := Requisite.Streifen.new()
	h.add_child(film)
	unit_row = _icons(film, 5)
	stat_sign = Requisite.Tafel.new(Vector4(12, 6, 8, 6))
	stat_sign.hohl = true
	stat_sign.rad = 7.0
	stat_sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(stat_sign)
	stat_row = _icons(stat_sign, 4)
	xp_bar = bar(v, GOLD, Vector2(0, 24), "stern")
	leiste = [film, stat_sign, xp_bar]
	xp_label = title(xp_bar, "", 21, Color.WHITE)
	_shadow(xp_label)
	xp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

func _build_finds() -> void:
	find_sign = Requisite.Tafel.new(Vector4(12, 5, 12, 6)) # Zettel mit allem, was gefunden wurde
	find_sign.rad = 4.0
	find_sign.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	find_sign.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	find_sign.offset_right = -26
	find_sign.offset_top = 72
	find_sign.hide()
	root.add_child(find_sign)
	find_box = Ui.rows(find_sign, -1)
	toast = Requisite.Tafel.new(Vector4(16, 10, 26, 10))
	toast.hand = true
	toast.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	toast.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	toast.grow_vertical = Control.GROW_DIRECTION_BOTH
	toast.offset_right = -66
	toast.modulate.a = 0.0
	root.add_child(toast)
	var h := _icons(toast, 12)
	toast_icon = Icon.make("kiste", 64)
	h.add_child(toast_icon)
	var v := Ui.rows(h, 0)
	toast_title = title(v, "", 28, INK)
	toast_text = label(v, "", 16, INK)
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
	var fund := lines.filter(func(l: Array) -> bool: return l[0] == "fund")
	show_toast("kiste" if fund.is_empty() else "u%d" % fund[0][1], tr(Sim.RARITY[rare]) + ("!" if rare > 1 else ""), "\n".join(parts), World.RARE_COLOR[rare], rare)

func show_task(id: String) -> void:
	var t_ := Meta.task(id)
	show_toast("@z-haken", tr("Aufgabe erledigt!"), "%s\n%s" % [tr(t_.name), Ui.reward_text(t_.lohn)], Color("74e048"), 3)

func show_toast(pic: String, head: String, text: String, c: Color, rare: int) -> void:
	toast_title.text = head
	toast_icon.kind = pic
	toast_text.text = text
	toast_icon.tint = c
	toast_icon.queue_redraw()
	toast.farbe = PAPER.lerp(c, 0.38) # die Farbe sagt, wie selten es ist
	toast.kranz = c if rare > 1 else Color.TRANSPARENT
	if rare > 1:
		toast.add_to_group(Requisite.LEBT)
	elif toast.is_in_group(Requisite.LEBT):
		toast.remove_from_group(Requisite.LEBT)
	if toast_tween != null:
		toast_tween.kill()
	toast_tween = create_tween()
	toast.modulate.a = 1.0
	toast.show()
	toast.reset_size()
	toast.pivot_offset = Vector2(toast.size.x + 130.0, toast.size.y * 0.5)
	toast.rotation = 0.9 # der Arm schwingt die Tafel ins Bild
	toast_tween.tween_property(toast, "rotation", -0.025, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	toast_tween.tween_interval(2.4 + 0.6 * rare)
	toast_tween.tween_property(toast, "rotation", 1.1, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	toast_tween.tween_property(toast, "modulate:a", 0.0, 0.05)
	toast_tween.finished.connect(func() -> void: toast_tween = null)

func refresh_finds() -> void:
	var karten := _besitz()
	if find_box.get_child_count() == sim.finds.size() + (1 if not karten.is_empty() else 0) and find_box.get_meta("karten", 0) == karten.size():
		return
	find_box.set_meta("karten", karten.size())
	for c in find_box.get_children():
		find_box.remove_child(c)
		c.queue_free()
	find_sign.visible = not sim.finds.is_empty() or not karten.is_empty()
	if not karten.is_empty(): # was an Gewürzen, Tauschgeschäften und Meisterkarten gilt, als kleine Bilder
		var g := GridContainer.new()
		g.columns = 5
		g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		g.add_theme_constant_override("h_separation", 2)
		find_box.add_child(g)
		for id in karten:
			var ic := Icon.make(id, 30)
			var w := Karten.texte(sim, id)
			ic.tooltip_text = "%s: %s" % [tr(w[0]), w[1]] + (". " + w[2] if w[2] != "" else "")
			ic.mouse_filter = Control.MOUSE_FILTER_PASS
			g.add_child(ic)
	for f in sim.finds:
		var z := Ui.line(find_box, 4) # Bild und Name
		z.add_child(Icon.make("u%d" % f, 20))
		var l := label(z, Sim.FINDS[f][0], 14, INK)
		l.tooltip_text = Sim.FINDS[f][1]
		l.mouse_filter = Control.MOUSE_FILTER_PASS

func _besitz() -> Array[String]:
	return Karten.alle().filter(sim.hat_karte)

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
		title(h, "ausgerastet!", int(size), c)
		return
	var miss := sim.missing(i)
	for k in 3: # nur was fehlt, damit fünf Einheiten nebeneinander passen
		for n in miss[k]:
			var ic := Icon.make("s%d" % k, size, false)
			ic.rim = INK if paper else Icon.COLOR["s%d" % k]
			h.add_child(ic)
	if miss.max() == 0:
		title(h, "bereit", int(size * 1.05), c)

## Leiste unten: je Einheit ein Bild auf dem Filmstreifen mit Anzahl, Stufe als Sternen und was ihr zum Aufstieg fehlt.
func refresh_units() -> void:
	var signs := einstieg.zeigt("zeichen")
	var state := str(sim.count, sim.level, sim.stat, sim.aroma, signs, sim.max_kinds())
	if state == unit_state:
		return
	unit_state = state
	Ui.clear(unit_row)
	Ui.clear(stat_row)
	Ui.clear(combo_row)
	combo_row.visible = einstieg.zeigt("combo")
	var order := range(Geschmack.ANZAHL)
	order.sort_custom(func(a: int, b: int) -> bool: return sim.aroma[a] > sim.aroma[b] or sim.aroma[a] == sim.aroma[b] and a < b)
	for g: int in order:
		if sim.aroma[g] > 0:
			combo_row.add_child(Requisite.Combo.new(g, sim.aroma[g], 0, 27.0, true))
	for i in Sim.ALL_KINDS:
		if sim.count[i] == 0:
			continue
		var pc := Requisite.Filmbild.new()
		pc.heiss = sim.raging(i) or i >= Sim.KINDS
		pc.hell = i < Sim.KINDS and sim.ready(i)
		unit_row.add_child(pc)
		if i < Sim.KINDS:
			pc.tooltip_text = Skill.erklaert(i, sim.level[i])
			pc.mouse_filter = Control.MOUSE_FILTER_PASS
		var h := _icons(pc, 6)
		h.add_child(Icon.make(Icon.of(i), 46))
		if i >= Sim.KINDS:
			title(h, Sim.T_NAMES[i], 19, INK)
			continue
		if combo_row.visible:
			var taste := Ui.rows(h, 1)
			taste.alignment = BoxContainer.ALIGNMENT_CENTER
			for g: int in Geschmack.VON[i]:
				taste.add_child(Icon.make("a%d" % g, 21, sim.aroma[g] >= 2))
		var two := Ui.rows(h, -3)
		two.alignment = BoxContainer.ALIGNMENT_CENTER
		var up := _icons(two, 5)
		up.alignment = BoxContainer.ALIGNMENT_BEGIN
		title(up, "x%d" % sim.bodies(i, sim.count[i]), 22, INK)
		if signs and not sim.raging(i):
			_needs(up, i, 16, true)
		if _brewing(i): # kleiner Hinweis: Da lässt sich etwas mischen
			title(up, "?", 24, RED)
		var stars := Requisite.Sterne.new(sim.level[i], Sim.MAX_LEVEL, 15.0)
		two.add_child(stars)
	for i in sim.max_kinds() - sim.kinds(): # freie Plätze
		var pc := Requisite.Filmbild.new()
		pc.leer = true
		pc.custom_minimum_size = Vector2(54, 54)
		unit_row.add_child(pc)
	stat_sign.visible = signs
	for k in 4:
		stat_row.add_child(Icon.make("s%d" % k, 24))
		title(stat_row, "%d " % sim.stat[k], 22, INK)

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
	shop.offset_top = -58 # darunter bleiben die Combos zu sehen
	shop.offset_bottom = -58
	shop.add_theme_constant_override("separation", 12)
	shop_title = title(shop, "", 46, PALE)
	_shadow(shop_title)
	shop_title.add_child(Requisite.Band.new())
	shop_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_wave = label(shop, "", 19)
	_shadow(shop_wave)
	shop_wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_row = _icons(shop, 18)
	programm.position = Vector2(24, 26)
	programm.hide()
	root.add_child(programm)
	shop.visibility_changed.connect(func() -> void: programm.visible = shop.visible and shop_wave.visible)
	keep_btn = Requisite.Karte.new()
	keep_btn.kerben = true
	keep_btn.stolz = 1.02
	keep_btn.neigung = 0.0
	keep_btn.custom_minimum_size = Vector2(0, 60)
	keep_btn.pressed.connect(func() -> void: keep_pressed.emit())
	keep_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var low := Ui.line(shop, 14)
	low.add_child(keep_btn)
	var h := _icons(keep_btn, 14)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	keep_icon = Icon.make("@topf-alt", 52)
	h.add_child(keep_icon)
	keep_label = label(h, "", 24, INK)
	redeal_btn = Requisite.Karte.new()
	redeal_btn.custom_minimum_size = Vector2(210, 60)
	redeal_btn.kerben = true
	redeal_btn.pressed.connect(func() -> void: redeal_pressed.emit())
	low.add_child(redeal_btn)
	nag = Requisite.Tafel.new(Vector4(20, 10, 20, 10))
	nag.rad = 20.0
	nag.set_anchors_preset(Control.PRESET_CENTER_TOP)
	nag.grow_horizontal = Control.GROW_DIRECTION_BOTH
	nag.offset_top = 582
	root.add_child(nag)
	nag_label = label(nag, "", 19, INK)

## Name und Wirkung einer Karte, auch für das kleine Fenster
static func card_words(s: Sim, id: String) -> Array[String]:
	var ts := TranslationServer
	var i := Sim.num(id)
	if Karten.eigen(id): # der Haken steht in card_catch
		return Karten.texte(s, id).slice(0, 2)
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
	if s.level[i] < Skill.GROSS and s.level[i] + s.card_gain(id) >= Skill.GROSS: # der Skill kann jetzt mehr
		return [Sim.T_NAMES[i], "%s: %s" % [ts.translate(Skill.NAMES[i]), ts.translate(Skill.MEHR[i])]]
	return [Sim.T_NAMES[i], ts.translate("Stufe %d ► %d") % [s.level[i], s.level[i] + s.card_gain(id)]]

## Was die Karte kostet, leer bei allen ohne Haken
static func card_catch(s: Sim, id: String) -> String:
	return Karten.texte(s, id)[2] if Karten.eigen(id) else ""

## Sorte einer Karte für den Aufkleber: [Text, Farbe] oder leer
static func card_sort(id: String) -> Array:
	match id[0]:
		"g":
			return ["GEWÜRZ", Icon.farbe(id).lightened(0.35)]
		"p":
			return ["TAUSCH", Color("ff9c86")]
		"m":
			return ["MEISTERKARTE", Color("cbb8ff")]
	return []

static func card_paper(id: String) -> Color:
	return {"f": GOLD, "l": Color("ffdf8a"), "p": Color("f7d3c4"), "m": Color("d9ccff")}.get(id[0], PAPER)

## Welches Bild und welche Farbe eine Karte hat
static func card_own(id: String) -> String:
	return id if not id[0] in ["t", "l"] else "t%d" % Sim.num(id)

## Was der Kessel gerade treibt. Auch für das kleine Fenster.
static func pot_words(s: Sim) -> String:
	var ts := TranslationServer
	match s.pot:
		Sim.K_ALT:
			var g := Kesselkunst.geschmack(s)
			return ts.translate("Alter Tritt: wirkt %s") % ts.translate(Geschmack.NAMES[g]) if g >= 0 else ""
		Sim.K_DRUCK:
			return ts.translate("Druck: voll! Die nächste Karte knallt") if s.will_bang() else ts.translate("Druck: %d von %d") % [s.druck, Sim.MAX_DRUCK]
		Sim.K_SUPPE:
			return ts.translate("Es köchelt: Die nächste Karte zählt %d-fach") % s.card_times() if s.sud > 0 else ""
		Sim.K_FONDUE:
			var v := roundi(s.variety() * 100.0)
			return ts.translate("Vielfalt: alle %d %% stärker" if v >= 0 else "Noch zu wenig Vielfalt: alle %d %% schwächer") % absi(v)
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
	if s.rezept.has(id) and (id[0] != "t" or s.count[Sim.num(id)] == 0):
		return ["GEMERKT", Color("ffe27a")]
	return []

func _add_card(id: String) -> void:
	var i := Sim.num(id)
	var own := card_own(id)
	var c := Icon.farbe(own)
	var b := Requisite.Karte.new()
	b.custom_minimum_size = Vector2(218 if sim.offer.size() < 5 else 200, 288)
	b.farbe = card_paper(id)
	b.bildfarbe = c
	b.szene = Szenen.bild(Szenen.kuerzel(sim, id))
	b.abriss = 46.0
	b.disabled = not sim.can_take(id)
	b.pressed.connect(func() -> void:
		if root.visible:
			b.reparent(root)
			b.hinein(topf)
		take_pressed.emit(id))
	card_row.add_child(b)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 15
	v.offset_left = 13
	v.offset_right = -13
	v.offset_bottom = -b.abriss
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var face := Icon.make(own, 122 if own[0] != "s" else 96)
	face.visible = b.szene == null
	var hold := CenterContainer.new()
	hold.custom_minimum_size.y = 124
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold.add_child(face)
	v.add_child(hold)
	var words := card_words(sim, id)
	var tl := title(v, words[0], 26, INK)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Requisite.passend(tl, 26, b.custom_minimum_size.x - 28.0)
	var x := label(v, words[1], 17, INK)
	if Ui.TEXT.get_multiline_string_size(tr(words[1]), HORIZONTAL_ALIGNMENT_CENTER, b.custom_minimum_size.x - 28.0, 17).y > Ui.TEXT.get_height(17) * 2.5: # drei Zeilen: kleineres Bild
		x.add_theme_font_size_override("font_size", 15)
		x.add_theme_constant_override("line_spacing", -2)
		b.bildhoch = 110.0
		hold.custom_minimum_size.y = 102
		face.custom_minimum_size = Vector2.ONE * 98.0
	x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if id[0] in ["t", "l"]:
		b.tooltip_text = Skill.erklaert(i, sim.level[i])
	var taste := sim.new_taste(id) if einstieg.zeigt("combo") else []
	var hits := combo_hits(sim, taste)
	var rules := hits.map(func(g: int) -> String: return tr(Geschmack.REGEL[g][Geschmack.stufe(sim.aroma[g] + 1) - 1]))
	var tall := 0.0
	for s: String in rules:
		tall += Ui.TEXT.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, b.custom_minimum_size.x - 28.0, 15).y
	if tall > 48.0: # viel zu sagen: kleineres Bild
		b.bildhoch = 104.0
		hold.custom_minimum_size.y = 96
		face.custom_minimum_size = Vector2.ONE * 92.0
	for n in rules.size(): # diese Karte macht eine Combo voll: sagen, was dann gilt
		if rules.size() > 1 or tall > 48.0: # sonst passt beides: was die Truppe kann und was die Combo bringt
			x.hide()
		else:
			x.add_theme_font_size_override("font_size", 14)
			x.add_theme_constant_override("line_spacing", -3)
			b.bildhoch = 92.0
			hold.custom_minimum_size.y = 84
			face.custom_minimum_size = Vector2.ONE * 82.0
		var r := label(v, rules[n], 13 if tall > 85.0 else 15, Geschmack.COLOR[hits[n]].darkened(0.5))
		r.add_theme_constant_override("line_spacing", -3)
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if id[0] == "l" and x.text.length() > 34: # der Skill kann mehr
		x.add_theme_font_size_override("font_size", 15)
		x.add_theme_constant_override("line_spacing", -2)
	if card_catch(sim, id) != "": # Tauschgeschäft oder Meisterkarte: rot darunter, was es kostet
		x.add_theme_font_size_override("font_size", 15)
		x.add_theme_constant_override("line_spacing", -2)
		b.bildhoch = 92.0
		hold.custom_minimum_size.y = 84
		face.custom_minimum_size = Vector2.ONE * 82.0
		var y := label(v, card_catch(sim, id), 15, Color("b3261a"))
		y.add_theme_constant_override("line_spacing", -2)
		y.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		y.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var stub := _icons(b, 5) # Abschnitt unten
	stub.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	stub.offset_top = -b.abriss + 3.0
	stub.offset_bottom = -5.0
	var signs := einstieg.zeigt("zeichen")
	if signs and id[0] == "s" and i < 3: # Wem fehlt dieser Wert für den Aufstieg?
		for k in Sim.KINDS:
			if sim.count[k] > 0 and sim.missing(k)[i] > 0:
				if stub.get_child_count() == 0:
					label(stub, "Aufstieg:", 15, PAPER_DIM)
				stub.add_child(Icon.make("t%d" % k, 34))
	elif not taste.is_empty():
		stub.add_theme_constant_override("separation", 12)
		for g: int in taste:
			stub.add_child(Requisite.Combo.new(g, sim.aroma[g], 1, 30.0))
	elif signs and id[0] == "t":
		_needs(stub, i, 24, true)
	elif id[0] == "l":
		stub.add_child(Requisite.Sterne.new(mini(sim.level[i] + sim.card_gain(id), Sim.MAX_LEVEL), Sim.MAX_LEVEL, 24.0))
	elif Karten.eigen(id): # wem hilft das?
		var wer := Karten.wer(sim, id)
		if id[0] == "g": # erst der Geschmack, dann wer ihn hat
			stub.add_child(Icon.make("a%d" % (i / 2), 28, not wer.is_empty()))
		for k in wer:
			stub.add_child(Icon.make(Icon.of(k), 34))
		if wer.is_empty() and id[0] == "g":
			label(stub, "hilft gerade niemandem", 14, PAPER_DIM)
	if stub.get_child_count() == 0: # Aufdruck, damit der Abschnitt nicht leer ist
		stub.add_child(Requisite.Schnoerkel.new())
	if id[0] == "t" and sim.count[i] == 0:
		_sticker(b, "NEU", c.lightened(0.2), 17, 0.0)
	if shop_wave.visible: # Diese Karte hilft gegen das, was kommt
		var hilfe := HBoxContainer.new()
		hilfe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hilfe.add_theme_constant_override("separation", -4)
		for q in Fragen.offen(sim):
			if Fragen.hilft(sim, id, q) > 0.0:
				hilfe.add_child(Icon.make("q%d" % q, 42))
		b.add_child(hilfe)
		hilfe.position = Vector2(12.0, 99.0)
	var duos := bekannte_duos(id)
	for n in duos.size(): # ein Zusammenspiel, das man schon entdeckt hat, erkennt man wieder: der Partner steht oben links
		var paar: Array = Duo.PAARE[duos[n]]
		var ic := Icon.make("t%d" % (paar[0] if paar[1] == i else paar[1]), 44)
		ic.disc = GOLD
		ic.tooltip_text = tr(Duo.TEXT[duos[n]])
		b.add_child(ic)
		ic.position = Vector2(12.0, 30.0 + 40.0 * n)
	var mark := card_mark(sim, id)
	if mark.is_empty() and not combo_hits(sim, taste).is_empty():
		mark = ["COMBO", Geschmack.COLOR[combo_hits(sim, taste)[0]].lightened(0.25)]
	if not mark.is_empty():
		_sticker(b, mark[0], mark[1], 21, 1.0)
	if id[0] == "f":
		_sticker(b, "GEHEIME MISCHUNG", PAPER, 16, 0.5)
	var sort := card_sort(id)
	if not sort.is_empty():
		_sticker(b, sort[0], sort[1], 15, 0.5 if mark.is_empty() else 0.0)
	var nadel := Requisite.Knopf.new("nadel", 38.0) # vormerken
	nadel.name = "Nadel"
	nadel.greif = 10.0 # knapp daneben soll nicht gleich die Karte nehmen
	nadel.text = "Vormerken"
	b.add_child(nadel)
	nadel.position = Vector2(b.custom_minimum_size.x - 45.0, b.bildhoch - 22.0) # unten rechts am Bild
	nadel.pressed.connect(func() -> void: pin_pressed.emit(id))

## Zeigt, welche Karte vorgemerkt ist
func show_pins() -> void:
	for i in card_row.get_child_count():
		var b := card_row.get_child(i)
		var n := b.get_node("Nadel") as Requisite.Knopf
		var an := sim.offer[i] == sim.pinned
		n.visible = einstieg.zeigt("merken") and not (b as Button).disabled
		n.an = an
		n.text = "Vorgemerkt: liegt wieder dabei" if an else "Vormerken"
		n.queue_redraw()

## Aufschrift für "neue Karten ziehen"
static func redeal_words(s: Sim) -> String:
	return TranslationServer.translate("noch %d-mal") % s.redeals

## Geschmäcker, bei denen diese Karte eine Stufe erreicht
static func combo_hits(s: Sim, taste: Array) -> Array:
	return taste.filter(func(g: int) -> bool: return s.aroma[g] >= 1 and s.aroma[g] <= Geschmack.MAX_STUFE)

## Neue Combo-Stufen aus diesem Schritt, zusammen auf einer Tafel
func show_combos(news_: Array) -> void:
	var top: Dictionary = news_.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return b if b.stufe > a.stufe else a)
	var parts: Array[String] = []
	for ev: Dictionary in news_:
		parts.append(tr(Geschmack.REGEL[ev.g][ev.stufe - 1]))
	show_toast("a%d" % top.g, tr("Combo!"), "\n".join(parts), Geschmack.COLOR[top.g], top.stufe)

## Zwei Truppen im Topf spielen ab jetzt zusammen.
func show_duo(i: int) -> void:
	var neu: bool = einstieg.save != null and not einstieg.save.in_book(4, i)
	show_toast("d%d" % i, tr("Entdeckt: %s") % tr(Duo.NAMES[i]) if neu else tr(Duo.NAMES[i]), tr(Duo.TEXT[i]), GOLD, 2 if neu else 1)

## Kennt der Spieler schon ein Zusammenspiel, das diese Karte ergäbe?
func bekannte_duos(id: String) -> Array[int]:
	if id[0] != "t" or einstieg.save == null:
		return []
	return Duo.neu(sim, Sim.num(id)).filter(func(d: int) -> bool: return einstieg.save.in_book(4, d))

## Aufkleber am oberen Rand einer Karte. wo: 0 links, 0.5 Mitte, 1 rechts
func _sticker(b: Requisite.Karte, text: String, c: Color, size: int, wo: float) -> void:
	var m := Requisite.Marke.new(tr(text), c, size)
	b.add_child(m)
	m.position = Vector2((b.custom_minimum_size.x + 24.0) * wo - 12.0 - m.size.x * wo, -14.0)
	if wo > 0.0:
		m.rotation = 0.12 if wo == 1.0 else -0.03

func _wrap(l: Label, h: int) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(250, h)
	return l

func _build_decision() -> void:
	ask = Requisite.Tafel.new(Vector4(40, 26, 40, 34)) # Schrifttafel wie im Stummfilm
	ask.farbe = PANEL
	ask.hohl = true
	ask.rad = 18.0
	ask.zier = PAPER
	_center(ask)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 680
	v.add_theme_constant_override("separation", 14)
	ask.add_child(v)
	ask_title = title(v, "", 46, GOLD)
	ask_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ask_text = _wrap(label(v, "", 20), 60)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	for go: bool in [true, false]:
		var b := Requisite.Karte.new()
		b.farbe = Color("cdee9a") if go else PAPER
		b.kerben = true
		b.stolz = 1.04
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
	ask.reset_size()
	ask.modulate.a = 0.0
	await get_tree().process_frame # erst jetzt steht fest, wie hoch der umbrochene Text wird
	ask.reset_size()
	ask.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	ask.modulate.a = 1.0
	Requisite.plopp(ask, Vector2(0.7, 1.2))
	einstieg.boss_frage()

func _build_corner() -> void:
	var h := HBoxContainer.new()
	corner = h
	h.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	h.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	h.offset_right = -24
	h.offset_top = 22
	h.add_theme_constant_override("separation", 5)
	root.add_child(h)
	speed_btn = _small(h, tr("Tempo x%d") % 1, "tempo", speed_pressed.emit, "Nur zum Testen")
	small_btn = _small(h, "Klein", "klein", small_pressed.emit, "F9")
	pause_btn = _small(h, "Pause", "pause", pause_pressed.emit, "Esc")

## Runder Knopf mit Zeichen, der Text erscheint unter der Maus
func _small(p: Node, text: String, zeichen: String, f: Callable, taste := "", size := 42.0) -> Button:
	var b := Requisite.Knopf.new(zeichen, size)
	b.text = text
	b.tooltip_text = taste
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
	open_shop()

func open_shop() -> void:
	shop.show()
	nag.hide()
	for c in card_row.get_children():
		card_row.remove_child(c)
		c.queue_free()
	for id in sim.offer:
		_add_card(id)
	show_pins()
	redeal_btn.visible = sim.can_redeal() and einstieg.zeigt("neuziehen")
	redeal_btn.text = tr("Andere Karten") + "\n" + redeal_words(sim)
	keep_btn.visible = einstieg.zeigt("auslassen")
	shop_wave.visible = einstieg.zeigt("wellen")
	programm.visible = shop_wave.visible
	if programm.visible:
		programm.zeig(sim)
	small_btn.visible = einstieg.zeigt("klein")
	speed_btn.visible = not Einstieg.erster_run(einstieg.save)
	keep_btn.farbe = Color("b9b5ae") if farblos else Color("cdee9a") # am Anfang ist alles grau
	shop_title.text = tr("Level %d") % sim.player_level
	shop_wave.text = _wave_hint() + ("\n" + pot_words(sim) if pot_words(sim) != "" else "")
	keep_icon.kind = "@topf-" + Meta.POTS[sim.pot].id
	keep_icon.queue_redraw()
	keep_label.text = keep_words(sim)
	if sim.xp_bonus > 0.0:
		keep_label.text += "\n" + tr("Bisher: +%d %%") % roundi(sim.xp_bonus * 100.0)
	keep_label.add_theme_font_size_override("font_size", 20)
	Requisite.plopp(shop_title, Vector2(0.5, 1.4))
	for i in card_row.get_child_count(): # austeilen
		(card_row.get_child(i) as Requisite.Karte).geben(0.07 * i)
	einstieg.karten()

## Nach einem Sprachwechsel alles neu aufbauen, was seinen Text nicht von selbst übersetzt
func neue_sprache() -> void:
	if sim == null:
		return
	unit_state = ""
	find_box.set_meta("karten", -1)
	if result.visible:
		show_end(news)
	elif ask.visible:
		show_decision()
	elif shop.visible:
		open_shop()

func close_shop(extra := "") -> void:
	shop.hide()
	nag.hide()
	if extra != "":
		show_banner(extra)

func _wave_hint(kurz := false) -> String:
	if sim.boss != null:
		return tr("%s ist da!") % tr(sim.enemy_name(sim.boss.kind))
	var k := sim.wave_kinds[sim.wave + 1]
	var q := sim.fragen[sim.wave + 1]
	var tip := sim.wave_tip(k) if sim.wave_tip(k) != "" else W_TEXT[k]
	if q >= 0:
		tip = tr(Fragen.TEXT[q]).trim_suffix(".")
		if kurz: # kleines Fenster: nur der Rat, was hilft
			return "%s: %s" % [tr(sim.wave_name(k)), tip.get_slice(". ", 1)]
	return tr("Als Nächstes: %s") % tr(sim.wave_name(k)) + (" (%s)" % tr(tip) if tip != "" else "")

func show_banner(text: String) -> void:
	banner.text = text
	(banner.get_child(0) as Control).queue_redraw()
	if banner_tween != null:
		banner_tween.kill()
	banner_tween = create_tween()
	var tw := banner_tween
	Requisite.plopp(banner, Vector2(0.3, 1.5), 0.6)
	banner.rotation = -0.025
	tw.tween_property(banner, "modulate:a", 1.0, 0.08)
	tw.tween_interval(1.2)
	tw.tween_property(banner, "modulate:a", 0.0, 0.25)
	tw.parallel().tween_property(banner, "scale", Vector2(1.25, 0.0), 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)

func show_nag(i: int) -> void:
	nag_label.text = NAGS[i % NAGS.size()]
	nag.show()
	einstieg.weg()

func show_end(what: Dictionary) -> void:
	news = what
	shop.hide()
	nag.hide()
	schluss.dahinter()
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
	schluss.reparent(klein if on else root, false)
	_grau_ordnen()
	klein.state = ""

## Ohne jede Farbe liegt der Filter über allem, danach unter den Karten, die sind dann schon bunt.
func _grau_ordnen() -> void:
	var p := grau.get_parent()
	p.move_child(schluss, -1) # erst nach hinten, sonst zählt der eigene Platz mit
	p.move_child(schluss, (klein.panel if p == klein else shop).get_index() if shop != null else -1)
	p.move_child(grau, -1)
	if not farblos:
		p.move_child(grau, (klein.veil if p == klein else shop).get_index())

## Steht jemand hinter einem Teil der Leiste, scheint der durch (nur im Krimi, siehe KrimiWelt.dahinter).
func durchscheinen(world: World, delta: float) -> void:
	var frei := sim.paused or sim.over
	for i in leiste.size():
		var c := leiste[i]
		durch[i] = maxf(0.0, durch[i] - delta)
		if not frei and c.is_visible_in_tree() and world.dahinter(c.get_global_rect()):
			durch[i] = 0.5
		c.modulate.a = move_toward(c.modulate.a, 0.5 if durch[i] > 0.0 else 1.0, delta * 2.5)

## Die Anzeigen bekommen ihre Farbe bis Level 10 zurück, früher, wenn der Kessel in Gefahr ist.
func draw_grey(world: World) -> void:
	if farblos != world.farblos():
		farblos = world.farblos()
		_grau_ordnen()
	var satt := 0.0
	if not farblos and sim != null:
		satt = maxf(0.1 + 0.09 * sim.player_level, smoothstep(0.45, 0.3, sim.hp / sim.max_hp))
	grau.visible = satt < 1.0 and not world.ganz_bunt()
	if grau.visible:
		world.farbfleck(grau.material)
		(grau.material as ShaderMaterial).set_shader_parameter("satt", satt)

func draw(delta: float) -> void:
	if sim == null:
		return
	t += delta
	if int(t * 8.0) != Requisite.bild:
		Requisite.bild = int(t * 8.0)
		get_tree().call_group(Requisite.LEBT, "queue_redraw")
	var s := sim.stage()
	stage_label.text = tr("Kessel %s") % tr(Sim.STAGE_NAMES[s])
	if s != shown_stage: # nur bei Änderung, sonst wird die Anzeige jedes Bild neu aufgebaut
		shown_stage = s
		left_sign.farbe = PAPER.lerp(World.STAGE_COLOR[s], 0.35)
	ess_label.text = tr("+%d %% XP") % roundi(sim.xp_bonus * 100.0)
	ess_label.visible = sim.xp_bonus > 0.0
	next_label.text = tr("voller geht es nicht") if s == 3 else tr("ab Level %d: %s") % [Sim.STAGE_LEVEL[s + 1], tr(Sim.STAGE_NAMES[s + 1])]
	var life := sim.hp / sim.max_hp
	hp_bar.lauf(life, delta)
	var lines: Array[String] = []
	for more: String in [sim.extra_line(), pot_words(sim), Meta.STUFEN[sim.stufe].name if sim.stufe > 0 else ""]:
		if more != "":
			lines.append(tr(more))
	var more_text := "\n".join(lines)
	if hp_label.text != more_text: # Langes umbrechen, sonst reicht die Tafel bis ans Bild des Bosses
		hp_label.text = more_text
		var wide := Ui.TEXT.get_multiline_string_size(more_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > 190.0
		hp_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide else TextServer.AUTOWRAP_OFF
		hp_label.custom_minimum_size.x = 190.0 if wide else 0.0
	hp_label.visible = not lines.is_empty()
	if left_sign.size.y > left_sign.get_combined_minimum_size().y or left_sign.size.x > left_sign.get_combined_minimum_size().x:
		left_sign.reset_size()
	var k := sim.wave_kinds[sim.wave]
	var head: String = (tr("Welle %d von %d: %s") % [sim.wave + 1, sim.last_wave(), tr(sim.wave_name(k))]) if sim.wave < sim.last_wave() else tr("Endlos, Welle %d: %s") % [sim.wave + 1, tr(sim.wave_name(k))]
	var room := maxf(240.0, (corner.position.x - 14.0 - root.size.x * 0.5) * 2.0)
	if wave_label.text != head or room != wave_room: # lange Namen kleiner, sonst stoßen sie an die Knöpfe
		wave_label.text = head
		wave_room = room
		wave_label.add_theme_font_size_override("font_size", mini(26, int(26 * (room - 90.0) / LOBSTER.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x)))
	wave_bar.value = 1.0 - sim.wave_left / sim.wave_len()
	wave_bar.visible = not sim.is_boss_wave()
	next_wave.visible = not sim.is_boss_wave() and not sim.paused and einstieg.zeigt("wellen")
	var q := sim.fragen[sim.wave + 1] if next_wave.visible else -1
	next_icon.visible = q >= 0
	if q >= 0 and next_icon.kind != "q%d" % q:
		next_icon.kind = "q%d" % q
		next_icon.queue_redraw()
	next_wave.text = "" if sim.is_boss_wave() else tr("danach: %s") % tr(sim.wave_name(sim.wave_kinds[sim.wave + 1]))
	xp_bar.value = clampf((sim.earned - sim.last_at) / maxf(1.0, sim.next_at - sim.last_at), 0.0, 1.0) if not sim.paused else 1.0
	xp_label.text = tr("Level %d") % sim.player_level
	refresh_units()
	refresh_finds()
	einstieg.draw(delta)
	einstieg.modulate.a = 0.0 if titel.haelt or schluss.visible else 1.0
	toast.visible = not sim.paused and not sim.over and not titel.haelt and toast.modulate.a > 0.0 # im Level-up warten und danach weiterzeigen
	if toast_tween != null and toast_tween.is_valid():
		if sim.paused:
			toast_tween.pause()
		elif not toast_tween.is_running():
			toast_tween.play()
	boss_box.visible = sim.boss != null
	if sim.boss != null:
		var face := Ui.BOSS_PIC[clampi((3 if sim is Western else 6 if sim is Krimi else 0) + sim.boss_kinds().find(sim.boss.kind), 0, Ui.BOSS_PIC.size() - 1)]
		if boss_face.kind != face:
			boss_face.kind = face
			boss_face.queue_redraw()
		boss_bar.value = sim.boss.hp / sim.boss.max_hp
	danger.visible = life < 0.45 and not sim.over
	danger.modulate.a = clampf((0.45 - life) / 0.25, 0.0, 1.0) * (0.8 + 0.2 * sin(t * 4.0))
	mid.visible = (not sim.paused or szene) and not sim.over # neben den Karten steht schon, was als Nächstes kommt
	left.visible = not sim.paused and not sim.over and not titel.haelt
	unten.visible = not schluss.visible
	wave_sign.modulate.a = 0.0 if titel.besetzt() else 1.0
	combo_row.modulate.a = 0.0 if titel.haelt else 1.0 # dort stehen die Füße des Bosses
	corner.visible = not schluss.visible or schluss.fertig()
	find_sign.modulate.a = 0.0 if schluss.visible else 1.0
	banner.visible = not sim.paused and not sim.over and not titel.haelt
	veil.visible = (sim.paused or sim.over) and not szene
	glow.visible = sim.paused and not szene and not sim.over and not farblos

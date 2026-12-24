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
signal zoom_pressed(schritt: int) # 1 näher, -1 weiter weg

const PUSTE := Color("7cc8ea")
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
const WERT_WAS: Array[String] = ["Schaden aller Truppen", "Tempo aller Truppen", "Leben aller Truppen", "Tempo beim Nachschub"]
const WERT_JE: Array[int] = [20, 15, 25, 35] # Prozent je Punkt, wie in sim.gd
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
var puste_bar: Requisite.Rohr # nur im Bosskampf: wie viel Luft der Kessel zum Weglaufen noch hat
var ess_label: Label
var stage_label: Label
var left_state := ""
var wave_ziel: Icon # der Boss am Ende des Abschnitts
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
var shop_geht: Tween # blendet gerade aus
var ask_geht: Tween
var glow: Requisite.Lampen
var shop: VBoxContainer
var shop_title: Label
var kasten: Schaukasten # erklärt, worüber die Maus steht, sonst was als Nächstes kommt
var trick := Kartentrick.new()
var card_row: HBoxContainer
var keep_btn: Requisite.Karte
var keep_icon: Icon
var keep_label: Label
var keep_xp: HBoxContainer # XP vorher und nachher
var redeal_rest: HBoxContainer
var xp_bar: Requisite.Rohr
var leiste: Array[Control] = [] # Truppen, Werte und Level am unteren Rand, jedes scheint für sich durch
var durch: Array[float] = [0.0, 0.0, 0.0] # so lange noch
var xp_label: Label
var unten := VBoxContainer.new() # Truppen, Combos, Level
var unit_row: HBoxContainer
var stat_sign: Requisite.Tafel
var stat_row: HBoxContainer
var combo_row: HBoxContainer
var combo_seite: GridContainer
var dazu: HBoxContainer
var unit_state := ""
var find_sign: Requisite.Tafel
var find_box: GridContainer
var find_state := ""
var toast: Requisite.Tafel
var toast_icon: Icon
var toast_title: Label
var toast_text: Label
var toast_tween: Tween
var toast_wartet: Array[Array] = []
var result := Ergebnis.new()
var redeal_btn: Requisite.Karte
var ask: Requisite.Tafel
var ask_title: Label
var ask_text: Label
var ask_go: Button
var ask_stop: Button
var nag: Requisite.Tafel
var nag_label: Label
var klopfer := Klopfhand.new()
var speed_btn: Button
var corner: HBoxContainer
var wave_room := 0.0
var regung := Regung.new(self) # was die Anzeigen bewegt
var klein := Klein.new() # Anzeige für das kleine Fenster
var pause_btn: Button
var small_btn: Button
var zoom_ziel := 1.0 # so weit ist die Kamera gerade weg, setzt main.gd
var zoom_btn: Array[Button] = [] # weiter weg, näher
var einstieg := Einstieg.new(self) # Tipps und was der erste Run noch versteckt
var news := {} # Auswertung des letzten Runs
var szene := false # ein Boss fällt um oder das Schlussbild läuft: noch keine Tafel und kein Schleier, siehe main.gd
var grau := World.graufilter() # nimmt den Anzeigen die Farbe, mit jedem Level weniger
var akzent := 0.0 # 1: kräftige Farben bleiben trotz Graufilter, damit man bei der Wahl alles erkennt
var farblos := true # noch gar keine Farbe im Run
var t := 0.0
var titel := Titel.new(self) # Zwischentitel und Bossvorstellung, unter allen Anzeigen
var schluss := Schlussbild.new(self)
var topf := Vector2(640, 320) # wo der Kessel gerade im Bild steht, setzt main.gd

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



func label(p: Node, text := "", size := 18, c := PALE, fest := false) -> Label:
	var l := Label.new()
	l.text = text
	if fest: # das kleine Fenster hat seine eigene Schrift
		l.add_theme_font_size_override("font_size", size)
	else:
		Ui.schrift(l, size)
	l.add_theme_color_override("font_color", c)
	p.add_child(l)
	return l

## Überschrift in geschwungener Schrift
func title(p: Node, text := "", size := 34, c := PALE, fest := false) -> Label:
	var l := label(p, text, size, c, fest)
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
	left_sign = Requisite.Tafel.new(Vector4(76, 8, 18, 11)) # Name und höchstens eine Meldung, alles Weitere unter der Maus
	left_sign.position = Vector2(66, 16)
	Erklaerung.an(left_sign, _kesselzettel, Vector2.DOWN)
	left.add_child(left_sign)
	var v := Ui.rows(left_sign, -2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	stage_label = title(v, "", 28, INK)
	hp_label = label(v, "", 16, INK)
	hp_label.add_theme_constant_override("line_spacing", -3)
	var luft := MarginContainer.new()
	luft.add_theme_constant_override("margin_top", 6)
	luft.add_theme_constant_override("margin_bottom", 3)
	luft.mouse_filter = Control.MOUSE_FILTER_IGNORE
	luft.hide()
	v.add_child(luft)
	puste_bar = bar(luft, PUSTE, Vector2(190, 13))
	hp_bar = Requisite.Topf.new(126.0)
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
	var weg := _icons(w, 0) # der Weg durch den Abschnitt: ein Feld je Welle, am Ende steht der Boss
	wave_bar = bar(weg, Color("ee8a2c"), Vector2(330, 15), "rolle")
	wave_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wave_ziel = Icon.make(Ui.BOSS_PIC[0], 50) # hängt am Ende über, damit das Schild flach bleibt
	wave_ziel.disc = RED
	wave_ziel.size = wave_ziel.custom_minimum_size
	wave_ziel.position = Vector2(322, -18)
	wave_bar.add_child(wave_ziel)
	Erklaerung.an(wave_sign, func() -> Dictionary: return Erklaerung.welle(sim, sim.wave), Vector2.DOWN)
	Erklaerung.an(wave_ziel, func() -> Dictionary: return Erklaerung.welle(sim, sim.boss_wave()), Vector2.DOWN)
	var nx := _icons(w, 6)
	Erklaerung.an(nx, func() -> Dictionary: return Erklaerung.welle(sim, sim.wave + 1), Vector2.DOWN)
	next_wave = label(nx, "", 17, Color("4a3b32"))
	next_icon = Icon.make("q0", 32)
	nx.add_child(next_icon)
	boss_box = Ui.line(mid, 0)
	boss_box.alignment = BoxContainer.ALIGNMENT_CENTER
	boss_box.custom_minimum_size.y = 62
	boss_bar = bar(boss_box, RED, Vector2(396 if Ui.gross else 430, 26)) # mit großer Schrift ist das Schild daneben breiter
	boss_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	boss_face = Icon.make("kiste", 62)
	boss_face.disc = RED
	boss_face.size = boss_face.custom_minimum_size
	boss_face.position = Vector2(-38, -18)
	boss_bar.add_child(boss_face)
	banner = title(root, "", 36, PALE) # klein genug, dass der Kampf darunter zu sehen bleibt
	_shadow(banner)
	banner.add_child(Requisite.Band.new())
	banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	banner.offset_top = 150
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
	v.add_theme_constant_override("separation", 5)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(v)
	dazu = _icons(v, 14) # nur bei der Kartenwahl: alle Geschmäcker und die Werte
	combo_row = _icons(dazu, 7)
	var h := _icons(v, 12)
	var film := Requisite.Streifen.new()
	h.add_child(film)
	unit_row = _icons(film, 5)
	stat_sign = Requisite.Tafel.new(Vector4(12, 1, 8, 2)) # flach, die Kartenwahl endet dicht darüber
	stat_sign.hohl = true
	stat_sign.rad = 7.0
	stat_sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dazu.add_child(stat_sign)
	combo_seite = GridContainer.new() # im Kampf: nur die Combos, die schon wirken
	combo_seite.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	combo_seite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combo_seite.add_theme_constant_override("h_separation", 5)
	combo_seite.add_theme_constant_override("v_separation", 4)
	h.add_child(combo_seite)
	stat_row = _icons(stat_sign, 4)
	xp_bar = bar(v, GOLD, Vector2(0, 24), "stern")
	leiste = [film, combo_seite, xp_bar]
	var karte_ := Requisite.Tafel.new(Vector4(20, 0, 20, 2)) # Eintrittskarte mitten auf der Leiste, der Stern läuft dahinter durch
	karte_.hohl = true
	karte_.rad = 7.0
	karte_.wurf = 2.0
	karte_.set_anchors_preset(Control.PRESET_CENTER)
	karte_.grow_horizontal = Control.GROW_DIRECTION_BOTH
	karte_.grow_vertical = Control.GROW_DIRECTION_BOTH
	xp_bar.add_child(karte_)
	var kz := _icons(karte_, 10)
	xp_label = title(kz, "", 21, INK)
	ess_label = title(kz, "", 17, Color("2f7d32")) # was das Auslassen gebracht hat
	ess_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER

func _build_finds() -> void:
	find_sign = Requisite.Tafel.new(Vector4(12, 5, 12, 6)) # Zettel mit allem, was gefunden wurde
	find_sign.rad = 4.0
	find_sign.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	find_sign.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	find_sign.offset_right = -26
	find_sign.offset_top = 80
	find_sign.hide()
	root.add_child(find_sign)
	find_box = GridContainer.new()
	find_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	find_box.add_theme_constant_override("h_separation", 3)
	find_box.add_theme_constant_override("v_separation", 2)
	find_sign.add_child(find_box)
	toast = Requisite.Tafel.new(Vector4(16, 10, 26, 10))
	toast.hand = true
	toast.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT) # unten rechts, die Mitte gehört dem Kessel
	toast.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	toast.grow_vertical = Control.GROW_DIRECTION_BEGIN
	toast.offset_right = -66
	toast.offset_bottom = -178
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

## Meldungen stellen sich an, damit keine die vorige verschluckt. Wartet eine, geht es schneller.
func show_toast(pic: String, head: String, text: String, c: Color, rare: int) -> void:
	if toast_tween != null and toast_tween.is_valid():
		toast_wartet.append([pic, head, text, c, rare])
		if toast_wartet.size() > 3:
			toast_wartet.pop_front()
		toast_tween.set_speed_scale(1.7)
		return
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
	toast_tween = create_tween()
	if not toast_wartet.is_empty():
		toast_tween.set_speed_scale(1.7)
	toast.modulate.a = 1.0
	toast.show()
	toast.reset_size()
	toast.pivot_offset = Vector2(toast.size.x + 130.0, toast.size.y * 0.5)
	toast.rotation = 0.9 # der Arm schwingt die Tafel ins Bild
	toast_tween.tween_property(toast, "rotation", -0.025, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	toast_tween.tween_interval(2.4 + 0.6 * rare)
	toast_tween.tween_property(toast, "rotation", 1.1, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	toast_tween.tween_property(toast, "modulate:a", 0.0, 0.05)
	toast_tween.finished.connect(func() -> void:
		toast_tween = null
		if not toast_wartet.is_empty():
			show_toast.callv(toast_wartet.pop_front()))

## Zettel oben rechts: Fundstücke und besondere Karten als Bilder, Name und Wirkung unter der Maus.
func refresh_finds() -> void:
	var karten := _besitz()
	var wahl := shop.visible # dann links oben neben dem Level, rechts hängt der Schaukasten
	var stand := "%s %s %s" % [sim.finds, karten, wahl]
	if stand == find_state:
		return
	find_state = stand
	Ui.clear(find_box)
	find_sign.visible = not sim.finds.is_empty() or not karten.is_empty()
	var n := sim.finds.size() + karten.size()
	find_box.columns = maxi(1, n if n < 8 else ceili(n / 2.0)) if wahl else clampi(ceili(n / 6.0), 1 if n < 2 else 2, 6)
	Erklaerung.kasten(find_sign, kasten if wahl else null)
	for f in sim.finds:
		_fund("u%d" % f, Erklaerung.zettel(Sim.FINDS[f][0], [Erklaerung.zeile(Sim.FINDS[f][1])], "u%d" % f, "Fundstück"))
	for id in karten:
		var w := Karten.texte(sim, id)
		var z := [Erklaerung.zeile(w[1])]
		if w[2] != "":
			z.append(Erklaerung.zeile(w[2], "", "schlecht"))
		_fund(id, Erklaerung.zettel(w[0], z, id, Erklaerung.SORTE[id[0]][0]))
	(func() -> void: # erst danach steht fest, wie breit er wird
		var g := find_sign.get_combined_minimum_size()
		find_sign.set_anchors_preset(Control.PRESET_TOP_LEFT if wahl else Control.PRESET_TOP_RIGHT)
		find_sign.scale = Vector2.ONE * (minf(1.0, 240.0 / g.x) if wahl else 1.0)
		find_sign.pivot_offset = Vector2.ZERO
		find_sign.offset_left = 27.0 if wahl else -26.0 - g.x
		find_sign.offset_right = find_sign.offset_left + g.x
		find_sign.offset_top = 24.0 if wahl else 80.0
		find_sign.offset_bottom = find_sign.offset_top + g.y).call_deferred()

func _fund(pic: String, was: Dictionary) -> void:
	var ic := Icon.make(pic, 32)
	Erklaerung.an(ic, func() -> Dictionary: return was, Vector2.DOWN)
	find_box.add_child(ic)

func _besitz() -> Array[String]:
	return Karten.alle().filter(sim.hat_karte)

func _icons(p: Node, sep := 3) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	return h

## Leiste unten: je Einheit ein Bild auf dem Filmstreifen. Im Kampf nur, wer da ist, wie viele und welche Stufe.
## Erst bei der Kartenwahl steht dabei, was zum Aufstieg fehlt, dazu Geschmäcker, freie Plätze und die Werte.
func refresh_units() -> void:
	var signs := einstieg.zeigt("zeichen")
	var wahl := sim.paused and not sim.over
	var state := str(sim.count, sim.level, sim.stat, sim.aroma, signs, sim.max_kinds(), wahl)
	if state == unit_state:
		return
	unit_state = state
	for c: Control in [unit_row, stat_row, combo_row, combo_seite]:
		Ui.clear(c)
	var combos := einstieg.zeigt("combo")
	dazu.visible = wahl
	Erklaerung.kasten(unit_row, kasten if wahl else null)
	Erklaerung.kasten(stat_row, kasten if wahl else null)
	Erklaerung.kasten(combo_row, kasten if wahl else null)
	combo_seite.visible = combos and not wahl
	combo_row.visible = combos
	var wirkt := range(Geschmack.ANZAHL).filter(func(g: int) -> bool: return sim.aroma[g] >= 2).size()
	var eng := sim.kinds() > 7 # dann ist rechts wenig Platz
	var gross := 34.0 if sim.kinds() < 6 else 28.0 if not eng else 25.0 if wirkt < 5 else 22.0
	var order := range(Geschmack.ANZAHL)
	order.sort_custom(func(a: int, b: int) -> bool: return sim.aroma[a] > sim.aroma[b] or sim.aroma[a] == sim.aroma[b] and a < b)
	for g: int in order:
		if wahl and sim.aroma[g] > 0:
			_combo(combo_row, g, 26.0)
		elif not wahl and sim.aroma[g] >= 2:
			_combo(combo_seite, g, gross)
			regung.combo(combo_seite.get_child(-1), g)
	combo_seite.columns = maxi(1, ceili(combo_seite.get_child_count() / (3.0 if eng and wirkt > 4 else 2.0)))
	for i in Sim.ALL_KINDS:
		if sim.count[i] > 0:
			_unit(i, wahl, signs, combos)
			if not wahl:
				regung.truppe(unit_row.get_child(-1), i, unit_row.get_child_count() - 1)
	if not wahl:
		regung.gesehen()
	if wahl:
		for i in sim.max_kinds() - sim.kinds(): # freie Plätze
			var pc := Requisite.Filmbild.new()
			pc.leer = true
			pc.custom_minimum_size = Vector2(54, 54)
			unit_row.add_child(pc)
	stat_sign.visible = signs
	for k in 4:
		var w := _icons(stat_row, 4)
		w.add_child(Icon.make("s%d" % k, 25))
		title(w, "%d " % sim.stat[k], 23, INK)
		Erklaerung.an(w, func() -> Dictionary: return Erklaerung.wert(sim, k))

func _combo(p: Node, g: int, gross: float) -> void:
	var c := Requisite.Combo.new(g, sim.aroma[g], 0, gross, true)
	p.add_child(c)
	Erklaerung.an(c, func() -> Dictionary: return Erklaerung.geschmack(g, sim.aroma[g], sim))

func _unit(i: int, wahl: bool, signs: bool, combos: bool) -> void:
	var pc := Requisite.Filmbild.new()
	pc.heiss = sim.raging(i) or i >= Sim.KINDS
	pc.hell = i < Sim.KINDS and sim.ready(i)
	unit_row.add_child(pc)
	Erklaerung.an(pc, func() -> Dictionary: return Erklaerung.truppe(sim, i, einstieg.save))
	var eng := clampi(sim.kinds() - 5, 0, 2) # ab der sechsten Art wird es enger, bis zu acht müssen nebeneinander passen
	var h := _icons(pc, 6 - 2 * eng)
	h.add_child(Icon.make(Icon.of(i), [58, 48, 44][eng] if wahl else [54, 44, 42][eng]))
	if i >= Sim.KINDS:
		var n := title(h, sim.art_name(i), 23 if wahl else 19, INK)
		Requisite.passend(n, 23 if wahl else 19, [110.0, 92.0, 76.0][eng])
		if sim is Dammbruch and i < Sim.KNOCHEN + Sim.MIX.size(): # die Stärkere der beiden trägt die Mischung
			var teile: Array = Sim.MIX[i - Sim.KNOCHEN]
			var stark: int = teile[0] if (sim as Dammbruch).wucht(teile[0]) >= (sim as Dammbruch).wucht(teile[1]) else teile[1]
			var beide := Ui.rows(h, 0)
			beide.alignment = BoxContainer.ALIGNMENT_CENTER
			n.reparent(beide)
			beide.add_child(Kraftprobe.Messer.new(sim, stark, [82.0, 74.0, 62.0][eng]))
		return
	if wahl and combos and eng < 2:
		var taste := Ui.rows(h, 1)
		taste.alignment = BoxContainer.ALIGNMENT_CENTER
		for g: int in Geschmack.VON[i]:
			taste.add_child(Icon.make("a%d" % g, 26, sim.aroma[g] >= 2))
	var two := Ui.rows(h, -2)
	two.alignment = BoxContainer.ALIGNMENT_CENTER
	var up := _icons(two, 6)
	up.alignment = BoxContainer.ALIGNMENT_BEGIN
	title(up, "x%d" % sim.bodies(i, sim.count[i]), 26 if not wahl else [26, 25, 21][eng], INK)
	_papierrand(up.get_child(-1))
	if _brewing(i) and not sim.nackt: # kleiner Hinweis: Da lässt sich etwas mischen
		title(up, "?", 24, RED)
	if sim is Dammbruch and sim.level[i] >= Sim.MAX_LEVEL: # die vier Sterne sagen nichts mehr, ab hier zählt die Wucht
		two.add_child(Kraftprobe.Messer.new(sim, i, [82.0, 74.0, 62.0][eng]))
		return
	var stars := Requisite.Sterne.new(sim.level[i], Sim.MAX_LEVEL, 17.0 if not wahl else [17.0, 16.0, 13.0][eng])
	if not wahl or not signs:
		two.add_child(stars)
		return
	up.add_child(stars)
	_fehlt(two, i, [25, 24, 20][eng])

## Heller Rand, unsichtbar auf Papier. Im Krimi wird das Papier durchsichtig, dann bleibt die Schrift lesbar.
func _papierrand(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", PAPER)
	l.add_theme_constant_override("outline_size", 9)

## Was einer Einheit zum Aufstieg fehlt, als Zeichen mit Zahl
func _fehlt(p: Node, i: int, gross: int) -> void:
	var h := _icons(p, 2 if gross > 20 else 0)
	h.alignment = BoxContainer.ALIGNMENT_BEGIN
	var miss := sim.missing(i)
	if miss.max() == 0:
		title(h, ["ausgerastet!", "dreht auf!", "nicht zu bremsen!"][(sim as Dammbruch).rang[i] if sim is Dammbruch else 0] if sim.raging(i) else "bereit", gross - 2, Color("b0301c"))
		return
	for k in 3:
		if miss[k] > 0:
			h.add_child(Icon.make("s%d" % k, gross))
			title(h, "%d " % miss[k], gross, INK)

## Ist diese Truppe ausgerastet und ein möglicher Partner schon dabei? Verrät nicht, was herauskommt.
func _brewing(i: int) -> bool:
	for m: Array in Sim.MIX:
		if m.has(i):
			var other: int = m[0] if m[1] == i else m[1]
			if sim.count[other] > 0 and (sim.raging(i) or sim.raging(other)):
				return true
	return false

## Level-up: oben Level und was kommt, in der Mitte die Karten (kartenblatt.gd), darunter Auslassen und Neuziehen
func _build_shop() -> void:
	shop = VBoxContainer.new()
	_center(shop)
	shop.grow_vertical = Control.GROW_DIRECTION_BEGIN # was größer wird, wächst nach oben
	shop.offset_top = 182 # darunter bleiben Geschmäcker und Werte zu sehen (dazu)
	shop.offset_bottom = 182
	shop.add_theme_constant_override("separation", 12)
	var kopf := _icons(shop, 26)
	shop_title = title(kopf, "", 44, PALE)
	shop_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_shadow(shop_title)
	shop_title.add_child(Requisite.Band.new())
	var luft := Control.new() # hier hängt das Ende der Banderole
	luft.custom_minimum_size.x = 6
	kopf.add_child(luft)
	programm.visibility_changed.connect(func() -> void: luft.visible = programm.visible)
	kopf.add_child(programm)
	programm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tisch := _icons(shop, 16)
	var links := Ui.rows(tisch, 12)
	kasten = Schaukasten.new(246.0)
	tisch.add_child(kasten)
	Erklaerung.kasten(shop, kasten)
	card_row = _icons(links, 14)
	keep_btn = Requisite.Karte.new()
	keep_btn.kerben = true
	keep_btn.stolz = 1.02
	keep_btn.neigung = 0.0
	keep_btn.custom_minimum_size = Vector2(0, 66)
	keep_btn.pressed.connect(func() -> void:
		if root.visible:
			trick.sterne(keep_btn.get_global_rect(), Vector2(root.size.x * 0.5, root.size.y - 35.0))
		keep_pressed.emit())
	keep_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var low := Ui.line(links, 14)
	low.add_child(keep_btn)
	var h := _icons(keep_btn, 14)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	keep_icon = Icon.make("@topf-alt", 52)
	h.add_child(keep_icon)
	var w := Ui.rows(h, -4)
	w.alignment = BoxContainer.ALIGNMENT_CENTER
	title(w, "Nichts nehmen", 27, INK)
	keep_label = label(w, "", 17, Color("4a3a34"))
	keep_xp = _icons(h, 8)
	Erklaerung.an(keep_btn, func() -> Dictionary: return Erklaerung.auslassen(sim))
	redeal_btn = Requisite.Karte.new()
	redeal_btn.custom_minimum_size = Vector2(230, 66)
	redeal_btn.kerben = true
	redeal_btn.pressed.connect(func() -> void: redeal_pressed.emit())
	low.add_child(redeal_btn)
	Erklaerung.an(redeal_btn, func() -> Dictionary: return Erklaerung.neuziehen(sim))
	var r := Ui.rows(redeal_btn, -4)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	title(r, "Andere Karten", 26, INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	redeal_rest = _icons(r, 8)
	root.add_child(trick)
	trick.neu_legen = func() -> void:
		if sim != null and shop.visible:
			open_shop(true)
	nag = Requisite.Tafel.new(Vector4(20, 10, 20, 10))
	nag.rad = 20.0
	nag.set_anchors_preset(Control.PRESET_CENTER_TOP)
	nag.grow_horizontal = Control.GROW_DIRECTION_BOTH
	nag.offset_top = 582
	root.add_child(nag)
	klopfer.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	klopfer.offset_left = 170
	klopfer.offset_top = -74
	klopfer.offset_bottom = -74
	root.add_child(klopfer)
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
			return [Sim.S_NAMES[i], "%s:\n+%d %% ► +%d %%" % [ts.translate(WERT_WAS[i]), WERT_JE[i] * s.stat[i], WERT_JE[i] * (s.stat[i] + s.card_gain(id))]]
		"w", "h":
			var own: Array[String] = []
			own.assign(s.extra_card(id))
			return own
		"t":
			if s.count[i] == 0:
				return [s.art_name(i), new_text(s, i)]
			return ["%s +%d" % [ts.translate(s.art_name(i)), s.figuren(i) * s.card_gain(id)], "%d ► %d" % [s.bodies(i, s.count[i]), s.bodies(i, s.count[i] + s.card_gain(id))]]
	if s is Dammbruch and s.raging(i):
		var w := Kraftprobe.mit_karte(s, id, i)
		if w.is_empty():
			w = [Kraftprobe.zahl(s.wucht(i)), Kraftprobe.zahl(s.wucht(i))]
		return [s.art_name(i), ts.translate("Noch wilder! Wucht %d ► %d") % w]
	if s.level[i] + s.card_gain(id) == Sim.MAX_LEVEL:
		return [s.art_name(i), ts.translate("Rastet aus! %s") % ts.translate(rage_text(s, i))]
	if s.level[i] < Skill.GROSS and s.level[i] + s.card_gain(id) >= Skill.GROSS: # der Skill kann jetzt mehr
		return [s.art_name(i), "%s: %s" % [ts.translate(Skill.NAMES[i]), ts.translate(Skill.MEHR[i])]]
	return [s.art_name(i), ts.translate("Stufe %d ► %d") % [s.level[i], s.level[i] + s.card_gain(id)]]

static func rage_text(s: Sim, i: int) -> String:
	if s is Dammbruch:
		var v: int = (s as Dammbruch).varianten[i]
		return Variante.von(i, v).rausch if v > 0 else Dammbruch.AUSRASTER[i]
	return RAGE_TEXT[i]

static func new_text(s: Sim, i: int) -> String:
	var v: int = (s as Dammbruch).varianten[i] if s is Dammbruch else 0
	return Variante.von(i, v).text if v > 0 else NEW_TEXT[i]

## Was die Karte kostet, leer bei allen ohne Haken
static func card_catch(s: Sim, id: String) -> String:
	return Karten.texte(s, id)[2] if Karten.eigen(id) else ""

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

## Was "Nichts nehmen" bringt. Lang steht es neben den XP der großen Anzeige, kurz allein im kleinen Fenster.
static func keep_words(s: Sim, brief := false) -> String:
	var ts := TranslationServer
	var gain := roundi(s.skip_gain() * 100.0)
	if s.pot == Sim.K_SUPPE and s.sud < Sim.SUD.size() - 1:
		var next: int = Sim.SUD[s.sud + 1]
		return ts.translate("Nächste Karte x%d, +%d %% XP") % [next, gain] if brief else ts.translate("Köcheln lassen: Die nächste Karte zählt %d-fach") % next
	if s.pot == Sim.K_DRUCK and s.druck > 0:
		return ts.translate("Dampf ablassen, +%d %% XP") % gain if brief else "Lässt Dampf ab"
	return ts.translate("+%d %% XP bis zum Ende") % gain if brief else "Mehr XP bis zum Ende des Runs"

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
	var b := Kartenblatt.bauen(self, id)
	b.pressed.connect(func() -> void:
		if root.visible:
			trick.nehmen(b, topf)
		take_pressed.emit(id))
	card_row.add_child(b)

## Zeigt, welche Karte vorgemerkt ist. Ohne ruhig saust eine neue Nadel sichtbar hinein.
func show_pins(ruhig := false) -> void:
	for i in card_row.get_child_count():
		var b := card_row.get_child(i)
		var n := b.get_node("Nadel") as Requisite.Knopf
		var an := sim.offer[i] == sim.pinned
		n.visible = einstieg.zeigt("merken") and not (b as Button).disabled
		if an != n.an:
			n.an = an
			if not ruhig and root.visible:
				trick.nadel(n, b)
				Erklaerung.frisch()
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
			ask_weg()
			(go_on_pressed if go else stop_pressed).emit())
		h.add_child(b)
		if go:
			ask_go = b
		else:
			ask_stop = b

## Entschieden: Die Tafel fährt weg und nimmt schon nichts mehr an
func ask_weg() -> void:
	if ask.visible and ask.mouse_behavior_recursive != Control.MOUSE_BEHAVIOR_DISABLED:
		ask_geht = Kulisse.hoch(ask, ask.hide)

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
	if ask_geht != null:
		ask_geht.kill()
	ask.offset_transform_position = Vector2.ZERO
	Kulisse.tot(ask, false)
	ask.show()
	ask.reset_size()
	ask.modulate.a = 0.0
	await get_tree().process_frame # erst jetzt steht fest, wie hoch der umbrochene Text wird
	ask.reset_size()
	ask.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	ask.modulate.a = 1.0
	Kulisse.fallen(ask)
	einstieg.boss_frage()

func _build_corner() -> void:
	var h := HBoxContainer.new()
	corner = h
	h.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	h.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	h.offset_right = -24
	h.offset_top = 16
	h.add_theme_constant_override("separation", 7)
	root.add_child(h)
	zoom_btn = [_small(h, "Weiter weg", "weiter", zoom_pressed.emit.bind(-1), "Mausrad", 40.0), _small(h, "Näher ran", "naeher", zoom_pressed.emit.bind(1), "Mausrad", 40.0)]
	speed_btn = _small(h, tr("Tempo x%d") % 1, "tempo", speed_pressed.emit, "Nur zum Testen", 46.0)
	small_btn = _small(h, "Klein", "klein", small_pressed.emit, "F9", 46.0)
	pause_btn = _small(h, "Pause", "pause", pause_pressed.emit, "Esc", 56.0) # der wichtigste, deshalb am größten

## Runder Knopf mit Zeichen, der Text erscheint unter der Maus
func _small(p: Node, text: String, zeichen: String, f: Callable, taste := "", size := 42.0) -> Button:
	var b := Requisite.Knopf.new(zeichen, size)
	b.text = text
	b.tooltip_text = taste
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER # bleibt rund, auch neben einem größeren
	b.pressed.connect(f)
	p.add_child(b)
	return b

# ---------------------------------------------------------------- Anzeige

func start(s: Sim) -> void:
	sim = s
	result.hide()
	ask.hide()
	nag.hide()
	klopfer.weg()
	unit_state = ""
	regung.start(s)
	toast_wartet.clear()
	if toast_tween != null:
		toast_tween.kill()
		toast_tween = null
	toast.modulate.a = 0.0
	open_shop()

## ruhig: ohne Austeilen, etwa nach einem Sprachwechsel
func open_shop(ruhig := false) -> void:
	var alte: Array = []
	if shop.visible and not ruhig:
		alte = card_row.get_children()
	if shop_geht != null:
		shop_geht.kill()
		shop_geht = null
	shop.modulate.a = 1.0
	Kulisse.tot(shop, false)
	if not shop.visible and not ruhig:
		Kulisse.sanft(shop, true)
	shop.show()
	nag.hide()
	klopfer.weg()
	trick.fertig()
	if root.visible:
		trick.einsammeln(alte, topf) # neu ziehen
	for c in card_row.get_children():
		card_row.remove_child(c)
		c.queue_free()
	for id in sim.offer:
		_add_card(id)
	show_pins(true)
	redeal_btn.visible = sim.can_redeal() and einstieg.zeigt("neuziehen")
	Ui.clear(redeal_rest)
	redeal_rest.add_child(Kartenblatt.Punkte.new(sim.redeals, 0, maxi(sim.redeals, Sim.REDEALS), GOLD, 15.0))
	label(redeal_rest, redeal_words(sim), 17, Color("4a3a34"))
	keep_btn.visible = einstieg.zeigt("auslassen")
	programm.visible = einstieg.zeigt("wellen")
	if programm.visible:
		programm.zeig(sim)
	kasten.custom_minimum_size.x = 246.0 if sim.offer.size() < 5 else 212.0
	kasten.ersatz = "@topf-" + Meta.POTS[sim.pot].id
	kasten.programm(_vorschau())
	small_btn.visible = einstieg.zeigt("klein")
	speed_btn.visible = not Einstieg.erster_run(einstieg.save)
	keep_btn.farbe = Color("cdee9a")
	shop_title.text = tr("Level %d") % sim.player_level
	keep_icon.kind = "@topf-" + Meta.POTS[sim.pot].id
	keep_icon.queue_redraw()
	keep_label.text = keep_words(sim)
	keep_label.visible = keep_label.text != ""
	Ui.clear(keep_xp)
	title(keep_xp, "%+d %%" % roundi(sim.xp_bonus * 100.0), 28, PAPER_DIM)
	keep_xp.add_child(Kartenblatt.Pfeil.new())
	title(keep_xp, "%+d %%" % roundi((sim.xp_bonus + sim.skip_gain()) * 100.0), 35, INK)
	label(keep_xp, "XP", 20, INK)
	if not ruhig and root.visible:
		if alte.is_empty():
			Requisite.plopp(shop_title, Vector2(0.5, 1.4))
		else:
			Requisite.plopp(redeal_btn, Vector2(1.08, 0.8), 0.4)
		trick.austeilen(card_row.get_children(), topf, 0.0 if alte.is_empty() else 0.12)
	einstieg.karten()
	var tief := 152.0 if einstieg.jetzt == "leiste" else 182.0 # da steht unten auch die Leiste, der Tipp braucht seinen Platz
	shop.offset_top = tief
	shop.offset_bottom = tief

## Nach einem Sprachwechsel alles neu aufbauen, was seinen Text nicht von selbst übersetzt
func neue_sprache() -> void:
	if sim == null:
		return
	unit_state = ""
	find_state = ""
	if result.visible:
		show_end(news)
	elif ask.visible:
		show_decision()
	elif shop.visible:
		open_shop(true)

func close_shop(extra := "") -> void:
	if shop.visible and root.visible:
		trick.abwerfen(card_row.get_children())
		Kulisse.tot(shop)
		shop_geht = Kulisse.sanft(shop, false, shop.hide)
	else:
		shop.hide()
	nag.hide()
	klopfer.weg()
	if extra != "":
		show_banner(extra)

## Was als Nächstes kommt: [Name, was dagegen hilft]
func _wave_parts() -> Array[String]:
	if sim.boss != null:
		return [tr("%s ist da!") % tr(sim.enemy_name(sim.boss.kind)), ""]
	var k := sim.wave_kinds[sim.wave + 1]
	var q := sim.fragen[sim.wave + 1]
	var tip := sim.wave_rat(sim.wave + 1) if sim.wave_rat(sim.wave + 1) != "" else W_TEXT[k]
	return [tr("Als Nächstes: %s") % tr(sim.wave_title(sim.wave + 1)), tr(Fragen.TEXT[q]).get_slice(". ", 1) if q >= 0 else tr(tip)] # der Rat reicht, der ganze Satz steht unter der Maus

## Was im Schaukasten hängt, solange die Maus nirgends steht
func _vorschau() -> Dictionary:
	if not einstieg.zeigt("wellen"):
		return Erklaerung.zettel("Programm", [Erklaerung.zeile("Zeig auf eine Karte. Dann steht hier, was sie kann.")], "@topf-" + Meta.POTS[sim.pot].id)
	var w := sim.wave + 1
	var d: Dictionary
	if sim.boss != null:
		d = Erklaerung.zettel(sim.enemy_name(sim.boss.kind), [], Ui.BOSS_PIC[Programm.boss_bild(sim, sim.bosses % 3)], "Ist gerade da!", RED)
	else:
		d = Erklaerung.welle(sim, w)
		d.sorte = "Als Nächstes"
		if d.bild == "":
			d.bild = Programm._ohne(sim, w)
		if w == sim.boss_wave():
			d.bild = Ui.BOSS_PIC[Programm.boss_bild(sim, sim.wave_kinds[w] - Sim.W_BOSS1)]
			d.farbe = RED
		for z: Dictionary in d.zeilen: # manche Sätze sind nur Stichworte
			z.text = tr(z.text).left(1).to_upper() + tr(z.text).substr(1)
		d.danach = []
		for n in range(w + 1, mini(w + 3, sim.boss_wave()) + 1): # wie auf einem Kinoprogramm: was danach läuft
			var boss := n == sim.boss_wave()
			d.danach.append(Erklaerung.zeile(sim.wave_title(n), Ui.BOSS_PIC[Programm.boss_bild(sim, sim.wave_kinds[n] - Sim.W_BOSS1)] if boss else "q%d" % sim.fragen[n] if sim.fragen[n] >= 0 else Programm._ohne(sim, n), "schlecht" if boss else "leise"))
	if pot_words(sim) != "":
		d.zeilen.append(Erklaerung.zeile(pot_words(sim), "@topf-" + Meta.POTS[sim.pot].id, "leise"))
	return d

## Dasselbe in einer Zeile für das kleine Fenster, dort nur der Rat, was hilft
func _wave_hint() -> String:
	var teile := _wave_parts()
	if sim.boss == null and sim.fragen[sim.wave + 1] >= 0:
		return "%s: %s" % [tr(sim.wave_title(sim.wave + 1)), teile[1]]
	return teile[0] + (" (%s)" % teile[1] if teile[1] != "" else "")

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
	klopfer.weg()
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
			durch[i] = 2.0 # lange halten, sonst flackert die Leiste, wenn eine Horde vorbeizieht
		if i == 0: # nur Streifen und Papier, Figuren und Zahlen bleiben kräftig
			c.self_modulate.a = move_toward(c.self_modulate.a, 0.55 if durch[i] > 0.0 else 1.0, delta * 2.5)
			for b: Control in unit_row.get_children():
				b.self_modulate.a = c.self_modulate.a
		else:
			c.modulate.a = move_toward(c.modulate.a, 0.75 if durch[i] > 0.0 else 1.0, delta * 2.5)

## Die Anzeigen bekommen ihre Farbe bis Level 10 zurück, früher, wenn der Kessel in Gefahr ist.
func draw_grey(world: World) -> void:
	if farblos != world.farblos():
		farblos = world.farblos()
		_grau_ordnen()
	var satt := 0.0
	if not farblos and sim != null:
		satt = maxf(0.1 + 0.09 * sim.player_level, smoothstep(0.45, 0.3, sim.hp / sim.max_hp))
	var wahl := sim != null and sim.paused and not sim.over and (shop.visible or klein.visible)
	akzent = move_toward(akzent, 1.0 if wahl else 0.0, get_process_delta_time() * 3.0)
	grau.visible = satt < 1.0 and not world.ganz_bunt()
	if grau.visible:
		world.farbfleck(grau.material)
		(grau.material as ShaderMaterial).set_shader_parameter("satt", satt)
		(grau.material as ShaderMaterial).set_shader_parameter("akzent", akzent)

func draw(delta: float) -> void:
	if sim == null:
		return
	t += delta
	if int(t * 8.0) != Requisite.bild:
		Requisite.bild = int(t * 8.0)
		get_tree().call_group(Requisite.LEBT, "queue_redraw")
		if xp_bar.value > 0.9:
			xp_bar.queue_redraw()
	ess_label.text = tr("+%d %% XP") % roundi(sim.xp_bonus * 100.0)
	ess_label.visible = sim.xp_bonus > 0.0
	xp_bar.visible = not result.visible and not shop.visible or einstieg.jetzt == "leiste" # bei der Kartenwahl steht das Level schon oben, der Platz geht an größere Schrift
	var life := sim.hp / sim.max_hp
	hp_bar.lauf(life, delta)
	_tafel(life)
	var k := sim.wave_kinds[sim.wave]
	var head: String = (tr("Welle %d: %s") % [sim.wave + 1, tr(sim.wave_title(sim.wave))]) if sim.wave < sim.last_wave() else tr("Endlos, Welle %d: %s") % [sim.wave + 1, tr(sim.wave_title(sim.wave))]
	var room := maxf(240.0, (corner.position.x - 14.0 - root.size.x * 0.5) * 2.0)
	if wave_label.text != head or room != wave_room: # lange Namen kleiner, sonst stoßen sie an die Knöpfe
		wave_label.text = head
		wave_room = room
		wave_label.add_theme_font_size_override("font_size", mini(26, int(26 * minf(room - 90.0, 312.0) / LOBSTER.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x)))
	var ende := sim.boss_wave()
	var los := maxi(0, ende - Sim.SECTION + 1)
	wave_bar.teile = maxi(1, ende - los)
	wave_bar.value = (sim.wave - los + 1.0 - sim.wave_left / sim.wave_len()) / wave_bar.teile
	(wave_bar.get_parent() as Control).visible = not sim.is_boss_wave()
	wave_ziel.visible = einstieg.zeigt("wellen")
	_bild(wave_ziel, Ui.BOSS_PIC[Programm.boss_bild(sim, sim.wave_kinds[ende] - Sim.W_BOSS1)])
	next_wave.visible = not sim.is_boss_wave() and not sim.paused and einstieg.zeigt("wellen")
	var q := sim.fragen[sim.wave + 1] if next_wave.visible else -1
	next_icon.visible = q >= 0
	if q >= 0:
		_bild(next_icon, "q%d" % q)
	next_wave.text = "" if sim.is_boss_wave() else tr("Gleich kommt: %s" if Regung.boss_naht(sim) else "danach: %s") % tr(sim.wave_title(sim.wave + 1))
	xp_bar.value = clampf((sim.earned - sim.last_at) / maxf(1.0, sim.next_at - sim.last_at), 0.0, 1.0) if not sim.paused else 1.0
	xp_label.text = tr("Level %d") % sim.player_level
	refresh_units()
	refresh_finds()
	regung.laufen(delta)
	einstieg.draw(delta)
	einstieg.modulate.a = 0.0 if titel.haelt or schluss.visible else 1.0
	toast.visible = not sim.paused and not sim.over and not titel.haelt and toast.modulate.a > 0.0 and not Zwischenschild.haengt() # im Level-up warten und danach weiterzeigen
	if toast_tween != null and toast_tween.is_valid():
		if sim.paused or Zwischenschild.haengt():
			toast_tween.pause()
		elif not toast_tween.is_running():
			toast_tween.play()
	if Zwischenschild.haengt(): # nie über den Karten
		Zwischenschild.da.visible = not sim.paused and not sim.over
	if banner_tween != null and banner_tween.is_valid(): # auch die Banderole wartet, sonst läuft sie ungesehen hinter den Karten ab
		if sim.paused and not szene:
			banner_tween.pause()
		elif not banner_tween.is_running():
			banner_tween.play()
	boss_box.visible = sim.boss != null
	if sim.boss != null:
		var face := Ui.BOSS_PIC[Programm.boss_bild(sim, sim.boss_kinds().find(sim.boss.kind))]
		_bild(boss_face, face)
		boss_bar.value = sim.boss.hp / sim.boss.max_hp
		boss_bar.nachlauf(delta)
	danger.visible = life < 0.45 and not sim.over
	danger.modulate.a = clampf((0.45 - life) / 0.25, 0.0, 1.0) * (0.8 + 0.2 * sin(t * 4.0))
	mid.visible = (not sim.paused or szene) and not sim.over # neben den Karten steht schon, was als Nächstes kommt
	left.visible = not sim.paused and not sim.over and not titel.haelt
	zoom_btn[0].modulate.a = 0.4 if zoom_ziel >= World.ZOOM_WEIT else 1.0 # weiter geht es nicht
	zoom_btn[1].modulate.a = 0.4 if zoom_ziel <= World.ZOOM_NAH else 1.0
	for b in zoom_btn: # bei der Kartenwahl steht der Kampf, da gibt es nichts zu zoomen
		b.visible = small_btn.visible and not sim.paused and not sim.over
	unten.visible = not schluss.visible and not result.visible
	titel.warte(sim.paused and not szene)
	wave_sign.modulate.a = 0.0 if titel.besetzt() else 1.0
	corner.visible = (not schluss.visible or schluss.fertig()) and not result.visible # sonst lägen die Knöpfe auf der Schlusstafel
	find_sign.modulate.a = 0.0 if schluss.visible else 1.0
	banner.visible = not sim.paused and not sim.over and not titel.haelt
	Kulisse.blendet(veil, (sim.paused or sim.over) and not szene, delta)
	Kulisse.blendet(glow, sim.paused and not szene and not sim.over and not farblos, delta)

func _bild(i: Icon, k: String) -> void:
	if i.kind != k:
		i.kind = k
		i.queue_redraw()

func _kesselzettel() -> Dictionary:
	var s := sim.stage()
	var z := [Erklaerung.zeile(tr("Leben: %d von %d") % [ceili(maxf(0.0, sim.hp)), ceili(sim.max_hp)])]
	for t_: String in [tr(sim.extra_line()), pot_words(sim)]:
		if t_ != "":
			z.append(Erklaerung.zeile(t_))
	if sim.stufe > 0:
		z.append(Erklaerung.zeile(tr("Vorstellung: %s") % tr(Meta.STUFEN[sim.stufe].name), "", "leise"))
	return Erklaerung.zettel(tr("Kessel %s") % tr(Sim.STAGE_NAMES[s]), z, "@topf-" + Meta.POTS[sim.pot].id, "voller geht es nicht" if s == 3 else tr("ab Level %d: %s") % [Sim.STAGE_LEVEL[s + 1], tr(Sim.STAGE_NAMES[s + 1])])

func _zeilen(text: String, breit: float) -> String:
	var fertig := ""
	var zeile := ""
	for wort in text.split(" "):
		var laenger := wort if zeile == "" else zeile + " " + wort
		if zeile != "" and Ui.TEXT.get_string_size(laenger, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.punkt(16)).x > breit:
			fertig += zeile + "\n"
			laenger = wort
		zeile = laenger
	return fertig + zeile

## Puste: hellblau, rot blinkend, solange er keucht und mehr abbekommt
func puste_farbe() -> Color:
	return PUSTE if sim.flucht != Flucht.KEUCHT else RED.lightened(0.35) if Requisite.bild % 6 < 3 and not Film.ruhig else RED

## Tafel neben dem Kessel: wie voll er ist und die eine Meldung, die gerade zählt. Sie wird nie höher als drei Zeilen.
func _tafel(life: float) -> void:
	var s := sim.stage()
	var knapp := life < 0.3
	var dank := regung.dank > 0.0 and not knapp
	var kopf := tr("Kessel in Gefahr!") if knapp else tr("Puh, gerettet!") if dank else tr("Kessel %s") % tr(Sim.STAGE_NAMES[s])
	var extra := tr(sim.extra_line())
	var sagt := extra if extra != "" else pot_words(sim)
	var jagd := sim.flucht != Flucht.GEHT
	var keucht := sim.flucht == Flucht.KEUCHT
	puste_bar.value = sim.puste
	puste_bar.farbe = puste_farbe()
	if jagd and not knapp and not dank:
		kopf = tr("Aus der Puste!") if keucht else tr("Nichts wie weg!") if sim.flucht == Flucht.RENNT else tr("Kurz verschnaufen")
	var stand := str(kopf, sagt, s, sim.stufe, jagd)
	if left_sign.size.y > left_sign.get_combined_minimum_size().y: # umbrochener Text ist erst im nächsten Bild richtig hoch
		left_sign.reset_size()
		left_sign.position.y = 16.0 + maxf(0.0, (90.0 - left_sign.size.y) * 0.5) # neben der Mitte des Kessels
	if stand == left_state: # nur bei Änderung, sonst wird die Anzeige jedes Bild neu aufgebaut
		return
	left_state = stand
	stage_label.text = kopf
	stage_label.add_theme_color_override("font_color", Color("a31f10") if knapp else INK)
	left_sign.farbe = PAPER.lerp(RED, 0.35) if knapp else PAPER.lerp(Color("ee8a2c"), 0.45) if keucht else PAPER.lerp(GOLD, 0.6) if dank else PAPER.lerp(World.STAGE_COLOR[s], 0.35)
	hp_label.text = sagt
	hp_label.visible = sagt != ""
	(puste_bar.get_parent() as Control).visible = jagd
	var wide := Ui.TEXT.get_multiline_string_size(sagt, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.punkt(16)).x > 224.0
	var breit := 230.0 if Ui.gross else 205.0
	# selbst umbrechen: Ein Label mit eigenem Umbruch kennt seine Höhe erst ein Bild später, bis dahin füllt die Tafel das halbe Bild
	hp_label.text = _zeilen(sagt, breit) if wide else sagt
	hp_label.custom_minimum_size.x = breit if wide else 0.0
	left_sign.reset_size()
	left_sign.position.y = 16.0 + maxf(0.0, (90.0 - left_sign.size.y) * 0.5)

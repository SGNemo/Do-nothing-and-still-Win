class_name Ergebnis
extends PanelContainer
## Nach dem Run: Ruhm, erledigte Aufgaben, Neues im Rezeptbuch und was den Kessel zerstört hat.

signal kino_pressed
signal merken_pressed
signal again_pressed(same: bool)

var body: VBoxContainer
var total: Label
var tween: Tween

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	theme = Ui.theme()
	body = Ui.rows(self, 10)
	body.custom_minimum_size.x = 960
	hide()

static func headline(sim: Sim) -> String:
	if sim.won:
		return sim.win_text()
	return "Vorhang zu." if sim.hp > 0.0 else "Der Kessel ist zerbrochen."

## Was gefehlt hat: der Hut der Gegner, ein Satz und wer geholfen hätte.
func _gefehlt(words: Node, r: Dictionary) -> void:
	if r.frage < 0:
		Ui.block(words, r.tip, 16, Ui.DIM, 780, false)
		return
	var h := Ui.line(words, 8)
	h.add_child(Icon.make("q%d" % r.frage, 44))
	var l := Ui.block(h, r.tip, 19 if tr(r.tip).length() < 70 else 16, Ui.GOLD, 520, false) # im Western ist der Satz lang
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for k: int in r.helfer:
		var ic := Icon.make("t%d" % k, 44)
		ic.tooltip_text = tr(Sim.T_NAMES[k])
		ic.mouse_filter = Control.MOUSE_FILTER_PASS
		h.add_child(ic)

func open(sim: Sim, news: Dictionary) -> void:
	Ui.clear(body)
	var card := Ui.box(Color("3b2731"), Ui.INK, 20, 34, "karte")
	card.dick = 5.0
	card.zier = 2
	card.zier_farbe = Color("e6c987")
	card.wurf = Vector2(7, 9)
	add_theme_stylebox_override("panel", card)
	# Kopf: der Kessel selbst, verbeult oder stolz, daneben die Schlagzeile
	var top := Ui.line(body, 18)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	var pot := Icon.make("@topf-" + Meta.POTS[sim.pot].id, 88)
	var broken := sim.hp <= 0.0 and not sim.won
	top.add_child(pot)
	var f := Feder.an(pot, 0.06)
	if broken: # liegt schief und wackelt nach
		f.haengt(0.42)
		pot.offset_transform_pivot_ratio = Vector2(0.5, 0.9)
		pot.modulate = Color(0.72, 0.68, 0.7)
		f.stoss(0.0, 5.0)
	else:
		f.atmen()
	var words := Ui.rows(top, 0)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Ui.shadow(Ui.title(words, headline(sim), 48, Ui.GOLD if sim.won else Color("ff8a70")), 10)
	if sim.hp <= 0.0:
		var r := sim.defeat_reason()
		var why := tr("Zerstört von: %s (%d %% des Schadens am Ende).") % [tr(sim.enemy_name(r.kind)), r.share]
		Ui.block(words, why, 18, Ui.PALE, 780, false)
		if not sim.won:
			_gefehlt(words, r)
	var h := Ui.line(body, 18)
	var at := 0.35 # ab hier kommt alles nacheinander
	# Links der Ruhm, wie ein Kassenzettel
	var slip := _box(h, 320)
	Kulisse.plopp(slip, 0.12, 0.7)
	var left := Ui.rows(slip, 6)
	Ui.title(left, "Ruhm", 30, Color("9a5a10"))
	var names: Array[String] = ["Wellen", "Bosse", "Besiegte Gegner", "Rechtzeitig aufgehört", "Späte Vorstellung"]
	for i in names.size():
		if i < 3 or news.parts[i] > 0:
			var row := Ui.line(left)
			Ui.label(row, names[i], 17, Ui.INK)
			row.add_child(Dots.new())
			Ui.label(row, "+%d" % news.parts[i], 17, Ui.INK)
	Ui.push(left)
	var sum := Ui.line(left, 10)
	var star := Icon.make("@z-ruhm", 58)
	sum.add_child(star)
	var spin := Feder.an(star, 0.08)
	total = Ui.shadow(Ui.title(sum, "+0", 48, Ui.GOLD), 9)
	# Rechts, was neu ist
	var sheet := _box(h, 622)
	Kulisse.plopp(sheet, 0.2, 0.7)
	var right := Ui.rows(sheet, 8)
	Ui.title(right, "Neu", 30, Color("9a5a10"))
	var many: bool = news.tasks.size() > 4
	var g := GridContainer.new()
	g.columns = 2 if many else 1
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 6)
	right.add_child(g)
	if news.has("stufe"):
		at = _entry(g, "@z-ruhm", "Neue Vorstellung, härter und mit mehr Ruhm", Meta.STUFEN[news.stufe].name, many, at)
	for id: String in news.tasks:
		var task := Meta.task(id)
		at = _entry(g, Ui.reward_pic(task.lohn), tr("Aufgabe „%s“") % tr(task.name), Ui.reward_text(task.lohn), many, at)
	if not news.book.is_empty():
		Ui.label(right, "Im Rezeptbuch eingetragen:", 16, Ui.PAPER_DIM)
		var flow := HFlowContainer.new()
		flow.custom_minimum_size.x = 582
		right.add_child(flow)
		for m: Array in news.book:
			var ic := Icon.make(Ui.book_pic(m[0], m[1]), 46)
			ic.tooltip_text = tr(Ui.book_name(m[0], m[1]))
			ic.mouse_filter = Control.MOUSE_FILTER_PASS
			flow.add_child(ic)
			Kulisse.plopp(ic, at)
			at += 0.07
	if not news.has("stufe") and news.tasks.is_empty() and news.book.is_empty():
		Ui.block(right, news.get("text", "Diesmal nichts Neues. Im Kino hängen Vorschläge, was du ausprobieren kannst."), 17, Ui.INK, 560, false)
	_gewirkt(sim)
	if news.get("erster", false): # beim ersten Mal keine Zahlenwand
		Ui.block(body, "Ruhm gibst du im Kino aus. Komm mit!", 19, Ui.PALE, 940)
	else:
		Ui.block(body, _stats(sim), 14, Ui.DIM, 940)
	var foot := Ui.line(body, 14)
	var k := Ui.button(foot, "Ins Kino", 27, func() -> void: kino_pressed.emit())
	var ticket := Ui.box(Ui.GOLD, Ui.INK, 12, 9, "ticket")
	ticket.dick = 4.0
	Ui.look(k, ticket, Color("ffe27a"))
	k.add_theme_font_override("font", Ui.LOBSTER)
	(k.get_child(0, true) as Feder).atmen()
	if not news.get("erster", false) and sim.wave >= 5: # was gut war, will man wiederholen
		var m := Ui.button(foot, "Build merken", 20, func() -> void: merken_pressed.emit())
		m.pressed.connect(func() -> void:
			m.disabled = true
			m.text = "Gemerkt!")
	Ui.button(foot, "Gleich nochmal", 20, func() -> void: again_pressed.emit(false))
	if not news.get("erster", false):
		Ui.button(foot, "Dieselben Wellen nochmal", 20, func() -> void: again_pressed.emit(true))
	for b in foot.get_children():
		(b as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	show()
	Kulisse.plopp(self, 0.0, 0.5)
	if tween != null:
		tween.kill()
	tween = create_tween()
	tween.tween_interval(0.3)
	tween.tween_method(func(x: float) -> void: total.text = "+%d" % int(x), 0.0, float(news.ruhm), 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(func() -> void:
		spin.stoss(-4.0, 2.0)
		Kulisse.Knall.bei(star, star.size * 0.5, 34.0))

## Was diesen Run getragen hat: die stärksten Truppen und Zusammenspiele mit ihrem Anteil am Schaden.
func _gewirkt(sim: Sim) -> void:
	var sum := 0.001
	for d in sim.dealt:
		sum += d
	var arten: Array = range(Sim.KINDS).filter(func(k: int) -> bool: return sim.dealt[k + 1] / sum > 0.05)
	arten.sort_custom(func(a: int, b: int) -> bool: return sim.dealt[a + 1] > sim.dealt[b + 1])
	var duos: Array = range(Duo.ANZAHL).filter(func(i: int) -> bool: return sim.duo_dmg[i] / sum > 0.015)
	duos.sort_custom(func(a: int, b: int) -> bool: return sim.duo_dmg[a] > sim.duo_dmg[b])
	if arten.is_empty():
		return
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", Ui.box(Color("fff3cf"), Ui.INK, 6, 8))
	body.add_child(pc)
	var h := Ui.line(pc, 8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	Ui.title(h, "Das hat gewirkt", 22, Color("9a5a10")).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for k: int in arten.slice(0, 3 if not duos.is_empty() else 5):
		_teil(h, "t%d" % k, 46, "%d %%" % roundi(100.0 * sim.dealt[k + 1] / sum), tr(Sim.T_NAMES[k]))
	for i: int in duos.slice(0, 2):
		_teil(h, "d%d" % i, 54, "%s\n+%d %%" % [tr(Duo.NAMES[i]), maxi(1, roundi(100.0 * sim.duo_dmg[i] / sum))], tr(Duo.TEXT[i]))

func _teil(h: Node, bild: String, gross: float, text: String, hinweis: String) -> void:
	var ic := Icon.make(bild, gross)
	ic.tooltip_text = hinweis
	ic.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(ic)
	var l := Ui.label(h, text, 16, Ui.INK)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_theme_constant_override("line_spacing", -3)

## Eine Neuigkeit springt mit einem kleinen Knall ins Bild. Gibt zurück, wann die nächste dran ist.
func _entry(g: Node, bild: String, was: String, lohn: String, many: bool, at: float) -> float:
	var row := Ui.line(g, 10)
	var pic := Icon.make(bild, 36 if many else 48)
	pic.disc = Color("f0c24a")
	row.add_child(pic)
	var v := Ui.rows(row, -1)
	v.custom_minimum_size.x = 236 if many else 500
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Ui.label(v, was, 14 if many else 18, Ui.INK)
	Ui.label(v, lohn, 13 if many else 16, Color("3f7a22"))
	Kulisse.plopp(row, at)
	var tw := row.create_tween()
	tw.tween_interval(at)
	tw.tween_callback(func() -> void: Kulisse.Knall.bei(pic, pic.size * 0.5, 24.0))
	return at + 0.16

## Punkte zwischen Posten und Betrag
class Dots extends Control:
	func _init() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var x := 6.0
		while x < size.x - 4.0:
			draw_circle(Vector2(x, size.y - 7.0), 1.2, Color(Ui.INK, 0.45), true, -1.0, true)
			x += 8.0

func _box(p: Node, wide: float) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(wide, 236)
	pc.add_theme_stylebox_override("panel", Ui.box(Ui.PAPER, Ui.INK, 6, 16))
	p.add_child(pc)
	return pc

func _stats(sim: Sim) -> String:
	var sum := 0.001
	for d in sim.dealt:
		sum += d
	var parts: Array[String] = [tr("Winzlinge %d %%") % roundi(100 * sim.dealt[0] / sum)]
	if sim.dealt[Sim.SRC_MIX] > 0.0:
		parts.append(tr("Mischungen %d %%") % roundi(100 * sim.dealt[Sim.SRC_MIX] / sum))
	for i in Sim.KINDS:
		if sim.dealt[i + 1] > 0.0:
			parts.append(tr("%s %d %%") % [tr(Sim.T_NAMES[i]), roundi(100 * sim.dealt[i + 1] / sum)])
	if sim.dealt[Sim.SRC_FUND] > 0.0:
		parts.append(tr("Fundstücke %d %%") % roundi(100 * sim.dealt[Sim.SRC_FUND] / sum))
	return tr("Welle %d, %s Minuten, %d Gegner besiegt, Level %d, %d-mal nichts genommen, Kisten: %d") % [
		sim.wave + 1, Hud.clock(sim.time / Sim.PACE), sim.kills, sim.player_level, sim.kept, sim.chests] + (", " + tr(Meta.STUFEN[sim.stufe].name) if sim.stufe > 0 else "") + "\n" + tr("Schaden: %s") % ", ".join(parts)

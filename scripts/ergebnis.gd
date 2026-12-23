class_name Ergebnis
extends PanelContainer
## Nach dem Run: Ruhm, erledigte Aufgaben, Neues im Rezeptbuch und was den Kessel zerstört hat.

signal kino_pressed
signal again_pressed(same: bool)

var body: VBoxContainer
var total: Label
var tween: Tween

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	body = Ui.rows(self, 10)
	body.custom_minimum_size.x = 960
	hide()

static func headline(sim: Sim) -> String:
	if sim.won:
		return sim.win_text()
	return "Vorhang zu." if sim.hp > 0.0 else "Der Kessel ist zerbrochen."

func open(sim: Sim, news: Dictionary) -> void:
	Ui.clear(body)
	Ui.title(body, headline(sim), 44, Ui.GOLD if sim.won else Color("ff8a70"))
	if sim.hp <= 0.0:
		var r := sim.defeat_reason()
		var why := tr("Zerstört von: %s (%d %% des Schadens am Ende).") % [tr(sim.enemy_name(r.kind)), r.share]
		Ui.block(body, why + ("" if sim.won else "\n" + tr(r.tip)), 18, Ui.PALE, 940, false)
	var h := Ui.line(body, 18)
	# Links der Ruhm
	var left := Ui.rows(_box(h, 330), 6)
	Ui.title(left, "Ruhm", 28, Ui.GOLD)
	var names: Array[String] = ["Wellen", "Bosse", "Besiegte Gegner", "Rechtzeitig aufgehört", "Späte Vorstellung"]
	for i in names.size():
		if i < 3 or news.parts[i] > 0:
			var row := Ui.line(left)
			Ui.label(row, names[i], 17, Ui.PALE)
			Ui.push(row)
			Ui.label(row, "+%d" % news.parts[i], 17, Ui.PALE)
	Ui.push(left)
	var sum := Ui.line(left, 10)
	sum.add_child(Icon.make("@z-ruhm", 54))
	total = Ui.title(sum, "+0", 46, Ui.GOLD)
	# Rechts, was neu ist
	var right := Ui.rows(_box(h, 610), 8)
	Ui.title(right, "Neu", 28, Ui.GOLD)
	var many: bool = news.tasks.size() > 4
	var g := GridContainer.new()
	g.columns = 2 if many else 1
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 6)
	right.add_child(g)
	if news.has("stufe"):
		var row := Ui.line(g, 10)
		row.add_child(Icon.make("@z-ruhm", 34 if many else 46))
		var v := Ui.rows(row, 0)
		v.custom_minimum_size.x = 240 if many else 500
		Ui.label(v, "Neue Vorstellung, härter und mit mehr Ruhm", 13 if many else 18, Ui.PALE)
		Ui.label(v, Meta.STUFEN[news.stufe].name, 14 if many else 16, Ui.GOLD)
	for id: String in news.tasks:
		var task := Meta.task(id)
		var row := Ui.line(g, 10)
		var pic := Icon.make(Ui.reward_pic(task.lohn), 34 if many else 46)
		pic.disc = Color("e8d8a8")
		row.add_child(pic)
		var v := Ui.rows(row, 0)
		v.custom_minimum_size.x = 240 if many else 500
		Ui.label(v, tr("Aufgabe „%s“") % tr(task.name), 15 if many else 18, Ui.PALE)
		Ui.label(v, Ui.reward_text(task.lohn), 14 if many else 16, Ui.GOLD)
	if not news.book.is_empty():
		Ui.label(right, "Im Rezeptbuch eingetragen:", 16, Ui.DIM)
		var f := HFlowContainer.new()
		f.custom_minimum_size.x = 570
		right.add_child(f)
		for m: Array in news.book:
			var ic := Icon.make(Ui.book_pic(m[0], m[1]), 44)
			ic.tooltip_text = tr(Ui.book_name(m[0], m[1]))
			ic.mouse_filter = Control.MOUSE_FILTER_PASS
			f.add_child(ic)
	if not news.has("stufe") and news.tasks.is_empty() and news.book.is_empty():
		Ui.block(right, news.get("text", "Diesmal nichts Neues. Im Kino hängen Vorschläge, was du ausprobieren kannst."), 17, Ui.PALE, 560, false)
	if news.get("erster", false): # beim ersten Mal keine Zahlenwand
		Ui.block(body, "Ruhm gibst du im Kino aus. Komm mit!", 19, Ui.PALE, 940, false)
	else:
		Ui.block(body, _stats(sim), 15, Ui.DIM, 940, false)
	var foot := Ui.line(body, 12)
	var k := Ui.button(foot, "Ins Kino", 25, func() -> void: kino_pressed.emit())
	Ui.paint(k, Ui.GOLD, Color("fff0b0"))
	Ui.button(foot, "Gleich nochmal", 21, func() -> void: again_pressed.emit(false))
	if not news.get("erster", false):
		Ui.button(foot, "Dieselben Wellen nochmal", 21, func() -> void: again_pressed.emit(true))
	for b in foot.get_children():
		(b as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	show()
	if tween != null:
		tween.kill()
	tween = create_tween()
	tween.tween_method(func(x: float) -> void: total.text = "+%d" % int(x), 0.0, float(news.ruhm), 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

func _box(p: Node, wide: float) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(wide, 230)
	pc.add_theme_stylebox_override("panel", Ui.box(Color("3a2e34"), Color("8a7a6a"), 12, 14))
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

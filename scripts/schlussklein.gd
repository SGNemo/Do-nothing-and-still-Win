class_name Schlussklein
## Die Schlussanzeige im kleinen Fenster (480 x 270 gerechnet), kommt dorthin, wo klein.gd sonst die Karten zeigt.
## Oben Schlagzeile und Welle, darunter die Strecke, dann zwei Zettel: woran es lag und was es gibt. Läuft nacheinander ein wie die große Tafel.

const HOCH := 86.0

static func bau(p: VBoxContainer, sim: Sim, news: Dictionary, breit: float, klang: Callable) -> Label:
	var ab := Ablauf.new()
	ab.klang.connect(klang)
	p.add_child(ab)
	var lauf := Save.lauf_von(sim, news.ruhm)
	var oben := Ui.line(p, 8)
	oben.custom_minimum_size.y = 32
	var kopf := Ui.shadow(_text(oben, Ergebnis.headline(sim), 25, Ui.GOLD if sim.won else Color("ff8a70"), true), 7)
	Requisite.passend(kopf, 25, 328.0, true) # rechts daneben liegen die Knöpfe, sobald die Maus da ist
	Ui.push(oben)
	var beste := int(news.get("beste", 0))
	var rekord: bool = beste > 0 and lauf.welle > beste
	var welle := _text(oben, "", 19, Ui.GOLD if rekord else Ui.PALE, true)
	var weg := Rueckblick.Weg.new(lauf, breit, beste if beste > lauf.welle else 0)
	p.add_child(weg)
	var an := weg.fahre(ab, 0.2, func(n: int) -> void: welle.text = _tr("Welle %d") % n) - 0.15
	if rekord: # hier ist kein Platz für einen eigenen Stempel
		ab.dann(an + 0.1, func() -> void: welle.text = _tr("Neuer Rekord!"))
		ab.plopp(welle, an + 0.1, 2.0)
	var h := Ui.line(p, 8)
	ab.wirf(_grund(h, sim, lauf, (breit - 8.0) * 0.5), an, -0.07)
	ab.wirf(_lohn(h, news, (breit - 8.0) * 0.5, ab, an + 0.45), an + 0.24, 0.06)
	ab.los(news, true)
	return welle

## Schrift, die bei „Schrift: Größer“ bleibt, wie sie ist, das kleine Fenster hat schon seine eigene
static func _text(p: Node, text: String, gross: int, c: Color, titel := false) -> Label:
	var l := Ui.title(p, text, gross, c) if titel else Ui.label(p, text, gross, c)
	l.remove_meta("schrift")
	l.add_theme_font_size_override("font_size", gross)
	return l

static func _tr(s: String) -> String:
	return TranslationServer.translate(s)

static func _zettel(p: Node, breit: float) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(breit, HOCH)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_theme_stylebox_override("panel", Ui.box(Ui.PAPER, Ui.INK, 5, 7))
	p.add_child(pc)
	return pc

static func _grund(p: Node, sim: Sim, lauf: Dictionary, breit: float) -> Control:
	var pc := _zettel(p, breit)
	var h := Ui.line(pc, 8)
	var g := Ergebnis.grund(sim, lauf)
	h.add_child(Kulisse.Strahlenbild.neu(g[0], 62, 66, 58, Ergebnis.STRAHLEN[g[4]]))
	var v := Ui.rows(h, -3)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var platz := breit - 90.0
	if g[1] != "":
		Requisite.passend(_text(v, g[1], 13, Ui.PAPER_DIM), 13, platz, true)
	Requisite.passend(_text(v, g[2], 21, g[4], true), 21, platz, true)
	if g[3] != "":
		var l := _text(v, g[3], 13, Ui.INK)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = platz
		l.add_theme_constant_override("line_spacing", -3)
	return pc

static func _lohn(p: Node, news: Dictionary, breit: float, ab: Ablauf, at: float) -> Control:
	var pc := _zettel(p, breit)
	var v := Ui.rows(pc, 2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var sum := Ui.line(v, 5)
	sum.alignment = BoxContainer.ALIGNMENT_CENTER
	var star := Icon.make("@z-ruhm", 32)
	sum.add_child(star)
	var zahl := Ui.shadow(_text(sum, "+0", 27, Ui.GOLD, true), 6)
	_text(sum, "Ruhm", 17, Rueckblick.BRAUN, true).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ab.zaehle(zahl, at, 0.6, float(news.ruhm), func(x: int) -> String: return "+%d" % x)
	ab.knall(star, at + 0.6, 20.0)
	var platz := breit - 16.0
	var bilder: Array = [] # was neu ist, nur als Bild: genauer steht es auf der großen Tafel
	if news.has("stufe"):
		bilder.append("@z-ruhm")
	for id: String in news.tasks:
		bilder.append(Ui.reward_pic(Meta.task(id).lohn))
	for m: Array in news.book:
		bilder.append(Ui.book_pic(m[0], m[1]))
	if not bilder.is_empty():
		var reihe := Ui.line(v, 3)
		reihe.alignment = BoxContainer.ALIGNMENT_CENTER
		var viele := bilder.size() > 6
		for i in (5 if viele else bilder.size()):
			var ic := Icon.make(bilder[i], 30)
			reihe.add_child(ic)
			ab.plopp(ic, at + 0.65 + i * 0.07)
		if viele:
			var mehr := _text(reihe, "+%d" % (bilder.size() - 5), 17, Rueckblick.BRAUN, true)
			mehr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ab.plopp(mehr, at + 1.0)
	elif not news.get("relikt", []).is_empty():
		var fehlt: int = news.relikt[1]
		var l := _text(v, "Reicht für ein neues Relikt!" if fehlt == 0 else _tr("Noch %d bis zum nächsten Relikt") % fehlt, 13, Rueckblick.GRUEN if fehlt == 0 else Ui.INK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Requisite.passend(l, 13, platz, true)
		v.add_child(Ergebnis.spar_balken(news, platz, ab, at))
	return pc

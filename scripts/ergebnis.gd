class_name Ergebnis
extends PanelContainer
## Nach dem Run, von oben nach unten: wie weit es ging, dann drei Zettel: woran es lag, was gewirkt hat, was es dafür gibt.
## Alle übrigen Zahlen liegen hinter dem Knopf „Alle Zahlen“. Balken, Strecke und Build teilt sich die Tafel mit rueckblick.gd.

signal kino_pressed
signal merken_pressed
signal again_pressed(same: bool)
signal klang(n: String, db: float)

const BREIT := 372.0 # ein Zettel
const INNEN := 340.0
const HOCH := 398.0

var body: VBoxContainer
var total: Label
var ab: Ablauf # lässt alles nacheinander kommen
var blick: HBoxContainer # die drei Zettel
var zahlen: PanelContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	theme = Ui.theme()
	body = Ui.rows(self, 10)
	hide()
	visibility_changed.connect(_mitte, CONNECT_DEFERRED)
	resized.connect(func() -> void: # viel Text in großer Schrift: lieber etwas kleiner als über den Rand
		pivot_offset = size * 0.5
		scale = Vector2.ONE * minf(1.0, 700.0 / maxf(1.0, size.y)))

## Ist der Run im kleinen Fenster zu Ende gegangen, steht die Größe erst beim Vergrößern fest
func _mitte() -> void:
	if is_visible_in_tree():
		set_anchors_and_offsets_preset(Control.PRESET_CENTER)

static func headline(sim: Sim) -> String:
	if sim.won:
		return sim.win_text()
	return "Vorhang zu." if sim.hp > 0.0 else "Der Kessel ist zerbrochen."

func open(sim: Sim, news: Dictionary) -> void:
	Ui.clear(body)
	var erster: bool = news.get("erster", false)
	var card := Ui.box(Color("3b2731"), Ui.INK, 20, 22, "karte")
	card.dick = 5.0
	card.zier = 2
	card.zier_farbe = Color("e6c987")
	card.wurf = Vector2(7, 9)
	add_theme_stylebox_override("panel", card)
	var lauf := Save.lauf_von(sim, news.ruhm)
	ab = Ablauf.new()
	ab.klang.connect(klang.emit)
	body.add_child(ab)
	var an := _kopf(sim, lauf, int(news.get("beste", 0))) - 0.2 # angekommen, jetzt die Zettel
	blick = Ui.line(body, 14)
	blick.alignment = BoxContainer.ALIGNMENT_CENTER
	ab.wirf(_woran(sim, lauf), an, -0.09)
	ab.wirf(_gewirkt(sim, lauf, news, an + 0.5), an + 0.26, 0.07)
	ab.wirf(_beute(news, an + 0.75), an + 0.52, -0.06)
	_zahlen(sim, news)
	var foot := Ui.line(body, 14)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	if not erster: # beim ersten Mal keine Zahlenwand
		var n := Ui.button(foot, "Alle Zahlen", 18, Callable(self, "_umblaettern"))
		n.custom_minimum_size.x = 190
		n.pressed.connect(func() -> void: n.text = "Zurück" if zahlen.visible else "Alle Zahlen")
		Ui.button(foot, "Dieselben Wellen nochmal", 20, func() -> void: again_pressed.emit(true)).custom_minimum_size.x = 290
	Ui.button(foot, "Gleich nochmal", 22, func() -> void: again_pressed.emit(false)).custom_minimum_size.x = 250
	var k := Ui.button(foot, "Ins Kino", 28, func() -> void: kino_pressed.emit())
	k.custom_minimum_size.x = 300
	var ticket := Ui.box(Ui.GOLD, Ui.INK, 12, 7, "ticket")
	ticket.dick = 4.0
	Ui.look(k, ticket, Color("ffe27a"))
	k.add_theme_font_override("font", Ui.LOBSTER)
	(k.get_child(0, true) as Feder).atmen()
	show()
	reset_size()
	ab.los(news, is_visible_in_tree())
	if ab.laeuft:
		Kulisse.plopp(self, 0.0, 0.5)

func _umblaettern() -> void:
	if blick.visible: # gleich hoch, damit die Knöpfe nicht springen
		zahlen.custom_minimum_size.y = maxf(HOCH, blick.size.y)
	blick.visible = not blick.visible
	zahlen.visible = not zahlen.visible

# ---------------------------------------------------------------- Kopf

## Der Kessel selbst, verbeult oder stolz, die Schlagzeile und darunter der Weg durch den Film. Gibt zurück, wann er angekommen ist.
func _kopf(sim: Sim, lauf: Dictionary, beste: int) -> float:
	var top := Ui.line(body, 20)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	var pot := Icon.make("@topf-" + Meta.POTS[sim.pot].id, 96)
	top.add_child(pot)
	var f := Feder.an(pot, 0.06)
	if sim.hp <= 0.0 and not sim.won: # liegt schief und wackelt nach
		f.haengt(0.42)
		pot.offset_transform_pivot_ratio = Vector2(0.5, 0.9)
		pot.modulate = Color(0.72, 0.68, 0.7)
		f.stoss(0.0, 5.0)
	else:
		f.atmen()
	var mitte := Ui.rows(top, -4)
	var kopf := Ui.shadow(Ui.title(mitte, headline(sim), 42, Ui.GOLD if sim.won else Color("ff8a70")), 9)
	Requisite.passend(kopf, 42, 760.0)
	kopf.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var weg := Rueckblick.Weg.new(lauf, 760.0, beste if beste > lauf.welle else 0)
	mitte.add_child(weg)
	var rechts := Ui.rows(top, -2)
	rechts.custom_minimum_size.x = 210
	rechts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var w := Ui.title(rechts, tr("Welle %d") % lauf.welle, 34, Ui.PALE)
	w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var an := weg.fahre(ab, 0.25, func(n: int) -> void: w.text = tr("Welle %d") % n)
	Ui.block(rechts, tr("%s Minuten") % Hud.clock(lauf.zeit), 17, Ui.DIM, 200)
	if beste > 0:
		var neu: bool = lauf.welle > beste
		var r := Ui.block(rechts, "Neuer Rekord!" if neu else tr("Rekord: Welle %d") % beste, 20 if neu else 17, Ui.GOLD if neu else Ui.DIM, 200)
		if neu:
			r.add_theme_font_override("font", Ui.LOBSTER)
			var stempel := Feder.an(r)
			ab.plopp(r, an, 2.2)
			ab.dann(an + 0.3, stempel.atmen)
	return an

# ---------------------------------------------------------------- Die drei Zettel

func _zettel(titel: String) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(BREIT, HOCH)
	pc.add_theme_stylebox_override("panel", Ui.box(Ui.PAPER, Ui.INK, 6, 14))
	blick.add_child(pc)
	var v := Ui.rows(pc, 7)
	Ui.title(v, titel, 28, Rueckblick.BRAUN).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return v

## Wer den Kessel zerstört hat, oder wer den Abend getragen hat: [Bild, kleine Zeile, große Zeile, darunter, Farbe]
static func grund(sim: Sim, lauf: Dictionary) -> Array:
	var ueber := func(s: String) -> String: return TranslationServer.translate(s)
	if sim.won or sim.hp > 0.0:
		var da: Array = lauf.anteile.filter(func(a: Array) -> bool: return a[0].length() > 1)
		if da.is_empty():
			return ["@topf-" + lauf.topf, "", ueber.call("Welle %d") % lauf.welle, "", Rueckblick.GRUEN]
		return [Rueckblick.quelle_bild(da[0][0]), "", Rueckblick.quelle_name(da[0][0]), ueber.call("%d %% des ganzen Schadens") % da[0][1], Rueckblick.GRUEN]
	var r := sim.defeat_reason()
	var unter: String = ueber.call("%d %% des Schadens am Ende") % r.share if r.share > 0 else ""
	if Sim.is_boss(r.kind) and sim.boss != null:
		unter = ueber.call("Hatte noch %d %% Leben") % maxi(1, ceili(100.0 * sim.boss.hp / sim.boss.max_hp))
	return [Rueckblick.feind_bild(lauf.welt, r.kind), "Zerstört von", sim.enemy_name(r.kind), unter, Rueckblick.ROT]

## Bild links, daneben eine kleine und eine große Zeile
func _held(v: Node, g: Array) -> void:
	var h := Ui.line(v, 10)
	h.add_child(Icon.make(g[0], 104))
	var w := Ui.rows(h, -1)
	w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if g[1] != "":
		Ui.label(w, g[1], 16, Ui.PAPER_DIM)
	Requisite.passend(Ui.title(w, g[2], 29, g[4]), 29, INNEN - 116.0)
	Ui.block(w, g[3], 16, Ui.INK, INNEN - 116.0, false).add_theme_constant_override("line_spacing", -1)

func _strich(v: Node) -> void:
	var s := Dots.new()
	s.custom_minimum_size = Vector2(INNEN, 8)
	v.add_child(s)

func _woran(sim: Sim, lauf: Dictionary) -> Control:
	if sim.won or sim.hp > 0.0:
		return _star(sim, lauf)
	var v := _zettel("Woran lag es?")
	var r := sim.defeat_reason()
	_held(v, grund(sim, lauf))
	_strich(v)
	Ui.title(v, "Was gefehlt hat" if r.frage >= 0 else "Tipp für das nächste Mal", 22, Rueckblick.BRAUN).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var h := Ui.line(v, 8)
	if r.frage >= 0:
		var hut := Icon.make("q%d" % r.frage, 50)
		h.add_child(hut)
		Erklaerung.an(hut, func() -> Dictionary: return Erklaerung.frage(sim, r.frage).merged({"sorte": ""}, true))
	var l := Ui.block(h, r.tip, 18 if tr(r.tip).length() < 90 else 16, Ui.INK, INNEN - (58.0 if r.frage >= 0 else 0.0), r.frage < 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not r.helfer.is_empty():
		Ui.block(v, "Das hätte geholfen:", 15, Ui.PAPER_DIM, INNEN)
		var reihe := Ui.line(v, 4)
		reihe.alignment = BoxContainer.ALIGNMENT_CENTER
		for k: int in r.helfer.slice(0, 4):
			var s := Ui.rows(reihe, -2)
			s.custom_minimum_size.x = 81
			s.add_child(Icon.make("t%d" % k, 54))
			Erklaerung.an(s, Rueckblick.erklaert.bind("t%d" % k))
			var n := Ui.label(s, Sim.T_NAMES[k], 13, Ui.INK)
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			Requisite.passend(n, 13, 80.0)
	else: # wie knapp es war
		Ui.push(v)
		_strich(v)
		if sim.boss == null and sim.bosses < Rueckblick.bosse(lauf.welt).size():
			var noch: int = sim.boss_wave() - sim.wave
			_posten(v, Rueckblick.bosse(lauf.welt)[sim.bosses], "Der nächste Boss war gleich dran" if noch <= 1 else tr("Noch %d Wellen bis zum nächsten Boss") % noch)
		_posten(v, "s0", tr("Gegner besiegt: %d") % sim.kills)
	return v.get_parent()

## Nach einem Sieg gibt es keinen Schuldigen, sondern einen Star. Endlos kann der Kessel trotzdem noch zerbrochen sein.
func _star(sim: Sim, lauf: Dictionary) -> Control:
	var v := _zettel("Star des Abends" if sim.won else "So lief es")
	var da: Array = lauf.anteile.filter(func(a: Array) -> bool: return a[0].length() > 1)
	if not da.is_empty():
		_held(v, grund(sim, lauf))
		_strich(v)
	var g := Ui.rows(v, 14)
	_posten(g, "@z-haken", tr("Bosse besiegt: %d") % sim.bosses)
	_posten(g, "s0", tr("Gegner besiegt: %d") % sim.kills)
	if sim.hp > 0.0:
		_posten(g, "@topf-" + lauf.topf, tr("Kessel noch zu %d %% heil") % maxi(1, roundi(100.0 * sim.hp / sim.max_hp)))
	else:
		_posten(g, Rueckblick.feind_bild(lauf.welt, lauf.kind), tr("Zerstört von: %s") % tr(lauf.von))
	if sim.stopped and sim.bosses < 3:
		_strich(v)
		Ui.block(v, "Fürs rechtzeitige Aufhören gibt es Ruhm extra.", 16, Ui.INK, INNEN)
	elif not sim.won:
		_strich(v)
		Ui.block(v, "Abgebrochen. Den Ruhm bis hierher nimmst du mit.", 16, Ui.INK, INNEN)
	return v.get_parent()

func _posten(v: Node, bild: String, text: String) -> void:
	var h := Ui.line(v, 10)
	h.add_child(Icon.make(bild, 46))
	var l := Ui.label(h, text, 18, Ui.INK)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Requisite.passend(l, 18, INNEN - 58.0)

## Was diesen Run getragen hat: die stärksten Quellen und Zusammenspiele, darunter der Build zum Merken
func _gewirkt(sim: Sim, lauf: Dictionary, news: Dictionary, at: float) -> Control:
	var v := _zettel("Das hat gewirkt")
	var sum := 0.001
	for d in sim.dealt:
		sum += d
	var duos: Array = range(Duo.ANZAHL).filter(func(i: int) -> bool: return sim.duo_dmg[i] / sum > 0.015)
	duos.sort_custom(func(a: int, b: int) -> bool: return sim.duo_dmg[a] > sim.duo_dmg[b])
	duos = duos.slice(0, 2)
	Rueckblick.balken(v, lauf.anteile.filter(func(a: Array) -> bool: return a[1] >= 3).slice(0, 5 - duos.size()), INNEN, 38.0, ab, at)
	if lauf.anteile.is_empty():
		Ui.block(v, "Dafür war der Run zu kurz.", 17, Ui.PAPER_DIM, INNEN)
	for i: int in duos:
		var h := Ui.line(v, 8)
		var ic := Icon.make("d%d" % i, 46)
		Erklaerung.an(ic, Erklaerung.duo.bind(i))
		h.add_child(ic)
		var l := Ui.title(h, Duo.NAMES[i], 20, Rueckblick.GRUEN)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		Ui.label(h, "+%d %%" % maxi(1, roundi(100.0 * sim.duo_dmg[i] / sum)), 16, Rueckblick.GRUEN).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Ui.push(v)
	if not news.get("erster", false) and not lauf.karten.is_empty() and sim.wave >= 5: # was gut war, will man wiederholen
		Rueckblick.build(v, lauf.karten.filter(func(id: String) -> bool: return id[0] != "t"), lauf.werte, INNEN, 40.0)
		Rueckblick.merk_knopf(v, news.get("gemerkt", false), news.get("raus", ""), func() -> void: merken_pressed.emit())
	return v.get_parent()

func _beute(news: Dictionary, at: float) -> Control:
	var v := _zettel("Das gibt es dafür")
	var sum := Ui.line(v, 10)
	sum.alignment = BoxContainer.ALIGNMENT_CENTER
	var star := Icon.make("@z-ruhm", 58)
	sum.add_child(star)
	var spin := Feder.an(star, 0.08)
	total = Ui.shadow(Ui.title(sum, "+0", 46, Ui.GOLD), 9)
	Ui.title(sum, "Ruhm", 26, Rueckblick.BRAUN).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ab.zaehle(total, at, 0.6, float(news.ruhm), func(x: int) -> String: return "+%d" % x)
	ab.dann(at + 0.6, func() -> void:
		if not ab.still:
			spin.stoss(-4.0, 2.0))
	ab.knall(star, at + 0.6, 34.0)
	if news.get("erster", false):
		Ui.block(v, "Ruhm gibst du im Kino aus. Komm mit!", 18, Ui.INK, INNEN)
	elif not news.get("relikt", []).is_empty():
		var h := Ui.line(v, 8)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(Icon.make(Ui.RELIC_PIC[news.relikt[0]], 32))
		var fehlt: int = news.relikt[1]
		var l := Ui.label(h, "Reicht für ein neues Relikt!" if fehlt == 0 else tr("Noch %d bis zum nächsten Relikt") % fehlt, 16, Rueckblick.GRUEN if fehlt == 0 else Ui.INK)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		Requisite.passend(l, 16, INNEN - 42.0)
		v.add_child(spar_balken(news, INNEN, ab, at))
	_strich(v)
	# Neues: die ersten mit Text, der Rest als Bildchen
	var liste: Array = [] # [Bild, was, Lohn]
	if news.has("stufe"):
		liste.append(["@z-ruhm", tr("Neue Vorstellung, härter"), tr(Meta.STUFEN[news.stufe].name)])
	for id: String in news.tasks:
		var task := Meta.task(id)
		liste.append([Ui.reward_pic(task.lohn), tr("Aufgabe „%s“") % tr(task.name), Ui.reward_text(task.lohn)])
	at += 0.7 # ab hier kommt alles nacheinander
	var platz := 4 if liste.size() <= 4 and news.book.is_empty() else 3
	for e: Array in liste.slice(0, platz):
		at = _entry(v, e[0], e[1], e[2], at)
	if liste.size() > platz or not news.book.is_empty():
		ab.plopp(Ui.label(v, "Im Rezeptbuch eingetragen:" if liste.size() <= platz else "Und außerdem:", 15, Ui.PAPER_DIM), at, 0.8)
		var bilder: Array = liste.slice(platz).map(func(e: Array) -> Array: return [e[0], e[2], [Erklaerung.zeile(e[1], "", "leise")]])
		for m: Array in news.book:
			bilder.append([Ui.book_pic(m[0], m[1]), Ui.book_name(m[0], m[1]), [Erklaerung.zeile(Sim.FINDS[m[1]][1])] if m[0] == 2 else []])
		var gross := 42.0 if bilder.size() <= 14 else 30.0
		var flow := HFlowContainer.new()
		flow.custom_minimum_size.x = INNEN
		v.add_child(flow)
		for b: Array in bilder:
			var ic := Icon.make(b[0], gross)
			Erklaerung.an(ic, Erklaerung.zettel.bind(b[1], b[2], b[0]))
			flow.add_child(ic)
			ab.plopp(ic, at)
			at += minf(0.05, 0.6 / bilder.size())
	if liste.is_empty() and news.book.is_empty():
		ab.plopp(Ui.block(v, news.get("text", "Diesmal nichts Neues. Im Kino hängen Vorschläge, was du ausprobieren kannst."), 17, Ui.INK, INNEN), at, 0.8)
	return v.get_parent()

## Eine Neuigkeit springt mit einem kleinen Knall ins Bild. Gibt zurück, wann die nächste dran ist.
func _entry(g: Node, bild: String, was: String, lohn: String, at: float) -> float:
	var row := Ui.line(g, 10)
	var pic := Icon.make(bild, 46)
	pic.disc = Color("f0c24a")
	row.add_child(pic)
	var v := Ui.rows(row, -2)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var breit := INNEN - 56.0
	Requisite.passend(Ui.label(v, lohn, 18, Rueckblick.GRUEN), 18, breit) # was man bekommt, zuerst
	Requisite.passend(Ui.label(v, was, 14, Ui.PAPER_DIM), 14, breit)
	ab.plopp(row, at)
	ab.knall(pic, at, 24.0)
	return at + 0.14

## Wie nah das nächste Relikt ist. Dunkel, was schon da war, hell, was dieser Run gebracht hat.
static func spar_balken(news: Dictionary, breit: float, ab_: Ablauf, at: float) -> Rueckblick.Balken:
	var b := Rueckblick.Balken.new()
	var preis := maxf(1.0, Meta.cost(news.relikt[0]))
	b.voll = clampf(1.0 - news.relikt[1] / preis, 0.0, 1.0)
	b.vorher = clampf(b.voll - news.ruhm / preis, 0.0, 1.0)
	b.custom_minimum_size = Vector2(breit, 11)
	ab_.dauert(at, 0.6, func(x: float) -> void: b.jetzt = Ablauf.weich(x))
	return b

## Punkte zwischen Posten und Betrag
class Dots extends Control:
	func _init() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var x := 6.0
		while x < size.x - 4.0:
			draw_circle(Vector2(x, size.y - 5.0), 1.2, Color(Ui.INK, 0.45), true, -1.0, true)
			x += 8.0

# ---------------------------------------------------------------- Alle Zahlen

func _zahlen(sim: Sim, news: Dictionary) -> void:
	zahlen = PanelContainer.new()
	zahlen.custom_minimum_size = Vector2(BREIT * 3.0 + 28.0, HOCH)
	zahlen.add_theme_stylebox_override("panel", Ui.box(Ui.PAPER, Ui.INK, 6, 18))
	zahlen.hide()
	body.add_child(zahlen)
	var h := Ui.line(zahlen, 40)
	var a := _spalte(h, "Der Run")
	for z: Array in [["Welle", sim.wave + 1], ["Bosse", sim.bosses], ["Besiegte Gegner", sim.kills], ["Level", sim.player_level], ["Nichts genommen", sim.kept], ["Kisten", sim.chests], ["Vorstellung", tr(Meta.STUFEN[sim.stufe].name)]]:
		_zahl(a, z[0], str(z[1]))
	var b := _spalte(h, "Ruhm")
	var names: Array[String] = ["Wellen", "Bosse", "Besiegte Gegner", "Rechtzeitig aufgehört", "Späte Vorstellung"]
	for i in names.size():
		if i < 3 or news.parts[i] > 0:
			_zahl(b, names[i], "+%d" % news.parts[i])
	_zahl(b, "Zusammen", "+%d" % news.ruhm)
	var c := _spalte(h, "Schaden")
	for q: Array in Rueckblick.anteile(sim).slice(0, 12):
		_zahl(c, Rueckblick.quelle_name(q[0]), "%d %%" % q[1])

func _spalte(h: Node, titel: String) -> VBoxContainer:
	var v := Ui.rows(h, 3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = 1.0
	v.custom_minimum_size.x = 320
	Ui.title(v, titel, 26, Rueckblick.BRAUN)
	return v

func _zahl(v: Node, was: String, wert: String) -> void:
	var row := Ui.line(v)
	Ui.label(row, was, 17, Ui.INK)
	row.add_child(Dots.new())
	Ui.label(row, wert, 17, Ui.INK)

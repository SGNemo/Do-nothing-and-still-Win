class_name TopfkriegHud
extends KernHud
## Anzeige zu "Zwei Töpfe". Oben die Etappen, darunter die Front zwischen beiden Töpfen mit ihren Herzen, unten was in deinem Topf kocht.

const SORTE := {"r": Color("7fc75a"), "s": Color("f0b23c"), "a": Color("c78be0"), "t": Color("ef7a4a")}

var tk: Topfkrieg
var linie := Linie.new()
var leiste: HBoxContainer # die zwei stärksten Gerichte, links neben den Gläsern, damit nichts den Kampf verdeckt
var gerichte := {} # Gericht -> [Tafel, Name, Punkte, Stufe]
var glaeser := {} # Zutat -> Glas

## Tauziehen: links bunt, rechts schwarz, dazwischen wackelt die Front. An beiden Enden die Herzen.
class Linie extends Control:
	var front := 0.35
	var ich := 5
	var er := 3
	var zuckt := [0.0, 0.0]
	func _init() -> void:
		custom_minimum_size = Vector2(620, 40)
		mouse_filter = MOUSE_FILTER_IGNORE
	func _herz(m: Vector2, g: float, c: Color, i: int) -> void:
		var p := PackedVector2Array()
		for q in 18:
			var a := q * TAU / 18.0
			p.append(m + Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))) * g)
		Requisite.form(p, c, 2.4, i, 0.1)
	func _draw() -> void:
		var l := 150.0
		var b := size.x - 270.0
		var y := size.y * 0.5
		var x := l + b * front
		Requisite.form(Requisite.ecken(Rect2(l, y - 9, b, 18)), Color("4a4150"), 3.0, 1, 0.1)
		Requisite.form(Requisite.ecken(Rect2(l, y - 9, maxf(6.0, b * front), 18)), Color("8fd05a"), 3.0, 2, 0.1)
		Requisite.form(Requisite.stern(Vector2(x, y), 19, 11, 8), Requisite.GOLD, 2.4, 3, 0.1)
		for i in Topfkrieg.HERZEN:
			_herz(Vector2(l - 24 - i * 27, y), 0.72 * (1.0 + zuckt[0]), Requisite.RED.lightened(0.1) if i < ich else Color("7a6a60"), 5 + i)
		for i in Topfkrieg.SEINE:
			_herz(Vector2(l + b + 26 + i * 30, y), 0.8 * (1.0 + zuckt[1]), Color("3a2f42") if i < er else Color("b8a890"), 15 + i)
		Requisite.raus(self)

## Ein Gericht: ein Punkt je Karte, wo es in die nächste Form kippt, ein großer. Gold ist, was die Karte dazulegt.
class Punkte extends Control:
	var n := 0
	var neu := 0
	var farbe := Color.WHITE
	func _init(breit: float) -> void:
		custom_minimum_size = Vector2(breit, 20)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var b := size.x / Topfkrieg.BRAUCHT[2]
		for i: int in Topfkrieg.BRAUCHT[2]:
			var gross := i + 1 in Topfkrieg.BRAUCHT
			var m := Vector2(b * (i + 0.5), size.y * 0.5)
			Requisite.punkt(m, 9.0 if gross else 6.0, Requisite.INK)
			Requisite.punkt(m, 6.6 if gross else 3.8, farbe if i < n else Requisite.GOLD if i < n + neu else Color("8a7a70"))
		Requisite.raus(self)

## Eine Zutat auf dem Feuer: Bild, wie viele herauskommen, und der Ring läuft voll, bis sie hüpfen.
class Glas extends Control:
	var voll := 0.0
	var farbe := Color.WHITE
	func _init() -> void:
		custom_minimum_size = Vector2(88, 88)
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var m := size * 0.5
		draw_circle(m, 43, Requisite.INK, true, -1.0, true)
		draw_circle(m, 40, Color("6b5a50"), true, -1.0, true)
		draw_arc(m, 36.5, -PI / 2, -PI / 2 + TAU * voll, 40, Requisite.GOLD, 7.0, true)
		draw_circle(m, 32, farbe.lerp(Requisite.PAPER, 0.5), true, -1.0, true)

func _ready() -> void:
	super()
	weg_.get_parent().add_child(linie)
	weg_.get_parent().move_child(linie, 2)
	danach.hide()
	laden.offset_top = 48
	laden.offset_bottom = 48
	laden.add_theme_constant_override("separation", 4)
	topf.hide()
	leben.hide()

func start(s: Kern) -> void:
	tk = s
	glaeser.clear()
	gerichte.clear()
	super(s)
	leiste = HBoxContainer.new()
	leiste.add_theme_constant_override("separation", 10)
	leiste.mouse_filter = Control.MOUSE_FILTER_IGNORE
	leiste.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	unten.add_child(leiste)

func karten_her() -> void:
	super()
	leiste.hide()
	frage.text = "Was soll aus deinem Topf werden?" if tk.taken == 0 else "Was kommt in deinen Topf?"

func neuer_sturm() -> void:
	super()
	if Kern.PLAN[sim.wave][0] == Kern.STURM_:
		titel.text = "Roter Topf %d von %d" % [sim.wave + 1, Kern.PLAN.size()]
	else:
		titel.text = "Der Boss und sein Topf"

func _naechstes(w: int) -> String:
	if w >= Kern.PLAN.size():
		return "Das ist das Finale"
	var e: Array = Topfkrieg.ETAPPEN[w]
	var was: Array[String] = ["eine riesige Horde" if e[1] > 20 else "viele Kleine" if e[1] > 8 else "Kleine"]
	if e[2] > 0:
		was.append("Werfer, die von hinten treffen" if e[2] > 1 else "ein paar Werfer")
	if e[3] > 0:
		was.append("Große, die viel aushalten")
	if e[6] >= 0:
		was.append("ein Boss")
	return "Der rote Topf spuckt: " + ", ".join(was)

func _kartenzeile() -> String:
	return _naechstes(sim.wave)

func zeig(delta: float, w: KernWelt, tempo_: float, ton_: bool, pause: bool) -> void:
	super(delta, w, tempo_, ton_, pause)
	linie.front = tk.front
	for q: Array in [[0, tk.herzen(), linie.ich], [1, tk.seine_herzen(), linie.er]]:
		linie.zuckt[q[0]] = maxf(0.0, linie.zuckt[q[0]] - delta * 1.5) if q[1] == q[2] else 0.6
	linie.ich = tk.herzen()
	linie.er = tk.seine_herzen() if tk.zug <= 0.0 else Topfkrieg.SEINE
	linie.queue_redraw()
	for id: int in glaeser.keys():
		if tk.zutat(id) == null:
			glaeser[id][0].queue_free()
			glaeser.erase(id)
	for z in tk.topf:
		_glas(z)
	for g in Topfkrieg.GERICHT.size():
		_gericht(g)

func _rang(g: int) -> int:
	return range(Topfkrieg.GERICHT.size()).filter(func(q: int) -> bool: return tk.punkte(q) > tk.punkte(g) or tk.punkte(q) == tk.punkte(g) and q < g).size()

func _gericht(g: int) -> void:
	var n := tk.punkte(g)
	if n == 0 and not gerichte.has(g):
		return
	if not gerichte.has(g):
		var ta := Requisite.Tafel.new(Vector4(10, 1, 10, 5))
		ta.farbe = (Topfkrieg.GERICHT[g][2] as Color).lerp(Requisite.PAPER, 0.5)
		ta.rad = 7.0
		ta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var v := Ui.rows(ta, -2)
		var l := Ui.title(v, "", 19, Ui.INK)
		_mitte(l)
		var p := Punkte.new(158)
		p.farbe = (Topfkrieg.GERICHT[g][2] as Color).darkened(0.12)
		v.add_child(p)
		leiste.add_child(ta)
		gerichte[g] = [ta, l, p, 0]
	var a: Array = gerichte[g]
	a[0].visible = n > 0 and _rang(g) < 2 # mehr als zwei passen nicht und zählen auch kaum
	a[2].n = n
	if _rang(g) == 0 and a[0].get_index() > 0: # das stärkste steht vorn
		leiste.move_child(a[0], 0)
	a[1].text = Topfkrieg.GERICHT[g][4 if tk.form[g] == 3 else 0]
	if a[3] != tk.form[g]:
		if tk.form[g] > a[3]:
			Requisite.plopp(a[0], Vector2(0.7, 1.4), 0.5)
		a[3] = tk.form[g]
		if a[3] == 3:
			a[0].farbe = (Topfkrieg.GERICHT[g][2] as Color).lerp(Requisite.GOLD, 0.3)
			a[0].kranz = Color((Topfkrieg.GERICHT[g][2] as Color).lerp(Color.WHITE, 0.3), 1.0)

func _glas(z: Topfkrieg.Zutat) -> void:
	if not glaeser.has(z.id):
		var g := Glas.new()
		g.farbe = World.TROOP_COLOR[z.kind]
		unten.add_child(g)
		var ic := Icon.make("t%d" % z.kind, 60)
		ic.position = Vector2(14, 12)
		ic.size = Vector2(60, 60)
		g.add_child(ic)
		var l := Ui.shadow(Ui.title(g, "", 25), 8)
		l.position = Vector2(50, 54)
		g.pivot_offset = Vector2(44, 44)
		glaeser[z.id] = [g, l, z.n, ""]
		Requisite.plopp(g, Vector2(0.6, 1.4), 0.5)
	var a: Array = glaeser[z.id]
	a[0].voll = clampf(1.0 - z.t / Topfkrieg.WERTE[z.kind][6], 0.0, 1.0)
	a[0].queue_redraw()
	var text := "×%d" % Topfkrieg.stueck(z.kind, z.stufe)
	if a[3] != text:
		a[3] = text
		a[1].text = text
	if a[2] != z.n:
		a[2] = z.n
		Requisite.plopp(a[0], Vector2(1.25, 0.8), 0.3)

# ---------------------------------------------------------------- Karten

func _karte(id: String) -> Requisite.Karte:
	var n := Sim.num(id)
	var g := tk.gericht(id)
	var c: Color = SORTE.t if g < 0 else Topfkrieg.GERICHT[g][2]
	var z := tk.zutat(n) if id[0] == "s" else null
	var k := z.kind if z != null else n
	var b := Requisite.Karte.new()
	b.custom_minimum_size = Vector2(270, 436)
	b.focus_mode = Control.FOCUS_NONE
	b.farbe = c.lerp(Requisite.PAPER, 0.72)
	b.bildfarbe = c
	b.bildhoch = 106.0
	if id[0] == "t":
		var ic := Icon.make("kessel", 96)
		ic.position = Vector2(87, 10)
		ic.size = Vector2(96, 96)
		b.add_child(ic)
	else:
		b.szene = Szenen.bild({"r": "t%d", "s": "l%d", "a": "x%d"}[id[0]] % k)
	b.pressed.connect(func() -> void: gewaehlt.emit(id))
	var v := Ui.rows(b, 2)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 122
	v.offset_left = 12
	v.offset_right = -12
	v.offset_bottom = -12
	var band := Requisite.Tafel.new(Vector4(14, 1, 14, 3))
	band.farbe = SORTE[id[0]]
	band.rad = 6.0
	band.wurf = 2.0
	band.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(band)
	Ui.label(band, {"r": "Neu" if tk.fliegt_raus() == null else "Neu statt %s" % Sim.T_NAMES[tk.fliegt_raus().kind], "s": "Größere Portion", "a": "Trick: " + Sim.T_NAMES[k] if id[0] == "a" else "", "t": "Für den ganzen Topf"}[id[0]], 16, Ui.INK)
	var name_: String = Topfkrieg.KUNST[k][0] if id[0] == "a" else Topfkrieg.TOPFKARTE[k][0] if id[0] == "t" else Sim.T_NAMES[k]
	var l := Ui.title(v, name_, 30, Ui.INK)
	_mitte(l)
	Requisite.passend(l, 30, 234)
	if id[0] in ["r", "s"]:
		var h := Ui.line(v, 8)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		if z != null:
			var alt := Ui.title(h, str(Topfkrieg.stueck(k, z.stufe)), 34, Color("7a675c"))
			alt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var pf := Kartenblatt.Pfeil.new(20.0)
			pf.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(pf)
		Ui.title(h, str(Topfkrieg.stueck(k, z.stufe + 1 if z != null else 2 if tk.taken == 0 else 1)), 42, Color("2f7a1c"))
		Ui.label(h, "alle %s Sek." % str(snappedf(tk.dauer(k) / 1.75, 0.5)).replace(".", ","), 16, Ui.INK).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Ui.push(v)
	var satz: String = Topfkrieg.KUNST[k][1] if id[0] == "a" else Topfkrieg.TOPFKARTE[k][1] if id[0] == "t" else Topfkrieg.WAS[k]
	if id[0] != "s": # wer schon im Topf ist, den kennt man
		Ui.block(v, satz, 17 if id[0] in ["a", "t"] else 15, Color("5c4c42"), 232)
	if g >= 0:
		_wohin(v, id, g)
	for q in b.get_children():
		_durchlassen(q)
	return b

func karten_weg() -> void:
	super()
	leiste.show()

func _schmal(l: Label) -> void:
	_mitte(l)
	Requisite.passend(l, 21, 234)

## Unten auf jeder Karte: zu welchem Gericht sie gehört, wie weit es ist und was als Nächstes passiert.
func _wohin(v: Container, id: String, g: int) -> void:
	var ger: Array = Topfkrieg.GERICHT[g]
	var n := tk.punkte(g)
	var p := Punkte.new(222)
	p.n = n
	p.neu = 2 if tk.taken == 0 else 1
	p.farbe = (ger[2] as Color).darkened(0.12)
	if tk.taken > 0:
		_mitte(Ui.title(v, ger[0], 22, Ui.INK))
	v.add_child(p)
	var ziel := -1
	for q in 3:
		if ziel < 0 and n < Topfkrieg.BRAUCHT[q]:
			ziel = q
	if ziel < 0:
		_mitte(Ui.label(v, "Ist schon fertig gekocht", 15, Color("5c4c42")))
		return
	var fehlt: int = Topfkrieg.BRAUCHT[ziel] - n - 1
	if tk.taken == 0:
		_schmal(Ui.title(v, "Ziel: " + ger[4], 21, Color("b3261a")))
		Ui.block(v, ger[3][2], 15, Ui.INK, 240)
	elif fehlt == 0:
		_schmal(Ui.title(v, "Jetzt: " + ger[4] if ziel == 2 else "Jetzt kocht es hoch!", 21, Color("b3261a")))
		Ui.block(v, ger[3][ziel], 15, Ui.INK, 240)
	else:
		Ui.block(v, "Noch %d, dann: %s" % [fehlt, ger[3][ziel]], 15, Color("5c4c42"), 240)

func _schlusssatz() -> String:
	return "%d umgehauen, %d deiner Leute sind dabei geblieben" % [tk.umgehauen, tk.tote]

func _schlussband(h: HBoxContainer) -> void:
	var l := Ui.title(h.get_parent(), tk.topfname(), 38, Color("b3261a"))
	_mitte(l)
	h.get_parent().move_child(l, h.get_index() - 1)
	for z in tk.topf:
		var q := Ui.rows(h, -4)
		q.add_child(Icon.make("t%d" % z.kind, 64))
		_mitte(Ui.title(q, "×%d" % Topfkrieg.stueck(z.kind, z.stufe), 24, Ui.INK))

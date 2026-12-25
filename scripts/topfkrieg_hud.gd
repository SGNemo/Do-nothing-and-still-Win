class_name TopfkriegHud
extends KernHud
## Anzeige zu "Zwei Töpfe". Oben die Etappen, darunter die Front zwischen beiden Töpfen mit ihren Herzen, unten was in deinem Topf kocht.

const SORTE := {"r": Color("7fc75a"), "s": Color("f0b23c"), "a": Color("c78be0"), "t": Color("ef7a4a")}

var tk: Topfkrieg
var linie := Linie.new()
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
	topf.hide()
	leben.hide()

func start(s: Kern) -> void:
	tk = s
	glaeser.clear()
	super(s)
	frage.text = "Was kommt in deinen Topf?"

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
	var c: Color = SORTE[id[0]]
	var z := tk.zutat(n) if id[0] == "s" else null
	var k := z.kind if z != null else n
	var b := Requisite.Karte.new()
	b.custom_minimum_size = Vector2(262, 372)
	b.focus_mode = Control.FOCUS_NONE
	b.farbe = c.lerp(Requisite.PAPER, 0.72)
	b.bildfarbe = c
	b.bildhoch = 118.0
	if id[0] == "t":
		var ic := Icon.make("kessel", 108)
		ic.position = Vector2(77, 10)
		ic.size = Vector2(108, 108)
		b.add_child(ic)
	else:
		b.szene = Szenen.bild({"r": "t%d", "s": "l%d", "a": "x%d"}[id[0]] % k)
	b.pressed.connect(func() -> void: gewaehlt.emit(id))
	var v := Ui.rows(b, 2)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 134
	v.offset_left = 12
	v.offset_right = -12
	v.offset_bottom = -12
	var band := Requisite.Tafel.new(Vector4(14, 1, 14, 3))
	band.farbe = c
	band.rad = 6.0
	band.wurf = 2.0
	band.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(band)
	Ui.label(band, {"r": "Neue Zutat", "s": "Größere Portion", "a": "Kunststück für " + Sim.T_NAMES[k] if id[0] == "a" else "", "t": "Für den ganzen Topf"}[id[0]], 16, Ui.INK)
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
		Ui.title(h, str(Topfkrieg.stueck(k, z.stufe + 1 if z != null else 1)), 46, Color("2f7a1c"))
		_mitte(Ui.label(v, "hüpfen alle %s Sekunden heraus" % str(snappedf(tk.dauer(k) / 1.75, 0.5)).replace(".", ","), 15, Ui.INK))
	Ui.push(v)
	var satz: String = Topfkrieg.KUNST[k][1] if id[0] == "a" else Topfkrieg.TOPFKARTE[k][1] if id[0] == "t" else Topfkrieg.WAS[k]
	Ui.block(v, satz, 17 if id[0] in ["a", "t"] else 15, Color("5c4c42"), 232)
	if id[0] == "r" and tk.fliegt_raus() != null:
		Ui.block(v, "Dafür fliegt raus: " + Sim.T_NAMES[tk.fliegt_raus().kind], 15, Color("b3261a"), 232)
	for q in b.get_children():
		_durchlassen(q)
	return b

func _schlusssatz() -> String:
	return "%d umgehauen, %d deiner Leute sind dabei geblieben" % [tk.umgehauen, tk.tote]

func _schlussband(h: HBoxContainer) -> void:
	for z in tk.topf:
		var q := Ui.rows(h, -4)
		q.add_child(Icon.make("t%d" % z.kind, 64))
		_mitte(Ui.title(q, "×%d" % Topfkrieg.stueck(z.kind, z.stufe), 24, Ui.INK))

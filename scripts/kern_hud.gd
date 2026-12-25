class_name KernHud
extends CanvasLayer
## Anzeige zum einfachen Kern. Oben: Kessel, welcher Sturm, was als Nächstes kommt. Unten: jede Truppe mit ihrer einen Zahl und der Topf, der sich füllt.
## Grün gehört den Räumern (gegen Massen), Orange den Brechern (gegen Große).

signal gewaehlt(id: String)
signal nochmal
signal tempo
signal ton_an_aus
signal anhalten

const RAEUMT := Color("7fc75a")
const BRICHT := Color("f0913c")
const WAS := {Sim.SKELETT: "Schwingt die Klinge rundherum", Sim.IRRLICHT: "Der Blitz springt weiter und weiter", Sim.MOPS: "Rollt durch alles durch",
	Sim.GOLEM: "Faust von oben", Sim.KRAEHEN: "Halb so stark, hackt doppelt so oft", Sim.KRAKE: "Holt lange aus, haut am härtesten"}

var sim: Kern
var root := Control.new()
var topf: Requisite.Topf
var leben: Label
var titel: Label
var danach: Label
var weg_: Weg
var zahl_um: Label
var unten: HBoxContainer
var xp: Requisite.Rohr
var boss_leiste: Requisite.Rohr
var laden := VBoxContainer.new()
var reihe: HBoxContainer
var frage: Label
var kommt: Label
var karten_da := false
var knoepfe := {}
var tafel: Requisite.Tafel
var balken := Balken.new()
var kaesten := {} # Art -> [Kasten, Schrift]
var gezeigt := 0.0
var t := 0.0

## Der Weg durch den Run: zehn Felder, Mauer und Boss mit eigenem Zeichen
class Weg extends Control:
	var bei := 0
	var teil := 0.0
	func _init() -> void:
		custom_minimum_size = Vector2(400, 30)
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var n := Kern.PLAN.size()
		var b := size.x / n
		for i in n:
			var m := Vector2(b * (i + 0.5), size.y * 0.5)
			if i < n - 1:
				Requisite.strecke(m + Vector2(9, 0), m + Vector2(b - 9, 0), Color(Requisite.INK, 0.5), 2.5)
			var f := Color("8fbf6a") if i < bei else Requisite.GOLD if i == bei else Requisite.SHADE
			var was: int = Kern.PLAN[i][0]
			if was == Kern.STURM_:
				Requisite.punkt(m, 9.0, Requisite.INK)
				Requisite.punkt(m, 6.6, f)
			elif was == Kern.MAUER_:
				for r in 2:
					for s in 2:
						Requisite.form(Requisite.ecken(Rect2(m + Vector2(-14 + s * 14 + (4 if r else -2), -11 + r * 11), Vector2(12, 10))), f if i <= bei else Color("d49a78"), 1.8, i, 0.1)
			else:
				Requisite.form(Requisite.stern(m, 17, 10, 8), f if i <= bei else Requisite.RED.lightened(0.15), 2.2, i, 0.1)
				for x: float in [-4.0, 4.0]:
					Requisite.punkt(m + Vector2(x, -1), 2.4, Requisite.INK)
		Requisite.raus(self)

## Kleine Lebensbalken über den Großen
class Balken extends Control:
	var felder: Array = []
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
	func _draw() -> void:
		for f: Array in felder:
			var r := Rect2(f[0] - Vector2(27, 5), Vector2(54, 10))
			draw_rect(r.grow(2.5), Requisite.INK)
			draw_rect(Rect2(r.position, Vector2(r.size.x * f[1], r.size.y)), KernHud.BRICHT)

func _ready() -> void:
	layer = 10
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Ui.theme()
	add_child(root)
	root.add_child(balken)
	topf = Requisite.Topf.new(118.0)
	topf.position = Vector2(22, 16)
	root.add_child(topf)
	leben = Ui.shadow(Ui.title(root, "", 34), 9)
	leben.position = Vector2(22, 62)
	leben.size.x = 118
	leben.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# oben Mitte
	var mitte := Ui.rows(root, 8)
	mitte.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	mitte.grow_horizontal = Control.GROW_DIRECTION_BOTH
	mitte.offset_top = 16
	var schild := Requisite.Tafel.new(Vector4(26, 4, 26, 8))
	schild.hohl = true
	schild.schnur = 30.0
	mitte.add_child(schild)
	var v := Ui.rows(schild, 2)
	titel = Ui.title(v, "", 27, Ui.INK)
	titel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	weg_ = Weg.new()
	v.add_child(weg_)
	danach = Ui.label(v, "", 17, Color("4a3b32"))
	danach.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_leiste = Requisite.Rohr.new(BRICHT, Vector2(430, 24))
	boss_leiste.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mitte.add_child(boss_leiste)
	# oben rechts
	var rechts := Ui.line(root, 8)
	rechts.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	rechts.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	rechts.offset_right = -22
	rechts.offset_top = 20
	for k: Array in [["tempo", "x1", tempo], ["ton", "Ton", ton_an_aus], ["pause", "II", anhalten]]:
		var s: Signal = k[2]
		knoepfe[k[0]] = Ui.button(rechts, k[1], 18, func() -> void: s.emit())
		knoepfe[k[0]].focus_mode = Control.FOCUS_NONE
	zahl_um = Ui.shadow(Ui.title(root, "", 30), 9)
	zahl_um.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	zahl_um.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	zahl_um.offset_right = -24
	zahl_um.offset_top = 74
	# unten
	var u := Ui.rows(root, 7)
	u.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	u.grow_vertical = Control.GROW_DIRECTION_BEGIN
	u.offset_left = 28
	u.offset_right = -28
	u.offset_bottom = -20
	unten = Ui.line(u, 10)
	unten.alignment = BoxContainer.ALIGNMENT_CENTER
	xp = Requisite.Rohr.new(Requisite.GOLD, Vector2(0, 24))
	xp.kopf = "stern"
	u.add_child(xp)
	# Karten
	laden.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	laden.grow_horizontal = Control.GROW_DIRECTION_BOTH
	laden.grow_vertical = Control.GROW_DIRECTION_BOTH
	laden.offset_top = 24
	laden.offset_bottom = 24
	laden.add_theme_constant_override("separation", 10)
	laden.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(laden)
	frage = Ui.shadow(Ui.title(laden, "Wer wird stärker?", 40), 10)
	frage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kommt = Ui.shadow(Ui.label(laden, "", 21), 8)
	kommt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reihe = Ui.line(laden, 20)
	reihe.alignment = BoxContainer.ALIGNMENT_CENTER
	laden.hide()

func start(s: Kern) -> void:
	sim = s
	karten_da = false
	unten.show()
	laden.hide()
	if tafel != null:
		tafel.queue_free()
		tafel = null
	Ui.clear(unten)
	kaesten.clear()
	gezeigt = sim.umgehauen
	neuer_sturm()

static func farbe(k: int) -> Color:
	return RAEUMT if k in Kern.RAEUMER else BRICHT

func neuer_sturm() -> void:
	titel.text = "%d. %s" % [sim.wave + 1, sim.sturm_name(sim.wave)] if Kern.PLAN[sim.wave][0] == Kern.STURM_ else sim.sturm_name(sim.wave)
	danach.text = _naechstes(sim.wave + 1)
	weg_.bei = sim.wave
	weg_.queue_redraw()
	Requisite.plopp(titel, Vector2(0.8, 1.2), 0.4)

func _naechstes(w: int) -> String:
	if w >= Kern.PLAN.size():
		return "Das ist das Finale"
	match Kern.PLAN[w][0]:
		Kern.MAUER_:
			return "Danach: die Mauer, %d Kleine dicht an dicht" % Kern.PLAN[w][1]
		Kern.BOSS_:
			return "Danach: der Boss, dafür brauchst du Wucht"
	return "Danach: %d Kleine" % Kern.PLAN[w][1] + (", %d Große" % Kern.PLAN[w][2] if Kern.PLAN[w][2] > 0 else "")

func zeig(delta: float, w: KernWelt, tempo_: float, ton_: bool, pause: bool) -> void:
	t += delta
	if int(t * 8.0) != Requisite.bild: # der Takt, in dem alles Gezeichnete neu gezeichnet wird
		Requisite.bild = int(t * 8.0)
		get_tree().call_group(Requisite.LEBT, "queue_redraw")
	topf.lauf(sim.hp / sim.max_hp, delta)
	leben.text = str(ceili(sim.hp / sim.max_hp * 100.0))
	gezeigt = move_toward(gezeigt, sim.umgehauen, delta * maxf(30.0, (sim.umgehauen - gezeigt) * 6.0))
	zahl_um.text = "%d umgehauen" % int(gezeigt)
	xp.value = sim.voll()
	knoepfe.tempo.text = "x%d" % int(tempo_)
	knoepfe.ton.text = "Ton an" if ton_ else "Ton aus"
	knoepfe.pause.text = "Weiter" if pause else "Pause"
	boss_leiste.visible = sim.boss != null
	if sim.boss != null:
		boss_leiste.value = sim.boss.hp / sim.boss.max_hp
		boss_leiste.nachlauf(delta)
	for k in Kern.ARTEN:
		if sim.stufe_[k] > 0:
			_kasten(k)
	balken.felder.clear()
	if not karten_da:
		for e in sim.enemies:
			if e.kind == Sim.KOLOSS and e.air <= 0.0 and e.hp < e.max_hp and w.shows.has(e.id):
				var p := w.cam.unproject_position((w.shows[e.id] as World.Show).feet + Vector3(0, 3.6, 0))
				balken.felder.append([p, clampf(e.hp / e.max_hp, 0.0, 1.0)])
	balken.queue_redraw()

func _kasten(k: int) -> void:
	if not kaesten.has(k):
		var ta := Requisite.Tafel.new(Vector4(9, 3, 15, 4))
		ta.farbe = farbe(k).lerp(Requisite.PAPER, 0.45)
		ta.rad = 9.0
		unten.add_child(ta)
		var h := Ui.line(ta, 7)
		var ic := Icon.make("t%d" % k, 56)
		h.add_child(ic)
		var v := Ui.rows(h, -7)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		var z := Ui.title(v, "", 33, Ui.INK)
		var l := Ui.label(v, "auf einmal" if sim.raeumt(k) else "Wucht", 15, Ui.INK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		z.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		kaesten[k] = [ta, z]
	var text := str(sim.zahl(k))
	if kaesten[k][1].text != text:
		kaesten[k][1].text = text
		if sim.raging(k):
			kaesten[k][0].farbe = farbe(k).lerp(Requisite.GOLD, 0.25)
			kaesten[k][0].kranz = Color(farbe(k).lerp(Color.WHITE, 0.3), 1.0)
		Requisite.plopp(kaesten[k][0], Vector2(0.75, 1.35), 0.5)

# ---------------------------------------------------------------- Karten

func karten_her() -> void:
	karten_da = true
	Ui.clear(reihe)
	var w := sim.wave + (1 if sim.draussen.is_empty() and sim.boss == null else 0)
	kommt.text = _naechstes(sim.wave + 1) if w < Kern.PLAN.size() and Kern.PLAN[sim.wave][0] != Kern.BOSS_ else "Jetzt: der Boss, dafür brauchst du Wucht" if sim.boss != null else _naechstes(sim.wave + 1)
	if sim.karten < 2:
		kommt.text = "Grün haut viele auf einmal um. Orange schafft Große und Bosse."
	unten.hide()
	for i in sim.offer.size():
		var k := _karte(sim.offer[i])
		reihe.add_child(k)
		k.pivot_offset = Vector2(125, 180)
		Requisite.plopp(k, Vector2(0.7, 1.2), 0.35 + 0.08 * i)
	laden.show()

func karten_weg() -> void:
	karten_da = false
	unten.show()
	laden.hide()

func _karte(id: String) -> Requisite.Karte:
	var k := Sim.num(id)
	var st := sim.stufe_[k]
	var rast := st + 1 == Kern.RAST
	var c := farbe(k)
	var b := Requisite.Karte.new()
	b.custom_minimum_size = Vector2(250, 366)
	b.focus_mode = Control.FOCUS_NONE
	b.farbe = c.lerp(Requisite.PAPER, 0.72) if not rast else Color("ffe08a")
	b.bildfarbe = c
	b.bildhoch = 118.0
	b.szene = Szenen.bild(("t%d" if st == 0 else "x%d" if st + 1 >= Kern.RAST else "l%d") % k)
	b.pressed.connect(func() -> void: gewaehlt.emit(id))
	var v := Ui.rows(b, 1)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 134
	v.offset_left = 12
	v.offset_right = -12
	v.offset_bottom = -10
	var band := Requisite.Tafel.new(Vector4(14, 1, 14, 3))
	band.farbe = c
	band.rad = 6.0
	band.wurf = 2.0
	band.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(band)
	Ui.label(band, "Räumer: gegen Massen" if sim.raeumt(k) else "Brecher: gegen Große", 16, Ui.INK)
	_mitte(Ui.title(v, Sim.T_NAMES[k], 31, Ui.INK))
	var h := Ui.line(v, 8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	if st > 0:
		var alt := Ui.title(h, str(sim.zahl(k)), 36, Color("7a675c"))
		alt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pf := Kartenblatt.Pfeil.new(20.0)
		pf.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(pf)
	Ui.title(h, str(sim.zahl(k, st + 1)), 56, Color("2f7a1c") if sim.raeumt(k) else Color("b8481a"))
	_mitte(Ui.label(v, "auf einmal umhauen" if sim.raeumt(k) else "Wucht je Schlag", 18, Ui.INK))
	Ui.push(v)
	var satz := Ui.block(v, "RASTET AUS!" if rast else "Neu dabei. " + WAS[k] if st == 0 else WAS[k], 25 if rast else 15, Color("b3261a") if rast else Color("5c4c42"), 220)
	if rast:
		satz.add_theme_font_override("font", Ui.LOBSTER)
	for q in b.get_children():
		_durchlassen(q)
	return b

func _durchlassen(c: Node) -> void:
	if c is Control:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for q in c.get_children():
		_durchlassen(q)

func _mitte(l: Label) -> void:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

# ---------------------------------------------------------------- Ende

func schluss() -> void:
	tafel = Requisite.Tafel.new(Vector4(40, 22, 40, 26))
	tafel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	tafel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tafel.grow_vertical = Control.GROW_DIRECTION_BOTH
	tafel.zier = Color("c9a45a")
	tafel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(tafel)
	var v := Ui.rows(tafel, 10)
	_mitte(Ui.title(v, "Alle weggefegt!" if sim.won else "Umgekippt", 48, Ui.INK))
	if not sim.won:
		_mitte(Ui.label(v, "%s, %d von %d" % [sim.sturm_name(sim.wave), sim.wave + 1, Kern.PLAN.size()], 20, Ui.INK))
	_mitte(Ui.title(v, "%d umgehauen, bis zu %d mit einem Schlag" % [sim.umgehauen, sim.bester], 26, Color("2f7a1c")))
	var h := Ui.line(v, 14)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for k in Kern.ARTEN:
		if sim.stufe_[k] > 0:
			var q := Ui.rows(h, -4)
			q.add_child(Icon.make("t%d" % k, 64))
			_mitte(Ui.title(q, str(sim.zahl(k)), 26, Ui.INK))
	if sim.tipp() != "":
		Ui.block(v, sim.tipp(), 20, Ui.INK, 520)
	var b := Ui.button(v, "Noch einmal", 24, func() -> void: nochmal.emit())
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	Requisite.plopp(tafel, Vector2(0.8, 1.1), 0.5)

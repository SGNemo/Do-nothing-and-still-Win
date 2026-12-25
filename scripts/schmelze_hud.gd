class_name SchmelzeHud
extends KernHud
## Anzeige zum Verschmelzen. Unten steht, wer dabei ist, mit seiner Zahl, und was gerade kocht. Papier: 1er, Grün: 2er, Gold: 3er.

const STUFE: Array[Color] = [Color("d8c7a4"), Color("7fc75a"), Color("ffc93a")]
const SCHLAG: Array[String] = ["Stampfer", "Kettenblitz", "Durchmarsch", "Feuerstoß", "Rundumschlag", "Hochwurf", "Strahlenkranz"]

var sm: Schmelze
var topfkasten: Requisite.Tafel
var garzeit: Requisite.Rohr

## Zwei übereinander, so wie der Superstar aussieht
class Paar extends Control:
	func _init(kind: int, zwei: int, g: float) -> void:
		custom_minimum_size = Vector2(g, g)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = MOUSE_FILTER_IGNORE
		for i in 2:
			var ic := Icon.make(Icon.of(kind if i == 0 else zwei), g * (0.72 if i == 0 else 0.52))
			ic.position = Vector2(g * 0.14, g * 0.3) if i == 0 else Vector2(g * 0.24, -g * 0.02)
			ic.size = ic.custom_minimum_size
			add_child(ic)

static func bild(kind: int, zwei: int, g: float) -> Control:
	return Icon.make(Icon.of(kind), g) if zwei < 0 else Paar.new(kind, zwei, g)

func _ready() -> void: # die Bande steht links, damit unten der Blick auf den Kampf frei bleibt
	super()
	unten.queue_free()
	unten = VBoxContainer.new()
	unten.position = Vector2(26, 156)
	unten.add_theme_constant_override("separation", 20)
	unten.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(unten)

func start(s: Kern) -> void:
	sm = s
	topfkasten = null
	super(s)
	frage.text = "Was kommt in den Kessel?"

func _naechstes(w: int) -> String:
	if w >= Kern.PLAN.size():
		return "Das ist das Finale"
	var p: Array = Kern.PLAN[w]
	match p[0]:
		Kern.MAUER_:
			return "Danach: die Mauer, %d Kleine dicht an dicht" % p[1]
		Kern.BOSS_:
			return "Danach: der Boss"
	return "Danach: %d Kleine" % p[1] + (", %d Große" % p[2] if p[2] > 0 else "")

func zeig(delta: float, w: KernWelt, tempo_: float, ton_: bool, pause: bool) -> void:
	super(delta, w, tempo_, ton_, pause)
	for id: int in kaesten.keys():
		if sm.held(id) == null:
			kaesten[id][0].queue_free()
			kaesten.erase(id)
	for h in sm.band:
		_held(h)
	if sm.topf.is_empty():
		if topfkasten != null:
			topfkasten.queue_free()
			topfkasten = null
		return
	if topfkasten == null:
		topfkasten = Requisite.Tafel.new(Vector4(9, 3, 13, 4))
		topfkasten.farbe = Color("c9b8e8")
		topfkasten.rad = 9.0
		topfkasten.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		unten.add_child(topfkasten)
		var h := Ui.line(topfkasten, 5)
		h.add_child(Icon.make("kessel", 40))
		var v := Ui.rows(h, 2)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		var z := Ui.line(v, 2)
		z.add_child(Icon.make(Icon.of(sm.topf.ka), 38))
		z.add_child(Icon.make(Icon.of(sm.topf.kb), 38))
		garzeit = Requisite.Rohr.new(Requisite.RED.lightened(0.15), Vector2(84, 13))
		v.add_child(garzeit)
		Requisite.plopp(topfkasten, Vector2(0.75, 1.35), 0.5)
	garzeit.value = sm.topf.t / sm.topf.dauer

func _held(h: Schmelze.Held) -> void:
	var id := h.u.id
	if not kaesten.has(id):
		var ta := Requisite.Tafel.new(Vector4(9, 3, 15, 4))
		ta.farbe = STUFE[h.rang()].lerp(Requisite.PAPER, 0.35)
		ta.rad = 9.0
		if h.rang() == 2:
			ta.kranz = Color(STUFE[2].lerp(Color.WHITE, 0.3), 1.0)
		ta.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		unten.add_child(ta)
		var z := Ui.line(ta, 7)
		z.add_child(bild(h.kind, h.zwei, 50 + 12 * h.rang()))
		var l := Ui.title(z, "", 26 + 7 * h.rang(), Ui.INK)
		kaesten[id] = [ta, l]
	var text := str(roundi(h.zahl))
	if kaesten[id][1].text != text:
		kaesten[id][1].text = text
		Requisite.plopp(kaesten[id][0], Vector2(0.75, 1.35), 0.5)

# ---------------------------------------------------------------- Karten

func _kartenzeile() -> String:
	if sm.offer.any(func(id: String) -> bool: return id[0] == "z"):
		return "Zwei Verschmolzene noch einmal in den Kessel: Das wird ein Superstar."
	if sm.offer.any(func(id: String) -> bool: return id[0] == "m") and sm.fusionen == 0:
		return "Die zwei vertragen sich. Verschmolzen sind sie viel stärker."
	if sim.karten < 3:
		return "Einzeln sind sie schwach. Such zwei, die sich vertragen."
	if sim.boss != null:
		return "Jetzt: der Boss"
	return _naechstes(sim.wave + 1)

func _karte(id: String) -> Requisite.Karte:
	var d := sm.karte(id)
	var st := 2 if d.zwei >= 0 else 1 if d.kind >= Sim.KNOCHEN else 0
	var c := STUFE[st]
	var kocht := id[0] in ["m", "z"]
	var b := Requisite.Karte.new()
	b.custom_minimum_size = Vector2(250, 366)
	b.focus_mode = Control.FOCUS_NONE
	b.farbe = c.lerp(Requisite.PAPER, 0.7) if st < 2 else Color("ffe08a")
	b.bildfarbe = c.lerp(Requisite.PAPER, 0.25) if st == 0 else c
	b.bildhoch = 118.0
	if st < 2:
		b.szene = Szenen.bild(("f%d" % (d.kind - Sim.KNOCHEN)) if st == 1 else ("t%d" if id[0] == "n" else "l%d") % d.kind)
	else:
		var pa := Paar.new(d.kind, d.zwei, 124)
		pa.position = Vector2(63, 6)
		b.add_child(pa)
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
	Ui.label(band, "Superstar!" if id[0] == "z" else "Verschmelzen" if id[0] == "m" else "Neu dabei" if id[0] == "n" else "Eine Portion mehr", 16, Ui.INK)
	var na := _mitte_(Ui.title(v, Schmelze.name_von(d.kind, d.zwei), 29, Ui.INK))
	Requisite.passend(na, 29, 222)
	var h := Ui.line(v, 7)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	if kocht:
		h.add_child(Icon.make(Icon.of(d.ka), 44))
		_mitte_(Ui.title(h, "+", 28, Ui.INK))
		h.add_child(Icon.make(Icon.of(d.kb), 44))
	elif id[0] == "s":
		_mitte_(Ui.title(h, str(roundi(d.vorher)), 34, Color("7a675c")))
	if id[0] != "n":
		var pf := Kartenblatt.Pfeil.new(18.0)
		pf.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(pf)
	Ui.title(h, str(roundi(d.nachher)), 50, Color("2f7a1c"))
	_mitte_(Ui.label(v, "auf einmal umhauen", 16, Ui.INK))
	Ui.push(v)
	if id[0] == "n":
		var z := Ui.line(v, 4)
		z.alignment = BoxContainer.ALIGNMENT_CENTER
		_mitte_(Ui.label(z, "verträgt sich mit", 14, Color("5c4c42")))
		for p: Array in Schmelze.passt(d.kind):
			var ic := Icon.make(Icon.of(p[0]), 40)
			if sm.einer(p[0]) == null:
				ic.modulate.a = 0.45
			z.add_child(ic)
	else:
		var art: String = SCHLAG[Schmelze.ART[d.kind]]
		var was := "Erst %s, dann %s." % [art, SCHLAG[Schmelze.ART[d.zwei]]] if d.zwei >= 0 else art + "."
		if kocht:
			was += "\nKocht %d Sekunden, solange fehlen beide." % roundi(d.dauer / 1.75)
		else:
			was += "\nPortion %d von %d" % [d.a.gegessen + 1, maxi(d.a.gegessen + 1, Schmelze.SATT[st])]
		Ui.block(v, was, 14, Color("5c4c42"), 226)
	for q in b.get_children():
		_durchlassen(q)
	return b

func _mitte_(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func _schlussband(h: HBoxContainer) -> void:
	for q in sm.band:
		if q.rang() > 0:
			var r := Ui.rows(h, -4)
			r.add_child(bild(q.kind, q.zwei, 84))
			_mitte_(Ui.label(r, Schmelze.name_von(q.kind, q.zwei), 16, Ui.INK))
			_mitte_(Ui.title(r, str(roundi(q.zahl)), 26, Ui.INK))

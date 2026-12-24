class_name Rueckblick
## Die letzten Runs zum Nachschlagen: Kessel, Truppen, wie es ausging. Zweiter Reiter der Tafel „Merkzettel“ im Kino.
## Ein Eintrag entsteht in Save.lauf_von. Der Weg durch den Run (`Weg`) und die Balken (`balken`) stehen auch auf der Schlusstafel.
## Gezeigt wird nur, was der Spieler in seinen eigenen Runs erlebt hat.

const GRUEN := Color("3f7a22")
const ROT := Color("b0301c")
const BRAUN := Color("9a5a10")

static var wahl := 0 # dieser Run ist aufgeschlagen

# ---------------------------------------------------------------- Gemeinsames mit der Schlusstafel

## Bild eines Gegners außerhalb des Kampfs
static func feind_bild(welt: String, kind: int) -> String:
	if kind == Sim.NEST:
		return "#orte/ort-nest"
	var liste: Array = {"western": WesternWelt.FOE, "krimi": KrimiWelt.FOE}.get(welt, World.ENEMY)
	return "#figuren/" + (liste[kind] if kind < liste.size() and liste[kind] != "" else World.ENEMY[kind])

## Bosse einer Welt in der Reihenfolge, in der sie kommen
static func bosse(welt: String) -> Array:
	return {"western": Ui.BOSS_PIC.slice(3, 6), "krimi": [Ui.BOSS_PIC[7], Ui.BOSS_PIC[8], Ui.BOSS_PIC[6]]}.get(welt, Ui.BOSS_PIC.slice(0, 3))

## Woher der Schaden kam, das Stärkste zuerst: [Kürzel, Prozent]. Kürzel: w Winzlinge, t0 bis t11, f… Mischungen, u Fundstücke
static func anteile(sim: Sim) -> Array:
	var sum := 0.001
	for d in sim.dealt:
		sum += d
	var out: Array = []
	for i in sim.dealt.size():
		var p := roundi(100.0 * sim.dealt[i] / sum)
		if p > 0:
			var id := "w" if i == Sim.SRC_KESSEL else "u" if i == Sim.SRC_FUND else "t%d" % (i - 1)
			if i == Sim.SRC_MIX:
				id = "f%d" % sim.mixes[0] if sim.mixes.size() == 1 else "f"
			out.append([id, p])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return out

static func quelle_bild(id: String) -> String:
	return "#figuren/diener-1-winzling" if id == "w" else "kiste" if id == "u" else "@z-ruhm" if id == "f" else id

static func quelle_name(id: String) -> String:
	if id.length() == 1:
		return {"w": "Winzlinge", "u": "Fundstücke"}.get(id, "Mischungen")
	return Sim.T_NAMES[Sim.num(id) + (Sim.KNOCHEN if id[0] == "f" else 0)]

## Eine Zeile je Quelle: Bild, Name, Balken, Prozent. Der stärkste Balken ist voll.
static func balken(p: Node, liste: Array, breit: float, hoch := 38.0, ab: Ablauf = null, wann := 0.0) -> void:
	for i in liste.size():
		var id: String = liste[i][0]
		var h := Ui.line(p, 8)
		var ic := Icon.make(quelle_bild(id), hoch)
		h.add_child(ic)
		if id[0] == "t":
			Erklaerung.an(ic, erklaert.bind(id))
		var v := Ui.rows(h, 1)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var oben := Ui.line(v)
		var n := Ui.label(oben, quelle_name(id), 16, Ui.INK)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var zahl := Ui.label(oben, "%d %%" % liste[i][1], 16, Ui.INK)
		var b := Balken.new()
		b.voll = float(liste[i][1]) / maxf(1.0, float(liste[0][1]))
		b.farbe = Color("e0912a") if i == 0 else Color("d3b27a")
		b.custom_minimum_size = Vector2(breit - hoch - 8.0, 11)
		v.add_child(b)
		if ab != null: # einer nach dem anderen, die Zahl läuft mit
			ab.plopp(ic, wann + i * 0.11)
			ab.dauert(wann + i * 0.11, 0.42, func(x: float) -> void: b.jetzt = Ablauf.weich(x))
			ab.zaehle(zahl, wann + i * 0.11, 0.42, float(liste[i][1]), func(x: int) -> String: return "%d %%" % x)

## Truppen und besondere Karten eines Builds in Reihen
static func build(p: Node, karten: Array, werte: Array, breit: float, gross := 46.0) -> void:
	var arten := _reihe(p, breit)
	var rest := _reihe(p, breit)
	for id: String in karten:
		var art := id[0] == "t"
		var ic := Icon.make(id, gross if art else gross * 0.86)
		Erklaerung.an(ic, erklaert.bind(id))
		(arten if art else rest).add_child(ic)
	for s in 4:
		if int(werte[s]) > 0:
			var h := Ui.line(rest, 2)
			Erklaerung.an(h, Erklaerung.wert.bind(null, s))
			h.add_child(Icon.make("s%d" % s, 24))
			Ui.label(h, str(int(werte[s])), 17, Ui.INK).size_flags_vertical = Control.SIZE_SHRINK_CENTER

## Zettel unter der Maus für eine Truppe oder eine besondere Karte, auch lange nach dem Run
static func erklaert(id: String) -> Dictionary:
	if id[0] == "t":
		return Erklaerung.truppe(null, Sim.num(id))
	var k: Array = {"g": Karten.GEWUERZE, "p": Karten.HANDEL, "m": Karten.MEISTER}[id[0]][Sim.num(id)]
	var z := [Erklaerung.zeile(_tr(k[1]).replace("%s", _tr("Truppe")))]
	if k.size() > 2:
		z.append(Erklaerung.zeile(k[2], "", "schlecht"))
	return Erklaerung.zettel(k[0], z, id, Erklaerung.SORTE[id[0]][0], Icon.farbe(id))

static func _reihe(p: Node, breit: float) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.alignment = FlowContainer.ALIGNMENT_CENTER
	f.custom_minimum_size.x = breit
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(f)
	return f

static func _tr(s: String) -> String:
	return TranslationServer.translate(s)

## Gezeichneter Balken
class Balken extends Control:
	var voll := 1.0
	var vorher := 0.0 # so weit war er schon, der Zuwachs ist heller
	var farbe := Color("e0912a")
	var jetzt := 1.0:
		set(x):
			jetzt = x
			queue_redraw()
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		Requisite.form(Requisite.eckig(r, size.y * 0.35), Color("dccba4"), 2.0, 1, 0.0)
		for teil: Array in [[lerpf(vorher, voll, jetzt), farbe], [vorher, farbe.darkened(0.3)]]:
			var w: float = (size.x - 4.0) * teil[0]
			if w > size.y:
				Requisite.form(Requisite.eckig(Rect2(2, 2, w, size.y - 4.0), size.y * 0.2), teil[1], 0.0, 2, 0.0)
		Requisite.raus(self)

## Der ganze Run als Strecke: eine Kerbe je Welle, die Bosse als Haltestellen, der Kessel steht, wo es zu Ende war.
class Weg extends Control:
	const DUNKEL := Color(0.32, 0.28, 0.32)
	var welle := 1
	var laenge := 21
	var besiegt := 0
	var rekord := 0 # Fähnchen, 0: keins
	var bilder: Array = []
	var topf: Icon
	var halte: Array[Icon] = [] # die Bosse
	var kaputt := false
	var ab: Ablauf
	var bis := 0.0:
		set(x):
			bis = x
			_stellen()
	func _init(lauf: Dictionary, breit: float, beste := 0) -> void:
		welle = int(lauf.welle)
		laenge = maxi(1, int(lauf.wellen))
		besiegt = int(lauf.bosse)
		rekord = beste
		bilder = Rueckblick.bosse(lauf.welt)
		if lauf.welt == "krimi" and laenge < 21: # Runs vor 0.30: neun Wellen, ein Boss
			bilder = Ui.BOSS_PIC.slice(6, 7)
		custom_minimum_size = Vector2(breit, 62)
		mouse_filter = MOUSE_FILTER_IGNORE
		for i in bilder.size():
			var ic := Icon.make(bilder[i], 44)
			ic.size = Vector2(44, 44)
			ic.pivot_offset = Vector2(22, 22)
			ic.position = Vector2(_x(_bosswelle(i)) - 22.0, 14)
			ic.disc = Color("a3978a")
			ic.modulate = DUNKEL
			add_child(ic)
			halte.append(ic)
			if i < besiegt:
				var haken := Icon.make("@z-haken", 24)
				haken.size = Vector2(24, 24)
				haken.position = Vector2(26, 24)
				ic.add_child(haken)
		topf = Icon.make("@topf-" + lauf.topf, 42)
		topf.size = Vector2(42, 42)
		topf.pivot_offset = Vector2(21, 38)
		kaputt = int(lauf.ende) == Save.ZERBROCHEN
		add_child(topf)
		bis = 1.0
	func _bosswelle(i: int) -> int:
		return laenge * (i + 1) / bilder.size()
	func _x(w: float) -> float:
		return 20.0 + (custom_minimum_size.x - 48.0) * clampf(w / laenge, 0.0, 1.0)
	func _stellen() -> void:
		var x := _x(minf(welle, laenge)) * bis + 20.0 * (1.0 - bis)
		if topf != null:
			topf.position = Vector2(x - 21.0 - (38.0 if _am_boss() else 0.0), 2)
			if ab == null or ab.still or bis < 1.0:
				topf.rotation = 0.4 if kaputt and bis >= 1.0 else 0.0
			elif kaputt: # angekommen und umgefallen
				topf.create_tween().tween_property(topf, "rotation", 0.4, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		for i in halte.size(): # wer unterwegs besiegt wurde, bekommt im Vorbeifahren seinen Haken
			var ic := halte[i]
			if ic.modulate == Color.WHITE and bis > 0.0:
				continue
			var da := i <= besiegt and welle >= _bosswelle(i) and x >= _x(_bosswelle(i)) - 0.5
			ic.modulate = Color.WHITE if da else DUNKEL
			ic.disc = Color("f0c24a") if da and i < besiegt else Color("a3978a")
			ic.queue_redraw()
			if ic.get_child_count() > 0:
				ic.get_child(0).visible = da
			if da and ab != null and not ab.still:
				Requisite.plopp(ic, Vector2(1.5, 0.6), 0.45)
				if i < besiegt:
					ab.jetzt_knall(ic, 26.0)
		queue_redraw()
	func _am_boss() -> bool:
		for i in bilder.size():
			if absi(mini(welle, laenge) - _bosswelle(i)) < 1:
				return true
		return false
	## Fährt los und gibt zurück, wann er ankommt. `mit` bekommt unterwegs die Welle, an der er gerade steht.
	func fahre(a: Ablauf, wann: float, mit := Callable()) -> float:
		ab = a
		var lang := clampf(0.35 + 0.025 * welle, 0.45, 0.85)
		ab.dauert(wann, lang, func(x: float) -> void:
			bis = 1.0 if x >= 1.0 else 1.0 - (1.0 - x) * (1.0 - x)
			if mit.is_valid():
				mit.call(maxi(1, roundi(welle * bis))))
		return wann + lang
	func _draw() -> void:
		var y := 40.0
		var a := _x(0.0)
		var b := _x(laenge)
		Requisite.form(Requisite.eckig(Rect2(a - 6, y - 7, b - a + 12, 14), 5.0), Color("6b5a5a"), 3.0, 1, 0.0)
		var x := _x(minf(welle, laenge)) * bis + a * (1.0 - bis)
		if x - a > 12.0:
			Requisite.form(Requisite.eckig(Rect2(a - 4, y - 5, x - a + 4, 10), 3.0), Ui.GOLD, 0.0, 2, 0.12)
		for w in range(1, laenge):
			Requisite.strecke(Vector2(_x(w), y - 5), Vector2(_x(w), y + 5), Color(Ui.INK, 0.45), 1.6)
		if rekord > 0 and rekord <= laenge: # so weit ging es bisher höchstens
			var r := Vector2(_x(rekord), y)
			Requisite.strecke(r + Vector2(0, 8), r + Vector2(0, -34), Ui.INK, 3.0)
			Requisite.form(PackedVector2Array([r + Vector2(0, -36), r + Vector2(22, -29), r + Vector2(0, -21)]), Ui.RED, 2.4, 3)
		Requisite.raus(self)

# ---------------------------------------------------------------- Seite im Kino

static func ausgang(l: Dictionary) -> String:
	match int(l.ende):
		Save.SIEG:
			return _tr("Gewonnen")
		Save.AUFGEHOERT:
			return _tr("Aufgehört in Welle %d") % int(l.welle)
	return _tr("Bis Welle %d") % int(l.welle)

static func _farbe(l: Dictionary) -> Color:
	return GRUEN if int(l.ende) == Save.SIEG else BRAUN if int(l.ende) == Save.AUFGEHOERT else ROT

## Links die Runs, der neueste oben, rechts der aufgeschlagene
static func seite(kino: Kino, p: Node) -> void:
	var laeufe: Array = kino.save.data.laeufe
	if kino.falling:
		wahl = 0
	wahl = clampi(wahl, 0, maxi(0, laeufe.size() - 1))
	if laeufe.is_empty():
		Ui.push(p)
		Ui.block(p, "Hier stehen bald deine letzten Runs.", 24, Ui.PAPER)
		Ui.push(p)
		return
	var h := Ui.line(p, 16)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var links := Ui.rows(h, 7)
	links.custom_minimum_size.x = 442
	links.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for i in laeufe.size():
		_zeile(kino, links, laeufe[i], i)
	Ui.push(links)
	var z: Dictionary = kino.save.data.zahlen
	Ui.block(links, _tr("%d Runs, %d gewonnen, beste Welle %d") % [int(z.runs), int(z.siege) + int(z.siege_krimi), int(z.welle)], 16, Ui.PAPER, 430)
	_blatt(kino, h, laeufe[wahl])

static func _zeile(kino: Kino, p: Node, l: Dictionary, i: int) -> void:
	var b := Button.new()
	b.custom_minimum_size = Vector2(442, 58)
	Ui.paint(b, Ui.GOLD if i == wahl else Ui.PAPER, Color("fff3cf"), 8)
	Feder.an(b, 0.012)
	b.pressed.connect(func() -> void:
		wahl = i
		kino.show_panel("zettel", kino.tab))
	p.add_child(b)
	kino._pop(b, i)
	var h := Ui.line(b, 10)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 12
	h.offset_right = -14
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(Icon.make("@topf-" + l.topf, 46))
	var v := Ui.rows(h, -4)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Requisite.passend(Ui.title(v, ausgang(l), 22, _farbe(l).darkened(0.1)), 22, 148)
	Ui.label(v, Meta.WORLDS[Meta.world_index(l.welt)].genre, 14, Color("5c4a42"))
	for id: String in l.karten.filter(func(x: String) -> bool: return x[0] == "t").slice(0, 4):
		h.add_child(Icon.make(id, 40))

static func _blatt(kino: Kino, p: Node, l: Dictionary) -> void:
	const BREIT := 604.0
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", Ui.box(Ui.PAPER, Ui.INK, 10, 16))
	p.add_child(pc)
	var v := Ui.rows(pc, 7)
	var kopf := Ui.line(v, 12)
	Requisite.passend(Ui.title(kopf, ausgang(l), 32, _farbe(l)), 32, 330)
	Ui.push(kopf)
	kopf.add_child(Icon.make("@z-ruhm", 30))
	Ui.title(kopf, "+%d" % int(l.ruhm), 26, BRAUN).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var film: Dictionary = Meta.WORLDS[Meta.world_index(l.welt)]
	var zeile: Array[String] = [_tr(film.name), _tr(Meta.POTS[Meta.pot_index(l.topf)].name)]
	if int(l.stufe) > 0:
		zeile.append(_tr(Meta.STUFEN[int(l.stufe)].name))
	zeile.append(_tr("%s Minuten") % Hud.clock(float(l.zeit)))
	Ui.block(v, ", ".join(zeile), 15, Ui.PAPER_DIM, BREIT, false)
	var weg := Weg.new(l, BREIT)
	v.add_child(weg)
	if l.von != "":
		var g := Ui.line(v, 8)
		g.alignment = BoxContainer.ALIGNMENT_CENTER
		g.add_child(Icon.make(feind_bild(l.welt, int(l.kind)), 42))
		Ui.label(g, _tr("Zerstört von: %s") % _tr(l.von), 17, Ui.INK).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var unten := Ui.line(v, 18)
	unten.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var a := Ui.rows(unten, 6)
	Ui.title(a, "Dein Build", 23, BRAUN)
	if l.karten.is_empty():
		Ui.block(a, "Nichts genommen, was man sich merken könnte.", 16, Ui.PAPER_DIM, 290)
	else:
		build(a, l.karten, l.werte, 290.0, 50.0)
	Ui.push(a)
	if not l.karten.is_empty():
		merk_knopf(a, kino.save.steht_drauf(l.karten), kino.save.fliegt_raus(), func() -> void:
			kino.save.merken({"karten": l.karten.duplicate(), "werte": l.werte.duplicate(), "welle": int(l.welle), "sieg": int(l.ende) == Save.SIEG}))
	var c := Ui.rows(unten, 5)
	Ui.title(c, "Das hat gewirkt", 23, BRAUN)
	balken(c, l.anteile.slice(0, 5), 292.0, 34.0)

## „Build merken“. Sagt dazu, welcher Zettel dafür geht, wenn alle drei Plätze belegt sind.
static func merk_knopf(p: Node, drauf: bool, raus: String, tu: Callable) -> void:
	var b := Ui.button(p, "Steht auf dem Merkzettel" if drauf else "Build merken", 19, tu)
	b.disabled = drauf
	Ui.paint(b, Color("cfe3a0"), Color("e4f3bd"))
	var klein := Ui.block(p, "" if drauf else _tr("Ersetzt: %s") % raus if raus != "" else "Liegt dann im nächsten Run öfter aus.", 13, Ui.PAPER_DIM, 280)
	b.pressed.connect(func() -> void:
		b.disabled = true
		b.text = "Gemerkt!"
		klein.text = "Gilt im nächsten Run"
		Kulisse.Knall.bei(b, b.size * 0.5, 40.0))

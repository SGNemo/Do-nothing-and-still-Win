class_name MeinRun
extends PanelContainer
## „Mein Run“ in der Pause: links alles, was der Kessel gerade dabeihat, rechts groß erklärt, worauf man zeigt.
## Die Texte kommen aus erklaerung.gd. Zusammenspiele stehen nur da, wenn sie schon im Rezeptbuch sind.
## Neues Stück: in _init mit _stueck(reihe, id, breite, zettel) anlegen, mehr braucht es nicht.

const BREIT := 1190.0
const RECHTS := 410.0
const KOPF := 122.0 # Spalte mit den Überschriften
const PLATZ := 4 # Truppen je Reihe

static var zuletzt := "" # dieses Stück war aufgeschlagen, bleibt beim Umstellen der Schrift stehen

var sim: Sim
var hud: Hud
var erster: Control # hier beginnt die Tastatur
var links: VBoxContainer
var blatt := PanelContainer.new()
var stuecke := {} # Kürzel: [Knopf, Farbe, Zettel]
var offen := ""

func _init(s: Sim, h: Hud, zurueck: Callable) -> void:
	sim = s
	hud = h
	var st := Ui.box(Ui.PAPER, Ui.INK, 14, 22)
	st.zier = 1
	st.zier_farbe = Color(Ui.INK, 0.25)
	st.dick = 5.0
	st.wurf = Vector2(7, 9)
	add_theme_stylebox_override("panel", st)
	custom_minimum_size.x = BREIT
	var v := Ui.rows(self, 12)
	Pause.kopf(v, "Mein Run", zurueck)
	var zwei := Ui.line(v, 20)
	links = Ui.rows(zwei, 12)
	links.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	blatt.custom_minimum_size = Vector2(RECHTS, 470)
	zwei.add_child(blatt)
	_truppen()
	if hud.einstieg.zeigt("combo"):
		_geschmack()
	if hud.einstieg.zeigt("zeichen"):
		_werte()
	_karten()
	if hud.einstieg.zeigt("wellen"):
		_wellen()
	erster = stuecke[zuletzt if stuecke.has(zuletzt) else stuecke.keys()[0]][0]

func _ready() -> void:
	zeig(zuletzt if stuecke.has(zuletzt) else stuecke.keys()[0], false)

# ---------------------------------------------------------------- Links

func _reihe(titel: String) -> HFlowContainer:
	var h := Ui.line(links, 10)
	var l := Ui.title(h, titel, 23, Ui.INK)
	l.custom_minimum_size.x = KOPF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var f := HFlowContainer.new()
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for wie: String in ["h_separation", "v_separation"]:
		f.add_theme_constant_override(wie, 7)
	h.add_child(f)
	return f

## Ein Stück zum Anwählen. Zurück kommt die Zeile, in die Bild und Zahl gehören.
func _stueck(p: Node, id: String, masse: Vector2, farbe: Color, was: Callable) -> HBoxContainer:
	var b := Ui.button(p, "", 18, func() -> void: zeig(id))
	b.custom_minimum_size = masse
	b.mouse_entered.connect(func() -> void: zeig(id)) # die Tastatur meldet sich genauso
	stuecke[id] = [b, farbe, was]
	_faerben(id, false)
	var h := Ui.line(b, 5)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return h

func _faerben(id: String, an: bool) -> void:
	Ui.paint(stuecke[id][0], Ui.GOLD if an else stuecke[id][1], Ui.GOLD)

func _truppen() -> void:
	var f := _reihe("Truppen")
	var eng := sim.kinds() > PLATZ * 2
	for k in Sim.ALL_KINDS:
		if sim.count[k] == 0:
			continue
		var wild := k >= Sim.KINDS or sim.raging(k)
		var h := _stueck(f, "t%d" % k, Vector2(112 if eng else 124, 74), Color("ffd9a0") if wild else Color("fffaf0"), func() -> Dictionary: return Erklaerung.truppe(sim, k, hud.einstieg.save))
		h.add_child(Icon.make(Icon.of(k), 58))
		if k < Sim.KINDS:
			var v := Ui.rows(h, -2)
			v.alignment = BoxContainer.ALIGNMENT_CENTER
			Ui.title(v, "x%d" % sim.bodies(k, sim.count[k]), 25, Ui.INK)
			v.add_child(Requisite.Sterne.new(sim.level[k], Sim.MAX_LEVEL, 13.0))
	for i in maxi(0, sim.max_kinds() - sim.kinds()): # freie Plätze
		var leer := Requisite.Filmbild.new()
		leer.leer = true
		leer.custom_minimum_size = Vector2(56, 74)
		f.add_child(leer)

func _geschmack() -> void:
	var order := range(Geschmack.ANZAHL).filter(func(g: int) -> bool: return sim.aroma[g] > 0)
	order.sort_custom(func(a: int, b: int) -> bool: return sim.aroma[a] > sim.aroma[b] or sim.aroma[a] == sim.aroma[b] and a < b)
	if order.is_empty():
		return
	var f := _reihe("Geschmack")
	for g: int in order:
		var h := _stueck(f, "a%d" % g, Vector2(90, 44), Color("fffaf0"), func() -> Dictionary: return Erklaerung.geschmack(g, sim.aroma[g], sim))
		h.add_child(Requisite.Combo.new(g, sim.aroma[g], 0, 27.0))

func _werte() -> void:
	var f := _reihe("Werte")
	for i in 4:
		var h := _stueck(f, "s%d" % i, Vector2(90, 44), Color("fffaf0"), func() -> Dictionary: return Erklaerung.wert(sim, i))
		h.add_child(Icon.make("s%d" % i, 27))
		Ui.title(h, str(sim.stat[i]), 24, Ui.INK)

## Der Kessel, besondere Karten und Fundstücke
func _karten() -> void:
	var f := _reihe("Dabei")
	var alles: Array[String] = ["kessel"]
	for x in sim.finds:
		alles.append("u%d" % x)
	alles.append_array(Karten.alle().filter(sim.hat_karte))
	var g := 52.0 if alles.size() <= 22 else 42.0
	for id in alles:
		var was := _kessel if id == "kessel" else func() -> Dictionary: return besitz(sim, id)
		_stueck(f, id, Vector2(g, g), Color("fffaf0"), was).add_child(Icon.make("@topf-" + Meta.POTS[sim.pot].id if id == "kessel" else id, g - 12.0))

func _wellen() -> void:
	var f := _reihe("Kommt")
	for w in range(sim.wave, mini(sim.wave + 5, sim.wave_kinds.size())):
		var q := sim.fragen[w]
		var boss := w == sim.boss_wave()
		var h := _stueck(f, "w%d" % w, Vector2(98 if boss and q >= 0 else 76, 52), Color("cdee9a") if w == sim.wave else Color("fffaf0"), func() -> Dictionary: return Erklaerung.welle(sim, w))
		if boss:
			h.add_child(Icon.make(Ui.BOSS_PIC[Programm.boss_bild(sim, sim.wave_kinds[w] - Sim.W_BOSS1)], 40))
		elif q < 0:
			h.add_child(Icon.make(Programm._ohne(sim.wave_kinds[w]), 30))
		if q >= 0:
			h.add_child(Icon.make("q%d" % q, 40))
		if boss:
			break

# ---------------------------------------------------------------- Inhalte, die es so noch nicht gibt

## Eine genommene Karte oder ein Fundstück
static func besitz(s: Sim, id: String) -> Dictionary:
	var i := Sim.num(id)
	if id[0] == "u":
		return Erklaerung.zettel(Sim.FINDS[i][0], [Erklaerung.zeile(Sim.FINDS[i][1])], id, "Fundstück", Icon.farbe(id))
	var w := Karten.texte(s, id)
	var z := [Erklaerung.zeile(w[1])]
	if w[2] != "":
		z.append(Erklaerung.zeile(w[2], "", "schlecht"))
	var wer := Karten.wer(s, id)
	if not wer.is_empty():
		z.append(Erklaerung.zeile("Hilft:", "", "gut", wer.map(func(k: int) -> String: return Icon.of(k))))
	return Erklaerung.zettel(w[0], z, id, Erklaerung.SORTE[id[0]][0], Icon.farbe(id))

func _kessel() -> Dictionary:
	var p: Dictionary = Meta.POTS[sim.pot]
	var z := [Erklaerung.zeile(p.text)]
	var jetzt := Hud.pot_words(sim)
	if jetzt != "":
		z.append(Erklaerung.zeile(jetzt, "", "leise"))
	return Erklaerung.zettel(p.name, z, "@topf-" + p.id, tr("Leben: %d von %d") % [ceili(maxf(sim.hp, 0.0)), roundi(sim.max_hp)])

## So viel vom ganzen Schaden kam von diesem Stück, in Prozent. -1: weiß man nicht
func _anteil(id: String) -> int:
	if id[0] != "t":
		return -1
	var k := Sim.num(id)
	var sucht := "t%d" % k if k < Sim.KINDS else "f%d" % (k - Sim.KNOCHEN)
	for a: Array in Rueckblick.anteile(sim):
		if a[0] == sucht:
			return a[1]
	return 0 if k < Sim.KINDS and sim.time > 0.0 else -1 # mehrere Mischungen zählen zusammen, das hilft hier nicht

# ---------------------------------------------------------------- Rechts

## Schriftgröße, bei der alle Zeilen untereinander in die Höhe passen
func _passt(zeilen: Array, breit: float, hoch: float) -> int:
	for n in range(20, 13, -1):
		var h := 0.0
		for z: Dictionary in zeilen:
			h += 9.0 + maxf(32.0 if z.bild != "" or not z.bilder.is_empty() else 0.0, Ui.TEXT.get_multiline_string_size(atr(z.text), HORIZONTAL_ALIGNMENT_LEFT, breit - (42.0 if z.bild != "" else 4.0), Ui.punkt(n)).y)
		if h <= hoch:
			return n
	return 14

func zeig(id: String, springt := true) -> void:
	if id == offen or not stuecke.has(id):
		return
	if offen != "":
		_faerben(offen, false)
	offen = id
	zuletzt = id
	_faerben(id, true)
	var was: Dictionary = stuecke[id][2].call()
	Ui.clear(blatt)
	blatt.add_theme_stylebox_override("panel", Ui.box(Ui.PAPER.lerp(was.farbe, 0.2), Ui.INK, 12, 18))
	var innen := RECHTS - 36.0
	var v := Ui.rows(blatt, 9)
	var kopf := Ui.line(v, 14)
	var bild: Icon = null
	if was.bild != "":
		bild = Icon.make(was.bild, 88)
		kopf.add_child(bild)
	var t := Ui.rows(kopf, -2)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	Requisite.passend(Ui.title(t, was.kopf, 32, Ui.INK), 32, innen - (104.0 if bild != null else 0.0))
	if was.sorte != "":
		Ui.label(t, was.sorte, 17, Ui.PAPER_DIM)
	var teil := _anteil(id)
	if teil >= 0:
		var h := Ui.line(v)
		var l := Ui.label(h, "Anteil am Schaden", 17, Ui.INK)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Ui.label(h, "%d %%" % teil, 17, Ui.INK)
		var b := Rueckblick.Balken.new()
		b.voll = teil / 100.0
		b.custom_minimum_size.y = 14
		v.add_child(b)
	var gross := _passt(was.zeilen, innen, 400.0 if teil < 0 else 350.0)
	for z: Dictionary in was.zeilen:
		var h := Ui.line(v, 8)
		if z.bild != "":
			var ic := Icon.make(z.bild, 30)
			ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			h.add_child(ic)
		if z.bilder.is_empty():
			var l := Ui.block(h, z.text, gross, Erklaerung.FARBE[z.art], 0.0, false)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			continue
		var l := Ui.label(h, z.text, gross, Erklaerung.FARBE[z.art])
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for b: String in z.bilder:
			h.add_child(Icon.make(b, 32))
	if springt and bild != null:
		(func() -> void:
			if is_instance_valid(bild) and bild.is_inside_tree():
				Requisite.plopp(bild, Vector2(0.8, 1.16), 0.35)).call_deferred()

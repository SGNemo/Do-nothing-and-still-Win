class_name Kartenblatt
extends RefCounted
## Eine Level-up-Karte in der großen Anzeige. Jede Karte ist gleich aufgeteilt, damit man sie nebeneinander vergleichen kann:
## Bild, Sorte (Schild auf dem Bildrand), Name, was sich ändert (vorher ► nachher), ein Satz dazu, unten der eigene Aufbau.
## Texte für beide Anzeigen stehen in Hud.card_words, Erklärungen unter der Maus in erklaerung.gd. Bilder davon: tools/kartenwahl.sh

const BILD := 114.0 # Bildhöhe, bei allen Karten gleich
const HOCH := 356.0
const ABRISS := 52.0
const FELD := HOCH - ABRISS - BILD - 78.0 # so hoch darf werden, was unter dem Namen steht
const KLEINSTE := 14 # darunter wird keine Schrift auf der Karte
const GUT := Color("2f7a1c")
const SCHLECHT := Color("b3261a")
const LEISE := Color("7a675c")

## Pfeil zwischen vorher und nachher
class Pfeil extends Control:
	func _init(g := 18.0) -> void:
		custom_minimum_size = Vector2(g * 1.15, g)
		size_flags_vertical = SIZE_SHRINK_CENTER
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var h := size.y
		Requisite.flaeche(PackedVector2Array([Vector2(0, h * 0.34), Vector2(size.x * 0.5, h * 0.34), Vector2(size.x * 0.5, h * 0.08), Vector2(size.x, h * 0.5), Vector2(size.x * 0.5, h * 0.92), Vector2(size.x * 0.5, h * 0.66), Vector2(0, h * 0.66)]), Requisite.INK)
		Requisite.raus(self)

## Wie weit ein Wert ist: ein Punkt je Stufe, was die Karte dazugibt, ist ein goldener Stern
class Punkte extends Control:
	var hat := 0
	var neu := 1
	var von := 5
	var farbe := Requisite.GOLD
	func _init(h: int, n: int, v: int, f: Color, g := 22.0) -> void:
		hat = h
		neu = n
		von = v
		farbe = f
		custom_minimum_size = Vector2(g * 1.12 * v, g)
		size_flags_horizontal = SIZE_SHRINK_CENTER
		size_flags_vertical = SIZE_SHRINK_CENTER
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var g := size.y
		for i in von:
			var m := Vector2(g * 1.12 * (i + 0.5), g * 0.5)
			if i >= hat and i < hat + neu:
				Requisite.flaeche(Requisite.stern(m, g * 0.62, g * 0.31, 5), Requisite.INK)
				Requisite.flaeche(Requisite.stern(m, g * 0.62 - 2.6, g * 0.31 - 1.2, 5), Requisite.GOLD)
			else:
				Requisite.punkt(m, g * 0.36, Requisite.INK)
				Requisite.punkt(m, g * 0.36 - 2.0, farbe if i < hat else Requisite.SHADE)
		Requisite.raus(self)

## Schild mit der Sorte, sitzt auf dem unteren Bildrand
class Schild extends Control:
	var text := ""
	var farbe := Requisite.PAPER
	func _init(t: String, f: Color) -> void:
		text = t
		farbe = f
		mouse_filter = MOUSE_FILTER_IGNORE
		size = Vector2(Requisite.LOBSTER.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.punkt(19)).x + 32.0, 30.0)
	func _draw() -> void:
		var k := 8.0
		Requisite.form(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x - k, size.y * 0.5), size, Vector2(0, size.y), Vector2(k, size.y * 0.5)]), farbe, 2.4, 2, 0.1, 2.0)
		Requisite.schrift(self, size * 0.5, text, Ui.punkt(19), Requisite.INK)
		Requisite.raus(self)

## Rundes Zeichen vor dem, was man bekommt (Plus) oder verliert (Minus)
class Vorzeichen extends Control:
	var plus := true
	func _init(p: bool) -> void:
		plus = p
		custom_minimum_size = Vector2(20, 20)
		size_flags_vertical = SIZE_SHRINK_CENTER
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var m := size * 0.5
		Requisite.punkt(m, 10.0, Requisite.INK)
		Requisite.punkt(m, 8.2, Color("6fbf4a") if plus else Color("e8604c"))
		Requisite.strecke(m - Vector2(4.5, 0), m + Vector2(4.5, 0), Requisite.INK, 2.6)
		if plus:
			Requisite.strecke(m - Vector2(0, 4.5), m + Vector2(0, 4.5), Requisite.INK, 2.6)
		Requisite.raus(self)

# ---------------------------------------------------------------- Was sich ändert

## Sorte für das Schild: [Text, Farbe]
static func sorte(s: Sim, id: String) -> Array:
	var i := Sim.num(id)
	match id[0]:
		"t":
			return ["Neue Truppe", Color("9fdc7a")] if s.count[i] == 0 else ["Mehr davon", Color("f6ebd2")]
		"l":
			if s is Dammbruch and s.raging(i):
				return ["Dreht auf!" if Kraftprobe.dreht_auf(s, i, s.card_gain(id)) else "Noch wilder!", Color("ff9c86")]
			return ["Rastet aus!", Color("ff9c86")] if s.level[i] + s.card_gain(id) >= Sim.MAX_LEVEL else ["Aufstieg", Ui.GOLD]
		"s":
			return ["Wert", Icon.farbe(id).lightened(0.35)]
		"g":
			return ["Gewürz", Icon.farbe(id).lightened(0.35)]
		"p":
			return ["Tausch", Color("ff9c86")]
		"m":
			return ["Meisterkarte", Color("cbb8ff")]
		"f":
			return ["Geheime Mischung", Ui.GOLD]
	return ["Ausbau", Color("f6ebd2")]

## Schaden und Leben einer Truppe wachsen mit der Stufe: um so viel Prozent
static func stufe_mehr(von: int, bis: int) -> int:
	return roundi(((1.0 + Sim.LEVEL_BONUS * (bis - 1)) / (1.0 + Sim.LEVEL_BONUS * (von - 1)) - 1.0) * 100.0)

## Eigene Arten, denen dieser Wert zum Aufstieg fehlt: [Art, danach bereit?]
static func rueckt_auf(s: Sim, i: int, gain: int) -> Array:
	var out := []
	if i > 2:
		return out
	for k in Sim.KINDS:
		if s.count[k] > 0:
			var m := s.missing(k)
			if m[i] > 0:
				m[i] = maxi(0, m[i] - gain)
				out.append([k, m.max() == 0])
	return out

## Leben des Kessels oder XP, wenn ein Tausch daran dreht: [vorher, nachher, was]
static func tausch_zahlen(s: Sim, id: String) -> Array:
	var xp := roundi(s.xp_bonus * 100.0)
	match id:
		"p%d" % Karten.LIMIT:
			return [str(ceili(s.hp)), str(ceili(minf(s.hp, s.max_hp * 0.7))), "Kesselleben"]
		"p%d" % Karten.PUMP:
			return ["%+d %%" % xp, "%+d %%" % (xp - 20), "XP"]
		"p%d" % Karten.LOCKSTOFF:
			return ["%+d %%" % xp, "%+d %%" % (xp + 15), "XP"]
	return []

# ---------------------------------------------------------------- Aufbau

static func _zeile(v: Node, sep := 8) -> HBoxContainer:
	var h := Ui.line(v, sep)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	return h

## Größte Schrift, mit der dieser Text in Breite und Höhe passt
static func gross(texte: Array, breit: float, hoch: float, g: int) -> int:
	while Ui.punkt(g) > KLEINSTE and hoehe(texte, breit, g) > hoch:
		g -= 1
	return g

## Übersetzt, und Zahl und Prozentzeichen bleiben in einer Zeile
static func _fest(t: String) -> String:
	return String(TranslationServer.translate(t)).replace(" %", String.chr(160) + "%")

static func hoehe(texte: Array, breit: float, g: int) -> float:
	var h := 0.0
	for t: String in texte:
		var s := _fest(t)
		h += Ui.TEXT.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, breit, Ui.punkt(g)).y
		for w in s.split(" "): # ein zu langes Wort bricht das Label nicht um
			if Ui.TEXT.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.punkt(g)).x > breit:
				return INF
	return h

static func _satz(v: Node, text: String, breit: float, gross := 16, c := Ui.INK) -> Label:
	var l := Ui.block(v, _fest(text), gross, c)
	l.add_theme_constant_override("line_spacing", -3)
	l.custom_minimum_size.x = breit
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func _wechsel(v: Node, von: String, bis: String, was := "", gross := 34) -> HBoxContainer:
	var h := _zeile(v)
	Ui.title(h, von, gross - 6, LEISE)
	h.add_child(Pfeil.new())
	Ui.title(h, bis, gross, Ui.INK)
	if was != "":
		Ui.label(h, was, 18, Ui.INK)
	return h

## Zeile mit Plus oder Minus davor
static func _handel(v: Node, plus: bool, text: String, breit: float, gross: int) -> void:
	var h := _zeile(v, 6)
	h.add_child(Vorzeichen.new(plus))
	var l := _satz(h, text, 0.0, gross, Ui.INK if plus else SCHLECHT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size.x = breit - 26.0

static func bauen(hud: Hud, id: String) -> Requisite.Karte:
	var s := hud.sim
	var i := Sim.num(id)
	var ts := TranslationServer
	var b := Requisite.Karte.new()
	b.custom_minimum_size = Vector2(230 if s.offer.size() < 5 else 188, HOCH)
	var breit := b.custom_minimum_size.x - (28.0 if s.offer.size() < 5 else 20.0)
	b.farbe = Hud.card_paper(id)
	b.bildfarbe = Icon.farbe(Hud.card_own(id))
	b.szene = Szenen.bild(Szenen.kuerzel(s, id))
	b.bildhoch = BILD
	b.abriss = ABRISS
	b.disabled = not s.can_take(id)
	if b.szene == null:
		var face := Icon.make(Hud.card_own(id), BILD - 10.0)
		b.add_child(face)
		face.position = Vector2((b.custom_minimum_size.x - BILD + 10.0) * 0.5, 16.0)
	var v := Ui.rows(b, 0)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = BILD + 31.0
	v.offset_left = (b.custom_minimum_size.x - breit) * 0.5
	v.offset_right = -v.offset_left
	v.offset_bottom = -ABRISS - 4.0
	var words := Hud.card_words(s, id)
	var name_ := words[0] if id[0] != "t" else s.art_name(i)
	var tl := Ui.title(v, name_, 30, Ui.INK)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Requisite.passend(tl, 30, breit)
	var mitte := Ui.rows(v, 2)
	mitte.name = "Mitte" # was sich ändert, mittig im freien Platz. Ob alles hineinpasst, prüft tools/kartenwahl.sh alle
	mitte.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mitte.alignment = BoxContainer.ALIGNMENT_CENTER
	var unten := _zeile(b, 6)
	unten.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	unten.offset_top = -ABRISS + 3.0
	unten.offset_bottom = -5.0
	var zeichen := hud.einstieg.zeigt("zeichen")
	match id[0]:
		"t":
			_truppe(hud, id, mitte, unten, breit, zeichen)
		"l" when s is Dammbruch and s.raging(i):
			var auf := Kraftprobe.mit_karte(s, id, i)
			var wl := Ui.label(mitte, "Wucht", 19, Ui.INK)
			wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if not auf.is_empty():
				_wechsel(mitte, str(auf[0]), str(auf[1]), "", 38 if breit > 180.0 else 32)
			var z1 := Ui.label(mitte, "+%d %% %s" % [s.wilder(i)[1], ts.translate("Reichweite")], 19, GUT)
			z1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			Requisite.passend(z1, 19, breit)
			_wer(hud, unten, [i])
			Ui.label(unten, "x%d" % s.bodies(i, s.count[i]), 21, LEISE)
		"l":
			var bis := mini(s.level[i] + s.card_gain(id), Sim.MAX_LEVEL)
			var h := _zeile(mitte, 7)
			h.add_child(Requisite.Sterne.new(s.level[i], Sim.MAX_LEVEL, 18.0 if breit > 180.0 else 15.0))
			h.add_child(Pfeil.new(16.0))
			h.add_child(Requisite.Sterne.new(bis, Sim.MAX_LEVEL, 21.0 if breit > 180.0 else 18.0))
			var mehr := Ui.label(mitte, ts.translate("+%d %% Schaden und Leben") % stufe_mehr(s.level[i], bis), 18, GUT)
			mehr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			Requisite.passend(mehr, 18, breit)
			if bis >= Sim.MAX_LEVEL:
				_satz(mitte, Hud.rage_text(s, i), breit, gross([Hud.rage_text(s, i)], breit, FELD - 54.0, 18))
			elif s.level[i] < Skill.GROSS and bis >= Skill.GROSS:
				_satz(mitte, Skill.MEHR[i], breit, gross([Skill.MEHR[i]], breit, FELD - 54.0, 18))
			_wer(hud, unten, [i])
			Ui.label(unten, "x%d" % s.bodies(i, s.count[i]), 21, LEISE)
		"s":
			mitte.add_child(Punkte.new(s.stat[i], s.card_gain(id), Sim.MAX_STAT, Icon.farbe(id), 25.0))
			var was := Ui.label(mitte, Hud.WERT_WAS[i], 19, Ui.INK)
			was.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			Requisite.passend(was, 19, breit)
			_wechsel(mitte, "+%d %%" % (Hud.WERT_JE[i] * s.stat[i]), "+%d %%" % (Hud.WERT_JE[i] * (s.stat[i] + s.card_gain(id))), "", 32 if breit > 180.0 else 27)
			if zeichen:
				var auf := rueckt_auf(s, i, s.card_gain(id))
				var wilder := []
				if s is Dammbruch and auf.size() < 3:
					for k: int in Kraftprobe.ausgerastet(s):
						var w := Kraftprobe.mit_karte(s, id, k)
						if not w.is_empty() and wilder.size() < (2 if auf.is_empty() else 1):
							wilder.append([k, w[1] - w[0]])
				for a: Array in wilder: # wer schon ausgerastet ist, bekommt Wucht
					var ic := Icon.make("t%d" % a[0], 34)
					Erklaerung.an(ic, Erklaerung.truppe.bind(s, a[0], hud.einstieg.save), Vector2.DOWN)
					unten.add_child(ic)
					Ui.title(unten, "+%d" % a[1], 23, GUT)
				if auf.is_empty():
					if wilder.is_empty():
						unten.add_child(Requisite.Schnoerkel.new())
				elif wilder.is_empty():
					Ui.label(unten, "Aufstieg:", 18, LEISE)
				var platz := (breit - 88.0) / maxi(1, auf.size()) - 5.0 # bei vielen Arten kleiner
				unten.add_theme_constant_override("separation", 5)
				for a: Array in auf:
					var ic := Icon.make("t%d" % a[0], minf(34.0, platz))
					if a[1]: # damit ist alles beisammen
						ic.disc = Ui.GOLD
					Erklaerung.an(ic, Erklaerung.truppe.bind(s, a[0], hud.einstieg.save), Vector2.DOWN)
					unten.add_child(ic)
		"g", "p", "m":
			var haken := Hud.card_catch(s, id)
			if haken == "":
				_satz(mitte, words[1], breit, gross([words[1]], breit, FELD - 8.0, 20))
			else:
				var zahlen := tausch_zahlen(s, id)
				var g := gross([words[1], haken], breit - 26.0, FELD - 2.0, 19)
				_handel(mitte, true, words[1], breit, g)
				_handel(mitte, false, haken, breit, g)
				if not zahlen.is_empty(): # hilft oder schadet allen, also steht unten, was sich für den Kessel ändert
					if zahlen[2] == "XP":
						_wechsel(unten, zahlen[0], zahlen[1], "XP", 27)
					else: # statt "Kesselleben", das Wort ist zu lang
						_wechsel(unten, zahlen[0], zahlen[1], "", 27 if breit > 180.0 else 24).add_child(Icon.make("@topf-" + Meta.POTS[s.pot].id, 38))
			var wer := Karten.wer(s, id)
			if id[0] == "g":
				var g := Icon.make("a%d" % (i / 2), 34, not wer.is_empty())
				Erklaerung.an(g, func() -> Dictionary: return Erklaerung.geschmack(i / 2, s.aroma[i / 2], s), Vector2.DOWN)
				unten.add_child(g)
				if wer.is_empty():
					var l := _satz(unten, "hilft gerade niemandem", 0.0, gross(["hilft gerade niemandem"], minf(breit - 46.0, 132.0), 44.0, 17), SCHLECHT)
					l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
					l.custom_minimum_size.x = minf(breit - 42.0, 136.0)
					l.add_theme_constant_override("line_spacing", -7)
			_wer(hud, unten, wer)
		_:
			_satz(mitte, words[1], breit, gross([words[1]], breit, FELD - 8.0, 19))
	if unten.get_child_count() == 0: # Aufdruck, damit der Abschnitt nicht leer ist
		unten.add_child(Requisite.Schnoerkel.new())
	_auf_dem_bild(hud, b, id)
	b.set_meta("bauen", id)
	Erklaerung.an(b, Erklaerung.karte.bind(s, id, hud.einstieg.save), Vector2.DOWN)
	return b

## Kleine Bilder der Truppen, um die es geht
static func _wer(hud: Hud, h: Node, wer: Array) -> void:
	for k: int in wer:
		var ic := Icon.make(Icon.of(k), 38 if wer.size() < 4 else 32 if wer.size() < 5 else 25)
		Erklaerung.an(ic, Erklaerung.truppe.bind(hud.sim, k, hud.einstieg.save), Vector2.DOWN)
		h.add_child(ic)

## Truppe, neu oder mehr davon
static func _truppe(hud: Hud, id: String, mitte: Node, unten: Node, breit: float, zeichen: bool) -> void:
	var s := hud.sim
	var i := Sim.num(id)
	var hat := s.bodies(i, s.count[i])
	var bis := s.bodies(i, s.count[i] + s.card_gain(id))
	if hat > 0:
		_wechsel(mitte, str(hat), str(bis), "Figuren" if bis > 1 else "Figur", 44)
		if zeichen:
			if s.raging(i):
				Ui.title(unten, "ausgerastet!", 25, SCHLECHT)
			else:
				Ui.label(unten, "Aufstieg:", 18, LEISE)
				hud._fehlt(unten, i, 26)
		return
	var taste := s.new_taste(id) if hud.einstieg.zeigt("combo") else []
	var voll := Hud.combo_hits(s, taste)
	var regeln := voll.map(func(g: int) -> String: return TranslationServer.translate(Geschmack.REGEL[g][Geschmack.stufe(s.aroma[g] + 1) - 1]))
	var wo := s.wo(i)
	var wo_gross := gross([wo], breit, 24.0, 17) if wo != "" else 0 # eine Zeile
	var frei := FELD - (hoehe([wo], breit, wo_gross) + 2.0 if wo != "" else 0.0)
	var platz := frei # zuerst die Regeln, der Satz zur Truppe nimmt, was übrig bleibt
	if not voll.is_empty():
		var g := gross(regeln, breit - 33.0, frei - (44.0 if voll.size() < 2 else 2.0), 18)
		platz -= hoehe(regeln, breit - 33.0, g) + 2.0
		for n in voll.size(): # diese Karte macht eine Combo voll: sagen, was dann gilt
			var h := _zeile(mitte, 5)
			h.add_child(Icon.make("a%d" % voll[n], 28))
			var l := _satz(h, regeln[n], 0.0, g, Geschmack.COLOR[voll[n]].darkened(0.5))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.custom_minimum_size.x = breit - 33.0
	if voll.size() < 2:
		var neu := Hud.new_text(s, i)
		var satz := _satz(mitte, neu, breit, gross([neu], breit, platz, 19))
		mitte.move_child(satz, 0)
	if wo != "":
		mitte.move_child(_satz(mitte, wo, breit, wo_gross, LEISE), 0)
	if taste.is_empty():
		if zeichen:
			hud._fehlt(unten, i, 26)
		return
	unten.add_theme_constant_override("separation", 8)
	for g: int in taste:
		var c := Requisite.Combo.new(g, s.aroma[g], 1, 33.0 if s.offer.size() < 5 else 27.0)
		Erklaerung.an(c, func() -> Dictionary: return Erklaerung.geschmack(g, s.aroma[g], s), Vector2.DOWN)
		unten.add_child(c)

## Schild, Hüte, bekannte Partner, Nadel und höchstens ein Aufkleber
static func _auf_dem_bild(hud: Hud, b: Requisite.Karte, id: String) -> void:
	var s := hud.sim
	var i := Sim.num(id)
	var breit := b.custom_minimum_size.x
	var so := sorte(s, id)
	var schild := Schild.new(TranslationServer.translate(so[0]), so[1])
	b.add_child(schild)
	schild.position = Vector2((breit - schild.size.x) * 0.5, BILD - 1.0)
	if hud.einstieg.zeigt("wellen"): # Diese Karte hilft gegen das, was kommt
		var n := 0
		for q in Fragen.offen(s):
			if Fragen.hilft(s, id, q) > 0.0:
				var hut := Icon.make("q%d" % q, 40)
				Erklaerung.an(hut, Erklaerung.frage.bind(s, q), Vector2.DOWN)
				b.add_child(hut)
				hut.size = Vector2(40, 40)
				hut.position = Vector2(8.0 + 32.0 * n, 6.0)
				n += 1
	var duos := hud.bekannte_duos(id)
	for n in duos.size(): # ein Zusammenspiel, das man schon entdeckt hat, erkennt man wieder: der Partner im goldenen Kreis
		var paar: Array = Duo.PAARE[duos[n]]
		var ic := Icon.make("t%d" % (paar[0] if paar[1] == i else paar[1]), 40)
		ic.disc = Ui.GOLD
		Erklaerung.an(ic, Erklaerung.duo.bind(duos[n]), Vector2.DOWN)
		b.add_child(ic)
		ic.size = Vector2(40, 40)
		ic.position = Vector2(10.0 + 34.0 * n, BILD - 34.0)
	var mark := Hud.card_mark(s, id)
	if mark.is_empty():
		var voll := Hud.combo_hits(s, s.new_taste(id) if hud.einstieg.zeigt("combo") else [])
		if not voll.is_empty():
			mark = ["COMBO", Geschmack.COLOR[voll[0]].lightened(0.25)]
	if not mark.is_empty():
		hud._sticker(b, mark[0], mark[1], 21, 1.0)
	var nadel := Requisite.Knopf.new("nadel", 38.0) # vormerken
	nadel.name = "Nadel"
	nadel.greif = 10.0 # knapp daneben soll nicht gleich die Karte nehmen
	nadel.text = "Vormerken"
	b.add_child(nadel)
	nadel.position = Vector2(breit - 45.0, BILD - 26.0) # unten rechts am Bild
	nadel.pressed.connect(func() -> void: hud.pin_pressed.emit(id))
	Erklaerung.an(nadel, func() -> Dictionary: return Erklaerung.zettel("Vorgemerkt" if nadel.an else "Vormerken",
		[Erklaerung.zeile("Diese Karte liegt beim nächsten Mal wieder dabei. Noch ein Klick lässt sie los." if nadel.an else "Dann liegt diese Karte beim nächsten Mal wieder dabei. Sie nimmt dort einer neuen den Platz weg.")]), Vector2.DOWN)

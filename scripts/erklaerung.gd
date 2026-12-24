class_name Erklaerung
extends CanvasLayer
## Gemeinsamer Zettel, der erklärt, worüber die Maus gerade steht. Einer für das ganze Spiel, liegt über allen Anzeigen.
## Benutzen: Erklaerung.an(teil, func() -> Dictionary: return Erklaerung.truppe(sim, k))
## Der Inhalt wird erst beim Zeigen geholt, ist also immer aktuell. Ein leerer Inhalt ({}) zeigt nichts.
## Hört nur auf mouse_entered und mouse_exited und richtet sich am Teil aus, nicht an der Maus. Deshalb geht es auch mit der Tastatur.
## Fertige Inhalte unten: truppe, geschmack, wert, sorte, frage, karte. Eigene mit zettel() und zeile().
## Bereiche mit kasten(bereich, schaukasten) zeigen ihre Zettel in diesem Schaukasten statt an der Maus (Kartenwahl).
## Liegt ein erklärtes Teil in einem anderen, gewinnt das innere. Ein tooltip_text am selben Teil wird geleert, sonst stünden zwei da.

const WARTEN := 0.35 # so lange steht die Maus still, bevor der erste Zettel kommt
const DANACH := 0.4 # wer so kurz danach das nächste Teil trifft, bekommt den Zettel sofort
const BREIT := 340.0 # so breit wird ein Zettel höchstens, breiter mit "breit" im Inhalt
const RAND := 8.0
const LUFT := 12.0
const FARBE := {"": Color("1a1218"), "leise": Color("7a675c"), "gut": Color("2f7a1c"), "schlecht": Color("b3261a")}

static var _einer: Erklaerung

var offen: Array[Control] = [] # worüber die Maus gerade steht, das innerste zuletzt
var teil: Control # dazu steht der Zettel da oder kommt gleich
var da := false # gerade steht einer da, hier oder im Schaukasten
var im_kasten: Schaukasten
var warten := 0.0
var ruhe := 99.0 # so lange ist schon keiner zu sehen
var blatt := PanelContainer.new()
var halt := Control.new() # bringt nur das Theme mit

## Dieses Teil erklärt sich. was liefert den Zettel, wo: auf dieser Seite steht er am liebsten.
static func an(c: Control, was: Callable, wo := Vector2.UP) -> void:
	var neu := not c.has_meta("erklaert")
	c.set_meta("erklaert", was)
	c.set_meta("erklaert_wo", wo)
	c.tooltip_text = ""
	if c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		c.mouse_filter = Control.MOUSE_FILTER_PASS # Klicks gehen weiter an das Teil darunter
	if neu:
		c.mouse_entered.connect(func() -> void: _holen(c)._rein(c))
		c.mouse_exited.connect(func() -> void: _holen(c)._raus(c))

## Alles in diesem Bereich erklärt sich in diesem Schaukasten. null: wieder an der Maus
static func kasten(bereich: Control, k: Schaukasten) -> void:
	if k != null:
		bereich.set_meta("erklaert_in", k)
	elif bereich.has_meta("erklaert_in"):
		bereich.remove_meta("erklaert_in")

static func _kasten(c: Node) -> Schaukasten:
	while c is Control:
		if c.has_meta("erklaert_in"):
			var k: Schaukasten = c.get_meta("erklaert_in")
			return k if k.is_visible_in_tree() else null
		c = c.get_parent()
	return null

## Der Inhalt hat sich geändert, während der Zettel dasteht
static func frisch() -> void:
	if is_instance_valid(_einer) and _einer.da:
		_einer.da = false
		_einer.blatt.hide()
		_einer.warten = 0.0

## Alles weg, etwa bei einem Szenenwechsel
static func zu() -> void:
	if is_instance_valid(_einer):
		_einer.offen.clear()
		_einer._weg()

static func _holen(c: Control) -> Erklaerung:
	if not is_instance_valid(_einer):
		_einer = Erklaerung.new()
		c.get_tree().root.add_child(_einer)
	return _einer

func _init() -> void:
	layer = 40 # über Spiel, Kino und Tonregler, unter der Blende
	name = "Erklaerung"
	halt.theme = Ui.theme()
	halt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(halt)
	halt.add_child(blatt)
	blatt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blatt.hide()

func _rein(c: Control) -> void:
	offen.erase(c)
	offen.append(c)
	_waehlen()

func _raus(c: Control) -> void:
	offen.erase(c)
	_waehlen()

func _waehlen() -> void:
	var c: Control = offen.back() if not offen.is_empty() else null
	if c == teil:
		return
	var war := da
	_weg()
	teil = c
	warten = 0.0 if war or ruhe < DANACH else 0.1 if c != null and _kasten(c) != null else WARTEN # der Schaukasten verdeckt nichts und darf früher

func _weg() -> void:
	if da:
		ruhe = 0.0
	da = false
	if is_instance_valid(im_kasten):
		im_kasten.ruhig()
	im_kasten = null
	blatt.hide()
	teil = null

func _process(delta: float) -> void:
	if not da:
		ruhe += delta
	for i in range(offen.size() - 1, -1, -1): # was verschwindet, meldet sich nicht immer ab
		if not is_instance_valid(offen[i]) or not offen[i].is_visible_in_tree():
			offen.remove_at(i)
	if not is_instance_valid(teil) or not teil.is_visible_in_tree():
		teil = null
		_waehlen()
		if teil == null:
			_weg()
			return
	if da:
		if im_kasten == null:
			_hinstellen() # Karten wachsen unter der Maus, Leisten rutschen
		return
	warten -= delta
	if warten <= 0.0:
		var was: Dictionary = (teil.get_meta("erklaert") as Callable).call() if (teil.get_meta("erklaert") as Callable).is_valid() else {}
		if was.is_empty():
			offen.erase(teil)
			_waehlen()
			return
		da = true
		im_kasten = _kasten(teil)
		if im_kasten != null:
			im_kasten.zeig(was)
		else:
			_schreiben(was)

func _hinstellen() -> void:
	var r := teil.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, teil.size)
	var g := blatt.size
	var feld := halt.get_viewport_rect().grow(-RAND)
	var wo: Vector2 = teil.get_meta("erklaert_wo", Vector2.UP)
	var beste := Vector2.ZERO
	var passt := -INF
	for d: Vector2 in [wo, -wo, Vector2(-wo.y, wo.x).abs(), -Vector2(-wo.y, wo.x).abs()]:
		var p := r.get_center() - g * 0.5 + d * ((r.size + g) * 0.5 + Vector2.ONE * LUFT)
		var q := p.clamp(feld.position, (feld.end - g).max(feld.position))
		var deckt := Rect2(q, g).intersection(r).get_area() # möglichst nichts vom Teil selbst verdecken
		if -deckt > passt + 1.0:
			passt = -deckt
			beste = q
	blatt.position = beste.round()

func _schreiben(was: Dictionary) -> void:
	Ui.clear(blatt)
	var weit: float = was.get("breit", BREIT)
	blatt.add_theme_stylebox_override("panel", Ui.box(Ui.PAPER.lerp(was.get("farbe", Ui.PAPER), 0.16), Ui.INK, 12, 12))
	var v := Ui.rows(blatt, 4)
	var kopf := Ui.line(v, 10)
	if was.get("bild", "") != "":
		kopf.add_child(Icon.make(was.bild, 46))
	var t := Ui.rows(kopf, -4)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	Requisite.passend(Ui.title(t, was.kopf, 27, Ui.INK), 27, weit - 60.0)
	if was.get("sorte", "") != "":
		Ui.label(t, was.sorte, 16, FARBE.leise)
	for z: Dictionary in was.get("zeilen", []):
		schreib_zeile(v, z, weit, 18)
	blatt.modulate.a = 0.0
	blatt.show()
	blatt.reset_size()
	await get_tree().process_frame # erst jetzt steht fest, wie hoch der umbrochene Text wird
	if not blatt.visible or teil == null:
		return
	blatt.reset_size()
	_hinstellen()
	blatt.modulate.a = 1.0
	Requisite.plopp(blatt, Vector2(0.9, 1.08), 0.25)

## Eine Zeile eines Zettels. Bilder, die nicht mehr neben den Text passen, rücken darunter.
static func schreib_zeile(v: Node, z: Dictionary, breit: float, gross: int) -> void:
	var lang := Ui.TEXT.get_string_size(_t(z.text), HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.punkt(gross)).x + 3.0
	var h: Container = Ui.line(v, 7)
	if lang + 35.0 * z.bilder.size() > breit and not z.bilder.is_empty():
		h.queue_free()
		h = HFlowContainer.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.custom_minimum_size.x = breit
		h.add_theme_constant_override("h_separation", 3)
		v.add_child(h)
	if z.bild != "":
		var ic := Icon.make(z.bild, 26)
		ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(ic)
		breit -= 33.0
	var l := Ui.block(h, z.text, gross, FARBE[z.art], 0.0, false)
	l.add_theme_constant_override("line_spacing", -2)
	l.custom_minimum_size.x = breit if h is HFlowContainer else minf(breit, lang) # die Bilder bleiben zusammen in ihrer Zeile
	for b: String in z.bilder:
		h.add_child(Icon.make(b, 28))

# ---------------------------------------------------------------- Inhalte

static func _t(s: String) -> String:
	return TranslationServer.translate(s)

## bild: Kürzel wie bei Icon.make. Alle Texte dürfen deutsch sein, sie werden beim Zeigen übersetzt.
static func zettel(kopf: String, zeilen: Array = [], bild := "", sorte_ := "", farbe := Ui.PAPER) -> Dictionary:
	return {"kopf": kopf, "zeilen": zeilen, "bild": bild, "sorte": sorte_, "farbe": farbe}

## art: "" normal, "leise", "gut" oder "schlecht". bilder: kleine Bilder hinter einem kurzen Text
static func zeile(text: String, bild := "", art := "", bilder: Array = []) -> Dictionary:
	return {"text": text, "bild": bild, "art": art, "bilder": bilder}

## Eine Truppe: Skill, was ab Stufe 3 dazukommt, Geschmäcker, was zur nächsten Stufe fehlt. Ohne Sim nur, was immer gilt.
## save: damit stehen auch die Zusammenspiele da, die man schon entdeckt hat.
static func truppe(s: Sim, k: int, save: Save = null) -> Dictionary:
	if k >= Sim.KINDS:
		return zettel(Sim.T_NAMES[k], [zeile(Hud.MIX_TEXT[k - Sim.KNOCHEN])], Icon.of(k), "Geheime Mischung", Ui.GOLD)
	var hat := s != null and s.count[k] > 0
	var stufe := s.level[k] if hat else 0
	var z := [zeile("%s: %s" % [_t(Skill.NAMES[k]), _t(Skill.TEXT[k])])]
	z.append(zeile("%s %d: %s" % [_t("► Stufe" if stufe >= Skill.GROSS else "Ab Stufe"), Skill.GROSS, _t(Skill.MEHR[k])], "", "gut" if stufe >= Skill.GROSS else "leise"))
	z.append(zeile("Schmeckt:", "", "", (Geschmack.VON[k] as Array).map(func(g: int) -> String: return "a%d" % g)))
	if hat and stufe < Sim.MAX_LEVEL:
		z.append(fehlt(s, k))
	elif hat and s is Dammbruch:
		var m := Kraftprobe.mauer(s)
		z.append(zeile(_t("Wucht %d") % Kraftprobe.zahl(s.wucht(k)) if m < 0 else _t("Wucht %d, die Mauer in Welle %d hält %d aus") % [Kraftprobe.zahl(s.wucht(k)), m + 1, Kraftprobe.zahl(Kraftprobe.haelt(s, m))]))
	if save != null:
		for i in Duo.ANZAHL:
			if Duo.PAARE[i].has(k) and save.in_book(4, i):
				var an_ := s != null and s.duos[i]
				z.append(zeile("%s: %s" % [_t(Duo.NAMES[i]), _t(Duo.TEXT[i])], "t%d" % (Duo.PAARE[i][0] if Duo.PAARE[i][1] == k else Duo.PAARE[i][1]), "gut" if an_ else "leise"))
	var v: int = (s as Dammbruch).varianten[k] if s is Dammbruch else 0
	if v > 0: # in dieser Fassung gilt etwas anderes als beim Original
		z[0] = zeile(Variante.von(k, v).text)
		z[1] = zeile("%s: %s" % [_t("Ausgerastet"), _t(Variante.von(k, v).rausch)], "", "gut" if stufe >= Sim.MAX_LEVEL else "leise")
	return zettel(Variante.titel(k, v), z, "t%d" % k, (_t("Stufe %d von %d") % [stufe, Sim.MAX_LEVEL]) if hat else "Truppe", Icon.farbe("t%d" % k))

## Was einer Art zur nächsten Stufe fehlt
static func fehlt(s: Sim, k: int) -> Dictionary:
	var miss := s.missing(k)
	var bilder: Array[String] = []
	for w in 3:
		for n in miss[w]:
			bilder.append("s%d" % w)
	if bilder.is_empty():
		return zeile("Bereit: Die Karte zum Aufstieg kann jetzt kommen", "", "gut")
	return zeile("Zum Aufstieg fehlt:", "", "", bilder)

## Ein Geschmack mit seinen drei Regeln. hat: so viele Arten zählen gerade
static func geschmack(g: int, hat := 0, s: Sim = null) -> Dictionary:
	var stufe := Geschmack.stufe(hat)
	var z := []
	for i in Geschmack.MAX_STUFE:
		z.append(zeile(_t("Ab %d Arten: %s") % [i + 2, _t(Geschmack.REGEL[g][i])], "", "gut" if i < stufe else ("" if i == stufe else "leise")))
	if s != null:
		var wer := range(Sim.ALL_KINDS).filter(func(k: int) -> bool: return s.count[k] > 0 and Karten.schmeckt(k, g))
		if not wer.is_empty():
			z.append(zeile("Im Topf:", "", "", wer.map(func(k: int) -> String: return Icon.of(k))))
	return zettel(Geschmack.NAMES[g], z, "a%d" % g, "Geschmack", Geschmack.COLOR[g])

const WERT_TEXT: Array[String] = ["Je Punkt schlagen alle Truppen und der Kessel 20 % härter zu.", "Je Punkt handeln alle Truppen 15 % schneller.",
	"Je Punkt haben alle Truppen 25 % mehr Leben.", "Je Punkt kommt Nachschub 35 % schneller, und der Kessel schlägt 15 % schneller zu."]

## Einer der vier Werte und wer ihn zum Aufstieg braucht
static func wert(s: Sim, i: int) -> Dictionary:
	var z := [zeile(WERT_TEXT[i])]
	if s != null and i < 3:
		var wer := range(Sim.KINDS).filter(func(k: int) -> bool: return s.count[k] > 0 and s.missing(k)[i] > 0)
		z.append(zeile("Zum Aufstieg brauchen das:", "", "", wer.map(func(k: int) -> String: return "t%d" % k)) if not wer.is_empty() else zeile("Zum Aufstieg braucht das gerade niemand.", "", "leise"))
	return zettel(Sim.S_NAMES[i], z, "s%d" % i, _t("%d von %d") % [s.stat[i], Sim.MAX_STAT] if s != null else "Wert", Icon.farbe("s%d" % i))

## Was eine Welle verlangt, und welche eigenen Truppen darauf antworten
static func frage(s: Sim, q: int) -> Dictionary:
	var z := [zeile(Fragen.TEXT[q])]
	if s != null:
		var wer: Array = Fragen.HILFT[q].filter(func(k: int) -> bool: return s.count[k] > 0)
		z.append(zeile("Dagegen hast du:", "", "gut", wer.map(func(k: int) -> String: return "t%d" % k)) if not wer.is_empty() else zeile("Dagegen hast du noch keine Truppe.", "", "schlecht"))
	return zettel(Fragen.NAMES[q], z, "q%d" % q, "Kommt auf dich zu", Fragen.COLOR[q])

## Kartenarten nach dem ersten Zeichen ihres Kürzels: Name und was sie bedeuten
const SORTE := {
	"t": ["Truppe", "Eine neue Art belegt einen Platz. Dieselbe Karte noch einmal bringt mehr Figuren."],
	"l": ["Aufstieg", "Liegt aus, sobald eine Truppe alle Werte dafür hat. Auf Stufe 4 rastet sie aus."],
	"s": ["Wert", "Wirkt auf alle Truppen und macht den Weg zum Aufstieg frei."],
	"g": ["Gewürz", "Ändert eine Regel bis zum Ende des Runs. Jedes gibt es einmal."],
	"p": ["Tausch", "Starker Gewinn, aber der rote Satz gilt bis zum Ende."],
	"m": ["Meisterkarte", "Nur eine im ganzen Run. Sie bestimmt, wie du weiter spielst."],
	"f": ["Geheime Mischung", "Zwei ausgerastete Truppen werden zu einer."],
	"w": ["Waggon", "Mehr Platz für Truppen."],
	"h": ["Licht", "Der Lichtkreis wächst."]}

static func sorte(z: String) -> Dictionary:
	return zettel(SORTE[z][0], [zeile(SORTE[z][1])])

## Ein Zusammenspiel. Nur für solche, die der Spieler schon entdeckt hat.
static func duo(i: int) -> Dictionary:
	return zettel(Duo.NAMES[i], [zeile(Duo.TEXT[i])], "d%d" % i, "Entdecktes Zusammenspiel", Ui.GOLD)

## Eine Level-up-Karte: was nicht schon groß auf ihr steht
static func karte(s: Sim, id: String, save: Save = null) -> Dictionary:
	var i := Sim.num(id)
	var out: Dictionary
	match id[0]:
		"t", "l":
			out = truppe(s, i, save)
		"s":
			out = wert(s, i)
		"f":
			out = zettel(Sim.T_NAMES[Sim.KNOCHEN + i], [], id, "", Ui.GOLD)
		"g", "p", "m":
			var wer := Karten.wer(s, id)
			out = zettel(Karten.texte(s, id)[0], [], id, "", Icon.farbe(id))
			if not wer.is_empty():
				out.zeilen.append(zeile("Hilft:", "", "gut", wer.map(func(k: int) -> String: return Icon.of(k))))
			elif id[0] == "g":
				out.zeilen.append(zeile("Im Moment hilft es keiner deiner Truppen.", "", "schlecht"))
		_:
			out = zettel(Hud.card_words(s, id)[0])
	out.sorte = SORTE[id[0]][0]
	if out.zeilen.size() < 3:
		out.zeilen.append(zeile(SORTE[id[0]][1], "", "leise"))
	return out

## Nichts nehmen
static func auslassen(s: Sim) -> Dictionary:
	var z := [zeile("Du bekommst jetzt nichts, dafür sammelst du bis zum Ende des Runs mehr XP. Nach jeder Welle wird angespart, bei 100 % gibt es eine Karte extra.")]
	if s.xp_bonus != 0.0:
		z.append(zeile(_t("Bisher: %+d %%") % roundi(s.xp_bonus * 100.0), "", "leise"))
	return zettel("Nichts nehmen", z)

static func neuziehen(s: Sim) -> Dictionary:
	var z := [zeile("Tauscht alle Karten aus. Die vorgemerkte bleibt liegen."), zeile(Hud.redeal_words(s), "", "leise")]
	return zettel("Andere Karten", z)

## Eine Welle auf dem Filmstreifen
static func welle(s: Sim, w: int) -> Dictionary:
	var k := s.wave_kinds[w]
	var q := s.fragen[w]
	var z := []
	if s is Dammbruch and not s.nackt and s.art(w) == Dammbruch.MAUER:
		z = Kraftprobe.zeilen(s, w)
	elif q >= 0:
		z = frage(s, q).zeilen
	else:
		var tip := s.wave_rat(w) if s.wave_rat(w) != "" else Hud.W_TEXT[k]
		if tip != "":
			z.append(zeile(tip))
	return zettel(s.wave_title(w), z, "q%d" % q if q >= 0 else "", _t("Welle %d") % (w + 1) + (", " + _t("schon vorbei") if w < s.wave else ", " + _t("läuft gerade") if w == s.wave else ""))

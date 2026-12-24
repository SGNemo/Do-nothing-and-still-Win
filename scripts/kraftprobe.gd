class_name Kraftprobe
extends RefCounted
## Wie viel Wucht eine ausgerastete Truppe hat und wie viel die nächste Mauer aushält, beides als Zahl, die man vergleichen kann.
## Nur Darstellung: Gerechnet wird in dammbruch.gd (wucht gegen haerte). Ist die Wucht so hoch wie die Mauer, fällt jeder beim ersten Treffer.

const MAL := 10.0 # aus 3,4 wird 34, das liest sich leichter
const ROT := Color("d8432f")
const ORANGE := Color("ee8a2c")
const GRUEN := Color("5aa63c")

## Die nächste Mauer, -1: In diesem Run kommt keine mehr
static func mauer(s: Dammbruch) -> int:
	for w in range(s.wave, s.wave + Sim.SECTION + 1):
		if w >= s.sturm_zahl() and s.wave < s.sturm_zahl():
			return -1
		if s.art(w) == Dammbruch.MAUER:
			return w
	return -1

static func haelt(s: Dammbruch, w: int) -> float:
	return Zutaten.zeile(s, w)[6]

static func zahl(x: float) -> int:
	return maxi(1, roundi(x * MAL))

## 0 wird sehr schwer, 1 wird knapp, 2 reicht. Eine Ansage, kein Urteil: In echten Runs kam auch eine schwache Bande mal durch.
static func urteil(wucht: float, haerte: float) -> int:
	return 2 if zahl(wucht) >= zahl(haerte) else 1 if wucht >= haerte * Dammbruch.STANDFEST else 0

static func ausgerastet(s: Sim) -> Array:
	return range(Sim.KINDS).filter(func(k: int) -> bool: return s.dabei(k) and s.level[k] >= Sim.MAX_LEVEL) # auch in einer Mischung zählt ihre Wucht

static func staerkste(s: Dammbruch) -> int:
	var da := ausgerastet(s)
	da.sort_custom(func(a: int, b: int) -> bool: return s.wucht(a) > s.wucht(b))
	return -1 if da.is_empty() else da[0]

## Unter dem Namen der Mauer, wenn sie kommt
static func satz(s: Dammbruch) -> String:
	var ts := TranslationServer
	var k := staerkste(s)
	var h := zahl(haelt(s, s.wave))
	if k < 0:
		return ts.translate("Hält Wucht %d aus. Nur Ausgerastete brechen sie.") % h
	return ts.translate("Hält Wucht %d aus. %s: %d") % [h, ts.translate(s.art_name(k)), zahl(s.wucht(k))]

## Für die Vorschau: [Text, Kürzel, Art] je Zeile
static func zeilen(s: Dammbruch, w: int) -> Array:
	var ts := TranslationServer
	var h := haelt(s, w)
	var out := [Erklaerung.zeile(ts.translate("Hält Wucht %d aus") % zahl(h))]
	var da := ausgerastet(s)
	if da.is_empty():
		out.append(Erklaerung.zeile("Nur Ausgerastete brechen sie", "", "schlecht"))
	for k: int in da:
		var u := urteil(s.wucht(k), h)
		out.append(Erklaerung.zeile("%d: %s" % [zahl(s.wucht(k)), ts.translate(["wird sehr schwer", "wird knapp", "reicht"][u])], "t%d" % k, ["schlecht", "", "gut"][u]))
	return out

## Wucht jetzt und mit dieser Karte. Leer, wenn sie dieser Truppe nichts bringt.
static func mit_karte(s: Dammbruch, id: String, k: int) -> Array[int]:
	var i := Sim.num(id)
	var n := s.card_gain(id)
	var alt := zahl(s.wucht(k))
	var war := s.ausbau[k]
	match id[0]:
		"l":
			s.ausbau[k] += Dammbruch.WILDER * n if i == k else 0.0
		"s":
			s.ausbau[k] += n * (1.0 if i == s.braucht(k)[0] else 0.5 if i == s.braucht(k)[1] else 0.0)
	var rang := s.rang[k]
	while s.rang[k] < Dammbruch.RAENGE.size() and s.ausbau[k] >= Dammbruch.RAENGE[s.rang[k]]: # dann dreht sie auf
		s.rang[k] += 1
	var neu := zahl(s.wucht(k))
	s.ausbau[k] = war
	s.rang[k] = rang
	var out: Array[int] = []
	if neu > alt:
		out = [alt, neu]
	return out

## Dreht diese Truppe mit der Karte noch einmal auf?
static func dreht_auf(s: Dammbruch, i: int, n: int) -> bool:
	return s.rang[i] < Dammbruch.RAENGE.size() and s.ausbau[i] + Dammbruch.WILDER * n >= Dammbruch.RAENGE[s.rang[i]]

## Balken in der Truppenleiste: füllt sich bis zur nächsten Mauer, rechts stehen ihre Ziegel. Reicht die Wucht, brechen sie.
class Messer extends Control:
	var s: Dammbruch
	var k := 0
	var wert := -1.0
	var ziel := -1.0
	var hat := 0
	var ruhe := 0.0
	func _init(sim: Dammbruch, art: int, breit := 82.0) -> void:
		s = sim
		k = art
		custom_minimum_size = Vector2(breit, breit * 0.26)
		size_flags_vertical = SIZE_SHRINK_CENTER
		mouse_filter = MOUSE_FILTER_IGNORE
		_lesen()
	func _lesen() -> void:
		var w := Kraftprobe.mauer(s)
		var z := Kraftprobe.haelt(s, w) if w >= 0 else -1.0
		var x := s.wucht(k)
		if Kraftprobe.zahl(x) != hat or z != ziel:
			hat = Kraftprobe.zahl(x)
			ziel = z
			wert = x
			queue_redraw()
	func _process(delta: float) -> void:
		ruhe -= delta
		if ruhe <= 0.0:
			ruhe = 0.4
			_lesen()
	func _draw() -> void:
		var h := size.y
		var b := size.x - (h * 0.95 if ziel > 0.0 else 0.0)
		var u := Kraftprobe.urteil(wert, ziel) if ziel > 0.0 else 2
		var c: Color = [ROT, ORANGE, GRUEN][u]
		var rand := 2.4
		Requisite.flaeche(PackedVector2Array([Vector2.ZERO, Vector2(b, 0), Vector2(b, h), Vector2(0, h)]), Requisite.INK)
		var teil := clampf(wert / ziel, 0.08, 1.0) if ziel > 0.0 else 1.0
		var innen := (b - 2.0 * rand) * teil
		Requisite.flaeche(PackedVector2Array([Vector2(rand, rand), Vector2(rand + innen, rand), Vector2(rand + innen, h - rand), Vector2(rand, h - rand)]), c)
		if ziel > 0.0:
			_ziegel(b - 1.0, h, u == 2)
		Requisite.schrift(self, Vector2(b * 0.5, h * 0.5), str(hat), int(h * 0.98), Requisite.PAPER, 6)
	func _ziegel(x: float, h: float, kaputt: bool) -> void:
		var g := size.x - x
		for r in 3:
			for i in 2:
				var l := g * 0.5 * (i - (0.25 if r == 1 else 0.0))
				var von := maxf(0.0, l)
				var bis := minf(g, l + g * (0.5 if r != 1 or i == 0 else 0.75))
				var m := Vector2(x + (von + bis) * 0.5, h * (r + 0.5) / 3.0)
				var halb := Vector2((bis - von) * 0.5, h / 6.0)
				var weg := Vector2(2.0 + 1.5 * i, (r - 1) * 2.5) if kaputt else Vector2.ZERO
				var dreh := (r - 1.0 + i * 0.7) * 0.45 if kaputt else 0.0
				var p := PackedVector2Array()
				var q := PackedVector2Array()
				for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					p.append(m + weg + (halb * e).rotated(dreh))
					q.append(m + weg + ((halb - Vector2.ONE * 1.1) * e).rotated(dreh))
				Requisite.flaeche(p, Requisite.INK)
				Requisite.flaeche(q, Color("c98a6a") if not kaputt else Color("dcb9a0"))

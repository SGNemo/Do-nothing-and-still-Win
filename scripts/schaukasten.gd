class_name Schaukasten
extends Control
## Schaukasten wie vor einem Kino, rechts neben den Karten. Er erklärt immer an derselben Stelle, worüber die Maus gerade steht, und verdeckt deshalb nichts.
## Steht sie nirgends, hängt dort das Programm: was als Nächstes kommt. Der Inhalt ist ein Zettel aus erklaerung.gd, siehe Erklaerung.kasten.

const BILD := 104.0 # Höhe der kleinen Bühne oben
const FLACH := 74.0 # wenn viel Text darunter muss
const LESBAR := 17 # erst wenn die Schrift kleiner würde, wird die Bühne flacher
const RAHMEN := 13.0
const HOLZ := Color("4a2430")
const SAMT := Color("a82a2c")
const NACHLAUF := 0.3 # so lange bleibt ein Zettel hängen, wenn die Maus weitergeht

var ersatz := "" # wer auf der Bühne steht, wenn der Zettel kein Bild hat
var grund := {} # Programm, wenn die Maus nirgends steht
var jetzt := {}
var farbe := Ui.PAPER
var warten := 0.0
var buehne := BILD
var inhalt := VBoxContainer.new()
var figur: Control

func _init(breit: float) -> void:
	custom_minimum_size.x = breit
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(inhalt)
	inhalt.mouse_filter = MOUSE_FILTER_IGNORE
	inhalt.add_theme_constant_override("separation", 5)
	inhalt.set_anchors_preset(PRESET_FULL_RECT)
	inhalt.offset_left = RAHMEN + 9.0
	inhalt.offset_right = -RAHMEN - 9.0
	inhalt.offset_bottom = -RAHMEN - 6.0
	resized.connect(func() -> void: _malen(jetzt))
	set_process(false)

func programm(was: Dictionary) -> void:
	grund = was
	_malen(was)

func zeig(was: Dictionary) -> void:
	set_process(false)
	_malen(was)

## Die Maus ist weg. Erst kurz warten, sonst flackert es auf dem Weg zur nächsten Karte.
func ruhig() -> void:
	warten = NACHLAUF
	set_process(true)

func _process(delta: float) -> void:
	warten -= delta
	if warten <= 0.0:
		set_process(false)
		_malen(grund)

func _malen(was: Dictionary) -> void:
	var neu := was != jetzt
	jetzt = was
	Ui.clear(inhalt)
	if figur != null:
		figur.queue_free()
		figur = null
	farbe = was.get("farbe", Ui.PAPER)
	queue_redraw()
	if was.is_empty() or size.y < 200.0:
		return
	var breit := custom_minimum_size.x - 2.0 * RAHMEN - 18.0
	var zeilen: Array = was.get("zeilen", [])
	var platz := size.y - 2.0 * RAHMEN - (100.0 if Ui.gross else 90.0)
	buehne = BILD
	var g := _groesse(zeilen, breit, platz - BILD)
	if g < LESBAR:
		buehne = FLACH
		g = _groesse(zeilen, breit, platz - FLACH)
	for z: Dictionary in was.get("danach", []): # nur was ohne kleinere Schrift noch hineinpasst
		var mehr := zeilen + [z]
		if _groesse(mehr, breit, platz - buehne) < mini(g, LESBAR):
			break
		zeilen = mehr
	g = _groesse(zeilen, breit, platz - buehne)
	inhalt.offset_top = RAHMEN + buehne + 6.0
	var bild: String = was.bild if was.get("bild", "") != "" else ersatz
	if bild != "":
		var gross := buehne - 28.0
		figur = Icon.make(bild, gross)
		add_child(figur)
		figur.size = Vector2(gross, gross)
		figur.position = Vector2((custom_minimum_size.x - gross) * 0.5, RAHMEN + buehne - gross - 5.0)
		if neu:
			Requisite.plopp(figur, Vector2(0.8, 1.2), 0.4)
	var name_ := Ui.title(inhalt, was.kopf, 28, Ui.INK)
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Requisite.passend(name_, 28, breit)
	if was.get("sorte", "") != "":
		var so := Ui.label(inhalt, was.sorte, 16, Erklaerung.FARBE.leise)
		so.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Requisite.passend(so, 16, breit)
	inhalt.add_child(Strich.new())
	for z: Dictionary in zeilen:
		Erklaerung.schreib_zeile(inhalt, z, breit, g)

## Größte Schrift, mit der alle Zeilen in den Kasten passen
func _groesse(zeilen: Array, breit: float, hoch: float) -> int:
	for g in range(19, 9, -1):
		var h := 0.0
		for z: Dictionary in zeilen:
			h += 5.0 + maxf(28.0 if z.bild != "" or not z.bilder.is_empty() else 0.0, Ui.TEXT.get_multiline_string_size(atr(z.text), HORIZONTAL_ALIGNMENT_LEFT, breit - (37.0 if z.bild != "" else 4.0), Ui.punkt(g)).y)
			if z.bilder.size() * 35.0 + 3.0 + Ui.TEXT.get_string_size(atr(z.text), HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.punkt(g)).x > breit and not z.bilder.is_empty():
				h += 32.0 * ceilf(z.bilder.size() / floorf((breit + 3.0) / 31.0)) # die Bilder rücken in eigene Zeilen
		if h <= hoch:
			return g
	return 10

class Strich extends Control:
	func _init() -> void:
		custom_minimum_size.y = 6
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var x := 0.0
		while x < size.x - 4.0:
			Requisite.punkt(Vector2(x + 3.0, 3.0), 1.5, Color("7a675c", 0.7))
			x += 9.0
		Requisite.raus(self)

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	Requisite.form(Requisite.eckig(r, 12.0, true), HOLZ, 3.4, 4, 0.12, 5.0)
	Requisite.linie(Requisite.eckig(r.grow(-6.0), 9.0, true), Requisite.GOLD.darkened(0.12), 2.0, true)
	var papier := Requisite.eckig(r.grow(-RAHMEN), 5.0)
	Requisite.flaeche(papier, Ui.PAPER.lerp(farbe, 0.12))
	var b := Rect2(RAHMEN, RAHMEN, size.x - 2.0 * RAHMEN, buehne)
	var hinten := farbe if farbe != Ui.PAPER else Color("8fb9c9")
	var feld := Requisite.eckig(b, 4.0)
	Requisite.flaeche(feld, hinten.lerp(Ui.PAPER, 0.3))
	Requisite.strahlen(feld, b.position + b.size * Vector2(0.5, 0.75), hinten.lerp(Ui.PAPER, 0.58), 11, 0.1)
	Requisite.flaeche(PackedVector2Array([Vector2(b.position.x, b.end.y - 14.0), Vector2(b.end.x, b.end.y - 14.0), b.end, Vector2(b.position.x, b.end.y)]), Color("9c6238")) # Bühnenbretter
	Requisite.strecke(Vector2(b.position.x, b.end.y - 14.0), Vector2(b.end.x, b.end.y - 14.0), Ui.INK, 2.0)
	var n := 6 # Samt über der Bühne, in Bögen
	for i in n:
		var w := b.size.x / n
		var p := PackedVector2Array([Vector2(b.position.x + w * i, b.position.y)])
		for k in 9:
			p.append(Vector2(b.position.x + w * i + w * k / 8.0, b.position.y + 9.0 + 9.0 * sin(PI * k / 8.0)))
		p.append(Vector2(b.position.x + w * (i + 1), b.position.y))
		Requisite.flaeche(p, SAMT if i % 2 == 0 else SAMT.lightened(0.1))
		Requisite.linie(p, Ui.INK, 1.8, true)
	Requisite.linie(papier, Ui.INK, 2.4, true)
	Requisite.strecke(Vector2(b.position.x, b.end.y), Vector2(b.end.x, b.end.y), Ui.INK, 2.4)
	Requisite.raus(self)

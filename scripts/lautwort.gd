class_name Lautwort
extends Node2D
## Gezeichnetes Geräusch wie im alten Trickfilm ("Rumms!"): ein Fleck in Form und Farbe des Geschmacks, darauf tanzende Buchstaben.
## Reine Darstellung. Wucht entscheidet, wann und wo, laufen() treibt es an.

const WORTE := [ # je Geschmack drei, von klein bis groß, zuletzt für Skills und Truppen
	["Zisch!", "Fauch!", "Kawusch!"],
	["Peng!", "Rumms!", "Kawumm!"],
	["Huhu!", "Buuuh!", "Huibuuuh!"],
	["Glibsch!", "Schlurp!", "Schlabber!"],
	["Klatsch!", "Batsch!", "Badong!"],
	["Plitsch!", "Spritz!", "Platsch!"],
	["Zack!", "Wumms!", "Zackbumm!"],
]
const GROSS := [30, 38, 50] # Schriftgröße
const STEHT := 0.85 # so lange bleibt es nach dem letzten Treffer
const PLATZT := 0.4 # so lange fliegt es auseinander
const JE := 0.045 # ein Buchstabe nach dem anderen springt heraus
const CREME := Color("fff3d6")

var schrift: Font = load("res://stil/lobster.ttf")
var art := 0
var stufe := -1
var farbe := Color.WHITE
var wort := ""
var breit: Array[float] = [] # Breite je Buchstabe
var lang := 0.0
var t := 0.0
var rest := 0.0
var stups := 0.0 # hüpft kurz, wenn noch einer dazukommt
var bild := 0 # gezeichnet wird auf Zweien, zwölfmal je Sekunde

func _init() -> void:
	visible = false

func frei() -> bool:
	return not visible

func weg() -> void:
	visible = false
	stufe = -1

func sag(neue_art: int, neue_stufe: int, c: Color) -> void:
	art = neue_art
	stufe = neue_stufe
	farbe = c
	wort = tr(WORTE[art][stufe])
	breit.clear()
	lang = 0.0
	for i in wort.length():
		breit.append(schrift.get_string_size(wort[i], HORIZONTAL_ALIGNMENT_LEFT, -1, GROSS[stufe]).x * 1.04)
		lang += breit[i]
	t = 0.0
	rest = STEHT
	stups = 0.0
	bild = -1
	visible = true

func noch_einer() -> void:
	if rest > 0.0:
		rest = STEHT
		stups = 1.0

func halb() -> Vector2:
	return Vector2(lang * 0.5 + GROSS[stufe] * 0.6, GROSS[stufe] * 1.12)

func laufen(delta: float) -> void:
	if not visible:
		return
	t += delta
	rest -= delta
	stups = maxf(0.0, stups - delta * 6.0)
	if rest < -PLATZT:
		weg()
		return
	if int(t * 12.0) != bild or rest < 0.0:
		bild = int(t * 12.0)
		queue_redraw()

## Gummi: schießt über das Ziel hinaus und federt nach
static func _feder(x: float) -> float:
	return 0.0 if x <= 0.0 else 1.0 - exp(-9.0 * x) * cos(17.0 * x)

func _draw() -> void:
	if stufe < 0:
		return
	var hoch: float = GROSS[stufe]
	var aus := clampf(-rest / PLATZT, 0.0, 1.0)
	var auf := _feder(t * 1.6) * (1.0 + 0.1 * stups)
	var takt := 0 if Film.ruhig else bild % 3
	if aus <= 0.0:
		var r := halb()
		var s := Vector2(auf, auf) * Vector2(1.0 + 0.06 * stups, 1.0 - 0.04 * stups)
		draw_colored_polygon(_fleck(r + Vector2(14, 11), s, takt, Vector2(2, 4)), World.INK)
		draw_colored_polygon(_fleck(r, s, takt, Vector2.ZERO), farbe)
		draw_colored_polygon(_fleck(r * 0.8, s, takt + 1, Vector2.ZERO), farbe.lightened(0.38))
		if stufe > 0:
			_augen(Vector2(0, -r.y * 0.9) * s, hoch * 0.36, s)
	else: # der Fleck zerspringt in Fetzen
		for i in 12:
			var a := TAU * (i + 0.3 * sin(i * 7.0)) / 12.0
			var v := Vector2(cos(a), sin(a))
			var p := v * halb() * (0.8 + 0.9 * sqrt(aus))
			var g := hoch * 0.26 * (1.0 - aus)
			draw_circle(p, g + 4.0 * (1.0 - aus), World.INK)
			draw_circle(p, g, farbe)
	for lage in 2: # erst alle Ränder, dann alle Füllungen
		var x := -lang * 0.5
		for i in wort.length():
			var m := x + breit[i] * 0.5
			x += breit[i]
			var q := m / maxf(1.0, lang * 0.5) # -1 bis 1
			var da := _feder((t - JE * i) * 1.5)
			if da <= 0.01:
				continue
			var wipp := (0.0 if Film.ruhig else 1.0) * sin(bild * 1.4 + i * 1.9)
			var o := Vector2(m, hoch * 0.33 + q * q * hoch * 0.16 + wipp * 2.5 + (4.0 if i % 2 else -4.0))
			var dreh := q * 0.13 + (0.07 if i % 2 else -0.07) + wipp * 0.025
			var sk := Vector2(2.0 - da, da) if da < 1.0 else Vector2(da, 1.0 / da)
			sk *= 1.0 + 0.12 * stups
			if aus > 0.0: # die Buchstaben purzeln hinterher
				o += Vector2(q * 90.0 * aus, -70.0 * aus + 210.0 * aus * aus)
				dreh += (1.6 if i % 2 else -1.6) * aus
				sk *= 1.0 - aus * aus
			if absf(sk.x) < 0.02 or absf(sk.y) < 0.02:
				continue
			draw_set_transform(o, dreh, sk)
			var ab := Vector2(-breit[i] * 0.5, 0.0)
			if lage == 0:
				draw_string_outline(schrift, ab + Vector2(2, 4), wort[i], HORIZONTAL_ALIGNMENT_LEFT, -1, GROSS[stufe], int(hoch * 0.3), World.INK)
			else:
				draw_string(schrift, ab, wort[i], HORIZONTAL_ALIGNMENT_LEFT, -1, GROSS[stufe], CREME)
	draw_set_transform(Vector2.ZERO)

## Tortenaugen gucken oben aus dem Fleck, erst aufgerissen, dann blinzeln sie
func _augen(p: Vector2, g: float, s: Vector2) -> void:
	var zu := 0.12 if bild % 11 == 8 else 1.0
	for seite: float in [-1.0, 1.0]:
		draw_set_transform(p + Vector2(seite * g * 0.82 * s.x, 0), seite * 0.12, Vector2(0.78, 1.15 * zu) * s)
		draw_circle(Vector2.ZERO, g + 3.0, World.INK)
		draw_circle(Vector2.ZERO, g, CREME)
		var m := Vector2(-seite * g * 0.2, g * 0.28)
		draw_circle(m, g * 0.52, World.INK)
		draw_colored_polygon(PackedVector2Array([m, m + Vector2(g * 0.25, -g * 0.6), m + Vector2(g * 0.62, -g * 0.2)]), CREME)
	draw_set_transform(Vector2.ZERO)

## Umriss des Flecks. Jeder Geschmack hat seine eigene Form, damit man ihn auch ohne Lesen erkennt.
func _fleck(r: Vector2, s: Vector2, takt: int, ab: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	const N := 96
	var zacken := 14.0
	for i in N:
		var a := TAU * i / N
		var f := a * zacken / TAU
		var nr := int(f)
		var zufall := fposmod(sin(nr * 12.9 + takt * 4.1 + art) * 43.7, 1.0)
		var spitz := 1.0 - absf(fposmod(f, 1.0) * 2.0 - 1.0)
		var k := 1.0
		match art:
			0: # Flammen, lodern nach oben
				k = 0.86 + spitz * (0.14 + 0.2 * zufall) * (1.7 if sin(a) < 0.0 else 0.5)
			2: # Wolke
				k = 0.88 + 0.2 * sqrt(maxf(0.0, sin(fposmod(f * 0.7, 1.0) * PI)))
			3: # Schleim, tropft unten
				k = 0.98 + 0.05 * sin(a * 5.0 + takt)
				if sin(a) > 0.25:
					k += pow(spitz, 2.0) * (0.12 + 0.4 * zufall)
			5: # Spritzer, runde Finger
				k = 0.84 + pow(sin(fposmod(f, 1.0) * PI), 3.0) * (0.12 + 0.34 * zufall)
			_: # Zackenstern
				k = 0.82 + spitz * (0.26 + 0.26 * zufall)
		pts.append(Vector2(cos(a), sin(a)) * r * k * s + ab)
	return pts

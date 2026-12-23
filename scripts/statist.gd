class_name Statist
extends RefCounted
## Eine Figur im Getümmel. Kein Knoten, nur Haltung und Bild. Gezeichnet werden alle zusammen von schar.gd.
## Sieht von außen aus wie Figur (AnimatedSprite3D): play, frame, modulate, position und so weiter.
## Bosse, Mischungen und Nester haben zu große oder zu seltene Bilder, sie bekommen in echt eine richtige Figur, die alles nachmacht.

class Bewegung: # eine Bewegung aus der tres-Datei
	var erstes := 0 # Zeile im Bilderverzeichnis von schar.gd
	var viele := 1
	var tempo := 1.0
	var schleife := true
	var tief := -1 # das Bild, in dem der Körper am tiefsten steht, siehe trick.gd
	var mitte := PackedVector2Array() # Bildmitte je Bild, in Metern vom Fuß aus, nach rechts schauend

class Teil: # etwas, das an der Figur hängt: Hut oder Strahlenkranz
	var bild := 0 # Zeile im Bilderverzeichnis
	var name: String
	var da := true
	var links := false
	var hinten := false
	var x := Vector2.RIGHT # Achsen und Ort in Metern, vom Fuß der Figur aus und mit ihr gedreht und gedehnt
	var y := Vector2.UP
	var ort := Vector2.ZERO
	var hoehe := 0.0

var sprite_frames: SpriteFrames
var masse: Dictionary
var pixel_size := 1.0
var gang: Dictionary # Name -> Bewegung
var jetzt: Bewegung
var animation: StringName:
	set(a):
		if a != animation:
			animation = a
			jetzt = gang.get(a)
			frame = 0
			rest = 0.0
var frame := 0
var rest := 0.0 # so weit ist das Bild schon abgespielt, 0 bis 1
var laeuft := true
var speed_scale := 1.0
var flip_h := false
var modulate := Color.WHITE
var visible := true
var sorting_offset := 0.0
var x := Vector3.RIGHT
var y := Vector3.UP
var position := Vector3.ZERO
var matt := 1.0 # so dunkel gegenüber der Zeichnung, siehe figuren.gdshader
var hell := 1.0 # nur im Krimi: 0 ist ein Umriss im Dunkeln
var augen := true # nur im Krimi: Augen leuchten im Dunkeln
var samen := 0 # fester Zufall je Figur
var teile: Array[Teil] = []
var echt: Figur
var weg := false

func play(a: StringName) -> void:
	if a != animation:
		animation = a
	elif not laeuft:
		frame = 0
		rest = 0.0
	laeuft = true

func is_playing() -> bool:
	return laeuft

func schau(links: bool) -> void:
	flip_h = links

func queue_free() -> void:
	weg = true
	visible = false
	if echt != null:
		echt.queue_free()

## Spielt die Bewegung weiter, das übernimmt sonst Godot.
func weiter(delta: float) -> void:
	rest += delta * speed_scale * jetzt.tempo
	if rest < 1.0:
		return
	var n := int(rest)
	rest -= n
	n += frame
	if n < jetzt.viele:
		frame = n
	elif jetzt.schleife:
		frame = n % jetzt.viele
	else:
		frame = jetzt.viele - 1
		laeuft = false

## Trägt alles auf die richtige Figur über, tief ist die Achse aus dem Bild heraus.
func nachmachen(tief: Vector3) -> void:
	if echt.visible != visible:
		echt.visible = visible
	if not visible:
		return
	echt.transform = Transform3D(x, y, tief, position)
	if echt.animation != animation:
		echt.animation = animation
	if echt.frame != frame:
		echt.frame = frame
	if echt.flip_h != flip_h:
		echt.schau(flip_h)
	if echt.modulate != modulate:
		echt.modulate = modulate
	echt.sorting_offset = sorting_offset

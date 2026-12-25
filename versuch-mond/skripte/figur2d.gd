class_name Figur2D
extends Node2D
## Eine Figur aus dem Hauptspiel, flach gezeichnet, mit dem Fuß auf dem Nullpunkt.

static var masse := {}
var bild := AnimatedSprite2D.new()
var art := 0
var stufe := 1
var grund := 0.7
var hell := Color.WHITE

static func neu(a: int, s := 1) -> Figur2D:
	var f := von(Regeln.ARTEN[a].bild)
	f.art = a
	f.setz_stufe(s)
	return f

static func von(name_: String) -> Figur2D:
	if masse.is_empty():
		masse = JSON.parse_string(FileAccess.get_file_as_string("res://bild/uebersicht.json"))
	var f := Figur2D.new()
	var m: Dictionary = masse["figuren/" + name_]
	f.bild.sprite_frames = load("res://bild/figuren/%s.tres" % name_)
	f.bild.centered = false
	f.bild.offset = Vector2(-m.fuss[0], -m.fuss[1])
	f.grund = 0.7 * float(m.get("faktor", 1.0))
	f.bild.scale = Vector2.ONE * f.grund
	f.add_child(f.bild)
	f.spiel("warten", true)
	return f

func setz_stufe(s: int) -> void:
	stufe = s
	bild.scale = Vector2.ONE * grund * [1.0, 1.3, 1.65][clampi(s, 1, 3) - 1]

func groesse() -> float:
	return bild.scale.x / grund

func spiel(name_: String, zufall := false, schnell := 1.0) -> void:
	bild.play(name_, schnell)
	if zufall:
		bild.frame = randi() % bild.sprite_frames.get_frame_count(name_)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, 46.0 * groesse(), Color(0.05, 0.03, 0.08, 0.35))

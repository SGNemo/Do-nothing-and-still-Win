class_name Figur
extends AnimatedSprite3D
## Eine Figur, die immer zur Kamera schaut. Ihr Fußpunkt ist position.
## Beispiel: var f := Figur.neu("figuren/skelett", 1.5); add_child(f); f.position = p
## Bewegungen: laufen, warten, angriff, getroffen, sterben. Kessel: glimmt, brodelt, kocht, glueht.
## Orte und Effekte: spielen.

static var ordner := (Figur as Script).resource_path.get_base_dir()
static var liste := {}
var masse: Dictionary

static func neu(name_: String, skelett_hoehe: float) -> Figur:
	if liste.is_empty():
		liste = JSON.parse_string(FileAccess.get_file_as_string(ordner + "/uebersicht.json"))
	var f := Figur.new()
	f.masse = liste[name_]
	f.sprite_frames = load(ordner + "/" + name_ + ".tres")
	f.pixel_size = skelett_hoehe / 112.0 * float(f.masse.get("faktor", 1.0))
	f.centered = false
	f.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	f.shaded = false
	f.no_depth_test = true
	f.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	f.schau(false)
	f.frame_changed.connect(f._rueck)
	f.animation_changed.connect(f._rueck)
	f.play(f.sprite_frames.get_animation_names()[0])
	return f

## Alle Figuren sind nach rechts gezeichnet.
func schau(links: bool) -> void:
	flip_h = links
	_rueck()

## Rückt das Bild an den Fuß. Godot spiegelt zwar den Ausschnitt, aber nicht seinen Platz im Rahmen, und der ist in jedem Bild ein anderer.
## Ohne den Ausgleich rutscht eine Figur, die nach links schaut, neben ihren Schatten.
func _rueck() -> void:
	var fx: float = masse.fuss[0]
	var x := -fx
	if flip_h:
		x = fx - float(masse.bild[0])
		var a := sprite_frames.get_frame_texture(animation, frame) as AtlasTexture
		if a != null:
			x += a.margin.size.x - 2.0 * a.margin.position.x
	var o := Vector2(x, -(masse.bild[1] - masse.fuss[1]))
	if offset != o:
		offset = o

## Bunte Fläche in Metern für einen Kesselstand von 0 (glimmt) bis 3 (glüht).
static func bunt_radius(stufe: float, skelett_hoehe: float) -> float:
	return (190.0 + 95.0 * stufe) / 56.0 * skelett_hoehe

class_name Kinokessel
extends Node2D
## Der Kessel aus dem Run als flaches Bild: steht im Kino auf der Bühne, mit Marotten. Sein Fußpunkt ist position.
## Auch tools/kesselsymbole.gd zeichnet damit die kleinen Bilder fürs Regal.

const FLAECHE := Vector2i(720, 720) # Bildpunkte
const EINHEITEN := 200.0 # so viele Zeicheneinheiten passen hinein
const FUSS := 0.17 # so hoch über dem unteren Rand steht er

var kessel := Kessel.new()
var bild := SubViewport.new()
var cam := Camera3D.new()
var stufe := 1

## zoom: Bildpunkte je Zeicheneinheit
func _init(art: String, stufe_: int, zoom: float) -> void:
	stufe = stufe_
	bild.size = FLAECHE
	bild.transparent_bg = true
	bild.own_world_3d = true
	bild.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(bild)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = EINHEITEN * Kessel.U
	cam.look_at_from_position(Vector3(0, 38, 28), Vector3.ZERO)
	cam.position += cam.basis.y * cam.size * (0.5 - FUSS)
	bild.add_child(cam)
	bild.add_child(kessel)
	kessel.reset(art, PI * 0.5)
	var s := Sprite2D.new()
	s.texture = bild.get_texture()
	s.centered = false
	s.offset = -Vector2(FLAECHE.x * 0.5, FLAECHE.y * (1.0 - FUSS))
	s.scale = Vector2.ONE * zoom * EINHEITEN / FLAECHE.y
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := CanvasItemMaterial.new() # das Bild kommt schon mit seiner Deckkraft malgenommen
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	s.material = m
	add_child(s)

func lauf(delta: float) -> void:
	kessel.update(delta, Vector3.ZERO, PI * 0.5, stufe, 1.0, cam.basis)

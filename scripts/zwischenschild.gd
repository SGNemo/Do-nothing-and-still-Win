class_name Zwischenschild
extends Control
## Kurzes Schild am unteren Rand: wer da kommt und woran man ihn packt. Hält nichts an, der Auftritt läuft dahinter weiter.

const DAUER := 2.6
static var da: Control # dieses Schild oder ein Rauschschild

## Solange es hängt, warten die übrigen Meldungen, sonst liegen sie darunter.
static func haengt() -> bool:
	return is_instance_valid(da) and not da.is_queued_for_deletion()

static func zeig(hud: Hud, art: int, tempo := 1.0) -> void:
	for c in hud.get_children():
		if c is Zwischenschild:
			c.queue_free()
	var z := Zwischenschild.new()
	z.theme = hud.titel.theme if hud.titel.theme != null else Ui.theme()
	hud.add_child(z)
	da = z
	z._auf(art, tempo)

func _auf(art: int, tempo: float) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var k := minf(size.x / 1280.0, size.y / 720.0)
	var t := Requisite.Tafel.new(Vector4(26, 10, 34, 12))
	t.farbe = Color("2a2026")
	t.zier = Color("e6c987")
	t.hohl = true
	t.rad = 13.0
	t.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(t)
	var h := Ui.line(t, 16)
	var bild := TextureRect.new()
	bild.texture = load("res://stil/kino/%s.png" % Zwischenboss.DATEI[art])
	bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bild.custom_minimum_size = Vector2(92, 96)
	bild.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(bild)
	var v := Ui.rows(h, -2)
	v.size_flags_vertical = SIZE_SHRINK_CENTER
	Ui.title(v, Zwischenboss.NAMEN[art], 42, Color("fff3d6"))
	Ui.label(v, Zwischenboss.TRICK[art], 20, Color("e6c987"))
	t.reset_size()
	t.scale = Vector2.ONE * k
	var ziel := Vector2((size.x - t.size.x * k) * 0.5, size.y * 0.775 - t.size.y * k)
	t.position = Vector2(ziel.x, size.y + 20.0)
	t.pivot_offset = Vector2.ZERO
	var tw := create_tween()
	tw.tween_property(t, "position", ziel, 0.4 / tempo).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(DAUER / tempo)
	tw.tween_property(t, "position:y", size.y + 20.0, 0.3 / tempo).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)

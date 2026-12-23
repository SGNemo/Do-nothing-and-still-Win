class_name Feder
extends Node
## Lässt einen Knopf wie im Trickfilm federn: Er duckt sich, springt auf und wippt aus. Feder.an(knopf) genügt.
## Bewegt nur das Bild, nicht den Platz in der Anordnung und nicht die Fläche für die Maus.

var knopf: Control
var x := 0.0 # Streckung: plus lang und schmal, minus platt
var v := 0.0
var dreh := 0.0 # Winkel
var w := 0.0
var ziel := 0.0
var schaukel := 0.0 # wie weit er beim Überfahren schwingt

static func an(k: Control, schwung := 0.02) -> Feder:
	var f := Feder.new()
	f.knopf = k
	f.schaukel = schwung
	k.add_child(f, false, Node.INTERNAL_MODE_BACK)
	k.offset_transform_enabled = true
	k.offset_transform_visual_only = true
	k.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	k.mouse_entered.connect(func() -> void:
		if not (k is BaseButton and (k as BaseButton).disabled):
			f.stoss(1.1, schwung * (12.0 if randf() < 0.5 else -12.0))
			f.ziel = 0.035)
	k.mouse_exited.connect(func() -> void:
		f.ziel = 0.0
		f.set_process(true))
	if k is BaseButton:
		(k as BaseButton).button_down.connect(func() -> void: f.stoss(-3.2))
		(k as BaseButton).button_up.connect(func() -> void: f.stoss(2.4))
	f.set_process(false)
	return f

func stoss(kraft: float, drall := 0.0) -> void:
	v += kraft
	w += drall
	set_process(true)

func _process(delta: float) -> void:
	var d := minf(delta, 0.033)
	v += (-(x - ziel) * 420.0 - v * 15.0) * d
	x += v * d
	w += (-dreh * 300.0 - w * 9.0) * d
	dreh += w * d
	if absf(x - ziel) < 0.0008 and absf(v) < 0.02 and absf(dreh) < 0.0006 and absf(w) < 0.02:
		x = ziel
		v = 0.0
		dreh = 0.0
		w = 0.0
		set_process(false)
	knopf.offset_transform_scale = Vector2(1.0 - x * 0.6, 1.0 + x) if ziel == 0.0 else Vector2(1.0 + ziel - (x - ziel) * 0.6, 1.0 + x)
	knopf.offset_transform_rotation = dreh

class_name Effekte
extends Node2D
## Staub, Sterne, Flugspur und kleine Wörter. Alles in Weltkoordinaten.

var dinge: Array = []
var spur: Array = [] # [Punkt, Farbe]
var font: Font = load("res://bild/lobster.ttf")

func leer() -> void:
	dinge.clear()
	spur.clear()
	for k in get_children():
		k.queue_free()

func staub(p: Vector2, n: int, kraft := 1.0, farbe := Color("f3ead6")) -> void:
	for i in n:
		var w := randf_range(-PI, 0.0)
		dinge.append({"p": p, "v": Vector2(cos(w) * 260, sin(w) * 170) * kraft * randf_range(0.4, 1.0), "r": randf_range(9, 24) * sqrt(kraft), "t": 0.0, "d": randf_range(0.35, 0.7), "c": farbe, "form": 0})

func sterne(p: Vector2, n: int, farbe: Color, kraft := 1.0) -> void:
	for i in n:
		dinge.append({"p": p, "v": Vector2.from_angle(randf() * TAU) * randf_range(160, 620) * kraft, "r": randf_range(9, 20), "t": 0.0, "d": randf_range(0.4, 0.9), "c": farbe, "form": 1})

func ring(p: Vector2, r: float, farbe: Color) -> void:
	dinge.append({"p": p, "v": Vector2.ZERO, "r": r, "t": 0.0, "d": 0.35, "c": farbe, "form": 2})

func strahlen(p: Vector2, r: float) -> void:
	dinge.append({"p": p, "v": Vector2.ZERO, "r": r, "t": 0.0, "d": 0.28, "c": Color("fffbe8"), "form": 3})

func wort(p: Vector2, text: String, farbe: Color, gross := 46) -> void:
	dinge.append({"p": p, "v": Vector2(0, -110), "r": gross, "t": 0.0, "d": 1.25, "c": farbe, "form": 4, "text": text})

func konfetti(p: Vector2, n: int) -> void:
	for i in n:
		dinge.append({"p": p + Vector2(randf_range(-60, 60), 0), "v": Vector2(randf_range(-420, 420), randf_range(-1000, -300)), "r": randf_range(7, 13), "t": 0.0, "d": randf_range(1.2, 2.2), "c": [Color("f0402c"), Color("ffd21e"), Color("24e0f0"), Color("74e048"), Color("ffbfe0")][i % 5], "form": 5})

func bild(name_: String, p: Vector2, s: float) -> void:
	var a := AnimatedSprite2D.new()
	a.sprite_frames = load("res://bild/%s.tres" % name_)
	a.position = p
	a.scale = Vector2.ONE * s
	var n := a.sprite_frames.get_animation_names()[0]
	a.sprite_frames.set_animation_loop(n, false)
	a.animation_finished.connect(a.queue_free)
	add_child(a)
	a.play(n)

func _process(dt: float) -> void:
	for d in dinge:
		d.t += dt
		d.p += d.v * dt
		if d.form == 5:
			d.v.y += 900.0 * dt
			d.v.x *= exp(-dt * 1.2)
		elif d.form != 4:
			d.v *= exp(-dt * 4.0)
		else:
			d.v *= exp(-dt * 2.5)
	dinge = dinge.filter(func(d): return d.t < d.d)
	queue_redraw()

func _draw() -> void:
	var z: float = 1.0 / get_parent().scale.x
	for i in spur.size():
		if i % 2 == 0:
			draw_circle(spur[i][0], 6.5 * z, Welt.TUSCHE)
			draw_circle(spur[i][0], 4.2 * z, spur[i][1])
	for d in dinge:
		var u: float = d.t / d.d
		match d.form:
			0:
				var r: float = d.r * (0.5 + u) * (1.0 - u * u)
				draw_circle(d.p, r + 3, Welt.TUSCHE)
				draw_circle(d.p, r, d.c)
			1:
				Welt._stern(self, d.p, d.r * (1.0 - u) * 1.5 + 4, Welt.TUSCHE)
				Welt._stern(self, d.p, d.r * (1.0 - u) * 1.5, d.c)
			2:
				draw_arc(d.p, d.r * (0.3 + u), 0, TAU, 40, Welt.TUSCHE, 16 * (1 - u) + 4, true)
				draw_arc(d.p, d.r * (0.3 + u), 0, TAU, 40, d.c, 12 * (1 - u) + 1, true)
			3:
				for i in 14:
					var w := i * TAU / 14 + 0.2
					var a: float = d.r * (0.45 + u * 0.5)
					var b: float = d.r * (0.8 + u * (0.7 if i % 2 else 1.1))
					draw_line(d.p + Vector2.from_angle(w) * a, d.p + Vector2.from_angle(w) * b, Welt.TUSCHE, 13 * (1 - u) + 1)
					draw_line(d.p + Vector2.from_angle(w) * a, d.p + Vector2.from_angle(w) * b, d.c, 7 * (1 - u) + 1)
			4:
				var s: float = z * minf(1.0, u * 9.0) * (1.0 + 0.25 * maxf(0.0, 1.0 - u * 7.0))
				var b := font.get_string_size(d.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(d.r)).x
				draw_set_transform(d.p, -0.05, Vector2.ONE * s)
				var c := Color(d.c, minf(1.0, (1.0 - u) * 4.0))
				draw_string_outline(font, Vector2(-b / 2, 0), d.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(d.r), 14, Color(Welt.TUSCHE, c.a))
				draw_string(font, Vector2(-b / 2, 0), d.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(d.r), c)
				draw_set_transform(Vector2.ZERO)
			5:
				draw_set_transform(d.p, d.t * 9.0 + d.r, Vector2(1.0, 0.4 + 0.6 * absf(sin(d.t * 8))))
				draw_rect(Rect2(-d.r, -d.r * 0.6, d.r * 2, d.r * 1.2), Color(d.c, minf(1.0, (1 - u) * 3)))
				draw_set_transform(Vector2.ZERO)

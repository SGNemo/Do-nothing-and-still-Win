extends SceneTree
## Kleine Bilder der vier Kessel fürs Regal, die Anzeigen und die Schlusstafel: stil/kino/topf-*.png, 168 mal 144.
## xvfb-run -a godot --path . -s tools/kesselsymbole.gd, danach --import

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	for pot: Dictionary in Meta.POTS:
		var k := Kinokessel.new(pot.bild, 1, 1.0)
		k.kessel.nur_topf = true
		root.add_child(k)
		var gaeste: Array[Color] = [World.TROOP_COLOR[0], World.TROOP_COLOR[2], World.TROOP_COLOR[6]]
		for i in 60:
			k.kessel.wesen.regel(1, 0, gaeste, 0)
			k.kessel.blink = 1.0
			k.lauf(0.03)
			k.kessel.wolken.clear()
			if i > 56:
				await process_frame
		await RenderingServer.frame_post_draw
		var b := k.bild.get_texture().get_image()
		b.convert(Image.FORMAT_RGBA8)
		for y in b.get_height(): # Deckkraft wieder herausrechnen
			for x in b.get_width():
				var c := b.get_pixel(x, y)
				if c.a > 0.0:
					b.set_pixel(x, y, Color(c.r / c.a, c.g / c.a, c.b / c.a, c.a))
		b = b.get_region(b.get_used_rect())
		var q := minf(168.0 / b.get_width(), 144.0 / b.get_height())
		b.resize(int(b.get_width() * q), int(b.get_height() * q), Image.INTERPOLATE_LANCZOS)
		var out := Image.create_empty(168, 144, false, Image.FORMAT_RGBA8)
		out.blit_rect(b, Rect2i(Vector2i.ZERO, b.get_size()), Vector2i((168 - b.get_width()) / 2, 144 - b.get_height()))
		out.save_png("res://stil/kino/topf-%s.png" % pot.id)
		k.queue_free()
	quit()

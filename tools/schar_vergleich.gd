extends SceneTree
## Prüft das gebündelte Zeichnen (scripts/schar.gd): nimmt dasselbe Bild zweimal auf, einmal gebündelt, einmal mit einzelnen Figuren von Godot.
## Aufruf: xvfb-run -a godot --path . --audio-driver Dummy --resolution 1280x720 --fixed-fps 30 --script tools/schar_vergleich.gd -- auto=Vielfalt "keep=immer auslassen" seed=3 ab=1170 bilder=60,120 ordner=/tmp/x [truppen=… wave=… welt=…]
const FEIND := "shader_type spatial; render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled; uniform sampler2D bild : source_color, filter_linear_mipmap; uniform float matt; void fragment() { vec4 c = texture(bild, UV); vec3 s = OUTPUT_IS_SRGB ? c.rgb : pow(max(c.rgb, vec3(0.0)), vec3(1.0 / 2.2)); vec3 o = s * COLOR.rgb * mix(matt, 1.0, smoothstep(0.18, 0.4, s.r - max(s.g, s.b))); ALBEDO = OUTPUT_IS_SRGB ? o : pow(max(o, vec3(0.0)), vec3(2.2)); ALPHA = c.a * COLOR.a; }"
var main: Node
var opt := {}
var bilder: Array[int] = []
var n := 0
var laeuft := false

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	for b: String in opt.bilder.split(","):
		bilder.append(int(b))
	DirAccess.make_dir_recursive_absolute(opt.ordner)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func _process(_delta: float) -> bool:
	if laeuft:
		return false
	n += 1
	RenderingServer.render_loop_enabled = n < 4 or n in bilder # gezeichnet wird nur, was verglichen wird
	if n in bilder:
		laeuft = true
		_vergleiche()
	return false

func _aufnahme() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func _vergleiche() -> void:
	var w: World = main.world
	main.process_mode = Node.PROCESS_MODE_DISABLED
	await process_frame
	var a: Image = await _aufnahme()
	var neu: Array[Node3D] = []
	var auge := w.cam.get_camera_transform().origin
	var feind := Shader.new()
	feind.code = FEIND
	for z in w.schar.zuege:
		z.visible = false
	for s in w.schar.leute:
		if s.echt != null or not s.visible or s.weg:
			continue
		var name := ""
		for k: String in w.schar.rahmen:
			if w.schar.rahmen[k] == s.sprite_frames:
				name = k
		var f := w._figure("figuren/" + name)
		w.unit_root.add_child(f)
		neu.append(f)
		f.animation = s.animation
		f.frame = s.frame
		f.speed_scale = 0.0
		f.schau(s.flip_h)
		f.modulate = s.modulate
		f.sorting_offset = s.sorting_offset
		f.transform = Transform3D(s.x, s.y, w.trick.bz, s.position)
		var nacht := w is KrimiWelt
		if nacht and s.matt < 1.0 or s.matt < 1.0 or s.hell < 1.0:
			var m := ShaderMaterial.new()
			m.shader = load("res://stil/shader/nacht_figur.gdshader") if nacht else feind
			m.set_shader_parameter("bild", (f.sprite_frames.get_frame_texture(f.animation, 0) as AtlasTexture).atlas)
			m.set_shader_parameter("matt", s.matt)
			if nacht:
				m.set_shader_parameter("hell", s.hell)
				m.set_shader_parameter("augen", 1.0 if s.augen else 0.0)
			f.material_override = m
		var m2 := s.jetzt.mitte[s.frame] # Godot kennt den Rahmen des neuen Bilds erst im nächsten Durchlauf
		var mitte := s.position + s.x * (-m2.x if s.flip_h else m2.x) + s.y * m2.y
		var i := 0
		for t in s.teile:
			if t.da:
				var b := w.rang._bild(t.name, World.UNITS)
				Rang._wende(b, t.links)
				b.modulate = s.modulate
				f.add_child(b)
				b.transform = Transform3D(Vector3(t.x.x, t.x.y, 0), Vector3(t.y.x, t.y.y, 0), Vector3(0, 0, 1), Vector3(t.ort.x, t.ort.y, 0))
				b.sorting_offset = auge.distance_to(b.global_position) - auge.distance_to(mitte) + f.sorting_offset + (-0.02 if t.hinten else 0.02 + 0.01 * i)
				i += 1
	var b: Image = await _aufnahme()
	for f in neu:
		f.free()
	for z in w.schar.zuege.slice(0, w.schar.gezeichnet):
		z.visible = true
	var c: Image = await _aufnahme()
	c.convert(Image.FORMAT_RGB8)
	c.save_png("%s/%04d-nochmal.png" % [opt.ordner, n])
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	var m: Dictionary = a.compute_image_metrics(b, false)
	a.save_png("%s/%04d-gebuendelt.png" % [opt.ordner, n])
	b.save_png("%s/%04d-einzeln.png" % [opt.ordner, n])
	print("Bild %d: %d Figuren in %d Zügen, Abweichung im Mittel %.4f, zweimal gebündelt %.4f von 255" % [n, neu.size(), w.schar.gezeichnet, m.mean, a.compute_image_metrics(c, false).mean]) # liegen Knalle genau aufeinander, ist ihre Reihenfolge bei Godot jedes Mal Zufall
	main.process_mode = Node.PROCESS_MODE_INHERIT
	laeuft = false
	if n >= bilder.max():
		quit()

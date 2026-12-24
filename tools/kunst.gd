extends SceneTree
## Bilder vom Skill eines Kessels: wartet, bis er zum wievielten Mal auslöst, und speichert einige Bilder danach. Aufruf siehe kunst.sh
var n := 0
var ordner := ""
var nach: Array[int] = []
var malen := 0
var mal := 1
var ab := -1

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"ordner":
				ordner = v
			"mal":
				mal = int(v)
			"nach":
				for b in v.split(","):
					nach.append(int(b))
	change_scene_to_file("res://main.tscn")
	process_frame.connect(_bild)

func _bild() -> void:
	n += 1
	var sim: Sim = current_scene.get("sim") if current_scene != null else null
	if ab < 0 and sim != null and n > 100: # vorher ist noch die Blende zu
		if malen == 0:
			malen = sim.kunst_zahl + mal
		if sim.kunst_zahl >= malen:
			ab = n
	var q := n - ab
	RenderingServer.render_loop_enabled = n < 4 or ab >= 0 and nach.any(func(b: int) -> bool: return q >= b - 1 and q <= b)
	if ab >= 0 and nach.has(q):
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%03d.jpg" % [ordner, q], 0.92)
		if q >= nach.max():
			quit()

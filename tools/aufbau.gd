extends SceneTree
## Bilder eines Aufbaus mitten im Kampf, schnell: Gezeichnet wird nur, was gespeichert wird. Aufruf siehe aufbau.sh
var n := 0
var ordner := ""
var bilder: Array[int] = []

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ordner="):
			ordner = a.get_slice("=", 1)
		elif a.begins_with("bilder="):
			for b in a.get_slice("=", 1).split(","):
				bilder.append(int(b))
		elif a.begins_with("art="): # jeder Treffer wirkt so, Nummern wie das enum in reaktion.gd
			Reaktion.zwang = int(a.get_slice("=", 1))
	change_scene_to_file("res://main.tscn")
	process_frame.connect(_bild)

func _bild() -> void:
	n += 1
	RenderingServer.render_loop_enabled = n < 4 or bilder.any(func(b: int) -> bool: return n >= b - 1 and n <= b)
	if bilder.has(n):
		var k := n
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [ordner, k], 0.92)
		if k >= bilder.max():
			quit()

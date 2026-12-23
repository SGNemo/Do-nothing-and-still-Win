extends SceneTree
## Prüft Größe und Platz des kleinen Fensters auf erdachten Monitoren:
## godot --headless --path . --script tools/fenster.gd

func _init() -> void:
	var bad := 0
	# Name, ganzer Monitor (Lage und Größe), freie Fläche ohne Taskleiste, Skalierung
	for m: Array in [
		["1080p", Rect2i(0, 0, 1920, 1080), Rect2i(0, 0, 1920, 1032), 1.0],
		["1440p", Rect2i(0, 0, 2560, 1440), Rect2i(0, 0, 2560, 1392), 1.0],
		["links davon", Rect2i(-1920, 200, 1920, 1080), Rect2i(-1920, 200, 1920, 1080), 1.0],
		["Ultrawide", Rect2i(0, 0, 5120, 1440), Rect2i(0, 0, 5120, 1392), 1.0],
		["4K 150 %", Rect2i(2560, -300, 3840, 2160), Rect2i(2560, -300, 3840, 2088), 1.5],
		["Hochkant", Rect2i(0, 0, 1080, 1920), Rect2i(0, 0, 1080, 1872), 1.0],
		["Laptop", Rect2i(0, 0, 1366, 768), Rect2i(0, 40, 1366, 728), 1.0],
		["Laptop 200 %", Rect2i(0, 0, 1920, 1080), Rect2i(0, 0, 1920, 984), 2.0]]:
		var line := ""
		for step in Fenster.SHARE.size():
			var size := Fenster.size_for(m[1].size, m[2].size, m[3], step)
			line += "  %dx%d" % [size.x, size.y]
			for x: float in [0.0, 0.37, 1.0]:
				for y: float in [0.0, 0.62, 1.0]:
					var pos := Fenster.spot(m[2], size, x, y, m[3])
					var back := Fenster.share_of(m[2], size, pos, m[3])
					var again := Fenster.spot(m[2], size, back.x, back.y, m[3])
					if not m[2].encloses(Rect2i(pos, size)) or absi(again.x - pos.x) > 1 or absi(again.y - pos.y) > 1:
						bad += 1
						print("FEHLER ", m[0], " Stufe ", step, " bei ", x, ", ", y, ": ", pos, " ", size, " zurück ", again)
			# weit draußen losgelassen: muss ganz auf den Monitor zurück
			for away: Vector2i in [Vector2i(-9000, -9000), Vector2i(9000, 9000)]:
				var s := Fenster.share_of(m[2], size, m[2].position + away, m[3])
				if not m[2].encloses(Rect2i(Fenster.spot(m[2], size, s.x, s.y, m[3]), size)):
					bad += 1
					print("FEHLER ", m[0], " Stufe ", step, " von weit draußen")
		print(m[0], line)
	print("Fenster: ", "in Ordnung" if bad == 0 else "%d Fehler" % bad)
	quit(1 if bad else 0)

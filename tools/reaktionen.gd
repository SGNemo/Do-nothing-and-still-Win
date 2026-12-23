extends SceneTree
## Bühne für die Reaktionen der Gegner: je Trefferart zwei Gegner, vorn wird einer nur getroffen, hinten fällt einer um. Aufruf siehe reaktionen.sh
## arten=0,1,2 (Nummern wie das enum in reaktion.gd), figur=0 (Gegner), runden=3
var n := 0
var opt := {"arten": "0,1,2,3,4,5", "figur": "0", "runden": "3", "ordner": ""}
var arten: Array[int] = []
var main: Node
var w: World
const RUNDE := 54
const VOR := 75

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	for a: String in opt.arten.split(","):
		arten.append(int(a))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	process_frame.connect(_bild)

func _bild() -> void:
	n += 1
	if n < 4:
		return
	if n == 4:
		main.set_process(false)
		w = main.world
		w.kettle.visible = false
		w.sim.troops.clear()
		w.sim.minions.clear()
		main.hud.root.visible = false
	if n < VOR: # erst wenn die Farbe da ist
		w.draw(1.0 / 30.0, 1.0, true)
		return
	var k := (n - VOR) % RUNDE
	if k == 0:
		if (n - VOR) / RUNDE >= int(opt.runden):
			quit()
			return
		w.sim.enemies.clear()
		for a in arten.size() * 2:
			var x := ((a / 2) - (arten.size() - 1) * 0.5) * 4.1
			var e := w.sim._spawn(int(opt.figur), w.sim.kp + Vector2(x, 3.6 if a % 2 == 0 else -2.0))
			e.emerge = 0.0
			e.cd = 9.0
		w.sim.events.clear()
		w.trick.gags = 0
	elif k == 8:
		var i := 0
		for e in w.sim.enemies.duplicate():
			var s: World.Show = w.shows[e.id]
			Reaktion.zwang = arten[i / 2]
			s.z.src = Sim.SRC_SCHLEIM
			s.z.seite = 1.0 if i % 4 < 2 else -1.0
			if i % 2 == 0:
				w.trick.treffer(s, Sim.SRC_SCHLEIM, true)
			else:
				s.z.tod = w.reaktion.todesart(s, Sim.SRC_SCHLEIM, e.kind == Sim.KOLOSS)
				w.sim.enemies.erase(e)
			i += 1
	w.draw(1.0 / 30.0, 1.0, true)
	if opt.ordner != "" and k in [11, 16, 21, 26, 32, 40]:
		var name := "%s/%04d.jpg" % [opt.ordner, n]
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(name, 0.92)

extends SceneTree
## Bühne für die Angriffe der zwölf Truppen: Jede hat einen Gegner vor sich, der nicht umfällt. Nachladezeiten wie in sim.gd bei Tempo 1. Aufruf siehe angriffe.sh
const LADEN := [0.8, 1.6, 1.1, 1.4, 0.3, 0.4, 0.5, 0.35, 1.3, 1.7, 2.3, 1.9]
const MELDET := [Sim.SKELETT, Sim.GOLEM, Sim.KRAEHEN, Sim.MOPS, Sim.HASE, Sim.KRAKE, Sim.HUHN]
const VOR := 75
var n := 0
var opt := {"arten": "0,3,1,2", "stufen": "1,2,3,4", "dauer": "60", "ordner": "", "bilder": ""}
var main: Node
var w: World
var leute: Array[Sim.Unit] = []
var opfer: Array[Sim.Unit] = []
var orte: Array[Vector2] = []
var stufen: PackedStringArray
var bilder: PackedStringArray

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	stufen = opt.stufen.split(",")
	bilder = opt.bilder.split(",")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	process_frame.connect(_bild)

func _aufbau() -> void:
	main.set_process(false)
	w = main.world
	var s := w.sim
	s.troops.clear()
	s.minions.clear()
	s.enemies.clear()
	s.events.clear()
	main.hud.root.visible = false
	w.kettle.visible = false
	w.summoner.modulate.a = 0.0
	var arten: PackedStringArray = opt.arten.split(",")
	for i in arten.size():
		var spalten := mini(4, arten.size())
		var p: Vector2 = s.kp + Vector2((i % spalten - (spalten - 1) * 0.5) * 5.6 - 1.0, 2.6 if i < spalten else -4.0)
		var k := int(arten[i])
		s.count[k] = 1
		s.level[k] = int(stufen[0])
		var u := Sim.Unit.new()
		u.id = 90000 + i
		u.kind = k
		u.pos = p
		u.prev = p
		u.hp = 100.0
		u.max_hp = 100.0
		u.home = 2.6
		u.cd = LADEN[k] * (0.4 + 0.15 * i)
		s.troops.append(u)
		leute.append(u)
		orte.append(p)
		var weit := 4.0 if k in [Sim.IRRLICHT, Sim.SCHLEIM, Sim.KRAKE] else 1.9
		var e: Sim.Unit = s._spawn(0, p + Vector2(weit, 0.0))
		e.emerge = 0.0
		opfer.append(e)
		u.target = e

func _regeln(dt: float) -> void:
	for i in leute.size():
		var u := leute[i]
		var e := opfer[i]
		u.prev = u.pos
		e.prev = e.pos
		e.hp = e.max_hp
		u.cd = maxf(0.0, u.cd - dt)
		if u.air > 0.0:
			u.air -= dt
			u.pos = u.from.lerp(u.goal, clampf(1.0 - u.air / u.air_t, 0.0, 1.0))
			if u.air <= 0.0:
				w.play({"e": "blast", "pos": u.pos, "r": 2.4, "src": Sim.SRC_SCHLEIM})
				_trifft(e, u.kind)
				u.pos = orte[i]
				u.prev = u.pos
				u.hold = 0.0
				u.cd = LADEN[u.kind]
			continue
		if u.kind == Sim.MOPS and u.hold > 0.0:
			u.hold -= dt
			u.pos += u.vel * dt
			if u.pos.distance_to(e.pos) < 0.6 and not u.done.has(e.id):
				u.done[e.id] = true
				_trifft(e, u.kind)
			if u.hold <= 0.0:
				u.pos = orte[i]
				u.prev = u.pos
				u.cd = LADEN[u.kind]
			continue
		if u.cd > 0.0:
			continue
		u.cd = LADEN[u.kind]
		if u.kind == Sim.SCHLEIM:
			u.from = u.pos
			u.goal = e.pos
			u.air_t = 0.85
			u.air = 0.85
			u.hoehe = 2.6
			u.hold = 1.0
			continue
		if u.kind == Sim.MOPS:
			u.vel = Vector2(7.0, 0.0)
			u.hold = 0.55
			u.done = {}
		if u.kind in MELDET:
			w.play({"e": "swing", "id": u.id})
		if u.kind != Sim.MOPS:
			_trifft(e, u.kind)

func _trifft(e: Sim.Unit, k: int) -> void:
	w.play({"e": "hurt", "id": e.id, "src": k + 1})

func _bild() -> void:
	n += 1
	if n < 4:
		return
	if n == 4:
		_aufbau()
	if n >= VOR:
		var r := (n - VOR) / int(opt.dauer)
		if r >= stufen.size():
			quit()
			return
		for u in leute:
			w.sim.level[u.kind] = int(stufen[r])
		_regeln(w.pace / 30.0)
	w.weit = float(opt.get("nah", 0.62))
	w.draw(1.0 / 30.0, 1.0, true)
	if opt.ordner != "" and str(n) in bilder:
		var name := "%s/%04d.jpg" % [opt.ordner, n]
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(name, 0.92)

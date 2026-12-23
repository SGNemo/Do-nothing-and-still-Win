class_name WesternWelt
extends World
## Welt 2 im Bild: Wüste, Gleis, Waggons. Regeln stehen in western.gd.

const WAGON_SCALE := 1.22
const LIFT := 1.6 # so hoch steht man auf der Ladefläche
const ROT := Color("ff4a2e")
const BAR := Vector2(3.4, 0.34)
const FOE: Array[String] = ["gegner-western-kaktus", "gegner-western-revolver", "gegner-western-pulverfass", "boss-western-gegenzug", "", "boss-western-abkuppler", "boss-western-duellant"]
const FOE_RISEN: Array[String] = ["auferstanden-western-kaktus", "auferstanden-western-revolver", "auferstanden-western-pulverfass"]

class Car: # ein Waggon auf dem Bildschirm
	var body: Sprite3D
	var rope: Sprite3D
	var bar: Sprite3D
	var fill: Sprite3D
	var flash := 0.0
	var puff := 0.0
	var size := 0.1
	var life := 1.0

var west: Western
var cars: Array[Car] = []
var lifts := {} # id -> wie weit oben auf der Ladefläche
var white: ImageTexture

func _ready() -> void:
	super()
	var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	im.fill(Color.WHITE)
	white = ImageTexture.create_from_image(im)
	for n: String in FOE + FOE_RISEN + ["gegner-western-reiter", "gegner-western-gold"]:
		if n != "" and not n.begins_with("boss"):
			held[n] = load("res://stil/figuren/%s.tres" % n)

func _ground() -> String:
	return "res://stil/shader/boden_wueste.gdshader"

func _scene_names() -> Array[String]:
	return ["western-saeule", "western-saeule", "western-schaedel", "western-laeufer", "western-rad", "western-tafel-2", "western-tafel-1", "stein"]

func _scene_foot() -> float:
	return 36.0

func _may_stand(at: Vector3) -> bool: # Das Gleis bleibt frei
	return absf(at.z) > 4.5

func _ahead() -> Vector3: # je länger der Zug, desto weiter nach hinten, beim Gegenzug wieder nach vorn
	var tail := -3.0 * west.wagons.size() + 1.0
	if west.boss == null:
		return Vector3(tail, 0, 0)
	return Vector3(minf(tail, (west.boss.pos.x - west.kp.x) * 0.52) if west.boss.kind == Sim.DECKEL else (3.0 if west.boss.kind == Sim.BOSS else tail * 0.4 + 2.0), 0, 0)

func start(s: Sim) -> void:
	west = s
	super(s)
	for c in cars:
		for n: Node in [c.body, c.rope, c.bar, c.fill]:
			n.queue_free()
	cars.clear()
	lifts.clear()

func _name_of(u: Sim.Unit, enemy: bool) -> String:
	if enemy and FOE[u.kind] != "":
		if u.kind == Sim.SCHLAEGER and u.look == Western.REITER:
			return "figuren/" + ("gegner-western-gold" if u.chest else "gegner-western-reiter")
		return "figuren/" + FOE[u.kind]
	if not enemy and u.kind == Sim.DIENER:
		return "figuren/" + FOE_RISEN[clampi(u.look, 0, 2)]
	return super(u, enemy)

func _place(u: Sim.Unit, enemy: bool, delta: float, alpha: float, moving: bool) -> void:
	super(u, enemy, delta, alpha, moving)
	if enemy or u.kind >= Sim.ALL_KINDS or u.dead > 0.0:
		lifts.erase(u.id)
		return
	var up := 1.0 if u.air <= 0.0 and west.rolling(west.seat(u) / Western.SEATS) and u.pos.distance_squared_to(west.seat_pos(u)) < 1.2 else 0.0
	lifts[u.id] = move_toward(lifts.get(u.id, 0.0), up, delta * 5.0)
	var s: Show = shows[u.id]
	s.f.position.y += LIFT * smoothstep(0.0, 1.0, lifts[u.id])

func draw(delta: float, alpha: float, moving: bool) -> void:
	super(delta, alpha, moving)
	if west == null:
		return
	while cars.size() < west.wagons.size():
		cars.append(_car(cars.size()))
	for i in cars.size():
		_draw_car(cars[i], i, delta)
	if cars.size() > 0: # abgekuppelt: das Seil ist ab
		cars[0].rope.visible = west.loose > 0 or west.drag < 0.6

## Beim Duell zeigen rote Ringe, wer gemeint ist. Der große zieht sich zu, bis es knallt.
func _draw_ground_marks() -> void:
	super()
	if west == null or west.duel <= 0.0 or west.boss == null:
		return
	var s: Show = shows.get(west.boss.id)
	if s != null:
		_ring_at(s.feet, 1.8 + 5.0 * west.duel / Western.DRAW, ROT)
		_ring_at(s.feet, 1.8, ROT)
	for u in west.troops:
		if u.kind == west.duel_kind and u.dead <= 0.0 and shows.has(u.id):
			_ring_at(shows[u.id].feet, 1.1 + 0.15 * sin(t * 9.0), ROT)

func _sprite(tx: Texture2D, prio: int) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tx
	s.pixel_size = UNITS
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.no_depth_test = true
	s.render_priority = prio
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(s)
	return s

func _car(i: int) -> Car:
	var c := Car.new()
	c.body = _sprite(load("res://stil/landschaft/western-wagen-%d.png" % (i % 3 + 1)), 0)
	c.body.offset = Vector2(0, 46) # Radlinie auf dem Gleis
	c.rope = _sprite(load("res://stil/landschaft/western-seil.png"), 0)
	c.rope.visible = i == 0
	c.bar = _sprite(white, 3)
	c.bar.modulate = INK
	c.fill = _sprite(white, 4)
	return c

func _draw_car(c: Car, i: int, delta: float) -> void:
	var w := west.wagons[i]
	var broken := w.broken > 0.0
	var p := kpos + v3(west.wagon_pos(i) - west.kp)
	c.size = lerpf(c.size, 1.0, minf(1.0, delta * 6.0))
	c.flash = maxf(0.0, c.flash - delta)
	var bump := 0.0 if broken else 0.06 * absf(sin(p.x * 2.1))
	c.body.position = p + Vector3(0, bump, 0)
	c.body.scale = Vector3.ONE * WAGON_SCALE * c.size
	c.body.modulate = Color(0.42, 0.38, 0.38) if broken else (Color(1.6, 1.5, 1.5) if c.flash > 0.0 else Color.WHITE)
	_shadow(p + Vector3(0, 0, 0.3), 7.0)
	c.rope.position = p + Vector3(5.2, 1.2, 0.05)
	c.life = lerpf(c.life, w.hp / w.max_hp, minf(1.0, delta * 8.0))
	var part := 1.0 - minf(1.0, w.broken / west.repair_time()) if broken else c.life # kaputt: der Balken zeigt die Reparatur
	c.bar.visible = broken or part < 0.97
	c.fill.visible = c.bar.visible
	if c.bar.visible:
		var at := p + Vector3(0, 0.1, 2.0)
		c.bar.position = at
		c.bar.scale = Vector3((BAR.x + 0.16) / 4.0 / UNITS, (BAR.y + 0.16) / 4.0 / UNITS, 1)
		c.fill.position = at + Vector3((part - 1.0) * BAR.x * 0.5, 0, 0)
		c.fill.scale = Vector3(maxf(0.01, part) * BAR.x / 4.0 / UNITS, BAR.y / 4.0 / UNITS, 1)
		c.fill.modulate = Color("b9b2aa") if broken else (Color("74e048") if part > 0.5 else (Color("ffc21e") if part > 0.25 else Color("ff4a2e")))
	if broken:
		c.puff -= delta
		if c.puff <= 0.0:
			c.puff = 0.9
			_fx("explosion-gegner", p + Vector3(randf_range(-2.0, 2.0), 2.4, 0.2), 0.8)

func _hit_part(p: Vector3) -> void:
	_fx("treffer-gegner", p + Vector3(randf_range(-2.4, 2.4), randf_range(0.8, 2.0), 0.4), 0.9)

func play(ev: Dictionary) -> void:
	match ev.e:
		"throw": # Kugeln fliegen flach und schnell
			_drop(v3(ev.from, 2.2), v3(ev.to, 1.6), INK, 0.5, 0.32, 0.1)
		"wagonhit":
			if ev.i < cars.size() and cars[ev.i].flash <= 0.0:
				cars[ev.i].flash = 0.09
				if randf() < 0.4:
					_hit_part(cars[ev.i].body.position)
		"wagonbroke":
			var p := v3(west.wagon_pos(ev.i), 1.2)
			_fx("explosion-gegner", p, 3.4)
			for i in 16:
				_splat(p, [Color("c99a62"), Color("8a5a34")][i % 2], 4.0, 0.6)
			shake = 1.0
		"wagon", "repaired":
			var p := v3(west.wagon_pos(ev.i), 1.2)
			_fx("kraft-gold", p, 3.0)
			for i in 10:
				_splat(p, DROPS[i % 5], 3.0, 0.5)
		"boom":
			trick.knall = ev.pos
			_fx("explosion-gegner", v3(ev.pos, 1.2), 3.4)
			_fx("explosion-gold", v3(ev.pos, 1.0), 2.4)
			trick.klecks(v3(ev.pos), 5.0, INK)
			trick.staub(v3(ev.pos), 3.0, 6)
			shake = maxf(shake, 0.6)
		"duelwon":
			_fx("explosion-gold", v3(ev.pos, 2.4), 3.6)
			trick.staub(v3(ev.pos), 3.4, 6)
			shake = 1.0
			kettle.freu(1.4)
		"duellost":
			_fx("treffer-gegner", v3(ev.pos + Vector2(-2.4, 0), 2.6), 2.4)
			shake = 1.0
			bosse.alle("spott")
			kettle.weh(1.0)
		"hook":
			var p := v3(west.wagon_pos(ev.i) + Vector2(3.4, 0), 1.0)
			_fx("treffer-gegner", p, 2.4)
			_fx("welle-gegner", p, 2.4)
			shake = 0.9
			kettle.schreck(1.4)
		"unhook":
			_fx("explosion-gold", v3(ev.pos, 1.6), 3.2)
			trick.staub(v3(ev.pos), 3.4, 6)
			shake = 0.9
		"gold", "goldgone":
			pass
		"pushed":
			_fx("explosion-gold", v3(ev.pos, 2.0), 3.6)
			shake = 1.0
		"crash":
			_fx("explosion-gegner", kpos + Vector3(4.0, 2.0, 0), 4.5)
			_fx("treffer-gegner", kpos + Vector3(3.0, 3.0, 0), 3.0)
			shake = 1.6
			bosse.alle("spott")
			kettle.weh(1.2)
		_:
			super(ev)

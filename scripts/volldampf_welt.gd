class_name VolldampfWelt
extends DammbruchWelt
## Der fahrende Zug im Bild. Regeln stehen in volldampf.gd.

const WAGEN_GROSS := 1.22
const ROT := Color("ff4a2e")
const DACH := 1.6 # so hoch steht man auf der Ladefläche
const BANDE_OBEN := 0.35 # so viel vom Wachstum der Bande gilt oben, sonst stehen sie übereinander
const ANFUEHRER := 0.72 # so groß ist der Anführer der Bande gegenüber einem gewöhnlichen Boss, und so groß eine Kopie
const KOPIE := 0.42
const BALKEN := Vector2(3.4, 0.34)
const FEIND: Array[String] = ["gegner-western-kaktus", "gegner-western-revolver", "gegner-western-pulverfass", "boss-western-gegenzug", "", "boss-western-abkuppler", "boss-western-duellant"]
const AUFERSTANDEN: Array[String] = ["auferstanden-western-kaktus", "auferstanden-western-revolver", "auferstanden-western-pulverfass"]

class Car: # ein Wagen auf dem Bildschirm
	var body: Sprite3D
	var rope: Sprite3D
	var bar: Sprite3D
	var fill: Sprite3D
	var flash := 0.0
	var puff := 0.0
	var size := 0.1
	var life := 1.0
	var staub := 0.0
	var kipp := 0.0 # neigt sich kurz, wenn er getroffen wird

var zug: Volldampf
var cars: Array[Car] = []
var hoch := {} # id -> wie weit oben auf der Ladefläche
var weiss: ImageTexture
var dampf := 0.0
var fahrt := 0.0 # Meter je echter Sekunde, geglättet

func _ready() -> void:
	super()
	var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	im.fill(Color.WHITE)
	weiss = ImageTexture.create_from_image(im)
	for n: String in FEIND + AUFERSTANDEN + ["gegner-western-reiter", "gegner-western-gold"]:
		if n != "" and not n.begins_with("boss"):
			held[n] = load("res://stil/figuren/%s.tres" % n)

func _kulisse() -> String:
	return "western"

func _ahead() -> Vector3:
	return super() * Vector3(minf(1.0, zoom * zoom), 1, 1) # ganz nah bleibt der Kessel im Bild, nicht die Wagen

func start(s: Sim) -> void:
	zug = s
	super(s)
	for c in cars:
		for n: Node in [c.body, c.rope, c.bar, c.fill]:
			n.queue_free()
	cars.clear()
	hoch.clear()

func _name_of(u: Sim.Unit, enemy: bool) -> String:
	if enemy and u.kind == Sim.WERFER and u.zn > 0: # gehört zur Bande eines Bosses
		return "figuren/" + FEIND[u.zn]
	if enemy and FEIND[u.kind] != "":
		if u.kind == Sim.SCHLAEGER and u.look == Volldampf.REITER:
			return "figuren/" + ("gegner-western-gold" if u.chest else "gegner-western-reiter")
		return "figuren/" + FEIND[u.kind]
	if not enemy and u.kind == Sim.DIENER:
		return "figuren/" + AUFERSTANDEN[clampi(u.look, 0, 2)]
	return super(u, enemy)

func sitzt_fest(u: Sim.Unit, enemy: bool) -> bool:
	return super(u, enemy) or not enemy and zug.oben(u)

func _place(u: Sim.Unit, enemy: bool, delta: float, alpha: float, moving: bool) -> void:
	var vorher: Show = shows.get(u.id)
	super(u, enemy, delta, alpha, moving)
	if enemy and (Sim.is_boss(u.kind) or u.kind == Sim.WERFER and u.zn > 0) and shows.get(u.id) != vorher: # frisch gezeichnet: gleich kleiner, auch für Schatten, Flug und Ende
		var b: Show = shows[u.id]
		var klein := ANFUEHRER if Sim.is_boss(u.kind) else KOPIE
		b.f.pixel_size *= klein
		if b.f.echt != null:
			b.f.echt.pixel_size *= klein
		b.wide = maxf(1.1, b.wide * klein)
		b.mitte *= klein
	if enemy or u.kind >= Sim.ALL_KINDS or not zug.oben(u):
		return
	if u.dead > 0.0:
		hoch.erase(u.id)
		return
	var oben := 1.0 if u.air <= 0.0 else smoothstep(0.4, 1.0, 1.0 - u.air / u.air_t)
	hoch[u.id] = move_toward(hoch.get(u.id, 0.0), oben, delta * 6.0)
	var s: Show = shows[u.id]
	var k := lerpf(1.0, bande, BANDE_OBEN) / bande
	s.f.x *= k
	s.f.y *= k
	s.f.position.y += (DACH + _huepft(zug.wagen_von(u))) * hoch[u.id]
	if u.air <= 0.0:
		s.f.sorting_offset = maxf(s.f.sorting_offset, 0.4)

func _ende(s: Show, ev: Dictionary) -> String: # eine Kopie klatscht nicht gegen die Kamera, sie wäre größer als ihr Anführer
	var a := super(s, ev)
	return "fladen" if a == "linse" and s.name.begins_with("figuren/boss") else a

func _huepft(i: int) -> float: # der Wagen rumpelt über die Schwellen
	return 0.09 * absf(sin(zug.wagon_pos(i).x * 1.3)) * clampf(fahrt / 5.0, 0.0, 1.5)

func draw(delta: float, alpha: float, moving: bool) -> void:
	if zug != null and delta > 0.0:
		fahrt = lerpf(fahrt, zug.kp.distance_to(zug.kp_prev) / Sim.TICK * pace if moving else 0.0, 1.0 - exp(-4.0 * delta))
	super(delta, alpha, moving)
	if zug == null:
		return
	while cars.size() < zug.wagons.size():
		cars.append(_car(cars.size()))
	for i in cars.size():
		_draw_car(cars[i], i, delta)
	for i in cars.size(): # das Seil hängt nur vorn, solange nichts abgekuppelt ist
		cars[i].rope.visible = i == 0 and (zug.loose > 0 or zug.drag < 0.6)
	if moving:
		_dampfen(delta)

## Beim Duell zeigen rote Ringe, wer gemeint ist. Der große zieht sich zu, bis es knallt.
func _draw_ground_marks() -> void:
	super()
	if zug == null or zug.duel <= 0.0 or zug.boss == null:
		return
	var s: Show = shows.get(zug.boss.id)
	if s != null:
		_ring_at(s.feet, 1.8 + 5.0 * zug.duel / Volldampf.ZIEHT, ROT)
		_ring_at(s.feet, 1.8, ROT)
	for u in zug.troops:
		if u.kind == zug.duel_kind and u.dead <= 0.0 and shows.has(u.id):
			_ring_at(shows[u.id].feet, 1.1 + 0.15 * sin(t * 9.0), ROT)

## Volldampf: Je schneller der Zug, desto dichter die Wölkchen aus dem Kessel und der Staub an den Rädern.
func _dampfen(delta: float) -> void:
	dampf -= delta * fahrt
	if dampf > 0.0:
		return
	dampf = 2.6 if not bruch.kipp else 2.0
	trick.staub(kpos + Vector3(-1.4, 4.6, -0.2), 1.0 if not bruch.kipp else 1.5, 1)

func _angriff(u: Sim.Unit) -> void: # wer oben steht, braucht keine Fläche am Boden
	if not zug.oben(u):
		super(u)

func fremde() -> Array[Node]: # wer aufsitzt, steht zwischen den Wagen
	var out := super()
	for c in cars:
		out.append(c.body)
		out.append(c.rope)
	return out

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
	c.bar = _sprite(weiss, 3)
	c.bar.modulate = INK
	c.fill = _sprite(weiss, 4)
	return c

func _draw_car(c: Car, i: int, delta: float) -> void:
	var w := zug.wagons[i]
	var broken := w.broken > 0.0
	var p := kpos + v3(zug.wagon_pos(i) - zug.kp)
	c.size = lerpf(c.size, 1.0, minf(1.0, delta * 6.0))
	c.flash = maxf(0.0, c.flash - delta)
	c.kipp = lerpf(c.kipp, 0.0, 1.0 - exp(-7.0 * delta))
	c.body.position = p + Vector3(c.kipp * 0.4 * sin(t * 40.0), 0.0 if broken else _huepft(i), 0)
	c.body.scale = Vector3(1.0 + 0.05 * c.kipp, 1.0 - 0.08 * c.kipp, 1.0) * WAGEN_GROSS * c.size
	c.body.modulate = Color(0.42, 0.38, 0.38) if broken else (Color(1.6, 1.5, 1.5) if c.flash > 0.0 else Color.WHITE)
	_shadow(p + Vector3(0, 0, 0.3), 7.0)
	c.rope.position = p + Vector3(5.2, 1.2, 0.05)
	c.staub -= delta * fahrt
	if c.staub <= 0.0 and fahrt > 1.0:
		c.staub = randf_range(3.5, 6.0)
		trick.staub(p + Vector3(-2.2, 0.1, 0.9), 0.8, 1)
	c.life = lerpf(c.life, w.hp / w.max_hp, minf(1.0, delta * 8.0))
	var part := 1.0 - minf(1.0, w.broken / Volldampf.FLICKEN_ZEIT) if broken else c.life # kaputt: der Balken zeigt die Reparatur
	c.bar.visible = broken or part < 0.97
	c.fill.visible = c.bar.visible
	if c.bar.visible:
		var at := p + Vector3(0, 0.1, 2.0)
		c.bar.position = at
		c.bar.scale = Vector3((BALKEN.x + 0.16) / 4.0 / UNITS, (BALKEN.y + 0.16) / 4.0 / UNITS, 1)
		c.fill.position = at + Vector3((part - 1.0) * BALKEN.x * 0.5, 0, 0)
		c.fill.scale = Vector3(maxf(0.01, part) * BALKEN.x / 4.0 / UNITS, BALKEN.y / 4.0 / UNITS, 1)
		c.fill.modulate = Color("b9b2aa") if broken else (Color("74e048") if part > 0.5 else (Color("ffc21e") if part > 0.25 else Color("ff4a2e")))
	if broken:
		c.puff -= delta
		if c.puff <= 0.0:
			c.puff = 0.7
			trick.staub(p + Vector3(randf_range(-2.0, 2.0), 2.0, 0.2), 1.4, 1)

func play(ev: Dictionary) -> void:
	match ev.e:
		"throw": # Kugeln fliegen flach und schnell
			var oben: bool = zug.dach.any(func(u: Sim.Unit) -> bool: return u.pos.distance_squared_to(ev.to) < 0.5)
			_drop(v3(ev.from, 2.2), v3(ev.to, 1.6 + (DACH if oben else 0.0)), INK, 0.5, 0.32, 0.1)
		"shot":
			super(ev)
		"dachschuss": # flach und schnell, in der Farbe der Truppe
			_drop(v3(ev.from, DACH + 1.3), v3(ev.to, 1.0), kind_color(ev.src - 1), 0.6, ev.t, 0.3)
			if shows.has(ev.wer):
				shows[ev.wer].z.qv = 3.0
				shows[ev.wer].z.wach = true
		"eiwurf": # im Bogen vom Wagen
			_drop(v3(ev.from, DACH + 1.4), v3(ev.to, 0.3), Color("fff3d0"), 0.55, 0.45, 2.4)
			if shows.has(ev.id):
				shows[ev.id].z.qv = 5.0
				shows[ev.id].z.wach = true
		"geweckt":
			var s: Show = shows.get(ev.id)
			if s != null: # erschrickt sich in die Höhe und läuft los
				s.z.hv = randf_range(5.0, 8.0)
				s.z.q = 1.4
				s.z.wach = true
		"lunte": # bläht sich auf, gleich knallt es
			var l: Show = shows.get(ev.id)
			if l != null:
				l.z.hv = 4.0
				l.z.q = 1.6
				l.z.wach = true
		"bandeweg":
			_wumms(v3(ev.pos, 0.6), 0.5)
			kettle.freu(0.4)
		"wagonhit":
			if ev.i < cars.size() and cars[ev.i].flash <= 0.0:
				cars[ev.i].flash = 0.09
				cars[ev.i].kipp = minf(1.0, cars[ev.i].kipp + 0.25)
		"wagonbroke":
			var p := v3(zug.wagon_pos(ev.i), 1.2)
			trick.staub(p, 3.4, 6)
			for i in 16:
				_splat(p, [Color("c99a62"), Color("8a5a34")][i % 2], 4.0, 0.6)
			trick.beben(p, 7.0, 5.0)
			shake = 0.8
			kettle.schreck(1.4)
		"wagon", "repaired":
			var p := v3(zug.wagon_pos(ev.i), 1.2)
			if ev.i < cars.size():
				cars[ev.i].kipp = 1.0
			trick.staub(p, 2.0, 4)
			for i in 10:
				_splat(p, DROPS[i % 5], 3.0, 0.5)
		"boom":
			trick.knall = ev.pos
			if ev.get("klein", false):
				_fx("explosion-gegner", v3(ev.pos, 0.9), 0.7)
				trick.staub(v3(ev.pos), 1.3, 2)
				return
			_fx("explosion-gegner", v3(ev.pos, 1.2), 1.2)
			trick.klecks(v3(ev.pos), 4.0, INK)
			trick.staub(v3(ev.pos), 2.4, 5)
			trick.beben(v3(ev.pos), 5.0, 4.0)
			shake = maxf(shake, 0.35)
		"gold":
			_fx("explosion-gold", v3(ev.pos, 1.4), 1.6)
			kettle.freu(0.8)
		"duelwon":
			_wumms(v3(ev.pos, 0.4), 1.0)
			kettle.freu(1.4)
		"duellost":
			_fx("treffer-gegner", v3(ev.pos + Vector2(-2.4, 0), 2.6), 1.6)
			shake = 0.8
			bosse.alle("spott")
			kettle.weh(1.0)
		"hook":
			_wumms(v3(zug.wagon_pos(ev.i) + Vector2(3.4, 0), 0.6), 0.7)
			kettle.schreck(1.4)
		"unhook", "pushed":
			_wumms(v3(ev.pos, 0.4), 1.0)
			kettle.freu(1.0)
		"crash":
			_wumms(kpos + Vector3(4.0, 1.0, 0), 1.4)
			_fx("treffer-gegner", kpos + Vector3(3.0, 3.0, 0), 2.0)
			bosse.alle("spott")
			kettle.weh(1.2)
		_:
			super(ev)

func _wumms(p: Vector3, stark: float) -> void:
	trick.staub(p, 3.0 * stark, 6)
	trick.beben(p, 7.0 * stark, 5.0)
	for i in 8:
		_splat(p, DROPS[i % 5], 3.0 * stark, 0.5)
	shake = maxf(shake, 0.8 * stark)

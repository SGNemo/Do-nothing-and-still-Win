class_name SchmelzeWelt
extends KernWelt
## Bild zum Verschmelzen (schmelze.gd): was im Kessel kocht, schaut hinten heraus. Der Superstar sind zwei: Einer reitet auf dem anderen.

const SITZT := 0.74 # so hoch auf dem Unteren sitzt der Reiter
const REITER := 0.7 # so groß ist er dabei

var sm: Schmelze
var reiter := {} # id -> [Statist, Schlag-Zeit]
var koch: Array[Statist] = [] # die beiden im Kessel
var blubb := 0.0

func _init() -> void:
	super()
	rausch.free()
	rausch = SchmelzeBild.new(self)

func start(s: Sim) -> void:
	sm = s
	for r: Array in reiter.values():
		r[0].queue_free()
	reiter.clear()
	_leeren()
	super(s)

func _leeren() -> void:
	for g in koch:
		g.queue_free()
	koch.clear()

func draw(delta: float, alpha: float, moving: bool) -> void:
	super(delta, alpha, moving)
	_kochen(delta, moving)

func gross(k: int) -> float: # hier wächst nicht die Bande, sondern jeder für sich, siehe _place
	return bande if k >= Sim.KINDS else 1.0

func _place(u: Sim.Unit, enemy: bool, delta: float, alpha: float, moving: bool) -> void:
	super(u, enemy, delta, alpha, moving)
	if enemy or not shows.has(u.id):
		return
	var h := sm.held(u.id)
	if h == null:
		return
	var s: Show = shows[u.id]
	if s.z.art == "mischung": # der Deckel ist schon auf, er fliegt gerade
		s.z.art = ""
	var g: float = [0.8, 0.95, 1.18][h.rang()] * (1.0 + 0.05 * mini(4, h.gegessen))
	s.f.x *= g
	s.f.y *= g
	if h.zwei >= 0:
		_reiter(s, h, delta)

func _reiter(s: Show, h: Schmelze.Held, delta: float) -> void:
	if not reiter.has(h.u.id):
		var neu := schar.neu("figuren/" + TROOP[h.zwei])
		neu.play(&"warten")
		if neu.echt != null:
			held["r" + TROOP[h.zwei]] = neu.echt.sprite_frames
		reiter[h.u.id] = [neu, 0.0]
	var r: Array = reiter[h.u.id]
	var f: Statist = r[0]
	r[1] = maxf(0.0, r[1] - delta)
	var wipp := 0.05 * sin(t * 9.0 + h.u.id)
	f.visible = s.f.visible
	f.x = s.f.x * REITER * (1.0 - wipp)
	f.y = s.f.y * REITER * (1.0 + wipp)
	f.position = s.f.position + s.f.y * (s.mitte / 0.42) * SITZT + cam.global_basis.z * 0.3
	f.sorting_offset = s.f.sorting_offset + 1.0
	if s.left != f.flip_h:
		f.schau(s.left)
	_play(f, &"angriff" if r[1] > 0.0 and f.sprite_frames.has_animation("angriff") else &"warten")
	f.speed_scale = 1.6 if r[1] > 0.0 else 1.0

## Zwei sitzen in der Suppe und schauen über den Rand, bis der Deckel auffliegt.
func _kochen(delta: float, moving: bool) -> void:
	if sm.topf.is_empty():
		if not koch.is_empty():
			_leeren()
		return
	if koch.is_empty():
		for k: int in [sm.topf.ka, sm.topf.kb]:
			var g := schar.neu("figuren/" + TROOP[k])
			g.play(&"warten")
			if g.echt != null:
				held["g" + TROOP[k]] = g.echt.sprite_frames
			koch.append(g)
	var k: float = sm.topf.t / sm.topf.dauer
	var oben := kettle.top()
	for i in 2:
		var f := koch[i]
		var a := t * (1.6 + 5.0 * k) + i * PI # sie drehen sich immer schneller umeinander
		var breit: float = f.masse.get("hoch", f.masse.fuss[1])
		var g := 2.3 * shown_scale / (breit * f.pixel_size) # beide gleich hoch
		f.visible = k > 0.06
		f.x = trick.bx * g * (1.0 + 0.08 * sin(t * 13.0 + i))
		f.y = trick.by * g * (1.0 - 0.08 * sin(t * 13.0 + i))
		f.position = oben + trick.bx * cos(a) * (0.9 - 0.5 * k) * shown_scale + trick.by * (0.12 * sin(t * 7.0 + i * 2.0) + 0.1 - 0.9 * k) * shown_scale
		f.sorting_offset = 1.6 + 0.3 * sin(a)
	if not moving:
		return
	blubb -= delta * pace
	if blubb <= 0.0:
		blubb = lerpf(0.7, 0.25, k)
		kick += 0.35 + 0.5 * k
		_splat(oben, DROPS[randi() % 5], 2.5 + 2.0 * k, 0.4 + 0.2 * k)

func _farewell(s: Show) -> void:
	if s.freund and sm != null and not sm.topf.is_empty() and s.z.tod == "":
		s.z.tod = "topf"
	super(s)

func play(ev: Dictionary) -> void:
	super(ev)
	match ev.e:
		"deckel":
			var c := kettle.top()
			_fx("explosion-gold", c, 3.6 if ev.star else 2.4)
			for i in 18 if ev.star else 9:
				_splat(c, DROPS[i % 5], 5.0, 0.8)
			kick += 2.0
			kettle.freu(1.4)
			helfer.jubeln(1.6)
			trick.stoss(Vector2.UP, 0.8 if ev.star else 0.4)
		"landet":
			var p := v3(ev.pos)
			var star: bool = ev.zwei >= 0
			trick.staub(p, 2.6 if star else 1.6, 6 if star else 3)
			trick.beben(p, 9.0 if star else 5.0, 6.0)
			_fx("bodenring-gruen", p + Vector3(0, 0.1, 0), 3.4 if star else 2.2)
			trick.stoss(Vector2.DOWN, 0.9 if star else 0.4)
			if shows.has(ev.id):
				shows[ev.id].z.q = 0.4
				shows[ev.id].z.wach = true
		"futter":
			if shows.has(ev.id):
				var s: Show = shows[ev.id]
				s.z.q = 1.6
				s.z.wach = true
				for i in 6:
					_splat(s.feet + Vector3(0, 1.0, 0), GOLD, 1.8, 0.4)
		"hau":
			if ev.zweit and reiter.has(ev.id):
				reiter[ev.id][1] = 0.4
			if ev.um >= 12 and ev.art == Schmelze.STAMPF or ev.um >= 60:
				trick.stoss(Vector2.DOWN, minf(0.35, 0.1 + 0.002 * ev.um))

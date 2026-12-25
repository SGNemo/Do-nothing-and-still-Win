class_name KernWelt
extends DammbruchWelt
## Bild zum einfachen Kern (kern.gd). Die Kleinen bekommen eine eigene, billige Haltung, damit Hunderte zugleich gehen.
## Truppen, Große, Bosse und Kessel laufen über dieselben Wege wie im normalen Spiel.

const RESTE := 170 # so viele liegen höchstens herum
const LIEGT := 5.0

var kern: Kern
var reste: Array = [] # [Statist, Alter]

func _init() -> void:
	rausch.free()
	rausch = KernBild.new(self)
	platz = KernPlatz.new(self)

func start(s: Sim) -> void:
	kern = s
	for r: Array in reste:
		r[0].queue_free()
	reste.clear()
	super(s)

func draw(delta: float, alpha: float, moving: bool) -> void:
	super(delta, alpha, moving)
	for i in range(reste.size() - 1, -1, -1):
		var r: Array = reste[i]
		r[1] += delta * (1.0 if reste.size() < RESTE * 0.7 else 2.5)
		if r[1] > LIEGT:
			r[0].queue_free()
			reste.remove_at(i)
		elif r[1] > LIEGT - 0.6:
			r[0].modulate.a = (LIEGT - r[1]) / 0.6

func _place(u: Sim.Unit, enemy: bool, delta: float, alpha: float, moving: bool) -> void:
	if enemy and u.kind == Sim.SCHLAEGER:
		_kleiner(u, delta, alpha)
		return
	super(u, enemy, delta, alpha, moving)
	if enemy or u.dead > 0.0 or not shows.has(u.id):
		return
	var g := gross(u.kind) / bande # wer stärker ist, ist auch größer, jeder für sich
	var s: Show = shows[u.id]
	if not (u.kind == Sim.MOPS and kern.raging(Sim.MOPS)):
		s.f.x *= g
		s.f.y *= g

func gross(k: int) -> float:
	return minf(1.35, 0.95 + 0.04 * kern.stufe_[k] + (0.08 if kern.raging(k) else 0.0))

const KLEIN_G := REST * 0.86

func _kleiner(u: Sim.Unit, delta: float, alpha: float) -> void:
	var s: Show = shows.get(u.id)
	if s == null:
		s = Show.new()
		s.name = "figuren/gegner-tintenteufel"
		s.f = schar.neu(s.name)
		s.id = u.id
		s.f.samen = u.id & 63
		s.f.matt = 0.82
		s.f.play(&"laufen")
		s.f.frame = u.id % 6
		s.z.eigen = randf_range(0.93, 1.09)
		shows[u.id] = s
	var f := s.f
	var wo := u.prev.lerp(u.pos, alpha)
	var p := Vector3(wo.x, 0.0, wo.y)
	s.feet = p
	var g: float = KLEIN_G * s.z.eigen
	if u.air > 0.0:
		if s.act == 0.0: # gerade abgehoben
			s.act = 1.0
			_play(f, &"ko" if f.gang.has(&"ko") else &"getroffen")
			f.speed_scale = 1.6
			f.matt = 1.0
			s.ruhe = randf_range(5.0, 11.0) * (1.0 if u.goal.x > u.from.x else -1.0)
		var k := clampf(1.0 - (u.air - alpha * Sim.TICK) / u.air_t, 0.0, 1.0)
		var hoch := sin(k * PI)
		p.y = hoch * u.hoehe
		var a: float = -s.ruhe * k
		var gg := g * (1.0 + 0.35 * hoch)
		f.x = (trick.bx * cos(a) + trick.by * sin(a)) * gg
		f.y = (trick.by * cos(a) - trick.bx * sin(a)) * gg
		f.position = p - f.y * s.mitte * 0.9 + trick.by * s.mitte * 0.9 * g
		_shadow(Vector3(p.x, 0, p.z), 0.8 * (1.0 - 0.4 * hoch))
		return
	var dx := kern.kp.x - wo.x
	if absf(dx) > 0.4 and s.left != (dx < 0.0):
		s.left = dx < 0.0
		f.schau(s.left)
	var haut := u.cd > 0.6 and u.pos.distance_squared_to(kern.kp) < 14.0 # hat gerade zugehauen
	var w_ := sin(t * 13.0 + u.id * 1.7)
	f.speed_scale = 1.5
	f.x = trick.bx * g * (1.0 - 0.05 * w_)
	f.y = trick.by * g * (1.0 + 0.07 * w_) + trick.bx * g * (0.35 * signf(dx) if haut else 0.07 * w_)
	f.position = p
	_shadow(p, 0.8)

func _farewell(s: Show) -> void:
	if s.act == 1.0 and s.name == "figuren/gegner-tintenteufel": # plattgemacht liegen bleiben
		if reste.size() >= RESTE:
			reste.pop_front()[0].queue_free()
		var f := s.f
		var g := KLEIN_G * s.z.eigen
		f.position = s.feet
		f.x = trick.bx * g * 1.15
		f.y = trick.by * g * 0.5
		f.speed_scale = 0.0
		f.matt = 0.7
		f.sorting_offset = -3.0
		reste.append([f, randf() * 1.5])
		if reste.size() % 3 == 0:
			trick.staub(s.feet, 0.7, 1)
		return
	super(s)

func _angriff(_u: Sim.Unit) -> void: # die Größe des Schlags sieht man am Schlag selbst
	pass

func play(ev: Dictionary) -> void:
	if ev.e == "liegt":
		if ev.kind == Sim.KOLOSS: # der Große fällt mit Wumms
			trick.staub(v3(ev.pos), 1.8, 4)
			trick.beben(v3(ev.pos), 3.5, 5.0)
			for i in 5:
				_splat(v3(ev.pos, 0.6), DROPS[i], 1.8, 0.45)
		return
	super(ev)

## Nur so groß, wie er wirklich trifft
func _kugel(s: Show, u: Sim.Unit, delta: float, alpha: float) -> void:
	s.size = lerpf(s.size, REST * (1.35 + 0.14 * sqrt(kern.zahl(Sim.MOPS))), 1.0 - exp(-8.0 * delta))
	s.gleitet = false
	if u.hold <= 0.0 or u.air > 0.0:
		rollt.erase(u.id)
		return
	var dreh: float = rollt.get(u.id, 0.0) - signf(u.vel.x if absf(u.vel.x) > 0.3 else 1.0) * delta * pace * 11.0 / kern.rollt_breit()
	rollt[u.id] = dreh
	var wo := u.prev.lerp(u.pos, alpha)
	trick._setz(s.f, Vector3(wo.x, 0.12 * absf(sin(dreh * 2.0)), wo.y), s.size, s.size, 0.0, dreh, s.mitte)
	_play(s.f, "laufen")
	s.f.speed_scale = 1.6
	if randf() < delta * 5.0:
		trick.staub(s.f.position, 1.1, 1)

func _akt() -> int:
	return mini(1, kern.bosses)

func _akt_verlauf() -> float:
	return clampf((kern.wave % 5) / 5.0 + 0.1, 0.0, 1.0)

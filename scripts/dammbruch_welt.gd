class_name DammbruchWelt
extends World
## Der Versuch im Bild. Regeln stehen in dammbruch.gd. Der Witz steckt in den Figuren: platt, weggeschleudert, zur Kugel verklebt.
## Keine Schilder, keine zusätzlichen Blitze. Farbe: In der Not wird es grau, bricht der Damm, wird die ganze Welt bunt.

const MAX_PLATT := 70 # so viele liegen höchstens herum, die ältesten machen dann Platz
const LINSE_RUHE := Vector2(7.0, 12.0) # Sekunden zwischen zweien, die gegen die Kamera klatschen

var bruch: Dammbruch
var enden := {} # id -> wie er endet
var rollt := {} # id des Rollers -> wie weit er sich gedreht hat
var linse := 3.0
var angst_ruhe := 0.0
var enge := 0.0 # geglättet
var weit := 1.0

func start(s: Sim) -> void:
	bruch = s
	enden.clear()
	rollt.clear()
	linse = 3.0
	enge = 0.0
	weit = 1.0
	super(s)

func draw(delta: float, alpha: float, moving: bool) -> void:
	enge = lerpf(enge, 0.0 if bruch.kipp else bruch.enge, 1.0 - exp(-2.0 * delta))
	weit = lerpf(weit, 1.0 if bruch.kipp else lerpf(1.0, 0.84, enge), 1.0 - exp(-1.6 * delta))
	nah = weit
	linse -= delta
	angst_ruhe -= delta
	if enge > 0.55 and angst_ruhe <= 0.0 and moving:
		angst_ruhe = 2.0
		kettle.schreck(1.6)
	super(delta, alpha, moving)

func _ground_goal() -> float:
	if farblos():
		return 0.0
	if bruch.kipp:
		return 80.0
	return lerpf(5.0 + 0.9 * bruch.wave, 2.4, smoothstep(0.1, 0.8, enge))

func _akt_verlauf() -> float:
	return 0.25 if not bruch.kipp else 0.9

func _draw_ground_marks() -> void:
	super()
	if bruch.ring > 0.0:
		_ring_at(kpos, bruch.ring, GOLD)
	if not bruch.kipp:
		return
	rang.boden.visible_instance_count = 0
	for u in bruch.troops: # solange er rollt, sitzt kein Hut
		if u.kind == Sim.MOPS and shows.has(u.id):
			for h in shows[u.id].f.teile:
				h.da = u.hold <= 0.0

## Wer platt liegt, macht keine Tintenpfütze, sonst sieht man ihn nicht mehr.
func _platzt(ev: Dictionary, s: Show) -> void:
	if not enden.has(ev.id):
		super(ev, s)
		return
	if s != null and ev.kind != Sim.KOLOSS and randf() < 0.5:
		return
	_drop(v3(ev.pos, 0.8), Vector3.INF, brew, 0.4, 1.5, 3.0)

# ---------------------------------------------------------------- Figuren

func _place(u: Sim.Unit, enemy: bool, delta: float, alpha: float, moving: bool) -> void:
	super(u, enemy, delta, alpha, moving)
	var s: Show = shows[u.id]
	if enemy:
		if u.an != null:
			_klebt(s, u, delta)
		elif u.air > 0.0:
			_play(s.f, "ko" if s.f.gang.has(&"ko") else "getroffen") # alle viere von sich
			s.f.speed_scale = 1.6
			s.f.matt = 1.0
			var k := 1.0 + 0.4 * sin(clampf(1.0 - (u.air - alpha * Sim.TICK) / u.air_t, 0.0, 1.0) * PI) # oben ist er näher an der Kamera
			s.f.x *= k
			s.f.y *= k
	elif u.kind == Sim.MOPS and bruch.kipp and u.dead <= 0.0:
		_kugel(s, u, delta, alpha)

## Der Roller im Rausch: riesig, und solange er rollt, dreht er sich wirklich.
func _kugel(s: Show, u: Sim.Unit, delta: float, alpha: float) -> void:
	var n := bruch.geklebt(u).size() if u.hold > 0.0 else 0
	var g := REST * (2.7 + 0.06 * n)
	s.size = lerpf(s.size, g, 1.0 - exp(-8.0 * delta))
	s.gleitet = false
	if u.hold <= 0.0 or u.air > 0.0:
		rollt.erase(u.id)
		return
	var dreh: float = rollt.get(u.id, 0.0) - signf(u.vel.x if absf(u.vel.x) > 0.3 else 1.0) * delta * pace * Dammbruch.KUGEL_TEMPO / bruch.kugel_r(n)
	rollt[u.id] = dreh
	var wo := u.prev.lerp(u.pos, alpha)
	trick._setz(s.f, Vector3(wo.x, 0.12 * absf(sin(dreh * 2.0)), wo.y), s.size, s.size, 0.0, dreh, s.mitte)
	_play(s.f, "laufen")
	s.f.speed_scale = 1.6
	if randf() < delta * 4.0:
		trick.staub(s.f.position, 1.3, 1)

## Klebt an der Kugel: Füße nach innen, Kopf nach außen, und dreht sich mit.
func _klebt(s: Show, u: Sim.Unit, delta: float) -> void:
	var m: Show = shows.get(u.an.id)
	if m == null:
		return
	s.gleitet = false
	var a: float = rollt.get(u.an.id, 0.0) + u.platz * 2.4
	var r := m.mitte * m.size
	var mitte := v3(u.an.pos) + trick.by * r
	if m.f != null:
		mitte = Vector3(m.feet.x, 0, m.feet.z) + trick.by * r
	var dir := trick.bx * cos(a) + trick.by * sin(a)
	var vorn := u.platz % 3 == 0 # jeder dritte klebt vorn drauf
	var p := mitte + dir * r * (0.15 if vorn else 0.6)
	s.f.position = s.f.position.lerp(p, 1.0 - exp(-22.0 * delta))
	trick._setz(s.f, s.f.position, s.size * 0.9, s.size * (0.9 + 0.08 * sin(t * 17.0 + u.id)), a - PI * 0.5)
	s.f.sorting_offset = 2.5 if vorn else -0.6
	_play(s.f, "laufen" if u.id % 2 else "ko" if s.f.gang.has(&"ko") else "getroffen") # strampelt oder hängt

# ---------------------------------------------------------------- Ereignisse

func wartet(ev: Dictionary) -> float:
	if ev.e == "die" and enden.has(ev.id): # wer hinklatscht, wartet nicht auf die Musik
		return 0.0
	return super(ev)

func play(ev: Dictionary) -> void:
	super(ev)
	match ev.e:
		"ende":
			enden[ev.id] = ev.art
		"die":
			if not enden.has(ev.id):
				return
			enden.erase(ev.id)
			var s: Show = shows.get(ev.id)
			if s != null:
				s.z.wart = 0.0
				s.f.matt = 1.0
				s.z.tod = _ende(s, ev)
		"kracht":
			if trick.frei >= 1.0:
				trick.frei -= 1.0
				trick.marke(Trick.STERN, v3(ev.pos, 1.0), 2.0 + 0.2 * minf(4.0, ev.glied), Trick.CREME if ev.glied % 2 else GOLD, 0.24)
		"birst":
			var p := v3(ev.pos)
			trick.staub(p, 2.6, 6)
			trick.beben(p, 7.0, 6.0)
			trick.stoss(Vector2.UP, 0.25 + 0.03 * ev.n)
			trick.welle(p, 9.0)
		"druck":
			_wegdruecken(0.6)
		"dammbruch":
			_wegdruecken(1.0)
			trick.halt(kpos, 0.2, 30.0)
			trick.einschlag(kpos + trick.by * 3.6, 17.0)
			trick.fahrt(kpos + Vector3(0, 3.0, 0), 0.14, 1.6)
			shake = 1.0
			kettle.freu(4.0)
			helfer.jubeln(3.0)

func _wegdruecken(kraft: float) -> void:
	kettle.jolt(3.0 * kraft)
	trick.staub(kpos, 3.4 * kraft, 6)
	trick.welle(kpos, 16.0 * kraft)
	trick.stoss(Vector2.UP, kraft)

## Wie bleibt er liegen? Selten klatscht einer gegen die Kamera.
func _ende(s: Show, ev: Dictionary) -> String:
	if bruch.kipp and linse <= 0.0 and ev.kind != Sim.KOLOSS and not trick.klein:
		linse = randf_range(LINSE_RUHE.x, LINSE_RUHE.y)
		return "linse"
	var da := 0
	for a in trick.akte: # die ältesten stehen vorn
		da += 1 if a.art in Reaktion.LIEGT else 0
	if da >= MAX_PLATT:
		for a in trick.akte:
			if a.art in Reaktion.LIEGT and a.t < a.dur * 0.85:
				a.t = a.dur * 0.85
				break
	var w := randf()
	return "fladen" if w < 0.55 or ev.kind == Sim.KOLOSS else "kopfueber" if w < 0.78 else "ziehharmonika"

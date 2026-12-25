class_name DammbruchWelt
extends World
## Der Kampf im Bild. Regeln stehen in dammbruch.gd. Der Witz steckt in den Figuren: platt, weggeschleudert, zur Kugel verklebt.
## Keine Schilder, keine zusätzlichen Blitze. Farbe: In der Not wird es grau, bricht der Damm, wird die ganze Welt bunt.

const MAX_PLATT := 70 # so viele liegen höchstens herum, die ältesten machen dann Platz
const LINSE_RUHE := Vector2(12.0, 20.0) # Sekunden zwischen zweien, die gegen die Kamera klatschen

var bruch: Dammbruch
var rausch := Rauschbild.new(self)
var variante := Variantenbild.new(self)
var zwischen := Zwischenbild.new(self) # die kleinen Bosse, siehe zwischenboss.gd
var flaechen := Flaechen.new()
var bahnen := {} # id -> [Ort, Richtung, Länge] der nächsten Rollbahn
var enden := {} # id -> wie er endet
var rollt := {} # id des Rollers -> wie weit er sich gedreht hat
var linse := 3.0
var angst_ruhe := 0.0
var enge := 0.0 # geglättet
var weit := 1.0
var bande := 1.0 # Größe der Truppen, geglättet

func _ready() -> void:
	super()
	add_child(flaechen)
	add_child(rausch)
	add_child(zwischen)
	rausch.bereit()
	add_child(variante)
	variante.bereit()

func start(s: Sim) -> void:
	flaechen.leer()
	rausch.leer()
	zwischen.leer()
	bahnen.clear()
	bruch = s
	enden.clear()
	rollt.clear()
	linse = 3.0
	enge = 0.0
	weit = 1.0
	bande = 1.0
	super(s)
	variante.start()

func draw(delta: float, alpha: float, moving: bool) -> void:
	enge = lerpf(enge, 0.0 if bruch.kipp else bruch.enge, 1.0 - exp(-2.0 * delta))
	weit = lerpf(weit, 1.0 if bruch.kipp else lerpf(1.0, 0.84, enge), 1.0 - exp(-1.6 * delta))
	nah = weit
	bande = lerpf(bande, minf(1.9, 1.0 + 0.04 * bruch.taken + 0.012 * bruch.ausbau.max()), 1.0 - exp(-3.0 * delta))
	linse -= delta
	angst_ruhe -= delta
	if enge > 0.55 and angst_ruhe <= 0.0 and moving:
		angst_ruhe = 2.0
		kettle.schreck(1.6)
	super(delta, alpha, moving)

## Die Farbe bricht erst mit dem ersten Knall aus.
func bunt() -> bool:
	return bruch.kipp and (bruch.brueche.size() > 1 or bruch.ladung.is_empty())

func _ground_goal() -> float:
	if farblos():
		return 0.0
	if bunt():
		return 80.0
	return lerpf(5.0 + 0.9 * bruch.wave, 2.4, smoothstep(0.1, 0.8, enge))

func _akt_verlauf() -> float:
	return super() if not bruch.nackt else 0.25 if not bruch.kipp else 0.9

func _draw_ground_marks() -> void:
	super()
	for u in bruch.troops:
		if u.dead <= 0.0 and shows.has(u.id):
			_angriff(u)
	flaechen.zeichne(get_process_delta_time())
	rausch.laufen(get_process_delta_time())
	variante.laufen(get_process_delta_time(), not bruch.paused)
	zwischen.laufen()
	_fackeln()
	trick.angriff.schlaege.clear()
	if bruch.ring > 0.0:
		if bruch.herde.is_empty():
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

## Wer brennend durch die Reihen rennt, zieht Flammen hinter sich her.
func _fackeln() -> void:
	var n := flame_mm.visible_instance_count
	for e in bruch.enemies:
		if e.fackel <= 0.0 or not shows.has(e.id):
			continue
		for i in 3:
			if n >= flame_mm.instance_count:
				return
			var q := (1.15 - 0.3 * i) * (0.9 + 0.2 * sin(t * 17.0 + e.id + i))
			var p := (shows[e.id] as Show).feet - Vector3(e.vel.x, 0, e.vel.y).normalized() * i * 0.55 + Vector3(0, 0.9 - 0.35 * i, 0)
			flame_mm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(q, q, q)), p))
			n += 1
	flame_mm.visible_instance_count = n

# ---------------------------------------------------------------- Wo trifft es?

## Schleim und Rollmops zeigen ihre Bahn, alle anderen stehen in angriff.gd.
func _angriff(u: Sim.Unit) -> void:
	match u.kind:
		Sim.SCHLEIM:
			if u.air > 0.0 and u.hold > 0.0:
				flaechen.zeig(u.id, Flaechen.KREIS, u.goal, 2.4, 1.0 - u.air / u.air_t, kind_color(u.kind), 2.5)
				if u.air <= 0.07:
					flaechen.trifft(u.id)
		Sim.MOPS when not bruch.eigen(Sim.MOPS):
			_rollbahn(u, Color("3fd6c4"))
		_:
			if u.kind < Sim.KINDS and u.air <= 0.0 and not bruch.eigen(u.kind):
				trick.angriff.flaeche(flaechen, shows[u.id], u)

## Vor dem Losrollen füllt sich die Bahn, danach liegt sie voll vor ihm. Als Kugel zeigt er, wie weit es gleich spritzt.
func _rollbahn(u: Sim.Unit, c: Color) -> void:
	var breit := 1.45 if not bruch.raging(Sim.MOPS) else bruch.kugel_r(0)
	if u.hold <= 0.0:
		if u.cd > 1.0:
			bahnen.erase(u.id)
			return
		if not bahnen.has(u.id) or (bildnr + u.id) % 6 == 0:
			var z := bruch._densest(bruch.kp, 16.0)
			if z == null:
				bahnen.erase(u.id)
				return
			bahnen[u.id] = z.pos
		var d: Vector2 = bahnen[u.id] - u.pos
		flaechen.zeig(u.id, Flaechen.BAHN, u.pos, breit, 1.0 - u.cd, c, 5.0, d.normalized(), d.length() + 3.0)
	elif not bruch.raging(Sim.MOPS):
		flaechen.zeig(u.id, Flaechen.BAHN, u.pos, breit, 1.0, c, 5.0, u.vel.normalized(), maxf(1.5, u.hold * u.vel.length()))
	elif u.hold < 1.6 and bruch.geklebt(u).size() > 3:
		flaechen.zeig(-u.id, Flaechen.KREIS, u.pos, bruch.kugel_r(0) + 4.5, 1.0 - u.hold / 1.6, c, 6.0)

# ---------------------------------------------------------------- Figuren

func _name_of(u: Sim.Unit, enemy: bool) -> String:
	return "figuren/" + Zwischenboss.DATEI[u.zb] if enemy and u.zb > 0 else super(u, enemy)

func sitzt_fest(u: Sim.Unit, enemy: bool) -> bool:
	return enemy and u.zb > 0 or super(u, enemy)

func _feindkleid(s: Show, u: Sim.Unit) -> void:
	if u.zb == 0:
		super(s, u)

func _place(u: Sim.Unit, enemy: bool, delta: float, alpha: float, moving: bool) -> void:
	super(u, enemy, delta, alpha, moving)
	var s: Show = shows[u.id]
	if s.z.eis: # großer Moment: Alles steht, sonst wächst jede Figur mit jedem Filmbild weiter
		return
	if enemy:
		if u.zb > 0:
			zwischen.stelle(s, u, delta)
		elif u.an != null:
			if not variante.gepackt(s, u, delta) and not rausch.gepackt(s, u, delta):
				_klebt(s, u, delta)
		elif u.air > 0.0:
			_play(s.f, "ko" if s.f.gang.has(&"ko") else "getroffen") # alle viere von sich
			s.f.speed_scale = 1.6
			s.f.matt = 1.0
			var k := 1.0 + 0.4 * sin(clampf(1.0 - (u.air - alpha * Sim.TICK) / u.air_t, 0.0, 1.0) * PI) # oben ist er näher an der Kamera
			var zug := 1.0 + 0.22 * cos(clampf(1.0 - u.air / u.air_t, 0.0, 1.0) * TAU) # beim Abheben und Landen lang, oben rund
			s.f.x *= k / zug
			s.f.y *= k * zug
	elif u.kind == Sim.MOPS and bruch.raging(Sim.MOPS) and u.dead <= 0.0 and not Sim.MOPS in bruch.ladung:
		_kugel(s, u, delta, alpha)
	elif u.kind < Sim.KINDS and u.dead <= 0.0: # mit jeder Karte wächst die ganze Bande
		var g: float = bande * Variante.von(u.kind, bruch.varianten[u.kind]).get("gross", 1.0) * (1.0 + 0.12 * bruch.rang[u.kind]) * trick.angriff.wachsen(s, delta, bande)
		s.f.x *= g
		s.f.y *= g
		if u.kind in bruch.ladung:
			_gespannt(s, u, alpha)
		elif bruch.rast(u):
			if bruch.varianten[u.kind] > 0:
				variante.truppe(s, u)
			else:
				rausch.truppe(s, u)

## Hält den Schlag zurück: ausgeholt, geduckt, immer kürzer vor dem Losschlagen
func _gespannt(s: Show, u: Sim.Unit, _alpha: float) -> void:
	var a := &"ausholen-pointe" if s.f.gang.has(&"ausholen-pointe") else &"ausholen"
	_play(s.f, a)
	s.f.speed_scale = 0.0
	var k: float = bruch.spannung
	s.f.frame = 2 if k < 0.35 else 3 if k < 0.7 else 4 + int(t * 24.0) % 2
	s.f.x *= 1.0 + 0.16 * k
	s.f.y *= 1.0 - 0.14 * k
	if randf() < get_process_delta_time() * (0.6 + 2.5 * k):
		trick.staub(s.feet + trick.bx * randf_range(-0.6, 0.6), 0.6 + 0.4 * k, 1)

## Varianten tragen eine andere Farbe
func _ton(s: Show, u: Sim.Unit, enemy: bool, c: Color) -> Color:
	c = super(s, u, enemy, c)
	return c if enemy or u.kind >= Sim.KINDS or bruch.varianten[u.kind] == 0 else c * Variantenbild.farbe(u.kind, bruch.varianten[u.kind]).lerp(Color.WHITE, 0.4)

## Der Roller im Rausch: riesig, und solange er rollt, dreht er sich wirklich.
func _kugel(s: Show, u: Sim.Unit, delta: float, alpha: float) -> void:
	var n := bruch.geklebt(u).size() if u.hold > 0.0 else 0
	var g := REST * (2.6 + 0.05 * n) * (1.0 + 0.13 * bruch.ausbau[Sim.MOPS])
	if bruch.varianten[Sim.MOPS] > 0:
		g = REST * (1.8 if bruch.varianten[Sim.MOPS] == 1 else 2.4) * bruch.mass(Sim.MOPS)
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
	rausch.ereignis(ev)
	variante.ereignis(ev)
	zwischen.ereignis(ev)
	match ev.e:
		"ende":
			enden[ev.id] = ev.art
		"die":
			for u in bruch.enemies:
				if u.id == ev.id and u.zb > 0 and shows.has(u.id):
					shows[u.id].z.wart = 0.0
					shows[u.id].z.tod = Zwischenbild.GEHT[u.zb]
					return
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
			for id: int in [ev.a, ev.b]: # beide werden beim Aufprall flach
				if shows.has(id):
					shows[id].z.q = 0.45
					shows[id].z.wach = true
		"zurueck":
			if shows.has(ev.opfer):
				shows[ev.opfer].z.q = 0.4
			if shows.has(ev.id): # der Schläger federt nach
				shows[ev.id].z.qv = 6.0
				shows[ev.id].z.wach = true
		"staerker": # wer etwas abbekommen hat, macht einen Satz und plustert sich auf
			kettle.jolt(1.6)
			for u in bruch.troops:
				if shows.has(u.id) and (ev.sort == "s" or u.kind == ev.i):
					var z: Trick.Zug = shows[u.id].z
					z.hv = randf_range(9.0, 13.0)
					z.q = 1.5
					z.wach = true
		"birst":
			var p := v3(ev.pos)
			trick.staub(p, 2.6, 6)
			trick.beben(p, 7.0, 6.0)
			trick.stoss(Vector2.UP, 0.25 + 0.03 * ev.n)
			trick.welle(p, 9.0)
		"druck":
			_wegdruecken(0.6)
		"dammbruch": # kein Anhalten, keine Kamerafahrt: Die Truppe springt in den Schlag, die Reihen fliegen
			linse = maxf(linse, 6.0) # jetzt verdeckt keiner die Sicht
			var wellen := 0
			for u in bruch.troops:
				if u.kind in ev.arten and u.dead <= 0.0 and shows.has(u.id):
					var z: Trick.Zug = shows[u.id].z
					z.hv = 11.0
					z.q = 1.7
					z.wach = true
					trick.staub(shows[u.id].feet, 1.8, 4)
					wellen += 1
					if wellen <= 2:
						trick.welle(shows[u.id].feet, 13.0)
			shake = 0.6
			kettle.freu(4.0)
			helfer.jubeln(3.0)

## Keine großen Knalle: Der Kampf gehört den Figuren.
func _fx(n: String, pos: Vector3, size: float) -> void:
	super(n, pos, minf(size, 1.2 if n.begins_with("explosion") or n.begins_with("treffer") else 2.2))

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

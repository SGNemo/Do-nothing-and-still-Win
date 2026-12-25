class_name Rausch
extends RefCounted
## Was eine Truppe tut, wenn sie auf Stufe 4 ausrastet. Jede eskaliert auf ihre eigene Art, siehe dammbruch.gd.
## Der normale Angriff läuft weiter, solange takt() false liefert. Der Rollmops steht in dammbruch.gd (_kugel).
## Bilder: rauschbild.gd. Mittelpunkt einer Truppe ist immer s.kp.

const T := Sim.TICK
## Stellwerte je Art: so hart trifft ihr Ausraster im Vergleich, 1 wirft beim ersten Kipppunkt jeden Schläger um
static var STARK: Array[float] = [0.95, 1.0, 1.0, 1.45, 1.0, 0.92, 1.0, 1.8, 0.86, 1.0, 1.4, 1.0]
## Und so viel mehr gegen einen einzelnen Großen. Wer selten, aber kräftig zuschlägt, käme sonst nie gegen Bosse an.
static var EINZEL: Array[float] = [1.0, 3.2, 1.0, 4.0, 1.25, 1.0, 1.8, 3.2, 1.0, 2.0, 5.0, 1.0]
static var FUNKE := 0.07 # so oft löst ein Gelandeter eine andere ausgerastete Truppe aus

static func takt(s: Dammbruch, u: Sim.Unit) -> bool:
	u.r_cd -= T * s._haste()
	if not s.mischt and s.varianten[u.kind] > 0:
		return Variante.takt(s, u)
	var k := u.kind
	var g := s.mass(k)
	var a: float = s.ausbau[k]
	match k:
		Sim.SKELETT: # Kreisel: Klinge raus und mitten hinein. Wer fällt, steht als Skelett wieder auf.
			if u.r_t > 0.0:
				u.r_t -= T
				if (s.tick + u.id) % 3 == 0 or u.target == null or u.target.gone:
					u.target = s._densest(s.kp, 13.0)
				if u.target != null:
					u.pos = u.pos.move_toward(u.target.pos, 6.5 * T)
					s._around(u, Sim.KETTLE_R + 0.6)
				for e in nahe(s, u.pos, 1.5 * g):
					var d := e.pos - u.pos
					var hin := e.pos
					if s.umhauen(e, k, d.orthogonal() + d * 0.5, s.rng.randf_range(4.0, 6.5) * g, 0):
						u.r_n += 1
						if u.r_n % 4 == 0:
							s.armee(hin, e.kind)
				if u.r_t <= 0.0:
					u.r_cd = 2.6
				return true
			if u.r_cd <= 0.0 and nahe(s, u.pos, 7.0).size() >= 3:
				u.r_t = 1.7
				u.r_n = 0
				melden(s, u, 1.7, 1.5 * g)
				return true
		Sim.IRRLICHT: # der Blitz springt durch die ganze Horde
			if u.r_cd <= 0.0:
				var t := s._nearest(u.pos, 11.0)
				if t != null:
					u.r_cd = 1.9
					blitz(s, u.pos, t, int(minf(30.0, 5.0 + 2.5 * a)), 0)
		Sim.GOLEM: # jeder Schlag schickt ein Beben los
			if u.r_cd <= 0.0 and s._nearest(u.pos, 4.0) != null:
				u.r_cd = 2.8
				ring(s, u.pos, 4.4 * g, k, 5.0, 1.0, "beben")
				s._swinging(u)
		Sim.KRAEHEN: # Windhose: hebt hoch, was sie überfliegt, und lässt es weit weg wieder fallen
			return windhose(s, u, g, a)
		Sim.GEIST: # fährt in Gegner hinein, die dann für dich zuschlagen
			if u.r_cd <= 0.0:
				var n := 0
				for e in s.enemies:
					n += 1 if e.bes > 0.0 and not e.gone else 0
				var frei := mini(1 + int(a * 0.5), 8 + int(3.0 * a) - n)
				for e in nahe(s, u.pos, 5.0):
					if frei <= 0:
						break
					if besitzen(s, e):
						frei -= 1
						u.r_cd = 2.4
		Sim.PILZ: # niest Gift, und wer daran stirbt, wird zum Pilz
			if u.r_cd <= 0.0:
				var t := s._densest(s.kp, 13.0)
				if t != null:
					u.r_cd = 3.0
					for i in 2 + int(a * 0.4):
						ableger(s, t.pos + Vector2.from_angle(s.rng.randf() * TAU) * s.rng.randf_range(0.3, 2.6), u.pos)
		Sim.FEUER: # zündet Läufer an, die brennend durch die eigenen Reihen rennen
			if u.r_cd <= 0.0:
				var n := 0
				for e in s.enemies:
					n += 1 if e.fackel > 0.0 and not e.gone else 0
				var frei := mini(2 + int(a * 0.5), 10 + int(4.0 * a) - n)
				for e in nahe(s, u.pos, 2.6 * g):
					if s.riese(e): # brennt nicht, aber heiß wird ihm
						s.umhauen(e, k, e.pos - u.pos, 0.0, 0)
						u.r_cd = 1.6
						continue
					if frei <= 0:
						break
					if anzuenden(s, e):
						frei -= 1
						u.r_cd = 1.6
		Sim.HASE: # ein Schlag auf die Trommel, und alles hüpft
			if u.r_cd <= 0.0 and s._nearest(u.pos, 7.0) != null:
				u.r_cd = 2.5
				huepf(s, u.pos, 5.2 * g, 0.75, 0)
				s._swinging(u)
		Sim.KRAKE: # packt einen Haufen und klatscht ihn links und rechts auf den Boden
			return klatsche(s, u, g, a)
		Sim.HUHN: # Riesenei, daraus stürmen Küken geradeaus durch alles durch
			if u.r_cd <= 0.0:
				var t := s._densest(s.kp, 15.0)
				if t != null:
					u.r_cd = 3.2
					s.eier.append({"id": s.neue_id(), "von": u.pos, "hin": t.pos, "t": 0.9})
					s._swinging(u)
					if s.record_events:
						s.events.append({"e": "riesenei", "id": s.eier[-1].id, "von": u.pos, "hin": t.pos, "t": 0.9, "r": 2.3 * g})
	return false

static func melden(s: Dammbruch, u: Sim.Unit, dauer: float, r: float) -> void:
	s._swinging(u)
	if s.record_events:
		s.events.append({"e": "rausch", "id": u.id, "kind": u.kind, "pos": u.pos, "t": dauer, "r": r})

## Alle, die dort stehen und zu treffen sind, Bosse auch
static func nahe(s: Dammbruch, p: Vector2, r: float) -> Array[Sim.Unit]:
	var out: Array[Sim.Unit] = []
	for e in s.enemies:
		var weit := r + Sim.E_SIZE[e.kind] * 0.5
		if e.pos.distance_squared_to(p) < weit * weit and s.frei(e):
			out.append(e)
	return out

# ---------------------------------------------------------------- was sie auslösen

static func ring(s: Dammbruch, p: Vector2, bis: float, k: int, weit: float, voll: float, art: String) -> void:
	s.ringe.append({"pos": p, "r": 0.4, "bis": bis, "k": k, "weit": weit, "voll": voll})
	if s.record_events:
		s.events.append({"e": "beben", "pos": p, "r": bis, "kind": k, "art": art})

static func blitz(s: Dammbruch, von: Vector2, t: Sim.Unit, spruenge: int, glied: int) -> void:
	var punkte: Array[Vector2] = [von]
	var ids: Array[int] = []
	var p := t.pos
	while t != null and spruenge > 0:
		spruenge -= 1
		p = t.pos
		s.aufleuchten(p, 3.6, 0.9)
		punkte.append(p)
		ids.append(t.id)
		if not s.umhauen(t, Sim.IRRLICHT, Vector2.from_angle(s.rng.randf() * TAU), 2.2, glied): # wer nicht fällt, zuckt
			t.stun = maxf(t.stun, 0.8)
		t = null
		var bd := 30.0
		for e in s.enemies:
			var d := e.pos.distance_squared_to(p)
			if d < bd and s.frei(e) and not ids.has(e.id):
				bd = d
				t = e
	if s.record_events:
		s.events.append({"e": "kettenblitz", "punkte": punkte, "ids": ids})

## Sprengt alles weg. Wer davonfliegt, trägt manchmal selbst eine Lunte und platzt beim Landen.
static func knall(s: Dammbruch, p: Vector2, nr: int) -> void:
	var g := s.mass(Sim.SCHLEIM)
	var r := (2.7 if nr == 0 else 1.7) * g
	var weiter: bool = nr < 2 + int(s.ausbau[Sim.SCHLEIM] * 0.4)
	var n := 0
	var vorher := s.kills
	s.aufleuchten(p, r + 1.5, 1.2)
	for e in nahe(s, p, r):
		s.umhauen(e, Sim.SCHLEIM, e.pos - p + Vector2.from_angle(s.rng.randf() * TAU) * 0.3, s.rng.randf_range(4.0, 6.5), nr)
		if weiter and e.air > 0.0 and n < 3 and s.rng.randf() < 0.45:
			n += 1
			e.bombe = nr + 1
	s.blast_best = maxi(s.blast_best, s.kills - vorher)
	if s.record_events:
		s.events.append({"e": "knall", "pos": p, "r": r, "nr": nr})

static func besitzen(s: Dammbruch, e: Sim.Unit) -> bool:
	if e.bes > 0.0 or s.riese(e) or not s.frei(e):
		return false
	e.bes = 5.0
	e.target = null
	e.r_cd = 0.3
	e.tot = true
	if s.record_events:
		s.events.append({"e": "besessen", "id": e.id, "pos": e.pos})
	return true

static func anzuenden(s: Dammbruch, e: Sim.Unit) -> bool:
	if e.fackel > 0.0 or e.kind == Sim.KOLOSS or s.riese(e) or not s.frei(e):
		return false
	e.fackel = s.rng.randf_range(1.6, 2.4)
	e.vel = Vector2.from_angle(s.rng.randf() * TAU)
	if s.record_events:
		s.events.append({"e": "fackel", "id": e.id, "pos": e.pos, "t": e.fackel})
	return true

static func ableger(s: Dammbruch, p: Vector2, von: Vector2) -> void:
	if s.pilze.size() >= 30:
		return
	s.pilze.append({"id": s.neue_id(), "pos": p, "t": s.rng.randf_range(0.9, 1.4)})
	if s.record_events:
		s.events.append({"e": "ableger", "id": s.pilze[-1].id, "pos": p, "von": von, "t": s.pilze[-1].t})

static func huepf(s: Dammbruch, p: Vector2, r: float, voll: float, glied: int) -> void:
	for e in nahe(s, p, r):
		s.umhauen(e, Sim.HASE, Vector2.from_angle(s.rng.randf() * TAU), s.rng.randf_range(1.8, 3.4), glied, voll)
	for u in s.troops:
		u.boost = maxf(u.boost, 1.5)
	if s.record_events:
		s.events.append({"e": "huepf", "pos": p, "r": r})

static func kueken(s: Dammbruch, p: Vector2, n: int) -> void:
	var a := s.rng.randf() * TAU
	for i in n:
		if s.kueken.size() < 40:
			s.kueken.append({"id": s.neue_id(), "pos": p, "vel": Vector2.from_angle(a + i * TAU / n) * 7.0, "t": 2.0})

static func windhose(s: Dammbruch, u: Sim.Unit, g: float, a: float) -> bool:
	if u.slot % 2 == 1: # jede zweite jagt weiter wie immer
		return false
	if u.r_t <= 0.0:
		if u.r_cd > 0.0 or s._densest(s.kp, 16.0) == null:
			return false
		u.r_t = 3.6
		melden(s, u, 3.6, 2.0 * g)
	u.r_t -= T
	if (s.tick + u.id) % 5 == 0 or u.target == null or u.target.gone:
		u.target = s._densest(s.kp, 14.0)
	s._steer(u, u.target.pos if u.target != null else s.kp + Vector2.from_angle(u.angle) * 6.0, 5.6, 3.0)
	var dran := s.geklebt(u)
	var platz := 9 + int(4.0 * a) - dran.size()
	for e in nahe(s, u.pos, 1.9 * g):
		if e.kind == Sim.KOLOSS or s.riese(e) or platz <= 0:
			s.umhauen(e, u.kind, (e.pos - u.pos).orthogonal(), 5.0, 0)
			continue
		platz -= 1
		s.kleben(e, u, dran.size())
		dran.append(e)
	if u.r_t <= 0.0:
		u.r_cd = 3.0
		_loslassen(s, u, dran, 7.0, 11.0)
	return true

static func klatsche(s: Dammbruch, u: Sim.Unit, g: float, a: float) -> bool:
	if u.r_t <= 0.0:
		if u.r_cd > 0.0:
			return false
		var um := nahe(s, u.pos, 7.5)
		if um.size() < 4 and not um.any(s.riese):
			return false
		u.r_t = 2.6
		u.r_n = 0
		var platz := 7 + int(3.0 * a)
		for e in um:
			if e.kind != Sim.KOLOSS and not s.riese(e) and platz > 0:
				platz -= 1
				s.kleben(e, u, 7 + int(3.0 * a) - platz)
		melden(s, u, 2.6, 2.4 * g)
		return true
	u.r_t -= T
	var dran := s.geklebt(u)
	var n := int((2.6 - u.r_t) / 0.65)
	if n > u.r_n and u.r_n < 3: # klatsch, klatsch, klatsch
		u.r_n = n
		var seite := quer(s, u) * (1.0 if n % 2 else -1.0)
		var p := u.pos + seite * 2.7 * g
		for e in nahe(s, u.pos, 7.5): # steht ein Großer da, bekommt er es ab
			if s.riese(e):
				p = e.pos
				seite = (p - u.pos).normalized()
		for e in nahe(s, p, 2.3 * g):
			s.umhauen(e, u.kind, e.pos - p + seite * 0.5, s.rng.randf_range(3.5, 6.0), 0)
		if s.record_events:
			s.events.append({"e": "klatsch", "id": u.id, "pos": p, "r": 2.3 * g, "nr": n})
	if u.r_t <= 0.0:
		u.r_cd = 3.0
		_loslassen(s, u, dran, 5.0, 9.0)
	return true

static func quer(s: Dammbruch, u: Sim.Unit) -> Vector2:
	return (u.pos - s.kp).normalized().orthogonal()

static func _loslassen(s: Dammbruch, u: Sim.Unit, dran: Array[Sim.Unit], ab: float, bis: float) -> void:
	for i in dran.size():
		var e := dran[i]
		e.an = null
		e.pos = u.pos
		s.umhauen(e, u.kind, Vector2.from_angle(i * TAU / dran.size() + s.rng.randf() * 0.4), s.rng.randf_range(ab, bis), 0, 1.6)
	if s.record_events:
		s.events.append({"e": "birst", "pos": u.pos, "n": dran.size(), "kind": u.kind})

# ---------------------------------------------------------------- was unterwegs ist, einmal je Takt

static func welt(s: Dammbruch) -> void:
	for r in s.ringe:
		var alt: float = r.r
		r.r += 13.0 * T
		for e in nahe(s, r.pos, r.r):
			if e.pos.distance_to(r.pos) >= alt - 0.6:
				s.umhauen(e, r.k, (e.pos - r.pos).rotated(s.rng.randf_range(-0.3, 0.3)), r.weit * s.rng.randf_range(0.8, 1.2), 0, r.voll)
	s.ringe = s.ringe.filter(func(r: Dictionary) -> bool: return r.r < r.bis)
	for i in mini(5, s.knaller.size()):
		var k: Array = s.knaller.pop_front()
		knall(s, k[0], k[1])
	var platzt := []
	for p in s.pilze:
		p.t -= T
		if p.t <= 0.0:
			platzt.append(p)
	for p in platzt: # Trampolin: Alle fliegen hoch und sind danach vergiftet
		s.pilze.erase(p)
		var r := 1.7 * s.mass(Sim.PILZ)
		for e in nahe(s, p.pos, r):
			s._poison(e, s._troop_dmg(Sim.PILZ))
			s.umhauen(e, Sim.PILZ, e.pos - p.pos + Vector2.from_angle(s.rng.randf() * TAU), s.rng.randf_range(2.5, 4.5), 0)
		if s.record_events:
			s.events.append({"e": "trampolin", "id": p.id, "pos": p.pos, "r": r})
	for g in s.eier:
		g.t -= T
		if g.t > 0.0:
			continue
		var r := 2.3 * s.mass(Sim.HUHN)
		for e in nahe(s, g.hin, r):
			s.umhauen(e, Sim.HUHN, e.pos - g.hin, s.rng.randf_range(4.0, 6.0), 0)
		kueken(s, g.hin, 3 + int(s.ausbau[Sim.HUHN] * 0.6))
		if s.record_events:
			s.events.append({"e": "eibruch", "id": g.id, "pos": g.hin, "r": r})
	s.eier = s.eier.filter(func(g: Dictionary) -> bool: return g.t > 0.0)
	for k in s.kueken:
		k.t -= T
		if not Variante.wache(s, k):
			k.pos += k.vel * T
		var n := 0
		for e in nahe(s, k.pos, 0.8):
			s.umhauen(e, Sim.HUHN, k.vel.rotated(0.6 if e.id % 2 else -0.6), 3.4, 0)
			n += 1
			if n >= 2:
				break
	s.kueken = s.kueken.filter(func(k: Dictionary) -> bool: return k.t > 0.0)

## Ein Besessener: läuft zu den eigenen Leuten und haut sie um. Am Ende steht er für dich auf.
static func besessen(s: Dammbruch, e: Sim.Unit) -> void:
	e.bes -= T
	e.spuk = e.bes # zeigt, dass ein Geist auf ihm reitet
	if e.bes <= 0.0:
		s.armee(e.pos, e.kind)
		s.erledigt(e, Sim.GEIST)
		return
	e.r_cd -= T
	if (s.tick + e.id) % 4 == 0 or e.target == null or e.target.gone or e.target.bes > 0.0:
		e.target = null
		var bd := INF
		for o in s.enemies:
			if o != e and o.bes <= 0.0 and s.frei(o):
				var d := o.pos.distance_squared_to(e.pos)
				if d < bd:
					bd = d
					e.target = o
	if e.target == null:
		return
	var zu := e.target.pos - e.pos
	if zu.length() > 1.2 + Sim.E_SIZE[e.target.kind] * 0.5:
		e.pos += zu.normalized() * 4.4 * T
	elif e.r_cd <= 0.0:
		e.r_cd = 0.7
		s._swing(e, e.target.pos)
		s.umhauen(e.target, Sim.GEIST, zu, 4.5 if e.kind != Sim.KOLOSS else 8.0, 0)

## Brennt und rennt schreiend im Zickzack durch die Reihen, am Ende geht er ab wie eine Rakete.
static func brennt(s: Dammbruch, e: Sim.Unit) -> void:
	e.fackel -= T
	if (s.tick + e.id) % 5 == 0:
		var t := s._densest(e.pos, 9.0, e)
		if t != null:
			e.vel = (t.pos - e.pos).normalized().rotated(s.rng.randf_range(-0.9, 0.9))
	e.pos += e.vel.normalized() * 6.2 * T
	s._around(e, Sim.KETTLE_R + 0.5)
	if s.tick % 2 == 0:
		for o in nahe(s, e.pos, 0.8):
			if o != e and o.fackel <= 0.0:
				s._ignite(o, s._troop_dmg(Sim.FEUER))
				if s.rng.randf() < 0.12 and s.fackeln < 10 + int(4.0 * s.ausbau[Sim.FEUER]):
					s.fackeln += 1
					anzuenden(s, o)
				elif s.rng.randf() < 0.35:
					s.umhauen(o, Sim.FEUER, e.vel.rotated(0.7 if o.id % 2 else -0.7), 3.0, 0)
	if e.fackel <= 0.0:
		e.fackel = 0.0
		s.umhauen(e, Sim.FEUER, e.vel, 9.0, 0, 3.0)

## Ein Gelandeter tritt bei einer anderen ausgerasteten Truppe etwas los. So schaukeln sich passende Truppen gegenseitig hoch.
static func funke(s: Dammbruch, k: int, p: Vector2, glied: int) -> void:
	match k:
		Sim.SKELETT:
			s.armee(p, Sim.SCHLAEGER)
		Sim.SCHLEIM:
			s.knaller.append([p, 1])
		Sim.IRRLICHT:
			var t := s._nearest(p, 6.0)
			if t != null:
				blitz(s, p, t, 4 + int(s.ausbau[k]), glied)
		Sim.GOLEM:
			ring(s, p, 2.6 * s.mass(k), k, 4.0, 0.8, "beben")
		Sim.KRAEHEN, Sim.MOPS:
			ring(s, p, 2.2 * s.mass(k), k, 6.5, 0.8, "stoss")
		Sim.GEIST:
			for e in nahe(s, p, 2.5):
				if besitzen(s, e):
					break
		Sim.PILZ:
			ableger(s, p, p)
		Sim.FEUER:
			for e in nahe(s, p, 2.5):
				if anzuenden(s, e):
					break
		Sim.HASE, Sim.KRAKE:
			huepf(s, p, 2.6 * s.mass(k), 0.6, glied)
		Sim.HUHN:
			kueken(s, p, 2)
	if s.record_events:
		s.events.append({"e": "funke", "kind": k, "pos": p})

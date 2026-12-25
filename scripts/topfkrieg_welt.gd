class_name TopfkriegWelt
extends KernWelt
## Bild zu "Zwei Töpfe" (topfkrieg.gd): links dein Topf, rechts ein roter. Was dir gehört, ist bunt, sein Land ist schwarz-weiß, so sieht man die Front.
## Alle Leute gehen hier durch, eigene und fremde. Nur Bosse laufen über die Wege des normalen Spiels.

const GROSS := {Sim.SKELETT: 0.74, Sim.GOLEM: 1.12, Sim.SCHLEIM: 0.72, Sim.FEUER: 0.84, Sim.IRRLICHT: 0.74, Sim.KRAEHEN: 0.72, Sim.MOPS: 1.05, Sim.HASE: 0.95, Sim.HUHN: 0.95, Sim.GEIST: 0.8}
const FEIND := [0.72, 0.76, 1.2]
const SCHWEBT := {Sim.KRAEHEN: 2.0, Sim.GEIST: 0.5, Sim.IRRLICHT: 0.9}

var tk: Topfkrieg
var roter := Kessel.new()
var sud := Color("8fe05a")
var spos := Vector3.ZERO
var da_seit := 0.0 # seit wann der rote Topf im Bild ist

func _init() -> void:
	super()
	rausch.free()
	rausch = TopfkriegBild.new(self)

func _ready() -> void:
	super()
	add_child(roter)

func start(s: Sim) -> void:
	tk = s
	super(s)
	roter.reset("kessel-druck", PI)
	roter.tint = Color(1.2, 0.16, 0.18)
	da_seit = 9.0
	spos = v3(tk.gp)

func abstand() -> float: # beide Töpfe füllen das Bild
	return super() / nah * 0.74

## Bunt ist alles diesseits der Front.
func _ground_goal() -> float:
	return 60.0 if tk.won else 5.0 + tk.front * (Topfkrieg.WEIT - 4.0) if tk.zug <= 0.0 else Topfkrieg.WEIT * 0.8

func farbfleck(m: ShaderMaterial) -> void: # sein Topf bleibt auch im Grauen rot
	super(m)
	m.set_shader_parameter("rot_bleibt", 1.0)

func ganz_bunt() -> bool:
	return false

func draw(delta: float, alpha: float, moving: bool) -> void:
	super(delta, alpha, moving)
	var g := tk.haupt() # der Sud und der Schein um den Topf haben die Farbe des Gerichts
	sud = sud.lerp(brew if tk.form[g] == 0 else brew.lerp(Topfkrieg.GERICHT[g][2], 0.4 + 0.2 * tk.form[g]), minf(1.0, delta * 3.0))
	kettle.saft = sud
	schein.modulate = Color(HOF.lerp(sud, 0.25 + 0.15 * tk.form[g]), HOF.a)
	kulisse.boden.set_shader_parameter("gc", Vector3(sud.r, sud.g, sud.b))
	_roter(delta)

func _roter(delta: float) -> void:
	da_seit += delta
	var ziel := v3(tk.gp)
	if tk.zug > 0.0 or tk.won: # der alte ist zersprungen
		roter.visible = false
		da_seit = 0.0
		return
	roter.visible = true
	var k := clampf(da_seit / 0.9, 0.0, 1.0) # der nächste springt von rechts herein
	spos = ziel + Vector3(14.0 * (1.0 - k), 7.0 * sin(k * PI), 0)
	if k >= 1.0 and da_seit - delta < 0.9:
		trick.staub(ziel, 2.4, 5)
		trick.stoss(Vector2.DOWN, 0.5)
		roter.jolt(2.0)
	roter.leben = tk.gp_hp / tk.gp_max
	roter.saft = Color("5a2030")
	roter.takt = kettle.takt
	roter.beat_goal = kettle.beat_goal
	var chef := tk.wave == Topfkrieg.ETAPPEN.size() - 1
	var g := 1.3 if chef else 1.0 + 0.02 * tk.wave
	var rot := 0.5 + 0.5 * sin(t * 18.0) if tk.zu[1] > 0.0 else 0.0
	roter.tint = Color(1.2, 0.16, 0.18).lerp(Color(1.6, 0.9, 0.5), rot * 0.7)
	roter.update(delta, spos, PI, 1 + mini(2, tk.wave / 4), g, cam.global_basis)
	_shadow(Vector3(spos.x, 0, spos.z), 3.4)

func _place(u: Sim.Unit, enemy: bool, delta: float, alpha: float, moving: bool) -> void:
	if enemy and Sim.is_boss(u.kind):
		super(u, true, delta, alpha, moving)
		return
	_einer(u as Topfkrieg.Mann, delta, alpha)

func _einer(u: Topfkrieg.Mann, delta: float, alpha: float) -> void:
	var s: Show = shows.get(u.id)
	var name_: String = "figuren/" + (RISEN[u.kind] if u.seite else TROOP[u.kind] if u.eigen else ENEMY[u.kind])
	if s != null and s.name != name_: # übergelaufen
		s.f.queue_free()
		s = null
	if s == null:
		s = Show.new()
		s.name = name_
		s.ruhe = 0.0 # sonst steht ein Übergelaufener sekundenlang als Riese da
		s.f = schar.neu(name_)
		s.id = u.id
		s.f.samen = u.id & 63
		s.f.matt = 1.0 if u.eigen else 0.85
		s.f.play(&"laufen")
		s.f.frame = u.id % 6
		s.z.eigen = randf_range(0.94, 1.08)
		shows[u.id] = s
	var f := s.f
	var wo := u.prev.lerp(u.pos, alpha)
	var p := Vector3(wo.x, 0.0, wo.y)
	s.feet = p
	var g: float = REST * s.z.eigen * (FEIND[u.kind] if not u.eigen or u.seite else GROSS[u.kind])
	if u.eigen and not u.seite and u.kind == Sim.MOPS and tk.kunst.has(Sim.MOPS):
		g *= 1.3
	if u.air > 0.0:
		var k := clampf(1.0 - (u.air - alpha * Sim.TICK) / u.air_t, 0.0, 1.0)
		var hoch := sin(k * PI)
		p.y = hoch * u.hoehe + (3.4 * (1.0 - k) if not u.tot and s.act != 1.0 else 0.0) # sie kommen oben aus dem Topf
		var a := 0.0
		if u.tot:
			if s.act != 1.0:
				s.act = 1.0
				_play(f, &"ko" if f.gang.has(&"ko") else &"flug" if f.gang.has(&"flug") else &"getroffen")
				f.speed_scale = 1.4
				s.ruhe = randf_range(4.0, 9.0) * (1.0 if u.goal.x > u.from.x else -1.0)
			a = -s.ruhe * k
		else: # Salto aus dem Topf
			_play(f, &"flug" if f.gang.has(&"flug") else &"laufen")
			a = -TAU * smoothstep(0.1, 0.9, k) * (1.0 if u.eigen else -1.0)
			f.schau(not u.eigen)
			s.left = not u.eigen
			s.ruhe = 0.25
		var gg := g * (1.0 + 0.25 * hoch) * (1.0 if u.tot else 0.6 + 0.4 * minf(1.0, k * 3.0))
		f.x = (trick.bx * cos(a) + trick.by * sin(a)) * gg
		f.y = (trick.by * cos(a) - trick.bx * sin(a)) * gg
		f.position = p - f.y * s.mitte * 0.9 + trick.by * s.mitte * 0.9 * g
		_shadow(Vector3(p.x, 0, p.z), 0.7 * (1.0 - 0.4 * hoch))
		return
	s.act = 0.0
	s.ruhe = maxf(0.0, s.ruhe - delta) # nach dem Landen kurz platt
	var links := u.vel.x < 0.0 if u.target == null else u.target.pos.x < wo.x
	if u.target != null and absf(u.target.pos.x - wo.x) < 0.3:
		links = s.left
	if s.left != links:
		s.left = links
		f.schau(links)
	var her := tk.time - u.gehaut
	var weh := tk.time - u.getroffen
	var haut := her < 0.35
	var platt := s.ruhe / 0.25
	var w_ := sin(t * 13.0 + u.id * 1.7)
	var geht := u.pos.distance_squared_to(u.prev) > 0.0001
	if u.stun > 0.0: # liegt und setzt sich gleich wieder zusammen
		var q := clampf(u.stun / 1.1, 0.0, 1.0)
		f.x = trick.bx * g * (1.0 + 0.3 * q)
		f.y = trick.by * g * (1.0 - 0.8 * q)
		f.position = p + Vector3(randf_range(-0.05, 0.05), 0, 0)
		return
	if u.kind == Sim.MOPS and u.eigen and not u.seite:
		var dreh := -wo.x * 1.3 / g
		trick._setz(f, Vector3(p.x, 0.15 * absf(sin(dreh * 2.0)), p.z), g, g, 0.0, dreh, s.mitte)
		_play(f, &"laufen")
		_shadow(p, 1.0)
		if u.reihe and randf() < delta * 5.0:
			trick.staub(p, 0.7, 1)
		return
	_play(f, &"angriff" if haut and f.gang.has(&"angriff") else &"laufen" if geht or not f.gang.has(&"warten") else &"warten")
	f.speed_scale = 1.7 if haut else 1.4
	f.hell = 1.0
	var vor := (0.55 * sin(clampf(her / 0.35, 0.0, 1.0) * PI) if haut else 0.0) * (-1.0 if s.left else 1.0)
	var zuck := 0.22 * (1.0 - weh / 0.18) if weh < 0.18 else 0.0
	f.x = trick.bx * g * (1.0 - 0.05 * w_ + zuck + 0.35 * platt)
	f.y = trick.by * g * (1.0 + 0.07 * w_ - zuck - 0.35 * platt) + trick.bx * g * (0.5 * vor + 0.06 * w_)
	f.modulate = Color(1.7, 1.7, 1.7) if weh < 0.09 else Color(1.25, 1.1, 0.8) if u.wild > tk.time else Color(1.2, 0.85, 1.5) if u.seite else Color.WHITE
	var hoch2: float = SCHWEBT.get(u.kind, 0.0) if u.eigen and not u.seite else 0.0
	if u.kind == Sim.GEIST and u.auf and not u.seite: # die Wiedergekommenen schweben hoch über den anderen
		hoch2 = 1.9
		f.modulate = Color(1.15, 1.0, 1.45)
	f.position = p + trick.bx * vor * 0.8 + Vector3(0, hoch2 + 0.12 * hoch2 * sin(t * 4.0 + u.id), 0)
	_shadow(p, 0.75 * g / REST)

func _farewell(s: Show) -> void:
	if s.act == 1.0 and s.f.echt != null: # übergelaufene Große haben kein Bild zum Liegen
		trick.staub(s.feet, 1.4, 4)
		s.f.queue_free()
		return
	if s.act == 1.0 and s.f.echt == null:
		if reste.size() >= RESTE:
			reste.pop_front()[0].queue_free()
		var f := s.f
		f.position = s.feet
		f.x = trick.bx * REST * 0.8 * s.z.eigen
		f.y = trick.by * REST * 0.34 * s.z.eigen
		f.speed_scale = 0.0
		f.matt = 0.65
		f.modulate = Color.WHITE
		f.sorting_offset = -3.0
		reste.append([f, randf() * 1.5])
		if reste.size() % 4 == 0:
			trick.staub(s.feet, 0.6, 1)
		return
	super(s)

func play(ev: Dictionary) -> void:
	match ev.e:
		"spuckt":
			if ev.eigen:
				kick += 0.8
				for i in 4:
					_splat(kettle.top(), DROPS[i], 2.5, 0.5)
			else:
				roter.jolt(0.6)
				for i in 4:
					_splat(roter.top(), Color("241a2a"), 2.5, 0.5)
		"topf_weh":
			if ev.schwarz:
				roter.jolt(clampf(ev.dmg * 0.06, 0.1, 0.8))
				roter.blitz = maxf(roter.blitz, 0.7)
				if randf() < 0.4:
					roter.weh(0.4)
			else:
				kettle.jolt(clampf(ev.dmg * 0.06, 0.1, 0.8))
				kettle.blitz = maxf(kettle.blitz, 0.6)
				if randf() < 0.4:
					kettle.weh(0.4)
		"kocht_ueber":
			var c := (kettle if ev.eigen else roter).top()
			var p := v3(ev.pos)
			_fx("explosion-gold" if ev.eigen else "explosion-gegner", c, 3.4)
			trick.beben(p, 12.0, 6.0)
			trick.stoss(Vector2.RIGHT if ev.eigen else Vector2.LEFT, 1.0)
			for i in 26:
				_splat(c, DROPS[i % 5] if ev.eigen else Color("241a2a"), 7.0, 1.0)
			(kettle if ev.eigen else roter).jolt(3.0)
			if ev.eigen:
				kettle.schreck(1.2)
				shake = maxf(shake, 0.8)
			else:
				roter.schreck(1.2)
				kettle.freu(1.2)
				helfer.jubeln(1.2)
		"zersprungen":
			var p := v3(ev.pos)
			_fx("explosion-gold", p + Vector3(0, 1.5, 0), 5.0)
			for i in 40:
				_splat(p + Vector3(0, 2.0, 0), DROPS[i % 5] if i % 2 else Color("241a2a"), 8.0, 1.1)
			trick.beben(p, 14.0, 7.0)
			trick.stoss(Vector2.RIGHT, 1.0)
			shake = maxf(shake, 0.7)
			kettle.freu(2.4)
			helfer.jubeln(2.4)
		"form":
			for i in 14 + 8 * ev.stufe:
				_splat(kettle.top(), Topfkrieg.GERICHT[ev.g][2], 6.0, 0.9)
			kettle.jolt(2.0)
			kettle.freu(1.6)
			helfer.jubeln(1.6)
			trick.beben(v3(tk.kp), 4.0 + 3.0 * ev.stufe, 5.0)
		"donner":
			trick.staub(v3(ev.pos), 0.6, 1)
			if tk.form[Topfkrieg.WETTER] < 3:
				trick.stoss(Vector2.DOWN, 0.15)
		"walze":
			trick.staub(v3(tk.kp + Vector2(3, 0)), 1.6, 4)
			if ev.n > 5:
				trick.beben(v3(tk.kp), 8.0, 4.0)
		"platzt":
			_fx("explosion-gruen", v3(ev.pos, 0.6), 0.55 * ev.r)
		"steht_auf":
			trick.staub(v3(ev.pos), 0.7, 1)
		"verhext":
			if randf() < 0.35:
				_fx("zacken-gruen", v3(ev.pos, 0.8), 1.0)
		"wave":
			trick.staub(kpos, 1.4, 3)
	rausch.ereignis(ev)
	if ev.e in ["die", "swing", "hurt", "karte"]:
		super(ev)

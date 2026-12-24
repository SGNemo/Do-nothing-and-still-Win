class_name Variantenbild
extends Wuerze
## Zeichnet, was die Truppenvarianten tun (variante.gd). Reine Darstellung, mit demselben Baukasten wie die Skills.
## Bilder: tools/werkstatt/varianten.py, gleiche Reihenfolge wie hier. Die Figuren selbst sind die des Originals, anders gefärbt und anders groß.

enum { V_KNOCHEN, V_SEELE, V_BALL, V_KLECKS, V_PFUETZE, V_SOG, V_BUH, V_LOHE, V_PLUMPS, V_KNALL, V_TAKT, V_DOMINO, V_FORMEN }

var orte := {} # id -> [Ort im Bild, noch da]

func _init(world: World) -> void:
	super(world)
	datei = "varianten"
	formen = V_FORMEN

func start() -> void:
	super()
	orte.clear()

func _sek(sek: float) -> float:
	return sek / maxf(0.5, w.pace)

## Drehung im Bild für eine Richtung am Boden
func _winkel(d: Vector2) -> float:
	var v := Vector3(d.x, 0, d.y)
	return atan2(v.dot(w.trick.by), v.dot(w.trick.bx))

static func farbe(k: int, v: int) -> Color:
	return Color(Variante.von(k, v).farbe) if v > 0 else Color.WHITE

func laufen(delta: float, moving: bool) -> void:
	var s: Dammbruch = w.sim
	if moving:
		t += delta
	voll.fill(0)
	for id in orte:
		orte[id][1] = false
	for q in s.wuerfe:
		var hin := World.v3(q.pos, 1.0)
		if not orte.has(q.id):
			orte[q.id] = [hin, true]
		var o: Array = orte[q.id]
		o[1] = true
		o[0] = o[0].lerp(hin, 1.0 - exp(-22.0 * delta))
		var g: float = 1.0 + 0.25 * (s.mass(q.k) - 1.0)
		w._shadow(Vector3(o[0].x, 0, o[0].z), 0.8)
		if q.art == "knochen":
			_setz(VORN, V_KNOCHEN, _bild(q.id, 20.0), o[0], 2.5 * g, 2.5 * g)
		else:
			_setz(VORN, V_SEELE, _bild(q.id, 14.0), o[0] + w.trick.by * 0.2 * sin(t * 12.0 + q.id), 2.3 * g, 2.3 * g, _winkel(q.vel))
	for id in orte.keys():
		if not orte[id][1]:
			orte.erase(id)
	for p in s.pfuetzen:
		var q := minf(1.0, (4.0 - p.t) * 5.0) * minf(1.0, p.t * 2.5)
		_setz(BODEN, V_PFUETZE, _bild(p.id, 6.0), World.v3(p.pos, 0.05), p.r * 2.5 * q, p.r * 1.6 * q)
	_einmalige(delta if moving else 0.0)
	for i in 3:
		lagen[i].visible_instance_count = voll[i]

## Striche, in die Fläche von rauschbild.gd gezeichnet
func striche(r: Rauschbild) -> void:
	var s: Dammbruch = w.sim
	if s.varianten[Sim.IRRLICHT] == 2 and s.raging(Sim.IRRLICHT): # der Zaun summt auch zwischen zwei Schlägen
		var alle := Variante.lichter(s).filter(func(u: Sim.Unit) -> bool: return w.shows.has(u.id))
		var n := alle.size()
		for i in (n if n > 2 else n - 1):
			var a: Vector3 = w.shows[alle[i].id].feet + Vector3(0, 1.0, 0)
			var b: Vector3 = w.shows[alle[(i + 1) % n].id].feet + Vector3(0, 1.0, 0)
			var pts: Array[Vector3] = []
			for j in 9:
				pts.append(a.lerp(b, j / 8.0) + Vector3(0, sin(j * 2.3 + t * 21.0 + i) * 0.22 * (1.0 if j % 8 else 0.0), 0))
			r._band(pts, 0.09, Color("ff8ae0"), false)
	if s.varianten[Sim.KRAKE] == 2:
		for u in s.troops:
			if u.kind != Sim.KRAKE or u.r_t <= 0.0 or not w.shows.has(u.id):
				continue
			var m: Vector3 = w.shows[u.id].feet + Vector3(0, 1.3, 0)
			for i in 4:
				var a := dreh(u) + i * TAU / 4.0
				var pts: Array[Vector3] = []
				for j in 8:
					var q := j / 7.0
					pts.append(m + Vector3(cos(a - 0.7 * q), 0.0, sin(a - 0.7 * q)) * 3.0 * s.mass(Sim.KRAKE) * q)
				r._band(pts, 0.17, Color("ffc46a"), false)

func dreh(u: Sim.Unit) -> float:
	return t * 11.0 + u.id

# ---------------------------------------------------------------- Figuren

## Nach World._place, wenn gerade ein Ausraster läuft
func truppe(s: World.Show, u: Sim.Unit) -> void:
	match u.kind:
		Sim.KRAKE:
			s.gleitet = false
			s.f.x *= cos(t * 11.0) * 0.18 + 1.0
		Sim.SKELETT, Sim.GOLEM, Sim.KRAEHEN: # mitten im Satz
			s.gleitet = false

## Wen sie gerade schleppen. false: gehört nicht zu einer Variante
func gepackt(s: World.Show, u: Sim.Unit, delta: float) -> bool:
	var wer := u.an
	var b := w.sim as Dammbruch
	if wer.kind != Sim.KRAEHEN and wer.kind != Sim.KRAKE or b.varianten[wer.kind] != 2:
		return false
	if not w.shows.has(wer.id):
		return true
	s.gleitet = false
	var m: Vector3 = w.shows[wer.id].feet
	var p: Vector3
	var a := 0.0
	if wer.kind == Sim.KRAEHEN: # baumeln unter den Krähen
		p = m + Vector3(sin(u.platz * 2.4) * 0.9, 1.3 + 0.35 * (u.platz % 3), cos(u.platz * 2.4) * 0.6)
		a = PI + 0.4 * sin(t * 14.0 + u.id)
	else:
		var w0 := dreh(wer) + u.platz * TAU / maxi(4, b.geklebt(wer).size())
		p = m + Vector3(cos(w0), 0, sin(w0)) * 3.0 * b.mass(Sim.KRAKE) + Vector3(0, 0.9, 0)
		a = -0.5 * PI * signf(cos(w0 + PI * 0.5))
	s.f.position = s.f.position.lerp(p, 1.0 - exp(-24.0 * delta))
	w.trick._setz(s.f, s.f.position, s.size * 0.95, s.size * 0.95, 0.0, a, s.mitte)
	s.f.sorting_offset = 1.0
	w._play(s.f, "ko" if s.f.gang.has(&"ko") else "getroffen")
	s.f.speed_scale = 1.4
	return true

# ---------------------------------------------------------------- Ereignisse

## Generalprobe: Über dem Kessel ruft das Megafon
func _megafon() -> void:
	var m := Sprite3D.new()
	m.texture = load("res://stil/karten/r19.png")
	m.pixel_size = 3.0 / m.texture.get_height()
	m.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true
	m.render_priority = 5
	m.position = w.kpos + w.trick.by * (4.6 + w.kettle.wesen.hoch) * w.shown_scale
	w.add_child(m)
	m.scale = Vector3.ONE * 0.2
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 3:
		tw.tween_property(m, "scale", Vector3(1.18, 0.9, 1.0), 0.09)
		tw.tween_property(m, "scale", Vector3.ONE, 0.14)
	tw.tween_property(m, "scale", Vector3.ONE * 0.05, 0.2).set_delay(0.5)
	tw.tween_callback(m.queue_free)

func ereignis(ev: Dictionary) -> void:
	var tr := w.trick
	match ev.e:
		"satz":
			if w.shows.has(ev.id):
				w.shows[ev.id].z.q = 0.6
				w.shows[ev.id].z.wach = true
				tr.staub(w.shows[ev.id].feet, 1.2, 2)
		"zaun":
			(w as DammbruchWelt).rausch.ereignis({"e": "kettenblitz", "punkte": ev.punkte, "ids": ev.ids})
		"beben":
			match ev.art:
				"buh":
					zeig(V_BUH, VORN, World.v3(ev.pos, 2.4), 6.0, 0.7)
				"wolke":
					for i in 5:
						zeig(V_KNALL, VORN, World.v3(ev.pos + Vector2.from_angle(i * TAU / 5.0) * ev.r * 0.55, 0.9), ev.r * 0.62, 0.55, Vector3.ZERO, 0.0, 0.04 * i)
				"pauke":
					tr.stoss(Vector2.DOWN, 0.5)
					tr.welle(World.v3(ev.pos), ev.r * 2.0)
		"puff":
			var p := World.v3(ev.pos, 0.8)
			match ev.art:
				"blitz":
					w.skills.zeig(Skillbild.S_BLITZ, Skillbild.VORN, p + w.trick.by * 5.0, 5.5, 0.34)
					zeig(V_KNALL, VORN, p, ev.r * 1.8, 0.4)
				"ei":
					w.skills.zeig(Skillbild.S_SCHALE, Skillbild.VORN, p, 1.2 + ev.r, 0.45)
				"flummi", "klebeknall":
					zeig(V_KNALL, VORN, p, ev.r * 2.0, 0.45)
					for i in 3:
						w._splat(p, World.kind_color(Sim.SCHLEIM), ev.r, 0.4)
				"aufschlag":
					w.skills.zeig(Skillbild.S_PLUMPS, Skillbild.VORN, p, 1.6 + ev.r, 0.45)
					tr.staub(World.v3(ev.pos), 1.6, 3)
				"seele":
					w.skills.zeig(Skillbild.S_KRACH, Skillbild.VORN, p, 1.2 + ev.r, 0.35)
				_:
					zeig(V_KNALL, VORN, p, ev.r * 2.1, 0.45)
		"wurfding":
			var form: int = {"tinte": V_KLECKS, "schleim": V_BALL}.get(ev.ding, -1)
			var g := 2.2 if ev.ding == "tinte" else 2.0
			var z: Zeichen = null
			if form >= 0:
				z = zeig(form, VORN, World.v3(ev.von, 1.0), g, _sek(ev.t))
			else:
				w.skills._flug(Skillbild.S_EI, World.v3(ev.von, 1.0), World.v3(ev.hin, 0.7), 1.5, _sek(ev.t), 4.0, 0.0)
			if z != null:
				z.zu = World.v3(ev.hin, 0.5)
				z.schleife = true
				z.spiegel = 0.0
				z.bogen = 3.0
				z.steif = true
		"feuerstoss":
			var m := World.v3(ev.pos + ev.dir * ev.lang * 0.55, 0.9)
			var lohe := zeig(V_LOHE, VORN, m, ev.lang * 1.25, 0.5, Vector3.ZERO, _winkel(ev.dir))
			if lohe != null:
				lohe.spiegel = 0.0
				lohe.flach = 0.62
			tr.stoss(ev.dir, 0.12)
		"zuendeln":
			zeig(V_KNALL, VORN, World.v3(ev.pos, 0.9), ev.r * 1.3, 0.4)
		"sog":
			zeig(V_SOG, BODEN, World.v3(ev.pos, 0.05), ev.r * 2.2, _sek(0.9))
		"domino":
			var stein := zeig(V_DOMINO, VORN, World.v3(ev.von, 1.2), 3.4, 0.4)
			if stein != null:
				stein.zu = World.v3(ev.hin, 0.9)
				stein.schleife = true
				stein.spiegel = 0.0
				stein.bogen = 6.0
				stein.steif = true
			zeig(V_KNALL, VORN, World.v3(ev.hin, 0.9), 3.6, 0.45, Vector3.ZERO, 0.0, 0.38)
		"probe":
			w.kettle.freu(2.0)
			_megafon()
		"suppe":
			if ev.n > 0:
				zeig(V_PLUMPS, VORN, w.kpos + w.trick.by * (3.6 + w.kettle.wesen.hoch) * w.shown_scale, 2.6 + 0.12 * ev.n, 0.6)
				w.kettle.jolt(1.0)
		"takt":
			for i in 3:
				w.skills.zeig(Skillbild.S_NOTE, Skillbild.VORN, World.v3(ev.pos, 2.5) + w.trick.bx * (i - 1) * 1.3, 1.5, 0.7, w.trick.by * 2.5 + w.trick.bx * (i - 1) * 2.0, 0.0, 0.06 * i)
			var z := zeig(V_TAKT, VORN, World.v3(ev.pos, 2.6), 3.0, 0.5)
			if z != null:
				z.spiegel = 0.0
		"prall":
			if tr.frei >= 1.0:
				tr.frei -= 1.0
				tr.marke(Trick.STERN, World.v3(ev.pos, 1.2), 2.0, Color("ffd45c"), 0.2)
			if w.shows.has(ev.id):
				w.shows[ev.id].z.q = 0.6
				w.shows[ev.id].z.wach = true

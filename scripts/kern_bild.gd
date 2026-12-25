class_name KernBild
extends Rauschbild
## Was im einfachen Kern zu sehen ist: Schwung, Blitz und Wucht so groß, wie die Zahl der Truppe es sagt.

func laufen(delta: float) -> void:
	im.clear_surfaces()
	flaechen_n = 0
	for i in range(kurz.size() - 1, -1, -1):
		var f: Array = kurz[i]
		f[1] += delta
		var k: float = f[1] / f[2]
		if k >= 1.0:
			kurz.remove_at(i)
			continue
		var ev: Dictionary = f[3]
		match f[0]:
			"schwung":
				_schwung(ev, k)
			"blitz":
				_blitze(ev, k)
			"wucht":
				_ringe(ev, k)

## Eine Klinge aus Licht fegt einmal herum und läuft dabei nach außen, genau bis zum Letzten, den sie erwischt.
func _schwung(ev: Dictionary, k: float) -> void:
	var m := World.v3(ev.pos, 0.7)
	var r: float = ev.r * (0.35 + 0.65 * sqrt(k))
	var dick: float = (0.1 + 0.035 * ev.r) * (1.0 - k * k)
	var arme := 1 if ev.n < 6 else 2 if ev.n < 40 else 3
	for i in arme:
		var a: float = ev.a + i * TAU / arme + k * 5.0
		_bogen(m, r, a, a + 2.4 / sqrt(arme), dick, Color(CREME, 1.0 - k * k))
		if ev.n >= 25:
			_bogen(m, r * 0.72, a - 0.5, a + 1.2, dick * 0.6, Color("ffd94a", 0.9 - k))

## Von einem zum nächsten, in mehreren Ästen, wenn es viele sind
func _blitze(ev: Dictionary, k: float) -> void:
	var von := World.v3(ev.pos, 1.9)
	for ast: Array in ev.aeste:
		var n := ast.size()
		var bis := mini(n, 1 + int(k * 2.2 * n))
		var pts: Array[Vector3] = [von]
		for i in range(maxi(0, int((k * 1.8 - 0.8) * n)), bis):
			var b := World.v3(ast[i], 0.9)
			if pts.size() == 1 and i > 0:
				pts.clear()
			elif not pts.is_empty():
				pts.append(pts[-1].lerp(b, 0.5) + w.trick.by * randf_range(-0.45, 0.45) + w.trick.bx * randf_range(-0.3, 0.3))
			pts.append(b)
		_band(pts, 0.13 + 0.02 * minf(5.0, ev.aeste.size()), Color("9ff4ff"), false)

## Schlag auf einen Großen: Je mehr Wucht, desto mehr Zacken stieben auseinander.
func _ringe(ev: Dictionary, k: float) -> void:
	var m := World.v3(ev.pos, 1.4)
	var g: float = ev.g
	var c := World.kind_color(ev.kind).lerp(CREME, 0.55)
	c.a = 1.0 - k * k
	var n := 5 + int(3.0 * g)
	for i in n:
		var a: float = ev.a + i * TAU / n
		var d := Vector3(cos(a), 0, sin(a)) * 1.0 + w.trick.by * 0.15
		var los: float = (0.9 + 1.5 * k) * g
		var pts: Array[Vector3] = [m + d * los, m + d * (los + 0.5 * g * (1.0 - k)), m + d * (los + 1.0 * g * (1.0 - k))]
		_band(pts, 0.11 * g * (1.0 - k), c)

func ereignis(ev: Dictionary) -> void:
	if ev.e in ["schwung", "kettenblitz_", "wucht"] and kurz.size() > 26:
		return
	match ev.e:
		"schwung":
			ev.a = randf() * TAU
			kurz.append(["schwung", 0.0, 0.26 + 0.012 * ev.r, ev])
			if ev.r > 4.0:
				w.trick.staub(World.v3(ev.pos), 1.0, 2)
		"kettenblitz_":
			ev.aeste = _aeste(ev.orte, ev.pos)
			kurz.append(["blitz", 0.0, 0.3, ev])
		"wucht":
			ev.g = clampf(0.55 + 0.16 * log(ev.n), 0.7, 1.8)
			ev.a = randf() * TAU
			kurz.append(["wucht", 0.0, 0.26, ev])
			var p := World.v3(ev.pos)
			if ev.kind == Sim.KRAKE:
				w._arm(World.v3(ev.von, 1.6), World.v3(ev.pos, 1.0), Color("ff4fa8"))
			if ev.gross:
				if ev.kind == Sim.GOLEM:
					w.trick.staub(p, 0.8 * ev.g, 3)
				if ev.n >= 75: # ab dem Ausrasten bebt der Boden
					w.trick.beben(p, 2.0 + 1.6 * ev.g, 4.0)
					w.trick.stoss(Vector2.DOWN, 0.18)
				for id in [ev.ziel]:
					if w.shows.has(id):
						w.shows[id].z.q = 0.72 if ev.n < 75 else 0.5
						w.shows[id].z.wach = true

## Teilt die Getroffenen in Fächer, in jedem läuft ein Blitz von innen nach außen.
func _aeste(orte: PackedVector2Array, von: Vector2) -> Array:
	var n := clampi(ceili(orte.size() / 14.0), 1, 9)
	var out: Array = []
	for i in n:
		out.append([])
	var mitte := orte[0] if not orte.is_empty() else von
	for p in orte: # sie kommen schon nach Abstand sortiert
		out[int(fposmod((p - mitte).angle(), TAU) / TAU * n) % n].append(p)
	return out.filter(func(a: Array) -> bool: return not a.is_empty())

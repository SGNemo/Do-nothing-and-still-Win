class_name TopfkriegBild
extends KernBild
## Was zwischen den beiden Töpfen fliegt und kracht: Feuerbälle, Tinte, Blitze, heiße Brühe, Trommelwellen.

const HEISS := Color("ff7a1e")
const TINTE := Color("4a3a58")
const LANG := {"blitzt": 0.28, "wumms": 0.3, "brennt": 0.4, "brueht": 0.55, "hilft": 0.6, "platzt": 0.3, "gruss": 0.22, "verhext": 0.6, "kocht_ueber": 0.8}

func ereignis(ev: Dictionary) -> void:
	if ev.e == "hilft" and ev.kind == Sim.HASE: # wen er antreibt, der leuchtet schon golden
		return
	if LANG.has(ev.e) and kurz.size() < 34:
		ev.a = randf() * TAU
		kurz.append([ev.e, 0.0, LANG[ev.e], ev])

func laufen(delta: float) -> void:
	im.clear_surfaces()
	flaechen_n = 0
	var tk: Topfkrieg = (w as TopfkriegWelt).tk
	for s: Array in tk.schuesse:
		var k: float = clampf(s[2] / s[3], 0.0, 1.0)
		var p := World.v3((s[0] as Vector2).lerp(s[1], k), 1.0 + 2.2 * sin(k * PI))
		var q := World.v3((s[0] as Vector2).lerp(s[1], maxf(0.0, k - 0.16)), 1.0 + 2.2 * sin(maxf(0.0, k - 0.16) * PI))
		_band([q, q.lerp(p, 0.5), p] as Array[Vector3], 0.26, HEISS if s[6] else TINTE)
		_scheibe(p, 0.3 if s[6] else 0.24, Color("ffd94a") if s[6] else Color("8a7a9a"))
	for i in range(kurz.size() - 1, -1, -1):
		var f: Array = kurz[i]
		f[1] += delta
		var k: float = f[1] / f[2]
		if k >= 1.0:
			kurz.remove_at(i)
			continue
		_male(f[0], f[3], k)

func _scheibe(m: Vector3, r: float, c: Color) -> void:
	var x := w.trick.bx as Vector3
	_band([m - x * r, m, m + x * r] as Array[Vector3], r * 1.1, c)

func _male(was: String, ev: Dictionary, k: float) -> void:
	var weg := 1.0 - k * k
	match was:
		"blitzt":
			var pts: Array[Vector3] = []
			for i in ev.orte.size():
				var b := World.v3(ev.orte[i], 1.0)
				if i > 0:
					pts.append(pts[-1].lerp(b, 0.5) + w.trick.by * randf_range(-0.4, 0.4) + w.trick.bx * randf_range(-0.25, 0.25))
				pts.append(b)
			_band(pts, 0.13 * weg, Color("9ff4ff", weg), false)
		"wumms":
			_bogen(World.v3(ev.pos, 0.15), ev.r * (0.4 + 0.6 * sqrt(k)), 0, TAU, 0.16 * (1.0 - k), Color("ffe9a8" if ev.eigen else "8a7a9a", weg))
		"brennt":
			for i in 7:
				var a: float = ev.a + i * TAU / 7.0
				var d: Vector3 = Vector3(cos(a), 0, sin(a)) * ev.r * 0.7 * sqrt(k)
				var m: Vector3 = World.v3(ev.pos, 0.1) + d
				var h: float = (0.6 + 0.35 * ev.r) * (1.0 - k) * (0.7 + 0.3 * sin(w.t * 30.0 + i * 2.0))
				_band([m, m + w.trick.by * h * 0.5 + d * 0.1, m + w.trick.by * h] as Array[Vector3], 0.32 * (1.0 - k), HEISS if i % 2 else Color("ffd94a"))
		"platzt":
			_bogen(World.v3(ev.pos, 0.2), ev.r * sqrt(k), 0, TAU, 0.3 * (1.0 - k), Color("a8e84a", weg))
		"brueht":
			var c := Color("8fe05a", weg) if ev.eigen else Color("6a4a72", weg)
			_bogen(World.v3(ev.pos, 0.15), ev.r * (0.3 + 0.7 * sqrt(k)), 0, TAU, 0.4 * (1.0 - k), c, 0.25)
		"kocht_ueber":
			var c := Color("ffd94a", weg) if ev.eigen else Color("c0303a", weg)
			_bogen(World.v3(ev.pos, 0.2), 13.0 * sqrt(k), 0, TAU, 0.7 * (1.0 - k), c, 0.4)
			_bogen(World.v3(ev.pos, 0.2), 9.0 * sqrt(k), 0, TAU, 0.5 * (1.0 - k), Color(CREME, weg), 0.3)
		"hilft":
			_bogen(World.v3(ev.pos, 0.1), ev.r * sqrt(k), 0, TAU, 0.1 * (1.0 - k), Color("8fe05a", weg))
		"gruss":
			_band([World.v3(ev.von, 0.8), World.v3(ev.von.lerp(ev.pos, 0.5), 1.4), World.v3(ev.pos, 0.8)] as Array[Vector3], 0.16 * weg, CREME)
		"verhext":
			for i in 2:
				var a: float = ev.a + k * 9.0 + i * PI
				_bogen(World.v3(ev.pos, 0.3 + 1.6 * k), 0.9 * (1.0 - 0.5 * k), a, a + 2.4, 0.13, Color("a9f2c9", weg))

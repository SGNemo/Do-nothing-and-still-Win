class_name TopfkriegBild
extends KernBild
## Was zwischen den beiden Töpfen fliegt und kracht: Feuerbälle, Tinte, Blitze, heiße Brühe, Trommelwellen.

const HEISS := Color("ff7a1e")
const TINTE := Color("4a3a58")
const LANG := {"blitzt": 0.28, "wumms": 0.3, "brennt": 0.4, "brueht": 0.55, "hilft": 0.6, "platzt": 0.3, "gruss": 0.22, "verhext": 0.6, "kocht_ueber": 0.8, "donner": 0.34, "form": 0.9, "kommt_wieder": 0.5}

func ereignis(ev: Dictionary) -> void:
	if ev.e == "hilft" and ev.r < 6.0: # nur die letzte Suppe ist einen Ring wert, sonst sieht man vor Kringeln nichts
		return
	if ev.e == "wumms" and ev.kind == Sim.GOLEM and ev.eigen and randf() < 0.55: # viele Fäuste, wenige Kringel
		return
	if LANG.has(ev.e) and kurz.size() < (34 if ev.e != "form" else 60):
		ev.a = randf() * TAU
		kurz.append([ev.e, 0.0, LANG[ev.e], ev])

func laufen(delta: float) -> void:
	im.clear_surfaces()
	flaechen_n = 0
	var tk: Topfkrieg = (w as TopfkriegWelt).tk
	_gerichte(tk, delta)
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

var wolke := 0.0 # so weit ist das Gewitter schon aufgezogen
var wand := 0.0
var wolke_x := 12.0

## Was ein fertiges Gericht dauerhaft mit dem Feld macht: brennender Boden, Feuerwand, Gewitterwolke.
func _gerichte(tk: Topfkrieg, delta: float) -> void:
	var fl: Array = [] # Fuß, Höhe, welche
	for b: Array in tk.brennt:
		var rest: float = clampf((b[2] - tk.time) * 1.5, 0.0, 1.0)
		var n := 4 if b[1] < 2.0 else 6
		for i in n:
			var a: float = i * TAU / n + b[0].x
			fl.append([World.v3(b[0] + Vector2(cos(a), sin(a)) * b[1] * 0.6, 0.0), 1.15 * rest, i])
	wand = move_toward(wand, 1.0 if tk.form[Topfkrieg.BRAND] == 3 and tk.zug <= 0.0 else 0.0, delta * 1.2)
	if wand > 0.0:
		for i in 13:
			var y := lerpf(-Topfkrieg.BREIT - 0.8, Topfkrieg.BREIT + 0.8, i / 12.0)
			fl.append([World.v3(Vector2(tk.wand_x() + 0.5 * sin(i * 2.4), tk.kp.y + y), 0.0), wand * (2.6 + 0.5 * sin(i * 1.7)), i])
	fl.sort_custom(func(p: Array, q: Array) -> bool: return p[0].z < q[0].z)
	if not fl.is_empty():
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for f: Array in fl:
			_flamme(f[0], f[1], f[2])
		im.surface_end()
	var st: int = tk.form[Topfkrieg.WETTER]
	wolke = move_toward(wolke, [0.0, 0.35, 0.6, 1.0][st] if tk.zug <= 0.0 else 0.0, delta * 0.8)
	if wolke > 0.0:
		wolke_x = lerpf(wolke_x, tk.front * (Topfkrieg.WEIT - 4.0) * 0.5 + 0.5 * Topfkrieg.WEIT + 0.5, minf(1.0, delta))
		var m := _wolke_ort(tk)
		var g := 2.0 + 5.5 * wolke
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for lage in 3:
			for i in 7:
				var q := (i - 3) / 3.0
				var o: Vector3 = m + w.trick.bx * q * g + w.trick.by * (0.8 * (1.0 - q * q) * wolke + 0.12 * sin(w.t * 2.0 + i * 1.9))
				var rx := g * 0.27
				var ry := (0.8 + 0.8 * (1.0 - q * q)) * (0.55 + 0.45 * wolke)
				if lage == 0:
					_oval(o, rx + 0.13, ry + 0.13, INK)
				elif lage == 1:
					_oval(o, rx, ry, Color("454b6b"))
				else:
					_oval(o + w.trick.by * ry * 0.4, rx * 0.72, ry * 0.4, Color("6d769e"))
		im.surface_end()
		if st >= 2: # Regen
			for i in 14 if st == 3 else 6:
				var q := fposmod(w.t * 1.9 + i * 0.37, 1.0)
				var von: Vector3 = m + w.trick.bx * (fposmod(i * 0.618, 1.0) * 2.0 - 1.0) * g + w.trick.by * lerpf(-1.4, -8.5, q)
				_band([von, von - w.trick.by * 0.9 - w.trick.bx * 0.15] as Array[Vector3], 0.04, Color("9ff4ff", 0.7))

func _wolke_ort(tk: Topfkrieg) -> Vector3:
	return World.v3(tk.kp + Vector2(wolke_x, -Topfkrieg.BREIT), 0.0) + w.trick.by * 2.4

const ZUNGE := [[0.0, 0.62], [0.16, 1.0], [0.4, 0.86], [0.62, 0.5], [0.82, 0.24], [1.0, 0.0]] # Höhe, halbe Breite
## Eine gezeichnete Flamme: schwarzer Rand, orange, innen gelb. Sie züngelt, jede in ihrem Takt.
func _flamme(m: Vector3, h: float, i: int) -> void:
	if h < 0.08:
		return
	var hoch := h * (0.85 + 0.2 * sin(w.t * 13.0 + i * 2.3))
	var breit := 0.42 * sqrt(h)
	for lage in 3:
		var fh: float = [hoch + 0.16, hoch, hoch * 0.55][lage]
		var fb: float = [breit + 0.09, breit, breit * 0.52][lage]
		im.surface_set_color([INK, HEISS, Color("ffd94a")][lage])
		var l := Vector3.ZERO
		var r := Vector3.ZERO
		for j in ZUNGE.size():
			var q: float = ZUNGE[j][0]
			var mitte: Vector3 = m + w.trick.by * (q * fh - (0.09 if lage == 0 else 0.0)) + w.trick.bx * q * h * 0.24 * sin(w.t * 9.0 + i * 1.3 - q * 3.0)
			var nl: Vector3 = mitte - w.trick.bx * ZUNGE[j][1] * fb
			var nr: Vector3 = mitte + w.trick.bx * ZUNGE[j][1] * fb
			if j > 0:
				for p: Vector3 in [l, r, nl, nl, r, nr]:
					im.surface_add_vertex(p)
			l = nl
			r = nr

func _oval(m: Vector3, rx: float, ry: float, c: Color) -> void:
	im.surface_set_color(c)
	for i in 18:
		for p: Vector3 in [m, m + w.trick.bx * rx * cos(i * TAU / 18) + w.trick.by * ry * sin(i * TAU / 18), m + w.trick.bx * rx * cos((i + 1) * TAU / 18) + w.trick.by * ry * sin((i + 1) * TAU / 18)]:
			im.surface_add_vertex(p)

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
		"donner":
			var unten := World.v3(ev.pos, 0.1)
			var oben := _wolke_ort((w as TopfkriegWelt).tk) - w.trick.by * 0.6
			oben += w.trick.bx * clampf((unten - oben).dot(w.trick.bx), -5.0, 5.0)
			var pts: Array[Vector3] = [oben]
			for i in range(1, 6):
				pts.append(oben.lerp(unten, i / 6.0) + w.trick.bx * (0.7 if i % 2 else -0.7) * (0.6 + 0.4 * sin(ev.a + i)))
			pts.append(unten)
			_band(pts, 0.34 * weg, Color("d9fbff", weg), false)
			_bogen(unten, 1.9 * sqrt(k), 0, TAU, 0.22 * (1.0 - k), Color("9ff4ff", weg))
		"form": # ein Gericht ist eine Stufe weiter: sein Sud schwappt in seiner Farbe über das Feld
			var tk := (w as TopfkriegWelt).tk
			for i in ev.stufe:
				_bogen(World.v3(tk.kp, 0.15), (7.0 + 4.0 * i) * sqrt(k), 0, TAU, 0.45 * (1.0 - k), Color(Topfkrieg.GERICHT[ev.g][2], weg), 0.35)
		"kommt_wieder":
			var c := Color("e6d2ff", weg) if ev.kind == Sim.GEIST else Color("fff6d8", weg)
			_bogen(World.v3(ev.pos, 0.1), 0.9 * sqrt(k), 0, TAU, 0.12 * (1.0 - k), c)
		"verhext":
			for i in 2:
				var a: float = ev.a + k * 9.0 + i * PI
				_bogen(World.v3(ev.pos, 0.3 + 1.6 * k), 0.9 * (1.0 - 0.5 * k), a, a + 2.4, 0.13, Color("a9f2c9", weg))

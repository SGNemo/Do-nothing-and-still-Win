class_name SchmelzeBild
extends KernBild
## Sieben Arten zuzuhauen, jede sieht anders aus und ist so groß, wie sie trifft. Superstars zeigen zwei nacheinander.

const TOENE := {Schmelze.STAMPF: Color("ffe9a8"), Schmelze.GASSE: Color("c9f3ff"), Schmelze.KEGEL: Color("ff9a2e"), Schmelze.HEBEN: Color("c79bff")}
const DISCO: Array[Color] = [Color("ff5fae"), Color("ffd94a"), Color("5fe0ff")]

func ereignis(ev: Dictionary) -> void:
	if ev.e == "landet":
		kurz.append(["landung", 0.0, 0.55, ev])
		return
	if ev.e != "hau":
		super(ev)
		return
	if kurz.size() > 22 or ev.um == 0 and not ev.gross:
		return
	ev.a = randf() * TAU
	ev.w = sqrt(ev.n)
	if ev.art == Schmelze.KETTE:
		ev.aeste = _aeste(ev.orte, ev.mitte)
	kurz.append(["hau", 0.0, 0.3 + 0.012 * minf(ev.r, 20.0), ev])
	if ev.art == Schmelze.KEGEL and ev.rang > 0:
		for i in 3:
			w._fx("flamme-gold", World.v3(ev.mitte + (ev.dir as Vector2).rotated(randf_range(-0.5, 0.5)) * ev.r * randf_range(0.4, 0.9), 0.6), 1.0 + 0.05 * ev.w)
	if ev.rang > 0 and ev.art in [Schmelze.STAMPF, Schmelze.GASSE]:
		w.trick.staub(World.v3(ev.mitte), 0.8 + 0.05 * ev.w, 2)

func laufen(delta: float) -> void:
	im.clear_surfaces()
	flaechen_n = 0
	for h in (w as SchmelzeWelt).sm.band: # der Superstar steht in seinem eigenen Licht
		if h.zwei >= 0 and h.u.air <= 0.0 and w.shows.has(h.u.id):
			var p: Vector3 = w.shows[h.u.id].feet + Vector3(0, 0.1, 0)
			for i in 6:
				var a := w.t * 0.9 + i * TAU / 6.0
				_bogen(p, 2.1, a, a + 0.62, 0.13, Color("ffd94a"))
	for i in range(kurz.size() - 1, -1, -1):
		var f: Array = kurz[i]
		f[1] += delta
		var k: float = f[1] / f[2]
		if k >= 1.0:
			kurz.remove_at(i)
			continue
		if f[0] == "landung":
			_landung(f[3], k)
			continue
		var ev: Dictionary = f[3]
		match ev.art:
			Schmelze.STAMPF:
				_stampf(ev, k)
			Schmelze.KETTE:
				_blitze(ev, k)
			Schmelze.GASSE:
				_gasse(ev, k)
			Schmelze.KEGEL:
				_feuer(ev, k)
			Schmelze.REIGEN:
				_schwung(ev, k)
			Schmelze.HEBEN:
				_heben(ev, k)
			Schmelze.STRAHLEN:
				_strahlen(ev, k)

func _landung(ev: Dictionary, k: float) -> void:
	var m := World.v3(ev.pos, 0.2)
	var r: float = ev.r * sqrt(k)
	_bogen(m, r, 0.0, TAU, 0.5 * (1.0 - k) + 0.05, Color(CREME, 1.0 - k * k))
	_bogen(m, r * 0.7, 0.0, TAU, 0.35 * (1.0 - k), Color("ffd94a", 1.0 - k))

## Der Boden springt: Welle nach außen und Risse
func _stampf(ev: Dictionary, k: float) -> void:
	var m := World.v3(ev.mitte, 0.15)
	var c: Color = TOENE[Schmelze.STAMPF]
	c.a = 1.0 - k * k
	_bogen(m, ev.r * (0.3 + 0.7 * sqrt(k)), 0.0, TAU, (0.08 + 0.02 * ev.w) * (1.0 - k), c)
	var n := mini(9, 4 + int(ev.w * 0.6))
	for i in n:
		var a: float = ev.a + i * TAU / n
		var pts: Array[Vector3] = []
		for j in 4:
			var q := a + (0.16 if j % 2 else -0.16)
			pts.append(m + Vector3(cos(q), 0, sin(q)) * ev.r * minf(1.0, 2.5 * k) * (0.15 + 0.28 * j))
		_band(pts, 0.1 + 0.012 * ev.w, Color(INK, c.a))

## Ein Bug aus Luft schießt durch die Gasse
func _gasse(ev: Dictionary, k: float) -> void:
	var c: Color = TOENE[Schmelze.GASSE]
	c.a = 1.0 - k * k
	var d := World.v3(ev.dir)
	var q := World.v3((ev.dir as Vector2).orthogonal())
	var m := World.v3(ev.mitte, 0.8)
	var vorn: float = ev.r * (1.0 - (1.0 - k) * (1.0 - k))
	var b: float = ev.breit
	for i in mini(3, 1 + int(ev.w / 4.0)):
		var v := maxf(0.5, vorn - i * 1.6)
		_band([m + d * (v - b * 1.4) - q * b, m + d * v, m + d * (v - b * 1.4) + q * b] as Array[Vector3], 0.12 + 0.02 * ev.w, c)
	for s: float in [-1.0, 1.0]:
		_band([m + d * maxf(0.0, vorn - 6.0) + q * b * s, m + d * (vorn - b) + q * b * s] as Array[Vector3], 0.1 + 0.012 * ev.w, c)

## Eine Flamme wie aus dem Trickfilm: außen Tusche, dann Orange, innen Gelb, der Rand züngelt
func _feuer(ev: Dictionary, k: float) -> void:
	var m := World.v3(ev.mitte, 0.5)
	var a0: float = (ev.dir as Vector2).angle()
	var weit: float = ev.r * minf(1.0, 0.3 + 1.6 * k)
	var hohl := clampf(k * 1.7 - 0.7, 0.0, 1.0) # hinten geht sie zuerst aus
	var schritt := int(w.t * 12.0) # gezeichnet, nicht gerechnet: zwölf Bilder je Sekunde
	var zungen := 4 + int(ev.w * 0.3)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES) # alles in einer Fläche, sonst liegt die Tusche obenauf
	for lage in 3:
		var c: Color = [INK, Color("ff7a1e"), Color("ffd94a")][lage]
		c.a = 1.0 - pow(k, 4.0)
		var g: float = [1.0, 0.95, 0.62][lage]
		var halb: float = [0.6, 0.56, 0.34][lage]
		var innen: float = weit * hohl * [0.92, 0.96, 1.0][lage]
		im.surface_set_color(c)
		var n := zungen * 6
		var vor: Array[Vector3] = []
		for i in n + 1:
			var q := float(i) / n
			var a := a0 + lerpf(-halb, halb, q)
			var d := Vector3(cos(a), 0, sin(a))
			var zunge := absf(sin(q * PI * zungen + schritt * 1.3 + ev.a))
			var r := maxf(innen, weit * g * (0.66 + 0.34 * zunge) * (0.75 + 0.25 * sin(q * PI)))
			var hin := w.cam.global_basis.z * (0.25 * lage) + w.trick.by * 0.06 * r
			var neu: Array[Vector3] = [m + d * innen + hin, m + d * r + hin]
			if not vor.is_empty():
				for p: Vector3 in [vor[0], vor[1], neu[0], neu[0], vor[1], neu[1]]:
					im.surface_add_vertex(p)
			vor = neu
	im.surface_end()

## Ein Wirbel zieht den Haufen nach oben
func _heben(ev: Dictionary, k: float) -> void:
	var c: Color = TOENE[Schmelze.HEBEN]
	c.a = 1.0 - k * k
	for i in 3:
		var hoch := (i + 0.4) * (0.6 + 2.2 * k)
		var a: float = ev.a + k * 9.0 + i * 1.7
		_bogen(World.v3(ev.mitte, 0.2) + Vector3(0, hoch, 0), ev.r * (0.95 - 0.2 * i) * (0.6 + 0.4 * sqrt(k)), a, a + 4.2, 0.1 + 0.018 * ev.w, c)

func _strahlen(ev: Dictionary, k: float) -> void:
	var m := World.v3(ev.mitte, 1.0)
	for i in 6:
		var a: float = ev.winkel + i * TAU / 6.0 + 0.12 * k
		var c := DISCO[i % 3]
		c.a = 1.0 - k * k
		var d := Vector3(cos(a), 0, sin(a))
		_band([m + d * 0.8, m + d * ev.r * minf(1.0, 0.3 + 2.0 * k) * 0.45, m + d * ev.r * minf(1.0, 0.3 + 2.0 * k)] as Array[Vector3], ev.breit * 0.42 * (1.0 - k), c)

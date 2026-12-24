class_name Rauschbild
extends Node3D
## Bilder zu den Ausrastern aus rausch.gd. Der Witz steckt in den Figuren: kreiseln, in der Windhose kleben, auf den Boden geklatscht werden.
## Gezeichnet wird mit dicken Tuschestrichen in einer einzigen Fläche je Bild, dazu ein paar geliehene Figuren (Pilze, Küken).

const INK := Color("1d1520")
const CREME := Color("fff6d8")
const DAUER := 2.6 # so lange klatscht die Krake, wie in rausch.gd

var w: DammbruchWelt
var im := ImmediateMesh.new()
var kurz: Array = [] # [Art, Alter, Dauer, Daten], was gleich wieder weg ist
var leihe := {} # id -> [Statist, Art, Alter, Abgang]
var flaechen_n := 0

func _init(welt: DammbruchWelt) -> void:
	w = welt

func bereit() -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.material_override = w.bolt_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-100000, -5, -100000), Vector3(200000, 60, 200000))
	add_child(mi)

func leer() -> void:
	kurz.clear()
	for id in leihe:
		leihe[id][0].queue_free()
	leihe.clear()

# ---------------------------------------------------------------- Striche

func _band(pts: Array[Vector3], breit: float, c: Color, spitz := true) -> void:
	if pts.size() < 2 or flaechen_n > 200:
		return
	flaechen_n += 1
	var vorn := w.cam.global_basis.z
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for lage in 2:
		im.surface_set_color(Color(INK, c.a) if lage == 0 else c)
		for i in pts.size() - 1:
			var ab: Array[Vector3] = []
			for j: int in [i, i + 1]:
				var dir := pts[mini(j + 1, pts.size() - 1)] - pts[maxi(j - 1, 0)]
				var q := float(j) / (pts.size() - 1)
				var d := breit * (sin(q * PI) * 0.85 + 0.15 if spitz else 1.0)
				ab.append(dir.cross(vorn).normalized() * (d + 0.09 if lage == 0 else d))
			for p: Vector3 in [pts[i] - ab[0], pts[i] + ab[0], pts[i + 1] - ab[1], pts[i + 1] - ab[1], pts[i] + ab[0], pts[i + 1] + ab[1]]:
				im.surface_add_vertex(p)
	im.surface_end()

## Ein Stück Ellipse um einen Punkt, flach auf dem Boden gedacht
func _bogen(m: Vector3, r: float, von: float, bis: float, breit: float, c: Color, welle := 0.0) -> void:
	var pts: Array[Vector3] = []
	var n := maxi(5, int(absf(bis - von) * 5.0))
	for i in n + 1:
		var a := lerpf(von, bis, float(i) / n)
		var rr := r + welle * sin(a * 9.0 + w.t * 14.0)
		pts.append(m + Vector3(cos(a) * rr, 0, sin(a) * rr))
	_band(pts, breit, c)

# ---------------------------------------------------------------- je Bild

func laufen(delta: float) -> void:
	im.clear_surfaces()
	flaechen_n = 0
	var s := w.bruch
	for r in s.ringe: # Beben: der Boden schlägt eine Welle
		var k: float = 1.0 - r.r / r.bis
		var c := (World.kind_color(r.k) if s.varianten[r.k] == 0 else Variantenbild.farbe(r.k, s.varianten[r.k])).lerp(CREME, 0.45)
		c.a = clampf(k * 2.5, 0.0, 1.0)
		for i in 5:
			var a: float = i * TAU / 5.0 + r.pos.x
			_bogen(World.v3(r.pos, 0.15), r.r, a, a + 0.95, 0.1 + 0.16 * k, c, 0.12)
	w.variante.striche(self)
	for u in s.troops:
		if u.kind >= Sim.KINDS or s.varianten[u.kind] > 0:
			continue
		if u.kind == Sim.KRAEHEN and u.r_t > 0.0 and w.shows.has(u.id):
			_trichter(w.shows[u.id].feet, s.mass(Sim.KRAEHEN), clampf(u.r_t * 3.0, 0.0, 1.0) * clampf((3.6 - u.r_t) * 4.0, 0.0, 1.0))
		elif u.kind == Sim.KRAKE and u.r_t > 0.0 and w.shows.has(u.id):
			var z := buendel(u)
			var von: Vector3 = w.shows[u.id].feet + Vector3(0, 1.8, 0)
			for i in 3:
				var pts: Array[Vector3] = []
				for j in 9:
					var q := j / 8.0
					pts.append(von.lerp(z, q) + Vector3((i - 1) * 0.5 * sin(q * PI), sin(q * PI) * (1.2 + 0.3 * i), 0) + w.trick.bx * sin(q * 7.0 + w.t * 9.0 + i) * 0.12)
				_band(pts, 0.17, Color("ff5fae"), false)
		elif u.kind == Sim.SKELETT and u.r_t > 0.0 and w.shows.has(u.id):
			var m: Vector3 = w.shows[u.id].feet + Vector3(0, 0.9, 0)
			for i in 2:
				var a := w.t * 19.0 + i * PI
				_bogen(m + Vector3(0, i * 0.35, 0), 1.45 * s.mass(Sim.SKELETT), a, a + 2.1, 0.17, CREME)
	for i in range(kurz.size() - 1, -1, -1):
		var f: Array = kurz[i]
		f[1] += delta
		if f[1] >= f[2]:
			kurz.remove_at(i)
			continue
		if f[0] == "blitz":
			_blitz(f[3], f[1] / f[2])
	_figuren(delta)

## Die Windhose: ein paar Schlieren, die sich drehen, oben breit und unten spitz
func _trichter(fuss: Vector3, g: float, da: float) -> void:
	for i in 6:
		var h := i / 5.0
		var m := fuss + Vector3(sin(w.t * 5.0 + h * 3.0) * 0.35 * h, 0.2 + h * 7.0 * da, 0)
		var r := (0.35 + 1.75 * h) * g * da
		for j in 2:
			var a := w.t * (15.0 - 5.0 * h) + i * 1.3 + j * PI
			_bogen(m, r, a, a + 2.2, 0.07 + 0.08 * h, Color(CREME, 0.9) if (i + j) % 3 else Color("b9d8e6"))

func _blitz(punkte: Array, k: float) -> void:
	var bis := mini(punkte.size() - 1, 1 + int(k * 2.0 * punkte.size())) # läuft sichtbar von einem zum nächsten
	var ab := maxi(0, int((k * 2.0 - 1.0) * punkte.size()))
	var pts: Array[Vector3] = []
	for i in range(ab, bis):
		var a := World.v3(punkte[i], 1.0)
		var b := World.v3(punkte[i + 1], 1.0)
		var quer := (b - a).cross(w.cam.global_basis.z).normalized()
		for j in 3:
			pts.append(a.lerp(b, j / 3.0) + quer * randf_range(-0.4, 0.4) * (1.0 if j else 0.2))
		if i == bis - 1:
			pts.append(b)
	_band(pts, 0.15, Color("9ff4ff"), false)

## Wo die Krake den gepackten Haufen gerade hat: im Bogen über sich von einer Seite auf die andere
func buendel(u: Sim.Unit) -> Vector3:
	var s := w.bruch
	var ph := (DAUER - u.r_t) / 0.65
	var n := int(ph)
	var q := smoothstep(0.35, 1.0, ph - n) # kurz unten bleiben, dann schwungvoll hinüber
	var seite := Rausch.quer(s, u) * (1.0 if n % 2 else -1.0) * cos(q * PI) * 2.7 * s.mass(Sim.KRAKE)
	if n == 0:
		seite *= q
	var m: Vector3 = w.shows[u.id].feet if w.shows.has(u.id) else World.v3(u.pos)
	return m + Vector3(seite.x, 0.7 + sin(q * PI) * 4.6, seite.y)

# ---------------------------------------------------------------- Figuren

## Nach World._place: Wer gerade ausrastet, sieht anders aus.
func truppe(s: World.Show, u: Sim.Unit) -> void:
	match u.kind:
		Sim.SKELETT: # dreht sich um sich selbst, auf der Zeichnung wird er dabei schmal und wieder breit
			s.gleitet = false
			var c := cos(w.t * 24.0 + u.id)
			s.f.x *= signf(c) * maxf(0.25, absf(c))
			w._play(s.f, w.trick.angriff.bild(s, "angriff"))
			s.f.frame = 3
			s.f.speed_scale = 0.0
		Sim.KRAEHEN: # sitzt oben auf dem Wind
			s.gleitet = false
			s.f.position += Vector3(sin(w.t * 11.0) * 0.8, 6.6, 0)
		Sim.KRAKE:
			s.gleitet = false
			var ph := (DAUER - u.r_t) / 0.65
			s.f.y *= 1.0 + 0.22 * sin((ph - int(ph)) * PI)

## Wer gepackt ist: wirbelt in der Windhose oder hängt an den Fangarmen. false: gehört zur Kugel.
func gepackt(s: World.Show, u: Sim.Unit, delta: float) -> bool:
	var wer := u.an
	if not w.shows.has(wer.id):
		return true
	s.gleitet = false
	var p: Vector3
	var a := 0.0
	if wer.kind == Sim.KRAEHEN:
		var h := 0.15 + 0.85 * fposmod(u.platz * 0.37 + w.t * 0.35, 1.0)
		var g := w.bruch.mass(Sim.KRAEHEN)
		var b := w.t * (10.0 - 3.0 * h) + u.platz * 2.4
		p = w.shows[wer.id].feet + Vector3(cos(b) * (0.35 + 1.7 * h) * g, 0.3 + h * 6.4, sin(b) * (0.35 + 1.7 * h) * g)
		a = w.t * 7.0 + u.platz
		s.f.sorting_offset = 1.5 if sin(b) > 0.0 else -1.5
	elif wer.kind == Sim.KRAKE:
		p = buendel(wer) + (w.trick.bx * cos(u.platz * 2.4) + w.trick.by * sin(u.platz * 2.4)) * 0.28 * sqrt(u.platz + 1.0)
		a = u.platz * 1.7 + sin(w.t * 13.0 + u.id) * 0.4
		s.f.sorting_offset = 1.0
	else:
		return false
	s.f.position = s.f.position.lerp(p, 1.0 - exp(-18.0 * delta))
	w.trick._setz(s.f, s.f.position, s.size * 0.95, s.size * 0.95, 0.0, a, s.mitte)
	w._play(s.f, "ko" if s.f.gang.has(&"ko") else "getroffen")
	s.f.speed_scale = 1.4
	return true

func _leihen(id: int, was: String, art: String) -> Array:
	if not leihe.has(id):
		leihe[id] = [w.schar.neu("figuren/" + was), art, 0.0, 0.0, Vector3.ZERO]
		leihe[id][0].samen = id & 63
	return leihe[id]

func _figuren(delta: float) -> void:
	var s := w.bruch
	var da := {}
	for p in s.pilze: # wächst aus dem Boden und wippt immer schneller
		var l := _leihen(p.id, "pilz", "pilz")
		da[p.id] = true
		l[2] += delta
		l[4] = World.v3(p.pos)
		var g := minf(1.0, l[2] * 4.0) * 0.72 * World.REST * s.mass(Sim.PILZ)
		var q := 1.0 + 0.16 * sin(l[2] * (10.0 + l[2] * 14.0))
		w._shadow(l[4], 1.0)
		w._play(l[0], "warten")
		w.trick._setz(l[0], l[4], g / q, g * q)
	for k in s.kueken: # rennt geradeaus, was die Beine hergeben
		var l := _leihen(k.id, "suppenhuhn", "kueken")
		da[k.id] = true
		l[2] += delta
		l[4] = l[4].lerp(World.v3(k.pos), 1.0 - exp(-20.0 * delta)) if l[2] > delta * 1.5 else World.v3(k.pos)
		var g := 0.5 * World.REST * minf(1.6, s.mass(Sim.HUHN))
		var hopp := absf(sin(l[2] * 16.0))
		w._shadow(l[4], 0.7)
		l[0].schau(k.vel.x < 0.0)
		w._play(l[0], "laufen")
		l[0].speed_scale = 2.2
		w.trick._setz(l[0], l[4] + Vector3(0, hopp * 0.35, 0), g, g * (0.9 + 0.2 * hopp))
	for id in leihe.keys():
		if da.has(id):
			continue
		var l: Array = leihe[id]
		l[3] += delta / 0.3
		if l[3] >= 1.0:
			l[0].queue_free()
			leihe.erase(id)
			continue
		var q: float = l[3]
		var g := (0.72 if l[1] == "pilz" else 0.5) * World.REST
		var hoch := lerpf(0.3, 2.0, q * 3.0) if q < 0.33 else lerpf(2.0, 0.0, (q - 0.33) * 1.5) # zusammengedrückt, schnellt hoch, weg
		w.trick._setz(l[0], l[4], g * (1.7 - 0.9 * q), g * hoch)

func ereignis(ev: Dictionary) -> void:
	var tr := w.trick
	match ev.e:
		"rausch":
			if w.shows.has(ev.id):
				w.shows[ev.id].z.q = 1.6
				w.shows[ev.id].z.wach = true
			tr.staub(World.v3(ev.pos), 1.6, 2)
		"kettenblitz":
			kurz.append(["blitz", 0.0, 0.2 + 0.018 * ev.punkte.size(), ev.punkte])
			for id: int in ev.ids:
				if w.shows.has(id):
					w.shows[id].flash = 0.12
					w.shows[id].z.q = 1.5
					w.shows[id].z.wach = true
		"beben":
			tr.beben(World.v3(ev.pos), ev.r, 8.0)
			tr.staub(World.v3(ev.pos), 1.8, 3)
			if ev.art == "beben" and ev.r > 3.5:
				tr.stoss(Vector2.DOWN, 0.18)
		"knall":
			w._fx("explosion-gruen", World.v3(ev.pos, 0.8), minf(1.2, ev.r * 0.4))
			for i in 2 if ev.nr else 5:
				w._splat(World.v3(ev.pos, 0.8), World.kind_color(Sim.SCHLEIM), ev.r, 0.4)
		"huepf":
			tr.beben(World.v3(ev.pos), ev.r, 10.0)
			tr.welle(World.v3(ev.pos), ev.r * 2.0)
		"klatsch":
			tr.beben(World.v3(ev.pos), ev.r + 1.0, 7.0)
			tr.staub(World.v3(ev.pos), 2.4, 4)
			tr.stoss(Vector2.DOWN, 0.2)
		"trampolin":
			tr.staub(World.v3(ev.pos), 1.0, 1)
			w._splat(World.v3(ev.pos, 0.5), Color("b98be0"), 1.4, 0.35)
		"riesenei":
			w.skills._flug(Skillbild.S_EI, World.v3(ev.von, 1.0), World.v3(ev.hin, 0.8), 2.2 * w.bruch.mass(Sim.HUHN), ev.t / maxf(0.5, w.pace), 3.0, 0.0)
		"eibruch":
			w.skills.zeig(Skillbild.S_SCHALE, Skillbild.VORN, World.v3(ev.pos, 1.0), minf(4.5, 1.0 + ev.r), 0.5)
			tr.staub(World.v3(ev.pos), 1.6, 2)
		"funke": # hier hat eine Truppe die andere angestoßen
			if tr.frei >= 1.0:
				tr.frei -= 1.0
				tr.marke(Trick.STERN, World.v3(ev.pos, 1.2), 1.8, World.kind_color(ev.kind), 0.3)

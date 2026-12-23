class_name Umgebung
extends Node3D
## Gemalte Umgebung einer Welt: Boden, Landschaft, was im Wind weht und die dunklen Umrisse ganz vorn.
## Alles hängt nur vom Ort ab, nie vom Kampf. Gemalt wird mit tools/werkstatt/kulissen.py und boden.py.

const UNITS := World.UNITS
const PLATZ := 700 # so viele Dinge stehen höchstens zugleich da
const KARTE := 144.0 # Meter, die karte-friedhof.png abdeckt

## Boden, Dunst in der Ferne, wie viel davon
const WELT := {
	"friedhof": ["boden3d", Color(0.50, 0.565, 0.60), 0.34],
	"western": ["boden_wueste", Color(0.80, 0.68, 0.60), 0.40],
	"krimi": ["boden_strasse", Color(0.30, 0.32, 0.45), 0.0],
}
## Wie stark sich etwas mit der Musik wiegt
const WIEGT := {"baum-1": 0.7, "baum-2": 0.7, "weide": 1.0, "tanne": 1.0, "busch-1": 0.9, "busch-2": 0.9, "gras-1": 2.6, "gras-2": 2.6,
	"grab-1": 0.35, "saguaro": 0.9, "kugel": 0.5, "agave": 0.8, "duerr": 2.0, "halme-1": 2.6, "halme-2": 2.6, "schild": 0.25,
	"tonne": 0.3, "hydrant": 0.4, "briefkasten": 0.4}
## Hohes wird durchsichtig, wenn der Kessel dahinter steht
const HOCH: Array[String] = ["baum-1", "baum-2", "weide", "tanne", "gruft", "tor", "engel", "saguaro", "bogen", "windrad", "wasserturm", "planwagen", "fels-1"]

class Weht: # Blatt, Dürrkraut, Dampf
	var teil: String
	var p: Vector3
	var v: Vector3
	var t: float
	var dreh: float
	var gross: float

var art := "friedhof"
var boden := ShaderMaterial.new()
var mat := ShaderMaterial.new()
var vorn_mat := ShaderMaterial.new()
var flur := MeshInstance3D.new()
var dinge: MultiMesh
var wind: MultiMesh
var vorn: MultiMesh
var karte: Image
var basis_: Basis # so steht die Kamera, sie dreht sich nie
var _kein_vorn := false
var t := 0.0
var zelle := Vector2i(99999, 0)
var vorn_zelle := 99999
var weht: Array[Weht] = []
var stellen: Array = [] # [z, laufende Nummer, Lage, Ausschnitt, Farbe], fertig für dinge
var gemerkt := {} # Feld -> seine Stellen, damit beim Weiterlaufen nur der neue Rand gerechnet wird
var nummer := 0
var r := RandomNumberGenerator.new()

func _init(welt: String, kamera: Basis) -> void:
	art = welt
	basis_ = kamera
	var w: Array = WELT[art]
	boden.shader = load("res://stil/shader/%s.gdshader" % w[0])
	boden.set_shader_parameter("papier", load("res://stil/kulissen/papier.png"))
	boden.set_shader_parameter("boden", load("res://stil/kulissen/boden-%s.png" % art))
	if art == "friedhof":
		var k: Texture2D = load("res://stil/kulissen/karte-friedhof.png")
		boden.set_shader_parameter("karte", k)
		karte = k.get_image()
	var plane := PlaneMesh.new()
	plane.size = Vector2(170, 130)
	flur.mesh = plane
	flur.material_override = boden
	add_child(flur)
	for m: ShaderMaterial in [mat, vorn_mat]:
		m.shader = load("res://stil/shader/kulisse.gdshader")
		m.set_shader_parameter("bild", load("res://stil/kulissen/%s.png" % art))
		m.set_shader_parameter("dunst", Vector3(w[1].r, w[1].g, w[1].b))
		m.set_shader_parameter("dunst_viel", w[2])
		m.set_shader_parameter("nacht", 1.0 if art == "krimi" else 0.0)
	vorn_mat.set_shader_parameter("vorn", 1.0)
	mat.render_priority = World.P_SCENE
	vorn_mat.render_priority = World.P_DROP + 1
	dinge = _vielfach(mat, PLATZ)
	wind = _vielfach(mat, 24)
	vorn = _vielfach(vorn_mat, 40)
	_wind_saeen()

func _vielfach(m: Material, n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = n
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-5000, -5, -5000), Vector3(10000, 40, 10000))
	add_child(mi)
	return mm

func setze(n: String, wert: Variant) -> void:
	boden.set_shader_parameter(n, wert)
	mat.set_shader_parameter(n, wert)
	vorn_mat.set_shader_parameter(n, wert)

## In jedem Bild. mitte: wohin die Kamera schaut, takt: Schläge der Musik, unter 0 ist keine da.
func lauf(delta: float, kessel: Vector3, mitte: Vector3, radius: float, takt: float) -> void:
	t += delta
	flur.position = Vector3(mitte.x, 0, mitte.z)
	setze("kessel", kessel)
	setze("mitte", mitte)
	setze("radius", radius)
	setze("zeit", t)
	mat.set_shader_parameter("takt", takt if takt >= 0.0 else t * 1.8)
	_streuen(mitte)
	_wehen(delta, mitte)

func klein(an: bool) -> void: # im kleinen Fenster zählt jeder Bildpunkt
	vorn.visible_instance_count = 0
	vorn_zelle = 99999
	_kein_vorn = an


# ---------------------------------------------------------------- Landschaft

func _streuen(m: Vector3) -> void:
	const F := 4.0
	var c := Vector2i(floori(m.x / F), floori(m.z / F) if art == "friedhof" else 0)
	if c != zelle:
		zelle = c
		stellen.clear()
		match art:
			"friedhof": _friedhof(c, F)
			"western": _western(c.x * F)
			"krimi": _krimi(c.x * F)
		stellen.sort() # von hinten nach vorn
		var n := mini(stellen.size(), PLATZ)
		for i in n:
			var d: Array = stellen[i]
			dinge.set_instance_transform(i, d[2])
			dinge.set_instance_custom_data(i, d[3])
			dinge.set_instance_color(i, d[4])
		dinge.visible_instance_count = n
	if not _kein_vorn:
		_vordergrund(m)

func _hin(teil: String, x: float, z: float, gross := 1.0) -> void:
	_stell(teil, x, z, gross, r.randf() < 0.5 and not teil.begins_with("haus"))

func _stell(teil: String, x: float, z: float, gross: float, kippt: bool) -> void:
	var d := _ding(teil, Vector3(x, 0, z), gross, kippt, 0.0)
	nummer += 1
	stellen.append([z, nummer, d[0], d[1], Color(WIEGT.get(teil, 0.0), fposmod(x * 0.137 + z * 0.071, 1.0), 1.0 if teil.begins_with("haus") else 0.0, 1.0 if HOCH.has(teil) else 0.0)])

## Lage im Raum und Ausschnitt im Sammelbild
func _ding(teil: String, at: Vector3, gross: float, kippt: bool, dreh: float) -> Array:
	var p: Array = KulissenTeile.TEILE[art][teil]
	var ganz: Vector2 = KulissenTeile.GROESSE[art]
	var u := UNITS * gross
	var b := basis_ if dreh == 0.0 else basis_ * Basis(Vector3.BACK, dreh)
	var o: Vector3 = at + basis_.x * (p[2] * 0.5 - p[4]) * u * (-1.0 if kippt else 1.0) + basis_.y * (p[3] * 0.5 - p[5]) * u
	return [Transform3D(Basis(b.x * p[2] * u, b.y * p[3] * u, b.z), o),
		Color((p[0] + (p[2] if kippt else 0)) / ganz.x, p[1] / ganz.y, (-p[2] if kippt else p[2]) / ganz.x, p[3] / ganz.y)]

func _setze_ding(mm: MultiMesh, i: int, teil: String, at: Vector3, gross: float, kippt: bool, dreh := 0.0) -> void:
	var d := _ding(teil, at, gross, kippt, dreh)
	mm.set_instance_transform(i, d[0])
	mm.set_instance_custom_data(i, d[1])
	mm.set_instance_color(i, Color(0, 0, 0, 0))

## Friedhof: Wege aus der Karte. Am Wegrand Grabreihen, Zäune und Laternen, dahinter wird es wild. Selten ein großes Stück.
func _lage(x: float, z: float) -> Color:
	var n := karte.get_width()
	return karte.get_pixel(posmod(floori(x / KARTE * n), n), posmod(floori(z / KARTE * n), n))

const GROSS := 7 # alle 28 m ein großes Stück

func _friedhof(c: Vector2i, f: float) -> void:
	var alle: Array = []
	var neu := {}
	for gz in range(floori((c.y - 9) / float(GROSS)), floori((c.y + 7) / float(GROSS)) + 1):
		for gx in range(floori((c.x - 13) / float(GROSS)), floori((c.x + 13) / float(GROSS)) + 1):
			_merken(neu, Vector3i(gx, gz, 1), alle, f)
	for z in range(c.y - 9, c.y + 7):
		for x in range(c.x - 13, c.x + 14):
			_merken(neu, Vector3i(x, z, 0), alle, f)
	gemerkt = neu
	stellen = alle

func _merken(neu: Dictionary, k: Vector3i, alle: Array, f: float) -> void:
	if not gemerkt.has(k):
		stellen = []
		if k.z == 1:
			var g := _grosses(k.x, k.y, f)
			if g[0] != "":
				_hin(g[0], g[1], g[2], 1.15)
		else:
			_feld(k.x, k.y, f)
		gemerkt[k] = stellen
	neu[k] = gemerkt[k]
	alle.append_array(gemerkt[k])

## Das große Stück eines 28-m-Felds: [Teil, x, z], leer, wenn kein Fleck passt.
func _grosses(gx: int, gz: int, f: float) -> Array:
	r.seed = hash(Vector3i(gx, gz, 5))
	var n: String = ["gruft", "engel", "tor", "weide", "gruft", "engel"][r.randi() % 6]
	for versuch in 8: # sucht einen Fleck neben dem Weg, das Tor mitten darauf
		var x := (gx + r.randf_range(0.15, 0.85)) * GROSS * f
		var z := (gz + r.randf_range(0.15, 0.85)) * GROSS * f
		var w := (_lage(x, z).r - 0.5) * 16.0
		if w > 0.9 if n == "tor" else w < -2.4 and w > -6.0:
			return [n, x, z]
	return ["", 0.0, 0.0]

func _feld(x: int, z: int, f: float) -> void:
	var g := _grosses(floori(x / float(GROSS)), floori(z / float(GROSS)), f)
	r.seed = hash(Vector2i(x, z))
	var px := (x + r.randf()) * f
	var pz := (z + r.randf()) * f
	var k := _lage(px, pz)
	var w := (k.r - 0.5) * 16.0
	for i in r.randi_range(0, 2): # Halme überall, wo Wiese ist
		var hx := (x + r.randf()) * f
		var hz := (z + r.randf()) * f
		if _lage(hx, hz).r < 0.47:
			_hin("gras-1" if r.randf() < 0.7 else "gras-2", hx, hz, r.randf_range(0.8, 1.25))
	if g[0] != "" and Vector2(g[1] - px, (g[2] - pz) * 1.3).length() < (4.6 if g[0] == "gruft" else 3.0):
		return # hier steht schon das große Stück
	var q := r.randf()
	if w > -0.7:
		if q < 0.05:
			_hin("stein-2", px, pz, 0.8)
	elif k.b > 0.46 and w > -7.0: # Gräberfeld: in Reihen, ein wenig verrutscht
		if q < 0.62:
			_hin("grab-%d" % (1 + r.randi() % 4), (x + 0.5 + r.randf_range(-0.12, 0.12)) * f, (z + 0.5 + r.randf_range(-0.08, 0.08)) * f, r.randf_range(0.92, 1.12))
		elif q < 0.68:
			_hin("knochen", px, pz)
		elif q < 0.71:
			_hin("laterne", px, pz)
	elif w > -2.6:
		if q < 0.34:
			_hin("zaun-1" if r.randf() < 0.6 else "zaun-2", (x + 0.5) * f, pz)
		elif q < 0.42:
			_hin("laterne", px, pz)
		elif q < 0.55:
			_hin("busch-%d" % r.randi_range(1, 2), px, pz)
	elif q < 0.13:
		_hin(["baum-1", "baum-2", "tanne", "tanne"][r.randi() % 4], px, pz, r.randf_range(1.05, 1.35))
	elif q < 0.32:
		_hin("busch-%d" % r.randi_range(1, 2), px, pz, r.randf_range(0.9, 1.3))
	elif q < 0.44:
		_hin("stein-%d" % r.randi_range(1, 2), px, pz)
	elif q < 0.47:
		_hin("knochen", px, pz)

## Western: Gleis bei z = 0, daneben Masten in festem Abstand, hinten eine Kette von Tafelbergen.
func _western(mx: float) -> void:
	const F := 4.0
	var c := floori(mx / F)
	for x in range(floori((mx - 60.0) / 15.0), floori((mx + 60.0) / 15.0) + 1): # Tafelberge
		r.seed = hash(Vector2i(x, 77))
		_hin("tafel-%d" % r.randi_range(1, 3), (x + r.randf_range(-0.15, 0.15)) * 15.0, r.randf_range(-21.5, -19.0), r.randf_range(1.7, 2.1))
	for x in range(floori((mx - 50.0) / 21.0), floori((mx + 50.0) / 21.0) + 1):
		_stell("mast", x * 21.0, -4.6, 1.1, false)
		r.seed = hash(Vector2i(x, 78)) # je Mast ein größeres Stück, hinten oder vorn
		var n: String = ["windrad", "bogen", "planwagen", "wasserturm", "fels-1", "bogen", "planwagen"][r.randi() % 7]
		_hin(n, (x + r.randf_range(0.3, 0.7)) * 21.0, -6.0 if n == "wasserturm" else (r.randf_range(-16.0, -10.0) if r.randf() < 0.65 else r.randf_range(12.0, 14.5)), 1.15)
	for z in range(-6, 5):
		if absf((z + 0.5) * F) < 5.0:
			continue
		for x in range(c - 13, c + 14):
			r.seed = hash(Vector2i(x, z + 100))
			var px := (x + r.randf()) * F
			var pz := (z + r.randf()) * F
			if absf(pz) < 4.6:
				continue
			for i in r.randi_range(0, 1):
				_hin("halme-%d" % r.randi_range(1, 2), (x + r.randf()) * F, pz + r.randf_range(-0.4, 0.4), r.randf_range(0.8, 1.2))
			var q := r.randf()
			if q < 0.09:
				_hin("saguaro", px, pz, r.randf_range(1.0, 1.4))
			elif q < 0.15:
				_hin("kugel", px, pz, 1.2)
			elif q < 0.22:
				_hin("agave", px, pz, 1.15)
			elif q < 0.31:
				_hin("duerr", px, pz, r.randf_range(0.9, 1.3))
			elif q < 0.38:
				_hin("fels-2", px, pz, r.randf_range(0.9, 1.4))
			elif q < 0.40:
				_hin("schaedel", px, pz, 0.85)
			elif q < 0.415:
				_hin("rad", px, pz)
			elif q < 0.44 and absf(pz) < 9.0:
				_hin("schild", px, pz)

## Krimi: Häuserzeile, Kleinkram auf dem Gehweg, Gullys und Zeitungen auch auf der Straße.
func _krimi(mx: float) -> void:
	const F := 3.0
	var c := floori(mx / F)
	for x in range(c - 17, c + 18):
		r.seed = hash(x)
		if x % 3 == 0:
			var h := "haus-%d" % r.randi_range(1, 3)
			_hin(h, x * F, -13.4, 9.0 / (KulissenTeile.TEILE.krimi[h][2] * UNITS) * 1.03)
		if r.randf() < 0.55:
			_hin(["tonne", "hydrant", "kiste", "briefkasten", "bank", "saeule", "tonne"][r.randi() % 7], (x + r.randf()) * F, r.randf_range(-11.4, -10.3))
		if r.randf() < 0.45:
			_hin(["zeitung", "tonne", "hydrant", "kiste", "briefkasten", "bank"][r.randi() % 6], (x + r.randf()) * F, r.randf_range(14.8, 16.5))
		if r.randf() < 0.24:
			_hin("gully" if r.randf() < 0.5 else "zeitung", (x + r.randf()) * F, r.randf_range(-8.0, 12.0))
		if x % 7 == 0 and r.randf() < 0.7:
			_hin("auto", (x + r.randf()) * F, -8.7, 1.1)

## Ganz vorn am unteren Rand ziehen dunkle Umrisse schneller vorbei, nur links und rechts, nie vor der Mitte.
const NAH := {"friedhof": ["tanne", "zaun-1", "baum-1", "busch-1", "grab-2", "engel"], "western": ["saguaro", "fels-1", "agave", "saguaro", "duerr"], "krimi": ["tonne", "saeule", "hydrant", "kiste"]}

func _vordergrund(m: Vector3) -> void:
	const F := 3.6
	const Y := 13.0 # so hoch über dem Boden, deshalb wandern sie schneller
	var c := floori(m.x / F)
	var n := 0
	for x in range(c - 6, c + 7):
		if absf((x + 0.5) * F - m.x) < 7.0:
			continue
		r.seed = hash(Vector2i(x, 555))
		if r.randf() < 0.35:
			continue
		var wahl: Array = NAH[art]
		_setze_ding(vorn, n, wahl[r.randi() % wahl.size()], Vector3((x + r.randf()) * F, Y, m.z + 20.3 + r.randf_range(0.0, 0.7)), r.randf_range(1.0, 1.3), r.randf() < 0.5)
		n += 1
	vorn.visible_instance_count = n

# ---------------------------------------------------------------- Was der Wind bewegt

const FELD := Vector2(76, 46) # darin fliegt alles im Kreis, die Kamera nimmt das Feld mit

func _wind_saeen() -> void:
	r.seed = 9
	var viele: int = {"friedhof": 16, "western": 5, "krimi": 9}[art]
	for i in viele:
		var w := Weht.new()
		w.p = Vector3(r.randf() * FELD.x, 0, r.randf() * FELD.y)
		w.t = r.randf() * 10.0
		match art:
			"friedhof":
				w.teil = "blatt-%d" % (i % 3 + 1)
				w.v = Vector3(r.randf_range(1.4, 2.8), 0, r.randf_range(0.3, 0.9))
				w.gross = r.randf_range(0.8, 1.1)
			"western":
				w.teil = "roller"
				w.v = Vector3(r.randf_range(3.2, 5.0), 0, r.randf_range(-0.3, 0.3))
				w.gross = r.randf_range(0.9, 1.25)
			"krimi":
				w.teil = "dampf-%d" % (i % 2 + 1) if i < 7 else "zeitung"
				w.v = Vector3(0.0, 0, 0) if i < 7 else Vector3(1.6, 0, 0.25)
				w.gross = 0.9
		weht.append(w)

func _wehen(delta: float, m: Vector3) -> void:
	var i := 0
	for w in weht:
		w.t += delta
		var boe := 0.75 + 0.5 * sin(t * 0.5 + w.p.z * 0.1) # Böen
		w.p += w.v * delta * boe
		var x := fposmod(w.p.x - m.x, FELD.x) - FELD.x * 0.5 + m.x
		var z := fposmod(w.p.z - m.z, FELD.y) - FELD.y * 0.58 + m.z
		var hoch := 0.0
		var gross := w.gross
		match w.teil.left(5):
			"blatt":
				hoch = 0.9 + 0.7 * sin(w.t * 1.7)
				w.dreh = sin(w.t * 2.3) * 0.9
			"rolle":
				if absf(z) < 3.2: # nicht über das Gleis
					z = 3.2 * (1.0 if z >= 0.0 else -1.0)
				hoch = 1.0 * absf(sin(w.t * 3.4)) + 0.15
				w.dreh -= w.v.x * delta * boe * 1.6
			"dampf": # steigt aus der Straße auf und vergeht
				var k := fposmod(w.t * 0.28, 1.0)
				z = clampf(z, -8.0, 12.0)
				hoch = 0.4 + k * 2.6
				gross = 0.5 + k * 0.9 if k < 0.7 else 1.13 * (1.0 - k) / 0.3
			"zeitu":
				z = clampf(z, -8.0, 12.0)
				hoch = 0.5 * maxf(0.0, sin(w.t * 1.3))
				w.dreh = 0.5 * sin(w.t * 1.3 + 0.8)
		_setze_ding(wind, i, w.teil, Vector3(x, hoch, z), maxf(0.01, gross), false, w.dreh)
		i += 1
	wind.visible_instance_count = i

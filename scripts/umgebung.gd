class_name Umgebung
extends Node3D
## Gemalte Umgebung einer Welt: Boden, Landschaft, was im Wind weht und die dunklen Umrisse ganz vorn.
## Je Akt eine andere Gegend mit eigenem Licht und Wetter, siehe stimmung.gd. Sonst hängt alles nur vom Ort ab, nie vom Kampf. Gemalt wird mit tools/werkstatt/kulissen.py und boden.py.

const UNITS := World.UNITS
const PLATZ := 1500 # so viele Dinge stehen höchstens zugleich da
const WEIT := 1.4 # weiteste Stellung der Kamera, bis dahin steht überall etwas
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
	"tonne": 0.3, "hydrant": 0.4, "briefkasten": 0.4,
	"schilf-1": 2.2, "schilf-2": 2.2, "stumpf": 0.4, "kuerbis-1": 0.45, "kuerbis-2": 0.6, "scheuche": 0.8, "fass": 0.3, "lore": 0.25, "feuer": 0.9, "zelle": 0.2}
## Liegt flach oder leuchtet, wirft also keinen Schatten
const FLACH: Array[String] = ["neon-1", "neon-2", "teppich", "schein", "seerose", "gully", "zeitung", "feuer", "steg"]
## Liegt unter allem anderen
const UNTEN: Array[String] = ["schein", "neon-1", "neon-2", "teppich"]
## Leuchtet nachts im Krimi: 1 gelbe Fenster, 1.5 dazu Reklame mit laufenden Birnen, 2 Spiegelung davon auf der Straße
const LEUCHTET := {"haus-4": 1.5, "haus-5": 1.5, "neon-1": 2.0, "neon-2": 2.0, "kran": 1.0, "fern-1": 1.0, "fern-2": 1.0, "leuchtturm": 1.0, "strahler": 1.0}
## Hohes wird durchsichtig, wenn der Kessel dahinter steht
const HOCH: Array[String] = ["kapelle", "schloss", "scheuche", "saloon", "kirche", "sheriff", "stollen", "dino", "foerderturm", "baum-1", "baum-2", "weide", "tanne", "gruft", "tor", "engel", "saguaro", "bogen", "windrad", "wasserturm", "planwagen", "fels-1"]

class Weht: # Blatt, Dürrkraut, Dampf
	var teil: String
	var p: Vector3
	var v: Vector3
	var t: float
	var dreh: float
	var gross: float
	var da := 1.0 # wächst beim Auftauchen von 0 auf 1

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
var zoom := 1.0 # Abstand der Kamera gegenüber früher, 0.6 nah bis 1.4 weit, setzt World vor jedem lauf()
var weit := 1.0 # so weit wird gerade gestreut: 1.0, oder WEIT, sobald herausgezoomt ist
var t := 0.0
var akt := 0 # der wievielte Abschnitt, siehe Stimmung.AKTE
var verlauf := 0.0 # wie weit er ist, 0 bis 1
var hart := true # die nächste Stimmung sofort übernehmen
var grenzen: Array = [[-INF, 0]] # [ab hier (x), Gegend]: im Krimi wechselt die Gegend im Weiterlaufen
var wahrzeichen := ["", 0.0, 0.0] # steht gleich am Anfang eines Akts im Bild
var stimmung := {} # was gerade gilt, wandert langsam zum Ziel
var schatten_mat := ShaderMaterial.new()
var wetter_mat := ShaderMaterial.new()
var schatten: MultiMesh
var wetter: MultiMesh
var blitz := 0.0
var blitz_in := 6.0
var zelle := Vector2i(99999, 0)
var vorn_zelle := 99999
var weht: Array[Weht] = []
var stellen: Array = [] # [z, laufende Nummer, Lage, Ausschnitt, Farbe], fertig für dinge
var raeder: Array = [] # Windräder, deren Flügel sich drehen: [Ort, Größe]
var gemerkt := {} # Feld -> seine Stellen, damit beim Weiterlaufen nur der neue Rand gerechnet wird
var nummer := 0
var r := RandomNumberGenerator.new()
var getier: Getier # Vögel, Frösche, Echsen, Katzen, siehe getier.gd
var stoesse := PackedVector4Array() # laufende Erschütterungen: x, z, Reichweite, Alter
var stoss_i := 0

func _init(welt: String, kamera: Basis) -> void:
	art = welt
	basis_ = kamera
	var w: Array = WELT[art]
	boden.shader = load("res://stil/shader/%s.gdshader" % w[0])
	boden.set_shader_parameter("flecken", load("res://stil/kulissen/flecken.png"))
	boden.set_shader_parameter("boden", load("res://stil/kulissen/boden-%s.png" % art))
	if art == "friedhof":
		var k: Texture2D = load("res://stil/kulissen/karte-friedhof.png")
		boden.set_shader_parameter("weg_karte", load("res://stil/kulissen/weg-friedhof.png"))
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
	schatten_mat.shader = load("res://stil/shader/schlagschatten.gdshader")
	schatten_mat.set_shader_parameter("bild", load("res://stil/kulissen/%s.png" % art))
	schatten_mat.render_priority = World.P_FIELD - 1
	wetter_mat.shader = load("res://stil/shader/wetter.gdshader")
	wetter_mat.render_priority = World.P_DROP + 1
	schatten = _vielfach(schatten_mat, PLATZ)
	dinge = _vielfach(mat, PLATZ)
	wind = _vielfach(mat, WEHT + Getier.VIELE)
	getier = Getier.new(self)
	wetter = _vielfach(wetter_mat, WETTER)
	vorn = _vielfach(vorn_mat, 40)
	stoesse.resize(6)
	beginne(0, Vector3.ZERO)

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

# ---------------------------------------------------------------- Akte

const WETTER := 260 # so viele Striche fliegen höchstens

## Ein neuer Akt mit allem Drum und Dran auf einen Schlag. Gehört in den Moment, in dem die Blende zu ist.
func beginne(n: int, kessel: Vector3) -> void:
	akt = n
	verlauf = 0.0
	hart = true
	blitz = 0.0
	blitz_in = 9.0
	grenzen = [[-INF, Stimmung.gegend(n)]]
	var steht: Array = {"friedhof": ["tor", "kapelle", "schloss"], "western": ["wasserturm", "saloon", "dino"], "krimi": ["", "", ""]}[art]
	var seite := 1.0 if hash(Vector2i(roundi(kessel.x), n)) % 2 == 0 else -1.0
	wahrzeichen = [steht[Stimmung.gegend(n)], kessel.x + (11.0 if art == "western" else seite * 11.0), -10.0 if art == "western" else kessel.z - 9.0]
	weht.clear()
	_wind_saeen(Stimmung.gegend(n))
	if art == "krimi" and Stimmung.gegend(n) == 2:
		_nebel_saeen()
		for w in weht:
			w.da = 1.0
	getier.start(kessel)
	_grenze()
	_neu_streuen()

## Derselbe Wechsel im Weiterlaufen: die neue Gegend beginnt rechts außerhalb des Bilds, Licht und Wetter ziehen langsam nach.
func weiter(n: int, mitte: Vector3) -> void:
	akt = n
	var g := Stimmung.gegend(n)
	if grenzen[-1][1] != g:
		var x := mitte.x + 30.0
		if art == "krimi": # zwischen zwei Häusern, im Hafen nie mitten durch ein Schiff
			x = ceilf((x + 4.5) / 9.0) * 9.0 - 4.5
			while g == 2 and posmod(roundi((x + 4.5) / 9.0), 4) == 2:
				x += 9.0
		grenzen.append([x, g])
		_grenze()
	if g == 2:
		_nebel_saeen()
	_neu_streuen()

## Sagt dem Straßenboden, wo die Gegend wechselt.
func _grenze() -> void:
	var g: Array = grenzen[-1]
	var l: Array = grenzen[-2] if grenzen.size() > 1 else g
	boden.set_shader_parameter("gebiet", Vector3(maxf(g[0], -1e6), l[1], g[1]))

## Ein Knall oder Aufprall: Dinge in der Nähe hüpfen und wackeln, Tiere fliehen. Nur Bild, die Regeln wissen nichts davon.
func stoss(p: Vector3, weit: float) -> void:
	getier.scheuche(p, weit * 0.8)
	for s in stoesse:
		if s.w < 0.3 and Vector2(s.x - p.x, s.y - p.z).length() < 3.0 and s.z >= weit * 0.8:
			return # dort wackelt es schon
	stoesse[stoss_i] = Vector4(p.x, p.z, weit, 0.0)
	stoss_i = (stoss_i + 1) % stoesse.size()

func _neu_streuen() -> void:
	zelle = Vector2i(99999, 0)
	gemerkt = {}

func _gegend(x := 0.0) -> int:
	var g := 0
	for e: Array in grenzen:
		if x >= e[0]:
			g = e[1]
	return g

func _stimmen(delta: float) -> void:
	var ziel := Stimmung.jetzt(art, akt, verlauf)
	if hart:
		stimmung = ziel
		hart = false
	else:
		for k: String in ziel:
			stimmung[k] = lerp(stimmung[k], ziel[k], minf(1.0, delta * 0.35))
	for k: String in ["ton", "dunst"]:
		var c: Color = stimmung[k]
		setze(k, Vector3(c.r, c.g, c.b))
	setze("dunst_viel", stimmung.dunst_viel)
	for k: String in ["land_a", "land_b"]:
		var c: Color = stimmung[k]
		boden.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
	for k: String in ["land", "nass", "regen"]:
		boden.set_shader_parameter(k, stimmung[k])
	boden.set_shader_parameter("sturm", stimmung.sand)
	boden.set_shader_parameter("nebel_viel", stimmung.nebel)
	mat.set_shader_parameter("lampen", stimmung.lampen)
	schatten_mat.set_shader_parameter("sonne", stimmung.sonne)
	schatten_mat.set_shader_parameter("schatten", stimmung.schatten)
	# Wetterleuchten: selten, weich und einzeln, damit es nicht flackert
	blitz = maxf(0.0, blitz - delta * 1.5)
	if stimmung.blitz > 0.3:
		blitz_in -= delta
		if blitz_in <= 0.0:
			blitz_in = 14.0 + 9.0 * absf(sin(t * 7.3))
			blitz = 1.0
	setze("hell_blitz", blitz * blitz)
	var was := 0
	var viel: float = stimmung.regen
	if stimmung.sand > viel:
		was = 1
		viel = stimmung.sand * 0.7
	if stimmung.funken > viel:
		was = 2
		viel = stimmung.funken * 0.22
	wetter_mat.set_shader_parameter("art", was)
	wetter.visible_instance_count = int(viel * WETTER * (0.35 if _kein_vorn else 1.0)) if viel > 0.02 else 0

## In jedem Bild. mitte: wohin die Kamera schaut, takt: Schläge der Musik, unter 0 ist keine da.
func lauf(delta: float, kessel: Vector3, mitte: Vector3, takt: float) -> void:
	t += delta
	flur.position = Vector3(mitte.x, 0, mitte.z)
	setze("kessel", kessel)
	setze("mitte", mitte)
	setze("zeit", t)
	vorn_mat.set_shader_parameter("zoom", zoom)
	wetter_mat.set_shader_parameter("zoom", maxf(1.0, zoom))
	for i in stoesse.size():
		stoesse[i].w += delta
		if stoesse[i].w > 3.0:
			stoesse[i].z = 0.0
	mat.set_shader_parameter("stoesse", stoesse)
	vorn_mat.set_shader_parameter("stoesse", stoesse)
	_stimmen(delta)
	for m: ShaderMaterial in [mat, schatten_mat]:
		m.set_shader_parameter("takt", takt if takt >= 0.0 else t * 1.8)
	for m: ShaderMaterial in [schatten_mat, wetter_mat]:
		m.set_shader_parameter("zeit", t)
	wetter_mat.set_shader_parameter("mitte", mitte)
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
	if (zoom > 1.01) != (weit > 1.0):
		weit = WEIT if zoom > 1.01 else 1.0
		zelle = Vector2i(99999, 0)
	if c != zelle:
		zelle = c
		stellen.clear()
		raeder.clear()
		match art:
			"friedhof": _friedhof(c, F)
			"western": _western(c.x * F)
			"krimi": _krimi(c.x * F)
		if wahrzeichen[0] != "" and absf(wahrzeichen[1] - m.x) < 60.0 * weit and absf(wahrzeichen[2] - m.z) < 40.0 * weit:
			_stell(wahrzeichen[0], wahrzeichen[1], wahrzeichen[2], 1.35, false)
		stellen.sort() # von hinten nach vorn
		var n := mini(stellen.size(), PLATZ)
		for i in n:
			var d: Array = stellen[i]
			dinge.set_instance_transform(i, d[2])
			dinge.set_instance_custom_data(i, d[3])
			dinge.set_instance_color(i, d[4])
		dinge.visible_instance_count = n
		n = 0
		if art != "krimi": # nachts in der Stadt gibt es nur Laternenlicht
			for d: Array in stellen:
				if d[5][2] > 0.0 and n < PLATZ:
					schatten.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(d[5][1], d[5][2], 1.0)), d[5][0]))
					schatten.set_instance_custom_data(n, d[3])
					schatten.set_instance_color(n, d[5][3])
					n += 1
		schatten.visible_instance_count = n
	if not _kein_vorn:
		_vordergrund(m)

func _hin(teil: String, x: float, z: float, gross := 1.0) -> void:
	_stell(teil, x, z, gross, r.randf() < 0.5 and not teil.begins_with("haus"))

func _stell(teil: String, x: float, z: float, gross: float, kippt: bool) -> void:
	if teil == "windrad":
		raeder.append([Vector3(x, 0, z), gross])
	var d := _ding(teil, Vector3(x, 0, z), gross, kippt, 0.0)
	nummer += 1
	var p: Array = KulissenTeile.TEILE[art][teil]
	var u := UNITS * gross
	var wurf := [Vector3(x, 0.01, z), p[2] * u, 0.0 if FLACH.has(teil) or p[3] < 45 else p[3] * u, Color((p[2] - p[4] if kippt else p[4]) / float(p[2]), p[5] / float(p[3]), WIEGT.get(teil, 0.0), fposmod(x * 0.137 + z * 0.071, 1.0))]
	stellen.append([z - (50.0 if UNTEN.has(teil) else 0.0), nummer, d[0], d[1], Color(WIEGT.get(teil, 0.0), fposmod(x * 0.137 + z * 0.071, 1.0), LEUCHTET.get(teil, 1.0 if teil.begins_with("haus") else 0.0), 1.0 if HOCH.has(teil) else 0.0), wurf])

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
	var nx := ceili(12.0 * weit)
	var oben := ceili(9.0 * weit)
	var unten := ceili(6.0 * weit)
	for gz in range(floori((c.y - oben) / float(GROSS)), floori((c.y + unten + 1) / float(GROSS)) + 1):
		for gx in range(floori((c.x - nx) / float(GROSS)), floori((c.x + nx) / float(GROSS)) + 1):
			_merken(neu, Vector3i(gx, gz, 1), alle, f)
	for z in range(c.y - oben, c.y + unten + 1):
		for x in range(c.x - nx, c.x + nx + 1):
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
				if g[0] == "kapelle":
					_stell("schein", g[1] + 0.4, g[2] + 0.6, 1.1, false)
				elif g[0] == "schloss":
					_stell("schein", g[1], g[2] + 0.8, 1.7, false)
		else:
			_feld(k.x, k.y, f)
		gemerkt[k] = stellen
	neu[k] = gemerkt[k]
	alle.append_array(gemerkt[k])

## Das große Stück eines 28-m-Felds: [Teil, x, z], leer, wenn kein Fleck passt.
func _grosses(gx: int, gz: int, f: float) -> Array:
	r.seed = hash(Vector3i(gx, gz, 5))
	var n: String = [["gruft", "engel", "tor", "weide", "gruft", "engel"], ["kapelle", "boot", "weide", "gruft", "boot", "engel"], ["schloss", "scheuche", "tor", "gruft", "scheuche", "engel"]][_gegend()][r.randi() % 6]
	if n == wahrzeichen[0] and Vector2((gx + 0.5) * GROSS * f - wahrzeichen[1], (gz + 0.5) * GROSS * f - wahrzeichen[2]).length() < 62.0:
		n = "gruft" # zwei Schlösser nebeneinander wären eins zu viel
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
	if g[0] != "" and Vector2(g[1] - px, (g[2] - pz) * 1.3).length() < (4.6 if g[0] in ["gruft", "kapelle", "schloss"] else 3.0):
		return # hier steht schon das große Stück
	if Vector2(wahrzeichen[1] - px, (wahrzeichen[2] - pz) * 1.3).length() < 5.4:
		return
	var q := r.randf()
	if _gegend() == 1:
		_moor(q, w, k.b, px, pz)
		return
	if _gegend() == 2:
		_schlossgarten(q, w, k.b, px, pz)
		return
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

## Moor: Teiche mit Schilf und alten Kähnen statt Grabreihen, dazwischen tote Bäume und Stümpfe.
func _moor(q: float, w: float, teich: float, px: float, pz: float) -> void:
	if w > -0.7:
		if q < 0.10:
			_hin("steg", px, pz)
	elif teich > 0.46 and w > -7.0:
		if q < 0.30:
			_hin("seerose", px, pz, r.randf_range(0.9, 1.5))
			_hin("schilf-1", px + 1.1, pz - 0.5)
		elif q < 0.62:
			for i in r.randi_range(2, 3):
				_hin("schilf-%d" % r.randi_range(1, 2), px + r.randf_range(-1.1, 1.1), pz + r.randf_range(-0.6, 0.6), r.randf_range(0.9, 1.25))
		elif q < 0.70:
			_hin("grab-%d" % r.randi_range(1, 4), px, pz)
		elif q < 0.73:
			_hin("boot", px, pz, 1.1)
	elif w > -2.6 and q < 0.22:
		if q < 0.10:
			_hin("zaun-2", px, pz)
		else:
			_laterne(px, pz)
	elif q < 0.16:
		_hin(["baum-1", "baum-2", "baum-2"][r.randi() % 3], px, pz, r.randf_range(1.05, 1.45))
	elif q < 0.24:
		_hin("stumpf", px, pz, r.randf_range(0.9, 1.2))
	elif q < 0.36:
		_hin("schilf-%d" % r.randi_range(1, 2), px, pz, r.randf_range(0.9, 1.2))
	elif q < 0.46:
		_hin("busch-1", px, pz)

## Schlossgarten: Kürbisfelder in Reihen, Vogelscheuchen, schwarze Tannen, brennende Laternen am Weg.
func _schlossgarten(q: float, w: float, beet: float, px: float, pz: float) -> void:
	if w > -0.7:
		return
	if beet > 0.46 and w > -7.0:
		if q < 0.10:
			_stell("schein", px, pz + 0.2, 0.62, false)
			_hin("kuerbis-1", px, pz, r.randf_range(1.0, 1.3))
		elif q < 0.42:
			_hin("kuerbis-2", px, pz, r.randf_range(0.8, 1.2))
		elif q < 0.47:
			_hin("scheuche", px, pz, 1.1)
		elif q < 0.55:
			_hin("grab-%d" % r.randi_range(1, 4), px, pz)
	elif w > -2.6:
		if q < 0.30:
			_hin("zaun-1", px, pz)
		elif q < 0.42:
			_laterne(px, pz)
	elif q < 0.20:
		_hin(["tanne", "tanne", "baum-1"][r.randi() % 3], px, pz, r.randf_range(1.2, 1.6))
	elif q < 0.30:
		_hin("busch-2", px, pz, r.randf_range(0.9, 1.3))
	elif q < 0.36:
		_hin("stein-1", px, pz)

func _laterne(px: float, pz: float) -> void:
	_stell("schein", px + 0.3, pz + 0.1, 0.6, false)
	_stell("laterne", px, pz, 1.0, false)

## Western: Gleis bei z = 0, daneben Masten in festem Abstand, hinten eine Kette von Tafelbergen.
func _western(mx: float) -> void:
	const F := 4.0
	var c := floori(mx / F)
	for x in range(floori((mx - 60.0 * weit) / 15.0), floori((mx + 60.0 * weit) / 15.0) + 1): # Tafelberge
		r.seed = hash(Vector2i(x, 77))
		_hin("tafel-%d" % r.randi_range(1, 3), (x + r.randf_range(-0.15, 0.15)) * 15.0, r.randf_range(-21.5, -19.0), r.randf_range(1.7, 2.1))
		if weit > 1.0: # dahinter noch zwei Ketten, versetzt
			for i in 2:
				_hin("tafel-%d" % r.randi_range(1, 3), (x + 0.5 * (1 - i) + r.randf_range(-0.2, 0.2)) * 15.0, -31.0 - 11.0 * i + r.randf_range(-1.5, 1.5), r.randf_range(1.9, 2.4))
	for x in range(floori((mx - 50.0 * weit) / 21.0), floori((mx + 50.0 * weit) / 21.0) + 1):
		_stell("mast", x * 21.0, -4.6, 1.1, false)
		r.seed = hash(Vector2i(x, 78)) # je Mast ein größeres Stück, hinten oder vorn
		var n: String = ["windrad", "bogen", "planwagen", "wasserturm", "fels-1", "bogen", "planwagen"][r.randi() % 7]
		if _gegend() > 0:
			_strassenrand(x)
			continue
		_hin(n, (x + r.randf_range(0.3, 0.7)) * 21.0, -6.0 if n == "wasserturm" else (r.randf_range(-16.0, -10.0) if r.randf() < 0.65 else r.randf_range(12.0, 14.5)), 1.15)
	for z in range(-ceili(6.0 * weit), ceili(5.0 * weit)):
		if absf((z + 0.5) * F) < 5.0:
			continue
		for x in range(c - ceili(12.0 * weit), c + ceili(12.0 * weit) + 1):
			r.seed = hash(Vector2i(x, z + 100))
			var px := (x + r.randf()) * F
			var pz := (z + r.randf()) * F
			if absf(pz) < 4.6:
				continue
			for i in r.randi_range(0, 1):
				_hin("halme-%d" % r.randi_range(1, 2), (x + r.randf()) * F, pz + r.randf_range(-0.4, 0.4), r.randf_range(0.8, 1.2))
			var q := r.randf()
			if _gegend() == 1 and q < 0.22: # Gerümpel der Geisterstadt
				if q < 0.08:
					_hin("fass", px, pz)
				elif q < 0.13:
					_hin("koppel", px, pz)
				elif q < 0.17:
					_hin("rad", px, pz)
				elif q < 0.19:
					_hin("saguaro", px, pz, 1.1)
			elif _gegend() == 2 and q < 0.31: # rund um die Mine
				if q < 0.10:
					_hin("kristall", px, pz, r.randf_range(0.9, 1.5))
				elif q < 0.13:
					_hin("lore", px, pz)
				elif q < 0.15:
					_stell("schein", px, pz, 0.8, false)
					_hin("feuer", px, pz)
				elif q < 0.21:
					_hin("fels-1", px, pz, r.randf_range(0.8, 1.1))
				elif q < 0.25:
					_hin("saguaro", px, pz, r.randf_range(1.0, 1.4))
			elif q < 0.09:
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

## Was in 21 Metern am Gleis steht: Häuser der Geisterstadt oder die Anlagen der Mine.
func _strassenrand(x: int) -> void:
	if _gegend() == 1:
		for i in 2:
			var hx := (x + 0.27 + 0.5 * i + r.randf_range(-0.03, 0.03)) * 21.0
			var n: String = ["saloon", "sheriff", "kirche", "sheriff", "wasserturm", "saloon"][r.randi() % 6]
			if absf(hx - wahrzeichen[1]) < 9.0:
				continue
			_stell(n, hx, -8.2 - r.randf() * 1.2, 1.2, r.randf() < 0.5 and n == "wasserturm")
			if n in ["saloon", "sheriff"]:
				_stell("schein", hx, -7.2, 1.0, false)
		if r.randf() < 0.6:
			_hin("planwagen", (x + r.randf()) * 21.0, 13.0, 1.1)
	else:
		var n: String = ["stollen", "foerderturm", "stollen", "dino", "foerderturm"][r.randi() % 5]
		var hx := (x + r.randf_range(0.35, 0.65)) * 21.0
		if absf(hx - wahrzeichen[1]) > 12.0:
			_stell(n, hx, -9.5 - r.randf() * 2.0, 1.25, false)
			_hin("lore", hx + 4.6, -7.2)
		if r.randf() < 0.5:
			var fx := (x + r.randf()) * 21.0
			_stell("schein", fx, 12.0, 0.9, false)
			_stell("feuer", fx, 12.0, 1.1, false)

## Krimi: Häuserzeile, Kleinkram auf dem Gehweg, Gullys und Zeitungen auch auf der Straße.
func _krimi(mx: float) -> void:
	const F := 3.0
	var c := floori(mx / F)
	for x in range(c - ceili(17.0 * weit), c + ceili(17.0 * weit) + 1):
		r.seed = hash(x)
		if x % 3 == 0:
			var g := _gegend(x * F)
			var h := "haus-%d" % r.randi_range(1, 3)
			if g == 1 and r.randf() < 0.75: # Kinoviertel
				h = "haus-%d" % r.randi_range(4, 5)
			elif g == 2: # Hafen
				h = ["haus-6", "haus-7", "haus-7", "haus-6"][posmod(x / 3, 4)]
				if posmod(x / 3, 4) == 2:
					_hin("kran", (x + 1.6) * F, -11.8, 1.2)
			var breit: float = 9.0 / (KulissenTeile.TEILE.krimi[h][2] * UNITS) * 1.03
			if g == 2 and posmod(x / 3, 4) == 1: # ein großes Schiff statt zweier Häuser, es liegt im Wasser
				_hin("haus-7", x * F + 4.5, -12.4, breit * 1.5)
			elif g != 2 or posmod(x / 3, 4) != 2:
				_hin(h, x * F, -13.4, breit)
			if h == "haus-4": # Premiere: roter Teppich, Kordeln, Scheinwerfer
				_stell("neon-1", x * F, -9.3, 1.5, false)
				_stell("teppich", x * F, -9.75, 1.5, false)
				for s: float in [-1.0, 1.0]:
					_hin("kordel", x * F + s * 2.5, -10.5, 1.0)
				_stell("strahler", x * F + 4.1, -10.3, 1.25, r.randf() < 0.5)
			elif h == "haus-5":
				_stell("neon-2", x * F, -9.3, 1.5, false)
		if x % 5 == 0: # Fernsicht über den Dächern, im Hafen das offene Meer
			if _gegend(x * F) != 2:
				_stell("fern-%d" % (1 + posmod(x / 5, 2)), x * F, -19.0, 1.95, false)
				if weit > 1.0: # dahinter noch zwei Straßen
					_stell("fern-%d" % (1 + posmod(x / 5 + 1, 2)), x * F + 6.0, -28.0, 2.05, false)
					_stell("fern-%d" % (1 + posmod(x / 5, 2)), x * F - 4.0, -37.0, 2.15, false)
			elif posmod(x / 5, 4) == 0:
				_stell("leuchtturm", x * F, -20.5, 1.5, false)
		if _gegend(x * F) == 2:
			_kai(x * F, F)
			continue
		if _gegend(x * F) == 1 and r.randf() < 0.14:
			_hin("zelle", (x + 0.5) * F, -10.7, 1.1)
		if r.randf() < 0.55:
			_hin(["tonne", "hydrant", "kiste", "briefkasten", "bank", "saeule", "tonne"][r.randi() % 7], (x + r.randf()) * F, r.randf_range(-11.4, -10.3))
		if r.randf() < 0.45:
			_hin(["zeitung", "tonne", "hydrant", "kiste", "briefkasten", "bank"][r.randi() % 6], (x + r.randf()) * F, r.randf_range(14.8, 16.5))
		if r.randf() < 0.24:
			_hin("gully" if r.randf() < 0.5 else "zeitung", (x + r.randf()) * F, r.randf_range(-8.0, 12.0))
		if x % 7 == 0 and r.randf() < 0.7:
			_hin("auto", (x + r.randf()) * F, -8.7, 1.1)

## Hafen: Kisten, Fässer, Poller und Anker statt Bänken und Briefkästen.
func _kai(px: float, f: float) -> void:
	if r.randf() < 0.5:
		_hin(["stapel", "faesser", "poller", "anker", "stapel"][r.randi() % 5], px + r.randf() * f, r.randf_range(-11.2, -10.3))
	if r.randf() < 0.5:
		_hin(["stapel", "faesser", "poller", "anker", "kiste"][r.randi() % 5], px + r.randf() * f, r.randf_range(14.8, 16.5))
	if r.randf() < 0.18:
		_hin("gully" if r.randf() < 0.5 else "zeitung", px + r.randf() * f, r.randf_range(-8.0, 12.0))

## Ganz vorn am unteren Rand ziehen dunkle Umrisse schneller vorbei, nur links und rechts, nie vor der Mitte.
const NAH := {"friedhof": [["tanne", "zaun-1", "baum-1", "busch-1", "grab-2", "engel"], ["schilf-1", "baum-2", "schilf-2", "stumpf", "zaun-2"], ["tanne", "scheuche", "zaun-1", "kuerbis-1", "baum-1"]],
	"western": [["saguaro", "fels-1", "agave", "saguaro", "duerr"], ["fass", "koppel", "planwagen", "saguaro", "fass"], ["fels-1", "kristall", "saguaro", "lore", "fels-1"]],
	"krimi": [["tonne", "saeule", "hydrant", "kiste"], ["tonne", "saeule", "zelle", "kiste"], ["stapel", "faesser", "poller", "anker"]]}

func _vordergrund(m: Vector3) -> void:
	const F := 3.6
	const Y := 13.0 # so hoch über dem Boden, deshalb wandern sie schneller
	var c := floori(m.x / F)
	var n := 0
	for x in range(c - 6, c + 7):
		var nah := m.x + ((x + 0.5) * F - m.x) * zoom # mit der Kamera mitgeschoben, steht so bei jedem Zoom gleich im Bild
		if absf((x + 0.5) * F - m.x) < 7.0:
			continue
		r.seed = hash(Vector2i(x, 555))
		if r.randf() < 0.25:
			continue
		var wahl: Array = NAH[art][_gegend(nah)]
		var teil: String = wahl[r.randi() % wahl.size()] # Kleines wird größer, sonst schaut es kaum über den Bildrand
		_setze_ding(vorn, n, teil, Vector3(m.x + ((x + r.randf()) * F - m.x) * zoom, Y * zoom, m.z + (20.3 + r.randf_range(0.0, 0.7)) * zoom), zoom * clampf(r.randf_range(3.3, 4.4) / (KulissenTeile.TEILE[art][teil][3] * UNITS), 1.0, 2.7), r.randf() < 0.5)
		n += 1
	vorn.visible_instance_count = n

# ---------------------------------------------------------------- Was der Wind bewegt

const WEHT := 64 # so viel weht und dreht sich höchstens
const FELD := Vector2(106, 64) # darin fliegt alles im Kreis, die Kamera nimmt das Feld mit

func _wind_saeen(g: int) -> void:
	r.seed = 9
	var viele: int = {"friedhof": [30, 17, 17], "western": [9, 22, 4], "krimi": [17, 17, 17]}[art][g]
	for i in viele:
		var w := Weht.new()
		w.p = Vector3(r.randf() * FELD.x, 0, r.randf() * FELD.y)
		w.t = r.randf() * 10.0
		match art:
			"friedhof":
				if g == 2 and i < 13:
					w.teil = "fledermaus"
					w.v = Vector3(r.randf_range(2.5, 4.5) * (1.0 if i % 2 == 0 else -1.0), 0, r.randf_range(-0.8, 0.8))
					w.gross = r.randf_range(0.9, 1.3)
					weht.append(w)
					continue
				w.teil = "blatt-%d" % (i % 3 + 1)
				w.v = Vector3(r.randf_range(1.4, 2.8), 0, r.randf_range(0.3, 0.9))
				w.gross = r.randf_range(0.8, 1.1)
			"western":
				w.teil = "roller"
				w.v = Vector3(r.randf_range(3.2, 5.0) * (1.6 if g == 1 else 1.0), 0, r.randf_range(-0.3, 0.3))
				w.gross = r.randf_range(0.9, 1.25)
			"krimi":
				w.teil = "dampf-%d" % (i % 2 + 1) if i < 13 else "zeitung"
				w.v = Vector3(0.0, 0, 0) if i < 13 else Vector3(1.6, 0, 0.25)
				w.gross = 0.9
		weht.append(w)

## Hafennebel: große Schwaden, die quer über den Kai ziehen. Bleiben hinten und vorn, die Straße selbst bleibt frei.
func _nebel_saeen() -> void:
	if weht.size() > 20:
		return
	for i in 22:
		var w := Weht.new()
		w.p = Vector3(r.randf() * FELD.x, 0, 0)
		w.t = r.randf() * 10.0
		w.teil = "nebel"
		w.v = Vector3(r.randf_range(0.7, 1.5), -10.6 - r.randf() * 1.6 if i % 2 == 0 else 14.6 + r.randf() * 1.6, 0)
		w.gross = r.randf_range(2.0, 3.0)
		w.da = 0.0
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
		var bild := w.teil
		match w.teil.left(5):
			"nebel": # v.y ist hier die feste Lage zwischen Häusern und Bordstein
				w.da = move_toward(w.da, 1.0 if _gegend(m.x + 8.0) == 2 else 0.0, delta * 0.12)
				bild = "dampf-%d" % (i % 2 + 1)
				z = w.v.y
				hoch = 1.1 + 0.3 * sin(w.t * 0.5)
				gross *= w.da * clampf((FELD.x * 0.5 - absf(x - m.x)) / 5.0, 0.0, 1.0)
			"flede":
				hoch = 4.2 + 1.1 * sin(w.t * 1.3)
				w.dreh = 0.28 * sin(w.t * 1.9)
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
		_setze_ding(wind, i, bild, Vector3(x, hoch, z), maxf(0.01, gross), false, w.dreh)
		if w.teil == "fledermaus": # Flügelschlag
			var f := wind.get_instance_transform(i)
			f.basis.x *= 0.62 + 0.38 * sin(w.t * 15.0)
			wind.set_instance_transform(i, f)
		i += 1
	wind.visible_instance_count = getier.lauf(delta, _raeder(i, m), m)

## Windräder drehen sich, mal schneller, mal langsamer
func _raeder(i: int, m: Vector3) -> int:
	for w: Array in raeder:
		if i < WEHT and absf(w[0].x - m.x) < 40.0 * weit:
			_setze_ding(wind, i, "windrad-rad", w[0] + basis_.y * 114.0 * UNITS * w[1], w[1], false, -t * 1.5 - 0.8 * sin(t * 0.4 + w[0].x))
			i += 1
	return i

class_name Schar
extends Node3D
## Zeichnet alle Figuren im Getümmel in wenigen Zügen statt einzeln.
##
## Beim ersten Run in einer Welt kommen die Bilder aller häufigen Figuren und die Hüte auf wenige gemeinsame Bögen (Texture2DArray).
## Ein Verzeichnis sagt dem Shader zu jedem Bild, wo es liegt. Eine Figur braucht dann je Bild nur ihren Ort und die Nummer ihres Bilds.
## Gezeichnet wird von hinten nach vorn. Steht etwas Eigenes dazwischen (Kessel, Boss, großer Knall), beginnt danach ein neuer Zug.
##
## Neue Figur: läuft von allein mit, sobald sie in World.held steht. Größer als SEITE / 2 darf ihr Bild nicht sein, sonst wird sie einzeln gezeichnet.

const SEITE := 4096 # Bildpunkte je Bogen
const RAND := 64 # so ausgerichtet liegen auch die verkleinerten Fassungen genau aufeinander
const ZEILE := 512 # Bilder je Zeile im Verzeichnis
const ZUEGE := 40 # mehr Züge gibt es nie, der letzte nimmt dann den Rest
const FREMD := 1 << 19

static var fertig := {} # welche Bilder -> [Bögen, Verzeichnis, Name -> Name der Bewegung -> Bewegung, Hut -> Teil, Name -> SpriteFrames ohne Bilder]
static var einzeln := {} # Name -> Bewegungen von Figuren, die einzeln gezeichnet werden

var w: World
var mat := ShaderMaterial.new()
var gaenge := {}
var hutbilder := {}
var rahmen := {} # Name -> SpriteFrames ohne die Bilder selbst, die liegen jetzt auf den Bögen
var leute: Array[Statist] = []
var zuege: Array[MultiMeshInstance3D] = []
var quad: ArrayMesh
var reihe := PackedInt64Array()
var gezeichnet := 0 # Züge im letzten Bild, für die Messung

func _init(world: World) -> void:
	w = world
	mat.shader = load("res://scripts/figuren.gdshader")

func start() -> void:
	leute = leute.filter(func(s: Statist) -> bool: return s.echt != null and s.echt.get_parent() == w)
	if not gaenge.is_empty():
		return
	var namen: Array = w.held.keys().filter(func(n: String) -> bool: return not n.begins_with("boss") and not n.begins_with("mix") and not n.ends_with("laterne"))
	namen.sort()
	var kennung := ",".join(namen)
	if not fertig.has(kennung):
		fertig.clear() # die Bögen einer anderen Welt braucht gerade niemand
		fertig[kennung] = _packe(namen)
	var f: Array = fertig[kennung]
	gaenge = f[2]
	hutbilder = f[3]
	rahmen = f[4]
	for n: String in gaenge: # die einzelnen Bilder gibt die Grafikkarte wieder frei
		w.held.erase(n)
	mat.set_shader_parameter("boegen", f[0])
	mat.set_shader_parameter("verzeichnis", f[1])
	mat.set_shader_parameter("seite", float(SEITE))
	quad = _quad()
	_zug(0)

## Eine neue Figur, siehe statist.gd. Wer mit eigener Wurzel kommt, bleibt über den Run hinaus.
func neu(n: String, wurzel: Node = null) -> Statist:
	var s := Statist.new()
	s.masse = _masse(n)
	s.pixel_size = _pixel(s.masse)
	s.x = w.trick.bx
	s.y = w.trick.by
	var kurz := n.get_file()
	if gaenge.has(kurz):
		s.sprite_frames = rahmen[kurz]
		s.gang = gaenge[kurz]
	else:
		s.echt = w._figure(n)
		s.echt.speed_scale = 0.0
		s.sprite_frames = s.echt.sprite_frames
		if not einzeln.has(n):
			einzeln[n] = _bewegungen(s.sprite_frames, s.masse, s.pixel_size, 0)
		s.gang = einzeln[n]
		(wurzel if wurzel != null else w.unit_root).add_child(s.echt)
	s.animation = s.sprite_frames.get_animation_names()[0]
	leute.append(s)
	return s

func teil(n: String) -> Statist.Teil:
	var v: Statist.Teil = hutbilder[n]
	var t := Statist.Teil.new()
	t.bild = v.bild
	t.hoehe = v.hoehe
	t.name = n
	return t

## Einmal je Bild ganz am Ende, wenn alles steht.
func zeichne(delta: float) -> void:
	var auge := w.cam.get_camera_transform().origin
	var bz := w.trick.bz
	reihe.clear()
	var k := 0
	for i in leute.size():
		var s := leute[i]
		if s.weg:
			continue
		if k != i:
			leute[k] = s
		if s.laeuft and s.speed_scale != 0.0:
			s.weiter(delta)
		if s.echt != null:
			s.nachmachen(bz)
		elif s.visible:
			var m := s.jetzt.mitte[s.frame]
			reihe.append(int((auge.distance_to(s.position + s.x * (-m.x if s.flip_h else m.x) + s.y * m.y) - s.sorting_offset) * 4096.0) << 20 | k)
		k += 1
	leute.resize(k)
	var fremde: Array[float] = []
	for n in w.fremde():
		var o := n as GeometryInstance3D
		if o == null or o is Label3D or not o.is_visible_in_tree():
			continue
		var p := o.global_position
		if o.sorting_use_aabb_center:
			p = o.global_transform * o.get_aabb().get_center()
		reihe.append(int((auge.distance_to(p) - o.sorting_offset) * 4096.0) << 20 | FREMD)
	reihe.sort()
	# Von hinten nach vorn, also die größte Entfernung zuerst
	var z := -1
	var mm: MultiMesh
	var voll := 0
	var offen := false
	var platz := 0
	var letzte := 0
	for i in range(reihe.size() - 1, -1, -1):
		var e := reihe[i]
		if e & FREMD:
			if z < ZUEGE - 1:
				offen = false
			continue
		if not offen:
			if z >= 0:
				_schliess(z, voll, letzte, auge)
			z += 1
			mm = _zug(z).multimesh
			platz = mm.instance_count
			voll = 0
			offen = true
		var s := leute[e & 0x7ffff]
		if voll + 1 + s.teile.size() > platz:
			_schliess(z, voll, letzte, auge)
			if z >= ZUEGE - 1:
				break
			z += 1
			mm = _zug(z).multimesh
			platz = mm.instance_count
			voll = 0
		letzte = e >> 20
		var ton := s.modulate
		if ton != Color.WHITE:
			ton = ton.clamp() # wie bei den Figuren von Godot, heller als gezeichnet geht nicht
		var kahl := s.teile.is_empty()
		if not kahl:
			for t in s.teile:
				if t.hinten and t.da:
					_teil(mm, voll, s, t, ton)
					voll += 1
		var b := s.jetzt.erstes + s.frame
		mm.set_instance_transform(voll, Transform3D(s.x, s.y, bz, s.position))
		mm.set_instance_color(voll, ton)
		mm.set_instance_custom_data(voll, Color(b & 1023, (b >> 10 << 1) + (1 if s.flip_h else 0) + (s.samen << 4), s.matt, s.hell if s.augen else s.hell + 2.0))
		voll += 1
		if kahl:
			continue
		for t in s.teile:
			if not t.hinten and t.da:
				_teil(mm, voll, s, t, ton)
				voll += 1
	if z >= 0:
		_schliess(z, voll, letzte, auge)
	for i in range(z + 1, zuege.size()):
		zuege[i].visible = false
	gezeichnet = z + 1

func _teil(mm: MultiMesh, i: int, s: Statist, t: Statist.Teil, ton: Color) -> void:
	mm.set_instance_transform(i, Transform3D(s.x * t.x.x + s.y * t.x.y, s.x * t.y.x + s.y * t.y.y, w.trick.bz, s.position + s.x * t.ort.x + s.y * t.ort.y))
	mm.set_instance_color(i, ton)
	mm.set_instance_custom_data(i, Color(t.bild & 1023, (t.bild >> 10 << 1) + (1 if t.links else 0) + (s.samen << 4), 1.0, 1.0))

## Godot ordnet Durchsichtiges nach Entfernung. Der Zug bekommt die seiner vordersten Figur.
func _schliess(i: int, voll: int, entfernung: int, auge: Vector3) -> void:
	var n := zuege[i]
	n.multimesh.visible_instance_count = voll
	n.visible = true
	n.sorting_offset = auge.distance_to(n.global_position) - entfernung / 4096.0

func _zug(i: int) -> MultiMeshInstance3D:
	while zuege.size() <= i:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = quad
		mm.instance_count = 512
		mm.visible_instance_count = 0
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = mat
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3(-5000, -5, -5000), Vector3(10000, 60, 10000))
		n.sorting_use_aabb_center = false
		add_child(n)
		zuege.append(n)
	return zuege[i]

static func _quad() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, 0)])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

# ---------------------------------------------------------------- Bögen packen

static func _masse(n: String) -> Dictionary:
	if Figur.liste.is_empty():
		Figur.liste = JSON.parse_string(FileAccess.get_file_as_string(Figur.ordner + "/uebersicht.json"))
	return Figur.liste[n]

static func _pixel(m: Dictionary) -> float:
	return World.UNITS * float(m.get("faktor", 1.0))

static func _bewegungen(sf: SpriteFrames, m: Dictionary, px: float, erstes: int) -> Dictionary:
	var out := {}
	for a in sf.get_animation_names():
		var b := Statist.Bewegung.new()
		b.erstes = erstes
		b.viele = sf.get_frame_count(a)
		b.tempo = sf.get_animation_speed(a)
		b.schleife = sf.get_animation_loop(a)
		for i in b.viele:
			var t := sf.get_frame_texture(a, i) as AtlasTexture
			b.mitte.append(Vector2(t.margin.position.x + t.region.size.x * 0.5 - m.fuss[0], m.fuss[1] - t.margin.position.y - t.region.size.y * 0.5) * px)
		out[StringName(a)] = b
		erstes += b.viele
	return out

func _packe(namen: Array) -> Array:
	w.rang.laden()
	var bilder: Array[Texture2D] = [w.rang.tafel]
	for n: String in namen:
		var sf: SpriteFrames = w.held[n]
		bilder.append((sf.get_frame_texture(sf.get_animation_names()[0], 0) as AtlasTexture).atlas)
	# Große zuerst in Regale
	var folge := range(bilder.size())
	folge.sort_custom(func(a: int, b: int) -> bool: return bilder[a].get_height() > bilder[b].get_height())
	var wo: Array[Vector3i] = []
	wo.resize(bilder.size())
	var stand := Vector3i.ZERO # x, y, Bogen
	var hoch := 0
	for i: int in folge:
		var g := Vector2i(bilder[i].get_size())
		if stand.x + g.x > SEITE:
			stand = Vector3i(0, stand.y + hoch, stand.z)
			hoch = 0
		if stand.y + g.y > SEITE:
			stand = Vector3i(0, 0, stand.z + 1)
			hoch = 0
		wo[i] = stand
		stand.x += ceili(g.x / float(RAND)) * RAND
		hoch = maxi(hoch, ceili(g.y / float(RAND)) * RAND)
	var boegen := _boegen(bilder, wo, stand.z + 1)
	# Verzeichnis
	var daten := PackedFloat32Array()
	var gang := {}
	var hut := {}
	var leer := {}
	for n: String in w.rang.maske:
		var r: Rect2 = w.rang.maske[n][0]
		var p: Vector2 = w.rang.maske[n][1]
		var t := Statist.Teil.new()
		t.bild = daten.size() / 8
		t.hoehe = r.size.y * World.UNITS
		hut[n] = t
		daten.append_array([r.position.x + wo[0].x, r.position.y + wo[0].y, r.size.x, r.size.y, -p.x, p.y, World.UNITS, wo[0].z])
	for i in namen.size():
		var sf: SpriteFrames = w.held[namen[i]]
		var m := _masse("figuren/" + namen[i])
		var px := _pixel(m)
		gang[namen[i]] = _bewegungen(sf, m, px, daten.size() / 8)
		var at := wo[i + 1]
		var ohne := SpriteFrames.new()
		leer[namen[i]] = ohne
		for a in sf.get_animation_names():
			if not ohne.has_animation(a):
				ohne.add_animation(a)
			ohne.set_animation_speed(a, sf.get_animation_speed(a))
			ohne.set_animation_loop(a, sf.get_animation_loop(a))
			for k in sf.get_frame_count(a):
				var t := sf.get_frame_texture(a, k) as AtlasTexture
				daten.append_array([t.region.position.x + at.x, t.region.position.y + at.y, t.region.size.x, t.region.size.y,
					t.margin.position.x - m.fuss[0], m.fuss[1] - t.margin.position.y, px, at.z])
				var r := AtlasTexture.new()
				r.region = t.region
				r.margin = t.margin
				ohne.add_frame(a, r)
		if not sf.has_animation("default"):
			ohne.remove_animation("default")
	var zeilen := ceili(daten.size() / 8.0 / ZEILE)
	daten.resize(zeilen * ZEILE * 8)
	var verzeichnis := ImageTexture.create_from_image(Image.create_from_data(ZEILE * 2, zeilen, false, Image.FORMAT_RGBAF, daten.to_byte_array()))
	return [boegen, verzeichnis, gang, hut, leer]

## Kopiert die gepackten Bilder samt aller verkleinerten Fassungen Block für Block nebeneinander, ohne sie neu zu komprimieren.
static func _boegen(bilder: Array[Texture2D], wo: Array[Vector3i], viele: int) -> Texture2DArray:
	var ims: Array[Image] = []
	for b in bilder:
		ims.append(b.get_image())
	var f := ims[0].get_format()
	var block := 4 if ims[0].is_compressed() else 1
	var bytes := 16 if block == 4 else 4
	for im in ims:
		if im.get_format() != f:
			push_error("Figurenbilder haben verschiedene Formate")
	var fertige: Array[Image] = []
	for ebene in viele:
		var drauf: Array = range(ims.size()).filter(func(i: int) -> bool: return wo[i].z == ebene)
		drauf.sort_custom(func(a: int, b: int) -> bool: return wo[a].x < wo[b].x)
		var alles := PackedByteArray()
		var roh := {}
		for i: int in drauf:
			roh[i] = ims[i].get_data()
		var stufe := 0
		while SEITE >> stufe > 0:
			var breit := maxi(1, ceili((SEITE >> stufe) / float(block)))
			var leer := PackedByteArray()
			leer.resize(breit * bytes)
			var je: Array = [] # Start in den Daten, Blöcke je Zeile, Zeilen, x, y, Bild
			for i: int in drauf:
				if stufe > 0 and stufe > ims[i].get_mipmap_count():
					continue
				var g := Vector2i(maxi(1, ims[i].get_width() >> stufe), maxi(1, ims[i].get_height() >> stufe))
				je.append([ims[i].get_mipmap_offset(stufe), ceili(g.x / float(block)), ceili(g.y / float(block)), (wo[i].x >> stufe) / block, (wo[i].y >> stufe) / block, i])
			for y in breit:
				var x := 0
				for q: Array in je:
					if y < q[4] or y >= q[4] + q[2] or q[3] < x:
						continue
					var n: int = mini(q[1], breit - q[3])
					if q[3] > x:
						alles.append_array(leer.slice(0, (q[3] - x) * bytes))
					var von: int = q[0] + (y - q[4]) * q[1] * bytes
					alles.append_array(roh[q[5]].slice(von, von + n * bytes))
					x = q[3] + n
				if x < breit:
					alles.append_array(leer.slice(0, (breit - x) * bytes) if x > 0 else leer)
			stufe += 1
		fertige.append(Image.create_from_data(SEITE, SEITE, true, f, alles))
	var t := Texture2DArray.new()
	t.create_from_images(fertige)
	return t

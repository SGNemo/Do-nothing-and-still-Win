class_name Bild
extends Node2D
## Zeichnet die Nacht: Lichtkarte (kleines Nebenbild), Boden, Horde, Wirkungen. Horde und Wirkungen je ein Zeichenaufruf.

const FARBE: Array[Color] = [Color(.35, .80, 1.0), Color(1.0, .62, .16), Color(1.0, .30, .72), Color(.42, 1.0, .40), Color(1.0, .95, .70), Color(1.0, .75, .4)]
const DAUER: Array[float] = [.34, .75, .60, 1.0, .42, .47]
const NWIRK := 1600
const NLEICH := 2400
const NFUNK := 1600

var s: Sim
var zeit := 0.0
var kamera := Camera2D.new()
var kamera_l := Camera2D.new()
var vp := SubViewport.new()
var boden := ColorRect.new()
var typ := Sprite2D.new()
var schatten := Sprite2D.new()
var m_boden: ShaderMaterial
var m_zombie: ShaderMaterial
var mit_zeit: Array[ShaderMaterial] = []
var mm_z: MultiMesh; var mm_l: MultiMesh; var mm_w: MultiMesh; var mm_f: MultiMesh; var mm_b: MultiMesh; var mm_k: MultiMesh; var mm_m: MultiMesh
var teile: Array[PackedFloat32Array] = []     # je Zombie seine 16 Werte
var tiefe := PackedInt32Array()               # Reihenfolge von hinten nach vorn
var iw := 0; var il := 0; var ifu := 0
var sichtweite := 300.0
var schluck := 6.0
var rein := RandomNumberGenerator.new()
var orte := Vector4i(99999, 0, 0, 0)
var dinge := Node2D.new()
var laternen: Array[Vector2] = []
var andrang := 0.0   # wie viele Wirkungen gerade übereinander liegen, dämpft das Leuchten
var m_wirk: ShaderMaterial
var m_licht: ShaderMaterial
var kiosk := Vector2(Sim.WEG * Sim.TEMPO + 60.0, -150.0)
var gross := 1.0     # Regler für Aufnahmen

func _mm(zahl: int, tex: Texture2D, sh: String, eltern: Node, quad := Rect2(-.5, -.5, 1, 1)) -> MultiMeshInstance2D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_2D; mm.use_colors = true; mm.use_custom_data = true
	mm.mesh = _quad(quad); mm.instance_count = zahl
	return _mmi(mm, tex, sh, eltern)

func _mmi(mm: MultiMesh, tex: Texture2D, sh: String, eltern: Node) -> MultiMeshInstance2D:
	var i := MultiMeshInstance2D.new(); i.multimesh = mm; i.texture = tex; i.material = _mat(sh); eltern.add_child(i)
	mm.custom_aabb = AABB(Vector3(-1e7, -1e7, -1), Vector3(2e7, 2e7, 2))
	return i

func _quad(r: Rect2) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES); return m

func _mat(sh: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shader/%s.gdshader" % sh)
	m.set_shader_parameter("lichtkarte", vp.get_texture()); mit_zeit.append(m); return m

func aufbauen(sim: Sim) -> void:
	s = sim
	vp.size = Vector2i(480, 270); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.disable_3d = true
	var w := World2D.new(); vp.world_2d = w
	add_child(vp); vp.add_child(kamera_l); kamera_l.make_current()
	var schwarz := ColorRect.new(); schwarz.color = Color.BLACK; schwarz.size = Vector2(4000, 4000); schwarz.position = Vector2(-2000, -2000)
	var cl := CanvasLayer.new(); cl.layer = -10; cl.add_child(schwarz); vp.add_child(cl)
	add_child(kamera); kamera.make_current()
	boden.mouse_filter = Control.MOUSE_FILTER_IGNORE; m_boden = _mat("boden"); boden.material = m_boden; add_child(boden)
	add_child(dinge)
	var ki := Sprite2D.new(); ki.texture = load("res://bild/kiosk.png"); ki.offset = Vector2(0, -200); ki.position = kiosk; ki.scale = Vector2.ONE * .92; add_child(ki)
	var leich := _mm(NLEICH, load("res://bild/zombies.png"), "leiche", self, Rect2(-.5, -.94, 1, 1)); mm_l = leich.multimesh
	var z := _mm(Sim.MAXZ, load("res://bild/zombies.png"), "zombie", self, Rect2(-.5, -.94, 1, 1)); mm_z = z.multimesh; m_zombie = z.material
	tiefe.resize(Sim.MAXZ); tiefe.fill(0x7fffffff)
	for i in Sim.MAXZ: teile.append(PackedFloat32Array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]))
	var mae := _mm(100, load("res://bild/maeher.png"), "ding", self); mm_m = mae.multimesh
	schatten.texture = _weich(); schatten.modulate = Color(0, 0, .05, .5); add_child(schatten)
	typ.z_index = 2; schatten.z_index = 0
	typ.texture = load("res://bild/typ.png"); typ.hframes = 12; typ.vframes = 2; typ.offset = Vector2(0, -112); typ.scale = Vector2.ONE * .45; add_child(typ)
	var wi := _mm(NWIRK, null, "wirkung", self); mm_w = wi.multimesh; m_wirk = wi.material
	var li := _mmi(mm_w, null, "wirkung", vp); li.material.set_shader_parameter("licht", true); m_licht = li.material
	var fu := _mm(NFUNK, null, "funke", self); mm_f = fu.multimesh
	var ba := _mm(400, load("res://bild/baeume.png"), "baum", self, Rect2(-.4, -.98, .8, 1)); mm_b = ba.multimesh
	var kl := _mm(160, null, "klecks", vp); mm_k = kl.multimesh
	for mm in [mm_z, mm_l, mm_w, mm_f, mm_b, mm_k, mm_m]:
		var leer := PackedFloat32Array(); leer.resize(mm.instance_count * 16); mm.buffer = leer
	for i in NWIRK: mm_w.set_instance_custom_data(i, Color(0, 4, 0, 0))
	var d := CanvasLayer.new(); d.layer = 1; add_child(d)
	var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.material = _mat("dunst"); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; d.add_child(r)
	sichtweite = s.sicht()

func _weich() -> GradientTexture2D:
	var g := GradientTexture2D.new(); g.width = 128; g.height = 64; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(.5, .5); g.fill_to = Vector2(1, .5)
	var v := Gradient.new(); v.set_color(0, Color.WHITE); v.set_color(1, Color(1, 1, 1, 0)); v.set_offset(0, .35); g.gradient = v; return g

# ---- nach jedem Rechenschritt
func schritt() -> void:
	var t0 := fmod(s.zeit, 8.0)
	var i := s.schritt % Sim.SCHEIBEN
	while i < Sim.MAXZ:
		if s.lebt[i] == 1:
			var t := s.typ[i]
			var g := (132.0 + float((i * 29) % 23)) * (2.1 if t == 4 else 1.0)
			teile[i] = PackedFloat32Array([g, 0.0, 0.0, s.px[i], 0.0, g, 0.0, s.py[i], s.vx[i], s.vy[i], t0,
				fmod(s.blitzt[i] + 16.0, 8.0) if s.zeit - s.blitzt[i] < 1.0 else fmod(t0 + 4.0, 8.0),
				float((i * 61) % 97) / 97.0, t, 1.0 if (s.px[i] < s.gx) == (s.ende >= 0) else -1.0, 1.0 if t == 4 else 0.0])
			tiefe[i] = (clampi(int((s.py[i] + 8000.0) * 4.0), 0, 65535) << 13) | i
		else: tiefe[i] = 0x7fffffff
		i += Sim.SCHEIBEN
	var l := s.leichen
	for j in range(0, l.size(), 7):
		tiefe[int(l[j + 6])] = 0x7fffffff
		var t := int(l[j + 3]); var g := 138.0 * (2.1 if t == 4 else 1.0); var c := FARBE[int(l[j + 2])]
		mm_l.set_instance_transform_2d(il, Transform2D(Vector2(g, 0), Vector2(0, g), Vector2(l[j], l[j + 1])))
		mm_l.set_instance_color(il, Color(c.r, c.g, c.b, t0)); mm_l.set_instance_custom_data(il, Color(l[j + 4], l[j + 5], t, rein.randf())); il = (il + 1) % NLEICH
		mm_f.set_instance_transform_2d(ifu, Transform2D(Vector2(26, 0), Vector2(0, 26), Vector2(l[j], l[j + 1] - 30.0)))
		mm_f.set_instance_color(ifu, Color(c.r, c.g, c.b, t0)); mm_f.set_instance_custom_data(ifu, Color(rein.randf(), rein.randf(), 0, 0)); ifu = (ifu + 1) % NFUNK
	var folge := tiefe.duplicate(); folge.sort()
	var alles := PackedFloat32Array(); var zahl := 0
	for k in folge:
		if k == 0x7fffffff: break
		alles.append_array(teile[k & 8191]); zahl += 1
	alles.resize(Sim.MAXZ * 16); mm_z.buffer = alles; mm_z.visible_instance_count = zahl
	var e := s.ereignisse
	andrang = lerpf(andrang, e.size() / 6.0, .12)
	for j in range(0, e.size(), 6): _wirkung(int(e[j]), e[j + 1], e[j + 2], e[j + 3], e[j + 4], e[j + 5], t0)
	s.leichen = PackedFloat32Array(); s.ereignisse = PackedFloat32Array()

func _wirkung(art: int, x: float, y: float, a: float, b: float, st: float, t0: float) -> void:
	var t: Transform2D; var mass := 1.0; var p := Vector2(x, y)
	match art:
		Sim.BLITZ, Sim.STRAHL, 5:
			var q := Vector2(a, b); var u := Vector2(0, -34.0)
			if art == Sim.BLITZ and st < 10: p += u
			if art == Sim.STRAHL: q += u; p += u * (2.0 if absf(x - s.gx) < 1.0 else 1.0)
			if art == Sim.BLITZ: q += u
			var r := q - p; var l := maxf(r.length(), 1.0); var br := 66.0 if art == Sim.BLITZ else (74.0 + 12.0 * st if art == Sim.STRAHL else 40.0)
			if st >= 10: br = 120.0
			t = Transform2D(r, r.orthogonal() / l * br, (p + q) * .5); mass = l / 66.0
		Sim.RAKETE: t = Transform2D(Vector2(a * 2.5, 0), Vector2(0, a * 2.5), p + Vector2(0, -20))
		_: t = Transform2D(Vector2(a * 2.1, 0), Vector2(0, a * 2.0), p + Vector2(0, -8))
	var c := FARBE[art]
	if art == Sim.RAKETE: c = [Color(1, .55, .14), Color(1, .72, .25), Color(1, .42, .18)][rein.randi() % 3]
	mm_w.set_instance_transform_2d(iw, t); mm_w.set_instance_color(iw, Color(c.r, c.g, c.b, DAUER[art]))
	mm_w.set_instance_custom_data(iw, Color(art, t0, rein.randf(), mass)); iw = (iw + 1) % NWIRK

# ---- jedes Bild
func bild(rest: float, delta: float) -> void:
	zeit = s.zeit + rest
	var pos := Vector2(s.gx + (Sim.TEMPO * rest if s.ende == 0 and not s.steht else 0.0), s.gy)
	sichtweite = lerpf(sichtweite, s.sicht() * gross, 1.0 - exp(-delta * .8))
	var gr := get_viewport_rect().size; var zoom := gr.y * .5 / sichtweite
	kamera.position = pos + Vector2(sichtweite * .10, -34.0 + sichtweite * .30 * smoothstep(1.2, 2.6, s.nachher)); kamera.zoom = Vector2(zoom, zoom)
	vp.size = Vector2i(int(270.0 * gr.x / gr.y), 270)
	kamera_l.position = kamera.position; kamera_l.zoom = Vector2.ONE * (135.0 / sichtweite)
	var h := sichtweite * 2.0; var fo := Vector2(gr.x / gr.y, 1.0)
	boden.size = fo * h * 1.02; boden.position = kamera.position - boden.size * .5
	m_boden.set_shader_parameter("mitte", kamera.position); m_boden.set_shader_parameter("hoehe", h * 1.02); m_boden.set_shader_parameter("format", fo)
	for m in mit_zeit: m.set_shader_parameter("zeit", fmod(zeit, 8.0)); m.set_shader_parameter("typ", pos + Vector2(0, -45))
	m_zombie.set_shader_parameter("px_licht", Vector2(.006, .0106))
	m_wirk.set_shader_parameter("staerke", 1.0 / (1.0 + andrang * .055)); m_licht.set_shader_parameter("staerke", .5 / (1.0 + andrang * .045))
	schluck -= delta
	if schluck < -1.6: schluck = randf_range(7.0, 13.0)
	typ.position = pos; typ.frame = (int(fmod(zeit * 1.05, 1.0) * 12.0) if s.ende == 0 and not s.steht else 0) + (12 if schluck < 0.0 else 0)
	var tg := 1.0 + clampf((sichtweite - 320.0) / 900.0, 0.0, 1.0) * .75      # weit weg wird er etwas größer gezeichnet
	typ.scale = Vector2.ONE * .45 * tg
	schatten.position = pos + Vector2(2, -1); schatten.scale = Vector2(.62, .34) * tg
	_lichter(pos); _orte(fo * sichtweite)

func _klecks(i: int, p: Vector2, r: Vector2, c: Color) -> void:
	mm_k.set_instance_transform_2d(i, Transform2D(Vector2(r.x * 2, 0), Vector2(0, r.y * 2), p)); mm_k.set_instance_color(i, c)

func _lichter(pos: Vector2) -> void:
	var L := s.licht * 1.12
	_klecks(0, pos, Vector2(L, L), Color(.48, .36, .20, 1.0))
	_klecks(1, pos + Vector2(14, -30), Vector2(120, 100), Color(.30, .33, .38, 0.0))
	var k := 2; var m := 0
	for j in mini(s.mx.size() + (s.feste() if s.ende == 0 else 0), 99):
		var p: Vector2 = s.fest(j) if j < s.feste() else Vector2(s.mx[j - s.feste()], s.my[j - s.feste()])
		var f := 1.0 if j < s.feste() else clampf(s.mt[j - s.feste()] * 3.0, 0.0, 1.0)
		mm_m.set_instance_transform_2d(m, Transform2D(Vector2(76 * f, 0), Vector2(0, 76 * f + sin(zeit * 40.0 + j) * 2.0), p + Vector2(0, -12))); m += 1
		_klecks(k, p, Vector2(110, 90) * f, Color(.13, .42, .13, 0.0)); k += 1
	mm_m.visible_instance_count = m
	for q in laternen:
		if k >= 158: break
		_klecks(k, q + Vector2(16, 6), Vector2(170, 120), Color(.26, .20, .10, 0.0)); k += 1
	if k < 159 and absf(kiosk.x - pos.x) < 4000.0:
		_klecks(k, kiosk + Vector2(-20, 40), Vector2(330, 170), Color(.55, .36, .22, 0.0)); k += 1
	mm_k.visible_instance_count = k

func _orte(halb: Vector2) -> void:
	const F := 260.0
	var a := ((kamera.position - halb * 1.05) / F).floor(); var b := ((kamera.position + halb * 1.05 + Vector2(0, 260)) / F).floor()
	var neu := Vector4i(int(a.x), int(a.y), int(b.x), int(b.y))
	if neu == orte: return
	orte = neu; laternen.clear()
	for c in dinge.get_children(): c.queue_free()
	var k := 0
	for y in range(neu.y, neu.w + 1):
		for x in range(neu.x, neu.z + 1):
			var r := RandomNumberGenerator.new(); r.seed = hash(Vector2i(x, y))
			var p := Vector2(x + r.randf_range(.1, .9), y + r.randf_range(.1, .9)) * F
			var sx := absf(fposmod(p.x - 600.0 + 1300.0, 2600.0) - 1300.0); var sy := absf(fposmod(p.y + 800.0, 1600.0) - 800.0)
			if r.randf() < .30 and sx > 250.0 and sy > 250.0 and not (p.y > 0 and p.y < 470) and k < 400:
				var g := r.randf_range(200, 300); mm_b.set_instance_transform_2d(k, Transform2D(Vector2(g, 0), Vector2(0, g), p))
				mm_b.set_instance_color(k, [Color(.09, .24, .27), Color(.11, .28, .27), Color(.13, .25, .33)][r.randi() % 3]); mm_b.set_instance_custom_data(k, Color(r.randi() % 4, r.randf(), 0, 0)); k += 1
		# Straßenkram
	mm_b.visible_instance_count = k
	for reihe in range(int(floor((kamera.position.y - halb.y) / 1600.0)), int(ceil((kamera.position.y + halb.y) / 1600.0)) + 1):
		for x in range(neu.x - 1, neu.z + 2):
			var r := RandomNumberGenerator.new(); r.seed = hash(Vector3i(x, reihe, 7)); var wx := x * F + r.randf() * 60.0
			var sx := absf(fposmod(wx - 600.0 + 1300.0, 2600.0) - 1300.0)
			if sx < 260.0 or (reihe == 0 and absf(wx - kiosk.x) < 420.0): continue
			if r.randf() < .22: _ding("autos", 3, r.randi() % 3, Vector2(wx, reihe * 1600.0 - 118.0), .82, -68.0)
			elif x % 3 == 0:
				var p := Vector2(wx, reihe * 1600.0 - 166.0); _ding("laterne", 1, 0, p, .9, -150.0); laternen.append(p + Vector2(40, 60))

func _ding(b: String, sp: int, nr: int, p: Vector2, g: float, off: float) -> void:
	var t := Sprite2D.new(); t.texture = load("res://bild/%s.png" % b); t.hframes = sp; t.frame = nr; t.scale = Vector2.ONE * g; t.position = p; t.offset.y = off
	if b == "autos":
		var sch := Sprite2D.new(); sch.texture = _weich(); sch.modulate = Color(0, 0, .05, .55); sch.scale = Vector2(1.9, .6); sch.position = Vector2(0, -6) / g; sch.show_behind_parent = true; t.add_child(sch)
	t.material = _dingmat; dinge.add_child(t)
var _dm: ShaderMaterial
var _dingmat: ShaderMaterial:
	get:
		if _dm == null: _dm = _mat("ding")
		return _dm

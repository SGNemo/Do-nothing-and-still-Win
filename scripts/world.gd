class_name World
extends Node3D
## 3D-Darstellung aus einfachen Formen. Liest nur aus Sim.

const STAGE_COLOR: Array[Color] = [Color(0.25, 0.5, 0.35), Color(0.25, 0.85, 0.3), Color(1.0, 0.5, 0.1), Color(1.0, 0.82, 0.3)]
const STAGE_SCALE: Array[float] = [1.0, 1.18, 1.38, 1.6]
const SRC_COLOR: Array[Color] = [Color(0.6, 1.0, 0.5), Color(0.95, 0.95, 0.85), Color(0.45, 1.0, 0.35), Color(0.4, 0.85, 1.0)]
const MAX_FX := 110

var sim: Sim
var nodes := {} # id -> Node3D
var fx_root := Node3D.new()
var unit_root := Node3D.new()
var kettle := Node3D.new()
var liquid: MeshInstance3D
var liquid_mat: StandardMaterial3D
var kettle_light := OmniLight3D.new()
var fire: Array[MeshInstance3D] = []
var cracks: Array[MeshInstance3D] = []
var bubbles: Array[MeshInstance3D] = []
var summoner: Node3D
var cam := Camera3D.new()
var env := Environment.new()
var shake := 0.0
var t := 0.0
var kettle_kick := 0.0
var shown_scale := 1.0
var pace := 1.0 # Spielsekunden je echter Sekunde
var mats := {}
var meshes := {}
var flash_mat: StandardMaterial3D

func _ready() -> void:
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.07, 0.05, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.5, 0.8)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 1.0
	sun.light_color = Color(0.95, 0.9, 1.0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	cam.fov = 40.5
	cam.position = Vector3(0, 27, 20)
	add_child(cam)
	cam.look_at(Vector3(0, 0, 0.6))
	add_child(unit_root)
	add_child(fx_root)
	flash_mat = StandardMaterial3D.new()
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_mat.albedo_color = Color(1, 1, 1, 0.7)
	_ground()
	_build_kettle()
	summoner = _build_summoner()
	add_child(summoner)

# ---------------------------------------------------------------- Bausteine

func mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var key := [c, glow]
	if not mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.85
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = glow
		mats[key] = m
	return mats[key]

func shape(kind: String, size: Vector3) -> Mesh:
	var key := [kind, size]
	if meshes.has(key):
		return meshes[key]
	var m: PrimitiveMesh
	match kind:
		"box":
			m = BoxMesh.new()
			m.size = size
		"ball":
			m = SphereMesh.new()
			m.radius = size.x * 0.5
			m.height = size.y
			m.radial_segments = 16
			m.rings = 8
		"cyl": # x unten, y Höhe, z oben
			m = CylinderMesh.new()
			m.bottom_radius = size.x
			m.top_radius = size.z
			m.height = size.y
			m.radial_segments = 64 if size.x > 5.0 else 16
			m.rings = 1
		"ring":
			m = TorusMesh.new()
			m.inner_radius = size.x
			m.outer_radius = size.z
			m.rings = 24
			m.ring_segments = 4
	meshes[key] = m
	return m

func part(p: Node3D, kind: String, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = shape(kind, size)
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	p.add_child(mi)
	return mi

func _ground() -> void:
	part(self, "cyl", Vector3(60, 0.2, 60), Vector3(0, -0.12, 0), mat(Color(0.15, 0.12, 0.22)))
	part(self, "cyl", Vector3(13.5, 0.05, 13.5), Vector3(0, -0.02, 0), mat(Color(0.2, 0.17, 0.29)))
	# Ring: So weit schießt der Kessel.
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = Sim.K_RANGE - 0.06
	tm.outer_radius = Sim.K_RANGE + 0.06
	tm.rings = 64
	tm.ring_segments = 4
	ring.mesh = tm
	ring.material_override = mat(Color(0.38, 0.36, 0.5))
	ring.scale.y = 0.2
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 46:
		var a := r.randf() * TAU
		var d := r.randf_range(8.0, 24.0)
		var s := r.randf_range(0.2, 0.7)
		part(self, "box", Vector3(1, 1, 1), Vector3(cos(a) * d, s * 0.1, sin(a) * d), mat(Color(0.25, 0.21, 0.34)), Vector3(r.randf() * 40, r.randf() * 360, 0)).scale = Vector3(s, s * 0.6, s)

func _build_kettle() -> void:
	add_child(kettle)
	var iron := mat(Color(0.16, 0.16, 0.22))
	var rim := mat(Color(0.3, 0.29, 0.4))
	part(kettle, "cyl", Vector3(0.85, 0.5, 1.3), Vector3(0, 0.55, 0), iron)
	part(kettle, "cyl", Vector3(1.3, 0.9, 1.25), Vector3(0, 1.2, 0), iron)
	part(kettle, "cyl", Vector3(1.45, 0.2, 1.45), Vector3(0, 1.7, 0), rim)
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		part(kettle, "cyl", Vector3(0.1, 0.6, 0.16), Vector3(cos(a) * 0.9, 0.25, sin(a) * 0.9), rim)
	liquid_mat = StandardMaterial3D.new()
	liquid_mat.emission_enabled = true
	liquid = part(kettle, "cyl", Vector3(1.22, 0.1, 1.22), Vector3(0, 1.79, 0), liquid_mat)
	for i in 7:
		bubbles.append(part(kettle, "ball", Vector3(0.36, 0.36, 0.36), Vector3.ZERO, liquid_mat))
	for i in 8:
		var a := i * TAU / 8.0
		fire.append(part(kettle, "cyl", Vector3(0.2, 0.8, 0.0), Vector3(cos(a) * 1.05, 0.3, sin(a) * 1.05), mat(Color(1.0, 0.45, 0.1), 1.6)))
	for i in 6: # Risse, erscheinen mit sinkendem Leben
		var a := i * 0.75 - 0.35
		var c := part(kettle, "box", Vector3(0.09, 0.75, 0.06), Vector3(cos(a) * 1.29, 1.15 + 0.12 * (i % 2), sin(a) * 1.29), mat(Color(1.0, 0.12, 0.08), 3.0), Vector3(0, 90 - rad_to_deg(a), 25 if i % 2 else -30))
		c.visible = false
		cracks.append(c)
	kettle_light.position = Vector3(0, 3.6, 0)
	kettle_light.omni_range = 13.0
	kettle.add_child(kettle_light)

func _build_summoner() -> Node3D:
	var n := Node3D.new()
	var robe := mat(Color(0.32, 0.24, 0.62))
	part(n, "cyl", Vector3(0.5, 1.2, 0.2), Vector3(0, 0.6, 0), robe)
	part(n, "ball", Vector3(0.52, 0.52, 0.52), Vector3(0, 1.4, 0), mat(Color(0.95, 0.78, 0.62)))
	part(n, "ball", Vector3(0.6, 0.45, 0.6), Vector3(0, 1.53, -0.06), mat(Color(0.9, 0.9, 1.0))) # weiße Haare, kein Hut
	part(n, "cyl", Vector3(0.05, 1.9, 0.05), Vector3(0.6, 0.95, 0.1), mat(Color(0.45, 0.3, 0.2)))
	part(n, "ball", Vector3(0.32, 0.32, 0.32), Vector3(0.6, 2.0, 0.1), mat(Color(0.6, 0.4, 1.0), 1.8))
	n.position = Vector3(-2.0, 0, -2.0)
	n.rotation_degrees.y = 35
	return n

func _eyes(p: Node3D, y: float, z: float, w: float, c: Color, s := 0.13) -> void:
	for x: float in [-w, w]:
		part(p, "ball", Vector3(s, s, s), Vector3(x, y, z), mat(c, 1.5))

func _build_unit(u: Sim.Unit, enemy: bool) -> Node3D:
	var root := Node3D.new()
	var b := Node3D.new() # Körper, wird für Hüpfen und Schlagen bewegt
	root.add_child(b)
	if enemy:
		var red := mat(Color(0.85, 0.22, 0.2))
		var dark := mat(Color(0.5, 0.1, 0.14))
		match u.kind:
			Sim.SCHLAEGER:
				part(b, "cyl", Vector3(0.42, 0.75, 0.3), Vector3(0, 0.45, 0), red)
				part(b, "ball", Vector3(0.62, 0.55, 0.62), Vector3(0, 0.95, 0), red)
				part(b, "cyl", Vector3(0.1, 0.35, 0.0), Vector3(-0.24, 1.25, 0), dark, Vector3(0, 0, 20))
				part(b, "cyl", Vector3(0.1, 0.35, 0.0), Vector3(0.24, 1.25, 0), dark, Vector3(0, 0, -20))
				_eyes(b, 1.0, 0.28, 0.13, Color(1, 0.95, 0.5))
			Sim.WERFER:
				var o := mat(Color(1.0, 0.5, 0.12))
				part(b, "cyl", Vector3(0.28, 1.0, 0.22), Vector3(0, 0.55, 0), o)
				part(b, "ball", Vector3(0.5, 0.5, 0.5), Vector3(0, 1.2, 0), o)
				part(b, "box", Vector3(0.14, 0.7, 0.14), Vector3(0.36, 1.15, 0), dark, Vector3(0, 0, -20))
				part(b, "ball", Vector3(0.42, 0.42, 0.42), Vector3(0.5, 1.6, 0), mat(Color(1.0, 0.75, 0.2), 1.0))
				_eyes(b, 1.25, 0.23, 0.1, Color(1, 1, 0.8))
			Sim.KOLOSS:
				part(b, "box", Vector3(1.35, 1.2, 1.0), Vector3(0, 0.95, 0), dark)
				part(b, "box", Vector3(0.7, 0.5, 0.7), Vector3(0, 1.75, 0.1), red)
				part(b, "box", Vector3(0.42, 1.1, 0.5), Vector3(-0.92, 0.8, 0.1), red)
				part(b, "box", Vector3(0.42, 1.1, 0.5), Vector3(0.92, 0.8, 0.1), red)
				_eyes(b, 1.8, 0.45, 0.17, Color(1, 0.9, 0.4), 0.16)
			Sim.BOSS: # Der Umrührer mit seinem Kochlöffel
				var skin := mat(Color(0.7, 0.13, 0.2))
				part(b, "cyl", Vector3(1.5, 2.6, 1.1), Vector3(0, 1.4, 0), skin)
				part(b, "cyl", Vector3(1.53, 1.5, 1.32), Vector3(0, 1.0, 0.05), mat(Color(0.92, 0.85, 0.8)))
				part(b, "ball", Vector3(1.7, 1.5, 1.7), Vector3(0, 3.2, 0), skin)
				part(b, "cyl", Vector3(0.3, 1.0, 0.0), Vector3(-0.7, 4.0, 0), dark, Vector3(0, 0, 25))
				part(b, "cyl", Vector3(0.3, 1.0, 0.0), Vector3(0.7, 4.0, 0), dark, Vector3(0, 0, -25))
				_eyes(b, 3.35, 0.72, 0.34, Color(1, 0.9, 0.3), 0.3)
				var wood := mat(Color(0.65, 0.42, 0.2))
				part(b, "cyl", Vector3(0.14, 4.2, 0.14), Vector3(1.7, 2.6, 0.7), wood, Vector3(25, 0, -8))
				part(b, "ball", Vector3(1.2, 0.5, 1.2), Vector3(1.98, 4.7, 1.65), wood, Vector3(60, 0, 0))
	else:
		match u.kind:
			Sim.SKELETT:
				var bone := mat(Color(0.93, 0.93, 0.86), 0.12)
				part(b, "box", Vector3(0.42, 0.5, 0.24), Vector3(0, 0.75, 0), bone)
				part(b, "box", Vector3(0.13, 0.5, 0.13), Vector3(-0.14, 0.25, 0), bone)
				part(b, "box", Vector3(0.13, 0.5, 0.13), Vector3(0.14, 0.25, 0), bone)
				part(b, "ball", Vector3(0.52, 0.5, 0.52), Vector3(0, 1.25, 0), bone)
				part(b, "box", Vector3(0.09, 0.95, 0.09), Vector3(0.42, 0.95, 0.25), mat(Color(0.4, 0.8, 1.0), 0.8), Vector3(35, 0, 0))
			Sim.SCHLEIM:
				var g := mat(Color(0.25, 0.85, 0.3), 0.25)
				part(b, "ball", Vector3(1.0, 0.85, 1.0), Vector3(0, 0.4, 0), g)
				part(b, "cyl", Vector3(0.05, 0.35, 0.05), Vector3(0, 0.95, 0), mat(Color(0.3, 0.25, 0.2)))
				part(b, "ball", Vector3(0.18, 0.18, 0.18), Vector3(0, 1.15, 0), mat(Color(1.0, 0.8, 0.2), 2.5))
			Sim.IRRLICHT:
				part(b, "ball", Vector3(0.5, 0.5, 0.5), Vector3(0, 1.9, 0), mat(Color(0.4, 0.85, 1.0), 1.6))
				part(b, "cyl", Vector3(0.0, 0.8, 0.22), Vector3(0, 1.45, 0), mat(Color(0.3, 0.6, 1.0), 0.8))
		if u.kind != Sim.IRRLICHT:
			_eyes(b, 1.28 if u.kind == Sim.SKELETT else 0.5, 0.24 if u.kind == Sim.SKELETT else 0.44, 0.12 if u.kind == Sim.SKELETT else 0.17, Color(0.3, 0.9, 1.0) if u.kind == Sim.SKELETT else Color(1, 1, 1))
		# Ausgerastet: goldener Ring am Boden
		var aura := part(root, "ring", Vector3(0.62, 0, 0.74), Vector3(0, 0.05, 0), mat(Color(1.0, 0.7, 0.12), 0.9))
		aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		aura.name = "Aura"
		aura.visible = false
	root.set_meta("hop", 0.0)
	root.set_meta("swing", 0.0)
	root.set_meta("flash", 0.0)
	return root

# ---------------------------------------------------------------- Ablauf

func start(s: Sim) -> void:
	sim = s
	for c in unit_root.get_children():
		c.queue_free()
	for c in fx_root.get_children():
		c.queue_free()
	nodes.clear()
	shown_scale = 1.0

static func v3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)

## alpha: Anteil zwischen den letzten zwei Simulationsschritten; moving: läuft das Spiel gerade?
func draw(delta: float, alpha: float, moving: bool) -> void:
	if sim == null:
		return
	t += delta
	var alive := {}
	for u in sim.troops:
		alive[u.id] = true
		_place(u, false, delta, alpha, moving)
	for e in sim.enemies:
		alive[e.id] = true
		_place(e, true, delta, alpha, moving)
	for id: int in nodes.keys():
		if not alive.has(id):
			nodes[id].queue_free()
			nodes.erase(id)
	_draw_kettle(delta)
	shake = maxf(0.0, shake - delta * 1.6)
	cam.h_offset = sin(t * 47.0) * shake * 0.35
	cam.v_offset = cos(t * 39.0) * shake * 0.35

func _place(u: Sim.Unit, enemy: bool, delta: float, alpha: float, moving: bool) -> void:
	var n: Node3D = nodes.get(u.id)
	if n == null:
		n = _build_unit(u, enemy)
		unit_root.add_child(n)
		nodes[u.id] = n
		n.scale = Vector3.ONE * 0.1
	if not enemy and u.dead > 0.0:
		n.visible = false
		n.scale = Vector3.ONE * 0.1
		return
	n.visible = true
	var body: Node3D = n.get_child(0)
	var goal := 1.0
	if not enemy:
		goal = 1.15 + 0.1 * (sim.level[u.kind] - 1)
		n.get_node("Aura").visible = sim.raging(u.kind)
	elif u.kind == Sim.BOSS:
		goal = 1.25
	n.scale = n.scale.lerp(Vector3.ONE * goal, minf(1.0, delta * 9.0))
	var was := n.position
	var p := v3(u.prev.lerp(u.pos, alpha))
	n.position = p
	var dir := p - was
	var look: Vector3 = Vector3.ZERO
	if dir.length() > 0.004:
		look = dir
	elif enemy:
		look = -p
	elif u.target != null and not u.target.gone:
		look = v3(u.target.pos) - p
	if look.length_squared() > 0.0001:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(look.x, look.z), minf(1.0, delta * 10.0 * sqrt(pace)))
	var hop: float = n.get_meta("hop")
	if moving and dir.length() > 0.004:
		hop += delta * sqrt(pace) * (9.0 if u.kind < Sim.KOLOSS else 5.0)
		n.set_meta("hop", hop)
	var amp := 0.2 if u.kind < Sim.KOLOSS else 0.1
	body.position.y = absf(sin(hop)) * amp
	if not enemy and u.kind == Sim.IRRLICHT:
		body.position.y = sin(t * 2.5 + u.id) * 0.2
	if not enemy and u.kind == Sim.SCHLEIM:
		var q := sin(hop) * 0.15
		body.scale = Vector3(1.0 - q, 1.0 + q, 1.0 - q)
	var sw: float = n.get_meta("swing")
	if sw > 0.0:
		sw = maxf(0.0, sw - delta * sqrt(pace) * (4.0 if u.kind != Sim.BOSS or not enemy else 1.6))
		n.set_meta("swing", sw)
	body.rotation.x = sin(sw * PI) * 0.6
	body.position.z = sin(sw * PI) * 0.3
	var fl: float = n.get_meta("flash")
	if fl > 0.0:
		fl -= delta
		n.set_meta("flash", fl)
		if fl <= 0.0:
			_overlay(body, null)

func _overlay(body: Node3D, m: Material) -> void:
	for c in body.get_children():
		(c as MeshInstance3D).material_overlay = m

func _draw_kettle(delta: float) -> void:
	var s := sim.stage()
	shown_scale = lerpf(shown_scale, STAGE_SCALE[s], minf(1.0, delta * 4.0))
	kettle_kick = maxf(0.0, kettle_kick - delta * 6.0)
	var wob := sin(t * (2.0 + s * 3.0)) * 0.012 * (s + 1)
	kettle.scale = Vector3(1.0 + wob + kettle_kick * 0.06, 1.0 - wob - kettle_kick * 0.08, 1.0 + wob + kettle_kick * 0.06) * shown_scale
	var c := liquid_mat.albedo_color.lerp(STAGE_COLOR[s], minf(1.0, delta * 4.0))
	liquid_mat.albedo_color = c
	liquid_mat.emission = c
	liquid_mat.emission_energy_multiplier = 0.15 + 0.12 * s
	var life := sim.hp / Sim.K_HP
	var danger := clampf((0.45 - life) / 0.3, 0.0, 1.0)
	kettle_light.light_color = c.lerp(Color(1, 0.1, 0.05), danger)
	kettle_light.light_energy = 0.5 + 0.5 * s + danger * (1.6 + sin(t * 7.0))
	for i in cracks.size():
		cracks[i].visible = life < 0.85 - i * 0.13
	for i in bubbles.size():
		var ph := fmod(t * (0.35 + 0.3 * s) + i * 0.37, 1.0)
		var a := i * 2.4
		bubbles[i].position = Vector3(cos(a) * 0.75, 1.75 + ph * (0.25 + 0.35 * s), sin(a) * 0.75)
		bubbles[i].scale = Vector3.ONE * sin(ph * PI) * (0.6 + 0.35 * s)
	for i in fire.size():
		fire[i].scale = Vector3.ONE * (0.55 + 0.3 * s + 0.2 * sin(t * 9.0 + i * 1.7))
	summoner.position.y = absf(sin(t * 1.6)) * 0.07
	summoner.position.x = -1.3 - 1.25 * shown_scale
	summoner.position.z = -0.9 - 1.0 * shown_scale

# ---------------------------------------------------------------- Effekte

func play(ev: Dictionary) -> void:
	match ev.e:
		"shot":
			var from := v3(ev.from, 1.9 * shown_scale if ev.src == Sim.SRC_KESSEL else (1.9 if ev.src == Sim.SRC_IRRLICHT else 0.6))
			if ev.src == Sim.SRC_KESSEL:
				kettle_kick = 1.0
			if ev.src == Sim.SRC_IRRLICHT:
				_bolt(from, v3(ev.to, 0.8))
			else:
				var big := 0.3 + (0.08 * sim.stage() if ev.src == Sim.SRC_KESSEL else 0.15)
				var c: Color = STAGE_COLOR[maxi(1, sim.stage())] if ev.src == Sim.SRC_KESSEL else SRC_COLOR[ev.src]
				_fly(from, v3(ev.to, 0.7), c, big, ev.t, 1.2)
		"throw":
			_fly(v3(ev.from, 1.8), Vector3(0, 1.5, 0), Color(1.0, 0.7, 0.2), 0.32, 0.5, 2.5)
		"swing":
			if nodes.has(ev.id):
				nodes[ev.id].set_meta("swing", 1.0)
		"hurt":
			if nodes.has(ev.id):
				nodes[ev.id].set_meta("flash", 0.08)
				_overlay(nodes[ev.id].get_child(0), flash_mat)
		"die":
			var c := Color(1.0, 0.5, 0.12) if ev.kind == Sim.WERFER else Color(0.85, 0.22, 0.2)
			var big := 1.0 if ev.kind < Sim.KOLOSS else (1.8 if ev.kind == Sim.KOLOSS else 4.0)
			_shards(v3(ev.pos, 0.6), c, 4 if ev.kind < Sim.KOLOSS else 9, big)
			if ev.kind != Sim.BOSS:
				_fly(v3(ev.pos, 0.6), Vector3(0, 1.9, 0), Color(0.5, 1.0, 0.75), 0.2 + 0.03 * ev.gain, 0.8, 3.0)
			if ev.kind >= Sim.KOLOSS:
				shake = maxf(shake, 0.4)
		"blast":
			var c: Color = SRC_COLOR[ev.src]
			_ring(v3(ev.pos, 0.15), ev.r, c)
			if ev.src == Sim.SRC_SCHLEIM:
				_shards(v3(ev.pos, 0.5), c, 6, 1.0)
				shake = maxf(shake, 0.12)
			else:
				_shards(v3(ev.pos, 0.6), Color(0.93, 0.93, 0.86), 6, 0.8)
		"kettle":
			if ev.dmg > 20.0:
				shake = maxf(shake, 0.25 if ev.kind != Sim.BOSS else 0.9)

## Effekte laufen im Tempo des Spiels mit.
func _tween(m: Node) -> Tween:
	return m.create_tween().set_speed_scale(pace)

func _fx(kind: String, size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	if fx_root.get_child_count() >= MAX_FX:
		return null
	var mi := part(fx_root, kind, size, pos, m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _fly(from: Vector3, to: Vector3, c: Color, size: float, dur: float, arc: float) -> void:
	var m := _fx("ball", Vector3.ONE, from, mat(c, 1.8))
	if m == null:
		return
	m.scale = Vector3.ONE * size
	var tw := _tween(m)
	tw.tween_method(func(k: float) -> void: m.position = from.lerp(to, k) + Vector3(0, sin(k * PI) * arc, 0), 0.0, 1.0, dur)
	tw.tween_callback(m.queue_free)

func _bolt(from: Vector3, to: Vector3) -> void:
	var m := _fx("box", Vector3.ONE, (from + to) * 0.5, mat(Color(0.45, 0.85, 1.0), 2.5))
	if m == null or from.distance_to(to) < 0.1:
		return
	m.look_at_from_position((from + to) * 0.5, to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
	var l := from.distance_to(to)
	m.scale = Vector3(0.1, 0.1, l)
	var tw := _tween(m)
	tw.tween_property(m, "scale", Vector3(0.01, 0.01, l), 0.22)
	tw.tween_callback(m.queue_free)

func _ring(pos: Vector3, r: float, c: Color) -> void:
	var m := _fx("ball", Vector3.ONE, pos, null)
	if m == null:
		return
	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(c, 0.6)
	m.material_override = sm
	m.scale = Vector3(0.3, 0.2, 0.3)
	var tw := _tween(m).set_parallel()
	tw.tween_property(m, "scale", Vector3(r * 2.0, 0.9, r * 2.0), 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(sm, "albedo_color:a", 0.0, 0.38)
	tw.chain().tween_callback(m.queue_free)

func _shards(pos: Vector3, c: Color, n: int, big: float) -> void:
	for i in n:
		var m := _fx("box", Vector3(0.22, 0.22, 0.22), pos, mat(c, 0.3))
		if m == null:
			return
		var a := randf() * TAU
		var to := pos + Vector3(cos(a), 0, sin(a)) * randf_range(0.7, 1.8) * big
		to.y = 0.1
		m.scale = Vector3.ONE * randf_range(0.7, 1.4) * sqrt(big)
		var h := randf_range(0.6, 1.6) * big
		var tw := _tween(m)
		tw.tween_method(func(k: float) -> void:
			m.position = pos.lerp(to, k) + Vector3(0, sin(k * PI) * h, 0)
			m.rotation = Vector3(k * 7.0, k * 5.0, 0), 0.0, 1.0, 0.5)
		tw.tween_property(m, "scale", Vector3.ONE * 0.01, 0.3)
		tw.tween_callback(m.queue_free)

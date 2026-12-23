class_name World
extends Node3D
## 3D-Darstellung aus einfachen Formen. Liest nur aus Sim.

const STAGE_COLOR: Array[Color] = [Color(0.25, 0.5, 0.35), Color(0.25, 0.85, 0.3), Color(1.0, 0.5, 0.1), Color(1.0, 0.82, 0.3)]
const STAGE_SCALE: Array[float] = [1.0, 1.18, 1.38, 1.6]
const SRC_COLOR: Array[Color] = [Color(0.6, 1.0, 0.5), Color(0.85, 0.7, 0.4), Color(0.45, 1.0, 0.35), Color(0.4, 0.85, 1.0), Color(0.75, 0.72, 0.68), Color(0.35, 0.42, 1.0), Color(0.15, 0.85, 0.78), Color(0.75, 0.45, 1.0), Color(1.0, 0.5, 0.2), Color(1.0, 0.85, 0.4), Color(1.0, 0.75, 0.2)]
const FORM_COLOR: Array[Color] = [Color(0.55, 0.95, 0.45), Color(0.95, 0.9, 0.35), Color(0.2, 0.62, 0.42), Color(1.0, 0.35, 0.85)] # Winzling, Spucker, Brocken, Kracher
const RARE_COLOR: Array[Color] = [Color(0.85, 0.85, 0.9), Color(0.4, 0.7, 1.0), Color(0.8, 0.45, 1.0), Color(1.0, 0.75, 0.2)]
const MAX_FX := 200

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
var rig := Node3D.new() # Kamera, Licht und Boden wandern mit dem Kessel
var kpos := Vector3.ZERO # Kessel im Bild, zwischen zwei Schritten geglättet
var legs: Array[Node3D] = []
var walk := 0.0
var props := {} # Sorte -> MultiMesh der Landschaft
var prop_cell := Vector2i(99999, 0)
var swarm: Array[MultiMesh] = []
var swarm_eyes: Array[MultiMesh] = []
var cloud_mm: MultiMesh
var flame_mm: MultiMesh
var faces := {} # Diener -> Blickrichtung
var sites := {} # Friedhöfe und Lagerfeuer
var tints := {} # id -> aktuelle Einfärbung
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
	sun.directional_shadow_max_distance = 75.0
	add_child(sun)
	add_child(rig)
	cam.fov = 40.5
	cam.position = Vector3(0, 38, 28)
	rig.add_child(cam)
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
	_build_swarm()

# ---------------------------------------------------------------- Bausteine

static func kind_color(k: int) -> Color:
	return SRC_COLOR[k + 1] if k < Sim.KINDS else SRC_COLOR[Sim.SRC_MIX]

func mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	return Figures.mat(c, glow)

func part(p: Node3D, kind: String, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	return Figures.part(p, kind, size, pos, m, rot)

func _multi(m: Mesh, mt: Material, n: int, colors: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = m
	mm.instance_count = n
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mt
	mi.custom_aabb = AABB(Vector3(-5000, -5, -5000), Vector3(10000, 20, 10000))
	add_child(mi)
	return mm

func _color_mat(glow: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.85
	if glow:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func _build_swarm() -> void:
	for f in 4:
		swarm.append(_multi(Figures.blubb(f), _color_mat(false), Sim.MAX_MINIONS, true))
		swarm_eyes.append(_multi(Figures.blubb_eyes(f), _color_mat(true), Sim.MAX_MINIONS, true))
	cloud_mm = _multi(Figures.shape("cyl", Vector3(1, 0.04, 1)), Figures.field(), 12, false)
	flame_mm = _multi(Figures.shape("cyl", Vector3(0.24, 1.0, 0.0)), mat(Color(1.0, 0.2, 0.04), 0.9), 160, false)

## Landschaft: Flecken, Steine, Gras und tote Bäume. Ort und Größe hängen nur vom Feld ab.
func _ground() -> void:
	part(rig, "cyl", Vector3(90, 0.2, 90), Vector3(0, -0.14, 0), mat(Color(0.17, 0.14, 0.25)))
	props["fleck"] = _multi(Figures.shape("cyl", Vector3(1, 0.02, 1)), _color_mat(false), 360, true)
	props["stein"] = _multi(Figures.shape("box", Vector3(1, 0.8, 1)), _color_mat(false), 360, true)
	props["gras"] = _multi(Figures.shape("cyl", Vector3(0.12, 0.9, 0.0)), _color_mat(false), 1000, true)
	props["stamm"] = _multi(Figures.shape("cyl", Vector3(0.3, 3.2, 0.1)), _color_mat(false), 120, true)

func _scenery(p: Vector2) -> void:
	const SIZE := 6.0
	var c := Vector2i(int(floorf(p.x / SIZE)), int(floorf(p.y / SIZE)))
	if c == prop_cell:
		return
	prop_cell = c
	var n := {"fleck": 0, "stein": 0, "gras": 0, "stamm": 0}
	var put := func(kind: String, pos: Vector3, sc: Vector3, rot: Vector3, col: Color) -> void:
		var mm: MultiMesh = props[kind]
		if n[kind] < mm.instance_count:
			mm.set_instance_transform(n[kind], Transform3D(Basis.from_euler(rot).scaled_local(sc), pos))
			mm.set_instance_color(n[kind], col)
			n[kind] += 1
	var r := RandomNumberGenerator.new()
	for x in range(c.x - 7, c.x + 8):
		for y in range(c.y - 6, c.y + 6):
			r.seed = hash(Vector2i(x, y))
			var at := func() -> Vector3: return Vector3((x + r.randf()) * SIZE, 0, (y + r.randf()) * SIZE)
			var hue := 0.5 + 0.5 * sin(x * 0.23) # die Gegend wechselt langsam ihre Farbe
			var floor_c := Color(0.19, 0.155, 0.28).lerp(Color(0.145, 0.175, 0.265), hue)
			var s := r.randf_range(1.6, 4.2)
			put.call("fleck", at.call() + Vector3(0, -0.035 + r.randf() * 0.015, 0), Vector3(s, 1, s * 0.7), Vector3.ZERO, floor_c)
			for i in r.randi_range(0, 2):
				var q := r.randf_range(0.2, 0.75)
				put.call("stein", at.call() + Vector3(0, q * 0.2, 0), Vector3.ONE * q, Vector3(r.randf(), r.randf() * TAU, 0), Color(0.3, 0.26, 0.42))
			if r.randf() < 0.55:
				var g: Vector3 = at.call()
				var gc := Color(0.32, 0.25, 0.5).lerp(Color(0.2, 0.42, 0.42), hue)
				for i in 5:
					put.call("gras", g + Vector3(r.randf_range(-0.5, 0.5), 0.3, r.randf_range(-0.5, 0.5)), Vector3.ONE * r.randf_range(0.6, 1.1), Vector3(r.randf_range(-0.3, 0.3), 0, r.randf_range(-0.4, 0.4)), gc)
			if r.randf() < 0.13:
				var w: Vector3 = at.call()
				var tc := Color(0.2, 0.15, 0.25)
				put.call("stamm", w + Vector3(0, 1.5, 0), Vector3.ONE, Vector3(0, r.randf() * TAU, r.randf_range(-0.15, 0.15)), tc)
				put.call("stamm", w + Vector3(0.45, 2.3, 0), Vector3(0.5, 0.5, 0.5), Vector3(0, 0, -0.9), tc)
				put.call("stamm", w + Vector3(-0.4, 1.9, 0.1), Vector3(0.45, 0.4, 0.45), Vector3(0, 0, 0.9), tc)
	for k: String in n:
		(props[k] as MultiMesh).visible_instance_count = n[k]

func _build_kettle() -> void:
	add_child(kettle)
	var iron := mat(Color(0.16, 0.16, 0.22))
	var rim := mat(Color(0.3, 0.29, 0.4))
	part(kettle, "cyl", Vector3(0.85, 0.5, 1.3), Vector3(0, 0.55, 0), iron)
	part(kettle, "cyl", Vector3(1.3, 0.9, 1.25), Vector3(0, 1.2, 0), iron)
	part(kettle, "cyl", Vector3(1.45, 0.2, 1.45), Vector3(0, 1.7, 0), rim)
	for i in 4: # vier Beine, auf denen er läuft
		var a := i * TAU / 4.0 + TAU / 8.0
		var leg := Node3D.new()
		leg.position = Vector3(cos(a) * 0.95, 0.55, sin(a) * 0.95)
		kettle.add_child(leg)
		part(leg, "cyl", Vector3(0.14, 1.0, 0.22), Vector3(cos(a) * 0.12, -0.35, sin(a) * 0.12), rim)
		part(leg, "ball", Vector3(0.5, 0.3, 0.62), Vector3(cos(a) * 0.18, -0.85, sin(a) * 0.18), iron)
		legs.append(leg)
	liquid_mat = StandardMaterial3D.new()
	liquid_mat.emission_enabled = true
	liquid = part(kettle, "cyl", Vector3(1.22, 0.1, 1.22), Vector3(0, 1.79, 0), liquid_mat)
	for i in 7:
		bubbles.append(part(kettle, "ball", Vector3(0.36, 0.36, 0.36), Vector3.ZERO, liquid_mat))
	for i in 8:
		var a := i * TAU / 8.0
		fire.append(part(kettle, "cyl", Vector3(0.13, 0.5, 0.0), Vector3(cos(a) * 0.7, 0.35, sin(a) * 0.7), mat(Color(1.0, 0.45, 0.1), 1.6)))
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

func _build_unit(u: Sim.Unit, enemy: bool) -> Node3D:
	var root := Node3D.new()
	var b := Node3D.new() # Körper, wird für Hüpfen und Schlagen bewegt
	root.add_child(b)
	if enemy:
		Figures.enemy(b, u.kind, u.chest)
	else:
		Figures.troop(b, u.kind, u.look)
		var aura := part(root, "ring", Vector3(0.62, 0, 0.74), Vector3(0, 0.05, 0), mat(Color(1.0, 0.7, 0.12), 0.9))
		aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		aura.name = "Aura" # Anführer stehen auf einem Ring in ihrer Farbe, ausgerastet ist er golden und doppelt so groß
		aura.visible = u.kind != Sim.DIENER
		if u.kind == Sim.PILZ:
			var f := part(root, "cyl", Vector3(1, 0.04, 1), Vector3(0, 0.03, 0), Figures.field())
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			f.name = "Field"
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
	for k: Variant in sites:
		sites[k].queue_free()
	sites.clear()
	faces.clear()
	kpos = Vector3.ZERO
	rig.position = Vector3.ZERO
	tints.clear()
	shown_scale = 1.0

static func v3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)

## alpha: Anteil zwischen den letzten zwei Simulationsschritten; moving: läuft das Spiel gerade?
func draw(delta: float, alpha: float, moving: bool) -> void:
	if sim == null:
		return
	t += delta
	kpos = v3(sim.kp_prev.lerp(sim.kp, alpha))
	var ahead := v3(Vector2.from_angle(sim.heading)) * 2.5
	rig.position = rig.position.lerp(kpos + ahead, 1.0 if rig.position.distance_to(kpos) > 12.0 else minf(1.0, delta * 3.0))
	_scenery(Vector2(rig.position.x, rig.position.z))
	_draw_swarm(delta, alpha)
	_draw_sites()
	var alive := {}
	for u in sim.troops:
		alive[u.id] = true
		_place(u, false, delta, alpha, moving)
	for u in sim.minions:
		if u.kind == Sim.DIENER:
			alive[u.id] = true
			_place(u, false, delta, alpha, moving)
	for e in sim.enemies:
		alive[e.id] = true
		_place(e, true, delta, alpha, moving)
	for id: int in nodes.keys():
		if not alive.has(id):
			nodes[id].queue_free()
			nodes.erase(id)
			tints.erase(id)
	_draw_kettle(delta, moving)
	shake = maxf(0.0, shake - delta * 1.6)
	cam.h_offset = sin(t * 47.0) * shake * 0.35
	cam.v_offset = cos(t * 39.0) * shake * 0.35

## Die kleinen Diener aus dem Kessel: ein Netz, viele Kopien.
func _draw_swarm(delta: float, alpha: float) -> void:
	var n := [0, 0, 0, 0]
	var seen := {}
	for u in sim.minions:
		if u.kind != Sim.BLUBB:
			continue
		var p := v3(u.prev.lerp(u.pos, alpha))
		var d := u.pos - u.prev
		var face: float = faces.get(u.id, 0.0)
		if d.length_squared() > 0.0004:
			face = lerp_angle(face, atan2(d.x, d.y), minf(1.0, delta * 14.0))
		elif u.target != null and not u.target.gone:
			face = lerp_angle(face, atan2(u.target.pos.x - u.pos.x, u.target.pos.y - u.pos.y), minf(1.0, delta * 14.0))
		seen[u.id] = face
		var s := 1.0
		var sq := 1.0
		var spin := 0.0
		if u.air > 0.0:
			var k := 1.0 - (u.air - alpha * Sim.TICK) / u.air_t
			p.y = lerpf(1.9 * shown_scale, 0.0, k) + sin(clampf(k, 0.0, 1.0) * PI) * 3.0
			s = clampf(k * 3.0, 0.3, 1.0)
			spin = k * TAU
		else:
			var h := absf(sin(t * 11.0 + u.id * 1.3)) if d.length_squared() > 0.0004 else 0.0
			p.y = h * 0.28
			sq = 0.9 + 0.2 * h
			if u.cd > 0.55: # beißt gerade
				p += Vector3(sin(face), 0.15, cos(face)) * 0.3
			s = minf(1.0, u.ttl / 1.2 + 0.25)
		var b := Basis.from_euler(Vector3(spin, face, 0)).scaled_local(Vector3(s / sqrt(sq), s * sq, s / sqrt(sq)) * 0.98)
		var f := u.look
		var j: int = n[f]
		swarm[f].set_instance_transform(j, Transform3D(b, p))
		swarm_eyes[f].set_instance_transform(j, Transform3D(b, p))
		swarm[f].set_instance_color(j, FORM_COLOR[f] if u.lead == null else FORM_COLOR[f].lerp(kind_color(u.lead.kind).darkened(0.2), 0.35))
		swarm_eyes[f].set_instance_color(j, Color(1, 1, 0.9))
		n[f] += 1
	faces = seen
	for f in 4:
		swarm[f].visible_instance_count = n[f]
		swarm_eyes[f].visible_instance_count = n[f]
	var c := 0
	for cl in sim.clouds:
		if c < cloud_mm.instance_count:
			var q := cl.r * minf(1.0, cl.ttl * 0.7) * (1.0 + 0.04 * sin(t * 3.0 + cl.id))
			cloud_mm.set_instance_transform(c, Transform3D(Basis.from_scale(Vector3(q, 1.0, q)), v3(cl.pos, 0.05)))
			c += 1
	cloud_mm.visible_instance_count = c
	var k_fl := 0
	for f in sim.flames:
		if k_fl < flame_mm.instance_count:
			var q := minf(1.0, f.ttl * 0.5) * (0.85 + 0.3 * sin(t * 12.0 + f.id))
			flame_mm.set_instance_transform(k_fl, Transform3D(Basis.from_scale(Vector3(1.0, q, 1.0)), v3(f.pos, 0.5 * q)))
			k_fl += 1
	flame_mm.visible_instance_count = k_fl

func _draw_sites() -> void:
	for g in sim.graves:
		if not sites.has(g.id):
			var n := Node3D.new()
			add_child(n)
			n.position = v3(g.pos)
			Figures.grave(n)
			sites[g.id] = n
	for k: Variant in sites.keys():
		if (sites[k] as Node3D).position.distance_to(kpos) > 52.0:
			sites[k].queue_free()
			sites.erase(k)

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
	var goal := 0.85
	if not enemy:
		if u.kind != Sim.DIENER:
			goal = 1.25 + 0.08 * (sim.level[u.kind] - 1)
			var aura: MeshInstance3D = n.get_node("Aura")
			aura.material_override = mat(Color(1.0, 0.7, 0.12), 0.9) if sim.raging(u.kind) else mat(kind_color(u.kind), 0.35)
			aura.scale = Vector3.ONE * ((1.5 + 0.12 * sin(t * 5.0)) if sim.raging(u.kind) else 1.0)
			aura.visible = u.air <= 0.0
		if u.kind == Sim.PILZ:
			var f: Node3D = n.get_node("Field")
			var r := u.home / n.scale.x
			f.scale = Vector3(r, 1.0, r)
			f.visible = u.air <= 0.0 and n.scale.x > 0.7
	elif u.kind == Sim.BOSS:
		goal = 1.25
	elif u.kind == Sim.DECKEL:
		goal = 1.0 if u.look != 1 else shown_scale
	elif u.kind == Sim.SCHLEMMER:
		goal = 1.0 + minf(0.7, 0.07 * u.look)
	elif u.chest:
		goal = 1.35
	n.scale = n.scale.lerp(Vector3.ONE * goal, minf(1.0, delta * 9.0))
	var was := n.position
	var p := v3(u.prev.lerp(u.pos, alpha))
	n.position = p
	var body_y := 0.0
	if u.air > 0.0: # Sprung im Bogen
		var k := clampf(1.0 - (u.air - alpha * Sim.TICK) / u.air_t, 0.0, 1.0)
		body_y = sin(k * PI) * 5.0
	elif u.emerge > 0.0: # steigt aus dem Boden
		body_y = -2.2 * clampf(u.emerge / 0.9, 0.0, 1.0)
	var dir := p - was
	var look: Vector3 = Vector3.ZERO
	if dir.length() > 0.004:
		look = dir
	elif enemy:
		look = kpos - p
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
	if not enemy and Sim.FLYING[u.kind]:
		body.position.y = sin(t * 2.5 + u.id) * 0.2
	body.position.y += body_y
	if enemy and u.kind == Sim.DECKEL:
		body.rotation.z = 0.0
		if u.look == 1 and u.air <= 0.0: # sitzt oben auf dem Kessel und wackelt
			body.position.y = kettle.position.y / n.scale.x + 1.3 + 0.12 * absf(sin(t * 7.0))
			body.rotation.z = 0.08 * sin(t * 7.0)
		elif u.look == 2 and u.air <= 0.0: # liegt benommen auf dem Rücken
			body.position.y = 1.5
			body.rotation.z = PI + 0.12 * sin(t * 5.0)
	if not enemy and u.kind == Sim.KRAEHEN: # drei Vögel kreisen und flattern
		for i in 3:
			var bird: Node3D = body.get_child(i)
			var a := t * 3.0 + i * TAU / 3.0 + u.id
			bird.position = Vector3(cos(a) * 0.55, 1.5 + 0.2 * sin(t * 5.0 + i), sin(a) * 0.55)
			bird.rotation.y = -a
			(bird.get_child(1) as Node3D).rotation.z = sin(t * 16.0 + i) * 0.7
			(bird.get_child(2) as Node3D).rotation.z = -sin(t * 16.0 + i) * 0.7
	if not enemy and u.kind == Sim.SCHLEIM:
		var q := sin(hop) * 0.15
		body.scale = Vector3(1.0 - q, 1.0 + q, 1.0 - q)
	var sw: float = n.get_meta("swing")
	if sw > 0.0:
		sw = maxf(0.0, sw - delta * sqrt(pace) * (4.0 if not (enemy and Sim.is_boss(u.kind)) else 1.6))
		n.set_meta("swing", sw)
	body.rotation.x = sin(sw * PI) * 0.6
	body.position.z = sin(sw * PI) * 0.3
	var fl: float = n.get_meta("flash")
	if fl > 0.0:
		fl -= delta
		n.set_meta("flash", fl)
	if fl <= 0.0: # Zustand sichtbar machen: brennt, vergiftet, gebremst
		var want: Material = null
		if enemy:
			if u.burn_t > 0.0:
				want = Figures.tint(Color(1.0, 0.65, 0.1, 0.45))
			elif u.poison_t > 0.0:
				want = Figures.tint(Color(0.7, 0.25, 1.0, 0.4))
			elif u.slow_t > 0.0:
				want = Figures.tint(Color(0.6, 0.85, 1.0, 0.4))
		if tints.get(u.id) != want or n.has_meta("flashed"):
			tints[u.id] = want
			n.remove_meta("flashed")
			_overlay(body, want)

func _overlay(body: Node3D, m: Material) -> void:
	for c: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		c.material_overlay = m

func _draw_kettle(delta: float, moving: bool) -> void:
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
	if moving:
		walk += delta * pace * (2.4 * sim.pace_now + 0.25)
	kettle.position = kpos + Vector3(0, 0.45 + 0.1 * absf(sin(walk)), 0)
	kettle.rotation = Vector3(0.05 * sin(walk), 0, 0.06 * cos(walk))
	for i in legs.size(): # gegenüberliegende Beine heben sich zusammen
		var ph := walk + (0.0 if i % 2 else PI)
		var f := Vector3(cos(sim.heading), 0, sin(sim.heading))
		legs[i].rotation = Vector3(f.z, 0, -f.x) * -0.55 * cos(ph)
		legs[i].scale.y = 1.0 - 0.3 * maxf(0.0, sin(ph))
	var back := kpos + v3(Vector2.from_angle(sim.heading + PI - 0.5)) * (2.0 + 1.0 * shown_scale)
	summoner.position = back + Vector3(0, absf(sin(walk * 1.5)) * 0.18, 0)
	summoner.rotation.y = lerp_angle(summoner.rotation.y, PI * 0.5 - sim.heading, minf(1.0, delta * 3.0))

# ---------------------------------------------------------------- Effekte

func play(ev: Dictionary) -> void:
	match ev.e:
		"shot":
			var from := v3(ev.from, 1.9 if ev.src == Sim.SRC_IRRLICHT else 0.6)
			if ev.src == Sim.SRC_IRRLICHT:
				_bolt(from, v3(ev.to, 0.8))
			elif ev.src == Sim.SRC_MIX:
				_bolt(v3(ev.from, 2.6), v3(ev.to, 0.6))
			else:
				var big := 0.45
				var c := SRC_COLOR[ev.src] if ev.src != Sim.SRC_KESSEL else FORM_COLOR[1]
				if ev.src == Sim.SRC_KESSEL:
					big = 0.25
				_fly(from, v3(ev.to, 0.7), c, big, ev.t, 1.2)
		"throw":
			_fly(v3(ev.from, 1.8), v3(ev.to, 1.5), Color(1.0, 0.7, 0.2), 0.32, 0.5, 2.5)
		"swing":
			if nodes.has(ev.id):
				nodes[ev.id].set_meta("swing", 1.0)
		"hurt":
			if nodes.has(ev.id):
				nodes[ev.id].set_meta("flash", 0.08)
				nodes[ev.id].set_meta("flashed", true)
				_overlay(nodes[ev.id].get_child(0), flash_mat)
		"die":
			var c := Color(1.0, 0.5, 0.12) if ev.kind == Sim.WERFER else Color(0.85, 0.22, 0.2)
			var big := 1.0 if ev.kind < Sim.KOLOSS else (1.8 if ev.kind == Sim.KOLOSS or ev.kind == Sim.NEST else 4.0)
			_shards(v3(ev.pos, 0.6), c, 4 if ev.kind < Sim.KOLOSS else 9, big)
			if not Sim.is_boss(ev.kind):
				_fly(v3(ev.pos, 0.6), Vector3.INF, Color(0.5, 1.0, 0.75), 0.2 + 0.03 * ev.gain, 0.8, 3.0)
			if ev.kind >= Sim.KOLOSS:
				shake = maxf(shake, 0.4)
		"blast":
			var c: Color = SRC_COLOR[ev.src]
			_ring(v3(ev.pos, 0.15), ev.r, c)
			if ev.src in [Sim.SRC_SCHLEIM, Sim.SRC_GOLEM, Sim.SRC_FEUER, Sim.SRC_FUND]:
				_shards(v3(ev.pos, 0.5), c, 6, 1.0)
				shake = maxf(shake, 0.12)
			else:
				_shards(v3(ev.pos, 0.6), Color(0.93, 0.93, 0.86), 6, 0.8)
		"chest":
			var gold := Color(1.0, 0.8, 0.25)
			_shards(v3(ev.pos, 0.8), gold, 10, 1.6)
			_ring(v3(ev.pos, 0.2), 3.0 + ev.rare, RARE_COLOR[ev.rare])
			shake = maxf(shake, 0.15 + 0.15 * ev.rare)
		"spit":
			kettle_kick = 1.0
			_ring(kpos + Vector3(0, 2.3 * shown_scale, 0), 1.6, STAGE_COLOR[maxi(1, sim.stage())])
		"hero": # neuer Anführer: Lichtsäule, Stoßwelle, Beben
			var c := kind_color(ev.kind)
			_pillar(v3(ev.pos), c, 1.5, 9.0, 1.9)
			_ring(v3(ev.pos, 0.2), 5.0, c)
			_shards(v3(ev.pos, 0.6), c, 10, 1.8)
			kettle_kick = 2.0
			shake = maxf(shake, 0.5)
		"rise":
			_pillar(v3(ev.pos), kind_color(ev.kind), 0.5, 4.0, 1.1)
		"raise":
			_pillar(v3(ev.pos), Color(0.4, 0.75, 1.0), 0.45, 3.5, 1.1)
		"grave":
			_ring(v3(ev.pos, 0.2), 6.0, Color(0.35, 1.0, 0.75))
			_pillar(v3(ev.pos), Color(0.35, 1.0, 0.75), 3.2, 3.0, 2.0)
			shake = maxf(shake, 0.35)
		"emerge":
			_shards(v3(ev.pos, 0.1), Color(0.3, 0.22, 0.32), 3 if ev.kind < Sim.KOLOSS else 8, 0.7 if ev.kind < Sim.KOLOSS else 1.6)
		"pop":
			_shards(v3(ev.pos, 0.3), STAGE_COLOR[sim.stage()] if ev.kind == Sim.BLUBB else Color(0.5, 0.75, 1.0), 2, 0.6)
		"fuse": # Mischung: großes goldenes Schauspiel
			_ring(kpos + Vector3(0, 0.4, 0), 11.0, Color(1.0, 0.8, 0.25))
			_pillar(kpos, Color(1.0, 0.8, 0.25), 3.0, 14.0, 3.0)
			_shards(kpos + Vector3(0, 2, 0), Color(1.0, 0.8, 0.25), 18, 3.0)
			shake = 1.2
		"stir":
			for i in 3:
				var a := randf() * TAU
				_fly(kpos + Vector3(0, 2.4, 0), kpos + Vector3(cos(a), 0, sin(a)) * 3.5, STAGE_COLOR[maxi(1, sim.stage())], 0.4, 0.8, 2.5)
			shake = maxf(shake, 0.5)
		"lid":
			_ring(kpos + Vector3(0, 0.3, 0), 5.0, Color(0.9, 0.3, 0.3))
			shake = 0.9
		"lidoff":
			_ring(kpos + Vector3(0, 2.0, 0), 6.0, STAGE_COLOR[maxi(1, sim.stage())])
			_shards(kpos + Vector3(0, 2, 0), STAGE_COLOR[maxi(1, sim.stage())], 12, 2.0)
			kettle_kick = 2.5
			shake = 0.9
		"eat":
			_shards(v3(ev.pos, 1.0), kind_color(ev.kind), 10, 1.4)
			_ring(v3(ev.pos, 0.3), 2.5, Color(0.9, 0.2, 0.35))
			shake = maxf(shake, 0.5)
		"breath":
			var from := v3(ev.from, 3.0)
			for i in 3:
				_fly(from, v3(ev.to, 0.4) + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8)), Color(1.0, 0.5 + 0.15 * i, 0.1), 0.55, 0.3 + 0.06 * i, 0.3)
		"slam":
			_ring(v3(ev.pos, 0.1), ev.r, SRC_COLOR[Sim.SRC_GOLEM])
			shake = maxf(shake, 0.08)
		"alarm":
			_shout(v3(ev.pos, 2.6))
		"camp":
			var n := Node3D.new()
			add_child(n)
			n.position = v3(ev.pos)
			Figures.campfire(n)
			sites["lager%s" % ev.pos] = n
		"steal":
			_fly(v3(ev.pos, 1.2), Vector3.INF, Color(0.5, 1.0, 0.75), 0.24, 0.6, 2.0)
		"patched":
			_ring(kpos + Vector3(0, 0.3, 0), 6.0, Color(0.5, 1.0, 0.6))
			shake = 0.8
		"kettle":
			if ev.dmg > 20.0:
				shake = maxf(shake, 0.25 if not Sim.is_boss(ev.kind) else 0.9)

## Effekte laufen im Tempo des Spiels mit.
func _tween(m: Node) -> Tween:
	return m.create_tween().set_speed_scale(pace)

func _fx(kind: String, size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	if fx_root.get_child_count() >= MAX_FX:
		return null
	var mi := part(fx_root, kind, size, pos, m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## Lichtsäule für Beschwörungen
func _pillar(pos: Vector3, c: Color, r: float, h: float, dur: float) -> void:
	var m := _fx("cyl", Vector3(1, 1, 1), pos + Vector3(0, h * 0.5, 0), null)
	if m == null:
		return
	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.albedo_color = Color(c, 0.5)
	m.material_override = sm
	m.scale = Vector3(r * 1.3, h, r * 1.3)
	var tw := _tween(m).set_parallel()
	tw.tween_property(m, "scale", Vector3(r * 0.15, h * 1.3, r * 0.15), dur).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(sm, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(m.queue_free)

## Ausrufezeichen: Diese Gruppe hat genug gesehen und greift an.
func _shout(pos: Vector3) -> void:
	var l := Label3D.new()
	l.text = "!"
	l.pixel_size = 0.012
	l.font_size = 160
	l.outline_size = 40
	l.modulate = Color(1.0, 0.35, 0.25)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = pos
	fx_root.add_child(l)
	var tw := _tween(l)
	tw.tween_property(l, "position:y", pos.y + 1.0, 1.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)

func _fly(from: Vector3, to: Vector3, c: Color, size: float, dur: float, arc: float) -> void:
	var m := _fx("ball", Vector3.ONE, from, mat(c, 1.8))
	if m == null:
		return
	m.scale = Vector3.ONE * size
	var tw := _tween(m)
	tw.tween_method(func(k: float) -> void: m.position = from.lerp(to if to != Vector3.INF else kpos + Vector3(0, 2.4, 0), k) + Vector3(0, sin(k * PI) * arc, 0), 0.0, 1.0, dur)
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

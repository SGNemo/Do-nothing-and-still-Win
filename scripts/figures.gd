class_name Figures
extends RefCounted
## Alle Figuren an einer Stelle. Wer ein Modell austauschen will, ändert nur troop() oder enemy():
## Beide hängen ihre Teile unter `b`. Bewegung, Größe und Einfärbung macht World.
## Einzige Vorgabe: Krähen brauchen drei Kinder mit je Körper, linkem und rechtem Flügel.

static var mats := {}
static var meshes := {}

static func tint(c: Color) -> StandardMaterial3D:
	var key := ["tint", c]
	if not mats.has(key):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		mats[key] = m
	return mats[key]

## Giftfeld des Pilzes
static func field() -> StandardMaterial3D:
	return tint(Color(0.65, 0.25, 0.95, 0.22))

static func mat(c: Color, glow := 0.0) -> StandardMaterial3D:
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

static func shape(kind: String, size: Vector3) -> Mesh:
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

static func part(p: Node3D, kind: String, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = shape(kind, size)
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	p.add_child(mi)
	return mi

static func _eyes(p: Node3D, y: float, z: float, w: float, c: Color, s := 0.13) -> void:
	for x: float in [-w, w]:
		part(p, "ball", Vector3(s, s, s), Vector3(x, y, z), mat(c, 1.5))

static func enemy(b: Node3D, kind: int, chest: bool) -> void:
	var red := mat(Color(0.85, 0.22, 0.2)) if not chest else mat(Color(1.0, 0.72, 0.15), 0.5)
	var dark := mat(Color(0.5, 0.1, 0.14))
	match kind:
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
		Sim.DECKEL: # Topfdeckel auf kurzen Beinen, böse Augen am Rand
			var iron := mat(Color(0.62, 0.16, 0.2))
			part(b, "cyl", Vector3(1.55, 0.3, 1.5), Vector3(0, 0.6, 0), iron)
			part(b, "cyl", Vector3(1.45, 0.5, 0.5), Vector3(0, 0.95, 0), red)
			part(b, "cyl", Vector3(0.18, 0.3, 0.18), Vector3(0, 1.3, 0), dark)
			part(b, "ball", Vector3(0.75, 0.6, 0.75), Vector3(0, 1.6, 0), iron)
			for i in 4:
				var a := i * TAU / 4.0 + 0.8
				part(b, "cyl", Vector3(0.24, 0.6, 0.16), Vector3(cos(a) * 1.0, 0.25, sin(a) * 1.0), dark)
			_eyes(b, 0.85, 1.25, 0.42, Color(1, 0.9, 0.3), 0.4)
		Sim.SCHLEMMER: # dicker Bauch, Serviette, riesiges Maul, Gabel
			var skin := mat(Color(0.78, 0.2, 0.3))
			part(b, "ball", Vector3(2.7, 2.4, 2.5), Vector3(0, 1.3, 0), skin)
			part(b, "ball", Vector3(1.7, 1.3, 1.5), Vector3(0, 2.65, 0.2), skin)
			part(b, "ball", Vector3(1.35, 0.75, 0.6), Vector3(0, 2.45, 0.8), mat(Color(0.15, 0.02, 0.05)))
			for i in 5:
				part(b, "cyl", Vector3(0.12, 0.28, 0.0), Vector3(-0.44 + i * 0.22, 2.68, 1.02), mat(Color(1, 0.95, 0.85)), Vector3(180, 0, 0))
			part(b, "cyl", Vector3(0.9, 0.9, 0.25), Vector3(0, 1.75, 0.75), mat(Color(0.93, 0.93, 0.95)), Vector3(-15, 0, 0))
			part(b, "cyl", Vector3(0.09, 2.8, 0.09), Vector3(1.6, 1.9, 0.4), mat(Color(0.8, 0.8, 0.88)))
			for i in 3:
				part(b, "box", Vector3(0.09, 0.8, 0.09), Vector3(1.38 + i * 0.22, 3.6, 0.4), mat(Color(0.8, 0.8, 0.88)))
			part(b, "box", Vector3(0.6, 0.12, 0.12), Vector3(1.6, 3.2, 0.4), mat(Color(0.8, 0.8, 0.88)))
			_eyes(b, 3.05, 0.85, 0.35, Color(1, 0.9, 0.3), 0.3)
		Sim.NEST: # dunkler Haufen mit glühenden Eiern
			var mud := mat(Color(0.3, 0.13, 0.2))
			part(b, "cyl", Vector3(1.7, 0.7, 1.15), Vector3(0, 0.35, 0), mud)
			part(b, "cyl", Vector3(1.15, 0.5, 0.95), Vector3(0, 0.9, 0), dark)
			for i in 5:
				var a := i * TAU / 5.0
				part(b, "ball", Vector3(0.6, 0.8, 0.6), Vector3(cos(a) * 0.55, 1.25, sin(a) * 0.55), mat(Color(1.0, 0.3, 0.2), 1.0))
			for i in 7:
				var a := i * TAU / 7.0 + 0.3
				part(b, "cyl", Vector3(0.16, 1.3, 0.0), Vector3(cos(a) * 1.45, 0.75, sin(a) * 1.45), dark, Vector3(sin(a) * 28, 0, -cos(a) * 28))
	if chest: # trägt eine Kiste auf dem Kopf
		part(b, "box", Vector3(0.8, 0.4, 0.55), Vector3(0, 1.55, 0), mat(Color(0.5, 0.3, 0.15)))
		part(b, "box", Vector3(0.84, 0.2, 0.6), Vector3(0, 1.82, 0), mat(Color(0.65, 0.4, 0.18)))
		part(b, "box", Vector3(0.16, 0.2, 0.1), Vector3(0, 1.68, 0.3), mat(Color(1.0, 0.85, 0.3), 1.5))

## Friedhof am Wegrand. Kinder heißen "Glow", wenn sie beim Wecken leuchten sollen.
static func grave(b: Node3D) -> void:
	var stone := mat(Color(0.42, 0.42, 0.52))
	part(b, "cyl", Vector3(3.6, 0.05, 3.6), Vector3(0, 0.0, 0), mat(Color(0.12, 0.17, 0.2)))
	for i in 9:
		var a := i * 2.4
		var d := 0.95 * sqrt(i + 0.6)
		var at := Vector3(cos(a) * d, 0.45, sin(a) * d)
		part(b, "box", Vector3(0.6, 0.9, 0.2), at, stone, Vector3(-8 + i % 3 * 7, 0, -10 + i % 4 * 7))
		part(b, "cyl", Vector3(0.3, 0.2, 0.3), at + Vector3(0, 0.45, 0), stone, Vector3(90, 0, 0))

## Lagerfeuer in einem Gegnerlager
static func campfire(b: Node3D) -> void:
	for i in 3:
		part(b, "cyl", Vector3(0.12, 1.4, 0.12), Vector3(0, 0.15, 0), mat(Color(0.4, 0.26, 0.16)), Vector3(80, i * 60, 0))
	part(b, "cyl", Vector3(0.4, 1.1, 0.0), Vector3(0, 0.65, 0), mat(Color(1.0, 0.5, 0.12), 1.8))
	part(b, "cyl", Vector3(0.22, 0.7, 0.0), Vector3(0.2, 0.5, 0.1), mat(Color(1.0, 0.8, 0.25), 2.0))

## Diener aus dem Kessel, je Art ein einziges Netz, weil es viele davon gibt:
## 0 Winzling, 1 Spucker (Schnauze), 2 Brocken (dick, Fäuste), 3 Kracher (Zündschnur)
static func blubb(form: int) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add := func(kind: String, size: Vector3, pos: Vector3, basis := Basis()) -> void:
		st.append_from(shape(kind, size), 0, Transform3D(basis, pos))
	var tip := func(x: float) -> Basis: return Basis(Vector3(0, 0, 1), x)
	match form:
		0:
			add.call("ball", Vector3(0.62, 0.66, 0.62), Vector3(0, 0.4, 0))
			for x: float in [-1.0, 1.0]:
				add.call("cyl", Vector3(0.1, 0.34, 0.0), Vector3(x * 0.2, 0.78, 0), tip.call(-x * 0.45))
				add.call("ball", Vector3(0.2, 0.16, 0.26), Vector3(x * 0.16, 0.08, 0.05))
		1:
			add.call("cyl", Vector3(0.34, 0.8, 0.22), Vector3(0, 0.45, 0))
			add.call("ball", Vector3(0.56, 0.5, 0.56), Vector3(0, 0.9, 0))
			add.call("cyl", Vector3(0.12, 0.5, 0.2), Vector3(0, 0.88, 0.42), Basis(Vector3(1, 0, 0), PI / 2))
		2:
			add.call("ball", Vector3(1.35, 1.15, 1.2), Vector3(0, 0.75, 0))
			add.call("ball", Vector3(0.7, 0.55, 0.65), Vector3(0, 1.35, 0.12))
			for x: float in [-1.0, 1.0]:
				add.call("ball", Vector3(0.55, 0.6, 0.55), Vector3(x * 0.85, 0.55, 0.25))
				add.call("ball", Vector3(0.45, 0.3, 0.55), Vector3(x * 0.35, 0.12, 0.05))
		3:
			add.call("ball", Vector3(0.75, 0.75, 0.75), Vector3(0, 0.5, 0))
			add.call("cyl", Vector3(0.06, 0.4, 0.06), Vector3(0.05, 1.0, 0), tip.call(-0.3))
			for x: float in [-1.0, 1.0]:
				add.call("ball", Vector3(0.22, 0.16, 0.3), Vector3(x * 0.18, 0.1, 0.05))
	return st.commit()

static func blubb_eyes(form: int) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at: Vector3 = [Vector3(0.12, 0.48, 0.27), Vector3(0.14, 1.02, 0.2), Vector3(0.15, 1.42, 0.4), Vector3(0.14, 0.6, 0.32)][form]
	for x: float in [-1.0, 1.0]:
		st.append_from(shape("ball", Vector3(0.15, 0.15, 0.15)), 0, Transform3D(Basis(), Vector3(at.x * x, at.y, at.z)))
	if form == 3: # Funke an der Zündschnur
		st.append_from(shape("ball", Vector3(0.26, 0.26, 0.26)), 0, Transform3D(Basis(), Vector3(0.11, 1.24, 0)))
	return st.commit()

static func troop(b: Node3D, kind: int, look: int) -> void:
	match kind:
		Sim.SKELETT: # Knochen, Eisenhelm, brauner Schild, langes Schwert
			var bone := mat(Color(0.8, 0.7, 0.48))
			var iron := mat(Color(0.33, 0.36, 0.45))
			part(b, "box", Vector3(0.42, 0.5, 0.24), Vector3(0, 0.75, 0), bone)
			part(b, "box", Vector3(0.14, 0.5, 0.14), Vector3(-0.15, 0.25, 0), bone)
			part(b, "box", Vector3(0.14, 0.5, 0.14), Vector3(0.15, 0.25, 0), bone)
			part(b, "ball", Vector3(0.52, 0.5, 0.52), Vector3(0, 1.25, 0), bone)
			part(b, "cyl", Vector3(0.33, 0.28, 0.16), Vector3(0, 1.48, 0), iron)
			part(b, "cyl", Vector3(0.05, 0.25, 0.0), Vector3(0, 1.72, 0), iron)
			part(b, "cyl", Vector3(0.38, 0.1, 0.38), Vector3(-0.42, 0.8, 0.22), mat(Color(0.5, 0.28, 0.12)), Vector3(80, -20, 0))
			part(b, "box", Vector3(0.1, 1.2, 0.1), Vector3(0.42, 1.0, 0.3), mat(Color(0.75, 0.8, 0.9)), Vector3(35, 0, 0))
		Sim.SCHLEIM:
			var g := mat(Color(0.25, 0.85, 0.3), 0.25)
			part(b, "ball", Vector3(1.0, 0.85, 1.0), Vector3(0, 0.4, 0), g)
			part(b, "cyl", Vector3(0.05, 0.35, 0.05), Vector3(0, 0.95, 0), mat(Color(0.3, 0.25, 0.2)))
			part(b, "ball", Vector3(0.18, 0.18, 0.18), Vector3(0, 1.15, 0), mat(Color(1.0, 0.8, 0.2), 2.5))
		Sim.IRRLICHT:
			part(b, "ball", Vector3(0.5, 0.5, 0.5), Vector3(0, 1.9, 0), mat(Color(0.4, 0.85, 1.0), 1.6))
			part(b, "cyl", Vector3(0.0, 0.8, 0.22), Vector3(0, 1.45, 0), mat(Color(0.3, 0.6, 1.0), 0.8))
		Sim.GOLEM:
			var stone := mat(Color(0.55, 0.56, 0.62))
			var moss := mat(Color(0.35, 0.6, 0.55), 0.2)
			part(b, "box", Vector3(1.15, 1.0, 0.85), Vector3(0, 1.05, 0), stone)
			part(b, "box", Vector3(0.9, 0.15, 0.7), Vector3(0, 1.6, 0), moss)
			part(b, "box", Vector3(0.55, 0.45, 0.5), Vector3(0, 1.85, 0.08), stone)
			part(b, "ball", Vector3(0.6, 0.75, 0.6), Vector3(-0.82, 0.75, 0.1), stone)
			part(b, "ball", Vector3(0.6, 0.75, 0.6), Vector3(0.82, 0.75, 0.1), stone)
			part(b, "box", Vector3(0.35, 0.55, 0.4), Vector3(-0.3, 0.28, 0), stone)
			part(b, "box", Vector3(0.35, 0.55, 0.4), Vector3(0.3, 0.28, 0), stone)
			_eyes(b, 1.88, 0.34, 0.13, Color(0.3, 1.0, 0.95), 0.14)
		Sim.KRAEHEN:
			var ink := mat(Color(0.22, 0.24, 0.5), 0.35)
			for i in 3:
				var bird := Node3D.new()
				b.add_child(bird)
				part(bird, "ball", Vector3(0.24, 0.24, 0.5), Vector3.ZERO, ink)
				for x: float in [-1.0, 1.0]:
					var wing := Node3D.new()
					bird.add_child(wing)
					part(wing, "box", Vector3(0.42, 0.05, 0.26), Vector3(x * 0.27, 0.03, 0), ink)
				part(bird, "cyl", Vector3(0.06, 0.18, 0.0), Vector3(0, 0, 0.32), mat(Color(1.0, 0.8, 0.3), 0.6), Vector3(90, 0, 0))
		Sim.GEIST: # türkis, durchsichtig, langer Schweif statt Beinen
			var veil := tint(Color(0.15, 0.85, 0.78, 0.72))
			part(b, "ball", Vector3(0.95, 0.9, 0.95), Vector3(0, 1.6, 0), veil)
			for i in 4:
				var q := 1.0 - i * 0.22
				part(b, "ball", Vector3(0.8 * q, 0.6 * q, 0.9 * q), Vector3(0, 1.25 - i * 0.16, -0.35 - i * 0.42), veil)
			for x: float in [-1.0, 1.0]:
				part(b, "ball", Vector3(0.26, 0.26, 0.5), Vector3(x * 0.55, 1.35, 0.25), veil)
			_eyes(b, 1.65, 0.42, 0.17, Color(0.02, 0.1, 0.15), 0.24)
		Sim.PILZ:
			part(b, "cyl", Vector3(0.3, 0.7, 0.24), Vector3(0, 0.35, 0), mat(Color(0.92, 0.88, 0.8)))
			part(b, "ball", Vector3(1.25, 0.8, 1.25), Vector3(0, 0.85, 0), mat(Color(0.6, 0.25, 0.85), 0.2))
			for i in 5:
				var a := i * TAU / 5.0
				part(b, "ball", Vector3(0.2, 0.14, 0.2), Vector3(cos(a) * 0.38, 1.1, sin(a) * 0.38), mat(Color(0.95, 0.85, 1.0), 0.6))
			_eyes(b, 0.42, 0.26, 0.1, Color(0.2, 0.1, 0.3), 0.1)
		Sim.FEUER:
			var hot := mat(Color(0.2, 0.55, 0.75))
			part(b, "cyl", Vector3(0.3, 0.7, 0.22), Vector3(0, 0.42, 0), hot)
			part(b, "ball", Vector3(0.5, 0.48, 0.5), Vector3(0, 0.95, 0), hot)
			for i in 3: # Flammenhaar
				part(b, "cyl", Vector3(0.14, 0.5 + 0.15 * (i % 2), 0.0), Vector3((i - 1) * 0.15, 1.35, 0), mat(Color(1.0, 0.6, 0.15), 1.8), Vector3(0, 0, (1 - i) * 18))
			part(b, "ball", Vector3(0.26, 0.26, 0.26), Vector3(0.4, 0.75, 0.2), mat(Color(1.0, 0.6, 0.15), 2.2))
			_eyes(b, 1.0, 0.22, 0.11, Color(1, 1, 0.6))
		Sim.KNOCHEN: # Golem aus Knochen mit Schädel
			var bone := mat(Color(0.85, 0.76, 0.55))
			var stone := mat(Color(0.45, 0.45, 0.52))
			part(b, "box", Vector3(1.4, 1.2, 1.0), Vector3(0, 1.35, 0), stone)
			for i in 3:
				part(b, "box", Vector3(1.6, 0.14, 1.12), Vector3(0, 1.0 + i * 0.35, 0), bone)
			part(b, "ball", Vector3(1.0, 0.95, 0.95), Vector3(0, 2.35, 0.1), bone)
			for x: float in [-1.0, 1.0]:
				part(b, "ball", Vector3(0.75, 1.0, 0.75), Vector3(x * 1.15, 0.9, 0.15), stone)
				part(b, "box", Vector3(0.4, 0.8, 0.45), Vector3(x * 0.4, 0.4, 0), bone)
				part(b, "cyl", Vector3(0.14, 0.7, 0.0), Vector3(x * 0.85, 2.15, 0), bone, Vector3(0, 0, -x * 35))
			_eyes(b, 2.4, 0.52, 0.24, Color(1.0, 0.6, 0.15), 0.26)
		Sim.VULKAN:
			var crust := mat(Color(0.3, 0.14, 0.12))
			var lava := mat(Color(1.0, 0.42, 0.08), 1.4)
			part(b, "cyl", Vector3(1.05, 1.2, 0.45), Vector3(0, 0.6, 0), crust)
			part(b, "ball", Vector3(1.0, 0.5, 1.0), Vector3(0, 1.2, 0), lava)
			for i in 5:
				var a := i * TAU / 5.0
				part(b, "box", Vector3(0.14, 0.9, 0.1), Vector3(cos(a) * 0.76, 0.6, sin(a) * 0.76), lava, Vector3(sin(a) * -28, 0, cos(a) * 28))
			_eyes(b, 0.75, 0.75, 0.24, Color(1, 1, 0.8), 0.26)
		Sim.GEWITTER:
			var cloud := mat(Color(0.2, 0.22, 0.42))
			for i in 6:
				var a := i * TAU / 6.0
				part(b, "ball", Vector3(1.1, 0.7, 0.9), Vector3(cos(a) * 0.65, 2.1 + 0.15 * (i % 2), sin(a) * 0.5), cloud)
			for i in 5:
				var a := i * TAU / 5.0 + 0.3
				var at := Vector3(cos(a) * 1.25, 1.7 + 0.35 * (i % 2), sin(a) * 1.0)
				part(b, "ball", Vector3(0.24, 0.24, 0.5), at, mat(Color(0.3, 0.38, 0.95), 0.3))
				part(b, "box", Vector3(1.0, 0.05, 0.24), at, mat(Color(0.3, 0.38, 0.95), 0.3), Vector3(0, 0, 15 - i * 8))
			part(b, "box", Vector3(0.12, 0.8, 0.12), Vector3(0, 1.5, 0.2), mat(Color(1.0, 0.9, 0.3), 2.0), Vector3(0, 0, 25))
			_eyes(b, 2.2, 0.75, 0.28, Color(1.0, 0.95, 0.4), 0.24)
		Sim.RITTER:
			var veil := tint(Color(0.15, 0.85, 0.78, 0.75))
			var iron := mat(Color(0.33, 0.36, 0.45))
			part(b, "ball", Vector3(0.8, 0.8, 1.7), Vector3(0, 0.95, 0), veil)
			part(b, "ball", Vector3(0.45, 0.6, 0.75), Vector3(0, 1.45, 0.95), veil)
			for i in 4:
				part(b, "cyl", Vector3(0.02, 0.7, 0.14), Vector3(-0.25 + 0.5 * (i % 2), 0.4, -0.5 + 1.0 * (i / 2)), veil)
			part(b, "box", Vector3(0.6, 0.8, 0.4), Vector3(0, 1.75, -0.1), iron)
			part(b, "ball", Vector3(0.55, 0.55, 0.55), Vector3(0, 2.35, -0.1), mat(Color(0.8, 0.7, 0.48)))
			part(b, "cyl", Vector3(0.36, 0.3, 0.1), Vector3(0, 2.6, -0.1), iron)
			part(b, "cyl", Vector3(0.07, 3.0, 0.02), Vector3(0.5, 1.7, 0.9), mat(Color(0.95, 0.85, 0.45)), Vector3(80, 0, 0))
		Sim.SPOREN:
			part(b, "ball", Vector3(1.3, 1.0, 1.3), Vector3(0, 0.5, 0), mat(Color(0.35, 0.75, 0.25)))
			part(b, "ball", Vector3(1.6, 0.9, 1.6), Vector3(0, 1.1, 0), mat(Color(0.6, 0.25, 0.85), 0.2))
			for i in 6:
				var a := i * TAU / 6.0
				part(b, "ball", Vector3(0.28, 0.2, 0.28), Vector3(cos(a) * 0.52, 1.42, sin(a) * 0.52), mat(Color(0.8, 1.0, 0.4), 0.8))
			part(b, "cyl", Vector3(0.05, 0.4, 0.05), Vector3(0, 1.7, 0), mat(Color(0.3, 0.25, 0.2)))
			part(b, "ball", Vector3(0.24, 0.24, 0.24), Vector3(0, 1.95, 0), mat(Color(1.0, 0.8, 0.2), 2.5))
			_eyes(b, 0.6, 0.6, 0.22, Color(1, 1, 1), 0.22)
		Sim.DRACHE:
			var scale_m := mat(Color(0.95, 0.42, 0.1))
			var wing := mat(Color(0.2, 0.62, 0.95), 0.2)
			part(b, "ball", Vector3(0.8, 0.7, 1.7), Vector3(0, 2.4, 0), scale_m)
			part(b, "ball", Vector3(0.6, 0.55, 0.85), Vector3(0, 2.75, 1.05), scale_m)
			for i in 4:
				part(b, "ball", Vector3(0.5 - i * 0.09, 0.4 - i * 0.07, 0.6), Vector3(0, 2.35, -0.95 - i * 0.4), scale_m)
			for x: float in [-1.0, 1.0]:
				part(b, "box", Vector3(1.6, 0.07, 1.0), Vector3(x * 1.05, 2.65, -0.05), wing, Vector3(0, x * 12, x * 18))
				part(b, "cyl", Vector3(0.09, 0.4, 0.0), Vector3(x * 0.17, 3.1, 0.85), mat(Color(1.0, 0.9, 0.6)), Vector3(-30, 0, 0))
			_eyes(b, 2.85, 1.38, 0.18, Color(1, 1, 0.5), 0.18)
		Sim.DIENER: # besiegter Gegner in Geisterblau
			enemy(b, look, false)
			for c: MeshInstance3D in b.get_children():
				c.material_override = mat(Color(0.5, 0.75, 1.0), 0.5)
	if kind == Sim.SKELETT:
		_eyes(b, 1.28, 0.24, 0.12, Color(0.3, 0.9, 1.0))
	elif kind == Sim.SCHLEIM:
		_eyes(b, 0.5, 0.44, 0.17, Color(1, 1, 1))

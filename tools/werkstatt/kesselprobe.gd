extends SceneTree
## Kessel allein ansehen: godot --path . -s tools/werkstatt/kesselprobe.gd -- <Ordner> <Ablauf> [Stufe] [Kesselbild] [erste Marotte]
## Ablauf: jagd (rennen, keuchen, schnaufen), laufen, wenden, stehen, tricks (alle Marotten), regel (zeigt, wie der Kessel seine Regel spielt)
var k: Kessel
var cam := Camera3D.new()
var at := Vector2.ZERO
var head := 0.0
var pace := 1.0
var n := 0
var a: PackedStringArray
var us := 0.0
const NAH := 0.32
var boden := ShaderMaterial.new()
var film: Film
var dran := -1
const ART: Array[Color] = [Color("fff0b4"), Color("cdee2e"), Color("24e0f0"), Color("f09a44"), Color("3f6bff"), Color("ffbfe0"), Color("f0402c")]

func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("8a8782")
	root.add_child(env)
	root.add_child(cam)
	cam.fov = 40.5
	cam.position = Vector3(0, 38, 28) * (NAH)
	cam.look_at_from_position(cam.position, Vector3(0, 2.0, 0))
	for i in 200: # Bodenraster, damit man rutschende Füße sieht
		var m := MeshInstance3D.new()
		m.mesh = PlaneMesh.new()
		m.mesh.size = Vector2(0.25, 0.25)
		m.position = Vector3((i % 20) * 3.0 - 30, 0, (i / 20) * 3.0 - 15)
		root.add_child(m)
	if a[1] == "zeigen": # richtiger Boden und Kinofilter
		for m in root.get_children():
			if m is MeshInstance3D:
				m.queue_free()
		var g := MeshInstance3D.new()
		g.mesh = PlaneMesh.new()
		g.mesh.size = Vector2(170, 130)
		boden.shader = load("res://stil/shader/boden3d.gdshader")
		boden.set_shader_parameter("einheit", 56.0 / 2.4)
		boden.set_shader_parameter("radius", 6.0)
		g.material_override = boden
		root.add_child(g)
		film = Film.new()
		film.kraft = 0.6
		root.add_child(film)
	k = Kessel.new()
	root.add_child(k)
	if a.size() > 4: # mit welcher Marotte es losgeht
		dran = int(a[4]) - 1
	head = 0.3 if a[1] != "vorn" else PI * 0.5
	k.reset(a[3] if a.size() > 3 else "kessel", head)
	if a[1] == "wenden":
		at.x = -5

func _process(_d: float) -> bool:
	var dt := 1.0 / 30.0
	var t := n * dt
	var goal := 1.0
	match a[1]:
		"stehen", "tricks":
			goal = 1.0 if t < 2.5 else 0.0
		"zeigen":
			goal = 1.0 if t < 10.0 else 0.0
			head = rotate_toward(head, 0.15 if t < 3.3 or t > 6.6 else 2.95, 1.1 * dt)
		"wenden":
			head = rotate_toward(head, 0.3 if fmod(t, 7.0) < 3.0 else 3.0, 1.1 * dt)
		"jagd":
			goal = 1.0 if t < 0.8 else 2.15 if t < 3.8 else 0.0
			k.fluechtet(0 if t < 0.8 else 1 if t < 3.8 else 2 if t < 6.4 else 3, Vector2.from_angle(head + PI))
			if n == 24:
				k.huepf(1.6, 0.3)
			pace = move_toward(pace, goal, 8.0 * dt)
	pace = move_toward(pace, goal, 1.3 * dt)
	at += Vector2.from_angle(head) * 2.75 * pace * dt
	if a[1] == "tricks" and pace <= 0.0 and k.trick < 0 and k.stand > 0.3:
		dran += 1
		k.last_trick = k.wesen.tricks[dran % k.wesen.tricks.size()]
		k.trick = k.last_trick
		k.trick_t = 0.0
	if a[1] == "zeigen" and pace <= 0.0 and k.trick < 0 and k.stand > 0.3 and k.stand < k.next_trick:
		k.trick = [2, 3, 1, 4][mini(3, k.last_trick + 1)]
		k.last_trick += 1
		k.trick_t = 0.0
	cam.position.x = lerpf(cam.position.x, at.x, 0.08 if a[1] != "jagd" else 0.3)
	cam.position.z = 28 * (NAH) + at.y
	var r := int(t / 2.0) if a[1] == "regel" else 0 # alle zwei Sekunden eine Karte, der Druckkessel platzt bei der vierten, danach wird ausgelassen
	if a[1] == "regel":
		k.wesen.regel([0, 1, 2, 3, 0, 1, 2, 0][r % 8], [0, 1, 2, 0, 0, 1, 2, 0][r % 8], ART.slice(0, mini(7, r + 1)), [0, 1, 2, 3, 4, 5, 6, 6][r % 8])
	var t0 := Time.get_ticks_usec()
	k.update(dt, Vector3(at.x, 0, at.y), head, int(a[2]) if a.size() > 2 else 1, 0.95, cam.global_basis)
	us += Time.get_ticks_usec() - t0
	if film != null:
		film.lauf(dt)
		boden.set_shader_parameter("kessel", Vector3(at.x, 0, at.y))
	n += 1
	if n > 2 and a[0] != "-":
		root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [a[0], n], 0.9)
	if n >= {"laufen": 120, "vorn": 90, "wenden": 210, "stehen": 330, "tricks": 480, "regel": 480, "jagd": 270, "zeigen": 570}[a[1]]:
		print("Kessel je Bild %.0f µs" % (us / n))
		quit()
	return false

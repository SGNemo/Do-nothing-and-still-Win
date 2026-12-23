extends SceneTree
## Kessel allein ansehen: godot --path . -s tools/werkstatt/kesselprobe.gd -- <Ordner> <Ablauf> [Stufe] [Kesselbild]
## Ablauf: laufen, wenden, stehen, tricks
var k: Kessel
var cam := Camera3D.new()
var at := Vector2.ZERO
var head := 0.0
var pace := 1.0
var n := 0
var a: PackedStringArray
var us := 0.0

func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("8a8782")
	root.add_child(env)
	root.add_child(cam)
	cam.fov = 40.5
	cam.position = Vector3(0, 38, 28) * (0.42 if a.size() < 5 else 1.0)
	cam.look_at_from_position(cam.position, Vector3(0, 2.0 if a.size() < 5 else 0.6, 0))
	for i in 200: # Bodenraster, damit man rutschende Füße sieht
		var m := MeshInstance3D.new()
		m.mesh = PlaneMesh.new()
		m.mesh.size = Vector2(0.25, 0.25)
		m.position = Vector3((i % 20) * 3.0 - 30, 0, (i / 20) * 3.0 - 15)
		root.add_child(m)
	k = Kessel.new()
	root.add_child(k)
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
		"wenden":
			head = rotate_toward(head, 0.3 if fmod(t, 7.0) < 3.0 else 3.0, 1.1 * dt)
	pace = move_toward(pace, goal, 1.3 * dt)
	at += Vector2.from_angle(head) * 2.75 * pace * dt
	if a[1] == "tricks" and pace <= 0.0 and k.trick < 0 and k.stand > 0.3:
		k.last_trick = (k.last_trick + 1) % 6
		k.trick = k.last_trick
		k.trick_t = 0.0
	cam.position.x = at.x
	cam.position.z = 28 * (0.42 if a.size() < 5 else 1.0) + at.y
	var t0 := Time.get_ticks_usec()
	k.update(dt, Vector3(at.x, 0, at.y), head, int(a[2]) if a.size() > 2 else 1, 0.95, cam.global_basis)
	us += Time.get_ticks_usec() - t0
	n += 1
	if n > 2:
		root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [a[0], n], 0.9)
	if n >= {"laufen": 120, "vorn": 90, "wenden": 210, "stehen": 330, "tricks": 480}[a[1]]:
		print("Kessel je Bild %.0f µs" % (us / n))
		quit()
	return false

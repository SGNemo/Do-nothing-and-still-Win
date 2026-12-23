class_name KrimiWelt
extends World
## Welt 3 im Bild: nächtliche Straße, Laternen, Gegner als Schatten mit roten Augen. Regeln stehen in krimi.gd.
## Die Lichtkreise am Boden kommen genau aus den Regeln: Was hell ist, kann getroffen werden.

const FOE: Array[String] = ["gegner-krimi-langfinger", "gegner-krimi-ganove", "gegner-krimi-motte", "boss-krimi-schattenmann"]
const FOE_RISEN: Array[String] = ["auferstanden-krimi-langfinger", "auferstanden-krimi-ganove", "auferstanden-krimi-motte"]
const DINGE := 7 # so viele Sorten Kleinkram, danach kommen die Häuser
const LICHTER := 12
const HAUS := 1.7
const WARM := {Sim.FEUER: 1.0, Sim.VULKAN: 1.0, Sim.DRACHE: 1.0, Sim.PHOENIX: 1.0}

class Lampe:
	var f: Figur
	var r := 0.0 # Radius, geglättet
	var wackelt := 0.0

var krimi: Krimi
var lampen := {} # id -> Lampe
var helle := {} # id -> wie hell die Figur gerade ist
var licht_r := 0.0
var strahl := PackedVector4Array()
var ding_shader: Shader = load("res://stil/shader/nacht_ding.gdshader")
var figur_shader: Shader = load("res://stil/shader/nacht_figur.gdshader")

func _ready() -> void:
	super()
	strahl.resize(LICHTER)
	for i in scene_mat.size():
		scene_mat[i].shader = ding_shader
		scene_mat[i].set_shader_parameter("fenster", 1.0 if i >= DINGE else 0.0)
	for n: String in FOE.slice(0, 3) + FOE_RISEN + ["krimi-laterne"]:
		held[n] = load("res://stil/figuren/%s.tres" % n)

func _ground() -> String:
	return "res://stil/shader/boden_strasse.gdshader"

func _scene_names() -> Array[String]:
	return ["krimi-gully", "krimi-zeitung", "krimi-tonne", "krimi-hydrant", "krimi-kiste", "krimi-briefkasten", "krimi-bank", "krimi-haus-1", "krimi-haus-2", "krimi-haus-3"]

func _scene_foot() -> float:
	return 36.0

func _ahead() -> Vector3: # die Häuserzeile bleibt oben im Bild
	return Vector3(2.5, 0, -0.55 * kpos.z)

## Häuser in einer Reihe, Kleinkram auf dem Gehweg, Gullys und Zeitungen auch auf der Straße.
func _scenery(p: Vector2) -> void:
	const FELD := 3.0
	var c := Vector2i(int(floorf(p.x / FELD)), 0)
	if c == cell:
		return
	cell = c
	var n: Array[int] = []
	n.resize(scene_mm.size())
	n.fill(0)
	var r := RandomNumberGenerator.new()
	for x in range(c.x - 15, c.x + 16):
		r.seed = hash(x)
		if x % 3 == 0:
			_steht(n, DINGE + r.randi() % 3, Vector3(x * FELD, 0, -13.4), HAUS)
		if r.randf() < 0.5:
			_steht(n, r.randi_range(2, 6), Vector3((x + r.randf()) * FELD, 0, -10.7), 1.0)
		if r.randf() < 0.45:
			_steht(n, r.randi_range(1, 6), Vector3((x + r.randf()) * FELD, 0, r.randf_range(14.6, 16.5)), 1.0)
		if r.randf() < 0.22:
			_steht(n, r.randi() % 2, Vector3((x + r.randf()) * FELD, 0, r.randf_range(-8.5, 12.0)), 0.9)
	for k in n.size():
		scene_mm[k].visible_instance_count = n[k]

func _steht(n: Array[int], k: int, at: Vector3, s: float) -> void:
	if n[k] < scene_mm[k].instance_count:
		scene_mm[k].set_instance_transform(n[k], Transform3D(Basis.from_scale(Vector3.ONE * s), at))
		n[k] += 1

func start(s: Sim) -> void:
	krimi = s
	for l: Lampe in lampen.values():
		l.f.queue_free()
	lampen.clear()
	helle.clear()
	licht_r = 0.0
	super(s)

func _warm_up() -> void:
	super()
	var f := _figure("figuren/" + FOE[0])
	f.pixel_size = 0.0003
	f.material_override = _nacht(f)
	fx_root.add_child(f)
	f.position = v3(sim.kp, 0.1)
	_later(f, 0.15)

func _nacht(f: Figur) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = figur_shader
	m.set_shader_parameter("bild", (f.sprite_frames.get_frame_texture(f.animation, 0) as AtlasTexture).atlas)
	return m

func _ground_goal(_s: int) -> float: # die Farbe bleibt überall, hell ist es trotzdem nur im Licht
	return 0.0 if farbe_t < DROP_T else 70.0

func _name_of(u: Sim.Unit, enemy: bool) -> String:
	if enemy and u.kind < FOE.size() and not u.chest:
		return "figuren/" + FOE[u.kind]
	if not enemy and u.kind == Sim.DIENER:
		return "figuren/" + FOE_RISEN[clampi(u.look, 0, 2)]
	return super(u, enemy)

func draw(delta: float, alpha: float, moving: bool) -> void:
	if krimi != null:
		_lichter(delta)
	super(delta, alpha, moving)
	if krimi != null:
		_beute()

## Sammelt alles, was leuchtet, für Boden und Kulisse.
func _lichter(delta: float) -> void:
	var n := 0
	licht_r = lerpf(licht_r, krimi.licht, minf(1.0, delta * 5.0))
	strahl[n] = Vector4(kpos.x, kpos.z, licht_r, 0.0)
	n += 1
	var da := {}
	for l in krimi.laternen:
		da[l.id] = true
		var s: Lampe = lampen.get(l.id)
		if s == null:
			s = Lampe.new()
			s.f = _figure("figuren/krimi-laterne")
			s.f.sorting_offset = -2.0
			s.f.position = v3(l.pos)
			add_child(s.f)
			lampen[l.id] = s
		_play(s.f, "warten" if l.an else "aus")
		var goal := Krimi.LAMPE * (1.0 - 0.45 * l.biss / Krimi.LAMPE_ZEIT) if l.an else 0.0
		s.r = lerpf(s.r, goal, minf(1.0, delta * 7.0))
		var matt := 1.0 if l.an else 0.5
		if l.an and l.biss > 0.0: # flackert, solange jemand daran frisst
			matt = 0.8 + 0.2 * sin(t * 26.0)
		s.f.modulate = Color(matt, matt, matt)
		if s.r > 0.15 and n < LICHTER:
			strahl[n] = Vector4(l.pos.x, l.pos.y, s.r * (0.985 + 0.015 * matt), 1.0)
			n += 1
	for id: int in lampen.keys():
		if not da.has(id):
			lampen[id].f.queue_free()
			lampen.erase(id)
	for u in krimi.troops:
		if n < LICHTER and u.dead <= 0.0 and Krimi.LEUCHTET.has(u.kind) and shows.has(u.id):
			var at: Vector3 = shows[u.id].feet
			strahl[n] = Vector4(at.x, at.z, krimi.leuchtkraft(u), WARM.get(u.kind, 0.0))
			n += 1
	for i in range(n, LICHTER):
		strahl[i] = Vector4.ZERO
	ground.set_shader_parameter("licht", strahl)
	for m in scene_mat:
		m.set_shader_parameter("licht", strahl)

func _place(u: Sim.Unit, enemy: bool, delta: float, alpha: float, moving: bool) -> void:
	super(u, enemy, delta, alpha, moving)
	var s: Show = shows.get(u.id)
	if s == null or u.dead > 0.0:
		return
	if u.kind == Sim.KOLOSS and enemy or not enemy and u.kind == Sim.DIENER and u.look == 2: # Motten fliegen
		s.f.position.y += 1.5 + 0.3 * sin(t * 6.0 + u.id)
	if not enemy: # im Dunkeln sind auch deine Leute matter, aber immer gut zu sehen
		if s.flash <= 0.0 and not krimi._shines(u.pos, 0.6):
			s.f.modulate = s.f.modulate * Color(0.66, 0.70, 0.86)
		return
	if s.f.material_override == null:
		s.f.material_override = _nacht(s.f)
		s.f.material_override.set_shader_parameter("augen", 0.0 if u.chest else 1.0)
	var h: float = move_toward(helle.get(u.id, 0.0), 1.0 if u.lit or u.emerge > 0.0 and krimi._shines(u.pos, 0.5) else 0.0, delta * 7.0)
	helle[u.id] = h
	(s.f.material_override as ShaderMaterial).set_shader_parameter("hell", maxf(h, 0.5) if u.chest else h) # das goldene Schloss glänzt auch im Dunkeln
	if u.kind == Sim.BOSS and u.look == 2 and s.act <= 0.05: # steht geblendet da und hält sich die Augen
		_act(s, "getroffen", 0.6)

## Diebesgut leuchtet golden, bis zuletzt.
func _beute() -> void:
	for e in krimi.enemies:
		if e.kind == Sim.SCHLAEGER and e.look == Krimi.FLIEHT and shows.has(e.id):
			var p: Vector3 = shows[e.id].feet
			_ring_at(p, 1.0, GOLD)
			ring_mm.visible_instance_count = rings
			var at := drop_mm.visible_instance_count
			if at < drop_mm.instance_count:
				drop_mm.visible_instance_count = at + 1
				drop_mm.set_instance_transform(at, Transform3D(Basis.from_scale(Vector3.ONE * (0.8 + 0.08 * sin(t * 9.0))), p + Vector3(0, 2.7, 0)))
				drop_mm.set_instance_color(at, GOLD)

func _farewell(s: Show) -> void:
	for id: int in helle.keys():
		if not shows.has(id):
			helle.erase(id)
	if not s.freund and s.z.tod == "": # mit der Beute ins Dunkle entwischt
		s.f.queue_free()
	else:
		super(s)

func play(ev: Dictionary) -> void:
	match ev.e:
		"throw": # Mündungsfeuer und eine schnelle Kugel
			_fx("treffer-gegner", v3(ev.from, 1.4), 0.6)
			_drop(v3(ev.from, 1.4), v3(ev.to, 1.6), Color("fff0a0"), 0.45, 0.3, 0.1)
		"die", "emerge":
			if ev.get("kind", 0) == Sim.KOLOSS: # Motten sind klein, kein großer Knall
				ev = ev.duplicate()
				ev.kind = Sim.SCHLAEGER
			super(ev)
		"lampe":
			_fx("kraft-gold", v3(ev.pos, 3.0), 1.6)
		"lampeaus":
			trick.staub(v3(ev.pos), 1.2, 4)
		"heller":
			_fx("welle-gruen", kpos + Vector3(0, 1.0, 0), 4.0)
			kick = 2.0
		"klau":
			_drop(kpos + Vector3(0, 3.0, 0), v3(ev.pos, 2.4), GOLD, 0.8, 0.35, 1.5)
			shake = maxf(shake, 0.15)
		"packt":
			_shout(v3(ev.pos, 5.5), 0.024)
			shake = maxf(shake, 0.6)
		"geblendet":
			_fx("explosion-gold", v3(ev.pos, 3.0), 4.2)
			trick.staub(v3(ev.pos), 3.2, 6)
			shake = 1.1
		"schleicht":
			trick.staub(v3(ev.pos), 3.0, 8)
		_:
			super(ev)

class_name FinsterWelt
extends DammbruchWelt
## Der Krimi mit dem neuen Kampf im Bild. Regeln stehen in finster.gd.
## Die Lichtkreise am Boden kommen genau aus den Regeln: Was hell ist, kann getroffen werden. Im Dunkeln leuchten nur die Augen.

const FEIND: Array[String] = ["gegner-krimi-langfinger", "gegner-krimi-ganove", "gegner-krimi-motte", "boss-krimi-schattenmann", "", "boss-krimi-obermotte", "boss-krimi-kommissar"]
const AUFERSTANDEN: Array[String] = ["auferstanden-krimi-langfinger", "auferstanden-krimi-ganove", "auferstanden-krimi-motte"]
const LICHTER := KrimiWelt.LICHTER

var nacht: Finster
var lampen := {} # id -> KrimiWelt.Lampe
var helle := {} # id -> wie hell die Figur gerade ist
var licht_r := 0.0
var strahl := PackedVector4Array()
var zuckt := 0.0 # so lange flackert nach dem Stromausfall alles noch einmal auf
var kegel := Vector2.INF
var figur_shader: Shader = load("res://stil/shader/nacht_figur.gdshader")

func _ready() -> void:
	super()
	cam.fov = 43.0
	schar.mat.set_shader_parameter("nacht", true)
	strahl.resize(LICHTER)
	for n: String in FEIND.slice(0, 3) + AUFERSTANDEN + ["krimi-laterne"]:
		held[n] = load("res://stil/figuren/%s.tres" % n)

func _kulisse() -> String:
	return "krimi"

## Solange noch alles schwarz-weiß ist, behalten die Augen in der Dunkelheit ihr Rot.
func farbfleck(m: ShaderMaterial) -> void:
	super(m)
	m.set_shader_parameter("rot_bleibt", 1.0)

## Die Kamera schaut einen Meter über den Kessel hinweg, damit die Häuserzeile unter der Wellentafel hervorschaut.
func _ahead() -> Vector3:
	return Vector3(2.5, 0, -0.6 * kpos.z - (0.6 if trick.klein else 1.0))

func near(on: bool, ziel := 1.0) -> void:
	super(on, ziel)
	cam.fov = 40.5 if on else 43.0

func dahinter(feld: Rect2) -> bool:
	if nacht == null:
		return false
	for e in nacht.alle:
		if e.dead <= 0.0 and shows.has(e.id) and feld.has_point(cam.unproject_position(shows[e.id].feet + Vector3(0, 1.2, 0))):
			return true
	return false

func start(s: Sim) -> void:
	nacht = s
	for l: KrimiWelt.Lampe in lampen.values():
		l.f.queue_free()
	lampen.clear()
	helle.clear()
	licht_r = 0.0
	zuckt = 0.0
	kegel = Vector2.INF
	super(s)

func _nacht(f: Figur) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = figur_shader
	m.set_shader_parameter("bild", (f.sprite_frames.get_frame_texture(f.animation, 0) as AtlasTexture).atlas)
	return m

func _feindkleid(s: Show, u: Sim.Unit) -> void:
	s.f.matt = 1.0 if Sim.is_boss(u.kind) or u.zb > 0 else 0.86
	s.f.augen = true
	if s.f.echt != null:
		s.f.echt.material_override = _nacht(s.f.echt)
		s.f.echt.material_override.set_shader_parameter("augen", 1.0)
		s.f.echt.material_override.set_shader_parameter("matt", s.f.matt)

func fremde() -> Array[Node]:
	var out := super()
	for l: KrimiWelt.Lampe in lampen.values():
		out.append(l.f)
	return out

## Altstadt, Kinoviertel im Regen, Hafen: Die Gegend wechselt im Weiterlaufen, sobald ein Boss liegt.
func _akt() -> int:
	return nacht.wave / 7 % 3

func _akt_folgen(delta: float, moving: bool) -> void:
	super(delta, false)
	if moving and ansicht.y < 0.0 and kulisse.akt != _akt():
		kulisse.weiter(_akt(), rig.position)

func _name_of(u: Sim.Unit, enemy: bool) -> String:
	if enemy and u.zb == 0 and u.kind < FEIND.size() and FEIND[u.kind] != "":
		return "figuren/" + FEIND[u.kind]
	if not enemy and u.kind == Sim.DIENER:
		return "figuren/" + AUFERSTANDEN[clampi(u.look, 0, 2)]
	return super(u, enemy)

func draw(delta: float, alpha: float, moving: bool) -> void:
	if nacht != null:
		zuckt = maxf(0.0, zuckt - delta)
		_lichter(delta)
	super(delta, alpha, moving)
	if nacht != null:
		_beute()

## Sammelt alles, was leuchtet, für Boden und Kulisse.
func _lichter(delta: float) -> void:
	var n := 0
	var tag := nacht.taghell()
	licht_r = lerpf(licht_r, nacht.licht + Finster.TAG_WEIT * tag, 1.0 - exp(-(9.0 if tag > 0.5 else 5.0) * delta))
	strahl[0] = Vector4(kpos.x, kpos.z, licht_r * (1.0 + 0.012 * sin(t * 9.0)), 0.0)
	n = 1
	if nacht.kegel == Vector2.INF:
		kegel = Vector2.INF
	else:
		kegel = nacht.kegel if kegel == Vector2.INF else kegel.lerp(nacht.kegel, 1.0 - exp(-10.0 * delta))
		strahl[n] = Vector4(kegel.x, kegel.y, Finster.KEGEL, 1.0)
		n += 1
	var da := {}
	for l in nacht.laternen:
		da[l.id] = true
		var s: KrimiWelt.Lampe = lampen.get(l.id)
		if s == null:
			s = KrimiWelt.Lampe.new()
			s.f = _figure("figuren/krimi-laterne")
			s.f.sorting_offset = -2.0
			s.f.position = v3(l.pos)
			add_child(s.f)
			lampen[l.id] = s
		var an := l.an or zuckt > 0.0 and sin(zuckt * 47.0 + l.id) > 0.35 and l.pos.distance_squared_to(nacht.kp) < 260.0
		var spielt := &"warten" if an else &"aus"
		if s.f.animation != spielt:
			s.f.play(spielt)
		var ziel := Finster.LAMPE * (1.0 - 0.45 * l.biss / Finster.LAMPE_ZEIT) if an else 0.0
		s.r = lerpf(s.r, ziel, 1.0 - exp(-(7.0 if zuckt <= 0.0 else 40.0) * delta))
		var matt := 1.0 if an else 0.5
		if an and l.biss > 0.0: # flackert, solange jemand daran frisst
			matt = 0.8 + 0.2 * sin(t * 26.0)
		s.f.modulate = Color(matt, matt, matt)
		if s.r > 0.15 and n < LICHTER:
			strahl[n] = Vector4(l.pos.x, l.pos.y, s.r * (0.985 + 0.015 * matt), 1.0)
			n += 1
	for id: int in lampen.keys():
		if not da.has(id):
			lampen[id].f.queue_free()
			lampen.erase(id)
	for u in nacht.troops:
		if n < LICHTER and u.dead <= 0.0 and Finster.LEUCHTET.has(u.kind) and shows.has(u.id):
			var at: Vector3 = shows[u.id].feet
			strahl[n] = Vector4(at.x, at.z, nacht.leuchtkraft(u), 1.0 if u.kind == Sim.FEUER else 0.0)
			n += 1
	for i in range(nacht.scheine.size() - 1, -1, -1): # die neuesten zuerst
		if n >= LICHTER:
			break
		var s := nacht.scheine[i]
		strahl[n] = Vector4(s.pos.x, s.pos.y, s.r * minf(1.0, 0.35 + s.t * 2.5), 1.0)
		n += 1
	for e in nacht.enemies:
		if n >= LICHTER:
			break
		if e.fackel > 0.0 and shows.has(e.id):
			var at: Vector3 = shows[e.id].feet
			strahl[n] = Vector4(at.x, at.z, 2.6, 1.0)
			n += 1
	for i in range(n, LICHTER):
		strahl[i] = Vector4.ZERO
	kulisse.setze("licht", strahl)

func _place(u: Sim.Unit, enemy: bool, delta: float, alpha: float, moving: bool) -> void:
	super(u, enemy, delta, alpha, moving)
	var s: Show = shows.get(u.id)
	if s == null or u.dead > 0.0:
		return
	if u.an == null and u.air <= 0.0 and u.zb == 0 and (u.kind == Sim.KOLOSS and enemy or not enemy and u.kind == Sim.DIENER and u.look == 2): # Motten fliegen
		s.f.position.y += 1.5 + 0.3 * sin(t * 6.0 + u.id)
	if not enemy:
		return
	var war: float = helle.get(u.id, 0.0)
	var h := move_toward(war, 1.0 if u.lit and u.anlauf <= 0.0 or u.an != null or nacht.hell(u.pos, 0.3) else 0.0, delta * 9.0)
	helle[u.id] = h
	s.f.hell = h
	if s.f.echt != null:
		if s.hof != null: # im Dunkeln verrät ihn nichts
			s.hof.modulate.a = HOF.a * h
		(s.f.echt.material_override as ShaderMaterial).set_shader_parameter("hell", h)
	if u.kind == Sim.BOSS and u.look == 2 and s.act <= 0.05: # steht geblendet da und hält sich die Augen
		_act(s, "getroffen", 0.6)

## Im Dunkeln sind auch deine Leute matter, aber immer gut zu sehen.
func _ton(s: Show, u: Sim.Unit, enemy: bool, c: Color) -> Color:
	return c if enemy or s.flash > 0.0 or nacht.hell(u.pos, 0.6) else c * Color(0.66, 0.70, 0.86)

## Diebesgut leuchtet golden, bis zuletzt.
func _beute() -> void:
	for e in nacht.enemies:
		if e.kind == Sim.SCHLAEGER and e.look == Finster.FLIEHT and shows.has(e.id):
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
			_drop(v3(ev.from, 1.4), v3(ev.to, 1.6), Color("fff0a0"), 0.45, 0.3, 0.1)
		"wieder": # rappelt sich im Dunkeln wieder auf
			enden.erase(ev.id)
			if shows.has(ev.id):
				shows[ev.id].z.q = 0.5
				shows[ev.id].z.hv = randf_range(3.0, 5.0)
				shows[ev.id].z.wach = true
		"lampe":
			trick.staub(v3(ev.pos, 3.0), 0.8, 2)
		"lampeaus":
			trick.staub(v3(ev.pos), 1.2, 3)
		"heller":
			trick.welle(kpos, 9.0)
			kettle.jolt(2.0)
			kick = 2.0
		"stromaus":
			zuckt = 0.8
			kettle.schreck(2.2)
			shake = maxf(shake, 0.4)
		"stroman", "taghell":
			trick.welle(kpos, 22.0)
			kettle.freu(2.5)
			helfer.jubeln(2.0)
		"klau":
			_drop(kpos + Vector3(0, 3.0, 0), v3(ev.pos, 2.4), GOLD, 0.8, 0.35, 1.5)
			shake = maxf(shake, 0.15)
		"happen":
			_drop(kpos + Vector3(0, 3.0, 0), v3(ev.pos, 2.4), GOLD, 1.1, 0.3, 1.5)
		"plumps":
			trick.staub(v3(ev.pos), 3.4, 8)
			trick.beben(v3(ev.pos), 8.0, 6.0)
			shake = maxf(shake, 0.8)
		"verhaftet": # Schwups, weg ist er
			trick.staub(v3(ev.pos), 1.8, 4)
			kettle.schreck(0.8)
		"packt":
			_shout(v3(ev.pos, 5.5), 0.024)
			shake = maxf(shake, 0.6)
		"geblendet":
			trick.staub(v3(ev.pos), 3.2, 6)
			trick.welle(v3(ev.pos), 10.0)
			shake = 1.1
		"schleicht":
			trick.staub(v3(ev.pos), 3.0, 8)
		_:
			super(ev)

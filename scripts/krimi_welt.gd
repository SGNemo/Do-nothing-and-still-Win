class_name KrimiWelt
extends World
## Welt 3 im Bild: nächtliche Straße, Laternen, Gegner als Schatten mit roten Augen. Regeln stehen in krimi.gd.
## Die Lichtkreise am Boden kommen genau aus den Regeln: Was hell ist, kann getroffen werden.

const FOE: Array[String] = ["gegner-krimi-langfinger", "gegner-krimi-ganove", "gegner-krimi-motte", "boss-krimi-schattenmann"]
const FOE_RISEN: Array[String] = ["auferstanden-krimi-langfinger", "auferstanden-krimi-ganove", "auferstanden-krimi-motte"]
const LICHTER := 12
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
var figur_shader: Shader = load("res://stil/shader/nacht_figur.gdshader")

func _ready() -> void:
	super()
	cam.fov = 43.0
	schar.mat.set_shader_parameter("nacht", true)
	strahl.resize(LICHTER)
	for n: String in FOE.slice(0, 3) + FOE_RISEN + ["krimi-laterne"]:
		held[n] = load("res://stil/figuren/%s.tres" % n)

func _kulisse() -> String:
	return "krimi"

## Die Kamera schaut einen Meter über den Kessel hinweg, damit die Häuserzeile unter der Wellentafel hervorschaut.
func _ahead() -> Vector3:
	return Vector3(2.5, 0, -0.6 * kpos.z - (0.6 if trick.klein else 1.0))

## Dafür ist der Ausschnitt etwas weiter: So sieht man die Häuser, und vorn verschwinden kaum mehr Gegner hinter der Truppenleiste.
func near(on: bool, ziel := 1.0) -> void:
	super(on, ziel)
	cam.fov = 40.5 if on else 43.0 # weiter geht nicht, sonst reicht Sim.BILD nicht mehr

func dahinter(feld: Rect2) -> bool:
	if krimi == null:
		return false
	for e in krimi.alle:
		if e.dead <= 0.0 and shows.has(e.id) and feld.has_point(cam.unproject_position(shows[e.id].feet + Vector3(0, 1.2, 0))):
			return true
	return false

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
	var f := _figure("figuren/" + FOE[0]) # Bosse bei Nacht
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

func _feindkleid(s: Show, u: Sim.Unit) -> void:
	var hervor := u.chest or Sim.is_boss(u.kind)
	s.f.matt = 1.0 if hervor else 0.8
	s.f.augen = not u.chest
	if s.f.echt != null:
		s.f.echt.material_override = _nacht(s.f.echt)
		s.f.echt.material_override.set_shader_parameter("augen", 1.0 if s.f.augen else 0.0)
		s.f.echt.material_override.set_shader_parameter("matt", s.f.matt)

func fremde() -> Array[Node]:
	var out := super()
	for l: Lampe in lampen.values():
		out.append(l.f)
	return out

## Ein Boss am Ende, deshalb wechselt die Gegend hier im Weiterlaufen: Altstadt, ab Welle 4 Kinoviertel im Regen, ab Welle 7 Hafen.
func _akt() -> int:
	return mini(sim.wave % Krimi.LAENGE / 3, 2)

func _akt_verlauf() -> float:
	return (sim.wave % Krimi.LAENGE + 1.0 - clampf(sim.wave_left / sim.wave_len(), 0.0, 1.0) - kulisse.akt * 3) / (3.0 if kulisse.akt < 2 else 4.0)

func _akt_folgen(delta: float, moving: bool) -> void:
	super(delta, false)
	if moving and ansicht.y < 0.0 and kulisse.akt != _akt():
		kulisse.weiter(_akt(), rig.position)

func _farb_tempo() -> float: # nur zehn Wellen
	return 2.0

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
		var spielt := &"warten" if l.an else &"aus"
		if s.f.animation != spielt:
			s.f.play(spielt)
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
	kulisse.setze("licht", strahl)

func _place(u: Sim.Unit, enemy: bool, delta: float, alpha: float, moving: bool) -> void:
	super(u, enemy, delta, alpha, moving)
	var s: Show = shows.get(u.id)
	if s == null or u.dead > 0.0:
		return
	if u.kind == Sim.KOLOSS and enemy or not enemy and u.kind == Sim.DIENER and u.look == 2: # Motten fliegen
		s.f.position.y += 1.5 + 0.3 * sin(t * 6.0 + u.id)
	if not enemy:
		return
	var war: float = helle.get(u.id, 0.0)
	var h := move_toward(war, 1.0 if u.lit or u.emerge > 0.0 and krimi._shines(u.pos, 0.5) else 0.0, delta * 7.0)
	helle[u.id] = h
	s.f.hell = maxf(h, 0.5) if u.chest else h # das goldene Schloss glänzt auch im Dunkeln
	if s.f.echt != null:
		if s.hof != null: # im Dunkeln verrät ihn nichts
			s.hof.modulate.a = HOF.a * h
		(s.f.echt.material_override as ShaderMaterial).set_shader_parameter("hell", s.f.hell)
	if u.kind == Sim.BOSS and u.look == 2 and s.act <= 0.05: # steht geblendet da und hält sich die Augen
		_act(s, "getroffen", 0.6)

## Im Dunkeln sind auch deine Leute matter, aber immer gut zu sehen.
func _ton(s: Show, u: Sim.Unit, enemy: bool, c: Color) -> Color:
	return c if enemy or s.flash > 0.0 or krimi._shines(u.pos, 0.6) else c * Color(0.66, 0.70, 0.86)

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

class_name Kunstbild
extends Node3D
## Zeigt die Skills der vier Kessel im Kampf. Reine Darstellung, die Regeln stehen in kesselkunst.gd.
## Wie in wuerze.gd: Was dauert, liegt auf dem Boden oder hinter den Figuren, nur was kurz aufblitzt, liegt vorn.
## Ausnahme sind die dünnen Käsefäden, die im Haufen sonst niemand sähe.
## Bilder: tools/werkstatt/kesselkunst.py, gleiche Reihenfolge wie hier.

enum { TRITT, STRAHL, SCHWADEN, SCHUESSEL, SATT, FADEN, FUSS, GABEL, FORMEN }
enum { BODEN, HINTEN, VORN }
const PLATZ_JE := [16, 60, 32]

class Kurz: # etwas, das kommt und geht
	var form: int
	var von: Vector3
	var zu := Vector3.INF # fliegt im Bogen dorthin
	var bei := -1 # oder zu dieser Figur
	var size: Vector2
	var dreh := 0.0
	var spiegel := 0.0
	var t := 0.0 # unter 0: kommt erst noch
	var dur: float

var w: World
var lagen: Array[MultiMesh] = []
var voll: Array[int] = [0, 0, 0]
var kurz: Array[Kurz] = []
var t := 0.0
var faden_ab := 0.0 # ab dann hängen die Fäden, vorher fliegt die Gabel noch
var zuck := 0.0 # die Fäden zittern nach einem Treffer

func _init(world: World) -> void:
	w = world

func bereit() -> void:
	var tafel: Texture2D = load("res://stil/effekte/kesselkunst.png")
	for i in 3:
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/wuerze.gdshader")
		m.set_shader_parameter("tafel", tafel)
		m.set_shader_parameter("formen", float(FORMEN))
		m.render_priority = [World.P_RING, World.P_SCENE + 1, World.P_DROP][i]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = QuadMesh.new()
		mm.instance_count = PLATZ_JE[i]
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-5000, -5, -5000), Vector3(10000, 40, 10000))
		add_child(mi)
		lagen.append(mm)

func start() -> void:
	kurz.clear()
	faden_ab = 0.0
	for mm in lagen:
		mm.visible_instance_count = 0

func _setz(lage: int, form: int, bild: int, pos: Vector3, sx: float, sy: float, dreh := 0.0, spiegel := 0.0, deckt := 1.0) -> void:
	var i := voll[lage]
	var mm := lagen[lage]
	if i >= mm.instance_count:
		return
	mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sx, sy, 1.0)), pos))
	mm.set_instance_color(i, Color(1, 1, 1, deckt))
	mm.set_instance_custom_data(i, Color(form, bild, spiegel, dreh))
	voll[lage] = i + 1

func _neu(form: int, von: Vector3, size: Vector2, dur: float, wart := 0.0) -> Kurz:
	var z := Kurz.new()
	z.form = form
	z.von = von
	z.size = size
	z.dur = dur
	z.t = -wart
	kurz.append(z)
	return z

## Richtung auf dem Boden als Richtung im Bild
func _im(d: Vector2) -> Vector2:
	var v := World.v3(d)
	return Vector2(v.dot(w.trick.bx), v.dot(w.trick.by))

func ereignis(ev: Dictionary) -> void:
	if ev.e == "hurt" and w.sim.faden_bis > w.sim.time:
		zuck = minf(1.0, zuck + 0.12)
	if ev.e != "kesselskill":
		return
	var gr := w.shown_scale
	var topf := w.kpos + w.trick.by * 3.6 * gr
	match ev.pot:
		Sim.K_ALT:
			var d := Vector2.from_angle(ev.dir)
			var im := _im(d)
			w.kettle.kunst(d)
			var z := _neu(TRITT, w.kpos + World.v3(d) * 2.6 * gr + w.trick.by * 1.5 * gr, Vector2.ONE * 5.2 * gr, 0.42, 0.12)
			z.spiegel = 0.0 if im.x >= 0.0 else 1.0
			w.trick.stoss(im.normalized(), 0.16)
			if ev.g >= 0: # der Tritt schmeckt
				for i in 1 + ev.stufe:
					w.wuerze.zeig(Wuerze.TREFFER[ev.g], Wuerze.VORN, World.v3(ev.pos + d.rotated(randf_range(-0.9, 0.9)) * randf_range(0.0, 1.8), 1.2), 2.2 + 0.3 * ev.stufe, 0.5, Vector3.ZERO, 0.0, 0.14 + 0.05 * i)
		Sim.K_DRUCK:
			var d := Vector2.from_angle(ev.dir)
			w.kettle.kunst(d)
			# Der Strahl kommt aus dem Topf und reicht am Boden so weit wie die Regel
			var von := w.kpos + w.trick.by * 2.8 * gr
			var weg: Vector3 = w.kpos + World.v3(d) * ev.weit + w.trick.by * 0.8 - von
			var im := Vector2(weg.dot(w.trick.bx), weg.dot(w.trick.by))
			var z := _neu(STRAHL, von + weg * 0.55, Vector2(im.length() * 1.25, 4.2 + 0.9 * ev.druck), 0.6)
			z.dreh = im.angle()
			for id: int in ev.ids: # verbrüht zucken sie wie im Feuer
				w.reaktion.als(id, Reaktion.FEUER)
		Sim.K_SUPPE:
			w.kettle.kunst(Vector2.ZERO)
			for i: int in ev.ids.size():
				var z := _neu(SCHUESSEL, topf, Vector2.ONE * 2.9, 0.55, 0.12 * i)
				z.bei = ev.ids[i]
				z.zu = topf
		Sim.K_FONDUE:
			w.kettle.kunst(Vector2.ZERO)
			var sh: World.Show = w.shows.get(ev.ids[0])
			if sh != null:
				var z := _neu(GABEL, topf, Vector2.ONE * 3.6, 0.32)
				z.zu = sh.feet + w.trick.by * 1.2
			faden_ab = t + 0.3

func laufen(delta: float) -> void:
	t += delta
	zuck = maxf(0.0, zuck - delta * 3.0)
	voll.fill(0)
	match w.sim.pot:
		Sim.K_DRUCK:
			_verbruehte()
		Sim.K_SUPPE:
			_satte()
		Sim.K_FONDUE:
			_faeden()
	for i in range(kurz.size() - 1, -1, -1):
		var z := kurz[i]
		z.t += delta
		if z.t >= z.dur:
			kurz.remove_at(i)
			continue
		if z.t < 0.0:
			continue
		var k := z.t / z.dur
		var p := z.von
		var dreh := z.dreh
		if z.zu != Vector3.INF:
			if z.bei >= 0 and w.shows.has(z.bei): # sie laufen weiter, der Teller hinterher
				z.zu = w.shows[z.bei].feet + w.trick.by * 1.6
			p = z.von.lerp(z.zu, k) + w.trick.by * sin(k * PI) * 2.4
			if z.form == GABEL:
				var v := (z.zu - z.von) + w.trick.by * cos(k * PI) * PI * 2.4
				dreh = Vector2(v.dot(w.trick.bx), v.dot(w.trick.by)).angle()
		var bild := int(t * 14.0) % 8 if z.form in [SCHUESSEL, GABEL] else mini(7, int(k * 8.0))
		_setz(VORN, z.form, bild, p, z.size.x, z.size.y, dreh, z.spiegel)
	for i in 3:
		lagen[i].visible_instance_count = voll[i]

func _da(id: int) -> World.Show:
	var sh: World.Show = w.shows.get(id)
	return sh if sh != null and sh.f.visible else null

## Von Verbrühten steigt Dampf auf, hinter der Figur
func _verbruehte() -> void:
	var s := w.sim
	for e in s.enemies:
		if e.dampf > s.time and not e.gone:
			var sh := _da(e.id)
			if sh != null:
				var g := clampf(sh.mitte * 3.4 * sh.size, 2.4, 6.0)
				_setz(HINTEN, SCHWADEN, (int(t * 11.0) + e.id) % 8, sh.feet + w.trick.by * g * 0.95, g, g, 0.0, float(e.id % 2), clampf((e.dampf - s.time) * 2.0, 0.0, 1.0))

## Wer Nachschlag hatte, ist eine Weile glücklich
func _satte() -> void:
	var s := w.sim
	for u in s.troops:
		if u.satt > s.time and u.dead <= 0.0 and u.air <= 0.0:
			var sh := _da(u.id)
			if sh != null:
				var g := clampf(sh.mitte * 3.2 * sh.size, 2.8, 6.0)
				_setz(HINTEN, SATT, (int(t * 8.0) + u.id) % 8, sh.feet + w.trick.by * g * 0.85, g, g, 0.0, 0.0, clampf((u.satt - s.time) * 2.0, 0.0, 1.0))

## Käse von einem zum nächsten, jeder zum nächsten Nachbarn, damit sich nichts verknotet
func _faeden() -> void:
	var s := w.sim
	if s.faden_bis <= s.time or t < faden_ab:
		return
	var offen: Array[World.Show] = []
	for e in s.faden:
		if not e.gone:
			var sh := _da(e.id)
			if sh != null:
				offen.append(sh)
				var b := clampf(sh.wide * sh.size * 1.5, 2.0, 6.0)
				_setz(BODEN, FUSS, (int(t * 6.0) + e.id) % 8, sh.feet, b, b * 0.55)
	if offen.size() < 2:
		return
	var fest: Array[World.Show] = [offen.pop_front()]
	var auf := clampf((t - faden_ab) * 6.0, 0.0, 1.0)
	while not offen.is_empty():
		var a: World.Show
		var b: World.Show
		var bd := INF
		for x in fest:
			for y in offen:
				var d := x.feet.distance_squared_to(y.feet)
				if d < bd:
					bd = d
					a = x
					b = y
		offen.erase(b)
		fest.append(b)
		var pa := a.feet + w.trick.by * a.mitte * 1.1
		var weg := (b.feet + w.trick.by * b.mitte * 1.1 - pa) * auf
		var im := Vector2(weg.dot(w.trick.bx), weg.dot(w.trick.by))
		if im.x < 0.0: # Käse tropft immer nach unten
			pa += weg
			im = -im
			weg = -weg
		var straff := 1.0 - 0.55 * zuck * absf(sin(t * 38.0)) # ein Schlag strafft ihn kurz
		_setz(VORN, FADEN, (int(t * 7.0) + b.id) % 8, pa + weg * 0.5, im.length() * 1.2, minf(4.2, 2.8 + im.length() * 0.22) * straff, im.angle())

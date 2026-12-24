class_name Jagdbild
extends Node3D
## Zeigt, wie der Kessel vor Bossen flieht und womit sie ihn jagen. Reine Darstellung, die Regeln stehen in flucht.gd.
## Jeder große Angriff steht vorher auf dem Boden: Bahn, Kreis, Sog oder Fadenkreuz. Bewegungen des Kessels: kesselwesen.gd.

enum { BAHN, KREIS, SOG, KREUZ }
const ROT := Color("ff4a34")

var w: World
var mm: MultiMesh
var zahl := 0
var tritte := 0
var stern := 0.0
var zug := 0.0
var sog := 0.0 # weich an und aus
var sog_von := Vector2.ZERO
var sog_zu := Vector2.RIGHT

func _init(world: World) -> void:
	w = world

func bereit() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/jagd.gdshader")
	m.render_priority = World.P_RING
	mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var flach := PlaneMesh.new()
	flach.size = Vector2.ONE
	mm.mesh = flach
	mm.instance_count = 4
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-5000, -5, -5000), Vector3(10000, 20, 10000))
	add_child(mi)

func start() -> void:
	sog = 0.0
	mm.visible_instance_count = 0

## Rennt er im Western mit dem Zug rückwärts, dreht er sich auch um
func blick() -> float:
	return w.sim.heading + (PI if w.sim.flucht == Flucht.RENNT and w.sim.tempo < -0.1 else 0.0)

func _zeichen(form: int, mitte: Vector2, dreh: float, lang: float, breit: float, k: float, deckt := 1.0) -> void:
	if zahl >= mm.instance_count:
		return
	mm.set_instance_transform(zahl, Transform3D(Basis(Vector3.UP, -dreh) * Basis.from_scale(Vector3(lang, 1.0, breit)), w.v3(mitte, 0.05)))
	mm.set_instance_color(zahl, Color(ROT, deckt))
	mm.set_instance_custom_data(zahl, Color(form, k, lang, breit))
	zahl += 1

func _da(id: int) -> World.Show:
	return w.shows.get(id)

func ereignis(ev: Dictionary) -> void:
	match ev.e:
		"flucht":
			if ev.art == Flucht.RENNT:
				w.kettle.huepf(1.5 if ev.erst else 0.7, 0.42 if ev.erst else 0.28)
				if ev.erst: # vor Schreck in die Luft
					w.trick.marke(Trick.EINSCHLAG, w.kpos + w.trick.by * 5.5, 5.0, World.GOLD, 0.35, Vector3.ZERO, 0.0)
					w.helfer.ducken(1.2)
				w.trick.staub(w.kpos, 1.8, 3)
			elif ev.art == Flucht.KEUCHT:
				w.trick.staub(w.kpos, 1.6, 2)
		"hopp":
			w.kettle.huepf(1.9, 0.4, signf(ev.dir.x) * -2.5)
			w.trick.staub(w.kpos, 1.8, 3)
		"erwischt":
			w.kettle.huepf(2.6 if ev.wucht > 6.0 else 1.1, 0.5, signf(ev.dir.x) * -4.0)
			w.kettle.weh(0.9)
			var mitte := w.kpos + w.trick.by * 2.4
			w.trick.einschlag(mitte, 9.0 if ev.wucht > 6.0 else 6.0)
			w.trick.stoss(Vector2(ev.dir.x, -ev.dir.y), 0.8)
			w.trick.halt(w.kpos, 0.1 if ev.wucht > 6.0 else 0.05)
			w._splat(mitte, w.brew, 4.0, 0.7)
			w._splat(mitte, w.brew, 4.0, 0.6)
		"daneben":
			var p := w.v3(ev.pos)
			w.trick.staub(p, 2.6, 5)
			w.trick.welle(p, 6.0)
			w.trick.beben(p, 8.0, 5.0)
			w.trick.stoss(Vector2.DOWN, 0.45)
		"vorbei":
			w.trick.staub(w.v3(ev.pos), 1.4, 3)
		"bossakt":
			var s := _da(ev.id)
			if s != null and ev.akt == Flucht.STUERMT:
				w.trick.staub(s.feet, 2.4, 4)
			elif s != null and ev.akt == Flucht.BENOMMEN:
				w.trick.staub(s.feet, 2.0, 3)
				w.trick.stoss(Vector2.RIGHT, 0.35)

## Vor dem Kessel: was er gleich spielen soll
func regel() -> void:
	var sim := w.sim
	var b := sim.boss
	var zu := (b.pos - sim.kp).normalized() if b != null and not b.gone else Vector2.RIGHT
	w.kettle.fluechtet(sim.flucht, zu)

func laufen(delta: float, alpha: float, moving: bool) -> void:
	zahl = 0
	var sim := w.sim
	if w.kettle.tritte != tritte: # beim Rennen staubt jeder Schritt
		tritte = w.kettle.tritte
		if sim.flucht == Flucht.RENNT and moving and absf(sim.tempo) > 1.0:
			var nach := Vector2.from_angle(blick() + PI)
			w.trick.marke(Trick.PUFF, w.kpos + w.v3(nach * 1.2, 0.4), randf_range(1.0, 1.5), Trick.STAUB, 0.42, w.v3(nach * 2.5, 0.8), 0.0)
	var b := sim.boss
	if b != null and not b.gone and _da(b.id) != null:
		_boss(b, _da(b.id), delta, alpha, moving)
	else:
		sog = maxf(0.0, sog - delta * 4.0)
	if sog > 0.01:
		_zeichen(SOG, sog_von + sog_zu * Flucht.SOG_WEIT * 0.5, sog_zu.angle(), Flucht.SOG_WEIT, Flucht.SOG_WEIT * 1.25, sog)
	mm.visible_instance_count = zahl

func _boss(b: Sim.Unit, s: World.Show, delta: float, alpha: float, moving: bool) -> void:
	var wo := b.prev.lerp(b.pos, alpha)
	var western := w.sim.welt() == "western"
	var krimi := w.sim.welt() == "krimi"
	var saugt := false
	match b.kind:
		Sim.BOSS:
			if not western and not krimi and b.akt in [Flucht.ZIELT, Flucht.STUERMT]:
				var weg := b.goal - wo
				var k := 1.0 - b.akt_t / Flucht.STURM_ZIEL if b.akt == Flucht.ZIELT else 1.0
				if weg.length() > 1.0:
					_zeichen(BAHN, wo + weg * 0.5, weg.angle(), weg.length() + 1.0, 4.4, clampf(k, 0.0, 1.0), minf(1.0, weg.length() / 4.0))
		Sim.DECKEL when krimi: # die Obermotte stürzt geradeaus durch das Licht
			if b.akt in [Flucht.ZIELT, Flucht.STUERMT]:
				var weg := b.goal - wo
				if weg.length() > 1.0:
					_zeichen(BAHN, wo + weg * 0.5, weg.angle(), weg.length() + 1.0, 4.0, clampf(1.0 - b.akt_t / Finster.STURZ_ZIEL, 0.0, 1.0) if b.akt == Flucht.ZIELT else 1.0, minf(1.0, weg.length() / 4.0))
		Sim.DECKEL:
			if not western and b.air > 0.0 and b.look == 0:
				_zeichen(KREIS, b.goal, 0.0, 6.4, 6.4, clampf(1.0 - b.air / b.air_t, 0.0, 1.0))
		Sim.SCHLEMMER:
			if western:
				if b.akt == Flucht.ZIELT:
					_zeichen(KREUZ, b.goal, 0.0, 6.4, 6.4, clampf(1.0 - b.akt_t / Flucht.SCHUSS_ZIEL, 0.0, 1.0))
			elif b.akt in [Flucht.ZIELT, Flucht.SCHLUERFT]:
				saugt = b.akt == Flucht.SCHLUERFT
				sog_von = wo
				sog_zu = (w.sim.kp - wo).normalized()
				if saugt and moving:
					_sog(delta, wo)
	sog = move_toward(sog, 1.0 if saugt else 0.0, delta * 4.0)
	if b.akt == Flucht.BENOMMEN and moving:
		stern -= delta
		if stern <= 0.0: # Sterne kreisen um den Kopf
			stern = 0.16
			var a := randf() * TAU
			w.trick.marke(Trick.STERN, s.feet + w.trick.by * s.mitte * 2.3 + Vector3(cos(a) * 1.4, 0.0, sin(a) * 0.5), 1.1, World.GOLD, 0.5, Vector3(-sin(a) * 3.0, 0.6, 0.0))

## Alles Lose fliegt ihm ins Maul
func _sog(delta: float, wo: Vector2) -> void:
	zug -= delta
	if zug > 0.0 or w.trick.klein:
		return
	zug = 0.07
	var weit := randf_range(4.0, Flucht.SOG_WEIT)
	var von := wo + sog_zu.rotated(randf_range(-0.5, 0.5)) * weit
	var hin := (wo - von) / 0.5
	w.trick.marke(Trick.PUFF, w.v3(von, randf_range(0.4, 2.4)), randf_range(0.5, 0.9), Trick.STAUB, 0.5, w.v3(hin * 1.6, 1.0), 0.0)

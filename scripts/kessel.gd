class_name Kessel
extends MeshInstance3D
## Der laufende Kessel, aus Einzelteilen in jedem Bild neu zusammengesetzt (ein Zeichenaufruf).
## Die Füße haften am Boden, alles andere hängt an Federn: Körper, Neigung, Gesicht und Arme schwingen nach.
## Reine Darstellung. Liest nur Ort und Richtung, der Weg selbst kommt aus der Simulation.

const U := 2.0 * 2.4 / 112.0 # Meter je Zeicheneinheit
const LEG := 90.0
const APART := 13.0 # so weit bleiben die Füße seitlich von der Mitte weg, damit sich die Beine nie kreuzen
const LONG := 64.0 # länger wird ein gestrecktes Bein in der Luft nie, am Boden wenig mehr
const ARM := 53.0
const REACH_U := 80.0 # so weit wandert ein Fuß am Boden höchstens unter dem Körper durch, in Zeicheneinheiten
const FAR := 4.4 # längster Schritt in Metern, darüber macht er doppelt so viele
const VIGOR: Array[float] = [0.85, 1.0, 1.12, 1.25] # Schwung je Kesselstand

class Foot:
	var side := 1.0
	var pos := Vector2.ZERO # auf dem Boden, in Metern
	var from := Vector2.ZERO
	var swing := -1.0 # -1: steht, sonst 0 bis 1
	var up := 0.0
	var toe := 0.0
	var landed := 9.0
	var stiff := 0.0 # 1: Bein durchgestreckt

class Spring:
	var x := 0.0
	var v := 0.0
	func to(goal: float, w: float, damp: float, dt: float) -> void:
		v += ((goal - x) * w * w - 2.0 * damp * w * v) * dt
		x += v * dt

## Etwas Kleines, das von ihm wegfliegt. Ort in Zeicheneinheiten neben seinen Füßen, bleibt beim Laufen zurück.
class Wolke:
	var teil := ""
	var at := Vector2.ZERO
	var v := Vector2.ZERO
	var t := 0.0
	var dur := 0.8
	var von := 0.4 # Größe am Anfang und am Ende
	var bis := 1.2
	var rot := 0.0
	var dreh := 0.0
	var zug := 0.0 # Beschleunigung nach oben
	var farbe := Color.WHITE

static var alle := {} # Teile je Kesselbild
const FLAT: PackedVector2Array = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]

var parts := {} # die Teile dieses Kessels
var wesen: Kesselwesen # was ihn von den anderen dreien unterscheidet
var rund := 29.0 # Radius des Bauchs, auf dem das Gesicht sitzt
var wolken: Array[Wolke] = [] # Dampf, Herzen, Sterne
var feet: Array[Foot] = [Foot.new(), Foot.new()]
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var acc := Vector2.ZERO
var yaw := Spring.new()
var face := Spring.new()
var hip_x := Spring.new()
var hip_y := Spring.new()
var roll := Spring.new()
var arm: Array[Spring] = [Spring.new(), Spring.new()]
var hand: Array[Spring] = [Spring.new(), Spring.new()]
var grip: Array[float] = [0.0, 0.0] # wie sehr eine Hand gerade eine Haltung einnimmt
var hold: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var eyes := Vector2(0.3, 0.0)
var phase := 0.0
var takt := -1.0 # Schläge seit Beginn der Musik, setzt main.gd in jedem Bild. Unter 0: keine Musik, er läuft im selben Tempo weiter
var beat_goal := 0.5 # Sekunden je Schlag des laufenden Stücks, setzt main.gd
var beat_time := 0.5 # dasselbe, weich nachgezogen, damit er beim Stückwechsel nicht ruckt
var beat := 0.0 # eigene Taktuhr, zieht weich zur Musik
var steps := 1.0 # Schritte je zwei Schläge
var duty := 0.58 # Anteil des Schrittzyklus, den ein Fuß am Boden steht
var walking := false
var fresh := true
var t := 0.0
var stand := 0.0
var trick := -1
var trick_t := 0.0
var last_trick := -1
var next_trick := 1.4
var skip := 0.0 # Hüpfer beim Laufen
var next_skip := 5.0
var blink := 2.0
var laune := "" # "freu", "schreck", "weh" oder leer
var laune_t := 0.0
var last := false # etwas Schweres sitzt auf ihm drauf
var aus := false # verloren
var leben := 1.0 # 0 bis 1, setzt world.gd. Davon hängen Blessuren und Müdigkeit ab
var tiefst := 1.0 # so schlecht ging es ihm in diesem Run schon, geheilte Stellen tragen ein Pflaster
var saft := Color.WHITE # Farbe des Suds, tropft aus den Rissen
var stage := 0
var tritt := -1.0 # 0 bis 1: er tritt gerade nach jemandem, nur gezeichnet, der Schritt läuft darunter weiter
var tritt_d := Vector2.RIGHT
# Flucht vor einem Boss, setzt jagdbild.gd. Der Gang der Beine bleibt derselbe, nur viel hastiger
var jagd := 0 # Flucht.GEHT, RENNT, KEUCHT oder SCHNAUFT
var hetze := 0.0 # weich: 1, solange er rennt
var jagd_t := 0.0 # seit wann es so ist
var jaeger := Vector2.RIGHT # Richtung zum Boss, am Boden
var tritte := 0 # zählt jedes Aufsetzen, für den Staub
var luft := 1.0 # Hüpfer mit dem ganzen Körper, 0 bis 1
var luft_dur := 0.3
var luft_hoch := 0.0
var schweiss := 0.0
var nur_topf := false # ohne Arme und Beine und ohne Marotten, für die kleinen Bilder im Regal
var size := 1.0
var tint := Color.WHITE
var blitz := 0.0 # leuchtet nach einem Treffer auf, 0 bis 1
var mat := ShaderMaterial.new()
var am := ArrayMesh.new()
var vs := PackedVector3Array()
var uv := PackedVector2Array()
var uw := PackedVector2Array()
var cs := PackedColorArray()
var ix := PackedInt32Array()
var tf := Transform2D()

func _init() -> void:
	if alle.is_empty():
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://stil/kessel/teile.json"))
		for bild: String in d:
			var atlas := Vector2(d[bild].groesse[0], d[bild].groesse[1])
			var p := {}
			for n: String in d[bild].teile: # Ecken und Bildausschnitt vorab ausrechnen
				var r: Array = d[bild].teile[n]
				var a := Vector2(-r[4], r[5]) / 4.0
				var b := a + Vector2(r[2], -r[3]) / 4.0
				var u0 := Vector2(r[0], r[1]) / atlas
				var u1 := Vector2(r[0] + r[2], r[1] + r[3]) / atlas
				p[n] = [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y), PackedVector2Array([u0, Vector2(u1.x, u0.y), u1, Vector2(u0.x, u1.y)])]
			alle[bild] = p
	mat.shader = load("res://scripts/kessel.gdshader")
	mesh = am
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-160, -60, -1), Vector3(320, 260, 2))
	sorting_offset = 1.0
	sorting_use_aabb_center = false
	feet[0].side = -1.0

func reset(bild: String, heading: float) -> void:
	mat.set_shader_parameter("bild", load("res://stil/kessel/%s.png" % bild))
	parts = alle[bild]
	wesen = Kesselwesen.fuer(bild, self)
	rund = wesen.rund
	wolken.clear()
	fresh = true
	yaw.x = heading
	yaw.v = 0.0
	trick = -1
	stand = 0.0
	laune = ""
	laune_t = 0.0
	last = false
	aus = false
	tritt = -1.0
	leben = 1.0
	tiefst = 1.0
	jagd = 0
	hetze = 0.0
	luft = 1.0

## Kurze Gefühle, nur im Gesicht. Der Gang bleibt, wie er ist. Schmerz und Schreck unterbrechen die Freude nicht.
func freu(sek: float) -> void:
	_fuehl("freu", sek)

## Sein Skill löst aus, siehe kesselkunst.gd
func kunst(d: Vector2) -> void:
	wesen.kunst(d)

func schreck(sek: float) -> void:
	if laune != "freu":
		_fuehl("schreck", sek)

func weh(sek: float) -> void:
	wesen.getroffen()
	if laune != "freu":
		_fuehl("weh", sek)

func _fuehl(was: String, sek: float) -> void:
	laune_t = maxf(laune_t, sek) if laune == was else sek
	laune = was

## Er wird gejagt, ist außer Atem oder schnauft durch
func fluechtet(zustand: int, zum_boss: Vector2) -> void:
	jaeger = zum_boss
	if zustand != jagd:
		jagd = zustand
		jagd_t = 0.0
		if trick >= 0:
			_end_trick()

## Hüpfer mit allem, was er hat: vor Schreck, zur Seite oder weil ihn etwas getroffen hat. dreh: so sehr kippt er dabei
func huepf(hoch: float, dauer: float, dreh := 0.0) -> void:
	luft = 0.0
	luft_dur = dauer
	luft_hoch = hoch
	hip_y.v += 120.0
	roll.v += dreh

## Welche Miene gerade gilt: Gefühl, dann Last auf dem Kopf, dann die Flucht, dann Erschöpfung.
func _miene() -> String:
	if aus:
		return "aus"
	if laune != "":
		return laune
	if last:
		return "last"
	if jagd == Flucht.RENNT:
		return "schreck"
	if jagd == Flucht.KEUCHT:
		return "matt"
	return "matt" if leben < 0.3 else ""

## Stoß von innen, wenn der Kessel etwas ausspuckt.
func jolt(k: float) -> void:
	wesen.stoss(k)
	hip_y.v -= 95.0 * k
	roll.v += randf_range(-1.0, 1.0) * k

## Schlag von außen: Er taumelt zur Seite (-1 nach links, 1 nach rechts) und leuchtet kurz auf.
func hieb(seite: float, wucht: float) -> void:
	hip_x.v += seite * 190.0 * wucht
	hip_y.v -= 60.0 * wucht
	roll.v -= seite * 5.5 * wucht
	blitz = maxf(blitz, 0.35 + 0.65 * wucht)

## Oberkante des Topfs in der Welt.
func top() -> Vector3:
	return global_transform * Vector3(hip_x.x - sin(roll.x) * 42.0, hip_y.x + 42.0, 0)

func update(delta: float, at: Vector3, heading: float, now_stage: int, now_size: float, basis_: Basis) -> void:
	var p := Vector2(at.x, at.z)
	stage = now_stage
	size = now_size
	var k := U * size
	if fresh or p.distance_to(pos) > 6.0:
		fresh = false
		pos = p
		vel = Vector2.ZERO
		var d := Vector2.from_angle(yaw.x)
		for f in feet:
			f.pos = p + d.orthogonal() * -f.side * 15.0 * k
			f.swing = -1.0
		hip_y.x = 56.0
	delta = clampf(delta, 0.001, 0.12)
	jagd_t += delta
	luft = minf(1.0, luft + delta / luft_dur)
	at.y += luft_hoch * 4.0 * luft * (1.0 - luft) * size
	_schwitzen(delta, basis_)
	laune_t -= delta
	if laune_t <= 0.0:
		laune = ""
	tiefst = minf(tiefst, leben)
	blitz = maxf(0.0, blitz - delta * 5.5)
	mat.set_shader_parameter("blitz", blitz * blitz)
	var v := (p - pos) / delta
	pos = p
	beat_time = lerpf(beat_time, beat_goal, 1.0 - exp(-delta * 5.0))
	if takt >= 0.0: # höchstens einen Schlag daneben, denn jeder zweite Schlag ist ein Schritt
		beat += delta / beat_time
		beat += wrapf(takt - beat, -1.0, 1.0) * minf(1.0, delta * 4.0)
	else:
		beat += delta / beat_time
	var n := ceili(delta / 0.017)
	var dt := delta / n
	var start := p - v * delta
	for i in n:
		_step(dt, start + v * dt * (i + 1), v, heading, k)
	pos = p
	_wehen(delta, v * delta / k, basis_)
	wesen.leben(delta)
	if tritt >= 0.0:
		tritt += delta / 0.5
		tritt = -1.0 if tritt >= 1.0 else tritt
	global_transform = Transform3D(basis_.scaled_local(Vector3.ONE * k), at)
	_build(basis_, k)

## Lässt etwas los. at im Topf (0/0 ist die Unterkante in der Mitte), v in Zeicheneinheiten je Sekunde.
func wolke(teil: String, at: Vector2, v_: Vector2, dur: float, von := 0.4, bis := 1.2, zug := 0.0, dreh := 0.0) -> Wolke:
	var w := Wolke.new()
	w.teil = teil
	w.at = Transform2D(roll.x, Vector2(hip_x.x, hip_y.x)) * at
	w.v = v_
	w.dur = dur
	w.von = von
	w.bis = bis
	w.zug = zug
	w.dreh = dreh
	if wolken.size() < 28:
		wolken.append(w)
	return w

## Was losgelassen ist, bleibt in der Welt stehen, während er weiterläuft.
func _wehen(delta: float, weg: Vector2, cam: Basis) -> void:
	var fort := Vector2(weg.x * cam.x.x + weg.y * cam.x.z, weg.x * cam.y.x + weg.y * cam.y.z)
	for i in range(wolken.size() - 1, -1, -1):
		var w := wolken[i]
		w.t += delta
		if w.t >= w.dur:
			wolken.remove_at(i)
			continue
		w.v.y += w.zug * delta
		w.v *= exp(-delta * 1.6)
		w.at += w.v * delta - fort * 0.5 # nur halb, sonst ist der Dampf beim Gehen sofort aus dem Bild
		w.rot += w.dreh * delta

## Auf der Flucht fliegt der Schweiß nach hinten weg, danach dampft der Atem.
func _schwitzen(delta: float, cam: Basis) -> void:
	if last or aus or jagd == Flucht.GEHT:
		return
	schweiss -= delta
	var weg := Vector2(vel.x * cam.x.x + vel.y * cam.x.z, vel.x * cam.y.x + vel.y * cam.y.z).normalized()
	if jagd == Flucht.RENNT and schweiss <= 0.0:
		schweiss = 0.11
		wolke("perle", Vector2(randf_range(-20.0, 20.0), randf_range(26.0, 44.0)), -weg * randf_range(60.0, 120.0) + Vector2(0, randf_range(40.0, 90.0)), 0.5, 1.5, 0.9, -260.0)
	elif jagd == Flucht.KEUCHT and schweiss <= 0.0: # bei jedem Ausatmen eine Wolke
		schweiss = ATEM
		var s := signf(face.x) if absf(face.x) > 0.05 else 1.0
		wolke("dampf", Vector2(rund * sin(face.x) + s * 6.0, wesen.mund_y - 2.0), Vector2(s * 70.0, 6.0), 0.55, 0.35, 1.15, 24.0)

# ---------------------------------------------------------------- Bewegung

const ATEM := 0.52 # Sekunden je Atemzug, wenn er keucht

func _step(dt: float, p: Vector2, v: Vector2, heading: float, k: float) -> void:
	t += dt
	var before := vel
	vel = vel.lerp(v, 1.0 - exp(-dt * 12.0))
	acc = acc.lerp((vel - before) / dt, 1.0 - exp(-dt * 8.0))
	var speed := vel.length()
	var vigor := VIGOR[stage]
	hetze = move_toward(hetze, 1.0 if jagd == Flucht.RENNT and speed > 1.5 else 0.0, dt * 5.0)
	if not walking: # im Stehen dreht er sich halb zum Publikum
		heading = atan2(0.92, 0.4 if cos(heading) >= 0.0 else -0.4)
	yaw.to(yaw.x + wrapf(heading - yaw.x, -PI, PI), 5.0, 0.5, dt)
	var d := Vector2.from_angle(yaw.x)
	var side := Vector2(-d.y, d.x)
	var was := walking
	walking = speed > (0.3 if walking else 0.55)
	if walking != was:
		if walking: # der hintere Fuß geht zuerst
			phase = duty if (feet[0].pos - feet[1].pos).dot(d) < 0.0 else duty - 0.5
			_end_trick()
		else:
			stand = 0.0
			next_trick = randf_range(0.9, 1.8)
			roll.v -= signf(d.x) * 2.2 * vigor # der Schwung trägt weiter
			hip_y.v -= 40.0
			trick = 6 if absf(d.x) > 0.3 else 3
			trick_t = 0.0
	if walking:
		skip = maxf(0.0, skip - dt)
		next_skip -= dt
		if next_skip <= 0.0:
			next_skip = randf_range(5.0, 9.0)
			skip = 1.5
	_step_feet(dt, p, speed, d, side, k)
	# Körper
	var lat := 0.0 # seitliches Wiegen, positiv zur eigenen rechten Seite
	var hy := 57.0
	var lean := 0.0 # nach vorn
	var bob := phase * TAU
	if walking:
		# Storchenschritt nach dem Vorbild der Person: hoch hinaus, solange das Bein vorn steht, dann tief hineinfallen
		var u := fmod(phase * 2.0, 1.0)
		var big := clampf(speed / 2.2, 0.35, 1.0)
		lat = -sin(bob) * 6.0 * vigor
		hy = lerpf(60.0, _key(u, HIP), big) + (6.0 if skip > 0.0 else 0.0)
		lean = _key(u, LEAN) * big * vigor
		if hetze > 0.0: # tief geduckt nach vorn, der Körper bleibt fast ruhig, die Beine wirbeln
			hy = lerpf(hy, 51.0 + 4.0 * sin(bob * 2.0), hetze)
			lean = lerpf(lean, 0.46 + 0.05 * sin(t * 19.0), hetze)
			lat = lerpf(lat, 0.0, hetze * 0.6)
	else:
		stand += dt
		lat = sin(t * 0.9) * 7.0 # Gewicht wandert von einem Bein aufs andere
		hy = 53.0 - cos(beat * PI) * 1.6 - absf(cos(t * 0.9)) * 2.0
	var goal_face := _face_goal(d) * (1.0 if walking else 1.8)
	var look := Vector2(0.32, 0.14 + 0.1 * sin(t * 0.7))
	for i in 2:
		hold[i] = Vector2.INF
	var arm_goal := [0.0, 0.0]
	var wide_ := [-signf(side.x), signf(side.x)]
	if walking:
		var big := clampf(speed / 2.2, 0.35, 1.0) * minf(vigor, 1.1)
		for i in 2: # der Arm gegenüber dem gehobenen Bein geht mit nach vorn
			var q := fmod(phase + (1 - i) * 0.5, 1.0)
			var lift := _key((q - 0.5) * 2.0, REACH) if q >= 0.5 else 0.0
			arm_goal[i] = lerpf(-0.55, 1.45 if feet[i].side * side.y < 0.3 else 1.05, lift) * big
	if not walking and not last and not aus and not nur_topf and (jagd == Flucht.KEUCHT or jagd == Flucht.SCHNAUFT and jagd_t < 2.6):
		var s := signf(jaeger.x) if absf(jaeger.x) > 0.2 else 1.0
		var near := 0 if s * side.x < 0.0 else 1
		var h := wesen.keucht(jagd_t, s, near, wide_) if jagd == Flucht.KEUCHT else wesen.schnauft(jagd_t, s, near, wide_)
		hy = 53.0 + h.hy
		lat = h.lat
		lean = h.lean
		look = h.look
		goal_face = 0.55 * s
		stand = 0.0
		trick = -1
	elif trick >= 0:
		trick_t += dt
		var q := trick_t
		var s := signf(face.x) if absf(face.x) > 0.05 else 1.0
		var near := 0 if s * side.x < 0.0 else 1 # Arm auf der Seite, zu der er schaut
		var wide := [-signf(side.x), signf(side.x)] # auf welcher Bildseite liegt welcher Arm
		match trick:
			0: # Ausschau halten, Hand an der Stirn
				goal_face = 1.05 * sin(q * 1.9) * signf(d.x)
				near = 0 if d.x * side.x < 0.0 else 1
				hold[near] = Vector2(rund * sin(face.x) + signf(d.x) * 9.0, 33.0)
				lean = 0.12
				look = Vector2(0.4 * signf(goal_face), 0.1)
			1: # Hände in die Hüften, mit dem Fuß tippen
				for i in 2:
					hold[i] = Vector2(wide[i] * 31.0, 5)
				feet[near].toe = 0.75 * maxf(0.0, sin(q * 10.0))
				look = Vector2(-0.25, 0.35)
				lat = -feet[near].side * 9.0
			2: # ein Bein ausschütteln und dabei balancieren
				var on := smoothstep(0.0, 0.35, q) * smoothstep(2.4, 2.0, q)
				feet[near].up = on * (24.0 + 5.0 * sin(q * 25.0))
				feet[near].toe = on * (0.5 + 0.5 * sin(q * 25.0 + 1.0))
				lat = -feet[near].side * 13.0 * on
				lean = -0.16 * on
				for i in 2:
					arm_goal[i] = (1.9 + 0.5 * sin(q * 13.0 + i * 2.0)) * on * (1.0 if i == near else -1.0)
				look = Vector2(0.2, -0.4)
			3: # Tänzchen im Stand
				lat = 13.0 * sin(q * 5.2)
				hy = 52.0 + 8.0 * absf(cos(q * 5.2))
				for i in 2:
					arm_goal[i] = 1.2 * sin(q * 5.2 + 0.6)
			4: # strecken, gähnen, zusammensacken
				var on := smoothstep(0.0, 0.5, q) * smoothstep(1.7, 1.5, q)
				hy = 55.0 + 13.0 * on - 14.0 * smoothstep(1.6, 1.8, q) * smoothstep(2.6, 2.2, q)
				if q < 1.6:
					for i in 2:
						hold[i] = Vector2(wide[i] * 26.0, 64)
				lean = -0.1 * on
			5: # an der Seite kratzen
				hold[near] = Vector2(s * (6.0 + 5.0 * sin(q * 17.0)), 6.0 + 3.0 * cos(q * 17.0))
				look = Vector2(0.1, -0.5)
				lean = 0.06
			6: # nach dem Anhalten: vornüber kippen und mit den Armen rudern
				var on := smoothstep(1.3, 0.8, q)
				for i in 2:
					var w := q * 13.0 + i * PI
					hold[i] = Vector2(feet[i].side * -side.x * 27.0 + cos(w) * 34.0 * signf(d.x), 24.0 + sin(w) * 34.0) if q < 1.0 else Vector2.INF
				lean = 0.3 * on * cos(q * 5.0)
				look = Vector2(0.4, -0.4)
			_: # die Marotten der einzelnen Kessel
				var h := wesen.marotte(trick, q, s, near, wide)
				hy += h.hy
				lat += h.lat
				lean = h.lean
				look = h.look
				if h.vorn:
					goal_face = 0.0
		if trick_t > (DAUER[trick] if trick < DAUER.size() else wesen.dauer(trick)):
			_end_trick()
	elif not walking and stand > next_trick and not nur_topf:
		var pick := randi() % wesen.tricks.size()
		trick = wesen.tricks[pick] if wesen.tricks[pick] != last_trick else wesen.tricks[(pick + 1) % wesen.tricks.size()]
		last_trick = trick
		trick_t = 0.0
	elif hetze > 0.4 and not last:
		wesen.flieht(wide_, signf(d.x) if absf(d.x) > 0.2 else 1.0)
		if fmod(jagd_t, 2.1) > 1.35: # Blick über die Schulter: Ist er noch da?
			goal_face = _face_goal(jaeger)
	else:
		wesen.haende(wide_)
	face.to(goal_face, 8.0, 0.45, dt)
	eyes = eyes.lerp(Vector2(look.x * (signf(face.x) if trick != 0 else 1.0), look.y), 1.0 - exp(-dt * 10.0))
	hip_x.to(lat * side.x + d.x * (1.5 if walking else 0.0), 11.0, 0.4, dt)
	hip_y.to(hy, 21.0 if walking else 17.0, 0.36, dt)
	var sway := lat * side.x
	roll.to(clampf(-d.x * lean - 0.021 * sway + acc.x * 0.035 * (1.0 - hetze), -0.42 - 0.12 * hetze, 0.42 + 0.12 * hetze), 14.0 if walking else 11.0, 0.34, dt)
	for i in 2:
		arm[i].to(arm_goal[i], 12.0 if walking else 8.5, 0.62 if walking else 0.28, dt)
		hand[i].to(arm[i].x, 14.0, 0.5 if walking else 0.3, dt)
		grip[i] = move_toward(grip[i], 1.0 if hold[i] != Vector2.INF else 0.0, dt * 5.0)
	blink -= dt
	if blink < -0.13:
		blink = randf_range(1.2, 4.0)

const DAUER: Array[float] = [3.2, 2.6, 2.4, 2.4, 2.8, 1.9, 1.4]

# Kurven über einen Schritt, abgelesen aus dem Video: Zeitpunkt, Wert
const HIP: Array[float] = [0.0, 54.0, 0.12, 48.0, 0.28, 60.0, 0.5, 73.0, 0.78, 72.0, 0.91, 63.0, 1.0, 54.0]
const LEAN: Array[float] = [0.0, 0.16, 0.12, 0.2, 0.32, 0.0, 0.52, -0.17, 0.78, -0.1, 1.0, 0.16]
const REACH: Array[float] = [0.0, 0.1, 0.2, 0.25, 0.5, 1.0, 0.84, 1.0, 1.0, 0.45]
const AHEAD: Array[float] = [0.0, 0.0, 0.18, 0.48, 0.3, 0.74, 0.45, 1.42, 0.76, 1.5, 1.0, 1.0] # 0: hinten, 1: Landepunkt
const RISE: Array[float] = [0.0, 0.0, 0.1, 17.0, 0.27, 44.0, 0.45, 51.0, 0.76, 47.0, 1.0, 0.0]
const TOE: Array[float] = [0.0, -0.8, 0.16, -1.0, 0.32, -0.45, 0.45, 0.75, 0.8, 0.85, 1.0, 0.6]
const STIFF: Array[float] = [0.0, 0.9, 0.12, 0.2, 0.27, 0.0, 0.45, 1.0, 1.0, 1.0] # Bein in der Luft: 0 angewinkelt, 1 durchgestreckt
const STAND: Array[float] = [0.0, 1.0, 0.1, 0.35, 0.3, 0.95, 1.0, 1.0] # Bein am Boden: federt kurz ein, drückt dann durch

static func _key(x: float, k: Array[float]) -> float:
	for i in range(2, k.size(), 2):
		if x <= k[i]:
			return lerpf(k[i - 1], k[i + 1], smoothstep(k[i - 2], k[i], x))
	return k[-1]

func _end_trick() -> void:
	trick = -1
	stand = 0.0
	next_trick = randf_range(0.8, 2.6)
	for f in feet:
		if f.swing < 0.0:
			f.up = 0.0

## Wohin zeigt das Gesicht auf dem runden Bauch? 0 ist zur Kamera, plus ist rechts.
## Bleibt auch beim Weglaufen am Rand sichtbar und wandert beim Wenden vorn herum.
func _face_goal(d: Vector2) -> float:
	var a := atan2(d.x, d.y)
	var b := absf(a)
	var s := signf(a)
	if b > 2.6 and absf(face.x) > 0.3:
		s = signf(face.x)
	return s * (b * 0.52 if b < PI * 0.5 else lerpf(0.82, 1.12, b / (PI * 0.5) - 1.0))

func _step_feet(dt: float, p: Vector2, speed: float, d: Vector2, side: Vector2, k: float) -> void:
	# Auf jedem zweiten Schlag setzt ein Fuß auf, auf dem Schlag dazwischen steht das andere Bein vorn in der Luft.
	# Die Schrittlänge folgt aus dem Lauftempo, deshalb rutschen die Füße nicht.
	var pace := 0.25 / beat_time
	if walking:
		var weit := FAR * size * (1.0 - 0.55 * hetze) # auf der Flucht lieber viele kleine Schritte
		if speed * 0.5 / (pace * steps) > weit:
			steps *= 2.0
		elif steps > 1.0 and speed * 0.5 / (pace * steps) < weit * 0.42:
			steps *= 0.5
	var late := wrapf(beat * 0.25 * steps - phase, -0.25, 0.25) # so viel fehlt ihm bis zum Takt
	var rate := pace * steps * (1.0 + clampf(late * 4.0, -0.25, 0.25)) # volle Schritte je Sekunde
	var stride := speed / (2.0 * rate)
	duty = clampf(REACH_U * 0.5 * k / maxf(stride, 0.01), 0.4, 0.58)
	var ahead := stride * duty * 0.8 # so weit vor dem Körper setzt der Fuß auf
	if walking:
		phase = fmod(phase + rate * dt, 1.0)
	for i in 2:
		var f := feet[i]
		f.landed += dt
		var goal: Vector2
		if walking:
			var q := fmod(phase + i * 0.5, 1.0)
			if q < duty and (f.swing < 0.0 or q < 0.3):
				if f.swing >= 0.0:
					_land(f)
				_keep_apart(f, p, side, k)
				_rest_toe(f, dt)
				var push := smoothstep(duty * 0.65, duty, q) # hinten auf die Zehen, bevor er abhebt
				f.toe = lerpf(f.toe, -0.95, push * 0.6)
				f.up = 9.0 * push
				f.stiff = _key(q / duty, STAND)
				continue
			if f.swing < 0.0:
				f.swing = 0.0
				f.from = f.pos
			f.swing = maxf(f.swing, (q - duty) / (1.0 - duty))
			goal = p + vel * (1.0 - q) / maxf(rate, 0.05) + d * ahead + side * f.side * APART * k
		else:
			f.stiff = move_toward(f.stiff, 0.0, dt * 4.0)
			goal = p + side * f.side * 17.0 * k + d * f.side * 5.0 * k
			if f.swing < 0.0:
				var other := feet[1 - i]
				if other.swing < 0.0 and f.pos.distance_to(goal) > 0.5 * size and f.pos.distance_to(goal) >= other.pos.distance_to(p + side * other.side * 17.0 * k + d * other.side * 5.0 * k) - 0.01:
					f.swing = 0.0
					f.from = f.pos
				else:
					if not trick in [1, 2, Kesselwesen.TOBEN]:
						_rest_toe(f, dt)
						f.up = move_toward(f.up, 0.0, dt * 120.0)
					_keep_apart(f, p, side, k)
					continue
			f.swing += dt / 0.4
			if f.swing >= 1.0:
				f.pos = goal
				_land(f)
				continue
		var s := f.swing
		if walking:
			var big := clampf(speed / 2.2, 0.35, 1.0)
			var back := (f.from - p).dot(d)
			var front := (goal - p).dot(d) if s > 0.95 else ahead
			var e := _key(s, AHEAD)
			# Über den Landepunkt hinaus wirft er das Bein immer gleich weit, auch bei kurzen, schnellen Schritten.
			var kick := maxf(0.0, e - 1.0) * 2.0 * maxf((front - back) * 0.5, 64.0 * k - front) * big * lerpf(0.1, 1.0, absf(d.x))
			f.pos = p + d * (lerpf(back, front, minf(e, 1.0)) + kick) + side * f.side * (APART + 5.0 * sin(PI * s)) * k
			var rise := _key(s, RISE) * big
			# Zur Kamera hin liegt der Boden im Bild tiefer. Etwas mehr heben, sonst sieht der Tritt nach vorn flach aus.
			f.up = rise * (1.15 if skip > 0.0 else 1.0) + clampf((f.pos.y - p.y) * 0.8 / k, 0.0, 60.0) * lerpf(0.75, 0.55, absf(d.x)) * rise / 50.0
			f.toe = _key(s, TOE)
			f.stiff = _key(s, STIFF)
			continue
		# erst die Ferse hoch, dann das Bein weit nach vorn werfen, dann aufklatschen
		var e := smoothstep(0.02, 0.78, s) * 1.1 - 0.1 * smoothstep(0.78, 1.0, s)
		f.pos = f.from.lerp(goal, e) + side * f.side * sin(PI * s) * 6.0 * k # im Bogen am Standbein vorbei
		_keep_apart(f, p, side, k)
		var high := (22.0 if walking else 13.0) * (1.5 if skip > 0.0 and walking else 1.0)
		f.up = high * pow(sin(PI * pow(s, 1.15)), 0.8) * (1.0 + 0.4 * s)
		f.toe = lerpf(-1.1, 0.85, smoothstep(0.1, 0.65, s)) * smoothstep(0.0, 0.12, s)

## Dreht sich der Körper über einen Fuß hinweg, rutscht der Fuß auf seine Seite zurück.
func _keep_apart(f: Foot, p: Vector2, side: Vector2, k: float) -> void:
	var off := (f.pos - p).dot(side) * f.side
	if off < APART * 0.8 * k:
		f.pos += side * f.side * (APART * 0.8 * k - off)

func _land(f: Foot) -> void:
	tritte += 1
	f.swing = -1.0
	f.up = 0.0
	f.landed = 0.0
	hip_y.v -= 55.0 * VIGOR[stage] * (1.0 - 0.8 * hetze)

func _rest_toe(f: Foot, dt: float) -> void:
	f.toe = lerpf(f.toe, 0.0, 1.0 - exp(-dt * 22.0))

# ---------------------------------------------------------------- Zeichnen

func _build(cam: Basis, k: float) -> void:
	vs.clear()
	uv.clear()
	uw.clear()
	cs.clear()
	ix.clear()
	var d := Vector2.from_angle(yaw.x)
	var side := Vector2(-d.y, d.x)
	var hip := Vector2(hip_x.x, hip_y.x)
	var sq := clampf(1.0 + hip_y.v * 0.0009 + 0.012 * sin(t * 2.6), 0.87, 1.13)
	var body := Transform2D(roll.x, hip) * Transform2D(0.0, Vector2(1.0 / sq, sq) * wesen.dick, 0.0, Vector2.ZERO)
	var near := 1 if side.y > 0.0 else 0
	var fs := clampf(d.x * 1.15, -1.0, 1.0) # wohin die Schuhe zeigen
	fs = signf(fs) * maxf(0.5, absf(fs))
	# Die Beine sitzen am Bauch in derselben Reihenfolge wie die Füße im Bild. So kreuzen sie sich auch im Wenden nicht.
	var gone := feet[1].pos - feet[0].pos
	var order := clampf((gone.x * cam.x.x + gone.y * cam.x.z) / k / 26.0, -1.0, 1.0)
	for i: int in [1 - near, near]:
		if tritt >= 0.0 and i == near:
			_kick(feet[i], order * (i * 2 - 1), body, d, side, cam, k)
		else:
			_leg(feet[i], order * (i * 2 - 1), body, d, side, fs, cam, k)
		if i != near:
			_arm(i, body, d, side)
	var haut := tint
	tint *= wesen.haut
	tf = body
	wesen.dahinter()
	_part("saum")
	_part("sud%d%d" % [stage, int(t * [3.0, 5.0, 8.0, 11.0][stage]) % 6])
	wesen.darin()
	_part("bauch")
	if parts.has("tropf%d" % stage):
		_part("tropf%d" % stage)
	wesen.darauf()
	_blessuren()
	if wesen.griff > 0.0:
		for s: float in [-1.0, 1.0]:
			_part("griff", Vector2(s * wesen.griff, wesen.griff_y))
	_face()
	wesen.davor()
	tint = haut
	_arm(near, body, d, side)
	tf = body
	wesen.obenauf()
	tf = Transform2D()
	for w in wolken:
		var u := w.t / w.dur
		_part(w.teil, w.at, w.rot, Vector2.ONE * lerpf(w.von, w.bis, u) * minf(1.0, (1.0 - u) * 3.5), w.farbe)
	am.clear_surfaces()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = vs
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uw
	a[Mesh.ARRAY_COLOR] = cs
	a[Mesh.ARRAY_INDEX] = ix
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)

func _leg(f: Foot, hang: float, body: Transform2D, d: Vector2, side: Vector2, fs: float, cam: Basis, k: float) -> void:
	if nur_topf:
		return
	var a := body * Vector2(hang * 14.0 * (1.0 - 0.65 * absf(d.x)), 1.0 - f.side * side.y * 2.5)
	var off := Vector3(f.pos.x - pos.x, 0, f.pos.y - pos.y)
	var b := Vector2(off.dot(cam.x), off.dot(cam.y)) / k + Vector2(0, f.up)
	var ankle := b + Vector2(-2.5 * fs, 9.0)
	var gap := ankle - a
	var limit := LONG if f.swing >= 0.0 else LONG + 6.0
	if gap.length() > limit: # der Fuß bleibt am Bein, statt es in die Länge zu ziehen
		var back := gap - gap.limit_length(limit)
		b -= back
		ankle -= back
		gap -= back
	var bend := sqrt(maxf(LEG * LEG - gap.length_squared(), 0.0)) * (0.5 if walking else 0.36)
	var most := lerpf(23.0, 40.0, absf(d.x))
	bend = most * tanh(bend / most) * (1.0 - 0.92 * f.stiff) # Gummibein, faltet sich nie eng zusammen
	var out := clampf(d.x * 1.7 + hang * 0.75, -1.0, 1.0)
	var knee := (a + ankle) * 0.5 + Vector2(-gap.y, gap.x).normalized() * bend * out
	tf = Transform2D()
	var mid := (a + ankle) * 0.5
	_hose(_curve(a, mid + (knee - mid) * 1.75, ankle, 11), 6.4)
	_part("schuh", b, f.toe * signf(fs), Vector2(fs, 1.0) * 1.3 * (1.0 + 0.3 * maxf(0.0, d.y) * clampf(f.up / 50.0, 0.0, 1.0)))

## Das vordere Bein holt aus und tritt zu. Der Fuß selbst bleibt, wo ihn der Gang braucht.
func _kick(f: Foot, hang: float, body: Transform2D, d: Vector2, side: Vector2, cam: Basis, k: float) -> void:
	var war := [f.pos, f.up, f.toe, f.stiff, f.swing]
	var aus_ := smoothstep(0.0, 0.18, tritt) * (1.0 - smoothstep(0.2, 0.36, tritt)) # erst nach hinten
	var hin := smoothstep(0.2, 0.36, tritt) * (1.0 - smoothstep(0.65, 1.0, tritt))
	f.pos = f.pos.lerp(pos - tritt_d * 26.0 * k, aus_).lerp(pos + tritt_d * 62.0 * k, hin)
	f.up = lerpf(lerpf(f.up, 20.0, aus_), 40.0, hin)
	f.toe = lerpf(lerpf(f.toe, -0.9, aus_), 0.75, hin)
	f.stiff = maxf(f.stiff * (1.0 - hin), hin)
	f.swing = 0.5
	var fs := signf(tritt_d.x if tritt_d.x != 0.0 else 1.0) * maxf(0.5, absf(tritt_d.x))
	_leg(f, hang, body, d, side, fs, cam, k)
	f.pos = war[0]
	f.up = war[1]
	f.toe = war[2]
	f.stiff = war[3]
	f.swing = war[4]

func _arm(i: int, body: Transform2D, d: Vector2, side: Vector2) -> void:
	if nur_topf:
		return
	var s := feet[i].side
	var root := Vector2(s * side.x * 28.0 - d.x * 11.0, 18.0 - 9.0 * maxf(0.0, s * side.y))
	var free: Array[Vector2] = []
	for a: float in [arm[i].x, hand[i].x + 0.25 * signf(hand[i].x) * minf(1.0, absf(hand[i].x))]:
		var ahead := sin(a)
		free.append(Vector2(ahead * d.x + s * side.x * (0.28 + 0.25 * absf(ahead)), -cos(a) - ahead * d.y * 0.3))
	var elbow := root + free[0] * ARM * 0.55
	if arm[i].x > 0.3 and walking: # beim Vorschwingen hängt der Ellbogen durch und die Hand zeigt nach oben
		var bent := minf(1.0, arm[i].x - 0.3)
		elbow = elbow.lerp(root + Vector2(d.x * 13.0 + s * side.x * 12.0, -31.0), bent)
	var tip := root + free[1] * ARM
	var g := smoothstep(0.0, 1.0, grip[i])
	if hold[i] != Vector2.INF:
		set_meta("h%d" % i, hold[i])
	if g > 0.0:
		var want: Vector2 = get_meta("h%d" % i, tip)
		tip = tip.lerp(want, g)
		var gap := want - root
		var o := sqrt(maxf(ARM * ARM * 1.1 - gap.length_squared(), 0.0)) * 0.5
		var n := Vector2(-gap.y, gap.x).normalized()
		if n.x * (s * side.x if absf(side.x) > 0.3 else -d.x) < 0.0:
			n = -n
		elbow = elbow.lerp((root + want) * 0.5 + n * o * 1.5, g)
	root = body * root
	elbow = body * elbow
	tip = body * tip
	tf = Transform2D()
	var line := _curve(root, elbow, tip, 9)
	_hose(line, 5.6)
	var to := (tip - elbow).angle()
	var open := trick in [2, 3, 6] or jagd != Flucht.GEHT or wesen.hand_offen(i) or stage > 1 or skip > 0.0
	_part("offen" if open else "faust", tip, to, Vector2(1.15, 1.15 if cos(to) >= 0.0 else -1.15))

# Winkel neben dem Gesicht, Höhe, Teil, Drehung, ab diesem Leben zu sehen
const BLESSUREN := [[1.05, 25.0, "beule", 0.2, 0.85], [2.2, 20.0, "beule", -0.3, 0.6], [-1.15, 5.0, "beule", 0.4, 0.35], [-0.75, 34.5, "kerbe", 0.0, 0.55],
	[-1.02, 21.0, "riss1", 0.1, 0.7], [1.12, 9.0, "riss2", -0.25, 0.45], [-2.1, 17.0, "riss2", 0.2, 0.5], [-1.5, 15.0, "riss3", 0.0, 0.25]]

## Risse, Beulen und Lecks sitzen fest auf dem Bauch und wandern beim Drehen mit. Geheilte Risse bekommen ein Pflaster.
func _blessuren() -> void:
	for i in BLESSUREN.size():
		var q: Array = BLESSUREN[i]
		var offen: bool = leben < q[4]
		var riss: bool = (q[2] as String).begins_with("riss")
		if not offen and not (riss and tiefst < q[4]):
			continue
		var c := cos(face.x + q[0])
		if c < 0.15:
			continue
		var at := Vector2(rund * 0.97 * sin(face.x + q[0]), q[1] + wesen.narbe_y)
		_part(q[2] if offen else "pflaster", at, q[3], Vector2(lerpf(c, 1.0, 0.2), 1.0))
		if riss and offen: # es tropft heraus
			var u := fmod(t * 0.9 + i * 0.37, 1.0)
			var gross := smoothstep(0.0, 0.35, u) * (1.0 - smoothstep(0.85, 1.0, u)) * 1.15
			_part("leck", at + Vector2(0, -8.0 - 34.0 * u * u), 0.0, Vector2(gross, gross * (1.0 + 0.4 * u)), saft * tint)

func _face() -> void:
	var f := face.x
	var big: float = [0.92, 1.0, 1.06, 1.16][stage] * wesen.auge
	var m := _miene()
	for s: float in [-1.0, 1.0]:
		var a := f + s * 0.62
		if cos(a) > 0.1:
			_part("backe", Vector2(rund * sin(a), wesen.nase_y - 1.0), 0.0, Vector2(cos(a), 1.0) * (1.5 if m in ["freu", "last"] else 1.0))
	var shut := blink < 0.0 or (trick == 4 and trick_t < 1.6 and m == "") or m == "" and wesen.augen_zu()
	var zitter := sin(t * 47.0) * 0.5 if m in ["schreck", "last"] else 0.0
	for o: float in [-1.0, 1.0]:
		var s := o if f >= 0.0 else -o # das hintere Auge zuerst
		var a := f + s * 0.31
		var w := cos(a)
		if w < 0.12:
			continue
		w = lerpf(w, 1.0, 0.35)
		var at := Vector2(rund * 0.98 * sin(a) + zitter, wesen.auge_y)
		var sc := Vector2(w, 1.0) * big
		var brau := 14.5 * big + wesen.braue
		var tilt: float = [-0.3, -0.25, 0.4, -0.45][stage] * s
		if m == "" and wesen.eigen:
			var b := wesen.brauen(s)
			tilt = b.x * s
			brau += b.y
		match m:
			"weh", "last", "aus":
				_part("augeweh", at, 0.0, Vector2(sc.x * -s, sc.y) * 1.05)
				tilt = -0.5 * s
				brau = 11.0 * big
			"freu":
				_part("augefreu", at + Vector2(0, absf(sin(t * 9.0)) * 1.5), 0.0, sc * 1.1)
				tilt = -0.2 * s
				brau += 3.0
			_:
				if shut and m != "schreck":
					_part("zu", at, 0.0, sc)
				else:
					var auf := 1.28 if m == "schreck" else 1.0
					var punkt := 0.55 if m == "schreck" else 1.0
					_part("auge", at, 0.0, sc * auf)
					_part("pupille", at + Vector2(eyes.x * 7.0 * w, eyes.y * 8.0) * big * (0.4 if m == "schreck" else 1.0), 0.0, Vector2(w * (1.0 if f >= 0.0 else -1.0), 1.0) * big * punkt)
					if m == "matt":
						_part("lid", at + Vector2(0, 1.5 + sin(t * 2.0) * 1.5), 0.0, Vector2(w, 0.95) * big)
					elif m == "" and wesen.eigen:
						if wesen.lid < 9.0:
							_part("lid", at + Vector2(0, wesen.lid), 0.0, Vector2(w, 0.95) * big)
					elif m == "" and (stage == 0 or trick in [1, 5]):
						_part("lid", at + Vector2(0, 2.0 if trick in [1, 5] else 5.5), 0.0, Vector2(w, 0.95) * big)
				if m != "": # besorgte Brauen, innen hoch
					tilt = -0.45 * s
				if m == "schreck":
					brau += 6.0
		wesen.am_auge(at, w, big)
		var c := at + Vector2(0, brau + 1.5 * sin(t * 3.0) + (3.0 if trick in [0, 6] else 0.0))
		var e := Vector2(cos(tilt), sin(tilt)) * 4.6 * w
		_hose(PackedVector2Array([c - e, c + e]), 1.6, 0.0)
	if m in ["last", "schreck", "matt"] or leben < 0.45: # Schweiß spritzt von der Stirn
		for i in 3:
			var u := fmod(t * 1.3 + i * 0.333, 1.0)
			var s := 1.0 if i % 2 == 0 else -1.0
			var g := smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.75, 1.0, u)) * 1.1
			_part("perle", Vector2(s * (24.0 + 20.0 * u), 33.0 + 26.0 * u - 34.0 * u * u), s * (0.9 - 1.3 * u), Vector2(g, g))
	var c0 := cos(f)
	if c0 > 0.1:
		var n: String = {"weh": "mundweh", "last": "mundweh", "freu": "mundfreu", "schreck": "mundangst", "matt": "mundnot", "aus": "mundnot"}.get(m, "")
		if n == "":
			n = "mundo" if trick in [4, 6] and trick_t < 1.6 else wesen.mund()
		_part(n, Vector2(rund * sin(f + 0.02) + zitter, wesen.mund_y), 0.0, Vector2(lerpf(c0, 1.0, 0.15) * (1.0 if f >= 0.0 else -1.0), 1.0))
		_part("nase", Vector2(rund * 1.06 * sin(f + 0.03), wesen.nase_y), 0.0, Vector2(lerpf(c0, 1.0, 0.6), 1.0))
		wesen.an_der_nase(Vector2(rund * 1.06 * sin(f + 0.03) + zitter, wesen.nase_y), c0)

func _part(n: String, at := Vector2.ZERO, rot := 0.0, sc := Vector2.ONE, farbe := tint) -> void:
	var r: Array = parts[n]
	var m := tf * Transform2D(rot, sc, 0.0, at)
	_quad(m * r[0], m * r[1], m * r[2], m * r[3])
	uv.append_array(r[4])
	uw.append_array(FLAT)
	for i in 4:
		cs.append(farbe)

func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void:
	var n := vs.size()
	vs.append(Vector3(a.x, a.y, 0))
	vs.append(Vector3(b.x, b.y, 0))
	vs.append(Vector3(c.x, c.y, 0))
	vs.append(Vector3(d.x, d.y, 0))
	ix.append_array([n, n + 1, n + 2, n, n + 2, n + 3])

static func _curve(a: Vector2, b: Vector2, c: Vector2, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var q := i / (n - 1.0)
		out.append(a.lerp(b, q).lerp(b.lerp(c, q), q))
	return out

## Gleichmäßig dicke Tuschelinie mit hellem Saum (rim: Anteil des Saums)
func _hose(p: PackedVector2Array, w: float, rim := 0.26) -> void:
	var n := p.size()
	var c := Color(1, 1, 1, rim)
	for i in n:
		var e := (p[mini(i + 1, n - 1)] - p[maxi(i - 1, 0)]).normalized() * w * 0.5
		var a := tf * Vector2(p[i].x - e.y, p[i].y + e.x)
		var b := tf * Vector2(p[i].x + e.y, p[i].y - e.x)
		if i > 0:
			var k := vs.size()
			ix.append_array([k - 2, k - 1, k + 1, k - 2, k + 1, k])
		vs.append(Vector3(a.x, a.y, 0))
		vs.append(Vector3(b.x, b.y, 0))
		uv.append(Vector2.ZERO)
		uv.append(Vector2.ZERO)
		uw.append(Vector2(-1, 1))
		uw.append(Vector2(1, 1))
		cs.append(c)
		cs.append(c)

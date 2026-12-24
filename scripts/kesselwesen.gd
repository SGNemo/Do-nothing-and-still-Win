class_name Kesselwesen
extends RefCounted
## Was die vier Kessel voneinander unterscheidet: Maße, Miene, Marotten, Beiwerk und wie sie ihre eigene Regel zeigen.
## scripts/kessel.gd läuft und zeichnet für alle gleich und fragt hier nach. Der Gang der Beine gehört nicht hierher.
## Teile zeichnet tools/werkstatt/kesselteile.py. Reine Darstellung.

enum { NICKERCHEN = 7, TIPPEN, TOBEN, STRICKEN, KOSTEN, MAHNEN, ZWIRBELN, KUSS, VERBEUGEN }

class Pose:
	var hy := 0.0
	var lat := 0.0
	var lean := 0.0
	var look := Vector2(0.32, 0.14)
	var vorn := false # Gesicht ganz zum Publikum

var k: Kessel
var rund := 29.0
var auge := 1.0
var auge_y := 17.5
var nase_y := 9.0
var mund_y := 3.5
var braue := 0.0
var griff := 32.5 # 0: keine
var griff_y := 24.5
var narbe_y := 0.0
var hoch := 0.0 # so viel ragt er über den Rand der anderen hinaus, in Metern
var eigen := false # eigene Brauen und Lider statt der gemeinsamen je Kesselstand
var lid := 99.0 # Höhe der Lider über dem Auge, ab 9 ganz offen
var dick := Vector2.ONE
var haut := Color.WHITE
var tricks: Array[int] = [0, 1, 2, 3, 4, 5, NICKERCHEN]
# Stand der eigenen Regel, setzt world.gd über regel()
var druck := 0
var sud := 0
var sorten: Array[Color] = []
var genommen := -1

static func fuer(bild: String, kessel: Kessel) -> Kesselwesen:
	var w: Kesselwesen
	match bild:
		"kessel-druck":
			w = Druck.new()
		"kessel-suppe":
			w = Suppe.new()
		"kessel-fondue":
			w = Fondue.new()
		_:
			w = Kesselwesen.new()
	w.k = kessel
	return w

## Einmal je Bild. n: so viele Karten hat er schon genommen
func regel(d: int, s: int, arten: Array[Color], n: int) -> void:
	var neu := genommen < 0
	var karte := n > genommen
	var war := [druck, sud, sorten.size()]
	druck = d
	sud = s
	sorten = arten
	genommen = n
	if not neu:
		geaendert(war[0], war[1], war[2], karte)

func geaendert(_druck: int, _sud: int, _arten: int, _karte: bool) -> void:
	pass

func dauer(_trick: int) -> float:
	return 3.6

## q: Sekunden seit Beginn, s: Blickseite, nah: Arm auf dieser Seite, wide: auf welcher Bildseite liegt welcher Arm
func marotte(_trick: int, q: float, _s: float, _nah: int, wide: Array) -> Pose:
	# Alter Kessel: im Stehen eingenickt, bis die Nasenblase platzt
	var p := Pose.new()
	var tief := smoothstep(0.0, 0.9, q) * smoothstep(2.95, 2.8, q)
	p.hy = -11.0 * tief + 1.5 * sin(q * 3.0) * tief + 9.0 * smoothstep(2.8, 2.95, q) * smoothstep(3.4, 3.0, q)
	p.lean = 0.2 * tief
	p.look = Vector2(0.5 * signf(sin(q * 14.0)), 0.1) if q > 2.9 else Vector2.ZERO
	if q > 2.9:
		for i in 2:
			k.hold[i] = Vector2(wide[i] * 36.0, 34.0)
	return p

func _schlaeft() -> bool:
	return k.trick == NICKERCHEN and k.trick_t < 2.8

## Arme auf der Flucht. s: Bildseite, zu der er rennt. Alter Kessel: Hände über dem Kopf, Hilfe!
func flieht(wide: Array, _s: float) -> void:
	for i in 2:
		k.hold[i] = Vector2(wide[i] * (33.0 + 5.0 * sin(k.t * 17.0 + i)), 58.0 + 9.0 * sin(k.t * 23.0 + i * PI))

## Außer Atem. t: Sekunden seit Beginn, der Rest wie bei marotte(). Alter Kessel: Hände auf die Knie, die Zunge hängt heraus
func keucht(q: float, _s: float, _nah: int, wide: Array) -> Pose:
	var p := _pumpen(q)
	p.hy -= 6.0
	p.lean = 0.17
	p.look = Vector2(0.2, -0.6)
	for i in 2:
		k.hold[i] = Vector2(wide[i] * 27.0, -13.0)
	return p

func _pumpen(q: float) -> Pose:
	var p := Pose.new()
	p.hy = -6.0 + 6.5 * sin(q * TAU / Kessel.ATEM)
	return p

## Er ist ihn kurz los: Schweiß von der Stirn wischen, dann eine lange Nase zeigen
func schnauft(q: float, s: float, nah: int, wide: Array) -> Pose:
	var p := Pose.new()
	var x := rund * sin(k.face.x)
	if q < 1.1:
		k.hold[nah] = Vector2(x + s * lerpf(-15.0, 22.0, smoothstep(0.15, 0.8, q)), auge_y + 15.0)
		p.hy = -4.0 + 3.0 * sin(q * 9.0)
		p.lean = -0.05
		p.look = Vector2(0.0, 0.5)
	else:
		if k.laune == "" and q < 1.3:
			k.freu(1.3)
		k.hold[nah] = Vector2(x + s * (17.0 + 3.0 * sin(q * 20.0)), nase_y + 2.0)
		k.hold[1 - nah] = Vector2(wide[1 - nah] * 32.0, 6.0)
		p.hy = 4.0 * absf(sin(q * 9.0))
		p.lean = 0.1
	return p

## Arme, wenn gerade keine Marotte läuft, auch beim Gehen
func haende(_wide: Array) -> void:
	pass

func hand_offen(_i: int) -> bool:
	return k.trick == NICKERCHEN and k.trick_t > 2.9

func leben(_delta: float) -> void:
	pass

func stoss(_kraft: float) -> void:
	pass

func getroffen() -> void:
	pass

## Sein Skill löst gerade aus. d: Richtung am Boden, oder null
func kunst(d: Vector2) -> void: # Alter Kessel: holt mit dem Bein aus
	k.tritt = 0.0
	k.tritt_d = d
	k.hip_y.v += 70.0
	k.roll.v += signf(d.x) * 2.4 # lehnt sich zurück

func dahinter() -> void: # hinter dem Topf
	pass

func darin() -> void: # steckt im Topf, vorn verdeckt ihn der Rand
	pass

func darauf() -> void: # auf dem Bauch, unter dem Gesicht
	pass

func davor() -> void: # vor dem Gesicht
	pass

func obenauf() -> void: # auch vor dem vorderen Arm
	pass

func augen_zu() -> bool:
	return _schlaeft()

func brauen(_s: float) -> Vector2: # Neigung (plus: böse), Höhe
	return Vector2.ZERO

func am_auge(_at: Vector2, _w: float, _gross: float) -> void:
	pass

func mund() -> String:
	return "mundo" if _schlaeft() else "mund%d" % k.stage

func an_der_nase(at: Vector2, _c: float) -> void:
	if _schlaeft() and k.trick_t > 0.7:
		var q := k.trick_t
		var g := (0.35 + 0.75 * smoothstep(0.7, 2.7, q)) * (1.0 + 0.16 * sin(q * 5.0))
		k._part("blase", at + Vector2(7.0 + 8.0 * g, -3.0), 0.0, Vector2(g, g))

## Stelle auf dem runden Bauch, winkel neben dem Gesicht. z ist die Tiefe, unter 0 liegt sie hinten.
func _rundum(winkel: float, y: float) -> Vector3:
	var a := k.face.x + winkel
	return Vector3(rund * sin(a), y, cos(a))

func _ruhig() -> bool: # sitzt der Boss drauf oder ist es vorbei, ruht das Beiwerk
	return k.last or k.aus

# ================================================================ Schnellkochtopf: kurz vor dem Platzen

class Druck extends Kesselwesen:
	var zeiger := Kessel.Spring.new()
	var deckel := Kessel.Spring.new()
	var stand := 0.0 # weich nachgezogener Druck
	var dampf := 0.0
	var seite := 1.0
	var ablassen := 0.0
	var flug := -1.0 # der Deckel ist in der Luft, 0 bis 1
	var russ := 0.0

	func _init() -> void:
		rund = 26.0
		auge = 0.95
		auge_y = 25.5
		nase_y = 13.5
		mund_y = 1.5
		braue = -3.0
		griff = 0.0
		narbe_y = 2.0
		hoch = 0.9
		eigen = true
		tricks = [1, 2, TIPPEN, TOBEN]

	func dauer(t: int) -> float:
		return 2.3 if t == TIPPEN else 2.2

	func geaendert(d: int, _s: int, _a: int, karte: bool) -> void:
		if karte and druck < d: # geplatzt
			flug = 0.0
			russ = 4.0
			ablassen = 0.0
			k.laune = ""
			k.hip_y.v -= 160.0
			for i in 12:
				var a := randf_range(0.2, PI - 0.2)
				k.wolke("dampf", Vector2(0, 44), Vector2(cos(a), sin(a)) * randf_range(110.0, 220.0), randf_range(0.7, 1.2), 0.7, 2.2)
		elif druck < d: # Dampf ab, das tut gut
			ablassen = 1.8
		elif druck > d:
			zeiger.v += 14.0
			k.hip_y.v += 60.0
			_paff(3)

	func _paff(n: int) -> void:
		for i in n:
			var s := 1.0 if i % 2 == 0 else -1.0
			k.wolke("dampf", Vector2(s * 29.0, 43), Vector2(s * randf_range(60.0, 110.0), randf_range(10.0, 50.0)), 0.6, 0.35, 1.0, 40.0)

	func stoss(kraft: float) -> void:
		deckel.v += 120.0 * minf(kraft, 1.6)

	func getroffen() -> void:
		zeiger.v += randf_range(-14.0, 14.0)
		_paff(2)

	func kunst(d: Vector2) -> void: # der Rückstoß wirft ihn fast um
		k.hip_y.v -= 90.0
		k.roll.v += signf(d.x) * 3.2
		deckel.v += 190.0
		zeiger.v -= 16.0
		_paff(4)

	func leben(delta: float) -> void:
		var zu := _ruhig()
		stand = lerpf(stand, druck, 1.0 - exp(-delta * 5.0))
		ablassen = maxf(0.0, ablassen - delta)
		russ = maxf(0.0, russ - delta)
		var n := ceili(delta / 0.017)
		for i in n:
			zeiger.to(0.0 if k.aus else stand / 3.0 + (randf_range(-0.12, 0.12) if druck == 3 else 0.0), 16.0, 0.25, delta / n)
			deckel.to(0.0 if zu else 3.0 + stand, 19.0, 0.3, delta / n)
		deckel.x = maxf(deckel.x, 0.0)
		if flug >= 0.0:
			flug += delta / 1.5
			if flug >= 1.0:
				flug = -1.0
				deckel.x = 0.0
				deckel.v = 60.0
				k.hip_y.v -= 130.0
		var heiss := stand / 3.0
		var puls := maxf(0.0, stand - 1.6) * 0.022 * sin(k.beat * TAU)
		dick = Vector2(1.0 + 0.05 * heiss * heiss + puls + (0.03 * sin(k.t * 50.0) if ablassen > 0.0 else 0.0), 1.0 + 0.02 * heiss - puls)
		haut = Color.WHITE.lerp(Color(1.28, 0.86, 0.8), heiss * heiss)
		if zu or flug >= 0.0:
			return
		dampf -= delta * (26.0 if ablassen > 0.3 else [0.5, 1.4, 3.0, 7.0][druck])
		if dampf < 0.0:
			dampf = 1.0
			if ablassen > 0.3: # der große Pfiff
				k.wolke("dampf", Vector2(randf_range(-2.0, 2.0), 66), Vector2(randf_range(-30.0, 30.0), 190.0), 0.75, 0.35, 1.7)
			elif druck == 3: # aus den Ohren
				seite = -seite
				k.wolke("dampf", Vector2(seite * 30.0, 42), Vector2(seite * 130.0, 26.0), 0.6, 0.4, 1.25, 60.0)
			else:
				k.wolke("dampf", Vector2(0, 66), Vector2(randf_range(-14.0, 14.0), 46.0 + 22.0 * druck), 0.8, 0.25, 0.7 + 0.2 * druck)

	func marotte(t: int, q: float, s: float, nah: int, wide: Array) -> Pose:
		var p := Pose.new()
		if t == TIPPEN: # klopft aufs Manometer: Kann nicht sein!
			var tipp := maxf(0.0, sin(q * 11.0)) if q < 1.6 else 0.0
			k.hold[nah] = Vector2(rund * sin(k.face.x) + s * (17.0 - 7.0 * tipp), nase_y + 1.0)
			if tipp > 0.95:
				zeiger.v += 1.6
			p.look = Vector2(0.3, -0.85)
			p.lean = 0.05
		else: # tobt: stampft und schüttelt die Fäuste
			for i in 2:
				k.hold[i] = Vector2(wide[i] * 34.0, 38.0 + 13.0 * sin(q * 21.0 + i * PI))
				k.feet[i].up = 12.0 * maxf(0.0, sin(q * 13.0 + i * PI)) * smoothstep(2.2, 1.9, q)
			p.hy = -5.0 + 2.5 * sin(q * 26.0)
			p.lat = 4.0 * sin(q * 13.0)
			p.vorn = true
			if fmod(q, 0.36) < 0.02:
				_paff(2)
		return p

	func flieht(wide: Array, s: float) -> void: # hält den Deckel fest und pfeift auf dem letzten Loch
		var i := 0 if wide[0] * s > 0.0 else 1
		k.hold[i] = Vector2(s * 9.0, 57.0 + deckel.x)
		k.hold[1 - i] = Vector2(-s * (38.0 + 4.0 * sin(k.t * 21.0)), 14.0 + 15.0 * sin(k.t * 21.0))
		deckel.x = maxf(deckel.x, 5.0 + 3.0 * sin(k.t * 40.0))
		if fmod(k.t, 0.12) < 0.018 and not _ruhig():
			k.wolke("dampf", Vector2(-s * 6.0, 64), Vector2(-s * 90.0, 90.0), 0.7, 0.3, 1.3)

	func keucht(q: float, s: float, nah: int, wide: Array) -> Pose: # fächelt sich mit beiden Händen Luft zu, aus den Ohren pfeift es
		var p := _pumpen(q)
		for i in 2:
			k.hold[i] = Vector2(wide[i] * (37.0 + 5.0 * sin(q * 24.0)), 24.0 + 11.0 * sin(q * 24.0 + 0.6))
		p.lean = -0.06
		p.look = Vector2(0.0, 0.6)
		deckel.x = maxf(deckel.x, 5.0 + 4.0 * sin(q * TAU / Kessel.ATEM))
		if fmod(q, Kessel.ATEM * 0.5) < 0.018:
			_paff(2)
		return p

	func haende(wide: Array) -> void:
		if druck == 3 and flug < 0.0 and not _ruhig() and ablassen <= 0.0: # hält sich mit einer Hand den Deckel zu
			var i := 0 if wide[0] > 0.0 else 1
			k.hold[i] = Vector2(13.0, 57.0 + deckel.x)
		elif russ > 2.4:
			for i in 2:
				k.hold[i] = Vector2(wide[i] * 40.0, 22.0)

	func hand_offen(i: int) -> bool:
		return k.hold[i] != Vector2.INF and (druck == 3 or russ > 0.0)

	func _stiele(vorn: bool) -> void:
		for q: Array in [["stiel", 2.0], ["henkel", -1.14]]:
			var o := _rundum(q[1], 37.0)
			if (o.z > 0.0) == vorn:
				k._part(q[0], Vector2(o.x, o.y), 0.0, Vector2(o.x / rund if absf(o.x) > 7.0 else 0.27 * signf(o.x), 1.0))

	func dahinter() -> void:
		_stiele(false)

	func darauf() -> void:
		_stiele(true)
		var y := 44.0 + deckel.x
		var rot := (0.05 + 0.02 * druck) * sin(k.t * 31.0) if druck > 1 and not _ruhig() else 0.03 * sin(k.beat * PI)
		var x := 0.0
		if flug >= 0.0:
			y += 420.0 * flug * (1.0 - flug)
			rot = flug * TAU * 2.0
			x = 26.0 * sin(flug * PI)
		elif k.aus:
			y -= 2.0
			x = 9.0
			rot = -0.32
		k._part("deckel", Vector2(x, y), rot)
		if not k.last and flug < 0.0:
			var huepf := absf(sin(k.t * (9.0 + 9.0 * druck))) * (0.6 + 1.3 * druck) + (7.0 if ablassen > 0.0 else 0.0)
			k._part("ventil", Vector2(x, y) + Vector2(0, 16.0 + huepf).rotated(rot), rot + 0.12 * sin(k.t * 23.0) * druck)
		if russ > 0.0:
			var a := k.face.x
			if cos(a) > 0.1:
				k._part("russ", Vector2(rund * sin(a), 17.0), 0.0, Vector2(cos(a), 1.0) * minf(1.0, russ), Color(1, 1, 1, minf(1.0, russ)))

	func augen_zu() -> bool:
		return ablassen > 0.0

	func brauen(s: float) -> Vector2:
		lid = 99.0 if druck > 1 or russ > 0.0 else 6.5
		if ablassen > 0.0 or russ > 0.0:
			return Vector2(-0.4, 4.0)
		return Vector2([0.22, 0.38, 0.5, 0.62][druck], [0.0, -1.0, -2.0, 1.0][druck] + (sin(k.t * 40.0 + s) if druck == 3 else 0.0))

	func mund() -> String:
		if ablassen > 0.0 or russ > 0.0:
			return "mundah"
		return ["mund0", "mund1", "mund2", "mundpuste"][druck]

	func an_der_nase(at: Vector2, c: float) -> void:
		if druck == 3 and k.laune == "" and not _ruhig() and ablassen <= 0.0: # Backen zum Platzen voll
			for s: float in [-1.0, 1.0]:
				var a := k.face.x + s * 0.72
				if cos(a) > 0.0:
					k._part("prall", Vector2(rund * 1.02 * sin(a), mund_y + 1.5), 0.0, Vector2(lerpf(cos(a), 1.0, 0.4), 1.0) * (0.92 + 0.08 * sin(k.beat * TAU)))
		k._part("nadel", at, 1.9 - 3.0 * clampf(zeiger.x, -0.1, 1.12), Vector2(lerpf(c, 1.0, 0.6), 1.0))

# ================================================================ Omas Suppentopf: Geduld ist die beste Zutat

class Suppe extends Kesselwesen:
	const BLUMEN: Array = [[1.2, 11.0], [1.75, 19.0], [2.4, 9.0], [3.1, 19.0], [3.8, 10.0], [4.5, 19.0], [5.05, 10.0]]
	var kelle := Kessel.Spring.new()
	var duft := 0.0
	var rest := 0.0 # so lange rührt die Kelle noch von selbst
	var schmatz := 0.0

	func _init() -> void:
		rund = 34.0
		auge = 0.82
		auge_y = 18.0
		nase_y = 9.5
		mund_y = 4.0
		braue = 0.5
		griff = 37.0
		griff_y = 22.0
		eigen = true
		tricks = [3, 4, STRICKEN, KOSTEN, MAHNEN, STRICKEN]

	func dauer(t: int) -> float:
		return {STRICKEN: 5.0, KOSTEN: 3.0, MAHNEN: 2.2}.get(t, 3.0)

	func geaendert(_d: int, s: int, _a: int, karte: bool) -> void:
		if sud > s: # zieht noch ein bisschen
			rest = 1.2
			k.freu(0.9)
			for i in 3 * sud:
				_duft()
		elif karte and s > 0: # es ist angerichtet
			rest = 1.6
			k.freu(1.8)
			for i in 5 * s:
				var a := PI * (0.15 + 0.7 * (i + 0.5) / (5.0 * s))
				k.wolke("herz", Vector2(cos(a) * 26.0, 44), Vector2(cos(a) * 130.0, sin(a) * 170.0), 1.2, 0.5, 1.25, -90.0)
		elif karte:
			rest = 0.6

	func _duft() -> void:
		var w := k.wolke("duft", Vector2(randf_range(-22.0, 22.0), 44), Vector2(randf_range(-5.0, 5.0), 34.0 + 12.0 * sud), 1.5, 0.45, 0.8 + 0.22 * sud)
		w.rot = randf_range(-0.2, 0.2)

	func stoss(kraft: float) -> void:
		kelle.v += randf_range(2.0, 4.0) * minf(kraft, 1.5) * (1.0 if randf() < 0.5 else -1.0)

	func getroffen() -> void:
		kelle.v += 9.0

	func kunst(_d: Vector2) -> void: # schöpft mit Schwung
		rest = maxf(rest, 0.9)
		kelle.v += 14.0
		k.hip_y.v += 60.0
		k.freu(0.9)

	func leben(delta: float) -> void:
		rest = maxf(0.0, rest - delta)
		schmatz = maxf(0.0, schmatz - delta)
		var n := ceili(delta / 0.017)
		for i in n:
			kelle.to(-k.roll.x * 1.5 + 0.1 * sin(k.beat * PI * 0.5), 9.0, 0.2, delta / n)
		var wohl := 0.012 * (1 + sud) * sin(k.beat * PI) # wabbelt gemütlich
		dick = Vector2(1.0 + wohl, 1.0 - wohl)
		if _ruhig():
			return
		duft -= delta * [0.35, 1.3, 3.0][sud]
		if duft < 0.0:
			duft = 1.0
			_duft()

	func marotte(t: int, q: float, s: float, nah: int, wide: Array) -> Pose:
		var p := Pose.new()
		p.vorn = true
		match t:
			STRICKEN: # an einem Schal, der kein Ende nimmt
				for i in 2:
					k.hold[i] = Vector2(wide[i] * (11.0 + 1.5 * sin(q * 15.0 + i * PI)), -4.0 + 2.0 * sin(q * 15.0 + i * PI))
				p.look = Vector2(0.0, -0.8)
				p.hy = 1.2 * sin(q * 7.5)
				p.lean = 0.03
			KOSTEN: # ein Löffelchen zur Probe
				if q < 1.7:
					k.hold[nah] = Vector2(rund * sin(k.face.x) + s * 24.0, 24.0 + 4.0 * smoothstep(0.5, 0.0, q))
				elif q < 1.8 and schmatz <= 0.0:
					schmatz = 1.2
					k.freu(1.1)
					k.wolke("herz", Vector2(s * 10.0, 30), Vector2(s * 24.0, 70.0), 1.1, 0.4, 1.1)
				p.look = Vector2(0.2 * s, -0.6)
				p.hy = -2.0 + 6.0 * smoothstep(1.7, 1.9, q)
			MAHNEN: # Schön aufessen!
				k.hold[nah] = Vector2(s * (38.0 + 7.0 * sin(q * 12.0)), 42.0)
				k.hold[1 - nah] = Vector2(-s * 34.0, 6.0)
				p.lean = 0.07
				p.look = Vector2(0.0, 0.1)
		return p

	func flieht(wide: Array, s: float) -> void: # hält das Kopftuch fest, der Suppe wird schwindlig
		var i := 0 if wide[0] * s > 0.0 else 1
		k.hold[i] = Vector2(-s * 10.0, 50.0 + 2.0 * sin(k.t * 30.0))
		k.hold[1 - i] = Vector2(-s * 40.0, 34.0 + 12.0 * sin(k.t * 19.0))
		kelle.v += sin(k.t * 26.0) * 0.9

	func keucht(q: float, s: float, nah: int, wide: Array) -> Pose: # Hand ins Kreuz, mit der anderen über die Stirn: Ach Kindchen!
		var p := _pumpen(q)
		k.hold[1 - nah] = Vector2(wide[1 - nah] * 31.0, 2.0)
		k.hold[nah] = Vector2(rund * sin(k.face.x) + 17.0 * sin(q * 3.6), 37.0)
		p.lean = 0.1
		p.lat = 5.0 * sin(q * 1.8)
		p.look = Vector2(0.0, -0.4)
		return p

	func hand_offen(_i: int) -> bool:
		return k.trick == MAHNEN

	func _kostet() -> bool:
		return k.trick == KOSTEN and k.trick_t < 1.7 and k.trick_t > 0.2

	func dahinter() -> void:
		var o := _rundum(-0.75, 36.0)
		if o.z <= 0.0:
			k._part("knoten", Vector2(o.x, o.y), 0.25 * kelle.x)

	func darin() -> void:
		if _kostet():
			return
		var rot := 0.32 + 0.7 * kelle.x
		var x := 11.0
		if rest > 0.0 or sud == 2: # rührt sich von selbst um
			var w := k.t * (9.0 if rest > 0.0 else 3.2)
			x = 14.0 * cos(w)
			rot = 0.3 * cos(w) + 0.5 * kelle.x
		k._part("kelle", Vector2(x, 34.0), -rot)

	func darauf() -> void:
		for q: Array in BLUMEN:
			var o := _rundum(q[0], q[1])
			if o.z > 0.12:
				k._part("blume", Vector2(o.x, o.y), q[0], Vector2(lerpf(o.z, 1.0, 0.2), 1.0))
		var o := _rundum(-0.75, 36.0)
		if o.z > 0.0:
			k._part("knoten", Vector2(o.x, o.y), 0.25 * kelle.x + 0.06 * sin(k.beat * PI))

	func obenauf() -> void:
		var x := rund * sin(k.face.x)
		if k.trick == STRICKEN:
			var q := k.trick_t
			var da := smoothstep(0.2, 0.5, q) * smoothstep(5.0, 4.7, q)
			var n := int(1.0 + q * 1.3)
			for i in n:
				var y := -10.0 - 7.0 * i
				k._part("schal", Vector2(1.5 * sin(k.t * 3.0 - i * 0.7) * i * 0.4, y) * da, 0.0, Vector2.ONE * da)
			k._part("nadeln", Vector2(0, -7.0), 0.12 * sin(q * 15.0), Vector2.ONE * da)
		elif _kostet():
			var s := signf(k.face.x) if absf(k.face.x) > 0.05 else 1.0
			k._part("kelle", Vector2(x + s * 7.0, mund_y - 1.0), -s * 0.95, Vector2(0.85, 0.85))

	func augen_zu() -> bool:
		return sud == 2 and k.trick < 0 or k.trick == STRICKEN and fmod(k.trick_t, 2.6) > 2.3

	func brauen(_s: float) -> Vector2:
		lid = 99.0 if k.trick == MAHNEN else 7.0
		return Vector2(0.25 if k.trick == MAHNEN else -0.42, 0.0)

	func am_auge(at: Vector2, w: float, gross: float) -> void: # Brille, verrutscht, wenn es vorbei ist
		k._part("brille", at + Vector2(0, -0.5 - (5.0 if k.aus else 0.0)), -0.25 if k.aus else 0.0, Vector2(lerpf(w, 1.0, 0.15), 1.0) * gross * 1.06)

	func mund() -> String:
		if _kostet() or schmatz > 0.6:
			return "mundo"
		return "mund%d" % maxi(k.stage, sud)

# ================================================================ Fonduetopf: Lebemann, je mehr Gäste, desto lieber

class Fondue extends Kesselwesen:
	var neu := 1.0 # die letzte Gabel fällt gerade herein, 0 bis 1
	var wack := Kessel.Spring.new()
	var schaukel := Kessel.Spring.new()
	var bart := Kessel.Spring.new()
	var feuer := 0.0

	func _init() -> void:
		rund = 32.0
		auge = 0.92
		auge_y = 23.5
		nase_y = 14.0
		mund_y = 6.5
		braue = -2.0
		griff = 0.0
		narbe_y = 2.0
		eigen = true
		tricks = [0, 3, ZWIRBELN, KUSS, VERBEUGEN]

	func dauer(t: int) -> float:
		return {ZWIRBELN: 2.6, KUSS: 2.0, VERBEUGEN: 2.4}.get(t, 2.4)

	func geaendert(_d: int, _s: int, arten: int, karte: bool) -> void:
		if sorten.size() > arten: # ein neuer Gast sticht seine Gabel hinein
			neu = 0.0
			bart.v += 9.0
			if sorten.size() > 3: # ab hier macht jede Art alle anderen stärker
				feuer = 1.0
				k.freu(1.3)
				for i in 6:
					var a := PI * (0.2 + 0.12 * i)
					k.wolke("stern", Vector2(cos(a) * 22.0, 46), Vector2(cos(a) * 120.0, sin(a) * 150.0), 0.9, 0.5, 1.1, -60.0, 4.0)
		elif karte:
			wack.v += 6.0
			bart.v += 5.0

	func stoss(kraft: float) -> void:
		wack.v += randf_range(-5.0, 5.0) * minf(kraft, 1.6)

	func getroffen() -> void:
		wack.v += 9.0 * (1.0 if randf() < 0.5 else -1.0)
		bart.v -= 12.0

	func kunst(_d: Vector2) -> void: # Voilà!
		wack.v += 16.0
		bart.v += 14.0
		feuer = maxf(feuer, 0.7)
		k.freu(0.8)

	func leben(delta: float) -> void:
		neu = minf(1.0, neu + delta / 0.7)
		feuer = maxf(0.0, feuer - delta * 0.7)
		var n := ceili(delta / 0.017)
		for i in n:
			wack.to(-k.roll.x * 0.8, 15.0, 0.16, delta / n)
			schaukel.to(-k.roll.x * 1.6 - k.hip_x.v * 0.004, 8.0, 0.2, delta / n)
			bart.to(0.0, 13.0, 0.15, delta / n)
		if k.aus and randf() < delta * 5.0: # ausgegangen, es qualmt nur noch
			k.wolke("dampf", Vector2(0, -14), Vector2(randf_range(-12.0, 12.0), 40.0), 0.9, 0.3, 0.9)

	func marotte(t: int, q: float, s: float, nah: int, wide: Array) -> Pose:
		var p := Pose.new()
		var x := rund * sin(k.face.x)
		match t:
			ZWIRBELN:
				for i in 2:
					var w := q * 11.0
					k.hold[i] = Vector2(x + wide[i] * (23.0 + 2.0 * cos(w)), nase_y - 1.0 + 2.5 * sin(w))
				p.vorn = true
				p.look = Vector2(0.45 * signf(sin(q * 2.4)), 0.2)
				p.lat = 5.0 * sin(q * 2.4)
			KUSS: # Magnifique!
				if q < 0.85:
					k.hold[nah] = Vector2(x + s * 6.0, mund_y + 1.0)
					p.hy = -5.0
				else:
					k.hold[nah] = Vector2(s * 46.0, 48.0)
					p.hy = 5.0
					p.lean = -0.12
					if k.trick_t < 0.9 and k.wolken.size() < 12:
						k.wolke("stern", Vector2(x + s * 10.0, mund_y + 4.0), Vector2(s * 120.0, 130.0), 0.8, 0.5, 1.4, 0.0, 6.0)
				k.hold[1 - nah] = Vector2(-s * 33.0, 8.0)
			VERBEUGEN:
				var tief := smoothstep(0.1, 0.7, q) * smoothstep(2.2, 1.7, q)
				k.hold[nah] = Vector2(s * 4.0, 4.0)
				k.hold[1 - nah] = Vector2(-s * 44.0, 30.0 + 14.0 * tief)
				p.lean = 0.42 * tief
				p.hy = -9.0 * tief
		return p

	func flieht(wide: Array, s: float) -> void: # eine Hand greift nach vorn, die andere flattert hinterher, der Bart weht
		var i := 0 if wide[0] * s > 0.0 else 1
		k.hold[i] = Vector2(s * 52.0, 30.0 + 7.0 * sin(k.t * 25.0))
		k.hold[1 - i] = Vector2(-s * 46.0, 40.0 + 10.0 * sin(k.t * 21.0)) # quer vor dem Gesicht sähe man ihn nicht schreien
		bart.x = 0.6 * sin(k.t * 31.0)

	func keucht(q: float, s: float, nah: int, wide: Array) -> Pose: # Handrücken an die Stirn, einer Ohnmacht nahe
		var p := _pumpen(q)
		k.hold[nah] = Vector2(rund * sin(k.face.x) + s * 5.0, 39.0)
		k.hold[1 - nah] = Vector2(wide[1 - nah] * 40.0, -6.0 + 4.0 * sin(q * 5.0))
		p.lean = -0.2 + 0.05 * sin(q * 2.2)
		p.lat = 8.0 * sin(q * 2.2)
		p.look = Vector2(0.0, 0.8)
		return p

	func hand_offen(i: int) -> bool:
		return k.trick == KUSS and k.trick_t > 0.85 or k.trick == VERBEUGEN and k.hold[i] != Vector2.INF and absf(k.hold[i].x) > 20.0

	func _stiel(vorn: bool) -> void:
		var o := _rundum(1.9, 31.0)
		if (o.z > 0.0) == vorn:
			var c := o.x / rund if absf(o.x) > 9.0 else 0.28 * signf(o.x)
			k._part("stiel", Vector2(o.x, o.y), 0.28 * signf(c), Vector2(c, 1.0))

	func dahinter() -> void:
		# Stövchen an zwei Drähten, die Flamme wächst mit der Runde
		var m := Vector2(sin(schaukel.x) * 22.0, -20.0)
		for s: float in [-1.0, 1.0]:
			k._hose(PackedVector2Array([Vector2(s * 15.0, 2.0), m + Vector2(s * 9.0, 2.0)]), 1.7, 0.0)
		k._part("brenner", m, schaukel.x * 0.5)
		if not k.aus:
			var g := 0.55 + 0.13 * maxi(0, sorten.size() - 3) + 0.6 * feuer
			k._part("flamme%d" % (int(k.t * 11.0) % 3), m + Vector2(0, 3.0), schaukel.x * -0.6, Vector2(minf(g, 1.15), g) * (1.0 + 0.07 * sin(k.t * 19.0)))
		_stiel(false)

	func darin() -> void: # je Art eine Gabel, der Knauf in ihrer Farbe
		var n := sorten.size()
		for i in n:
			var q := (i - (n - 1) * 0.5) / maxf(3.0, (n - 1) * 0.5) # -1 bis 1
			var fuss := Vector2(q * 20.0, 37.0)
			if i == n - 1 and neu < 1.0:
				fuss.y += 60.0 * (1.0 - neu) * (1.0 - neu) - 5.0 * sin(neu * PI)
			var rot := q * 0.62 + wack.x * (1.0 - 0.3 * absf(q)) + 0.05 * sin(k.beat * PI + i * 1.3)
			var kopf := fuss + Vector2(sin(rot), cos(rot)) * (33.0 - 5.0 * absf(q) + (4.0 if i % 2 else 0.0))
			k._hose(PackedVector2Array([fuss, kopf]), 2.6, 0.3)
			k._part("knauf", kopf, -rot, Vector2(1.15, 1.15), sorten[i] * k.tint)

	func darauf() -> void:
		_stiel(true)

	func brauen(s: float) -> Vector2:
		var wach := k.trick in [KUSS, 0]
		lid = 99.0 if wach else 5.0
		return Vector2(-0.3, 4.0) if s > 0.0 else Vector2(0.12, 0.0)

	func augen_zu() -> bool:
		return k.trick == KUSS and k.trick_t < 0.85 or k.trick == VERBEUGEN and k.trick_t > 0.4 and k.trick_t < 1.8

	func mund() -> String:
		return "mundo" if k.trick == KUSS and k.trick_t < 0.85 else "mund%d" % k.stage

	func an_der_nase(at: Vector2, c: float) -> void:
		var dreh := 0.1 * sin(k.t * 11.0) if k.trick == ZWIRBELN else 0.04 * sin(k.beat * PI)
		var hoch := -0.8 if k.laune == "schreck" else 0.6 if k.aus else 1.0 + 0.35 * bart.x
		k._part("bart", at + Vector2(0, -5.0), dreh, Vector2(lerpf(c, 1.0, 0.25), clampf(hoch, -1.0, 1.6)))
		k._part("nase", at, 0.0, Vector2(lerpf(c, 1.0, 0.6), 1.0))

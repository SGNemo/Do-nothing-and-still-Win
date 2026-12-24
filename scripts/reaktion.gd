class_name Reaktion
extends Node3D
## Gegner reagieren auf das, was sie trifft: brennender Hosenboden, Röntgenbild, Kaugummibeine, Schreck, Mief und so weiter.
## So sieht man am Gegner, was der eigene Aufbau tut. Reine Darstellung, ändert in Sim nichts und benutzt auch nicht dessen Zufall.
##
## Welche Art ein Treffer hat, folgt aus der Schadensquelle (VON) und den Zuständen des Gegners. Trifft etwas anders als üblich,
## sagt man es vorher mit als(id, Reaktion.STROM). Lebende spielen eine Reaktion (_haltung), Tote einen Abgang (TOD, spiel).
## Bilder: tools/werkstatt/reaktion.py, gleiche Reihenfolge wie hier.

enum { HIEB, WUCHT, KNALL, FEUER, STROM, SCHLEIM, GIFT, SPUK, SCHNABEL, TANZ, GRIFF, DROHT }
enum { AUGEN, GERIPPE, SCHWEISS, BLASE, ASCHE, MIEF, ZUENDEL }
const FORMEN := 7.0
static var VON := {
	Sim.SRC_KESSEL: HIEB, Sim.SRC_SKELETT: HIEB, Sim.SRC_SCHLEIM: KNALL, Sim.SRC_IRRLICHT: STROM, Sim.SRC_GOLEM: WUCHT,
	Sim.SRC_KRAEHEN: SCHNABEL, Sim.SRC_GEIST: SPUK, Sim.SRC_PILZ: GIFT, Sim.SRC_FEUER: FEUER, Sim.SRC_MOPS: WUCHT,
	Sim.SRC_HASE: TANZ, Sim.SRC_KRAKE: GRIFF, Sim.SRC_HUHN: KNALL, Sim.SRC_FUND: KNALL, Sim.SRC_MIX: KNALL,
}
## Sekunden je Reaktion, Reihenfolge wie oben
const DAUER := [0.55, 0.6, 0.95, 1.15, 0.55, 0.9, 0.9, 1.2, 0.8, 0.85, 0.75, 0.7]
## Abgänge je Art, einer wird ausgelost. "puff" ist der ruhige.
static var TOD := {
	HIEB: ["kreisler", "weg", "platt", "puff"], WUCHT: ["papier", "papier", "platt", "weg"], KNALL: ["russ", "russ", "weg"],
	FEUER: ["fackel", "fackel", "asche"], STROM: ["strom"], SCHLEIM: ["schmilzt", "schmilzt", "blase"], GIFT: ["ballon", "kippt"],
	SPUK: ["ohnmacht", "ohnmacht", "schreck"], SCHNABEL: ["geklaut", "geklaut", "weg"], TANZ: ["tanzt", "tanzt", "puff"], GRIFF: ["wringt", "wringt", "schreck"],
}
const TOD_KESSEL := ["puff", "puff", "puff", "platt", "kreisler"] # seine Diener fällen die meisten, das bleibt ruhig
## Diese Abgänge spielt spiel(), die übrigen trick.gd. Sekunden
const EIGENE := {"kreisler": 0.8, "papier": 1.15, "russ": 1.05, "fackel": 1.3, "schmilzt": 0.95, "blase": 1.2, "kippt": 0.95, "ohnmacht": 0.95, "tanzt": 0.85, "wringt": 0.7,
	"fladen": 2.6, "kopfueber": 2.2, "ziehharmonika": 1.5, "linse": 2.1} # die letzten vier nur im Versuch, siehe dammbruch_welt.gd
const LIEGT := ["fladen", "kopfueber", "ziehharmonika"]
const LAEUFT := ["fackel", "tanzt", "kopfueber"] # in diesen Abgängen bewegen sich die Beine
const STEIF := ["ohnmacht", "kippt", "schmilzt", "russ"] # in diesen steht er noch da
## Dafür ist ein Großer zu schwer
const SCHWER := {"geklaut": "platt", "weg": "platt", "papier": "platt", "kreisler": "platt", "fackel": "asche", "blase": "schmilzt", "tanzt": "platt", "wringt": "platt"}
const TON := {KNALL: Color(0.2, 0.17, 0.2), FEUER: Color(0.3, 0.22, 0.2), SCHLEIM: Color(0.68, 1.12, 0.5), GIFT: Color(0.78, 1.08, 0.42), SPUK: Color(1.3, 1.3, 1.45)}
const HELL := Color(0.9, 0.86, 0.72, 0.6) # Staubfleck unter Plattgewalzten, hebt sie vom Boden ab
const RUSS := Color(0.12, 0.1, 0.12)
const MAX_SPIEL := 14 # so viele spielen zugleich, die übrigen zucken nur kurz
const MAX_SPIEL_KLEIN := 4

static var zwang := -1 # zum Ansehen: jeder Treffer hat diese Art, siehe tools/reaktionen.sh

class Stand: # was mit einem Gegner gerade los ist
	var art := -1
	var t := 0.0
	var dur := 1.0
	var seite := 1.0
	var stufe := 0
	var weg := Vector2.ZERO # Meter am Boden, um die er im Bild wegläuft
	var ton := Color.WHITE
	var als := -1
	var als_bis := 0.0
	var brennt := false
	var klebt := false
	var giftig := false
	var taumelt := false
	var rutscht := 0.0 # wird gestoßen, in diese Richtung
	var dunkel := false
	var besessen := false # ein Geist steckt in ihm, er kämpft gerade für dich
	var frei := true # Haltung ist wieder die übliche

class Zeichen:
	var form: int
	var pos: Vector3
	var vel: Vector3
	var size: float
	var t := 0.0
	var dur: float

var w: World
var mm := MultiMesh.new()
var voll := 0
var zeichen: Array[Zeichen] = []
var spielen := 0 # in diesem Bild
var spielten := 0 # im letzten
var t := 0.0

func _init(world: World) -> void:
	w = world

func bereit() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/wuerze.gdshader")
	m.set_shader_parameter("tafel", load("res://stil/effekte/reaktion.png"))
	m.set_shader_parameter("formen", FORMEN)
	m.render_priority = World.P_DROP
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = 60
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-5000, -5, -5000), Vector3(10000, 40, 10000))
	add_child(mi)

func start() -> void:
	zeichen.clear()
	voll = 0

# ---------------------------------------------------------------- Welche Art Treffer?

## Der nächste Treffer dieses Gegners hat diese Art, egal woher er kommt. Dort aufrufen, wo der Effekt gezeichnet wird.
func als(id: int, art: int) -> void:
	var s: World.Show = w.shows.get(id)
	if s == null or s.freund:
		return
	if s.rea == null:
		s.rea = Stand.new()
	s.rea.als = art
	s.rea.als_bis = t + 0.4

## Skills der Truppen, die anders treffen als die Truppe sonst
func skill(ev: Dictionary) -> void:
	if ev.get("skill", -1) == Sim.KRAKE: # Ohrfeige, da dreht es einen im Kreis
		als(ev.id, HIEB)

func _art(s: World.Show, src: int) -> int:
	var st := s.rea
	var a: int = VON.get(src, HIEB)
	if zwang >= 0:
		return zwang
	if st == null:
		return a
	if st.als >= 0:
		if t < st.als_bis:
			return st.als
		st.als = -1
	if src == Sim.SRC_MIX or src == Sim.SRC_FUND: # daher kommen auch Feuer und Gift ohne eigene Truppe
		return FEUER if st.brennt else GIFT if st.giftig else SCHLEIM if st.klebt else a
	if src == Sim.SRC_PILZ and st.klebt and not st.giftig: # Schleim ätzt
		return SCHLEIM
	if a == HIEB and randf() < 0.6: # ein einfacher Schlag, da zählt eher, was sonst an ihm klebt
		return FEUER if st.brennt else SCHLEIM if st.klebt else GIFT if st.giftig else a
	return a

## Ein Treffer sitzt. true: Er spielt jetzt eine Reaktion, das übliche Zucken entfällt.
func treffer(s: World.Show, src: int) -> bool:
	if s.freund or s.boss or not s.f.visible or w.trick.frei_tempo or spielten >= (MAX_SPIEL_KLEIN if w.trick.klein else MAX_SPIEL) or s.z.holt or s.z.schlag_in > 0.0 or s.z.flog:
		return false
	if s.rea == null:
		s.rea = Stand.new()
	var st := s.rea
	if st.art >= 0:
		return true
	if st.dunkel or st.taumelt or st.besessen:
		return false
	var a := _art(s, src)
	if _schwer(s) and a != STROM: # Große wackeln nur
		return false
	st.art = DROHT if a == HIEB and randf() < 0.45 and st.als < 0 else a
	st.t = 0.0
	st.dur = DAUER[st.art]
	st.stufe = 0
	st.frei = false
	st.seite = s.z.seite
	s.ouch = 1.6
	spielten += 1
	match st.art:
		KNALL, STROM, GRIFF, WUCHT:
			_pose(s, "ko", st.dur if st.art != WUCHT else 0.3)
		DROHT:
			_pose(s, "ausholen", st.dur)
		HIEB, SCHLEIM, GIFT:
			_pose(s, "getroffen", st.dur)
		SPUK:
			_pose(s, "getroffen", 0.35)
			_neu(SCHWEISS, s.feet + w.trick.by * _hoch(s) * 1.05, 2.3, 0.5)
		SCHNABEL:
			_pose(s, "getroffen", 0.3)
	if st.art == SCHLEIM:
		w.trick.klecks(s.feet, 1.9, Geschmack.COLOR[Geschmack.SCHLEIMIG], 1.2)
	return true

func _pose(s: World.Show, was: String, sek: float) -> void:
	var sf := s.f.sprite_frames
	if not sf.has_animation(was):
		was = "getroffen"
	if sf.has_animation(was):
		s.f.play(was)
		s.act = sek

## Nur Kolosse, der breite Sack vom Langfinger zählt nicht
func _schwer(s: World.Show) -> bool:
	return s.wide > 3.0 and s.art & 255 == Sim.KOLOSS

func _hoch(s: World.Show) -> float:
	return s.mitte * 2.0 * s.size

# ---------------------------------------------------------------- Lebende

## Je Bild und Gegner, bevor er seinen Ort bekommt. Gibt zurück, wohin er im Bild ausreißt.
func lauf(s: World.Show, u: Sim.Unit, delta: float) -> Vector3:
	var st := s.rea
	if st == null:
		if u.fall <= 0.0 and u.spuk <= 0.0 and u.burn_t <= 0.0 and u.slow_t <= 0.0 and u.poison_t <= 0.0 and u.stun <= 0.0 and u.shove_t <= 0.0 and u.lit or s.boss or u.kind == Sim.NEST:
			return Vector3.ZERO
		st = Stand.new()
		s.rea = st
	st.brennt = u.burn_t > 0.0
	st.klebt = u.slow_t > 0.0
	st.giftig = u.poison_t > 0.0
	st.taumelt = u.stun > 0.0 or u.fall > 0.0
	st.besessen = u.spuk > 0.0
	st.rutscht = u.vel.x if u.shove_t > 0.0 else 0.0
	st.dunkel = not u.lit
	var ziel := Vector2.ZERO
	if st.art >= 0:
		spielen += 1
		st.t += delta * w.trick._tempo()
		if st.t >= st.dur or u.air > 0.0 or u.fall > 0.0 or st.besessen or s.z.schlag_in > 0.0 or s.f.animation == &"angriff" or st.dunkel: # zuschlagen geht vor
			st.art = -1
		else:
			ziel = _flucht(s, st)
	if st.weg != Vector2.ZERO or ziel != Vector2.ZERO:
		st.weg = st.weg.lerp(ziel, 1.0 - exp(-(8.0 if ziel != Vector2.ZERO else 5.0) * delta))
		if ziel == Vector2.ZERO and st.weg.length_squared() < 0.0004:
			st.weg = Vector2.ZERO
	return Vector3(st.weg.x, 0.0, st.weg.y)

func _flucht(s: World.Show, st: Stand) -> Vector2:
	var aus := Vector2(s.feet.x - w.kpos.x, s.feet.z - w.kpos.z).normalized() # nie in den Kessel hinein
	match st.art:
		FEUER: # rennt im Zickzack
			return aus * 0.9 + Vector2(1.5 if int(st.t / 0.29) % 2 == (0 if st.seite > 0.0 else 1) else -1.5, 0) if st.t > 0.18 and st.t < 1.0 else Vector2.ZERO
		SPUK: # nichts wie weg
			return aus * 2.4 if st.t > 0.35 and st.t < 0.9 else Vector2.ZERO
		KNALL:
			return aus * 1.3
	return Vector2.ZERO

## Kurz bevor die Figur hingestellt wird, überschreibt die gefederte Haltung aus trick.gd.
func haltung(s: World.Show, u: Sim.Unit, delta: float) -> void:
	var st := s.rea
	var z := s.z
	st.ton = Color.WHITE
	if st.art < 0:
		if not st.frei: # federt von hier aus in die Ruhe
			st.frei = true
			z.wach = true
			z.spin = 0.0
			z.hv = 0.0
		if u.air > 0.0 or z.holt or z.schlag_in > 0.0 or st.dunkel or u.emerge > 0.0:
			return
		if st.taumelt: # liegt oder hängt benommen da
			if s.act < 0.1 and not _schwer(s):
				_pose(s, "ko", 0.1)
			z.tilt = 0.14 * sin(t * 9.0 + u.id)
			z.wach = true
		elif st.rutscht != 0.0: # stemmt sich dagegen, die Hacken qualmen
			z.tilt = signf(st.rutscht) * 0.35
			z.wach = true
			if w.trick.frei >= 3.0 and randf() < delta * 12.0:
				w.trick.frei -= 1.0
				w.trick.staub(s.feet, 0.6, 1)
		elif st.klebt and z.geht > 0.4 and not _schwer(s): # jeder Schritt zieht Fäden
			var zug := absf(sin((w.trick.schritt + z.eigen) * PI))
			z.q = 0.88 + 0.32 * zug
			z.tilt = -0.2 * zug * (-1.0 if s.left else 1.0)
			z.wach = true
		return
	var k := st.t / st.dur
	var hoch := _hoch(s)
	var by := w.trick.by
	var mitte := s.f.position + by * hoch * 0.5
	z.wach = true
	match st.art:
		HIEB: # dreht sich wie ein Kreisel aus
			var c := cos(k * TAU * 2.0)
			z.quer = lerpf(c if absf(c) > 0.15 else 0.15, 1.0, k * k)
			z.q = 1.08
		DROHT, SCHNABEL: # duckt sich weg und schüttelt dann die Faust
			if st.art == SCHNABEL and st.t < 0.3:
				z.q = 0.6 + 0.05 * sin(t * 60.0)
				z.tilt = 0.0
			else:
				if st.art == SCHNABEL and st.stufe == 0:
					st.stufe = 1
					_pose(s, "ausholen", st.dur - st.t)
				z.tilt = 0.12 * sin(t * 34.0) - 0.1 * (-1.0 if s.left else 1.0)
				z.hop = 0.35 * absf(sin(t * 17.0))
				z.q = 1.1
		WUCHT: # erst Pfannkuchen, dann Ziehharmonika
			if st.t < 0.28:
				z.q = 0.32 + 0.03 * sin(t * 70.0)
				z.quer = 1.1
				z.hop = 0.0
			elif st.stufe == 0:
				st.stufe = 1
				z.q = 1.6
				z.qv = 0.0
				z.hv = 7.0
		KNALL: # Salto, dann liegt er verrußt da und blinzelt
			st.ton = Color(0.3, 0.27, 0.3).lerp(Color.WHITE, smoothstep(0.75, 1.0, k))
			var j := minf(1.0, st.t / 0.5)
			z.hop = 3.0 * sin(j * PI)
			z.spin = -st.seite * TAU * j if j < 1.0 else 0.0
			if j >= 1.0:
				if st.stufe == 0:
					st.stufe = 1
					z.q = 0.6
				if k < 0.88:
					_setz(AUGEN, _bild(u.id), s.f.position + by * hoch * 0.62, 1.25)
		FEUER: # springt auf und rennt mit brennendem Hosenboden herum
			if st.t < 0.2:
				z.hop = 1.9 * sin(st.t / 0.2 * PI)
				z.q = 1.35
			else:
				s.act = 0.0
				z.tilt = -0.22 * (-1.0 if s.left else 1.0)
			_zuendel(s.f.position, hoch, s.wide * s.size, s.left, u.id)
		STROM: # im Dunkeln sieht man das Gerippe
			st.ton = strom(st.t, mitte, hoch)
			z.off = Vector2(0.14 * sin(t * 80.0), 0)
			z.q = 1.12
			z.tilt = 0.0
			if s.act <= 0.05 and st.stufe == 0:
				st.stufe = 1
				if not w.trick.klein:
					w.trick.marke(Trick.KRINGEL, s.feet + by * hoch, 1.4, Trick.FAHL, 0.6, by * 0.8, 0.0)
		SCHLEIM: # klebt fest, zieht sich lang und schnalzt zurück
			var zug := absf(sin(k * TAU))
			st.ton = Color.WHITE.lerp(TON[SCHLEIM], 0.8)
			z.q = 0.82 + 0.75 * zug * zug
			z.quer = 0.95
			z.tilt = 0.3 * zug * st.seite * (1.0 if k < 0.5 else -1.0)
		GIFT: # schluckt, bläht die Backen, dann muss es raus
			st.ton = Color.WHITE.lerp(TON[GIFT], 1.0 - smoothstep(0.8, 1.0, k))
			if k < 0.6:
				z.quer = 1.0 + 0.45 * k / 0.6
				z.q = 1.0 + 0.05 * sin(t * 40.0)
				z.tilt = 0.1 * sin(t * 11.0)
			elif st.stufe == 0:
				st.stufe = 1
				z.q = 0.65
				_neu(MIEF, s.feet + by * hoch * 1.05, 2.2, 0.7)
		SPUK:
			if st.t < 0.35:
				st.ton = TON[SPUK]
				z.q = 1.5
				z.hop = 0.9 * sin(st.t / 0.35 * PI)
				z.off = Vector2(0.1 * sin(t * 75.0), 0)
			else:
				z.tilt = -0.25 * (-1.0 if s.left else 1.0) * (1.0 - k)
		TANZ: # die Trommel fährt ihm in die Beine
			var b := st.t / st.dur * 3.0
			z.hop = 0.9 * absf(sin(b * PI))
			z.tilt = 0.32 * (1.0 if int(b) % 2 == 0 else -1.0) * absf(sin(b * PI))
			z.q = 1.18 - 0.45 * pow(1.0 - absf(sin(b * PI)), 3.0)
		GRIFF: # wird langgezogen und zappelt
			z.q = 1.35 + 0.12 * sin(t * 30.0)
			z.tilt = 0.2 * sin(t * 24.0)

func _zuendel(fuss: Vector3, hoch: float, breit: float, links: bool, id: int) -> void:
	var q := clampf(hoch * 0.85, 1.3, 2.4)
	_setz(ZUENDEL, _bild(id, 14.0), fuss + w.trick.by * hoch * 0.3 + w.trick.bx * breit * (0.5 if links else -0.5), q, 1.0 if links else 0.0)

## Stromschlag: Farbton der Figur, in den dunklen Bildern zeichnet er dazu das Gerippe.
func strom(zeit: float, mitte: Vector3, hoch: float) -> Color:
	if int(zeit * 12.0) % 2 == 1:
		return Color(1.8, 1.8, 1.5)
	_setz(GERIPPE, _bild(0, 16.0), mitte, minf(4.5, hoch * 1.1))
	return Color(0.06, 0.05, 0.1)

# ---------------------------------------------------------------- Tote

## Wie geht er ab? Leer: Es bleibt beim ruhigen Verpuffen.
func todesart(s: World.Show, src: int, schwer: bool) -> String:
	var a := _art(s, src)
	var wahl: Array = TOD_KESSEL if a == HIEB and src == Sim.SRC_KESSEL else TOD[mini(a, GRIFF)]
	var out: String = wahl[randi() % wahl.size()]
	return SCHWER.get(out, out) if schwer else out

## Seinen eigenen Abgang spielt er vor allem, wenn ihn nichts Besonderes trifft.
func witz(s: World.Show, src: int) -> float:
	return Trick.WITZ if VON.get(src, HIEB) == HIEB and (s.rea == null or not (s.rea.brennt or s.rea.klebt or s.rea.giftig)) else 0.12

## Auch wer nur verpufft, trägt die Farbe dessen, was ihn erwischt hat.
func ton(s: World.Show) -> Color:
	return TON.get(_art(s, s.z.src), Color.WHITE) if s.z.src >= 0 and not s.freund else Color.WHITE

## Ein Abgang, k von 0 bis 1. Gibt die Größe des Schattens zurück.
func spiel(a: Trick.Akt, k: float) -> float:
	var s := a.s
	var f := s.f
	var g := s.size
	var p := a.von
	var d := s.z.seite
	var bx := w.trick.bx
	var by := w.trick.by
	var hoch := _hoch(s)
	var zeigen := s.rea == null or not s.rea.dunkel
	match a.art:
		"kreisler": # schraubt sich in die Höhe wie ein Kreisel
			var c := cos(k * k * 38.0)
			var q := 1.0 - 0.7 * k * k
			_stell(s, p + by * 7.0 * k * k, g * q * (c if absf(c) > 0.12 else 0.12), g * q * (1.0 + 0.3 * k))
			return 1.0 - k
		"papier": # platt gewalzt, dann trägt ihn der Wind davon
			if k < 0.3:
				_stell(s, p, g * 1.6, g * (0.14 + 0.04 * sin(k * 90.0)))
				return 1.5
			var j := (k - 0.3) / 0.7
			_stell(s, p + bx * (d * 5.0 * j + 1.7 * sin(j * 10.0)) + by * (6.5 * j), g * 1.45 * (1.0 - 0.4 * j), g * 0.16, 0.5 * cos(j * 10.0) * d)
			return 1.0 - j
		"russ": # steht verkohlt da, blinzelt zweimal und fällt in sich zusammen
			f.modulate = RUSS
			var q := 1.0 - 0.94 * smoothstep(0.68, 0.86, k)
			_stell(s, p, g * (1.0 + 0.3 * (1.0 - q)), g * q)
			if zeigen:
				if q < 0.5:
					_setz(ASCHE, _bild(s.id), p + by * 0.45, 1.7)
				_setz(AUGEN, _bild(s.id), p + by * maxf(0.45, hoch * 0.62 * q), 1.3 if q > 0.5 else 0.9)
			return 1.0
		"fackel": # rennt brennend los und ist ein Häufchen Asche, bevor er ankommt
			var j := minf(1.0, k / 0.45)
			var wo := p + bx * d * 3.4 * j
			var q := 1.0 - 0.95 * smoothstep(0.45, 0.58, k)
			f.modulate = Color.WHITE.lerp(RUSS, smoothstep(0.1, 0.42, k))
			if a.stufe == 0:
				a.stufe = 1
				f.schau(d < 0.0)
			_stell(s, wo + by * 0.6 * absf(sin(k * 26.0)) * (1.0 - j), g * (1.0 + 0.3 * (1.0 - q)), g * q, -0.25 * d * q)
			f.visible = q > 0.1
			if zeigen:
				if q > 0.6:
					_zuendel(wo, hoch, s.wide * g, d < 0.0, s.id)
				else:
					var klein := 1.0 - smoothstep(0.93, 1.0, k)
					_setz(ASCHE, _bild(s.id), wo + by * 0.5 * klein, 1.8 * klein)
					_setz(AUGEN, _bild(s.id), wo + by * 0.5 * klein, 0.85 * klein)
			return 1.0 - j * 0.5
		"schmilzt": # zerläuft zur Pfütze
			f.modulate = TON[SCHLEIM]
			if a.stufe == 0:
				a.stufe = 1
				w.trick.klecks(p, 2.6 * maxf(1.0, s.wide * 0.6), Geschmack.COLOR[Geschmack.SCHLEIMIG], 1.6)
			var q := lerpf(1.0, 0.08, smoothstep(0.0, 0.85, k))
			_stell(s, p, g * lerpf(1.0, 1.55, k) * (1.0 + 0.05 * sin(a.t * 22.0)), g * q, 0.06 * sin(a.t * 14.0) * q)
			if zeigen and q < 0.45:
				_setz(AUGEN, _bild(s.id), p + by * (hoch * q * 0.6 + 0.15), 1.0 - 0.5 * smoothstep(0.85, 1.0, k))
			return 0.0
		"blase": # schwebt in einer Schleimblase davon, bis sie platzt
			f.modulate = Color.WHITE.lerp(TON[SCHLEIM], 0.6)
			var m := p + by * (hoch * 0.5 + 4.2 * k * k) + bx * 0.5 * sin(k * 9.0)
			var q := lerpf(1.0, 0.72, minf(1.0, k * 4.0))
			f.visible = k < 0.88
			_stell(s, m - by * s.mitte * g * q, g * q, g * q, 0.0, 0.5 * sin(a.t * 6.0))
			if zeigen:
				_setz(BLASE, mini(5, int(fposmod(a.t * 9.0, 6.0))) if k < 0.88 else 6 if k < 0.94 else 7, m, hoch * 1.45 * minf(1.0, 0.4 + k * 6.0))
			return 1.0 - k
		"kippt", "ohnmacht": # fällt stocksteif um, federt einmal nach und ist weg
			f.modulate = TON[GIFT if a.art == "kippt" else SPUK]
			var j := maxf(0.0, k - 0.22) / 0.33
			var kipp := minf(1.0, j * j) if j < 1.0 else 1.0 - 0.12 * absf(sin((k - 0.55) * 14.0)) * (1.0 - k)
			var weg := smoothstep(0.88, 1.0, k)
			_stell(s, p + bx * 0.08 * sin(a.t * 60.0) * (1.0 - minf(1.0, j)), g * (1.0 - weg), g * (1.0 - weg), -d * PI * 0.48 * kipp)
			if a.stufe == 0:
				a.stufe = 1
				if zeigen:
					_neu(SCHWEISS if a.art == "ohnmacht" else MIEF, p + by * hoch * 1.05, 2.2, 0.5)
			elif a.stufe == 1 and j >= 1.0: # schlägt auf
				a.stufe = 2
				w.trick.staub(p - bx * d * -hoch * 0.5, 0.9)
			return 1.2
		"tanzt": # tanzt sich um den Verstand
			var b := k * 4.0
			var auf := absf(sin(b * PI))
			_stell(s, p + by * 1.5 * auf * (0.6 + k), g * (1.0 + 0.3 * k), g * (0.8 + 0.4 * auf), 0.45 * auf * (1.0 if int(b) % 2 == 0 else -1.0))
			return 1.0 - 0.4 * auf
		"wringt": # wird ausgewrungen wie ein Lappen
			var c := cos(k * 24.0)
			_stell(s, p, g * lerpf(0.9, 0.12, k) * (c if absf(c) > 0.3 else 0.3), g * lerpf(1.2, 1.9, k), 0.08 * sin(a.t * 50.0))
			if a.stufe == 0 and k > 0.3:
				a.stufe = 1
				if zeigen:
					_neu(SCHWEISS, p + by * hoch * 0.6, 2.4, 0.4)
			return 1.0 - 0.5 * k
		"fladen": # klatscht hin, wabbelt aus und bleibt als Pfannkuchen liegen
			var weg := smoothstep(0.86, 1.0, k)
			var wabbel := sin(a.t * 34.0) * exp(-a.t * 5.0)
			var dick := 1.0 if s.wide < 3.0 else 0.75
			_stell(s, p, g * dick * (1.85 + 0.35 * wabbel) * (1.0 - weg), g * (0.36 - 0.14 * wabbel) * (1.0 - weg * 0.8))
			if a.stufe == 0:
				a.stufe = 1
				w.trick.klecks(p, 3.4 * dick, HELL, a.dur)
				if w.trick.frei >= 1.0:
					w.trick.frei -= 1.0
					w.trick.staub(p, 1.2)
			return 0.0
		"kopfueber": # steckt mit dem Kopf im Boden, strampelt und kippt dann um
			var um := smoothstep(0.72, 0.84, k)
			var weg := smoothstep(0.92, 1.0, k)
			var platt := lerpf(1.0, 0.36, um)
			_stell(s, p - by * hoch * 0.22 * (1.0 - um), g * lerpf(1.0, 1.7, um) * (1.0 - weg), g * platt * (1.0 - weg), 0.0, PI + 0.16 * sin(a.t * 19.0) * (1.0 - um))
			if a.stufe == 0:
				a.stufe = 1
				w.trick.klecks(p, 2.6, HELL, a.dur)
				if w.trick.frei >= 1.0:
					w.trick.frei -= 1.0
					w.trick.staub(p, 1.2)
			return 0.0
		"ziehharmonika": # zusammengeschoben, federt hoch und runter wie eine Quetschkommode, dann ist die Luft raus
			var luft := 1.0 - smoothstep(0.55, 0.85, k)
			var hub := 0.35 + 0.42 * absf(sin(a.t * 9.0)) * luft - 0.22 * (1.0 - luft)
			var weg := smoothstep(0.92, 1.0, k)
			_stell(s, p, g * (1.75 - hub) * (1.0 - weg), g * hub * (1.0 - weg), 0.12 * sin(a.t * 9.0) * luft)
			return 0.8 * (1.0 - weg)
		"linse": # fliegt genau in die Kamera, klebt am Glas und rutscht quietschend hinunter
			var c := w.cam.global_transform
			var nah := 9.0 * w.nah
			var glas := c.origin - c.basis.z * nah + bx * d * nah * 0.24 + by * nah * 0.1
			f.sorting_offset = 40.0
			var gr := g * 1.05 * w.nah
			if k < 0.16:
				var j := k / 0.16
				_stell(s, p.lerp(glas, j) - by * s.mitte * gr * j, lerpf(g, gr, j), lerpf(g, gr, j), 0.0, -d * 9.0 * (1.0 - j))
				return 1.0 - j
			if a.stufe == 0:
				a.stufe = 1
				w.trick.stoss(Vector2.DOWN, 0.6)
			var j := (k - 0.16) / 0.84
			var klatsch := sin(j * 40.0) * exp(-j * 9.0)
			var rutsch := maxf(0.0, j - 0.3) / 0.7
			_stell(s, glas - by * (s.mitte * gr + nah * 0.75 * rutsch * rutsch), gr * (1.3 + 0.25 * klatsch) * (1.0 - 0.15 * rutsch), gr * (0.9 - 0.2 * klatsch + 0.45 * rutsch), 0.18 * d)
			return 0.0
	return 0.0

func schluss(a: Trick.Akt) -> void:
	var p := a.s.f.position
	match a.art:
		"kreisler", "papier":
			if not w.trick.klein:
				w.trick.marke(Trick.GLANZ, p, 2.0, Trick.CREME, 0.3, Vector3.ZERO, 0.0)
		"russ", "kippt", "ohnmacht", "wringt", "ziehharmonika":
			w.trick.marke(Trick.WOLKE, p + w.trick.by * 0.4, 1.3 * a.s.size, Trick.FAHL, 0.4)
		"tanzt":
			w.trick.marke(Trick.STERN, p + w.trick.by, 2.0, World.GOLD, 0.3)

func _stell(s: World.Show, p: Vector3, sx: float, sy: float, tilt := 0.0, spin := 0.0) -> void:
	w.trick._setz(s.f, p, sx, sy, tilt, spin, s.mitte)

# ---------------------------------------------------------------- Zeichen

func _bild(versatz: int, tempo := 6.0) -> int:
	return int(t * tempo + versatz) % 8

func _setz(form: int, bild: int, pos: Vector3, size: float, spiegel := 0.0) -> void:
	if voll >= mm.instance_count:
		return
	mm.set_instance_transform(voll, Transform3D(Basis.from_scale(Vector3(maxf(0.01, size), maxf(0.01, size), 1.0)), pos))
	mm.set_instance_color(voll, Color.WHITE)
	mm.set_instance_custom_data(voll, Color(form, bild, spiegel, 0.0))
	voll += 1

func _neu(form: int, pos: Vector3, size: float, dur: float) -> void:
	if zeichen.size() > 20:
		return
	var z := Zeichen.new()
	z.form = form
	z.pos = pos
	z.size = size
	z.dur = dur
	zeichen.append(z)

## Einmal je Bild, wenn alle Figuren und Abgänge gezeichnet sind.
func laufen(delta: float) -> void:
	t += delta
	spielten = spielen
	spielen = 0
	for i in range(zeichen.size() - 1, -1, -1):
		var z := zeichen[i]
		z.t += delta
		if z.t >= z.dur:
			zeichen.remove_at(i)
		else:
			_setz(z.form, mini(7, int(z.t / z.dur * 8.0)), z.pos, z.size)
	mm.visible_instance_count = voll
	voll = 0

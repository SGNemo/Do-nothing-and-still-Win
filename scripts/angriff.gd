class_name Angriff
extends RefCounted
## Wie deine zwölf Truppen zuschlagen: ausholen, Einschlag, nachschwingen, mit jeder Stufe wilder. Reine Darstellung, liest nur.
##
## Die Regeln schlagen oft öfter zu, als ein Auge folgen kann (Geist und Krähen alle 0,2 Sekunden). Gezeigt wird deshalb höchstens
## ein Schlag je `pause`, dafür mit richtigem Ausholen. Er liegt immer auf einem Treffer aus den Regeln.
## Bilder: `ausholen` ist eine Folge (0 locker, 3 gespannt, 4 und 5 zittern), `angriff` beginnt mit dem Wischbild.
## Ab Stufe WILD gelten `ausholen-wild` und `angriff-wild`. Gezeichnet in tools/werkstatt/figuren/truppen.py.
## Schlusspointe: Nach FOLGE normalen Schlägen kommt ein eigener großer Gag (`ausholen-pointe`, `angriff-pointe`, gezeichnet in pointen.py),
## ab Stufe 2 und mit jeder Stufe öfter. Jeder zweite normale Schlag kommt aus der Gegenrichtung, damit sich nichts sofort wiederholt.
## Die Fläche am Boden (flaechen.gd) füllt sich im selben Maß wie das Ausholen und blitzt mit dem Wischbild.

const WILD := 3 # ab dieser Stufe übertriebene Bilder
const VOR := 0.24 # Sekunden zum Ausholen
const FOLGE := [99, 99, 3, 2, 1] # so viele normale Schläge vor einer Schlusspointe, je Stufe
const POINTE_RUHE := 0.3 # Sekunden zwischen zwei Pointen der ganzen Bande, sonst sieht man keine
const POINTE_VOR := 0.4 # Sekunden zum Ausholen, man soll das große Ding kommen sehen
const POINTE_GROSS := 0.75 # um so viel wächst die Figur dabei, bei großer Bande weniger
const POINTE_PAUSE := 1.0
const MAX_NACH := 10 # Nachbilder zugleich
const NACH := 0.2

## Ausholen: q Höhe, t Neigung nach hinten, zug Schritt zurück, hop vom Boden. Schlag: sq sqv Höhe und ihr Schwung, stoss Satz nach vorn (minus: Rückstoß), kipp Neigung, sprung Hüpfer.
## pause: so lange liegt mindestens zwischen zwei gezeigten Schlägen, weit: so nah muss jemand sein.
const ART := {
	Sim.SKELETT: {"q": 0.94, "t": 0.14, "zug": 0.45, "hop": 0.0, "sq": 1.08, "sqv": 3.0, "stoss": 13.0, "kipp": -5.0, "sprung": 0.0, "pause": 0.5, "weit": 2.4},
	Sim.SCHLEIM: {"q": 1.0, "t": 0.0, "zug": 0.0, "hop": 0.0, "sq": 1.0, "sqv": 0.0, "stoss": 0.0, "kipp": 0.0, "sprung": 0.0, "pause": 0.5, "weit": 14.0},
	Sim.IRRLICHT: {"q": 0.94, "t": -0.1, "zug": -0.3, "hop": 0.0, "sq": 1.2, "sqv": 2.0, "stoss": -9.0, "kipp": 5.0, "sprung": 0.0, "pause": 0.6, "weit": 10.0},
	Sim.GOLEM: {"q": 1.06, "t": 0.08, "zug": 0.2, "hop": 0.75, "sq": 0.78, "sqv": -3.0, "stoss": 4.0, "kipp": 0.0, "sprung": 0.0, "pause": 0.65, "weit": 2.7},
	Sim.KRAEHEN: {"q": 1.0, "t": 0.2, "zug": 0.7, "hop": 0.9, "sq": 1.1, "sqv": 0.0, "stoss": 17.0, "kipp": -4.0, "sprung": 0.0, "pause": 0.65, "weit": 2.8},
	Sim.GEIST: {"q": 0.94, "t": 0.1, "zug": 0.4, "hop": 0.0, "sq": 1.22, "sqv": 3.0, "stoss": 10.0, "kipp": -4.0, "sprung": 3.0, "pause": 0.8, "weit": 2.4},
	Sim.PILZ: {"q": 0.95, "t": 0.0, "zug": 0.0, "hop": 0.0, "sq": 1.2, "sqv": 2.0, "stoss": -3.0, "kipp": 3.0, "sprung": 6.0, "pause": 1.0, "weit": 0.0},
	Sim.FEUER: {"q": 0.96, "t": 0.12, "zug": 0.2, "hop": 0.0, "sq": 1.06, "sqv": 2.0, "stoss": 5.0, "kipp": -5.0, "sprung": 0.0, "pause": 0.8, "weit": 3.4},
	Sim.MOPS: {"q": 1.0, "t": 0.0, "zug": 0.7, "hop": 0.0, "sq": 1.0, "sqv": 0.0, "stoss": 8.0, "kipp": 0.0, "sprung": 0.0, "pause": 0.4, "weit": 16.0},
	Sim.HASE: {"q": 1.05, "t": 0.06, "zug": 0.0, "hop": 0.55, "sq": 0.8, "sqv": -2.0, "stoss": 0.0, "kipp": 0.0, "sprung": 0.0, "pause": 0.5, "weit": 0.0},
	Sim.KRAKE: {"q": 0.96, "t": 0.1, "zug": 0.4, "hop": 0.0, "sq": 1.05, "sqv": 0.0, "stoss": 9.0, "kipp": -3.0, "sprung": 0.0, "pause": 0.6, "weit": 8.4},
	Sim.HUHN: {"q": 0.92, "t": 0.0, "zug": -0.1, "hop": 0.0, "sq": 1.15, "sqv": 2.0, "stoss": 6.0, "kipp": -4.0, "sprung": 6.0, "pause": 0.6, "weit": 0.0},
}
const OHNE_EREIGNIS := [Sim.IRRLICHT, Sim.GEIST, Sim.PILZ, Sim.FEUER] # für sie meldet die Simulation keinen Schlag, er ist am Nachladen zu sehen

class Stand:
	var k := 0.0 # so weit ist ausgeholt
	var her := 9.0 # Sekunden seit dem letzten gezeigten Schlag
	var cd := 0.0
	var dauer := 0.0 # so lange lädt sie zurzeit nach, in Spielsekunden
	var wild := false
	var stufe := 1
	var zahl := 0 # normale Schläge seit der letzten Pointe
	var pointe := false # der nächste (oder laufende) Schlag ist eine
	var war := false # der letzte war eine
	var rast := false
	var gross := 0.0 # für die Pointe wächst sie, 0 bis 1
	var um := 0 # so viele hat der Rollmops auf dieser Bahn schon umgeworfen
	var dir := Vector2.RIGHT # wohin es geht
	var nah := false
	var ziel: Sim.Unit
	var spur := 0.0
	var rest := 0 # so viele Nachbilder folgen noch

class Nachbild:
	var f: Statist
	var t := 0.0
	var a := 0.4

var trick: Trick
var w: World
var nach: Array[Nachbild] = []
var pointe_ab := 0.0 # vorher beginnt keine neue Pointe
var schlaege := {} # Kennungen, die in diesem Bild zugeschlagen haben, liest die Fläche

func _init(t: Trick) -> void:
	trick = t
	w = t.w

func leer() -> void:
	for n in nach:
		n.f.queue_free()
	nach.clear()
	pointe_ab = 0.0
	schlaege.clear()

static func macht(u: Sim.Unit, enemy: bool) -> bool:
	return not enemy and u.kind < Sim.KINDS

func stand(s: World.Show) -> Stand:
	if s.z.ang == null:
		s.z.ang = Stand.new()
	return s.z.ang

## Wie wild, 1 bis 1,75
static func wucht(st: Stand) -> float:
	return 1.0 + 0.25 * (st.stufe - 1)

## Bild für diese Bewegung, ab Stufe WILD die übertriebene Fassung
func bild(s: World.Show, anim: String) -> StringName:
	if s.z.ang != null and s.z.ang.pointe and s.f.gang.has(StringName(anim + "-pointe")):
		return StringName(anim + "-pointe")
	if s.z.ang != null and s.z.ang.wild and s.f.gang.has(StringName(anim + "-wild")):
		return StringName(anim + "-wild")
	return StringName(anim)

## Zeigt das Ausholen genau so weit, wie es ist
func hol_bild(s: World.Show) -> void:
	w._play(s.f, bild(s, "ausholen"))
	s.f.speed_scale = 0.0
	var k: float = s.z.ang.k
	s.f.frame = mini(int(k * 4.0), 3) if k < 0.99 else 4 + int(w.t * 24.0) % 2

## Ein Schlag aus den Regeln. false: Der letzte ist noch zu sehen, dieser bleibt ohne Bild.
func will(s: World.Show) -> bool:
	var st := stand(s)
	return not st.rast and st.her >= _pause(st, s) * 0.8

func _pause(st: Stand, s: World.Show) -> float:
	return maxf(ART[s.tr].pause * (1.12 - 0.08 * st.stufe), POINTE_PAUSE if st.war else 0.0) / trick._tempo()

## In jedem Bild vor dem Zeichnen. Liefert, wie weit ausgeholt ist.
func fuehre(s: World.Show, u: Sim.Unit, delta: float, moving: bool) -> float:
	var st := stand(s)
	var a: Dictionary = ART[u.kind]
	s.tr = u.kind
	st.stufe = clampi(w.sim.level[u.kind], 1, 4)
	if s.act <= 0.0: # mitten im Schlag wechselt niemand die Waffe
		st.wild = st.stufe >= WILD
		if st.zahl < FOLGE[st.stufe] or trick.klein or trick.frei_tempo:
			st.pointe = false
		elif not st.pointe and st.nah and st.k <= 0.0 and w.t >= pointe_ab:
			st.pointe = true
			pointe_ab = w.t + POINTE_RUHE
	if not moving:
		return st.k
	st.her += delta
	st.rast = w.sim.has_method("rast") and w.sim.rast(u)
	if st.rast: # ausgerastet, das zeichnet rauschbild.gd
		st.k = 0.0
		st.rest = 0
		st.cd = u.cd
		s.z.schlag_in = -1.0
		return 0.0
	var neu := u.cd > st.cd + 0.05
	st.cd = u.cd
	if neu:
		st.dauer = u.cd
	if u.kind == Sim.MOPS: # sein Schlag sitzt da, wo er unterwegs den Ersten umwirft
		var um: int = u.done.size() if u.hold > 0.0 and u.done != null else 0
		if um > st.um and s.act <= 0.0 and will(s):
			w._act(s, "angriff", 0.3)
			schlag(s, signf(u.vel.x) if absf(u.vel.x) > 0.3 else 1.0)
		st.um = um
	if u.hold > 0.0 and u.kind == Sim.MOPS or u.emerge > 0.0: # rollt schon
		st.k = 0.0
		return 0.0
	if (w.bildnr + u.id) % 4 == 0 or neu:
		_schau(st, u, a.weit)
	if neu and st.nah and u.kind in OHNE_EREIGNIS and will(s) and s.z.schlag_in < 0.0:
		s.z.schlag_in = 0.0 if u.kind == Sim.IRRLICHT else trick.rest() # der Blitz ist schon da
	if s.z.schlag_in >= 0.0:
		st.k = 1.0
		return 1.0
	# Wann kommt der nächste, den man sieht?
	var in_ := u.cd / w.pace
	if st.dauer > 0.0 and st.her + in_ < _pause(st, s) * 0.8:
		in_ += st.dauer / w.pace * ceilf((_pause(st, s) * 0.8 - st.her - in_) / (st.dauer / w.pace))
	var soll := clampf(1.0 - in_ / ((POINTE_VOR if st.pointe else VOR) / trick._tempo()), 0.0, 1.0) if st.nah and s.act <= 0.0 else 0.0
	st.k = move_toward(st.k, soll, delta / (0.1 if soll > st.k else 0.16))
	return st.k

## Ist jemand da, den es gleich trifft, und wo?
func _schau(st: Stand, u: Sim.Unit, weit: float) -> void:
	var t := u.target
	st.ziel = null
	if weit <= 0.0:
		st.nah = u.kind != Sim.PILZ or _nah(u.pos, maxf(1.0, u.home)) != null
	elif t != null and not t.gone and t.pos.distance_squared_to(u.pos) < weit * weit:
		st.nah = true
		st.ziel = t
	else:
		st.ziel = _nah(u.pos if u.kind != Sim.IRRLICHT else w.sim.kp, weit)
		st.nah = st.ziel != null
	if st.ziel != null and st.ziel.pos.distance_squared_to(u.pos) > 0.01:
		st.dir = (st.ziel.pos - u.pos).normalized()

func _nah(p: Vector2, r: float) -> Sim.Unit:
	var best: Sim.Unit = null
	var d := r * r
	for e in w.sim.enemies:
		var q := e.pos.distance_squared_to(p)
		if q < d and not e.gone and e.emerge <= 0.0 and e.air <= 0.0:
			d = q
			best = e
	return best

## Für die Schlusspointe wächst die Figur und tritt nach vorn, sonst geht der Gag im Gedränge unter. Ruft DammbruchWelt._place.
func wachsen(s: World.Show, delta: float, bande: float) -> float:
	var st: Stand = s.z.ang
	if st == null:
		return 1.0
	var soll := 0.0
	if st.pointe and not st.rast:
		soll = st.k if s.act <= 0.0 else clampf(s.act * 5.0, 0.0, 1.0)
	st.gross = lerpf(st.gross, soll, 1.0 - exp(-(22.0 if soll > st.gross else 12.0) * delta))
	if st.gross < 0.01:
		if st.gross > 0.0: # einmal zurück in die Reihe
			st.gross = 0.0
			s.f.sorting_offset = 0.0
		return 1.0
	s.f.sorting_offset = 1.6 * st.gross
	return 1.0 + POINTE_GROSS / bande * st.gross

## Haltung beim Ausholen: Höhe, Neigung, Versatz am Boden, Hüpfer. f ist die Blickrichtung.
func haltung(s: World.Show, f: float) -> Array:
	var st: Stand = s.z.ang
	var a: Dictionary = ART[s.tr]
	var k := st.k * st.k * wucht(st)
	var gegen := st.zahl % 2 == 1 and not st.pointe
	return [1.0 + (a.q - 1.0) * k, a.t * f * minf(k, 1.3) * (-0.8 if gegen else 1.0), _wohin(st, f) * -a.zug * k * (0.4 if st.pointe else 1.0), (a.hop + (0.3 if gegen else 0.0)) * k]

func _wohin(st: Stand, f: float) -> Vector2:
	return st.dir if st.ziel != null and signf(st.dir.x) == f else Vector2(f, 0.0)

## Der Schlag. Das Wischbild steht schon, hier kommen Schwung, Staub und ab Stufe 2 Nachbilder dazu.
func schlag(s: World.Show, f: float) -> void:
	var st := stand(s)
	var a: Dictionary = ART[s.tr]
	var z := s.z
	var m := wucht(st) * (1.35 if st.pointe else 1.0)
	st.k = 0.0
	st.war = st.pointe
	st.zahl = 0 if st.pointe else st.zahl + 1
	st.her = 0.0
	st.rest = st.stufe - 1 if not trick.klein and not trick.frei_tempo else 0
	st.spur = 0.0
	schlaege[s.id] = true
	z.q = 1.0 + (a.sq - 1.0) * m
	z.qv = a.sqv * m
	z.tv = a.kipp * f * m * (1.0 if st.zahl % 2 == 1 or st.war else -0.6)
	z.ov = _wohin(st, f) * a.stoss * m
	if a.sprung > 0.0:
		z.hv = a.sprung * sqrt(m)
	if st.war:
		_platt(s, st)
	match s.tr:
		Sim.GOLEM:
			z.hop = 0.0
			trick.staub(s.feet, (0.8 + 0.25 * st.stufe) * s.size, 2 if st.stufe < 3 else 4)
			if st.stufe >= WILD:
				trick.beben(s.feet, 3.0, 4.0 + st.stufe)
				if trick.frei >= 2.0:
					trick.frei -= 2.0
					trick.welle(s.feet, 6.0)
		Sim.HASE:
			z.hop = 0.0
			if st.stufe >= 2 and trick.frei >= 2.0:
				trick.frei -= 2.0
				trick.welle(s.feet, 3.0 + st.stufe)
		Sim.SKELETT, Sim.MOPS, Sim.HUHN, Sim.KRAKE:
			if st.stufe >= 2 and trick.frei >= 1.0:
				trick.frei -= 1.0
				trick.staub(s.feet - trick.bx * 0.5 * f, 0.55 + 0.1 * st.stufe, 1)

## Die Schlusspointe trifft sichtbar: Wer am Einschlag steht, wird platt und geht wieder auf. Nur im Bild, die Regeln haben schon entschieden.
func _platt(s: World.Show, st: Stand) -> void:
	var p := st.ziel.pos if st.ziel != null and not st.ziel.gone else Vector2(s.feet.x, s.feet.z)
	var n := 0
	for e in w.sim.enemies:
		if n >= 6:
			break
		if e.gone or e.air > 0.0 or Sim.is_boss(e.kind) or e.pos.distance_squared_to(p) > 5.0 or not w.shows.has(e.id):
			continue
		var z: Trick.Zug = w.shows[e.id].z
		z.q = 0.32
		z.qv = 0.0
		z.wach = true
		n += 1
	if n > 0:
		trick.staub(World.v3(p), 0.9 + 0.15 * st.stufe, 2)
		if trick.frei >= 2.0:
			trick.frei -= 2.0
			trick.welle(World.v3(p), 3.5)
		trick.beben(World.v3(p), 2.0, 2.0 + st.stufe)

## Nachbilder ziehen hinter dem Schlag her: je Stufe eines mehr. Einmal je Figur und Bild, nachdem sie steht.
func spur(s: World.Show, delta: float) -> void:
	var st: Stand = s.z.ang
	if st == null or st.rest <= 0:
		return
	st.spur -= delta
	if st.spur > 0.0:
		return
	st.spur = 0.034
	st.rest -= 1
	if nach.size() >= MAX_NACH or not s.f.visible or s.f.echt != null:
		return
	var n := Nachbild.new()
	n.f = w.schar.neu(s.name)
	n.f.samen = s.f.samen
	n.f.play(s.f.animation)
	n.f.frame = s.f.frame
	n.f.speed_scale = 0.0
	n.f.flip_h = s.f.flip_h
	n.f.x = s.f.x
	n.f.y = s.f.y
	n.f.position = s.f.position
	n.f.sorting_offset = s.f.sorting_offset - 0.5
	n.a = 0.34 + 0.05 * st.stufe
	nach.append(n)

func laufen(delta: float) -> void:
	for i in range(nach.size() - 1, -1, -1):
		var n := nach[i]
		n.t += delta
		if n.t >= NACH:
			n.f.queue_free()
			nach.remove_at(i)
		else:
			n.f.modulate = Color(1, 1, 1, n.a * (1.0 - n.t / NACH))

# ---------------------------------------------------------------- Wo trifft es?

## Meldet die Fläche, die diese Truppe gleich trifft. Radien wie in sim.gd, damit nichts Falsches am Boden steht.
func flaeche(fl: Flaechen, s: World.Show, u: Sim.Unit) -> void:
	var st: Stand = s.z.ang
	if st == null or not st.nah or st.k <= 0.02 and not schlaege.has(u.id):
		return
	var c := World.kind_color(u.kind) if u.kind != Sim.SKELETT else Color("ffe9a0")
	var p := u.pos
	var k := st.k if not schlaege.has(u.id) else 1.0
	match u.kind:
		Sim.SKELETT:
			if st.ziel != null and not st.ziel.gone:
				fl.zeig(u.id, Flaechen.FAECHER, p, Sim.E_SIZE[st.ziel.kind] + 1.3, k, c, 1.0, st.dir)
		Sim.GOLEM:
			fl.zeig(u.id, Flaechen.KREIS, p, 2.6, k, c, 3.0)
		Sim.KRAEHEN:
			fl.zeig(u.id, Flaechen.KREIS, p, 2.0, k, c, 0.7)
		Sim.GEIST:
			fl.zeig(u.id, Flaechen.KREIS, p, 1.8, k, c, 0.6)
		Sim.IRRLICHT:
			if st.ziel != null and not st.ziel.gone:
				fl.zeig(u.id, Flaechen.KREIS, st.ziel.pos, 1.0, k, c, 0.8)
		Sim.PILZ:
			fl.zeig(u.id, Flaechen.KREIS, p, u.home, k, Color("c25fd8"), 0.4) # violett wie die Sporen, Rot gehört den Bossen
		Sim.FEUER:
			fl.zeig(u.id, Flaechen.KREIS, p, 1.3, k, c, 0.3)
		Sim.HASE:
			fl.zeig(u.id, Flaechen.KREIS, p, 3.8, k, c, 2.0)
		Sim.KRAKE: # dorthin zieht er sie
			fl.zeig(u.id, Flaechen.KREIS, p + (p - w.sim.kp).normalized() * 1.8, 1.5, k, c, 2.2)
	if schlaege.has(u.id):
		fl.trifft(u.id)

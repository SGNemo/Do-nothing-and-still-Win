class_name Gespann
extends Wuerze
## Die Zusammenspiele aus duo.gd im Kampf: Jedes Paar hat einen eigenen albernen Moment, an dem man es erkennt.
## Reine Darstellung, nach denselben Regeln wie wuerze.gd: Was dauert, liegt hinten oder am Boden, nur Kurzes vorn.
## Bilder: tools/werkstatt/gespann.py, gleiche Reihenfolge wie hier.

enum { KEGEL, ALLENEUNE, XYLOFON, PAKET, SCHLUEPFER, BIRNE, BATTERIE, MOOSFAUST, MOOSPELZ, FLUEGEL, BRIEF, ZUGESTELLT, LAKEN, ABSCHIED, FEUERBALL, ZWIRBEL, OSTEREI, SPIEGELEI, ANZAHL }
const PAUSE := 1.1 # so lange wartet dasselbe Paar bis zum nächsten Moment
const VORN_MAX := 9 # mehr Zeichen gleichzeitig vor den Figuren werden ein Haufen

var wieder: Array[float] = [] # je Paar: ab wann es wieder darf
var ladung := {} # id des Golems -> so lange entlädt er sich noch
var brennend := {} # id -> wo ein brennender Geist zuletzt stand
var wirft := false # zum letzten Wurf fliegt etwas Eigenes, der übliche Tropfen entfällt

func _init(world: World) -> void:
	super(world)
	datei = "gespann"
	formen = ANZAHL

func start() -> void:
	super()
	wieder.resize(Duo.ANZAHL)
	wieder.fill(0.0)
	ladung.clear()
	brennend.clear()

func _dran(i: int) -> bool:
	if t < wieder[i] or zeichen.size() >= VORN_MAX:
		return false
	wieder[i] = t + PAUSE * (1.6 if w.trick.klein else 1.0)
	return true

func ereignis(ev: Dictionary) -> void:
	var s := w.sim
	match ev.e:
		"shot": # Skelette und Hühner werfen nur im Zusammenspiel
			wirft = false
			if ev.src == Sim.SRC_SKELETT:
				_flug(KEGEL, World.v3(ev.from, 1.2), World.v3(ev.to, 0.9), 1.9, ev.t + 0.14)
			elif ev.src == Sim.SRC_HUHN:
				_flug(OSTEREI, World.v3(ev.from, 1.6), World.v3(ev.to, 0.9), 2.5, ev.t)
				if wirft:
					zeig(SPIEGELEI, VORN, World.v3(ev.to, 1.0), 3.0, 0.55, Vector3.ZERO, 0.0, ev.t)
		"rise":
			if ev.kind == Sim.SCHLEIM and s.duos[Duo.KETTE] and s.troops.any(func(u: Sim.Unit) -> bool: return u.id == ev.id and u.look == 9) and _dran(Duo.KETTE):
				zeig(SCHLUEPFER, VORN, World.v3(ev.pos) + w.trick.by * 1.3, 3.2, 0.85)
		"pop":
			for id: int in brennend:
				if brennend[id].distance_squared_to(ev.pos) < 1.0:
					brennend.erase(id)
					if zeichen.size() < VORN_MAX:
						zeig(ABSCHIED, VORN, World.v3(ev.pos) + w.trick.by * 1.6, 3.4, 1.0, Vector3(0, 3.4, 0))
					break
		"duo_trifft":
			_trifft(ev)

func _trifft(ev: Dictionary) -> void:
	var s := w.sim
	var sh: World.Show = w.shows.get(ev.id)
	if sh == null or not sh.f.visible:
		return
	var i: int = ev.i
	if i == Duo.STROM: # der Golem entlädt sich, das darf nie ausfallen
		var g := _naechster(Sim.GOLEM, ev.pos, 50.0)
		if g != null:
			ladung[g.id] = 0.4
		return
	if i in [Duo.KETTE, Duo.SEELENFLUG, Duo.GEISTERFEUER, Duo.EIERTANZ] or not _dran(i): # haben ihr Zeichen schon anderswo
		return
	var gross := clampf(sh.wide * sh.size / 1.6, 1.0, 1.5) # auf einem Riesen etwas größer
	var oben := sh.feet + w.trick.by * 1.3 * gross
	match i:
		Duo.KEGELN:
			var u := _naechster(Sim.SKELETT, ev.pos, 50.0, Sim.MOPS)
			if u != null and w.shows.has(u.id):
				zeig(ALLENEUNE, VORN, w.shows[u.id].feet + w.trick.by * 1.1, 3.6, 0.6)
		Duo.KNOCHENTANZ:
			var u := _naechster(Sim.SKELETT, ev.pos, 10.0)
			if u != null and w.shows.has(u.id):
				zeig(XYLOFON, VORN, w.shows[u.id].feet + w.trick.by * 3.3, 3.0, 0.9)
		Duo.HAUFEN: # der Knall ist schon da, deshalb nur noch kurz zappeln
			var z := zeig(PAKET, VORN, oben, 3.8, 0.75)
			if z != null:
				z.t = 0.19
		Duo.ABLEITER:
			zeig(BIRNE, VORN, sh.feet + w.trick.by * 1.7 * gross, 3.4 * gross, 0.8)
		Duo.MOOS:
			zeig(MOOSFAUST, VORN, oben, 3.4 * gross, 0.75)
		Duo.GIFTPOST:
			zeig(ZUGESTELLT, VORN, oben, 3.1 * gross, 0.9)
			for e in s.enemies: # wer eben erst angesteckt wurde, bekommt den Brief
				if e.id != ev.id and not e.gone and e.poison_t > 4.8 and e.pos.distance_squared_to(ev.pos) < 7.0 and w.shows.has(e.id):
					_flug(BRIEF, oben, w.shows[e.id].feet + w.trick.by, 2.3, 0.55)
					break
		Duo.FEUERBALL:
			zeig(ZWIRBEL, VORN, oben, 3.1 * gross, 0.5)

## Fliegt im Bogen und schaut dabei in Flugrichtung, ohne sich auf den Kopf zu drehen
func _flug(form: int, von: Vector3, nach: Vector3, size: float, dur: float) -> void:
	if zeichen.size() >= VORN_MAX:
		return
	_sprung(form, von, nach, size, dur)
	zeichen[-1].steif = true
	zeichen[-1].spiegel = 1.0 if (nach - von).dot(w.trick.bx) < 0.0 else 0.0
	wirft = true

## Die nächste stehende Truppe dieser Art, auf Wunsch nur mit einem Partner dicht daneben
func _naechster(kind: int, p: Vector2, weit: float, neben := -1) -> Sim.Unit:
	var out: Sim.Unit = null
	for u in w.sim.troops:
		if u.kind != kind or u.dead > 0.0 or u.pos.distance_squared_to(p) > weit:
			continue
		if neben >= 0 and not w.sim.troops.any(func(o: Sim.Unit) -> bool: return o.kind == neben and o.dead <= 0.0 and o.pos.distance_squared_to(u.pos) < 9.0):
			continue
		weit = u.pos.distance_squared_to(p)
		out = u
	return out

func laufen(delta: float, moving: bool) -> void:
	t += delta
	voll.fill(0)
	if w.sim.duos.has(true):
		_paare(delta, moving)
	_einmalige(delta)
	for i in 3:
		lagen[i].visible_instance_count = voll[i]

## Was man auch zwischen zwei Treffern sieht
func _paare(delta: float, moving: bool) -> void:
	var s := w.sim
	for u in s.troops:
		if u.kind != Sim.GOLEM and u.kind != Sim.MOPS:
			continue
		var sh: World.Show = w.shows.get(u.id)
		if sh == null or not sh.f.visible or u.dead > 0.0 or u.gone or u.emerge > 0.0 or u.air > 0.0:
			ladung.erase(u.id)
			continue
		var seite := -1.0 if sh.left else 1.0
		if u.kind == Sim.MOPS:
			if s.duos[Duo.FEUERBALL] and u.hold > 0.0 and u.burn_t > 0.0:
				var fahrt := World.v3(u.vel)
				var im := Vector2(fahrt.dot(w.trick.bx), fahrt.dot(w.trick.by))
				var links := im.x < 0.0
				var q := clampf(sh.wide * sh.size * 2.2, 3.4, 5.0)
				_setz(HINTEN, FEUERBALL, _bild(u.id, 14.0), sh.f.position + w.trick.by * sh.mitte * sh.size, q, q, im.angle() - (PI if links else 0.0), 1.0 if links else 0.0)
			continue
		if s.duos[Duo.MOOS]:
			var q := clampf(sh.wide * sh.size * 1.5, 3.2, 5.0)
			_setz(BODEN, MOOSPELZ, _bild(u.id, 6.0), sh.feet, q, q * 0.6)
		if s.duos[Duo.STROM]:
			var rest: float = ladung.get(u.id, 0.0)
			if rest > 0.0: # reißt die Augen auf und sprüht Funken
				if moving:
					ladung[u.id] = rest - delta
				_setz(HINTEN, BATTERIE, 4 + int(t * 16.0) % 4, sh.f.position + w.trick.by * (sh.mitte * 2.0 * sh.size + 0.5) - w.trick.bx * seite * 1.1, 3.0, 3.0)
			else:
				_setz(HINTEN, BATTERIE, clampi(u.look, 0, 3), sh.f.position + w.trick.by * (sh.mitte * 2.0 * sh.size + 0.3) - w.trick.bx * seite * 0.9, 2.3, 2.3, 0.2 * seite + 0.05 * sin(t * 5.0))
	var brennt := {}
	for u in s.minions:
		if u.kind != Sim.DIENER or u.emerge > 0.0:
			continue
		var sh: World.Show = w.shows.get(u.id)
		if sh == null or not sh.f.visible:
			continue
		if s.duos[Duo.SEELENFLUG]:
			var q := clampf(sh.wide * sh.size * 1.9, 2.8, 5.0)
			_setz(HINTEN, FLUEGEL, _bild(u.id, 15.0), sh.f.position + w.trick.by * sh.mitte * 1.35 * sh.size, q, q)
		if u.burn > 0.0:
			brennt[u.id] = u.pos
			_setz(HINTEN, LAKEN, _bild(u.id), sh.f.position + w.trick.by * (sh.mitte * 2.0 * sh.size + 0.6), 3.0, 3.0, 0.08 * sin(t * 4.0 + u.id))
	brennend = brennt

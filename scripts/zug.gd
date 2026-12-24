class_name Zug
extends Dammbruch
## Der Western mit den neuen Kampfregeln: Der Kessel fährt Volldampf und zieht seinen Zug durch die Überfälle.
## Alles, was hier nicht steht (Stürme, Wurf, Kipppunkt), kommt aus dammbruch.gd.
##
## 1. Oben und unten: Wer von Weitem kämpft (OBEN), steht auf dem Wagen, schießt weiter und ist vor Schlägern sicher. Er braucht einen Platz.
##    Wer zuschlägt, läuft neben dem Zug her. Dafür ist Platz genug. Geist und Krähen fliegen nebenher.
## 2. Der Zug fährt wirklich. Was am Boden liegt (Feuer, Eier), bleibt zurück und liegt den Verfolgern im Weg.
##    Wer umfällt oder geworfen wird, bleibt auch zurück und muss erst wieder aufholen. Kakteen holen nie auf, die hängt man ab.
## 3. Hängen zu viele am Zug, wird er langsam. Geht ein Wagen kaputt, fallen alle herunter, die darauf standen.
## 4. Überfälle statt Ring: Reiter von hinten, Revolver an den Seiten, Kakteen als Gasse vor dem Zug, Pulverfässer von vorn.
## Truppen und Gegner rechnen mit `kp`. Hier zeigt `kp` für sie kurz auf ihren Teil des Zuges statt auf den Kessel.

const SEATS := 3 # Plätze je Wagen
const FIRST := 8.0 # vom Kessel bis zur Mitte des ersten Wagens
const GAP := 6.9 # von Wagen zu Wagen
const HALF := 2.6
const MAX_WAGONS := 4
const OBEN: Array[int] = [IRRLICHT, PILZ, HASE, KRAKE, HUHN]
const FLIEGT: Array[int] = [KRAEHEN, GEIST]
static var FAHRT := 2.6 # Meter je Spielsekunde
static var TEMPO_FAHRT := 0.07 # so viel schneller je Tempo-Karte
static var BREMST := 0.75 # so viel langsamer, wenn der Zug voll hängt
static var WAGEN_HP := 900.0
static var WAGEN_HAUT := 0.75
static var FLICKEN_ZEIT := 26.0 # Spielsekunden, bis ein kaputter Wagen wieder rollt
static var HOCH_WEIT := 4.0 # so viel weiter reicht, wer oben steht
static var HOCH_MAL := 1.0
static var KNALL_FASS := 3.0
static var SCHWER := 0.7 # so gut kommt der Golem mit
const WECKT := 7.0 # so nah, dann bekommen Kakteen Beine

enum { KAKTUS, REITER } # steht bei Schlägern in `look`

## Je Überfall: Reiter, Revolver, Kakteen, Fässer, Leben
static var UEBERFALL: Array = [
	[14, 0, 0, 0, 1.1],
	[8, 0, 18, 0, 1.6],
	[22, 8, 0, 1, 2.2],
	[20, 0, 26, 3, 2.8],
	[26, 22, 0, 4, 3.4],
	[70, 26, 16, 6, 4.0], # der ist zu viel
	[70, 26, 16, 6, 4.0],
	[70, 14, 0, 6, 4.0],
	[30, 0, 70, 6, 4.0],
	[40, 60, 0, 8, 4.0],
	[90, 10, 0, 20, 4.5],
	[60, 30, 50, 8, 4.5],
	[110, 40, 0, 10, 4.5],
	[60, 30, 60, 24, 5.0],
	[130, 50, 40, 16, 5.0]]

class Wagen:
	var hp := 1.0
	var max_hp := 1.0
	var broken := 0.0 # Restzeit bis zur Reparatur
	var hit := 0.0 # vor so langer Zeit zuletzt getroffen

var wagons: Array[Wagen] = []
var benches: Array[int] = [] # welche Art auf welchem Platz steht
var seat_of := {} # id der Figur -> Platz
var dach: Array[Unit] = [] # wer gerade oben steht
var aim := -1 # worauf der Gegner gerade losgeht: -1 Kessel, sonst Wagen
var zielt := false # der Gegner, der gerade handelt, schießt
var engine := Vector2.ZERO # wo der Kessel wirklich steht, solange `kp` verbogen ist
var bent := false
var danger: Array[int] = [0] # Angreifer je Teil des Zuges, vorn der Kessel, dann die Wagen
var duty: Array[int] = [0, 1, 2] # welchen Teil gerade verteidigt, wer zu Teil i gehört
var wrecks := 0
var booms := 0
var abgehaengt := 0

func _init(s: int, with_events := false, load_out := {}) -> void:
	for i in 2:
		_couple()
	super(s, with_events, load_out)

func welt() -> String:
	return "western"

# ---------------------------------------------------------------- Der Zug

func _couple() -> void:
	var w := Wagen.new()
	w.hp = WAGEN_HP
	w.max_hp = WAGEN_HP
	wagons.append(w)

func wagon_pos(i: int) -> Vector2:
	return (engine if bent else kp) - Vector2(FIRST + i * GAP, 0)

## Teil 0 ist der Kessel, danach die Wagen
func teil_pos(i: int) -> Vector2:
	return (engine if bent else kp) if i <= 0 else wagon_pos(i - 1)

func rolling(i: int) -> bool:
	return i < wagons.size() and wagons[i].broken <= 0.0

func seats() -> int:
	return wagons.size() * SEATS

func seats_taken() -> int:
	return benches.size()

func seat(u: Unit) -> int:
	if not seat_of.has(u.id):
		var nth := u.slot / BODIES[u.kind] # die wievielte Karte dieser Art
		var at := benches.size() - 1
		for i in benches.size():
			if benches[i] == u.kind:
				if nth == 0:
					at = i
					break
				nth -= 1
		seat_of[u.id] = at
	return clampi(seat_of[u.id], 0, seats() - 1)

func seat_pos(u: Unit) -> Vector2:
	var s := seat(u)
	var n: int = BODIES[u.kind]
	return wagon_pos(s / SEATS) + Vector2(1.75 - 1.75 * (s % SEATS) + (u.slot % n - (n - 1) * 0.5) * 0.7, 0.3)

func oben(u: Unit) -> bool:
	return u.src < 0 and u.kind in OBEN

func tail() -> float:
	return wagon_pos(wagons.size() - 1).x

func _walk() -> void:
	heading = 0.0
	pace_now = move_toward(pace_now, (1.3 if kipp else 1.0) * (1.0 - BREMST * enge), 0.5 * TICK)
	kp = Vector2(kp.x + FAHRT * pace_now * drive * (1.0 + TEMPO_FAHRT * stat[TEMPO]) * TICK, 0)
	for i in wagons.size():
		var w := wagons[i]
		w.hit += TICK
		if w.broken > 0.0:
			w.broken -= TICK
			if w.broken <= 0.0:
				w.hp = w.max_hp * 0.8
				if record_events:
					events.append({"e": "repaired", "i": i})
		elif w.hit > 4.0:
			w.hp = minf(w.max_hp, w.hp + w.max_hp * 0.025 * TICK)
	if tick % 5 == 0 or duty.size() != wagons.size() + 1:
		_duties()

## Jeder hilft zuerst seinem eigenen Teil, dann dem nächsten, an dem es brennt.
func _duties() -> void:
	var n := wagons.size() + 1
	danger.resize(n)
	danger.fill(0)
	for e in enemies:
		if e.gone or e.emerge > 0.0 or e.anlauf > 0.0:
			continue
		var i := _teil_bei(e.pos.x)
		if e.pos.distance_squared_to(teil_pos(i)) < 70.0:
			danger[i] += 1
	duty.resize(n)
	for i in n:
		duty[i] = i
		for weg: int in [0, -1, 1, -2, 2, -3, 3]:
			var j := i + weg
			if j >= 0 and j < n and danger[j] > 0:
				duty[i] = j
				break

func _teil_bei(x: float) -> int:
	return clampi(roundi((teil_pos(0).x - x - FIRST) / GAP) + 1, 0, wagons.size())

func _bildmitte() -> Vector2: # je länger der Zug, desto weiter hinten
	return kp + Vector2(-3.0 * wagons.size() + 1.0, 0)

# ---------------------------------------------------------------- Karten

func deck() -> Array[String]:
	return super() + (["w0"] as Array[String])

func available(id: String) -> bool:
	if id[0] == "w":
		return wagons.size() < MAX_WAGONS
	return super(id) and (id[0] != "t" or num(id) not in OBEN or seats_taken() < seats())

func _weight(id: String) -> float:
	if id[0] == "w":
		return 1.6 if seats_taken() >= seats() else 0.7
	return super(id)

func _learn(sort: String, i: int) -> void:
	super(sort, i)
	if sort != "w":
		return
	_couple()
	if record_events:
		events.append({"e": "wagon", "i": wagons.size() - 1})

func card_gain(id: String) -> int:
	return 1 if id[0] == "w" else super(id)

func _add_troop(k: int) -> void:
	if k in OBEN:
		benches.append(k)
	super(k)

func extra_card(_id: String) -> Array:
	return ["Waggon anhängen", tr("Plätze oben %d ► %d. Alle hängen an einem Zug, der länger und schwerer zu verteidigen ist.") % [seats(), seats() + SEATS]]

func extra_line() -> String:
	if seats_taken() >= seats() and wagons.size() < MAX_WAGONS:
		return "Oben ist alles voll! Ein Waggon schafft Platz"
	return tr("Plätze oben: %d von %d besetzt") % [seats_taken(), seats()]

func headline(ev: Dictionary) -> Array:
	match ev.e:
		"wagonbroke":
			return ["Waggon kaputt!", "kessel-getroffen"]
		"repaired":
			return ["Waggon geflickt!", ""]
		"wagon":
			return ["Waggon angehängt!", "kiste"]
	return []

func enemy_name(k: int) -> String:
	return ["Kakteen und Reiter", "Revolver", "Pulverfässer", "Der Gegenzug", "", "Der Abkuppler", "Der Duellant"][k]

func wave_name(_k: int) -> String:
	if kipp:
		return "Volldampf!"
	return "Überfall!" if wave < NOT else "Der große Überfall"

func win_text() -> String:
	return "Freie Fahrt!"

# ---------------------------------------------------------------- Überfälle

func _aufstellen() -> void:
	var s: Array = UEBERFALL[wave].duplicate()
	if not kipp and wave >= NOT:
		for i in 4:
			s[i] = int(s[i] * (1.0 + 0.5 * mauer))
		s[4] *= 1.0 + 0.4 * mauer
	gross = 0
	for e in enemies:
		gross += 0 if e.gone else 1
	lage = SAMMELN
	uhr = 0.0
	_notiz("kommt", s[0] + s[1] + s[2] + s[3])
	for seite: float in [-1.0, 1.0]:
		var halb := func(n: int) -> int: return n / 2 + (1 if n % 2 and seite > 0.0 else 0)
		_reiter(halb.call(s[0]), seite, s[4])
		_revolver(halb.call(s[1]), seite, s[4])
		_faesser(halb.call(s[3]), seite, s[4])
		_gasse(halb.call(s[2]), seite, s[4])
	gross += s[0] + s[1] + s[2] + s[3]

func _einer(k: int, p: Pack, off: Vector2, leben: float) -> Unit:
	var e := _spawn(k, p.pos, p)
	e.max_hp *= leben
	e.hp = e.max_hp
	e.frage = -1
	e.off = off
	e.pos = p.pos + off
	e.prev = e.pos
	return e

func _haufen(at: Vector2) -> Pack:
	var p := _new_pack(at, 0)
	p.patience = 10000.0
	return p

## Reiter holen den Zug von hinten ein, links und rechts vom Gleis.
func _reiter(n: int, seite: float, leben: float) -> void:
	if n <= 0:
		return
	var p := _haufen(Vector2(tail() - 13.0, seite * 3.6))
	var breit := clampi(roundi(sqrt(n) * 1.1), 2, 8)
	for i in n:
		var e := _einer(SCHLAEGER, p, Vector2(-1.7 * (i / breit) - rng.randf() * 0.5, seite * (i % breit) * 1.15), leben)
		e.look = REITER
	_kommt(p)

## Revolver reiten in einer Reihe nebenher und schießen auf alles, was oben steht.
func _revolver(n: int, seite: float, leben: float) -> void:
	if n <= 0:
		return
	var lang := FIRST + GAP * wagons.size()
	var p := _haufen(Vector2(kp.x - lang * 0.5, seite * 12.5))
	var breit := maxi(1, ceili(lang / 1.5))
	for i in n:
		_einer(WERFER, p, Vector2(((i % breit) - (mini(n, breit) - 1) * 0.5) * 1.5, seite * 1.5 * (i / breit)), leben)
	_kommt(p)

## Fässer kommen von schräg vorn.
func _faesser(n: int, seite: float, leben: float) -> void:
	if n <= 0:
		return
	var p := _haufen(Vector2(kp.x + 9.0, seite * 13.0))
	for i in n:
		_einer(KOLOSS, p, Vector2(2.6 * (i % 4), seite * 2.6 * (i / 4)), leben)
	_kommt(p)

## Kakteen stehen links und rechts am Gleis, bis der Zug zwischen ihnen durchfährt.
func _gasse(n: int, seite: float, leben: float) -> void:
	if n <= 0:
		return
	var p := _haufen(Vector2(kp.x + 34.0 + FAHRT * drive * ANLAUF, 0))
	p.attack = true
	p.fest = true
	for i in n:
		var e := _einer(SCHLAEGER, p, Vector2(1.1 * (i / 3) + rng.randf_range(-0.4, 0.4), seite * (3.4 + 1.3 * (i % 3) + rng.randf_range(-0.3, 0.3))), leben)
		e.look = KAKTUS
		e.home = 0.0
		e.emerge = 0.1

## Hinter dem Zug, neben ihm oder davor: der Rand des weitesten Bildes in dieser Richtung.
func _am_rand(p: Vector2) -> Vector2:
	var m := _bildmitte()
	if p.x < tail() - 8.0:
		return Vector2(m.x - remap(p.y, BILD[0], -BILD[1], BILD[2], BILD[3]), p.y)
	return Vector2(p.x, BILD[0] if p.y > 0.0 else -BILD[1])

func _packs() -> void:
	var mit := kp - kp_prev
	for p in packs:
		if p.fest:
			continue
		p.pos += mit
		p.goal = p.pos
		p.kommt = maxf(0.0, p.kommt - TICK)
	if tick % 20 != 0:
		return
	packs = packs.filter(func(p: Pack) -> bool: return p.n > 0)
	for e in enemies: # wer nicht hinterherkommt, ist abgehängt
		if not e.gone and e.kind == SCHLAEGER and e.look == KAKTUS and e.air <= 0.0 and e.an == null and e.pos.x < tail() - 14.0:
			e.gone = true
			abgehaengt += 1
			if e.pack != null:
				e.pack.n -= 1

func _eile(e: Unit) -> float:
	return super(e) * (1.35 if e.look == REITER and e.kind == SCHLAEGER else 1.0)

# ---------------------------------------------------------------- Not: Sie hängen am Zug

func _eng() -> void:
	var n := 0.0
	for e in enemies:
		if e.air > 0.0 or e.an != null or e.gone or e.anlauf > 0.0 or e.kind == WERFER or absf(e.pos.y) > 4.2:
			continue
		if e.pos.distance_squared_to(teil_pos(_teil_bei(e.pos.x))) < 24.0:
			n += 1.0 if e.kind != KOLOSS else 3.0
	enge = lerpf(enge, clampf((n - ENG_AB) / (ENG_VOLL * 1.3 - ENG_AB), 0.0, 1.0), 0.06)

## Der Dampf fegt auch neben den Wagen alles weg.
func _welle() -> void:
	super()
	if ring < 0.0:
		return
	for e in enemies:
		if e.air > 0.0 or e.gone or e.an != null:
			continue
		var at := teil_pos(_teil_bei(e.pos.x))
		var d := e.pos.distance_to(at)
		if d < ring:
			werfen(e, (e.pos - at).rotated(rng.randf_range(-0.25, 0.25)), rng.randf_range(6.5, 10.0), d < 5.5, 0)

func _hurt_kettle(k: int, dmg: float) -> void:
	if aim < 0:
		super(k, dmg)
		return
	_merken(k, dmg)
	recent_hurt[k] += dmg * 0.5
	var w := wagons[aim]
	w.hit = 0.0
	w.hp -= dmg * _shield() * WAGEN_HAUT * (0.5 if kipp else 1.0)
	if record_events:
		events.append({"e": "wagonhit", "i": aim})
	if w.hp <= 0.0:
		w.hp = 0.0
		w.broken = FLICKEN_ZEIT
		wrecks += 1
		if record_events:
			events.append({"e": "wagonbroke", "i": aim})

# ---------------------------------------------------------------- Truppen

func _grid() -> void: # Schläger kommen an niemanden heran, der oben steht
	super()
	dach.clear()
	for u in troops:
		if oben(u) and u.dead <= 0.0 and u.air <= 0.0:
			dach.append(u)
			var c := _cell(u.pos)
			if ground.has(c):
				(ground[c] as Array).erase(u)

func _friend_near(p: Vector2, r: float, nur_truppen := false) -> Unit:
	var best := super(p, r, nur_truppen)
	if not zielt:
		return best
	var bd := r * r if best == null else best.pos.distance_squared_to(p)
	for u in dach:
		var d := u.pos.distance_squared_to(p)
		if d < bd and u.dead <= 0.0:
			bd = d
			best = u
	return best

## Zu welchem Teil des Zuges gehört, wer nebenherläuft? Reihum, wer zuschlägt eher hinten.
func _heimat(u: Unit) -> int:
	return duty[(duty.size() - u.id % duty.size()) % duty.size()]

func _post(u: Unit) -> Vector2:
	if oben(u):
		return seat_pos(u)
	var seite := 1.0 if u.id % 2 else -1.0
	match u.kind:
		GOLEM, KNOCHEN:
			return _threat_point(4.2 + 1.2 * (u.slot % 2), u.slot * 1.7)
		SCHLEIM, SKELETT, FEUER, MOPS:
			return teil_pos(_heimat(u)) + Vector2(1.6 * (u.slot % 3 - 1), seite * (3.2 + 0.8 * (u.slot / 4)))
	return super(u)

func _threat_point(r: float, turn: float) -> Vector2:
	var sum := Vector2.ZERO
	for e in enemies:
		var d := e.pos - kp
		var l := d.length()
		if l < 14.0 and l > 0.1 and e.anlauf <= 0.0:
			sum += d / l * (14.0 - l) * (3.0 if e.kind == KOLOSS else 1.0)
	var a := sum.angle() + (0.0 if turn < 0.1 else (0.9 if int(turn * 10) % 2 else -0.9)) if sum.length() > 4.0 else (PI * 0.5 if int(turn * 10) % 2 else -PI * 0.5)
	return kp + Vector2.from_angle(a) * r

func _arrive(u: Unit, first := false) -> void:
	if oben(u) and not rolling(seat(u) / SEATS):
		u.dead = 0.5
		return
	super(u, first)

func _troop(u: Unit) -> void:
	var mit := kp - kp_prev
	if oben(u):
		_oben(u, mit)
		return
	if u.dead <= 0.0: # läuft neben dem Zug her
		if u.air > 0.0:
			u.goal += mit
			u.from += mit
		else:
			var m := mit * (SCHWER if u.kind == GOLEM else 1.0)
			u.pos += m
			u.goal += m
	engine = kp
	kp = teil_pos(_heimat(u))
	bent = true
	super(u)
	kp = engine
	bent = false
	if u.dead <= 0.0 and u.air <= 0.0 and not FLYING[u.kind]:
		_neben_dem_zug(u)

## Niemand läuft durch den Wagen hindurch.
func _neben_dem_zug(u: Unit) -> void:
	if absf(u.pos.y) > 1.5 or u.pos.x > kp.x - FIRST + HALF + 0.8 or u.pos.x < tail() - HALF - 0.8:
		return
	u.pos.y = move_toward(u.pos.y, 1.6 if u.pos.y > 0.0 or u.pos.y == 0.0 and u.id % 2 else -1.6, 5.0 * TICK)

func _oben(u: Unit, mit: Vector2) -> void:
	var nr := seat(u) / SEATS
	if not rolling(nr): # alle fallen herunter und warten auf die Reparatur
		if u.dead <= 0.0 and record_events:
			events.append({"e": "pop", "pos": u.pos, "kind": u.kind})
		u.dead = 0.5
		u.air = 0.0
		return
	if u.dead > 0.0 or u.air > 0.0:
		u.goal += mit
		u.from += mit
		super._troop(u)
		return
	var platz := seat_pos(u)
	var n := events.size()
	engine = kp
	bent = true
	var hin := _wohin(platz)
	u.goal = platz
	u.hold = 1.0
	match u.kind:
		IRRLICHT: # die Reichweite geht von weiter vorn aus
			kp = platz
			u.pos = platz + hin * HOCH_WEIT
		KRAKE: # packt auf der Seite, wo mehr los ist
			kp = platz - Vector2(0, signf(hin.y) if absf(hin.y) > 0.01 else 1.0)
			u.pos = platz
		_:
			kp = wagon_pos(nr)
			u.pos = platz
	if u.kind == PILZ:
		_pilz(u)
	elif u.kind == HUHN and not raging(HUHN):
		_huhn(u, platz)
	else:
		super._troop(u)
	if u.air <= 0.0 and u.dead <= 0.0:
		u.pos = platz
	kp = engine
	bent = false
	for i in range(n, events.size()): # geschossen wird vom Wagen aus
		if events[i].e == "shot" and events[i].from.distance_squared_to(platz + hin * HOCH_WEIT) < 9.0:
			events[i].from = platz

## Richtung, in der gerade am meisten los ist
func _wohin(p: Vector2) -> Vector2:
	var sum := Vector2.ZERO
	for i in range(tick % 3, spots.size(), 3):
		var d := spots[i] - p
		if d.length_squared() < 260.0:
			sum += d / maxf(1.0, d.length_squared())
	return sum.normalized()

## Der Pilz fährt mit, seine Giftwolke auch.
func _pilz(u: Unit) -> void:
	u.cd -= TICK
	u.home = minf(6.6, u.home + 0.16 * TICK)
	if u.cd > 0.0:
		return
	u.cd = 0.5
	var d := _troop_dmg(PILZ) * (0.7 + 0.3 * _haste())
	for e in enemies:
		if not e.gone and e.pos.distance_squared_to(u.pos) < u.home * u.home:
			_poison(e, d)

## Das Huhn wirft seine Eier vom Wagen: den Verfolgern vor die Füße, sonst hinter den Zug.
func _huhn(u: Unit, platz: Vector2) -> void:
	u.cd -= TICK
	if u.boost > 0.0:
		u.boost -= TICK
		u.cd -= TICK * _rhythm()
	if u.cd > 0.0 or eggs.size() >= 40:
		return
	u.cd = 1.5 / _haste()
	var t := _densest(platz, 13.0)
	_swinging(u)
	_lay(t.pos + Vector2(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.8, 0.8)) if t != null else platz + Vector2(rng.randf_range(-3.0, 1.0), (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(2.0, 5.0)), false)
	if record_events:
		events.append({"e": "eiwurf", "id": u.id, "from": platz, "to": eggs[-1].pos if not in_eggs else eggs_neu[-1].pos})

func _troop_dmg(k: int) -> float:
	return super(k) * (HOCH_MAL if k in OBEN else 1.0)

func _minion(u: Unit) -> void:
	var mit := kp - kp_prev
	if u.air > 0.0:
		u.goal += mit
		u.from += mit
	elif u.emerge <= 0.0:
		u.pos += mit
	super(u)
	if u.air <= 0.0 and not u.gone:
		_neben_dem_zug(u)

func _go(u: Unit, to: Vector2, speed: float) -> void:
	if not bent:
		super(u, to, speed)
		return
	u.pos = u.pos.move_toward(to, speed * TICK * (1.0 if u.pos.distance_squared_to(to) < 36.0 else 1.6))
	var d := u.pos - engine
	if d.length_squared() < (KETTLE_R + 0.2) * (KETTLE_R + 0.2) and d.length_squared() > 0.0001:
		u.pos = engine + (d.normalized() * (KETTLE_R + 0.2)).rotated(0.08)

# ---------------------------------------------------------------- Gegner

## Reiter verteilen sich auf die Wagen, die meisten wollen den letzten. Alle anderen nehmen, was am nächsten ist.
func _pick(e: Unit) -> int:
	var last := -1
	for i in wagons.size():
		if rolling(i):
			last = i
	if e.look == REITER and e.kind == SCHLAEGER:
		if last < 0 or e.id % 5 == 0 and wave >= 3:
			return -1
		var will := e.id % (last + 1) if e.id % 2 else last
		return will if rolling(will) else last
	var best := -1
	var bd := e.pos.distance_squared_to(kp)
	for i in wagons.size():
		var d := e.pos.distance_squared_to(_side_of(i, e.pos))
		if d < bd and rolling(i):
			bd = d
			best = i
	return best

func _side_of(i: int, p: Vector2) -> Vector2:
	var at := wagon_pos(i)
	return Vector2(clampf(p.x, at.x - HALF, at.x + HALF), at.y)

func _enemy(e: Unit) -> void:
	if e.gone or e.an != null or e.air > 0.0 or e.emerge > 0.0 or e.anlauf > 0.0 or e.stun > 0.0 or e.shove_t > 0.0 or is_boss(e.kind):
		super(e)
		return
	var mit := kp - kp_prev
	var kaktus := e.kind == SCHLAEGER and e.look == KAKTUS
	if kaktus and e.home <= 0.0: # tut so, als wäre er eine Pflanze
		if e.pos.distance_squared_to(teil_pos(_teil_bei(e.pos.x))) < WECKT * WECKT or e.hp < e.max_hp:
			e.home = 1.0
			if record_events:
				events.append({"e": "geweckt", "id": e.id, "pos": e.pos})
		return
	if e.pack != null and not e.pack.attack:
		e.pos += mit
		super(e)
		return
	aim = _pick(e)
	var to := kp if aim < 0 else _side_of(aim, e.pos)
	if aim >= 0 and e.look == REITER: # nicht alle auf dieselbe Latte
		var at := wagon_pos(aim)
		to.x = clampf(at.x + (e.id % 7 - 3) * 0.9, at.x - HALF, at.x + HALF)
	var weg := e.pos.distance_squared_to(to)
	if not kaktus:
		e.pos += mit
	elif weg < 64.0: # hält sich fest, wird aber langsam abgeschüttelt
		e.pos += mit * 0.86
	if e.kind == KOLOSS:
		_fass(e, to)
		aim = -1
		return
	zielt = e.kind == WERFER
	engine = kp
	kp = to
	bent = true
	super(e)
	kp = engine
	bent = false
	zielt = false
	aim = -1

func _around(u: Unit, r: float) -> void: # nur der Kessel ist rund
	var k := kp
	kp = engine if bent else kp
	super(u, r)
	kp = k

## Das Fass lässt sich von niemandem aufhalten. Am Ziel knallt es.
func _fass(e: Unit, to: Vector2) -> void:
	if frozen > 0.0:
		return
	e.pos = e.pos.move_toward(to, E_SPEED[KOLOSS] * 1.5 * TICK * (0.5 if e.slow_t > 0.0 else 1.0))
	if e.pos.distance_squared_to(to) > 4.0:
		return
	var d := _enemy_dmg(e) * KNALL_FASS
	e.gone = true
	if e.pack != null:
		e.pack.n -= 1
	_hurt_kettle(KOLOSS, d)
	for list: Array[Unit] in [troops, minions]:
		var n := 0
		for u in list:
			if n < 5 and u.dead <= 0.0 and not u.gone and u.air <= 0.0 and not oben(u) and u.pos.distance_squared_to(e.pos) < 8.0:
				_hurt_friend(u, d)
				n += 1
	if record_events:
		events.append({"e": "boom", "pos": e.pos, "id": e.id})

func _on_death(e: Unit, src: int) -> void:
	super(e, src)
	if e.kind != KOLOSS:
		return
	booms += 1 # hochgejagt, bevor es ankam: Alle daneben fliegen
	if record_events:
		events.append({"e": "boom", "pos": e.pos, "id": e.id})
	for o in enemies:
		if o != e and not o.gone and o.kind != KOLOSS and o.pos.distance_squared_to(e.pos) < 11.0:
			var tot := kipp or o.hp < e.max_hp * 0.35
			if not tot:
				_schaden(o, e.max_hp * 0.35)
			werfen(o, o.pos - e.pos, rng.randf_range(4.0, 7.0), tot, 0)

func fingerprint() -> String:
	return (super() + str(wagons.map(func(w: Wagen) -> float: return w.hp), benches)).md5_text()

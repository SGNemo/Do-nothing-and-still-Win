class_name Western
extends Sim
## Welt 2, "Zwölf Uhr Mittagessen". Der Kessel zieht einen Zug durch die Wüste, und auf den Waggons ist wenig Platz.
## Erbt alle Regeln von Sim und ändert nur, was anders ist. Welt 1 weiß nichts davon.
## Der Trick: Truppen und Gegner rechnen mit `kp`. Hier zeigt `kp` für sie kurz auf ihren Waggon statt auf den Kessel.

const SEATS := 3 # Plätze je Waggon, jede Truppenkarte braucht einen
const FIRST := 8.0 # vom Kessel bis zur Mitte des ersten Waggons
const GAP := 6.9 # von Waggon zu Waggon
const HALF := 2.6
static var MAX_WAGONS := 4
static var WAGON_HP := 560.0
static var WAGON_UP := 0.55 # Zuwachs je Härtestufe
static var REPAIR := 45.0 # Spielsekunden, bis ein kaputter Waggon wieder rollt, bei kurzen Zügen weniger
static var WAGON_WEIGHT := 1.3
static var RATE := 1.1 # Andrang im Vergleich zu Welt 1
static var TOUGH := 0.48 # Leben der Gegner im Vergleich zu Welt 1
static var HARM := 0.44 # Schaden der Gegner im Vergleich zu Welt 1, wächst etwas langsamer
## Leben von Duellant, Abkuppler und Gegenzug, in der Endlosrunde kommen sie stärker wieder
static var BOSS_LIFE: Array[float] = [11000.0, 45000.0, 39500.0]
static var DRAW := 6.0 # so lange hast du beim Duell Zeit
static var NERVE := 0.07 # so viel seines Lebens musst du ihm dabei nehmen
static var DOWN := 6.0 # so lange liegt der Verlierer
static var DRAG := 11.0 # so weit zieht der Abkuppler die Waggons weg
static var GRIP := 0.16 # nach so viel verlorenem Leben lässt er los
static var GROW := 0.8 # unter 1: Gegner wachsen flacher als in Welt 1, dafür kommt hier alles auf engem Raum
static var BOOM := 3.0 # ein Pulverfass trifft so viel härter als ein Koloss
static var GOLD_HP := 9.0
static var TRAIN_SPEED := 0.24
static var CRASH := 0.33 # so viel vom Kessel kostet ein Zusammenstoß
static var bot_wagons := 4 # für die Simulation: so viele Waggons hängt ein Spieler höchstens an
enum { KAKTUS, REITER } # steht bei Schlägern in `look`

const NAMES: Dictionary = {W_GEMISCHT: "Gesindel", W_ANSTURM: "Kaktusmarsch", W_SCHNELL: "Zugüberfall", W_WERFER: "Bleihaltige Luft", W_KOLOSSE: "Dicke Luft", W_RING: "Kreuzfeuer",
	W_ALLES: "Alle gegen einen", W_GOLD: "Goldtransport", W_RUHE: "Wasserpause", W_BOSS1: "Der Duellant", W_BOSS2: "Der Abkuppler", W_BOSS3: "Der Gegenzug"}
const TIPS: Dictionary = {W_ANSTURM: "", W_SCHNELL: "Reiter jagen den letzten Waggon", W_WERFER: "Revolver schießen von Weitem", W_RING: "von beiden Seiten zugleich",
	W_KOLOSSE: "Pulverfässer laufen auf dich zu", W_ALLES: "alles gleichzeitig", W_GOLD: "lass die Kiste nicht entwischen", W_RUHE: "Zeit zum Flicken",
	W_BOSS1: "zieht schneller, als du denkst", W_BOSS2: "hat es auf den letzten Waggon abgesehen", W_BOSS3: "kommt auf deinem Gleis"}
## Anteil Reiter, Schützen und Pulverfässer, der Rest sind Kakteen
const PARTS: Dictionary = {W_GEMISCHT: [0.35, 0.2, 0.05], W_ANSTURM: [0.05, 0.05, 0.0], W_SCHNELL: [0.9, 0.05, 0.0], W_WERFER: [0.1, 0.75, 0.0], W_KOLOSSE: [0.15, 0.05, 0.6], W_RING: [0.25, 0.2, 0.05],
	W_ALLES: [0.35, 0.25, 0.15], W_GOLD: [0.5, 0.1, 0.0], W_RUHE: [0.3, 0.0, 0.0], W_BOSS1: [0.45, 0.1, 0.05], W_BOSS2: [0.35, 0.2, 0.05], W_BOSS3: [0.5, 0.1, 0.1]}

class Wagon:
	var hp := 1.0
	var max_hp := 1.0
	var broken := 0.0 # Restzeit bis zur Reparatur
	var hit := 0.0 # vor so langer Zeit zuletzt getroffen

var wagons: Array[Wagon] = []
var benches: Array[int] = [] # welche Art auf welchem Platz sitzt, -1 = wieder frei
var seat_of := {} # id der Figur -> Platz
var aim := -1 # worauf der Gegner gerade losgeht: -1 Kessel, sonst Waggon
var engine := Vector2.ZERO # wo der Kessel wirklich steht, solange `kp` verbogen ist
var bent := false
var danger: Array[int] = [0] # Angreifer je Teil des Zuges, vorn der Kessel, dann die Waggons
var duty: Array[int] = [0] # welchen Teil die Leute von Waggon i gerade verteidigen
var crashes := 0
var wrecks := 0
var hooked := -1 # an diesem Waggon hängt der Abkuppler
var loose := 9 # ab diesem Waggon rollt gerade alles hinterher
var drag := 0.0 # so weit
var duel := 0.0 # Restzeit bis zum Schuss
var duel_kind := -1 # wen er herausgefordert hat
var duel_hp := 0.0
var duels := [0, 0] # gewonnen, verloren
var torn := 0 # so oft hat der Abkuppler zugepackt
var gold_seen := 0 # Reiter mit Kiste in dieser Welle
var gold_left := 0 # entwischt
var gold_got := 0
var booms := 0 # hochgejagt, bevor sie ankamen
var boss_wagons: Array[int] = [] # so lang war der Zug bei jedem besiegten Boss
var first_crashes := 0 # Zusammenstöße mit dem ersten Gegenzug

func _init(s: int, with_events := false, load_out := {}) -> void:
	_couple()
	super(s, with_events, load_out)
	place = Vector2(100000, 0)
	place_kind = ORT_BOSS
	_couple_hp()

func _couple() -> void:
	wagons.append(Wagon.new())

func _couple_hp() -> void:
	for w in wagons:
		var m := WAGON_HP * (1.0 + WAGON_UP * _tier())
		w.hp += m - w.max_hp if w.broken <= 0.0 else 0.0
		w.max_hp = m

func wagon_pos(i: int) -> Vector2:
	return (engine if bent else kp) - Vector2(FIRST + i * GAP + (drag if i >= loose else 0.0), 0)

func rolling(i: int) -> bool:
	return i < wagons.size() and wagons[i].broken <= 0.0

func repair_time() -> float: # ein einzelner Waggon ist schnell geflickt, sonst stünde der Kessel zu lange allein da
	return REPAIR * minf(1.0, 0.15 + 0.3 * wagons.size())

func seats() -> int:
	return wagons.size() * SEATS

func seats_taken() -> int:
	return benches.size() - benches.count(-1)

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
	return mini(seat_of[u.id], seats() - 1)

func seat_pos(u: Unit) -> Vector2:
	var s := seat(u)
	var n: int = BODIES[u.kind]
	return wagon_pos(s / SEATS) + Vector2(1.75 - 1.75 * (s % SEATS) + (u.slot % n - (n - 1) * 0.5) * 0.55, 0.3)

# ---------------------------------------------------------------- Karten

func deck() -> Array[String]:
	return super() + (["w0"] as Array[String])

func available(id: String) -> bool:
	if id[0] == "w":
		return wagons.size() < MAX_WAGONS and boss == null
	return super(id) and (id[0] != "t" or seats_taken() < seats())

func _weight(id: String) -> float:
	if id[0] == "w":
		return WAGON_WEIGHT * (2.0 if seats_taken() >= seats() else 1.0)
	return super(id)

func _learn(sort: String, i: int) -> void:
	if sort != "w":
		super(sort, i)
		return
	_couple()
	_couple_hp()
	if record_events:
		events.append({"e": "wagon", "i": wagons.size() - 1})

func card_gain(id: String) -> int:
	match id[0]:
		"w":
			return clampi(MAX_WAGONS - wagons.size(), 1, card_times())
		"t": # mehr als freie Plätze passt nicht drauf
			return clampi(seats() - seats_taken(), 1, super(id))
	return super(id)

func _add_troop(k: int) -> void:
	var free := benches.find(-1)
	if free >= 0:
		benches[free] = k
	else:
		benches.append(k)
	super(k)

func _fuse(i: int) -> void: # zwei Truppen werden eine, ihre Plätze sind wieder frei
	for b in benches.size():
		if MIX[i].has(benches[b]):
			benches[b] = -1
	super(i)

func extra_card(id: String) -> Array:
	return ["Waggon anhängen", tr("Plätze %d ► %d. Mehr Platz, aber auch mehr zu verteidigen.") % [seats(), seats() + SEATS * card_gain(id)]]

func extra_line() -> String:
	if boss != null:
		match boss.kind:
			BOSS:
				return tr("Gegenzug: noch %d m") % ceili(distance_left())
			SCHLEMMER:
				if duel > 0.0:
					return tr("Duell! Noch %d s, triff ihn hart") % ceili(duel / PACE)
				return "Er liegt am Boden, drauf!" if boss.home > 0.0 else "Gleich zieht er wieder"
			DECKEL:
				if hooked >= 0:
					return "Er zieht den Waggon weg! Prügelt ihn los"
				return "Er ist benommen, drauf!" if boss.look == 2 else "Er will den letzten Waggon"
	if seats_taken() >= seats() and wagons.size() < MAX_WAGONS:
		return "Zug voll! Ein Waggon schafft Platz"
	return tr("Plätze: %d von %d besetzt") % [seats_taken(), seats()]

## Meldungen, die es nur hier gibt: Text und Ton.
func headline(ev: Dictionary) -> Array:
	match ev.e:
		"wagonbroke":
			return ["Waggon kaputt!", "kessel-getroffen"]
		"repaired":
			return ["Waggon geflickt!", ""]
		"wagon":
			return ["Waggon angehängt!", "kiste"]
		"pushed":
			return ["Zurückgedrängt!", "neue-truppe"]
		"crash":
			return ["Zusammenstoß!", "kessel-getroffen"]
		"duel":
			return [tr("Zwölf Uhr! Duell gegen %s!") % tr(T_NAMES[ev.kind]), ""]
		"duelwon":
			return ["Zu langsam, Partner!", "neue-truppe"]
		"duellost":
			return ["Er war schneller!", "kessel-getroffen"]
		"hook":
			return ["Abgekuppelt!", "kessel-getroffen"]
		"unhook":
			return ["Waggon gerettet!", "neue-truppe"]
		"gold":
			return ["Da reitet das Gold!", ""]
		"goldgone":
			return ["Das Gold ist weg!", ""]
	return []

func welt() -> String:
	return "western"

func boss_kinds() -> Array[int]:
	return [SCHLEMMER, DECKEL, BOSS]

func wave_name(k: int) -> String:
	return NAMES.get(k, "")

func wave_tip(k: int) -> String:
	return TIPS.get(k, "")

func enemy_name(k: int) -> String:
	return ["Kakteen und Reiter", "Revolver", "Pulverfässer", "Der Gegenzug", "", "Der Abkuppler", "Der Duellant"][k]

func win_text() -> String:
	return "Freie Fahrt! Alle drei Bosse sind weg." if bosses >= 3 else super()

# ---------------------------------------------------------------- Ablauf

func _plan_waves() -> void: # derselbe Bogen wie in Welt 1, nur warten hier andere Höhepunkte
	super()
	for i in range(wave_kinds.size() - SECTION, wave_kinds.size()):
		wave_kinds[i] = {W_TOTE: W_GOLD, W_BRUT: W_RING}.get(wave_kinds[i], wave_kinds[i])

func _walk() -> void:
	heading = 0.0
	var want := 1.0 + 0.25 * sin(time * 0.13 + seed_value)
	if boss != null:
		want = 0.25
	if hooked < 0:
		drag = move_toward(drag, 0.0, 7.0 * TICK)
	pace_now = move_toward(pace_now, want, 0.6 * TICK)
	var weg := WALK_SPEED * pace_now * drive
	if boss == null:
		Flucht.ruhe(self)
	elif Flucht.AN:
		var rennt := Flucht.gleis(self)
		if rennt != INF:
			_mitnehmen((rennt - weg) * TICK)
			weg = rennt
	kp += Vector2(weg * TICK, 0)
	var rest := wave_kinds[wave] == W_RUHE
	for i in wagons.size():
		var w := wagons[i]
		w.hit += TICK
		if w.broken > 0.0:
			w.broken -= TICK * (3.0 if rest else 1.0)
			if w.broken <= 0.0:
				w.hp = w.max_hp * 0.8
				if record_events:
					events.append({"e": "repaired", "i": i})
		elif w.hit > 5.0:
			w.hp = minf(w.max_hp, w.hp + w.max_hp * (0.03 if rest else 0.008) * TICK)
	if tick % 50 == 0:
		_couple_hp()
	if tick % 5 == 0 or duty.size() != wagons.size():
		_duties()

## Rennt er plötzlich los, fahren alle mit, die auf ihrem Platz sitzen.
func _mitnehmen(x: float) -> void:
	for u in troops:
		if u.dead <= 0.0 and u.air <= 0.0 and u.pos.distance_squared_to(seat_pos(u)) < 9.0:
			u.pos.x += x

func _next_place() -> void:
	pass

func _spawning() -> void:
	if wave_kinds[wave] == W_GOLD:
		var part := 1.0 - wave_left / wave_len()
		if part > 0.15 + 0.45 * gold_seen and gold_seen < 2:
			gold_seen += 1
			_gold_rider()
	else:
		gold_seen = 0
	var before := spawn_acc
	super()
	if spawn_acc > before: # Welt 1 hat gerade aufaddiert, hier den Andrang anpassen
		spawn_acc = before + (spawn_acc - before) * RATE * (0.7 if boss != null else 1.0)

func _side() -> float:
	return 1.0 if rng.randf() < 0.5 else -1.0

## Irgendein Teil des Zuges, -1 ist der Kessel.
func _any_part() -> float:
	return kp.x if rng.randf() < 0.4 else wagon_pos(rng.randi_range(0, wagons.size() - 1)).x

func _bildmitte() -> Vector2: # je länger der Zug, desto weiter hinten, beim Gegenzug wieder weiter vorn
	var tail := -3.0 * wagons.size() + 1.0
	if boss != null:
		tail = minf(tail, (boss.pos.x - kp.x) * 0.52) if boss.kind == DECKEL else (3.0 if boss.kind == BOSS else tail * 0.4 + 2.0)
	return kp + Vector2(tail, 0)

## Reiter kommen von hinten am Gleis entlang, alle anderen quer aus der Wüste.
func _am_rand(p: Vector2) -> Vector2:
	var m := _bildmitte()
	if p.x < wagon_pos(wagons.size() - 1).x - 10.0:
		return Vector2(m.x - remap(p.y, BILD[0], -BILD[1], BILD[2], BILD[3]), p.y)
	return Vector2(p.x, BILD[0] if p.y > 0.0 else -BILD[1])

func _party(at: Vector2) -> Pack:
	var p := _new_pack(at, 0)
	p.attack = true
	return p

func _encounter(w: int) -> void:
	var r := rng.randf()
	var parts: Array = PARTS[w]
	if r < parts[0]:
		_riders(pack_size)
	elif r < parts[0] + parts[1]:
		_shooters(pack_size - 1)
	elif r < parts[0] + parts[1] + parts[2] * minf(1.0, time / 300.0):
		_barrels(1 + pack_size / 3)
	else:
		_cacti(pack_size + 1)

## Reiter holen den Zug von hinten ein und wollen den letzten Waggon.
func _riders(n: int) -> void:
	if time < 240.0:
		n = mini(n, 4)
	var p := _party(Vector2(wagon_pos(wagons.size() - 1).x - rng.randf_range(15.0, 18.0), _side() * rng.randf_range(2.5, 7.0)))
	for i in n:
		var e := _spawn(SCHLAEGER, p.pos, p)
		e.look = REITER
		e.max_hp *= 1.25
		e.hp = e.max_hp
		e.pos += Vector2(-2.0 * (i / 2), 1.7 * (i % 2)) - e.off
		e.prev = e.pos
		e.emerge = 0.1 + 0.25 * i
	_kommt(p)

## Pulverfässer kommen einzeln, mit Abstand, damit man sie im Laufen hochjagen kann.
func _barrels(n: int) -> void:
	var p := _party(Vector2(_any_part() + rng.randf_range(-2.0, 5.0), _side() * 13.0))
	for i in n:
		var e := _spawn(KOLOSS, p.pos, p)
		e.pos = p.pos + Vector2(3.2 * i - 1.6 * (n - 1), 0.8 * (i % 2))
		e.prev = e.pos
	_kommt(p)

## Er greift nicht an, er will nur am Zug vorbei. Wer ihn erwischt, bekommt die Kiste.
func _gold_rider() -> void:
	var p := _party(Vector2(wagon_pos(wagons.size() - 1).x - 14.0, _side() * 5.0))
	var e := _spawn(SCHLAEGER, p.pos, p)
	e.look = REITER
	e.chest = true
	e.emerge = 0.1
	e.max_hp *= GOLD_HP
	e.hp = e.max_hp
	_kommt(p)
	if record_events:
		events.append({"e": "gold", "pos": p.pos})

func _shooters(n: int) -> void:
	var p := _party(Vector2(_any_part() + rng.randf_range(2.0, 9.0), _side() * rng.randf_range(11.0, 14.0)))
	for i in n:
		_spawn(WERFER if i % 4 != 3 else SCHLAEGER, p.pos, p)
	_kommt(p)

## Kakteen stehen am Gleis herum, bis sie plötzlich Beine haben.
func _cacti(n: int) -> void:
	var front := rng.randf() < 0.5
	var x := kp.x + 17.0 if front else _any_part() + 5.0
	var p := _party(Vector2(x, 0))
	var side := _side()
	for i in n:
		var e := _spawn(SCHLAEGER, p.pos, p)
		e.pos = Vector2(x + rng.randf_range(-2.5, 3.5), side * (1.0 if i % 2 or not front else -1.0) * rng.randf_range(3.5, 7.0))
		e.prev = e.pos
		e.emerge = 1.6

func _from_sides(_n: int) -> void:
	for side: float in [-1.0, 1.0]:
		if enemies.size() + 4 > MAX_ENEMIES:
			return
		var x := _any_part() + 4.0
		var p := _party(Vector2(x, side * 12.0))
		for j in 3:
			_spawn(SCHLAEGER if j % 2 else WERFER, p.pos + Vector2(j * 1.5, 0), p)
		_kommt(p)

func _packs() -> void:
	for p in packs:
		if p.kommt > 0.0:
			p.pos += kp - kp_prev
			p.kommt -= TICK
			if p.kommt <= 0.0 and p.n > 0 and record_events:
				events.append({"e": "alarm", "pos": p.pos})
	if tick % 20 != 0:
		return
	packs = packs.filter(func(p: Pack) -> bool: return p.n > 0)
	var back := wagon_pos(wagons.size() - 1).x
	for e in enemies:
		if e.anlauf > 0.0:
			continue
		if e.chest and e.pos.x > kp.x + 24.0 and _draussen(e.pos):
			gold_left += 1
			if record_events:
				events.append({"e": "goldgone"})
			e.gone = true
			e.pack.n -= 1
		elif e != boss and (e.pos.x < back - 26.0 or e.pos.x > kp.x + 44.0) and _draussen(e.pos):
			e.gone = true
			if e.pack != null:
				e.pack.n -= 1

func _hp_grow() -> float:
	return pow(super(), GROW)

func _spawn(k: int, at: Vector2, p: Pack = null) -> Unit:
	var e := super(k, at, p)
	e.max_hp *= TOUGH
	e.hp = e.max_hp
	return e

func _enemy_dmg(e: Unit) -> float:
	return super(e) * HARM * pow(1.0 + _tier(), -0.15)

# ---------------------------------------------------------------- Truppen

## Worum eine Truppe kämpft: ihr Waggon, sonst der Boss.
func _center(u: Unit) -> Vector2:
	var head := engine if bent else kp
	if _on_boss(u):
		if boss.kind == DECKEL:
			return Vector2(boss.pos.x + 2.5, boss.pos.y)
		return Vector2(clampf(boss.pos.x - 4.0, head.x + 3.0, head.x + 16.0), 0)
	var part := duty[seat(u) / SEATS]
	return head if part == 0 else wagon_pos(part - 1)

## Jeder zweite bleibt am Zug, solange es dort brennt. Wenn es beim Boss darauf ankommt, gehen alle.
func _on_boss(u: Unit) -> bool:
	if boss == null or boss.gone:
		return false
	return duel > 0.0 or hooked >= 0 or boss.home > 0.0 or boss.look == 2 or seat(u) % 2 == 0 or danger[mini(duty[seat(u) / SEATS], danger.size() - 1)] == 0

## Jeder Waggon hilft zuerst sich selbst, dann dem nächsten Teil des Zuges, an dem es brennt.
func _duties() -> void:
	danger.resize(wagons.size() + 1)
	danger.fill(0)
	for e in enemies:
		if e.gone or e.emerge > 0.0:
			continue
		var i := clampi(roundi((kp.x - e.pos.x - FIRST) / GAP) + 1, 0, wagons.size())
		var at := kp if i == 0 else wagon_pos(i - 1)
		if e.pos.distance_squared_to(at) < (110.0 if e.kind == WERFER else 60.0):
			danger[i] += 1
	duty.resize(wagons.size())
	for i in wagons.size():
		duty[i] = i + 1
		for step_away: int in [0, -1, 1, -2, 2]:
			var j := i + 1 + step_away
			if j >= 0 and j < danger.size() and danger[j] > 0:
				duty[i] = j
				break

func _post(u: Unit) -> Vector2:
	if _on_boss(u):
		var c := _center(u)
		return c + Vector2(-0.6 * (u.id % 3), fmod(u.id * 1.37, 7.0) - 3.5)
	if u.kind == GOLEM or u.kind == KNOCHEN:
		return super(u)
	var mine := seat(u) / SEATS
	if duty[mine] != mine + 1: # aushelfen
		return _center(u) + Vector2.from_angle(u.id * 2.4) * 2.6
	return seat_pos(u)

func _arrive(u: Unit, first := false) -> void:
	if not rolling(seat(u) / SEATS):
		u.dead = 0.5
		return
	super(u, first)

func _troop(u: Unit) -> void:
	if not rolling(seat(u) / SEATS): # Waggon kaputt, alle warten auf die Reparatur
		if u.dead <= 0.0 and record_events:
			events.append({"e": "pop", "pos": u.pos, "kind": u.kind})
		u.dead = 0.5
		u.air = 0.0
		return
	if u.air > 0.0 and u.hold <= 0.0: # der Zug fährt weiter, während sie fliegen
		u.goal += kp - kp_prev
	engine = kp
	kp = _center(u)
	bent = true
	if u.kind == PILZ and u.dead <= 0.0 and u.air <= 0.0:
		_riding_mushroom(u)
	else:
		if u.kind in [GOLEM, KNOCHEN, HASE, KRAKE, STRUDEL]: # rückt mit dem Zug weiter
			u.hold = minf(u.hold, 1.0)
		super(u)
	kp = engine
	bent = false

## Der Pilz fährt mit, sein Giftfeld auch.
func _riding_mushroom(u: Unit) -> void:
	u.cd -= TICK
	u.home = minf(5.2, u.home + 0.16 * TICK)
	u.pos = u.pos.move_toward(_post(u), 5.0 * TICK)
	if u.cd <= 0.0:
		u.cd = 0.5
		var d := _troop_dmg(PILZ) * (0.7 + 0.3 * _haste())
		for e in enemies:
			if not e.gone and e.pos.distance_squared_to(u.pos) < u.home * u.home:
				_poison(e, d)
		Skill.hatschi(self, u, d)

func _go(u: Unit, to: Vector2, speed: float) -> void:
	if not bent:
		super(u, to, speed)
		return
	var far := u.pos.distance_to(to)
	u.pos = u.pos.move_toward(to, speed * TICK * (1.0 if far < 5.0 else 1.6))
	var d := u.pos - engine
	if d.length() < KETTLE_R + 0.2 and d.length() > 0.01:
		u.pos = engine + (d.normalized() * (KETTLE_R + 0.2)).rotated(0.08)

# ---------------------------------------------------------------- Gegner

## Nächster heiler Teil des Zuges. Reiter wollen immer den letzten Waggon.
func _pick(e: Unit) -> int:
	var best := -1
	var bd := e.pos.distance_squared_to(kp)
	for i in wagons.size():
		if not rolling(i):
			continue
		if e.look == REITER and e.kind == SCHLAEGER:
			best = i
			continue
		var d := e.pos.distance_squared_to(_side_of(i, e.pos))
		if d < bd:
			bd = d
			best = i
	return best

func _side_of(i: int, p: Vector2) -> Vector2:
	var at := wagon_pos(i)
	return Vector2(clampf(p.x, at.x - HALF, at.x + HALF), at.y)

func _enemy(e: Unit) -> void:
	match e.kind:
		BOSS:
			_oncoming(e)
			return
		SCHLEMMER:
			_duellist(e)
			return
		DECKEL:
			_uncoupler(e)
			return
	if e.anlauf > 0.0:
		super(e)
		return
	if e.emerge <= 0.0:
		if e.chest:
			_gold_run(e)
			return
		aim = _pick(e)
		var rides := e.look == REITER and e.kind == SCHLAEGER
		var to := kp if aim < 0 else _side_of(aim, e.pos)
		if rides and aim >= 0: # nicht alle auf dieselbe Latte
			to += Vector2(-0.5 * (e.id % 3), 1.1 * (e.id % 5 - 2))
		if e.pos.distance_squared_to(to) < 196.0: # läuft neben dem Zug her
			e.pos += (kp - kp_prev) * 0.92
		if rides and e.target == null and e.pos.distance_squared_to(to) > 7.0:
			e.pos = e.pos.move_toward(to, 2.2 * TICK * (0.5 if e.slow_t > 0.0 else 1.0) * (1.3 if e.frage == Fragen.SCHNELL else 1.0))
		if e.kind == KOLOSS and e.shove_t <= 0.0 and e.stun <= 0.0:
			if frozen <= 0.0:
				_barrel(e, to)
			aim = -1
			return
		engine = kp
		kp = to
		bent = true
	super(e)
	if bent:
		kp = engine
		bent = false
	aim = -1

func _hurt_kettle(k: int, dmg: float) -> void:
	if aim < 0:
		super(k, dmg)
		return
	_merken(k, dmg)
	recent_hurt[k] += dmg * 0.5
	var w := wagons[aim]
	w.hit = 0.0
	w.hp -= dmg * _shield() * minf(1.0, SCHON + (1.0 - SCHON) * time / GRACE)
	if record_events:
		events.append({"e": "wagonhit", "i": aim})
	if w.hp <= 0.0:
		w.hp = 0.0
		w.broken = repair_time()
		wrecks += 1
		if record_events:
			events.append({"e": "wagonbroke", "i": aim})

func _gold_run(e: Unit) -> void:
	if e.shove_t > 0.0 or e.stun > 0.0 or frozen > 0.0:
		super._enemy(e)
		return
	e.pos += kp - kp_prev + Vector2(1.7 * TICK * (0.6 if e.slow_t > 0.0 else 1.0), 0)
	e.pos.y = move_toward(e.pos.y, (4.2 + 0.8 * sin(time * 0.9)) * (1.0 if e.pos.y > 0.0 else -1.0), TICK)

## Das Pulverfass lässt sich von niemandem aufhalten. Am Ziel knallt es.
func _barrel(e: Unit, to: Vector2) -> void:
	e.pos = e.pos.move_toward(to, E_SPEED[KOLOSS] * 1.35 * TICK * (0.5 if e.slow_t > 0.0 else 1.0))
	if e.pos.distance_squared_to(to) > 3.2:
		return
	var d := _enemy_dmg(e) * BOOM
	e.gone = true
	if e.pack != null:
		e.pack.n -= 1
	_hurt_kettle(KOLOSS, d)
	var n := 0
	for list: Array[Unit] in [troops, minions]:
		for u in list:
			if n < 8 and u.dead <= 0.0 and not u.gone and u.air <= 0.0 and u.pos.distance_squared_to(e.pos) < 8.0:
				_hurt_friend(u, d)
				n += 1
	if record_events:
		events.append({"e": "boom", "pos": e.pos, "id": e.id})

func _on_death(e: Unit, src: int) -> void:
	super(e, src)
	if e.chest:
		gold_got += 1
	if e.kind == KOLOSS: # hochgejagt, bevor es ankam: Das trifft alle, die daneben laufen
		booms += 1
		if record_events:
			events.append({"e": "boom", "pos": e.pos, "id": e.id})
		_blast(e.pos, 3.2, e.max_hp * 0.35, SRC_FUND, true)

func _boss_place() -> void:
	var nr: int = wave_kinds[wave] - W_BOSS1
	var at: Vector2 = [kp + Vector2(14, 0), wagon_pos(wagons.size() - 1) - Vector2(15, 0), kp + Vector2(27, 0)][nr]
	boss = _spawn(boss_kinds()[nr], at)
	boss.max_hp = difficulty * BOSS_LIFE[nr] * (1.0 + bosses / 3) * boss_mul()
	boss.hp = boss.max_hp
	boss.emerge = 0.1 if nr else 1.5
	boss.hold = 9.0
	duel = 0.0
	hooked = -1
	stolen = 0.0
	boss_times.append(time)
	_boss_guards()

## Spätvorstellung: Reiter und Pulverfässer begleiten jeden Boss.
func _boss_guards() -> void:
	boss_mad = false
	if stufe >= V_WACHEN:
		_riders(4)
		_barrels(2)

## Der Duellant geht vor dem Kessel her und fordert deine stärkste Truppe heraus. Dann zählt nur, wer schneller Schaden macht.
func _duellist(e: Unit) -> void:
	if e.emerge > 0.0:
		e.emerge -= TICK
		return
	e.pos += (kp - kp_prev) * (0.7 if Flucht.AN else 1.0)
	if e.home > 0.0: # verloren, liegt am Boden
		e.home -= TICK
		return
	if duel > 0.0:
		duel -= TICK
		if duel_hp - e.hp >= e.max_hp * NERVE:
			duel = 0.0
			duels[0] += 1
			e.home = DOWN
			e.hold = 9.0
			if record_events:
				events.append({"e": "duelwon", "pos": e.pos})
		elif duel <= 0.0:
			_shot(e)
		return
	if Flucht.AN:
		if Flucht.visier(self, e):
			return
		e.pos = e.pos.move_toward(kp + Vector2(9.5, 3.0 * sin(time * 0.5)), 2.2 * TICK)
	else:
		e.pos = e.pos.move_toward(kp + Vector2(11.0, 3.0 * sin(time * 0.5)), 1.6 * TICK)
	e.hold -= TICK
	if e.hold <= 0.0:
		duel_kind = _champion()
		if duel_kind >= 0:
			duel = DRAW
			duel_hp = e.hp
			if record_events:
				events.append({"e": "duel", "pos": e.pos, "kind": duel_kind})
			return
		e.hold = 4.0
	e.cd -= TICK
	if e.cd <= 0.0: # zwischendurch schießt er einfach so
		e.cd = 1.5
		var tg := _friend_near(e.pos, 7.5)
		if tg == null and Flucht.AN: # der Kessel bekommt nur ab, was vorher angesagt war
			return
		_shoot_at(e, tg.pos if tg != null else kp)
		if tg != null:
			_hurt_friend(tg, _enemy_dmg(e))
		else:
			_hurt_kettle(SCHLEMMER, _enemy_dmg(e) * 0.5)

func _shoot_at(e: Unit, to: Vector2) -> void:
	_swing(e, to)
	if record_events:
		events.append({"e": "throw", "from": e.pos, "to": to})

## Wen fordert er heraus? Die Art mit den meisten Schlagkräftigen auf den Beinen.
func _champion() -> int:
	var power := {}
	for u in troops:
		if u.dead <= 0.0:
			power[u.kind] = power.get(u.kind, 0.0) + 1.0 + (level[u.kind] if u.kind < KINDS else 6)
	var best := -1
	for k: int in power:
		if best < 0 or power[k] > power[best]:
			best = k
	return best

## Zu langsam: Alle Herausgeforderten fallen um, und der Kessel bekommt auch etwas ab.
func _shot(e: Unit) -> void:
	duels[1] += 1
	e.hold = 8.0
	e.cd = 1.5
	for u in troops:
		if u.kind == duel_kind and u.dead <= 0.0:
			_shoot_at(e, u.pos)
			u.dead = 7.0
			u.air = 0.0
			if record_events:
				events.append({"e": "pop", "pos": u.pos, "kind": u.kind})
	_hurt_kettle(SCHLEMMER, _enemy_dmg(e) * 2.0)
	if record_events:
		events.append({"e": "duellost", "pos": e.pos})

## Der Abkuppler kommt auf der Draisine von hinten, hakt den letzten Waggon ab und zerlegt ihn in Ruhe.
## e.look: 0 holt auf, 2 benommen, 3 hat einen Waggon am Haken. 1 bleibt frei, das hieße in Welt 1 "sitzt auf dem Kessel".
func _uncoupler(e: Unit) -> void:
	if e.emerge > 0.0:
		e.emerge -= TICK
		return
	e.cd -= TICK
	if e.air > 0.0:
		_glide(e)
		return
	if e.look == 2:
		e.pos += kp - kp_prev
		e.hold -= TICK
		if e.hold <= 0.0:
			e.look = 0
		return
	var last := -1
	for i in wagons.size():
		if rolling(i):
			last = i
	if e.look == 3:
		if not rolling(hooked):
			e.look = 0
			hooked = -1
			return
		drag = minf(DRAG, drag + (2.1 if flucht == Flucht.KEUCHT else 1.0 if flucht == Flucht.RENNT else 1.3) * TICK)
		e.pos = wagon_pos(hooked) - Vector2(HALF + 2.4, 0)
		if e.home - e.hp > e.max_hp * GRIP:
			e.look = 2
			e.hold = 6.0
			hooked = -1
			_fling(e, e.pos, e.pos - Vector2(7.0, 0), 0.9)
			if record_events:
				events.append({"e": "unhook", "pos": e.pos})
			return
		if e.cd <= 0.0:
			e.cd = E_INTERVAL[DECKEL]
			_swing(e, wagon_pos(hooked))
			aim = hooked
			_hurt_kettle(DECKEL, _enemy_dmg(e))
			aim = -1
		_knock(e)
		return
	var to := wagon_pos(last) - Vector2(HALF + 2.4, 0) if last >= 0 else kp - Vector2(KETTLE_R + 2.4, 0)
	e.pos = e.pos.move_toward(to + kp - kp_prev, (3.1 if flucht != Flucht.GEHT else WALK_SPEED * pace_now * drive + 2.4) * TICK)
	if e.pos.distance_squared_to(to) > 0.6:
		return
	if last >= 0:
		hooked = last
		loose = last
		torn += 1
		e.look = 3
		e.home = e.hp
		e.cd = 2.0
		if record_events:
			events.append({"e": "hook", "pos": e.pos, "i": last})
	elif e.cd <= 0.0: # nichts mehr zum Abkuppeln, dann eben der Kessel
		e.cd = E_INTERVAL[DECKEL]
		_swing(e, kp)
		if Flucht.AN:
			Flucht.erwischt(self, e, Flucht.HAU_WUCHT, 0.0)
		else:
			_hurt_kettle(DECKEL, _enemy_dmg(e))
		_knock(e)

## Wer dem Abkuppler zu nahe kommt, bekommt den Haken ab.
func _knock(e: Unit) -> void:
	if (tick + e.id) % 18 != 0:
		return
	var n := 0
	for list: Array[Unit] in [troops, minions]:
		for u in list:
			if n < 4 and u.dead <= 0.0 and not u.gone and u.air <= 0.0 and u.pos.distance_squared_to(e.pos) < 9.0:
				_hurt_friend(u, _enemy_dmg(e) * 0.6)
				n += 1

## Der Gegenzug kommt auf demselben Gleis. Jedes verlorene Viertel wirft ihn zurück, sonst kracht es.
func _oncoming(e: Unit) -> void:
	if e.emerge > 0.0:
		e.emerge -= TICK
		return
	if e.air > 0.0:
		_glide(e)
		return
	e.cd -= TICK
	var lost := int((1.0 - e.hp / e.max_hp) * 4.0)
	if lost > e.look:
		e.look = lost
		_fling(e, e.pos, Vector2(minf(e.pos.x + 7.0, kp.x + 27.0), 0), 0.9)
		if record_events:
			events.append({"e": "pushed", "pos": e.pos})
		return
	e.pos.x -= (Flucht.ZUG_TEMPO if flucht != Flucht.GEHT else TRAIN_SPEED * 3.0 if Flucht.AN else TRAIN_SPEED) * TICK * (0.8 if e.slow_t > 0.0 else 1.0)
	e.pos.y = 0.0
	if e.pos.x - kp.x < 5.6:
		crashes += 1
		first_crashes += 1 if bosses < 3 else 0
		super._hurt_kettle(BOSS, max_hp * CRASH / (1.0 - K_ARMOR[stage()]) / (Flucht.SCHWACH if flucht == Flucht.KEUCHT else 1.0))
		_fling(e, e.pos, kp + Vector2(20, 0), 1.2)
		if record_events:
			events.append({"e": "crash", "pos": e.pos})
		return
	if e.cd <= 0.0:
		var n := 0
		for list: Array[Unit] in [troops, minions]:
			for u in list:
				if n < 5 and u.dead <= 0.0 and not u.gone and u.air <= 0.0 and u.pos.distance_squared_to(e.pos) < 14.0:
					_hurt_friend(u, _enemy_dmg(e))
					n += 1
		if n > 0:
			e.cd = E_INTERVAL[BOSS]
			_swing(e, e.pos)

func _boss_down() -> void:
	hooked = -1
	duel = 0.0
	boss_wagons.append(wagons.size())
	super()

## So weit ist der Gegenzug noch weg, in Metern bis zum Knall.
func distance_left() -> float:
	return maxf(0.0, boss.pos.x - kp.x - 5.6) if boss != null else 0.0

func defeat_reason() -> Dictionary:
	var r := super()
	match r.kind:
		SCHLAEGER:
			r.tip = "Sie kamen bis zum Kessel durch. Sind alle Waggons kaputt, steht er allein da. Weniger Waggons lassen sich leichter verteidigen."
		WERFER:
			r.tip = "Revolver schießen aus der Ferne. Krähen und Irrlichter erreichen sie, auch vom Waggon aus."
		KOLOSS:
			r.tip = "Pulverfässer knallen erst, wenn sie ankommen. Wer sie vorher trifft, jagt die Nachbarn gleich mit hoch."
		SCHLEMMER:
			r.tip = "Beim Duell zählt, wie viel Schaden du in wenigen Sekunden machst. Verlierst du, fällt deine stärkste Truppe aus."
		DECKEL:
			r.tip = "Der Abkuppler holt sich einen Waggon nach dem anderen. Erst wenn alle kaputt sind, geht er auf den Kessel los."
		BOSS:
			r.tip = "Jedes Viertel Schaden wirft den Gegenzug ein Stück zurück. Hier fehlte Schaden: Stufen oder Kraft."
	return r

func fingerprint() -> String:
	return (super() + str(wagons.map(func(w: Wagon) -> float: return w.hp), benches)).md5_text()

func relikt_haerte() -> float:
	return 0.0

class_name Western
extends Sim
## Welt 2, "Zwölf Uhr Mittagessen". Der Kessel zieht einen Zug durch die Wüste, und auf den Waggons ist wenig Platz.
## Erbt alle Regeln von Sim und ändert nur, was anders ist. Welt 1 weiß nichts davon.
## Der Trick: Truppen und Gegner rechnen mit `kp`. Hier zeigt `kp` für sie kurz auf ihren Waggon statt auf den Kessel.

const LAST := 10 # Wellen, die letzte ist der Gegenzug
const SEATS := 3 # Plätze je Waggon, jede Truppenkarte braucht einen
const FIRST := 8.0 # vom Kessel bis zur Mitte des ersten Waggons
const GAP := 6.9 # von Waggon zu Waggon
const HALF := 2.6
static var MAX_WAGONS := 4
static var WAGON_HP := 560.0
static var WAGON_UP := 0.55 # Zuwachs je Härtestufe
static var REPAIR := 45.0 # Spielsekunden, bis ein kaputter Waggon wieder rollt, bei kurzen Zügen weniger
static var WAGON_WEIGHT := 1.3
static var RATE := 1.15 # Andrang im Vergleich zu Welt 1
static var TOUGH := 0.65 # Leben der Gegner im Vergleich zu Welt 1
static var HARM := 0.7 # Schaden der Gegner im Vergleich zu Welt 1
static var XP := 1.15 # der Run ist kürzer, dafür steigt der Kessel schneller auf
static var TRAIN_HP := 7200.0
static var TRAIN_SPEED := 0.24
static var CRASH := 0.33 # so viel vom Kessel kostet ein Zusammenstoß
static var bot_wagons := 4 # für die Simulation: so viele Waggons hängt ein Spieler höchstens an
enum { KAKTUS, REITER } # steht bei Schlägern in `look`

const NAMES: Dictionary = {W_GEMISCHT: "Gesindel", W_ANSTURM: "Zugüberfall", W_WERFER: "Bleihaltige Luft", W_RING: "Kreuzfeuer",
	W_ALLES: "Alle gegen einen", W_RUHE: "Wasserpause", W_BOSS1: "Der Gegenzug"}
const TIPS: Dictionary = {W_ANSTURM: "Reiter jagen den letzten Waggon", W_WERFER: "Revolver schießen von Weitem", W_RING: "von beiden Seiten zugleich",
	W_ALLES: "alles gleichzeitig", W_RUHE: "Zeit zum Flicken", W_BOSS1: "kommt auf deinem Gleis"}
const LENGTH: Dictionary = {W_RUHE: 45.0, W_BOSS1: 9999.0, W_ALLES: 110.0}
## Anteil Reiter und Schützen, der Rest sind Kakteen
const PARTS: Dictionary = {W_GEMISCHT: [0.35, 0.2], W_ANSTURM: [0.8, 0.05], W_WERFER: [0.2, 0.65], W_RING: [0.25, 0.35], W_ALLES: [0.45, 0.25], W_RUHE: [0.3, 0.0], W_BOSS1: [0.55, 0.1]}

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

func _init(s: int, with_events := false, load_out := {}) -> void:
	_couple()
	# Rollmops, Trommelhase, Krake, Suppenhuhn und die neuen Fundstücke kennen den Zug noch nicht.
	open_troops.assign(range(MOPS))
	open_finds.assign(range(STOPPUHR))
	if not load_out.is_empty():
		load_out = load_out.duplicate()
		load_out.troops = load_out.troops.filter(func(k: int) -> bool: return k < MOPS)
		load_out.finds = load_out.finds.filter(func(f: int) -> bool: return f < STOPPUHR)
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
	return (engine if bent else kp) - Vector2(FIRST + i * GAP, 0)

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

func take(id: String) -> bool:
	if not super(id):
		return false
	if id[0] == "w":
		_couple()
		_couple_hp()
		if record_events:
			events.append({"e": "wagon", "i": wagons.size() - 1})
	return true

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

func extra_card(_id: String) -> Array:
	return ["Waggon anhängen", tr("Plätze %d ► %d. Ein Waggon mehr, den du verteidigen musst.") % [seats(), seats() + SEATS]]

func extra_line() -> String:
	if boss != null:
		return tr("Gegenzug: noch %d m") % ceili(distance_left())
	if seats_taken() >= seats() and wagons.size() < MAX_WAGONS:
		return tr("Alle %d Plätze besetzt.\nMehr Truppen brauchen einen Waggon") % seats()
	return tr("Plätze: %d von %d besetzt") % [seats_taken(), seats()]

func wave_name(k: int) -> String:
	return NAMES.get(k, "")

func wave_tip(k: int) -> String:
	return TIPS.get(k, "")

func enemy_name(k: int) -> String:
	return ["Kakteen und Reiter", "Revolver", "", "Der Gegenzug"][k]

func last_wave() -> int:
	return LAST

func win_text() -> String:
	return "Freie Fahrt! Der Gegenzug ist entgleist."

# ---------------------------------------------------------------- Ablauf

func _plan_waves() -> void:
	if not wave_kinds.is_empty(): # nach dem Gegenzug ist Schluss
		wave_kinds.append(W_RUHE)
		return
	wave_kinds = [W_GEMISCHT]
	for part in 2:
		var pair: Array[int] = [W_ANSTURM, W_WERFER]
		if rng.randf() < 0.5:
			pair.reverse()
		wave_kinds.append_array(pair)
		wave_kinds.append_array([W_RING, W_GEMISCHT] if part == 0 else [W_ALLES, W_RUHE])
	wave_kinds.append_array([W_BOSS1, W_RUHE])

func wave_len() -> float:
	return LENGTH.get(wave_kinds[wave], 100.0)

func _tier() -> float:
	return wave * 1.7 / (LAST - 1.0) # am Ende so hart wie Welt 1 beim ersten Boss

func _late() -> int:
	return 0

## Noch ohne Schwung: diese Welt ist eigens eingestellt und wird erst getestet.
func _drive() -> float:
	return 1.0

func _hp_grow() -> float: # Kurve aus 0.11, dazu passt TOUGH. Welt 1 ist seitdem steiler, weil der Kessel dort schneller wird
	var t := _tier()
	return 1.0 + t * (HP_A + t * (2.0 + t * HP_C))

func _walk() -> void:
	heading = 0.0
	var want := 1.0 + 0.25 * sin(time * 0.13 + seed_value)
	if boss != null:
		want = 0.25
	pace_now = move_toward(pace_now, want, 0.6 * TICK)
	kp += Vector2(WALK_SPEED * pace_now * TICK, 0)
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

func _next_place() -> void:
	pass

func _spawning() -> void:
	var before := spawn_acc
	super()
	if spawn_acc > before: # Welt 1 hat gerade aufaddiert, hier den Andrang anpassen
		spawn_acc = before + (spawn_acc - before) * RATE * (0.7 if boss != null else 1.0)

func _side() -> float:
	return 1.0 if rng.randf() < 0.5 else -1.0

## Irgendein Teil des Zuges, -1 ist der Kessel.
func _any_part() -> float:
	return kp.x if rng.randf() < 0.4 else wagon_pos(rng.randi_range(0, wagons.size() - 1)).x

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
	if record_events:
		events.append({"e": "alarm", "pos": p.pos})

func _shooters(n: int) -> void:
	var p := _party(Vector2(_any_part() + rng.randf_range(2.0, 9.0), _side() * rng.randf_range(11.0, 14.0)))
	for i in n:
		_spawn(WERFER if i % 4 != 3 else SCHLAEGER, p.pos, p)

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
		for j in 4:
			_spawn(SCHLAEGER if j % 2 else WERFER, p.pos + Vector2(j * 1.5, 0), p)

func _packs() -> void:
	if tick % 20 != 0:
		return
	packs = packs.filter(func(p: Pack) -> bool: return p.n > 0)
	var back := wagon_pos(wagons.size() - 1).x
	for e in enemies:
		if e != boss and (e.pos.x < back - 26.0 or e.pos.x > kp.x + 44.0):
			e.gone = true
			if e.pack != null:
				e.pack.n -= 1

func _spawn(k: int, at: Vector2, p: Pack = null) -> Unit:
	var e := super(k, at, p)
	e.max_hp *= TOUGH
	e.hp = e.max_hp
	return e

func _enemy_dmg(e: Unit) -> float:
	return super(e) * HARM

func _earn(x: float) -> float:
	return super(x * XP)

# ---------------------------------------------------------------- Truppen

## Worum eine Truppe kämpft: ihr Waggon, beim Gegenzug das Gleis davor.
func _center(u: Unit) -> Vector2:
	var head := engine if bent else kp
	if boss != null and not boss.gone:
		return Vector2(clampf(boss.pos.x - 4.0, head.x + 3.0, head.x + 16.0), 0)
	var part := duty[seat(u) / SEATS]
	return head if part == 0 else wagon_pos(part - 1)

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
	if boss != null and not boss.gone:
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
		if u.kind == GOLEM or u.kind == KNOCHEN: # rückt mit dem Zug weiter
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
	if e.kind == BOSS:
		_oncoming(e)
		return
	if e.emerge <= 0.0:
		aim = _pick(e)
		var rides := e.look == REITER and e.kind == SCHLAEGER
		var to := kp if aim < 0 else _side_of(aim, e.pos)
		if rides and aim >= 0: # nicht alle auf dieselbe Latte
			to += Vector2(-0.5 * (e.id % 3), 1.1 * (e.id % 5 - 2))
		if e.pos.distance_squared_to(to) < 196.0: # läuft neben dem Zug her
			e.pos += (kp - kp_prev) * 0.92
		if rides and e.target == null and e.pos.distance_squared_to(to) > 7.0:
			e.pos = e.pos.move_toward(to, 2.2 * TICK * (0.5 if e.slow_t > 0.0 else 1.0))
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
	var w := wagons[aim]
	w.hit = 0.0
	w.hp -= dmg * clampf(0.15 + 0.85 * time / GRACE, 0.0, 1.0)
	if record_events:
		events.append({"e": "wagonhit", "i": aim})
	if w.hp <= 0.0:
		w.hp = 0.0
		w.broken = repair_time()
		wrecks += 1
		if record_events:
			events.append({"e": "wagonbroke", "i": aim})

func _boss_place() -> void:
	boss = _spawn(BOSS, kp + Vector2(27, 0))
	boss.max_hp = difficulty * TRAIN_HP
	boss.hp = boss.max_hp
	boss.emerge = 0.1
	boss_times.append(time)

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
	e.pos.x -= TRAIN_SPEED * TICK * (0.8 if e.slow_t > 0.0 else 1.0)
	e.pos.y = 0.0
	if e.pos.x - kp.x < 5.6:
		crashes += 1
		super._hurt_kettle(BOSS, max_hp * CRASH / (1.0 - K_ARMOR[stage()]))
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
	bosses += 1
	boss_times.append(time)
	boss = null
	won = true
	over = true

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
		BOSS:
			r.tip = "Jedes Viertel Schaden wirft den Gegenzug ein Stück zurück. Hier fehlte Schaden: Stufen oder Kraft."
	return r

func fingerprint() -> String:
	return (super() + str(wagons.map(func(w: Wagon) -> float: return w.hp), benches)).md5_text()

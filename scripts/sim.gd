class_name Sim
extends RefCounted
## Komplette Spiellogik, ohne Grafik und ohne Engine-Physik.
## Fester Takt (TICK), eigener Zufall mit Seed: gleicher Seed + gleiche Käufe = gleiches Ergebnis.
## Die Darstellung liest nur Zustand und `events`, sie ändert hier nichts.

const TICK := 0.1
## Lebenspunkte aller Gegner. 1.0 = Prototyp-Level.
static var difficulty := 2.4
const WAVES := 12
const WAVE_TIME := 110.0
## So viele Spielsekunden vergehen bei Tempo x1 in einer echten Sekunde. Alle Zeiten hier sind Spielsekunden.
const PACE := 2.2
const MAX_ENEMIES := 58
const KETTLE_R := 1.9
const STOP_AT := 5.5 # so weit vor einem Ort bleibt der Kessel stehen
const WALK_SPEED := 1.25
static var SPAWN_MUL := 1.25
## Orte, an denen der Kessel eine Zeit lang stehen bleibt. Der Weg dorthin steht fest, er weicht nichts aus.
enum { ORT_NEST, ORT_GOLD, ORT_FRIEDHOF, ORT_UMZINGELT }
const O_NAMES: Array[String] = ["Ein Nest!", "Goldener Wächter!", "Die Toten erwachen!", "Umzingelt!"]
const O_STAY: Array[float] = [34.0, 30.0, 20.0, 24.0] # höchstens so lange
## Begegnungen unterwegs
enum { RUDEL, KOLONNE, HINTERHALT, LAGER }

# --- Kessel ---
const STAGE_NAMES: Array[String] = ["glimmt", "brodelt", "kocht", "glüht"]
static var STAGE_AT: Array[int] = [0, 140, 290, 490]
# --- Diener: klein, kurzlebig, viele. Der Kessel spuckt alle M_EVERY Sekunden einen Schwall aus.
const M_BURST: Array[int] = [3, 4, 7, 10]
const M_EVERY := 2.6
const M_LIFE := 10.0
static var M_HP := 26.0
static var M_DMG := 7.0
const MAX_MINIONS := 60
const MAX_RAISED := 14
static var RAISE_CHANCE := 0.1 # so oft steht ein Besiegter für dich auf
const K_ARMOR: Array[float] = [0.0, 0.3, 0.5, 0.6]
const K_REGEN: Array[float] = [0.5, 1.5, 2.5, 3.5]
## Der Kessel wächst mit jedem Level-up ein Stück mit, sonst wird er spät bedeutungslos.
static var K_GROW := 0.29
const K_HP := 1000.0
const START_ESSENCE := 60

# --- Truppen ---
enum { SKELETT, SCHLEIM, IRRLICHT, GOLEM, KRAEHEN, GEIST, PILZ, FEUER, DIENER, BLUBB }
const KINDS := 8 # DIENER (Auferstandene) und BLUBB (aus dem Kessel) sind keine Karten
const MAX_KINDS := 5
const T_NAMES: Array[String] = ["Skelett", "Bombenschleim", "Irrlicht", "Golem", "Krähen", "Geist", "Pilz", "Feuerteufel"]
const T_HP: Array[float] = [130.0, 40.0, 40.0, 360.0, 40.0, 40.0, 150.0, 90.0]
const T_DMG: Array[float] = [21.0, 36.0, 17.0, 33.0, 14.0, 8.5, 48.0, 14.0]
const T_SPEED: Array[float] = [3.8, 3.2, 1.0, 1.9, 7.5, 4.2, 0.0, 4.6, 2.6, 3.4]
## Fliegt oder schwebt: Gegner können es weder schlagen noch werden sie aufgehalten.
const FLYING: Array[bool] = [false, false, true, false, true, true, false, false, false, false]
const MAX_COUNT := 4
const MAX_LEVEL := 4
const LEVEL_BONUS := 0.75
enum { KRAFT, TEMPO, ZAEH }
const S_NAMES: Array[String] = ["Kraft", "Tempo", "Zähigkeit"]
const MAX_STAT := 5
## Nötige Werte [Kraft, Tempo, Zähigkeit] für Stufe 2, 3 und 4. Auf Stufe 4 rastet die Truppe aus.
const NEEDS: Array = [
	[[0, 0, 1], [1, 0, 2], [2, 0, 4]],
	[[1, 0, 0], [2, 1, 0], [4, 2, 0]],
	[[0, 1, 0], [0, 2, 1], [0, 4, 2]],
	[[0, 0, 1], [1, 0, 2], [2, 0, 4]],
	[[0, 1, 0], [1, 2, 0], [2, 4, 0]],
	[[0, 1, 0], [0, 2, 1], [0, 4, 2]],
	[[0, 0, 1], [1, 0, 2], [2, 0, 4]],
	[[1, 0, 0], [2, 1, 0], [4, 2, 0]]]

# --- Level-ups ---
const CARDS := 4
static var GAP_START := 31.0 # Essenz bis zum nächsten Level-up
static var GAP_STEP := 4.5
static var PRICE_SHARE := 0.93 # Preis einer Karte, gemessen am Abstand zum vorigen Level-up
static var KEEP_BONUS := 0.5 # Behalten gibt zusätzlich diesen Anteil des Preises
const LEVEL_WEIGHT := 2.0 # Stufenkarten kommen öfter, sobald die Werte passen

const NEW_WEIGHT := 2.0 # so viel zählen alle noch fremden Truppen zusammen

# --- Kisten ---
const RARITY: Array[String] = ["Gewöhnlich", "Selten", "Episch", "Legendär"]
const RARITY_CHANCE: Array[float] = [0.48, 0.32, 0.15, 0.05]
enum { ZAEHLER, UEBERKOCHEN, FLICKEN, KARTE5, LOEFFEL, NACHBEBEN, GLUT, DAMPF, SPAREN, RACHE, UNRUHE, SEELEN }
const FINDS: Array = [ # Name, Wirkung
	["Zählschädel", "Jeder 10. Tote gibt fünffach Essenz"],
	["Überkochen", "Steigt der Kessel eine Stufe, knallt es und acht Diener kommen"],
	["Flicken", "Der Kessel zerbricht einmal nicht"],
	["Fünfter Finger", "Fünf Karten statt vier"],
	["Langer Löffel", "Diener halten viel länger durch"],
	["Nachbeben", "Jeder Knall kommt noch einmal, halb so stark"],
	["Glut", "Diener zünden Gegner an"],
	["Giftiger Dampf", "Wer am Kessel steht, wird vergiftet"],
	["Sparschwein", "Im Kessel lassen gibt doppelt dazu"],
	["Rache", "Wer den Kessel trifft, wird selbst getroffen"],
	["Unruhige Knochen", "Truppen kommen viel schneller zurück"],
	["Seelenfänger", "Jeder tote Werfer heilt den Kessel"]]

# --- Gegner ---
enum { SCHLAEGER, WERFER, KOLOSS, BOSS, NEST }
const E_NAMES: Array[String] = ["Schläger", "Werfer", "Kolosse", "Der Umrührer", "Nest"]
const E_HP: Array[float] = [15.0, 11.5, 78.0, 0.0, 170.0] # Boss: siehe BOSS_HP
static var BOSS_HP := 95000.0
static var E_DMG_UP := 0.4
static var HP_A := 1.5 # Zuwachs an Leben je Härtestufe
static var HP_B := 1.08
const E_DMG: Array[float] = [9.0, 2.8, 36.0, 90.0, 0.0]
const E_INTERVAL: Array[float] = [1.0, 2.2, 1.8, 2.0, 1.0]
const E_SPEED: Array[float] = [1.5, 1.3, 0.8, 1.15, 0.0]
const E_REACH: Array[float] = [0.6, 7.0, 0.9, 1.3, 0.0]
const E_SIZE: Array[float] = [0.48, 0.48, 0.85, 1.6, 1.3, 0.3]
const E_ESS: Array[int] = [1, 2, 5, 0, 12]
const BOSS_VS_KETTLE := 0.5
## Wellenarten: Anteil Schläger, Werfer, Kolosse
const W_NAMES: Array[String] = ["Gemischt", "Ansturm", "Werferhagel", "Kolosse", "Der Umrührer"]
const W_MIX: Array = [[0.82, 0.15, 0.03], [0.93, 0.03, 0.04], [0.53, 0.42, 0.05], [0.52, 0.10, 0.38], [0.70, 0.16, 0.14]]
const W_RATE: Array[float] = [1.0, 1.4, 1.0, 0.72, 0.6]

## Gruppe von Gegnern: streift umher, bis sie die Geduld verliert, dann greift sie auf ihre Art an.
class Pack:
	var pos: Vector2
	var start: Vector2
	var goal: Vector2
	var kind := 0 # RUDEL, KOLONNE, HINTERHALT, LAGER
	var style := 0 # 0 geradeaus, 1 einkreisen, 2 Sturmlauf
	var spin := 1.0
	var patience := 0.0
	var attack := false
	var n := 0
	var size := 0
	var lost := 0

class Grave:
	var id: int
	var pos: Vector2
	var wake := 0.0 # wann der Kessel vorbeikam

class Flame:
	var id: int
	var pos: Vector2
	var ttl: float

class Unit:
	var id: int
	var kind: int
	var pos: Vector2
	var prev: Vector2
	var hp: float
	var max_hp: float
	var cd := 0.0
	var dead := 0.0 # nur Truppen: Restzeit bis zur Rückkehr
	var target: Unit
	var gone := false
	var angle := 0.0
	var slot := 0 # wievielte Truppe ihrer Art
	var src := -1 # Diener: wem der Schaden zählt
	var pack: Pack
	var off := Vector2.ZERO # Platz in der Gruppe
	var lead: Unit # Diener: folgt diesem Anführer
	var goal := Vector2.ZERO
	var from := Vector2.ZERO
	var vel := Vector2.ZERO
	var air := 0.0 # Restzeit im Flug
	var air_t := 1.0
	var emerge := 0.0 # Restzeit beim Aufstehen aus dem Boden
	var hold := 0.0
	var home := 0.0 # Pilz: Größe des Giftfelds
	var ttl := 0.0 # Diener: Restzeit
	var look := 0 # Diener: war dieser Gegner
	var chest := false
	# Zustände auf Gegnern
	var burn := 0.0
	var burn_t := 0.0
	var poison := 0.0
	var poison_t := 0.0
	var slow_t := 0.0

class Hit:
	var t: float
	var target: Unit
	var pos: Vector2
	var dmg: float
	var radius: float
	var src: int
	var echo := false

# Quellen für die Statistik
## 0 Kessel, 1 bis 8 die Truppen (Art + 1), 9 Fundstücke
enum { SRC_KESSEL, SRC_SKELETT, SRC_SCHLEIM, SRC_IRRLICHT, SRC_GOLEM, SRC_KRAEHEN, SRC_GEIST, SRC_PILZ, SRC_FEUER, SRC_FUND }

var rng := RandomNumberGenerator.new()
var card_rng := RandomNumberGenerator.new()
var player_level := 0 # Anzahl bisheriger Level-ups
var offer: Array[String] = []
var next_at := 0.0 # verdiente Essenz, bei der das nächste Level-up kommt
var last_at := 0.0
var taken := 0
var kept := 0
var level_times: Array[float] = []
var seed_value := 0
var tick := 0
var time := 0.0
var wave := 0
var wave_kinds: Array[int] = []
var wave_left := 0.0
var paused := true
var over := false
var won := false
var essence := START_ESSENCE
var hp := K_HP
var kettle_cd := 0.0
var count: Array[int] = [1, 0, 0, 0, 0, 0, 0, 0]
var level: Array[int] = [1, 1, 1, 1, 1, 1, 1, 1]
var finds: Array[int] = []
var chests := 0
var top_stage := 0
var boil_cd := 0.0
var patched := false
var steal := 0.0
var stat: Array[int] = [0, 0, 0]
var troops: Array[Unit] = []
var enemies: Array[Unit] = []
var minions: Array[Unit] = []
var packs: Array[Pack] = []
var flames: Array[Flame] = []
var golems: Array[Unit] = []
var ground := {}
var graves: Array[Grave] = []
var place := Vector2.ZERO # nächster Halt
var place_kind := -1
var bag: Array[int] = []
var halt := 0.0 # Restzeit am Ort, 0 = unterwegs
var prize: Unit # Nest oder Goldener, um den gekämpft wird
var pace_now := 1.0
var kp := Vector2.ZERO # wo der Kessel steht
var kp_prev := Vector2.ZERO
var heading := 0.0
var squad := 0
var pack_size := 4
var next_kind := RUDEL
var hits: Array[Hit] = []
var boss: Unit
var spawn_acc := 0.0
var next_id := 1
var events: Array = []
var record_events := false
# Statistik
var hurt_by: Array[float] = [0.0, 0.0, 0.0, 0.0]
var recent_hurt: Array[float] = [0.0, 0.0, 0.0, 0.0]
var dealt: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var kills := 0
var earned := 0
var spent := 0

func _init(s: int, with_events := false) -> void:
	seed_value = s
	rng.seed = s
	record_events = with_events
	# Erste Welle gemischt, dann je eine Besonderheit in zufälliger Folge, zuletzt der Boss.
	wave_kinds = [0]
	while wave_kinds.size() < WAVES - 1:
		var mid: Array[int] = [1, 2, 3]
		while not mid.is_empty() and wave_kinds.size() < WAVES - 1:
			var j := rng.randi_range(0, mid.size() - 1)
			if mid[j] == wave_kinds[-1]: # nie zweimal dieselbe Welle hintereinander
				j = (j + 1) % mid.size()
			wave_kinds.append(mid[j])
			mid.remove_at(j)
	wave_kinds.append(4)
	wave_left = WAVE_TIME
	card_rng.seed = s * 31 + 7
	spawn_acc = 3.0
	_add_troop(SKELETT)
	_offer()

# ---------------------------------------------------------------- Käufe

func stage() -> int:
	return stage_for(essence)

static func stage_for(e: int) -> int:
	for i in range(3, 0, -1):
		if e >= STAGE_AT[i]:
			return i
	return 0

func _gap(n: int) -> float:
	return GAP_START + GAP_STEP * n

func price() -> int:
	return int(_gap(maxi(player_level - 2, 0)) * PRICE_SHARE)

func keep_bonus() -> int:
	return int(price() * KEEP_BONUS * (2.0 if has(SPAREN) else 1.0))

## Karten: "t0".."t2" Einheit +1, "l0".."l2" Einheit eine Stufe höher, "s0".."s2" Wert +1.
func available(id: String) -> bool:
	var i := int(id[1])
	match id[0]:
		"t":
			return count[i] < MAX_COUNT if count[i] > 0 else kinds() < MAX_KINDS
		"l":
			return count[i] > 0 and level[i] < MAX_LEVEL and ready(i)
	return stat[i] < MAX_STAT

func has(find: int) -> bool:
	return finds.has(find)

func kinds() -> int:
	var n := 0
	for c in count:
		n += 1 if c > 0 else 0
	return n

func _weight(id: String) -> float:
	if id[0] == "l":
		return LEVEL_WEIGHT
	if id[0] == "t" and count[int(id[1])] == 0:
		return NEW_WEIGHT / (KINDS - kinds())
	return 1.0

## Fehlende Werte für die nächste Stufe, [0, 0, 0] = bereit.
func missing(i: int) -> Array[int]:
	var m: Array[int] = [0, 0, 0]
	if level[i] < MAX_LEVEL:
		for k in 3:
			m[k] = maxi(0, NEEDS[i][level[i] - 1][k] - stat[k])
	return m

func ready(i: int) -> bool:
	return missing(i).max() == 0

func raging(i: int) -> bool:
	return level[i] >= MAX_LEVEL

static func all_cards() -> Array[String]:
	var out: Array[String] = []
	for i in KINDS:
		out.append("t%d" % i)
		out.append("l%d" % i)
	for i in 3:
		out.append("s%d" % i)
	return out

## Level-up: hält an und zieht vier verschiedene Karten.
func _offer() -> void:
	player_level += 1
	level_times.append(time)
	last_at = next_at
	next_at += _gap(player_level - 1)
	offer = []
	var pool: Array[String] = []
	for id in all_cards():
		if available(id):
			pool.append(id)
	while offer.size() < (CARDS + 1 if has(KARTE5) else CARDS) and not pool.is_empty():
		var sum := 0.0
		for id in pool:
			sum += _weight(id)
		var r := card_rng.randf() * sum
		var pick := pool.size() - 1
		for i in pool.size():
			r -= _weight(pool[i])
			if r < 0.0:
				pick = i
				break
		offer.append(pool[pick])
		pool.remove_at(pick)
	paused = not offer.is_empty()

func can_take(id: String) -> bool:
	return paused and not over and offer.has(id) and price() <= essence

func take(id: String) -> bool:
	if not can_take(id):
		return false
	essence -= price()
	spent += price()
	taken += 1
	var i := int(id[1])
	match id[0]:
		"t":
			count[i] += 1
			_add_troop(i)
		"l":
			level[i] += 1
		"s":
			stat[i] += 1
	_refresh_hp()
	paused = false
	return true

func _refresh_hp() -> void:
	for u in troops:
		var m := _troop_hp(u.kind)
		if m != u.max_hp:
			u.hp += m - u.max_hp
			u.max_hp = m

## Nichts nehmen: Die Essenz bleibt im Kessel.
func keep() -> void:
	if paused and not over:
		kept += 1
		essence += keep_bonus()
		paused = false

func _troop_hp(k: int) -> float:
	return T_HP[k] * (1.0 + LEVEL_BONUS * (level[k] - 1)) * (1.0 + 0.25 * stat[ZAEH])

func _troop_dmg(k: int) -> float:
	return T_DMG[k] * (1.0 + LEVEL_BONUS * (level[k] - 1)) * (1.0 + 0.2 * stat[KRAFT])

func _haste() -> float:
	return 1.0 + 0.15 * stat[TEMPO]

func _respawn(base: float) -> float:
	return base * (1.0 - 0.12 * stat[ZAEH]) * (0.55 if has(UNRUHE) else 1.0)

func _dps_grow() -> float:
	return 1.0 + K_GROW * (player_level - 1)

## Neuer Anführer: springt aus dem Kessel an seinen Platz.
func _add_troop(k: int) -> void:
	var u := Unit.new()
	u.id = next_id
	next_id += 1
	u.kind = k
	u.slot = count[k] - 1
	u.angle = u.slot * 2.4 + k * 0.8
	u.max_hp = _troop_hp(k)
	troops.append(u)
	_arrive(u, true)

func _arrive(u: Unit, first := false) -> void:
	u.hp = u.max_hp
	u.dead = 0.0
	u.target = null
	u.cd = 0.3
	u.home = 2.2
	u.hold = 0.0
	u.goal = _post(u)
	if u.kind == SCHLEIM:
		u.cd = 1.2 + 0.4 * u.slot
	u.vel = (u.goal - kp).normalized() * T_SPEED[u.kind]
	_fling(u, kp, u.goal, 0.9)
	if record_events:
		events.append({"e": "hero" if first else "rise", "id": u.id, "pos": u.goal, "kind": u.kind, "from": kp})

## Wirft eine Figur im Bogen von a nach b. Solange sie fliegt, nimmt sie nicht am Kampf teil.
func _fling(u: Unit, a: Vector2, b: Vector2, dur: float) -> void:
	u.from = a
	u.goal = b
	u.air = dur
	u.air_t = dur
	u.pos = a
	u.prev = a

## Revier jeder Truppe, immer bezogen auf den Kessel.
func _post(u: Unit) -> Vector2:
	match u.kind:
		SKELETT: # Vorhut: der erste geht voraus oder an den Ort, die anderen sichern die Seiten und hinten
			if u.slot == 0:
				var d := place - kp
				if d.length() < 13.0:
					return kp + d.normalized() * maxf(4.0, d.length() - 2.0)
				return kp + Vector2.from_angle(heading + 0.5 * sin(time * 0.3)) * 9.0
			return kp + Vector2.from_angle(heading + [0.0, 1.5, -1.5, PI][u.slot] + 0.3 * sin(time * 0.21 + u.slot)) * 7.5
		SCHLEIM:
			return kp + Vector2.from_angle(heading + PI + u.slot * 1.3 - 0.6) * 3.2
		GOLEM:
			return u.goal if u.hold > 0.0 else _threat_point(5.5 + 1.2 * (u.slot % 2), u.slot * 1.7)
		PILZ:
			return kp + Vector2.from_angle(heading + (0.55 if u.slot % 2 else -0.55) + rng.randf_range(-0.25, 0.25)) * (10.0 + 2.5 * (u.slot / 2))
	return kp + Vector2.from_angle(u.angle) * 4.5

## Punkt zwischen dem Kessel und dem größten Andrang.
func _threat_point(r: float, turn: float) -> Vector2:
	var sum := Vector2.ZERO
	for e in enemies:
		var d := e.pos - kp
		var l := d.length()
		if l < 18.0 and l > 0.1 and e.kind != NEST:
			sum += d / l * (18.0 - l) * (3.0 if e.kind == KOLOSS else 1.0)
	var a := sum.angle() + (turn if turn < 0.1 else (0.9 if int(turn * 10) % 2 else -0.9)) if sum.length() > 4.0 else heading + turn
	return kp + Vector2.from_angle(a) * r + Vector2.from_angle(heading) * WALK_SPEED * pace_now * 5.0

# ---------------------------------------------------------------- Ablauf

func step() -> void:
	if paused or over:
		return
	tick += 1
	time += TICK
	for u in troops:
		u.prev = u.pos
	for u in minions:
		u.prev = u.pos
	for e in enemies:
		e.prev = e.pos
	kp_prev = kp
	_walk()
	_spawning()
	_packs()
	_hits()
	_kettle()
	for u in troops:
		_troop(u)
	for u in minions:
		if not u.gone:
			_minion(u)
	if tick % 5 == 0:
		_status()
	if tick % 2 == 0:
		_grid()
	golems.clear()
	for u in troops:
		if u.kind == GOLEM and u.dead <= 0.0 and u.air <= 0.0:
			golems.append(u)
	for e in enemies:
		if not e.gone:
			_enemy(e)
	if over:
		return
	if tick % 3 == 0:
		_separate(enemies)
		_separate(minions)
	_boil()
	enemies = _living(enemies)
	minions = _living(minions)
	hp = minf(K_HP, hp + K_REGEN[stage()] * TICK)
	for i in 4:
		recent_hurt[i] *= 0.997
	if boss != null and boss.gone:
		over = true
		won = true
		return
	wave_left -= TICK
	if wave_left <= 0.0 and wave < WAVES - 1:
		wave += 1
		wave_left = WAVE_TIME
		if record_events:
			events.append({"e": "wave"})
		if wave_kinds[wave] == 4:
			boss = _spawn(BOSS, kp + Vector2.from_angle(heading) * 15.0)
	if earned >= next_at:
		_offer()

## Räumt Gefallene weg und löst ihre Verweise, sonst halten sie sich gegenseitig im Speicher.
static func _living(list: Array[Unit]) -> Array[Unit]:
	var out: Array[Unit] = []
	for u in list:
		if u.gone:
			u.target = null
			u.lead = null
		else:
			out.append(u)
	return out

## Der Kessel zieht in Schlangenlinien von Ort zu Ort, mal schneller, mal langsamer.
## Der Weg hängt nur vom Seed ab, nie von den Gegnern.
func _walk() -> void:
	if place_kind < 0:
		_next_place()
	if halt > 0.0:
		halt -= TICK
		if prize != null and prize.gone: # erledigt, gleich geht es weiter
			prize = null
			halt = minf(halt, 3.0)
		if halt <= 0.0:
			prize = null
			_next_place()
	var d := place.distance_to(kp)
	var want := 0.0
	if halt <= 0.0:
		want = (1.0 + 0.45 * sin(time * 0.13 + seed_value)) * (0.45 if boss != null else 1.0)
		if d < STOP_AT + 3.0:
			want = minf(want, 0.35 + (d - STOP_AT) * 0.2)
	pace_now = move_toward(pace_now, want, 0.6 * TICK)
	if halt <= 0.0:
		var weave := 0.95 * sin(time * 0.23 + seed_value * 1.7) * clampf((d - 7.0) / 8.0, 0.0, 1.0)
		heading = rotate_toward(heading, (place - kp).angle() + weave, 0.5 * TICK)
		if d < STOP_AT:
			_arrive_at()
	kp += Vector2.from_angle(heading) * WALK_SPEED * pace_now * TICK

func _next_place() -> void:
	if bag.is_empty():
		bag = [ORT_NEST, ORT_GOLD, ORT_FRIEDHOF, ORT_UMZINGELT]
	place_kind = bag.pop_at(rng.randi_range(0, bag.size() - 1)) if time > 1.0 else bag.pop_at(ORT_FRIEDHOF) # der erste Halt hilft dir
	if boss != null and place_kind != ORT_FRIEDHOF:
		place_kind = ORT_UMZINGELT
	# Neue Richtung: deutlich anders als bisher, aber nie genau zurück
	place = kp + Vector2.from_angle(heading + rng.randf_range(0.35, 1.7) * (1.0 if rng.randf() < 0.5 else -1.0)) * rng.randf_range(20.0, 30.0)
	match place_kind:
		ORT_NEST:
			prize = _spawn(NEST, place)
			prize.cd = 8.0
			_guards(4)
		ORT_GOLD:
			var p := _guards(5 + int(_tier()))
			p.kind = LAGER
			var c := _spawn(SCHLAEGER, place, p)
			c.off = Vector2(1.2, 0.0)
			c.chest = true
			c.max_hp *= 7.0
			c.hp = c.max_hp
			prize = c
			if record_events:
				events.append({"e": "camp", "pos": place})
		ORT_FRIEDHOF:
			var g := Grave.new()
			g.id = next_id
			next_id += 1
			g.pos = place
			graves.append(g)

func _guards(n: int) -> Pack:
	var p := _new_pack(place, rng.randi_range(0, 2))
	p.patience = 14.0
	for i in n:
		var e := _spawn(WERFER if i % 4 == 3 else SCHLAEGER, place, p)
		e.off = Vector2.from_angle(i * TAU / n) * 2.8
		e.pos = place + e.off
		e.prev = e.pos
	return p

func _arrive_at() -> void:
	halt = O_STAY[place_kind]
	if prize != null and prize.gone:
		prize = null
		halt = 3.0
	if record_events:
		events.append({"e": "place", "kind": place_kind})
	match place_kind:
		ORT_FRIEDHOF: # Der Kessel weckt die Toten, dafür kommen von zwei Seiten Gegner
			for g in graves:
				if g.wake <= 0.0 and g.pos == place:
					g.wake = time
					if record_events:
						events.append({"e": "grave", "pos": g.pos})
					for i in 5 + 2 * stage():
						_raise(g.pos + Vector2.from_angle(i * 2.4) * 0.75 * sqrt(i + 0.5), SCHLAEGER, SRC_KESSEL, i * 0.12)
			_from_sides(2)
		ORT_UMZINGELT:
			_from_sides(4)

## Kleine Trupps, gleichmäßig rings um den Kessel
func _from_sides(sides: int) -> void:
	var a := rng.randf() * TAU
	for i in sides:
		if enemies.size() + 4 > MAX_ENEMIES:
			return
		var p := _new_pack(kp + Vector2.from_angle(a + i * TAU / sides) * 14.0, i % 3)
		p.patience = 2.0 + i * 3.0
		for j in 3 + int(_tier() * 0.4):
			_spawn(SCHLAEGER if j % 4 != 3 else WERFER, p.pos, p)

## Härte der Welle, 0 am Anfang bis 5 beim Boss.
func _tier() -> float:
	return wave * 5.0 / (WAVES - 1)

func _spawning() -> void:
	var k := wave_kinds[wave]
	var progress := 1.0 - maxf(wave_left, 0.0) / WAVE_TIME
	var rate := (0.8 + 0.16 * _tier()) * W_RATE[k] * (0.7 + 0.6 * progress) * SPAWN_MUL
	rate *= clampf(0.62 + 0.38 * time / 330.0, 0.0, 1.0) # sanfter Einstieg in den ersten drei Wellen
	if k == 4 and wave_left < 0.0: # Boss lebt noch: Es wird immer enger.
		rate *= 1.0 - wave_left / 60.0
	spawn_acc += rate * TICK
	if spawn_acc >= pack_size: # Gegner kommen in Begegnungen, nicht einzeln
		if enemies.size() + pack_size > MAX_ENEMIES:
			spawn_acc = pack_size
			return
		spawn_acc -= pack_size
		_encounter(k)
		pack_size = rng.randi_range(3, 5) + int(_tier() * 0.6) + (2 if k == 1 else 0)
		if next_kind == HINTERHALT:
			pack_size += 4

func _encounter(w: int) -> void:
	var mix: Array = W_MIX[w]
	var kind := next_kind
	next_kind = [RUDEL, RUDEL, KOLONNE, KOLONNE, HINTERHALT, LAGER][rng.randi_range(0, 5)] if time > 60.0 else RUDEL
	var p := _new_pack(_spot(), rng.randi_range(0, 2))
	p.kind = kind
	match kind:
		KOLONNE: # zieht in langer Reihe quer über den Weg
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var ahead := Vector2.from_angle(heading)
			p.pos = kp + ahead * 13.0 + ahead.orthogonal() * side * 14.0
			p.goal = p.pos - ahead.orthogonal() * side * 34.0
			p.patience = rng.randf_range(9.0, 18.0)
		HINTERHALT: # bricht rings um den Kessel aus dem Boden
			p.pos = kp + Vector2.from_angle(heading) * 2.5
			p.goal = p.pos
			p.patience = 2.0
			p.style = rng.randi_range(0, 1)
		LAGER: # sitzt um ein Feuer, bis jemand zu nahe kommt
			p.goal = p.pos
			p.patience = 40.0
	p.start = p.pos
	for i in pack_size:
		var r := rng.randf()
		var what := SCHLAEGER if r < mix[0] else (WERFER if r < mix[0] + mix[1] else KOLOSS)
		if what == KOLOSS and rng.randf() > time / 400.0: # am Anfang nur wenige Kolosse
			what = SCHLAEGER
		var e := _spawn(what, p.pos, p)
		match kind:
			KOLONNE:
				e.off = (p.pos - p.goal).normalized() * i * 1.25
			HINTERHALT:
				e.off = Vector2.from_angle(i * TAU / pack_size) * 9.5
				e.emerge = 1.6
			LAGER:
				e.off = Vector2.from_angle(i * TAU / pack_size) * (1.7 + 0.1 * pack_size)
		if kind != RUDEL:
			e.pos = p.pos + e.off
			e.prev = e.pos
	if record_events:
		if kind == HINTERHALT:
			events.append({"e": "ambush"})
		elif kind == LAGER:
			events.append({"e": "camp", "pos": p.pos})

## Wo etwas Neues auftaucht: die Hälfte voraus, der Rest irgendwo ringsum.
func _spot() -> Vector2:
	return kp + Vector2.from_angle(heading + rng.randf_range(-1.2, 1.2) + (0.0 if rng.randf() < 0.5 else rng.randf_range(1.2, TAU - 1.2))) * rng.randf_range(14.0, 24.0)

func _new_pack(at: Vector2, style: int) -> Pack:
	var p := Pack.new()
	p.pos = at
	p.start = at
	p.goal = at
	p.style = style
	p.spin = 1.0 if rng.randf() < 0.5 else -1.0
	p.patience = rng.randf_range(2.0, 12.0)
	packs.append(p)
	return p

func _packs() -> void:
	for p in packs:
		if p.attack:
			continue
		var d := p.pos.distance_to(kp)
		p.pos = p.pos.move_toward(p.goal, (1.35 if p.kind == KOLONNE else 0.95) * TICK)
		if p.kind != LAGER and p.kind != HINTERHALT and p.pos.distance_squared_to(p.goal) < 0.3:
			p.goal = p.start + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2.0, 6.0)
		if d < 16.0:
			p.patience -= TICK
		if p.patience <= 0.0 or (d < 6.5 and p.kind != HINTERHALT) or p.lost * 2 > p.size:
			p.attack = true
			if record_events and p.n > 0:
				events.append({"e": "alarm", "pos": p.pos})
	if tick % 20 == 0:
		packs = packs.filter(func(p: Pack) -> bool: return p.n > 0)
		graves = graves.filter(func(g: Grave) -> bool: return g.pos.distance_squared_to(kp) < 2500.0)
		for e in enemies: # Was weit zurückliegt, bleibt zurück
			if e.kind != BOSS and e != prize and e.pos.distance_squared_to(kp) > 44.0 * 44.0:
				e.gone = true
				if e.pack != null:
					e.pack.n -= 1

func _spawn(k: int, at: Vector2, p: Pack = null) -> Unit:
	var e := Unit.new()
	e.id = next_id
	next_id += 1
	e.kind = k
	e.angle = rng.randf() * TAU
	if p != null:
		e.pack = p
		p.n += 1
		p.size += 1
		e.off = Vector2.from_angle(p.size * 2.4) * 0.95 * sqrt(p.size - 1.0)
	e.pos = at + e.off
	e.prev = e.pos
	e.emerge = 1.0 + rng.randf() * 0.5
	e.max_hp = difficulty * (BOSS_HP if k == BOSS else E_HP[k] * (1.0 + HP_A * _tier() + HP_B * _tier() * _tier()))
	e.hp = e.max_hp
	e.cd = rng.randf() * 0.5
	enemies.append(e)
	if record_events:
		events.append({"e": "emerge", "pos": e.pos, "kind": k})
	return e

func _nearest(p: Vector2, r: float) -> Unit:
	var best: Unit = null
	var bd := r * r
	for e in enemies:
		if e.gone or e.emerge > 0.0:
			continue
		var d := p.distance_squared_to(e.pos)
		if d < bd:
			bd = d
			best = e
	return best

func _crowd(p: Vector2, r: float) -> int:
	var n := 0
	for e in enemies:
		if not e.gone and e.pos.distance_squared_to(p) < r * r:
			n += 1
	return n

## Gegner mit den meisten Nachbarn, höchstens r vom Punkt entfernt.
func _densest(p: Vector2, r: float, not_this: Unit = null) -> Unit:
	var best: Unit = null
	var bs := 0.0
	var step_by := maxi(1, enemies.size() / 9)
	for i in range(tick % step_by, enemies.size(), step_by):
		var e := enemies[i]
		if e.gone or e == not_this or e.emerge > 0.0:
			continue
		var d := e.pos.distance_to(p)
		if d < r:
			var s := _crowd(e.pos, 2.8) + (1.0 - d / r)
			if s > bs:
				bs = s
				best = e
	return best if best != null else _nearest(p, r)

# ---------------------------------------------------------------- Kessel und Diener

## Der Kessel kämpft nicht selbst, er spuckt laufend Diener aus. Die Stufe bestimmt, wie viele.
func _kettle() -> void:
	kettle_cd -= TICK
	if kettle_cd > 0.0:
		return
	kettle_cd = M_EVERY
	squad += 1
	_spit(M_BURST[stage()])

func _spit(n: int) -> void:
	# Abwechselnd: ein Schwall stürmt los, der nächste schließt sich einem Anführer an.
	var lead: Unit = null
	if squad % 2 == 0:
		var c: Array[Unit] = []
		for u in troops:
			if u.kind in [SKELETT, GOLEM, FEUER] and u.dead <= 0.0:
				c.append(u)
		if not c.is_empty():
			lead = c[(squad / 2) % c.size()]
	var tg: Unit = null
	if lead == null:
		if halt > 0.0 and prize != null and not prize.gone and squad % 4 == 1:
			tg = prize
		else:
			tg = _densest(kp, 17.0) if squad % 4 == 1 else _nearest(kp, 17.0)
	var dir := heading + squad * 2.4
	if lead != null:
		dir = (lead.pos - kp).angle()
	elif tg != null:
		dir = (tg.pos - kp).angle()
	for i in n:
		if minions.size() >= MAX_MINIONS:
			return
		var u := _new_minion(BLUBB, SRC_KESSEL)
		u.ttl = M_LIFE * (1.6 if has(LOEFFEL) else 1.0) * rng.randf_range(0.85, 1.15)
		u.lead = lead
		u.target = tg
		u.slot = i
		var spread := (i - (n - 1) * 0.5) * 0.28
		_fling(u, kp, kp + Vector2.from_angle(dir + spread) * rng.randf_range(3.2, 5.0), 0.55 + 0.07 * i)
	if record_events:
		events.append({"e": "spit", "n": n})

func _new_minion(k: int, src: int) -> Unit:
	var u := Unit.new()
	u.id = next_id
	next_id += 1
	u.kind = k
	u.src = src
	u.angle = rng.randf() * TAU
	u.max_hp = M_HP * _dps_grow() * (1.8 if k == DIENER else 1.0)
	u.hp = u.max_hp
	minions.append(u)
	return u

## Ein Besiegter steht als Diener wieder auf.
func _raise(at: Vector2, look: int, src: int, wait := 0.0) -> void:
	var have := 0
	for u in minions:
		have += 1 if u.kind == DIENER else 0
	if have >= MAX_RAISED:
		return
	var u := _new_minion(DIENER, src)
	u.look = look
	u.pos = at
	u.prev = at
	u.goal = at
	u.ttl = 13.0
	u.emerge = 0.9 + wait
	if record_events:
		events.append({"e": "raise", "pos": at})

func _minion(u: Unit) -> void:
	if u.air > 0.0:
		_glide(u)
		return
	u.ttl -= TICK
	if u.ttl <= 0.0:
		_pop(u)
		return
	if u.emerge > 0.0:
		u.emerge -= TICK
		return
	u.cd -= TICK
	var sp := T_SPEED[u.kind] * (1.0 + 0.5 * (_haste() - 1.0))
	var leading := u.lead != null and u.lead.dead <= 0.0
	if (tick + u.id) % 6 == 0 or u.target == null or u.target.gone:
		if leading: # Gefolge bleibt bei seinem Anführer und beißt nur, was nahe kommt
			u.target = _nearest(u.lead.pos, 4.2)
		elif u.kind == DIENER: # Auferstandene kämpfen erst dort, wo sie aufstehen, dann ziehen sie mit
			u.target = _nearest(u.pos, 6.0)
		elif u.target == null or u.target.gone:
			u.target = _nearest(u.pos, 9.0)
	var tg := u.target
	if tg != null and not tg.gone:
		var reach := E_SIZE[tg.kind] + 0.65
		var to := tg.pos - u.pos
		if to.length_squared() > reach * reach:
			# Schwärme laufen in Schlangenlinien und von der Seite an
			var weave := sin(time * 2.2 + u.angle) * (0.75 if to.length() > 3.0 else 0.2)
			_go(u, u.pos + to.rotated(weave), sp)
		elif u.cd <= 0.0:
			u.cd = 0.8
			var d := M_DMG * _dps_grow() * (1.8 if u.kind == DIENER else 1.0)
			if record_events:
				events.append({"e": "swing", "id": u.id})
			if has(GLUT):
				_ignite(tg, d * 0.4)
			_hurt(tg, d, u.src)
		return
	if leading: # Ring um den Anführer
		var a := u.slot * 2.4 + time * 0.5
		_go(u, u.lead.pos + Vector2.from_angle(a) * (1.5 + 0.12 * u.slot), sp)
	elif u.kind == DIENER:
		_go(u, kp + Vector2.from_angle(u.angle + time * 0.2) * 7.5, sp * 0.8)
	else:
		# Nichts zu tun: ausschwärmen und vorauslaufen statt hinterher
		var a := heading + sin(u.angle * 3.0 + time * 0.35) * 1.5
		_go(u, kp + Vector2.from_angle(a) * (7.0 + 3.0 * sin(u.angle * 5.0)), sp)

func _pop(u: Unit) -> void:
	u.gone = true
	if record_events:
		events.append({"e": "pop", "pos": u.pos, "kind": u.kind})

func _glide(u: Unit) -> void:
	u.air -= TICK
	u.pos = u.from.lerp(u.goal, clampf(1.0 - u.air / u.air_t, 0.0, 1.0))

## Bewegen, um den Kessel herum statt hindurch.
func _go(u: Unit, to: Vector2, speed: float) -> void:
	u.pos = u.pos.move_toward(to, speed * TICK)
	var d := u.pos - kp
	var l := d.length()
	if l < KETTLE_R + 0.2 and l > 0.01:
		u.pos = kp + (d / l * (KETTLE_R + 0.2)).rotated(0.08)

# ---------------------------------------------------------------- Treffer

## Geschosse treffen immer ihr Ziel, nichts geht ins Leere.
func _shoot(from: Vector2, target: Unit, dmg: float, src: int, delay: float, radius := 0.0) -> void:
	var h := Hit.new()
	h.t = delay
	h.target = target
	h.dmg = dmg
	h.src = src
	h.radius = radius
	h.pos = target.pos
	hits.append(h)
	if record_events:
		events.append({"e": "shot", "from": from, "id": target.id, "to": target.pos, "src": src, "t": delay})

func _hits() -> void:
	if hits.is_empty():
		return
	var now := hits
	hits = []
	for h in now:
		h.t -= TICK
		if h.t > 0.0001:
			hits.append(h)
			continue
		if h.radius > 0.0:
			_blast(h.target.pos, h.radius, h.dmg, h.src, h.echo)
		elif not h.target.gone:
			if h.src == SRC_IRRLICHT and h.target.burn_t > 0.0:
				_spread_fire(h.target) # Blitz trägt Feuer weiter
			_hurt(h.target, h.dmg, h.src)

func _hurt(e: Unit, dmg: float, src: int) -> void:
	if e.gone:
		return
	if e.kind == BOSS and src == SRC_KESSEL:
		dmg *= BOSS_VS_KETTLE
	if src == SRC_KRAEHEN and e.poison_t > 0.0: # Krähen picken Vergiftete härter
		dmg *= 1.5
	dealt[src] += minf(dmg, e.hp)
	e.hp -= dmg
	if record_events:
		events.append({"e": "hurt", "id": e.id, "src": src})
	if e.hp <= 0.0:
		e.gone = true
		kills += 1
		var gain := E_ESS[e.kind] + (1 if src == SRC_SCHLEIM else 0)
		if has(ZAEHLER) and kills % 10 == 0:
			gain *= 5
		essence += gain
		earned += gain
		if e.pack != null:
			e.pack.n -= 1
			e.pack.lost += 1
		if record_events:
			events.append({"e": "die", "id": e.id, "pos": e.pos, "kind": e.kind, "gain": gain})
		_on_death(e, src)

## Was ein Tod auslöst: Kiste, Feuer, Gift, neue Diener.
func _on_death(e: Unit, src: int) -> void:
	if e.chest:
		_open_chest(e.pos)
	if e.kind == WERFER and has(SEELEN):
		hp = minf(K_HP, hp + 8.0)
	if e.burn_t > 0.0:
		if raging(FEUER) and count[FEUER] > 0:
			_blast(e.pos, 2.2, e.burn * 2.5, SRC_FEUER)
			for o in enemies:
				if not o.gone and o.pos.distance_squared_to(e.pos) < 4.8:
					_ignite(o, e.burn)
		_trigger_slimes(e.pos, 2.2) # Feuer zündet Bombenschleime
	if e.poison_t > 0.0 and count[PILZ] > 0 and raging(PILZ):
		var n := 0
		for o in enemies:
			if not o.gone and o.pos.distance_squared_to(e.pos) < 12.0:
				_poison(o, e.poison)
				n += 1
				if n >= 3:
					break
	if src == SRC_KRAEHEN: # Krähen scheuchen die Irrlichter auf
		for u in troops:
			if u.kind == IRRLICHT:
				u.cd = minf(u.cd, 0.1)
	if src == SRC_GEIST:
		for u in troops: # gestohlene Seelen heilen den Golem
			if u.kind == GOLEM and u.dead <= 0.0:
				u.hp = minf(u.max_hp, u.hp + u.max_hp * 0.12)
	if e.kind == NEST: # Aus einem zerstörten Nest kriecht gleich ein ganzer Trupp
		for i in 3:
			_raise(e.pos + Vector2.from_angle(i * 2.1), SCHLAEGER, SRC_KESSEL, i * 0.15)
	elif e.kind != BOSS:
		var chance := RAISE_CHANCE
		if src == SRC_GEIST:
			chance = 1.0 if raging(GEIST) else 0.5
		if rng.randf() < chance:
			_raise(e.pos, e.kind, SRC_GEIST if src == SRC_GEIST else SRC_KESSEL)

func _ignite(e: Unit, dps: float) -> void:
	e.burn = maxf(e.burn, dps) if e.burn_t > 0.0 else dps
	e.burn_t = 4.0

func _poison(e: Unit, dps: float) -> void:
	e.poison = maxf(e.poison, dps) if e.poison_t > 0.0 else dps
	e.poison_t = 5.0

func _spread_fire(e: Unit) -> void:
	var n := 0
	for o in enemies:
		if not o.gone and o.burn_t <= 0.0 and o.pos.distance_squared_to(e.pos) < 9.0:
			_ignite(o, e.burn)
			n += 1
			if n >= 2:
				return

func _trigger_slimes(p: Vector2, r: float) -> void:
	for o in troops:
		if o.kind == SCHLEIM and o.dead <= 0.0 and o.pos.distance_squared_to(p) < r * r:
			_burst(o)

## Brennen, Gift, Bremse und Feuerspuren, alle halbe Sekunde.
func _status() -> void:
	var dt := TICK * 5.0
	var fire := _troop_dmg(FEUER)
	for f in flames:
		f.ttl -= dt
	flames = flames.filter(func(f: Flame) -> bool: return f.ttl > 0.0)
	for e in enemies:
		if e.gone:
			continue
		e.slow_t -= dt
		if e.burn_t < 3.0:
			for f in flames:
				if f.pos.distance_squared_to(e.pos) < 1.7:
					_ignite(e, fire)
					break
		if has(DAMPF) and e.pos.distance_squared_to(kp) < 14.0:
			_poison(e, 5.0 * _dps_grow())
		if e.burn_t > 0.0:
			_hurt(e, e.burn * dt, SRC_FEUER if count[FEUER] > 0 else SRC_FUND)
			e.burn_t -= dt
		if e.poison_t > 0.0 and not e.gone:
			_hurt(e, e.poison * dt, SRC_PILZ if count[PILZ] > 0 else SRC_FUND)
			e.poison_t -= dt

## Fundstück "Überkochen"
func _boil() -> void:
	boil_cd -= TICK
	var s := stage()
	if s > top_stage and has(UEBERKOCHEN) and boil_cd <= 0.0:
		boil_cd = 12.0
		_blast(kp, 7.5, M_DMG * _dps_grow() * 6.0, SRC_FUND)
		_spit(8)
	top_stage = s

func _open_chest(p: Vector2) -> void:
	chests += 1
	var r := card_rng.randf()
	var rare := 0
	while rare < 3 and r >= RARITY_CHANCE[rare]:
		r -= RARITY_CHANCE[rare]
		rare += 1
	var text: Array[String] = []
	var up := rare == 3 or (rare == 2 and card_rng.randf() < 0.5)
	var find := rare == 3 or (rare == 2 and not up) or (rare == 1 and card_rng.randf() < 0.5)
	if up:
		var c: Array[int] = []
		for i in KINDS:
			if count[i] > 0 and level[i] < MAX_LEVEL:
				c.append(i)
		if c.is_empty():
			find = true
		else:
			var i := c[card_rng.randi_range(0, c.size() - 1)]
			level[i] += 1
			_refresh_hp()
			text.append("%s: Gratis-Stufe %d%s" % [T_NAMES[i], level[i], ", rastet aus!" if raging(i) else ""])
	if find and finds.size() < FINDS.size():
		var c: Array[int] = []
		for i in FINDS.size():
			if not finds.has(i):
				c.append(i)
		var f := c[card_rng.randi_range(0, c.size() - 1)]
		finds.append(f)
		text.append("%s: %s" % FINDS[f])
	if text.is_empty():
		var gain := int((25.0 + price() * 0.6) * (1.0 + rare))
		essence += gain
		text.append("+%d Essenz" % gain)
	if record_events:
		events.append({"e": "chest", "pos": p, "rare": rare, "text": "\n".join(text)})

func _blast(p: Vector2, r: float, dmg: float, src: int, echo := false) -> void:
	if has(NACHBEBEN) and not echo:
		var h := Hit.new()
		h.t = 0.8
		h.target = Unit.new()
		h.target.pos = p
		h.radius = r
		h.dmg = dmg * 0.5
		h.src = src
		h.echo = true
		hits.append(h)
	if record_events:
		events.append({"e": "blast", "pos": p, "r": r, "src": src})
	for e in enemies:
		if not e.gone and p.distance_squared_to(e.pos) <= r * r:
			_hurt(e, dmg, src)


# ---------------------------------------------------------------- Truppen: jede mit eigener Rolle

func _troop(u: Unit) -> void:
	if u.dead > 0.0:
		u.dead -= TICK
		if u.dead <= 0.0:
			_arrive(u)
		return
	if u.air > 0.0:
		_glide(u)
		if u.air <= 0.0 and u.kind == SCHLEIM and u.hold > 0.0:
			_burst(u) # Sprung zu Ende
		return
	u.cd -= TICK
	match u.kind:
		SKELETT:
			_guard(u)
		SCHLEIM:
			_leaper(u)
		IRRLICHT:
			_wisp(u)
		GOLEM:
			_wall(u)
		KRAEHEN:
			_crows(u)
		GEIST:
			_ghost(u)
		PILZ:
			_mushroom(u)
		FEUER:
			_runner(u)

func _swinging(u: Unit) -> void:
	if record_events:
		events.append({"e": "swing", "id": u.id})

## Skelett, die Wache: verteidigt den Umkreis seines Postens und kehrt immer dorthin zurück.
func _guard(u: Unit) -> void:
	var post := _post(u)
	if u.target == null or u.target.gone or (tick + u.id) % 5 == 0:
		u.target = _nearest(post, 5.0)
	var tg := u.target
	if tg == null:
		_go(u, post, T_SPEED[SKELETT] * (0.6 if u.pos.distance_to(post) < 3.0 else 1.0))
		return
	var reach := E_SIZE[tg.kind] + 0.9
	if u.pos.distance_squared_to(tg.pos) > reach * reach:
		_go(u, tg.pos, T_SPEED[SKELETT] * _haste())
	elif u.cd <= 0.0:
		u.cd = 0.8 / _haste()
		_swinging(u)
		var n := 0
		for e in enemies: # Hieb trifft bis zu drei Gegner vor ihm
			if not e.gone and e.pos.distance_squared_to(u.pos) < (reach + 0.4) * (reach + 0.4):
				_hurt(e, _troop_dmg(SKELETT), SRC_SKELETT)
				n += 1
				if n >= 3:
					break

## Bombenschleim: wartet am Kessel und springt dann mitten in die dichteste Gruppe.
func _leaper(u: Unit) -> void:
	_go(u, _post(u), T_SPEED[SCHLEIM])
	u.hold = 0.0
	if u.cd <= 0.0:
		var t := _densest(kp, 14.0)
		if t == null:
			u.cd = 0.5
			return
		u.hold = 1.0
		_fling(u, u.pos, t.pos, 0.85)
		if record_events:
			events.append({"e": "leap", "to": t.pos})

## Irrlicht: zieht weite Schleifen und fängt ab, was dem Kessel am nächsten ist.
func _wisp(u: Unit) -> void:
	u.angle += T_SPEED[IRRLICHT] * _haste() * TICK * 0.4
	var r := 5.5 + 2.2 * sin(u.angle * 1.7 + u.slot)
	u.pos = u.pos.move_toward(kp + Vector2.from_angle(u.angle) * r, 6.0 * TICK)
	if u.cd > 0.0:
		return
	var t: Unit = null
	var bd := INF
	for e in enemies:
		if not e.gone and e.emerge <= 0.0 and e.pos.distance_squared_to(u.pos) < 100.0:
			var d := e.pos.distance_squared_to(kp)
			if d < bd:
				bd = d
				t = e
	if t == null:
		return
	u.cd = 1.1 / _haste()
	var d := _troop_dmg(IRRLICHT)
	_shoot(u.pos, t, d, SRC_IRRLICHT, 0.2)
	var n := 0
	for e in enemies: # Blitz springt weiter, ausgerastet auf viele
		if e != t and not e.gone and e.pos.distance_squared_to(t.pos) < 16.0:
			_shoot(t.pos, e, d * 0.6, SRC_IRRLICHT, 0.3)
			n += 1
			if n >= (5 if raging(IRRLICHT) else 1):
				break

## Golem, die Mauer: stellt sich zwischen Kessel und Andrang, pflanzt sich auf und bleibt stehen.
func _wall(u: Unit) -> void:
	u.hold -= TICK
	if u.hold <= 0.0 or u.goal.distance_squared_to(kp) > 80.0:
		u.hold = 0.0
		u.goal = _post(u)
		u.hold = 11.0
	if u.pos.distance_squared_to(u.goal) > 0.2:
		_go(u, u.goal, T_SPEED[GOLEM] * _haste())
	if u.cd > 0.0:
		return
	var any := false
	for e in enemies:
		if not e.gone and e.emerge <= 0.0 and e.pos.distance_squared_to(u.pos) < 6.8:
			if not any:
				any = true
				u.cd = 1.4 / _haste()
				_swinging(u)
				if record_events:
					events.append({"e": "slam", "pos": u.pos})
			_hurt(e, _troop_dmg(GOLEM), SRC_GOLEM)

## Fliegende lenken wie Vögel: Sie schießen über ihr Ziel hinaus und kommen im Bogen zurück.
func _steer(u: Unit, to: Vector2, speed: float, turn_rate: float) -> void:
	var want := (to - u.pos).angle()
	var a := rotate_toward(u.vel.angle(), want, turn_rate * TICK)
	u.vel = Vector2.from_angle(a) * speed
	u.pos += u.vel * TICK

## Krähen, die Jäger: fliegen weit hinaus auf Werfer, Goldene und Nester.
func _crows(u: Unit) -> void:
	if u.target == null or u.target.gone or (tick + u.id) % 25 == 0:
		var best: Unit = null
		var bd := INF
		for e in enemies:
			if e.gone or e.emerge > 0.0:
				continue
			var d := e.pos.distance_squared_to(kp)
			if d > 440.0:
				continue
			d = e.pos.distance_squared_to(u.pos) * (0.12 if e.kind == WERFER or e.chest else 1.0) + (u.id * 37 + e.id) % 23
			if d < bd:
				bd = d
				best = e
		u.target = best
	var speed := T_SPEED[KRAEHEN] * (1.0 + 0.4 * (_haste() - 1.0))
	if u.target == null:
		_steer(u, kp + Vector2.from_angle(time * 0.5 + u.slot * 2.0) * 10.0, speed * 0.7, 2.0)
		return
	_steer(u, u.target.pos, speed, 2.6)
	if u.cd <= 0.0 and u.pos.distance_squared_to(u.target.pos) < 2.6:
		u.cd = 0.3 / _haste()
		var tg := u.target
		_swinging(u)
		_hurt(tg, _troop_dmg(KRAEHEN), SRC_KRAEHEN)
		if raging(KRAEHEN):
			steal += 0.12
			if steal >= 1.0:
				steal -= 1.0
				essence += 1
				if record_events:
					events.append({"e": "steal", "pos": tg.pos})

## Geist: gleitet in langen Bögen durch die Gruppen. Wer dabei stirbt, steht oft für dich wieder auf.
func _ghost(u: Unit) -> void:
	if u.target == null or u.target.gone or u.pos.distance_squared_to(u.target.pos) < 1.2:
		u.target = _densest(kp, 17.0, u.target)
	var to := u.target.pos if u.target != null else kp + Vector2.from_angle(time * 0.3 + u.slot * 2.0) * 7.0
	_steer(u, to, T_SPEED[GEIST] * (1.0 + 0.5 * (_haste() - 1.0)), 1.5)
	if u.cd <= 0.0:
		u.cd = 0.4 / _haste()
		var d := _troop_dmg(GEIST)
		for e in enemies:
			if not e.gone and e.emerge <= 0.0 and e.pos.distance_squared_to(u.pos) < 3.2:
				e.slow_t = 2.0
				_hurt(e, d, SRC_GEIST)

## Pilz: steht fest, sein Feld wächst. Unterwegs wächst er weiter vorn neu, sobald der Kessel vorbei ist.
func _mushroom(u: Unit) -> void:
	u.home = minf(5.2, u.home + 0.16 * TICK)
	if u.pos.distance_squared_to(kp) > 484.0 or u.pos.distance_squared_to(kp) > 169.0 and (u.pos - kp).dot(Vector2.from_angle(heading)) < 0.0:
		_pop(u)
		u.gone = false
		u.dead = 0.5
		return
	if u.cd <= 0.0:
		u.cd = 0.5
		var d := _troop_dmg(PILZ) * (0.7 + 0.3 * _haste())
		for e in enemies:
			if not e.gone and e.pos.distance_squared_to(u.pos) < u.home * u.home:
				_poison(e, d)

## Feuerteufel: rennt Kreise um eine Gruppe und lässt eine brennende Spur liegen.
func _runner(u: Unit) -> void:
	u.hold -= TICK
	if u.hold <= 0.0 or u.target == null or u.target.gone:
		if u.hold <= 0.0 or u.target == null:
			u.hold = 5.0
		u.target = _densest(kp, 12.0)
	var center := u.target.pos if u.target != null else kp
	var r := 2.0 if u.target != null else 5.5
	var d := u.pos - center
	var a := d.angle() + 0.6
	_go(u, center + Vector2.from_angle(a) * r, T_SPEED[FEUER] * _haste())
	if u.cd <= 0.0:
		u.cd = 0.35 / _haste()
		var f := Flame.new()
		f.pos = u.pos
		f.ttl = 6.0
		f.id = next_id
		next_id += 1
		flames.append(f)

func _burst(u: Unit) -> void:
	u.dead = _respawn(4.0) / _haste()
	u.air = 0.0
	for o in troops: # Schleimpfützen düngen Pilze
		if o.kind == PILZ and o.dead <= 0.0 and o.pos.distance_squared_to(u.pos) < 16.0:
			o.home = minf(5.2, o.home + 0.4)
	var d := _troop_dmg(SCHLEIM)
	_blast(u.pos, 2.8, d, SRC_SCHLEIM)
	if raging(SCHLEIM): # drei Mini-Schleime fliegen zu weiteren Gegnern
		var n := 0
		for e in enemies:
			if not e.gone and e.pos.distance_squared_to(u.pos) < 64.0 and e.pos.distance_squared_to(u.pos) > 2.0:
				_shoot(u.pos, e, d * 0.6, SRC_SCHLEIM, 0.6, 1.8)
				n += 1
				if n >= 3:
					break

func _hurt_friend(u: Unit, dmg: float) -> void:
	if u.dead > 0.0 or u.gone:
		return
	u.hp -= dmg
	if u.hp > 0.0:
		return
	if u.kind == BLUBB or u.kind == DIENER:
		_pop(u)
		return
	match u.kind:
		SCHLEIM:
			_burst(u)
			return
		PILZ, FEUER:
			u.dead = _respawn(6.0)
			if u.kind == FEUER:
				_trigger_slimes(u.pos, 2.4)
			return
		GOLEM:
			u.dead = _respawn(10.0) if not raging(GOLEM) else 3.0
			_blast(u.pos, 2.8, _troop_dmg(GOLEM) * 2.0, SRC_GOLEM)
			if raging(GOLEM): # drei Brocken fliegen los
				var n := 0
				for e in enemies:
					if not e.gone and e.pos.distance_squared_to(u.pos) < 90.0:
						_shoot(u.pos, e, _troop_dmg(GOLEM) * 1.5, SRC_GOLEM, 0.6, 2.2)
						n += 1
						if n >= 3:
							break
			for o in troops: # das Beben weckt zerfallene Skelette
				if o.kind == SKELETT and o.dead > 0.2:
					o.dead = 0.2
			return
	# Skelett zerfällt: Knochen treffen Gegner und lösen Bombenschleime aus.
	var rage := raging(SKELETT)
	u.dead = 1.5 if rage else _respawn(6.0)
	var r := 3.6 if rage else 2.4
	_blast(u.pos, r, _troop_dmg(SKELETT) * (2.0 if rage else 1.2), SRC_SKELETT)
	_trigger_slimes(u.pos, r)

# ---------------------------------------------------------------- Gegner

static func _cell(p: Vector2) -> int:
	return (int(floorf(p.x * 0.4)) + 4096) * 8192 + int(floorf(p.y * 0.4)) + 4096

## Bodentruppen nach Feldern sortiert, damit Gegner nicht jede einzelne prüfen müssen.
func _grid() -> void:
	ground.clear()
	for list: Array[Unit] in [troops, minions]:
		for u in list:
			if u.dead <= 0.0 and u.air <= 0.0 and not u.gone and not FLYING[u.kind]:
				var c := _cell(u.pos)
				if ground.has(c):
					ground[c].append(u)
				else:
					ground[c] = [u]

func _friend_near(p: Vector2, r: float) -> Unit:
	var best: Unit = null
	var bd := r * r
	var c := _cell(p)
	for dx in [-8192, 0, 8192]:
		for dy in [-1, 0, 1]:
			var l: Variant = ground.get(c + dx + dy)
			if l == null:
				continue
			for u: Unit in l:
				var d := u.pos.distance_squared_to(p)
				if d < bd and u.dead <= 0.0 and not u.gone:
					bd = d
					best = u
	return best

func _enemy(e: Unit) -> void:
	if e.emerge > 0.0:
		e.emerge -= TICK
		return
	var k := e.kind
	var slow := e.slow_t > 0.0
	e.cd -= TICK * (0.65 if slow else 1.0)
	if k == NEST:
		if e.cd <= 0.0:
			e.cd = 6.5
			if enemies.size() < MAX_ENEMIES:
				if e.pack == null or e.pack.n <= 1 or e.pack.attack: # neue Brut sammelt sich ums Nest
					e.pack = _new_pack(e.pos, rng.randi_range(0, 2))
					e.pack.n = 1
				var b := _spawn(SCHLAEGER if rng.randf() < 0.8 else WERFER, e.pos, e.pack)
				b.pos = e.pos + Vector2.from_angle(rng.randf() * TAU) * 1.5
				b.prev = b.pos
		return
	var sp := E_SPEED[k] * TICK * ((0.8 if k == BOSS else 0.5) if slow else 1.0)
	var to_k := kp - e.pos
	var dist := to_k.length()
	var reach := E_REACH[k] + 0.7
	if k != WERFER:
		if (tick + e.id) % 4 == 0 or (e.target != null and (e.target.dead > 0.0 or e.target.gone)):
			e.target = _friend_near(e.pos, reach + (1.6 if k != BOSS else 0.5))
		if e.target != null: # Truppen und Diener halten den Gegner auf
			var d2 := e.target.pos.distance_squared_to(e.pos)
			if d2 < reach * reach:
				if e.cd <= 0.0:
					e.cd = E_INTERVAL[k]
					_swing(e, e.target.pos)
					_strike(e)
				if k != BOSS: # Den Boss hält niemand auf.
					return
			elif k != BOSS:
				e.pos = e.pos.move_toward(e.target.pos, sp)
				return
	for g in golems: # Der Golem zieht alle in seiner Nähe auf sich
		var d2 := g.pos.distance_squared_to(e.pos)
		if k == WERFER:
			if d2 < 90.0 and e.cd <= 0.0:
				e.cd = E_INTERVAL[k]
				_swing(e, g.pos)
				_hurt_friend(g, _enemy_dmg(e))
				return
		elif k != BOSS and d2 < 25.0:
			e.pos = e.pos.move_toward(g.pos, sp)
			return
	if e.pack != null and not e.pack.attack: # streift mit der Gruppe umher
		var at := e.pack.pos + e.off
		e.pos = e.pos.move_toward(at, sp * (0.8 if at.distance_squared_to(e.pos) < 4.0 else 1.2))
		return
	if dist > KETTLE_R + E_REACH[k]:
		var dir := to_k / dist
		if e.pack != null:
			match e.pack.style:
				1: # umkreist den Kessel und zieht den Kreis enger
					if dist > 4.5:
						dir = dir.rotated(e.pack.spin * 1.05)
						sp *= 1.25
				2: # kurzer Stillstand, dann Sturmlauf
					sp *= 0.25 if fmod(time + e.pack.size, 3.0) < 1.2 else 1.75
		e.pos += dir * sp
	else:
		if k == WERFER: # läuft beim Werfen seitlich weiter
			e.pos += to_k.orthogonal().normalized() * sp * (0.6 if e.id % 2 else -0.6)
			if dist < 6.0:
				e.pos -= to_k / dist * sp * 0.5
		if e.cd <= 0.0:
			e.cd = E_INTERVAL[k]
			_swing(e, kp)
			_hurt_kettle(k, _enemy_dmg(e))
			if has(RACHE) and not over:
				_hurt(e, M_DMG * _dps_grow() * 2.5, SRC_FUND)

## Schläger treffen einen, Kolosse und der Boss alle in der Nähe.
func _strike(e: Unit) -> void:
	var d := _enemy_dmg(e)
	var tg := e.target
	_hurt_friend(tg, d)
	if e.kind == KOLOSS or e.kind == BOSS:
		var r := 1.6 if e.kind == KOLOSS else 3.2
		var n := 0
		for u in minions:
			if u != tg and not u.gone and u.air <= 0.0 and u.pos.distance_squared_to(tg.pos) < r * r:
				_hurt_friend(u, d)
				n += 1
				if n >= (3 if e.kind == KOLOSS else 8):
					return

func _enemy_dmg(e: Unit) -> float:
	return E_DMG[e.kind] * (1.0 if e.kind == BOSS else 1.0 + E_DMG_UP * _tier())

func _swing(e: Unit, to: Vector2) -> void:
	if record_events:
		events.append({"e": "swing", "id": e.id})
		if e.kind == WERFER:
			events.append({"e": "throw", "from": e.pos, "to": to})

func _hurt_kettle(k: int, dmg: float) -> void:
	dmg *= (1.0 - K_ARMOR[stage()]) * clampf(0.15 + 0.85 * time / 500.0, 0.0, 1.0) # Schonfrist am Anfang
	hurt_by[k] += dmg
	recent_hurt[k] += dmg
	hp -= dmg
	if record_events:
		events.append({"e": "kettle", "dmg": dmg, "kind": k})
	if hp <= 0.0 and has(FLICKEN) and not patched:
		patched = true
		hp = K_HP * 0.4
		if record_events:
			events.append({"e": "patched"})
	if hp <= 0.0 and not over:
		hp = 0.0
		over = true
		won = false


## Schiebt Figuren auseinander, die im selben Feld stehen.
func _separate(list: Array[Unit]) -> void:
	var cells := {}
	for a in list:
		if a.gone or a.air > 0.0 or a.emerge > 0.0:
			continue
		var c := _cell(a.pos)
		if not cells.has(c):
			cells[c] = [a]
			continue
		var here: Array = cells[c]
		for b: Unit in here:
			var d := a.pos - b.pos
			var need := E_SIZE[a.kind] + E_SIZE[b.kind] if a.src < 0 else 0.62
			var l := d.length_squared()
			if l < need * need and l > 0.0001:
				l = sqrt(l)
				var push := d / l * (need - l) * 0.5
				if a.kind != NEST and a.kind != BOSS or a.src >= 0:
					a.pos += push
				if b.kind != NEST and b.kind != BOSS or b.src >= 0:
					b.pos -= push
		here.append(a)

# ---------------------------------------------------------------- Auswertung

## Wer hat den Kessel in der letzten Minute zerstört, und was hat gefehlt?
func defeat_reason() -> Dictionary:
	var top := 0
	var sum := 0.0
	for i in 4:
		sum += recent_hurt[i]
		if recent_hurt[i] > recent_hurt[top]:
			top = i
	var share := int(round(100.0 * recent_hurt[top] / maxf(sum, 1.0)))
	var n := troops.size()
	var tip := ""
	match top:
		SCHLAEGER:
			if stage() < 2:
				tip = "Es kamen zu wenige Diener aus dem Kessel. Mehr Essenz drinlassen hätte geholfen."
			else:
				tip = "Diener gab es genug, aber es kamen zu viele durch. Bombenschleime, Pilze oder ein Golem helfen gegen Gruppen."
		WERFER:
			tip = "Werfer bleiben auf Abstand. Krähen, Irrlichter und springende Schleime erreichen sie, ein Golem lenkt sie ab."
		KOLOSS:
			tip = "Kolosse halten viel aus. " + ("Es fehlte Schaden: Truppenstufen oder Kraft." if n > 4 else "Mehr Truppen hätten sie vor dem Kessel aufgehalten.")
		BOSS:
			tip = "Kleine Diener kratzen den Umrührer kaum. " + ("Truppen auf höherer Stufe machen ihm am meisten Schaden." if n > 4 else "Gegen ihn brauchst du mehr Truppen.")
	return {"kind": top, "share": share, "tip": tip}

func fingerprint() -> String:
	var a := [tick, essence, hp, kills, earned, dealt, hurt_by, won, finds, level]
	for e in enemies:
		a.append(e.pos)
	return str(a).md5_text()

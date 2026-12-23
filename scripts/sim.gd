class_name Sim
extends RefCounted
## Komplette Spiellogik, ohne Grafik und ohne Engine-Physik.
## Fester Takt (TICK), eigener Zufall mit Seed: gleicher Seed + gleiche Käufe = gleiches Ergebnis.
## Die Darstellung liest nur Zustand und `events`, sie ändert hier nichts.

const TICK := 0.1
## Lebenspunkte aller Gegner. 1.0 = Prototyp-Level.
static var difficulty := 1.3
const WAVES := 12
const WAVE_TIME := 110.0
## So viele Spielsekunden vergehen bei Tempo x1 in einer echten Sekunde. Alle Zeiten hier sind Spielsekunden.
const PACE := 2.2
const MAX_ENEMIES := 40
const SPAWN_R := 15.0
const KETTLE_R := 1.9

# --- Kessel ---
const STAGE_NAMES: Array[String] = ["glimmt", "brodelt", "kocht", "glüht"]
static var STAGE_AT: Array[int] = [0, 140, 290, 490]
const K_DMG: Array[float] = [10.0, 28.0, 46.0, 62.0]
const K_INTERVAL: Array[float] = [1.1, 0.8, 0.65, 0.55]
const K_TARGETS: Array[int] = [1, 2, 3, 4]
const K_ARMOR: Array[float] = [0.0, 0.3, 0.5, 0.6]
const K_REGEN: Array[float] = [0.5, 1.5, 2.5, 3.5]
## Der Kessel wächst mit jedem Level-up ein Stück mit, sonst wird er spät bedeutungslos.
static var K_GROW := 0.29
const K_RANGE := 7.0
const K_HP := 1000.0
const START_ESSENCE := 60

# --- Truppen ---
enum { SKELETT, SCHLEIM, IRRLICHT, GOLEM, KRAEHEN, GEIST, PILZ, FEUER, DIENER }
const KINDS := 8 # DIENER ist nur ein kurzer Helfer des Geistes, keine Karte
const MAX_KINDS := 5
const T_NAMES: Array[String] = ["Skelett", "Bombenschleim", "Irrlicht", "Golem", "Krähen", "Geist", "Pilz", "Feuerteufel"]
const T_HP: Array[float] = [130.0, 40.0, 40.0, 420.0, 40.0, 40.0, 150.0, 90.0, 60.0]
const T_DMG: Array[float] = [21.0, 36.0, 17.0, 33.0, 8.0, 8.5, 48.0, 10.0, 14.0]
const T_SPEED: Array[float] = [3.8, 3.2, 1.0, 1.7, 6.0, 3.4, 0.0, 3.8, 3.2]
## Fliegt oder schwebt: Gegner können es weder schlagen noch werden sie aufgehalten.
const FLYING: Array[bool] = [false, false, true, false, true, true, false, false, false]
const MAX_COUNT := 8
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
const CHEST_EVERY := 190.0 # Spielsekunden zwischen zwei Kistenträgern
const RARITY: Array[String] = ["Gewöhnlich", "Selten", "Episch", "Legendär"]
const RARITY_CHANCE: Array[float] = [0.48, 0.32, 0.15, 0.05]
enum { ZAEHLER, UEBERKOCHEN, FLICKEN, KARTE5, LOEFFEL, NACHBEBEN, GLUT, DAMPF, SPAREN, RACHE, UNRUHE, SEELEN }
const FINDS: Array = [ # Name, Wirkung
	["Zählschädel", "Jeder 10. Tote gibt fünffach Essenz"],
	["Überkochen", "Steigt der Kessel eine Stufe, knallt es ringsum"],
	["Flicken", "Der Kessel zerbricht einmal nicht"],
	["Fünfter Finger", "Fünf Karten statt vier"],
	["Langer Löffel", "Der Kessel trifft auch Werfer"],
	["Nachbeben", "Jeder Knall kommt noch einmal, halb so stark"],
	["Glut", "Kesselschüsse zünden an"],
	["Giftiger Dampf", "Wer am Kessel steht, wird vergiftet"],
	["Sparschwein", "Im Kessel lassen gibt doppelt dazu"],
	["Rache", "Wer den Kessel trifft, wird selbst getroffen"],
	["Unruhige Knochen", "Truppen kommen viel schneller zurück"],
	["Seelenfänger", "Jeder tote Werfer heilt den Kessel"]]

# --- Gegner ---
enum { SCHLAEGER, WERFER, KOLOSS, BOSS }
const E_NAMES: Array[String] = ["Schläger", "Werfer", "Kolosse", "Der Umrührer"]
const E_HP: Array[float] = [15.0, 11.5, 78.0, 0.0] # Boss: siehe BOSS_HP
static var BOSS_HP := 135000.0
static var E_DMG_UP := 0.4
static var HP_A := 1.5 # Zuwachs an Leben je Härtestufe
static var HP_B := 1.08
const E_DMG: Array[float] = [9.0, 2.8, 36.0, 90.0]
const E_INTERVAL: Array[float] = [1.0, 2.2, 1.8, 2.0]
const E_SPEED: Array[float] = [1.5, 1.3, 0.8, 0.55]
const E_REACH: Array[float] = [0.6, 10.0, 0.9, 1.3]
const E_ESS: Array[int] = [1, 2, 5, 0]
const BOSS_VS_KETTLE := 0.5
## Wellenarten: Anteil Schläger, Werfer, Kolosse
const W_NAMES: Array[String] = ["Gemischt", "Ansturm", "Werferhagel", "Kolosse", "Der Umrührer"]
const W_MIX: Array = [[0.82, 0.15, 0.03], [0.93, 0.03, 0.04], [0.53, 0.42, 0.05], [0.52, 0.10, 0.38], [0.70, 0.16, 0.14]]
const W_RATE: Array[float] = [1.0, 1.4, 1.0, 0.72, 0.6]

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
	var home_slot := 0
	var home := 0.0 # Pilz: Größe des Giftfelds
	var ttl := 0.0 # Diener: Restzeit
	var look := 0 # Diener: war dieser Gegner. Pilz: 0 innen, 1 außen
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
var next_chest := 110.0
var top_stage := 0
var boil_cd := 0.0
var patched := false
var steal := 0.0
var stat: Array[int] = [0, 0, 0]
var troops: Array[Unit] = []
var enemies: Array[Unit] = []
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

func _kettle_dmg() -> float:
	return K_DMG[stage()] * (1.0 + K_GROW * (player_level - 1))

func _troop_hp(k: int) -> float:
	return T_HP[k] * (1.0 + LEVEL_BONUS * (level[k if k != DIENER else GEIST] - 1)) * (1.0 + 0.25 * stat[ZAEH])

func _troop_dmg(k: int) -> float:
	return T_DMG[k] * (1.0 + LEVEL_BONUS * (level[k if k != DIENER else GEIST] - 1)) * (1.0 + 0.2 * stat[KRAFT])

func _haste() -> float:
	return 1.0 + 0.15 * stat[TEMPO]

func _respawn(base: float) -> float:
	return base * (1.0 - 0.12 * stat[ZAEH]) * (0.55 if has(UNRUHE) else 1.0)

func _add_troop(k: int) -> void:
	var u := Unit.new()
	u.id = next_id
	next_id += 1
	u.kind = k
	u.angle = rng.randf() * TAU
	u.pos = Vector2.from_angle(u.angle) * 2.8
	u.prev = u.pos
	if k == PILZ: # jeder zweite wächst weiter draußen, dort stehen die Werfer
		u.home_slot = count[PILZ]
		u.look = (count[PILZ] + 1) % 2
	u.max_hp = _troop_hp(k)
	u.hp = u.max_hp
	_place_home(u)
	troops.append(u)

func _place_home(u: Unit) -> void:
	if u.kind == PILZ: # steht fest, gleichmäßig um den Kessel verteilt (goldener Winkel)
		u.angle = u.home_slot * 2.4
		u.pos = Vector2.from_angle(u.angle) * (5.4 if u.look == 0 else 9.8)
		u.prev = u.pos
		u.home = 3.0

# ---------------------------------------------------------------- Ablauf

func step() -> void:
	if paused or over:
		return
	tick += 1
	time += TICK
	for u in troops:
		u.prev = u.pos
	for e in enemies:
		e.prev = e.pos
	_spawning()
	_hits()
	_kettle()
	for u in troops.duplicate(): # Diener kommen während des Durchlaufs dazu
		_troop(u)
	if tick % 5 == 0:
		_status()
	var golems: Array[Unit] = []
	for u in troops:
		if u.kind == GOLEM and u.dead <= 0.0:
			golems.append(u)
	for e in enemies:
		if not e.gone:
			_enemy(e, golems)
	if over:
		return
	if tick % 3 == 0:
		_separate()
		troops = troops.filter(func(u: Unit) -> bool: return not u.gone)
	_boil()
	enemies = enemies.filter(func(e: Unit) -> bool: return not e.gone)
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
			boss = _spawn(BOSS)
	if earned >= next_at:
		_offer()

## Härte der Welle, 0 am Anfang bis 5 beim Boss.
func _tier() -> float:
	return wave * 5.0 / (WAVES - 1)

func _spawning() -> void:
	var k := wave_kinds[wave]
	var progress := 1.0 - maxf(wave_left, 0.0) / WAVE_TIME
	var rate := (0.8 + 0.16 * _tier()) * W_RATE[k] * (0.7 + 0.6 * progress)
	rate *= clampf(0.62 + 0.38 * time / 330.0, 0.0, 1.0) # sanfter Einstieg in den ersten drei Wellen
	if k == 4 and wave_left < 0.0: # Boss lebt noch: Es wird immer enger.
		rate *= 1.0 - wave_left / 60.0
	if time >= next_chest and boss == null and enemies.size() < MAX_ENEMIES:
		next_chest = time + CHEST_EVERY * rng.randf_range(0.85, 1.15)
		var c := _spawn(SCHLAEGER)
		c.chest = true
		c.max_hp *= 6.0
		c.hp = c.max_hp
	spawn_acc += rate * TICK
	while spawn_acc >= 1.0:
		if enemies.size() >= MAX_ENEMIES:
			spawn_acc = minf(spawn_acc, 3.0)
			break
		spawn_acc -= 1.0
		var r := rng.randf()
		var mix: Array = W_MIX[k]
		_spawn(SCHLAEGER if r < mix[0] else (WERFER if r < mix[0] + mix[1] else KOLOSS))

func _spawn(k: int) -> Unit:
	var e := Unit.new()
	e.id = next_id
	next_id += 1
	e.kind = k
	e.angle = rng.randf() * TAU
	e.pos = Vector2.from_angle(e.angle) * SPAWN_R
	e.prev = e.pos
	e.max_hp = difficulty * (BOSS_HP if k == BOSS else E_HP[k] * (1.0 + HP_A * _tier() + HP_B * _tier() * _tier()))
	e.hp = e.max_hp
	e.cd = rng.randf() * 0.5
	enemies.append(e)
	return e

func _nearest(p: Vector2, r: float, like_throwers := false) -> Unit:
	var best: Unit = null
	var bd := r * r
	for e in enemies:
		if e.gone:
			continue
		var d := p.distance_squared_to(e.pos)
		if like_throwers and e.kind == WERFER:
			d *= 0.3
		if d < bd:
			bd = d
			best = e
	return best

func kettle_range() -> float:
	return K_RANGE + (5.2 if has(LOEFFEL) else 0.0)

func _kettle() -> void:
	kettle_cd -= TICK
	if kettle_cd > 0.0:
		return
	var s := stage()
	var reach := kettle_range()
	var first := _nearest(Vector2.ZERO, reach)
	if first == null:
		return
	kettle_cd = K_INTERVAL[s]
	_shoot(Vector2.ZERO, first, _kettle_dmg(), SRC_KESSEL, 0.3)
	var left := K_TARGETS[s] - 1
	if left > 0:
		for e in enemies:
			if e != first and not e.gone and e.pos.length_squared() < reach * reach:
				_shoot(Vector2.ZERO, e, _kettle_dmg(), SRC_KESSEL, 0.3)
				left -= 1
				if left <= 0:
					break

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
			if h.src == SRC_KESSEL and has(GLUT):
				_ignite(h.target, h.dmg * 0.25)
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
		if record_events:
			events.append({"e": "die", "id": e.id, "pos": e.pos, "kind": e.kind, "gain": gain})
		_on_death(e, src)

## Was ein Tod auslöst: Kiste, Feuer, Gift, Helfer.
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
		if raging(GEIST) and e.kind != BOSS:
			var have := 0
			for u in troops:
				have += 1 if u.kind == DIENER else 0
			if have < 6:
				_add_troop(DIENER)
				var d: Unit = troops[-1]
				d.pos = e.pos
				d.prev = e.pos
				d.look = e.kind
				d.ttl = 9.0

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

## Brennen, Gift und Bremse, alle halbe Sekunde.
func _status() -> void:
	var dt := TICK * 5.0
	for e in enemies:
		if e.gone:
			continue
		e.slow_t -= dt
		if has(DAMPF) and e.pos.length_squared() < 14.0:
			_poison(e, 5.0 * (1.0 + K_GROW * (player_level - 1)))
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
		_blast(Vector2.ZERO, 7.5, _kettle_dmg() * 3.0, SRC_FUND)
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

func _troop(u: Unit) -> void:
	if u.dead > 0.0:
		u.dead -= TICK
		if u.dead <= 0.0:
			u.hp = u.max_hp
			if not (u.kind == SKELETT and raging(SKELETT)):
				u.angle = rng.randf() * TAU
				u.pos = Vector2.from_angle(u.angle) * 2.8
				u.prev = u.pos
			_place_home(u)
			u.target = null
			if record_events:
				events.append({"e": "rise", "id": u.id, "pos": u.pos})
		return
	u.cd -= TICK
	if u.kind == IRRLICHT:
		u.angle += T_SPEED[IRRLICHT] * _haste() * TICK * 0.35
		u.pos = Vector2.from_angle(u.angle) * 4.2
		if u.cd <= 0.0:
			var t := _nearest(u.pos, 9.0, true)
			if t != null:
				u.cd = 1.1 / _haste()
				var d := _troop_dmg(IRRLICHT)
				_shoot(u.pos, t, d, SRC_IRRLICHT, 0.2)
				if raging(IRRLICHT): # Blitz springt auf vier weitere Gegner
					var n := 0
					for e in enemies:
						if e != t and not e.gone and e.pos.distance_squared_to(t.pos) < 25.0:
							_shoot(t.pos, e, d * 0.6, SRC_IRRLICHT, 0.3)
							n += 1
							if n >= 4:
								break
		return
	match u.kind:
		PILZ:
			u.home = minf(5.2, u.home + 0.12 * TICK)
			if u.cd <= 0.0:
				u.cd = 0.5
				_spores(u)
			return
		GEIST:
			_ghost(u)
			return
		DIENER:
			u.ttl -= TICK
			if u.ttl <= 0.0:
				u.gone = true
				return
	if u.target == null or u.target.gone or (tick + u.id) % 5 == 0:
		match u.kind:
			KRAEHEN:
				u.target = _pick(u, 0.12, false)
			FEUER:
				u.target = _pick(u, 1.0, true)
			_:
				u.target = _nearest(u.pos, 40.0, u.kind == SKELETT)
	var tg := u.target
	if tg == null:
		if u.pos.length_squared() > 12.0:
			u.pos = u.pos.move_toward(Vector2.ZERO, T_SPEED[u.kind] * TICK)
		return
	var reach := 1.1 if tg.kind < KOLOSS else 1.7
	if u.pos.distance_squared_to(tg.pos) > reach * reach:
		u.pos = u.pos.move_toward(tg.pos, T_SPEED[u.kind] * _haste() * TICK)
		var l := u.pos.length()
		if l < KETTLE_R and l > 0.01 and not FLYING[u.kind]: # um den Kessel herum, nicht hindurch
			u.pos = (u.pos / l * KETTLE_R).rotated(0.08)
	elif u.kind == SCHLEIM:
		_burst(u)
	elif u.cd <= 0.0:
		if record_events:
			events.append({"e": "swing", "id": u.id})
		var d := _troop_dmg(u.kind)
		u.cd = 0.8 / _haste()
		match u.kind:
			GOLEM: # Rundschlag
				u.cd = 1.4 / _haste()
				for e in enemies:
					if not e.gone and e.pos.distance_squared_to(u.pos) < 5.0:
						_hurt(e, d, SRC_GOLEM)
			KRAEHEN:
				u.cd = 0.45 / _haste()
				_hurt(tg, d, SRC_KRAEHEN)
				if raging(KRAEHEN):
					steal += 0.12
					if steal >= 1.0:
						steal -= 1.0
						essence += 1
						if record_events:
							events.append({"e": "steal", "pos": tg.pos})
			FEUER:
				_ignite(tg, d)
				_hurt(tg, d, SRC_FEUER)
			DIENER:
				_hurt(tg, d, SRC_GEIST)
			_:
				_hurt(tg, d, SRC_SKELETT)

## Ziel wählen: throwers < 1 bevorzugt Werfer, fresh bevorzugt noch nicht Brennende.
func _pick(u: Unit, throwers: float, fresh: bool) -> Unit:
	var best: Unit = null
	var bd := INF
	for e in enemies:
		if e.gone:
			continue
		var d := u.pos.distance_squared_to(e.pos)
		if e.kind == WERFER:
			d *= throwers
		if fresh and e.burn_t > 0.0:
			d = d * 4.0 + 9.0
		if d < bd:
			bd = d
			best = e
	return best

## Zieht durch die Gegner hindurch: Ziel ist immer ein Punkt hinter dem nächsten Gegner.
func _ghost(u: Unit) -> void:
	if u.target == null or u.target.gone or u.pos.distance_squared_to(u.target.pos) < 0.5:
		var old := u.target
		var best: Unit = null
		var bd := INF
		for e in enemies:
			if e.gone or e == old:
				continue
			var d := u.pos.distance_squared_to(e.pos) + (30.0 if e.slow_t > 0.0 else 0.0)
			if d < bd:
				bd = d
				best = e
		u.target = best if best != null else old
	if u.target != null and not u.target.gone:
		u.pos = u.pos.move_toward(u.target.pos, T_SPEED[GEIST] * _haste() * TICK)
	if u.cd <= 0.0:
		u.cd = 0.4 / _haste()
		var d := _troop_dmg(GEIST)
		for e in enemies:
			if not e.gone and e.pos.distance_squared_to(u.pos) < 2.6:
				e.slow_t = 2.0
				_hurt(e, d, SRC_GEIST)

func _spores(u: Unit) -> void:
	var d := _troop_dmg(PILZ) * (0.7 + 0.3 * _haste())
	var r := u.home * u.home
	for e in enemies:
		if not e.gone and e.pos.distance_squared_to(u.pos) < r:
			_poison(e, d)

func _burst(u: Unit) -> void:
	u.dead = _respawn(4.4) / _haste()
	for o in troops: # Schleimpfützen düngen Pilze
		if o.kind == PILZ and o.dead <= 0.0 and o.pos.distance_squared_to(u.pos) < 16.0:
			o.home = minf(5.2, o.home + 0.4)
	var d := _troop_dmg(SCHLEIM)
	_blast(u.pos, 2.6, d, SRC_SCHLEIM)
	if raging(SCHLEIM): # drei Mini-Schleime fliegen zu weiteren Gegnern
		var n := 0
		for e in enemies:
			if not e.gone and e.pos.distance_squared_to(u.pos) < 64.0 and e.pos.distance_squared_to(u.pos) > 2.0:
				_shoot(u.pos, e, d * 0.6, SRC_SCHLEIM, 0.6, 1.8)
				n += 1
				if n >= 3:
					break

func _hurt_troop(u: Unit, dmg: float) -> void:
	if u.dead > 0.0:
		return
	u.hp -= dmg
	if u.hp > 0.0:
		return
	if u.kind == SCHLEIM:
		_burst(u)
		return
	match u.kind:
		DIENER:
			u.gone = true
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

func _enemy(e: Unit, golems: Array[Unit]) -> void:
	var slow := e.slow_t > 0.0
	e.cd -= TICK * (0.65 if slow else 1.0)
	var k := e.kind
	var dist := e.pos.length()
	if k != WERFER:
		# Truppen in Reichweite werden zuerst geschlagen, sie halten den Gegner auf.
		var r := E_REACH[k] + 0.7
		for u in troops:
			if u.dead <= 0.0 and not FLYING[u.kind] and u.pos.distance_squared_to(e.pos) < r * r:
				if e.cd <= 0.0:
					e.cd = E_INTERVAL[k]
					_swing(e)
					_hurt_troop(u, _enemy_dmg(e))
				if k != BOSS: # Den Boss hält niemand auf.
					return
				break
	var goal := Vector2.ZERO
	if k == SCHLAEGER or k == KOLOSS: # Der Golem zieht sie auf sich.
		for g in golems:
			if g.pos.distance_squared_to(e.pos) < 25.0:
				goal = g.pos
				break
	elif k == WERFER and e.cd <= 0.0: # Auch Werfer lassen sich von ihm ablenken.
		for g in golems:
			if g.pos.distance_squared_to(e.pos) < 100.0:
				e.cd = E_INTERVAL[k]
				_swing(e, g.pos)
				_hurt_troop(g, _enemy_dmg(e))
				return
	if goal != Vector2.ZERO or dist > KETTLE_R + E_REACH[k]:
		e.pos = e.pos.move_toward(goal, E_SPEED[k] * TICK * ((0.8 if k == BOSS else 0.5) if slow else 1.0))
	elif e.cd <= 0.0:
		e.cd = E_INTERVAL[k]
		_swing(e)
		_hurt_kettle(k, _enemy_dmg(e))
		if has(RACHE) and not over:
			_hurt(e, _kettle_dmg() * 0.5, SRC_FUND)

func _enemy_dmg(e: Unit) -> float:
	return E_DMG[e.kind] * (1.0 if e.kind == BOSS else 1.0 + E_DMG_UP * _tier())

func _swing(e: Unit, to := Vector2.ZERO) -> void:
	if record_events:
		events.append({"e": "swing", "id": e.id})
		if e.kind == WERFER:
			events.append({"e": "throw", "from": e.pos, "to": to})

func _hurt_kettle(k: int, dmg: float) -> void:
	dmg *= (1.0 - K_ARMOR[stage()]) * clampf(0.35 + 0.65 * time / 400.0, 0.0, 1.0) # Schonfrist am Anfang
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

func _separate() -> void:
	var n := enemies.size()
	for i in n:
		var a := enemies[i]
		for j in range(i + 1, n):
			var b := enemies[j]
			var d := b.pos - a.pos
			var need := 0.95 if a.kind < KOLOSS and b.kind < KOLOSS else 1.6
			var l := d.length_squared()
			if l < need * need and l > 0.0001:
				l = sqrt(l)
				var push := d / l * (need - l) * 0.35
				if a.kind != BOSS:
					a.pos -= push
				if b.kind != BOSS:
					b.pos += push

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
				tip = "Dein Kessel war zu schwach gegen die Masse vor ihm. Mehr Essenz drinlassen hätte geholfen."
			else:
				tip = "Der Kessel war stark, aber es kamen zu viele durch. Bombenschleime, Pilze oder ein Golem helfen gegen Gruppen."
		WERFER:
			tip = "Werfer stehen weiter weg, als der Kessel schießt. Krähen, Skelette und Irrlichter erreichen sie."
		KOLOSS:
			tip = "Kolosse halten viel aus. " + ("Es fehlte Schaden: Truppenstufen oder Kraft." if n > 4 else "Mehr Truppen hätten sie vor dem Kessel aufgehalten.")
		BOSS:
			tip = "Kesselschüsse prallen am Umrührer fast ab. " + ("Truppen auf höherer Stufe machen ihm am meisten Schaden." if n > 4 else "Gegen ihn brauchst du mehr Truppen.")
	return {"kind": top, "share": share, "tip": tip}

func fingerprint() -> String:
	var a := [tick, essence, hp, kills, earned, dealt, hurt_by, won, finds, level]
	for e in enemies:
		a.append(e.pos)
	return str(a).md5_text()

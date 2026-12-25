class_name Kern
extends Dammbruch
## Versuch "Der einfache Kern": derselbe Kampf im Bild, aber nur noch eine Regel und eine Zahl je Truppe.
##
## Räumer hauen mit jedem Schlag so viele Kleine um, wie ihre Zahl sagt. Brecher schlagen einem Großen so viel Leben weg.
## Jeder Kleine hat 1 Leben, ein Räumer nimmt auch jedem Großen in seinem Schlag nur 1 weg. Mehr muss man nicht wissen.
## Umgehauene füllen den Topf, ist er voll, gibt es eine Karte. Truppen können nicht sterben, Gegner wollen nur zum Kessel.
## Zwei Akte: drei Stürme, eine Mauer aus Kleinen, ein Boss. Ab Stufe 5 rastet eine Truppe aus.
##
## Eigener Ablauf in step(), von Dammbruch bleiben nur Flug, Knall und alles, was das Bild liest. Start: kern.tscn, Merkmal "kern".

const RAEUMER: Array[int] = [SKELETT, IRRLICHT, MOPS]
const BRECHER: Array[int] = [GOLEM, KRAEHEN, KRAKE]
const ARTEN: Array[int] = [SKELETT, IRRLICHT, MOPS, GOLEM, KRAEHEN, KRAKE]
const FIGUREN := {SKELETT: 3, IRRLICHT: 2, MOPS: 2, GOLEM: 2, KRAEHEN: 2, KRAKE: 1}
## Die eine Zahl je Stufe. Der Sprung zu Stufe 5 ist das Ausrasten.
static var HAUT_UM: Array[int] = [2, 3, 5, 8, 25, 38, 55, 80, 115, 165, 240]
static var WUCHT: Array[int] = [6, 10, 16, 26, 80, 125, 190, 280, 420, 620, 900]
## Und wie viel davon je Art, dafür schlagen sie verschieden schnell zu (Spielsekunden)
static var ANTEIL := {SKELETT: 1.0, IRRLICHT: 1.0, MOPS: 2.0, GOLEM: 1.0, KRAEHEN: 0.5, KRAKE: 2.5}
static var PAUSE := {SKELETT: 1.5, IRRLICHT: 1.7, MOPS: 1.6, GOLEM: 1.6, KRAEHEN: 0.8, KRAKE: 2.0}
const RAST := 5 # ab dieser Stufe rastet sie aus

enum { STURM_, MAUER_, BOSS_ }
## Art, Kleine, Große, Leben je Großem, aus so vielen Richtungen, so lange kommen sie nach (Spielsekunden), so weh tut ein Kleiner
static var PLAN: Array = [
	[STURM_, 60, 0, 0, 2, 26.0, 2.2],
	[STURM_, 160, 1, 40, 3, 38.0, 2.4],
	[STURM_, 320, 3, 60, 4, 46.0, 2.2],
	[MAUER_, 700, 1, 90, 6, 40.0, 1.3],
	[BOSS_, 260, 0, 0, 3, 90.0, 1.8],
	[STURM_, 600, 6, 150, 4, 50.0, 2.0],
	[STURM_, 850, 9, 260, 5, 54.0, 2.2],
	[STURM_, 1150, 12, 380, 6, 58.0, 2.1],
	[MAUER_, 2200, 4, 600, 9, 50.0, 2.6],
	[BOSS_, 1100, 5, 600, 5, 110.0, 2.0]]
static var BOSS_HAT: Array[float] = [2100.0, 26000.0]
static var BOSS_WEH: Array[float] = [28.0, 45.0]
## So viele muss man umhauen, bis die nächste Karte kommt (Summe über den Run)
static var KARTE_BEI: Array[int] = [35, 105, 210, 360, 540, 740, 960, 1200, 1460, 1720, 2000, 2300, 2620, 2900, 3330, 3800, 4300, 4850, 5450, 6100, 6800, 7550]
static var DA_MAX := 380 # so viele stehen höchstens zugleich da, der Rest wartet draußen
const GROSS_ZAEHLT := 6 # ein Großer zählt für den Topf wie so viele Kleine
static var LAUF := 4.4 # Meter je Spielsekunde
static var ERHOLT := 0.2 # so viel Leben gibt es nach jedem Sturm zurück
static var GROSS_WEH := 4.5

var stufe_: Array[int] = [] # je Art, 0: nicht dabei
var draussen: Array = [] # [ab wann, Richtung, wie viele, davon Große]
var umgehauen := 0
var karten := 0
var sturm_t := 0.0
var bester := 0 # so viele mit einem Schlag
var knall_n := 0
var weh_klein := 0.0 # wer hat den Kessel wie stark getroffen, für den Tipp am Ende
var weh_gross := 0.0
var gab_boss := false
var verlauf: Array = [] # nur zum Messen

func _init(s: int, with_events := false, _load := {}) -> void:
	stufe_.resize(KINDS)
	stufe_.fill(0)
	super(s, with_events, {"versuch": 1, "troops": ARTEN, "finds": [], "relics": [], "pot": 0, "stufe": 0, "karten": 0})
	STAGE_LEVEL.assign([0, 4, 8, 13])
	troops.clear()
	count.fill(0)
	events.clear()
	max_hp = 1000.0
	hp = max_hp
	wave = 0
	taken = 0
	player_level = 0
	stufe_[SKELETT] = 1
	_dazu(SKELETT)
	_neuer_sturm()
	_offer()

# ---------------------------------------------------------------- Was man wissen muss

func raeumt(k: int) -> bool:
	return k in RAEUMER

## Die Zahl dieser Truppe auf dieser Stufe
func zahl(k: int, st := -1) -> int:
	st = stufe_[k] if st < 0 else st
	if st <= 0:
		return 0
	var t := HAUT_UM if raeumt(k) else WUCHT
	var z: float = t[mini(st, t.size()) - 1] * pow(1.4, maxi(0, st - t.size()))
	return maxi(1, roundi(z * ANTEIL[k]))

func raging(i: int) -> bool:
	return i < KINDS and stufe_.size() > i and stufe_[i] >= RAST

func art(w: int) -> int:
	return [NORMAL, MAUER, BOSSKAMPF][PLAN[mini(w, PLAN.size() - 1)][0]]

func sturm_zahl() -> int:
	return PLAN.size()

func sturm_name(w: int) -> String:
	return ["Sturm", "Die Mauer", "Der Boss"][PLAN[w][0]]

func _plan_waves() -> void:
	while wave_kinds.size() < PLAN.size() + 2:
		wave_kinds.append(W_ANSTURM)
		fragen.append(-1)

## Wie wild die Musik wird
func hitze() -> int:
	return 3 if stufe_.max() >= 6 else 2 if kipp else 1

func rast(u: Unit) -> bool:
	return u.r_t > 0.0 and u.kind == SKELETT

func mass(k: int) -> float:
	return minf(2.0, 1.0 + 0.09 * maxi(0, stufe_[k] - RAST))

func riese(e: Unit) -> bool:
	return is_boss(e.kind)

func voll() -> float: # wie voll der Topf bis zur nächsten Karte ist
	var ab := 0 if karten == 0 else _ziel(karten - 1)
	return clampf(float(umgehauen - ab) / maxf(1.0, _ziel(karten) - ab), 0.0, 1.0)

func _ziel(n: int) -> int:
	return KARTE_BEI[n] if n < KARTE_BEI.size() else KARTE_BEI[-1] + 900 * (n - KARTE_BEI.size() + 1)

# ---------------------------------------------------------------- Karten

## Immer drei: deine stärkste Truppe, eine aus der anderen Sorte und eine beliebige. So ist jede Wahl dieselbe Frage.
func _offer() -> void:
	player_level += 1
	level_times.append(time)
	offer = []
	var best := -1
	for k in ARTEN:
		if stufe_[k] > 0 and (best < 0 or stufe_[k] > stufe_[best]):
			best = k
	if best >= 0:
		offer.append("t%d" % best)
	var andere := BRECHER if best < 0 or raeumt(best) else RAEUMER
	var hat := andere.filter(func(k: int) -> bool: return stufe_[k] > 0)
	var zweite: Array = hat if not hat.is_empty() and card_rng.randf() < 0.75 else andere
	offer.append("t%d" % zweite[card_rng.randi_range(0, zweite.size() - 1)])
	var rest := ARTEN.filter(func(k: int) -> bool: return not offer.has("t%d" % k) and (stufe_[k] > 0 or stufe_.count(0) > KINDS - 4))
	if not rest.is_empty():
		offer.append("t%d" % rest[card_rng.randi_range(0, rest.size() - 1)])
	offer.sort_custom(func(a: String, b: String) -> bool: return ARTEN.find(num(a)) < ARTEN.find(num(b)))
	paused = true

func take(id: String) -> bool:
	if not can_take(id):
		return false
	var k := num(id)
	taken += 1
	stufe_[k] += 1
	level[k] = MAX_LEVEL if stufe_[k] >= RAST else mini(stufe_[k], MAX_LEVEL - 1)
	ausbau[k] = maxf(0.0, stufe_[k] - RAST)
	if stufe_[k] == 1:
		_dazu(k)
	paused = false
	verlauf.append([snappedf(time, 1.0), wave + 1, T_NAMES[k], stufe_[k], roundi(hp / 10.0)])
	if record_events:
		events.append({"e": "staerker", "sort": "l", "i": k})
	if stufe_[k] == RAST:
		_kippen(k)
	if extra_picks > 0:
		extra_picks -= 1
		_offer()
	return true

func _dazu(k: int) -> void:
	count[k] = 1
	for i in FIGUREN[k]:
		_add_body(k, i, i == 0)

func figuren(k: int) -> int:
	return FIGUREN.get(k, 1)

func _kippen(k: int) -> void:
	brueche.append([wave + 1, snappedf(time, 1.0), k])
	kipp = true
	if record_events:
		events.append({"e": "kippt", "kind": k, "rang": 0})
	_spannen(k)

# ---------------------------------------------------------------- Ablauf

func step() -> void:
	if paused or over:
		return
	tick += 1
	time += TICK
	sturm_t += TICK
	for u in troops:
		u.prev = u.pos
	for e in enemies:
		e.prev = e.pos
	kp_prev = kp
	_gehen()
	_nachschub_()
	_spots()
	for u in troops:
		_kaempfe(u)
	if kipp:
		_welle()
	var nah := 0
	for e in enemies:
		if e.gone:
			continue
		if e.air > 0.0:
			_segeln(e)
		elif _kommt_an(e):
			nah += 1
	enge = lerpf(enge, clampf((nah - 4) / 22.0, 0.0, 1.0), 0.06)
	if tick % 3 == 0:
		_separate(enemies)
	enemies = _living(enemies)
	crowd_max = maxi(crowd_max, enemies.size())
	if hp <= 0.0:
		hp = 0.0
		over = true
		return
	if boss != null and boss.gone:
		_boss_weg()
	_fertig()
	if umgehauen >= _ziel(karten) and not karte_wartet() and not over:
		karten += 1
		_offer()

func _gehen() -> void:
	heading = rotate_toward(heading, 0.9 * sin(time * 0.05 + seed_value), 0.3 * TICK)
	pace_now = move_toward(pace_now, 0.85 * (1.0 - enge) if boss == null else 0.3 * (1.0 - enge), 0.8 * TICK)
	kp += Vector2.from_angle(heading) * WALK_SPEED * pace_now * TICK

func _neuer_sturm() -> void:
	sturm_t = 0.0
	gab_boss = false
	draussen.clear()
	var p: Array = PLAN[wave]
	var a := heading + rng.randf_range(-0.6, 0.6)
	var haufen := maxi(1, ceili(p[1] / (24.0 if p[0] != MAUER_ else 40.0)))
	for i in haufen:
		var n: int = p[1] / haufen + (1 if i < p[1] % haufen else 0)
		var g: int = p[2] / haufen + (1 if i < p[2] % haufen else 0)
		var seite: float = a + (i % int(p[4])) * TAU / p[4] + rng.randf_range(-0.22, 0.22)
		draussen.append([1.0 + p[5] * i / haufen, seite, n, g])

## Wer an der Reihe ist und noch hineinpasst, läuft als dichter Haufen vom Bildrand herein.
func _nachschub_() -> void:
	if PLAN[wave][0] == BOSS_ and not gab_boss and sturm_t > 1.5:
		gab_boss = true
		_der_boss()
	while not draussen.is_empty() and draussen[0][0] <= sturm_t and enemies.size() < DA_MAX:
		var h: Array = draussen.pop_front()
		var dir := Vector2.from_angle(h[1])
		var mitte := kp + dir * minf(42.0, _am_rand(kp + dir).distance_to(kp) * 0.86)
		var n: int = h[2] + h[3]
		for i in n:
			var gross_: bool = i < h[3]
			var r := 0.62 * sqrt(i + 0.5) * (1.0 if not gross_ else 2.0)
			var e := Unit.new()
			e.id = next_id
			next_id += 1
			e.kind = KOLOSS if gross_ else SCHLAEGER
			var quer := Vector2.from_angle(i * 2.4) * r + Vector2(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.25, 0.25))
			e.pos = mitte + dir * (2.0 + quer.x * 0.7) + dir.orthogonal() * quer.y * 1.7 # breit statt rund, das wirkt nach mehr
			e.prev = e.pos
			e.max_hp = PLAN[wave][3] if gross_ else 1.0
			e.hp = e.max_hp
			e.cd = rng.randf()
			e.frage = -1
			enemies.append(e)

func _der_boss() -> void:
	var nr := bosses
	place = kp + Vector2.from_angle(heading) * 13.0
	boss = _spawn([BOSS, SCHLEMMER][mini(nr, 1)], kp + Vector2.from_angle(heading) * 17.0)
	boss.max_hp = BOSS_HAT[mini(nr, 1)]
	boss.hp = boss.max_hp
	boss.frage = -1
	boss_times.append(time)

func _boss_weg() -> void:
	verlauf.append([snappedf(time, 1.0), wave + 1, "BOSS WEG", int(time - boss_times[-1]), roundi(hp / 10.0)])
	bosses += 1
	boss = null
	draussen.clear()
	for e in enemies:
		if e.air <= 0.0 and not e.gone and e.kind == SCHLAEGER:
			_um(e, kp, rng.randf_range(5.0, 11.0))
	if wave + 1 < PLAN.size():
		extra_picks += 1

## Ein Sturm ist vorbei, wenn keiner mehr nachkommt und fast alle liegen. Der nächste läuft sofort los.
func _fertig() -> void:
	if not draussen.is_empty() or PLAN[wave][0] == BOSS_ and (not gab_boss or boss != null) or sturm_t < 2.0:
		return
	var da := 0
	for e in enemies:
		da += 0 if e.gone or e.tot else 1 if e.kind == SCHLAEGER else 8
	if da > 6 + PLAN[wave][1] / 25:
		return
	verlauf.append([snappedf(time, 1.0), wave + 1, "geschafft", umgehauen, roundi(hp / 10.0)])
	if wave >= PLAN.size() - 1:
		over = true
		won = true
		return
	hp = minf(max_hp, hp + max_hp * (ERHOLT if PLAN[wave][0] == STURM_ else 0.3))
	wave += 1
	_neuer_sturm()
	if record_events:
		events.append({"e": "wave"})

# ---------------------------------------------------------------- Gegner: rennen zum Kessel, mehr nicht

## true: steht am Kessel und haut zu
func _kommt_an(e: Unit) -> bool:
	if e.emerge > 0.0:
		e.emerge -= TICK
		return false
	if e.stun > 0.0:
		e.stun -= TICK
		return false
	var d := kp - e.pos
	var l := d.length()
	var klein := e.kind == SCHLAEGER
	var ran := KETTLE_R + (1.5 if klein else 1.9 if e.kind == KOLOSS else 2.6)
	if l > ran:
		var v := LAUF if klein else 3.0 if e.kind == KOLOSS else 1.5
		if l > 19.0:
			v *= 2.2
		e.pos += d / l * minf(v * TICK, l - ran + 0.02)
		if l > ran + 0.9: # im Gedränge langt er auch über den Vordermann
			return false
	e.cd -= TICK
	if e.cd <= 0.0:
		e.cd = 1.0 if klein else 2.2
		_swing(e, kp)
		var weh: float = PLAN[wave][6] if klein else GROSS_WEH * PLAN[wave][6] if e.kind == KOLOSS else BOSS_WEH[mini(bosses, 1)] * (1.0 + maxf(0.0, time - boss_times[-1] - 90.0) / 40.0)
		hp -= weh
		if klein:
			weh_klein += weh
		else:
			weh_gross += weh
		if record_events and not klein:
			events.append({"e": "kettle", "dmg": weh, "kind": e.kind, "pos": e.pos})
	return true

## Haut einen um: Er fliegt im Bogen weg und bleibt liegen.
func _um(e: Unit, von: Vector2, weit: float) -> void:
	e.tot = true
	umgehauen += 1 if e.kind == SCHLAEGER else GROSS_ZAEHLT
	kills += 1
	geworfen += 1
	var dir := e.pos - von
	dir = (dir.normalized() if dir.length_squared() > 0.01 else Vector2.RIGHT).rotated(rng.randf_range(-0.35, 0.35))
	e.hoehe = clampf(weit * 0.5, 1.2, 5.5)
	_fling(e, e.pos, e.pos + dir * weit, clampf(weit / 7.0, 0.7, 1.5) * rng.randf_range(0.85, 1.15))
	e.air_t = e.air
	if e.slot < mini(spots.size(), enemies.size()) and enemies[e.slot] == e:
		spots[e.slot] = Vector2.INF

func _segeln(e: Unit) -> void:
	_glide(e)
	if e.air <= 0.0 and e.tot:
		e.gone = true
		if record_events:
			events.append({"e": "liegt", "id": e.id, "pos": e.pos, "kind": e.kind})

func werfen(e: Unit, dir: Vector2, weit: float, _tot: bool, _glied: int, _von := MOPS) -> void:
	if e.kind == SCHLAEGER and frei(e):
		_um(e, e.pos - dir, weit)

## n Leben weg. Kleine haben 1, sie fallen also immer.
func _treffer(e: Unit, n: float, u: Unit, weit: float) -> void:
	if e.gone or e.air > 0.0:
		return
	e.hp -= n
	if e.kind != SCHLAEGER and record_events:
		events.append({"e": "hurt", "id": e.id, "src": u.kind + 1 if u.kind < KINDS else SRC_MIX, "skill": -1, "n": n})
	if e.hp > 0.0:
		if e.kind == KOLOSS and n > 1.5:
			e.stun = maxf(e.stun, 0.35)
			e.pos += (e.pos - u.pos).normalized() * 0.7
		return
	if is_boss(e.kind):
		e.gone = true
		umgehauen += 40
		if record_events:
			events.append({"e": "die", "id": e.id, "pos": e.pos, "kind": e.kind, "gain": 0})
	else:
		_um(e, u.pos, weit)

# ---------------------------------------------------------------- Truppen

func _kaempfe(u: Unit) -> void:
	if u.air > 0.0:
		_glide(u)
		return
	u.cd -= TICK
	u.r_t = maxf(0.0, u.r_t - TICK)
	match u.kind:
		SKELETT:
			_schwinger(u)
		IRRLICHT:
			_blitzer(u)
		MOPS:
			_kegler(u)
		_:
			_brecher(u)

## Bekommt der Reihe nach die nächsten n um einen Punkt, höchstens r weit weg.
func _naechste(p: Vector2, n: int, r: float) -> Array[Unit]:
	var weit: Array[Vector2] = []
	var rr := r * r
	for i in spots.size():
		var d := spots[i].distance_squared_to(p)
		if d < rr:
			weit.append(Vector2(d, i))
	if weit.size() > n:
		weit.sort()
		weit.resize(n)
	var out: Array[Unit] = []
	for v in weit:
		out.append(enemies[int(v.y)])
	return out

func _geht(u: Unit, ziel: Vector2, v: float) -> void:
	u.pos = u.pos.move_toward(ziel, v * TICK)
	_around(u, KETTLE_R + 0.7)

func _platz_von(u: Unit, r: float) -> Vector2:
	return kp + Vector2.from_angle(heading + u.slot * TAU / FIGUREN[u.kind] + u.kind * 0.9 + 0.25 * sin(time * 0.4 + u.id)) * r

## Skelett: Klinge rundherum. Je mehr es schafft, desto weiter reicht der Schwung.
func _schwinger(u: Unit) -> void:
	var post := _platz_von(u, 5.0)
	if (tick + u.id) % 4 == 0 or u.target == null or u.target.gone or u.target.air > 0.0:
		u.target = _nearest(post, 9.0)
	if u.target == null:
		_geht(u, post, 4.0)
		return
	var d := u.pos.distance_to(u.target.pos)
	if d > 1.8:
		_geht(u, u.target.pos, 7.0)
	if u.cd > 0.0 or d > 2.6:
		return
	u.cd = PAUSE[SKELETT]
	var n := zahl(SKELETT)
	var dran := _naechste(u.pos, n, 2.4 + 0.75 * sqrt(n))
	u.r_t = 0.5 if raging(SKELETT) else 0.0
	_swinging(u)
	_schlag(u, dran, "schwung")

func _schlag(u: Unit, dran: Array[Unit], was: String) -> void:
	var r := 2.0
	var orte := PackedVector2Array()
	for e in dran:
		r = maxf(r, e.pos.distance_to(u.pos))
		if orte.size() < 240:
			orte.append(e.pos)
	for e in dran:
		_treffer(e, 1.0, u, rng.randf_range(3.5, 7.0) + 0.02 * dran.size())
	bester = maxi(bester, dran.size())
	if record_events:
		events.append({"e": was, "id": u.id, "kind": u.kind, "pos": u.pos, "r": r, "n": dran.size(), "orte": orte})

## Irrlicht: Der Blitz springt vom Vordersten weiter durch den Haufen.
func _blitzer(u: Unit) -> void:
	u.angle += 0.12
	u.pos = u.pos.move_toward(kp + Vector2.from_angle(u.angle + u.slot * PI) * (4.6 + sin(u.angle * 1.7)), 6.0 * TICK)
	if u.cd > 0.0:
		return
	var t := _nearest(kp, 13.0)
	if t == null:
		return
	u.cd = PAUSE[IRRLICHT]
	var n := zahl(IRRLICHT)
	_schlag(u, _naechste(t.pos, n, 3.0 + 0.9 * sqrt(n)), "kettenblitz_")

## Rollmops: rollt, bis er seine Zahl umgekegelt hat.
func _kegler(u: Unit) -> void:
	if u.hold <= 0.0:
		_geht(u, _platz_von(u, 3.6), 5.0)
		if u.cd > 0.0:
			return
		var t := _densest(kp, 15.0)
		if t == null or t.air > 0.0:
			return
		u.hold = 2.6
		u.sprung = 0
		u.vel = (t.pos - u.pos).normalized() * 11.0
		_swinging(u)
		if record_events:
			events.append({"e": "roll", "id": u.id, "pos": u.pos})
		return
	u.hold -= TICK
	if (tick + u.id) % 3 == 0:
		u.target = _dichteste(u)
	if u.target != null and not u.target.gone:
		u.vel = Vector2.from_angle(rotate_toward(u.vel.angle(), (u.target.pos - u.pos).angle(), 6.0 * TICK)) * 11.0
	u.pos += u.vel * TICK
	_around(u, KETTLE_R + 1.0)
	var frei_ := zahl(MOPS) - u.sprung
	for e in _naechste(u.pos, frei_, rollt_breit()):
		_treffer(e, 1.0, u, rng.randf_range(4.0, 8.0))
		u.sprung += 1
	if u.sprung >= zahl(MOPS) or u.hold <= 0.0:
		bester = maxi(bester, u.sprung)
		u.hold = 0.0
		u.cd = PAUSE[MOPS]

func rollt_breit() -> float:
	return 1.5 + 0.16 * sqrt(zahl(MOPS))

func geklebt(_u: Unit) -> Array[Unit]:
	return []

func kugel_r(_n: int) -> float:
	return rollt_breit()

## Brecher: Suchen sich den Großen, der dem Kessel am nächsten ist. Ist keiner da, hauen sie wenigstens einen Kleinen um.
func _brecher(u: Unit) -> void:
	if (tick + u.id) % 4 == 0 or u.target == null or u.target.gone or u.target.air > 0.0:
		u.target = null
		var bd := 26.0 * 26.0
		for e in enemies:
			if e.kind != SCHLAEGER and not e.gone and e.air <= 0.0 and e.emerge <= 0.0:
				var d := e.pos.distance_squared_to(kp)
				if d < bd:
					bd = d
					u.target = e
		if u.target == null:
			u.target = _nearest(_platz_von(u, 5.0), 7.0)
	var t := u.target
	if t == null:
		_geht(u, _platz_von(u, 5.0), 5.0)
		return
	var ran := 2.0 + (1.2 if is_boss(t.kind) else 0.6 if t.kind == KOLOSS else 0.0) + (3.0 if u.kind == KRAKE else 0.0)
	var d := u.pos.distance_to(t.pos)
	if d > ran:
		var von := u.pos
		_geht(u, t.pos, 9.0 if u.kind == KRAEHEN else 6.0)
		u.vel = u.pos - von
	if u.cd > 0.0 or d > ran + 0.8:
		return
	u.cd = PAUSE[u.kind]
	_swinging(u)
	if record_events:
		events.append({"e": "wucht", "id": u.id, "kind": u.kind, "von": u.pos, "pos": t.pos, "ziel": t.id, "n": zahl(u.kind), "gross": t.kind != SCHLAEGER})
	_treffer(t, zahl(u.kind), u, 9.0)

# ---------------------------------------------------------------- Der Knall beim Ausrasten

func _zuenden() -> void:
	super()
	knall_n = 0

func _welle() -> void:
	nachhall -= TICK
	if not ladung.is_empty():
		_gespannt()
	if ring < 0.0:
		return
	ring += 18.0 * TICK
	for e in enemies:
		if e.kind != SCHLAEGER or not frei(e):
			continue
		var von := kp
		var d := e.pos.distance_squared_to(kp)
		for p in herde:
			var q := e.pos.distance_squared_to(p)
			if q < d:
				von = p
				d = q
		if d < ring * ring:
			_um(e, von, rng.randf_range(8.0, 14.0))
			knall_n += 1
	if ring > 14.0:
		ring = -1.0
		verlauf.append([snappedf(time, 1.0), wave + 1, "KNALL", knall_n, roundi(hp / 10.0)])

# ---------------------------------------------------------------- Ende und Automaten

func tipp() -> String:
	if won:
		return ""
	if PLAN[wave][0] == BOSS_ and boss != null and weh_gross > weh_klein * 0.4:
		return "Am Boss gescheitert. Räumer kratzen ihn nur, dafür brauchst du einen starken Brecher."
	if weh_gross > weh_klein:
		return "Die Großen haben dich erwischt. Ein Brecher haut sie um."
	return "Es waren zu viele. Steck mehr in einen Räumer, bis er ausrastet."

## wie: blind, raeumer, brecher, klug
func automat(wie: String, zufall: RandomNumberGenerator) -> void:
	var wahl: String = offer[zufall.randi_range(0, offer.size() - 1)]
	if wie != "blind":
		var nur := RAEUMER if wie == "raeumer" else BRECHER if wie == "brecher" else ARTEN
		var bw := -1.0
		var naechst := range(wave, mini(wave + 2, PLAN.size())).any(func(w: int) -> bool: return PLAN[w][0] == BOSS_)
		for id in offer:
			var k := num(id)
			var w := stufe_[k] + (20.0 if k in nur else 0.0)
			if wie == "klug": # erst ein Räumer bis zum Ausrasten, vor dem Boss ein Brecher, dann abwechselnd
				var r: int = RAEUMER.map(func(i: int) -> int: return stufe_[i]).max()
				var b: int = BRECHER.map(func(i: int) -> int: return stufe_[i]).max()
				var will := not raeumt(k) if r >= RAST and (b < RAST or naechst or b < r - 1) else raeumt(k)
				w = stufe_[k] + (20.0 if will else 0.0)
			if w > bw:
				bw = w
				wahl = id
	take(wahl)

class_name Dammbruch
extends Sim
## Spielbarer Versuch: erst Not, dann Dammbruch. Eigene Kampfregeln, abgetrennt vom normalen Run. Nur Friedhof, ein Aufbau, keine Bosse.
## Start: exe mit dem Merkmal "dammbruch" oder Startoption dammbruch=1.
##
## 1. Gegner kommen als Sturm: Sie stellen sich rundherum auf und rennen dann gemeinsam los. Wer dicht am Kessel steht, hält ihn fest.
## 2. Truppen treffen mit Wucht: Umgekegelte fliegen wirklich davon und reißen um, wen sie treffen. Je Stufe eine Reihe mehr.
## 3. Kipppunkt: Rastet der Rollmops aus, bricht der Damm. Danach rollt er alle auf, die er erwischt, und wer fliegt, reißt immer weiter mit.
## 4. Eskalation: Fliegt einer bei deinen Leuten vorbei, schlagen sie ihn zurück in die Horde. Jede Karte nach dem Kipppunkt
##    macht die Kugel größer, ohne Deckel. Wer nah an einer großen Kugel steht, rennt davon.
## 5. Mauer: Mit "versuch": 2 liegen nur Karten aus, die nicht zusammenpassen. Damit ist beim sechsten Sturm Schluss.
## In der Not kocht der Kessel schneller: Dann liegt mitten im Sturm eine Karte aus.

## Je Sturm: Gegner, Leben, Seiten, Kolosse
static var STURM: Array = [
	[14, 1.1, 1, 0],
	[24, 1.6, 2, 0],
	[34, 2.2, 2, 1],
	[44, 2.8, 3, 2],
	[54, 3.4, 3, 3],
	[110, 4.0, 4, 5], # der ist zu viel
	[110, 4.0, 4, 5], # derselbe noch einmal, jetzt sieht man, was sich geändert hat
	[90, 4.0, 5, 4],
	[100, 4.0, 3, 10],
	[110, 4.0, 6, 5],
	[120, 4.5, 2, 16],
	[140, 4.5, 4, 8],
	[160, 4.5, 6, 8],
	[170, 5.0, 3, 24],
	[230, 5.0, 6, 16]]
const NOT := 5 # Nummer des Sturms, der ohne Kipppunkt nicht zu halten ist
static var WEITWEG := 17.0 # so weit vom Kessel stellen sie sich auf
static var RENNT := 1.7 # so viel schneller laufen sie im Sturm
static var HAUT := 0.7 # Schaden am Kessel
static var ENG_AB := 3.0 # so viele dicht am Kessel spürt er
static var ENG_VOLL := 13.0 # und bei so vielen kommt er nicht mehr vom Fleck
static var NOT_ZEIT := 3.0 # so lange Not, bis eine Karte kommt
static var WURF: Array[float] = [0.0, 0.0, 4.0, 5.5, 8.5] # so weit fliegt ein Umgekegelter je Stufe
static var KUGEL_ZEIT := 4.4
static var KUGEL_TEMPO := 7.0
const KUGEL_VOLL := 12 # so viele kleben höchstens an der Kugel, je Karte danach mehr
const KUGEL_MEHR := 7
const SCHLAG_WEIT := 2.0 # so nah muss einer vorbeifliegen, damit ihn deine Leute zurückschlagen
const SCHLAG_PAUSE := 1.3 # Spielsekunden, je Figur
const FURCHT := 5.5 # so weit um eine große Kugel rennen alle davon
const FLUG_MAX := 60

enum { SAMMELN, STURMLAUF, LUFT }
var lage := LUFT
var uhr := 0.0 # Spielsekunden in dieser Lage
var gross := 0 # so viele waren es im laufenden Sturm
var kipp := false
var kipp_t := 0.0
var ring := -1.0 # Radius der Welle beim Dammbruch
var luftholen := 0.0 # der Augenblick zwischen Karte und Knall
var ring_ruhe := 6.0
var enge := 0.0 # 0 frei, 1 eingekeilt
var angst := 0.0 # so lange steckt er schon in der Not
var notkarten := 0
var roller: Unit # wer gerade kegelt
var geworfen := 0
var gemischt := false # der Vergleich: ein zusammengewürfelter Aufbau
var mauer := 0 # so oft ist er schon an der Mauer hängen geblieben, sie wird jedes Mal dicker
var ausbau := 0 # Karten nach dem Kipppunkt
var schlag_ab := {} # id -> ab wann er wieder zurückschlagen darf
var zurueck := 0 # nur zum Messen
var kette_best := 0
var kugeln: Array[int] = [] # nur zum Messen: so viele klebten beim Platzen
var protokoll: Array = [] # nur zum Messen: [Zeit, Ereignis, Zahl]

func _init(s: int, with_events := false, load_out := {}) -> void:
	Kesselkunst.AN = 0.0
	Skill.AN = 0.0
	COMBOS = 0.0
	DUOS = 0.0
	ANLAUF = 9.0
	gemischt = int(load_out.get("versuch", 1)) == 2
	super(s, with_events, load_out)
	place = Vector2(100000, 0)
	place_kind = ORT_BOSS
	wave_left = 100.0

func _plan_waves() -> void:
	while wave_kinds.size() < STURM.size() + 2:
		wave_kinds.append(W_ANSTURM)
		fragen.append(-1)

func boss_wave() -> int:
	return STURM.size() - 1

func last_wave() -> int:
	return STURM.size()

func wave_len() -> float: # nur für die Leiste oben
	return 100.0

func wave_name(_k: int) -> String:
	if kipp:
		return "Der Damm ist gebrochen"
	return "Sie werden immer mehr" if wave < NOT else "Die Mauer"

func win_text() -> String:
	return "Alle weggefegt!"

func _next_place() -> void:
	pass

func _tier() -> float: # die Härte steht in STURM
	return 0.0

func _drive() -> float:
	return 1.15 if kipp else 1.0

# ---------------------------------------------------------------- Karten: ein Aufbau, der nächste Schritt liegt immer aus

func deck() -> Array[String]:
	return ["t0", "t3", "t8", "l0", "l3", "l8", "s0", "s1", "s2"] if not gemischt else ["t0", "t1", "t2", "t4", "t5", "s0", "s1", "s2"]

func missing(i: int) -> Array[int]:
	if i != MOPS:
		return super(i)
	var m: Array[int] = [0, 0, 0]
	if level[MOPS] >= 2:
		m[KRAFT] = maxi(0, level[MOPS] - 1 - stat[KRAFT])
	if level[MOPS] == 3:
		m[TEMPO] = maxi(0, 1 - stat[TEMPO])
	return m

func schritt() -> String:
	if gemischt: # von allem etwas
		for id in deck():
			if available(id) and (id[0] == "s" or count[num(id)] == 0):
				return id
		return "s0"
	if count[MOPS] == 0:
		return "t8"
	if raging(MOPS):
		for id: String in ["t8", "t3", "t0", "s1", "s0", "s2"]:
			if available(id) and (id[0] != "t" or count[num(id)] < 2):
				return id
		return "t3"
	if ready(MOPS):
		return "l8"
	return "s0" if missing(MOPS)[KRAFT] > 0 else "s1"

func available(id: String) -> bool:
	return super(id) and id[0] != "f" and not (id == "t8" and count[MOPS] >= 2) # vier Kugeln reichen, mehr sieht man nicht mehr einzeln

## Für Automaten: der nächste Schritt, sonst was geht. false: nichts passt.
func nimm() -> bool:
	if offer.has(schritt()) and take(schritt()):
		return true
	for id in offer:
		if take(id):
			return true
	return false

func _deal() -> void:
	super()
	var id := schritt()
	if not offer.has(id) and available(id):
		offer[card_rng.randi_range(0, offer.size() - 1)] = id

func _learn(sort: String, i: int) -> void:
	super(sort, i)
	if kipp:
		ausbau += 1
	if record_events:
		events.append({"e": "staerker", "sort": sort, "i": i})
	if sort == "l" and i == MOPS and raging(MOPS) and not kipp:
		_kippen()

## Die XP-Leiste zeigt, wie viel vom Sturm geschafft ist. Gewählt wird danach oder mitten in der Not.
func _earn(x: float) -> float:
	return x

# ---------------------------------------------------------------- Stürme

func step() -> void:
	if paused or over:
		return
	roller = null
	super()
	if over or paused:
		return
	wave_left = 100.0
	uhr += TICK
	_eng()
	if kipp:
		kipp_t += TICK
		_welle()
	var da := 0
	for e in enemies:
		da += 0 if e.gone or e.tot else 1
	match lage:
		SAMMELN:
			if uhr > ANLAUF + (1.8 if not kipp else 0.4):
				_los()
		STURMLAUF:
			var fertig := 1.0 - da / maxf(1.0, gross)
			wave_left = 100.0 - fertig * 99.0
			earned = maxf(earned, last_at + (next_at - last_at) * minf(0.96, fertig))
			if not kipp and wave >= NOT:
				angst += TICK * enge
				if angst > NOT_ZEIT and notkarten < 4 and da > 8:
					angst = 0.0
					notkarten += 1
					_notiz("Notkarte", da)
					_karte()
			elif da <= (0.0 if wave == STURM.size() - 1 else gross * (0.4 if kipp else 0.12)) or uhr > 70.0 and wave < NOT:
				_geschafft()
			if not kipp and wave >= NOT and da <= gross * 0.1: # gehalten, obwohl nichts gekippt ist: Er kommt gleich noch einmal
				mauer += 1
				lage = LUFT
				uhr = 0.0
				_karte()
		LUFT:
			if uhr > (1.0 if wave == 0 or kipp else 2.5):
				_aufstellen()

func _karte() -> void:
	earned = next_at
	_offer()

func _geschafft() -> void:
	_notiz("geschafft", int(hp / max_hp * 100.0))
	if wave >= STURM.size() - 1:
		over = true
		won = true
		return
	wave += 1
	lage = LUFT
	uhr = 0.0
	wave_left = 100.0
	if not kipp or wave % 2 == 1: # danach soll es rollen, nicht dauernd anhalten
		_karte()

func _notiz(was: String, n := 0) -> void:
	protokoll.append([snappedf(time, 0.1), was, n, wave, kills])

func _aufstellen() -> void:
	var s: Array = STURM[wave].duplicate()
	if not kipp and wave >= NOT:
		s[0] = int(s[0] * (1.0 + 0.5 * mauer))
		s[1] *= 1.0 + 0.4 * mauer
		s[3] += 3 * mauer
	gross = 0
	for e in enemies:
		gross += 0 if e.gone else 1
	lage = SAMMELN
	uhr = 0.0
	_notiz("kommt", s[0])
	var a := heading + rng.randf_range(-0.5, 0.5)
	var seiten: int = s[2]
	for i in seiten:
		var n: int = s[0] / seiten + (1 if i < int(s[0]) % seiten else 0)
		var k: int = s[3] / seiten + (1 if i < int(s[3]) % seiten else 0)
		_reihe(a + i * TAU / seiten, n, k, s[1])
		gross += n

## Eine Schar an einer Seite: breite Reihen im Bogen um den Kessel
func _reihe(a: float, n: int, dicke: int, leben: float) -> void:
	var dir := Vector2.from_angle(a)
	var p := _new_pack(kp + dir * WEITWEG, 0)
	p.patience = 10000.0
	var breit := clampi(roundi(sqrt(n) * 1.7), 4, 11)
	for i in n:
		var e := _spawn(KOLOSS if i < dicke else SCHLAEGER, p.pos, p)
		e.max_hp *= leben
		e.hp = e.max_hp
		e.frage = -1
		var r := WEITWEG + i / breit * 1.35
		var j := (i % breit - (mini(breit, n) - 1) * 0.5) * 1.15 + (0.5 if i / breit % 2 else 0.0)
		e.off = Vector2.from_angle(a + j / WEITWEG) * (r + rng.randf_range(-0.25, 0.25)) - dir * WEITWEG
		e.pos = p.pos + e.off
		e.prev = e.pos
	_kommt(p)

func _los() -> void:
	lage = STURMLAUF
	uhr = 0.0
	angst = 0.0
	_notiz("los", gross)
	for p in packs:
		if not p.attack:
			p.attack = true
			if record_events and p.n > 0:
				events.append({"e": "alarm", "pos": p.pos})

func _spawning() -> void:
	pass

func _packs() -> void: # wer sich aufgestellt hat, wandert mit, bis es losgeht
	super()
	for p in packs:
		if not p.attack and p.kommt <= 0.0:
			p.pos += kp - kp_prev
			p.goal = p.pos

func _eile(e: Unit) -> float:
	return (RENNT if e.pack != null and e.pack.attack else 1.0) * (1.25 if e.kind == KOLOSS else 1.0)

# ---------------------------------------------------------------- Not: eingekeilt

func _eng() -> void:
	var n := 0.0
	var druck := Vector2.ZERO
	for e in enemies:
		var d := kp - e.pos
		if e.air <= 0.0 and e.an == null and not e.gone and d.length_squared() < 20.0:
			n += 1.0 if e.kind != KOLOSS else 3.0
			druck += d.normalized()
	enge = lerpf(enge, clampf((n - ENG_AB) / (ENG_VOLL - ENG_AB), 0.0, 1.0), 0.06)
	kp += druck.limit_length(4.0) * 0.12 * TICK # sie schieben ihn herum
	if kipp:
		return
	for list: Array[Unit] in [troops, minions]: # und drängen deine Leute an ihn heran
		for u in list:
			if u.dead > 0.0 or u.air > 0.0 or u.gone or FLYING[u.kind] or u.kind == MOPS and u.hold > 0.0:
				continue
			var weg := Vector2.ZERO
			for e in enemies:
				var d := u.pos - e.pos
				if e.air <= 0.0 and d.length_squared() < 2.9:
					weg += d.normalized()
			if weg.length_squared() > 0.5:
				u.pos += weg.limit_length(4.0) * (0.25 if u.kind == GOLEM else 0.55) * TICK
				_around(u, KETTLE_R + 0.4)

func _walk() -> void:
	super()
	kp = kp_prev.lerp(kp, 1.0 - enge)

func _hurt_kettle(k: int, dmg: float) -> void:
	dmg *= HAUT / clampf(0.15 + 0.85 * time / GRACE, 0.0, 1.0) # keine Schonfrist
	var l := hp / max_hp
	if kipp:
		dmg *= 0.0 if luftholen > 0.0 else 0.6
	elif wave < NOT: # die ersten Stürme tun weh, beenden aber keinen Versuch
		dmg *= 0.6 * clampf((l - 0.25) / 0.4, 0.0, 1.0)
	else: # solange noch eine Karte aus der Not kommen kann, geht es knapp aus
		dmg *= 1.9 * (clampf((l - 0.1) / 0.25, 0.0, 1.0) if notkarten < 4 else 1.0)
	super(k, dmg)

# ---------------------------------------------------------------- Wucht: wer getroffen wird, fliegt

## Wirft einen Gegner im Bogen. tot: Er steht nicht mehr auf. glied: der wievielte in der Kette.
func werfen(e: Unit, dir: Vector2, weit: float, tot: bool, glied: int) -> void:
	if e.gone or e.air > 0.0 or e.an != null or e.emerge > 0.0 and e.anlauf <= 0.0:
		return
	if e.kind == KOLOSS:
		weit *= 0.6
	e.tot = tot
	e.glied = glied
	e.umgerissen = 0
	e.anlauf = 0.0
	e.shove_t = 0.0
	e.hoehe = clampf(weit * (0.5 if tot else 0.33), 0.7, 6.0)
	geworfen += 1
	kette_best = maxi(kette_best, glied)
	_fling(e, e.pos, e.pos + dir.normalized() * weit, clampf(weit / 6.5, 0.55, 1.5))
	if e.slot < mini(spots.size(), enemies.size()) and enemies[e.slot] == e:
		spots[e.slot] = Vector2.INF
	if record_events:
		events.append({"e": "wurf", "id": e.id, "pos": e.pos, "glied": glied, "tot": tot})

func _enemy(e: Unit) -> void:
	if e.an != null:
		if e.an.gone or e.an.dead > 0.0:
			e.an = null
		return
	if e.air > 0.0:
		_fliegt(e)
		return
	if kipp and _rennt_weg(e):
		return
	super(e)

## Nichts wie weg von der großen Kugel
func _rennt_weg(e: Unit) -> bool:
	if e.kind != SCHLAEGER or e.emerge > 0.0 or e.anlauf > 0.0 or e.stun > 0.0 or e.shove_t > 0.0:
		return false
	for u in troops:
		if u.kind != MOPS or u.hold <= 0.0 or u.dead > 0.0:
			continue
		var weg := e.pos - u.pos
		var r := FURCHT + kugel_r(0)
		if weg.length_squared() < r * r and u.vel.dot(weg) > 0.0:
			e.pos += (weg.normalized() + Vector2.from_angle(e.id * 2.4 + time * 6.0) * 0.5) * 3.6 * TICK
			_around(e, KETTLE_R + 0.6)
			e.target = null
			return true
	return false

func _fliegt(e: Unit) -> void:
	_glide(e)
	_around(e, KETTLE_R + 0.6)
	var k := 1.0 - e.air / e.air_t
	var tief := e.hoehe * sin(clampf(k, 0.0, 1.0) * PI) < 1.9
	if k > 0.5 and tief and level[MOPS] >= 2 and _zurueckschlagen(e):
		return
	var satt := (4 if e.kind == KOLOSS else 2) if kipp else 1
	if tief and e.umgerissen < satt and k > 0.08:
		var r := 1.1 + (0.5 if e.kind == KOLOSS else 0.0)
		for o in enemies:
			if o != e and not o.gone and o.air <= 0.0 and o.an == null and o.emerge <= 0.0 and o.pos.distance_squared_to(e.pos) < r * r:
				_kracht(e, o)
				if e.umgerissen >= satt:
					break
	if e.air > 0.0:
		return
	if e.tot:
		_aus(e, "fladen")
	else: # rappelt sich gleich wieder auf
		e.stun = 1.1
		_schaden(e, e.max_hp * 0.12)

## Fliegt einer tief an deinen Leuten vorbei, geht er zurück in die Horde, und die Kette fängt von vorn an.
func _zurueckschlagen(e: Unit) -> bool:
	for u in troops:
		if u.kind != SKELETT and u.kind != GOLEM or u.dead > 0.0 or u.air > 0.0 or schlag_ab.get(u.id, 0.0) > time:
			continue
		if u.pos.distance_squared_to(e.pos) > SCHLAG_WEIT * SCHLAG_WEIT:
			continue
		var t := _densest(u.pos, 14.0)
		if t == null:
			return false
		schlag_ab[u.id] = time + SCHLAG_PAUSE / _haste()
		zurueck += 1
		_swinging(u)
		var glied := e.glied + 1
		e.air = 0.0
		var hin := t.pos - u.pos
		werfen(e, hin, clampf(hin.length() + 1.5, 3.0, 13.0 if kipp else 6.0), e.tot or kipp, glied)
		if record_events:
			events.append({"e": "zurueck", "id": u.id, "opfer": e.id, "pos": e.pos})
		return true
	return false

## Zwei krachen ineinander: Der eine fällt, der andere fliegt weiter.
func _kracht(e: Unit, o: Unit) -> void:
	e.umgerissen += 1
	var flug := e.goal - e.from
	var dir := flug.normalized().lerp((o.pos - e.pos).normalized(), 0.45)
	var weit := flug.length() * (0.86 if kipp else 0.7)
	if record_events:
		events.append({"e": "kracht", "pos": (e.pos + o.pos) * 0.5, "glied": e.glied + 1, "a": e.id, "b": o.id})
	if kipp:
		if weit > 2.4:
			werfen(o, dir.rotated(rng.randf_range(-0.35, 0.35)), weit, true, e.glied + 1)
		else:
			_aus(o, "fladen")
	else:
		var hieb := _troop_dmg(MOPS) * 0.7
		if e.glied + 1 < level[MOPS]:
			werfen(o, dir, weit, hieb >= o.hp, e.glied + 1)
			if not o.tot:
				_schaden(o, hieb)
		else:
			o.stun = 0.8
			_shove(o, dir, 1.0)
			_schaden(o, hieb)
	# der Fliegende plumpst herunter
	if e.umgerissen >= (2 if kipp else 1) and e.kind != KOLOSS:
		_fling(e, e.pos, e.pos + dir * 0.9, 0.4)
		e.hoehe = 0.6

func _schaden(e: Unit, dmg: float) -> void:
	super._hurt(e, dmg, SRC_MOPS)

## Das Ende eines Gegners, art sagt dem Bild, wie es aussieht.
func _aus(e: Unit, art: String) -> void:
	if e.gone:
		return
	if record_events:
		events.append({"e": "ende", "id": e.id, "art": art})
	e.air = 0.0
	super._hurt(e, e.max_hp * 100.0, SRC_MOPS)

func _hurt(e: Unit, dmg: float, src: int) -> void:
	if e.gone or e.air > 0.0 or e.an != null:
		return
	if src == SRC_MOPS and roller != null and level[MOPS] >= 2:
		var tot := dmg >= e.hp
		if not tot:
			super(e, dmg, src)
			if e.gone:
				return
		var quer := 0.55 if roller.vel.cross(e.pos - roller.pos) > 0.0 else -0.55
		werfen(e, roller.vel.rotated(quer), WURF[level[MOPS]], tot, 0)
		return
	if src == SRC_GOLEM and not in_dot: # seine Faust macht platt oder schleudert weg
		if dmg >= e.hp:
			_aus(e, "fladen")
			return
		super(e, dmg, src)
		var von := kp
		var bd := INF
		for g in golems:
			var d := g.pos.distance_squared_to(e.pos)
			if d < bd:
				bd = d
				von = g.pos
		if not e.gone:
			werfen(e, e.pos - von, 3.2 if not kipp else 6.0, kipp, 0)
		return
	super(e, dmg, src)

func _spots() -> void:
	super()
	for i in enemies.size():
		if enemies[i].air > 0.0 or enemies[i].an != null:
			spots[i] = Vector2.INF
			crowd[i] = Vector2.INF

func _separate(list: Array[Unit]) -> void:
	super(list.filter(func(u: Unit) -> bool: return u.an == null))

# ---------------------------------------------------------------- Kipppunkt

func _kippen() -> void:
	kipp = true
	drive = _drive()
	ANLAUF = 6.5
	luftholen = 1.3
	_notiz("KIPPT", int(hp / max_hp * 100.0))
	for e in enemies: # alle halten den Atem an, bis die Karten weg sind
		e.stun = maxf(e.stun, 1.4)
	for u in troops:
		if u.kind == MOPS:
			_arrive(u)
			u.cd = 0.5 + 0.5 * u.slot
			u.hold = 0.0

## Vom Kessel aus fegt es alle weg, die ihn bedrängen. Wer nah ist, reißt die dahinter mit.
func _welle() -> void:
	if luftholen > 0.0:
		luftholen -= TICK
		if luftholen <= 0.0:
			ring = KETTLE_R
			if record_events:
				events.append({"e": "dammbruch"})
		return
	ring_ruhe -= TICK
	if ring < 0.0:
		if enge > 0.5 and ring_ruhe <= 0.0: # wer ihn jetzt noch einkeilt, fliegt
			ring = KETTLE_R
			ring_ruhe = 6.0
			_notiz("noch einmal", enemies.size())
			if record_events:
				events.append({"e": "druck", "pos": kp})
		return
	ring += 15.0 * TICK
	for e in enemies:
		var d := e.pos.distance_to(kp)
		if d < ring and e.air <= 0.0 and not e.gone:
			werfen(e, (e.pos - kp).rotated(rng.randf_range(-0.25, 0.25)), rng.randf_range(6.5, 10.0), d < 6.5, 0)
	if ring > 11.0:
		ring = -1.0

func _roller(u: Unit) -> void:
	roller = u
	if kipp:
		_kugel(u)
	else:
		super(u)
	roller = null

func geklebt(u: Unit) -> Array[Unit]:
	return enemies.filter(func(e: Unit) -> bool: return e.an == u and not e.gone)

func kugel_r(n: int) -> float:
	return (1.7 + 0.07 * n) * (1.0 + 0.16 * ausbau)

## Nach dem Kipppunkt: Er rollt durch die ganze Horde, wer kleben bleibt, macht die Kugel größer, die anderen fliegen. Am Ende platzt sie auseinander.
func _kugel(u: Unit) -> void:
	if u.hold <= 0.0:
		if u.cd > 0.0:
			return
		var t := _densest(kp, 17.0)
		if t == null:
			_go(u, _post(u), 4.0)
			return
		u.hold = KUGEL_ZEIT
		u.vel = (t.pos - u.pos).normalized() * KUGEL_TEMPO
		u.done = {}
		u.burn_t = 0.0
		_swinging(u)
		if record_events:
			events.append({"e": "roll", "id": u.id, "pos": u.pos})
		return
	u.hold -= TICK
	if (tick + u.id) % 4 == 0 or u.target == null or u.target.gone or u.target.air > 0.0 or u.target.an != null:
		u.target = _dichteste(u)
	if u.target != null:
		var a := rotate_toward(u.vel.angle(), (u.target.pos - u.pos).angle(), 3.2 * TICK)
		u.vel = Vector2.from_angle(a) * KUGEL_TEMPO
	u.pos += u.vel * TICK
	_around(u, KETTLE_R + 1.4)
	var dran := geklebt(u)
	var r := kugel_r(dran.size())
	var gezaehlt: Dictionary = u.done
	for e in enemies:
		if e.gone or e.air > 0.0 or e.an != null or e.emerge > 0.0:
			continue
		var reich := r + E_SIZE[e.kind] * 0.7
		if e.pos.distance_squared_to(u.pos) > reich * reich:
			continue
		gezaehlt[e.id] = true
		if e.kind != KOLOSS and dran.size() < KUGEL_VOLL + KUGEL_MEHR * ausbau and gezaehlt.size() % 4 != 0:
			e.an = u
			e.tot = true
			e.anlauf = 0.0
			e.shove_t = 0.0
			e.platz = dran.size()
			dran.append(e)
			if record_events:
				events.append({"e": "klebt", "id": e.id, "pos": e.pos})
		else:
			var quer := 0.8 if u.vel.cross(e.pos - u.pos) > 0.0 else -0.8
			werfen(e, u.vel.rotated(quer * rng.randf_range(0.5, 1.2)), rng.randf_range(0.8, 1.2) * WURF[4] * (1.0 + 0.06 * ausbau), true, 0)
	roll_best = maxi(roll_best, gezaehlt.size())
	for e in dran:
		e.pos = u.pos
	if u.hold > 0.0:
		return
	u.hold = 0.0
	u.cd = 1.1 / _haste()
	kugeln.append(dran.size())
	if record_events:
		events.append({"e": "birst", "pos": u.pos, "n": dran.size()})
	for i in dran.size():
		var e := dran[i]
		e.an = null
		werfen(e, Vector2.from_angle(i * TAU / dran.size() + rng.randf() * 0.4), rng.randf_range(5.5, 9.0), true, 0)

## Wohin es sich zu rollen lohnt: nah und voll, lieber nach vorn als zurück
func _dichteste(u: Unit) -> Unit:
	var best: Unit = null
	var bs := 0.0
	for i in spots.size():
		if spots[i] == Vector2.INF or i % 2 != tick % 2:
			continue
		var d := spots[i].distance_to(u.pos)
		var dk := spots[i].distance_to(kp)
		if d > 24.0 or dk > 17.0: # im Bild bleiben
			continue
		var s := (_crowd(spots[i], 3.0) + 1.0) / (4.0 + d) * (1.4 if u.vel.dot(spots[i] - u.pos) > 0.0 else 0.8) / (1.0 + dk * dk * 0.008)
		if s > bs:
			bs = s
			best = enemies[i]
	return best

## Warum es an der Mauer nicht weiterging
func defeat_reason() -> Dictionary:
	var r := super()
	r.frage = -1
	r.helfer = []
	r.tip = "Lauter Einzelkämpfer. Keiner macht den anderen stärker, so kommt niemand durch die Mauer." if gemischt else "Deine Truppen waren noch nicht aufeinander eingespielt. Eine Art ganz groß machen bricht die Mauer."
	return r

class_name Schmelze
extends Kern
## Versuch "Verschmelzen im Kessel": wenige Figuren, dafür werden aus zweien eine bessere.
##
## 1er: acht einzelne Truppen, schwach. 2er: zwei passende verschmelzen im Kessel zu einer der sieben Mischungen, die räumt gut.
## 3er: je zwei verschiedene 2er ergeben einen Superstar, 21 Kombis. Er haut auf die Art des einen zu und dort, wo es traf, gleich noch einmal auf die Art des anderen.
## Jede Figur hat eine Zahl: so viele Kleine haut sie mit einem Schlag um, und so viel (mal WUCHT_) verliert ein Großer.
## Die Wette: Was im Kessel kocht, fehlt solange auf dem Feld. Es kocht immer nur ein Gericht, und es sind höchstens PLAETZE Figuren dabei.
##
## Stürme, Topf, Gegner und Ende kommen aus kern.gd. Start: schmelze.tscn, Merkmal "schmelze".

const PLAETZE := 4
const EINER: Array[int] = [SKELETT, GOLEM, IRRLICHT, KRAEHEN, GEIST, FEUER, MOPS, HASE]
const REZEPTE: Array[int] = [0, 2, 3, 5, 6, 7, 10] # Zeilen aus MIX
enum { STAMPF, KETTE, GASSE, KEGEL, REIGEN, HEBEN, STRAHLEN } # wie einer zuhaut
const ART := {KNOCHEN: STAMPF, GEWITTER: KETTE, RITTER: GASSE, DRACHE: KEGEL, ABRISS: REIGEN, POLTER: HEBEN, DISCO: STRAHLEN,
	SKELETT: REIGEN, GOLEM: STAMPF, IRRLICHT: KETTE, KRAEHEN: GASSE, GEIST: HEBEN, FEUER: KEGEL, MOPS: GASSE, HASE: STRAHLEN}
## Je Art: Pause zwischen zwei Schlägen, Wucht gegen Große, so nah geht er ran
static var TAKT: Array[float] = [1.5, 1.2, 1.4, 1.2, 1.6, 1.7, 1.3]
static var WUCHT_: Array[float] = [2.2, 0.8, 1.6, 1.2, 1.9, 1.0, 0.7]
const RAN: Array[float] = [1.4, 6.0, 4.0, 4.2, 1.8, 5.0, 3.0]
static var ZAHL_1 := 2.0
static var MAL_2 := 4.0 # Summe der Zutaten mal so viel
static var MAL_3 := 2.5
static var FUTTER: Array[float] = [0.5, 0.4, 0.3] # so viel vom Anfangswert bringt eine Portion einem 1er, 2er, 3er
const SATT: Array[int] = [2, 3, 4] # so viele Portionen passen hinein
static var KOCHT: Array[float] = [0.0, 7.0, 11.0] # Spielsekunden

const VORN := {KNOCHEN: "Knochen", GEWITTER: "Gewitter", RITTER: "Geister", DRACHE: "Drachen", ABRISS: "Abriss", POLTER: "Polter", DISCO: "Disco"}
const HINTEN := {KNOCHEN: "Koloss", GEWITTER: "Schwarm", RITTER: "Ritter", DRACHE: "Drache", ABRISS: "Birne", POLTER: "Geist", DISCO: "Kugel"}

class Held:
	var u: Unit
	var kind := 0 # wer unten steht und zuerst zuhaut
	var zwei := -1 # wer obendrauf reitet, nur beim 3er
	var zahl := 2.0
	var basis := 2.0
	var gegessen := 0
	var platz := 0
	var landet := false
	var nach: Array = [] # zweiter Schlag des Superstars: [wann, wo]
	func rang() -> int:
		return 2 if zwei >= 0 else 1 if kind >= Sim.KNOCHEN else 0

var band: Array[Held] = []
var topf := {} # was gerade kocht: a, b (Held), kind, zwei, zahl, t, dauer
var ring_bis := 0.0
var fusionen := 0
var stars := 0

func _init(s: int, with_events := false, _load := {}) -> void:
	PLAN = [
		[STURM_, 45, 0, 0, 2, 24.0, 2.6],
		[STURM_, 130, 0, 0, 3, 36.0, 2.4],
		[STURM_, 280, 2, 60, 4, 46.0, 2.2],
		[MAUER_, 600, 1, 110, 6, 40.0, 1.4],
		[BOSS_, 260, 0, 0, 3, 90.0, 1.8],
		[STURM_, 850, 8, 280, 4, 46.0, 2.7],
		[STURM_, 1200, 13, 400, 5, 50.0, 2.6],
		[STURM_, 1700, 19, 680, 6, 52.0, 2.9],
		[MAUER_, 3000, 8, 900, 9, 48.0, 3.2],
		[BOSS_, 1500, 6, 1000, 5, 110.0, 2.2]]
	KARTE_BEI = [6, 18, 36, 62, 100, 150, 215, 300, 410, 550, 720, 920, 1150, 1420, 1720, 2050, 2400, 2780, 3200, 3650, 4150, 4700, 5300, 5950, 6650, 7400, 8200]
	BOSS_HAT = [2800.0, 31000.0]
	DA_MAX = 340
	super(s, with_events, _load)
	stufe_.fill(0)

func raging(_i: int) -> bool:
	return false

func mass(_k: int) -> float:
	return 1.0

func hitze() -> int:
	return 3 if stars > 0 else 2 if fusionen > 0 else 1

# ---------------------------------------------------------------- Wer ist dabei

func _dazu(k: int) -> void:
	_neu(k, -1, ZAHL_1)

func _neu(k: int, zwei: int, zahl_: float) -> Held:
	var h := Held.new()
	h.kind = k
	h.zwei = zwei
	h.zahl = zahl_
	h.basis = zahl_
	var belegt := band.map(func(q: Held) -> int: return q.platz)
	while h.platz in belegt:
		h.platz += 1
	count[k] = 1
	level[k] = 1
	_add_body(k, 0, true)
	h.u = troops[-1]
	h.u.goal = _heim(h)
	band.append(h)
	return h

func held(id: int) -> Held:
	for h in band:
		if h.u.id == id:
			return h
	return null

func einer(k: int) -> Held:
	for h in band:
		if h.kind == k and h.zwei < 0:
			return h
	return null

func _weg(h: Held) -> void:
	band.erase(h)
	troops.erase(h.u)
	if einer(h.kind) == null:
		count[h.kind] = 0

func frei_() -> int:
	return PLAETZE - band.size() - (0 if topf.is_empty() else 1)

static func name_von(kind: int, zwei := -1) -> String:
	return T_NAMES[kind] if zwei < 0 else "%s-%s" % [VORN[zwei], HINTEN[kind]]

## Was mit dieser Truppe eine Mischung ergibt: [Partner, Mischung]
static func passt(k: int) -> Array:
	var out: Array = []
	for i in REZEPTE:
		if k in MIX[i]:
			out.append([MIX[i][0] if MIX[i][1] == k else MIX[i][1], KNOCHEN + i])
	return out

# ---------------------------------------------------------------- Karten: n neu, s stärker, m verschmelzen zum 2er, z verschmelzen zum 3er

func _offer() -> void:
	player_level += 1
	level_times.append(time)
	offer = []
	var zu: Array[String] = []
	if topf.is_empty():
		var z: Array[String] = []
		for a in band:
			for b in band:
				if a.rang() == 1 and b.rang() == 1 and a.zahl >= b.zahl and a != b and not "z%d_%d" % [b.kind, a.kind] in z:
					z.append("z%d_%d" % [a.kind, b.kind])
		var m: Array[String] = []
		for i in REZEPTE:
			var da: int = MIX[i].filter(func(k: int) -> bool: return einer(k) != null).size()
			if einer(KNOCHEN + i) == null and (da == 2 or da == 1 and frei_() <= 0):
				m.append("m%d" % i)
		_mischeln(z)
		_mischeln(m)
		zu = z.slice(0, 1) + m.slice(0, 2 - mini(1, z.size()))
	offer.append_array(zu)
	var neue: Array[String] = []
	if frei_() > 0:
		var los: Array = []
		for k in EINER:
			if einer(k) == null and (topf.is_empty() or topf.zwei >= 0 or not k in MIX[topf.kind - KNOCHEN]):
				var w := 1
				for p: Array in passt(k):
					if einer(p[0]) != null and einer(p[1]) == null:
						w = 5
				for i in w:
					los.append("n%d" % k)
		while not los.is_empty() and neue.size() < 2:
			var id: String = los[card_rng.randi_range(0, los.size() - 1)]
			neue.append(id)
			los = los.filter(func(q: String) -> bool: return q != id)
	var satt: Array[Held] = band.duplicate()
	satt.sort_custom(func(a: Held, b: Held) -> bool: return a.zahl > b.zahl)
	var stark: Array[String] = []
	for h in satt:
		if h.gegessen < SATT[h.rang()]:
			stark.append("s%d" % h.u.id)
	for i in 6: # abwechselnd auffüllen
		var q := neue if i % 2 == 0 else stark
		if offer.size() < 3 and not q.is_empty():
			offer.append(q.pop_front())
	for q in stark:
		if offer.size() < 3:
			offer.append(q)
	if offer.is_empty(): # alle satt, alles kocht: dann eben noch ein Happen
		offer.append("s%d" % satt[0].u.id)
	paused = true

func _mischeln(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := card_rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t

## Was eine Karte bringt: kind, zwei, vorher, nachher, a, b (Zutaten als Helden oder null), dauer
func karte(id: String) -> Dictionary:
	match id[0]:
		"n":
			return {"kind": int(id.substr(1)), "zwei": -1, "nachher": ZAHL_1}
		"s":
			var h := held(int(id.substr(1)))
			return {"kind": h.kind, "zwei": h.zwei, "vorher": h.zahl, "nachher": h.zahl + h.basis * FUTTER[h.rang()], "a": h}
		"m":
			var i := int(id.substr(1))
			var a := einer(MIX[i][0])
			var b := einer(MIX[i][1])
			return {"kind": KNOCHEN + i, "zwei": -1, "a": a, "b": b, "ka": MIX[i][0], "kb": MIX[i][1], "dauer": KOCHT[1],
				"nachher": ((a.zahl if a else ZAHL_1) + (b.zahl if b else ZAHL_1)) * MAL_2}
	var p := id.substr(1).split("_")
	var x := einer(int(p[0]))
	var y := einer(int(p[1]))
	return {"kind": x.kind, "zwei": y.kind, "a": x, "b": y, "ka": x.kind, "kb": y.kind, "dauer": KOCHT[2], "nachher": (x.zahl + y.zahl) * MAL_3}

func take(id: String) -> bool:
	if not can_take(id):
		return false
	var was := karte(id)
	taken += 1
	paused = false
	match id[0]:
		"n":
			_neu(was.kind, -1, was.nachher)
		"s":
			was.a.zahl = was.nachher
			was.a.gegessen += 1
			if record_events:
				events.append({"e": "futter", "id": was.a.u.id})
		_:
			var weg: Array[int] = []
			for h: Held in [was.a, was.b]:
				if h != null:
					weg.append(h.u.id)
					_weg(h)
			topf = {"kind": was.kind, "zwei": was.zwei, "ka": was.ka, "kb": was.kb, "zahl": was.nachher, "t": 0.0, "dauer": was.dauer}
			if record_events:
				events.append({"e": "kocht", "ids": weg})
	verlauf.append([snappedf(time, 1.0), wave + 1, id[0], name_von(was.kind, was.zwei), roundi(was.nachher), roundi(hp / 10.0)])
	if extra_picks > 0:
		extra_picks -= 1
		_offer()
	return true

# ---------------------------------------------------------------- Ablauf

func step() -> void:
	if paused or over:
		return
	super()
	if over:
		return
	if not topf.is_empty():
		topf.t += TICK
		if topf.t >= topf.dauer:
			_deckel_auf()

func _deckel_auf() -> void:
	var h := _neu(topf.kind, topf.zwei, topf.zahl)
	topf = {}
	fusionen += 1
	stars += 1 if h.zwei >= 0 else 0
	kipp = true
	var ziel := _densest(kp, 11.0)
	h.landet = true
	if ziel != null:
		h.u.goal = ziel.pos
	_fling(h.u, kp, h.u.goal, 1.1)
	h.u.hoehe = 6.0
	if record_events:
		events.append({"e": "deckel", "id": h.u.id, "star": h.zwei >= 0})

func _landung(h: Held) -> void:
	h.landet = false
	herde.clear()
	herde.append(h.u.pos)
	ring = 0.8
	ring_bis = 14.0 if h.zwei >= 0 else 7.0
	nachhall = 0.8
	knall_n = 0
	if record_events:
		events.append({"e": "landet", "id": h.u.id, "pos": h.u.pos, "r": ring_bis, "kind": h.kind, "zwei": h.zwei})

func _welle() -> void:
	nachhall -= TICK
	if ring < 0.0:
		return
	ring += 16.0 * TICK
	for e in enemies:
		if frei(e) and e.pos.distance_squared_to(herde[0]) < ring * ring:
			if e.kind == SCHLAEGER:
				_um(e, herde[0], rng.randf_range(7.0, 13.0))
				knall_n += 1
			elif e.stun <= 0.0 and e.kind == KOLOSS:
				e.stun = 1.2
	if ring > ring_bis:
		ring = -1.0

# ---------------------------------------------------------------- Kämpfen: jeder hat seinen Platz, keiner steht auf dem anderen

func _heim(h: Held) -> Vector2:
	return kp + Vector2.from_angle(heading + 0.6 + h.platz * TAU / PLAETZE + 0.2 * sin(time * 0.4 + h.platz)) * (5.2 + 0.8 * h.rang())

func _kaempfe(u: Unit) -> void:
	var h := held(u.id)
	if h == null:
		return
	if u.air > 0.0:
		_glide(u)
		if u.air <= 0.0 and h.landet:
			_landung(h)
		return
	u.cd -= TICK
	if not h.nach.is_empty() and h.nach[0] <= time:
		_haue(h, ART[h.zwei], h.nach[1], h.zahl, true)
		h.nach = []
	var a: int = ART[h.kind]
	var heim := _heim(h)
	if (tick + u.id) % 4 == 0 or u.target == null or u.target.gone or u.target.air > 0.0:
		u.target = _wen(h, heim)
	var t := u.target
	var tempo := 7.0 + 1.5 * h.rang()
	if t == null:
		_geht(u, heim, tempo * 0.6)
	else:
		var ran := RAN[a] + (2.4 if is_boss(t.kind) else 0.8 if t.kind == KOLOSS else 0.0)
		var ziel := t.pos if a in [STAMPF, REIGEN] else t.pos.lerp(heim, 0.35)
		if t.kind != SCHLAEGER: # um einen Großen stellen sie sich herum, statt aufeinander
			ziel = t.pos + (heim - t.pos).normalized().rotated((h.platz - 1.5) * 0.45) * ran
		var d := u.pos.distance_to(t.pos)
		if d > ran or t.kind != SCHLAEGER and u.pos.distance_to(ziel) > 0.8:
			var von := u.pos
			_geht(u, ziel, tempo)
			u.vel = u.pos - von
			d = u.pos.distance_to(t.pos)
		if u.cd <= 0.0 and d <= ran + 1.2:
			u.cd = TAKT[a] * (1.0 if h.rang() > 0 else 1.15)
			_swinging(u)
			_haue(h, a, t.pos, h.zahl, false)
			if h.zwei >= 0:
				h.nach = [time + 0.35, t.pos]
	for q in band: # Platz lassen
		if q != h and q.u.air <= 0.0:
			var weg := u.pos - q.u.pos
			var soll := 2.6 + 0.7 * (h.rang() + q.rang())
			if weg.length_squared() < soll * soll:
				u.pos += (weg.normalized() if weg.length_squared() > 0.01 else Vector2.from_angle(u.id)) * minf(8.0 * TICK, soll - weg.length())
	_im_bild(u)

## Niemand läuft aus dem Bild
func _im_bild(u: Unit) -> void:
	_around(u, KETTLE_R + 1.2)
	u.pos = kp + (u.pos - kp).limit_length(9.5)
	u.pos.y = minf(u.pos.y, kp.y + 7.5)

## Großen und Boss nimmt er sich vor, wenn sie nah sind, sonst den dichtesten Haufen auf seiner Seite.
func _wen(h: Held, heim: Vector2) -> Unit:
	var best: Unit = null
	var bd := 12.0 * 12.0
	for e in enemies:
		if e.kind != SCHLAEGER and not e.gone and e.air <= 0.0 and e.emerge <= 0.0:
			var d := e.pos.distance_squared_to(kp) + 0.5 * e.pos.distance_squared_to(heim)
			if d < bd:
				bd = d
				best = e
	if best != null and (WUCHT_[ART[h.kind]] > 1.1 or enge < 0.35):
		return best
	var t := _densest(heim, 7.0)
	if t == null:
		t = _nearest(kp, 13.0)
	return t if t != null else best

## Ein Schlag. zweit: der des Reiters, er kommt nicht von der Figur aus, sondern von da, wo es eben traf.
func _haue(h: Held, a: int, ort: Vector2, zahl_: float, zweit: bool) -> void:
	var u := h.u
	var n := maxi(1, roundi(zahl_))
	var w := sqrt(n)
	var von := ort if zweit else u.pos
	var dir := ort - u.pos
	dir = dir.normalized() if dir.length_squared() > 0.01 else Vector2.RIGHT
	var mitte := ort
	var r := 1.8 + 0.6 * w
	var breit := 0.0
	match a:
		REIGEN:
			mitte = von
			r = 2.4 + 0.65 * w
		KETTE:
			r = 2.5 + 0.8 * w
		GASSE:
			r = 5.0 + 1.0 * w
			breit = 0.9 + 0.13 * w
			mitte = von - dir * 1.0
		KEGEL:
			r = 4.2 + 0.9 * w
			mitte = von - dir * (1.5 if zweit else 0.0)
		STRAHLEN:
			r = 4.0 + 1.0 * w
			breit = 0.55 + 0.07 * w
			mitte = von
	var weit: Array[Vector2] = []
	var strahl := time * 1.3
	for i in spots.size():
		var q := spots[i] - mitte
		var d := q.length()
		if d > r + (2.4 if enemies[i].kind != SCHLAEGER else 0.0):
			continue
		var drin := true
		match a:
			GASSE:
				drin = q.dot(dir) > -0.5 and absf(q.cross(dir)) < breit
			KEGEL:
				drin = d < 1.5 or absf(q.angle_to(dir)) < 0.62
			STRAHLEN:
				var s := fposmod(q.angle() - strahl + TAU / 12.0, TAU / 6.0) - TAU / 12.0
				drin = d < 1.6 or absf(sin(s)) * d < breit
		if drin or enemies[i].kind != SCHLAEGER and d < 5.0:
			weit.append(Vector2(d, i))
	weit.sort()
	var orte := PackedVector2Array()
	var um := 0
	var gross_ := false
	for v in weit:
		var e := enemies[int(v.y)]
		if e.kind == SCHLAEGER:
			if um >= n:
				continue
			um += 1
			orte.append(e.pos)
			_treffer(e, 1.0, u, rng.randf_range(3.5, 7.5) + 0.03 * minf(n, 120))
			if a == HEBEN and e.air > 0.0:
				e.hoehe = rng.randf_range(4.0, 7.5)
		elif not gross_: # nur einer je Schlag
			gross_ = true
			_treffer(e, n * WUCHT_[a], u, 9.0)
	bester = maxi(bester, um)
	if a == GASSE and not zweit: # er reitet selbst durch
		u.pos += dir * minf(r * 0.6, 7.0)
		_im_bild(u)
	if record_events:
		events.append({"e": "hau", "art": a, "kind": h.kind if not zweit else h.zwei, "id": u.id, "pos": von, "mitte": mitte, "dir": dir, "r": r, "breit": breit, "winkel": strahl,
			"n": n, "um": um, "orte": orte, "rang": h.rang(), "gross": gross_, "zweit": zweit})

# ---------------------------------------------------------------- Ende und Automaten

func tipp() -> String:
	if won:
		return ""
	if fusionen == 0:
		return "Einzeln sind sie schwach. Steck zwei, die sich vertragen, zusammen in den Kessel."
	if stars == 0:
		return "Zwei Verschmolzene kannst du noch einmal verschmelzen, dann wird ein Superstar daraus."
	if not topf.is_empty():
		return "Zwei haben gefehlt, weil sie gerade im Kessel saßen."
	return "Mit einem Star ist es nicht getan. Zieh dir den nächsten heran."

## wie: blind, futter (verschmilzt nie), zweier (nie zum Star), klug
func automat(wie: String, zufall: RandomNumberGenerator) -> void:
	var wahl: String = offer[zufall.randi_range(0, offer.size() - 1)]
	if wie != "blind":
		var bw := -INF
		for id in offer:
			var w := 0.0
			match id[0]:
				"z":
					var bleibt := band.filter(func(h: Held) -> bool: return h.rang() > 0).size() - 2
					w = -9.0 if wie != "klug" else 2.0 if PLAN[wave][0] == MAUER_ and sturm_t > 6.0 and enge > 0.2 else 50.0 if bleibt > 0 and enge < 0.6 else 25.0 if wave > 1 and enge < 0.3 else 5.0
				"m":
					w = -9.0 if wie == "futter" else 40.0
				"n":
					var gut := passt(int(id.substr(1))).any(func(p: Array) -> bool: return einer(p[0]) != null)
					w = 1.0 if wie == "futter" else 30.0 if gut else 15.0
				"s":
					var h := held(int(id.substr(1)))
					w = [8.0, 12.0, 20.0][h.rang()] + minf(5.0, h.zahl * 0.05)
			if w > bw:
				bw = w
				wahl = id
	take(wahl)

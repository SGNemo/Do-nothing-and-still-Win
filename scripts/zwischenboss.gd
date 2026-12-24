class_name Zwischenboss
extends RefCounted
## Sechs kleine Bosse zwischen den drei großen. Jeder hat einen Trick, den man sieht, und verlangt etwas anderes vom Aufbau.
## Im Spiel ist jeder eine Unit mit kind KOLOSS und zb > 0, geführt in Dammbruch.zwischen. Bilder: zwischenbild.gd.
##
## Je Akt kommen zwei, im dritten und im fünften Sturm. In drei Akten sieht man alle sechs, jeden einmal. Geht der Run weiter, geht es von vorn los.
## Danach gibt es sicher eine Kiste (mindestens selten), und der Kessel flickt sich ein Stück.
## Neue: Namen, Zeile in LEBEN_MAL, takt() und treffer() ergänzen, Bild in tools/werkstatt/zwischenbosse.py.

enum { KEINER, PUDDING, ZWIEBEL, NUSS, GRAEBER, RADIESCHEN, OBER }
const NAMEN: Array[String] = ["", "Der Wackelpudding", "Die Heulsuse", "Die harte Nuss", "Der Totengräber", "Das rasende Radieschen", "Herr Ober"]
## Ein Satz, der den Trick verrät
const TRICK: Array[String] = ["", "Er teilt sich. Triff viele auf einmal.", "Jeder Treffer schält nur eine Schicht. Triff sie oft.",
	"Kleine Treffer prallen ab. Hau fest zu.", "Wen er erwischt, den gräbt er ein.", "Es fährt allen davon. Triff schnell oder von weit weg.", "Das Tablett hält alles von vorn ab. Greif von mehreren Seiten an."]
const DATEI: Array[String] = ["", "zwischen-pudding", "zwischen-zwiebel", "zwischen-nuss", "zwischen-graeber", "zwischen-radieschen", "zwischen-ober"]
const FRUEH: Array[int] = [PUDDING, ZWIEBEL, RADIESCHEN] # die ersten zwei kommen von hier
const SPAET: Array[int] = [NUSS, GRAEBER, OBER]

static var AN := 1.0 # 0 schaltet sie ab, zum Vergleichen
## Leben je Auftritt, dazu was der Trick ausmacht
static var LEBEN: Array[float] = [2600.0, 7500.0, 21000.0, 38000.0, 88000.0, 135000.0]
const ENDLOS := 1.45 # Leben je weiterem Zwischenboss nach dem letzten Akt
static var LEBEN_MAL: Array[float] = [0.0, 1.0, 0.85, 0.75, 1.0, 0.8, 0.65]
static var WUCHT: Array[float] = [0.8, 1.1, 1.3, 1.5, 1.7, 2.0] # so hart schlägt er zu, gemessen am Koloss
static var GEFOLGE := 0.75 # so viel vom üblichen Sturm kommt mit
static var GEDULD := 40.0 # Spielsekunden, danach wird es für beide Seiten ernst
static var HITZE := 20.0 # und nach so vielen weiteren tut alles doppelt so weh
static var HEILT := 0.15 # so viel seines Lebens bekommt der Kessel zurück
const AUFTRITT := 3.4 # Spielsekunden, in denen er nur spielt

static var KLEBT := 9.0 # so lange müssen zwei kleine Puddinge ungestört sein, um zusammenzuwachsen
const WACHSEN := 3 # so oft höchstens
static var SCHALEN: Array[int] = [16, 22, 34, 44, 60, 75]
static var TRAENEN := 1.1 # so lange bringt ein Heulkrampf deine Leute aus dem Takt
static var HART := 0.007 # Treffer unter diesem Teil des Lebens prallen an der Nuss ab
static var PRALLT := 0.12
static var KNACK := 0.33 # bei so viel Leben bricht die Schale
static var GRAB := 0.55 # so viel vom Leben einer Truppe kostet ein Schaufelhieb
static var STURZ := 0.24 # nach so viel Schaden fliegt das Radieschen vom Rad
static var LIEGT := 5.0
static var SCHILD := 0.18 # so viel kommt durch das Tablett
static var DREHT := 0.9 # Bogenmaß je Spielsekunde
const SCHILD_WEIT := 1.15 # halber Winkel

# ---------------------------------------------------------------- Kommen und Gehen

## Welche sechs in welcher Reihenfolge? Hängt nur am Seed und verbraucht keinen Zufall des Runs.
static func folge(samen: int) -> Array[int]:
	var r := RandomNumberGenerator.new()
	r.seed = samen * 97 + 13
	var f := FRUEH.duplicate()
	var s := SPAET.duplicate()
	for l: Array in [f, s]:
		for i in range(l.size() - 1, 0, -1):
			var j := r.randi_range(0, i)
			var x: int = l[i]
			l[i] = l[j]
			l[j] = x
	var out: Array[int] = []
	out.assign([f[0], f[1], s[0], f[2], s[1], s[2]])
	return out

## Der wievielte Zwischenboss kommt in diesem Sturm? -1: keiner. Zwei je Akt, auch wenn der Run endlos weitergeht.
static func nummer(w: int) -> int:
	return w / 7 * 2 + (0 if w % 7 == 2 else 1) if w % 7 == 2 or w % 7 == 4 else -1

## Welcher steht in diesem Sturm auf dem Programm?
static func welcher(s: Dammbruch, w: int) -> int:
	return s.zeig_zb if s.zeig_zb > 0 else s.zwischen_folge[maxi(0, nummer(w)) % s.zwischen_folge.size()]

static func leben(s: Dammbruch, nr: int, art: int) -> float:
	var l := LEBEN.size() - 1
	return LEBEN[mini(nr, l)] * pow(ENDLOS, maxi(0, nr - l)) * LEBEN_MAL[art] * (s.boss_mul() if s.stufe >= Sim.V_WACHEN else 1.0)

static func neu(s: Dammbruch, art: int, nr: int, at: Vector2) -> Sim.Unit:
	var e := s._spawn(Sim.KOLOSS, at)
	e.zb = art
	e.frage = -1
	e.max_hp = leben(s, nr, art)
	e.hp = e.max_hp
	e.emerge = AUFTRITT
	e.cd = 2.0
	e.zn = nr
	e.zw = (s.kp - at).angle()
	match art:
		PUDDING:
			e.zs = 3
			e.max_hp *= 0.4
			e.hp = e.max_hp
		ZWIEBEL:
			e.zs = SCHALEN[mini(nr, SCHALEN.size() - 1)]
	s.zwischen.append(e)
	return e

static func kommt(s: Dammbruch) -> void:
	var nr := maxi(0, nummer(s.wave))
	var art := welcher(s, s.wave)
	s.zwischen_nr = nr + 1
	s.zwischen_seit = s.time
	s.zwischen_art = art
	var hin := Vector2.from_angle(s.heading + 0.35 * (1 if nr % 2 else -1))
	hin.y = -absf(hin.y) # immer hinten im Bild, vorn steht das Schild davor
	if absf(hin.x) < 0.5:
		hin = Vector2(0.8 if hin.x >= 0.0 else -0.8, -0.6)
	var at := s.kp + hin * 14.0
	var e := neu(s, art, nr, at)
	s._notiz("Zwischenboss " + NAMEN[art], nr)
	if s.record_events:
		s.events.append({"e": "zb_kommt", "art": art, "id": e.id, "pos": at})

## Rest seines Lebens, alle Stücke zusammen
static func rest(s: Dammbruch) -> float:
	var h := 0.0
	var voll: float = leben(s, maxi(0, s.zwischen_nr - 1), s.zwischen_art)
	for e in s.zwischen:
		h += e.hp
		if e.zb == PUDDING:
			h += voll * [0.0, 0.0, 0.15, 0.6][e.zs]
	return clampf(h / maxf(1.0, voll), 0.0, 1.0)

## Je länger es dauert, desto mehr tut alles weh, ihm und dem Kessel. So endet jeder Kampf.
static func hitze(s: Dammbruch) -> float:
	return 1.0 + maxf(0.0, s.time - s.zwischen_seit - GEDULD) / HITZE

static func faellt(s: Dammbruch, e: Sim.Unit) -> void:
	s.zwischen.erase(e)
	if not s.zwischen.is_empty():
		return
	var dauer := s.time - s.zwischen_seit
	s.zwischen_ende = s.time
	s.zwischen_log.append([e.zb, e.zn, snappedf(dauer, 0.1), snappedf(s.hp / s.max_hp, 0.01)])
	s._notiz("weg " + NAMEN[e.zb], int(dauer))
	s.hp = minf(s.max_hp, s.hp + s.max_hp * HEILT)
	s._open_chest(e.pos, 1) # die sichere Belohnung
	for u in s.begraben: # alle Eingegrabenen klettern wieder heraus
		u.dead = minf(u.dead, 0.3)
	s.begraben.clear()
	if s.record_events:
		s.events.append({"e": "zb_weg", "art": e.zb, "id": e.id, "pos": e.pos})

# ---------------------------------------------------------------- Was ein Treffer ausrichtet

## So viel Schaden kommt an. Eigene Regeln für jeden.
static func treffer(s: Dammbruch, e: Sim.Unit, dmg: float, src: int) -> float:
	if e.emerge > 0.0:
		return 0.0
	dmg *= hitze(s)
	match e.zb:
		PUDDING:
			e.zt = 0.0
			if dmg >= e.hp and e.zs > 1:
				_teilen(s, e)
				return 0.0
		ZWIEBEL:
			var schale := e.max_hp / SCHALEN[mini(e.zn, SCHALEN.size() - 1)]
			var in_schale := e.hp - (e.zs - 1) * schale # was von der obersten noch übrig ist
			dmg = minf(dmg, maxf(in_schale, 0.001))
			if dmg >= in_schale - 0.0001:
				e.zs -= 1
				if e.zs <= 0:
					return e.hp + 1.0
				if s.record_events:
					s.events.append({"e": "zb_schale", "id": e.id, "pos": e.pos})
		NUSS:
			if e.hp > e.max_hp * KNACK:
				if dmg < e.max_hp * HART:
					if s.record_events and s.time > e.zt:
						e.zt = s.time + 0.5
						s.events.append({"e": "zb_prallt", "id": e.id, "pos": e.pos})
					dmg *= PRALLT
				if e.hp - dmg <= e.max_hp * KNACK:
					dmg = e.hp - e.max_hp * KNACK + 0.01
					if s.record_events:
						s.events.append({"e": "zb_knackt", "id": e.id, "pos": e.pos})
			else:
				dmg *= 1.5
		RADIESCHEN:
			if e.akt != Flucht.BENOMMEN:
				e.zt += minf(dmg, e.hp)
				if e.zt >= e.max_hp * STURZ:
					e.zt = 0.0
					e.akt = Flucht.BENOMMEN
					e.akt_t = LIEGT
					if s.record_events:
						s.events.append({"e": "zb_sturz", "id": e.id, "pos": e.pos})
		OBER:
			var von := woher(s, e, src)
			var a := (von - e.pos).angle()
			e.zt = a # dorthin dreht er sich jetzt
			if absf(angle_difference(e.zw, a)) < SCHILD_WEIT:
				dmg *= SCHILD
				if s.record_events and s.time > e.ttl:
					e.ttl = s.time + 0.45
					s.events.append({"e": "zb_pling", "id": e.id, "pos": e.pos + Vector2.from_angle(e.zw)})
	return dmg

## Aus welcher Richtung kommt dieser Treffer?
static func woher(s: Dammbruch, e: Sim.Unit, src: int) -> Vector2:
	if s.gerade != null and src == s.gerade.kind + 1:
		return s.gerade.pos
	var best := s.kp
	var bd := INF
	for u in (s.troops if src != Sim.SRC_KESSEL else s.minions):
		if u.dead > 0.0 or u.gone or src != Sim.SRC_KESSEL and u.kind != src - 1:
			continue
		var d := u.pos.distance_squared_to(e.pos)
		if d < bd:
			bd = d
			best = u.pos
	return best

static func _teilen(s: Dammbruch, e: Sim.Unit) -> void:
	e.zs -= 1
	var voll := leben(s, e.zn, PUDDING)
	var o := neu(s, PUDDING, e.zn, e.pos)
	var quer := (s.kp - e.pos).orthogonal().normalized()
	for k: Sim.Unit in [e, o]:
		k.zs = e.zs
		k.max_hp = voll * [0.0, 0.075, 0.15][e.zs]
		k.hp = k.max_hp
		k.emerge = 0.0
		k.zt = 0.0
		k.cd = 1.2
		k.burn_t = 0.0
		k.poison_t = 0.0
		var hin := e.pos + quer * (2.6 if k == e else -2.6)
		s._fling(k, k.pos, hin, 0.7)
		k.hoehe = 2.2
	if s.record_events:
		s.events.append({"e": "zb_teilt", "id": e.id, "neu": o.id, "pos": e.pos})

# ---------------------------------------------------------------- Was er tut

static func takt(s: Dammbruch, e: Sim.Unit) -> void:
	if e.emerge > 0.0:
		e.emerge -= Sim.TICK
		return
	e.cd -= Sim.TICK * (0.7 if e.slow_t > 0.0 else 1.0)
	e.stun = 0.0
	e.shove_t = 0.0
	var lahm := 0.65 if e.slow_t > 0.0 else 1.0
	match e.zb:
		PUDDING:
			_geht(s, e, 1.9 * lahm if e.zs > 1 else 2.6 * lahm, 0.0)
			_haut(s, e, [0.0, 0.3, 0.55, 1.0][e.zs], 1.9 + 0.5 * e.zs, 2.6)
			e.zt += Sim.TICK
			if e.zs == 1 and e.zt > KLEBT and s.gewachsen < WACHSEN:
				_wachsen(s, e)
		ZWIEBEL:
			_geht(s, e, 1.5 * lahm, 1.6)
			if e.cd <= 0.0:
				e.cd = 3.4
				s._swing(e, s.kp)
				for u in s.troops:
					if u.dead <= 0.0 and u.pos.distance_squared_to(e.pos) < 36.0:
						u.cd += TRAENEN
				if e.pos.distance_to(s.kp) < 7.0:
					s._hurt_kettle(Sim.KOLOSS, _wucht(s, e) * 0.7)
				if s.record_events:
					s.events.append({"e": "zb_heult", "id": e.id, "pos": e.pos})
		NUSS:
			_geht(s, e, 1.3 * lahm, 0.0)
			_haut(s, e, 1.25, 3.0, 2.8)
		GRAEBER:
			_graebt(s, e, lahm)
		RADIESCHEN:
			_faehrt(s, e, lahm)
		OBER:
			e.zw = rotate_toward(e.zw, e.zt if e.zt != 0.0 else (s.kp - e.pos).angle(), DREHT * Sim.TICK * lahm)
			_geht(s, e, 1.5 * lahm, 0.0)
			_haut(s, e, 1.0, 2.8, 2.6)

static func _wucht(s: Dammbruch, e: Sim.Unit) -> float:
	return Sim.E_DMG[Sim.KOLOSS] * WUCHT[mini(e.zn, WUCHT.size() - 1)] * hitze(s)

static func _geht(s: Dammbruch, e: Sim.Unit, tempo: float, abstand: float) -> void:
	var zu := s.kp - e.pos
	var r := Sim.KETTLE_R + 1.1 + abstand
	if zu.length() > r:
		e.pos += zu.normalized() * minf(tempo * Sim.TICK, zu.length() - r)
	else:
		s._around(e, r)

## Haut zu, sobald jemand in Reichweite ist: alle Truppen und Diener um ihn herum, dazu der Kessel
static func _haut(s: Dammbruch, e: Sim.Unit, stark: float, weit: float, pause: float) -> void:
	if e.cd > 0.0:
		return
	var am_topf := e.pos.distance_to(s.kp) < Sim.KETTLE_R + weit
	var trifft: Array[Sim.Unit] = []
	for l: Array[Sim.Unit] in [s.troops, s.minions]:
		for u in l:
			if u.dead <= 0.0 and not u.gone and u.air <= 0.0 and u.pos.distance_squared_to(e.pos) < weit * weit:
				trifft.append(u)
	if not am_topf and trifft.is_empty():
		return
	e.cd = pause
	s._swing(e, s.kp)
	var d := _wucht(s, e) * stark
	for u in trifft:
		s._hurt_friend(u, d)
	if am_topf:
		s._hurt_kettle(Sim.KOLOSS, d)

static func _wachsen(s: Dammbruch, e: Sim.Unit) -> void:
	for o in s.zwischen:
		if o == e or o.zs != 1 or o.zt < KLEBT or o.air > 0.0:
			continue
		if o.pos.distance_squared_to(e.pos) > 9.0: # sie suchen einander
			continue
		s.gewachsen += 1
		s.zwischen.erase(o)
		o.gone = true
		e.zs = 2
		e.zt = 0.0
		e.max_hp *= 2.0
		e.hp = e.max_hp
		if s.record_events:
			s.events.append({"e": "zb_waechst", "id": e.id, "weg": o.id, "pos": e.pos})
		return

static func _graebt(s: Dammbruch, e: Sim.Unit, lahm: float) -> void:
	var da := s.troops.filter(func(u: Sim.Unit) -> bool: return u.dead <= 0.0)
	var ziel: Sim.Unit = null
	var bd := 220.0
	if da.size() > 1: # einer bleibt immer stehen
		for u: Sim.Unit in da:
			var d := u.pos.distance_squared_to(e.pos)
			if d < bd and u.air <= 0.0 and not Sim.FLYING[u.kind] and not (u.kind == Sim.MOPS and u.hold > 0.0):
				bd = d
				ziel = u
	e.target = ziel
	if ziel == null:
		_geht(s, e, 1.7 * lahm, 0.0)
		_haut(s, e, 0.9, 2.8, 2.6)
		return
	if bd > 5.0:
		e.pos = e.pos.move_toward(ziel.pos, 2.5 * lahm * Sim.TICK)
		s._around(e, Sim.KETTLE_R + 0.9)
	if e.cd > 0.0 or bd > 6.5:
		return
	e.cd = 2.7
	s._swing(e, ziel.pos)
	s._hurt_friend(ziel, ziel.max_hp * GRAB)
	if s.troops.has(ziel) and ziel.dead > 0.0:
		ziel.dead = 9999.0
		s.begraben.append(ziel)
		if s.record_events:
			s.events.append({"e": "zb_graebt", "id": e.id, "wen": ziel.id, "kind": ziel.kind, "pos": ziel.pos})
		var h := s._spawn(Sim.SCHLAEGER, ziel.pos) # dafür steigt einer heraus
		h.frage = -1

static func _faehrt(s: Dammbruch, e: Sim.Unit, lahm: float) -> void:
	if e.akt == Flucht.BENOMMEN:
		e.akt_t -= Sim.TICK
		if e.akt_t <= 0.0:
			e.akt = 0
			e.cd = 1.5
		return
	var ab := e.pos - s.kp
	var r := lerpf(ab.length(), 7.5 + 2.0 * sin(s.time * 0.5), 0.05)
	if e.zs == 0:
		e.zs = 1
	var tempo := 7.5 * lahm
	e.pos = s.kp + ab.normalized().rotated(e.zs * tempo * Sim.TICK / maxf(3.0, r)) * r
	for u in s.minions: # wer im Weg steht, wird überfahren
		if not u.gone and u.air <= 0.0 and u.pos.distance_squared_to(e.pos) < 1.4:
			s._hurt_friend(u, _wucht(s, e))
	if e.cd <= 0.0:
		e.cd = 2.4
		s._swing(e, s.kp)
		s._hurt_kettle(Sim.KOLOSS, _wucht(s, e) * 0.55)
		if s.record_events:
			s.events.append({"e": "throw", "from": e.pos, "to": s.kp})
		if s.tick % 3 == 0:
			e.zs = -e.zs

class_name Kesselkunst
## Was jeder Kessel im Kampf von selbst kann. Nichts davon geht ins Leere: Ohne passendes Ziel wartet er, bis eins da ist.
## Jede Kunst belohnt andere Builds:
## Alter Kessel: ein Geschmack auf hoher Stufe. Schnellkochtopf: Knalle, solange Druck da ist.
## Suppentopf: wenige, zähe Truppen. Fonduetopf: viele Arten und harte einzelne Treffer.

const NAMES: Array[String] = ["Alter Tritt", "Dampf ablassen", "Nachschlag", "Käsefäden"]
static var AN := 1.0 # 0 schaltet alle ab, zum Messen

# --- Alter Kessel: tritt weg, wer ihm zu nahe kommt. Der Tritt schmeckt nach dem stärksten Geschmack im Topf. ---
static var TRITT_ALLE := 3.5 # auf Stufe 3 des Geschmacks, ohne Geschmack doppelt so lang
static var TRITT_WEIT := 4.2
static var TRITT_DMG := 1.0 # in Hieben eines Winzlings, wie alles hier, mal der Wucht des Geschmacks
static var TRITT_STOSS := 3.0
static var WUCHT: Array[float] = [0.0, 1.0, 2.5, 4.75] # je Stufe des Geschmacks
static var TRITT_VIELE := 9 # so viele trifft er höchstens
static var TRITT_BRAND := 1.4 # die folgenden je Wucht des Geschmacks, siehe wucht()
static var TRITT_KNALL := 0.9
static var TRITT_HOLT := 0.13 # Spukig: Wer nur noch so viel Leben hat, fällt und steht auf
static var TRITT_GIFT := 0.5
static var TRITT_HEILT := 0.0015
static var TRITT_RAUSCH := 0.08
# --- Schnellkochtopf: bläst unter Druck heißen Dampf in den dichtesten Haufen. Verbrühte trifft jeder Knall härter. ---
static var DAMPF_ALLE: Array[float] = [99.0, 6.0, 4.5, 3.0] # je Druck
static var DAMPF_WEIT: Array[float] = [0.0, 7.0, 8.0, 9.0]
static var DAMPF_BREIT := 0.7 # halber Winkel
static var DAMPF_DMG := 1.2
static var DAMPF_STOSS := 1.2
static var DAMPF_ZEIT := 4.0
static var DAMPF_KNALL := 2.4
static var DRUCK_KNALL := 0.35 # und so viel stärker ist jeder Knall überall je Druck
# --- Suppentopf: Oma gibt dem, der es am nötigsten hat, einen Nachschlag. Köchelt es, reicht er für mehr. ---
static var SUPPE_ALLE := 3.0
static var SUPPE_AB := 0.65 # erst unter so viel Leben
static var SUPPE_HEILT := 0.8
static var SUPPE_ZEIT := 6.0 # so lange ist er satt
static var SUPPE_SATT := 0.3 # und steckt nur so viel ein
static var SUPPE_KRAFT := 11.0 # so viel härter schlägt seine ganze Art zu, zweimal geteilt durch die Zahl der Arten: zu zweit 3,75-fach, zu viert 1,7-fach
# --- Fonduetopf: hängt je Art einen Gegner an denselben Käsefaden. Ein Teil jedes einzelnen Treffers geht an alle daran. ---
static var FADEN_ALLE := 8.0
static var FADEN_ZEIT := 5.0
static var FADEN_WEIT := 11.0 # so weit weg vom Kessel
static var FADEN_LANG := 5.0 # so weit auseinander
static var FADEN_TEIL := 0.12 # je Art über FONDUE_AB, sonst bleibt es bei FADEN_WENIG
static var FADEN_WENIG := 0.08

## Einmal je Takt, solange kein Deckel auf ihm sitzt.
static func takt(s: Sim) -> void:
	s.kunst_cd -= Sim.TICK
	if s.kunst_cd > 0.0 or s.tick % 5 != 0 or AN <= 0.0:
		return
	var pause := 0.0
	match s.pot:
		Sim.K_ALT:
			pause = TRITT_ALLE * (2.0 - s.combo(maxi(0, geschmack(s))) / 3.0) if _tritt(s) else 0.0
		Sim.K_DRUCK:
			pause = DAMPF_ALLE[s.druck] if s.druck > 0 and _dampf(s) else 0.0
		Sim.K_SUPPE:
			pause = SUPPE_ALLE if _nachschlag(s) else 0.0
		Sim.K_FONDUE:
			pause = FADEN_ALLE if _faden(s) else 0.0
	if pause > 0.0:
		s.kunst_cd = pause / s.drive
		s.kunst_zahl += 1

## Stufe 1 bis 3 eines Geschmacks wirken wie 1, 2,5 und 4,5: Wer bei einem bleibt, hat mehr davon.
static func wucht(stufe: int) -> float:
	return WUCHT[stufe]

## So viel härter schlägt eine satte Art zu.
static func satt(s: Sim) -> float:
	return 1.0 + SUPPE_KRAFT / pow(maxi(2, s.kinds() + s.mixes.size()), 2.0)

static func hieb(s: Sim) -> float:
	return Sim.M_DMG * s._dps_grow()

static func _melden(s: Sim, ev: Dictionary) -> void:
	if s.record_events:
		ev.e = "kesselskill"
		ev.pot = s.pot
		s.events.append(ev)

## Der Geschmack, der am weitesten ist, oder -1. Bei Gleichstand der mit mehr Arten.
static func geschmack(s: Sim) -> int:
	var best := -1
	for g in Geschmack.ANZAHL:
		if s.combo(g) > 0 and (best < 0 or s.aroma[g] > s.aroma[best]):
			best = g
	return best

## Gegner in einem Fächer vor dem Kessel, die nächsten zuerst
static func _faecher(s: Sim, dir: float, weit: float, breit: float) -> Array[Sim.Unit]:
	var out: Array[Sim.Unit] = []
	for e in s.enemies:
		if e.gone or e.emerge > 0.0:
			continue
		var d := e.pos - s.kp
		if d.length() < weit + Sim.E_SIZE[e.kind] and absf(wrapf(d.angle() - dir, -PI, PI)) < breit:
			out.append(e)
	out.sort_custom(func(a: Sim.Unit, b: Sim.Unit) -> bool: return a.pos.distance_squared_to(s.kp) < b.pos.distance_squared_to(s.kp))
	return out

static func _tritt(s: Sim) -> bool:
	var tg := s._nearest(s.kp, TRITT_WEIT)
	if tg == null:
		return false
	var dir := (tg.pos - s.kp).angle()
	var g := geschmack(s)
	var stufe := s.combo(g) if g >= 0 else 0
	var st := wucht(stufe)
	var wen := _faecher(s, dir, TRITT_WEIT, 1.1).slice(0, TRITT_VIELE)
	if wen.is_empty():
		return false
	var d := hieb(s)
	_melden(s, {"dir": dir, "pos": tg.pos, "g": g, "stufe": stufe, "ids": wen.map(func(e: Sim.Unit) -> int: return e.id)})
	for e in wen:
		match g:
			Geschmack.SCHARF:
				s._ignite(e, d * TRITT_BRAND * st)
			Geschmack.SCHLEIMIG:
				s._poison(e, d * TRITT_GIFT * st)
				e.slow_t = maxf(e.slow_t, 3.0)
			Geschmack.HERZHAFT:
				s.hp = minf(s.max_hp, s.hp + s.max_hp * TRITT_HEILT * st)
			Geschmack.SPUKIG:
				if e.hp <= e.max_hp * TRITT_HOLT * st and e.kind != Sim.NEST and not Sim.is_boss(e.kind):
					s._hurt(e, e.hp + 1.0, Sim.SRC_KESSEL)
					if e.gone:
						s._raise(e.pos, e.kind, Sim.SRC_KESSEL)
					continue
		s._shove(e, e.pos - s.kp, TRITT_STOSS)
		s._hurt(e, d * TRITT_DMG * maxf(1.0, st), Sim.SRC_KESSEL)
	if g == Geschmack.KNALLIG:
		s._blast(tg.pos, 2.2 + 0.4 * stufe, d * TRITT_KNALL * st, Sim.SRC_KESSEL)
	elif g == Geschmack.SPRITZIG:
		s.rausch = minf(0.5, s.rausch + TRITT_RAUSCH * st)
	return true

static func _dampf(s: Sim) -> bool:
	var weit := DAMPF_WEIT[s.druck]
	var tg := s._densest(s.kp, weit)
	if tg == null:
		return false
	var dir := (tg.pos - s.kp).angle()
	var wen := _faecher(s, dir, weit, DAMPF_BREIT)
	if wen.size() < 2 and not wen.any(func(e: Sim.Unit) -> bool: return Sim.is_boss(e.kind)):
		return false
	_melden(s, {"dir": dir, "weit": weit, "druck": s.druck, "ids": wen.map(func(e: Sim.Unit) -> int: return e.id)})
	for e in wen:
		e.dampf = s.time + DAMPF_ZEIT
		s._shove(e, e.pos - s.kp, DAMPF_STOSS)
		s._hurt(e, hieb(s) * DAMPF_DMG, Sim.SRC_KESSEL)
	return true

static func _nachschlag(s: Sim) -> bool:
	var arm: Array[Sim.Unit] = []
	for u in s.troops:
		if u.dead <= 0.0 and u.air <= 0.0 and not u.gone and u.hp < u.max_hp * SUPPE_AB and u.satt <= s.time:
			arm.append(u)
	if arm.is_empty(): # niemand verletzt: ein Teller für die Art, in der am meisten steckt
		var beste := s.beste_art()
		if s.satt_art[beste] > s.time or s.enemies.is_empty():
			return false
		for u in s.troops:
			if u.kind == beste and u.dead <= 0.0 and u.air <= 0.0 and not u.gone:
				arm.append(u)
				break
		if arm.is_empty():
			return false
	arm.sort_custom(func(a: Sim.Unit, b: Sim.Unit) -> bool: return a.max_hp - a.hp > b.max_hp - b.hp or a.max_hp - a.hp == b.max_hp - b.hp and a.id < b.id)
	arm = arm.slice(0, Sim.SUD[s.sud])
	_melden(s, {"ids": arm.map(func(u: Sim.Unit) -> int: return u.id)})
	for u in arm:
		u.hp = minf(u.max_hp, u.hp + u.max_hp * SUPPE_HEILT)
		u.satt = s.time + SUPPE_ZEIT
		s.satt_art[u.kind] = u.satt
	return true

static func _faden(s: Sim) -> bool:
	var mitte := s._densest(s.kp, FADEN_WEIT)
	if mitte == null:
		return false
	var nah: Array[Sim.Unit] = []
	for e in s.enemies:
		if not e.gone and e.emerge <= 0.0 and e.pos.distance_squared_to(mitte.pos) < FADEN_LANG * FADEN_LANG:
			nah.append(e)
	if nah.size() < 2:
		return false
	nah.sort_custom(func(a: Sim.Unit, b: Sim.Unit) -> bool: return a.pos.distance_squared_to(mitte.pos) < b.pos.distance_squared_to(mitte.pos))
	s.faden = nah.slice(0, maxi(2, s.kinds() + s.mixes.size()))
	s.faden_bis = s.time + FADEN_ZEIT
	for e in s.faden:
		e.faden = s.faden_bis
	_melden(s, {"ids": s.faden.map(func(e: Sim.Unit) -> int: return e.id)})
	return true

## Ein einzelner Treffer zieht am Käsefaden: Alle anderen daran spüren ihn auch.
static func ziehen(s: Sim, e: Sim.Unit, dmg: float, src: int) -> void:
	s.am_faden = true
	var vorher := s.nachher
	s.nachher = true
	var teil := maxf(FADEN_WENIG, FADEN_TEIL * (s.kinds() + s.mixes.size() - Sim.FONDUE_AB))
	for o in s.faden:
		if o != e and not o.gone:
			s._hurt(o, dmg * teil, src)
	s.nachher = vorher
	s.am_faden = false

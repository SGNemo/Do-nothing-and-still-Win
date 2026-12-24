class_name Flucht
extends RefCounted
## Der Kessel läuft vor Bossen weg, bis ihm die Puste ausgeht. Dann muss er stehen bleiben und ist verwundbar.
## Regeln und Zahlen für alle drei Welten, die Bilder dazu stehen in jagdbild.gd und kessel.gd.
##
## Der Takt eines Bosskampfs: Der Boss jagt, kündigt seinen großen Angriff an, der Kessel weicht aus, solange er Puste hat.
## Geht der Angriff daneben, ist der Boss kurz benommen (deine Truppen treffen härter, der Kessel schnauft durch).
## Erwischt er den Kessel außer Atem, tut es richtig weh.

## sim.flucht
enum { GEHT, RENNT, KEUCHT, SCHNAUFT }
## Unit.akt der Bosse
enum { JAGT, ZIELT, STUERMT, BENOMMEN, SCHLUERFT }

static var AN := 1 # 0: wie früher, der Kessel bleibt vor jedem Boss stehen
static var TEMPO := 2.7 # Meter je Spielsekunde, gewöhnlich geht er 1.25
static var RENNZEIT := 7.0 # so lange reicht eine volle Puste
static var KEUCHZEIT := 5.0 # so lange steht er danach da
static var ERHOLT := 10.0 # so lange dauert freiwilliges Durchschnaufen von leer bis voll
static var NAH := 10.0 # kommt ein Boss so nahe, rennt er los
static var WEIT := 13.5 # so weit weg fühlt er sich sicher
static var DECKEL_NAH := 1.5 # vor dem Deckel genügt so viel weniger, der springt ohnehin weit
static var SCHWACH := 1.35 # so viel mehr tut alles weh, solange er keucht
static var ARENA := 11.0 # weiter läuft er nicht von der Stelle weg, an der die Jagd begann
static var HOPP := 0.18 # so viel Puste kostet ein Sprung zur Seite
static var OFFEN := 1.4 # so viel mehr nimmt ein benommener Boss
## Kein Kampf darf ewig dauern: Nach so vielen Spielsekunden tut allen alles immer mehr weh, dem Boss und dem Kessel.
static var GEDULD := 90.0
static var HITZE := 60.0 # je so viele Sekunden danach kommt noch einmal der volle Schaden dazu

# Umrührer: Sturmlauf
static var STURM_ALLE := 7.0
static var STURM_ZIEL := 1.3 # so lange holt er aus, der Weg ist dann schon zu sehen
static var STURM_TEMPO := 10.0
static var STURM_WUCHT := 1.7
static var STURM_REST := 4.0 # benommen, wenn er ins Leere rennt
static var HAU_WUCHT := 1.0 # gewöhnlicher Schlag im Stehen
# Deckel: springt auf ihn drauf
static var SPRUNG_ALLE := 3.0
static var SPRUNG_WEIT := 8.0
static var SPRUNG_ZEIT := 1.4
static var SPRUNG_TREFF := 2.4 # so nahe muss er landen
static var SPRUNG_REST := 3.5
static var SPRUENGE := 3 # so oft hüpft er gleich weiter, bevor er liegen bleibt
static var SITZ_WUCHT := 1.1
# Feinschmecker: schlürft ihn an
static var SOG_ALLE := 9.0
static var SOG_ZEIT := 5.0
static var SOG := 2.5
static var SOG_WEIT := 11.0
static var BISS_WUCHT := 1.3
static var HUNGER := 64.0 # Truppen in diesem Umkreis (zum Quadrat) frisst er lieber
# Western
static var GLEIS := 2.0 # so schnell rennt er mit dem Zug am Haken
static var ZUG_TEMPO := 1.75 # Gegenzug
static var SCHUSS_WUCHT := 1.3
static var SCHUSS_ZIEL := 1.1
static var SCHUESSE := 3
# Krimi
static var SCHATTEN_TEMPO := 2.5
static var SCHATTEN_WUCHT := 1.0

# ---------------------------------------------------------------- Der Kessel

static func hitze(s: Sim) -> float:
	return 1.0 + maxf(0.0, s.time - s.boss_times[-1] - GEDULD) / HITZE if AN and s.boss != null else 1.0

## Außerhalb von Bosskämpfen: alles gut.
static func ruhe(s: Sim) -> void:
	s.flucht = GEHT
	s.puste = 1.0
	s.tempo = 0.0
	s.schub = Vector2.ZERO

## Puste und Zustand. zug: so viel anstrengender als gewöhnlich ist das Rennen gerade
static func atem(s: Sim, gefahr: bool, sicher: bool, zug := 1.0) -> void:
	match s.flucht:
		KEUCHT:
			s.flucht_t -= Sim.TICK
			s.puste = clampf(0.8 * (1.0 - s.flucht_t / KEUCHZEIT), 0.0, 0.8)
			if s.flucht_t <= 0.0:
				_wechsel(s, RENNT if gefahr else SCHNAUFT)
		RENNT:
			s.puste -= Sim.TICK / RENNZEIT * zug * hitze(s) # je länger der Kampf, desto schneller ist die Luft raus
			if s.puste <= 0.0:
				s.puste = 0.0
				s.flucht_t = KEUCHZEIT
				_wechsel(s, KEUCHT)
			elif sicher:
				_wechsel(s, SCHNAUFT)
		_:
			s.puste = minf(1.0, s.puste + Sim.TICK / ERHOLT)
			if gefahr:
				_wechsel(s, RENNT)

static func _wechsel(s: Sim, neu: int) -> void:
	var erst := s.flucht == GEHT
	s.flucht = neu
	if neu == RENNT: # die Seite, auf der es zurück zur Mitte geht
		var ab := s.kp - s.boss.pos
		s.dreh = 1.0 if ab.orthogonal().dot(s.arena - s.kp) >= 0.0 else -1.0
	if s.record_events:
		s.events.append({"e": "flucht", "art": neu, "erst": erst, "pos": s.boss.pos})

## Einmal je Takt, solange ein Boss da ist. false: Er hat noch nichts gemerkt und geht einfach weiter.
static func lauf(s: Sim) -> bool:
	var b := s.boss
	var weit := b.pos.distance_to(s.kp)
	var ruht := b.akt == BENOMMEN or b.kind == Sim.DECKEL and b.look == 2 or b.kind == Sim.SCHLEMMER and b.home > 0.0
	var ab := DECKEL_NAH if b.kind == Sim.DECKEL else 0.0
	var gefahr := weit < NAH - ab and not ruht and s._boss_wach()
	if s.flucht == GEHT:
		if not gefahr:
			return false
		s.arena = s.kp
		if s.halt <= 0.0:
			s._arrive_at()
	if s.lid_on(): # blind und mit Topfdeckel torkelt er im Kreis
		s.flucht = KEUCHT
		s.flucht_t = KEUCHZEIT
		s.puste = 0.0
		s.tempo = 0.0
		s.heading += 0.9 * Sim.TICK * s.dreh
		s.kp += Vector2.from_angle(s.heading) * 0.7 * Sim.TICK
		b.pos = s.kp
		return true
	atem(s, gefahr, ruht or weit > WEIT - ab or not s._boss_wach(), 1.5 if b.akt == SCHLUERFT else 1.0)
	s.tempo = move_toward(s.tempo, TEMPO if s.flucht == RENNT else 0.0, 9.0 * Sim.TICK)
	if s.flucht == RENNT:
		s.heading = rotate_toward(s.heading, s._fluchtweg(_weg(s)).angle(), 4.5 * Sim.TICK)
	s.pace_now = move_toward(s.pace_now, 0.0, 0.6 * Sim.TICK)
	s.kp += (Vector2.from_angle(s.heading) * s.tempo + s.schub) * Sim.TICK
	s.schub *= 0.8
	return true

## Weg vom Boss, aber im Bogen: Er läuft um die Stelle herum, an der die Jagd begann, und seine Truppen kommen mit.
static func _weg(s: Sim) -> Vector2:
	var ab := (s.kp - s.boss.pos).normalized()
	var mitte := s.arena - s.kp
	var r := mitte.length() / ARENA
	return (ab + ab.orthogonal() * s.dreh * (0.5 + 0.6 * r) + mitte.normalized() * maxf(0.0, r - 0.6) * 2.5).normalized()

## Hopp zur Seite, wenn gleich etwas geradeaus auf ihn zukommt. Außer Atem geht das nicht.
static func hopp(s: Sim, dir: Vector2) -> void:
	if s.flucht == KEUCHT or s.puste < HOPP:
		return
	s.puste -= HOPP
	var quer := dir.orthogonal()
	if quer.dot(s.kp - s.boss.pos) < 0.0 or is_zero_approx(quer.dot(s.kp - s.boss.pos)) and s.dreh < 0.0:
		quer = -quer
	s.schub = quer * 7.5
	if s.record_events:
		s.events.append({"e": "hopp", "dir": quer})

## Der Boss erwischt den Kessel und schleudert ihn weg.
static func erwischt(s: Sim, e: Sim.Unit, wucht: float, stoss: float) -> void:
	var dir := (s.kp - e.pos).normalized()
	if s.record_events:
		s.events.append({"e": "erwischt", "kind": e.kind, "dir": dir, "wucht": stoss})
	s.schub = dir * stoss
	s._hurt_kettle(e.kind, s._enemy_dmg(e) * wucht)

# ---------------------------------------------------------------- Bosse der Friedhofswelt

static func _akt(s: Sim, e: Sim.Unit, neu: int, dauer: float) -> void:
	e.akt = neu
	e.akt_t = dauer
	if s.record_events:
		s.events.append({"e": "bossakt", "id": e.id, "akt": neu, "t": dauer, "pos": e.pos, "ziel": e.goal})

## Alles in der Nähe des Bosses bekommt etwas ab.
static func _fege(s: Sim, e: Sim.Unit, r: float, most: int, wucht := 1.0) -> void:
	var n := 0
	for list: Array[Sim.Unit] in [s.troops, s.minions]:
		for u in list:
			if n < most and u.dead <= 0.0 and not u.gone and u.air <= 0.0 and u.pos.distance_squared_to(e.pos) < r * r:
				s._hurt_friend(u, s._enemy_dmg(e) * wucht)
				n += 1

static func umruehrer(s: Sim, e: Sim.Unit) -> void:
	var lahm := 0.8 if e.slow_t > 0.0 else 1.0
	var zu := s.kp - e.pos
	var weit := zu.length()
	e.akt_t -= Sim.TICK
	match e.akt:
		ZIELT:
			if e.akt_t <= 0.0:
				_akt(s, e, STUERMT, 3.0)
				hopp(s, (e.goal - e.pos).normalized())
			return
		STUERMT:
			e.pos = e.pos.move_toward(e.goal, STURM_TEMPO * lahm * Sim.TICK)
			if s.tick % 3 == 0:
				_fege(s, e, 2.0, 5, 0.7)
			if weit < Sim.KETTLE_R + 1.3:
				_akt(s, e, JAGT, 0.0)
				e.akt_cd = STURM_ALLE
				e.cd = Sim.E_INTERVAL[Sim.BOSS]
				s._swing(e, s.kp)
				erwischt(s, e, STURM_WUCHT, 15.0)
				s._ruehren()
			elif e.pos.distance_squared_to(e.goal) < 0.05 or e.akt_t <= 0.0:
				_akt(s, e, BENOMMEN, STURM_REST)
				e.akt_cd = STURM_ALLE
			return
		BENOMMEN:
			if e.akt_t <= 0.0:
				_akt(s, e, JAGT, 0.0)
			return
	e.akt_cd -= Sim.TICK
	if e.akt_cd <= 0.0 and weit > 4.0 and weit < 13.0:
		e.goal = e.pos + zu / weit * (weit + 4.5)
		_akt(s, e, ZIELT, STURM_ZIEL)
		return
	if weit > Sim.KETTLE_R + Sim.E_REACH[Sim.BOSS]:
		e.pos += zu / weit * Sim.E_SPEED[Sim.BOSS] * 1.25 * lahm * Sim.TICK
	if e.cd > 0.0:
		return
	if weit <= Sim.KETTLE_R + Sim.E_REACH[Sim.BOSS] + 0.3:
		e.cd = Sim.E_INTERVAL[Sim.BOSS]
		s._swing(e, s.kp)
		_fege(s, e, 3.0, 5)
		erwischt(s, e, HAU_WUCHT, 5.0)
		s._ruehren()
	else:
		e.target = s._friend_near(e.pos, 2.5)
		if e.target != null:
			e.cd = Sim.E_INTERVAL[Sim.BOSS]
			s._swing(e, e.target.pos)
			s._strike(e)

## Der Deckel läuft an und springt. Landet er auf dem Kessel, sitzt er fest (look 1), sonst liegt er auf dem Rücken (look 2).
static func deckel(s: Sim, e: Sim.Unit) -> void:
	e.akt_cd -= Sim.TICK
	var weit := e.pos.distance_to(s.kp)
	if weit < SPRUNG_WEIT and e.akt_cd <= 0.0:
		s._fling(e, e.pos, s.kp + Vector2.from_angle(s.heading) * s.tempo * 0.35, SPRUNG_ZEIT)
		_akt(s, e, STUERMT, SPRUNG_ZEIT)
	elif weit > 2.6:
		e.pos = e.pos.move_toward(s.kp, Sim.E_SPEED[Sim.DECKEL] * 0.85 * Sim.TICK * (0.8 if e.slow_t > 0.0 else 1.0))

static func deckel_landet(s: Sim, e: Sim.Unit) -> void:
	e.akt = JAGT
	e.akt_cd = SPRUNG_ALLE
	if e.pos.distance_to(s.kp) < SPRUNG_TREFF:
		e.look = 1
		e.ttl = 0.0
		e.pos = s.kp
		e.home = e.hp
		e.cd = 1.0
		if s.record_events:
			s.events.append({"e": "lid", "pos": s.kp})
		return
	e.ttl += 1.0
	_fege(s, e, 3.0, 6)
	var liegt := e.ttl >= SPRUENGE
	if liegt:
		e.ttl = 0.0
		e.look = 2
		e.hold = SPRUNG_REST
	else:
		e.akt_cd = 0.4
	if s.record_events:
		s.events.append({"e": "daneben", "pos": e.pos, "liegt": liegt})

## Der Feinschmecker holt tief Luft und zieht alles zu sich heran. true: Er ist gerade damit beschäftigt.
static func schlemmer(s: Sim, e: Sim.Unit) -> bool:
	var zu := e.pos - s.kp
	var weit := zu.length()
	e.akt_t -= Sim.TICK
	match e.akt:
		ZIELT:
			if e.akt_t <= 0.0:
				_akt(s, e, SCHLUERFT, SOG_ZEIT)
			return true
		SCHLUERFT:
			if weit < SOG_WEIT + 3.0:
				s.kp += zu / weit * SOG * Sim.TICK
			for u in s.minions:
				if not u.gone and u.air <= 0.0 and u.pos.distance_squared_to(e.pos) < SOG_WEIT * SOG_WEIT and (u.pos - e.pos).dot(-zu) > 0.0:
					u.pos = u.pos.move_toward(e.pos, 4.0 * Sim.TICK)
					if u.pos.distance_squared_to(e.pos) < 2.0:
						s._hurt_friend(u, s._enemy_dmg(e))
			if weit < Sim.KETTLE_R + 1.9:
				_akt(s, e, JAGT, 0.0)
				e.akt_cd = SOG_ALLE
				e.cd = Sim.E_INTERVAL[Sim.SCHLEMMER] * 1.5
				s._swing(e, s.kp)
				erwischt(s, e, BISS_WUCHT * (1.0 + 0.08 * e.look), 15.0)
			elif e.akt_t <= 0.0:
				_akt(s, e, BENOMMEN, 3.0)
				e.akt_cd = SOG_ALLE
			return true
		BENOMMEN:
			if e.akt_t <= 0.0:
				_akt(s, e, JAGT, 0.0)
			return true
	e.akt_cd -= Sim.TICK
	if e.akt_cd <= 0.0 and weit < SOG_WEIT - 1.0 and weit > 4.0:
		e.goal = s.kp
		_akt(s, e, ZIELT, 1.0)
		return true
	return false

# ---------------------------------------------------------------- Western: auf dem Gleis geht es nur vor und zurück

## Wie schnell und wohin er mit dem Zug rennt, in Metern je Spielsekunde. INF: Er geht wie sonst.
static func gleis(s: Western) -> float:
	var b := s.boss
	var weit := b.pos.x - s.kp.x
	var gefahr := false
	var sicher := false
	var dir := -1.0
	var zug := 1.0
	match b.kind:
		Sim.BOSS: # Gegenzug: rückwärts, was die Beine hergeben
			gefahr = weit - 5.6 < 9.5 and b.air <= 0.0
			sicher = weit - 5.6 > 15.0
		Sim.DECKEL: # Abkuppler: nach vorn weg
			dir = 1.0
			var heil := -1
			for i in s.wagons.size():
				if s.rolling(i):
					heil = i
			var ziel: float = s.kp.x - Sim.KETTLE_R if heil < 0 else s.wagon_pos(heil).x - Western.HALF
			gefahr = (s.hooked >= 0 or ziel - b.pos.x < 8.0) and b.look != 2
			sicher = b.look == 2 or s.hooked < 0 and ziel - b.pos.x > 12.0
			zug = 1.3 if s.hooked >= 0 else 1.0
		Sim.SCHLEMMER: # Duellant: raus aus dem Fadenkreuz
			gefahr = b.akt == ZIELT or weit < 6.5 and b.home <= 0.0
			sicher = b.home > 0.0 or s.duel > 0.0 or b.akt != ZIELT and weit > 8.0
			gefahr = gefahr and not sicher
			zug = 1.6
	if s.flucht == GEHT:
		if not gefahr:
			return INF
		s.arena = s.kp
	atem(s, gefahr, sicher, zug)
	var soll := dir * GLEIS if s.flucht == RENNT else 0.0
	if s.hooked >= 0: # Tauziehen, da geht es kaum voran
		soll *= 0.2
	s.tempo = move_toward(s.tempo, soll, 8.0 * Sim.TICK)
	return s.tempo

## Der Duellant nimmt eine Stelle ins Visier und drückt ab. Wer dort nicht mehr steht, hat Glück gehabt.
static func visier(s: Western, e: Sim.Unit) -> bool:
	if e.akt == ZIELT:
		e.akt_t -= Sim.TICK
		if e.akt_t > 0.0:
			return true
		s._shoot_at(e, e.goal)
		if s.kp.distance_to(e.goal) < 1.4:
			erwischt(s, e, SCHUSS_WUCHT, 0.0)
		elif s.record_events:
			s.events.append({"e": "vorbei", "pos": e.goal})
		e.ttl += 1.0
		if e.ttl >= SCHUESSE:
			e.ttl = 0.0
			e.akt_cd = 3.0
			_akt(s, e, JAGT, 0.0)
		else:
			e.goal = s.kp
			_akt(s, e, ZIELT, SCHUSS_ZIEL)
		return true
	e.akt_cd -= Sim.TICK
	if e.akt_cd <= 0.0 and e.pos.distance_to(s.kp) < 13.0:
		e.goal = s.kp
		_akt(s, e, ZIELT, SCHUSS_ZIEL)
		return true
	return false

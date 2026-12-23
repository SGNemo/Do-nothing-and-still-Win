class_name Skill
## Die Skills der zwölf Truppen: je Art einer, löst von selbst aus. Auf Stufe GROSS kommt spürbar etwas dazu, auf Stufe 4 rastet die Truppe wie bisher aus.
## Gezählt wird in Unit.skill, je Figur. Ab VOLL ist der Skill bereit und wartet, bis er wirklich jemanden trifft. Nichts geht ins Leere.
## Aufgerufen aus den Truppen in sim.gd, gezeichnet in skillbild.gd. Zum Messen: set=SKILL/AN:0 schaltet alle ab, set=SKILL/KOPF_MAL:2 ändert einen Wert.
## Mischungen haben keine Skills, sie sind selbst einer.

const GROSS := 3
const NAMES: Array[String] = ["Kopfwurf", "Flummi", "Donnerwetter", "Retourkutsche", "Fallobst", "Besessen", "Hatschi!", "Stichflamme", "Lawine", "Zugabe!", "Backpfeifen", "Riesenei"]
const TEXT: Array[String] = [
	"Jeder fünfte Hieb ist ein Kopfwurf quer durch die Reihe",
	"Trifft der Knall drei oder mehr, hüpft er noch einmal weiter",
	"Jeder fünfte Blitz donnert auf den Stärksten herab",
	"Steckt er genug ein, gibt er alles auf einmal zurück",
	"Heben Gegner hoch und lassen sie auf andere fallen",
	"Fährt in einen Gegner, der dann seine Kumpane verhaut",
	"Muss niesen, und alle Vergifteten spüren es auf einmal",
	"Nach zwei Runden schießt in der Mitte eine Flamme hoch",
	"Ab vier Umgeworfenen kracht es am Ende der Bahn",
	"Bei jedem sechsten Schlag ist der Skill einer Truppe sofort bereit",
	"Jeder dritte Griff endet mit acht Ohrfeigen",
	"Jedes fünfte Ei ist riesig und kullert zu den Gegnern"]
## Was auf Stufe GROSS dazukommt
const MEHR: Array[String] = [
	"Der Kopf trifft auch auf dem Rückweg",
	"Hüpft bis zu zweimal weiter",
	"Donnert auf die drei Stärksten",
	"Reicht weiter und heilt ihn",
	"Heben sogar Kolosse hoch",
	"Besessene stehen danach für dich auf",
	"Niest weiter und steckt alle an",
	"Die Flamme legt einen Ring aus Feuer",
	"Ab drei, und alle bleiben benommen liegen",
	"Gleich drei Skills sind bereit",
	"Zwölf Ohrfeigen, auch für den Nebenmann",
	"Das Riesenei ist voller kleiner Eier"]

static var AN := 1.0
## So voll muss Unit.skill sein. Schleim und Mops zählen nicht, bei ihnen füllt ihn nur der Trommelhase.
static var VOLL: Array[float] = [5.0, 1.0, 5.0, 1.0, 8.0, 10.0, 8.0, 2.0, 1.0, 6.0, 3.0, 5.0]
## Schaden immer in Hieben der Truppe (Sim._troop_dmg)
static var KOPF_MAL := 1.8
static var KOPF_WEIT := 9.0
static var KOPF_VIELE := 6
static var HUPF_AB := 3
static var HUPF_MAL := 0.4
static var DONNER_MAL := 2.8
static var DONNER_RUND := 0.8 # und das bekommen alle daneben ab
static var RETOUR_AB := 0.25 # so viel seines Lebens muss der Golem einstecken
static var RETOUR_MAL := 1.4
static var RETOUR_HEILT := 0.12
static var FALL_MAL := 1.5
static var FALL_ZEIT := 0.8
static var SPUK_ZEIT := 4.0
static var SPUK_MAL := 0.8 # je Hieb des Besessenen
static var SPUK_ENDE := 4.0
static var NIES_ZEIT := 2.0 # so viele Sekunden Gift auf einmal
static var FLAMME_MAL := 3.5
static var LAWINE_AB := 4
static var LAWINE_MAL := 0.09 # je Umgeworfenem
static var ZUGABE_KRACH := 1.5
static var PFEIFE_MAL := 0.7
static var EI_MAL := 1.8

## Für den Hinweis unter der Maus an der Truppenleiste
static func erklaert(k: int, stufe: int) -> String:
	var ts := TranslationServer
	return "\n".join(["%s: %s" % [ts.translate(Sim.T_NAMES[k]), ts.translate(NAMES[k])], ts.translate(TEXT[k]),
		"%s %d: %s" % [ts.translate("► Stufe" if stufe >= GROSS else "Ab Stufe"), GROSS, ts.translate(MEHR[k])]])

static func gross(s: Sim, k: int) -> bool:
	return s.level[k] >= GROSS

static func bereit(u: Sim.Unit) -> bool:
	return AN > 0.0 and u.skill >= VOLL[u.kind]

## Skill beginnt: Zähler auf null und Bescheid an die Anzeige
static func _los(s: Sim, u: Sim.Unit, mehr := {}) -> void:
	u.skill = 0.0
	s.skill_mal[u.kind] += 1
	if s.record_events:
		var ev := {"e": "skill", "k": u.kind, "id": u.id, "pos": u.pos, "gross": gross(s, u.kind)}
		ev.merge(mehr, true)
		s.events.append(ev)

static func _schaden(s: Sim, e: Sim.Unit, dmg: float, k: int) -> void:
	var war := s.skill_jetzt
	s.skill_jetzt = k
	s._hurt(e, dmg, k + 1)
	s.skill_jetzt = war

static func _knall(s: Sim, p: Vector2, r: float, dmg: float, k: int) -> void:
	var war := s.skill_jetzt
	s.skill_jetzt = k
	s._blast(p, r, dmg, k + 1)
	s.skill_jetzt = war

## Trifft erst nach einer Weile. Ist das Ziel dann schon weg, bekommt es der Nächste ab, siehe Sim._hits.
static func _gleich(s: Sim, e: Sim.Unit, dmg: float, k: int, wann: float, radius := 0.0) -> void:
	var h := Sim.Hit.new()
	h.t = wann
	h.target = e
	h.pos = e.pos
	h.dmg = dmg
	h.src = k + 1
	h.radius = radius
	h.skill = k
	s.hits.append(h)

static func _da(e: Sim.Unit) -> bool:
	return not e.gone and e.emerge <= 0.0

## Bosse und Nester hebt niemand hoch, und in sie fährt auch kein Geist
static func _leicht(e: Sim.Unit) -> bool:
	return _da(e) and e.kind != Sim.NEST and not Sim.is_boss(e.kind)

# ---------------------------------------------------------------- Je Truppe

## Skelett, nach jedem Hieb: Der Kopf fliegt durch die Reihe und kommt zurück.
static func kopfwurf(s: Sim, u: Sim.Unit, tg: Sim.Unit) -> void:
	u.skill += 1.0
	if not bereit(u):
		return
	var dir := (tg.pos - u.pos).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	var reihe := []
	for e in s.enemies:
		if _da(e):
			var d := e.pos - u.pos
			var weit := d.dot(dir)
			if weit > -0.6 and weit < KOPF_WEIT and absf(d.cross(dir)) < 0.9 + Sim.E_SIZE[e.kind]:
				reihe.append([weit, e])
	if reihe.is_empty(): # der Hieb hat schon alle umgehauen, der Kopf wartet auf den nächsten
		return
	reihe.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or a[0] == b[0] and a[1].id < b[1].id)
	_los(s, u, {"to": u.pos + dir * KOPF_WEIT})
	var d := s._troop_dmg(Sim.SKELETT) * KOPF_MAL
	for r: Array in reihe.slice(0, KOPF_VIELE):
		_gleich(s, r[1], d, Sim.SKELETT, 0.1 + maxf(0.0, r[0]) / 10.0)
		if gross(s, Sim.SKELETT):
			_gleich(s, r[1], d, Sim.SKELETT, 0.1 + (2.0 * KOPF_WEIT - r[0]) / 10.0)

## Bombenschleim, vor seinem Knall: So viele stehen drin
static func drin(s: Sim, p: Vector2, r: float) -> int:
	var n := 0
	for e in s.enemies:
		if not e.gone and e.pos.distance_squared_to(p) <= r * r:
			n += 10 if Sim.is_boss(e.kind) else 1
	return n

## und danach: hüpft er weiter, statt liegen zu bleiben?
static func huepft(s: Sim, u: Sim.Unit, getroffen: int) -> bool:
	var geladen := bereit(u)
	if AN <= 0.0 or not geladen and (getroffen < HUPF_AB or u.sprung >= (2 if gross(s, Sim.SCHLEIM) else 1)):
		return false
	var t := s._densest(u.pos, 9.0)
	if t == null:
		return false
	_los(s, u, {"to": t.pos})
	u.sprung += 1
	u.dead = 0.0
	u.hp = maxf(u.hp, u.max_hp * 0.5)
	u.hold = 1.0
	s._fling(u, u.pos, t.pos, 0.7)
	return true

## Irrlicht, nach jedem Blitz
static func donner(s: Sim, u: Sim.Unit) -> void:
	u.skill += 1.0
	if not bereit(u):
		return
	var ziele: Array[Sim.Unit] = []
	for i in 3 if gross(s, Sim.IRRLICHT) else 1:
		var best: Sim.Unit = null
		for e in s.enemies:
			if _da(e) and not ziele.has(e) and e.pos.distance_squared_to(u.pos) < 121.0 and (best == null or e.hp > best.hp):
				best = e
		if best != null:
			ziele.append(best)
	if ziele.is_empty():
		return
	_los(s, u, {"ziele": ziele.map(func(e: Sim.Unit) -> Vector2: return e.pos)})
	var d := s._troop_dmg(Sim.IRRLICHT)
	for z in ziele:
		if not Sim.is_boss(z.kind):
			z.stun = maxf(z.stun, 1.0)
		for e in s.enemies:
			if e != z and _da(e) and e.pos.distance_squared_to(z.pos) < 5.0:
				_schaden(s, e, d * DONNER_RUND, Sim.IRRLICHT)
		_schaden(s, z, d * DONNER_MAL, Sim.IRRLICHT)

## Golem steckt etwas ein
static func einstecken(u: Sim.Unit, dmg: float) -> void:
	u.skill += dmg / (u.max_hp * RETOUR_AB)

## und gibt es zurück, sobald jemand nahe genug steht
static func retour(s: Sim, u: Sim.Unit) -> void:
	if not bereit(u) or s._nearest(u.pos, 3.2) == null:
		return
	var big := gross(s, Sim.GOLEM)
	var r := 5.6 if big else 4.4
	_los(s, u, {"r": r})
	var d := s._troop_dmg(Sim.GOLEM) * RETOUR_MAL
	for e in s.enemies:
		if _da(e) and e.pos.distance_squared_to(u.pos) < r * r:
			s._shove(e, e.pos - u.pos, 2.4)
			_schaden(s, e, d, Sim.GOLEM)
	if big:
		u.hp = minf(u.max_hp, u.hp + u.max_hp * RETOUR_HEILT)

## Krähen, bei jedem Hacken: hochheben und über den anderen fallen lassen
static func fallobst(s: Sim, u: Sim.Unit) -> void:
	u.skill += 1.0
	if not bereit(u):
		return
	var big := gross(s, Sim.KRAEHEN)
	var last: Sim.Unit = null
	for e in s.enemies:
		if _leicht(e) and e.shove_t <= 0.0 and e.pos.distance_squared_to(u.pos) < 9.0 and (big or e.kind != Sim.KOLOSS) and (last == null or Sim.E_HP[e.kind] > Sim.E_HP[last.kind]):
			last = e
	if last == null: # nichts zu heben da, sie warten auf den Nächsten
		return
	var ziel := s._densest(last.pos, 7.0, last)
	var wo := ziel.pos if ziel != null else last.pos
	_los(s, u, {"wen": last.id, "to": wo})
	last.vel = (wo - last.pos) / FALL_ZEIT
	last.shove_t = FALL_ZEIT
	last.fall = FALL_ZEIT
	last.stun = maxf(last.stun, 0.8)
	_gleich(s, last, s._troop_dmg(Sim.KRAEHEN) * FALL_MAL * (1.5 if last.kind == Sim.KOLOSS else 1.0), Sim.KRAEHEN, FALL_ZEIT, 2.3)

## Geist, nach jedem Zug durch die Gruppe
static func besessen(s: Sim, u: Sim.Unit) -> void:
	u.skill += 1.0
	if not bereit(u) or s.besessene.size() >= 8:
		return
	var best: Sim.Unit = null
	for e in s.enemies:
		if _leicht(e) and e.spuk <= 0.0 and e.pos.distance_squared_to(u.pos) < 6.0 and (best == null or e.hp > best.hp):
			best = e
	if best == null:
		return
	_los(s, u, {"wen": best.id})
	best.spuk = SPUK_ZEIT
	best.seele = gross(s, Sim.GEIST)
	s.besessene.append(best)

## Alle Besessenen, jeden Takt
static func takt(s: Sim) -> void:
	if s.besessene.is_empty():
		return
	var bleiben: Array[Sim.Unit] = []
	for e in s.besessene:
		if e.gone:
			continue
		e.spuk -= Sim.TICK
		e.stun = maxf(e.stun, 0.25) # tut sonst nichts mehr
		var d := s._troop_dmg(Sim.GEIST)
		if e.spuk <= 0.0:
			_schaden(s, e, d * SPUK_ENDE, Sim.GEIST)
			e.seele = false
			continue
		bleiben.append(e)
		var o: Sim.Unit = null
		var bd := 64.0
		for x in s.enemies:
			if x != e and _da(x) and x.spuk <= 0.0:
				var q := x.pos.distance_squared_to(e.pos)
				if q < bd:
					bd = q
					o = x
		if o != null and bd > 2.6 and e.shove_t <= 0.0:
			e.pos = e.pos.move_toward(o.pos, 2.6 * Sim.TICK)
			s._around(e, Sim.KETTLE_R + 0.6)
		if (s.tick + e.id) % 6 != 0:
			continue
		if o == null: # keiner mehr da: Er haut sich selbst
			_schaden(s, e, d * SPUK_MAL, Sim.GEIST)
			continue
		if bd > 6.0:
			continue
		var n := 0
		var schwer := 2.0 if e.kind == Sim.KOLOSS else 1.0
		if s.record_events:
			s.events.append({"e": "spukhieb", "id": e.id, "to": o.pos})
		for x in s.enemies:
			if x != e and _da(x) and x.spuk <= 0.0 and x.pos.distance_squared_to(e.pos) < 7.0:
				_schaden(s, x, d * SPUK_MAL * schwer, Sim.GEIST)
				n += 1
				if n >= 3:
					break
	s.besessene = bleiben

## Pilz, jedes Mal wenn sein Feld wirkt. d: Gift je Sekunde
static func hatschi(s: Sim, u: Sim.Unit, d: float) -> void:
	var r := u.home * (1.3 if gross(s, Sim.PILZ) else 1.0)
	u.skill += 1.0
	if not bereit(u):
		return
	var alle: Array[Sim.Unit] = []
	var giftig := 0
	for e in s.enemies:
		if _da(e) and e.pos.distance_squared_to(u.pos) < r * r:
			alle.append(e)
			giftig += 10 if Sim.is_boss(e.kind) else (1 if e.poison_t > 0.0 else 0)
	if giftig < 2: # für einen allein lohnt sich kein Niesen
		return
	_los(s, u, {"r": r})
	for e in alle:
		s._poison(e, d)
		e.slow_t = maxf(e.slow_t, 1.5)
		_schaden(s, e, e.poison * NIES_ZEIT, Sim.PILZ)

## Feuerteufel: weiter ist er in diesem Takt herumgekommen, als Winkel
static func runde(s: Sim, u: Sim.Unit, mitte: Vector2, winkel: float) -> void:
	u.skill += absf(winkel) / TAU
	if not bereit(u) or s._nearest(mitte, 2.6) == null:
		return
	var big := gross(s, Sim.FEUER)
	_los(s, u, {"to": mitte})
	for e in s.enemies:
		if _da(e) and e.pos.distance_squared_to(mitte) < 7.0:
			s._ignite(e, s._troop_dmg(Sim.FEUER))
	if big:
		for i in 7:
			s._flame(mitte + Vector2.from_angle(i * TAU / 7.0) * 2.6)
	_knall(s, mitte, 2.6, s._troop_dmg(Sim.FEUER) * FLAMME_MAL, Sim.FEUER)

## Rollmops am Ende seiner Bahn, n hat er umgeworfen
static func lawine(s: Sim, u: Sim.Unit, n: int) -> void:
	var big := gross(s, Sim.MOPS)
	if AN <= 0.0 or n < (LAWINE_AB - 1 if big else LAWINE_AB) and not bereit(u):
		return
	var r := minf(4.6, 2.6 + 0.15 * n)
	if s._nearest(u.pos, r) == null: # ausgerollt, wo keiner steht: Dann kracht es bei dem, der am nächsten ist
		var t := s._nearest(u.pos, 7.0)
		if t == null:
			return
		u.pos = t.pos + (u.pos - t.pos).normalized() * 1.2
	_los(s, u, {"r": r, "n": n})
	if big:
		for e in s.enemies:
			if _leicht(e) and e.pos.distance_squared_to(u.pos) < r * r:
				e.stun = maxf(e.stun, 1.5)
	_knall(s, u.pos, r, s._troop_dmg(Sim.MOPS) * (0.3 + LAWINE_MAL * mini(n, 14)), Sim.MOPS)

## Trommelhase: füllt anderen den Skill. Findet er niemanden, paukt er selbst.
static func zugabe(s: Sim, u: Sim.Unit, weit: float) -> void:
	u.skill += 1.0
	if not bereit(u):
		return
	var wer := []
	var viele := 3 if gross(s, Sim.HASE) else 1
	for i in s.troops.size():
		var o := s.troops[(s.zugabe_dran + i) % s.troops.size()]
		if o.kind < Sim.KINDS and o.kind != Sim.HASE and o.dead <= 0.0 and o.skill < VOLL[o.kind] and o.pos.distance_squared_to(u.pos) < weit * weit:
			o.skill = VOLL[o.kind]
			wer.append(o.id)
			if wer.size() >= viele:
				s.zugabe_dran = (s.zugabe_dran + i + 1) % s.troops.size()
				break
	if wer.is_empty() and s._nearest(u.pos, 5.0) == null:
		return
	_los(s, u, {"wer": wer})
	if wer.is_empty():
		for e in s.enemies:
			if _da(e) and e.pos.distance_squared_to(u.pos) < 25.0:
				_schaden(s, e, s._troop_dmg(Sim.HASE) * ZUGABE_KRACH, Sim.HASE)

## Krake, nach dem Griff: Ohrfeigen reihum
static func ohrfeigen(s: Sim, u: Sim.Unit, wen: Array[Sim.Unit]) -> void:
	u.skill += 1.0
	if not bereit(u):
		return
	var da := wen.filter(_da)
	if da.is_empty():
		return
	var big := gross(s, Sim.KRAKE)
	var viele := 12 if big else 8
	_los(s, u, {"wen": da.map(func(e: Sim.Unit) -> int: return e.id), "n": viele})
	for i in viele:
		_gleich(s, da[i % da.size()], s._troop_dmg(Sim.KRAKE) * PFEIFE_MAL, Sim.KRAKE, 0.45 + 0.1 * i)

## Ab Stufe GROSS bekommt der Nebenmann die Hälfte ab
static func nebenmann(s: Sim, e: Sim.Unit, dmg: float) -> void:
	for o in s.enemies:
		if o != e and _da(o) and o.pos.distance_squared_to(e.pos) < 4.0:
			_schaden(s, o, dmg * 0.5, Sim.KRAKE)
			return

## Suppenhuhn: Wird das nächste Ei ein Riesenei?
static func riesenei(s: Sim, u: Sim.Unit) -> bool:
	u.skill += 1.0
	if not bereit(u):
		return false
	_los(s, u)
	return true

## Es kullert von allein zu den Gegnern
static func kullern(s: Sim, g: Sim.Egg) -> void:
	if g.ziel == null or g.ziel.gone:
		g.ziel = s._densest(g.pos, 14.0)
	if g.ziel != null:
		g.pos = g.pos.move_toward(g.ziel.pos, 4.0 * Sim.TICK)

static func ei_platzt(s: Sim, g: Sim.Egg, mal: float) -> void:
	_knall(s, g.pos, 3.4, s._troop_dmg(Sim.HUHN) * EI_MAL * mal, Sim.HUHN)
	if gross(s, Sim.HUHN):
		for i in 4:
			s._lay(g.pos + Vector2.from_angle(i * TAU / 4.0 + 0.4) * 2.2, false)

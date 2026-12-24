class_name Regie
extends RefCounted
## Der vierte Relikt-Ast. Jedes Relikt ändert eine Regel des neuen Kampfs, keins gibt bloß mehr Kraft.
## Preise in Meta.COST_REGIE, Texte in Meta.RELICS, Kauf wie bei allen Relikten in save.gd.

const T := Sim.TICK
const PROBE_LEBEN := 0.4 # unter diesem Anteil springt die Generalprobe an
static var PROBE_DAUER := 8.0
static var DOMINO_AB := 6 # so lang muss eine Kette sein
static var DOMINO_PAUSE := 1.6

## Stammbesetzung: Die erste Auswahl zeigt nur Truppen, die mit gewählter Rolle zuerst.
static func erste_wahl(s: Dammbruch) -> void:
	if not s.relic(Sim.R_STAMM) or s.taken > 0 or s.player_level > 2:
		return
	var arten: Array = range(Sim.KINDS).filter(func(k: int) -> bool: return s.available("t%d" % k) and s.count[k] == 0)
	for i in range(arten.size() - 1, 0, -1): # mischen, immer mit demselben Würfel wie die Karten
		var j := s.card_rng.randi_range(0, i)
		var x: int = arten[i]
		arten[i] = arten[j]
		arten[j] = x
	var neu: Array = arten.filter(func(k: int) -> bool: return s.varianten[k] > 0)
	neu.append_array(arten.filter(func(k: int) -> bool: return s.varianten[k] == 0))
	for i in mini(s.offer.size(), neu.size()):
		s.offer[i] = "t%d" % neu[i]

## Zweitbesetzung: Wer am weitesten ist, rückt auf. Kippen kann davon keiner.
static func nachruecken(s: Dammbruch, k: int) -> void:
	if not s.relic(Sim.R_ZWEIT):
		return
	var best := -1
	for i in Sim.KINDS:
		if i != k and s.count[i] > 0 and s.level[i] < Sim.MAX_LEVEL - 1 and (best < 0 or s.level[i] * 3 + s.count[i] > s.level[best] * 3 + s.count[best]):
			best = i
	if best >= 0:
		s._learn("l", best)

## Doppelt hält besser: Zählt diese Karte gerade zweifach?
static func doppelt(s: Dammbruch, id: String) -> bool:
	return s.relic(Sim.R_DOPPELT) and id != "" and id == s.zuletzt

## Dominoeffekt: Die Kette springt zum Gegner, der am weitesten weg steht.
static func domino(s: Dammbruch, e: Sim.Unit) -> void:
	if not s.relic(Sim.R_DOMINO) or e.glied < DOMINO_AB or s.domino_ruhe > 0.0:
		return
	var o: Sim.Unit = null
	var weit := 16.0
	for x in s.enemies:
		var d := x.pos.distance_squared_to(e.pos)
		if d > weit and s.frei(x) and not s.riese(x) and x.pos.distance_squared_to(s.kp) < 200.0:
			weit = d
			o = x
	if o == null:
		return
	s.domino_ruhe = DOMINO_PAUSE
	s.dominos += 1
	var dir := (e.pos - o.pos).normalized()
	if s.record_events:
		s.events.append({"e": "domino", "von": e.pos, "hin": o.pos})
	s.umhauen(o, e.von, dir, 6.5, 1)

## Generalprobe: In der Not tobt die beste Truppe acht Sekunden lang, danach ist alles wie vorher.
static func probe(s: Dammbruch) -> void:
	s.domino_ruhe -= T
	if not s.relic(Sim.R_PROBE):
		return
	if s.probe >= 0:
		s.probe_t -= T
		if s.probe_t <= 0.0:
			_probe_aus(s)
		return
	var akt := s.wave / 7
	if akt < s.probe_ab or s.hp > s.max_hp * PROBE_LEBEN or s.lage != Dammbruch.STURMLAUF:
		return
	var k := s.liebling()
	if k < 0:
		for i in Sim.KINDS:
			if s.count[i] > 0 and not s.raging(i):
				k = i
	if k < 0: # es toben schon alle
		return
	s.probe_ab = akt + 1
	s.probe = k
	s.probe_t = PROBE_DAUER
	s.probe_los(k)
	if s.record_events:
		s.events.append({"e": "probe", "k": k})

static func _probe_aus(s: Dammbruch) -> void:
	var k := s.probe
	s.probe = -1
	if s.raging(k): # in der Zwischenzeit wirklich gekippt
		return
	for u in s.troops:
		if u.kind != k:
			continue
		u.r_t = 0.0
		u.hold = 0.0
		for e in s.geklebt(u): # wer noch dranhängt, fliegt weg
			e.an = null
			s.werfen(e, (e.pos - s.kp).normalized(), 4.0, true, 1, k)

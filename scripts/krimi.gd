class_name Krimi
extends Sim
## Welt 3, "Tote löffeln keine Suppe". Es ist Nacht: Kessel und Truppen treffen nur, was im Licht steht.
## Erbt alle Regeln von Sim und ändert nur, was anders ist. Vorerst eine kurze Probevorstellung mit einem Boss.
## Der Trick: Solange deine Seite handelt, stehen in `enemies` nur die Gegner im Licht, siehe _our_turn.

const LAENGE := 10 # Wellen bis zum Schluss
const HELLE_MAX := 5
const STRASSE := Vector2(-9.5, 13.0) # so breit ist die Straße, oben stehen Häuser
const ABSTAND := 11.0 # von Laterne zu Laterne
static var LICHT := 5.6 # Radius des Kessellichts am Anfang
static var LICHT_UP := 1.5 # je Karte "Mehr Licht"
static var GRELL := 0.14 # und so viel mehr Schaden nehmen alle, die im Licht stehen
static var LICHT_MIN := 4.4 # dunkler machen ihn auch Motten nicht: Wer am Kessel steht, ist immer zu sehen
static var LAMPE := 6.6 # Radius einer Laterne
static var VERRAT := 0.9 # wer angreift, ist so lange zu sehen
static var BISS := 0.75 # so viel Licht frisst eine Motte am Kessel
static var MOTTE_HP := 0.32 # im Vergleich zu einem Koloss
static var MOTTE_DMG := 0.12
static var LAMPE_ZEIT := 6.0 # so lange braucht eine Motte für eine Laterne
static var LAMPE_REST := 16.0 # danach geht sie wieder an, wenn der Kessel da ist
static var GRIFFE := 2 # nach so vielen Schlägen hat der Langfinger genug und haut ab
static var BEUTE := 0.05 # Anteil am nächsten Level-up, den er mitnimmt
static var RATE := 1.1 # Andrang im Vergleich zu Welt 1
static var TOUGH := 1.35 # Leben der Gegner im Vergleich zu Welt 1
static var HARM := 1.1 # Schaden der Gegner im Vergleich zu Welt 1
static var BOSS_LIFE := 38000.0
static var LAUER := 11.5 # so weit schleicht der Schattenmann um den Kessel
static var PACKT := 13.0 # so lange bleibt er höchstens im Licht
static var ERWISCHT := 0.15 # nach so viel verlorenem Leben ist er geblendet
static var BLIND := 6.0
static var bot_licht := 3 # für die Simulation: so oft nimmt ein Spieler höchstens "Mehr Licht"
## Leuchtet selbst: Radius je Art, wächst mit der Stufe
const LEUCHTET := {IRRLICHT: 3.2, FEUER: 2.8, VULKAN: 3.0, GEWITTER: 5.0, DRACHE: 5.0, PHOENIX: 4.5, DISCO: 6.5}
const FLIEHT := 1 # steht bei Langfingern in `look`: hat Beute und will weg

const NAMES: Dictionary = {W_GEMISCHT: "Üble Gegend", W_SCHNELL: "Lange Finger", W_WERFER: "Schüsse im Dunkeln", W_ANSTURM: "Mottenplage", W_KOLOSSE: "Schwere Jungs", W_RING: "Umstellt",
	W_ALLES: "Die ganze Unterwelt", W_GOLD: "Der große Coup", W_RUHE: "Zu still", W_BOSS1: "Der Schattenmann"}
const TIPS: Dictionary = {W_GEMISCHT: "wer im Dunkeln steht, ist nicht zu treffen", W_SCHNELL: "Langfinger klauen XP aus dem Kessel", W_WERFER: "Mündungsfeuer verrät die Ganoven",
	W_ANSTURM: "Motten fressen das Licht", W_RING: "von allen Seiten zugleich", W_ALLES: "alles gleichzeitig", W_GOLD: "irgendwo steht ein goldenes Schloss",
	W_RUHE: "Zeit zum Flicken", W_BOSS1: "nur im Licht verwundbar"}
## Anteil Motten, Ganoven und Überfälle aus dem Gully, der Rest sind Langfinger
const PARTS: Dictionary = {W_GEMISCHT: [0.05, 0.2, 0.1], W_SCHNELL: [0.05, 0.05, 0.3], W_WERFER: [0.05, 0.75, 0.05], W_ANSTURM: [0.6, 0.05, 0.3], W_KOLOSSE: [0.0, 0.1, 0.35], W_RING: [0.1, 0.25, 0.25],
	W_ALLES: [0.2, 0.35, 0.2], W_GOLD: [0.1, 0.2, 0.1], W_RUHE: [0.1, 0.0, 0.0], W_BOSS1: [0.15, 0.25, 0.1]}

class Laterne:
	var id: int
	var pos: Vector2
	var an := false
	var rest := 0.0 # so lange bleibt sie noch aus
	var biss := 0.0 # so weit ist sie schon angefressen

var laternen: Array[Laterne] = []
var next_lamp := 4.0
var helle := 0 # Karten "Mehr Licht"
var licht := LICHT # Radius jetzt gerade
var motten := 0 # so viele sitzen am Kessel
var strahlen: Array[Vector3] = [] # alles, was leuchtet: x, y, Radius
var alle: Array[Unit] = []
# Statistik
var verpasst := 0 # Beute, die entkommen ist
var gerettet := 0
var ausgefressen := 0
var erwischt := 0
var dunkel_zeit := 0.0 # Gegner-Sekunden im Dunkeln und insgesamt
var gegner_zeit := 0.0

func _init(s: int, with_events := false, load_out := {}) -> void:
	if int(load_out.get("stufe", 0)) > 0: # die Probevorstellung läuft immer gleich schwer
		load_out = load_out.duplicate()
		load_out.stufe = V_NORMAL
	super(s, with_events, load_out)
	_lamps()

# ---------------------------------------------------------------- Karten

func deck() -> Array[String]:
	return super() + (["h0"] as Array[String])

func available(id: String) -> bool:
	return helle < HELLE_MAX if id[0] == "h" else super(id)

func _learn(sort: String, i: int) -> void:
	if sort == "h":
		helle += 1
		if record_events:
			events.append({"e": "heller"})
	else:
		super(sort, i)

func extra_card(_id: String) -> Array:
	return ["Mehr Licht", tr("Lichtkreis %s ► %s Meter, +%d %% Schaden. Lockt mehr Motten an.") % [_meter(0), _meter(1), roundi(GRELL * 100.0)]]

func _meter(more: int) -> String:
	return str(roundi(LICHT + LICHT_UP * (helle + more)))

func extra_line() -> String:
	if boss != null:
		return ["Er lauert im Dunkeln", "Er ist im Licht, drauf!", "Geblendet, drauf!"][boss.look]
	if motten > 0:
		return tr("Motten fressen dein Licht: %d") % motten if motten > 1 else "Eine Motte frisst dein Licht"
	return ""

func headline(ev: Dictionary) -> Array:
	match ev.e:
		"klau":
			return ["Haltet den Dieb!", ""]
		"lampeaus":
			return ["Laterne aus!", ""] if ausgefressen == 1 or boss != null else [] # sonst stünde es dauernd da
		"heller":
			return ["Mehr Licht!", "kiste"]
		"packt":
			return ["Er kommt aus dem Schatten!", ""]
		"geblendet":
			return ["Geblendet!", "neue-truppe"]
		"schleicht":
			return ["Er ist wieder weg!", ""]
	return []

func welt() -> String:
	return "krimi"

func boss_kinds() -> Array[int]:
	return [BOSS, BOSS, BOSS]

func last_wave() -> int:
	return LAENGE

func wave_name(k: int) -> String:
	return NAMES.get(k, "")

func wave_tip(k: int) -> String:
	return TIPS.get(k, "")

func place_name(k: int) -> String:
	return ["", "Das goldene Schloss!", "Endlich Licht!", "Umstellt!", ""][k]

func enemy_name(k: int) -> String:
	return ["Langfinger", "Ganoven", "Motten", "Der Schattenmann", "", "", ""][k]

func worth(k: int) -> int:
	return 2 if k == KOLOSS else super(k)

func win_text() -> String:
	return "Fall gelöst! Der Schattenmann sitzt."

# ---------------------------------------------------------------- Straße und Licht

func _plan_waves() -> void: # alle vier Fragen, eine davon läuft bis zum Schattenmann durch
	if not wave_kinds.is_empty():
		wave_kinds.append(W_BOSS1)
		fragen.append(fragen[-1])
		return
	var leit := _neue_leitfrage()
	fragen.assign([-1, _neue_leitfrage(), _neue_leitfrage(), -1, _neue_leitfrage(), leit, leit, leit, -1, leit])
	wave_kinds.assign(range(LAENGE).map(func(i: int) -> int:
		return {0: W_GEMISCHT, 3: W_GOLD, 6: W_RING, 7: W_ALLES, 8: W_RUHE, 9: W_BOSS1}.get(i, Fragen.WELLE[maxi(0, fragen[i])])))
	for i in 3:
		wave_kinds.append(W_BOSS1)
		fragen.append(leit)

func boss_wave() -> int:
	return LAENGE - 1

func _walk() -> void:
	super()
	kp.y = clampf(kp.y, -5.0, 7.0)
	_lamps()

## Der Schattenmann ist nur gefährlich, wenn er zugreift. Dann rennt der Kessel zur nächsten Laterne, dort ist er zu treffen.
func _boss_wach() -> bool:
	return boss.look == 1

func _fluchtweg(d: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var bd := 200.0
	for l in laternen:
		var zu := l.pos - kp
		if l.an and zu.length_squared() < bd and zu.length_squared() > 6.0 and zu.dot(boss.pos - kp) < 0.0:
			bd = zu.length_squared()
			best = zu.normalized()
	d = (d + best * 0.8)
	if kp.y > 6.0 and d.y > 0.0 or kp.y < -4.0 and d.y < 0.0: # Hauswand
		d = Vector2(signf(d.x if absf(d.x) > 0.05 else kp.x - boss.pos.x), -0.2 * signf(d.y))
	return d.normalized()

## Laternen stehen abwechselnd links und rechts am Weg. Sie gehen an, wenn der Kessel vorbeikommt.
func _lamps() -> void:
	while next_lamp < kp.x + 48.0:
		var l := Laterne.new()
		l.id = next_id
		next_id += 1
		l.pos = Vector2(next_lamp, (3.4 if laternen.size() % 2 else -3.4) + rng.randf_range(-0.8, 0.8))
		laternen.append(l)
		next_lamp += ABSTAND
	for l in laternen:
		l.rest -= TICK
		if not l.an and l.rest <= 0.0 and l.pos.distance_squared_to(kp) < 72.0:
			_anknipsen(l)
	if tick % 50 == 0 and laternen[0].pos.x < kp.x - 44.0:
		laternen.pop_front()
		laternen.pop_front() # immer zwei, damit die Seiten weiter abwechseln
	var goal := maxf(LICHT_MIN, LICHT + LICHT_UP * helle - BISS * motten)
	licht = move_toward(licht, goal, 2.5 * TICK)

func _anknipsen(l: Laterne) -> void:
	l.an = true
	l.biss = 0.0
	l.rest = 0.0
	if record_events:
		events.append({"e": "lampe", "pos": l.pos})

func _ausknipsen(l: Laterne) -> void:
	l.an = false
	l.rest = LAMPE_REST
	ausgefressen += 1
	if record_events:
		events.append({"e": "lampeaus", "pos": l.pos})

func _glow_lights() -> void:
	strahlen.clear()
	strahlen.append(Vector3(kp.x, kp.y, licht))
	for l in laternen:
		if l.an:
			strahlen.append(Vector3(l.pos.x, l.pos.y, LAMPE * (1.0 - 0.45 * l.biss / LAMPE_ZEIT)))
	for u in troops:
		if u.dead <= 0.0 and LEUCHTET.has(u.kind):
			strahlen.append(Vector3(u.pos.x, u.pos.y, leuchtkraft(u)))

func leuchtkraft(u: Unit) -> float:
	return LEUCHTET[u.kind] + (0.35 * (level[u.kind] - 1) if u.kind < KINDS else 0.0)

func _shines(p: Vector2, size: float) -> bool:
	for v in strahlen:
		var dx := p.x - v.x
		var dy := p.y - v.y
		var r := v.z + size
		if dx * dx + dy * dy < r * r:
			return true
	return false

## Deine Seite sieht nur, was im Licht steht. Wer brennt, Beute trägt oder gerade angreift, leuchtet von selbst.
func _our_turn() -> void:
	_glow_lights()
	alle = enemies
	var seen: Array[Unit] = []
	for e in alle:
		e.glow -= TICK
		e.lit = e.glow > 0.0 or e.burn_t > 0.0 or _shines(e.pos, E_SIZE[e.kind])
		if not e.lit and (tick + e.id) % 4 == 0:
			for f in flames:
				if f.pos.distance_squared_to(e.pos) < 5.0:
					e.glow = 0.5
					e.lit = true
					break
		if e.lit:
			seen.append(e)
		gegner_zeit += TICK
		dunkel_zeit += 0.0 if e.lit else TICK
	enemies = seen
	_spots()

func _foes_turn() -> void:
	enemies = alle
	motten = 0

func _hurt(e: Unit, dmg: float, src: int) -> void:
	if e.lit:
		super(e, dmg * (1.0 + GRELL * helle), src)

func _troop(u: Unit) -> void:
	if u.target != null and not u.target.lit: # im Dunkeln verschwunden
		u.target = null
	super(u)

func _minion(u: Unit) -> void:
	if u.target != null and not u.target.lit:
		u.target = null
	super(u)

## Die Wachen bleiben im Licht, statt draußen im Dunkeln zu stehen.
func _post(u: Unit) -> Vector2:
	var p := super(u)
	return kp + (p - kp).limit_length(maxf(3.4, licht - 0.6)) if u.kind == SKELETT else p

# ---------------------------------------------------------------- Ablauf

func _next_place() -> void:
	var w := wave_kinds[wave]
	if W_PLACE.has(w):
		place_kind = W_PLACE[w]
	else:
		if bag.is_empty():
			bag = [ORT_GOLD, ORT_FRIEDHOF, ORT_FRIEDHOF, ORT_UMZINGELT]
		place_kind = bag.pop_at(rng.randi_range(0, bag.size() - 1)) if time > 1.0 else bag.pop_at(ORT_FRIEDHOF - 1)
	var l := _lamp_ahead(17.0) # der nächste Halt ist immer eine Laterne
	place = Vector2(l.pos.x, l.pos.y * 0.5)
	if place_kind == ORT_GOLD:
		var p := _guards(4 + int(_tier()))
		p.kind = LAGER
		var c := _spawn(SCHLAEGER, place, p)
		c.off = Vector2(1.2, 0.0)
		c.chest = true
		c.max_hp *= 7.0
		c.hp = c.max_hp
		prize = c
		_kommt(p, true)

func _bildmitte() -> Vector2: # einen Meter darüber, damit die Häuserzeile unter der Wellentafel hervorschaut
	return Vector2(kp.x + 2.5, kp.y * 0.4 - 1.0)

## Auf dieser Straße kommt man nur von links oder rechts.
func _am_rand(p: Vector2) -> Vector2:
	var m := _bildmitte()
	return Vector2(m.x + remap(p.y - m.y, BILD[0], -BILD[1], BILD[2], BILD[3]) * (1.0 if p.x > kp.x else -1.0), p.y)

func _lamp_ahead(far: float) -> Laterne:
	for l in laternen:
		if l.pos.x > kp.x + far:
			return l
	return laternen[-1]

func _spawning() -> void:
	var before := spawn_acc
	super()
	if spawn_acc > before:
		spawn_acc = before + (spawn_acc - before) * RATE

func _encounter(w: int) -> void:
	next_kind = RUDEL
	var parts: Array = PARTS[w]
	var r := rng.randf()
	var m: float = parts[0] * (1.0 + 0.15 * helle) * clampf(time / 200.0, 0.0, 1.0)
	if r < m:
		var p := _new_pack(_spot(), 0)
		p.attack = true
		for i in 1 + pack_size / 3 + helle / 3:
			_spawn(KOLOSS, p.pos, p)
		_kommt(p)
	elif r < m + parts[1]:
		var p := _new_pack(_spot(), rng.randi_range(0, 1))
		p.patience = rng.randf_range(1.0, 6.0)
		for i in pack_size - 1:
			_spawn(WERFER, p.pos, p)
		_kommt(p)
	elif r < m + parts[1] + parts[2] and time > 60.0:
		_gully(pack_size + 2)
	else:
		var p := _new_pack(_spot(), rng.randi_range(0, 2))
		for i in pack_size + 1:
			_spawn(SCHLAEGER, p.pos, p)
		_kommt(p)

## Sie klettern rings um den Kessel aus den Gullys.
func _gully(n: int) -> void:
	var p := _new_pack(kp + Vector2.from_angle(heading) * 2.5, rng.randi_range(0, 1))
	p.patience = 2.0
	p.kind = HINTERHALT
	for i in n:
		var e := _spawn(SCHLAEGER, p.pos, p)
		e.off = Vector2.from_angle(i * TAU / n) * 8.5
		e.pos = p.pos + e.off
		e.prev = e.pos
		e.emerge = 1.6
	if record_events:
		events.append({"e": "alarm", "pos": p.pos})

func _new_pack(at: Vector2, style: int) -> Pack:
	return super(Vector2(at.x, clampf(at.y, STRASSE.x, STRASSE.y)), style)

func _hp_grow() -> float: # die Probevorstellung ist kurz, dafür wächst alles etwas schneller
	return super()

func _spawn(k: int, at: Vector2, p: Pack = null) -> Unit:
	var e := super(k, at, p)
	e.max_hp *= TOUGH * (MOTTE_HP if k == KOLOSS else 1.0)
	e.hp = e.max_hp
	return e

func _enemy_dmg(e: Unit) -> float:
	return super(e) * HARM

# ---------------------------------------------------------------- Gegner

## Wer angreift, verrät sich: Mündungsfeuer oder blitzende Zähne.
func _swing(e: Unit, to: Vector2) -> void:
	super(e, to)
	e.glow = VERRAT
	if e.kind == SCHLAEGER and not e.chest and to == kp:
		e.home += 1.0
		if e.home >= GRIFFE:
			_klaut(e)

func _klaut(e: Unit) -> void:
	var loot := minf(maxf(0.0, earned - last_at), 1.0 + _gap(player_level) * BEUTE)
	if loot < 1.0: # nichts zu holen, dann prügelt er eben weiter
		e.home = 0.0
		return
	earned -= loot
	e.ttl = loot
	e.look = FLIEHT
	if record_events:
		events.append({"e": "klau", "pos": e.pos, "n": loot})

func _enemy(e: Unit) -> void:
	if e.emerge > 0.0 or e.anlauf > 0.0 or e.shove_t > 0.0 or e.stun > 0.0 or frozen > 0.0 and e.kind != BOSS:
		super(e)
		return
	match e.kind:
		BOSS:
			_schattenmann(e)
		KOLOSS:
			_motte(e)
		_:
			if e.look == FLIEHT and e.kind == SCHLAEGER:
				_flieht(e)
			else:
				super(e)

## Mit der Beute im Sack rennt er zurück ins Dunkle. Das Diebesgut leuchtet, man sieht ihn also bis zuletzt.
func _flieht(e: Unit) -> void:
	e.glow = 0.5
	var away := e.pos - kp
	e.pos += away.normalized() * E_SPEED[SCHLAEGER] * 1.25 * TICK * (0.5 if e.slow_t > 0.0 else 1.0)
	if away.length_squared() > 380.0:
		verpasst += 1
		e.gone = true
		if e.pack != null:
			e.pack.n -= 1

func _on_death(e: Unit, src: int) -> void:
	super(e, src)
	if e.look == FLIEHT and e.kind == SCHLAEGER:
		gerettet += 1
		earned += e.ttl
		if record_events:
			events.append({"e": "steal", "pos": e.pos})

## Motten wollen zum Licht: zur nächsten Laterne, sonst zum Kessel. Dort fressen sie es auf.
func _motte(e: Unit) -> void:
	if e.goal == Vector2.ZERO or (tick + e.id) % 15 == 0:
		e.goal = kp
		e.hold = 0.0
		var bd := e.pos.distance_squared_to(kp)
		for l in laternen:
			if l.an and l.pos.distance_squared_to(e.pos) < bd:
				bd = l.pos.distance_squared_to(e.pos)
				e.goal = l.pos
				e.hold = 1.0
	var slow := 0.5 if e.slow_t > 0.0 else 1.0
	var home := e.goal if e.hold > 0.0 else kp
	var spin := time * 1.4 + e.angle
	var at := home + Vector2.from_angle(spin) * (1.1 if e.hold > 0.0 else 3.0)
	var d := e.pos.distance_squared_to(home)
	e.pos = e.pos.move_toward(at + (at - e.pos).orthogonal() * 0.25 * sin(time * 3.0 + e.angle), 2.6 * slow * TICK)
	if e.hold > 0.0:
		if d < 5.0:
			for l in laternen:
				if l.an and l.pos == e.goal:
					l.biss += TICK * slow
					if l.biss >= LAMPE_ZEIT:
						_ausknipsen(l)
						e.goal = Vector2.ZERO
	elif d < 16.0:
		motten += 1
		e.cd -= TICK
		if e.cd <= 0.0:
			e.cd = E_INTERVAL[KOLOSS]
			_hurt_kettle(KOLOSS, _enemy_dmg(e) * MOTTE_DMG)

# ---------------------------------------------------------------- Der Schattenmann

func _boss_place() -> void:
	prize = null
	halt = 0.0
	place_kind = ORT_BOSS
	var l := _lamp_ahead(12.0)
	place = Vector2(l.pos.x, l.pos.y * 0.5)
	boss = _spawn(BOSS, kp + Vector2(LAUER, -6.0))
	boss.max_hp = difficulty * BOSS_LIFE
	boss.hp = boss.max_hp
	boss.hold = 7.0
	boss.angle = -0.5
	stolen = 0.0
	boss_times.append(time)

## Er schleicht im Dunkeln um den Kessel und dreht die Laternen aus. Ist es finster genug, greift er zu, und dafür muss er ins Licht.
## Wer ihm dort genug wehtut, blendet ihn: Alle Laternen springen an, und er steht da wie im Verhör.
## e.look: 0 lauert, 1 greift zu, 2 geblendet
func _schattenmann(e: Unit) -> void:
	e.cd -= TICK
	e.hold -= TICK
	match e.look:
		0:
			_lauert(e)
		1:
			var to := kp - e.pos
			if to.length() > KETTLE_R + 2.0:
				e.pos += to.normalized() * (Flucht.SCHATTEN_TEMPO if Flucht.AN else 2.3) * TICK * (0.85 if e.slow_t > 0.0 else 1.0)
			elif e.cd <= 0.0:
				e.cd = E_INTERVAL[BOSS]
				_swing(e, kp)
				if Flucht.AN:
					Flucht.erwischt(self, e, Flucht.SCHATTEN_WUCHT, 9.0)
				else:
					_hurt_kettle(BOSS, _enemy_dmg(e))
				_wischt(e, 14.0, 6)
			if e.home - e.hp > e.max_hp * ERWISCHT:
				erwischt += 1
				e.look = 2
				e.hold = BLIND
				for l in laternen:
					if not l.an and l.pos.distance_squared_to(kp) < 400.0:
						_anknipsen(l)
				if record_events:
					events.append({"e": "geblendet", "pos": e.pos})
			elif e.hold <= 0.0:
				_verschwindet(e)
		2:
			if e.hold <= 0.0:
				_verschwindet(e)

func _verschwindet(e: Unit) -> void:
	e.look = 0
	e.hold = 9.0
	e.angle = (e.pos - kp).angle()
	if record_events:
		events.append({"e": "schleicht", "pos": e.pos})

func _lauert(e: Unit) -> void:
	var lamp: Laterne = null
	var bd := 340.0
	for l in laternen:
		if l.an and l.pos.distance_squared_to(kp) < 230.0 and l.pos.distance_squared_to(e.pos) < bd:
			bd = l.pos.distance_squared_to(e.pos)
			lamp = l
	if lamp != null and e.hold < 5.0: # erst eine Laterne nach der anderen
		if bd > 4.0:
			e.pos = e.pos.move_toward(lamp.pos, 2.6 * TICK)
		else:
			lamp.biss += TICK * 2.0
			if lamp.biss >= LAMPE_ZEIT:
				_ausknipsen(lamp)
	else:
		e.angle += 0.17 * TICK
		var at := kp + Vector2.from_angle(e.angle) * LAUER
		at.y = clampf(at.y, STRASSE.x + 0.5, STRASSE.y)
		e.pos = e.pos.move_toward(at, 3.2 * TICK)
		if e.hold <= 0.0:
			e.look = 1
			e.hold = PACKT
			e.home = e.hp
			if record_events:
				events.append({"e": "packt", "pos": e.pos})
			return
	if e.cd <= 0.0: # seine langen Arme reichen auch aus dem Schatten
		e.cd = 2.6
		_wischt(e, 30.0, 2)

func _wischt(e: Unit, r2: float, most: int) -> void:
	var n := 0
	for list: Array[Unit] in [troops, minions]:
		for u in list:
			if n < most and u.dead <= 0.0 and not u.gone and u.air <= 0.0 and not FLYING[u.kind] and u.pos.distance_squared_to(e.pos) < r2:
				_hurt_friend(u, _enemy_dmg(e))
				n += 1
	if n > 0:
		_swing(e, e.pos)

func _boss_down() -> void: # Ende der Probevorstellung
	super()
	decision = false
	over = true
	won = true

func defeat_reason() -> Dictionary:
	var r := super()
	match r.kind:
		SCHLAEGER:
			r.tip = "Es kamen zu viele durch. Mehr Licht zeigt sie früher, Bombenschleime und Golems räumen am Kessel auf."
		WERFER:
			r.tip = "Ganoven schießen aus dem Dunkeln. Mehr Licht, Irrlichter und Feuerteufel machen sie sichtbar."
		KOLOSS:
			r.tip = "Motten haben dein Licht gefressen. Irrlichter und Krähen holen sie schnell herunter."
		BOSS:
			r.tip = "Der Schattenmann ist nur im Licht verwundbar. Spar dir Kraft und Stufen für den Moment, in dem er zugreift."
	return r

func fingerprint() -> String:
	return (super() + str(helle, ausgefressen, gerettet, verpasst, snappedf(licht, 0.001))).md5_text()

func relikt_haerte() -> float:
	return 0.0

class_name Finster
extends Dammbruch
## Der Krimi mit dem neuen Kampf: "Tote löffeln keine Suppe". Start: dammbruch=1 welt=krimi.
##
## Die eigene Regel: Im Dunkeln kommt keiner zu Fall.
## 1. Deine Leute treffen nur, was im Licht steht. Aus dem Dunkeln schleicht die Horde heran, zu sehen sind nur ihre Augen.
## 2. Nur wer im Licht hinfällt, bleibt liegen. Wer im Dunkeln landet, steht wieder auf (_aus), höchstens STEHAUF Mal. Weit wegwerfen hilft hier also wenig.
##    Wer brennt oder gerade vom Blitz oder Knall geblendet ist, leuchtet selbst und bleibt auch im Dunkeln liegen.
## 3. Licht machen der Kessel, die Laternen am Weg, Irrlichter, alles Brennende und jeder Knall.
## 4. An der Mauer fällt der Strom aus: keine Laternen, der Kessel glimmt nur noch. Dann zählt, was du selbst an Licht mitbringst.
## 5. Bricht der Damm, wird für ein paar Sekunden die ganze Straße taghell.
## Motten und Langfinger klauen Licht, wer sie erwischt, bekommt es zurück.
##
## Der Trick: Solange deine Seite handelt, stehen in `enemies` nur die Gegner im Licht, siehe _our_turn. Alles andere fragt frei().

const HELLE_MAX := 6
const STRASSE := Vector2(-8.6, 16.0) # so breit ist die Straße, oben stehen Häuser
const ABSTAND := 11.0 # von Laterne zu Laterne
static var LICHT := 5.4 # Radius des Kessellichts am Anfang
static var LICHT_UP := 1.0 # je Karte "Mehr Licht"
static var GRELL := 0.08 # und so viel mehr Schaden nehmen alle, die im Licht stehen
static var LICHT_MIN := 3.9 # dunkler wird es nie: Wer am Kessel steht, ist immer zu sehen
static var LAMPE := 6.0 # Radius einer Laterne
static var VERRAT := 0.9 # wer angreift, ist so lange zu sehen
static var LAMPE_ZEIT := 6.0 # so lange braucht eine Motte für eine Laterne
static var LAMPE_REST := 16.0 # danach geht sie wieder an, wenn der Kessel da ist
static var NOTSTROM := 0.72 # so viel Kessellicht bleibt beim Stromausfall
static var GRIFFE := 2 # nach so vielen Schlägen greift der Langfinger ins Licht und haut ab
static var BEUTE := 0.45 # so viel Radius nimmt er mit
const DIEBE := 4 # mehr sind nie gleichzeitig unterwegs
static var MOTTE_HP := 0.35 # im Vergleich zu einem Koloss
static var MOTTE_DMG := 0.12
static var STEHAUF := 3 # so oft steht einer im Dunkeln wieder auf
static var WIEDER := 0.5 # mit so viel Leben steht einer im Dunkeln wieder auf
static var TAGHELL := 7.0 # so lange bleibt es nach dem Dammbruch hell
static var TAG_WEIT := 22.0
static var bot_licht := 2 # für Automaten: so oft nehmen sie "Mehr Licht"
## Leuchtet selbst: Radius je Art, wächst mit der Stufe und nach dem Ausrasten mit jeder passenden Karte
const LEUCHTET := {IRRLICHT: 3.0, FEUER: 2.8}
## Wer selbst Licht macht, sieht, wohin er schlägt. Alle anderen treffen im Halbdunkel schwächer, bis genug "Mehr Licht" da ist (siehe wucht).
const HELL_VON_SELBST: Array[int] = [IRRLICHT, FEUER, SCHLEIM]
static var EIGENLICHT := 1.3
static var HALBDUNKEL := 0.55
static var LICHT_WUCHT := 0.1 # je Karte "Mehr Licht"
static var BLENDET := 1.8 # so viel mehr tut selbst gemachtes Licht den Bossen weh
static var HAERTER := 1.4 # Härte aller Stürme ab dem zweiten Akt
const FLIEHT := 1 # steht bei Langfingern in `look`: hat Licht im Sack und will weg

## Wie bei Dammbruch: Gegner je Schub, Leben, Seiten, Motten, Ganoven, Schübe, Härte
static var NACHT: Array = [
	[14, 1.0, 1, 0, 0, 1, 1.0],
	[24, 1.5, 2, 0, 3, 1, 1.0],
	[30, 2.0, 2, 4, 0, 2, 1.0],
	[36, 2.6, 3, 2, 6, 2, 1.0],
	[46, 3.2, 3, 6, 4, 2, 1.0],
	[100, 3.8, 3, 4, 6, 1, 1.0],
	[36, 3.8, 3, 6, 2, 1, 1.1],
	[66, 4.2, 3, 4, 8, 2, 1.15],
	[76, 4.6, 2, 12, 4, 2, 1.25],
	[86, 5.0, 5, 6, 12, 2, 1.35],
	[86, 5.4, 2, 18, 4, 2, 1.45],
	[96, 5.8, 4, 8, 14, 2, 1.6],
	[140, 6.3, 5, 10, 12, 2, 1.8],
	[56, 6.3, 3, 6, 6, 1, 1.8],
	[100, 6.8, 5, 8, 14, 2, 1.95],
	[110, 7.2, 3, 24, 6, 2, 2.1],
	[120, 7.8, 5, 10, 18, 2, 2.4],
	[120, 8.2, 2, 28, 8, 2, 2.6],
	[130, 8.8, 5, 14, 18, 2, 2.9],
	[210, 9.6, 5, 18, 18, 2, 3.4],
	[70, 9.6, 3, 8, 10, 1, 3.2]]
static var BOSS_NACHT: Array[float] = [15000.0, 110000.0, 200000.0]
const STURMNAMEN: Array[String] = ["Üble Gegend", "Schritte hinter dir", "Mottenplage", "Schüsse im Dunkeln", "Lange Finger", "", "",
	"Falsche Fährte", "Die Motten sind zurück", "Hinterhalt", "Alle Lampen fressen", "Die ganze Unterwelt", "", "",
	"Nebel am Hafen", "Schwarzer Schwarm", "Kreuzfeuer", "Kein Licht am Kai", "Die letzte Spur", "", ""]
# Obermotte
static var STURZ_ALLE := 6.0
static var STURZ_ZIEL := 1.2
static var HAPPEN := 0.8 # so viel Radius frisst sie je Sturzflug
static var SATT := 3 # nach so vielen Happen ist sie zu dick zum Fliegen
static var PLUMPS := 5.5
# Kommissar
static var KEGEL := 2.7 # Radius des Scheinwerfers am Boden
static var VERHOER := 1.3 # so lange muss jemand darin stehen
static var ZELLE := 5.0 # so lange sitzt er danach
static var PROTOKOLL := 5.0 # nach drei Festnahmen muss er so lange schreiben
# Schattenmann
static var LAUER := 10.5 # so weit schleicht er um den Kessel
static var PACKT := 13.0 # so lange bleibt er höchstens im Licht
static var ERWISCHT := 0.12 # nach so viel verlorenem Leben ist er geblendet
static var BLIND := 6.0

class Laterne:
	var id: int
	var pos: Vector2
	var an := false
	var rest := 0.0 # so lange bleibt sie noch aus
	var biss := 0.0 # so weit ist sie schon angefressen

class Schein: # kurzes Licht: Knall, Blitz
	var pos: Vector2
	var r: float
	var t: float

var laternen: Array[Laterne] = []
var next_lamp := 4.0
var helle := 0 # Karten "Mehr Licht"
var licht := LICHT # Radius jetzt gerade
var motten := 0 # so viele fressen gerade am Kessel
var geklaut := 0 # so viele Handvoll Licht sind gerade weg
var gefressen := 0.0 # das hat die Obermotte im Bauch
var strom := true
var tag := 0.0
var scheine: Array[Schein] = []
var kegel := Vector2.INF # hier steht der Scheinwerfer des Kommissars
var sucht := -1 # und diese Art sucht er
var seite := -1 # von wo der letzte Trupp kam
var strahlen: Array[Vector3] = [] # alles, was leuchtet: x, y, Radius
var alle: Array[Unit] = []
var wir := false # deine Seite ist dran, in `enemies` steht nur, was im Licht ist
# nur zum Messen
var verpasst := 0
var gerettet := 0
var ausgefressen := 0
var wieder := 0 # so oft ist einer im Dunkeln wieder aufgestanden
var verhaftet := 0
var dunkel_zeit := 0.0 # Gegner-Sekunden im Dunkeln und insgesamt
var gegner_zeit := 0.0

func _init(s: int, with_events := false, load_out := {}) -> void:
	super(s, with_events, load_out)
	_lamps()

func welt() -> String:
	return "krimi"

func sturm(w: int) -> Array:
	var s: Array = NACHT[mini(w, NACHT.size() - 1)]
	if w >= 7:
		s = s.duplicate()
		s[6] *= HAERTER
	return s

func wucht(k: int) -> float:
	return super(k) * ((EIGENLICHT if k in HELL_VON_SELBST else HALBDUNKEL) + LICHT_WUCHT * helle)

func sturm_zahl() -> int:
	return NACHT.size()

func boss_kinds() -> Array[int]:
	return [DECKEL, SCHLEMMER, BOSS]

func lid_on() -> bool: # hier gibt es keinen Deckel, die Obermotte leiht sich nur seinen Platz
	return false

# ---------------------------------------------------------------- Karten und Texte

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

## Für Automaten: erst ein wenig Licht, dann weiter wie auf dem Friedhof
func nimm() -> bool:
	if offer.has("h0") and helle < mini(bot_licht, 1 + wave / 4) and wave > 0:
		return take("h0")
	return super()

func extra_card(_id: String) -> Array:
	return ["Mehr Licht", tr("Dein Lichtkreis wächst von %s auf %s Meter. Alles darin nimmt %d %% mehr Schaden.") % [_meter(0), _meter(1), roundi(GRELL * 100.0)]]

func _meter(more: int) -> String:
	var m := str(snappedf(LICHT + LICHT_UP * (helle + more), 0.1))
	return m if TranslationServer.get_locale().begins_with("en") else m.replace(".", ",")

func extra_line() -> String:
	if boss != null:
		if boss.akt == Flucht.BENOMMEN:
			return "Zu dick zum Fliegen, drauf!" if boss.kind == DECKEL else "Er schreibt das Protokoll, drauf!"
		match boss.kind:
			DECKEL:
				return "Sie frisst dein Licht"
			SCHLEMMER:
				return tr("Er sucht: %s") % tr(T_NAMES[sucht]) if sucht >= 0 else ""
		return ["Er lauert im Dunkeln", "Er ist im Licht, drauf!", "Geblendet, drauf!"][boss.look]
	if not strom:
		return "Stromausfall! Nur eigenes Licht hilft"
	if geklaut > 0:
		return "Langfinger klauen dein Licht"
	if motten > 0:
		return "Motten fressen dein Licht"
	return ""

func headline(ev: Dictionary) -> Array:
	match ev.e:
		"stromaus":
			return ["Stromausfall!", ""]
		"stroman":
			return ["Es werde Licht!", "kiste"]
		"heller":
			return ["Mehr Licht!", "kiste"]
		"packt":
			return ["Er kommt aus dem Schatten!", ""]
		"geblendet":
			return ["Geblendet!", "neue-truppe"]
		"plumps":
			return ["Vollgefressen!", "neue-truppe"]
		"protokoll":
			return ["Erst das Protokoll!", "neue-truppe"]
		"verhaftet":
			return ["Festgenommen!", ""] if verhaftet <= ev.n else []
	return super(ev)

func wave_name(k: int) -> String:
	if k >= W_BOSS1 and k <= W_BOSS3:
		return ["Die Obermotte", "Der Kommissar", "Der Schattenmann"][k - W_BOSS1]
	if k == W_ALLES:
		return "Stromausfall"
	return super(k) if k == W_GEMISCHT and (not nackt or not zwischen.is_empty()) else STURMNAMEN[falte(wave)]

func wave_tip(k: int) -> String:
	return {W_BOSS1: "frisst dein Licht, bis sie nicht mehr fliegen kann", W_BOSS2: "verhaftet, wovon du am meisten hast", W_BOSS3: "ist nur im Licht zu treffen",
		W_KOLOSSE: "Motten fressen Licht", W_ALLES: "da hilft nur eigenes Licht"}.get(k, super(k))

func wave_title(w: int) -> String:
	return super(w) if art(w) != NORMAL else STURMNAMEN[falte(w)]

func enemy_name(k: int) -> String:
	return ["Langfinger", "Ganoven", "Motten", "Der Schattenmann", "", "Die Obermotte", "Der Kommissar"][k]

func win_text() -> String:
	return "Fall gelöst! Der Schattenmann sitzt." if nackt or bosses >= 3 else super()

func defeat_reason() -> Dictionary:
	var r := super()
	if boss != null:
		r.tip = {DECKEL: "Die Obermotte frisst Licht, bis sie nicht mehr fliegen kann. Dann liegt sie da und ist leicht zu treffen.",
			SCHLEMMER: "Der Kommissar sucht immer die Art, von der am meisten da ist. Wer zwei Sorten hat, verliert nie alle auf einmal.",
			BOSS: "Der Schattenmann ist nur im Licht verwundbar. Je heller es um dich ist, desto länger bekommst du ihn zu fassen."}[boss.kind]
	elif not strom:
		r.tip = "Beim Stromausfall hilft nur eigenes Licht: Feuer, Blitze, Knalle oder die Karte Mehr Licht."
	elif gegner_zeit > 0.0 and dunkel_zeit / gegner_zeit > 0.7:
		r.tip = "Die meisten standen im Dunkeln, dort sind sie nicht zu treffen. Bring mehr Licht mit."
	return r

# ---------------------------------------------------------------- Straße und Laternen

func _walk() -> void:
	super()
	kp.y = clampf(kp.y, -5.0, 7.0)
	_lamps()

## Laternen stehen abwechselnd links und rechts am Weg. Sie gehen an, wenn der Kessel vorbeikommt.
func _lamps() -> void:
	while next_lamp < kp.x + 48.0:
		var l := Laterne.new()
		l.id = neue_id()
		l.pos = Vector2(next_lamp, (3.4 if laternen.size() % 2 else -3.4) + rng.randf_range(-0.8, 0.8))
		laternen.append(l)
		next_lamp += ABSTAND
	for l in laternen:
		l.rest -= TICK
		if strom and not l.an and l.rest <= 0.0 and l.pos.distance_squared_to(kp) < 90.0:
			_anknipsen(l)
	if tick % 50 == 0 and laternen[0].pos.x < kp.x - 44.0:
		laternen.pop_front()
		laternen.pop_front() # immer zwei, damit die Seiten weiter abwechseln
	var ziel := (LICHT + LICHT_UP * helle) * (1.0 if strom else NOTSTROM) * (1.0 - 0.4 * motten / (motten + 8.0)) - BEUTE * geklaut - gefressen
	licht = move_toward(licht, maxf(LICHT_MIN, ziel), 2.5 * TICK)
	tag = maxf(0.0, tag - TICK)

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

func _strom(an: bool) -> void:
	if strom == an:
		return
	strom = an
	for l in laternen:
		if l.an and not an:
			l.an = false
			l.biss = 0.0
			if record_events:
				events.append({"e": "lampeaus", "pos": l.pos})
	if record_events:
		events.append({"e": "stroman" if an else "stromaus"})

# ---------------------------------------------------------------- Licht

## Von rausch.gd: Hier knallt oder blitzt es, das macht kurz hell. Wer darin steht, ist sofort zu treffen.
func aufleuchten(p: Vector2, r: float, t: float) -> void:
	for e in (enemies if alle.is_empty() else alle):
		if e.pos.distance_squared_to(p) < r * r:
			e.lit = true
			e.glow = maxf(e.glow, t)
			e.blind = time + t + 0.8
	if scheine.size() >= 14:
		scheine.pop_front()
	var s := Schein.new()
	s.pos = p
	s.r = r
	s.t = t
	scheine.append(s)

func taghell() -> float: # 0 bis 1
	return clampf(tag / 2.5, 0.0, 1.0)

func _glow_lights() -> void:
	strahlen.clear()
	strahlen.append(Vector3(kp.x, kp.y, licht + TAG_WEIT * taghell()))
	for l in laternen:
		if l.an:
			strahlen.append(Vector3(l.pos.x, l.pos.y, LAMPE * (1.0 - 0.45 * l.biss / LAMPE_ZEIT)))
	for u in troops:
		if u.dead <= 0.0 and LEUCHTET.has(u.kind):
			strahlen.append(Vector3(u.pos.x, u.pos.y, leuchtkraft(u)))
	for s in scheine:
		s.t -= TICK
		strahlen.append(Vector3(s.pos.x, s.pos.y, s.r))
	scheine = scheine.filter(func(s: Schein) -> bool: return s.t > 0.0)
	var n := 0
	for e in alle: # brennende Läufer sind Fackeln
		if e.fackel > 0.0 and n < 12:
			n += 1
			strahlen.append(Vector3(e.pos.x, e.pos.y, 2.6))
	if kegel != Vector2.INF:
		strahlen.append(Vector3(kegel.x, kegel.y, KEGEL))

func leuchtkraft(u: Unit) -> float:
	return LEUCHTET[u.kind] + 0.35 * (level[u.kind] - 1) + (0.12 * minf(8.0, ausbau[u.kind]) if raging(u.kind) else 0.0)

func hell(p: Vector2, size := 0.4) -> bool:
	for v in strahlen:
		var dx := p.x - v.x
		var dy := p.y - v.y
		var r := v.z + size
		if dx * dx + dy * dy < r * r:
			return true
	return false

## Deine Seite sieht nur, was im Licht steht. Wer brennt, Beute trägt oder gerade angreift, leuchtet von selbst.
func _our_turn() -> void:
	alle = enemies
	wir = true
	_glow_lights()
	var seen: Array[Unit] = []
	for e in alle:
		e.glow -= TICK
		e.lit = e.glow > 0.0 or e.burn_t > 0.0 or e.fackel > 0.0 or e.bes > 0.0 or e.an != null or e.zb > 0 or e == boss and e.kind != BOSS or hell(e.pos, E_SIZE[e.kind])
		if e.lit:
			seen.append(e)
		gegner_zeit += TICK
		dunkel_zeit += 0.0 if e.lit else TICK
	enemies = seen
	_spots()

func _foes_turn() -> void:
	enemies = alle
	wir = false
	motten = 0
	_spots()

func frei(e: Unit) -> bool:
	return e.lit and super(e)

func _hurt(e: Unit, dmg: float, src: int) -> void:
	if e.lit:
		super(e, dmg * (1.0 + GRELL * helle) * (BLENDET if riese(e) and src - 1 in HELL_VON_SELBST else 1.0), src)

func _boss_treffer(e: Unit, k: int, teil: float) -> void:
	if e.lit:
		super(e, k, teil)

## Im Dunkeln steht jeder wieder auf. Nur wer im Licht liegt, bleibt liegen.
func _aus(e: Unit, art_: String) -> void:
	if not e.gone and e.r_n < STEHAUF and not riese(e) and e.bes <= 0.0 and e.burn_t <= 0.0 and e.blind < time and not hell(e.pos):
		e.r_n += 1
		wieder += 1
		e.tot = false
		e.lit = false
		e.glow = 0.0
		e.hp = maxf(1.0, e.max_hp * WIEDER)
		e.stun = 1.6
		if record_events:
			events.append({"e": "wieder", "id": e.id, "pos": e.pos})
		return
	super(e, art_)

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

func _kippen(k: int) -> void:
	super(k)
	tag = TAGHELL
	if record_events:
		events.append({"e": "taghell"})

# ---------------------------------------------------------------- Stürme

func _aufstellen() -> void:
	_strom(art(wave) != MAUER)
	super()

func _geschafft() -> void:
	if art(wave) == MAUER:
		_strom(true)
		tag = maxf(tag, 3.0)
	geklaut = 0
	super()

## Oben stehen Häuser: Die Horde kommt von links, von rechts und von vorn.
func _reihe(a: float, n: int, dicke: int, werfer: int, leben: float) -> void:
	seite += 1
	super([0.0, PI, PI * 0.5, 0.55, PI - 0.55][seite % 5], n, dicke, werfer, leben)
	var p: Pack = packs[-1]
	for e in enemies:
		if e.pack == p and p != null:
			var y := e.wo.y
			if y < STRASSE.x:
				y = STRASSE.x + fmod(STRASSE.x - y, 6.0)
			var hin := Vector2(0, y - e.wo.y)
			e.wo += hin
			e.off += hin
			e.pos += hin
			e.prev = e.pos

func _new_pack(at: Vector2, style: int) -> Pack:
	return super(Vector2(at.x, maxf(at.y, STRASSE.x)), style)

func _bildmitte() -> Vector2: # einen Meter darüber, damit die Häuserzeile unter der Wellentafel hervorschaut
	return Vector2(kp.x + 2.5, kp.y * 0.4 - 1.0)

## Auf dieser Straße kommt man nur von links, von rechts oder von vorn.
func _am_rand(p: Vector2) -> Vector2:
	if p.y > kp.y + 9.0:
		return super(p)
	var m := _bildmitte()
	return Vector2(m.x + remap(p.y - m.y, BILD[0], -BILD[1], BILD[2], BILD[3]) * (1.0 if p.x > kp.x else -1.0), p.y)

func _spawn(k: int, at: Vector2, p: Pack = null) -> Unit:
	var e := super(k, at, p)
	if k == KOLOSS:
		e.max_hp *= MOTTE_HP
		e.hp = e.max_hp
	if wir: # mitten in unserem Zug geplatzt, etwa der Wackelpudding: gehört auch in die volle Liste, sonst ist das Stück für immer weg
		alle.append(e)
		e.lit = true
	return e

# ---------------------------------------------------------------- Gegner

## Wer angreift, verrät sich: Mündungsfeuer oder blitzende Zähne.
func _swing(e: Unit, to: Vector2) -> void:
	super(e, to)
	e.glow = maxf(e.glow, VERRAT)
	if e.kind == SCHLAEGER and to == kp and e.look != FLIEHT and geklaut < DIEBE and art(wave) != BOSSKAMPF:
		e.home += 1.0
		if e.home >= GRIFFE:
			e.look = FLIEHT
			geklaut += 1
			if record_events:
				events.append({"e": "klau", "pos": e.pos, "n": 1})

func _enemy(e: Unit) -> void:
	if e.an != null or e.air > 0.0 or e.bes > 0.0 or e.fackel > 0.0 or e.emerge > 0.0 or e.anlauf > 0.0 or e.shove_t > 0.0 or e.stun > 0.0:
		super(e)
		return
	match e.kind:
		BOSS:
			_schattenmann(e)
		DECKEL:
			_obermotte(e)
		SCHLEMMER:
			_kommissar(e)
		KOLOSS:
			if e.zb > 0 or e.pack != null and not e.pack.attack:
				super(e)
			else:
				_motte(e)
		_:
			if e.look == FLIEHT and e.kind == SCHLAEGER:
				_flieht(e)
			else:
				super(e)

## Mit einer Handvoll Licht im Sack rennt er zurück ins Dunkle. Das Diebesgut leuchtet, man sieht ihn also bis zuletzt.
func _flieht(e: Unit) -> void:
	e.glow = 0.5
	var weg := e.pos - kp
	e.pos += Vector2(weg.x, weg.y * 0.5).normalized() * E_SPEED[SCHLAEGER] * 1.6 * TICK * (0.5 if e.slow_t > 0.0 else 1.0)
	e.pos.y = maxf(e.pos.y, STRASSE.x)
	if weg.length_squared() > 380.0:
		verpasst += 1
		e.gone = true
		if e.pack != null:
			e.pack.n -= 1

func _on_death(e: Unit, src: int) -> void:
	super(e, src)
	if e.look == FLIEHT and e.kind == SCHLAEGER:
		gerettet += 1
		geklaut = maxi(0, geklaut - 1)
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
	var at := home + Vector2.from_angle(time * 1.4 + e.angle) * (1.1 if e.hold > 0.0 else 4.6)
	var d := e.pos.distance_squared_to(home)
	e.pos = e.pos.move_toward(at + (at - e.pos).orthogonal() * 0.25 * sin(time * 3.0 + e.angle), 3.4 * slow * TICK)
	if e.hold > 0.0:
		if d < 5.0:
			for l in laternen:
				if l.an and l.pos == e.goal:
					l.biss += TICK * slow
					if l.biss >= LAMPE_ZEIT:
						_ausknipsen(l)
						e.goal = Vector2.ZERO
	elif d < 30.0:
		motten += 1
		e.cd -= TICK
		if e.cd <= 0.0:
			e.cd = E_INTERVAL[KOLOSS]
			_hurt_kettle(KOLOSS, _enemy_dmg(e) * MOTTE_DMG)

# ---------------------------------------------------------------- Bosse

func _boss_kommt() -> void:
	super()
	boss.max_hp = BOSS_NACHT[bosse().find(falte(wave))] * boss_mal()
	boss.hp = boss.max_hp
	boss.pos = kp + Vector2(LAUER + 2.0, -4.0)
	boss.prev = boss.pos
	boss.hold = 5.0
	boss.angle = -0.5
	boss.akt_cd = 4.0
	gefressen = 0.0
	kegel = Vector2.INF
	sucht = -1

func _boss_down() -> void:
	super()
	gefressen = 0.0
	kegel = Vector2.INF
	sucht = -1
	tag = maxf(tag, 4.0)

func _boss_wach() -> bool:
	match boss.kind:
		BOSS: # nur gefährlich, wenn er zugreift
			return boss.look == 1
		DECKEL:
			return boss.akt in [Flucht.ZIELT, Flucht.STUERMT]
	return super()

func _fluchtweg(d: Vector2) -> Vector2:
	if boss.kind == BOSS: # zur nächsten Laterne, dort ist er zu treffen
		var best := Vector2.ZERO
		var bd := 200.0
		for l in laternen:
			var zu := l.pos - kp
			if l.an and zu.length_squared() < bd and zu.length_squared() > 6.0 and zu.dot(boss.pos - kp) < 0.0:
				bd = zu.length_squared()
				best = zu.normalized()
		d = d + best * 0.8
	if kp.y > 6.0 and d.y > 0.0 or kp.y < -4.0 and d.y < 0.0: # Hauswand
		d = Vector2(signf(d.x if absf(d.x) > 0.05 else kp.x - boss.pos.x), -0.2 * signf(d.y))
	return d.normalized()

## Sie flattert um den Kessel, stürzt sich auf sein Licht und frisst ein Stück davon.
## Nach drei Happen ist sie so dick, dass sie herunterplumpst. Dann kommt alles Licht zurück.
func _obermotte(e: Unit) -> void:
	var lahm := 0.8 if e.slow_t > 0.0 else 1.0
	e.akt_t -= TICK
	match e.akt:
		Flucht.BENOMMEN:
			if e.akt_t <= 0.0:
				e.look = 0
				e.angle = (e.pos - kp).angle()
				Flucht._akt(self, e, Flucht.JAGT, 0.0)
				e.akt_cd = STURZ_ALLE * 0.6
			return
		Flucht.ZIELT:
			if e.akt_t <= 0.0:
				Flucht._akt(self, e, Flucht.STUERMT, 2.6)
				Flucht.hopp(self, (e.goal - e.pos).normalized())
			return
		Flucht.STUERMT:
			e.pos = e.pos.move_toward(e.goal, 9.0 * lahm * TICK)
			if e.pos.distance_to(kp) < KETTLE_R + 1.6:
				e.home += 1.0
				gefressen += HAPPEN
				_swing(e, kp)
				Flucht.erwischt(self, e, 0.9, 9.0)
				if record_events:
					events.append({"e": "happen", "pos": e.pos, "n": int(e.home)})
				_nach_sturz(e)
			elif e.pos.distance_squared_to(e.goal) < 0.05 or e.akt_t <= 0.0:
				e.home += 0.5 # sie erwischt nur einen Zipfel
				_nach_sturz(e)
			return
	e.angle += 0.32 * TICK
	var at := kp + Vector2.from_angle(e.angle) * 8.0
	at.y = clampf(at.y, STRASSE.x + 0.5, STRASSE.y)
	e.pos = e.pos.move_toward(at, 4.2 * lahm * TICK)
	e.akt_cd -= TICK * (1.4 if e.hp < e.max_hp * 0.5 else 1.0)
	if e.akt_cd <= 0.0 and e.pos.distance_to(kp) < 11.0:
		e.goal = kp + (kp - e.pos).normalized() * 4.0
		Flucht._akt(self, e, Flucht.ZIELT, STURZ_ZIEL)

func _nach_sturz(e: Unit) -> void:
	e.akt_cd = STURZ_ALLE
	e.angle = (e.pos - kp).angle()
	if e.home < SATT:
		Flucht._akt(self, e, Flucht.JAGT, 0.0)
		return
	e.home = 0.0
	e.look = 2
	gefressen = 0.0
	Flucht._akt(self, e, Flucht.BENOMMEN, PLUMPS)
	aufleuchten(e.pos, 7.0, PLUMPS)
	if record_events:
		events.append({"e": "plumps", "pos": e.pos})

## Er sucht mit dem Scheinwerfer die Art, von der am meisten da ist, und nimmt sie fest. Der Schein macht aber auch Licht.
func _kommissar(e: Unit) -> void:
	e.akt_t -= TICK
	if e.akt == Flucht.BENOMMEN:
		kegel = Vector2.INF
		sucht = -1
		if e.akt_t <= 0.0:
			Flucht._akt(self, e, Flucht.JAGT, 0.0)
			e.home = 0.0
			e.hold = VERHOER * 1.5
		return
	var zu := kp - e.pos
	var weit := zu.length()
	if weit > KETTLE_R + 1.8:
		e.pos += zu / weit * 1.5 * TICK * (0.8 if e.slow_t > 0.0 else 1.0)
	e.cd -= TICK
	if e.cd <= 0.0 and weit < KETTLE_R + 2.4:
		e.cd = 2.2
		_swing(e, kp)
		Flucht._fege(self, e, 2.6, 4)
		Flucht.erwischt(self, e, 0.9, 8.0)
	if kegel == Vector2.INF:
		kegel = e.pos + zu / maxf(weit, 0.1) * 3.0
	if (tick % 10 == 0) or sucht < 0:
		var n: Array[int] = []
		n.resize(KINDS)
		n.fill(0)
		for u in troops:
			if u.dead <= 0.0 and u.kind < KINDS:
				n[u.kind] += 1
		for k in HELL_VON_SELBST: # wer selbst leuchtet, blendet ihn: Den sucht er nur, wenn es weit und breit keine anderen gibt
			n[k] = mini(n[k], 1)
		sucht = n.find(n.max()) if n.max() > 0 else -1
	var mitte := kp
	var bd := INF
	for u in troops:
		if u.kind == sucht and u.dead <= 0.0 and u.pos.distance_squared_to(kegel) < bd:
			bd = u.pos.distance_squared_to(kegel)
			mitte = u.pos
	kegel = kegel.move_toward(mitte, 5.0 * TICK)
	if bd > KEGEL * KEGEL:
		e.hold = VERHOER
		return
	e.hold -= TICK
	if e.hold > 0.0:
		return
	e.hold = VERHOER * 1.6
	var n := 0
	for u in troops:
		if u.kind == sucht and u.dead <= 0.0 and u.pos.distance_squared_to(kegel) < KEGEL * KEGEL:
			for x in alle: # was an ihm klebt, fällt ab
				if x.an == u:
					x.an = null
					x.tot = false
			u.dead = ZELLE * (0.5 if u.kind in HELL_VON_SELBST else 1.0)
			u.r_t = 0.0
			u.hold = 0.0
			n += 1
			verhaftet += 1
			if record_events:
				events.append({"e": "verhaftet", "id": u.id, "pos": u.pos, "n": n, "kind": u.kind})
	e.home += 1.0
	if e.home >= 3.0:
		Flucht._akt(self, e, Flucht.BENOMMEN, PROTOKOLL)
		if record_events:
			events.append({"e": "protokoll", "pos": e.pos})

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
				e.pos += to.normalized() * Flucht.SCHATTEN_TEMPO * 1.15 * TICK * (0.85 if e.slow_t > 0.0 else 1.0)
			elif e.cd <= 0.0:
				e.cd = E_INTERVAL[BOSS]
				_swing(e, kp)
				Flucht.erwischt(self, e, Flucht.SCHATTEN_WUCHT, 9.0)
				_wischt(e, 14.0, 6)
			if e.home - e.hp > e.max_hp * ERWISCHT:
				e.look = 2
				e.hold = BLIND
				for l in laternen:
					if not l.an and l.pos.distance_squared_to(kp) < 400.0:
						_anknipsen(l)
				tag = maxf(tag, 3.0)
				if record_events:
					events.append({"e": "geblendet", "pos": e.pos})
			elif e.hold <= 0.0:
				_verschwindet(e)
		2:
			e.glow = 0.5
			if e.hold <= 0.0:
				_verschwindet(e)

func _verschwindet(e: Unit) -> void:
	e.look = 0
	e.hold = 6.0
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
	if lamp != null and e.hold < 4.0 and e.hold > -8.0: # erst eine Laterne nach der anderen, aber nicht ewig
		if bd > 4.0:
			e.pos = e.pos.move_toward(lamp.pos, 3.4 * TICK)
		else:
			lamp.biss += TICK * 3.0
			if lamp.biss >= LAMPE_ZEIT:
				_ausknipsen(lamp)
	else:
		e.angle += 0.17 * TICK
		var at := kp + Vector2.from_angle(e.angle) * LAUER
		at.y = clampf(at.y, STRASSE.x + 0.5, STRASSE.y)
		e.pos = e.pos.move_toward(at, 3.6 * TICK)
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

func fingerprint() -> String:
	return (super() + str(helle, ausgefressen, gerettet, verpasst, wieder, snappedf(licht, 0.001))).md5_text()

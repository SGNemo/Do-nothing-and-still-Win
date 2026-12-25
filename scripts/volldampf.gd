class_name Volldampf
extends Dammbruch
## Der Western mit den neuen Kampfregeln: Der Kessel fährt Volldampf und zieht seinen Zug durch die Überfälle.
## Alles, was hier nicht steht (Stürme, Wurf, Kipppunkt), kommt aus dammbruch.gd.
##
## 1. Oben und unten: Wer von Weitem kämpft (OBEN), steht auf dem Wagen, schießt weiter und ist vor Schlägern sicher. Er braucht einen Platz.
##    Wer zuschlägt, läuft neben dem Zug her. Dafür ist Platz genug. Geist und Krähen fliegen nebenher.
## 2. Der Zug fährt wirklich. Was am Boden liegt (Feuer, Eier), bleibt zurück und liegt den Verfolgern im Weg.
##    Wer umfällt oder geworfen wird, bleibt auch zurück und muss erst wieder aufholen. Kakteen holen nie auf, die hängt man ab.
## 3. Hängen zu viele am Zug, wird er langsam. Geht ein Wagen kaputt, fallen alle herunter, die darauf standen.
## 4. Alles kreist: Reiter und Revolver reiten im Ring um den Zug und schießen, der Ring zieht sich zu. So kommt jeder Gegner an jeder Truppe vorbei.
##    Niemand schlägt zu. Kakteen und Pulverfässer sind Bomben: Kommen sie heran, brennt die Lunte, dann knallt es.
## 5. Bosse sind Banden: viele kleine Kopien im selben Ring, dazu der Anführer. Zusammen haben sie ein Leben (`boss.hp`).
## Truppen und Gegner rechnen mit `kp`. Hier zeigt `kp` für sie kurz auf ihren Teil des Zuges statt auf den Kessel.

const SEATS := 3 # Plätze je Wagen
const FIRST := 8.0 # vom Kessel bis zur Mitte des ersten Wagens
const GAP := 6.9 # von Wagen zu Wagen
const HALF := 2.6
const MAX_WAGONS := 4
const OBEN: Array[int] = [IRRLICHT, PILZ, HASE, KRAKE, HUHN]
const FLIEGT: Array[int] = [KRAEHEN, GEIST]
static var FAHRT := 2.6 # Meter je Spielsekunde
static var TEMPO_FAHRT := 0.07 # so viel schneller je Tempo-Karte
static var BREMST := 0.75 # so viel langsamer, wenn der Zug voll hängt
static var WAGEN_HP := 900.0
static var WAGEN_HAUT := 0.75
static var FLICKEN_ZEIT := 26.0 # Spielsekunden, bis ein kaputter Wagen wieder rollt
static var HOCH_WEIT := 4.0 # so viel weiter reicht, wer oben steht
static var HOCH_MAL := 1.15 # Schaden gewöhnlicher Angriffe von oben
static var HOCH_MASS := 1.3 # so viel weiter reicht ihr Ausraster, und mit dem Fahrtwind auch das Feuer
## Fahrtwind: was am fahrenden Zug besser oder schlechter geht als auf dem Friedhof. Oben zielt es sich gut, Feuer wird angefacht,
## und wer zu Fuß mithalten muss, schlägt nicht mehr so hart zu.
static var WIND: Array[float] = [1.1, 1.9, 1.0, 2.0, 1.5, 0.5, 1.9, 1.2, 0.8, 2.2, 1.9, 0.85]
static var KNALL_FASS := 1.6
## Pulverfässer: Wer von oben zielt, trifft den Zünder, und Feuer erst recht. Mit der Faust ist ihnen schlecht beizukommen.
static var ZUENDER: Array[float] = [0.7, 0.8, 2.5, 0.6, 1.5, 0.8, 3.0, 4.0, 0.7, 3.0, 3.0, 2.5]
## Wer oben steht, schießt nebenbei auf alles, was seine Kunst nicht erreicht: erst Fässer, dann Boss und Revolver.
static var SCHUSS_WEIT := 19.0
static var SCHUSS_TAKT := 1.3
static var SCHUSS := 26.0 # Schaden auf Stufe 1, für alle gleich
static var SCHUSS_BOSS := 3.0
static var SCHWER := 0.7 # so gut kommt der Golem mit
const WECKT := 7.0 # so nah, dann bekommen Kakteen Beine

enum { KAKTUS, REITER, KOPIE = 7 } # steht bei Schlägern in `look`, Kopien gehören zur Bande eines Bosses

static var RING_RAND := Vector2(4.6, 4.4) # so weit ist der engste Ring vor und hinter, neben dem Zug
static var RING_WEIT := 5.0 # so viel weiter außen fängt jeder an
static var RING_ENGER := 0.2 # Meter je Spielsekunde
static var RING_TEMPO := 5.2
static var RING_NOT := 0.5 # so viel Enge macht einer im engsten Ring
static var REITER_SCHUSS := 0.065 # Schaden eines Schusses gegenüber einem Schlag
static var LUNTE := 0.6 # Spielsekunden vom Zünden bis zum Knall
static var KNALL_KAKTUS := 0.7
## Bande je Boss: so viele Kopien, so viel vom Leben gehört dem Anführer allein
const BANDE: Array[int] = [9, 10, 12]
static var ANFUEHRER := 0.2
static var BANDE_WEH := 0.7 # was eine Kopie abbekommt, geht zu diesem Teil vom gemeinsamen Leben ab
static var BANDE_WUCHT := 0.4 # und so viel von der Wucht der Ausgerasteten, die treffen ja viele auf einmal
static var BANDE_SCHUSS := 0.3 # Schaden je Kopie gegenüber dem Boss
static var BANDE_ABSTAND := 1.6 # so weit außerhalb des engsten Rings reitet die Bande
static var KETTE_WEIT := 10.0 # so weit fängt der Ring der Gegenzüge an, bei 0 kracht es

## Je Überfall: Reiter, Revolver, Kakteen, Fässer, Leben, Schübe, Härte. Sechster: Mauer, siebter: Boss, wie in dammbruch.gd.
static var UEBERFALL: Array = [
	[14, 0, 0, 0, 1.1, 1, 1.0],
	[10, 0, 16, 0, 1.6, 1, 1.0],
	[24, 6, 0, 1, 2.2, 2, 1.0],
	[16, 0, 26, 2, 2.8, 2, 1.0],
	[28, 18, 0, 3, 3.4, 2, 1.0],
	[70, 22, 20, 5, 4.0, 1, 1.0],
	[28, 12, 0, 2, 4.0, 1, 1.1],
	[50, 24, 0, 4, 5.6, 2, 1.53],
	[24, 10, 50, 6, 6.1, 2, 1.66],
	[36, 50, 0, 5, 6.6, 2, 1.8],
	[60, 14, 0, 14, 7.0, 2, 1.94],
	[50, 24, 30, 8, 7.6, 2, 2.13],
	[90, 40, 26, 12, 8.2, 2, 2.39],
	[40, 20, 0, 4, 8.2, 1, 2.39],
	[70, 30, 20, 8, 8.8, 2, 2.38],
	[40, 16, 70, 16, 9.5, 2, 2.56],
	[60, 70, 0, 10, 10.1, 2, 2.75],
	[100, 20, 0, 20, 10.8, 2, 2.92],
	[70, 40, 40, 14, 11.3, 2, 3.17],
	[120, 60, 30, 20, 12.7, 2, 3.53],
	[50, 24, 0, 8, 12.7, 1, 3.53]]
## Duellant, Abkuppler, Gegenzug
static var BOSS_ZUG: Array[float] = [14000.0, 70000.0, 120000.0]
static var ZIEHT := 6.0 # so lange hast du beim Duell Zeit
static var NERVEN := 0.07 # so viel seines Lebens musst du ihm dabei nehmen
static var LIEGT := 6.0 # so lange liegt der Verlierer
static var HAKEN := 11.0 # so weit zieht der Abkuppler die Wagen weg
static var GRIFF_ZUG := 0.14 # nach so viel verlorenem Leben lässt er los
static var GEGENZUG := 0.21 # so schnell kommt er näher
static var KRACH := 0.22 # so viel vom Kessel kostet ein Zusammenstoß

class Wagen:
	var hp := 1.0
	var max_hp := 1.0
	var broken := 0.0 # Restzeit bis zur Reparatur
	var hit := 0.0 # vor so langer Zeit zuletzt getroffen

const TIPPS: Dictionary = {W_ANSTURM: "Kakteen am Gleis gehen hoch, wenn du nah bist", W_SCHNELL: "Reiter kreisen um deinen Zug", W_KOLOSSE: "Pulverfässer gehen hoch, wenn sie nah sind",
	W_BOSS1: "kommt mit einer ganzen Bande", W_BOSS2: "kommt mit einer Bande und will den letzten Waggon", W_BOSS3: "viele kleine Loks, ihr Kreis wird immer enger"}

var wagons: Array[Wagen] = []
var benches: Array[int] = [] # welche Art auf welchem Platz steht
var seat_of := {} # id der Figur -> Platz
var dach: Array[Unit] = [] # wer gerade oben steht
var aim := -1 # worauf der Gegner gerade losgeht: -1 Kessel, sonst Wagen
var zielt := false # der Gegner, der gerade handelt, schießt
var engine := Vector2.ZERO # wo der Kessel wirklich steht, solange `kp` verbogen ist
var bent := false
var danger: Array[int] = [0] # Angreifer je Teil des Zuges, vorn der Kessel, dann die Wagen
var duty: Array[int] = [0, 1, 2] # welchen Teil gerade verteidigt, wer zu Teil i gehört
var wrecks := 0
var booms := 0
var abgehaengt := 0
var hooked := -1 # an diesem Wagen hängt der Abkuppler
var loose := 9 # ab diesem Wagen rollt gerade alles hinterher
var drag := 0.0
var griff := 6.0 # so lange lässt der Abkuppler die Finger vom letzten Wagen
var duel := 0.0 # Restzeit im Duell
var duel_kind := -1
var duel_hp := 0.0
var duels: Array[int] = [0, 0]
var crashes := 0
var first_crashes := 0 # Zusammenstöße mit dem ersten Gegenzug
var boss_wagons: Array[int] = [] # so lang war der Zug bei jedem besiegten Boss
var gold_got := 0
var kopien: Array[Unit] = [] # die Bande des Bosses ohne den Anführer
var karussell := 0.0 # so weit hat sich der Ring der Reiter gedreht
var platz_nr := 0
var kreisel := 0.0 # wo der Anführer im Ring gerade ist
var kette := 0.0 # Gegenzug: so viel Platz ist noch zwischen Ring und Zug

func _init(s: int, with_events := false, load_out := {}) -> void:
	for i in 2:
		_couple()
	super(s, with_events, load_out)

func welt() -> String:
	return "western"

func wo(i: int) -> String:
	return "Oben auf dem Wagen" if i in OBEN else ("Fliegt neben dem Zug" if i in FLIEGT else "Läuft neben dem Zug")

func sturm(w: int) -> Array:
	return UEBERFALL[mini(w, UEBERFALL.size() - 1)]

func leben_spalte() -> int:
	return 4

func _sorte(s: Array) -> int:
	return W_KOLOSSE if s[3] > 0.15 * s[0] else W_WERFER if s[1] > 0.6 * s[0] else W_ANSTURM if s[2] > s[0] else W_SCHNELL

func sturm_zahl() -> int:
	return UEBERFALL.size()

func boss_kinds() -> Array[int]:
	return [SCHLEMMER, DECKEL, BOSS]

# ---------------------------------------------------------------- Der Zug

func _couple() -> void:
	var w := Wagen.new()
	w.hp = WAGEN_HP
	w.max_hp = WAGEN_HP
	wagons.append(w)

func wagon_pos(i: int) -> Vector2:
	return (engine if bent else kp) - Vector2(FIRST + i * GAP + (drag if i >= loose else 0.0), 0)

## Teil 0 ist der Kessel, danach die Wagen
func teil_pos(i: int) -> Vector2:
	return (engine if bent else kp) if i <= 0 else wagon_pos(i - 1)

func rolling(i: int) -> bool:
	return i < wagons.size() and wagons[i].broken <= 0.0

func seats() -> int:
	return wagons.size() * SEATS

func seats_taken() -> int:
	return benches.size() - benches.count(-1)

func seat(u: Unit) -> int:
	if not seat_of.has(u.id):
		var nth := u.slot / BODIES[u.kind] # die wievielte Karte dieser Art
		var at := benches.size() - 1
		for i in benches.size():
			if benches[i] == u.kind:
				if nth == 0:
					at = i
					break
				nth -= 1
		seat_of[u.id] = at
	return clampi(seat_of[u.id], 0, seats() - 1)

func seat_pos(u: Unit) -> Vector2:
	var s := seat(u)
	var n: int = BODIES[u.kind]
	return wagon_pos(s % wagons.size()) + Vector2([0.0, 1.75, -1.75][s / wagons.size()] + (u.slot % n - (n - 1) * 0.5) * 0.8, 0.3)

## Reihum verteilt, damit nicht alle auf demselben Wagen stehen
func wagen_von(u: Unit) -> int:
	return seat(u) % wagons.size()

func oben(u: Unit) -> bool:
	return u.src < 0 and u.kind in OBEN

func tail() -> float:
	return wagon_pos(wagons.size() - 1).x

func _walk() -> void:
	heading = 0.0
	if hooked < 0:
		drag = move_toward(drag, 0.0, 7.0 * TICK)
	pace_now = move_toward(pace_now, (1.3 if kipp else 1.0) * (1.0 - BREMST * enge), 0.5 * TICK)
	kp = Vector2(kp.x + FAHRT * pace_now * drive * (1.0 + TEMPO_FAHRT * stat[TEMPO]) * TICK, 0)
	for i in wagons.size():
		var w := wagons[i]
		w.hit += TICK
		if w.broken > 0.0:
			w.broken -= TICK
			if w.broken <= 0.0:
				w.hp = w.max_hp * 0.8
				if record_events:
					events.append({"e": "repaired", "i": i})
		elif w.hit > 4.0:
			w.hp = minf(w.max_hp, w.hp + w.max_hp * 0.025 * TICK)
	if tick % 5 == 0 or duty.size() != wagons.size() + 1:
		_duties()

## Jeder hilft zuerst seinem eigenen Teil, dann dem nächsten, an dem es brennt.
func _duties() -> void:
	var n := wagons.size() + 1
	danger.resize(n)
	danger.fill(0)
	for e in enemies:
		if e.gone or e.emerge > 0.0 or e.anlauf > 0.0:
			continue
		var i := _teil_bei(e.pos.x)
		if e.pos.distance_squared_to(teil_pos(i)) < 70.0:
			danger[i] += 1
	duty.resize(n)
	for i in n:
		duty[i] = i
		for weg: int in [0, -1, 1, -2, 2, -3, 3]:
			var j := i + weg
			if j >= 0 and j < n and danger[j] > 0:
				duty[i] = j
				break

func _teil_bei(x: float) -> int:
	return clampi(roundi((teil_pos(0).x - x - FIRST) / GAP) + 1, 0, wagons.size())

func _bildmitte() -> Vector2: # je länger der Zug, desto weiter hinten
	return kp + Vector2(-3.0 * wagons.size() + 1.0, 0)

# ---------------------------------------------------------------- Karten

func deck() -> Array[String]:
	return super() + (["w0"] as Array[String])

func available(id: String) -> bool:
	if id[0] == "w":
		return wagons.size() < MAX_WAGONS
	return super(id) and (id[0] != "t" or num(id) not in OBEN or seats_taken() < seats())

func _weight(id: String) -> float:
	if id[0] == "w":
		return 1.6 if seats_taken() >= seats() else 0.7
	return super(id)

func _learn(sort: String, i: int) -> void:
	super(sort, i)
	if sort != "w":
		return
	_couple()
	if record_events:
		events.append({"e": "wagon", "i": wagons.size() - 1})

func card_gain(id: String) -> int:
	return 1 if id[0] == "w" else super(id)

func _add_troop(k: int) -> void:
	if k in OBEN:
		var frei_ := benches.find(-1)
		if frei_ >= 0:
			benches[frei_] = k
		else:
			benches.append(k)
	super(k)

func _fuse(i: int) -> void: # zwei Truppen werden eine, ihre Plätze sind wieder frei
	for b in benches.size():
		if MIX[i].has(benches[b]):
			benches[b] = -1
	super(i)

func extra_card(_id: String) -> Array:
	return ["Waggon anhängen", tr("Plätze oben %d ► %d. Alle hängen an einem Zug, der länger und schwerer zu verteidigen ist.") % [seats(), seats() + SEATS]]

func extra_line() -> String:
	if boss != null:
		match boss.kind:
			BOSS:
				return tr("Gegenzug: noch %d m") % ceili(distance_left())
			SCHLEMMER:
				if duel > 0.0:
					return tr("Duell! Noch %d s, triff ihn hart") % ceili(duel / PACE)
				return "Sie liegen am Boden, drauf!" if boss.home > 0.0 else _bandenzahl()
			DECKEL:
				if hooked >= 0:
					return "Er zieht den Waggon weg! Prügelt ihn los"
				return "Er ist benommen, drauf!" if boss.look == 2 else _bandenzahl()
	if seats_taken() >= seats() and wagons.size() < MAX_WAGONS:
		return "Oben ist alles voll! Ein Waggon schafft Platz"
	return tr("Plätze oben: %d von %d besetzt") % [seats_taken(), seats()]

func _bandenzahl() -> String:
	return tr("Noch %d in der Bande") % (kopien.size() + 1) if not kopien.is_empty() else "Nur noch der Anführer!"

func headline(ev: Dictionary) -> Array:
	match ev.e:
		"wagonbroke":
			return ["Waggon kaputt!", "kessel-getroffen"]
		"repaired":
			return ["Waggon geflickt!", ""]
		"wagon":
			return ["Waggon angehängt!", "kiste"]
		"pushed":
			return ["Zurückgedrängt!", "neue-truppe"]
		"crash":
			return ["Zusammenstoß!", "kessel-getroffen"]
		"duel":
			return [tr("Zwölf Uhr! Duell gegen %s!") % tr(T_NAMES[ev.kind]), ""]
		"duelwon":
			return ["Zu langsam, Partner!", "neue-truppe"]
		"duellost":
			return ["Er war schneller!", "kessel-getroffen"]
		"hook":
			return ["Abgekuppelt!", "kessel-getroffen"]
		"unhook":
			return ["Waggon gerettet!", "neue-truppe"]
	return super(ev)

func enemy_name(k: int) -> String:
	return ["Kakteen und Reiter", "Revolver", "Pulverfässer", "Der Gegenzug", "", "Der Abkuppler", "Der Duellant"][k]

func wave_name(k: int) -> String:
	if k == W_ALLES:
		return "Der große Überfall"
	if k == W_GEMISCHT:
		return super(k)
	if nackt and (k < W_BOSS1 or k > W_BOSS3):
		return "Volldampf!" if kipp else "Überfall!"
	return Western.NAMES.get(k, "")

func wave_tip(k: int) -> String:
	return super(k) if k == W_ALLES or k == W_GEMISCHT else TIPPS.get(k, Western.TIPS.get(k, ""))

func win_text() -> String:
	return "Freie Fahrt!" if nackt else "Freie Fahrt! Alle drei Bosse sind weg." if bosses >= 3 else super()

# ---------------------------------------------------------------- Überfälle

func _aufstellen() -> void:
	var s := Zutaten.zeile(self, wave)
	if art(wave) == MAUER and not kipp:
		for i in 4:
			s[i] = int(s[i] * (1.0 + 0.5 * (mauer if nackt else mini(mauer, 4))))
		s[4] *= (1.0 + 0.4 * mauer) * zorn()
	haerte = s[6]
	if art(wave) == ZWISCHENBOSS: # er bringt nur ein kleines Gefolge mit
		for i in 3:
			s[i] = int(s[i] * Zwischenboss.GEFOLGE)
		s[3] = 0
		if schub_nr == 0:
			gewachsen = 0
			Zwischenboss.kommt(self)
	gross = s[0] + s[1] + s[2] + s[3]
	for e in enemies:
		gross += 0 if e.gone or riese(e) else 1
	if schub_nr == 0 and art(wave) == BOSSKAMPF and boss == null:
		_boss_kommt()
	if not nackt:
		for i in 3:
			s[i] = int(s[i] * (1.0 + Zutaten.SCHUB_MEHR * schub_nr))
	schub_nr += 1
	lage = SAMMELN
	uhr = 0.0
	_notiz("kommt", s[0] + s[1] + s[2] + s[3])
	for seite: float in [-1.0, 1.0]:
		var halb := func(n: int) -> int: return n / 2 + (1 if n % 2 and seite > 0.0 else 0)
		_reiter(halb.call(s[0]), seite, s[4])
		_revolver(halb.call(s[1]), seite, s[4])
		_faesser(halb.call(s[3]), seite, s[4])
		_gasse(halb.call(s[2]), seite, s[4])

func _einer(k: int, p: Pack, off: Vector2, leben: float) -> Unit:
	var e := _spawn(k, p.pos, p)
	e.max_hp *= leben
	e.hp = e.max_hp
	e.frage = -1
	e.off = off
	e.pos = p.pos + off
	e.prev = e.pos
	return e

func _haufen(at: Vector2) -> Pack:
	var p := _new_pack(at, 0)
	p.patience = 10000.0
	return p

## Reiter kommen von hinten und bei größeren Scharen auch von schräg vorn, links und rechts vom Gleis. Dann schließen sie den Ring.
func _reiter(n: int, seite: float, leben: float, vorn := false) -> void:
	if n <= 0:
		return
	if n > 7 and not vorn:
		_reiter(n / 2, seite, leben, true)
		n -= n / 2
	var p := _haufen(Vector2(kp.x + 4.0, seite * 13.0) if vorn else Vector2(tail() - 13.0, seite * 3.6))
	var breit := clampi(roundi(sqrt(n) * 1.1), 2, 8)
	for i in n:
		var e := _einer(SCHLAEGER, p, Vector2(-1.7 * (i / breit) - rng.randf() * 0.5, seite * (i % breit) * 1.15), leben)
		e.look = REITER
		if i == 0 and seite > 0.0 and not vorn and schub_nr == 1 and wave % 3 == 1: # der hat etwas dabei
			e.chest = true
			e.max_hp *= 4.0
			e.hp = e.max_hp
	_kommt(p)

## Revolver reiten in einer Reihe nebenher und schießen auf alles, was oben steht.
func _revolver(n: int, seite: float, leben: float) -> void:
	if n <= 0:
		return
	var lang := FIRST + GAP * wagons.size()
	var p := _haufen(Vector2(kp.x - lang * 0.5, seite * 12.5))
	var breit := maxi(1, ceili(lang / 1.5))
	for i in n:
		_einer(WERFER, p, Vector2(((i % breit) - (mini(n, breit) - 1) * 0.5) * 1.5, seite * 1.5 * (i / breit)), leben)
	_kommt(p)

## Fässer kommen von schräg vorn.
func _faesser(n: int, seite: float, leben: float) -> void:
	if n <= 0:
		return
	var p := _haufen(Vector2(kp.x + 9.0, seite * 13.0))
	for i in n:
		_einer(KOLOSS, p, Vector2(2.6 * (i % 4), seite * 2.6 * (i / 4)), leben)
	_kommt(p)

## Kakteen stehen links und rechts am Gleis, bis der Zug zwischen ihnen durchfährt.
func _gasse(n: int, seite: float, leben: float) -> void:
	if n <= 0:
		return
	var p := _haufen(Vector2(kp.x + 34.0 + FAHRT * drive * ANLAUF, 0))
	p.attack = true
	p.fest = true
	for i in n:
		var e := _einer(SCHLAEGER, p, Vector2(1.1 * (i / 3) + rng.randf_range(-0.4, 0.4), seite * (3.4 + 1.3 * (i % 3) + rng.randf_range(-0.3, 0.3))), leben)
		e.look = KAKTUS
		e.home = 0.0
		e.emerge = 0.1

## Hinter dem Zug, neben ihm oder davor: der Rand des weitesten Bildes in dieser Richtung.
func _am_rand(p: Vector2) -> Vector2:
	var m := _bildmitte()
	if p.x < tail() - 8.0:
		return Vector2(m.x - remap(p.y, BILD[0], -BILD[1], BILD[2], BILD[3]), p.y)
	return Vector2(p.x, BILD[0] if p.y > 0.0 else -BILD[1])

func _packs() -> void:
	karussell += _dreh(2.0, RING_TEMPO)
	var mit := kp - kp_prev
	for p in packs:
		if p.fest:
			continue
		p.pos += mit
		p.goal = p.pos
		p.kommt = maxf(0.0, p.kommt - TICK)
	if tick % 20 != 0:
		return
	packs = packs.filter(func(p: Pack) -> bool: return p.n > 0)
	for e in enemies: # wer nicht hinterherkommt, ist abgehängt
		if not e.gone and e.kind == SCHLAEGER and e.look == KAKTUS and e.air <= 0.0 and e.an == null and e.pos.x < tail() - 14.0:
			e.gone = true
			abgehaengt += 1
			if e.pack != null:
				e.pack.n -= 1

func _eile(e: Unit) -> float:
	return super(e) * (1.35 if e.look == REITER and e.kind == SCHLAEGER else 1.0)

# ---------------------------------------------------------------- Not: Sie hängen am Zug

func _eng() -> void:
	var n := 0.0
	for e in enemies: # je enger der Ring, desto mehr spürt ihn der Zug
		if e.air > 0.0 or e.an != null or e.gone or e.anlauf > 0.0 or riese(e) or e.kind == KOLOSS or e.pack != null and not e.pack.attack:
			continue
		if e.kind == WERFER or e.look == REITER:
			n += RING_NOT * clampf(1.2 - e.zt / RING_WEIT, 0.0, 1.0)
	enge = lerpf(enge, clampf((n - ENG_AB) / (ENG_VOLL * 1.3 - ENG_AB), 0.0, 1.0), 0.06)

## Der Dampf fegt auch neben den Wagen alles weg.
func _welle() -> void:
	super()
	if ring < 0.0:
		return
	for e in enemies:
		if e.air > 0.0 or e.gone or e.an != null:
			continue
		var at := teil_pos(_teil_bei(e.pos.x))
		var d := e.pos.distance_to(at)
		if d < ring:
			werfen(e, (e.pos - at).rotated(rng.randf_range(-0.25, 0.25)), rng.randf_range(6.5, 10.0), d < 5.5, 0, brueche[-1][2])

func _hurt_kettle(k: int, dmg: float) -> void:
	if aim < 0:
		super(k, dmg)
		return
	_merken(k, dmg)
	recent_hurt[k] += dmg * 0.5
	var w := wagons[aim]
	w.hit = 0.0
	w.hp -= dmg * _shield() * WAGEN_HAUT * (0.5 * haerte if kipp else 1.0) * (0.0 if luftholen > 0.0 else 1.0)
	if record_events:
		events.append({"e": "wagonhit", "i": aim})
	if w.hp <= 0.0:
		w.hp = 0.0
		w.broken = FLICKEN_ZEIT
		wrecks += 1
		if record_events:
			events.append({"e": "wagonbroke", "i": aim})

# ---------------------------------------------------------------- Truppen

func _grid() -> void: # Schläger kommen an niemanden heran, der oben steht
	super()
	dach.clear()
	for u in troops:
		if oben(u) and u.dead <= 0.0 and u.air <= 0.0:
			dach.append(u)
			var c := _cell(u.pos)
			if ground.has(c):
				(ground[c] as Array).erase(u)

func _friend_near(p: Vector2, r: float, nur_truppen := false) -> Unit:
	var best := super(p, r, nur_truppen)
	if not zielt:
		return best
	var bd := r * r if best == null else best.pos.distance_squared_to(p)
	for u in dach:
		var d := u.pos.distance_squared_to(p)
		if d < bd and u.dead <= 0.0:
			bd = d
			best = u
	return best

## Zwei von drei Läufern kümmern sich um einen Zwischenboss, einer bleibt am Zug. Zur Bande eines Bosses muss keiner laufen, sie kommt vorbei.
func _jagt_boss(u: Unit) -> bool:
	return u.id % 3 != 0 and (not zwischen.is_empty() and zwischen[0].emerge <= 0.0)

func _beim_boss() -> Vector2:
	return zwischen[0].pos + (kp - zwischen[0].pos).normalized() * 1.5

## Zu welchem Teil des Zuges gehört, wer nebenherläuft? Reihum, wer zuschlägt eher hinten.
func _heimat(u: Unit) -> int:
	return duty[(duty.size() - u.id % duty.size()) % duty.size()]

func _post(u: Unit) -> Vector2:
	if oben(u):
		return seat_pos(u)
	var seite := 1.0 if u.id % 2 else -1.0
	match u.kind:
		GOLEM, KNOCHEN:
			return _threat_point(4.2 + 1.2 * (u.slot % 2), u.slot * 1.7)
		SCHLEIM, SKELETT, FEUER, MOPS:
			if _jagt_boss(u):
				return _beim_boss() + Vector2.from_angle(u.id * 2.4) * 2.0
			return teil_pos(_heimat(u)) + Vector2(1.6 * (u.slot % 3 - 1), seite * (3.2 + 0.8 * (u.slot / 4) if boss == null or boss.gone else clampf(RING_RAND.y + (kette if boss.kind == BOSS else BANDE_ABSTAND) * 0.8 - 1.0, 3.2, 9.0)))
	return super(u)

func _threat_point(r: float, turn: float) -> Vector2:
	var sum := Vector2.ZERO
	for e in enemies:
		var d := e.pos - kp
		var l := d.length()
		if l < 14.0 and l > 0.1 and e.anlauf <= 0.0:
			sum += d / l * (14.0 - l) * (3.0 if e.kind == KOLOSS else 1.0)
	var a := sum.angle() + (0.0 if turn < 0.1 else (0.9 if int(turn * 10) % 2 else -0.9)) if sum.length() > 4.0 else (PI * 0.5 if int(turn * 10) % 2 else -PI * 0.5)
	return kp + Vector2.from_angle(a) * r

func _arrive(u: Unit, first := false) -> void:
	if oben(u) and not rolling(wagen_von(u)):
		u.dead = 0.5
		return
	super(u, first)

func _troop(u: Unit) -> void:
	var mit := kp - kp_prev
	if oben(u):
		_oben(u, mit)
		return
	if u.dead <= 0.0: # läuft neben dem Zug her
		if u.air > 0.0:
			u.goal += mit
			u.from += mit
		else:
			var m := mit * (SCHWER if u.kind == GOLEM else 1.0)
			u.pos += m
			u.goal += m
	if u.kind < KINDS and WIND[u.kind] < 1.0: # gegen den Wind holt der Ausraster langsamer Luft
		u.r_cd += TICK * _haste() * (1.0 - WIND[u.kind])
	engine = kp
	kp = _beim_boss() if _jagt_boss(u) else teil_pos(_heimat(u))
	bent = true
	super(u)
	kp = engine
	bent = false
	if u.dead <= 0.0 and u.air <= 0.0 and not FLYING[u.kind]:
		_neben_dem_zug(u)

## Niemand läuft durch den Wagen hindurch.
func _neben_dem_zug(u: Unit) -> void:
	if absf(u.pos.y) > 1.5 or u.pos.x > kp.x - FIRST + HALF + 0.8 or u.pos.x < tail() - HALF - 0.8:
		return
	u.pos.y = move_toward(u.pos.y, 1.6 if u.pos.y > 0.0 or u.pos.y == 0.0 and u.id % 2 else -1.6, 5.0 * TICK)

func _oben(u: Unit, mit: Vector2) -> void:
	var nr := wagen_von(u)
	if not rolling(nr): # alle fallen herunter und warten auf die Reparatur
		if u.dead <= 0.0 and record_events:
			events.append({"e": "pop", "pos": u.pos, "kind": u.kind})
		u.dead = 0.5
		u.air = 0.0
		return
	if u.dead > 0.0 or u.air > 0.0:
		u.goal += mit
		u.from += mit
		super._troop(u)
		return
	var platz := seat_pos(u)
	var n := events.size()
	engine = kp
	bent = true
	var hin := _wohin(platz)
	u.goal = platz
	u.hold = 1.0
	match u.kind:
		IRRLICHT: # die Reichweite geht von weiter vorn aus
			kp = platz
			u.pos = platz + hin * HOCH_WEIT
		KRAKE: # packt auf der Seite, wo mehr los ist, und klatscht sie links und rechts vom Zug auf den Boden
			kp = platz - (Vector2(1, 0) if raging(KRAKE) else Vector2(0, signf(hin.y) if absf(hin.y) > 0.01 else 1.0))
			u.pos = platz
		_:
			kp = wagon_pos(nr)
			u.pos = platz
	var np := pilze.size()
	var ne := eier.size()
	super._troop(u)
	if u.air <= 0.0 and u.dead <= 0.0:
		u.pos = platz
	kp = engine
	bent = false
	if u.kind != IRRLICHT and u.air <= 0.0 and u.dead <= 0.0:
		_dachschuss(u, platz)
	for i in range(np, pilze.size()): # wer vom Zug aus wirft, zielt dorthin, wo sie gleich sind
		pilze[i].pos += mit / TICK * pilze[i].t
	for i in range(ne, eier.size()):
		eier[i].hin += mit / TICK * eier[i].t
	for i in range(n, events.size()):
		var ev: Dictionary = events[i]
		match ev.e:
			"shot": # geschossen wird vom Wagen aus
				if ev.from.distance_squared_to(platz + hin * HOCH_WEIT) < 9.0:
					ev.from = platz
			"kettenblitz":
				ev.punkte[0] = platz
			"ableger":
				ev.pos += mit / TICK * ev.t
			"riesenei":
				ev.hin += mit / TICK * ev.t

func _dachschuss(u: Unit, von: Vector2) -> void:
	if fmod(time + u.id * 0.37, SCHUSS_TAKT / _haste()) >= TICK:
		return
	var t: Unit = null
	var bd := INF
	for e in enemies:
		if e.gone or e.emerge > 0.0 or e.air > 0.0 and not riese(e) or e.an != null or e.kind == SCHLAEGER and e.look == KAKTUS and e.home <= 0.0:
			continue
		var d := e.pos.distance_squared_to(von)
		if d > SCHUSS_WEIT * SCHUSS_WEIT * (2.2 if riese(e) else 1.0):
			continue
		d += (200.0 if riese(e) else 0.0) if e.kind == KOLOSS else (200.0 if riese(e) else (350.0 if e.kind == WERFER else 700.0))
		if d < bd:
			bd = d
			t = e
	if t == null:
		return
	_shoot(von, t, _troop_dmg(u.kind) / T_DMG[u.kind] * SCHUSS * (SCHUSS_BOSS * wucht(u.kind) if riese(t) else 1.0), u.kind + 1, 0.25)
	if record_events:
		events[-1].e = "dachschuss"
		events[-1].wer = u.id

## Richtung, in der gerade am meisten los ist
func _wohin(p: Vector2) -> Vector2:
	var sum := Vector2.ZERO
	for i in range(tick % 3, spots.size(), 3):
		var d := spots[i] - p
		if d.length_squared() < 260.0:
			sum += d / maxf(1.0, d.length_squared())
	return sum.normalized()

## Der Pilz fährt mit, seine Giftwolke auch.
func _mushroom(u: Unit) -> void:
	u.home = minf(6.6, u.home + 0.16 * TICK)
	if u.cd > 0.0:
		return
	u.cd = 0.5
	var d := _troop_dmg(PILZ) * (0.7 + 0.3 * _haste())
	for e in enemies:
		if not e.gone and e.pos.distance_squared_to(u.pos) < u.home * u.home:
			_poison(e, d)

## Das Huhn wirft seine Eier vom Wagen: den Verfolgern vor die Füße, sonst hinter den Zug.
func _hen(u: Unit) -> void:
	var platz := u.pos
	if u.cd > 0.0 or eggs.size() >= 40:
		return
	u.cd = 1.5 / _haste()
	var t := _densest(platz, 13.0)
	_swinging(u)
	_lay(t.pos + Vector2(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.8, 0.8)) if t != null else platz + Vector2(rng.randf_range(-3.0, 1.0), (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(2.0, 5.0)), false)
	if record_events:
		events.append({"e": "eiwurf", "id": u.id, "from": platz, "to": eggs[-1].pos if not in_eggs else eggs_neu[-1].pos})

func _troop_dmg(k: int) -> float:
	return super(k) * (HOCH_MAL if k in OBEN else 1.0) * (sqrt(WIND[k]) if k < KINDS else 1.0)

func _hurt(e: Unit, dmg: float, src: int) -> void:
	if kopie(e) or e == boss:
		if boss == null or e.gone or boss.gone or e.emerge > 0.0:
			return
		var n := events.size()
		if e != boss: # alle zusammen haben ein Leben, der Balken zeigt es
			dmg = minf(dmg * BANDE_WEH, e.max_hp * (0.03 if in_dot else 0.3))
		super(boss, dmg, src)
		for i in range(n, events.size()):
			if events[i].e == "hurt" and events[i].id == boss.id:
				events[i].id = e.id
		if boss != null and not boss.gone:
			_ausduennen(e)
		return
	super(e, dmg * ZUENDER[src - 1] if e.kind == KOLOSS and e.zb == 0 and src >= 1 and src <= KINDS else dmg, src)

func _boss_treffer(e: Unit, k: int, teil: float) -> void:
	if kopie(e) and boss != null: # gerechnet wird wie beim Anführer, _hurt nimmt davon den Anteil einer Kopie
		_hurt(e, Rausch.EINZEL[k] * minf(boss.max_hp * 0.02, 160.0 * teil * haerte) * BANDE_WUCHT, k + 1)
		return
	super(e, k, teil)

func wucht(k: int) -> float:
	return super(k) * (WIND[k] if k < KINDS else 1.0)

func mass(k: int) -> float:
	return super(k) * (HOCH_MASS if k in OBEN or k == FEUER else 1.0)

func _minion(u: Unit) -> void:
	var mit := kp - kp_prev
	if u.air > 0.0:
		u.goal += mit
		u.from += mit
	elif u.emerge <= 0.0:
		u.pos += mit
	super(u)
	if u.air <= 0.0 and not u.gone:
		_neben_dem_zug(u)

func _go(u: Unit, to: Vector2, speed: float) -> void:
	if not bent:
		super(u, to, speed)
		return
	u.pos = u.pos.move_toward(to, speed * TICK * (1.0 if u.pos.distance_squared_to(to) < 36.0 else 1.6))
	var d := u.pos - engine
	if d.length_squared() < (KETTLE_R + 0.2) * (KETTLE_R + 0.2) and d.length_squared() > 0.0001:
		u.pos = engine + (d.normalized() * (KETTLE_R + 0.2)).rotated(0.08)

# ---------------------------------------------------------------- Gegner

## Jeder nimmt, was gerade am nächsten ist: den Kessel oder einen Wagen, der noch rollt.
func _pick(e: Unit) -> int:
	var best := -1
	var bd := e.pos.distance_squared_to(kp)
	for i in wagons.size():
		var d := e.pos.distance_squared_to(_side_of(i, e.pos))
		if d < bd and rolling(i):
			bd = d
			best = i
	return best

func _side_of(i: int, p: Vector2) -> Vector2:
	var at := wagon_pos(i)
	return Vector2(clampf(p.x, at.x - HALF, at.x + HALF), at.y)

func _enemy(e: Unit) -> void:
	if kopie(e): # reitet mit, wohin die Bande reitet, siehe _bande()
		if e.emerge > 0.0:
			e.emerge -= TICK
		return
	match e.kind:
		SCHLEMMER:
			_duellist(e)
			return
		DECKEL:
			_uncoupler(e)
			return
		BOSS:
			_oncoming(e)
			return
	if e.zb > 0: # Zwischenbosse fahren mit, sonst gelten ihre eigenen Regeln
		var weiter := kp - kp_prev
		if e.air > 0.0:
			e.goal += weiter
			e.from += weiter
		else:
			e.pos += weiter
		super(e)
		return
	if not frei(e) or e.anlauf > 0.0 or e.stun > 0.0 or e.shove_t > 0.0 or e.bes > 0.0 or e.fackel > 0.0:
		if e.fackel > 0.0 and e.air <= 0.0: # rennt brennend mit dem Zug mit, mitten durch die Verfolger
			e.pos += (kp - kp_prev) * 0.85
		super(e)
		return
	var mit := kp - kp_prev
	var kaktus := e.kind == SCHLAEGER and e.look == KAKTUS
	if kaktus and e.home <= 0.0: # tut so, als wäre er eine Pflanze
		if e.pos.distance_squared_to(teil_pos(_teil_bei(e.pos.x))) < WECKT * WECKT or e.hp < e.max_hp:
			e.home = 1.0
			if record_events:
				events.append({"e": "geweckt", "id": e.id, "pos": e.pos})
		return
	if e.pack != null and not e.pack.attack:
		e.pos += mit
		super(e)
		return
	if e.kind == WERFER or e.look != KAKTUS and e.kind == SCHLAEGER:
		_kreist(e)
		return
	aim = _pick(e)
	var to := kp if aim < 0 else _side_of(aim, e.pos)
	e.pos += mit * (0.86 if kaktus else 1.0) # Kakteen kommen kaum hinterher
	_bombe(e, to, kaktus)
	aim = -1

## Der Ring um den ganzen Zug. `w` ist der Winkel, vorn ist 0, `weiter` rückt ihn nach außen.
func bahn(w: float, weiter: float) -> Vector2:
	var mitte := (FIRST + GAP * (wagons.size() - 1)) * 0.5
	return Vector2(kp.x - mitte + cos(w) * (mitte + RING_RAND.x + weiter), sin(w) * (RING_RAND.y + weiter * 0.8))

func _winkel(p: Vector2, weiter: float) -> float:
	var mitte := (FIRST + GAP * (wagons.size() - 1)) * 0.5
	return atan2(p.y / (RING_RAND.y + weiter * 0.8), (p.x - kp.x + mitte) / (mitte + RING_RAND.x + weiter))

## Wie weit sich ein Ring in einem Schritt dreht, bei `tempo` Metern je Spielsekunde
func _dreh(weiter: float, tempo: float) -> float:
	var a := (FIRST + GAP * (wagons.size() - 1)) * 0.5 + RING_RAND.x + weiter
	var b := RING_RAND.y + weiter * 0.8
	return tempo * TICK / sqrt((a * a + b * b) * 0.5)

## Reitet im Ring und schießt auf das, woran er gerade vorbeikommt. zt: so weit ist er noch vom engsten Ring weg.
func _kreist(e: Unit) -> void:
	if e.zs == 0: # gerade erst losgeritten
		e.zs = 1
		e.zt = RING_WEIT + 0.7 * (e.id % 4)
		platz_nr += 1
		e.zw = platz_nr * 0.618 * TAU # so füllt sich der Ring von allein gleichmäßig
		e.cd = rng.randf_range(0.4, 2.0)
	var revolver := e.kind == WERFER
	var lahm := 0.55 if e.slow_t > 0.0 else 1.0
	e.zt = maxf(0.6 * (e.id % 5) + (1.5 if revolver else 0.0), e.zt - RING_ENGER * TICK * lahm)
	var vor := -0.7 if revolver else 1.0
	var w := _winkel(e.pos, e.zt)
	var fehlt := wrapf(karussell * vor + e.zw - w, -PI, PI) # wer zurückliegt, gibt die Sporen, wer vorn liegt, bummelt
	w += _dreh(e.zt, RING_TEMPO) * lahm * (vor + clampf(fehlt * 2.0, -0.6, 1.3))
	e.pos += kp - kp_prev
	e.pos = e.pos.move_toward(bahn(w, e.zt), RING_TEMPO * 2.4 * TICK * lahm)
	e.cd -= TICK * lahm
	if e.cd > 0.0:
		return
	e.cd = E_INTERVAL[e.kind] * rng.randf_range(0.85, 1.25)
	_schiesst(e, _enemy_dmg(e) * (1.0 if revolver else REITER_SCHUSS), 9.0)

## Schuss auf den Nächsten, sonst auf den Teil des Zuges, der am nächsten ist
func _schiesst(e: Unit, d: float, weit: float) -> void:
	zielt = true
	var t := _friend_near(e.pos, weit) if (e.id + tick) % 5 < 2 else null
	zielt = false
	if t != null:
		_shoot_at(e, t.pos)
		_hurt_friend(t, d)
		return
	aim = _pick(e)
	_shoot_at(e, kp if aim < 0 else _side_of(aim, e.pos))
	_hurt_kettle(e.kind if not is_boss(e.kind) and e.look != KOPIE else boss.kind, d)
	aim = -1

func _around(u: Unit, r: float) -> void: # nur der Kessel ist rund
	var k := kp
	kp = engine if bent else kp
	super(u, r)
	kp = k

## Rollende Bombe: Kaktus oder Fass. Kommt sie nah genug heran, brennt die Lunte (`zt`), dann knallt es.
func _bombe(e: Unit, to: Vector2, kaktus: bool) -> void:
	if frozen > 0.0:
		return
	if e.burn_t > 0.0 and (tick + e.id) % 5 == 0: # Feuer findet die Lunte von allein
		_hurt(e, e.max_hp * 0.1, SRC_FEUER)
		if e.gone:
			return
	if e.zt > 0.0:
		e.zt -= TICK
		if e.zt <= 0.0:
			_knall(e, _enemy_dmg(e) * (KNALL_KAKTUS if kaktus else KNALL_FASS), kaktus)
		return
	e.pos = e.pos.move_toward(to, (E_SPEED[SCHLAEGER] * _eile(e) if kaktus else E_SPEED[KOLOSS] * 1.5) * TICK * (0.5 if e.slow_t > 0.0 else 1.0))
	if e.pos.distance_squared_to(to) < 5.0 or (tick + e.id) % 6 == 0 and _friend_near(e.pos, 1.3) != null:
		e.zt = LUNTE
		if record_events:
			events.append({"e": "lunte", "id": e.id, "pos": e.pos})

func _knall(e: Unit, d: float, kaktus: bool) -> void:
	e.gone = true
	if e.pack != null:
		e.pack.n -= 1
	if e.pos.distance_squared_to(kp if aim < 0 else _side_of(aim, e.pos)) < 9.0:
		_hurt_kettle(e.kind, d)
	for list: Array[Unit] in [troops, minions]:
		var n := 0
		for u in list:
			if n < (3 if kaktus else 5) and u.dead <= 0.0 and not u.gone and u.air <= 0.0 and not oben(u) and u.pos.distance_squared_to(e.pos) < (4.0 if kaktus else 8.0):
				_hurt_friend(u, d)
				n += 1
	if record_events:
		events.append({"e": "boom", "pos": e.pos, "id": e.id, "klein": kaktus})

func _on_death(e: Unit, src: int) -> void:
	super(e, src)
	if e.zb > 0:
		return
	if e.chest:
		gold_got += 1
		if record_events:
			events.append({"e": "gold", "pos": e.pos})
	var kaktus := e.kind == SCHLAEGER and e.look == KAKTUS
	if e.kind != KOLOSS and not kaktus:
		return
	booms += 1 # hochgejagt, bevor es ankam: Alle daneben fliegen
	if record_events:
		events.append({"e": "boom", "pos": e.pos, "id": e.id, "klein": kaktus})
	for o in enemies:
		if o != e and frei(o) and o.kind != KOLOSS and not riese(o) and o.pos.distance_squared_to(e.pos) < (3.5 if kaktus else 11.0):
			if kaktus and o.look == KAKTUS and o.kind == SCHLAEGER and o.id % 3: # sonst geht die ganze Gasse auf einmal hoch
				continue
			var tot := raging(e.von) or o.hp < e.max_hp * 0.35
			if not tot:
				o.von = e.von
				_schaden(o, e.max_hp * 0.35)
			werfen(o, o.pos - e.pos, rng.randf_range(4.0, 7.0), tot, 0, e.von)

func _open_chest(p: Vector2, at_least := 0) -> void:
	if at_least > 0: # vom Zwischenboss
		super(p, at_least)
		return
	# vom Goldreiter: einmal mehr neu ziehen
	chests += 1
	redeals += 1

# ---------------------------------------------------------------- Bosse, sie fahren alle mit

func _boss_kommt() -> void:
	var nr := bosse().find(falte(wave))
	super()
	boss.max_hp = BOSS_ZUG[nr] * boss_mal()
	boss.hp = boss.max_hp
	kreisel = PI
	kette = KETTE_WEIT
	boss.pos = bahn(kreisel, 14.0)
	boss.prev = boss.pos
	boss.emerge = 1.5
	boss.hold = 9.0
	duel = 0.0
	hooked = -1
	griff = 6.0
	kopien.clear()
	for i in BANDE[nr]:
		var e := _spawn(WERFER, boss.pos)
		e.look = KOPIE
		e.zn = boss.kind # so sieht sie aus, auch wenn sie schon durch die Luft fliegt
		e.frage = -1
		e.max_hp = boss.max_hp / BANDE[nr]
		e.hp = e.max_hp
		e.emerge = 1.5
		e.cd = rng.randf_range(1.0, 4.0)
		e.pos = bahn(kreisel + TAU * (i + 1) / (BANDE[nr] + 1), 14.0)
		e.prev = e.pos
		kopien.append(e)

func kopie(e: Unit) -> bool:
	return e.kind == WERFER and e.look == KOPIE

func riese(e: Unit) -> bool:
	return super(e) or kopie(e)

func brocken() -> Array[Unit]:
	return super() + kopien

## Die ganze Bande rückt ein Stück weiter im Ring, gleich verteilt. Fällt einer, rücken die anderen nach.
func _bande(weiter: float, tempo: float, schiesst: bool) -> void:
	var mit := kp - kp_prev
	kreisel = wrapf(kreisel + _dreh(weiter, tempo), -PI, PI)
	for i in kopien.size() + 1:
		if boss == null or i > kopien.size(): # ein Schuss kann einen Reiter mitten in der Reihe erledigen
			break
		var u := boss if i == 0 else kopien[i - 1]
		if i == 0 and (hooked >= 0 or boss.air > 0.0):
			continue
		u.home = boss.home if boss.kind == SCHLEMMER else u.home # liegt einer, liegen alle
		u.pos += mit
		if u.emerge <= 0.0:
			u.pos = u.pos.move_toward(bahn(kreisel + TAU * i / (kopien.size() + 1), weiter), 12.0 * TICK)
		if not schiesst or u.emerge > 0.0:
			continue
		u.cd -= TICK
		if u.cd <= 0.0:
			u.cd = rng.randf_range(2.4, 3.6)
			_schiesst(u, _enemy_dmg(boss) * BANDE_SCHUSS, 9.0)

## Fallen so viele, wie das gemeinsame Leben hergibt? Zuerst der, den es gerade erwischt hat.
func _ausduennen(bei: Unit) -> void:
	var nr := boss_kinds().find(boss.kind)
	var soll := ceili(clampf((boss.hp / boss.max_hp - ANFUEHRER) / (1.0 - ANFUEHRER), 0.0, 1.0) * BANDE[nr])
	while kopien.size() > soll:
		var weg: Unit = null
		for k in kopien:
			if weg == null or k.pos.distance_squared_to(bei.pos) < weg.pos.distance_squared_to(bei.pos):
				weg = k
		_faellt(weg)

func _faellt(k: Unit) -> void:
	kopien.erase(k)
	k.look = KAKTUS
	k.emerge = 0.0
	werfen(k, k.pos - teil_pos(_teil_bei(k.pos.x)), rng.randf_range(5.0, 9.0), true, 0, k.von)
	if record_events:
		events.append({"e": "bandeweg", "id": k.id, "pos": k.pos, "rest": kopien.size()})

func _boss_guards() -> void: # Wachen und Verstärkung kommen von hinten und von den Seiten
	boss_mad = false
	if stufe >= V_WACHEN:
		for seite: float in [-1.0, 1.0]:
			_reiter(5 + bosses * 2, seite, Zutaten.zeile(self, wave)[4])

func _from_sides(_sides: int) -> void:
	for seite: float in [-1.0, 1.0]:
		_reiter(4 + bosses * 2, seite, Zutaten.zeile(self, wave)[4])
		_revolver(2 + bosses, seite, Zutaten.zeile(self, wave)[4])

func _boss_down() -> void:
	boss_wagons.append(wagons.size())
	hooked = -1
	duel = 0.0
	for k in kopien: # ohne Anführer fliegen auch die letzten davon
		k.look = KAKTUS
	kopien.clear()
	super()

func _shoot_at(e: Unit, to: Vector2) -> void:
	_swing(e, to)
	if record_events:
		events.append({"e": "throw", "from": e.pos, "to": to})

## Die Duellanten reiten im Kreis. Um zwölf bleiben alle stehen und fordern deine stärkste Truppe heraus. Dann zählt nur, wer schneller Schaden macht.
func _duellist(e: Unit) -> void:
	_bande(BANDE_ABSTAND, 0.0 if duel > 0.0 or e.home > 0.0 else RING_TEMPO, duel <= 0.0 and e.home <= 0.0)
	if e.emerge > 0.0:
		e.emerge -= TICK
		return
	if e.home > 0.0: # verloren, liegt am Boden
		e.home -= TICK
		return
	if duel > 0.0:
		duel -= TICK
		if duel_hp - e.hp >= e.max_hp * NERVEN:
			duel = 0.0
			duels[0] += 1
			e.home = LIEGT
			e.hold = 9.0
			if record_events:
				events.append({"e": "duelwon", "pos": e.pos})
		elif duel <= 0.0:
			_shot(e)
		return
	e.hold -= TICK
	if e.hold <= 0.0:
		duel_kind = _champion()
		if duel_kind >= 0:
			duel = ZIEHT
			duel_hp = e.hp
			if record_events:
				events.append({"e": "duel", "pos": e.pos, "kind": duel_kind})
			return
		e.hold = 4.0

func _champion() -> int:
	var power := {}
	for u in troops:
		if u.dead <= 0.0:
			power[u.kind] = power.get(u.kind, 0.0) + 1.0 + level[u.kind]
	var best := -1
	for k: int in power:
		if best < 0 or power[k] > power[best]:
			best = k
	return best

## Zu langsam: Alle Herausgeforderten fallen um, und der Kessel bekommt auch etwas ab.
func _shot(e: Unit) -> void:
	duels[1] += 1
	e.hold = 8.0
	e.cd = 1.5
	for u in troops:
		if u.kind == duel_kind and u.dead <= 0.0:
			for k: Unit in [e] + kopien: # wer am nächsten steht, trifft
				if k.pos.distance_squared_to(u.pos) < 110.0:
					_shoot_at(k, u.pos)
			u.dead = 7.0
			u.air = 0.0
			if record_events:
				events.append({"e": "pop", "pos": u.pos, "kind": u.kind})
	_hurt_kettle(SCHLEMMER, _enemy_dmg(e) * 2.0)
	if record_events:
		events.append({"e": "duellost", "pos": e.pos})

## Die Abkuppler kreisen auf ihren Draisinen. Der Anführer kommt von hinten, hakt den letzten Wagen ab und zerlegt ihn in Ruhe.
## e.look: 0 holt auf, 2 benommen, 3 hat einen Wagen am Haken
func _uncoupler(e: Unit) -> void:
	_bande(BANDE_ABSTAND, 0.0 if e.look == 2 else RING_TEMPO * 0.9, e.look != 2)
	if e.air > 0.0:
		_glide(e)
		return
	if e.emerge > 0.0:
		e.emerge -= TICK
		return
	if e.look == 2:
		e.hold -= TICK
		if e.hold <= 0.0:
			e.look = 0
		return
	var last := -1
	for i in wagons.size():
		if rolling(i):
			last = i
	if e.look == 3:
		if not rolling(hooked):
			e.look = 0
			hooked = -1
			return
		drag = minf(HAKEN, drag + 1.3 * TICK)
		e.pos = wagon_pos(hooked) - Vector2(HALF + 2.4, 0)
		e.cd -= TICK
		if e.home - e.hp > e.max_hp * GRIFF_ZUG:
			e.look = 2
			e.hold = 6.0
			griff = 7.0
			hooked = -1
			_fling(e, e.pos, e.pos - Vector2(3.0, 0), 0.9)
			if record_events:
				events.append({"e": "unhook", "pos": e.pos})
			return
		if e.cd <= 0.0:
			e.cd = E_INTERVAL[DECKEL]
			_swing(e, wagon_pos(hooked))
			aim = hooked
			_hurt_kettle(DECKEL, _enemy_dmg(e))
			aim = -1
		_knock(e)
		return
	griff -= TICK
	var to := wagon_pos(last) - Vector2(HALF + 2.4, 0) if last >= 0 else kp - Vector2(KETTLE_R + 2.4, 0)
	if griff > 0.0 or e.pos.distance_squared_to(to) > 25.0: # erst wenn er hinten vorbeikommt
		return
	if last >= 0:
		hooked = last
		loose = last
		e.look = 3
		e.home = e.hp
		e.cd = 2.0
		if record_events:
			events.append({"e": "hook", "pos": e.pos, "i": last})

## Wer dem Boss zu nahe kommt, bekommt etwas ab.
func _knock(e: Unit) -> void:
	if (tick + e.id) % 18 != 0:
		return
	var n := 0
	for list: Array[Unit] in [troops, minions]:
		for u in list:
			if n < 4 and u.dead <= 0.0 and not u.gone and u.air <= 0.0 and not oben(u) and u.pos.distance_squared_to(e.pos) < 9.0:
				_hurt_friend(u, _enemy_dmg(boss if boss != null else e) * 0.25)
				n += 1

## Die Gegenzüge fahren im Kreis um deinen Zug, und der Kreis wird enger. Jedes verlorene Viertel sprengt ihn auf, sonst kracht es.
func _oncoming(e: Unit) -> void:
	_bande(kette, RING_TEMPO * 1.15, true)
	if e.emerge > 0.0:
		e.emerge -= TICK
		return
	var lost := int((1.0 - e.hp / e.max_hp) * 4.0)
	if lost > e.look:
		e.look = lost
		kette = minf(KETTE_WEIT, kette + 6.0)
		if record_events:
			events.append({"e": "pushed", "pos": e.pos})
		return
	kette -= GEGENZUG * TICK * (0.8 if e.slow_t > 0.0 else 1.0)
	_knock(e)
	for k in kopien:
		_knock(k)
	if kette <= 0.0:
		kette = KETTE_WEIT
		crashes += 1
		first_crashes += 1 if bosses < 3 else 0
		hp = maxf(hp - max_hp * KRACH, 0.0)
		_hurt_kettle(BOSS, 1.0)
		if record_events:
			events.append({"e": "crash", "pos": e.pos})

func distance_left() -> float:
	return kette if boss != null else 0.0

func defeat_reason() -> Dictionary:
	var r := super()
	match r.kind:
		SCHLAEGER:
			r.tip = "Reiter kreisen um den Zug und kommen immer näher. Lichte den Ring, bevor er zu eng wird."
		WERFER:
			r.tip = "Revolver schießen aus der Ferne auf jeden, der oben steht. An sie kommt nur heran, wer weit reicht."
		KOLOSS:
			r.tip = "Pulverfässer knallen erst, wenn sie ankommen. Wer sie vorher trifft, jagt die Nachbarn gleich mit hoch."
		SCHLEMMER:
			r.tip = "Beim Duell zählt, wie viel Schaden du in wenigen Sekunden machst. Verlierst du, fällt deine stärkste Truppe aus."
		DECKEL:
			r.tip = "Die ganze Bande hat ein gemeinsames Leben. Triff irgendeinen, dann lässt der Anführer den Waggon schneller los."
		BOSS:
			r.tip = "Jedes Viertel Schaden sprengt den Kreis der Loks auf. Hier fehlte Schaden: Stufen oder Kraft."
	return r

func fingerprint() -> String:
	return (super() + str(wagons.map(func(w: Wagen) -> float: return w.hp), benches)).md5_text()

## Automaten: ein Wagen mehr, sobald oben kein Platz mehr ist
func nimm() -> bool:
	if offer.has("w0") and seats_taken() >= seats() and lieb in OBEN:
		return take("w0")
	return super()
